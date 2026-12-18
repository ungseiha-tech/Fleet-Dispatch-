/* HPM CleanOps service worker: lets the app open and work with no internet.
   App files: try the network first (3 s), fall back to the saved copy.
   Fonts: use the saved copy, refresh it in the background.
   Database calls are never cached: the app keeps its own offline outbox. */
const V = 'cleanops-v1';
const SHELL = ['./', 'index.html', 'config.js', 'live.js', 'manifest.webmanifest',
  'vendor/supabase.js', 'vendor/jsQR.js', 'vendor/qrcode.js', 'icons/icon-192.png', 'icons/icon-512.png'];

self.addEventListener('install', e => {
  e.waitUntil(caches.open(V).then(c => c.addAll(SHELL)).then(() => self.skipWaiting()));
});
self.addEventListener('activate', e => {
  e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k !== V && k !== 'fonts').map(k => caches.delete(k))))
    .then(() => self.clients.claim()));
});
self.addEventListener('fetch', e => {
  const req = e.request;
  if (req.method !== 'GET') return;
  const url = new URL(req.url);
  if (url.origin === location.origin) {
    e.respondWith((async () => {
      const cache = await caches.open(V);
      try {
        const res = await Promise.race([fetch(req), new Promise((_, rej) => setTimeout(() => rej('slow'), 3000))]);
        if (res.ok) cache.put(req, res.clone());
        return res;
      } catch (_) {
        return (await cache.match(req, { ignoreSearch: true })) ||
               (req.mode === 'navigate' ? await cache.match('index.html') : Response.error());
      }
    })());
  } else if (/fonts\.(googleapis|gstatic)\.com$/.test(url.hostname)) {
    e.respondWith((async () => {
      const cache = await caches.open('fonts');
      const hit = await cache.match(req);
      const net = fetch(req).then(r => { if (r.ok || r.type === 'opaque') cache.put(req, r.clone()); return r; }).catch(() => hit);
      return hit || net;
    })());
  }
});
