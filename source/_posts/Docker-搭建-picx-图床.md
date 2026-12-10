---
title: 用 Docker 搭一个 PicX 图床
date: 2026-12-10 13:00:00
updated: 2026-12-10 13:00:00
index_img: https://fulei073877.github.io/picx-images-hosting/文章配图/ScreenShot_2026-05-29_150824_112.13mf1gvrel.jpg
tags:
  - Docker
  - 图床
  - PicX
  - GitHub
  - Hexo
categories:
  - - ["NAS运维"]
keywords: PicX,Docker 图床,GitHub 图床,jsDelivr,PicX 自建
description: 一行 docker run 把 PicX 跑起来，图片存进自己的 GitHub 仓库，顺手说清自建版为什么只能用 Token 登录、以及这件事到底值不值得做。

---

## 先说结论

PicX 是基于 GitHub API 的图床工具：你上传的图片不会落在你的服务器上，而是被提交进你自己的 GitHub 仓库，再通过 jsDelivr 之类的 CDN 对外提供访问。

所以"用 Docker 自建 PicX"这件事，自建的其实只是一个**纯前端静态页面**——一个负责把图片推给 GitHub API 的界面。真正存图的地方从头到尾都是 GitHub。这一点想明白了，后面很多"要不要自建"的纠结就没了。

我搭完之后的感觉是：**能用，但自建的必要性不大。** 官方在线版 `picx.xpoet.cn` 打开就能用，数据和你的服务器没有半点关系。自建的主要收益是"入口归自己"和"能改 UI"，代价是要自己维护、要处理 HTTPS、还得忍受 OAuth 登录跳回官方。下面先把流程走完，再聊这件事。

## 它是怎么跑起来的

一次上传的完整链路大概是这样：

1. 浏览器里打开 PicX 页面，填入 GitHub Token；
2. 你把截图粘贴进去，点上传；
3. 前端拿 Token 直接调 `api.github.com`，把图片以 base64 形式写进仓库的某个路径；
4. 返回一个 jsDelivr 链接，自动复制到剪贴板；
5. 你把链接粘进 Markdown，读者访问时由 CDN 出图。

注意第 3 步：**请求是从你的浏览器直接发往 GitHub 的，不经过你的服务器。** 所以服务器只需要能返回一个 HTML，配置再低也够用，1 核 512M 的小机器都算浪费。

这也是它和传统图床（七牛、又拍、自建兰空）最大的区别：那些是真在存文件，PicX 只是帮你调 API。

## Docker 部署

一行就够：

```bash
docker run -d --name picx -p 80:80 hausen1012/picx
```

我实际用的是这个版本，把端口让出来、加上自动重启，稳一点：

```bash
docker run -d \
  --name picx \
  --restart=always \
  -p 8080:80 \
  hausen1012/picx
```

习惯 compose 的话：

```yaml
services:
  picx:
    image: hausen1012/picx
    container_name: picx
    ports:
      - "8080:80"
    restart: always
```

跑完访问 `http://服务器IP:8080`，看到登录页就成了。

两点说明。这个镜像不是官方发布的，官方主推的是 Cloudflare Pages / Vercel 这类静态托管，`hausen1012/picx` 是社区把构建产物塞进 Nginx 打的包，能用，但升级取决于作者跟不跟。另外 80 端口经常被别的站点占着，除非这台机器只跑它，否则别用 80。

### 一定要套 HTTPS

不只是"看起来正规"的问题，有两个硬原因：

- 你的 GitHub Token 会存在浏览器的本地存储里，纯 HTTP 传输等于明文过网；
- 浏览器的剪贴板读写 API 只在安全上下文（HTTPS / localhost）下可用，没 HTTPS 的话"上传后自动复制链接"会失效。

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

![](https://fulei073877.github.io/picx-images-hosting/文章配图/ScreenShot_2026-05-29_150824_112.13mf1gvrel.jpg)

## 第一次使用

到这一步，页面上的"GitHub OAuth 授权登录"对你来说是废的——点下去会跳到官方站点，登录完回来的仍然是 `picx.xpoet.cn`，跟你的自建站没关系。原因很简单：OAuth 那套 GitHub APP 是项目作者注册的，`client_id` 写死在前端构建产物里，想换成自己的就得改源码重新构建。为一个图床工具做到这一步，不值。

**自建版只有一条路：填 Token。**

### 生成一个最小权限的 Token

打开 <https://github.com/settings/tokens/new>，只勾 `repo`，其余一律不勾。PicX 需要它来创建仓库、写文件，`repo` 是够用的最小权限。

生成后那串 token 只显示一次，复制下来，丢了只能重新生成。更讲究的做法是用 Fine-grained token，把权限限定在单个仓库的 Contents 读写上，不过 PicX 的仓库是登录后才创建的，第一次用经典 token 更省事。

### 一键配置

回到你的 PicX 页面，把 Token 粘进去，点"一键配置"。它会自动做三件事：

- 在你的账号下创建仓库 `picx-images-hosting`；
- 建分支 `master`；
- 把仓库、分支、目录写进图床配置。

从 v3.0 起，PicX 不再允许自由选择仓库和分支，统一用内置的这套。想自定义仓库名，要么退回 v2.0，要么就在 PicX 里用图片迁移功能把内容搬到新仓库。

配置完直接进上传页：拖拽、`Ctrl+V` 粘贴、或者点选文件都行，`Ctrl+S` 上传。传完链接自动进剪贴板，格式可以在设置里切成 Markdown、HTML 或 BBCode——写 Hexo 的用 Markdown 最省事。

### 几个值得开一下的设置

- **上传前自动压缩**：默认就有，建议留着。GitHub 仓库每传一张图就是一次 commit，不压的话历史和体积都涨得很快。
- **图片名哈希化**：避免中文名和重名，也能防止路径里出现空格。
- **多级目录**：按年月分，比如 `2026/12/`，以后翻起来舒服。
- **链接规则**：默认可用的是 GitHub raw、GitHub Pages、jsDelivr、Statically 几档，国内访问首推 jsDelivr 那条，速度差别肉眼可见。

## 自建的四个坑

**1. 私有仓库不能用。** CDN 是匿名抓取的，仓库设成 private 之后链接全部 404。这个仓库必须 public。

**2. 换域名等于重新配置。** 配置（含 Token）存在浏览器本地存储里，按域名隔离。你从 `IP:8080` 换成 `pic.example.com`，得重新填一遍 Token。

**3. 国内网络直接决定体验上限。** 上传时浏览器要连 `api.github.com`，看图时读者要连 jsDelivr。这两条路任何一条不通，页面就会卡在上传中或者一片空白。这和"自建"没关系，是方案本身的天花板。

**4. 仓库不是无限大。** GitHub 对仓库体积和单文件大小都有上限，jsDelivr 对单文件也有大小限制，几 MB 的原图偶尔能过，十几张堆下来就会开始出现打不开的图。所以这玩意儿适合放博客插图、表情包、截图，不适合当相册。

## 所以要自建吗

我的答案偏向"不必"。理由很直接：**数据不在你的服务器上，那"自建"提供不了任何数据层面的安全感。** Token 在你手上，仓库在你账号下，官方站和你的站拿到的东西完全一样。

真正值得自建的场景只有两个：

- 你想改界面、加个自己的图床规则，或者打包成一个内部工具给团队用；
- 你有个闲置的小机器和一个已经配好 HTTPS 的域名，顺手挂上去，就当个入口。

如果只是想给博客找个图床，直接用 <https://picx.xpoet.cn> 就行，连部署都省了。

## 顺带说个更顺手的方案

写完博客的人最后往往不是嫌图床不够，而是嫌"截图 → 打开网页 → 上传 → 复制链接 → 粘贴"这一串动作太碎。

PicX 的网页版已经算短的了（粘贴 + `Ctrl+S`），但如果你的编辑器是 Typora 或 VS Code，配 **PicGo + GitHub 图床**插件，可以做到截图后直接 `Ctrl+V` 进正文，链接自动替换。代价是 PicGo 要装在本机、配置略繁琐。两套我都用过：临时传几张图用 PicX 网页，长文批量配图用 PicGo。

至于这台 Docker 容器，就让它在那儿待着吧——反正它也没占什么资源。

## 参考

- PicX 使用手册：<https://picx-docs.xpoet.cn>
- 项目仓库：<https://github.com/XPoet/picx>（AGPL-3.0）
- GitHub Token 管理：<https://github.com/settings/tokens>