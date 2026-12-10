# 旧版脚本：已废弃，仅保留为跳板
# 真正干活的是「发布文章.ps1」——请优先使用那个
Write-Host "deploy.ps1 已废弃，正在转调「发布文章.ps1」……"
Write-Host ""

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
& (Join-Path $root "发布文章.ps1")