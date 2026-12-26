# Openbox Dynamic Theme

<div align="center">

**Minimal Openbox with automated Material 3 theming from wallpapers**

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](https://opensource.org/licenses/MIT)
[![Arch Linux](https://img.shields.io/badge/Arch-Linux-1793D1?logo=arch-linux&logoColor=fff)](https://archlinux.org/)
[![Openbox](https://img.shields.io/badge/WM-Openbox-blue)](http://openbox.org/)

</div>

---

![Openbox Dynamic](./Screenshot/hero.webp)

> **Now powered by [Yazna](https://github.com/MDiaznf23/yazna).** Eww, Dunst and Rofi are gone. One small C + Lua process draws the bar, menus, notifications, launcher, wallpaper picker, OSD and lock screen.
>
> Coming from the Eww version? Pull and run `./install.sh` again. It backs up the configs it replaces first.

---

## Screenshots

**Full desktops**

![Full desktops](./Screenshot/desktops.webp)

**Bar styles**

Islands, Full, Floating or Classic, at the bottom or the top. See [Bar](#bar).

![Bar styles](./Screenshot/bar.webp)

**One layout, different wallpapers**

Click an image to see it at full size.

| | |
| :---: | :---: |
| [![Dusk](./Screenshot/dusk.webp)](./Screenshot/dusk.webp) | [![Fog](./Screenshot/fog.webp)](./Screenshot/fog.webp) |
| [![Village](./Screenshot/village.webp)](./Screenshot/village.webp) | [![Stars](./Screenshot/stars.webp)](./Screenshot/stars.webp) |
| [![Ember](./Screenshot/ember.webp)](./Screenshot/ember.webp) | [![Cloud](./Screenshot/cloud.webp)](./Screenshot/cloud.webp) |

**Two color engines**

The same wallpaper with [m3wal](https://github.com/MDiaznf23/m3wal) on the left and [warnaza](https://github.com/MDiaznf23/warnaza) on the right.

![Two color engines](./Screenshot/engines.webp)

**Panels**

![Panels](./Screenshot/panels.webp)

---

## Features

- **Auto Material 3 Theming** - Colors extracted from wallpapers via m3wal
- **Pixel Colors** - Or use only colors that really exist in the image, via warnaza
- **Your Bar** - Four styles, movable modules, bottom or top, with a live preview
- **Your Shortcuts** - Change keys and apps in Settings, no file editing
- **Updates in Settings** - One click, your own changes are kept
- **Lightweight** - Minimal resources, fast performance
- **Complete Setup** - Openbox, Yazna, Alacritty, Fish
- **One-Click Install** - Automated with backup

---

## Stack

| Component     | App          |
| :------------ | :----------- |
| WM            | Openbox      |
| Desktop shell | [Yazna](https://aur.archlinux.org/packages/yazna) (bar, menus, launcher, notifications, lock screen) |
| Theming       | [m3wal](https://github.com/MDiaznf23/m3wal), [warnaza](https://github.com/MDiaznf23/warnaza) |
| Compositor    | fastcompmgr  |
| Terminal      | Alacritty    |
| Shell         | Fish         |

---

## Installation

```bash
git clone https://github.com/MDiaznf23/openbox-dynamic.git
cd openbox-dynamic
chmod +x install.sh
./install.sh
```

**Script will:**

- Install all packages (repos + AUR)
- Backup every config it replaces to `~/dotfiles_backup_YYYYMMDD_HHMMSS`
- Install yay if needed
- Install Yazna, m3wal and warnaza via AUR
- Install Tela Icon Themes as default 
- Copy all dotfiles
- Set Fish as default shell
- Apply initial theme

**Then:** Logout → Select Openbox → Login

---

## Usage

### Theming

**Change wallpaper:**

```bash
m3wal /path/to/wallpaper.jpg --full
```

**Settings window:** open the control center and press the settings button, or run `yazna msg settings`. Choose the color engine (m3wal or warnaza), the m3wal variant, light or dark mode, and more. Your choice is kept after login.

warnaza also works from a terminal:

```bash
warnaza /path/to/wallpaper.jpg
```

**With options:**

```bash
m3wal wallpaper.jpg --full --mode dark --variant VIBRANT
m3wal wallpaper.jpg --full --mode light --variant EXPRESSIVE
m3wal wallpaper.jpg --full  # auto-detect (recommended)
```

**Variants:** `CONTENT` (default), `VIBRANT`, `EXPRESSIVE`, `NEUTRAL`, `TONALSPOT`, `FIDELITY`, `MONOCHROME`

**Modes:** `auto` (default), `light`, `dark`

### Bar

Open the **Bar** tab in the settings window.

- Pick a style: Islands (the default), Full, Floating or Classic. The preview at the top shows your real bar.
- Drag modules between Left, Center, Right and Hidden, or click one and use the arrows. Each style keeps its own layout, and **Reset** restores it.
- Put the bar at the bottom or the top, and show workspaces as dots or numbers.

Hidden modules only leave the bar. Their shortcuts still work.

### Shortcuts

Open the **Shortcuts** tab in the settings window to add, change or remove keyboard shortcuts.

1. Click a shortcut, or **Add shortcut** for a new one.
2. Pick Super, Ctrl, Alt or Shift, click the key button, then press one key.
3. Search for an app or a panel, or type any command, then save.

Shortcuts are stored in `~/.config/openbox/rc.xml`, so you can still edit that file by hand. The version before your last change is kept in `rc.xml.bak`.

### Updates

Open the **Updates** tab in the settings window and click **Update**. There is no need to clone the repository again.

- Files you never touched are replaced. Files you edited are merged, so your shortcuts, bar layout, city and color settings stay.
- If the update needs new packages, a terminal opens first and asks for your password.
- A backup is made before every update. **Undo last update** restores it.

The same works from a terminal:

```bash
~/.config/openbox/scripts/update.sh check    # look for a newer version
~/.config/openbox/scripts/update.sh apply    # install it
~/.config/openbox/scripts/update.sh undo     # go back
```

Installed before this feature existed? Pull and run `./install.sh` once more, later updates come from the settings window.

---

## Configuration

### m3wal Config

`~/.config/m3-colors/m3-colors.conf`

```ini
[General]
mode = auto              # auto, light, dark
variant = CONTENT        # Color variant
operation_mode = full    # generator or full

[Features]
set_wallpaper = true
apply_xresources = true
generate_palette_preview = true
```

### Custom Templates

Create in `~/.config/m3-colors/templates/`:

```
# myapp.conf.template
background={{m3surface}}
foreground={{m3onSurface}}
primary={{m3primary}}
```

Deploy via `~/.config/m3-colors/deploy.json`:

```json
{
  "deployments": [
    { "source": "myapp.conf", "destination": "~/.config/myapp/colors.conf" }
  ]
}
```

### Extra Apps

Colors are also written for these apps when they are installed. Fish and gedit work right away, the others need one line:

| App  | Add this |
| :--- | :------- |
| btop | `color_theme = "wallpaper"` in `~/.config/btop/btop.conf` |
| cava | `theme = 'wallpaper'` under `[color]` in `~/.config/cava/config` |
| tmux | `source-file ~/.config/tmux/colors.conf` in your tmux config |
| i3   | `include ~/.config/i3/colors.conf` in `~/.config/i3/config` |

### Hook Scripts

Create in `~/.config/m3-colors/hooks/`:

```bash
# Colors are available as environment variables
echo "Primary color: $M3_M3PRIMARY"
echo "Mode: $M3_MODE"
echo "Wallpaper: $M3_WALLPAPER"

# Reload applications
notify-send "Theme Updated" "Applied $M3_MODE mode"
openbox --reconfigure
```

Enable:

```ini
[Hook.Scripts]
enabled = true
scripts = reload-apps.sh
```

---

## File Structure

```
~/.config/
├── openbox/      # Window manager & autostart
├── yazna/        # Bar, panels, launcher, notifications, lock screen
├── alacritty/    # Terminal
├── warnaza/      # Theming (Pixel engine)
├── m3-colors/    # Theming (Material engine)
    ├── templates/     # Color templates
    ├── hooks/         # Scripts
    └── deploy.json    # Deployment

~/.local/share/themes/FlatColor/  # GTK theme
~/.themes/                        # Openbox themes
~/Pictures/Wallpapers/            # Your wallpapers
```

---

## Troubleshooting

**Fonts missing:**

```bash
fc-cache -fv
```

**Compositor not working:**

```bash
fastcompmgr -S -r 8 -o 0.6 -l -8 -t -8 -I 0.05 -O 0.05 &
```

**Manual wallpaper:**

```bash
feh --bg-scale /path/to/wallpaper.jpg
```

**Reconfigure Openbox:**

```bash
openbox --reconfigure
```

---

## Advanced

### Random Wallpaper

```bash
m3wal $(find ~/Pictures/Wallpapers -type f | shuf -n1) --full
```

### Python API

```python
from m3wal import M3WAL

m3 = M3WAL("wallpaper.jpg")
m3.analyze_wallpaper()
m3.generate_scheme(mode="dark", variant="VIBRANT")
m3.apply_all_templates()
m3.deploy_configs()
```

---

## Links

- [GitHub Issues](https://github.com/MDiaznf23/openbox-dynamic/issues)
- [Yazna](https://github.com/MDiaznf23/yazna)
- [m3wal](https://github.com/MDiaznf23/m3wal)
- [warnaza](https://github.com/MDiaznf23/warnaza)
- [Arch Wiki - Openbox](https://wiki.archlinux.org/title/Openbox)

---
