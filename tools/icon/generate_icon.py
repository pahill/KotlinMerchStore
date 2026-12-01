"""Generates the Kotlin Cinema launcher icon for the Android app.

Run: python3 tools/icon/generate_icon.py
Design: a big Kodee in love over a film strip, on a Kotlin gradient.
"""
import os

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
RES = os.path.join(ROOT, "androidApp/src/main/res")
KODEE = os.path.join(RES, "drawable-nodpi/kodee_in_love.png")

N = 1296  # 432dp-equivalent canvas at 3x supersampling (adaptive icon 108dp grid)
PURPLE, MAGENTA, ORANGE, INK = (127, 82, 255), (199, 17, 225), (255, 140, 40), (20, 8, 44)


def background():
    img = Image.new("RGBA", (N, N))
    px = img.load()
    stops = [(0, PURPLE), (0.6, MAGENTA), (1, ORANGE)]
    for y in range(N):
        for x in range(N):
            t = (x + y) / (2 * N - 2)
            for (p0, c0), (p1, c1) in zip(stops, stops[1:]):
                if p0 <= t <= p1:
                    f = (t - p0) / (p1 - p0)
                    px[x, y] = tuple(int(c0[i] + (c1[i] - c0[i]) * f) for i in range(3)) + (255,)
                    break
    d = ImageDraw.Draw(img)
    # Diagonal-free film strip band behind everything
    top, bot = N * 0.60, N * 0.80
    d.rectangle([0, top, N, bot], fill=INK + (200,))
    hole, gap = N * 0.035, N * 0.075
    x = N * 0.02
    while x < N:
        for yy in (top + N * 0.02, bot - N * 0.02 - hole):
            d.rounded_rectangle([x, yy, x + hole * 1.3, yy + hole], radius=hole * 0.25, fill=(255, 255, 255, 170))
        x += gap
    return img


def foreground(scale=1.0):
    img = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    # Big Kodee filling the 66dp safe zone, over the film strip
    k = Image.open(KODEE).convert("RGBA")
    kh = int(N * 0.50 * scale)
    k = k.resize((int(k.width * kh / k.height), kh), Image.LANCZOS)
    if k.width > N * 0.52 * scale:
        kw = int(N * 0.52 * scale)
        k = k.resize((kw, int(k.height * kw / k.width)), Image.LANCZOS)
    shadow = Image.new("RGBA", k.size, INK + (150,))
    shadow.putalpha(k.getchannel("A").filter(ImageFilter.GaussianBlur(14)).point(lambda a: int(a * 0.55)))
    halo = Image.new("RGBA", k.size, (255, 255, 255, 255))
    halo.putalpha(k.getchannel("A").filter(ImageFilter.MaxFilter(19)).filter(ImageFilter.GaussianBlur(12)))
    pos = ((N - k.width) // 2, (N - k.height) // 2)
    img.alpha_composite(shadow, (pos[0], pos[1] + int(N * 0.015)))
    img.alpha_composite(halo, pos)
    img.alpha_composite(k, pos)
    return img


def save(img, path, size):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.resize((size, size), Image.LANCZOS).save(path, optimize=True)
    print("wrote", os.path.relpath(path, ROOT))


if __name__ == "__main__":
    bg, fg = background(), foreground(scale=1.15)
    save(bg, os.path.join(RES, "drawable-nodpi/ic_launcher_background.png"), 432)
    save(fg, os.path.join(RES, "drawable-nodpi/ic_launcher_foreground.png"), 432)
    # Legacy icons (Android 7.1 and below) get a bigger Kodee, since no launcher masking applies
    full = Image.alpha_composite(bg, foreground(scale=1.25))
    # Legacy icons: crop the 72dp visible area of the 108dp canvas
    m = N // 6
    full = full.crop((m, m, N - m, N - m))
    mask = Image.new("L", full.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, *full.size], radius=full.size[0] * 0.18, fill=255)
    square = Image.new("RGBA", full.size, (0, 0, 0, 0))
    square.paste(full, (0, 0), mask)
    # Round icon: crop tighter so less gradient border shows around Kodee
    rm = int(full.size[0] * 0.08)
    tight = full.crop((rm, rm, full.size[0] - rm, full.size[1] - rm))
    roundmask = Image.new("L", tight.size, 0)
    ImageDraw.Draw(roundmask).ellipse([0, 0, *tight.size], fill=255)
    circle = Image.new("RGBA", tight.size, (0, 0, 0, 0))
    circle.paste(tight, (0, 0), roundmask)
    for dpi, px in (("mdpi", 48), ("hdpi", 72), ("xhdpi", 96), ("xxhdpi", 144), ("xxxhdpi", 192)):
        save(square, os.path.join(RES, f"mipmap-{dpi}/ic_launcher.png"), px)
        save(circle, os.path.join(RES, f"mipmap-{dpi}/ic_launcher_round.png"), px)
    save(full, os.path.join(ROOT, "tools/icon/preview.png"), 512)
