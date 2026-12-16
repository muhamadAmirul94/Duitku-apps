"""Generates MyBudgetly icons and store graphics from the owner's logo.

Usage:  python3 tool/generate_icons.py      (requires Pillow and numpy)

Source: assets/branding/logo_source.png, the final MB logo as supplied by Owns Creative Studio
(a green rounded tile on a white background). Nothing is redrawn: every output is a crop,
scale or mask of that file.

Outputs:
  assets/branding/logo.png                                     in-app logo (transparent corners)
  android/app/src/main/res/mipmap-*/ic_launcher.png            legacy icons (API < 26)
  android/app/src/main/res/mipmap-*/ic_launcher_foreground.png adaptive foreground (full bleed)
  android/app/src/main/res/mipmap-*/ic_launcher_monochrome.png themed icon (Android 13+)
  android/app/src/main/res/drawable-*/launch_logo.png          pre-Android 12 launch screen
  assets/branding/play_store_icon_512.png                      Play Store listing icon
  assets/branding/play_feature_graphic_1024x500.png            Play Store feature graphic
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
RES = ROOT / "android/app/src/main/res"
BRANDING = ROOT / "assets/branding"
SOURCE = BRANDING / "logo_source.png"
FONT_BOLD = ROOT / "assets/fonts/PlusJakartaSans-ExtraBold.ttf"
FONT_MEDIUM = ROOT / "assets/fonts/PlusJakartaSans-SemiBold.ttf"

NAVY_950 = (6, 14, 27)
NAVY_900 = (10, 22, 40)
NAVY_700 = (22, 43, 74)
WHITE = (255, 255, 255)
LIME = (190, 242, 100)

DENSITIES = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}
SAFE_RADIUS_DP = 33  # adaptive icons: content must stay inside a 66dp circle of the 108dp canvas
LAUNCH_LOGO_DP = 120


def load():
    src = Image.open(SOURCE).convert("RGB")
    return src, np.asarray(src).astype(np.int32)


def tile_alpha(src):
    """Alpha mask of the green tile: everything not connected to the white background."""
    w, h = src.size
    probe = src.copy()
    for corner in ((0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)):
        ImageDraw.floodfill(probe, corner, (255, 0, 255), thresh=60)
    bg = np.all(np.asarray(probe) == (255, 0, 255), axis=2)
    alpha = Image.fromarray(np.where(bg, 0, 255).astype(np.uint8))
    # Shave the light anti-aliased rim, then soften the edge again.
    return alpha.filter(ImageFilter.MinFilter(5)).filter(ImageFilter.GaussianBlur(1.2))


def tile_box(alpha):
    return Image.fromarray(np.asarray(alpha)).getbbox()


def logo_rgba(src, alpha):
    out = src.convert("RGBA")
    out.putalpha(alpha)
    return out.crop(tile_box(alpha))


def inner_square(alpha):
    """Largest centred square of the tile that is fully opaque (inside the rounded corners)."""
    a = np.asarray(alpha)
    x0, y0, x1, y1 = tile_box(alpha)
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    half = min(x1 - x0, y1 - y0) / 2
    while half > 10:
        l, t, r, b = int(cx - half), int(cy - half), int(cx + half), int(cy + half)
        if a[t:b, l:r].min() == 255:
            return l, t, r, b
        half -= 2
    raise SystemExit("could not find the tile interior")


def content_masks(px):
    r, g, b = px[:, :, 0], px[:, :, 1], px[:, :, 2]
    navy = (r < 60) & (g < 80) & (b < 120) & (b > r)
    coin = (r > 200) & (b < 90) & (g > 110) & (g < 235) & (r - g > 15)
    lime = (r > 140) & (g > 200) & (b < 140)
    white = (r > 225) & (g > 225) & (b > 225)
    return navy, coin, lime, white


def content_circle(px, square):
    """Centre and radius of the smallest circle (about the content's bbox centre) holding the
    letters, coin, swoosh and wordmark."""
    navy, coin, lime, white = content_masks(px)
    l, t, r, b = square
    m = np.zeros(navy.shape, bool)
    m[t:b, l:r] = (navy | coin | lime | white)[t:b, l:r]
    ys, xs = np.nonzero(m)
    cx, cy = (xs.min() + xs.max()) / 2, (ys.min() + ys.max()) / 2
    radius = np.sqrt((xs - cx) ** 2 + (ys - cy) ** 2).max()
    return cx, cy, radius


def extend_tile(src, alpha, circle, span):
    """The area around the content centre, `span` source pixels square, with the tile's own edge
    colours continued outwards (normalised convolution, finest scale first) past its corners."""
    cx, cy, _ = circle
    n = int(np.ceil(span))
    ox, oy = int(round(cx - span / 2)), int(round(cy - span / 2))
    px = np.zeros((n, n, 3), np.float64)
    known = np.zeros((n, n), np.float64)
    inside = np.asarray(alpha.filter(ImageFilter.MinFilter(9))) == 255
    navy, coin, lime, white = content_masks(np.asarray(src).astype(np.int32))
    keep = inside & ~(navy | coin | lime | white)
    sy, sx = slice(max(0, -oy), min(n, src.height - oy)), slice(max(0, -ox), min(n, src.width - ox))
    ty, tx = slice(sy.start + oy, sy.stop + oy), slice(sx.start + ox, sx.stop + ox)
    px[sy, sx] = np.asarray(src)[ty, tx]
    known[sy, sx] = keep[ty, tx]

    def box(arr, r, axis):
        """Box filter of radius r along one axis (zero outside), via cumulative sums."""
        pad = [(0, 0)] * arr.ndim
        pad[axis] = (r + 1, r)
        c = np.cumsum(np.pad(arr, pad), axis=axis)
        n_ = arr.shape[axis]
        return np.take(c, range(2 * r + 1, 2 * r + 1 + n_), axis=axis) - np.take(c, range(0, n_), axis=axis)

    def blur(arr, sigma):
        """Approximate Gaussian: three box passes per axis."""
        r = max(1, int(sigma * 0.58))
        for axis in (0, 1):
            for _ in range(3):
                arr = box(arr, r, axis)
        return arr

    filled = px * known[..., None]
    done = known > 0
    for sigma in (6, 12, 24, 48, 96, 192, 384, 768):
        w = blur(known, sigma)
        est = blur(px * known[..., None], sigma) / np.maximum(w, 1e-9)[..., None]
        take = (~done) & (w > 0.02 * w.max())
        filled[take] = est[take]
        done |= take
    filled[~done] = (px * known[..., None]).sum((0, 1)) / known.sum()
    return Image.fromarray(np.clip(filled, 0, 255).astype(np.uint8)), (ox, oy)


def full_bleed(src, alpha, circle, size, safe_ratio):
    """Square image of `size` px: the logo's content centred inside a circle of
    `size * safe_ratio` radius, the tile's green continued to the edges."""
    radius = circle[2]
    span = size * radius / (size * safe_ratio)
    canvas, (ox, oy) = extend_tile(src, alpha, circle, span)
    canvas = canvas.convert("RGBA")
    tile = src.convert("RGBA")
    tile.putalpha(alpha.filter(ImageFilter.MinFilter(9)).filter(ImageFilter.GaussianBlur(3)))
    canvas.alpha_composite(tile, (-ox, -oy)) if ox <= 0 and oy <= 0 else canvas.paste(
        tile.crop((ox, oy, ox + canvas.width, oy + canvas.height)), (0, 0), tile.crop((ox, oy, ox + canvas.width, oy + canvas.height))
    )
    return canvas.convert("RGB").resize((size, size), Image.LANCZOS)


def monochrome(src, size):
    """Themed icon: the navy "MB" letters and the coin, as alpha only."""
    px = np.asarray(src).astype(np.int32)
    navy, coin, _, _ = content_masks(px)
    navy[800:] = False  # letters only; the wordmark's shadow is navy too
    coin[800:] = False
    mask = Image.fromarray(((navy | coin) * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3))
    navy_ys, navy_xs = np.nonzero(navy)
    # Letters only, so centre and scale on them (they fill the safe zone like a normal icon).
    cx, cy = (navy_xs.min() + navy_xs.max()) / 2, (navy_ys.min() + navy_ys.max()) / 2
    radius = np.sqrt((navy_xs - cx) ** 2 + (navy_ys - cy) ** 2).max()
    scale = size * (SAFE_RADIUS_DP / 108) * 0.92 / radius
    span = size / scale
    pad = int(span)
    padded = Image.new("L", (mask.width + 2 * pad, mask.height + 2 * pad), 0)
    padded.paste(mask, (pad, pad))
    box = (cx + pad - span / 2, cy + pad - span / 2, cx + pad + span / 2, cy + pad + span / 2)
    a = padded.resize((size, size), Image.LANCZOS, box=box)
    out = Image.new("RGBA", (size, size), WHITE + (0,))
    out.putalpha(a)
    return out


def gradient(w, h, start, end):
    t = (np.add.outer(np.arange(h), np.arange(w)) / (w + h - 2))[..., None]
    arr = np.array(start) + (np.array(end) - np.array(start)) * t
    return Image.fromarray(arr.astype(np.uint8))


def feature_graphic(logo):
    w, h = 1024, 500
    img = gradient(w, h, NAVY_700, NAVY_950).convert("RGBA")
    glow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse((40, 30, 480, 470), fill=(16, 185, 129, 70))
    img.alpha_composite(glow.filter(ImageFilter.GaussianBlur(70)))
    tile = 360
    shadow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    mark = logo.resize((tile, tile), Image.LANCZOS)
    shadow.paste((0, 0, 0, 120), (80, (h - tile) // 2 + 14), mark.getchannel("A"))
    img.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(18)))
    img.alpha_composite(mark, (80, (h - tile) // 2))
    draw = ImageDraw.Draw(img)
    x = 500
    title = ImageFont.truetype(str(FONT_BOLD), 64)
    body = ImageFont.truetype(str(FONT_MEDIUM), 30)
    draw.text((x, 128), "My", font=title, fill=WHITE)
    my_w = draw.textlength("My", font=title)
    draw.text((x + my_w, 128), "Budgetly", font=title, fill=LIME)
    lines = ["Budget, track and save.", "Works offline, stays private.", "No subscriptions. Pay once."]
    for i, line in enumerate(lines):
        draw.text((x, 232 + i * 46), line, font=body, fill=(203, 213, 225))
    return img.convert("RGB")


def main():
    src, px = load()
    alpha = tile_alpha(src)
    logo = logo_rgba(src, alpha)
    square = inner_square(alpha)
    circle = content_circle(px, square)

    BRANDING.mkdir(parents=True, exist_ok=True)
    logo.resize((512, 512), Image.LANCZOS).save(BRANDING / "logo.png", optimize=True)

    for name, scale in DENSITIES.items():
        folder = RES / f"mipmap-{name}"
        folder.mkdir(parents=True, exist_ok=True)
        icon = round(48 * scale)
        logo.resize((icon, icon), Image.LANCZOS).save(folder / "ic_launcher.png")
        canvas = round(108 * scale)
        full_bleed(src, alpha, circle, canvas, SAFE_RADIUS_DP / 108).save(
            folder / "ic_launcher_foreground.png"
        )
        monochrome(src, canvas).save(folder / "ic_launcher_monochrome.png")
        launch = RES / f"drawable-{name}"
        launch.mkdir(parents=True, exist_ok=True)
        size = round(LAUNCH_LOGO_DP * scale)
        logo.resize((size, size), Image.LANCZOS).save(launch / "launch_logo.png")

    # Play applies its own rounded mask; keep the content clear of the corners.
    full_bleed(src, alpha, circle, 512, 0.42).save(BRANDING / "play_store_icon_512.png")
    feature_graphic(logo).save(BRANDING / "play_feature_graphic_1024x500.png")
    print("Icons generated.")


if __name__ == "__main__":
    main()
