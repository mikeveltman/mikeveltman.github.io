#!/usr/bin/env bash
# process-photos.sh — make small, watermarked web copies of your original photos
#
# Originals live OUTSIDE this public repo, one folder per project:
#   ~/Pictures/mikeveltman.nl/<project>/photo.jpeg
# Copies are written to assets/photos/<project>/. Originals are never changed.
#
# Usage:
#   ./process-photos.sh                    # all projects, new photos only
#   ./process-photos.sh zwolle             # one project
#   ./process-photos.sh --force zwolle     # also redo photos that already have a copy
#
# Originals somewhere else? PHOTO_ORIGINALS=/path/to/folder ./process-photos.sh
#
# Requires ImageMagick + exiftool: brew install imagemagick exiftool

set -euo pipefail

WATERMARK_TEXT="mikeveltman.nl"
MAX_PX=2048          # longest edge
QUALITY=78          # JPEG quality (78 is a good balance for web)

REPO="$(cd "$(dirname "$0")" && pwd -P)"
ORIGINALS="${PHOTO_ORIGINALS:-$HOME/Pictures/mikeveltman.nl}"

FORCE=false
if [ "${1:-}" = "--force" ]; then
  FORCE=true
  shift
fi
PROJECT="${1:-}"

if [ ! -d "$ORIGINALS/$PROJECT" ]; then
  echo "Error: folder not found: $ORIGINALS/$PROJECT"
  exit 1
fi
ORIGINALS="$(cd "$ORIGINALS" && pwd -P)"

# Originals inside the repo could be committed, and git never forgets
case "$ORIGINALS/" in
  "$REPO"/*)
    echo "Error: keep originals outside this repo (now: $ORIGINALS)"
    exit 1
    ;;
esac

if ! command -v magick &>/dev/null && ! command -v convert &>/dev/null; then
  echo "Error: ImageMagick not found. Install with: brew install imagemagick"
  exit 1
fi

if ! command -v exiftool &>/dev/null; then
  echo "Error: exiftool not found. Install with: brew install exiftool"
  exit 1
fi

# Use 'magick' (IM7) or fall back to 'convert' (IM6)
IM=$(command -v magick &>/dev/null && echo "magick" || echo "convert")

# Find a usable font file
FONT=""
for candidate in \
  "/System/Library/Fonts/Supplemental/Arial.ttf" \
  "/Library/Fonts/Arial.ttf" \
  "/System/Library/Fonts/Helvetica.ttc" \
  "/System/Library/Fonts/Geneva.ttf" \
  "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"; do
  if [ -f "$candidate" ]; then
    FONT="$candidate"
    break
  fi
done

if [ -z "$FONT" ]; then
  echo "Error: no usable font found. Install Arial or run: brew install --cask font-dejavu"
  exit 1
fi
echo "Using font: $FONT"

# Work in a temporary folder, so a failed run never leaves a half-finished
# photo (or one with its metadata still in it) inside the repo
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

count=0
skipped=0
while IFS= read -r -d '' file; do
  relative="${file#"$ORIGINALS"/}"
  target="$REPO/assets/photos/$relative"
  if [ -e "$target" ] && [ "$FORCE" = false ]; then
    skipped=$((skipped + 1))
    continue
  fi
  echo "Processing: $relative"
  "$IM" "$file" \
    -auto-orient \
    -resize "${MAX_PX}x${MAX_PX}>" \
    -quality "$QUALITY" \
    -gravity SouthEast \
    -fill "rgba(255,255,255,0.40)" \
    -font "$FONT" \
    -pointsize 20 \
    -annotate +16+14 "$WATERMARK_TEXT" \
    "$TMP/photo.jpg"
  # Remove all metadata (GPS, serial numbers, embedded previews), then put back
  # only the colour profile and the camera settings shown on the site
  exiftool -quiet -overwrite_original -all= -tagsFromFile @ \
    -ICC_Profile -FNumber -ExposureTime -ISO -FocalLength \
    "$TMP/photo.jpg"
  mkdir -p "$(dirname "$target")"
  mv -f "$TMP/photo.jpg" "$target"
  count=$((count + 1))
done < <(find "$ORIGINALS/$PROJECT" -type f \( -iname "*.jpg" -o -iname "*.jpeg" \) -print0)

echo "Done — processed $count photo(s), skipped $skipped that already have a copy."
