#!/usr/bin/env python3
"""Generate Sorot logo, icons, record button, and gradient wallpapers.

Semua aset visual hasil script ini dibuat sendiri untuk Sorot.
Jalankan sebelum vite build / electron-builder, lokal maupun CI.
Butuh Pillow: pip install pillow
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent

def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))

def make_logo(size=2048):
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    bg = Image.new("RGBA", (size, size))
    bd = ImageDraw.Draw(bg)
    for y in range(size):
        t = y / size
        bd.line([(0, y), (size, y)], fill=lerp((10, 14, 36), (40, 30, 94), t) + (255,))
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        [64, 64, size - 64, size - 64], radius=430, fill=255
    )
    img.paste(bg, (0, 0), mask)
    d = ImageDraw.Draw(img)
    cx, cy, r = 1180, 1220, 500
    d.arc([cx-r-70, cy-r-70, cx+r+70, cy+r+70], start=150, end=255,
          fill=(255, 176, 32, 255), width=64)
    d.ellipse([cx-r, cy-r, cx+r, cy+r], outline=(255, 255, 255, 255), width=96)
    d.ellipse([cx-215, cy-215, cx+215, cy+215], fill=(255, 59, 48, 255))
    pts = [(360, 300), (360, 830), (515, 695), (630, 985),
           (770, 925), (660, 650), (890, 650)]
    d.polygon(pts, fill=(255, 255, 255, 255), outline=(10, 14, 36, 255), width=30)
    return img

def save_icons(logo):
    out = ROOT / "public" / "app-icons"
    out.mkdir(parents=True, exist_ok=True)
    for s in (16, 32, 64, 128, 256, 512, 1024):
        logo.resize((s, s), Image.LANCZOS).save(out / f"sorot-{s}.png")
    ico_dir = ROOT / "icons" / "icons" / "win"
    ico_dir.mkdir(parents=True, exist_ok=True)
    logo.resize((256, 256), Image.LANCZOS).save(
        ico_dir / "icon.ico",
        sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)],
    )
    # Tombol rekam tray: lingkaran merah, ring putih, latar transparan.
    rec = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
    d = ImageDraw.Draw(rec)
    d.ellipse([36, 36, 476, 476], outline=(255, 255, 255, 255), width=42)
    d.ellipse([126, 126, 386, 386], fill=(255, 59, 48, 255))
    rec.resize((128, 128), Image.LANCZOS).save(ROOT / "public" / "rec-button.png")

WALLPAPERS = [
    ("tahoe-light.jpg", (186, 219, 255), (245, 248, 255), (255, 205, 150)),
    ("tahoe-dark.jpg", (8, 12, 34), (32, 28, 74), (90, 60, 140)),
    ("midnight-8.jpg", (4, 6, 24), (18, 24, 64), (52, 80, 160)),
    ("ipad-17-dark.jpg", (10, 18, 52), (24, 42, 96), (70, 110, 190)),
    ("ipad-17-light.jpg", (170, 205, 250), (225, 240, 255), (255, 220, 180)),
    ("sequoia-blue.jpg", (38, 92, 180), (110, 180, 240), (190, 230, 255)),
    ("sequoia-blue-orange.jpg", (30, 80, 170), (120, 170, 230), (255, 150, 70)),
    ("ventura.jpg", (150, 175, 205), (215, 228, 240), (245, 225, 205)),
    ("sonoma-clouds.jpg", (140, 190, 240), (220, 238, 252), (255, 240, 225)),
    ("sonoma-light.jpg", (120, 200, 250), (205, 238, 255), (255, 235, 190)),
    ("sonoma-dark.jpg", (14, 26, 58), (36, 58, 110), (110, 90, 160)),
    ("glassmorphism-3.jpg", (70, 130, 230), (140, 200, 255), (200, 240, 255)),
    ("glassmorphism-4.jpg", (96, 70, 190), (160, 120, 240), (235, 190, 255)),
    ("energy-19.jpg", (70, 40, 130), (190, 80, 120), (255, 170, 80)),
    ("wallpaper3.jpg", (20, 120, 140), (80, 200, 190), (210, 250, 220)),
    ("wallpaper4.jpg", (180, 90, 160), (240, 150, 190), (255, 225, 200)),
    ("cityscape.jpg", (12, 20, 48), (44, 66, 120), (255, 190, 110)),
    ("levels.jpg", (24, 60, 120), (70, 140, 190), (170, 230, 210)),
    ("wallpaper10.jpg", (90, 60, 180), (80, 150, 230), (120, 240, 210)),
    ("ventura-dark.jpg", (30, 36, 80), (90, 80, 140), (230, 140, 110)),
    ("sonoma-evening.jpg", (80, 70, 150), (200, 130, 140), (255, 205, 150)),
    ("sonoma-horizon.jpg", (60, 110, 190), (170, 210, 240), (255, 220, 170)),
    ("iridescent-9.jpg", (170, 190, 250), (240, 205, 240), (200, 245, 230)),
    ("energy-17.jpg", (120, 60, 150), (240, 120, 110), (255, 210, 120)),
]

def make_wallpaper(name, c1, c2, c3):
    w, h = 1920, 1080
    small_w, small_h = 480, 270
    img = Image.new("RGB", (small_w, small_h))
    px = img.load()
    for y in range(small_h):
        for x in range(small_w):
            t = (x / small_w) * 0.55 + (y / small_h) * 0.45
            px[x, y] = lerp(c1, c2, t) if t < 0.65 else lerp(c2, c3, (t - 0.65) / 0.35)
    img = img.resize((w, h), Image.BICUBIC)
    glow = Image.new("RGB", (w, h), (0, 0, 0))
    gd = ImageDraw.Draw(glow)
    seed = sum(name.encode())
    gx, gy = 300 + (seed * 37) % 1300, 180 + (seed * 53) % 650
    gd.ellipse([gx - 520, gy - 520, gx + 520, gy + 520], fill=c3)
    glow = glow.filter(ImageFilter.GaussianBlur(260))
    img = Image.blend(img, Image.blend(img, glow, 0.55), 0.35)
    out = ROOT / "public" / "wallpapers"
    out.mkdir(parents=True, exist_ok=True)
    img.save(out / name, quality=88)

def main():
    logo = make_logo()
    save_icons(logo)
    for name, c1, c2, c3 in WALLPAPERS:
        make_wallpaper(name, c1, c2, c3)
    print(f"aset Sorot jadi: ikon, rec-button, {len(WALLPAPERS)} wallpaper")

if __name__ == "__main__":
    main()
