#!/usr/bin/env bash
# Build the submission PDF.
#   1. placeholder images for any missing screenshot slot
#   2. architecture diagram render (only if img/diagram.png is absent)
#   3. report.md -> report.html -> A4 PDF
set -euo pipefail
cd "$(dirname "$0")"

OUT="${OUT:-YourName_EWB_VPC_Peering.pdf}"

python3 make_placeholders.py

if [ ! -f img/diagram.png ] || [ "${FORCE_DIAGRAM:-0}" = "1" ]; then
  google-chrome --headless=new --disable-gpu --no-sandbox --hide-scrollbars \
    --window-size=1560,960 --screenshot=img/diagram.png \
    "file://$PWD/diagram.html" >/dev/null 2>&1
  python3 - <<'TRIM'
from PIL import Image, ImageChops
im = Image.open("img/diagram.png").convert("RGB")
bg = Image.new("RGB", im.size, (255, 255, 255))
box = ImageChops.difference(im, bg).getbbox()
if box:
    pad = 16
    l, t, r, b = box
    im.crop((max(0, l - pad), max(0, t - pad),
             min(im.width, r + pad), min(im.height, b + pad))).save("img/diagram.png")
TRIM
  echo "diagram rendered: img/diagram.png"
fi

pandoc report.md \
  --from markdown+pipe_tables+raw_html \
  --to html5 \
  --standalone \
  --metadata title="EWB VPC Peering" \
  --css report.css \
  --output .report.html

google-chrome --headless=new --disable-gpu --no-sandbox \
  --no-pdf-header-footer \
  --print-to-pdf="$OUT" \
  "file://$PWD/.report.html" >/dev/null 2>&1

echo "written: $OUT ($(du -h "$OUT" | cut -f1))"
