#!/bin/bash
cd $HOME/clutch-deck; node deck.js || exit 1
B=$(ls -d ~/.cache/ms-playwright/chromium_headless_shell-1254/*/chrome-headless-shell | head -1)
$B --no-sandbox --allow-file-access-from-files --no-pdf-header-footer --virtual-time-budget=4000 --print-to-pdf=out/Clutch-pitch-deck.pdf file://$PWD/deck.html 2>&1 | tail -1
.venv/bin/python fit.py
.venv/bin/python animate.py || exit 1
.venv/bin/python - <<'P'
import pymupdf
from PIL import Image
d=pymupdf.open('out/Clutch-pitch-deck.pdf');print('pages',len(d),d[0].rect)
for i,p in enumerate(d):
  x=p.get_pixmap(dpi=66);Image.frombytes('RGB',(x.width,x.height),x.samples).save(f'prev/s{i+1}.jpg',quality=30)
P
wc -l prev/s*.jpg; ls -la out; sync
