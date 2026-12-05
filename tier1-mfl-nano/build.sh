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

echo "==> Building Tier 1 MFL Gradiometer firmware for Arduino Nano V3 (ATmega328P Supermini)..."

if PIO_BIN="$(find_pio)"; then
    echo "    Using PlatformIO: $PIO_BIN"
    "$PIO_BIN" run -e nanoatmega328old
    echo "==> Build complete: .pio/build/nanoatmega328old/firmware.hex"
elif command -v arduino-cli >/dev/null 2>&1; then
    echo "    Using arduino-cli (FQBN: arduino:avr:nano:cpu=atmega328old)"
    mkdir -p build
    arduino-cli compile \
        --fqbn arduino:avr:nano:cpu=atmega328old \
        --output-dir build \
        mfl_inspector/mfl_inspector.ino
    echo "==> Build complete: build/mfl_inspector.ino.hex"
else
    echo "Error: Neither PlatformIO ('pio') nor 'arduino-cli' was found." >&2
    echo "Install PlatformIO on macOS with:  brew install platformio" >&2
    echo "Or install Arduino CLI with:       brew install arduino-cli" >&2
    exit 1
fi
