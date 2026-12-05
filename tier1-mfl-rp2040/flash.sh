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

# Build first unless --no-build is passed
if [[ "${1:-}" != "--no-build" ]]; then
    "$SCRIPT_DIR/build.sh"
fi

UF2_PIO="$SCRIPT_DIR/.pio/build/waveshare_rp2040_zero/firmware.uf2"
UF2_ARDUINO="$SCRIPT_DIR/build/mfl_inspector.ino.uf2"

# Check if RP2040-Zero is mounted in BOOTSEL mass-storage mode
for RPI_VOL in "/Volumes/RPI-RP2" "/media/$USER/RPI-RP2" "/mnt/RPI-RP2"; do
    if [[ -d "$RPI_VOL" ]]; then
        if [[ -f "$UF2_PIO" ]]; then
            echo "==> Detected BOOTSEL drive at $RPI_VOL. Copying $UF2_PIO..."
            cp "$UF2_PIO" "$RPI_VOL/"
            echo "==> Flashed via UF2! RP2040-Zero will reboot automatically."
            exit 0
        elif [[ -f "$UF2_ARDUINO" ]]; then
            echo "==> Detected BOOTSEL drive at $RPI_VOL. Copying $UF2_ARDUINO..."
            cp "$UF2_ARDUINO" "$RPI_VOL/"
            echo "==> Flashed via UF2! RP2040-Zero will reboot automatically."
            exit 0
        fi
    fi
done

# Otherwise upload over USB Serial
if PIO_BIN="$(find_pio)"; then
    echo "==> Uploading via PlatformIO..."
    "$PIO_BIN" run -t upload
elif command -v arduino-cli >/dev/null 2>&1; then
    PORT="${RP2040_PORT:-$(ls /dev/cu.usbmodem* 2>/dev/null | head -n 1 || true)}"
    if [[ -z "$PORT" ]]; then
        echo "Error: No RP2040-Zero serial port (/dev/cu.usbmodem*) or RPI-RP2 drive found." >&2
        echo "Tip: Hold BOOT while plugging in the RP2040-Zero, then re-run ./flash.sh" >&2
        exit 1
    fi
    echo "==> Uploading via arduino-cli to $PORT..."
    arduino-cli upload -p "$PORT" --fqbn rp2040:rp2040:waveshare_rp2040_zero --input-dir build
else
    echo "Error: Neither PlatformIO ('pio') nor 'arduino-cli' was found." >&2
    exit 1
fi

