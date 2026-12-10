# 修复 GitHub 连接：自动挑一个能通的 IP 写进 hosts，解决 github.com 连不上/超时
# 需要管理员权限，会自动申请提权

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "需要管理员权限，正在重新以管理员身份运行……"
    Start-Process powershell -Verb RunAs -ArgumentList "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", "`"$PSCommandPath`""
    exit
}

$candidates = @(
    "20.205.243.166",
    "20.200.245.247",
    "20.233.83.145",
    "20.26.156.215",
    "20.27.177.113",
    "140.82.112.3",
    "140.82.114.3",
    "4.237.22.38"
)

$probe = "https://github.com/fulei073877/fulei073877.github.io.git/info/refs?service=git-upload-pack"
$good = $null

foreach ($ip in $candidates) {
    Write-Host ("测试 " + $ip + " ……") -NoNewline
    $code = & curl.exe -sS -o NUL -w "%{http_code}" --max-time 8 --resolve "github.com:443:$ip" $probe 2>$null
    if ($code -eq "200") {
        Write-Host " 可用"
        $good = $ip
        break
    }
    Write-Host " 不通"
}

if (-not $good) {
    Write-Host ""
    Write-Host "所有候选 IP 都不通，说明当前网络对 GitHub 限制较严，建议开代理后再试。"
    Read-Host "按回车关闭窗口" | Out-Null
    exit 1
}

$hostsPath = Join-Path $env:SystemRoot "System32\drivers\etc\hosts"
$backup = $hostsPath + ".bak"
Copy-Item -LiteralPath $hostsPath -Destination $backup -Force

$lines = Get-Content -LiteralPath $hostsPath | Where-Object { $_ -notmatch "^\s*[0-9\.]+\s+github\.com\s*$" }
$lines += "# GitHub 访问（由脚本写入：" + (Get-Date -Format "yyyy-MM-dd HH:mm") + "）"
$lines += ($good + " github.com")
[System.IO.File]::WriteAllText($hostsPath, (($lines -join "`r`n") + "`r`n"), (New-Object System.Text.UTF8Encoding($false)))

ipconfig /flushdns | Out-Null

Write-Host ""
Write-Host ("已把 github.com 指向 " + $good + "（原文件备份在 hosts.bak）")
Write-Host "验证连接……"
$code = & curl.exe -sS -o NUL -w "%{http_code}" --max-time 10 https://github.com/fulei073877/fulei073877.github.io.git/info/refs?service=git-upload-pack 2>$null
if ($code -eq "200") { Write-Host "连接正常，现在可以发布文章了。" }
else { Write-Host "仍然不通，可以隔几分钟再运行一次，或换网络/开代理。" }

Read-Host "`n按回车关闭窗口" | Out-Null