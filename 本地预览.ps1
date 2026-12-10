# 本地预览：清缓存 → 重新生成 → 在浏览器打开 http://127.0.0.1:4000
# 看完按 Ctrl+C 结束

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $root

$port = 4000

# 找 node：系统安装的优先，找不到就用豆包运行时自带的
$nodeExe = (Get-Command node -ErrorAction SilentlyContinue).Source
if (-not $nodeExe) {
    $cand = Get-ChildItem "$env:LOCALAPPDATA\Doubao\User Data\sandbox_runtime\bases\*\node\node.exe" -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cand) { $nodeExe = $cand.FullName }
}
if (-not $nodeExe) {
    Write-Host "没找到 Node.js，请先安装 Node.js LTS（官网 nodejs.org），装完重开窗口再运行。"
    if ($Host.Name -eq 'ConsoleHost') { Read-Host "按回车关闭窗口" | Out-Null }
    exit 1
}

# 关掉上一次残留的预览服务，否则新内容会跑到旧窗口里
$old = Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue
if ($old) {
    Write-Host "关闭上一次残留的预览服务……"
    $old | ForEach-Object { Stop-Process -Id $_.OwningProcess -Force -ErrorAction SilentlyContinue }
    Start-Sleep -Milliseconds 800
}

Write-Host "正在清理旧缓存……"
& $nodeExe node_modules/hexo-cli/bin/hexo clean | Out-Null

Write-Host "正在生成站点……"
& $nodeExe node_modules/hexo-cli/bin/hexo generate
if ($LASTEXITCODE -ne 0) {
    Write-Host ""
    Write-Host "生成失败，把上面的报错发出来看看。"
    if ($Host.Name -eq 'ConsoleHost') { Read-Host "按回车关闭窗口" | Out-Null }
    exit 1
}

$postCount = (Get-ChildItem "source\_posts" -Filter *.md -ErrorAction SilentlyContinue | Measure-Object).Count
Write-Host ""
Write-Host "已生成 $postCount 篇文章，预览地址： http://127.0.0.1:$port"
Write-Host "改完文章保存后刷新浏览器即可；改了 _config.yml 或 _config.fluid.yml 需要按 Ctrl+C 重开本脚本。"
Write-Host ""

# 带时间戳打开，避开浏览器缓存
$stamp = Get-Date -Format "yyyyMMddHHmmss"
$job = Start-Job -ScriptBlock {
    param($u)
    Start-Sleep -Seconds 4
    Start-Process $u
} -ArgumentList "http://127.0.0.1:$port/?v=$stamp"

try {
    # 固定绑定 127.0.0.1，避免只监听 IPv6 导致浏览器打不开
    & $nodeExe node_modules/hexo-cli/bin/hexo server -p $port -i 127.0.0.1
}
finally {
    Remove-Job $job -Force -ErrorAction SilentlyContinue
}