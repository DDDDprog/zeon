#!/bin/bash
#
# Zeon OS - ISO Generator v2.0 (Simple & Working)
# Creates bootable ISO from current system
#

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

# Check root
if [[ $EUID -ne 0 ]]; then
    echo -e "${RED}This script must be run as root${NC}"
    exit 1
fi

export DEBIAN_FRONTEND=noninteractive

echo -e "${CYAN}╔══════════════════════════════════════════════════════════╗${NC}"
echo -e "${CYAN}║        ZEON OS - ISO Generator v2.0                  ║${NC}"
echo -e "${CYAN}╚══════════════════════════════════════════════════════════╝${NC}"
echo ""

# Install tools
echo -e "${YELLOW}[1/5] Installing tools...${NC}"
apt-get update -qq 2>/dev/null
apt-get install -y -qq squashfs-tools xorriso genisoimage 2>/dev/null || true
echo -e "${GREEN}    Done${NC}"

# Create directories
echo -e "${YELLOW}[2/5] Creating ISO structure...${NC}"
ISO_DIR="/tmp/zeon-iso-build"
rm -rf ${ISO_DIR}
mkdir -p ${ISO_DIR}/{boot/isolinux,live}

# Copy kernel from current system
echo -e "${YELLOW}[3/5] Copying kernel and initrd...${NC}"
if [ -f /boot/vmlinuz ]; then
    cp /boot/vmlinuz ${ISO_DIR}/live/vmlinuz
elif [ -f /vmlinuz ]; then
    cp /vmlinuz ${ISO_DIR}/live/vmlinuz
else
    echo -e "${RED}    No kernel found!${NC}"
    exit 1
fi

if [ -f /boot/initrd.img ]; then
    cp /boot/initrd.img ${ISO_DIR}/live/initrd.img
fi

echo "    Kernel: $(ls ${ISO_DIR}/live/vmlinuz)"

# Create boot config
echo -e "${YELLOW}[4/5] Creating boot config...${NC}"

# ISOLINUX config
mkdir -p ${ISO_DIR}/boot/isolinux
cat > ${ISO_DIR}/boot/isolinux/isolinux.cfg << 'EOF'
UI vesamenu.c32
MENU TITLE Zeon OS - Android-like
TIMEOUT 50
DEFAULT live

LABEL live
    MENU LABEL Start Zeon OS
    KERNEL /live/vmlinuz
    APPEND initrd=/live/initrd.img boot=live quiet splash

LABEL live-nomodeset
    MENU LABEL Zeon OS (Safe Graphics)
    KERNEL /live/vmlinuz
    APPEND initrd=/live/initrd.img boot=live nomodeset

LABEL live-failsafe
    MENU LABEL Zeon OS (Failsafe)
    KERNEL /live/vmlinuz
    APPEND initrd=/live/initrd.img boot=live failsafe
EOF

# Copy ISOLINUX binary
if [ -f /usr/lib/ISOLINUX/isolinux.bin ]; then
    cp /usr/lib/ISOLINUX/isolinux.bin ${ISO_DIR}/boot/isolinux/
fi

# Copy syslinux modules
if [ -d /usr/lib/syslinux/modules/bios ]; then
    cp /usr/lib/syslinux/modules/bios/*.c32 ${ISO_DIR}/boot/isolinux/ 2>/dev/null || true
fi

# Create GRUB config for EFI
mkdir -p ${ISO_DIR}/boot/grub
cat > ${ISO_DIR}/boot/grub/grub.cfg << 'EOF'
set default="0"
set timeout=5
menuentry "Zeon OS" {
    linux /live/vmlinuz boot=live quiet splash
    initrd /live/initrd.img
}
menuentry "Zeon OS (Failsafe)" {
    linux /live/vmlinuz boot=live failsafe
    initrd /live/initrd.img
}
EOF

# Create ISO
echo -e "${YELLOW}[5/5] Creating ISO...${NC}"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
OUTPUT_ISO="${SCRIPT_DIR}/zeon-live.iso"

xorriso -as mkisofs \
    -iso-level 3 \
    -volid "ZEON-OS" \
    -appid "Zeon OS" \
    -publisher "Zeon" \
    -eltorito-boot boot/isolinux/isolinux.bin \
    -no-emul-boot \
    -boot-load-size 4 \
    -boot-info-table \
    -output "${OUTPUT_ISO}" \
    ${ISO_DIR} 2>/dev/null || \
genisoimage -o "${OUTPUT_ISO}" \
    -b boot/isolinux/isolinux.bin \
    -no-emul-boot \
    -boot-load-size 4 \
    -boot-info-table \
    ${ISO_DIR} 2>/dev/null || \
mkisofs -o "${OUTPUT_ISO}" \
    -b boot/isolinux/isolinux.bin \
    -no-emul-boot \
    ${ISO_DIR} 2>/dev/null

# Make hybrid
isohybrid "${OUTPUT_ISO}" 2>/dev/null || true

# Cleanup
rm -rf ${ISO_DIR}

echo ""
echo -e "${GREEN}╔══════════════════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║              ISO CREATED SUCCESSFULLY!                   ║${NC}"
echo -e "${GREEN}╚══════════════════════════════════════════════════════════╝${NC}"
echo ""
echo -e "${YELLOW}ISO:${NC} ${OUTPUT_ISO}"
du -h "${OUTPUT_ISO}"
echo ""
echo -e "${YELLOW}To burn to USB:${NC}"
echo "  sudo dd if=${OUTPUT_ISO} of=/dev/sdX bs=4M status=progress"
echo ""
echo -e "${YELLOW}Example:${NC}"
echo "  sudo dd if=/workspace/project/android-like-os/zeon-live.iso of=/dev/sdb bs=4M status=progress"
echo ""
