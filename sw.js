// Legacy cleanup: unregister this service worker and clear its old cache.
self.addEventListener('install', event => self.skipWaiting());
self.addEventListener('activate', event => {
  event.waitUntil((async () => {
    const names = await caches.keys();
    await Promise.all(names.filter(name => name.toLowerCase().includes('tsn')).map(name => caches.delete(name)));
    await self.registration.unregister();
    const clientsList = await self.clients.matchAll({ type: 'window', includeUncontrolled: true });
    for (const client of clientsList) client.navigate(client.url);
  })());
});
