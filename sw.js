// To release a change: raise the number here and in the ?v= of index.html.
const CACHE = 'spotstreak-18';
const FILES = ['./', 'style.css?v=18', 'app.js?v=18', 'supabase.js?v=18', 'privacy.html', 'terms.html', 'manifest.webmanifest', 'icons/icon-192.png', 'img/gym.jpg', 'img/google.png', 'img/apple.svg', 'figtree.woff2',
  ...['anton', 'pacifico', 'fraunces', 'unbounded'].map(f => `fonts/${f}.woff2`),
  ...['george', 'maria', 'alex', 'elena', 'nick', 'dora', 'stavros', 'nina', 'sofia', 'leo', 'chris'].map(n => `img/${n}.jpg`)];
self.addEventListener('install', e => e.waitUntil(caches.open(CACHE).then(c => c.addAll(FILES.map(f => new Request(f, { cache: 'reload' })))).then(() => self.skipWaiting())));
self.addEventListener('activate', e => e.waitUntil(caches.keys().then(k => Promise.all(k.filter(x => x !== CACHE).map(x => caches.delete(x)))).then(() => self.clients.claim())));
// Fresh from the network when there is one, from the phone when there is not.
self.addEventListener('fetch', e => {
  if (e.request.method !== 'GET' || new URL(e.request.url).origin !== location.origin) return;
  e.respondWith(fetch(e.request.url, { cache: 'no-cache', credentials: 'same-origin' }).then(r => { if (r.ok) { const c = r.clone(); caches.open(CACHE).then(x => x.put(e.request, c)); } return r; }).catch(() => caches.match(e.request, { ignoreSearch: true }).then(r => r || caches.match('./'))));
});
