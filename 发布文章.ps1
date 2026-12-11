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

# 先扫一遍有没有忘了替换的占位内容：红色提示行、默认标签、占位摘要
$todo = @()
foreach ($f in Get-ChildItem (Join-Path $root "source\_posts") -Filter *.md) {
    $head = (Get-Content -LiteralPath $f.FullName -TotalCount 40 -Encoding UTF8) -join "`n"
    if ($head -match 'style="color:red"') { $todo += "$($f.Name) → 正文顶部那段红色提示还没删" }
    if ($head -match '在这里写摘要') { $todo += "$($f.Name) → description 还是占位文字" }
    if ($head -match '- "标签[一二]"') { $todo += "$($f.Name) → tags 还是「标签一 / 标签二」" }
    if ($head -match '(?m)^\s+- 关键词一\s*$') { $todo += "$($f.Name) → keywords 还是「关键词一」" }
}
if ($todo.Count -gt 0) {
    Write-Host ""
    Write-Host "有文章还没替换表头里的占位内容，已停止，没推送：" -ForegroundColor Red
    $todo | ForEach-Object { Write-Host "  · $_" -ForegroundColor Red }
    Write-Host ""
    Write-Host "改完再跑一次就行。" -ForegroundColor Red
    if ($Host.Name -eq 'ConsoleHost' -and -not $NoPause) { Read-Host "按回车关闭窗口" | Out-Null }
    exit 1
}

& $nodeExe node_modules/hexo-cli/bin/hexo clean | Out-Null
$genText = (& $nodeExe node_modules/hexo-cli/bin/hexo generate 2>&1 | Out-String)
Write-Host $genText.Trim()
# Hexo 遇到 front matter 写坏时退出码仍是 0，只能看输出：
# 出现 YAMLException/ERROR，或者一行文件都没生成，都算失败
if ($LASTEXITCODE -ne 0 -or $genText -match 'YAMLException' -or $genText -match '(?m)^ERROR' -or $genText -match '0 files generated') {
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

git add -A
git commit -q -m ("deploy: " + (Get-Date -Format "yyyy-MM-dd HH:mm:ss")) 2>$null | Out-Null

Write-Host ""
Write-Host "[3/3] 推送到 GitHub……"

# hosts 里写死的那个 github IP 可能已经失效，那就会一直 push 失败。
# 这里先探一条能连上的 IP，用 curloptResolve 绕开 hosts 直连，不用管理员权限。
$goodIp = $null
foreach ($ip in @("140.82.112.3", "140.82.113.3", "140.82.114.3", "20.27.177.113", "4.237.22.38")) {
    $tcp = New-Object System.Net.Sockets.TcpClient
    if ($tcp.ConnectAsync($ip, 443).Wait(1500)) { $goodIp = $ip; $tcp.Close(); break }
    $tcp.Close()
}
if ($goodIp) { Write-Host "  改走 $goodIp 连 github.com" } else { Write-Host "  没探到可用 IP，按系统 DNS 试试" }

$ok = $false
for ($i = 1; $i -le $maxTry; $i++) {
    if ($goodIp) {
        git -c "http.curloptResolve=github.com:443:$goodIp" push -f origin main 2>&1 | Out-Null
    }
    else {
        git push -f origin main 2>&1 | Out-Null
    }
    if ($LASTEXITCODE -eq 0) { $ok = $true; break }
    Write-Host "  第 $i 次没连上，5 秒后重试……"
    Start-Sleep -Seconds 5
}
Pop-Location

if (-not $ok) {
    Write-Host ""
    Write-Host "推送失败：连不上 github.com。"
    Write-Host "先运行「修复GitHub连接.ps1」刷新 hosts 里的 IP，再回来重跑本脚本。"
    if ($Host.Name -eq 'ConsoleHost' -and -not $NoPause) { Read-Host "按回车关闭窗口" | Out-Null }
    exit 1
}

# 源码同步到 src 分支
git add -A
git diff --cached --quiet
if ($LASTEXITCODE -ne 0) {
    git commit -q -m ("post: " + (Get-Date -Format "yyyy-MM-dd HH:mm:ss")) 2>$null | Out-Null
    for ($i = 1; $i -le $maxTry; $i++) {
        if ($goodIp) {
            git -c "http.curloptResolve=github.com:443:$goodIp" push origin src 2>&1 | Out-Null
        }
        else {
            git push origin src 2>&1 | Out-Null
        }
        if ($LASTEXITCODE -eq 0) { break }
        Start-Sleep -Seconds 5
    }
}

Write-Host ""
Write-Host "发布完成，约 1 分钟后生效：http://blog.073877.xyz/"
if ($Host.Name -eq 'ConsoleHost' -and -not $NoPause) { Read-Host "按回车关闭窗口" | Out-Null }