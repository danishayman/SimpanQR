"""Draws the Play Store icon and banner. Usage: python tool/store.py <Flutter folder>. Needs Pillow."""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
from icon import BLUE, ROOT, WHITE, raster

fonts = Path(sys.argv[1]) / 'bin/cache/artifacts/material_fonts'
out = ROOT / 'store/play'
out.mkdir(parents=True, exist_ok=True)
raster(512).save(out / 'icon-512.png', optimize=True)
im = Image.new('RGB', (1024, 500), BLUE)
im.paste(raster(1600).resize((400, 400), Image.LANCZOS), (70, 50))
d = ImageDraw.Draw(im)
font = lambda name, size: ImageFont.truetype(str(fonts / f'roboto-{name}.ttf'), size)
d.text((500, 172), 'SimpanQR', font=font('black', 92), fill=WHITE)
d.text((504, 288), 'Your QR codes, kept offline', font=font('medium', 34), fill=WHITE)
im.save(out / 'feature-1024x500.png', optimize=True)
