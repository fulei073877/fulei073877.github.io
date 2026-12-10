---
title: 导航配置
layout: false
# 全站导航链接在此编辑：改下面任意一行的 name / link，保存后预览自动刷新。
# 新增菜单就复制一行；带 submenu 的项不要写 link（父项链接由模板固定为 javascript:;）。
# _config.fluid.yml 的 navbar.menu 保留作兜底，仅在未找到本文件或 menu 为空时生效。
menu:
  - { key: "home", link: "/", icon: "iconfont icon-home-fill", name: "主页" }
  - { key: "web", link: "/categories/NAS运维/", icon: "iconfont icon-network-fill", name: "NAS运维" }
  - { key: "hardware", link: "/categories/win系统/", icon: "iconfont icon-computer-fill", name: "Windows系统" }
  - { key: "ai", link: "/ai/", icon: "iconfont icon-robot-fill", name: "人工智能" }
  - { key: "media", link: "/suibi/", icon: "iconfont icon-video-fill", name: "随笔" }
  - { key: "archive", link: "/archives/", icon: "iconfont icon-archive-fill", name: "时间轴" }
  - { key: "tag", link: "/tags/", icon: "iconfont icon-tags-fill", name: "标签" }
  - { key: "about", link: "/about/", icon: "iconfont icon-user-fill", name: "关于" }
  - key: "more"
    icon: "iconfont icon-list-fill"
    name: "更多"
    submenu:
      - { key: "links", link: "/links/", name: "友链" }
---
