"""Generates MyBudgetly launcher icons from code (no external design files).

Usage:  python3 tool/generate_icons.py      (requires Pillow)

Outputs:
  android/app/src/main/res/mipmap-*/ic_launcher.png            legacy icons (API < 26)
  android/app/src/main/res/mipmap-*/ic_launcher_foreground.png adaptive foreground
  android/app/src/main/res/mipmap-*/ic_launcher_monochrome.png themed icon (Android 13+)
  assets/branding/play_store_icon_512.png                      Play Store listing icon
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
RES = ROOT / "android/app/src/main/res"
FONT = ROOT / "assets/fonts/PlusJakartaSans-ExtraBold.ttf"

NAVY_900 = (10, 22, 40)
NAVY_700 = (22, 43, 74)
EMERALD_400 = (52, 211, 153)
EMERALD_600 = (5, 150, 105)
WHITE = (255, 255, 255)
LETTER = "M"
LETTER_SIZE = 0.5  # of the tile; "M" is wide, so smaller than the old "D" (0.62)
DOT_INSET = 0.13  # coin dot distance from the top-right corner, clear of the "M"

DENSITIES = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}
SS = 4  # supersampling factor for smooth edges


def gradient(size, start, end):
    """Diagonal top-left -> bottom-right gradient."""
    img = Image.new("RGB", (size, size))
    px = img.load()
    for y in range(size):
        for x in range(size):
            t = (x + y) / (2 * (size - 1))
            px[x, y] = tuple(round(a + (b - a) * t) for a, b in zip(start, end))
    return img


def mark(tile, mono=False):
    """The brand mark: rounded emerald tile, navy "M" and a white coin dot."""
    s = tile * SS
    mask = Image.new("L", (s, s), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, s - 1, s - 1), radius=int(s * 0.28), fill=255)
    if mono:
        # Themed icons use only alpha: draw the tile and cut the letter out.
        out = Image.new("RGBA", (s, s), (0, 0, 0, 0))
        out.paste(Image.new("RGBA", (s, s), WHITE + (255,)), (0, 0), mask)
    else:
        out = Image.new("RGBA", (s, s), (0, 0, 0, 0))
        out.paste(gradient(s, EMERALD_400, EMERALD_600), (0, 0), mask)
    draw = ImageDraw.Draw(out)
    font = ImageFont.truetype(str(FONT), int(s * LETTER_SIZE))
    box = draw.textbbox((0, 0), LETTER, font=font)
    w, h = box[2] - box[0], box[3] - box[1]
    pos = ((s - w) / 2 - box[0], (s - h) / 2 - box[1])
    draw.text(pos, LETTER, font=font, fill=(0, 0, 0, 0) if mono else NAVY_900 + (255,))
    d = s * 0.14
    cx, cy = s - s * DOT_INSET - d, s * DOT_INSET
    draw.ellipse((cx, cy, cx + d, cy + d), fill=(0, 0, 0, 0) if mono else WHITE + (255,))
    return out.resize((tile, tile), Image.LANCZOS)


def adaptive_layer(px, mono=False):
    """108dp canvas with the mark inside the 66dp safe zone."""
    canvas = Image.new("RGBA", (px, px), (0, 0, 0, 0))
    tile = round(px * 50 / 108)
    canvas.alpha_composite(mark(tile, mono), ((px - tile) // 2, (px - tile) // 2))
    return canvas


def legacy(px):
    """Full-bleed square icon on a navy background with rounded corners."""
    s = px * SS
    bg = gradient(s, NAVY_700, NAVY_900).convert("RGBA")
    mask = Image.new("L", (s, s), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, s - 1, s - 1), radius=int(s * 0.22), fill=255)
    out = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    out.paste(bg, (0, 0), mask)
    out = out.resize((px, px), Image.LANCZOS)
    tile = round(px * 0.62)
    out.alpha_composite(mark(tile), ((px - tile) // 2, (px - tile) // 2))
    return out


def main():
    for name, scale in DENSITIES.items():
        folder = RES / f"mipmap-{name}"
        folder.mkdir(parents=True, exist_ok=True)
        legacy(round(48 * scale)).save(folder / "ic_launcher.png")
        adaptive_layer(round(108 * scale)).save(folder / "ic_launcher_foreground.png")
        adaptive_layer(round(108 * scale), mono=True).save(folder / "ic_launcher_monochrome.png")
    store = Image.new("RGBA", (512, 512), NAVY_900 + (255,))
    store.paste(gradient(512, NAVY_700, NAVY_900), (0, 0))
    tile = 300
    store.alpha_composite(mark(tile), ((512 - tile) // 2, (512 - tile) // 2))
    out = ROOT / "assets/branding"
    out.mkdir(parents=True, exist_ok=True)
    store.convert("RGB").save(out / "play_store_icon_512.png")
    print("Icons generated.")


if __name__ == "__main__":
    main()
