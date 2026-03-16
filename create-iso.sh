#!/bin/bash
#
# Live ISO Creator for Android-like OS
# Creates a bootable ISO image with Android-like experience

set -e

# Configuration
ISO_NAME="android-like-os"
ISO_VERSION="1.0"
ISO_LABEL="ANDROIDLIKE"
ISO_DIR="/tmp/live-iso"
WORK_DIR="/tmp/live-build"
CHROOT_DIR="${WORK_DIR}/chroot"

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}  Android-like OS Live ISO Creator${NC}"
echo -e "${BLUE}========================================${NC}"

# Check root
if [[ $EUID -ne 0 ]]; then
    echo -e "${RED}This script must be run as root${NC}"
    exit 1
fi

# Install required packages
echo -e "${YELLOW}Installing required packages...${NC}"
apt-get update
apt-get install -y \
    debootstrap \
    squashfs-tools \
    xorriso \
    isolinux \
    syslinux-common \
    syslinux-efi \
    grub-efi-amd64-signed \
    grub-pc-bin \
    linux-image-amd64 \
    live-boot \
    root-tail

# Create directories
mkdir -p ${ISO_DIR}/{boot/grub,live}
mkdir -p ${CHROOT_DIR}/{etc,var,home,root,run,tmp,proc,sys,dev,boot,media/{cdrom,usb}}

# Bootstrap Debian
echo -e "${YELLOW}Bootstrap Debian system...${NC}"
debootstrap --variant=minbase --include=gnome-core,systemd,dbus \
    stable ${CHROOT_DIR} http://deb.debian.org/debian/debian/

# Copy resolv.conf
cp /etc/resolv.conf ${CHROOT_DIR}/etc/resolv.conf

# Mount required filesystems
mount -t proc /proc ${CHROOT_DIR}/proc
mount -t sysfs /sys ${CHROOT_DIR}/sys
mount -t devpts /dev/pts ${CHROOT_DIR}/dev/pts

# Configure chroot
cat > ${CHROOT_DIR}/etc/apt/sources.list << 'EOF'
deb http://deb.debian.org/debian stable main contrib non-free
deb http://deb.debian.org/debian-security stable-security main
EOF

# Update in chroot
chroot ${CHROOT_DIR} apt-get update
chroot ${CHROOT_DIR} apt-get install -y \
    linux-image-amd64 \
    gnome-shell \
    gnome-tweaks \
    waydroid \
    pipewire \
    libglib2.0-0

# Copy setup scripts
cp -r /workspace/project/android-like-os/* ${CHROOT_DIR}/root/

# Create desktop autostart
mkdir -p ${CHROOT_DIR}/etc/xdg/autostart
cat > ${CHROOT_DIR}/etc/xdg/autostart/waydroid.desktop << 'EOF'
[Desktop Entry]
Type=Application
Name=Waydroid
Exec=waydroid session start
Icon=android
EOF

# Configure GNOME for Android-like experience
chroot ${CHROOT_DIR} /bin/bash << 'GNOME'
# Set Android-like defaults
gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita-dark'
gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
gsettings set org.gnome.desktop.clock show-date true
gsettings set org.gnome.desktop.clock clock-format '24h'
gsettings set org.gnome.shell favorite-apps "['nautilus.desktop', 'firefox.desktop']"
GNOME

# Unmount filesystems
umount ${CHROOT_DIR}/dev/pts
umount ${CHROOT_DIR}/sys
umount ${CHROOT_DIR}/proc

# Create squashfs
echo -e "${YELLOW}Creating squashfs...${NC}"
mksquashfs ${CHROOT_DIR} ${ISO_DIR}/live/filesystem.squashfs \
    -comp xz -e boot

# Copy kernel and initrd
cp ${CHROOT_DIR}/boot/vmlinuz-* ${ISO_DIR}/live/vmlinuz
cp ${CHROOT_DIR}/boot/initrd.img-* ${ISO_DIR}/live/initrd

# Create GRUB configuration
cat > ${ISO_DIR}/boot/grub/grub.cfg << 'EOF'
set default="0"
set timeout=5

menuentry "Android-like OS" {
    linux /live/vmlinuz boot=live config components quiet splash
    initrd /live/initrd
}

menuentry "Android-like OS (failsafe)" {
    linux /live/vmlinuz boot=live config components failsafe
    initrd /live/initrd
}
EOF

# Create ISOLINUX configuration
mkdir -p ${ISO_DIR}/boot/isolinux
cat > ${ISO_DIR}/boot/isolinux/isolinux.cfg << 'EOF'
UI vesamenu.c32
MENU TITLE Android-like OS

LABEL live
    MENU LABEL Start Android-like OS
    KERNEL /live/vmlinuz
    APPEND initrd=/live/initrd boot=live config components quiet splash

LABEL failsafe
    MENU LABEL Android-like OS (failsafe)
    KERNEL /live/vmlinuz
    APPEND initrd=/live/initrd boot=live config components failsafe
EOF

# Copy ISOLINUX binaries
cp /usr/lib/ISOLINUX/isolinux.bin ${ISO_DIR}/boot/isolinux/
cp /usr/lib/syslinux/modules/bios/*.c32 ${ISO_DIR}/boot/isolinux/

# Create ISO
echo -e "${YELLOW}Creating ISO image...${NC}"
xorriso -as mkisofs \
    -iso-level 3 \
    -full-iso9660-filenames \
    -volid "${ISO_LABEL}" \
    -appid "Android-like OS" \
    -publisher "Android-like OS Team" \
    -preparer "Android-like OS Builder" \
    -eltorito-boot boot/isolinux/isolinux.bin \
    -eltorito-catalog boot/isolinux/isolinux.cfg \
    -no-emul-boot \
    -boot-load-size 4 \
    -boot-info-table \
    -output /workspace/project/android-like-os/${ISO_NAME}-${ISO_VERSION}.iso \
    ${ISO_DIR}

# Cleanup
rm -rf ${ISO_DIR} ${WORK_DIR}

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  ISO Created Successfully!${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo "ISO location: /workspace/project/android-like-os/${ISO_NAME}-${ISO_VERSION}.iso"
echo ""
echo "To burn to USB:"
echo "  sudo dd if=/workspace/project/android-like-os/${ISO_NAME}-${ISO_VERSION}.iso of=/dev/sdX bs=4M"
echo ""
