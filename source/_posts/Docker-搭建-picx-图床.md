---
title: 用 Docker 搭一个拾光图床
date: 2026-12-10 13:00:00
updated: 2026-12-21 10:00:00
index_img: /文章配图/Docker-搭建-picx-图床/02-上传页.png
tags:
  - Docker
  - 图床
  - 拾光图床
  - GitHub
  - Hexo
categories:
  - NAS运维
keywords: 拾光图床,Docker 图床,GitHub 图床,jsDelivr,PicX 二次开发,自建图床
description: 把 PicX 改成自己的「拾光图床」之后，登录方式、功能和部署都换了样：一条 docker compose 起站点，图片照旧进自己的 GitHub 仓库，工具链和入口这回都是自己的。
---

## 先说结论

这篇最早写的是原版 PicX。现在跑在网上的是我二次开发过的版本——「拾光图床」，仓库、登录方式、功能都换了一轮，所以整篇按现在的程序重写了一遍，协议上仍归在 AGPL-3.0 那条线上（基于 PicX 改的，仓库里保留了许可证）。

不管哪个版本，底层逻辑没变：图片不落在你的服务器上，而是通过 GitHub API 提交进你自己的仓库，再由 CDN 对外出图。

所以"用 Docker 自建图床"这件事，自建的其实只是一个**纯前端静态页面**——一个负责把图片推给 GitHub API 的界面。真正存图的地方从头到尾都是 GitHub。想明白这一点，后面很多纠结就都没了。

我的结论比上一版稍微变了点：**如果只是要个图床，不用自建**，官方在线版或者我这边现成的 `img.073877.xyz` 打开就能用，数据和你的服务器没有半点关系。自建真正值钱的是"入口归自己"——能改界面、能塞自己的工具、能绑自己的域名和 CDN、还能顺手给别的项目当图源。下面先把流程走完，再说这件事。

## 它是怎么跑起来的

一次上传的完整链路大概是：

1. 浏览器打开站点，填入自己的 GitHub Token；
2. 把截图拖进去，或 `Ctrl+V` 粘贴，`Ctrl+S` 上传；
3. 前端拿 Token 直接调 `api.github.com`，把图片以 base64 写进仓库的某个路径；
4. 按你选的链接规则拼出一个地址，自动复制到剪贴板；
5. 你把链接粘进 Markdown，读者访问时由 CDN 出图。

注意第 3 步：**请求是从浏览器直接发往 GitHub 的，不经过你的服务器。** 所以服务器只要能把静态文件吐出来就行，1 核 512M 都算浪费。

这也是它和兰空、七牛那种传统图床最大的区别：那些是真在存文件，这个只是帮你调 API。

## 和原版的差别

如果以前装过原版 PicX，这几处会明显不一样：

- **登录只剩 Token**：OAuth 相关代码、配置、文档全部删掉了，页面上不再有会跳到官方站的按钮；
- **仓库名换成 `shiguang-images-hosting`**：一键配置自动建库建分支，不再开放自选；
- **多了八个本地工具**：压缩、转换、裁剪、九宫格、打码、水印、Base64、Markdown 转图片；
- **链接规则多一条「拾光 CDN」**：`cdn.073877.xyz` 自建加速，规则可以自己改；
- **上传能扛批量**：前端分批提交，选几百张也不会把页面卡死，上传页还能直接新建 / 删除目录。

## Docker 部署

仓库里带了 `Dockerfile` 和 `docker-compose.yml`，不用自己写：

```bash
git clone https://github.com/fulei073877/fulei-image-hosting.git
cd fulei-image-hosting
docker compose up -d --build
```

跑完访问 `http://服务器IP:8080`，看到登录页就成了。compose 文件本身很短：

```yaml
services:
  fulei-web:
    build:
      context: .
      dockerfile: Dockerfile
    image: fulei-image-hosting:latest
    container_name: fulei-web
    ports:
      - "8080:80"
    restart: unless-stopped
```

镜像分两段构建：先在 `node:22-alpine` 里 `pnpm install` + `pnpm build`，再把 `dist/` 整个拷进 `nginx:1.27-alpine`。所以最终镜像里没有 Node，只有 Nginx 和一堆静态文件，几十 MB 的量级。

两个常改的地方：

- **换端口**：改 compose 里的 `8080:80`；
- **换仓库 / 图片域名**：改 `.env.production` 再重新 `up -d --build`，因为前端变量是构建时打进去的，改文件不重建不会生效。

| 变量 | 作用 |
| --- | --- |
| `VITE_PROJECT_REPO` | 站点里「给项目点 Star」指向的仓库，填自己的 fork |
| `VITE_PAGES_DOMAIN` | 图片链接用的 Pages 域名，留空就用 `{{owner}}.github.io`，绑了自定义域就填这里 |
| `VITE_USE_PWA` | 是否生成并注册 Service Worker，生产环境默认开 |

路由是 hash 模式（`/#/upload`），Nginx 的 `try_files` 只是兜底，部署在任何静态托管上都不需要额外配重写规则。

### 不想用 Docker 也行

产物就是 `dist/` 一个目录，扔哪都能跑。仓库里已经给几条常见路线备好了配置：

- **腾讯云 EdgeOne**：仓库自带 `edgeone.json`，走 Makers 导入 Git 仓库时构建参数会被它覆盖（`HUSKY=0 pnpm install`、`pnpm build`、输出 `dist`、Node 22.11.0），push 自动部署；也可以像我这样，Actions 构建完发布到 Pages / 对象存储，再在前面挂一层 EdgeOne 加速——产物都是同一份 `dist/`。
- **Cloudflare Pages**：`wrangler.toml` + `public/_headers`（入口页和 `sw.js` 不缓存、`/assets/*` 长缓存）。
- **阿里云 OSS 静态托管**：`scripts/deploy-oss.sh` 走 ossutil 增量上传，顺手给 `index.html`、`sw.js` 打 `no-cache`。
- **GitHub Actions → gh-pages**：仓库自带的 `deploy.yml`，push 即构建发布。

### 一定要套 HTTPS

不只是"看起来正规"。两个硬原因：

- 你的 GitHub Token 存在浏览器本地存储里，纯 HTTP 传输等于明文过网；
- 浏览器的剪贴板读写 API 只在安全上下文（HTTPS / localhost）下可用，没有 HTTPS，"上传后自动复制链接"这条会直接失效。

Nginx 反代加一段就行，证书用 certbot 签：

```nginx
server {
    listen 443 ssl http2;
    server_name pic.example.com;

    ssl_certificate     /etc/letsencrypt/live/pic.example.com/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/pic.example.com/privkey.pem;

    location / {
        proxy_pass http://127.0.0.1:8080;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
    }
}
```

## 第一次使用

### 只剩 Token 一条路

原版 PicX 页面上那个"GitHub OAuth 授权登录"对自建站来说是废的——点下去会跳到官方站点，登录完回来的还是 `picx.xpoet.cn`，跟你这台机器没关系。因为 OAuth 那套 GitHub App 是原作者注册的，`client_id` 写死在构建产物里。

我这版干脆把这套东西删干净了：相关代码、配置、部署脚本、文档说明全部移除，登录页上只有 Token 输入框。少一个会误导人的按钮，也省得每次都要解释"为什么点了没反应"。

![登录页只剩一个 Token 输入框](/文章配图/Docker-搭建-picx-图床/01-登录页只剩Token.png)

### 生成一个最小权限的 Token

打开 <https://github.com/settings/tokens/new>，classic token 只勾 `repo` 这一整块，`admin:org`、`delete_repo` 都不要勾。

有效期建议 90 天，到期重新生成一次。那串 Token 只显示一次，关掉页面就再也看不到了。

如果想更保守，用 Fine-grained token，权限收到单个仓库的 **Contents 读写**，另外建仓库还要 **Administration 读写**。

### 一键配置

把 Token 粘进登录框回车，进入「图床配置」，点「一键配置」，它会替你做完三件事：

- 在你的账号下创建仓库 `shiguang-images-hosting`；
- 建分支 `master`；
- 把仓库、分支、目录写进图床配置，然后直接进上传页。

不支持自由选择仓库和分支，统一用内置的这套——上一版允许自选，结果就是配置漂移、文档跟不上，干脆锁死。

### 上传

拖拽、`Ctrl+V` 粘贴、或者点选文件都行，`Ctrl+S` 上传，每张图的进度和结果就显示在卡片上。

![上传页：左边一列是图床和八个图片工具](/文章配图/Docker-搭建-picx-图床/02-上传页.png)

几个实用的开关：

- **上传前自动压缩**：默认开，建议留着。每传一张图就是一次 commit，不压的话仓库历史和体积都涨得很快；
- **文件名哈希化**：避开中文名、重名，也防止路径里出现空格；
- **多级目录**：按年月分，比如 `2026/12/`，以后翻图舒服；
- **目录管理**：上传页可以直接新建、删除目录，不用跑去 GitHub 网页点。

批量也没问题。前端是分批提交的，一次选两三百张不会像早期那样把页面直接卡崩。

### 链接规则

「图床设置」里可以换链接格式（Markdown / HTML / BBCode）和 CDN 线路，写 Hexo 用 Markdown 最省事。

| 线路 | 形如 | 说明 |
| --- | --- | --- |
| GitHub Pages | `https://{{owner}}.github.io/{{repo}}/{{path}}` | 绑了自定义域就在 `.env` 里配 `VITE_PAGES_DOMAIN` |
| GitHub raw | `https://github.com/{{owner}}/{{repo}}/raw/{{branch}}/{{path}}` | 最稳，但国内速度一般 |
| 拾光 CDN | `https://cdn.073877.xyz/{{owner}}/{{repo}}/{{branch}}/{{path}}` | 我自建的加速域，规则可以自己改 |
| jsDelivr | `https://cdn.jsdelivr.net/gh/{{owner}}/{{repo}}@{{branch}}/{{path}}` | 国内访问首推 |

换规则只影响之后复制的链接，已经贴出去的旧链接不会跟着变。

## 顺手带的工具箱

这版比原版多出来的部分是八个图片工具，都在同一个站点里：

图片压缩、格式转换、图片裁剪、九宫格切图、图片打码、图片水印、Base64 互转、Markdown 转图片。

它们全部在浏览器本地用 Canvas 处理，图片不会发到任何服务器，也不写 GitHub 仓库、不占 CDN 流量。只有你主动去「上传图片」页，才会产生一次 commit。

![图片水印：文字、字号、颜色、透明度都是拖一拖就调](/文章配图/Docker-搭建-picx-图床/03-图片水印.png)

另外还有：管理页可以按目录翻图、勾选多张批量删除或批量复制链接；整个站点是 PWA，能在手机上装成一个 App；简繁英三套文案；亮暗主题默认跟着系统走，也能手动切。

![手机端：侧栏收成一列图标，压缩、转换这些照样能点](/文章配图/Docker-搭建-picx-图床/04-手机端压缩.png)

## 自建的几个坑

**1. 私有仓库不能用。** CDN 是匿名抓取的，仓库设成 private 之后链接全部 404。这个仓库必须 public。

**2. 换域名等于重新配置。** 配置（含 Token）存在浏览器本地存储里，按域名隔离。你从 `IP:8080` 换成 `pic.example.com`，得重新填一遍 Token。

**3. 国内网络直接决定体验上限。** 上传时浏览器要连 `api.github.com`，看图时读者要连 CDN。这两条路任何一条不通，页面就会卡在上传中或者一片空白。这和"自建"没关系，是方案本身的天花板。

**4. 仓库不是无限大。** GitHub 对仓库体积和单文件大小都有上限（单文件超过 100MB 会直接被拒），jsDelivr 对单文件也有限制。几 MB 的原图偶尔能过，十几张堆下来就会开始出现打不开的图。所以这玩意儿适合放博客插图、截图、表情包，不适合当相册。

**5. 更新不生效，多半是缓存。** 站点是 PWA，早期版本的 Service Worker 会把入口页一起缓存下来，手机端一直开着标签页、站内又是 hash 路由不触发跳转，就容易长时间停在旧版本上——表现是"样式怎么改都不对"。现在这版把入口页从预缓存里拿掉了，还会在打开页面和切回前台时主动查一次更新，拿到新版本自动刷新。真碰上顽固的，清一次站点数据就好。

**6. 大图上传要有心理准备。** 图片是以 base64 走 GitHub API 的，单张几十 MB 的原图传输和解码都慢，浏览器也会明显发烫。传之前先用工具箱压一遍，体验差别很大。

## 所以要自建吗

我的答案还是偏向"不必"——**数据不在你的服务器上，自建提供不了任何数据层面的安全感。** Token 在你手上、仓库在你账号下，官方站和你的站拿到的东西完全一样。

值得自建的是这三种情况：

- 你想改界面、加自己的工具（我加那八个工具就是因为每次修图都要开一堆网页）；
- 你有个闲置的小机器和一个配好 HTTPS 的域名，顺手挂上去当入口；
- 你想让这个图床顺便给别的项目供图——我的接口站就是从仓库的 `PC/`、`phone/` 两个目录里随机抽图当壁纸的，等于同一份素材两处用。

如果只是想给博客找个图床，直接用现成的在线版就行，连部署都省了。

## 顺带说个更顺手的方案

写完博客的人最后往往不是嫌图床不够，而是嫌"截图 → 打开网页 → 上传 → 复制链接 → 粘贴"这一串动作太碎。

网页版已经算短的了（粘贴 + `Ctrl+S`），但如果你的编辑器是 Typora 或 VS Code，配 **PicGo + GitHub 图床**插件，可以做到截图后直接 `Ctrl+V` 进正文，链接自动替换。代价是要装在本机、配置略繁琐。两套我都用：临时传几张图开网页，长文批量配图用 PicGo。

至于这台 Docker 容器，就让它在那儿待着吧——反正它也没占什么资源。

## 参考

- 拾光图床（在线用）：<https://img.073877.xyz>
- 项目仓库：<https://github.com/fulei073877/fulei-image-hosting>（AGPL-3.0）
- 上游 PicX 使用手册：<https://picx-docs.xpoet.cn>
- 上游项目仓库：<https://github.com/XPoet/picx>（AGPL-3.0）
- GitHub Token 管理：<https://github.com/settings/tokens>
