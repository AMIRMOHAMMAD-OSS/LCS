#!/bin/bash
# Restore the CrystalDrift H100 transfer to your Desktop. The key stays separate.
set -euo pipefail
umask 077
cd "$(dirname "$0")"
mode=${1:-h100}
case "$mode" in
    h100|all|results) ;;
    *) echo "Usage: bash restore.sh [h100|all|results]" >&2; exit 2 ;;
esac
if [[ "$mode" != h100 && ! -f results/cpu.000 ]]; then
    echo "Run git sparse-checkout add results first to retrieve the optional CPU files." >&2
    exit 2
fi
dest=${CDM_DEST:-"$HOME/Desktop"}
[[ -d "$dest" ]] || { echo "Missing output directory: $dest" >&2; exit 1; }
key=
tmp=
cleanup() {
    unset key
    if [[ -n "$tmp" ]]; then rm -f "$tmp"; fi
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM
digest() { shasum -a 256 < "$1" | cut -d' ' -f1; }
restore_file() {
    local file="$1" prefix="$2" count="$3" iv="$4" hash="$5"
    local out="$dest/$file"
    local files=("$prefix".[0-9][0-9][0-9])
    if [[ -e "$out" || -L "$out" ]]; then
        if [[ -f "$out" && ! -L "$out" && "$(digest "$out")" == "$hash" ]]; then
            printf 'Already verified %s\n' "$out"; return 0
        fi
        echo "A different file already exists at $out. Move it before restoring." >&2; exit 1
    fi
    [[ ${#files[@]} -eq $count && -f "${files[0]}" ]] || { echo "Incomplete clone for $file." >&2; exit 1; }
    if [[ -z "$key" ]]; then
        printf 'Paste the H100 transfer key and press Return (input hidden): ' >&2
        IFS= read -rs key || [[ -n "$key" ]]
        printf '\n' >&2
        [[ $key =~ ^[[:xdigit:]]{64}$ ]] || { echo "Expected 64 hexadecimal characters." >&2; exit 1; }
    fi
    tmp=$(mktemp "$dest/.CrystalDriftH100.XXXXXXXX")
    if ! cat "${files[@]}" | openssl enc -d -aes-256-cbc -nosalt -iv "$iv" -K "$key" -out "$tmp"; then
        echo "Could not decrypt $file. Check the key and repository files." >&2; exit 1
    fi
    [[ "$(digest "$tmp")" == "$hash" ]] || { echo "SHA-256 mismatch for $file." >&2; exit 1; }
    mv -n "$tmp" "$out"
    [[ ! -e "$tmp" ]] || { echo "Destination appeared during restore. Check $out." >&2; exit 1; }
    tmp=
    printf 'Verified %s\nSHA-256 %s\n' "$out" "$hash"
}
if [[ "$mode" != results ]]; then
restore_file 'CrystalDrift-H100.zip' 'h100' 3 1cb8887abc3f129137cd54c972282152 fa04c0e7fff2da8f04294d89772dea3c293a76aa38948b417de10c35eced9401
restore_file 'CrystalDrift-Manifold-Report.pdf' 'report' 1 1c4a095fa18939ac348197bb57967976 cae1017748d1f9d00563ed77799bc19dc100dc2e6b0878827198cff559aa49cb
fi
if [[ "$mode" != h100 ]]; then
restore_file 'CrystalDrift-CPU-results.zip' 'results/cpu' 32 20ca7a406d01413f134cd1a012ff0f5b 5f4a5e92fd522386de0acde41ac61ff96ff359c10428423f4c6b4861d02f832c
fi
