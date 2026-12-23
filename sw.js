const CACHE = 'spotstreak-2';
const FILES = ['./', 'style.css', 'data.js', 'app.js', 'figtree.woff2', 'manifest.webmanifest', 'icons/icon-192.png', 'img/gym.jpg', ...['george', 'maria', 'alex', 'elena', 'nick', 'dora', 'stavros', 'nina', 'chris'].map(n => `img/${n}.jpg`)];
self.addEventListener('install', e => e.waitUntil(caches.open(CACHE).then(c => c.addAll(FILES)).then(() => self.skipWaiting())));
self.addEventListener('activate', e => e.waitUntil(caches.keys().then(k => Promise.all(k.filter(x => x !== CACHE).map(x => caches.delete(x)))).then(() => self.clients.claim())));
// Fresh from the network when there is one, from the phone when there is not.
self.addEventListener('fetch', e => {
  if (e.request.method !== 'GET' || new URL(e.request.url).origin !== location.origin) return;
  e.respondWith(fetch(e.request).then(r => { if (r.ok) { const c = r.clone(); caches.open(CACHE).then(x => x.put(e.request, c)); } return r; }).catch(() => caches.match(e.request, { ignoreSearch: true }).then(r => r || caches.match('./'))));
});
