#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

find_pio() {
    if command -v pio >/dev/null 2>&1; then
        command -v pio
    elif [[ -x "$HOME/.platformio/penv/bin/pio" ]]; then
        echo "$HOME/.platformio/penv/bin/pio"
    else
        return 1
    fi
}

USE_OLD_BOOTLOADER=false
NO_BUILD=false
for arg in "$@"; do
    case "$arg" in
        --old-bootloader) USE_OLD_BOOTLOADER=true ;;
        --no-build)       NO_BUILD=true ;;
    esac
done

if [[ "$NO_BUILD" == false ]]; then
    "$SCRIPT_DIR/build.sh"
fi

if PIO_BIN="$(find_pio)"; then
    ENV_NAME="nanoatmega328new"
    if [[ "$USE_OLD_BOOTLOADER" == true ]]; then
        ENV_NAME="nanoatmega328old"
    fi
    echo "==> Uploading via PlatformIO ($ENV_NAME)..."
    "$PIO_BIN" run -e "$ENV_NAME" -t upload
elif command -v arduino-cli >/dev/null 2>&1; then
    PORT="${NANO_PORT:-$(ls /dev/cu.wchusbserial* /dev/cu.usbserial* /dev/ttyUSB* 2>/dev/null | head -n 1 || true)}"
    if [[ -z "$PORT" ]]; then
        echo "Error: No CH340E / Arduino Nano serial port found (/dev/cu.wchusbserial* or /dev/cu.usbserial*)." >&2
        echo "Tip: Set NANO_PORT=/dev/cu.your_port and re-run ./flash.sh" >&2
        exit 1
    fi
    FQBN="arduino:avr:nano:cpu=atmega328"
    if [[ "$USE_OLD_BOOTLOADER" == true ]]; then
        FQBN="arduino:avr:nano:cpu=atmega328old"
    fi
    echo "==> Uploading via arduino-cli ($FQBN) to $PORT..."
    arduino-cli upload -p "$PORT" --fqbn "$FQBN" --input-dir build
else
    echo "Error: Neither PlatformIO ('pio') nor 'arduino-cli' was found." >&2
    exit 1
fi
