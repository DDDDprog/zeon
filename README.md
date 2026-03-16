# Android-like OS (Linux 6.9)

A bootable Android-like operating system built on Linux with Waydroid for running Android applications.

## Features

- **Linux 6.9 Kernel** - Latest mainline kernel with Android-specific configurations
- **Mobile-friendly Desktop** - GNOME-based UI configured for Android-like experience
- **Waydroid Integration** - Native Android app support via containerization
- **Touch-optimized** - Tablet/phone-friendly interface
- **Bootable** - Ready for installation on PCs and tablets

## Components

| File | Description |
|------|-------------|
| `setup.sh` | Main installation script |
| `android-desktop.sh` | Desktop configuration for Android-like UI |
| `waydroid-manager.sh` | Android container management |
| `waydroid_config.yml` | Waydroid configuration |
| `kernel-config` | Linux 6.9 kernel config for Android |
| `grub.cfg` | GRUB bootloader configuration |

## Quick Start

### 1. Run Full Setup

```bash
cd android-like-os
chmod +x setup.sh
sudo ./setup.sh
```

Select option 1 for full installation (Desktop + Waydroid + Kernel 6.9)

### 2. Configure Desktop

```bash
chmod +x android-desktop.sh
./android-desktop.sh
```

### 3. Initialize Waydroid

```bash
chmod +x waydroid-manager.sh
sudo ./waydroid-manager.sh init
sudo ./waydroid-manager.sh start
```

## Requirements

### Hardware
- x86_64 PC or tablet
- 4GB RAM minimum (8GB recommended)
- 20GB storage
- UEFI boot support

### Software
- Debian 12+ or Ubuntu 22.04+
- Root/sudo access
- Internet connection

## Installation Options

### Option 1: Full Installation
Includes everything:
- GNOME desktop with mobile customization
- Waydroid for Android apps
- Linux 6.9 kernel (compiled)

### Option 2: Desktop + Waydroid
- Desktop environment
- Waydroid
- Uses system kernel

### Option 3: Desktop Only
- GNOME with Android-like configuration
- No Android app support

## Post-Installation

### Starting the Desktop
- Log out and select GNOME (or GNOME on Wayland)
- The desktop will look and feel like Android

### Running Android Apps
```bash
# Start Waydroid
sudo waydroid session start

# Install an APK
waydroid app install myapp.apk

# Launch an app
waydroid app launch com.android.settings
```

### Recommended GNOME Extensions
Install from https://extensions.gnome.org:
- **Dash to Panel** - Android-style taskbar
- **GSConnect** - Android device sync
- **Desktop Icons NG** - Desktop icons

## Kernel 6.9 Features

The custom kernel includes:
- Android Binder IPC driver
- Memory cgroups for app isolation
- PSI (Pressure Stall Information)
- Container namespaces
- Touchscreen drivers
- Wayland/drm graphics
- Virtualization support (VirtIO)

## Troubleshooting

### Waydroid Won't Start
```bash
# Check status
waydroid status

# Restart session
waydroid session stop
waydroid session start
```

### Graphics Issues
Ensure you're using Wayland (not X11):
```bash
echo $XDG_SESSION_TYPE
# Should output: wayland
```

### No Android Apps Available
Initialize Waydroid with images:
```bash
sudo waydroid init
```

## Building from Source

### Compile Linux 6.9 Kernel

```bash
# Download source
wget https://cdn.kernel.org/pub/linux/kernel/v6.x/linux-6.9.tar.xz
tar -xf linux-6.9.tar.xz
cd linux-6.9

# Apply Android config
cp /path/to/android-like-os/kernel-config .config

# Build
make -j$(nproc) deb-pkg

# Install
sudo dpkg -i ../linux-*.deb
sudo update-grub
```

## License

MIT License - Feel free to use and modify.

## Credits

- [Waydroid](https://waydro.id/) - Android container for Linux
- [GNOME](https://gnome.org/) - Desktop environment
- [Linux Kernel](https://kernel.org/) - Version 6.9
# zeon
