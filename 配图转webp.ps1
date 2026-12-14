# 配图转 WebP：把文章配图批量压成 .webp（顺手工具，不是日常必用脚本）
#
#   .\配图转webp.ps1                       压缩 source\文章配图 下所有 PNG/JPG
#   .\配图转webp.ps1 -Dir "source\images"   只压指定目录
#   .\配图转webp.ps1 -Quality 78 -MaxWidth 1400
#
# 说明：
#   · 在原目录生成同名 .webp，不删除原图（删不删由你决定，删也要走回收站）
#   · 转完记得把 markdown 里的 .png/.jpg 后缀改成 .webp，否则页面会 404 裂图
#   · 依赖 sharp，首次运行会自动装到 .tools\webp（已 gitignore，不进仓库）

param(
    [string]$Dir = "source\文章配图",
    [int]$Quality = 82,
    [int]$MaxWidth = 1600
)

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $root

$node = (Get-Command node -ErrorAction SilentlyContinue).Source
if (-not $node) {
    Write-Host "找不到 node，请先安装 Node.js（当前站用的是 22 LTS）" -ForegroundColor Red
    exit 1
}

$target = Resolve-Path -LiteralPath $Dir -ErrorAction SilentlyContinue
if (-not $target) {
    Write-Host "目录不存在：$Dir" -ForegroundColor Red
    exit 1
}

# sharp 装在 .tools\webp，避免污染项目依赖
$tools = Join-Path $root ".tools\webp"
if (-not (Test-Path -LiteralPath (Join-Path $tools "node_modules\sharp"))) {
    Write-Host "首次运行，正在安装 sharp（约 30 MB，只装这一次）……" -ForegroundColor Cyan
    New-Item -ItemType Directory -Force -Path $tools | Out-Null
    Push-Location $tools
    npm init -y 2>&1 | Out-Null
    npm install sharp --no-audit --no-fund 2>&1 | Out-Null
    Pop-Location
    if (-not (Test-Path -LiteralPath (Join-Path $tools "node_modules\sharp"))) {
        Write-Host "sharp 安装失败，检查一下网络或 npm 源" -ForegroundColor Red
        exit 1
    }
}

$runner = Join-Path $tools "run.js"
$js = @'
const sharp = require('sharp');
const fs = require('fs');
const path = require('path');

const root = process.env.WEBP_DIR;
const quality = Number(process.env.WEBP_Q || 82);
const maxWidth = Number(process.env.WEBP_W || 1600);

function walk(dir, out = []) {
  for (const ent of fs.readdirSync(dir, { withFileTypes: true })) {
    const p = path.join(dir, ent.name);
    if (ent.isDirectory()) walk(p, out);
    else if (/\.(png|jpe?g)$/i.test(ent.name)) out.push(p);
  }
  return out;
}

(async () => {
  const files = walk(root);
  if (!files.length) {
    console.log('这个目录里没有 PNG / JPG，没什么可转的。');
    return;
  }
  const rows = [];
  for (const file of files) {
    const out = file.replace(/\.(png|jpe?g)$/i, '.webp');
    const before = fs.statSync(file).size;
    const meta = await sharp(file).metadata();
    let pipeline = sharp(file).rotate();
    if (meta.width > maxWidth) pipeline = pipeline.resize({ width: maxWidth });
    await pipeline.webp({ quality, effort: 6, smartSubsample: true }).toFile(out);
    const after = fs.statSync(out).size;
    rows.push({
      文件: path.relative(root, out),
      原KB: Math.round(before / 1024),
      新KB: Math.round(after / 1024),
      降幅: Math.round((1 - after / before) * 100) + '%'
    });
  }
  const sb = rows.reduce((a, r) => a + r.原KB, 0);
  const sa = rows.reduce((a, r) => a + r.新KB, 0);
  console.table(rows);
  console.log(`合计 ${rows.length} 张：${sb} KB -> ${sa} KB，节省 ${Math.round((1 - sa / sb) * 100)}%`);
  console.log('原图没删。确认没问题后自己删，并把 markdown 里的后缀改成 .webp。');
})();
'@
[System.IO.File]::WriteAllText($runner, $js, (New-Object System.Text.UTF8Encoding($false)))

$env:WEBP_DIR = $target.Path
$env:WEBP_Q = $Quality
$env:WEBP_W = $MaxWidth
& $node $runner
Remove-Item Env:\WEBP_DIR, Env:\WEBP_Q, Env:\WEBP_W -ErrorAction SilentlyContinue
