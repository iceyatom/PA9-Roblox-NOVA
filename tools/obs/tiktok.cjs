'use strict';
// Local browser source for LIVE Studio. Start.ps1 remains the sole feed writer.
const http = require('node:http');
const fs = require('node:fs/promises');
const path = require('node:path');
const host = '127.0.0.1';
const port = 34874;
const files = new Map([
  ['/', ['overlay.html', 'text/html; charset=utf-8']],
  ['/display.js', ['display.js', 'text/javascript; charset=utf-8']],
  ['/stream-crate.png', ['stream-crate.png', 'image/png']],
  ['/state.js', ['state.js', 'text/javascript; charset=utf-8']],
]);
const server = http.createServer(async (req, res) => {
  const route = req.url.split('?')[0];
  const file = files.get(route);
  res.setHeader('Cache-Control', 'no-store');
  res.setHeader('X-Content-Type-Options', 'nosniff');
  res.setHeader('Cross-Origin-Resource-Policy', 'same-origin');
  if (route === '/favicon.ico') return res.writeHead(204).end();
  if (req.headers.host !== host + ':' + port || !file ||
      !['GET', 'HEAD'].includes(req.method)) {
    res.writeHead(404).end();
    return;
  }
  try {
    const body = await fs.readFile(path.join(__dirname, file[0]));
    res.writeHead(200, {'Content-Type': file[1]}).end(body);
  } catch {
    if (route === '/state.js') {
      res.writeHead(200, {'Content-Type': file[1]}).end('receive(null);');
    } else {
      res.writeHead(404).end();
    }
  }
});
server.on('error', err => {
  console.error(err.code === 'EADDRINUSE' ? 'Port 34874 is in use. Check whether this launcher is already running.' : err.message);
  process.exitCode = 1;
});
server.listen(port, host, () => {
  console.log('NOVA  /  TikTok LIVE Studio');
  console.log('Add source > Link     http://' + host + ':' + port + '/');
  console.log('Use 640 x 232. Keep this window open. Press Ctrl+C to stop.');
  console.log('Also run Preview in OBS for setup, or Start NOVA Overlay for live data.');
});
