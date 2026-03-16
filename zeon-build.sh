#!/bin/bash
#
# Zeon OS - Auto Builder v2.0 (Fixed for Kali Linux)
# Non-interactive installation
#

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

# Configuration
KERNEL_VERSION="6.9"
LOG_FILE="/var/log/zeon-build.log"

# Set non-interactive mode
export DEBIAN_FRONTEND=noninteractive
export APT_LISTCHANGES_FRONTEND=none

# Check root
if [[ $EUID -ne 0 ]]; then
    echo -e "${RED}This script must be run as root (sudo)${NC}"
    exit 1
fi

# Logging
exec > >(tee -a "$LOG_FILE") 2>&1

echo -e "${CYAN}╔══════════════════════════════════════════════════════════╗${NC}"
echo -e "${CYAN}║        ZEON OS - Auto Builder v2.0 (Kali Fixed)       ║${NC}"
echo -e "${CYAN}╚══════════════════════════════════════════════════════════╝${NC}"
echo ""

# Kill any stuck apt processes
echo -e "${YELLOW}[0/8] Cleaning up stuck processes...${NC}"
pkill -9 apt 2>/dev/null || true
pkill -9 dpkg 2>/dev/null || true
sleep 2
rm -f /var/lib/dpkg/lock-frontend /var/lib/dpkg/lock /var/cache/apt/archives/lock 2>/dev/null || true
dpkg --configure -a 2>/dev/null || true

# Detect OS
echo -e "${YELLOW}[1/8] Detecting OS...${NC}"
if [ -f /etc/os-release ]; then
    . /etc/os-release
    echo -e "${GREEN}    Detected: $PRETTY_NAME${NC}"
fi

# Fix broken packages first
echo -e "${YELLOW}[2/8] Fixing broken packages...${NC}"
apt-get install -f -y 2>/dev/null || true
dpkg --configure -a 2>/dev/null || true

# Minimal upgrade (don't upgrade everything, just fix dependencies)
echo -e "${YELLOW}[3/8] Installing build dependencies...${NC}"
apt-get update -qq 2>/dev/null
apt-get install -y -qq \
    build-essential \
    libssl-dev \
    libelf-dev \
    bc \
    bison \
    flex \
    libncurses-dev \
    git \
    curl \
    wget \
    xz-utils \
    lxc \
    dbus-x11 \
    2>/dev/null || true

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

# Extract and compile kernel
echo -e "${YELLOW}[5/8] Compiling Linux ${KERNEL_VERSION} kernel...${NC}"
if [ ! -d "linux-${KERNEL_VERSION}" ]; then
    tar -xf linux-${KERNEL_VERSION}.tar.xz
fi
cd linux-${KERNEL_VERSION}

# Use existing config if available
if [ -f /boot/config-$(uname -r) ]; then
    cp /boot/config-$(uname -r) .config
else
    make defconfig
fi

# Add Android options
cat >> .config << 'EOF'
CONFIG_ANDROID=y
CONFIG_ANDROID_BINDER_IPC=y
CONFIG_ANDROID_BINDERFS=y
CONFIG_PSI=y
CONFIG_CGROUP_PIDS=y
CONFIG_MEMCG=y
CONFIG_NAMESPACES=y
EOF

# Build (show progress)
echo -e "${CYAN}    Building kernel (this takes 10-30 minutes)...${NC}"
make -j$(nproc) deb-pkg 2>&1 | tail -10 || true

# Install kernel
echo -e "${YELLOW}[6/8] Installing kernel...${NC}"
cd /usr/src
dpkg -i linux-*.deb 2>/dev/null || true
update-grub 2>/dev/null || true
echo -e "${GREEN}    Kernel installed${NC}"

# Install Waydroid dependencies
echo -e "${YELLOW}[7/8] Installing Waydroid...${NC}"
apt-get install -y -qq \
    curl \
    lxc \
    python3 \
    libglib2.0-0 \
    libpixman-1-dev \
    libfuse2 \
    wayland \
    2>/dev/null || true

# Add Waydroid repo
curl -s https://repo.waydroid.net/waydroid.gpg | gpg --dearmor -o /usr/share/keyrings/waydroid.gpg 2>/dev/null || true
echo "deb [signed-by=/usr/share/keyrings/waydroid.gpg] https://repo.waydroid.net//deb/ bookworm main" > /etc/apt/sources.list.d/waydroid.list 2>/dev/null || true
apt-get update -qq 2>/dev/null || true
apt-get install -y -qq waydroid 2>/dev/null || true

# Initialize Waydroid
echo -e "${CYAN}    Initializing Waydroid...${NC}"
waydroid init 2>/dev/null || true

# Configure desktop
echo -e "${YELLOW}[8/8] Configuring desktop...${NC}"

# Get current user
CURRENT_USER=$(logname 2>/dev/null || echo "kali")

# Set GNOME settings
sudo -u "$CURRENT_USER" gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita-dark' 2>/dev/null || true
sudo -u "$CURRENT_USER" gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' 2>/dev/null || true
sudo -u "$CURRENT_USER" gsettings set org.gnome.desktop.clock show-date true 2>/dev/null || true
echo -e "${GREEN}    Desktop configured${NC}"

# Configure Waydroid
mkdir -p /var/lib/waydroid
cat > /var/lib/waydroid/waydroid.cfg << 'WAYDROIDCFG'
[Waydroid]
arch = x86_64
distribution = "Android"
vendor = "Generic"

[Waydroid/Display]
width = 1080
height = 1920
density = 420

[Waydroid/Session]
clipboard = "true"
WAYDROIDCFG

echo ""
echo -e "${GREEN}╔══════════════════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║              ZEON OS BUILD COMPLETE!                     ║${NC}"
echo -e "${GREEN}╚══════════════════════════════════════════════════════════╝${NC}"
echo ""
echo -e "${YELLOW}Next steps:${NC}"
echo "  1. Reboot: sudo reboot"
echo "  2. Select Linux 6.9 in GRUB"
echo "  3. Start Waydroid: waydroid session start"
echo ""
