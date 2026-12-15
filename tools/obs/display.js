'use strict';
// Everything used by OBS is local. The helper exports only public display fields.
const el = id => document.getElementById(id);
let snapshot = null;
let previous = '';
function resize() {
  const scale = Math.min(innerWidth / 640, innerHeight / 232);
  el('frame').style.transform = 'scale(' + scale + ') translate(-50%, -50%)';
}
function duration(seconds) {
  const two = n => String(n).padStart(2, '0');
  const hours = Math.floor(seconds / 3600);
  return (hours ? hours + ':' : '') + two(Math.floor(seconds / 60) % 60) + ':' + two(seconds % 60);
}
function draw() {
  const s = snapshot;
  const now = Date.now();
  const seconds = s && Math.ceil((s.ends - now) / 1000);
  if (!s || s.stamp > now + 3000 || (location.hash !== '#sample' && now - s.stamp > 12000) ||
      !(seconds > 0 && seconds <= 604801) || !/^[A-Z2-9]{7,18}$/.test(s.code) ||
      !(s.left > 0 && s.left <= s.limit && s.limit <= 500) ||
      !['shards', 'crate_stream'].includes(s.reward) || !(s.amount > 0 && s.amount <= 10000)) {
    el('frame').hidden = true;
    previous = '';
    return;
  }
  el('frame').hidden = false;
  const crates = s.reward === 'crate_stream';
  if (previous !== s.code) {
    previous = s.code;
    el('code').textContent = s.code;
    el('code').style.transform = 'scaleX(' + Math.min(1, 379 / el('code').offsetWidth) + ')';
  }
  const prize = s.amount.toLocaleString('en-US') + (crates ?
      (s.amount === 1 ? ' Stream Crate' : ' Stream Crates') : (s.amount === 1 ? ' Shard' : ' Shards'));
  if (el('prize').textContent !== prize) el('prize').textContent = prize;
  el('case').hidden = el('live').hidden = !crates;
  el('gem').toggleAttribute('hidden', crates);
  el('preview').hidden = !s.preview;
  if (el('left').textContent !== String(s.left)) el('left').textContent = s.left;
  const time = duration(seconds);
  el('clock').parentElement.classList.toggle('long', time.length > 5);
  if (el('time').textContent !== time) el('time').textContent = time;
  el('clock').classList.toggle('urgent', seconds <= 60);
  el('bar').style.width = (100 * s.left / s.limit) + '%';
}
function receive(state) {
  snapshot = state;
  draw();
}
function refresh() {
  const tag = document.createElement('script');
  tag.src = 'state.js?t=' + Date.now();
  tag.onload = tag.onerror = () => { tag.remove(); setTimeout(refresh, 900); };
  document.head.appendChild(tag);
}
addEventListener('resize', resize);
resize();
if (location.hash === '#sample') {
  const now = Date.now();
  receive({preview:true, stamp:now, ends:now+582000, code:'NOVA7XK', amount:5, reward:'crate_stream', left:17, limit:25});
} else {
  refresh();
}
setInterval(draw, 250);
