#!/data/data/com.termux/files/usr/bin/bash
set -e

PREFIX="${PREFIX:-/data/data/com.termux/files/usr}"
HOME="${HOME:-/data/data/com.termux/files/home}"
OMLET_DIR="$HOME/.omletos"
BIN_DIR="$PREFIX/bin"
CONFIG_FILE="$OMLET_DIR/config"
BASHRC="$HOME/.bashrc"

clear

cat <<'ASCII'

   ____           _      _    ___  ____
  / __ \         | |    | |  / _ \/ ___|
 | |  | |_ __ ___ | | ___| |_| | | \___ \
 | |  | | '_ ` _ \| |/ _ \ __| | | |___) |
 | |__| | | | | | | |  __/ |_| |_| |___) |
  \____/|_| |_| |_|_|\___|\__|\___/|____/

            OmletOS Installer

ASCII

echo
echo "=== Installing OmletOS ==="
echo

pkg update -y
pkg install -y ncurses-utils termux-api 2>/dev/null || true

mkdir -p "$OMLET_DIR"

if [ ! -f "$CONFIG_FILE" ]; then
    echo "--- First Launch Setup ---"
    read -p "Enter your nickname: " OML_NICK
    read -s -p "Create a password: " OML_PASS
    echo
    read -s -p "Create a code password for protected commands: " OML_CODE
    echo
    cat > "$CONFIG_FILE" <<EOF
NICK="$OML_NICK"
PASS="$OML_PASS"
CODE="$OML_CODE"
EOF
    chmod 600 "$CONFIG_FILE"
    echo "Configuration saved."
else
    echo "Configuration already exists. Skipping first launch setup."
fi

cat > "$BIN_DIR/OmletInfo" <<'INFO_SCRIPT'
#!/data/data/com.termux/files/usr/bin/bash

echo "========== OmletInfo =========="
echo "Date and time: $(date '+%Y-%m-%d %H:%M:%S')"
echo

echo "--- Battery ---"
BATT_CAP=""
BATT_STATUS=""
if [ -r /sys/class/power_supply/battery/capacity ]; then
    BATT_CAP=$(cat /sys/class/power_supply/battery/capacity 2>/dev/null)
    BATT_STATUS=$(cat /sys/class/power_supply/battery/status 2>/dev/null)
elif command -v termux-battery-status >/dev/null 2>&1; then
    termux-battery-status 2>/dev/null | head -n 20
else
    echo "Battery information unavailable."
fi

if [ -n "$BATT_CAP" ]; then
    echo "Charge: ${BATT_CAP}%"
    [ -n "$BATT_STATUS" ] && echo "Status: $BATT_STATUS"
fi
echo

echo "--- RAM ---"
if [ -r /proc/meminfo ]; then
    MEM_TOTAL=$(grep MemTotal /proc/meminfo | awk '{print $2}')
    MEM_AVAIL=$(grep MemAvailable /proc/meminfo | awk '{print $2}')
    if [ -n "$MEM_TOTAL" ] && [ -n "$MEM_AVAIL" ]; then
        TOTAL_MB=$((MEM_TOTAL / 1024))
        AVAIL_MB=$((MEM_AVAIL / 1024))
        USED_MB=$((TOTAL_MB - AVAIL_MB))
        echo "Total: ${TOTAL_MB} MB"
        echo "Used: ${USED_MB} MB"
        echo "Free: ${AVAIL_MB} MB"
    else
        head -n 5 /proc/meminfo
    fi
else
    echo "/proc/meminfo unavailable."
fi
echo "==============================="
INFO_SCRIPT
chmod +x "$BIN_DIR/OmletInfo"

cat > "$BIN_DIR/OmletEdit" <<'EDIT_SCRIPT'
#!/data/data/com.termux/files/usr/bin/bash

TERMUX_DIR="$HOME/.termux"
mkdir -p "$TERMUX_DIR/colors"

show_menu() {
    clear
    echo "========== OmletEdit =========="
    echo "1. Dark background (black)"
    echo "2. Light background (white)"
    echo "3. Dracula theme"
    echo "4. Solarized Dark theme"
    echo "5. Nord theme"
    echo "6. Set font (from file)"
    echo "7. Reset colors"
    echo "8. Exit"
    echo "==============================="
}

apply_colors() {
    termux-reload-settings 2>/dev/null || echo "Restart Termux to apply."
}

while true; do
    show_menu
    read -p "Choose an option: " choice
    case $choice in
        1)
            cat > "$TERMUX_DIR/colors.properties" <<'COL'
background=000000
foreground=ffffff
cursor_color=00ff00
COL
            apply_colors
            ;;
        2)
            cat > "$TERMUX_DIR/colors.properties" <<'COL'
background=ffffff
foreground=000000
cursor_color=ff0000
COL
            apply_colors
            ;;
        3)
            cat > "$TERMUX_DIR/colors.properties" <<'COL'
background=282a36
foreground=f8f8f2
cursor_color=f8f8f2
color0=21222c
color1=ff5555
color2=50fa7b
color3=f1fa8c
color4=bd93f9
color5=ff79c6
color6=8be9fd
color7=f8f8f2
COL
            apply_colors
            ;;
        4)
            cat > "$TERMUX_DIR/colors.properties" <<'COL'
background=002b36
foreground=839496
cursor_color=93a1a1
color0=073642
color1=dc322f
color2=859900
color3=b58900
color4=268bd2
color5=d33682
color6=2aa198
color7=eee8d5
COL
            apply_colors
            ;;
        5)
            cat > "$TERMUX_DIR/colors.properties" <<'COL'
background=2e3440
foreground=d8dee9
cursor_color=d8dee9
color0=3b4252
color1=bf616a
color2=a3be8c
color3=ebcb8b
color4=81a1c1
color5=b48ead
color6=88c0d0
color7=e5e9f0
COL
            apply_colors
            ;;
        6)
            read -p "Enter path to .ttf font file: " FONT_PATH
            if [ -f "$FONT_PATH" ]; then
                cp "$FONT_PATH" "$TERMUX_DIR/font.ttf"
                apply_colors
                echo "Font set."
            else
                echo "File not found."
            fi
            ;;
        7)
            rm -f "$TERMUX_DIR/colors.properties"
            apply_colors
            ;;
        8)
            break
            ;;
        *)
            echo "Invalid choice."
            ;;
    esac
    read -p "Press Enter..."
done
EDIT_SCRIPT
chmod +x "$BIN_DIR/OmletEdit"

cat > "$BIN_DIR/OmletWallpaper" <<'WALL_SCRIPT'
#!/data/data/com.termux/files/usr/bin/bash

TERMUX_DIR="$HOME/.termux"
mkdir -p "$TERMUX_DIR"

if [ -z "$1" ]; then
    echo "Usage: OmletWallpaper <path-to-image>"
    echo "Supported formats depend on your Termux build, but PNG and JPG usually work."
    exit 1
fi

IMG="$1"

if [ ! -f "$IMG" ]; then
    echo "File not found: $IMG"
    exit 1
fi

EXT="${IMG##*.}"
EXT_LOWER=$(echo "$EXT" | tr '[:upper:]' '[:lower:]')

case "$EXT_LOWER" in
    png)
        DEST="$TERMUX_DIR/background.png"
        ;;
    jpg|jpeg)
        DEST="$TERMUX_DIR/background.jpg"
        ;;
    *)
        echo "Unsupported format: $EXT"
        echo "Use PNG or JPG."
        exit 1
        ;;
esac

cp "$IMG" "$DEST"

if command -v termux-reload-settings >/dev/null 2>&1; then
    termux-reload-settings 2>/dev/null || true
fi

echo "Wallpaper set: $DEST"
echo "If it doesn't appear, restart Termux."
WALL_SCRIPT
chmod +x "$BIN_DIR/OmletWallpaper"

cat > "$OMLET_DIR/completions.bash" <<'COMP_SCRIPT'
_omlet_complete() {
    local cur prev
    cur="${COMP_WORDS[COMP_CWORD]}"
    prev="${COMP_WORDS[COMP_CWORD-1]}"

    case "$prev" in
        OmletWallpaper)
            compopt -o filenames 2>/dev/null
            COMPREPLY=( $(compgen -f -- "$cur") )
            return 0
            ;;
        OmletEdit)
            COMPREPLY=( $(compgen -W "1 2 3 4 5 6 7 8" -- "$cur") )
            return 0
            ;;
    esac

    COMPREPLY=( $(compgen -W "OmletInfo OmletEdit OmletWallpaper" -- "$cur") )
}
complete -F _omlet_complete OmletInfo
complete -F _omlet_complete OmletEdit
complete -F _omlet_complete OmletWallpaper
COMP_SCRIPT

if ! grep -q "OmletOS prompt" "$BASHRC" 2>/dev/null; then
    cat >> "$BASHRC" <<'BASHRC_ADD'

# OmletOS prompt
if [ -f "$HOME/.omletos/config" ]; then
    . "$HOME/.omletos/config"
    PS1="\[\e[32m\]\u@OmletOS\[\e[0m\]:\[\e[34m\]\w\[\e[0m\]\$ "
fi

# OmletOS command hints
if [ -f "$HOME/.omletos/completions.bash" ]; then
    . "$HOME/.omletos/completions.bash"
fi
BASHRC_ADD
fi

echo
echo "=== OmletOS installation complete ==="
echo "Available commands:"
echo "  OmletInfo                 - system information"
echo "  OmletEdit                 - appearance customization"
echo "  OmletWallpaper <image>    - set background image"
echo "Run: source ~/.bashrc"
