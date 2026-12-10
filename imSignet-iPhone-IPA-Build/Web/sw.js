const cacheName='imSignet-shell-'+self.registration.scope+'-0.8.0';
const shell=['index.html','imSignet.css','imSignet.js','manifest.webmanifest','icon-180.png','icon-192.png','icon-512.png','LICENSE.txt'].map(s=>new URL(s,self.registration.scope).href);
self.addEventListener('install',e=>e.waitUntil(caches.open(cacheName).then(c=>c.addAll(shell))));
self.addEventListener('activate',e=>e.waitUntil((async()=>{for(const k of await caches.keys())if(k.startsWith('imSignet-shell-'+self.registration.scope+'-')&&k!==cacheName)await caches.delete(k);await self.clients.claim()})()));
self.addEventListener('fetch',e=>{if(e.request.method!=='GET')return;const url=new URL(e.request.url);const key=e.request.mode==='navigate'&&url.href===self.registration.scope?shell[0]:url.href;if(!shell.includes(key))return;e.respondWith(caches.open(cacheName).then(async c=>(await c.match(key))||fetch(e.request)));});
