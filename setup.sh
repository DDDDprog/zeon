#!/bin/bash
#
# Android-like OS Setup Script
# Creates a bootable Android-like OS using Linux with Waydroid for Android app support
#
# This script sets up:
# - Mobile-friendly GNOME desktop environment
# - Linux 6.9 kernel (optional, can use existing)
# - Waydroid for running Android apps
# - Custom Android-like theme and launcher

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}  Android-like OS Setup Script${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

# Check if running as root
if [[ $EUID -ne 0 ]]; then
   echo -e "${RED}This script must be run as root (sudo)${NC}"
   exit 1
fi

# Detect OS
if [ -f /etc/os-release ]; then
    . /etc/os-release
    OS=$ID
    OS_VERSION=$VERSION_ID
else
    echo -e "${RED}Cannot detect OS${NC}"
    exit 1
fi

echo -e "${GREEN}Detected OS: $OS $OS_VERSION${NC}"
echo ""

# Function to install on Debian/Ubuntu
install_debian() {
    echo -e "${YELLOW}Installing for Debian/Ubuntu...${NC}"
    
    # Update package lists
    apt update
    
    # Install GNOME desktop
    echo -e "${YELLOW}Installing GNOME Desktop Environment...${NC}"
    apt install -y gnome-session gnome-shell gnome-tweaks gnome-extensions-app
    
    # Install required packages
    echo -e "${YELLOW}Installing required packages...${NC}"
    apt install -y \
        git curl wget \
        build-essential \
        libssl-dev libelf-dev \
        bc bison flex libncurses-dev \
        lxc \
        pipewire \
        libglib2.0-0 \
        libpixman-1-dev \
        libdtdev \
        libfuse2 \
        libhybris \
        libhybris-common1 \
        libsdl2-2.0-0 \
        libgtk-3-0 \
        adwaita-icon-theme \
        gnome-themes-extra \
        chrome-gnome-shell \
        xdotool wmctrl
    
    # Add Waydroid repository (for Debian Bookworm)
    if [ "$OS" = "debian" ] && [ "$OS_VERSION" = "12" ]; then
        echo -e "${YELLOW}Adding Waydroid repository...${NC}"
        curl -s https://repo.waydroid.net/waydroid.gpg | gpg --dearmor -o /usr/share/keyrings/waydroid.gpg
        echo "deb [signed-by=/usr/share/keyrings/waydroid.gpg] https://repo.waydroid.net//deb/ bookworm main" > /etc/apt/sources.list.d/waydroid.list
        apt update
        apt install -y waydroid
    fi
    
    # Install desktop extensions for mobile-like experience
    echo -e "${YELLOW}Installing GNOME Shell extensions for mobile experience...${NC}"
    
    # Dash to Panel - Android-like taskbar
    gnome-extensions install dash-to-panel@stocknroll.gmail.com --force 2>/dev/null || true
    
    # GSConnect - Android notifications sync
    gnome-extensions install gsconnect@andyholmes.github.io --force 2>/dev/null || true
    
    # Removable Drive Menu
    gnome-extensions install removable-drive-menu@gnome-shell-extensions.gcampax.github.com --force 2>/dev/null || true
    
    # Top Bar Organizer
    gnome-extensions install top-bar-organizer@jeremy-rector.gmail.com --force 2>/dev/null || true
}

# Function to configure mobile-like UI
configure_mobile_ui() {
    echo -e "${YELLOW}Configuring mobile-like UI...${NC}"
    
    # Create mobile-friendly GNOME settings
    mkdir -p /etc/dconf/profile
    
    # Create user dconf database
    cat > /etc/dconf/profile/user << 'EOF'
user-db:user
system-db:local
EOF
    
    # Configure GNOME for mobile-like experience
    cat > /etc/dconf/db/local.d/01-mobile-settings << 'EOF'
[org/gnome/desktop]
enable-animations=false
clock-format='24h'
clock-show-date=true

[org/gnome/desktop/interface]
gtk-theme='Adwaita-dark'
icon-theme='Adwaita'
cursor-theme='Adwaita'
show-symbolic-icons=true

[org/gnome/shell]
favorite-apps=['org.gnome.Nautilus.desktop', 'firefox.desktop', 'org.gnome.Settings.desktop', 'waydroid.desktop']

[org/gnome/desktop/notifications]
show-in-lock-screen=false

[org/gnome/settings-daemon/plugins/power]
ambient-enabled=true
EOF
    
    dconf update
    
    echo -e "${GREEN}Mobile UI configuration complete!${NC}"
}

# Function to compile Linux 6.9 kernel
compile_kernel() {
    KERNEL_VERSION="6.9"
    KERNEL_DIR="/usr/src/linux-${KERNEL_VERSION}"
    
    echo -e "${YELLOW}Downloading Linux ${KERNEL_VERSION} kernel...${NC}"
    
    # Download kernel source
    cd /usr/src
    wget -q https://cdn.kernel.org/pub/linux/kernel/v6.x/linux-${KERNEL_VERSION}.tar.xz
    tar -xf linux-${KERNEL_VERSION}.tar.xz
    rm linux-${KERNEL_VERSION}.tar.xz
    cd linux-${KERNEL_VERSION}
    
    echo -e "${YELLOW}Configuring kernel...${NC}"
    
    # Copy current config
    if [ -f /boot/config-$(uname -r) ]; then
        cp /boot/config-$(uname -r) .config
    else
        make defconfig
    fi
    
    # Enable Android-related kernel options
    echo "CONFIG_ANDROID=y" >> .config
    echo "CONFIG_ANDROID_BINDER_IPC=y" >> .config
    echo "CONFIG_ANDROID_BINDERFS=y" >> .config
    echo "CONFIG_PSI=y" >> .config
    echo "CONFIG_CGROUP_PIDS=y" >> .config
    echo "CONFIG_MEMCG=y" >> .config
    
    echo -e "${YELLOW}Compiling kernel (this may take a while)...${NC}"
    make -j$(nproc) deb-pkg
    
    echo -e "${GREEN}Kernel compiled! Installing...${NC}"
    dpkg -i /lib/modules/*.deb
    dpkg -i /linux-*.deb
    
    update-grub
    
    echo -e "${GREEN}Linux ${KERNEL_VERSION} kernel installed!${NC}"
}

# Main menu
echo "Select installation option:"
echo "1) Full installation (Desktop + Waydroid + Kernel 6.9)"
echo "2) Desktop environment + Waydroid only"
echo "3) Desktop environment only"
echo "4) Configure mobile UI"
echo "5) Compile Linux 6.9 kernel"
echo "6) Exit"

read -p "Enter choice [1-6]: " choice

case $choice in
    1)
        install_debian
        configure_mobile_ui
        compile_kernel
        ;;
    2)
        install_debian
        configure_mobile_ui
        ;;
    3)
        install_debian
        ;;
    4)
        configure_mobile_ui
        ;;
    5)
        compile_kernel
        ;;
    6)
        exit 0
        ;;
    *)
        echo -e "${RED}Invalid choice${NC}"
        exit 1
        ;;
esac

echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  Setup Complete!${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo "To start the desktop:"
echo "  - For headless: startx"
echo "  - For Wayland: log out and select GNOME on Wayland"
echo ""
echo "To start Waydroid:"
echo "  - waydroid init"
echo "  - waydroid session start"
echo ""
