#!/bin/bash
set -e
trap 'echo; echo "Stopped at line $LINENO. Fix the error above, then run ./install.sh again."' ERR
cd "$(dirname "$(readlink -f "$0")")"      # works from any folder

echo "================================"
echo "Installing Dotfiles (Openbox)"
echo "================================"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

error()   { echo -e "${RED}✗ $1${NC}"; }
success() { echo -e "${GREEN}✓ $1${NC}"; }
warning() { echo -e "${YELLOW}⚠ $1${NC}"; }

# Install base packages
echo "Installing base-devel..."
sudo pacman -S --needed --noconfirm base-devel git

# Check / install AUR helper
if ! command -v yay &> /dev/null && ! command -v paru &> /dev/null; then
    echo "Installing yay (AUR helper)..."
    rm -rf /tmp/yay
    git clone https://aur.archlinux.org/yay.git /tmp/yay
    (cd /tmp/yay && makepkg -si --noconfirm)
fi
AUR_HELPER=$(command -v yay || command -v paru)

# Backup existing configs
BACKUP_DIR=~/dotfiles_backup_$(date +%Y%m%d_%H%M%S)
echo "Backing up existing configs to $BACKUP_DIR"
mkdir -p "$BACKUP_DIR"
# Only what this script replaces, so the backup stays small
for f in .config/* .themes/* .local/share/themes/*; do
    if [ -e "$HOME/$f" ]; then
        mkdir -p "$BACKUP_DIR/$(dirname "$f")"
        cp -a "$HOME/$f" "$BACKUP_DIR/$f"
    fi
done

# X server, only if there is none yet (keeps Xorg or XLibre as it is)
if ! command -v Xorg &> /dev/null && ! command -v X &> /dev/null; then
    sudo pacman -S --needed --noconfirm xorg-server xorg-xinit
fi

# Install packages (the lists are in packages/)
packages() { grep -v '^#' "packages/$1.txt" | sed 's/[<>=][^ ]*//g'; }
echo "Installing system packages and fonts..."
sudo pacman -S --needed --noconfirm $(packages arch)
echo "Installing AUR packages..."
$AUR_HELPER -S --needed --noconfirm $(packages aur)

# Install custom fonts
if [ -d "fonts" ]; then
    echo "Installing custom fonts..."
    FONT_DIR="$HOME/.local/share/fonts"
    mkdir -p "$FONT_DIR"
    cp -rf fonts/* "$FONT_DIR"
    fc-cache -fv
    success "Custom fonts installed"
fi

# Install Tela icon theme
echo "Installing Tela icon theme..."
rm -rf /tmp/Tela-icon-theme
if git clone --depth 1 https://github.com/vinceliuice/Tela-icon-theme.git /tmp/Tela-icon-theme && (cd /tmp/Tela-icon-theme && ./install.sh); then
    success "Tela icon theme installed"
else
    warning "Tela icon theme failed, continuing without it"
fi

# Set fish as default shell
echo "Setting fish as default shell..."
sudo chsh -s "$(which fish)" "$USER"
export PATH="$HOME/.local/bin:$PATH"

# Create necessary directories
echo "Creating directories..."
mkdir -p ~/.config
mkdir -p ~/.local/share
mkdir -p ~/.themes
mkdir -p ~/.cache

# Copy .config
if [ -d ".config" ]; then
    echo "Copying .config..."
    rsync -av --exclude='*.tmp' .config/ ~/.config/
    success ".config copied"
fi

# Copy .local/share (GTK theme FlatColor)
if [ -d ".local/share" ]; then
    echo "Copying .local/share (GTK themes)..."
    rsync -av .local/share/ ~/.local/share/
    success ".local/share copied"
fi

# Copy .themes (Openbox themes)
if [ -d ".themes" ]; then
    echo "Copying .themes..."
    rsync -av .themes/ ~/.themes/
    success ".themes copied"
fi

# Copy wallpapers
if [ -d "Wallpapers" ] || [ -d "wallpapers" ]; then
    echo "Copying wallpapers..."
    mkdir -p ~/Pictures
    [ -d "Wallpapers" ] && cp -r Wallpapers ~/Pictures/
    [ -d "wallpapers" ] && cp -r wallpapers ~/Pictures/
    success "Wallpapers copied"
fi

# Make scripts executable
echo "Setting permissions..."
find ~/.config/{openbox,m3-colors,warnaza,yazna} -type f -name "*.sh" -exec chmod +x {} +
chmod +x ~/.config/openbox/autostart
success "Permissions set"

# Remember this version, so Settings > Updates can tell your changes from ours
~/.config/openbox/scripts/update.sh seed "$PWD" || warning "Could not record the version, updates will work it out later"

# Initialize m3wal with default wallpaper
echo ""
echo "================================"
echo "Initializing m3wal..."
echo "================================"

WALLPAPER=$(find ~/Pictures/Wallpapers ~/Pictures/wallpapers -type f \( -iname "*.jpg" -o -iname "*.png" \) 2>/dev/null | head -n 1)

if [ -n "$WALLPAPER" ]; then
    echo "Applying wallpaper: $WALLPAPER"
    if m3wal "$WALLPAPER" --full; then
        success "Wallpaper and theme applied"
    else
        warning "m3wal could not finish. After logging in to Openbox, run: m3wal \"$WALLPAPER\" --full"
    fi
else
    warning "No wallpaper found, skipping m3wal initialization"
    echo "Run 'm3wal /path/to/wallpaper.jpg --full' manually later"
fi

# Final message
echo ""
echo "================================"
echo "Installation Complete!"
echo "================================"
echo "Backup saved at: $BACKUP_DIR"
echo ""
echo "Installed components:"
echo "openbox, yazna, fastcompmgr"
echo "alacritty, feh, xsettingsd"
echo "m3wal, warnaza, mpdris2"
echo "blueman, networkmanager"
echo "Nerd Fonts & icon fonts"
echo "FlatColor GTK theme"
echo "Openbox themes"
echo ""
echo "Next steps:"
echo "1. Logout and login again"
echo "2. Choose Openbox as a WM"
echo "3. Change wallpaper: m3wal /path/to/wallpaper.jpg --full"
echo ""
echo "================================"
