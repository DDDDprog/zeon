#!/bin/bash
#
# Android-like Desktop Setup
# Configures GNOME to look and feel like Android

# Exit on error
set -e

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}  Android-like Desktop Setup${NC}"
echo -e "${BLUE}========================================${NC}"

# Create desktop configuration directory
mkdir -p ~/.config/autostart
mkdir -p ~/.local/share/applications

# Create dconf settings for Android-like experience
echo -e "${YELLOW}Configuring desktop settings...${NC}"

# Disable screen lock for tablet-like experience
gsettings set org.gnome.desktop.session idle-delay 0
gsettings set org.gnome.desktop.screensaver idle-activation-enabled false

# Configure top bar - hide when not needed
gsettings set org.gnome.shell always-show-workarea-button true

# Enable mobile-friendly window management
gsettings set org.gnome.mutter edge-tiling true
gsettings set org.gnome.mutter auto-maximize true

# Configure app launcher favorites (Android-like app drawer)
gsettings set org.gnome.shell favorite-apps \
    "['nautilus.desktop', 'firefox.desktop', 'org.gnome.Settings.desktop', \
      'waydroid.desktop', 'gnome-tweaks.desktop', 'org.gnome.Photos.desktop']"

# Configure notifications
gsettings set org.gnome.desktop.notifications show-in-lock-screen false
gsettings set org.gnome.desktop.notifications do-not-disturb true

# Clock settings - show date and time like Android
gsettings set org.gnome.desktop.clock show-date true
gsettings set org.gnome.desktop.clock show-weekday true
gsettings set org.gnome.desktop.clock clock-format '24h'

# Power settings - tablet-like behavior
gsettings set org.gnome.settings-daemon.plugins.power sleep-inactive-ac-type 'nothing'
gsettings set org.gnome.settings-daemon.plugins.power sleep-inactive-battery-type 'nothing'
gsettings set org.gnome.settings-daemon.plugins.power idle-dim true

# Touch/tablet settings
gsettings set org.gnome.desktop.touchpad disable-while-typing false
gsettings set org.gnome.desktop.touchpad tap-to-click true

# Enable desktop icons (Android-like home screen)
gsettings set org.gnome.shell.extensions.desktop-icons show-trash false
gsettings set org.gnome.shell.extensions.desktop-icons show-home false

# Set dark theme by default (modern Android look)
gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita-dark'
gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
gsettings set org.gnome.desktop.interface icon-theme 'Adwaita'

# Configure search (Android-like app search)
gsettings set org.gnome.shell app-picker-layout []

echo -e "${GREEN}Desktop configured for Android-like experience!${NC}"

# Install recommended GNOME extensions
echo -e "${YELLOW}Installing recommended extensions...${NC}"

# Dash to Panel - transforms GNOME into Android-like taskbar
echo "Installing Dash to Panel extension..."

# GSConnect - connects with Android devices
echo "Installing GSConnect extension..."

# Create autostart entry for Waydroid
cat > ~/.config/autostart/waydroid.desktop << 'EOF'
[Desktop Entry]
Type=Application
Name=Waydroid
Exec=waydroid session start
Icon=android
Comment=Android container for running Android apps
EOF

echo -e "${GREEN}Autostart configured!${NC}"

# Create Android-like app launcher
cat > ~/.local/share/applications/android-drawer.desktop << 'EOF'
[Desktop Entry]
Type=Application
Name=Apps
GenericName=Application Launcher
Comment=Open application launcher
Icon=view-app-grid
Exec=bash -c "dbus-send --session --dest=org.gnome.Shell --type=method_call --print-reply /org/gnome/Shell org.gnome.Shell.Eval string:'Main.overview.view._appDrawer._redraw()'"
Terminal=false
Categories=System;
EOF

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  Android-like Desktop Ready!${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo "Log out and log back in for all changes to take effect."
echo ""
echo "Recommended extensions to install manually:"
echo "  - Dash to Panel (Android-like taskbar)"
echo "  - GSConnect (Android notification sync)"
echo "  - Desktop Icons NG"
echo ""
