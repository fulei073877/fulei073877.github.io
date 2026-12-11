# 清空博客：把站点清理到「可以重新部署」的状态
# 默认只列清单，什么都不删。所有删除都进回收站，删错了能还原。
#
#   .\清空博客.ps1                              只体检，列清单
#   .\清空博客.ps1 -Clean                       清构建产物（public、db.json、发布快照）
#   .\清空博客.ps1 -Wipe -Backup                连文章和配图一起清，先打包备份
#   .\清空博客.ps1 -Wipe -Backup -Redeploy      清完重装依赖并重新生成

param(
    [switch]$Clean,      # 清构建产物
    [switch]$Wipe,       # 连同文章、配图一起清（含 node_modules）
    [switch]$Pages,      # 连 about / ai / links / nav / suibi 这些自定义页面一起清
    [switch]$Backup,     # 删之前先打一个 zip 备份
    [switch]$Redeploy,   # 清完重新装依赖并生成站点
    [switch]$Yes         # 跳过交互确认（谨慎使用）
)

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $root

Add-Type -AssemblyName Microsoft.VisualBasic
$uiOpt = [Microsoft.VisualBasic.FileIO.UIOption]::OnlyErrorDialogs
$rbOpt = [Microsoft.VisualBasic.FileIO.RecycleOption]::SendToRecycleBin

# 审计日志：只追加，不覆盖
$logDir = Join-Path $root ".disk-manager\audit"
if (-not (Test-Path -LiteralPath $logDir)) { New-Item -ItemType Directory -Path $logDir -Force | Out-Null }
$logFile = Join-Path $logDir ((Get-Date -Format "yyyy-MM-dd") + ".log")

function Write-Audit {
    param([string]$Type, [string]$Path, [string]$Status, [string]$Note = "")
    $line = "{0}`t{1}`t{2}`t{3}`t{4}" -f (Get-Date -Format "yyyy-MM-dd HH:mm:ss"), $Type, $Path, $Status, $Note
    Add-Content -LiteralPath $logFile -Value $line -Encoding UTF8
}

function Get-SizeMB {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return 0 }
    $item = Get-Item -LiteralPath $Path -Force
    if ($item.PSIsContainer) {
        $sum = (Get-ChildItem -LiteralPath $Path -Recurse -File -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum
    }
    else { $sum = $item.Length }
    if (-not $sum) { return 0 }
    return [math]::Round($sum / 1MB, 1)
}

# 唯一允许的删除方式：送进回收站，不用 Remove-Item
function Remove-ToRecycle {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return }
    $item = Get-Item -LiteralPath $Path -Force
    try {
        if ($item.PSIsContainer) {
            [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteDirectory($item.FullName, $uiOpt, $rbOpt)
        }
        else {
            [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile($item.FullName, $uiOpt, $rbOpt)
        }
        Write-Host ("  已入回收站：" + $item.Name)
        Write-Audit "删除" $item.FullName "已入回收站"
    }
    catch {
        Write-Host ("  失败：" + $item.Name + " → " + $_.Exception.Message)
        Write-Audit "删除" $item.FullName "失败" $_.Exception.Message
    }
}

# ---------- 盘点 ----------
$buildItems = @()
foreach ($p in @("public", "db.json", ".deploy_git", ".workbuddy\draft\deploy-site")) {
    if (Test-Path -LiteralPath $p) { $buildItems += (Get-Item -LiteralPath $p -Force) }
}

$posts = @()
if (Test-Path -LiteralPath "source\_posts") {
    $posts = @(Get-ChildItem -LiteralPath "source\_posts" -Filter *.md -File -Force)
}
$imgDirs = @()
if (Test-Path -LiteralPath "source\文章配图") {
    $imgDirs = @(Get-ChildItem -LiteralPath "source\文章配图" -Directory -Force)
}

$pageDirs = @()
foreach ($p in @("source\about", "source\ai", "source\links", "source\nav", "source\suibi")) {
    if (Test-Path -LiteralPath $p) { $pageDirs += (Get-Item -LiteralPath $p -Force) }
}

$nodeModules = "$root\node_modules"

Write-Host ""
Write-Host "====== 清空博客 · 当前内容 ======"
Write-Host ""
Write-Host "A 组：构建产物（删了会自动重新生成）"
if ($buildItems.Count -eq 0) { Write-Host "   （没有）" }
foreach ($i in $buildItems) { Write-Host ("   {0,-32} {1,8} MB" -f $i.FullName.Replace($root + "\", ""), (Get-SizeMB $i.FullName)) }

Write-Host ""
Write-Host ("B 组：文章 {0} 篇，配图目录 {1} 个（成品，只有 -Wipe 才会动）" -f $posts.Count, $imgDirs.Count)
foreach ($f in $posts) { Write-Host ("   " + $f.Name) }
foreach ($d in $imgDirs) { Write-Host ("   " + $d.Name + "\  (" + (Get-SizeMB $d.FullName) + " MB)") }

Write-Host ""
Write-Host ("C 组：自定义页面 {0} 个（只有 -Pages 才会动，删了菜单会回落到 _config.fluid.yml 那份）" -f $pageDirs.Count)
foreach ($d in $pageDirs) { Write-Host ("   " + $d.Name.Replace($root + "\", "")) }

Write-Host ""
Write-Host "不动的东西：.git（提交历史）、_config.yml、_config.fluid.yml、themes\、package.json、各种 .ps1 脚本"
Write-Host ""

# ---------- 执行范围 ----------
$doBuild = $Clean -or $Wipe
$doPosts = $Wipe
$doPages = $Pages

if (-not $doBuild -and -not $doPosts -and -not $doPages) {
    Write-Host "当前是只读清单模式，没有删除任何文件。"
    Write-Host "要清理就加参数："
    Write-Host "  -Clean                        只清 A 组"
    Write-Host "  -Wipe -Backup                 清 A 组 + B 组（先备份）"
    Write-Host "  -Wipe -Backup -Pages          再加上 C 组"
    Write-Host "  -Wipe -Backup -Pages -Redeploy 清完直接重装依赖并重新生成"
    Write-Host ""
    Write-Audit "扫描" $root "完成" ("构建产物 " + $buildItems.Count + " 项，文章 " + $posts.Count + " 篇")
    exit 0
}

# ---------- 二次确认 ----------
if (-not $Yes) {
    $scope = @()
    if ($doBuild) { $scope += "A 组构建产物" }
    if ($doPosts) { $scope += ("B 组 " + $posts.Count + " 篇文章和 " + $imgDirs.Count + " 个配图目录") }
    if ($doPages) { $scope += ("C 组 " + $pageDirs.Count + " 个页面") }
    Write-Host ("即将清理：" + ($scope -join "，"))
    Write-Host "全部送进回收站，可以从回收站还原。"
    $ans = Read-Host "确认请输入：清空"
    if ("$ans".Trim() -ne "清空") {
        Write-Host "已取消，什么都没删。"
        exit 0
    }
}

# ---------- 备份 ----------
if ($Backup -and ($doPosts -or $doPages)) {
    $ts = Get-Date -Format "yyyyMMdd-HHmmss"
    $bakDir = Join-Path $root "_backup"
    if (-not (Test-Path -LiteralPath $bakDir)) { New-Item -ItemType Directory -Path $bakDir -Force | Out-Null }
    $zip = Join-Path $bakDir ("博客备份-" + $ts + ".zip")

    $targets = @()
    if (Test-Path -LiteralPath "source\_posts") { $targets += (Resolve-Path "source\_posts").Path }
    if (Test-Path -LiteralPath "source\文章配图") { $targets += (Resolve-Path "source\文章配图").Path }
    foreach ($d in $pageDirs) { $targets += $d.FullName }
    foreach ($f in @("_config.yml", "_config.fluid.yml", "package.json")) {
        if (Test-Path -LiteralPath $f) { $targets += (Resolve-Path $f).Path }
    }

    if ($targets.Count -gt 0) {
        Write-Host ""
        Write-Host "正在打包备份……"
        try {
            Compress-Archive -LiteralPath $targets -DestinationPath $zip -CompressionLevel Optimal -Force
            Write-Host ("备份完成：" + $zip)
            Write-Audit "备份" $zip "完成"
        }
        catch {
            Write-Host ("备份失败：" + $_.Exception.Message)
            Write-Host "备份没成功就不往下删了，先处理备份问题。"
            Write-Audit "备份" $zip "失败" $_.Exception.Message
            exit 1
        }
    }
}

# ---------- 删除 ----------
if ($doBuild) {
    Write-Host ""
    Write-Host "清理 A 组（构建产物）……"
    foreach ($i in $buildItems) { Remove-ToRecycle $i.FullName }
    if ($Wipe -and (Test-Path -LiteralPath $nodeModules)) { Remove-ToRecycle $nodeModules }
}

if ($doPosts) {
    Write-Host ""
    Write-Host "清理 B 组（文章和配图）……"
    foreach ($f in $posts) { Remove-ToRecycle $f.FullName }
    foreach ($d in $imgDirs) { Remove-ToRecycle $d.FullName }
}

if ($doPages) {
    Write-Host ""
    Write-Host "清理 C 组（自定义页面）……"
    foreach ($d in $pageDirs) { Remove-ToRecycle $d.FullName }
}

Write-Audit "清空" $root "完成" ("构建产物 " + $buildItems.Count + "，文章 " + $posts.Count + "，配图 " + $imgDirs.Count + "，页面 " + $pageDirs.Count)

# ---------- 重新部署 ----------
if ($Redeploy) {
    Write-Host ""
    Write-Host "开始重新部署……"
    $nodeExe = (Get-Command node -ErrorAction SilentlyContinue).Source
    if (-not $nodeExe) {
        $cand = Get-ChildItem "$env:LOCALAPPDATA\Doubao\User Data\sandbox_runtime\bases\*\node\node.exe" -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($cand) { $nodeExe = $cand.FullName }
    }
    if (-not $nodeExe) {
        Write-Host "没找到 Node.js，依赖装不了。装完 Node.js LTS 再跑一次。"
        exit 1
    }
    if (-not (Test-Path -LiteralPath $nodeModules)) {
        $npm = (Get-Command npm.cmd -ErrorAction SilentlyContinue).Source
        if (-not $npm) { $npm = (Get-Command npm -ErrorAction SilentlyContinue).Source }
        if (-not $npm) { Write-Host "没找到 npm，没法装依赖。"; exit 1 }
        Write-Host "重装依赖（npm install）……"
        & $npm install
    }
    Write-Host "重新生成站点……"
    & $nodeExe "node_modules/hexo-cli/bin/hexo" generate
    if ($LASTEXITCODE -eq 0) { Write-Host "生成完成，public 已重建。" }
    else { Write-Host "生成失败，把上面的报错发出来看看。" }
    Write-Audit "重建" $root "完成" ""
}

Write-Host ""
Write-Host "====== 完成 ======"
Write-Host "回收站里可以整体还原；备份 zip 在 _backup\ 下（如果用了 -Backup）。"
Write-Host "要重新上线，先确认依赖和配置，再跑「发布文章.ps1」。"
Write-Host ""

if ($Host.Name -eq 'ConsoleHost' -and -not $Yes) { Read-Host "按回车关闭窗口" | Out-Null }