#!/bin/bash
# Pasang lagi wallpaper terakhir dengan mesin warna terakhir (m3wal atau warnaza).
F="$HOME/.cache/yazna/colors.json"
W=$(jq -r '.wallpaper // empty' "$F" 2>/dev/null)
[ -f "$W" ] || W=$(readlink -f "$HOME/.config/m3-colors/current_wallpaper")
M=m3wal
jq -e '.colors.dark0' "$F" >/dev/null 2>&1 && command -v warnaza >/dev/null && M=warnaza
exec "$M" "$W"
