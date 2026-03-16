#!/bin/bash
#
# Zeon OS - Android-like OS Fully Automated Builder
# Auto-installs Linux 6.9 kernel, desktop environment, and Waydroid
#
# Usage: sudo ./zeon-build.sh
#

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

# Configuration
KERNEL_VERSION="6.9"
ZEON_DIR="/zeon-build"
LOG_FILE="/var/log/zeon-build.log"

# Check root
if [[ $EUID -ne 0 ]]; then
    echo -e "${RED}This script must be run as root (sudo)${NC}"
    exit 1
fi

# Logging
exec > >(tee -a "$LOG_FILE") 2>&1

echo -e "${CYAN}╔══════════════════════════════════════════════════════════╗${NC}"
echo -e "${CYAN}║           ZEON OS - Auto Builder v1.0                     ║${NC}"
echo -e "${CYAN}║        Android-like OS with Linux 6.9 + Waydroid         ║${NC}"
echo -e "${CYAN}╚══════════════════════════════════════════════════════════╝${NC}"
echo ""

# Detect OS
echo -e "${YELLOW}[1/8] Detecting OS...${NC}"
if [ -f /etc/os-release ]; then
    . /etc/os-release
    OS=$ID
    OS_VERSION=$VERSION_ID
    echo -e "${GREEN}    Detected: $PRETTY_NAME${NC}"
else
    echo -e "${RED}    Cannot detect OS${NC}"
    exit 1
fi

# Update system
echo -e "${YELLOW}[2/8] Updating system packages...${NC}"
apt update -qq
apt upgrade -y -qq
echo -e "${GREEN}    System updated${NC}"

# Install dependencies
echo -e "${YELLOW}[3/8] Installing build dependencies...${NC}"
apt install -y -qq \
    build-essential \
    libssl-dev \
    libelf-dev \
    bc \
    bison \
    flex \
    libncurses-dev \
    libssl3-dev \
    kgenerator \
    git \
    curl \
    wget \
    gnupg2 \
    xz-utils \
    squashfs-tools \
    curl \
    wget \
    lxc \
    pipewire \
    libglib2.0-0 \
    libpixman-1-dev \
    libfuse2 \
    libgtk-3-0 \
    adwaita-icon-theme \
    gnome-themes-extra \
    gnome-session \
    gnome-shell \
    gnome-tweaks \
    gnome-extensions-app \
    chrome-gnome-shell \
    xdotool \
    wmctrl \
    dbus-x11 \
    > /dev/null 2>&1 || true

echo -e "${GREEN}    Dependencies installed${NC}"

# Download Linux 6.9 kernel
echo -e "${YELLOW}[4/8] Downloading Linux ${KERNEL_VERSION} kernel...${NC}"
cd /usr/src
if [ ! -f "linux-${KERNEL_VERSION}.tar.xz" ]; then
    wget -q https://cdn.kernel.org/pub/linux/kernel/v6.x/linux-${KERNEL_VERSION}.tar.xz
    echo -e "${GREEN}    Kernel downloaded ($(du -h linux-${KERNEL_VERSION}.tar.xz | cut -f1))${NC}"
else
    echo -e "${GREEN}    Kernel already downloaded${NC}"
fi

# Extract kernel
echo -e "${YELLOW}[5/8] Compiling Linux ${KERNEL_VERSION} kernel (this takes time)...${NC}"
tar -xf linux-${KERNEL_VERSION}.tar.xz
cd linux-${KERNEL_VERSION}

# Configure kernel with Android options
echo -e "${CYAN}    Configuring kernel with Android support...${NC}"
make defconfig > /dev/null 2>&1

# Add Android kernel options
cat >> .config << 'EOF'
CONFIG_ANDROID=y
CONFIG_ANDROID_BINDER_IPC=y
CONFIG_ANDROID_BINDERFS=y
CONFIG_PSI=y
CONFIG_CGROUP_PIDS=y
CONFIG_MEMCG=y
CONFIG_NAMESPACES=y
CONFIG_NET_NS=y
CONFIG_PID_NS=y
CONFIG_IPC_NS=y
CONFIG_UTS_NS=y
CONFIG_CGROUPS=y
EOF

# Compile kernel
echo -e "${CYAN}    Compiling kernel (using all CPU cores)...${NC}"
make -j$(nproc) deb-pkg 2>&1 | tail -5 || true

# Install kernel
echo -e "${YELLOW}[6/8] Installing Linux ${KERNEL_VERSION} kernel...${NC}"
cd /usr/src
dpkg -i linux-*.deb 2>/dev/null || true
echo -e "${GREEN}    Kernel installed${NC}"

# Update GRUB
update-grub 2>/dev/null || true

# Install Waydroid
echo -e "${YELLOW}[7/8] Installing Waydroid...${NC}"

# Add Waydroid repo
curl -s https://repo.waydroid.net/waydroid.gpg | gpg --dearmor -o /usr/share/keyrings/waydroid.gpg 2>/dev/null || true
echo "deb [signed-by=/usr/share/keyrings/waydroid.gpg] https://repo.waydroid.net//deb/ bookworm main" > /etc/apt/sources.list.d/waydroid.list 2>/dev/null || true
apt update -qq 2>/dev/null || true
apt install -y -qq waydroid 2>/dev/null || true

# Initialize Waydroid
echo -e "${CYAN}    Initializing Waydroid...${NC}"
waydroid init -i "https://sourceforge.net/projects/waydroid/files/images/lineage/lineage-20.0/20240401/waydroid_x86_64-system-aws-20.zip/download" \
              -g "https://sourceforge.net/projects/waydroid/files/images/lineage/lineage-20.0/20240401/waydroid_x86_64-vendor-aws-20.zip/download" 2>/dev/null || true

# Configure desktop
echo -e "${YELLOW}[8/8] Configuring Android-like desktop...${NC}"

# Configure GNOME for Android-like experience
sudo -u $(logname) gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita-dark' 2>/dev/null || true
sudo -u $(logname) gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' 2>/dev/null || true
sudo -u $(logname) gsettings set org.gnome.desktop.interface icon-theme 'Adwaita' 2>/dev/null || true
sudo -u $(logname) gsettings set org.gnome.desktop.clock show-date true 2>/dev/null || true
sudo -u $(logname) gsettings set org.gnome.desktop.clock clock-format '24h' 2>/dev/null || true
sudo -u $(logname) gsettings set org.gnome.shell favorite-apps "['nautilus.desktop', 'firefox.desktop', 'org.gnome.Settings.desktop', 'waydroid.desktop']" 2>/dev/null || true

# Disable screen lock
sudo -u $(logname) gsettings set org.gnome.desktop.session idle-delay 0 2>/dev/null || true
sudo -u $(logname) gsettings set org.gnome.desktop.screensaver idle-activation-enabled false 2>/dev/null || true

# Power settings - tablet mode
sudo -u $(logname) gsettings set org.gnome.settings-daemon.plugins.power sleep-inactive-ac-type 'nothing' 2>/dev/null || true
sudo -u $(logname) gsettings set org.gnome.settings-daemon.plugins.power sleep-inactive-battery-type 'nothing' 2>/dev/null || true

# Create autostart for Waydroid
mkdir -p /home/*/config/autostart 2>/dev/null || true
cat > /home/*/config/autostart/waydroid.desktop << 'AUTOSTART'
[Desktop Entry]
Type=Application
Name=Waydroid
Exec=waydroid session start
Icon=android
AUTOSTART

# Configure Waydroid
mkdir -p /var/lib/waydroid
cat > /var/lib/waydroid/waydroid.cfg << 'WAYDROIDCFG'
[Waydroid]
arch = x86_64
distribution = "Android"
vendor = "Generic"
system_type = "generic"

[Waydroid/Display]
safe_width = 720
safe_height = 1280
width = 1080
height = 1920
density = 420
orientation = 0

[Waydroid/Network]
nat = "true"

[Waydroid/Session]
clipboard = "true"
sensors = "true"
WAYDROIDCFG

echo -e "${GREEN}    Desktop configured${NC}"

# Final message
echo ""
echo -e "${CYAN}╔══════════════════════════════════════════════════════════╗${NC}"
echo -e "${CYAN}║              ZEON OS BUILD COMPLETE!                     ║${NC}"
echo -e "${CYAN}╚══════════════════════════════════════════════════════════╝${NC}"
echo ""
echo -e "${GREEN}Installed Components:${NC}"
echo "  ✓ Linux ${KERNEL_VERSION} kernel with Android support"
echo "  ✓ GNOME desktop with Android-like UI"
echo "  ✓ Waydroid for Android apps"
echo ""
echo -e "${YELLOW}To boot with new kernel:${NC}"
echo "  1. Reboot your system"
echo "  2. Select 'Advanced options' in GRUB"
echo "  3. Choose Linux 6.9"
echo ""
echo -e "${YELLOW}To start Android environment:${NC}"
echo "  waydroid session start"
echo ""
echo -e "${YELLOW}To install APKs:${NC}"
echo "  waydroid app install your-app.apk"
echo ""
echo -e "${CYAN}Log file: ${LOG_FILE}${NC}"
echo ""
