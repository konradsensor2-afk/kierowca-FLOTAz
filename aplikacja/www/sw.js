const C = "sf-kierowca-v1";
self.addEventListener("install", e => { e.waitUntil(caches.open(C).then(c => Promise.all(["./index.html", "./manifest-kierowca.json", "./ikony/ikona-192.png"].map(f => c.add(f).catch(() => {}))))); self.skipWaiting(); });
self.addEventListener("activate", e => { e.waitUntil(caches.keys().then(k => Promise.all(k.filter(x => x.startsWith("sf-kierowca") && x !== C).map(x => caches.delete(x))))); self.clients.claim(); });
self.addEventListener("fetch", e => { const u = new URL(e.request.url); if (e.request.method === "GET" && u.origin === location.origin && (u.pathname.endsWith("index.html")||u.pathname.endsWith("/"))) e.respondWith(fetch(e.request).catch(() => caches.match("./index.html"))); });
