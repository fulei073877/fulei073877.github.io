/* 长代码块自动折叠
 * 超过 24 行或 480px 高的代码块默认收起，底部给一个「展开全部 / 收起」按钮。
 * 只在外层包一个 .code-fold 外壳，不动代码文本：行号、右上角「复制」、深色模式、
 * 横向滚动都保持原样。样式见 source/css/custom.css 末尾同名段落。
 */
(function () {
  var MIN_LINES = 24;
  var MAX_PX = 480;

  /* 行数优先数行号列，没有行号时退回数换行 */
  function countLines(fig) {
    var gutter = fig.querySelectorAll('td.gutter .line');
    if (gutter.length) return gutter.length;

    var pre = fig.querySelector('td.code pre') || fig.querySelector('pre');
    if (!pre) return 0;
    return pre.textContent.replace(/\n+$/, '').split('\n').length;
  }

  function fold(fig, lines) {
    var shell = document.createElement('div');
    shell.className = 'code-fold collapsed';

    var body = document.createElement('div');
    body.className = 'code-fold__body';

    fig.parentNode.insertBefore(shell, fig);
    body.appendChild(fig);
    shell.appendChild(body);

    var btn = document.createElement('button');
    btn.type = 'button';
    btn.className = 'code-fold__btn';
    btn.setAttribute('aria-expanded', 'false');
    btn.innerHTML = '<span class="code-fold__text">展开全部</span>' +
      '<em class="code-fold__count">共 ' + lines + ' 行</em>' +
      '<i class="iconfont icon-arrowdown" aria-hidden="true"></i>';
    shell.appendChild(btn);

    btn.addEventListener('click', function () {
      var collapsed = shell.classList.toggle('collapsed');
      btn.setAttribute('aria-expanded', collapsed ? 'false' : 'true');
      btn.querySelector('.code-fold__text').textContent = collapsed ? '展开全部' : '收起';
      if (collapsed && typeof shell.scrollIntoView === 'function') {
        shell.scrollIntoView({ block: 'nearest', behavior: 'smooth' });
      }
    });
  }

  function run() {
    var blocks = document.querySelectorAll('.markdown-body figure.highlight');
    Array.prototype.forEach.call(blocks, function (fig) {
      var parent = fig.parentNode;
      if (parent && parent.classList && parent.classList.contains('code-fold__body')) return;

      var lines = countLines(fig);
      if (!lines) return;
      if (lines < MIN_LINES && fig.offsetHeight <= MAX_PX) return;

      fold(fig, lines);
    });
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', run);
  } else {
    run();
  }
})();
