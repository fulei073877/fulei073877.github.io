# 修复 GitHub 连接：自动挑一个能通的 IP 写进 hosts，解决 github.com 连不上 / 超时
# 候选来源：GitHub 官方 api.github.com/meta（每次实时拉取）+ 一份历史可用 IP
#
# 流程：探测候选 → 写入 hosts → 复测。复测不通自动换下一个候选；
#       全都不行时弹出菜单，可以「重新检测」或「手动指定 IP」反复试，不用关窗口重开。
#
#   .\修复GitHub连接.ps1                   自动探测 + 写入 + 复测（失败可循环重试）
#   .\修复GitHub连接.ps1 -DryRun           只探测，不改 hosts
#   .\修复GitHub连接.ps1 -Ip 140.82.112.3  指定 IP，先验证再写入
#   .\修复GitHub连接.ps1 -Manual           只做手动挑选
#
# 备份：只有一个固定文件 hosts.bak（和 hosts 同目录），每次运行直接覆盖，
#       不再生成 hosts.bak-20251214-101500 这种带时间戳的一堆快照。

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

    $code = "$(& curl.exe -sS -o NUL -w "%{http_code}" --max-time 6 --resolve "github.com:443:$Address" $probe 2>$null)"
    if ($code -eq "200") { return "OK" }
    if ($code -eq "000" -or $code -eq "") { return "握手失败(000，完全连不上)" }
    return ("握手失败(" + $code + ")")
}

# 用系统解析（也就是走 hosts）测一次，和刚才的 --resolve 不是一回事
function Test-GitDirect {
    $code = "$(& curl.exe -sS -o NUL -w "%{http_code}" --max-time 10 $probe 2>$null)"
    if ($code -eq "") { $code = "000" }
    return $code
}

function Set-HostsIp {
    param([string]$Address, [string]$HostsPath)
    $lines = @(Get-Content -LiteralPath $HostsPath | Where-Object { $_ -notmatch "github\.com" -and $_ -notmatch "GitHub" })
    $lines += "# GitHub 访问（由脚本写入：" + (Get-Date -Format "yyyy-MM-dd HH:mm") + "）"
    $lines += ($Address + " github.com")
    [System.IO.File]::WriteAllText($HostsPath, (($lines -join "`r`n") + "`r`n"), (New-Object System.Text.UTF8Encoding($false)))
    ipconfig /flushdns | Out-Null
}

$hostsPath = Join-Path $env:SystemRoot "System32\drivers\etc\hosts"
$backup = $hostsPath + ".bak"

# 备份只有一个固定文件，每次运行直接覆盖；备份内容永远去掉脚本自己写的 github.com 行
function Backup-Hosts {
    $lines = @(Get-Content -LiteralPath $hostsPath | Where-Object { $_ -notmatch "github\.com" -and $_ -notmatch "GitHub" })
    [System.IO.File]::WriteAllText($backup, (($lines -join "`r`n") + "`r`n"), (New-Object System.Text.UTF8Encoding($false)))
    Write-Host ("原 hosts 已备份（直接覆盖旧备份）：" + $backup)
}

function Restore-Hosts {
    if (-not (Test-Path -LiteralPath $backup)) {
        Write-Host "没找到备份文件，没法还原。"
        return
    }
    Copy-Item -LiteralPath $backup -Destination $hostsPath -Force
    ipconfig /flushdns | Out-Null
    Write-Host "hosts 已还原成备份内容。"
}

function Get-Candidates {
    param([string]$FixedIp)
    if ($FixedIp) { return @($FixedIp.Trim()) }
    $official = Get-OfficialIPs
    $list = @(@($static + $official) | Where-Object { $_ } | Select-Object -Unique)
    return @($list | Select-Object -First 60)
}

# 收集握手能通过的地址，够 $Want 个就提前结束
function Find-GoodIps {
    param([string[]]$Candidates, [int]$Want = 3)
    $found = New-Object System.Collections.ArrayList
    $index = 0
    foreach ($addr in $Candidates) {
        $index++
        $result = Test-GitIp $addr
        if ($result -eq "OK") {
            [void]$found.Add($addr)
            Write-Host ("[{0}/{1}] {2}  可用（已找到 {3} 个）" -f $index, $Candidates.Count, $addr, $found.Count) -ForegroundColor Green
            if ($found.Count -ge $Want) { break }
        }
        else {
            Write-Host ("[{0}/{1}] {2}  {3}" -f $index, $Candidates.Count, $addr, $result)
        }
    }
    return @($found.ToArray())
}

$good = $null
$backedUp = $false
$round = 0
$fixedIp = $Ip

while (-not $good) {
    $round++
    Write-Host ""
    if ($round -gt 1) { Write-Host ("—— 第 " + $round + " 轮检测 ——") -ForegroundColor Cyan }
    Write-Host "正在收集候选项……"
    $candidates = @(Get-Candidates -FixedIp $fixedIp)
    $fixedIp = $null
    Write-Host ("共 " + $candidates.Count + " 个候选地址，开始逐个实测")
    Write-Host ""

    $verified = @(Find-GoodIps -Candidates $candidates)

    if ($DryRun) {
        Write-Host ""
        if ($verified.Count -eq 0) {
            Write-Host "没探到可用地址。"
            exit 1
        }
        Write-Host "可用地址（没有改 hosts）："
        $verified | ForEach-Object { Write-Host ("  " + $_) }
        Write-Host ""
        Write-Host "想用其中某个就跑： .\修复GitHub连接.ps1 -Ip 地址"
        exit 0
    }

    if ($verified.Count -eq 0) {
        Write-Host ""
        Write-Host "这一轮一个可用地址都没探到（TCP/TLS 握手就没通）。" -ForegroundColor Yellow
        Write-Host "多半是当前网络对 GitHub 限制较严，或者需要走代理。"
    }
    else {
        if (-not $backedUp) { Backup-Hosts; $backedUp = $true }
        if (-not $Manual) {
            foreach ($cand in $verified) {
                Write-Host ("把 github.com 指向 " + $cand + "，复测中……")
                Set-HostsIp $cand $hostsPath
                $code = Test-GitDirect
                if ($code -eq "200") { $good = $cand; break }
                if ($code -eq "000") {
                    Write-Host "  复测没通过（状态码 000，完全连不上），换下一个候选"
                }
                else {
                    Write-Host ("  复测没通过（状态码 " + $code + "），换下一个候选")
                }
            }
        }
    }

    if ($good) { break }

    # ---------- 失败后的菜单：不再直接关窗口 ----------
    if ($NoPause -or $Host.Name -ne 'ConsoleHost') {
        Write-Host ""
        Write-Host "非交互模式，直接退出。"
        exit 1
    }

    Write-Host ""
    Write-Host "接下来怎么办？" -ForegroundColor Cyan
    Write-Host "  1. 重新检测（重新拉候选，再来一轮）"
    Write-Host "  2. 手动指定一个 IP 再试"
    Write-Host "  3. 还原 hosts 并退出"
    Write-Host "  4. 保持现状退出"
    $ans = "$(Read-Host "输入序号（直接回车 = 1）")".Trim()
    if (-not $ans) { $ans = "1" }

    if ($ans -eq "1") {
        continue
    }
    elseif ($ans -eq "2") {
        if ($verified.Count -gt 0) {
            Write-Host "握手能通过的地址："
            for ($i = 0; $i -lt $verified.Count; $i++) { Write-Host ("  {0}. {1}" -f ($i + 1), $verified[$i]) }
            $pick = "$(Read-Host "输入序号，或直接粘一个 IP")".Trim()
        }
        else {
            $pick = "$(Read-Host "粘一个你想试的 IP")".Trim()
        }

        if (-not $pick) {
            Write-Host "没输入，回到菜单。"
            continue
        }
        if ($pick -match '^\d+$' -and $verified.Count -gt 0 -and [int]$pick -ge 1 -and [int]$pick -le $verified.Count) {
            $pick = $verified[[int]$pick - 1]
        }
        if ($pick -notmatch '^\d{1,3}(\.\d{1,3}){3}$') {
            Write-Host ($pick + " 不像 IPv4 地址，回到菜单。")
            continue
        }

        if (-not $backedUp) { Backup-Hosts; $backedUp = $true }
        Write-Host ("先验证 " + $pick + " 能不能握手……")
        $r = Test-GitIp $pick
        if ($r -ne "OK") {
            Write-Host ("  这个地址不行：" + $r + "，回到菜单。")
            continue
        }
        Write-Host ("把 github.com 指向 " + $pick + "，复测中……")
        Set-HostsIp $pick $hostsPath
        $code = Test-GitDirect
        if ($code -eq "200") {
            $good = $pick
        }
        else {
            Write-Host ("  还是不通（状态码 " + $code + "），回到菜单。")
        }
    }
    elseif ($ans -eq "3") {
        Restore-Hosts
        Write-Host ""
        Write-Host "已退出。想再试一次就重跑本脚本。"
        Read-Host "按回车关闭窗口" | Out-Null
        exit 1
    }
    elseif ($ans -eq "4") {
        Write-Host ""
        Write-Host "保持现状退出。hosts 里可能还留着刚才写进去的地址，连不上时记得跑一遍本脚本。"
        Read-Host "按回车关闭窗口" | Out-Null
        exit 1
    }
    else {
        Write-Host "没看懂这个选项，回到菜单。"
    }
}

Write-Host ""
Write-Host ("github.com → " + $good + "，hosts 已更新。") -ForegroundColor Green
Write-Host "连接正常，现在可以发布文章了。以后又连不上，重跑本脚本即可。"
if (-not $NoPause -and $Host.Name -eq 'ConsoleHost') { Read-Host "`n按回车关闭窗口" | Out-Null }
