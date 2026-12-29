/* 下载卡片交互：复制提取码 / 复制分享文案
 * 结构由「新建文章.ps1」生成，样式在 source/css/custom.css 的 .dl-card 段
 * 用事件委托挂在 document 上，一页多张卡片也只绑一次；
 * 加密文章解密后是 innerHTML 回填，页面脚本不执行，但这里绑在 document 上，
 * 所以解密后按钮照样能点
 */
(function () {
  if (window.__dlCardInit) return;
  window.__dlCardInit = true;

  function flash(btn, text) {
    var old = btn.textContent;
    btn.textContent = text;
    clearTimeout(btn.__dlTimer);
    btn.__dlTimer = setTimeout(function () { btn.textContent = old; }, 1200);
  }

  function fallbackCopy(text) {
    var ta = document.createElement('textarea');
    ta.value = text;
    ta.style.position = 'fixed';
    ta.style.top = '-9999px';
    ta.style.opacity = '0';
    document.body.appendChild(ta);
    ta.select();
    var ok = false;
    try { ok = document.execCommand('copy'); } catch (e) { ok = false; }
    document.body.removeChild(ta);
    return ok;
  }

  function copy(text, btn) {
    function done() { flash(btn, '已复制'); }
    if (!text) { flash(btn, '没内容'); return; }
    if (navigator.clipboard && window.isSecureContext) {
      navigator.clipboard.writeText(text).then(done, function () {
        if (fallbackCopy(text)) { done(); } else { flash(btn, '请手动复制'); }
      });
    } else {
      if (fallbackCopy(text)) { done(); } else { flash(btn, '请手动复制'); }
    }
  }

  document.addEventListener('click', function (e) {
    var btn = e.target.closest ? e.target.closest('.dl-card__copy') : null;
    if (!btn) return;
    copy(btn.getAttribute('data-copy') || '', btn);
  });
})();
