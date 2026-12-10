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
title: "$Title"
date: $date
index_img: /文章配图/$slug/封面.png
categories:
  - ["未分类"]
tags: []
excerpt: ""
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