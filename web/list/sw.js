// Lets the shopping list page open again with no internet. It covers /list/
// only (the app has its own, /sw.js): the network first, else the stored copy.
// The list itself is after the "#" of the address and never reaches this.
const CACHE = 'sb-list-page';
const FILES = ['./', 'names.js', 'read.js', 'ui.js'];

self.addEventListener('install', (event) => {
  event.waitUntil(caches.open(CACHE).then((c) => c.addAll(
    FILES.map((f) => new Request(f, { cache: 'reload' })))).then(() => self.skipWaiting()));
});
self.addEventListener('activate', (event) => event.waitUntil(self.clients.claim()));

self.addEventListener('fetch', (event) => {
  const url = new URL(event.request.url);
  if (event.request.method !== 'GET' || !url.href.startsWith(self.registration.scope)) return;
  event.respondWith((async () => {
    const cache = await caches.open(CACHE);
    const stored = () => cache.match(event.request, { ignoreSearch: true });
    try {
      const res = await fetch(event.request,
        AbortSignal.timeout ? { signal: AbortSignal.timeout(4000) } : {});
      if (res.ok && !url.search) cache.put(event.request, res.clone());
      return res;
    } catch (_) {
      return (await stored()) || new Response('Offline', { status: 503 });
    }
  })());
});
