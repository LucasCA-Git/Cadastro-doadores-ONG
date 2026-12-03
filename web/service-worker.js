const scope = new URL(self.registration.scope);
const version = new URL(self.location.href).searchParams.get('version');
const cachePrefix = `santo-angelus:${scope.pathname}:`;
const cacheName = `${cachePrefix}${version}`;
const indexUrl = new URL('index.html', scope);

self.addEventListener('install', (event) => {
  event.waitUntil(precache());
});

async function precache() {
  const response = await fetch(new URL('precache_manifest.json', scope), {
    cache: 'no-store',
  });
  if (!response.ok) throw new Error('Manifesto de arquivos indisponível.');

  const payload = await response.arrayBuffer();
  const digest = await crypto.subtle.digest('SHA-256', payload);
  const manifestVersion = Array.from(new Uint8Array(digest), (byte) =>
    byte.toString(16).padStart(2, '0'),
  ).join('');
  if (manifestVersion !== version) {
    throw new Error('A publicação mudou durante o download.');
  }

  const { entries } = JSON.parse(new TextDecoder().decode(payload));
  const requests = entries.map(({ url }) =>
    new Request(new URL(url, scope), { cache: 'reload' }),
  );
  const cache = await caches.open(cacheName);
  await cache.addAll(requests);
}

self.addEventListener('activate', (event) => {
  event.waitUntil((async () => {
    const installed = await caches.keys();
    await Promise.all(installed
      .filter((name) => name.startsWith(cachePrefix) && name !== cacheName)
      .map((name) => caches.delete(name)));
    await self.clients.claim();
  })());
});

self.addEventListener('fetch', (event) => {
  const { request } = event;
  const url = new URL(request.url);
  if (request.method !== 'GET' ||
      url.origin !== scope.origin ||
      !url.pathname.startsWith(scope.pathname) ||
      url.pathname === new URL('precache_manifest.json', scope).pathname) {
    return;
  }

  const opensApp = request.mode === 'navigate' &&
    (url.pathname === scope.pathname || url.pathname === indexUrl.pathname);

  event.respondWith((async () => {
    const cache = await caches.open(cacheName);
    return (await cache.match(opensApp ? indexUrl : request)) ?? fetch(request);
  })());
});
