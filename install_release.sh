#!/usr/bin/env bash
set -e

BUILDDIR=build-auto
PREBUILT_SERVER_URL=https://github.com/Genymobile/scrcpy/releases/download/v3.3.3/scrcpy-server-v3.3.3
PREBUILT_SERVER_SHA256=7e70323ba7f259649dd4acce97ac4fefbae8102b2c6d91e2e7be613fd5354be0

# specific prefix depending on architecture (Intel vs Apple Silicon) and OS
if command -v brew &> /dev/null; then
    PREFIX=$(brew --prefix)
else
    PREFIX=/usr/local
fi

echo "[scrcpy] Downloading prebuilt server..."
if command -v wget &> /dev/null; then
    wget "$PREBUILT_SERVER_URL" -O scrcpy-server
elif command -v curl &> /dev/null; then
    curl -L "$PREBUILT_SERVER_URL" -o scrcpy-server
else
    echo "Error: neither wget nor curl found"
    exit 1
fi

echo "[scrcpy] Verifying prebuilt server..."
if command -v shasum &> /dev/null; then
    echo "$PREBUILT_SERVER_SHA256  scrcpy-server" | shasum -a 256 -c
elif command -v sha256sum &> /dev/null; then
    echo "$PREBUILT_SERVER_SHA256  scrcpy-server" | sha256sum -c
else
    echo "Warning: neither shasum nor sha256sum found, skipping verification"
fi

echo "[scrcpy] Building client..."
rm -rf "$BUILDDIR"
meson setup "$BUILDDIR" --buildtype=release --strip -Db_lto=true \
    -Dprebuilt_server=scrcpy-server --prefix="$PREFIX"
cd "$BUILDDIR"
ninja

echo "[scrcpy] Installing..."
if [ -w "$PREFIX" ] || [ -w "$(dirname "$PREFIX")" ]; then
    ninja install
else
    echo "[scrcpy] Install prefix $PREFIX is not writable, using sudo..."
    sudo ninja install
fi
