# mikeveltman.nl

A portfolio of projects: photos and videos, sometimes with a song, sometimes with text in between. Built with [Jekyll](https://jekyllrb.com) and hosted on GitHub Pages.

## Adding a project

Create `_projects/my-project.md`. It appears on the homepage automatically, newest first, and gets its own page at `/projects/my-project/`.

```markdown
---
title: My project
date: 2026-04-01
cover: /assets/photos/my-project/cover.jpeg
category: photography                          # optional, label on the homepage
straight_from_camera: true                     # optional, shows a badge
song: https://open.spotify.com/track/...       # optional, any Spotify track link
description: One line for search and sharing.  # optional
---

Write text anywhere, in Markdown.

{% include photos.html dir="my-project" %}

More text, then a video:

{% include video.html file="my-video.mp4" %}

And a single photo:

![What is in the photo](/assets/photos/my-project/photo.jpeg)
```

- **Photos** go in `assets/photos/<project>/`. `photos.html` shows everything in that folder, ordered by filename. To split a project into several groups with text between them, use subfolders: `dir="my-project/1-city"`, `dir="my-project/2-desert"`.
- **Videos** go in `assets/videos/`. Use H.264 `.mp4` and keep them small: GitHub rejects files over 100 MB. Add `poster="/assets/photos/..."` to choose the still image.

### Preparing photos

```bash
brew install imagemagick exiftool   # once
./process-photos.sh assets/photos/my-project
```

This resizes, compresses and watermarks photos, and strips GPS and serial numbers. It **overwrites the files**, so keep your originals elsewhere. Photos that were already processed are skipped.

## Running locally

First time only:

```bash
brew install rbenv ruby-build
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
