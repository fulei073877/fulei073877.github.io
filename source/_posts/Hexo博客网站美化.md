---
# 标题：显示在文章页顶部、列表卡片和浏览器标签上
title: "Hexo博客网站美化"
# 发布时间：决定网址里的 /年/月/日/，发布后别随便改
date: 2026-12-10 16:33:35
# 更新时间：留空就等于 date
updated:
# 列表封面图：首页卡片和文章页顶部的图，图片放在配图目录里
index_img: /文章配图/Hexo博客网站美化/01-pick.webp
# 标签：每行一个，写法  - "标签名"，可以写多个
tags:
  - Hexo
  - Butterfly
  - 主题
  - 美化
# 分类：直接写分类名，只写一个，例如 NAS运维
categories: 
  - ["随笔"]
# 关键词：给搜索引擎看，逗号分隔，例如 Windows,NAS,WebDAV
keywords: hexo,美化,博客
# 描述：列表摘要和搜索结果里显示的那句话
description: >-
  Hexo 默认主题叫 `landscape`，设计还停留在好几年前：单栏、无侧边、没有深色模式、手机上看排版很挤。它适合用来确认"环境装好了"，不适合拿来当门面。
  而换主题几乎不花成本：不改代码、不重装环境、不动部署配置，就是把一个文件夹放进 `themes/`，再改一行 `theme:`。
---

上一篇文章把站点跑起来了，但打开还是那个灰白色的默认主题——能用，只是不像自己的东西。这篇讲怎么从主题市场里挑一款，以及装 Butterfly 时到底改了哪几个文件、为什么改。

<!-- more -->

## 一、换主题是投入产出比最高的一步

Hexo 默认主题叫 `landscape`，设计还停留在好几年前：单栏、无侧边、没有深色模式、手机上看排版很挤。它适合用来确认"环境装好了"，不适合拿来当门面。

而换主题几乎不花成本：不改代码、不重装环境、不动部署配置，就是把一个文件夹放进 `themes/`，再改一行 `theme:`。

![挑一件合身的外衣](/文章配图/Hexo博客网站美化/01-pick.webp)

## 二、先去主题市场挑

官方主题列表：

<https://hexo.io/themes/>

列表页每张卡片都是主题的预览图，点进去一般能看到作者的演示站点。挑的时候别看截图就下单，按这几条过滤更省时间：

- **有没有独立的文档站**。配置项几十上百条的主题，如果没有文档，等于买回来一堆看不懂的开关。
- **最近是否还在更新**。两年没提交的主题，遇上新版 Hexo 或 Node 很容易出错。
- **移动端效果**。演示站点上用手机宽度看一遍，比在电脑上横着看诚实得多。
- **依赖的服务要不要钱**。有些主题的搜索、评论、图床默认接的是付费服务，换成免费方案还得自己改代码。
- **配置项是否写得清楚**。好的主题配置里每一项都有注释，能直接看出改哪个值会有什么效果。

我把主题当成"给博客穿的衣服"：版型（布局）合不合身、颜色搭不搭、口袋（功能）够不够用，三件事对上就够了。

## 三、为什么拿 Butterfly 举例

Butterfly 是中文圈里用得最多的 Hexo 主题之一，选它做例子有几个实际原因：

- 有完整的中文文档站：<https://butterfly.js.org/posts/dc584b87/>
- 配置项虽然多，但都有注释，能靠改配置解决大部分需求。
- 自带首页轮播、文章目录、深色模式、本地搜索、代码高亮，不用再装一堆插件。
- 项目活跃：<https://github.com/jerryc127/hexo-theme-butterfly>

它的问题也很明确：可配置的东西太多，第一次打开配置文件会有点晕。所以下面按"最小可用"的顺序来，先让它跑起来，再慢慢调。

## 四、装主题：两条路，任选一条

### 方式一：命令行克隆

在**博客根目录**（有 `_config.yml` 的那一层）执行：

```bash
git clone -b dev https://github.com/jerryc127/hexo-theme-butterfly.git themes/butterfly
```

这段命令里有两个地方值得解释：

- `-b dev` 指定拉 `dev` 分支。`dev` 是开发分支，功能最新但也可能带着没修完的 bug；想稳一点就把 `-b dev` 去掉或改成 `-b master`。
- `themes/butterfly` 是目标目录，**这个名字不能随便改**，后面 `theme:` 的值必须和它一致。

两个前提：一是在博客根目录执行，在别处执行会把主题装到奇怪的地方；二是 `themes/` 下不能已经有同名的 `butterfly` 目录，否则会报目录已存在。

### 方式二：下载压缩包

克隆经常卡在网络上（尤其是国内访问 GitHub），那就换个方式：

1. 打开项目地址，点绿色的 **Code** 按钮，选 **Download ZIP**。
2. 解压，把得到的文件夹**重命名为 `butterfly`**（原始名字通常带 `-dev` 或 `-master` 后缀，必须改）。
3. 整个文件夹放进博客根目录的 `themes/` 下。

![两条路，一条堵了就走另一条](/文章配图/Hexo博客网站美化/02-two-roads.webp)

**这里有个特别常见的错**：解压出来是 `hexo-theme-butterfly-dev` 这样的文件夹，很多人直接把它扔进 `themes/` 就完事，结果主题不生效。正确的结构是：

```
themes/
└── butterfly/
    ├── _config.yml
    ├── layout/
    ├── source/
    └── ...
```

也就是说，`themes/butterfly` 下面应该**直接**能看到 `_config.yml` 和 `layout`。如果你打开是 `themes/butterfly/hexo-theme-butterfly-dev/_config.yml`，说明多套了一层，需要把里层的内容提上来。

另外，如果你的 npm 源已经换成国内镜像，也可以直接 `npm install hexo-theme-butterfly --save` 安装，以后升级用 `npm update` 更省事，代价是版本更新会慢一些。

## 五、启用主题

打开博客根目录的 `_config.yml`（注意是**根目录这份**，不是主题里那份），找到 `theme` 这一项，改成：

```yaml
theme: butterfly
```

如果原来的值是 `landscape`，直接替换掉，不要留两行。改完保存。

![一行配置，整台机器换壳](/文章配图/Hexo博客网站美化/03-swap-shell.webp)

三个细节别踩：

- 冒号后面要有空格，`theme:butterfly` 是无效的 YAML。
- 值不带引号也没问题，但前后别有空格和中文标点。
- 值和 `themes/` 下的文件夹名必须完全一致，大小写也算。

## 六、装渲染器插件

```bash
npm install hexo-renderer-pug hexo-renderer-stylus --save
```

这两行里，`hexo-renderer-pug` 是**必须**的：Butterfly 的模板用 pug 写，而 Hexo 默认不带 pug 渲染器，缺了它页面直接白屏。

`hexo-renderer-stylus` 是样式语言的渲染器，`hexo init` 生成的默认项目里通常已经带了这一条，但版本可能偏旧；一起装一遍最省事，也顺手统一版本。

命令要在**博客根目录**执行，不要在 `themes/butterfly` 里执行——装错位置会出现 `Cannot find module 'hexo-renderer-pug'`。

![装上关节，它才站得起来](/文章配图/Hexo博客网站美化/04-joints.webp)

## 七、建立自己的配置文件（这步最重要）

Butterfly 的所有设置都在 `themes/butterfly/_config.yml` 里。但它有个硬规矩：**不要直接改这个文件**。

正确做法是：

1. 在**博客根目录**新建一个文件，命名 `_config.butterfly.yml`。
2. 打开 `themes/butterfly/_config.yml`，把里面的**全部内容**复制过去。
3. 以后所有修改，都改根目录这份 `_config.butterfly.yml`。

![原配置会被覆盖，自己的那份才留得住](/文章配图/Hexo博客网站美化/05-two-drawers.webp)

为什么要绕这一圈？因为主题升级时会覆盖整个 `themes/butterfly` 目录，你直接改的配置会跟着一起被冲掉。而根目录这份是独立文件，优先级比主题里那份高，升级多少次都不动它。

三个容易搞混的点：

- 复制的是 `themes/butterfly/_config.yml`（主题配置），**不是**博客根目录的 `_config.yml`（Hexo 配置）。这两个文件同名，内容完全不同，搞错会直接把博客配置写坏。
- 复制要**整份**复制，不要只抄几行。缺项会导致主题报错。
- YAML 对缩进敏感，改的时候只能用空格，别用 Tab。缩进错一位，整段设置就失效。

建好之后，先别急着填内容，让它跑起来看看。

## 八、本地验证，然后上线

```bash
hexo cl; hexo s
```

打开 `http://localhost:4000`，应该能看到 Butterfly 的默认样式：左边文章列表、右边个人卡片、顶部导航。看到这个就说明主题装对了。

这时候可以开始改 `_config.butterfly.yml` 里最值得先动的几项：

- `avatar`：头像图片地址，建议放 `source/img/` 下，用 `/img/头像.png` 引用。
- `top_img`：首页大图，没有就用默认渐变。
- `nav`：顶部导航，注意路径要和 `source/` 下的页面文件对应。
- `social`：社交图标，填 GitHub、邮箱这些。
- `darkmode`：深色模式开关，建议开着。
- `toc`：文章目录，长文必备。

改完重新 `hexo cl; hexo s` 看效果。满意之后发布：

```bash
hexo cl; hexo g; hexo d
```

如果你按上一篇接了 Cloudflare Pages，推上去它会自动重新部署，两个地址都能看到新皮肤。

## 九、几个容易卡住的地方

- **整页白屏**：`hexo-renderer-pug` 没装，或者装到了主题目录里。
- **有内容但没样式**：`hexo-renderer-stylus` 缺失或版本太旧，把第六节那条命令重跑一遍。
- **主题完全没反应**：`theme:` 的值和 `themes/` 下的目录名不一致；或者改完没执行 `hexo cl`，仍在读旧的生成文件。
- **配置改了不生效**：`_config.butterfly.yml` 没放在博客根目录，或者里面缩进错了，YAML 解析失败会静默忽略。
- **`themes/butterfly` 里没有 `_config.yml`**：压缩包套了一层文件夹，需要把内层提上来。
- **克隆报 `Could not read from remote repository` 或 443 超时**：网络问题，直接走压缩包方式。
- **升级后设置全丢**：因为改的是主题目录里的 `_config.yml`。把改动挪到根目录那份就能避免。

## 十、接下来可以往哪儿调

主题跑通之后，值得排优先级的三件事：

1. **首页信息架构**：顶部导航放哪几个入口、首页要不要轮播、文章列表显示摘要还是全文。
2. **阅读体验**：正文字号、行高、代码块主题、文章目录位置。这几项直接影响别人愿不愿意读完。
3. **配套功能**：本地搜索（`local_search`）、评论（Giscus / Twikoo）、字数统计、文章封面。

主题的完整配置项和说明都在官方文档里，改之前先读对应那一段，比在配置文件里盲试快得多：

- Butterfly 文档：<https://butterfly.js.org/posts/dc584b87/>
- 项目地址：<https://github.com/jerryc127/hexo-theme-butterfly>
- 主题市场：<https://hexo.io/themes/>
- 原教程：<https://skilladd.org/2025/04/03/3.Hexo%E5%8D%9A%E5%AE%A2%E7%BE%8E%E5%8C%96/>

最后一句实话：主题换完的头两天最容易陷入"再调一个参数"的循环。设个界限，把首页、导航、深色模式定下来，剩下的时间拿去写文章——好看的模板遍地都是，能持续更新的博客才是稀缺的。