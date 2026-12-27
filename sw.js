importScripts('el.js?v=116');
// To release a change: raise the number here and in the ?v= of index.html.
const CACHE = 'spotstreak-116';
const FILES = ['./', 'style.css?v=116', 'el.js?v=116', 'app.js?v=116', 'supabase.js?v=116', 'privacy.html', 'privacy-el.html', 'terms.html', 'terms-el.html', 'ambassador.html', 'ambassador-el.html', 'manifest.webmanifest', 'admin.webmanifest', 'icons/demo-192.png', 'icons/admin-192.png', 'icons/icon-192.png', 'icons/badge-96.png', 'img/gym.jpg', 'img/google.png', 'figtree.woff2', 'fonts/manrope-greek.woff2',
  ...['anton', 'pacifico', 'fraunces', 'unbounded'].map(f => `fonts/${f}.woff2`),
  ...['george', 'maria', 'alex', 'elena', 'nick', 'dora', 'stavros', 'nina', 'sofia', 'leo', 'chris'].map(n => `img/${n}.jpg`)];
self.addEventListener('install', e => e.waitUntil(caches.open(CACHE).then(c => c.addAll(FILES.map(f => new Request(f, { cache: 'reload' })))).then(() => self.skipWaiting())));
self.addEventListener('activate', e => e.waitUntil(caches.keys().then(k => Promise.all(k.filter(x => x !== CACHE && x !== 'spotstreak-demo' && x !== 'spotstreak-lang').map(x => caches.delete(x)))).then(() => self.clients.claim())));
// Fresh from the network when there is one, from the phone when there is not.
self.addEventListener('fetch', e => {
  if (e.request.method !== 'GET' || new URL(e.request.url).origin !== location.origin) return;
  e.respondWith(fetch(e.request.url, { cache: 'no-cache', credentials: 'same-origin' }).then(r => { if (r.ok) { const c = r.clone(); caches.open(CACHE).then(x => x.put(e.request, c)); } return r; }).catch(() => caches.match(e.request, { ignoreSearch: true }).then(r => r || (e.request.mode === 'navigate' ? caches.match('./') : Response.error()))));
});
// The language the app was last open in, or the phone's.
const greekOn = () => caches.match('lang', { cacheName: 'spotstreak-lang' }).then(r => r ? r.text().then(t => t === 'el') : /^el/i.test(navigator.language)).catch(() => false);
// Notifications. When the app is already open on the screen it shows the news itself.
self.addEventListener('push', e => { let m; try { m = e.data.json(); } catch { return; }
  e.waitUntil(clients.matchAll({ type: 'window' }).then(w => w.some(c => c.visibilityState === 'visible') ? null : greekOn().then(g => registration.showNotification(g ? EL_TR(/Tap to answer/.test(m.b) ? m.t.replace(/ is in$/, ' needs a spot') : m.t) : m.t, { body: g ? EL_TR(m.b) : m.b, tag: m.g, renotify: true, icon: 'icons/icon-192.png', badge: 'icons/badge-96.png', vibrate: m.g === 'spot' ? [120, 60, 120, 60, 200] : [80], requireInteraction: m.g === 'spot' })))); });
self.addEventListener('notificationclick', e => { e.notification.close(); e.waitUntil(clients.matchAll({ type: 'window', includeUncontrolled: true }).then(w => { const c = w.find(x => x.url.startsWith(registration.scope)); return c ? c.focus() : clients.openWindow('./'); })); });
