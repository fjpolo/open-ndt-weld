#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

if command -v pio >/dev/null 2>&1; then
    exec pio device monitor -b 115200
elif [[ -x "$HOME/.platformio/penv/bin/pio" ]]; then
    exec "$HOME/.platformio/penv/bin/pio" device monitor -b 115200
fi

PORT="${RP2040_PORT:-$(ls /dev/cu.usbmodem* /dev/ttyACM* 2>/dev/null | head -n 1 || true)}"
if [[ -z "$PORT" ]]; then
    echo "Error: No RP2040-Zero serial port found. Plug in the board or set RP2040_PORT." >&2
    exit 1
fi

echo "==> Monitoring $PORT at 115200 baud (Ctrl-A then K to exit screen)..."
exec screen "$PORT" 115200

