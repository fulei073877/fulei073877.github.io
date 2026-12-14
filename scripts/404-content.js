/* global hexo */

'use strict';

/**
 * 给主题自带的 404 页补上正文。
 *
 * 主题的 layout/404.ejs 只做两件事：渲染顶部横幅（标题「页面不存在」）+
 * 用 setTimeout 在 5 秒后跳回首页，<main> 里一个字都没有。
 * 结果就是访问错地址时，屏幕上只有一张头图，随后被弹回首页，
 * 看上去像「根本没有 404 页」。
 *
 * 这里在渲染完成后，把一块正经的 404 卡片塞进 <main> 里：
 * 大号 404、一句解释、回首页 / 站内搜索两个按钮、几个常用入口。
 * 不修改主题源码，主题升级也不会冲突。
 *
 * 自动跳转已在 _config.fluid.yml 的 page404.redirect_delay 里关掉（0）。
 */
hexo.extend.filter.register('after_render:html', function (html, data) {
  if (!data || data.path !== '404.html') return html;

  var block = [
    '',
    '<section class="nf-wrap">',
    '  <div class="nf-card">',
    '    <div class="nf-code">404</div>',
    '    <h2 class="nf-title">这个页面不在了</h2>',
    '    <p class="nf-desc">地址可能被改过、删过，也可能只是手滑打错了一个字母。<br>下面几条路，随便挑一条走。</p>',
    '    <div class="nf-actions">',
    '      <a class="nf-btn nf-btn-primary" href="/">回到首页</a>',
    '      <a class="nf-btn" href="javascript:;" data-toggle="modal" data-target="#modalSearch">搜一下站内</a>',
    '    </div>',
    '    <div class="nf-links">',
    '      <a href="/categories/NAS%E8%BF%90%E7%BB%B4/">NAS运维</a>',
    '      <a href="/categories/win%E7%B3%BB%E7%BB%9F/">Windows系统</a>',
    '      <a href="/categories/%E4%BA%BA%E5%B7%A5%E6%99%BA%E8%83%BD/">人工智能</a>',
    '      <a href="/categories/%E9%9A%8F%E7%AC%94/">随笔</a>',
    '      <a href="/archives/">时间轴</a>',
    '      <a href="/about/">关于</a>',
    '    </div>',
    '  </div>',
    '</section>',
    ''
  ].join('\n');

  return html.replace(/<\/main>/, block + '</main>');
});
