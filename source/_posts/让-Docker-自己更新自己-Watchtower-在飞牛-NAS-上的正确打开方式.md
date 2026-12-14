---
# 标题：显示在文章页顶部、列表卡片和浏览器标签上
title: "让 Docker 自己更新自己：Watchtower 在飞牛 NAS 上的正确打开方式"
# 发布时间：决定网址里的 /年/月/日/，发布后别随便改
date: 2026-12-11 12:32:55
# 更新时间：留空就等于 date
updated:
# 列表封面图：首页卡片和文章页顶部的图，图片放在配图目录里
index_img: /文章配图/让-Docker-自己更新自己：Watchtower-在飞牛-NAS-上的正确打开方式/01-自动替换.webp
# 标签：每行一个，写法  - "标签名"，可以写多个
tags:
  - "Docker"
  - "NAS"
  - "自托管"
# 分类：直接写分类名，只写一个，例如 - ["随笔"]
categories:
    - ["NAS运维"]
# 关键词：给搜索引擎看，逗号分隔，例如 Windows,NAS,WebDAV
keywords:
   - 让 Docker 自己更新自己：Watchtower 在飞牛 NAS 上的正确打开方式
# 描述: 列表摘要和搜索结果里显示的那句话（必须写成一整行，断行会导致整站生成失败）
description: NAS 上跑的容器一旦多起来，"更新"就变成一件很琐碎的事：几十个服务，挨个点更新、等镜像拉完、看有没有起来，一个晚上就没了。不更新又不行，安全补丁、功
---

NAS 上跑的容器一旦多起来，"更新"就变成一件很琐碎的事：几十个服务，挨个点更新、等镜像拉完、看有没有起来，一个晚上就没了。不更新又不行，安全补丁、功能修 bug，全靠版本号。

Watchtower 解决的就是这件事——它常驻在后台，定时去镜像仓库问一遍"有没有新版本"，有就自己拉、自己重启容器，不需要你在旁边看着。

![小黑挨个打开容器的小门换镜像](/文章配图/让-Docker-自己更新自己：Watchtower-在飞牛-NAS-上的正确打开方式/01-自动替换.webp)

## 先说个坏消息：被贴烂的那个镜像已经归档了

大部分中文教程里写的都是 `containrrr/watchtower`。这个项目在 2025 年 12 月 17 日被官方归档，仓库转成只读，最后一个版本停在 v1.7.1（2023 年 11 月）。

一个专门负责"让软件保持最新"的工具，自己两年多没有更新，也不会再有安全补丁——继续用它，短时间没事，但随着 Docker 引擎迭代，早晚会遇到 API 不兼容的怪问题。

现在的活跃分支是 `nickfedor/watchtower`（源码在 `nicholas-fedor/watchtower`），好消息是它做到了完全兼容：所有 `WATCHTOWER_*` 环境变量、标签、挂载方式一字不改，**只需要换一行镜像名**。

![把旧项目的门牌换掉，配置原样搬过来](/文章配图/让-Docker-自己更新自己：Watchtower-在飞牛-NAS-上的正确打开方式/02-换镜像.webp)

所以下面所有配置都基于这个分支。如果你之前照老教程装过，第一件事就是把 `image:` 那行改掉。

## 在飞牛 NAS 上部署

飞牛的 Docker 应用里新建一个 Compose 项目，粘贴下面这份配置：

```yaml
services:
  watchtower:
    image: nickfedor/watchtower
    container_name: watchtower
    restart: unless-stopped
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock
      - /etc/localtime:/etc/localtime:ro
    environment:
      # 每 3600 秒（1 小时）检查一次
      - WATCHTOWER_POLL_INTERVAL=3600
      # 更新成功后删除旧镜像，省空间
      - WATCHTOWER_CLEANUP=true
      # 时区，定时任务和日志都用它
      - TZ=Asia/Shanghai
```

几个关键点：

- **`/var/run/docker.sock`**：Watchtower 靠这个文件指挥宿主机的 Docker 引擎。它约等于把 root 权限交出去了，所以不要在 NAS 上乱跑来路不明的镜像，这条原则对任何挂 socket 的容器都成立。
- **`WATCHTOWER_POLL_INTERVAL`**：注意变量名，是 `POLL_INTERVAL`，不是 `INTERVAL`。写成 `WATCHTOWER_INTERVAL` 不会报错，Watchtower 会当作没设置，静默使用默认值 86400 秒——你以为一小时检查一次，其实一天才一次。这个坑网上一堆人踩过。
- **`WATCHTOWER_CLEANUP=true`**：更新完删掉旧镜像。开之前先想清楚，删掉就回不去了，后面会讲。
- **`restart: unless-stopped`**：NAS 重启后自动起来，否则你的"自动更新"会在某次断电后悄悄停摆。

如果你更希望它固定在一个时间点干活（而不是开机后随时间漂移），可以用 cron 表达式代替间隔：

```yaml
- WATCHTOWER_SCHEDULE=0 0 4 * * *
```

注意 Watchtower 用的是六段 cron，**第一段是秒**，不是标准五段。`0 0 4 * * *` 表示每天 4:00:00。写五段会直接报错。

## 先手动跑一次，看清楚它在做什么

部署完别急着当甩手掌柜，先用 run-once 模式看一眼它的判断逻辑：

```bash
docker run --rm \
  -v /var/run/docker.sock:/var/run/docker.sock \
  nickfedor/watchtower --run-once --debug
```

日志里应该能看到它逐个检查容器、比对镜像摘要、报告 `Found new image`，最后输出 `Checked N container(s)`。N 的数量和你实际运行的容器数对得上，就说明它看得见该看的东西。

之后日常用 `docker logs -f watchtower` 观察即可，每次检查都会留一行记录。

![小黑拿放大镜核对箱子上的指纹，指纹变了才动手](/文章配图/让-Docker-自己更新自己：Watchtower-在飞牛-NAS-上的正确打开方式/03-核对摘要.webp)

Watchtower 判断"有没有新版本"不是看版本号，而是比对镜像 tag 背后的 digest（可以理解成指纹）。tag 没变、内容变了，它也能发现；tag 换了但内容一样，它不会白折腾。

## 四个必须知道的坑

**1. 数据库类的容器，别交给它更新。**

容器重建会断连接，而带数据迁移脚本的镜像（各种数据库、Nextcloud 这种有大量升级逻辑的）大版本跳跃时可能改数据结构，中途断掉就是一堆麻烦。给这类容器打个标签排除掉：

```yaml
labels:
  - com.centurylinklabs.watchtower.enable=false
```

反过来更稳的做法是白名单：全局设置 `WATCHTOWER_LABEL_ENABLE=true`，只有显式标了 `com.centurylinklabs.watchtower.enable=true` 的容器才会被更新，新装的服务默认不受影响。

![小黑给贴着“数据库”的罐子换盖子，里面的东西洒了出来](/文章配图/让-Docker-自己更新自己：Watchtower-在飞牛-NAS-上的正确打开方式/04-数据库.webp)

**2. 改了 compose 文件，Watchtower 不会帮你应用。**

它重建容器时用的是**容器当前的配置**，不是你的 compose 文件。也就是说你在 compose 里改了端口、环境变量、挂载，Watchtower 更新时依然按旧配置重建一遍——你改的东西根本没生效，还以为已经换新了。改完 compose 必须自己 `docker compose up -d` 重建一次。

**3. `CLEANUP=true` 之后没有回头路。**

旧镜像被删了，新版本一更新就崩、想回滚时本地什么都没有，只能重新拉一个指定版本。两个缓解办法：关键服务不要用 `latest`，固定到具体版本 tag（Watchtower 只跟踪当前 tag 的 digest，固定 tag 等于这条路自动封死）；或者给关键容器设成只通知不更新：

```yaml
labels:
  - com.centurylinklabs.watchtower.monitor-only=true
```

![小黑拉开抽屉想找旧镜像，里面只剩一层灰](/文章配图/让-Docker-自己更新自己：Watchtower-在飞牛-NAS-上的正确打开方式/05-清理旧镜像.webp)

**4. 它更新不了自己。**

Watchtower 没法在运行中替换掉自己所在的容器（重建会杀掉进程）。想让它自己也保持最新，要么在另一个 Compose 项目里再跑一个实例专门盯它，要么隔几个月手动 pull 一次。

## 一份更稳的推荐配置

在"省心"和"别出事"之间，我最后留的是这套：

```yaml
services:
  watchtower:
    image: nickfedor/watchtower
    container_name: watchtower
    restart: unless-stopped
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock
      - /etc/localtime:/etc/localtime:ro
    environment:
      - WATCHTOWER_SCHEDULE=0 0 4 * * *
      - TZ=Asia/Shanghai
      - WATCHTOWER_CLEANUP=true
      # 白名单模式：只更新显式打了 enable=true 标签的容器
      - WATCHTOWER_LABEL_ENABLE=true
      # 更新结果推送到手机，出事第一时间知道
      - WATCHTOWER_NOTIFICATION_URL=telegram://token@telegram?chats=@yourchannel
      - WATCHTOWER_NOTIFICATION_REPORT=true
```

和白名单配套，需要自动更新的服务在它自己的 compose 里加一行：

```yaml
labels:
  - com.centurylinklabs.watchtower.enable=true
```

`WATCHTOWER_NOTIFICATION_URL` 用的是 Shoutrrr 格式，Telegram、Discord、ntfy、Gotify、邮件都支持，填一个你手机上能收到的地方就行。自动更新最怕的不是更新失败，而是更新失败了没人知道，服务挂了三天你才发现。

![左边手动一个个更新，右边交给小机器，自己只看记录](/文章配图/让-Docker-自己更新自己：Watchtower-在飞牛-NAS-上的正确打开方式/06-手动对比.webp)

## 最后

Watchtower 不是"装上就完事"的工具，它更像一个替你值夜班的临时工：手脚麻利，但不懂你的业务，什么门都敢开。

装之前先花十分钟想清楚一件事——**哪些容器是"随时可以杀掉重建"的**。能接受这一点的交给它，剩下的打上标签跳过。这个判断比任何参数调优都重要。