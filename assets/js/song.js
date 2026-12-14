/* Plays the project's song in a docked Spotify player.
   Nothing is requested from Spotify until the visitor presses play. */
(function () {
  var button = document.getElementById('play');
  var player = document.getElementById('player');
  var origin = 'https://open.spotify.com';
  var frame;

  function send(command) {
    frame.contentWindow.postMessage({ command: command }, origin);
  }

  // The player announces when it can take commands. If it ever stops doing
  // that, visitors still see the player and can press play in it themselves.
  window.addEventListener('message', function (e) {
    if (frame && e.source === frame.contentWindow && e.origin === origin && e.data && e.data.type === 'ready') send('play');
  });

  button.addEventListener('click', function (e) {
    if (e.metaKey || e.ctrlKey || e.shiftKey) return; // let people open Spotify in a new tab
    e.preventDefault();
    if (frame) { send('toggle'); return; }

    frame = document.createElement('iframe');
    frame.src = origin + '/embed/track/' + button.href.split('/track/')[1].split('?')[0] + '?utm_source=iframe-api';
    frame.height = 80;
    frame.allow = 'autoplay; clipboard-write; encrypted-media; fullscreen';
    frame.title = 'Spotify player';
    player.appendChild(frame);
    player.hidden = false;
    document.body.classList.add('has-player');
  });
}());
