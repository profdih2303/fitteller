// FitTeller Service Worker
// - App-Seite: immer zuerst frisch aus dem Netz, Cache nur offline (so kommen Updates sofort an)
// - Übrige Dateien: aus dem Cache, im Hintergrund aktualisiert
const VERSION = "8";
const CACHE = "fitteller-v" + VERSION;
const SHELL = ["./", "index.html", "vendor/zxing.min.js", "manifest.webmanifest", "icon-180.png", "icon-192.png", "icon-512.png"];
const DB = "data/products.js";

const fresh = url => new Request(url, { cache: "reload" });

self.addEventListener("install", e => {
  e.waitUntil(caches.open(CACHE).then(async c => {
    await c.addAll(SHELL.map(fresh));
    c.add(fresh(DB)).catch(() => {}); // grosse Datenbank im Hintergrund, blockiert das Update nicht
  }).then(() => self.skipWaiting()));
});

self.addEventListener("activate", e => {
  e.waitUntil((async () => {
    // Nur eigene Caches: unter derselben Adresse laufen noch andere Apps (z. B. Ursului)
    const keys = (await caches.keys()).filter(k => k.startsWith("fitteller-"));
    const c = await caches.open(CACHE);
    // Datenbank aus altem Cache übernehmen, falls der neue sie noch nicht hat (offline weiter nutzbar)
    if (!(await c.match(DB))) for (const k of keys) { if (k === CACHE) continue; const r = await (await caches.open(k)).match(DB); if (r) { await c.put(DB, r); break; } }
    await Promise.all(keys.filter(k => k !== CACHE).map(k => caches.delete(k)));
    await self.clients.claim();
  })());
});

self.addEventListener("message", e => { if (e.data === "skipWaiting") self.skipWaiting(); });

self.addEventListener("fetch", e => {
  const req = e.request, url = new URL(req.url);
  if (req.method !== "GET" || url.origin !== location.origin) return;
  const isPage = req.mode === "navigate" || url.pathname.endsWith("/") || url.pathname.endsWith("/index.html");
  if (isPage) {
    // Netz zuerst (ohne HTTP-Cache), sonst Cache
    e.respondWith((async () => {
      const c = await caches.open(CACHE);
      try {
        const r = await fetch(req, { cache: "no-cache" });
        if (r.ok) c.put("index.html", r.clone());
        return r;
      } catch (err) {
        return (await c.match("index.html")) || (await c.match("./")) || Response.error();
      }
    })());
    return;
  }
  // Rest: Cache zuerst, im Hintergrund frisch holen
  e.respondWith(caches.open(CACHE).then(async c => {
    const hit = await c.match(req, { ignoreSearch: true });
    const net = fetch(req, { cache: "no-cache" }).then(r => { if (r.ok) c.put(req, r.clone()); return r; }).catch(() => hit);
    if (hit) { e.waitUntil(net.then(() => {}, () => {})); return hit; }
    return net;
  }));
});
