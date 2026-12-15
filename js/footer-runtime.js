/* ------------------------------------------------------------------
 * 页脚站点运行信息栏（仿截图风格）
 * 由 _config.fluid.yml 的 custom_js 加载，零改动主题源码、零覆盖页脚原有内容。
 *
 * 可调参数：SITE_BIRTH —— 站点建站时间。
 * 当前为 2026-12-09 00:00:00（GMT+8），即用户指定的「苟活时间从今天开始计算」。
 * 如需改为其他日期或从具体时刻起算，修改下方这一个时间戳即可。
 * ------------------------------------------------------------------ */
(function () {
  'use strict';

  var SITE_BIRTH = new Date('2026-12-09T00:00:00+08:00').getTime();
  // 显示开关：由「博客工作台 → 设置 → 页脚设置」写回，false 时整条信息栏都不渲染
  var RUN_ENABLED = true;
  var SHICHEN = ['子', '丑', '寅', '卯', '辰', '巳', '午', '未', '申', '酉', '戌', '亥'];

  function pad2(n) { return n < 10 ? '0' + n : String(n); }

  // 23:00-00:59 为子时，其后每两小时一个时辰
  function currentShichen(d) {
    return SHICHEN[Math.floor(((d.getHours() + 1) % 24) / 2)] + '时';
  }

  function loadCost() {
    var p = window.performance;
    if (p && p.timing && p.timing.loadEventEnd > 0 && p.timing.navigationStart > 0) {
      return p.timing.loadEventEnd - p.timing.navigationStart;
    }
    if (p && typeof p.now === 'function') return p.now();
    return 0;
  }

  function build() {
    var bar = document.createElement('div');
    bar.className = 'site-runtime';
    bar.id = 'site-runtime';
    bar.innerHTML = [
      '<div class="rt-row">',
      '  <span class="rt-ico">\uD83D\uDC9A</span>',
      '  <span class="rt-label">本站已苟活</span>',
      '  <span class="rt-box" id="rt-d">0</span><span class="rt-hl">天</span>',
      '  <span class="rt-box" id="rt-h">00</span><span class="rt-hl">时</span>',
      '  <span class="rt-box" id="rt-m">00</span><span class="rt-hl">分</span>',
      '  <span class="rt-box" id="rt-s">00</span><span class="rt-hl">秒</span>',
      '</div>',
      '<div class="rt-row">',
      '  <span class="rt-ico">\uD83D\uDD50</span>',
      '  <span class="rt-label">当前时辰：</span>',
      '  <span class="rt-box" id="rt-sc">--</span>',
      '  <span class="rt-ico rt-gap">\u26A1</span>',
      '  <span class="rt-label">载入耗时：</span>',
      '  <span class="rt-box" id="rt-load">-- ms</span>',
      '</div>'
    ].join('');
    return bar;
  }

  function mount() {
    if (!RUN_ENABLED) return;
    var footer = document.querySelector('.footer-inner');
    if (!footer || document.getElementById('site-runtime')) return;

    footer.appendChild(build());

    var dEl = document.getElementById('rt-d');
    var hEl = document.getElementById('rt-h');
    var mEl = document.getElementById('rt-m');
    var sEl = document.getElementById('rt-s');
    var scEl = document.getElementById('rt-sc');
    var ldEl = document.getElementById('rt-load');

    function tick() {
      var now = new Date();
      var sec = Math.floor(Math.max(0, now.getTime() - SITE_BIRTH) / 1000);
      dEl.textContent = Math.floor(sec / 86400);
      hEl.textContent = pad2(Math.floor(sec % 86400 / 3600));
      mEl.textContent = pad2(Math.floor(sec % 3600 / 60));
      sEl.textContent = pad2(sec % 60);
      scEl.textContent = currentShichen(now);
    }
    tick();
    setInterval(tick, 1000);

    function setLoad() { ldEl.textContent = loadCost().toFixed(2) + ' ms'; }
    // 先给即时值避免留白，load 完成后用精确值覆盖
    if (window.performance && typeof window.performance.now === 'function') {
      ldEl.textContent = window.performance.now().toFixed(2) + ' ms';
    }
    if (document.readyState === 'complete') setLoad();
    else window.addEventListener('load', setLoad);
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', mount);
  } else {
    mount();
  }
})();
