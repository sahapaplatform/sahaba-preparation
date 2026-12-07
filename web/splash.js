(function () {
  var SPLASH_ID = 'sahaba-loading';
  var TIMEOUT_MS = 15000;
  var hidden = false;

  function splash() { return document.getElementById(SPLASH_ID); }

  // Remember how this page was loaded. A reload has to come back to the screen
  // the user was on, even when the browser reloads the address the tab first
  // opened instead of the one showing.
  try {
    var nav = performance.getEntriesByType && performance.getEntriesByType('navigation')[0];
    sessionStorage.setItem('sahaba.load', nav && nav.type === 'reload' ? 'reload' : 'open');
  } catch (e) {}

  // A service worker from an older build can serve stale files. Clear it once so
  // the browser always gets the current build.
  function clearOldServiceWorker() {
    try {
      if ('serviceWorker' in navigator) {
        navigator.serviceWorker.getRegistrations().then(function (rs) {
          rs.forEach(function (r) { r.unregister(); });
        }).catch(function () {});
      }
      if (window.caches && caches.keys) {
        caches.keys().then(function (keys) {
          keys.forEach(function (k) { caches.delete(k); });
        }).catch(function () {});
      }
    } catch (e) {}
  }
  // Clear the old broken service worker ONCE ever; after that Flutter's own
  // worker stays registered and caches the app, so repeat loads are fast.
  try {
    if (!localStorage.getItem('sahaba.swcleared.v2')) {
      localStorage.setItem('sahaba.swcleared.v2', '1');
      clearOldServiceWorker();
    }
  } catch (e) {
    clearOldServiceWorker();
  }

  function appMounted() {
    return !!document.querySelector('flt-glass-pane, flutter-view');
  }

  function hide() {
    if (hidden) return;
    hidden = true;
    var e = splash();
    if (e && e.parentNode) e.parentNode.removeChild(e);
  }

  function showError() {
    if (hidden) return;
    var e = splash();
    if (!e) return;
    e.style.pointerEvents = 'auto';
    while (e.firstChild) e.removeChild(e.firstChild);

    var box = document.createElement('div');
    box.style.cssText = 'max-width:320px;padding:0 24px;text-align:center;direction:rtl';

    var title = document.createElement('div');
    title.textContent = 'الصفحة مش راضية تفتح';
    title.style.cssText = 'font-size:18px;font-weight:600;color:#333;margin-bottom:10px';

    var msg = document.createElement('div');
    msg.textContent = 'اتأكد إن النت شغال وجرب تاني.';
    msg.style.cssText = 'font-size:14px;color:#666;line-height:1.6;margin-bottom:18px';

    var btn = document.createElement('button');
    btn.textContent = 'إعادة المحاولة';
    btn.style.cssText = 'background:#0f6944;color:#fff;border:0;border-radius:8px;padding:12px 28px;font-size:15px;font-family:inherit;cursor:pointer';
    btn.onclick = function () { location.reload(); };

    box.appendChild(title);
    box.appendChild(msg);
    box.appendChild(btn);
    e.appendChild(box);
  }

  // Optional: open /?a11y=1 (or an automated browser) to switch Flutter's accessibility tree on without a click.
  if (/[?&]a11y=1/.test(location.search) || navigator.webdriver) {
    var tries = 0, iv = setInterval(function () {
      var p = document.querySelector('flt-semantics-placeholder');
      if (p) { p.click(); clearInterval(iv); } else if (++tries > 240) clearInterval(iv);
    }, 500);
  }

  var o = splash();
  if (o) o.style.pointerEvents = 'none';

  window.addEventListener('flutter-first-frame', hide);
  new MutationObserver(function () {
    if (appMounted()) setTimeout(hide, 1200);
  }).observe(document.documentElement, { childList: true, subtree: true });

  setTimeout(function () {
    if (!hidden && appMounted()) hide();
  }, 20000);

  // If the app has not mounted after 15s, say so instead of spinning forever.
  setTimeout(function () {
    if (!hidden && !appMounted()) showError();
  }, TIMEOUT_MS);
})();
