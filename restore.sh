#!/bin/bash
# Recover the original ZIP on macOS with the separate transfer key.
set -euo pipefail
umask 077
cd "$(dirname "$0")"
hash=6dba4161b9ea70f5f9b5936a9bd4c4f08a8c32c04328d8c9ddecd128af6383a7
iv=38b4002b8c7a232ee13ff274720dd4c7
out="$HOME/Desktop/CrystalDrift-V100.zip"
exists() {
    [[ -e "$out" || -L "$out" ]]
}
if exists; then
    if [[ -f "$out" && "$(shasum -a 256 "$out" | cut -d' ' -f1)" == "$hash" ]]; then
        printf 'Already verified %s\n' "$out"
        exit 0
    fi
    echo "Another file already exists at $out. Move it before restoring." >&2
    exit 1
fi
[[ -d "$HOME/Desktop" ]] || { echo 'Desktop directory is missing.' >&2; exit 1; }
parts=(parts/v100.[0-9][0-9][0-9])
[[ ${#parts[@]} -eq 100 ]] || { echo 'Incomplete clone. Expected 100 parts.' >&2; exit 1; }
printf 'Paste the transfer key and press Return (input hidden): ' >&2
IFS= read -rs key
printf '\n' >&2
[[ $key =~ ^[[:xdigit:]]{64}$ ]] || { echo 'Expected a 64-character hexadecimal key.' >&2; exit 1; }
tmp=$(mktemp "$HOME/Desktop/.CrystalDrift.XXXXXXXX")
trap 'rm -f "$tmp"' EXIT
trap 'exit 1' HUP INT TERM
if ! cat "${parts[@]}" | openssl enc -d -aes-256-cbc -nosalt -iv "$iv" -K "$key" -out "$tmp"; then
    echo 'Could not decrypt. Check the key and repository files.' >&2
    exit 1
fi
unset key
got=$(shasum -a 256 "$tmp" | cut -d' ' -f1)
[[ "$got" == "$hash" ]] || { echo 'SHA-256 mismatch.' >&2; exit 1; }
mv -n "$tmp" "$out"
[[ ! -e "$tmp" ]] || { echo "Destination appeared during restore. Check $out." >&2; exit 1; }
printf 'Verified %s\nSHA-256 %s\n' "$out" "$got"
