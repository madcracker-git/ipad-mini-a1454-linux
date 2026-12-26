#!/bin/bash
# Screenshot of Linux on the iPad: shot.sh file.png   (needs Python with Pillow)
set -euo pipefail; . "$(dirname "$0")/config.sh"
ipad 'cat /dev/fb0' | python -c '
import sys; from PIL import Image
b = sys.stdin.buffer.read(768 * 1024 * 4)
Image.frombuffer("RGB", (768, 1024), b, "raw", "BGRX", 3072, 1).save(sys.argv[1])' "$1"
