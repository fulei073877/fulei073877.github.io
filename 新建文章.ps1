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
# 标题里的反斜杠和双引号要做转义，否则会把 front matter 写坏
$titleYaml = $Title.Replace('\', '\\').Replace('"', '\"')

$content = @"
---
# 标题：显示在文章页顶部、列表卡片和浏览器标签上
title: "$titleYaml"
# 发布时间：决定网址里的 /年/月/日/，发布后别随便改
date: $date
# 更新时间：留空就等于 date
updated:
# 列表封面图：首页卡片和文章页顶部的图，图片放在配图目录里
index_img: /文章配图/$slug/封面.png
# 标签：每行一个，写法  - "标签名"，可以写多个
tags:
  - "标签一"
  - "标签二"
# 分类：直接写分类名，只写一个，例如 - ["随笔"]
categories:
    - ["随笔"]
# 关键词：给搜索引擎看，逗号分隔，例如 Windows,NAS,WebDAV
keywords:
   - 关键词一
# 描述：列表摘要和搜索结果里显示的那句话（必须写成一整行，断行会导致整站生成失败）
description: 在这里写摘要，一整行，不要换行。
---

<p style="color:red">表头这 4 处要换成你的内容：tags 标签、categories 分类、keywords 关键词、description 摘要；封面图记得放一张 封面.png。写完把这段红色提示删掉，没删发布脚本会拦住不让发。</p>

在这里开始写正文，Markdown 语法。

配图放在 source\文章配图\$slug\ 下，正文里这样引用：

![](/文章配图/$slug/图片名.png)
"@

[System.IO.File]::WriteAllText($postPath, $content, (New-Object System.Text.UTF8Encoding($false)))

# 自检：用 Hexo 自带的解析器读一遍刚写的 front matter，写坏了当场就能发现
$nodeExe = (Get-Command node -ErrorAction SilentlyContinue).Source
$fmStatus = "未检查"
if ($nodeExe -and (Test-Path (Join-Path $root "node_modules\hexo-front-matter"))) {
    $env:FM_CHECK_PATH = $postPath
    $fmOut = & $nodeExe -e "try{require('hexo-front-matter').parse(require('fs').readFileSync(process.env.FM_CHECK_PATH,'utf8'));console.log('OK')}catch(e){console.log('FAIL: '+e.message)}" 2>&1
    Remove-Item Env:\FM_CHECK_PATH -ErrorAction SilentlyContinue
    if ("$fmOut".Trim() -eq "OK") { $fmStatus = "front matter 解析通过" }
    else { $fmStatus = "front matter 有问题 → $fmOut" }
}

Write-Host ""
Write-Host "已创建文章： source\_posts\$slug.md"
Write-Host "配图目录：   source\文章配图\$slug\"
Write-Host "格式自检：   $fmStatus"
Write-Host ""
Write-Host "———— 表头里需要你替换的地方 ————" -ForegroundColor Red
Write-Host "  tags         标签，一行一个，例：- `"Hexo`"" -ForegroundColor Red
Write-Host "  categories   分类，改方括号里的字，例：- [`"随笔`"]" -ForegroundColor Red
Write-Host "  keywords     关键词，一行一个" -ForegroundColor Red
Write-Host "  description  摘要，只能写一行，断行会让整站生成失败" -ForegroundColor Red
Write-Host "  封面图       往 source\文章配图\$slug\ 里放一张 封面.png，缺了首页卡片是裂图" -ForegroundColor Red
Write-Host ""
Write-Host "正文顶部还有一行红色提示，写完删掉；不删的话发布脚本会拦下来。" -ForegroundColor Red
Write-Host ""
Write-Host "写完后运行「发布文章.ps1」就能上线。"
if (-not $NoOpen) { Start-Process $postPath }

if ($Host.Name -eq 'ConsoleHost' -and -not $NoOpen) { Read-Host "`n按回车关闭窗口" | Out-Null }