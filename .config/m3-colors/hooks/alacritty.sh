#!/bin/bash
term_dir="$HOME/.config/alacritty"
cp "$HOME/.cache/m3-colors/colors-alacritty.toml" "$term_dir/colors.toml"
cp "$term_dir/alacritty-$M3_MODE.toml" "$term_dir/alacritty.toml"
