#!/bin/bash
term_dir="$HOME/.config/alacritty"
cp "$HOME/.cache/warnaza/alacritty-colors-$WARNAZA_MODE.toml" "$term_dir/colors.toml"
cp "$term_dir/alacritty-$WARNAZA_MODE.toml" "$term_dir/alacritty.toml"
