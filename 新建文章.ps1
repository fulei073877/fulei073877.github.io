# 新建文章：在 source\_posts 生成 md，并顺手建好配图文件夹
# 交互式填表头：标题 → 标签 → 分类 → 关键词 → 描述 → 封面图，逐项回车确认
#
#   .\新建文章.ps1                          一项一项问
#   .\新建文章.ps1 -Title "文章标题"        标题先给，其余继续问
#   .\新建文章.ps1 -Title "标题" -Quiet     全部走默认值，不提问（批量用）

param(
    [string]$Title,
    [string]$Tags,
    [string]$Category,
    [string]$Keywords,
    [string]$Description,
    [string]$Cover,
    [switch]$Quiet,     # 不提问，按默认值直接生成
    [switch]$NoOpen     # 只生成文件，不自动打开编辑器
)

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $root

# YAML 标量：含冒号、井号、引号这类字符时自动加引号，避免把表头写坏
function Format-Scalar {
    param([string]$Value)
    if ($null -eq $Value) { return '""' }
    $v = $Value.Trim()
    if ($v -eq "") { return '""' }
    if ($v -match '[:#\[\]\{\}\&\*!\|>''"%@`]' -or $v -match '^\s|\s$' -or $v -match '^[\-\?\:]') {
        return '"' + $v.Replace('\', '\\').Replace('"', '\"') + '"'
    }
    return $v
}

function Read-Field {
    param([string]$Prompt, [string]$Default = "")
    if ($Default) {
        $line = Read-Host ("{0}（回车用「{1}」）" -f $Prompt, $Default)
    }
    else {
        $line = Read-Host ("{0}（回车跳过）" -f $Prompt)
    }
    if ("$line".Trim()) { return "$line".Trim() }
    return $Default
}

# ---------- 标题 ----------
if (-not $Title) {
    $Title = Read-Host "请输入文章标题（中文也可以）"
}
$Title = "$Title".Trim()
if (-not $Title) { Write-Host "标题为空，已取消"; exit 1 }

# ---------- 文件名 ----------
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

# ---------- 逐项填表头 ----------
if (-not $Quiet) {
    Write-Host ""
    Write-Host ("标题：" + $Title) -ForegroundColor Cyan
    Write-Host "接着把下面几项填完，直接回车表示用方括号里的值。" -ForegroundColor Cyan
    Write-Host ""

    $Tags = Read-Field "标签，多个用逗号隔开，例：Hexo,建站,主题" $Tags
    $Category = Read-Field "分类，只填一个" $(if ($Category) { $Category } else { "随笔" })
    $Keywords = Read-Field "关键词，多个用逗号隔开，回车就用标签" $Keywords
    $Description = Read-Field "描述，显示在列表卡片和搜索结果里，一行写完" $Description
    $Cover = Read-Field "封面图文件名（放在配图目录下，回车表示不用封面图）" $Cover
}

if (-not $Category) { $Category = "随笔" }

# 标签、关键词统一拆成列表
function Split-List([string]$Text) {
    if (-not $Text) { return @() }
    return @($Text -split '[,，、;；]' | ForEach-Object { $_.Trim().Trim('"') } | Where-Object { $_ })
}

$tagList = Split-List $Tags
$keyList = Split-List $Keywords
if ($keyList.Count -eq 0) { $keyList = $tagList }

# 封面：填的是文件名就拼到配图目录，填 / 开头就当成站内绝对路径
# 留空 = 不用封面图，列表卡片走主题默认随机图（避免指向不存在的图片导致裂图）
$coverPath = ""
if ($Cover) {
    if ($Cover.StartsWith("/")) {
        $coverPath = $Cover
        $coverDisk = Join-Path $root ("source" + $Cover.Replace('/', '\'))
    } else {
        $coverPath = "/文章配图/$slug/$Cover"
        $coverDisk = Join-Path $imgDir $Cover
    }
    if (-not (Test-Path -LiteralPath $coverDisk)) {
        Write-Host ""
        Write-Host ("提示：图片 " + $Cover + " 还不存在，已把封面留空（列表会用主题默认图）。") -ForegroundColor Yellow
        Write-Host ("把图放到 " + $imgDir + " 后，把表头的 index_img 改成 /文章配图/$slug/$Cover 即可。") -ForegroundColor Yellow
        $coverPath = ""
    }
}

# ---------- 拼表头 ----------
$date = Get-Date -Format "yyyy-MM-dd HH:mm:ss"

$tagsYaml = ""
if ($tagList.Count -gt 0) {
    $tagsYaml = ($tagList | ForEach-Object { '  - "' + $_.Replace('\', '\\').Replace('"', '\"') + '"' }) -join "`r`n"
}
$keyYaml = ""
if ($keyList.Count -gt 0) {
    $keyYaml = ($keyList | ForEach-Object { '   - ' + (Format-Scalar $_) }) -join "`r`n"
}

$content = @"
---
# 标题：显示在文章页顶部、列表卡片和浏览器标签上
title: "$($Title.Replace('\', '\\').Replace('"', '\"'))"
# 发布时间：决定网址里的 /年/月/日/，发布后别随便改
date: $date
# 更新时间：留空就等于 date
updated:
# 列表封面图：首页卡片和文章页顶部的图，图片放在配图目录里
index_img: $coverPath
# 标签：每行一个，写法  - "标签名"，可以写多个
tags:
$tagsYaml
# 分类：直接写分类名，只写一个，例如 - 随笔
categories:
    - $(Format-Scalar $Category)
# 关键词：给搜索引擎看，逗号分隔，例如 Windows,NAS,WebDAV
keywords:
$keyYaml
# 描述：列表摘要和搜索结果里显示的那句话（必须写成一整行，断行会导致整站生成失败）
description: $(Format-Scalar $Description)
---

在这里开始写正文，Markdown 语法。

配图放在 source\文章配图\$slug\ 下，正文里这样引用：

![](/文章配图/$slug/图片名.png)
"@

# 空列表时去掉多余的空行，保持表头干净
$content = $content -replace "(?m)^tags:\r?\n\r?\n", "tags:`r`n"
$content = $content -replace "(?m)^keywords:\r?\n\r?\n", "keywords:`r`n"

# ---------- 生成前确认 ----------
if (-not $Quiet) {
    Write-Host ""
    Write-Host "———— 将要写入的表头 ————" -ForegroundColor Cyan
    ($content -split "(?m)^---`r?$")[1].Trim() | Write-Host
    Write-Host ""
    $yes = Read-Host "确认生成？(Y/n)"
    if ("$yes".Trim() -and "$yes".Trim() -notmatch '^(y|Y)') {
        Write-Host "已取消，没有创建文件。"
        exit 0
    }
}

New-Item -ItemType Directory -Path $imgDir -Force | Out-Null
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
Write-Host "封面图：     $(if ($coverPath) { $coverPath } else { '未设置（列表卡片用主题默认图）' })"
Write-Host "写完后运行「发布文章.ps1」就能上线。"
if (-not $NoOpen) { Start-Process $postPath }

if ($Host.Name -eq 'ConsoleHost' -and -not $NoOpen) { Read-Host "`n按回车关闭窗口" | Out-Null }