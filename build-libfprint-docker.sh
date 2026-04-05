#!/usr/bin/env bash

set -e

WORKDIR="$HOME/libfprint-build"
OUTPUT="$WORKDIR/output"

echo "[+] Creating workspace..."
mkdir -p "$WORKDIR"
mkdir -p "$OUTPUT"

cd "$WORKDIR"

echo "[+] Pulling Docker image (Ubuntu 24.04)..."
docker pull ubuntu:24.04

echo "[+] Running build container..."

docker run --rm -it \
  -v "$WORKDIR:/work" \
  ubuntu:24.04 \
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
echo "[+] Done."
