"""Membuat semua ikon aplikasi dari desain ikon "Laporan Keuangan".

Desain digambar ulang dengan Pillow pada resolusi 4x (2048 px) lalu
diperkecil ke berbagai ukuran: launcher Android (legacy + adaptive),
web/PWA, iOS, macOS, dan Windows.

Jalankan dari root proyek:
    python scripts/generate_app_icons.py
"""

from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent

# Palet warna (sama dengan lib/widgets/report_icon.dart).
PRIMARY = (0, 96, 175, 255)      # #0060AF
ACCENT = (46, 139, 207, 255)     # #2E8BCF
SOFT = (217, 236, 248, 255)      # #D9ECF8
PAPER = (255, 255, 255, 255)     # #FFFFFF
LINE = (201, 214, 226, 255)      # #C9D6E2
WHITE = (255, 255, 255, 255)

MASTER_SIZE = 512
SUPERSAMPLE = 4
S = SUPERSAMPLE
CANVAS = MASTER_SIZE * SUPERSAMPLE


def _px(*values: float) -> list[int]:
    return [int(round(v * SUPERSAMPLE)) for v in values]


def _round_line(draw: ImageDraw.ImageDraw, p1, p2, width: float, color) -> None:
    draw.line([tuple(_px(*p1)), tuple(_px(*p2))], fill=color, width=int(width * S))
    r = width * SUPERSAMPLE / 2
    for x, y in (p1, p2):
        cx, cy = _px(x, y)
        draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill=color)


def _round_polyline(draw: ImageDraw.ImageDraw, pts, width: float, color) -> None:
    draw.line(
        [tuple(_px(*p)) for p in pts],
        fill=color,
        width=int(width * S),
        joint="curve",
    )
    r = width * SUPERSAMPLE / 2
    for x, y in (pts[0], pts[-1]):
        cx, cy = _px(x, y)
        draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill=color)


def _load_font(size: int) -> ImageFont.FreeTypeFont:
    candidates = [
        r"C:\Windows\Fonts\arialbd.ttf",
        r"C:\Windows\Fonts\segoeuib.ttf",
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
        "/System/Library/Fonts/Supplemental/Arial Bold.ttf",
    ]
    for path in candidates:
        if Path(path).exists():
            return ImageFont.truetype(path, size)
    return ImageFont.load_default(size)


def draw_master(outer=PRIMARY, inner=SOFT) -> Image.Image:
    """Menggambar ikon pada kanvas transparan 2048x2048."""
    img = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)

    # Lingkaran badge.
    draw.ellipse(_px(16, 16, 496, 496), fill=outer)
    draw.ellipse(_px(46, 46, 466, 466), fill=inner)

    # Kertas dengan sudut membulat dan potongan lipatan pojok kanan atas.
    paper = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    paper_draw = ImageDraw.Draw(paper)
    paper_draw.rounded_rectangle(_px(156, 108, 356, 400), radius=22 * S, fill=PAPER)
    paper_draw.polygon(
        [tuple(_px(308, 108)), tuple(_px(356, 156)), tuple(_px(356, 108))],
        fill=(0, 0, 0, 0),
    )

    # Bayangan lembut di bawah kertas.
    alpha = paper.getchannel("A").point(lambda a: int(a * 0.12))
    shadow = Image.new("RGBA", (CANVAS, CANVAS), (PRIMARY[0], PRIMARY[1], PRIMARY[2], 255))
    shadow.putalpha(alpha)
    img.alpha_composite(shadow, (0, 10 * S))

    img.alpha_composite(paper)

    # Lipatan pojok (dog-ear).
    fold = [tuple(_px(308, 108)), tuple(_px(308, 156)), tuple(_px(356, 156))]
    draw.polygon(fold, fill=inner)
    draw.line(fold + [fold[0]], fill=LINE, width=5 * S, joint="curve")

    # Badge "Rp".
    draw.rounded_rectangle(_px(180, 134, 280, 190), radius=16 * S, fill=PRIMARY)
    font = _load_font(35 * S)
    text = "Rp"
    bbox = draw.textbbox((0, 0), text, font=font)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    tx = 230 * S - tw / 2 - bbox[0]
    ty = 162 * S - th / 2 - bbox[1]
    draw.text((tx, ty), text, font=font, fill=WHITE)

    # Empat garis rincian.
    for (x1, x2), y in (((180, 332), 224), ((180, 308), 252), ((180, 292), 280), ((180, 252), 308)):
        _round_line(draw, (x1, y), (x2, y), 12, LINE)

    # Aksen grafik naik.
    _round_polyline(draw, [(184, 368), (228, 350), (254, 358), (332, 324)], 11, ACCENT)
    _round_polyline(draw, [(308, 324), (332, 324), (332, 348)], 11, ACCENT)
    cx, cy = _px(184, 368)
    r = 8.5 * S
    draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill=PRIMARY)

    return img


def _resize(master: Image.Image, px: int) -> Image.Image:
    return master.resize((px, px), Image.Resampling.LANCZOS)


def _full_bleed(master: Image.Image, px: int, scale: float = 1.0) -> Image.Image:
    """Ikon persegi penuh: latar biru utama + logo di tengah."""
    canvas = Image.new("RGBA", (px, px), PRIMARY)
    logo_px = max(1, int(round(px * scale)))
    logo = _resize(master, logo_px)
    offset = ((px - logo_px) // 2, (px - logo_px) // 2)
    canvas.alpha_composite(logo, offset)
    return canvas


def _android_density(dpi: str) -> float:
    return {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}[dpi]


def main() -> None:
    master = draw_master()

    # --- Android: ikon launcher legacy (transparan di luar lingkaran) ---------
    res = ROOT / "android" / "app" / "src" / "main" / "res"
    for dpi in ("mdpi", "hdpi", "xhdpi", "xxhdpi", "xxxhdpi"):
        px = int(round(48 * _android_density(dpi)))
        size = (px, px)
        _resize(master, px).save(res / f"mipmap-{dpi}" / "ic_launcher.png", size=size)

    # --- Android: layer foreground adaptive icon (kanvas 108dp) ---------------
    # Logo selebar 78dp; konten berada di dalam safe zone 66dp.
    for dpi in ("mdpi", "hdpi", "xhdpi", "xxhdpi", "xxxhdpi"):
        density = _android_density(dpi)
        canvas_px = int(round(108 * density))
        logo_px = int(round(78 * density))
        layer = Image.new("RGBA", (canvas_px, canvas_px), (0, 0, 0, 0))
        logo = _resize(master, logo_px)
        off = (canvas_px - logo_px) // 2
        layer.alpha_composite(logo, (off, off))
        layer.save(
            res / f"mipmap-{dpi}" / "ic_launcher_foreground.png",
            size=(canvas_px, canvas_px),
        )

    # --- Web / PWA -----------------------------------------------------------
    web = ROOT / "web"
    _resize(master, 64).save(web / "favicon.png", size=(64, 64))
    _full_bleed(master, 192).save(web / "icons" / "Icon-192.png", size=(192, 192))
    _full_bleed(master, 512).save(web / "icons" / "Icon-512.png", size=(512, 512))
    _full_bleed(master, 192, 0.9).save(
        web / "icons" / "Icon-maskable-192.png", size=(192, 192)
    )
    _full_bleed(master, 512, 0.9).save(
        web / "icons" / "Icon-maskable-512.png", size=(512, 512)
    )

    # --- iOS -----------------------------------------------------------------
    ios = ROOT / "ios" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
    ios_sizes = {
        "Icon-App-20x20@1x.png": 20,
        "Icon-App-20x20@2x.png": 40,
        "Icon-App-20x20@3x.png": 60,
        "Icon-App-29x29@1x.png": 29,
        "Icon-App-29x29@2x.png": 58,
        "Icon-App-29x29@3x.png": 87,
        "Icon-App-40x40@1x.png": 40,
        "Icon-App-40x40@2x.png": 80,
        "Icon-App-40x40@3x.png": 120,
        "Icon-App-60x60@2x.png": 120,
        "Icon-App-60x60@3x.png": 180,
        "Icon-App-76x76@1x.png": 76,
        "Icon-App-76x76@2x.png": 152,
        "Icon-App-83.5x83.5@2x.png": 167,
        "Icon-App-1024x1024@1x.png": 1024,
    }
    for filename, px in ios_sizes.items():
        icon = _full_bleed(master, px).convert("RGB")
        icon.save(ios / filename, size=(px, px))

    # --- macOS ---------------------------------------------------------------
    macos = ROOT / "macos" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
    if macos.exists():
        for px in (16, 32, 64, 128, 256, 512, 1024):
            icon = _full_bleed(master, px).convert("RGB")
            icon.save(macos / f"app_icon_{px}.png", size=(px, px))

    # --- Windows (.ico) ------------------------------------------------------
    ico_path = ROOT / "windows" / "runner" / "resources" / "app_icon.ico"
    if ico_path.parent.exists():
        ico = _resize(master, 256)
        ico.save(
            ico_path,
            format="ICO",
            sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)],
        )

    print("Ikon aplikasi berhasil dibuat ulang.")


if __name__ == "__main__":
    sys.exit(main())
