#!/bin/bash
# Dijalankan m3wal dan warnaza setelah semua file warna jadi. Isinya sama untuk keduanya.

MODE=$(jq -r '.mode' "$HOME/.cache/yazna/colors.json" 2>/dev/null)

if [ "$MODE" = "light" ]; then
    SCHEME_PREF="prefer-light"; ICONS="Tela";      OTHER="prefer-dark"
else
    SCHEME_PREF="prefer-dark";  ICONS="Tela-dark"; OTHER="default"
fi

# gsettings: menentukan gelap/terang di aplikasi seperti gedit
gsettings set org.gnome.desktop.interface icon-theme "$ICONS"
gsettings set org.gnome.desktop.interface color-scheme "$OTHER"
gsettings set org.gnome.desktop.interface gtk-theme "Adwaita"
gsettings set org.gnome.desktop.interface color-scheme "$SCHEME_PREF"
gsettings set org.gnome.desktop.interface gtk-theme "FlatColor"

# xsettingsd: di X11, nama tema dibaca dari sini, bukan dari gsettings.
# Pindah ke Adwaita sebentar lalu kembali, supaya aplikasi yang sedang terbuka memuat warna baru.
CONF="$HOME/.config/xsettingsd/xsettingsd.conf"
if pgrep -x xsettingsd >/dev/null; then
    sed -i 's/^Net\/ThemeName .*/Net\/ThemeName "Adwaita"/' "$CONF"
    pkill -HUP -x xsettingsd
    sleep 0.3
    sed -i 's/^Net\/ThemeName .*/Net\/ThemeName "FlatColor"/' "$CONF"
    pkill -HUP -x xsettingsd
else
    setsid xsettingsd >/dev/null 2>&1 </dev/null &
fi
exit 0
