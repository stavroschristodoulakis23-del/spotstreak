// To release a change: raise the number here and in the ?v= of index.html.
const CACHE = 'spotstreak-4';
const FILES = ['./', 'style.css?v=4', 'app.js?v=4', 'figtree.woff2', ...['anton', 'pacifico', 'fraunces', 'unbounded'].map(f => `fonts/${f}.woff2`), ...['anton', 'pacifico', 'fraunces', 'unbounded'].map(f => `fonts/${f}.woff2`), 'manifest.webmanifest', 'icons/icon-192.png', 'img/gym.jpg', ...['george', 'maria', 'alex', 'elena', 'nick', 'dora', 'stavros', 'nina', 'sofia', 'leo', 'chris'].map(n => `img/${n}.jpg`)];
self.addEventListener('install', e => e.waitUntil(caches.open(CACHE).then(c => c.addAll(FILES.map(f => new Request(f, { cache: 'reload' })))).then(() => self.skipWaiting())));
self.addEventListener('activate', e => e.waitUntil(caches.keys().then(k => Promise.all(k.filter(x => x !== CACHE).map(x => caches.delete(x)))).then(() => self.clients.claim())));
// Fresh from the network when there is one, from the phone when there is not.
self.addEventListener('fetch', e => {
  if (e.request.method !== 'GET' || new URL(e.request.url).origin !== location.origin) return;
  e.respondWith(fetch(e.request.url, { cache: 'no-cache', credentials: 'same-origin' }).then(r => { if (r.ok) { const c = r.clone(); caches.open(CACHE).then(x => x.put(e.request, c)); } return r; }).catch(() => caches.match(e.request, { ignoreSearch: true }).then(r => r || caches.match('./'))));
});
