# 本地预览：生成站点并在浏览器打开 http://localhost:4000
# 看完按 Ctrl+C 结束

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $root

Write-Host "正在生成站点……"
node node_modules/hexo-cli/bin/hexo generate
if ($LASTEXITCODE -ne 0) {
    Write-Host "生成失败，把上面的报错发出来看看。"
    if ($Host.Name -eq 'ConsoleHost') { Read-Host "按回车关闭窗口" | Out-Null }
    exit 1
}

$job = Start-Job -ScriptBlock { Start-Sleep -Seconds 3; Start-Process "http://localhost:4000" }

Write-Host ""
Write-Host "预览地址： http://localhost:4000"
Write-Host "改完文章保存后刷新浏览器即可，按 Ctrl+C 结束预览。"
Write-Host ""

try {
    node node_modules/hexo-cli/bin/hexo server -p 4000
}
finally {
    Remove-Job $job -Force -ErrorAction SilentlyContinue
}