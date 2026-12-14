---
# 标题：显示在文章页顶部、列表卡片和浏览器标签上
title: "hexo博客搭建指南"
# 发布时间：决定网址里的 /年/月/日/，发布后别随便改
date: 2026-12-10 16:06:06
# 更新时间：留空就等于 date
updated:
# 列表封面图：首页卡片和文章页顶部的图，图片放在配图目录里
index_img: /文章配图/hexo博客搭建指南/05-mailbox.webp
# 标签：每行一个，写法  - "标签名"，可以写多个
tags:
  - "Hexo"
  - "建站"
  - "GitHub Pages"
  - "Cloudflare Pages"
# 分类：直接写分类名，只写一个，例如 - ["随笔"]
categories:
    - ["随笔"]
# 关键词：给搜索引擎看，逗号分隔，例如 Windows,NAS,WebDAV
keywords:
   - 从零搭一个自己的博客：Hexo + GitHub Pages + Cloudflare Pages
# 描述：列表摘要和搜索结果里显示的那句话
description:  一直想有个自己的地方放文章，试过各种平台，最后发现最省心的方案其实很朴素：本地用 Hexo 写 Markdown，推到 GitHub，再让 GitHub Pages 和 Cloudflare Pages 各挂一份。整个过程不需要服务器、不需要备案（用默认域名的话）、不花一分钱。
---

一直想有个自己的地方放文章，试过各种平台，最后发现最省心的方案其实很朴素：本地用 Hexo 写 Markdown，推到 GitHub，再让 GitHub Pages 和 Cloudflare Pages 各挂一份。整个过程不需要服务器、不需要备案（用默认域名的话）、不花一分钱。

这篇把从一台空电脑到"网页能打开"的每一步都写下来，包括我自己卡过的几个地方。

<!-- more -->

## 一、值不值得自己搭

先说结论：值得，但要接受一次性投入两小时。

- 内容在自己手上，平台改规则、限流、塞广告都影响不到你。
- 成本接近零：GitHub 仓库免费、Cloudflare Pages 免费、Hexo 免费。
- 写作体验干净：一个 `.md` 文件就是一篇，图片、代码块、公式都好处理。
- 顺手能当作品集，域名和界面都是自己的。

代价也很实在：要装两个软件、配一次密钥、记四条命令。仅此而已。

## 二、先把整条路看清楚

一句话概括：**三个账号 → 两个软件 → 一次握手 → 一个仓库 → 两个上线地址。**

![从零到上线的整条路线](./文章配图/hexo博客搭建指南/01-route.webp)

路上只有四个节点：准备账号、装工具、把本地和 GitHub 连上、开门上线。下面按顺序走。

## 三、搭建准备

三样东西，前两样是必须的，第三样建议有。

1. **GitHub 账号（必须）**
   地址：<https://github.com/>
   它同时干两件事：存你的博客源码/静态文件，以及提供 GitHub Pages 这个免费托管。

2. **Cloudflare 账号**
   地址：<https://dash.cloudflare.com/login>
   用来把同一份站点再挂一份到 Cloudflare Pages，顺便拿到全球 CDN 和以后的域名解析能力。

3. **一个域名**
   不必须，但强烈建议。默认地址是 `用户名.github.io`，能用、够用，只是不太像"自己的"。域名买完先放着，等站点跑通了再接，别一上来就折腾 DNS。

![三把钥匙](./文章配图/hexo博客搭建指南/02-keys.webp)

一个现实提醒：域名如果要指向国内服务器或走国内 CDN，需要备案；指向 GitHub Pages / Cloudflare Pages 这类境外节点不需要备案，但国内访问速度取决于线路，别期待秒开。

## 四、软件下载与安装

| 用途               | 下载地址                                                     |
| ------------------ | ------------------------------------------------------------ |
| 版本控制           | <https://git-scm.com/>                                       |
| 运行环境           | <https://nodejs.org/en>                                      |
| 代码编辑（二选一） | <https://code.visualstudio.com/> / <https://notepad-plus-plus.org/> |

安装方式都一样：下载完双击，一路默认下一步，安装位置按自己电脑的磁盘情况改。**不要**自己乱改组件选项，默认配置就是给普通用户准备的。

装完之后，开始菜单里能看到三个 Git 入口，别被它们搞晕：

- **Git CMD**：Windows 命令行的风格。
- **Git GUI**：图形界面，点点鼠标那种。
- **Git Bash**：Linux 风格的命令行，**后面所有命令都在这里敲**，教程里也都是这个。

![两个桶倒进一台机器](./文章配图/hexo博客搭建指南/03-machine.webp)

打个比方：Git 和 Node 是两种原料，倒进同一台机器，出来的才是能跑的博客。少任何一个都不行——只有 Git 生成不了页面，只有 Node 推不上 GitHub。

## 五、Git 安装验证

在 Git Bash 里敲：

```bash
git --version
```

有版本号就说明装好了。真正要用的是三个基础配置，一次配好，以后所有仓库都通用。

```bash
git config --global user.name "你的GitHub用户名"
git config --global user.email "你的GitHub注册邮箱"
```

检查是否写进去了：

```bash
git config -l
```

输出里能看到 `user.name=...` 和 `user.email=...` 就算成功。这两项会写进每一次提交记录，邮箱建议和 GitHub 账号一致，否则提交记录不会算到你头上。

## 六、Node 安装与换源

装完 Node 之后，回到 **cmd** 或 Git Bash 里验证：

```bash
node -v
npm -v
```

两个都出版本号才算装好。只有 `node` 有、`npm` 没有，通常是安装时没勾选 npm 组件，重装一遍即可。

接下来换源。npm 默认源在境外，装 Hexo 相关包会慢到怀疑人生，换成华为云镜像：

```bash
npm config set registry https://mirrors.huaweicloud.com/repository/npm/
```

验证换成功：

```bash
npm config get registry
```

输出是 `https://mirrors.huaweicloud.com/repository/npm/` 就对了。以后想换回官方源，把地址改成 `https://registry.npmjs.org/` 再执行一次同样的命令。

## 七、生成 SSH 密钥并连接 GitHub

为什么不直接用账号密码？因为 GitHub 早就关掉了密码推送，走 SSH 才是长期方案：配一次，以后 `hexo d` 再也不用输密码。

在 Git Bash 里执行：

```bash
ssh-keygen -t rsa -C "你的GitHub注册邮箱"
```

接下来会问三个问题，**全部直接回车**（也可以设置一个 passphrase，安全性更高，代价是每次推送要输密码）。

生成的密钥在：

```
C:\Users\你的用户名\.ssh\
├── id_rsa      私钥，绝对不能外传
└── id_rsa.pub  公钥，用来交给 GitHub
```

然后把公钥内容复制出来。别用记事本硬拷贝，容易漏字符，Git Bash 里这样最稳：

```bash
cat ~/.ssh/id_rsa.pub | clip
```

这行命令会把公钥直接写进剪贴板。

接着去 GitHub：右上角头像 → **Settings** → 左侧 **SSH and GPG keys** → **New SSH key**。Title 随便写，比如 `我的笔记本`；Key 里粘贴刚才的公钥内容，注意是 `ssh-rsa AAAA...` 开头、邮箱结尾的一整行。保存。

![把公钥递进锁孔](./文章配图/hexo博客搭建指南/04-ssh.webp)

测试连接：

```bash
ssh -T git@github.com
```

第一次会问 `Are you sure you want to continue connecting (yes/no/[fingerprint])?`，输入 `yes`。如果你设了 passphrase，还会要求输一次密码。

看到 `Hi 用户名! You've successfully authenticated...` 就成了。

**卡在这里的常见原因**：`Permission denied (publickey)` 九成是公钥复制少了字符，或者你电脑上有多把密钥、SSH 默认拿了另一把。前者重新复制粘贴；后者在 `~/.ssh/` 下新建一个 `config` 文件指定用哪把钥匙。公司网络限制 22 端口的话，改用 HTTPS + Token 也能推到 GitHub。

## 八、创建 GitHub 仓库

仓库名有硬要求：**`用户名.github.io`**，用户名必须和你 GitHub 账号完全一致（大小写也一致）。只有这样，GitHub Pages 才会把站点挂在 `https://用户名.github.io` 这个根地址上，而不是一个子路径。

创建时可以先选 Public，等全部跑通、确认没问题了再改成私有（第九节会讲，这一步别急）。

## 九、安装 Hexo 并初始化项目

```bash
npm install -g hexo-cli && hexo -v
```

装完再单独验一次 `hexo -v`，能出版本号说明全局命令可用。

找一个存放博客的目录（不要放在中文路径或有空格的路径下，后面容易出问题），初始化：

```bash
hexo init skills-demo
cd skills-demo
npm i
```

初始化完成后，目录大概长这样：

- `node_modules`：依赖包，不用管，也别提交到仓库。
- `scaffolds`：新建文章时的模板（post、page、draft）。
- `themes`：主题目录，换主题就是往这里放东西。
- `source`：**你的文章都放这里**，`source/_posts` 下是正式文章，`source/images` 放图片。
- `_config.yml`：博客主配置，标题、作者、部署地址都在这里。
- `_config.landscape.yml`：默认主题的配置。
- `package.json`：项目名、版本、依赖、脚本。
- `.npmignore`：发布时忽略的文件，可以不管。

本地跑起来看看：

```bash
hexo cl && hexo s
```

`hexo cl` 是清空旧的生成文件，`hexo s` 是启动本地服务。浏览器打开 `http://localhost:4000`，能看到默认主题的首页，说明环境齐了。这个窗口别关，关了服务就停。

## 十、挂到 GitHub Pages

先装部署插件（在博客目录里执行）：

```bash
npm install hexo-deployer-git --save
```

然后打开 `_config.yml`，拉到最底部，把 `deploy` 段改成自己的地址：

```yaml
deploy:
  type: git
  repo: git@github.com:用户名/用户名.github.io.git
  branch: main
```

三个坑都在这个几行里：

- **缩进必须是两个空格**，用 Tab 会直接报错。
- `branch` 要和仓库默认分支一致。GitHub 新建仓库默认是 `main`，老仓库可能是 `master`，写错就推不上去。
- 地址用 SSH 形式（`git@github.com:`），别用 HTTPS，否则每次要填账号密码。

发布：

```bash
hexo clean && hexo generate && hexo deploy
```

或者简写：

```bash
hexo cl; hexo g; hexo d
```

三条命令各管一件事：`clean` 删旧的生成文件，`generate` 把 Markdown 渲染成静态页面放进 `public/`，`deploy` 把 `public/` 推到仓库。

看到 `Deploy done` 就成功了。等一两分钟，访问 `https://用户名.github.io`。

## 十一、再挂一份到 Cloudflare Pages

这一步的意义是：同一份静态文件，多一个更快的入口，而且以后想绑自己的域名，在 Cloudflare 上一步就能配好。

操作路径：

1. 登录 Cloudflare，进入 **Workers 和 Pages**，选 **Pages**，点 **连接到 Git**。
2. 授权 GitHub，点 **Install & Authorize**，把你刚建的那个仓库授权给它。
3. 选择仓库：`用户名.github.io`。
4. 构建设置这一步**最关键**：框架预设选 `None`，**构建命令留空**，**输出目录填 `/`**。
5. 保存并部署，等它跑完。

为什么构建命令要留空？因为 `hexo d` 推上去的是已经渲染好的 `public/` 内容，仓库根目录本身就是成品网页，不需要 Cloudflare 再帮你编译一遍。如果你在这里填了 `hexo generate`，它会找不到源码而构建失败。

![同一份内容投进两个邮筒](./文章配图/hexo博客搭建指南/05-mailbox.webp)

部署完会给你一个 `xxx.pages.dev` 的地址，两个地址都能打开，内容完全一致。

**可选：把域名接上**
在 Pages 项目里进 **自定义域**，填你的域名；Cloudflare 托管的域名会自动加好 CNAME 记录，不是 Cloudflare 托管的，按提示去域名商那边加一条指向 `xxx.pages.dev` 的 CNAME 就行。DNS 生效要几分钟到几小时。

## 十二、把仓库设为私有

站点跑通之后，如果你不想让源码（包括所有草稿和历史提交）公开，可以转私有：

仓库 → **Settings** → 拉到最底 **Danger Zone** → **Change visibility** → **Change to private**，弹窗一路确认。

两个要知道的点：

- GitHub Pages 的站点**本身仍然是公开可访问的**，私有只影响仓库内容和代码。
- Cloudflare Pages 是通过 GitHub App 读仓库的，仓库转私有后可能需要重新给它授权一次；如果你打算转私有，建议**先转私有再连 Cloudflare**，省得来回折腾。

## 十三、日常怎么写

写一篇新文章：

```bash
hexo new 文章标题
```

会在 `source/_posts` 下生成一个同名 `.md` 文件，头部自带 front-matter（标题、日期、标签、分类），正文直接用 Markdown 写。

本地预览：

```bash
hexo cl; hexo s
```

发布上线：

```bash
hexo cl; hexo g; hexo d
```

`hexo d` 推完，GitHub Pages 一两分钟内自动更新；Cloudflare Pages 会检测到仓库有新提交，也会自动重新部署。

![写作是一个小循环](./文章配图/hexo博客搭建指南/06-loop.webp)

所以日常就三个动作：新建、预览、推送。循环起来之后，一篇博客的全部成本就是写那几百字。

几个好用的补充：

- 图片放 `source/images/`，文章里用 `/images/文件名.png` 引用，`hexo g` 时会被一起复制进 `public/`。
- 只想写草稿就用 `hexo new draft 标题`，草稿不会发布，`hexo publish 标题` 才转成正式文章。
- 换主题：把主题放进 `themes/`，改 `_config.yml` 里的 `theme:` 字段，再 `hexo cl; hexo s` 看效果。

## 十四、几个容易踩的坑

- **`hexo d` 报 `Deployer not found: git`**：部署插件没装，回第十节执行 `npm install hexo-deployer-git --save`。
- **推送要求输密码**：`deploy.repo` 用了 HTTPS，改成 SSH 地址。
- **`localhost:4000` 打不开**：端口被占，`hexo s -p 5000` 换一个端口。
- **网页 404、样式全丢**：多半是仓库名不是 `用户名.github.io`，或者 `branch` 和默认分支不一致。
- **Cloudflare 部署成功但内容没变**：浏览器缓存或边缘缓存，先强刷，再去 Pages 里点一次重新部署。
- **中文路径报错**：博客目录别放在含中文或空格的路径下，`npm` 和 `hexo` 都可能出问题。

## 十五、参考文档

- Hexo 中文文档：<https://hexo.io/zh-cn/docs/>
- Hexo 官网：<https://hexo.io/zh-cn/>
- Hexo 源码：<https://github.com/hexojs/hexo>
- 原始教程：<https://skilladd.org/2025/04/03/2.hexo%E7%BD%91%E7%AB%99%E6%90%AD%E5%BB%BA/>

到这一步，你已经有了一个完全属于自己的地址。接下来真正重要的不是再优化配置，而是把第一篇写完发出去——技术上的事，到这里就够了。