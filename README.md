# mikeveltman.nl

A portfolio of projects: photos and videos, sometimes with a song, sometimes with text in between. Built with [Jekyll](https://jekyllrb.com) and hosted on GitHub Pages.

## Adding a project

Create `_projects/my-project.md`. It appears on the homepage automatically and gets its own page at `/projects/my-project/`.

```markdown
---
title: My project
date: 2026-04-01
cover: /assets/photos/my-project/DSCF1234.jpeg
focus: 60% 50%                # optional, the part of the cover to keep in view when cropped
description: One line.        # optional, for search and sharing
song:                         # optional
  title: Song title
  artist: Artist
  url: https://open.spotify.com/track/...
---

Write text anywhere, in Markdown.

{% include photos.html dir="my-project" show="DSCF1 DSCF2 DSCF3" %}

{% include video.html file="my-video.mp4" %}

{% include photos.html dir="my-project" show="DSCF4" %}
```

**Photos** go in `assets/photos/<project>/`, made by [`process-photos.sh`](#preparing-photos). The layout follows from what you show:

| You write | You get |
| --- | --- |
| `show="DSCF1 DSCF2"` | those photos in one row, at equal height |
| `show="DSCF4"` | one photo, edge to edge (landscape) or at full screen height (portrait) |
| no `show` | every photo in the folder, in rows that fill the width |

The start of a filename is enough. The cover is already in the photo viewer, so you don't need to repeat it.

**Videos** go in `assets/videos/`. Use H.264 `.mp4` and keep them small: GitHub rejects files over 100 MB. Add `poster="/assets/photos/..."` to choose the still image.

### What happens automatically

While building, [`_plugins/photos.rb`](_plugins/photos.rb) makes small WebP versions of each photo, reads the camera settings, and takes two colours from each cover for the page background and play button. The first build takes a few seconds, after that results are cached.

### Preparing photos

Keep originals **outside this repo**, one folder per project, and back them up:

```
~/Pictures/mikeveltman.nl/my-project/DSCF1234.jpeg
```

Then make the web copies:

```bash
brew install imagemagick exiftool   # once
./process-photos.sh my-project
```

This writes smaller, watermarked copies to `assets/photos/my-project/`, without GPS or serial numbers. Originals are never changed. Photos that already have a copy are skipped; use `--force` to redo them.

Never commit an original. This repo is public, and git keeps every version, even after the file is replaced or deleted.

## The homepage

The four newest projects fill the first screen. With more than four, an overview of all projects, grouped by year, appears below it, and every page gets an "All projects" link.

## Running locally

First time only:

```bash
brew install rbenv ruby-build imagemagick
echo 'eval "$(rbenv init - zsh)"' >> ~/.zshrc && source ~/.zshrc
rbenv install
bundle install
```

Then:

```bash
bundle exec jekyll serve --livereload
```

Open [localhost:4000](http://localhost:4000).

## Deployment

Every push to `main` is built and deployed by GitHub Actions.
