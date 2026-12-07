(() => {
  'use strict';
  const key = 'hukuk-update-pending';
  const pageVersion = document.querySelector('meta[name="app-build"]')?.content;
  // Zorunlu güncellemeden sonra service worker sayfayı ?guncellendi=<sürüm>
  // ile açar: işaret Flutter başlamadan adresten silinir, kart gösterilir.
  let forced = false;
  try {
    const url = new URL(location.href);
    if (url.searchParams.has('guncellendi')) {
      forced = url.searchParams.get('guncellendi') === pageVersion;
      url.searchParams.delete('guncellendi');
      history.replaceState(history.state, '', url.href);
    }
  } catch (_) { /* Adres değiştirilemezse kart gösterilmez. */ }
  const saved = (value) => {
    try {
      if (value === undefined) return sessionStorage.getItem(key);
      if (value === null) sessionStorage.removeItem(key);
      else sessionStorage.setItem(key, value);
    } catch (_) { /* Updating also works when storage is unavailable. */ }
  };
  function ask(worker, question, wait = 4000) {
    return new Promise((resolve, reject) => {
      const channel = new MessageChannel();
      const timer = setTimeout(() => { channel.port1.close(); reject(new Error('Sürüm yanıtı alınamadı')); }, wait);
      channel.port1.onmessage = (event) => {
        clearTimeout(timer); channel.port1.close(); resolve(event.data);
      };
      worker.postMessage(question, [channel.port2]);
    });
  }
  const versionOf = (worker) => ask(worker, 'getVersion');
  // Zorunlu sürüm kendisi devreye girer: ona "Şimdi güncelle" kartı gösterilmez.
  // (Eski service worker'lar bu soruyu bilmez; yanıt gelmezse normal sürüm.)
  const isForced = (worker) => ask(worker, 'getForce', 1500).then((v) => v === true, () => false);
  // Ayarlardaki "Güncellemeleri denetle" düğmesi (lib/core/services/update_bridge).
  window.hukukCheckUpdate = async () => 'unavailable';
  window.addEventListener('flutter-first-frame', async () => {
    document.getElementById('loading')?.remove();
    if (!('serviceWorker' in navigator)) return;
    const sw = navigator.serviceWorker;
    let applying = false, reloading = false, target = null, timer;
    function reloadWhenReady() {
      if (!applying || reloading || sw.controller !== target) return;
      reloading = true;
      clearTimeout(timer);
      window.location.reload();
    }
    sw.addEventListener('controllerchange', reloadWhenReady);
    // Kullanıcı dokunmadan yeni sürüm devreye girdiyse (zorunlu güncelleme ya
    // da başka sekmede "Şimdi güncelle"): sayfa kendini yeni sürümle açar.
    // İlk kurulumda (önceden service worker yoksa) yeniden yüklenmez.
    const hadController = Boolean(sw.controller);
    sw.addEventListener('controllerchange', async () => {
      if (applying || reloading || !hadController || !sw.controller) return;
      reloading = true;
      let version = '';
      try { version = await versionOf(sw.controller); } catch (_) {}
      if (version === pageVersion) { reloading = false; return; }
      const url = new URL(location.href);
      if (version) url.searchParams.set('guncellendi', version);
      location.replace(url.href);
    });
    function notice(title, detail, success = false) {
      document.getElementById('update-app')?.remove();
      const card = document.createElement('section');
      card.id = 'update-app';
      card.className = success ? 'update-card success' : 'update-card';
      card.setAttribute('role', 'status');
      card.setAttribute('aria-live', 'polite');
      const icon = document.createElement('span');
      icon.className = 'update-icon'; icon.textContent = success ? '✓' : '↗';
      icon.setAttribute('aria-hidden', 'true');
      const copy = document.createElement('div'); copy.className = 'update-copy';
      const heading = document.createElement('strong'); heading.textContent = title;
      const description = document.createElement('p'); description.textContent = detail;
      copy.append(heading, description); card.append(icon, copy); document.body.appendChild(card);
      return {card, heading, description};
    }
    try {
      if (forced) {
        const {card} = notice('Güncelleme tamamlandı!', 'En yeni sürüm hazır. Keyfini çıkar ✨', true);
        setTimeout(() => card.remove(), 6000);
      }
      if (saved() && sw.controller) {
        const activeVersion = await versionOf(sw.controller).catch(() => null);
        if (activeVersion === pageVersion && saved() === pageVersion) {
          saved(null);
          const {card} = notice('Güncelleme tamamlandı!', 'En yeni sürüm hazır. Keyfini çıkar ✨', true);
          setTimeout(() => card.remove(), 6000);
        }
      }
      const reg = await sw.register('flutter_service_worker.js', {updateViaCache: 'none'});
      async function offerUpdate() {
        if (!reg.waiting || !sw.controller || applying) return;
        if (await isForced(reg.waiting)) return;
        if (!reg.waiting || applying) return;
        const {card, heading, description} = notice('Yeni bir şeyler var ✨', 'Yeni sürüm hazır. Hazır olduğunda güncelle.');
        const button = document.createElement('button'); button.textContent = 'Şimdi güncelle';
        card.appendChild(button);
        button.onclick = async () => {
          if (applying) return;
          target = reg.waiting;
          if (!target) { card.remove(); return; }
          applying = true; button.disabled = true;
          card.classList.add('applying'); button.textContent = 'Güncelleniyor…';
          heading.textContent = 'Son dokunuşlar yapılıyor';
          description.textContent = 'Uygulama birazdan yeniden açılacak.';
          try {
            const version = await versionOf(target);
            saved(version);
            timer = setTimeout(() => {
              if (reloading) return;
              applying = false; saved(null); card.classList.remove('applying');
              heading.textContent = 'Güncelleme tamamlanamadı';
              description.textContent = 'Tekrar deneyebilirsin.';
              button.disabled = false; button.textContent = 'Tekrar dene';
            }, 20000);
            target.postMessage('skipWaiting');
            reloadWhenReady();
          } catch (_) {
            applying = false; saved(null); card.classList.remove('applying');
            heading.textContent = 'Güncellemeye ulaşılamadı';
            description.textContent = 'Biraz sonra tekrar dene.';
            button.disabled = false; button.textContent = 'Tekrar dene';
          }
        };
      }
      offerUpdate();
      // Elle denetim: yeni sürüm varsa indirilmesi beklenir ve hemen uygulanır.
      window.hukukCheckUpdate = async () => {
        if (applying) return 'updating';
        try { await reg.update(); } catch (_) { return 'offline'; }
        const worker = reg.installing;
        if (worker && worker.state !== 'installed') {
          await new Promise((resolve) => {
            const timer = setTimeout(resolve, 60000);
            worker.addEventListener('statechange', () => {
              if (worker.state === 'installed' || worker.state === 'redundant') { clearTimeout(timer); resolve(); }
            });
          });
        }
        if (!reg.waiting || !sw.controller) return reg.installing ? 'offline' : 'latest';
        await offerUpdate();
        document.querySelector('#update-app button')?.click();
        return 'updating';
      };
      function watch(worker) {
        worker?.addEventListener('statechange', () => {
          if (worker.state === 'installed') offerUpdate();
        });
      }
      watch(reg.installing);
      reg.addEventListener('updatefound', () => watch(reg.installing));
      document.addEventListener('visibilitychange', () => {
        if (!document.hidden && !applying) reg.update().catch(() => {});
      });
    } catch (error) { console.warn('[PWA]', error); }
  }, {once: true});
})();
