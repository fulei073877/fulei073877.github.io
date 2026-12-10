/* global hexo */

'use strict';

const fs = require('fs');
const path = require('path');

// 读取 source 下指定 md 页面已渲染的字段，使聚合索引页可由 md 编辑。
// 只挑出页面级字段，避免把 Warehouse 文档的内部属性带进模板。
function mdPageData(locals, source) {
  const list = (locals.pages && locals.pages.data) ? locals.pages.data : [];
  const p = list.find(x => x.source === source);
  if (!p) return {};

  const keys = ['title', 'subtitle', 'content', 'banner_img', 'banner_img_height', 'banner_mask_alpha'];
  const data = {};
  keys.forEach(k => {
    const v = p[k];
    if (v !== undefined && v !== null && v !== '') data[k] = v;
  });
  return data;
}

// generate 404 page
if (!fs.existsSync(path.join(hexo.source_dir, '404.html'))) {
  hexo.extend.generator.register('_404', function(locals) {
    if (this.theme.config.page404.enable !== false) {
      return {
        path  : '404.html',
        data  : locals.theme,
        layout: '404'
      };
    }
  });
}

// generate tags Page
hexo.extend.generator.register('_tags', function(locals) {
  if (this.theme.config.tag.enable !== false) {
    return {
      path  : 'tags/index.html',
      data  : Object.assign({}, locals.theme, mdPageData(locals, 'tags/index.md')),
      layout: 'tags'
    };
  }
});

// generate categories Page
hexo.extend.generator.register('_categories', function(locals) {
  if (this.theme.config.category.enable !== false) {
    return {
      path  : 'categories/index.html',
      data  : Object.assign({}, locals.theme, mdPageData(locals, 'categories/index.md')),
      layout: 'categories'
    };
  }
});

// generate links page
hexo.extend.generator.register('_links', function(locals) {
  if (this.theme.config.links.enable !== false) {
    return {
      path  : 'links/index.html',
      data  : Object.assign({}, locals.theme, mdPageData(locals, 'links/index.md')),
      layout: 'links'
    };
  }
});

// generate index page
hexo.extend.generator.register('index', require('./index-generator'));
