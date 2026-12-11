---
title: 导航配置
layout: false
# 全站导航链接在此编辑：改下面任意一行的 name / link，保存后预览自动刷新。
# 新增菜单就复制一行；带 submenu 的项不要写 link（父项链接由模板固定为 javascript:;）。
# _config.fluid.yml 的 navbar.menu 保留作兜底，仅在未找到本文件或 menu 为空时生效。
menu:
  # 图标来自主题外链的 iconfont（at.alicdn.com 的 font_1749284），里面只有 33 个图标，
  # 名字必须和字体里完全一致，写错（如 icon-computer-fill）不会报错，只会显示成空白。
  - { key: "home", link: "/", icon: "iconfont icon-home-fill", name: "主页" }
  - { key: "web", link: "/categories/NAS运维/", icon: "iconfont icon-chart", name: "NAS运维" }
  - { key: "hardware", link: "/categories/win系统/", icon: "iconfont icon-category-fill", name: "Windows系统" }
  - { key: "ai", link: "/categories/人工智能/", icon: "iconfont icon-light", name: "人工智能" }
  - { key: "media", link: "/categories/随笔/", icon: "iconfont icon-articles", name: "随笔" }
  - { key: "archive", link: "/archives/", icon: "iconfont icon-clock-fill", name: "时间轴" }
  - { key: "tag", link: "/tags/", icon: "iconfont icon-tags-fill", name: "标签" }
  - { key: "about", link: "/about/", icon: "iconfont icon-user-fill", name: "关于" }
  - key: "more"
    icon: "iconfont icon-list"
    name: "更多"
    submenu:
      - { key: "links", link: "/links/", icon: "iconfont icon-link-fill", name: "友链" }
---
