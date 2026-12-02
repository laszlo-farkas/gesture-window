#!/usr/bin/env python3
"""Isolate the README windows from original captures (Pillow required)."""
import argparse
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('source_directory', type=Path, help='Directory containing the original dated captures')
args = parser.parse_args()
output = Path(__file__).resolve().parents[1] / 'docs/screenshots'
# Original pixel coordinates; each shape includes the complete window border.
windows = {
    'settings-health': ('21.34.59', [(18,12,1640,1350,35)]),
    'gesture-assignments': ('21.35.12', [(32,16,1650,1353,35), (1170,498,1515,1670,23)]),
    'edge-sliders': ('21.35.21', [(8,4,1629,1341,35)]),
    'window-snapping': ('21.35.29', [(8,2,1630,1340,35)]),
    'capture-settings': ('21.35.36', [(14,8,1635,1344,35)]),
    'trackpad-preview': ('21.35.56', [(6,10,1627,1346,35)]),
    'updates': ('21.36.08', [(7,14,1629,1350,35)]),
    'menu-bar': ('21.34.49', [(28,-4,115,44,22), (22,53,502,407,23)]),
}
for name, (stamp, shapes) in windows.items():
    source = Image.open(args.source_directory / f'Screenshot 2026-12-02 at {stamp}.png').convert('RGBA')
    mask = Image.new('L', (source.width*3, source.height*3))
    draw = ImageDraw.Draw(mask)
    for left, top, right, bottom, radius in shapes:
        # Exclude the two-pixel outer shadow fringe where the desktop shows through.
        draw.rounded_rectangle(((left+2)*3,(top+2)*3,(right-2)*3,(bottom-2)*3), radius=(radius-1)*3, fill=255)
    mask = mask.resize(source.size, Image.Resampling.LANCZOS)
    mask = mask.point(lambda alpha: 0 if alpha < 8 else alpha)
    source.putalpha(ImageChops.multiply(source.getchannel('A'), mask))
    # Transparent breathing room prevents borders from touching the README card edge.
    box = source.getbbox()
    isolated = source.crop(box)
    padded = Image.new('RGBA', (isolated.width+24, isolated.height+24))
    padded.alpha_composite(isolated,(12,12))
    padded.save(output / f'{name}-cropped.png', optimize=True, icc_profile=source.info.get('icc_profile'))
    print(name, padded.size)
