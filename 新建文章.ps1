# 新建文章：在 source\_posts 生成 md，并顺手建好配图文件夹
# 交互式填表头：标题 → 标签 → 分类 → 关键词 → 描述 → 封面图 → 是否加密 → 是否放下载入口
#
#   .\新建文章.ps1                          一项一项问
#   .\新建文章.ps1 -Title "文章标题"        标题先给，其余继续问
#   .\新建文章.ps1 -Title "标题" -Quiet     全部走默认值，不提问（批量用）
#   .\新建文章.ps1 -Title "标题" -Password "口令"   直接生成加密文章
#   .\新建文章.ps1 -NoDownload              不问下载入口（批量时省一步）

param(
    [string]$Title,
    [string]$Tags,
    [string]$Category,
    [string]$Keywords,
    [string]$Description,
    [string]$Cover,
    [string]$Password,  # 给了就加密这篇（写入表头 password 字段）
    [switch]$Quiet,     # 不提问，按默认值直接生成
    [switch]$NoDownload,# 不问他放不放下载入口（批量时用）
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
    $Cover = Read-Field "封面图文件名（放在配图目录下，回车=加密文章用默认加密封面、公开文章不用封面）" $Cover
}

# ---------- 是否加密 ----------
# 加密是前端加密：标题、摘要、封面仍公开，密码别用弱口令，也别存账号密码
function ConvertFrom-SecureStringText {
    param([Security.SecureString]$Secure)
    $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($Secure)
    try { return [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr) }
    finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr) }
}

if (-not $Quiet -and -not $Password) {
    Write-Host ""
    $ans = Read-Host "这篇要加密吗？输密码就加密，直接回车表示公开"
    if ("$ans".Trim()) {
        $Password = "$ans".Trim()
        Write-Host "（密码不会显示成星号，输错了可以现在重输一次）" -ForegroundColor DarkGray
        $again = Read-Host "再输一遍刚才的密码确认"
        if ("$again".Trim() -ne $Password) {
            Write-Host ""
            Write-Host "两次输入不一致，重新输一遍密码。" -ForegroundColor Yellow
            $sec = Read-Host "密码" -AsSecureString
            $Password = ConvertFrom-SecureStringText $sec
        }
        if ("$Password".Trim().Length -lt 4) {
            Write-Host ("密码太短（" + $Password.Length + " 位），加密基本等于没加密，建议至少 8 位。" ) -ForegroundColor Yellow
        }
        Write-Host "这篇会加密：标题和摘要仍公开，正文需要密码才能看。" -ForegroundColor Cyan
    }
    else {
        $Password = ""
    }
}

if (-not $Password) { $Password = "" }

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

# 加密文章的默认封面：没指定封面时统一用这张（source\images\加密默认封面.webp）
$DefaultEncryptedCover = "/images/加密默认封面.webp"
if ($Password -and -not $coverPath) {
    $coverPath = $DefaultEncryptedCover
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

$encryptYaml = ""
if ($Password) {
    $encryptYaml = "# 密码：填了就加密这篇（前端加密，别用弱密码）`r`npassword: $(Format-Scalar $Password)`r`n"
}

$content = @"
---
# 标题：显示在文章页顶部、列表卡片和浏览器标签上
title: "$($Title.Replace('\', '\\').Replace('"', '\"'))"
# 发布时间：决定网址里的 /年/月/日/，发布后别随便改
date: $date
# 更新时间：留空就等于 date
updated:
$encryptYaml# 列表封面图：首页卡片和文章页顶部的图，图片放在配图目录里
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

![](/文章配图/$slug/图片名.webp)
"@

# 空列表时去掉多余的空行，保持表头干净
$content = $content -replace "(?m)^tags:\r?\n\r?\n", "tags:`r`n"
$content = $content -replace "(?m)^keywords:\r?\n\r?\n", "keywords:`r`n"

# ---------- 下载入口 ----------
# 问一句这篇要不要放下载卡片：网盘链接（带提取码）或本站 files 目录直链
# 生成的 .dl-card 结构依赖两处全局资源，缺了也不报错，只是样式/复制按钮退化：
#   source\css\custom.css 的 .dl-card 段   样式
#   source\js\pan-copy.js                  复制按钮（在 _config.fluid.yml 的 custom_head 引入）
$dlBlocks = New-Object System.Collections.ArrayList

# 只转义真正会破坏 HTML 的五个字符，中文标点（· 「」之类）保持原样
function Escape-Html {
    param([string]$Text)
    if ($null -eq $Text) { return "" }
    return $Text.Replace('&', '&amp;').Replace('<', '&lt;').Replace('>', '&gt;').Replace('"', '&quot;')
}

function New-PanCardHtml {
    param([string]$Url, [string]$Code, [string]$Name, [string]$Note, [string]$Icon)
    $u = Escape-Html $Url
    $n = Escape-Html $Name
    $t = Escape-Html $Note
    $rows = @(
        '<div class="dl-card">'
        '  <div class="dl-card__row">'
        ('    <span class="dl-card__ico">' + $Icon + '</span>')
        '    <div class="dl-card__txt">'
        ('      <div class="dl-card__name">' + $n + '</div>')
        ('      <div class="dl-card__sub">' + $t + '</div>')
        '    </div>'
        ('    <a class="dl-card__btn" href="' + $u + '" target="_blank" rel="noopener nofollow">打开网盘</a>')
        '  </div>'
        '  <div class="dl-card__foot">'
    )
    if ($Code) {
        $c = Escape-Html $Code
        $share = Escape-Html ($Url + " 提取码：" + $Code)
        $rows += ('    <span>提取码 <code class="dl-card__code">' + $c + '</code></span>')
        $rows += ('    <button class="dl-card__copy" type="button" data-copy="' + $c + '">复制提取码</button>')
        $rows += ('    <button class="dl-card__copy" type="button" data-copy="' + $share + '">复制文案</button>')
    }
    else {
        $rows += '    <span class="dl-card__tip">这个链接没有提取码，打开后保存到自己的网盘即可</span>'
        $rows += ('    <button class="dl-card__copy" type="button" data-copy="' + $u + '">复制链接</button>')
    }
    $rows += '  </div>'
    $rows += '</div>'
    # 卡片内部不能有空行，否则 Markdown 渲染器会把 HTML 块截断成好几段
    return ($rows -join "`r`n")
}

function New-FileCardHtml {
    param([string]$Url, [string]$Name, [string]$Note)
    $u = Escape-Html $Url
    $n = Escape-Html $Name
    $t = Escape-Html $Note
    $d = Escape-Html $Name
    $rows = @(
        '<div class="dl-card">'
        '  <div class="dl-card__row">'
        '    <span class="dl-card__ico">📄</span>'
        '    <div class="dl-card__txt">'
        ('      <div class="dl-card__name">' + $n + '</div>')
        ('      <div class="dl-card__sub">' + $t + '</div>')
        '    </div>'
        ('    <a class="dl-card__btn" href="' + $u + '" download="' + $d + '">直接下载</a>')
        '  </div>'
        '</div>'
    )
    return ($rows -join "`r`n")
}

function Get-PanInfo {
    param([string]$Url)
    if ($Url -match 'pan\.baidu\.com') { return @{ Icon = '☁️'; Name = '百度网盘' } }
    if ($Url -match '(aliyundrive|alipan)\.com') { return @{ Icon = '🗂️'; Name = '阿里云盘' } }
    if ($Url -match 'lanzou[a-z]*\.(com|cn)') { return @{ Icon = '📦'; Name = '蓝奏云' } }
    if ($Url -match '123pan\.com') { return @{ Icon = '📁'; Name = '123 云盘' } }
    if ($Url -match 'pan\.quark\.cn') { return @{ Icon = '🌐'; Name = '夸克网盘' } }
    if ($Url -match 'drive\.google\.com') { return @{ Icon = '📀'; Name = 'Google Drive' } }
    return @{ Icon = '☁️'; Name = '网盘' }
}

if (-not $Quiet -and -not $NoDownload) {
    Write-Host ""
    Write-Host "这篇要放下载入口吗？" -ForegroundColor Cyan
    Write-Host "  1. 网盘链接（百度 / 阿里 / 蓝奏…，带提取码）"
    Write-Host "  2. 本站文件（复制到 source\files\，页面里直链下载）"
    Write-Host "  3. 不放"
    $dlKind = "$(Read-Host "选 1 / 2 / 3（直接回车 = 3）")".Trim()
    if (-not $dlKind) { $dlKind = "3" }

    while ($dlKind -eq "1" -or $dlKind -eq "2") {
        if ($dlKind -eq "1") {
            $panUrl = ""
            while ($true) {
                $panUrl = "$(Read-Host "网盘分享链接（例：https://pan.baidu.com/s/1AbCdEf?pwd=k9x2）")".Trim().Trim('"')
                if (-not $panUrl) { break }
                if ($panUrl -notmatch '^https?://') { $panUrl = "https://" + $panUrl }
                if ($panUrl -match '^https?://[^\s/]+\.[^\s/]+') { break }
                Write-Host "  看着不像网址，重输一次。" -ForegroundColor Yellow
            }

            if (-not $panUrl) {
                Write-Host "  没填链接，这一项跳过。" -ForegroundColor Yellow
            }
            else {
                # 百度网盘这类链接带 ?pwd=xxxx 时，打开发链会自动填好提取码
                $code = ""
                if ($panUrl -match '[?&]pwd=([0-9A-Za-z]+)') { $code = $Matches[1] }

                if ($code) { $codeTip = "提取码（回车 = 用链接里的 " + $code + "）" }
                else { $codeTip = "提取码（没有就直接回车）" }
                $inCode = "$(Read-Host $codeTip)".Trim()
                if ($inCode) { $code = $inCode }

                $info = Get-PanInfo $panUrl

                $dlName = "$(Read-Host "文件显示成什么名字（例：工具箱.zip，回车 = 下载文件）")".Trim()
                if (-not $dlName) { $dlName = "下载文件" }

                $dlNote = "$(Read-Host ("副标题（例：2.3 MB · 更新于 2026-12，回车 = " + $info.Name + "）"))".Trim()
                if (-not $dlNote) { $dlNote = $info.Name }

                [void]$dlBlocks.Add((New-PanCardHtml -Url $panUrl -Code $code -Name $dlName -Note $dlNote -Icon $info.Icon))
                Write-Host ("  已加网盘卡片：" + $info.Name + " · " + $dlName) -ForegroundColor Green
            }
        }
        else {
            $filePath = ""
            while ($true) {
                $filePath = "$(Read-Host "文件完整路径（可以把文件直接拖进这个窗口）")".Trim().Trim('"')
                if (-not $filePath) { break }
                if (Test-Path -LiteralPath $filePath -PathType Leaf) { break }
                Write-Host "  找不到这个文件，重输一次。" -ForegroundColor Yellow
            }

            if (-not $filePath) {
                Write-Host "  没给文件，这一项跳过。" -ForegroundColor Yellow
            }
            else {
                $filesDir = Join-Path $root "source\files"
                if (-not (Test-Path -LiteralPath $filesDir)) { New-Item -ItemType Directory -Path $filesDir -Force | Out-Null }

                $fileName = Split-Path -Leaf $filePath
                if ($fileName -notmatch '^[0-9A-Za-z][0-9A-Za-z._\-]*$') {
                    Write-Host "  文件名里有中文或空格，线上容易被 URL 编码搞乱（GitHub Pages 跑在 Linux 上，还区分大小写）。" -ForegroundColor Yellow
                    $newName = "$(Read-Host ("  存到站内叫什么（回车保持 " + $fileName + "）"))".Trim()
                    if ($newName) { $fileName = $newName }
                }

                $dest = Join-Path $filesDir $fileName
                $srcLen = (Get-Item -LiteralPath $filePath).Length
                if ((Test-Path -LiteralPath $dest) -and ((Get-Item -LiteralPath $dest).Length -eq $srcLen)) {
                    Write-Host ("  source\files\" + $fileName + " 已有同名同大小文件，直接引用。")
                }
                else {
                    Copy-Item -LiteralPath $filePath -Destination $dest -Force
                    Write-Host ("  已复制到 source\files\" + $fileName)
                }

                if ($srcLen -lt 1MB) { $sizeText = [string]([math]::Round($srcLen / 1KB)) + " KB" }
                else { $sizeText = [string]([math]::Round($srcLen / 1MB, 2)) + " MB" }
                if ($srcLen -ge 100MB) {
                    Write-Host "  注意：超过 GitHub 单文件 100 MB 的硬限制，推不上去，换网盘或对象存储。" -ForegroundColor Red
                }
                elseif ($srcLen -ge 20MB) {
                    Write-Host "  提醒：超过 20 MB，仓库会明显变大（GitHub 建议整体压在 1 GB 内）。" -ForegroundColor Yellow
                }

                # 中文名会被 EscapeDataString 编码成 %E5…，链接照样能用
                $urlPath = "/files/" + [uri]::EscapeDataString($fileName)
                [void]$dlBlocks.Add((New-FileCardHtml -Url $urlPath -Name $fileName -Note ("本站下载 · " + $sizeText)))
                Write-Host ("  已加下载卡片：" + $fileName + "（" + $sizeText + "）") -ForegroundColor Green
            }
        }

        $more = "$(Read-Host "还要再加一个下载项吗？(y/N)")".Trim()
        if ("$more" -match '^(y|Y)') {
            Write-Host "  这次放哪种？ 1. 网盘  2. 本站文件"
            $dlKind = "$(Read-Host "选 1 / 2")".Trim()
            if ($dlKind -ne "1" -and $dlKind -ne "2") { break }
        }
        else { break }
    }
}

# 卡片插在正文占位内容后面，位置自己挪；卡片之间留空行，卡片内部不留
if ($dlBlocks.Count -gt 0) {
    $content = $content.TrimEnd() + "`r`n`r`n" + '<!-- 下载卡片：位置随便挪，不需要就整块删掉 -->' + "`r`n" + (@($dlBlocks) -join "`r`n`r`n") + "`r`n"
}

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
Write-Host "封面图：     $(if ($coverPath) { if ($coverPath -eq $DefaultEncryptedCover) { "$coverPath（加密文章默认封面）" } else { $coverPath } } else { '未设置（列表卡片用主题默认图）' })"
if ($Password) {
    Write-Host "加密：       已加密（表头 password 字段），忘记密码只能改表头重新发布" -ForegroundColor Cyan
    Write-Host "             标题、摘要、封面仍公开，正文需要密码才能看"
}
else {
    Write-Host "加密：       未加密（公开文章）"
}
Write-Host "下载入口：   $(if ($dlBlocks.Count -gt 0) { '已插入 ' + $dlBlocks.Count + ' 张卡片（样式 /css/custom.css，复制脚本 /js/pan-copy.js）' } else { '没有' })"
Write-Host "写完后运行「发布文章.ps1」就能上线。"
if (-not $NoOpen) { Start-Process $postPath }

if ($Host.Name -eq 'ConsoleHost' -and -not $NoOpen) { Read-Host "`n按回车关闭窗口" | Out-Null }