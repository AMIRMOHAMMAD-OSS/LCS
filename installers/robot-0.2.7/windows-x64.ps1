# First-time install and launch for 64-bit Windows.
$ErrorActionPreference = 'Stop'
$base = Join-Path $env:USERPROFILE 'CT2-Studio'
$app = Join-Path $base 'ct2-studio'
$model = Join-Path $base 'model'
$cache = Join-Path $base 'setup-cache'
$weights = Join-Path $model 'checkpoints'
$releases = 'https://github.com/AMIRMOHAMMAD-OSS/LCS/releases/download'
$uvVersion = '0.13.13'

function Invoke-Checked([string]$program, [string[]]$arguments) {
    & $program @arguments
    if ($LASTEXITCODE -ne 0) { throw "$program exited with code $LASTEXITCODE." }
}

function Get-VerifiedZip($url, $file, $digest) {
    if ((Test-Path -LiteralPath $file -PathType Leaf) -and (Get-FileHash -LiteralPath $file).Hash -eq $digest) { return }
    Invoke-Checked 'curl.exe' @('-fL', '--retry', '3', '-o', $file, $url)
    if ((Get-FileHash -LiteralPath $file).Hash -ne $digest) { throw "Download checksum mismatch: $file" }
}

if ([Net.NetworkInformation.IPGlobalProperties]::GetIPGlobalProperties().GetActiveTcpListeners().Port -contains 11436) {
    throw 'Port 11436 is in use. If Robot is open, press Ctrl+C in its terminal and run this command again.'
}
New-Item -ItemType Directory -Force -Path $cache, $weights | Out-Null
$zip = Join-Path $cache 'ct2-studio-v0.2.7.zip'
Get-VerifiedZip "$releases/studio-v0.2.7/ct2-studio-v0.2.7.zip" $zip '6f92a306f0570ac0599c4a67936e28bfe8259f8e442217d1f6dce9825237405d'
Expand-Archive -LiteralPath $zip -DestinationPath $base -Force

$uvZip = Join-Path $cache "uv-$uvVersion-win64.zip"
$uvDir = Join-Path $cache "uv-$uvVersion-win64"
Get-VerifiedZip "https://github.com/astral-sh/uv/releases/download/$uvVersion/uv-x86_64-pc-windows-msvc.zip" $uvZip 'b656d0fee47bfac6d2656743c74131b248aaadcfa7359fa0b0c05b07d8ed576a'
Expand-Archive -LiteralPath $uvZip -DestinationPath $uvDir -Force
$uv = (Get-ChildItem -LiteralPath $uvDir -Filter uv.exe -Recurse -File | Select-Object -First 1).FullName
if (-not $uv) { throw 'The uv binary was missing from its archive.' }
$venv = Join-Path $app '.venv'
$py = Join-Path $venv 'Scripts\python.exe'
if (-not (Test-Path -LiteralPath $py -PathType Leaf)) {
    Invoke-Checked $uv @('venv', '--managed-python', '--python', '3.11', $venv)
}
Invoke-Checked $uv @('pip', 'install', '--python', $py, '--index-url', 'https://download.pytorch.org/whl/cpu', 'torch==2.9.1')
Invoke-Checked $uv @('pip', 'install', '--python', $py, '-r', (Join-Path $app 'requirements-ct2.txt'))

$ckpt = Join-Path $weights 'update_000273192.ckpt'
if (-not (Test-Path -LiteralPath $ckpt -PathType Leaf) -or (Get-Item -LiteralPath $ckpt).Length -lt 1596499650) {
    Invoke-Checked 'curl.exe' @('-fL', '--retry', '3', '-C', '-', '-o', $ckpt, "$releases/ct2-model-273192/update_000273192.ckpt")
}
Invoke-Checked $py @((Join-Path $app 'check_setup.py'), '--root', $model)
Invoke-Checked $py @((Join-Path $app 'app.py'), '--root', $model, '--device', 'cpu', '--open-browser')
