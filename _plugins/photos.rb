# frozen_string_literal: true

require "digest"
require "etc"
require "fileutils"
require "json"
require "open3"

# Prepares every photo in assets/photos/ at build time, so visitors' browsers
# have nothing to work out. Templates read the result from site.data.photos:
#
#   site.data.photos["/assets/photos/x/a.jpeg"]
#     width, height, ratio   to reserve space and compose rows
#     srcset                 WebP versions in several widths
#     exif                   "f/3.2 · 1/600s · ISO 250 · 23mm"
#     tint, accent           two colours taken from the photo itself
#
# Results are cached by file content in .jekyll-cache/photos/.
class PhotoGenerator < Jekyll::Generator
  WIDTHS     = [320, 640, 1280, 1920, 2560].freeze
  QUALITY    = 80
  EXTENSIONS = %w(.jpg .jpeg .png .webp).freeze
  VERSION    = 3 # raise this after changing how photos are processed
  MAGICK     = %w(magick convert).find { |cmd| system("command -v #{cmd} > /dev/null 2>&1") }

  def generate(site)
    raise "ImageMagick is required: brew install imagemagick" unless MAGICK

    @cache = site.in_source_dir(".jekyll-cache", "photos")
    queue  = Queue.new
    site.static_files
      .select { |f| f.relative_path.start_with?("/assets/photos/") && EXTENSIONS.include?(f.extname.downcase) }
      .each { |f| queue << f }
    queue.close

    photos = {}
    Array.new(Etc.nprocessors) do
      Thread.new do
        Thread.current.report_on_exception = false
        while (file = queue.pop)
          photos[file.relative_path] = prepare(file)
        end
      end
    end.each(&:join)

    photos.each_value do |photo|
      photo["files"].each { |name| site.static_files << Jekyll::StaticFile.new(site, @cache, "assets/web", name) }
    end
    site.data["photos"] = photos
  end

  private

  def prepare(file)
    digest = Digest::MD5.hexdigest("#{VERSION}#{File.binread(file.path)}")[0, 10]
    meta   = File.join(@cache, "#{digest}.json")
    return JSON.parse(File.read(meta)) if File.exist?(meta)

    dir = File.join(@cache, "assets/web")
    FileUtils.mkdir_p(dir)
    width, height, *exif = magick(
      file.path, "-auto-orient", "-format",
      "%w|%h|%[EXIF:FNumber]|%[EXIF:ExposureTime]|%[EXIF:PhotographicSensitivity]%[EXIF:ISOSpeedRatings]|%[EXIF:FocalLength]", "info:"
    ).split("|", -1)
    width  = width.to_i
    height = height.to_i

    widths = (WIDTHS.select { |w| w < width } + [[width, WIDTHS.last].min]).uniq
    names  = widths.map { |w| "#{digest}-#{w}.webp" }
    widths.zip(names) do |w, name|
      magick(file.path, "-auto-orient", "-resize", "#{w}x", "+profile", "!icc,*",
             "-quality", QUALITY.to_s, File.join(dir, name))
    end

    tint, accent = palette(file.path)
    photo = {
      "width" => width, "height" => height, "ratio" => (width.to_f / height).round(4),
      "srcset" => widths.zip(names).map { |w, name| "/assets/web/#{name} #{w}w" }.join(", "),
      "small" => "/assets/web/#{names[[2, names.size - 1].min]}",
      "exif" => exif_text(*exif), "tint" => tint, "accent" => accent, "files" => names
    }
    File.write(meta, JSON.generate(photo))
    photo
  end

  def magick(*args)
    out, err, status = Open3.capture3(MAGICK, *args, :binmode => true)
    raise "ImageMagick failed on #{args.first}: #{err}" unless status.success?

    out
  end

  def exif_text(aperture, exposure, iso, focal)
    number = ->(value) { value.to_s.strip.empty? ? nil : value.strip.to_r.to_f }
    f, t, mm = [aperture, exposure, focal].map(&number)
    parts = []
    parts << "f/#{f.round(1).to_s.delete_suffix(".0")}" if f&.positive?
    parts << (t < 1 ? "1/#{(1 / t).round}s" : "#{t.round(1).to_s.delete_suffix(".0")}s") if t&.positive?
    parts << "ISO #{iso[/\d+/]}" if iso.to_s.match?(/\d/)
    parts << "#{mm.round}mm" if mm&.positive?
    parts.join(" · ")
  end

  # The two most present hues, weighted by how colourful and how large they are.
  # Lightness is fixed so text stays readable; a black and white photo gives greys.
  def palette(path)
    raw  = magick(path, "-resize", "64x64!", "-colorspace", "sRGB", "-type", "TrueColor", "-depth", "8", "rgb:-")
    bins = Hash.new { |h, k| h[k] = [0.0, 0.0, 0.0] }
    raw.bytes.each_slice(3) do |rgb|
      l, a, b = oklab(rgb)
      chroma = Math.hypot(a, b)
      next if chroma < 0.02 || l < 0.12

      bin = bins[((Math.atan2(b, a) / (2 * Math::PI)) * 18).floor % 18]
      bin[0] += chroma
      bin[1] += a * chroma
      bin[2] += b * chroma
    end

    ranked = bins.values.sort_by { |bin| -bin[0] }
    return ["oklch(0.6 0 0)", "oklch(0.85 0 0)"] if ranked.empty? || ranked[0][0] < 5

    hues   = ranked.map { |w, a, b| [(Math.atan2(b, a) * 180 / Math::PI) % 360, Math.hypot(a, b) / w, w] }
    first  = hues[0]
    second = hues.find { |h| distance(h[0], first[0]) > 50 && h[2] > first[2] * 0.04 } || first
    ["oklch(0.6 #{(first[1] * 1.6).clamp(0.08, 0.15).round(3)} #{first[0].round})",
     "oklch(0.85 #{(second[1] * 1.6).clamp(0.09, 0.14).round(3)} #{second[0].round})"]
  end

  def distance(one, other)
    diff = (one - other).abs
    [diff, 360 - diff].min
  end

  def oklab(rgb)
    r, g, b = rgb.map { |c| (c /= 255.0) <= 0.04045 ? c / 12.92 : ((c + 0.055) / 1.055)**2.4 }
    l = Math.cbrt((0.4122214708 * r) + (0.5363325363 * g) + (0.0514459929 * b))
    m = Math.cbrt((0.2119034982 * r) + (0.6806995451 * g) + (0.1073969566 * b))
    s = Math.cbrt((0.0883024619 * r) + (0.2817188376 * g) + (0.6299787005 * b))
    [(0.2104542553 * l) + (0.7936177850 * m) - (0.0040720468 * s),
     (1.9779984951 * l) - (2.4285922050 * m) + (0.4505937099 * s),
     (0.0259040371 * l) + (0.7827717662 * m) - (0.8086757660 * s)]
  end
end
