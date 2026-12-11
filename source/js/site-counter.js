/* ------------------------------------------------------------------
 * 页脚访问量统计（总访问量 / 今日访问量）
 * 由 themes/fluid/layout/_partials/footer/statistics.ejs 在
 * footer.statistics.source === 'custom' 时加载。
 *
 * 计数后端：abacus.jasoncameron.dev 的计数接口
 *   - 每次页面加载向 NS/total 和 NS/d<日期> 各 +1
 *   - 日期按 Asia/Shanghai 计算，跨零点自然换新的当日计数
 *   - 接口异常时隐藏数字，宁可留白也不显示 0 或错误值
 *
 * 想换成自建接口，只改下面 API 和 NS 两行，并把 load() 里的
 * 请求地址改成自己的（返回 {"value": 数字} 即可）。
 * ------------------------------------------------------------------ */
(function () {
  'use strict';

  var API = 'https://abacus.jasoncameron.dev';
  var NS = 'blog073877';

  // 本地预览 / 无痕调试不计数，避免自己把自己刷高
  var host = location.hostname;
  if (host === 'localhost' || host === '127.0.0.1' || host === '' || navigator.webdriver) return;

  function todayKey() {
    var d = new Date();
    var y = d.getFullYear();
    var m = d.getMonth() + 1;
    var day = d.getDate();
    // 浏览器本地时区若不是东八区，换算到北京时间
    var offset = -d.getTimezoneOffset() / 60;
    if (offset !== 8) {
      var t = new Date(d.getTime() + (8 - offset) * 3600000);
      y = t.getFullYear();
      m = t.getMonth() + 1;
      day = t.getDate();
    }
    return 'd' + y + '-' + (m < 10 ? '0' + m : m) + '-' + (day < 10 ? '0' + day : day);
  }

  function hit(key) {
    return fetch(API + '/hit/' + NS + '/' + key, { cache: 'no-store' })
      .then(function (r) {
        if (!r.ok) throw new Error('HTTP ' + r.status);
        return r.json();
      })
      .then(function (data) {
        var v = Number(data && data.value);
        if (!isFinite(v) || v < 0) throw new Error('bad value');
        return v;
      });
  }

  function paint(id, containerId, value) {
    var el = document.getElementById(id);
    var box = document.getElementById(containerId);
    if (!el || !box) return;
    el.textContent = String(value).replace(/\B(?=(\d{3})+(?!\d))/g, ',');
    box.style.display = '';
  }

  // 上次成功拿到的值本地留一份：接口临时不通时先显示旧值，不留白也不显示 0
  function cached(key) {
    try {
      var v = localStorage.getItem('hits:' + key);
      return v === null ? null : Number(v);
    } catch (e) { return null; }
  }
  function remember(key, value) {
    try { localStorage.setItem('hits:' + key, String(value)); } catch (e) { /* 无痕模式忽略 */ }
  }

  function load() {
    var day = todayKey();

    hit('total').then(function (v) {
      remember('total', v);
      paint('site-pv', 'site-pv-container', v);
    }).catch(function () {
      var v = cached('total');
      if (v !== null) paint('site-pv', 'site-pv-container', v);
    });

    hit(day).then(function (v) {
      remember(day, v);
      paint('site-today', 'site-today-container', v);
    }).catch(function () {
      var v = cached(day);
      if (v !== null) paint('site-today', 'site-today-container', v);
    });
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', load);
  } else {
    load();
  }
})();