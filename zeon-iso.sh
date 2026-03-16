#!/bin/bash
#
# Zeon OS - ISO Generator
# Creates a bootable live ISO for USB/PC
#
# Usage: sudo ./zeon-iso.sh
#

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

# Configuration
ISO_NAME="zeon-os"
ISO_VERSION="1.0"
ISO_LABEL="ZEON-OS"
ISO_DIR="/tmp/zeon-iso"
WORK_DIR="/tmp/zeon-work"
CHROOT_DIR="${WORK_DIR}/chroot"

# Check root
if [[ $EUID -ne 0 ]]; then
    echo -e "${RED}This script must be run as root${NC}"
    exit 1
fi

echo -e "${CYAN}╔══════════════════════════════════════════════════════════╗${NC}"
echo -e "${CYAN}║           ZEON OS - ISO Generator v1.0                ║${NC}"
echo -e "${CYAN}╚══════════════════════════════════════════════════════════╝${NC}"
echo ""

# Install required packages
echo -e "${YELLOW}[1/6] Installing required packages...${NC}"
apt-get update -qq
apt-get install -y -qq \
    debootstrap \
    squashfs-tools \
    xorriso \
    isolinux \
    syslinux-common \
    grub-pc-bin \
    grub-efi-amd64-signed \
    grub-imageboot \
    linux-image-amd64 \
    live-boot \
    system-boot \
    2>/dev/null || true
echo -e "${GREEN}    Done${NC}"

# Create directories
echo -e "${YELLOW}[2/6] Creating directory structure...${NC}"
mkdir -p ${ISO_DIR}/{boot/grub/x86_64-efi,boot/isolinux,live,EFI/boot}
mkdir -p ${CHROOT_DIR}/{etc,var,home,root,run,tmp,proc,sys,dev,boot,media/{cdrom,usb},mnt,srv}
echo -e "${GREEN}    Done${NC}"

# Bootstrap Debian system
echo -e "${YELLOW}[3/6] Installing base system (this takes time)...${NC}"
debootstrap --variant=minbase --arch=amd64 \
    bookworm ${CHROOT_DIR} http://deb.debian.org/debian/debian/ 2>&1 | tail -5

# Copy resolv.conf
cp /etc/resolv.conf ${CHROOT_DIR}/etc/resolv.conf

# Mount required filesystems
mount -t proc /proc ${CHROOT_DIR}/proc
mount -t sysfs /sys ${CHROOT_DIR}/sys
mount -t devpts /dev/pts ${CHROOT_DIR}/dev/pts

# Configure chroot
echo -e "${CYAN}    Configuring system in chroot...${NC}"
cat > ${CHROOT_DIR}/etc/apt/sources.list << 'EOF'
deb http://deb.debian.org/debian bookworm main contrib non-free
deb http://deb.debian.org/debian-security bookworm-security main
EOF

# Update and install packages in chroot
chroot ${CHROOT_DIR} apt-get update -qq
chroot ${CHROOT_DIR} apt-get install -y -qq \
    linux-image-amd64 \
    gnome-shell \
    gnome-tweaks \
    gnome-terminal \
    nautilus \
    firefox-esr \
    pipewire \
    wireplumber \
    2>/dev/null || true

# Install Waydroid
chroot ${CHROOT_DIR} bash -c "curl -s https://repo.waydroid.net/waydroid.gpg | gpg --dearmor -o /usr/share/keyrings/waydroid.gpg" 2>/dev/null || true
echo "deb [signed-by=/usr/share/keyrings/waydroid.gpg] https://repo.waydroid.net//deb/ bookworm main" > ${CHROOT_DIR}/etc/apt/sources.list.d/waydroid.list
chroot ${CHROOT_DIR} apt-get update -qq 2>/dev/null || true
chroot ${CHROOT_DIR} apt-get install -y -qq waydroid 2>/dev/null || true

# Copy Zeon scripts
mkdir -p ${CHROOT_DIR}/root/zeon
cp -r /workspace/project/android-like-os/* ${CHROOT_DIR}/root/zeon/ 2>/dev/null || true

# Configure GNOME for Android-like experience
chroot ${CHROOT_DIR} /bin/bash << 'GNOME' 2>/dev/null || true
gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita-dark'
gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
gsettings set org.gnome.desktop.clock show-date true
gsettings set org.gnome.desktop.clock clock-format '24h'
GNOME

# Create autostart
mkdir -p ${CHROOT_DIR}/etc/skel/.config/autostart
cat > ${CHROOT_DIR}/etc/skel/.config/autostart/waydroid.desktop << 'EOF'
[Desktop Entry]
Type=Application
Name=Waydroid
Exec=waydroid session start
Icon=android
EOF

# Configure Waydroid
mkdir -p ${CHROOT_DIR}/var/lib/waydroid
cat > ${CHROOT_DIR}/var/lib/waydroid/waydroid.cfg << 'EOF'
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
EOF

# Clean up
echo -e "${YELLOW}[4/6] Preparing ISO files...${NC}"
umount ${CHROOT_DIR}/dev/pts 2>/dev/null || true
umount ${CHROOT_DIR}/sys 2>/dev/null || true
umount ${CHROOT_DIR}/proc 2>/dev/null || true

# Create squashfs
mksquashfs ${CHROOT_DIR} ${ISO_DIR}/live/filesystem.squashfs \
    -comp xz -e boot 2>&1 | tail -3

# Copy kernel and initrd
cp ${CHROOT_DIR}/boot/vmlinuz-* ${ISO_DIR}/live/vmlinuz
cp ${CHROOT_DIR}/boot/initrd.img-* ${ISO_DIR}/live/initrd.img

# Create GRUB configuration
cat > ${ISO_DIR}/boot/grub/grub.cfg << 'EOF'
set default="0"
set timeout=5

menuentry "Zeon OS - Android-like" {
    linux /live/vmlinuz boot=live config components quiet splash
    initrd /live/initrd.img
}

menuentry "Zeon OS (failsafe)" {
    linux /live/vmlinuz boot=live config components failsafe
    initrd /live/initrd.img
}
EOF

# Create ISOLINUX configuration
cat > ${ISO_DIR}/boot/isolinux/isolinux.cfg << 'EOF'
UI vesamenu.c32
MENU TITLE Zeon OS - Android-like OS

LABEL live
    MENU LABEL Start Zeon OS
    KERNEL /live/vmlinuz
    APPEND initrd=/live/initrd.img boot=live config components quiet splash

LABEL failsafe
    MENU LABEL Zeon OS (failsafe)
    KERNEL /live/vmlinuz
    APPEND initrd=/live/initrd.img boot=live config components failsafe

LABEL memtest
    MENU LABEL Memory Test
    KERNEL /boot/memtest86+
EOF

# Copy ISOLINUX files
cp /usr/lib/ISOLINUX/isolinux.bin ${ISO_DIR}/boot/isolinux/
cp /usr/lib/syslinux/modules/bios/*.c32 ${ISO_DIR}/boot/isolinux/ 2>/dev/null || true

# Copy memtest
cp /boot/memtest86+ ${ISO_DIR}/boot/ 2>/dev/null || true

# Create EFI boot
cp ${CHROOT_DIR}/usr/lib/shim/shimx64.efi.signed ${ISO_DIR}/EFI/boot/bootx64.efi 2>/dev/null || true
cp /usr/lib/grub/x86_64-efi-signed/*.efi ${ISO_DIR}/EFI/boot/ 2>/dev/null || true
cp /usr/lib/grub/x86_64-efi-signed/*.mod ${ISO_DIR}/boot/grub/x86_64-efi/ 2>/dev/null || true

# Create ISO
echo -e "${YELLOW}[5/6] Creating ISO image...${NC}"
xorriso -as mkisofs \
    -iso-level 3 \
    -full-iso9660-filenames \
    -volid "${ISO_LABEL}" \
    -appid "Zeon OS" \
    -publisher "Zeon Team" \
    -preparer "Zeon ISO Builder" \
    -eltorito-boot boot/isolinux/isolinux.bin \
    -eltorito-catalog boot/isolinux/isolinux.cfg \
    -no-emul-boot \
    -boot-load-size 4 \
    -boot-info-table \
    -eltorito-alt-boot \
    -no-emul-test \
    -output /workspace/project/android-like-os/zeon-${ISO_VERSION}-amd64.iso \
    ${ISO_DIR}

# Make it hybrid for USB
isohybrid --uefi /workspace/project/android-like-os/zeon-${ISO_VERSION}-amd64.iso 2>/dev/null || true

# Cleanup
rm -rf ${ISO_DIR} ${WORK_DIR}

echo -e "${GREEN}    Done${NC}"

echo ""
echo -e "${GREEN}╔══════════════════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║              ISO CREATED SUCCESSFULLY!                   ║${NC}"
echo -e "${GREEN}╚══════════════════════════════════════════════════════════╝${NC}"
echo ""
echo -e "${YELLOW}ISO Location:${NC}"
echo "  /workspace/project/android-like-os/zeon-${ISO_VERSION}-amd64.iso"
echo ""
echo -e "${YELLOW}Size:${NC}"
du -h /workspace/project/android-like-os/zeon-${ISO_VERSION}-amd64.iso
echo ""
echo -e "${YELLOW}Burn to USB:${NC}"
echo "  sudo dd if=/workspace/project/android-like-os/zeon-${ISO_VERSION}-amd64.iso of=/dev/sdX bs=4M"
echo ""
echo -e "${YELLOW}Burn to DVD:${NC}"
echo "  sudo brasero /workspace/project/android-like-os/zeon-${ISO_VERSION}-amd64.iso"
echo ""
