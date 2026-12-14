# 发布文章：重新生成站点 → 推送网站到 GitHub Pages → 同步源码
# 网络连不上 github.com 时会自动重试

param([switch]$NoPause)   # 加 -NoPause 则结束时不停留（计划任务里用）

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$site = Join-Path $root ".workbuddy\draft\deploy-site"
$repo = "https://github.com/fulei073877/fulei073877.github.io.git"
$maxTry = 8

Set-Location $root

# 找 node：系统安装的优先，找不到就用豆包运行时自带的
$nodeExe = (Get-Command node -ErrorAction SilentlyContinue).Source
if (-not $nodeExe) {
    $cand = Get-ChildItem "$env:LOCALAPPDATA\Doubao\User Data\sandbox_runtime\bases\*\node\node.exe" -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cand) { $nodeExe = $cand.FullName }
}
if (-not $nodeExe) {
    Write-Host "没找到 Node.js，请先安装 Node.js LTS（官网 nodejs.org），装完重开窗口再运行。"
    if ($Host.Name -eq 'ConsoleHost' -and -not $NoPause) { Read-Host "按回车关闭窗口" | Out-Null }
    exit 1
}

Write-Host "[1/3] 生成站点……"
& $nodeExe node_modules/hexo-cli/bin/hexo clean | Out-Null
$genText = (& $nodeExe node_modules/hexo-cli/bin/hexo generate 2>&1 | Out-String)
Write-Host $genText.Trim()
# Hexo 遇到 front matter 写坏时退出码仍是 0，只能看输出：
# 出现 YAMLException/ERROR，或者一行文件都没生成，都算失败
if ($LASTEXITCODE -ne 0 -or $genText -match 'YAMLException' -or $genText -match '(?m)^\s*ERROR' -or $genText -match '(?m)^\s*INFO\s+0 files generated') {
    Write-Host ""
    Write-Host "生成失败，已停止（没有推送，线上不会变成半截内容）。"
    Write-Host "上面如果出现 YAMLException，多半是某篇文章开头 --- 之间的内容写坏了："
    Write-Host "  · description 被回车断成了两行"
    Write-Host "  · 缩进用了 Tab 或者少了空格"
    Write-Host "  · 冒号后面没空格，比如 categories:随笔"
    if ($Host.Name -eq 'ConsoleHost' -and -not $NoPause) { Read-Host "按回车关闭窗口" | Out-Null }
    exit 1
}

Write-Host ""
Write-Host "[2/3] 准备站点目录……"
if (-not (Test-Path (Join-Path $site ".git"))) {
    New-Item -ItemType Directory -Path $site -Force | Out-Null
    robocopy (Join-Path $root "public") $site /E /NFL /NDL /NJH /NJS /NP | Out-Null
    Push-Location $site
    git init -b main | Out-Null
    git remote add origin $repo
}
else {
    robocopy (Join-Path $root "public") $site /MIR /XD (Join-Path $site ".git") /NFL /NDL /NJH /NJS /NP | Out-Null
    Push-Location $site
}

# 仓库根目录的 README.md 一起带到线上根目录，这样 GitHub 仓库首页有说明看
# （/MIR 只镜像 public，放在根目录的 README 不手动拷就会被清掉）
$readme = Join-Path $root "README.md"
if (Test-Path -LiteralPath $readme) { Copy-Item -LiteralPath $readme -Destination (Join-Path $site "README.md") -Force }

# 快照仓库是独立 git 仓库，不继承主仓库身份；缺身份时 commit 会失败，
# 表现为「推送失败」但其实是根本没有可推送的提交，所以先补齐身份
$idName = git -C $root config --get user.name
$idMail = git -C $root config --get user.email
if (-not $idName) { $idName = "fulei073877" }
if (-not $idMail) { $idMail = "306111564@163.com" }
if (-not (git config --local --get user.name)) { git config --local user.name $idName }
if (-not (git config --local --get user.email)) { git config --local user.email $idMail }

git add -A
git commit -q -m ("deploy: " + (Get-Date -Format "yyyy-MM-dd HH:mm:ss")) 2>$null | Out-Null

# 没有 HEAD 说明这次提交没成功（不是「没有改动」那种情况）
git rev-parse --verify HEAD 2>$null | Out-Null
if ($LASTEXITCODE -ne 0) {
    Write-Host ""
    Write-Host "提交失败：快照仓库里没有生成提交，所以没有东西可推送。"
    Write-Host "手动修一次（只需一次）："
    Write-Host "  cd `"$site`""
    Write-Host "  git config user.name `"$idName`""
    Write-Host "  git config user.email `"$idMail`""
    Pop-Location
    if ($Host.Name -eq 'ConsoleHost' -and -not $NoPause) { Read-Host "按回车关闭窗口" | Out-Null }
    exit 1
}

Write-Host ""
Write-Host "[3/3] 推送到 GitHub……"

$ok = $false
$pushOut = ""
for ($i = 1; $i -le $maxTry; $i++) {
    $pushOut = (git push -f origin main 2>&1 | Out-String)
    if ($LASTEXITCODE -eq 0) { $ok = $true; break }
    Write-Host "  第 $i 次没推上去，5 秒后重试……"
    Start-Sleep -Seconds 5
}
Pop-Location

if (-not $ok) {
    Write-Host ""
    Write-Host "推送失败，git 的最后报错："
    ($pushOut -split "`r?`n" | Where-Object { $_.Trim() } | Select-Object -Last 4) | ForEach-Object { Write-Host "  $_" }
    Write-Host ""
    if ($pushOut -match 'Could not resolve|Failed to connect|Connection|timed out|TLS|RPC failed') {
        Write-Host "看起来是网络问题：先运行「修复GitHub连接.ps1」刷新 hosts 里的 IP，再回来重跑本脚本。"
    }
    else {
        Write-Host "报错不像网络问题，先按上面的提示处理；需要时把报错原文发给助手。"
    }
    exit 1
}

# 源码同步到 src 分支
# 先把工作区改动落成一个提交（如果已经手动提交过就跳过），
# 再看本地有没有 src 上还没有的提交 —— 有就推，别只看暂存区。
git add -A
git diff --cached --quiet
if ($LASTEXITCODE -ne 0) {
    git commit -q -m ("post: " + (Get-Date -Format "yyyy-MM-dd HH:mm:ss")) 2>$null | Out-Null
}
$pendingSrc = (git log origin/src..HEAD --oneline 2>$null | Measure-Object).Count
if (-not $pendingSrc -or $pendingSrc -gt 0) {
    $srcOk = $false
    $srcOut = ""
    for ($i = 1; $i -le $maxTry; $i++) {
        $srcOut = (git push origin src 2>&1 | Out-String)
        if ($LASTEXITCODE -eq 0) { $srcOk = $true; break }
        Start-Sleep -Seconds 5
    }
    if (-not $srcOk) {
        Write-Host ""
        Write-Host "提醒：网站已经发布成功，但源码没同步到 src 分支（不影响线上）。"
        ($srcOut -split "`r?`n" | Where-Object { $_.Trim() } | Select-Object -Last 3) | ForEach-Object { Write-Host "  $_" }
        if ($srcOut -match 'behind|non-fast-forward|rejected') {
            Write-Host "  本地和远端 src 分叉了，确认本地是最新源码后可以用：git push -f origin src"
        }
    }
}

Write-Host ""
Write-Host "发布完成，约 1 分钟后生效：http://blog.073877.xyz/"
if ($Host.Name -eq 'ConsoleHost' -and -not $NoPause) { Read-Host "按回车关闭窗口" | Out-Null }