"""Membuat semua ikon aplikasi dari simbol di assets/images/lalang_logo.png.

Jalankan dari akar proyek (butuh Pillow): python assets/icon/buat_ikon.py
"""
import glob
import re

from PIL import Image, ImageDraw

RES = 'android/app/src/main/res'
IOS = 'ios/Runner/Assets.xcassets/AppIcon.appiconset'

# Tulisan "Lalang" mulai di bawah baris 1080: hanya simbol di atasnya yang dipakai.
symbol = Image.open('assets/images/lalang_logo.png').convert('RGBA').crop((0, 0, 1649, 1080))
symbol = symbol.crop(symbol.getchannel('A').point(lambda a: 255 if a > 20 else 0).getbbox())


def icon(size, height, background=(255, 255, 255, 255), radius=0):
    """Simbol setinggi [height] bagian dari kanvas, di tengah."""
    n = 1024
    canvas = Image.new('RGBA', (n, n), (0, 0, 0, 0))
    if background:
        ImageDraw.Draw(canvas).rounded_rectangle((0, 0, n - 1, n - 1), radius * n, background)
    h = round(n * height)
    s = symbol.resize((round(h * symbol.width / symbol.height), h), Image.LANCZOS)
    canvas.alpha_composite(s, ((n - s.width) // 2, (n - h) // 2))
    return canvas.resize((size, size), Image.LANCZOS)


icon(1024, 0.72).convert('RGB').save('assets/icon/lalang_icon.png')

for name, scale in {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}.items():
    icon(int(48 * scale), 0.72, radius=0.2).save(f'{RES}/mipmap-{name}/ic_launcher.png')
    # Zona aman adaptive icon = lingkaran 66 dari 108 dp; sudut simbol harus di dalamnya.
    icon(int(108 * scale), 0.47, background=None).save(
        f'{RES}/mipmap-{name}/ic_launcher_foreground.png')

for path in glob.glob(f'{IOS}/*.png'):
    pt, scale = re.search(r'-([\d.]+)x[\d.]+@(\d)x', path).groups()
    # App Store menolak ikon dengan transparansi.
    icon(round(float(pt) * int(scale)), 0.72).convert('RGB').save(path)

icon(48, 0.86, radius=0.2).save('web/favicon.png')
for size in (192, 512):
    icon(size, 0.72).convert('RGB').save(f'web/icons/Icon-{size}.png')
    # Zona aman maskable = lingkaran 80%.
    icon(size, 0.6).convert('RGB').save(f'web/icons/Icon-maskable-{size}.png')
