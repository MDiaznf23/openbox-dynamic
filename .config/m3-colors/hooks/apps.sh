#!/bin/bash
# Warna untuk aplikasi tambahan. Skrip yang sama dipakai m3wal dan warnaza.
# Aplikasi yang tidak terpasang dilewati.
if [ -n "$WARNAZA_MODE" ]; then
  C="$HOME/.cache/warnaza"; S="-$WARNAZA_MODE"
else
  C="$HOME/.cache/m3-colors"; S=""
fi

pasang() {   # program  file-hasil  tujuan
  command -v "$1" >/dev/null && [ -f "$2" ] || return 1
  mkdir -p "$(dirname "$3")"
  cp "$2" "$3.tmp" && mv -f "$3.tmp" "$3"
}

pasang fish "$C/fish-colors$S.fish" "$HOME/.config/fish/conf.d/wallpaper-colors.fish"
pasang btop "$C/btop$S.theme" "$HOME/.config/btop/themes/wallpaper.theme"
pasang cava "$C/cava-theme$S" "$HOME/.config/cava/themes/wallpaper" && pkill -USR2 -x cava
if pasang tmux "$C/tmux-colors$S.conf" "$HOME/.config/tmux/colors.conf"; then
  # langsung berlaku hanya kalau tmux.conf memang memuat file ini
  grep -qs "tmux/colors.conf" "$HOME/.tmux.conf" "$HOME/.config/tmux/tmux.conf" && tmux source-file "$HOME/.config/tmux/colors.conf" 2>/dev/null
fi
if pasang i3 "$C/i3-colors$S.conf" "$HOME/.config/i3/colors.conf"; then
  pgrep -x i3 >/dev/null && i3-msg reload >/dev/null 2>&1
fi
if pasang gedit "$C/gedit$S.xml" "$HOME/.local/share/libgedit-gtksourceview-300/styles/wallpaper.xml"; then
  # dipakai otomatis, kecuali kamu sudah memilih skema warna sendiri di gedit
  K=org.gnome.gedit.preferences.editor
  for v in light dark; do
    case "$(gsettings get $K style-scheme-for-$v-theme-variant 2>/dev/null)" in
      "'tango'"|"'solarized-light'"|"'solarized-dark'"|"'classic'"|"'oblivion'") gsettings set $K style-scheme-for-$v-theme-variant wallpaper ;;
    esac
  done
fi
exit 0
