# 修复 GitHub 连接：自动挑一个能通的 IP 写进 hosts，解决 github.com 连不上/超时
# 候选来源：GitHub 官方 api.github.com/meta（每次运行实时拉取）+ 一份历史可用 IP
# 需要管理员权限，会自动申请提权

param([switch]$NoPause)

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "需要管理员权限，正在重新以管理员身份运行……"
    $argList = "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", "`"$PSCommandPath`""
    if ($NoPause) { $argList += "-NoPause" }
    Start-Process powershell -Verb RunAs -ArgumentList $argList
    exit
}

$probe = "https://github.com/fulei073877/fulei073877.github.io.git/info/refs?service=git-upload-pack"

# 历史验证过能通的 IP，排在最前面优先尝试
$static = @(
    "20.205.243.166",
    "20.200.245.247",
    "20.233.83.145",
    "20.26.156.215",
    "20.27.177.113",
    "20.175.192.147",
    "20.207.73.82",
    "20.199.39.232",
    "20.29.134.23",
    "4.237.22.38",
    "4.208.26.197",
    "4.228.31.150",
    "4.225.11.194",
    "20.217.135.5",
    "20.250.119.67",
    "140.82.112.3",
    "140.82.113.3",
    "140.82.114.3",
    "140.82.116.3"
)

# 把小网段展开成几个具体地址（/28 ~ /30，更大的网段只取开头几个）
function Expand-Range([string]$cidr) {
    $parts = $cidr -split "/"
    $ip = $parts[0]
    $bits = [int]$parts[1]
    $octets = $ip -split "\."
    $base = ([int]$octets[0] * 16777216) + ([int]$octets[1] * 65536) + ([int]$octets[2] * 256) + [int]$octets[3]
    $size = [math]::Pow(2, 32 - $bits)
    $take = [math]::Min([int]$size, 8)
    for ($i = 1; $i -lt $take; $i++) {
        $n = $base + $i
        $a = [math]::Floor($n / 16777216) % 256
        $b = [math]::Floor($n / 65536) % 256
        $c = [math]::Floor($n / 256) % 256
        $d = $n % 256
        "$a.$b.$c.$d"
    }
}

function Get-OfficialIPs {
    $result = @()
    try {
        $meta = Invoke-RestMethod -Uri "https://api.github.com/meta" -TimeoutSec 15 -UseBasicParsing
        foreach ($range in @($meta.git) + @($meta.web) + @($meta.hooks)) {
            if ($range -match ":") { continue }
            if ($range -match "/32$") {
                $result += ($range -split "/")[0]
            }
            elseif ($range -match "/(2[89]|30)$") {
                $result += Expand-Range $range
            }
        }
    }
    catch {
        Write-Host "（拉取官方 IP 列表失败，只用内置列表）"
    }
    return $result
}

Write-Host "正在收集候选项……"
$official = Get-OfficialIPs
$all = @($static + $official) | Where-Object { $_ } | Select-Object -Unique | Select-Object -First 60
Write-Host ("共 " + $all.Count + " 个候选地址，开始逐个实测")
Write-Host ""

$good = $null
$index = 0
foreach ($ip in $all) {
    $index++

    # 先快速判断 443 端口通不通，省掉大量无谓等待
    $tcp = New-Object Net.Sockets.TcpClient
    $ok = $false
    try {
        $ar = $tcp.BeginConnect($ip, 443, $null, $null)
        $ok = $ar.AsyncWaitHandle.WaitOne(900) -and $tcp.Connected
    }
    catch { $ok = $false }
    finally { $tcp.Close() }

    if (-not $ok) {
        Write-Host ("[{0}/{1}] {2}  端口不通" -f $index, $all.Count, $ip)
        continue
    }

    $code = & curl.exe -sS -o NUL -w "%{http_code}" --max-time 6 --resolve "github.com:443:$ip" $probe 2>$null
    if ($code -eq "200") {
        Write-Host ("[{0}/{1}] {2}  可用" -f $index, $all.Count, $ip) -ForegroundColor Green
        $good = $ip
        break
    }
    else {
        Write-Host ("[{0}/{1}] {2}  握手失败({3})" -f $index, $all.Count, $ip, $code)
    }
}

if (-not $good) {
    Write-Host ""
    Write-Host "所有候选地址都不通。当前网络对 GitHub 限制较严，建议开代理后再试。"
    if (-not $NoPause) { Read-Host "按回车关闭窗口" | Out-Null }
    exit 1
}

$hostsPath = Join-Path $env:SystemRoot "System32\drivers\etc\hosts"
$backup = $hostsPath + ".bak"
Copy-Item -LiteralPath $hostsPath -Destination $backup -Force

$lines = @(Get-Content -LiteralPath $hostsPath | Where-Object { $_ -notmatch "github\.com" -and $_ -notmatch "GitHub" })
$lines += "# GitHub 访问（由脚本写入：" + (Get-Date -Format "yyyy-MM-dd HH:mm") + "）"
$lines += ($good + " github.com")
[System.IO.File]::WriteAllText($hostsPath, (($lines -join "`r`n") + "`r`n"), (New-Object System.Text.UTF8Encoding($false)))

ipconfig /flushdns | Out-Null

Write-Host ""
Write-Host ("已把 github.com 指向 " + $good + "（原文件备份在 hosts.bak）")
Write-Host "复测中……"
$code = & curl.exe -sS -o NUL -w "%{http_code}" --max-time 10 $probe 2>$null
if ($code -eq "200") {
    Write-Host "连接正常，现在可以发布文章了。" -ForegroundColor Green
}
else {
    Write-Host "复测不通。这个 IP 可能刚被限速，隔几分钟再运行一次本脚本即可。"
}

if (-not $NoPause) { Read-Host "`n按回车关闭窗口" | Out-Null }