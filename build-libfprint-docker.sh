#!/usr/bin/env bash

set -e

WORKDIR="$HOME/libfprint-build"
OUTPUT="$WORKDIR/output"

echo "[+] Creating workspace..."
mkdir -p "$WORKDIR"
mkdir -p "$OUTPUT"

cd "$WORKDIR"

if [ -n "$1" ]; then
    UBUNTU_VERSION="$1"
    echo "[+] Using provided Ubuntu version: ${UBUNTU_VERSION}"
else
    if command -v lsb_release &> /dev/null; then
        UBUNTU_VERSION=$(lsb_release -rs)
    elif [ -f /etc/os-release ]; then
        UBUNTU_VERSION=$(. /etc/os-release && echo "$VERSION_ID")
    fi

    if [ -z "$UBUNTU_VERSION" ]; then
        UBUNTU_VERSION="23.10"
        echo "[+] Warning: Could not detect Ubuntu version. \
        Using default: ${UBUNTU_VERSION}"
    fi
fi

echo "[+] Pulling Docker image (Ubuntu ${UBUNTU_VERSION})..."
docker pull ubuntu:${UBUNTU_VERSION}

echo "[+] Running build container..."

docker run --rm -it \
  -v "$WORKDIR:/work" \
  ubuntu:${UBUNTU_VERSION} \
  bash -c "
    set -e

    echo '[+] Updating packages...'
    apt update

    echo '[+] Installing dependencies...'
    DEBIAN_FRONTEND=noninteractive apt install -y \
      cmake udev appstream gdb valgrind git meson \
      ninja-build build-essential pkg-config libglib2.0-dev \
      libgusb-dev libgirepository1.0-dev libpixman-1-dev \
      libnss3-dev libgudev-1.0-dev gtk-doc-tools \
      libssl-dev libcairo2-dev ca-certificates

    cd /work

    echo '[+] Cloning libfprint (elanmoc2)...'
    rm -rf libfprint
    git clone -b elanmoc2 --single-branch https://gitlab.freedesktop.org/Depau/libfprint.git

    cd libfprint

    echo '[+] Setting up build...'
    meson setup builddir --prefix=/usr/local

    cd builddir

    echo '[+] Compiling...'
    ninja

    echo '[+] Installing into staged directory...'
    DESTDIR=/work/output ninja install

    echo '[+] Build complete!'
  "

echo "[+] Build artifacts are in: $OUTPUT"
echo "[+] Docker build phase done."
echo ""

read -p "[?] Do you want to run the install script now? (Will prompt for sudo) [y/N] " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo "[+] Launching install script..."
    SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" &> /dev/null && pwd)"
    sudo "$SCRIPT_DIR/install.sh"
else
    echo "[+] You can install later by running: sudo ./install.sh"
fi
