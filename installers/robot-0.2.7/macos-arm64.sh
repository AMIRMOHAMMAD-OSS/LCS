#!/bin/bash
# First-time install and launch for Apple Silicon.
set -euo pipefail
base="$HOME/CT2-Studio"
app="$base/ct2-studio"
model="$base/model"
cache="$base/setup-cache"
releases="https://github.com/AMIRMOHAMMAD-OSS/LCS/releases/download"
uv_version="0.13.13"

verify() {
    local actual
    actual=$(/usr/bin/shasum -a 256 "$1") || return 1
    [[ ${actual%% *} == "$2" ]]
}

download_verified() {
    local url="$1" file="$2" digest="$3"
    if [[ -f "$file" ]] && verify "$file" "$digest"; then return 0; fi
    /usr/bin/curl -fL --retry 3 -o "$file" "$url"
    verify "$file" "$digest" || { echo "Download checksum mismatch: $file" >&2; exit 1; }
}

[[ $(uname -m) == arm64 ]] || { echo 'This installer needs an Apple Silicon Mac.' >&2; exit 1; }
if /usr/sbin/lsof -nP -iTCP:11436 -sTCP:LISTEN >/dev/null 2>&1; then
    echo 'Port 11436 is in use. If Robot is open, press Control+C in its terminal and run this command again.' >&2
    exit 1
fi
mkdir -p "$cache" "$model/checkpoints"
zip="$cache/ct2-studio-v0.2.7.zip"
download_verified "$releases/studio-v0.2.7/ct2-studio-v0.2.7.zip" "$zip" 6f92a306f0570ac0599c4a67936e28bfe8259f8e442217d1f6dce9825237405d
/usr/bin/unzip -oq "$zip" -d "$base"

uv_archive="$cache/uv-$uv_version-macos-arm64.tar.gz"
download_verified "https://github.com/astral-sh/uv/releases/download/$uv_version/uv-aarch64-apple-darwin.tar.gz" "$uv_archive" 9e859ab62a9ad9a37ad8f33bb6982fd1529f1d6cd166355b77eb30fec703a5e5
uv_dir="$cache/uv-$uv_version-macos-arm64"
mkdir -p "$uv_dir"
/usr/bin/tar -xzf "$uv_archive" -C "$uv_dir"
uv=$(/usr/bin/find "$uv_dir" -type f -name uv -print)
[[ -n "$uv" && -x "$uv" ]] || { echo 'The uv binary was missing from its archive.' >&2; exit 1; }
py="$app/.venv/bin/python"
if [[ ! -x "$py" ]]; then "$uv" venv --managed-python --python 3.11 "$app/.venv"; fi
"$uv" pip install --python "$py" -r "$app/requirements-ct2.txt"

ckpt="$model/checkpoints/update_000273192.ckpt"
if [[ ! -f "$ckpt" ]] || [[ $(/usr/bin/stat -f %z "$ckpt") -lt 1596499650 ]]; then
    /usr/bin/curl -fL --retry 3 -C - -o "$ckpt" "$releases/ct2-model-273192/update_000273192.ckpt"
fi
"$py" "$app/check_setup.py" --root "$model"
exec "$py" "$app/app.py" --root "$model" --device cpu --open-browser
