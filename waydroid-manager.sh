#!/bin/bash
#
# Waydroid Manager Script
# Manages the Android container for running Android apps

# Check if running as root
if [[ $EUID -ne 0 ]]; then
    echo "This script should be run with sudo for system-wide installation"
fi

WAYDROID_CONFIG_DIR="/var/lib/waydroid"
WAYDROID_DATA_DIR="/home/.waydroid"
WAYDROID_IMAGES_DIR="/var/lib/waydroid/images"

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

init_waydroid() {
    echo -e "${YELLOW}Initializing Waydroid...${NC}"
    
    # Initialize waydroid with custom images
    waydroid init -i "https://sourceforge.net/projects/waydroid/files/images/lineage/lineage-20.0/20240401/waydroid_x86_64-system-aws-20.zip/download" \
                   -g "https://sourceforge.net/projects/waydroid/files/images/lineage/lineage-20.0/20240401/waydroid_x86_64-vendor-aws-20.zip/download"
    
    echo -e "${GREEN}Waydroid initialized!${NC}"
}

start_waydroid() {
    echo -e "${YELLOW}Starting Waydroid session...${NC}"
    waydroid session start
    echo -e "${GREEN}Waydroid session started!${NC}"
}

stop_waydroid() {
    echo -e "${YELLOW}Stopping Waydroid session...${NC}"
    waydroid session stop
    echo -e "${GREEN}Waydroid session stopped!${NC}"
}

list_apps() {
    echo -e "${YELLOW}Listing installed Android apps...${NC}"
    waydroid app list
}

install_apk() {
    if [ -z "$1" ]; then
        echo -e "${RED}Usage: $0 install <apk-file>${NC}"
        exit 1
    fi
    
    echo -e "${YELLOW}Installing APK: $1${NC}"
    waydroid app install "$1"
    echo -e "${GREEN}APK installed!${NC}"
}

launch_app() {
    if [ -z "$1" ]; then
        echo -e "${RED}Usage: $0 launch <package-name>${NC}"
        exit 1
    fi
    
    echo -e "${YELLOW}Launching app: $1${NC}"
    waydroid app launch "$1"
}

show_help() {
    echo "Waydroid Manager"
    echo ""
    echo "Usage: $0 [command]"
    echo ""
    echo "Commands:"
    echo "  init              Initialize Waydroid with Android images"
    echo "  start             Start Waydroid session"
    echo "  stop              Stop Waydroid session"
    echo "  list              List installed Android apps"
    echo "  install <file>   Install an APK file"
    echo "  launch <pkg>     Launch an Android app"
    echo "  status            Show Waydroid status"
    echo ""
}

case "$1" in
    init)
        init_waydroid
        ;;
    start)
        start_waydroid
        ;;
    stop)
        stop_waydroid
        ;;
    list)
        list_apps
        ;;
    install)
        install_apk "$2"
        ;;
    launch)
        launch_app "$2"
        ;;
    status)
        waydroid status
        ;;
    *)
        show_help
        ;;
esac
