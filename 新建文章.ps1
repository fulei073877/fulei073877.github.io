# 新建文章：在 source\_posts 生成 md，并顺手建好配图文件夹
# 用法：右键 → 使用 PowerShell 运行；或  .\新建文章.ps1 -Title "文章标题"
param(
    [string]$Title,
    [switch]$NoOpen     # 只生成文件，不自动打开编辑器（批量创建时用）
)

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $root

if (-not $Title) {
    $Title = Read-Host "请输入文章标题（中文也可以）"
}
$Title = $Title.Trim()
if (-not $Title) { Write-Host "标题为空，已取消"; exit 1 }

# 文件名：去掉 Windows 不允许的字符，空格换成短横线
$slug = $Title
foreach ($ch in [System.IO.Path]::GetInvalidFileNameChars()) { $slug = $slug.Replace([string]$ch, '') }
$slug = ($slug -replace '\s+', '-') -replace '"', '' -replace '\.+$', ''
$slug = $slug.Trim()

$postsDir = Join-Path $root "source\_posts"
$postPath = Join-Path $postsDir ($slug + ".md")
$imgDir = Join-Path $root ("source\文章配图\" + $slug)

if (-not (Test-Path -LiteralPath $postsDir)) {
    Write-Host "找不到 source\_posts 目录，请确认脚本放在 hexo-blog 根目录下"; exit 1
}

if (Test-Path -LiteralPath $postPath) {
    Write-Host "这篇文章已经存在了：source\_posts\$slug.md"
    Write-Host "直接打开给你编辑。"
    if (-not $NoOpen) { Start-Process $postPath }
    exit 0
}

New-Item -ItemType Directory -Path $imgDir -Force | Out-Null

$date = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
$content = @"
---
# 标题：显示在文章页顶部、列表卡片和浏览器标签上
title: "$Title"
# 发布时间：决定网址里的 /年/月/日/，发布后别随便改
date: $date
# 更新时间：留空就等于 date
updated:
# 列表封面图：首页卡片和文章页顶部的图，图片放在配图目录里
index_img: /文章配图/$slug/封面.png
# 标签：每行一个，写法  - "标签名"，可以写多个
tags:
# 分类：直接写分类名，只写一个，例如 NAS运维
categories: 未分类
# 关键词：给搜索引擎看，逗号分隔，例如 Windows,NAS,WebDAV
keywords:
# 描述：列表摘要和搜索结果里显示的那句话
description:
---

在这里开始写正文，Markdown 语法。

配图放在 source\文章配图\$slug\ 下，正文里这样引用：

![](/文章配图/$slug/图片名.png)
"@

[System.IO.File]::WriteAllText($postPath, $content, (New-Object System.Text.UTF8Encoding($false)))

Write-Host ""
Write-Host "已创建文章： source\_posts\$slug.md"
Write-Host "配图目录：   source\文章配图\$slug\"
Write-Host ""
Write-Host "写完后运行「发布文章.ps1」就能上线。"
if (-not $NoOpen) { Start-Process $postPath }

if ($Host.Name -eq 'ConsoleHost' -and -not $NoOpen) { Read-Host "`n按回车关闭窗口" | Out-Null }