/* Project page: lightbox + EXIF tooltip */
(function () {
  var lb      = document.getElementById('lightbox');
  var lbImg   = document.getElementById('lightbox-img');
  var lbExif  = document.getElementById('lightbox-exif');
  var prevBtn = document.getElementById('lightbox-prev');
  var nextBtn = document.getElementById('lightbox-next');
  var tooltip = document.getElementById('exif-tooltip');
  var imgs    = Array.prototype.slice.call(document.querySelectorAll('.cover-photo, .photos img'));
  var current = -1;

  // ── Lightbox ──────────────────────────────────────

  function load(target, i) {
    var photo = imgs[(i + imgs.length) % imgs.length];
    target.sizes  = 'min(92vw, calc(84vh * ' + photo.getAttribute('width') + ' / ' + photo.getAttribute('height') + '))';
    target.srcset = photo.srcset;
    return photo;
  }

  function showAt(i) {
    if (!imgs.length) return;
    current = (i + imgs.length) % imgs.length;
    lbExif.textContent = load(lbImg, current).dataset.exif;
    // Preload neighbours so prev/next feels instant
    if (imgs.length > 1) {
      load(new Image(), current + 1);
      load(new Image(), current - 1);
    }
  }

  function openLightbox(i) {
    showAt(i);
    lb.classList.add('is-open');
    document.body.style.overflow = 'hidden';
  }

  function closeLightbox() {
    lb.classList.remove('is-open');
    document.body.style.overflow = '';
    setTimeout(function () { lbImg.removeAttribute('srcset'); lbExif.textContent = ''; }, 200);
  }

  imgs.forEach(function (img, i) {
    img.addEventListener('click', function () { openLightbox(i); });
  });

  document.getElementById('lightbox-close').addEventListener('click', closeLightbox);
  lb.addEventListener('click', function (e) { if (e.target === lb) closeLightbox(); });

  if (imgs.length < 2) {
    prevBtn.hidden = true;
    nextBtn.hidden = true;
  }
  prevBtn.addEventListener('click', function () { showAt(current - 1); });
  nextBtn.addEventListener('click', function () { showAt(current + 1); });

  document.addEventListener('keydown', function (e) {
    if (!lb.classList.contains('is-open')) return;
    if (e.key === 'Escape')          closeLightbox();
    else if (e.key === 'ArrowLeft')  showAt(current - 1);
    else if (e.key === 'ArrowRight') showAt(current + 1);
  });

  // Swipe left/right on touch devices
  var touchX = null, touchY = null;
  lb.addEventListener('touchstart', function (e) {
    if (e.touches.length !== 1) return;
    touchX = e.touches[0].clientX;
    touchY = e.touches[0].clientY;
  }, { passive: true });
  lb.addEventListener('touchend', function (e) {
    if (touchX === null) return;
    var dx = e.changedTouches[0].clientX - touchX;
    var dy = e.changedTouches[0].clientY - touchY;
    touchX = touchY = null;
    if (imgs.length > 1 && Math.abs(dx) > 48 && Math.abs(dx) > Math.abs(dy) * 1.5) {
      showAt(dx < 0 ? current + 1 : current - 1);
    }
  }, { passive: true });

  // ── EXIF hover tooltip (inside photo) ─────────────

  imgs.forEach(function (img) {
    if (img.classList.contains('cover-photo')) return;
    img.addEventListener('mouseenter', function () {
      if (!img.dataset.exif) return;
      tooltip.textContent = img.dataset.exif;
      var r = img.getBoundingClientRect();
      tooltip.style.left = (r.left + 12) + 'px';
      tooltip.style.top  = (r.bottom - (tooltip.offsetHeight || 32) - 12) + 'px';
      tooltip.classList.add('is-visible');
    });
    img.addEventListener('mouseleave', function () {
      tooltip.classList.remove('is-visible');
    });
  });
}());
