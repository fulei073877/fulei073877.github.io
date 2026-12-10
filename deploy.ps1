# 一键发布：重新生成站点并推送到 GitHub Pages
# 用法：在项目目录执行  powershell -ExecutionPolicy Bypass -File .\deploy.ps1
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$site = Join-Path $root ".workbuddy\draft\deploy-site"
$repo = "https://github.com/fulei073877/fulei073877.github.io.git"

Push-Location $root
node node_modules/hexo-cli/bin/hexo clean
node node_modules/hexo-cli/bin/hexo generate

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
git commit -m ("deploy: " + (Get-Date -Format "yyyy-MM-dd HH:mm:ss")) | Out-Null
git push -f origin main
Pop-Location

# 源代码同步到 src 分支，便于换机器后继续写
git add -A
git diff --cached --quiet
if ($LASTEXITCODE -ne 0) {
    git commit -m ("post: " + (Get-Date -Format "yyyy-MM-dd HH:mm:ss")) | Out-Null
    git push origin src
}
Pop-Location

Write-Host "发布完成：https://fulei073877.github.io/ （Pages 构建约 1 分钟后生效）"