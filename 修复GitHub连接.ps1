# 修复 GitHub 连接：自动挑一个能通的 IP 写进 hosts，解决 github.com 连不上/超时
# 候选来源：GitHub 官方 api.github.com/meta（每次运行实时拉取）+ 一份历史可用 IP
# 写进 hosts 后会复测；复测不通会自动换下一个候选，全都试完还不行可以手动挑
#
#   .\修复GitHub连接.ps1              自动探测 + 自动切换 + 复测
#   .\修复GitHub连接.ps1 -DryRun      只探测，不改 hosts
#   .\修复GitHub连接.ps1 -Ip 140.82.112.3   指定 IP，先验证再写入
#   .\修复GitHub连接.ps1 -Manual      探测完让我自己选

param(
    [string]$Ip,
    [switch]$Manual,
    [switch]$DryRun,
    [switch]$NoPause
)

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin -and -not $DryRun) {
    Write-Host "需要管理员权限（要改 hosts），正在重新以管理员身份运行……"
    $argList = @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", "`"$PSCommandPath`"")
    if ($Ip) { $argList += @("-Ip", $Ip) }
    if ($Manual) { $argList += "-Manual" }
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

# 返回 OK / 端口不通 / 握手失败(状态码)
function Test-GitIp {
    param([string]$Address)
    $tcp = New-Object Net.Sockets.TcpClient
    try {
        $ar = $tcp.BeginConnect($Address, 443, $null, $null)
        $ok = $ar.AsyncWaitHandle.WaitOne(900) -and $tcp.Connected
    }
    catch { $ok = $false }
    finally { $tcp.Close() }

    if (-not $ok) { return "端口不通" }

    $code = & curl.exe -sS -o NUL -w "%{http_code}" --max-time 6 --resolve "github.com:443:$Address" $probe 2>$null
    if ("$code" -eq "200") { return "OK" }
    return ("握手失败(" + $code + ")")
}

# 用系统解析（也就是走 hosts）测一次，和刚才的 --resolve 不是一回事
function Test-GitDirect {
    $code = & curl.exe -sS -o NUL -w "%{http_code}" --max-time 10 $probe 2>$null
    return "$code"
}

function Set-HostsIp {
    param([string]$Address, [string]$HostsPath)
    $lines = @(Get-Content -LiteralPath $HostsPath | Where-Object { $_ -notmatch "github\.com" -and $_ -notmatch "GitHub" })
    $lines += "# GitHub 访问（由脚本写入：" + (Get-Date -Format "yyyy-MM-dd HH:mm") + "）"
    $lines += ($Address + " github.com")
    [System.IO.File]::WriteAllText($HostsPath, (($lines -join "`r`n") + "`r`n"), (New-Object System.Text.UTF8Encoding($false)))
    ipconfig /flushdns | Out-Null
}

# ---------- 收集候选 ----------
Write-Host "正在收集候选项……"
if ($Ip) {
    $all = @($Ip.Trim())
}
else {
    $official = Get-OfficialIPs
    $all = @($static + $official) | Where-Object { $_ } | Select-Object -Unique | Select-Object -First 60
}
Write-Host ("共 " + $all.Count + " 个候选地址，开始逐个实测")
Write-Host ""

# ---------- 探测：收集握手能通过的地址 ----------
$verified = @()
$index = 0
foreach ($addr in $all) {
    $index++
    $result = Test-GitIp $addr
    if ($result -eq "OK") {
        Write-Host ("[{0}/{1}] {2}  可用（{3}/3）" -f $index, $all.Count, $addr, ($verified.Count + 1)) -ForegroundColor Green
        $verified += $addr
        if ($verified.Count -ge 3) { break }
    }
    else {
        Write-Host ("[{0}/{1}] {2}  {3}" -f $index, $all.Count, $addr, $result)
    }
}

Write-Host ""
if ($verified.Count -eq 0) {
    Write-Host "一个可用地址都没探到。当前网络对 GitHub 限制较严，建议开代理后再试。"
    if ($NoPause) { exit 1 }
    if ($Host.Name -eq 'ConsoleHost') { Read-Host "按回车关闭窗口" | Out-Null }
    exit 1
}

if ($DryRun) {
    Write-Host "可用地址（没有改 hosts）："
    $verified | ForEach-Object { Write-Host ("  " + $_) }
    Write-Host ""
    Write-Host "想用其中某个就跑： .\修复GitHub连接.ps1 -Ip 地址"
    exit 0
}

# ---------- 写入 + 复测，不通就换下一个 ----------
$hostsPath = Join-Path $env:SystemRoot "System32\drivers\etc\hosts"
$backup = $hostsPath + ".bak-" + (Get-Date -Format "yyyyMMdd-HHmmss")
Copy-Item -LiteralPath $hostsPath -Destination $backup -Force
Write-Host ("原 hosts 已备份：" + $backup)
Write-Host ""

$good = $null
if (-not $Manual) {
    foreach ($cand in $verified) {
        Write-Host ("把 github.com 指向 " + $cand + "，复测中……")
        Set-HostsIp $cand $hostsPath
        $code = Test-GitDirect
        if ($code -eq "200") {
            $good = $cand
            Write-Host "连接正常，现在可以发布文章了。" -ForegroundColor Green
            break
        }
        Write-Host ("  复测没通过（状态码 " + $code + "），换下一个候选")
    }
}

# ---------- 手动挑选 ----------
if (-not $good) {
    Write-Host ""
    Write-Host "自动尝试的地址写进 hosts 后复测都没过。握手能通过的地址是："
    for ($i = 0; $i -lt $verified.Count; $i++) { Write-Host ("  {0}. {1}" -f ($i + 1), $verified[$i]) }

    $pick = $null
    if ((-not $NoPause) -or $Manual) {
        $ans = Read-Host "输入序号或直接粘一个 IP 再试（回车退出）"
        if ("$ans".Trim()) {
            $t = "$ans".Trim()
            if ($t -match '^\d+$' -and [int]$t -ge 1 -and [int]$t -le $verified.Count) {
                $pick = $verified[[int]$t - 1]
            }
            else { $pick = $t }
        }
    }

    if ($pick) {
        Write-Host ("把手动选的 " + $pick + " 写进去，复测中……")
        Set-HostsIp $pick $hostsPath
        $code = Test-GitDirect
        if ($code -eq "200") {
            $good = $pick
            Write-Host "连接正常，现在可以发布文章了。" -ForegroundColor Green
        }
        else {
            Write-Host ("还是不通（状态码 " + $code + "）。")
        }
    }
}

# ---------- 全失败就还原 ----------
if (-not $good) {
    Copy-Item -LiteralPath $backup -Destination $hostsPath -Force
    ipconfig /flushdns | Out-Null
    Write-Host ""
    Write-Host "所有候选都不行，已把 hosts 还原成原样。"
    Write-Host "这种情况多半是整个网络对 GitHub 有限制，开代理（或者换手机热点）后再跑一次。"
    if (-not $NoPause -and $Host.Name -eq 'ConsoleHost') { Read-Host "按回车关闭窗口" | Out-Null }
    exit 1
}

Write-Host ""
Write-Host ("github.com → " + $good + "，hosts 已更新。")
Write-Host "以后又连不上，重跑本脚本即可；发布脚本里也有自己的兜底，不必每次都跑。"
if (-not $NoPause -and $Host.Name -eq 'ConsoleHost') { Read-Host "`n按回车关闭窗口" | Out-Null }