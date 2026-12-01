"""Generates the Kotlin Cinema film posters as PNGs for the Android app.

Run: python3 tools/posters/generate_posters.py
Output: androidApp/src/main/res/drawable-nodpi/poster_*.png
"""
import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "androidApp/src/main/res/drawable-nodpi")
KODEE = os.path.join(OUT, "kodee_jumping.png")
KODEE_LOVE = os.path.join(OUT, "kodee_in_love.png")

S = 2  # supersampling
W, H = 600 * S, 900 * S

# Kotlin brand palette
PURPLE = (127, 82, 255)
MAGENTA = (199, 17, 225)
CORAL = (228, 72, 87)
ORANGE = (255, 140, 40)
BLUE = (0, 149, 213)
INK = (14, 6, 34)


def font(size, condensed=True, bold=True):
    path = "/System/Library/Fonts/Avenir Next Condensed.ttc" if condensed else "/System/Library/Fonts/Avenir Next.ttc"
    index = 8 if bold else 2  # Heavy / Medium
    try:
        return ImageFont.truetype(path, size * S, index=index)
    except Exception:
        return ImageFont.load_default()


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def vgradient(stops):
    img = Image.new("RGB", (W, H))
    d = ImageDraw.Draw(img)
    for y in range(H):
        t = y / (H - 1)
        for i in range(len(stops) - 1):
            (p0, c0), (p1, c1) = stops[i], stops[i + 1]
            if p0 <= t <= p1:
                d.line([(0, y), (W, y)], fill=lerp(c0, c1, (t - p0) / (p1 - p0)))
                break
    return img


def glow(base, draw_fn, radius):
    layer = Image.new("RGBA", base.size, (0, 0, 0, 0))
    draw_fn(ImageDraw.Draw(layer))
    blurred = layer.filter(ImageFilter.GaussianBlur(radius * S))
    base.alpha_composite(blurred)
    base.alpha_composite(layer)


def kotlin_mark(cx, cy, size):
    """The Kotlin logo: a square with a triangular bite out of the right side."""
    x0, y0 = cx - size / 2, cy - size / 2
    return [(x0, y0), (x0 + size, y0), (x0 + size / 2, y0 + size / 2), (x0 + size, y0 + size), (x0, y0 + size)]


def centered_text(d, y, text, f, fill, spacing=0):
    if spacing:
        widths = [d.textlength(ch, font=f) for ch in text]
        total = sum(widths) + spacing * S * (len(text) - 1)
        x = (W - total) / 2
        for ch, w in zip(text, widths):
            d.text((x, y), ch, font=f, fill=fill)
            x += w + spacing * S
    else:
        w = d.textlength(text, font=f)
        d.text(((W - w) / 2, y), text, font=f, fill=fill)


def credits(d, color):
    centered_text(d, H - 62 * S, "KOTLIN CINEMA NOUVEAU PRESENTS  ·  A JETBRAINS PRODUCTION", font(13, bold=False), color)
    centered_text(d, H - 40 * S, "COMPILED IN K2  ·  NULL-SAFE FOR ALL AGES", font(11, bold=False), color)


def kodee(height, flip=False, tint=None, src=KODEE):
    k = Image.open(src).convert("RGBA")
    k = k.resize((int(k.width * height / k.height), height), Image.LANCZOS)
    if flip:
        k = k.transpose(Image.FLIP_LEFT_RIGHT)
    if tint:
        silhouette = Image.new("RGBA", k.size, tint + (255,))
        silhouette.putalpha(k.getchannel("A"))
        k = silhouette
    return k


def save(img, name):
    img = img.convert("RGB").resize((W // S, H // S), Image.LANCZOS)
    img.save(os.path.join(OUT, name), optimize=True)
    print("wrote", name)


# ---------------------------------------------------------------- KOTLINRUNNER
def kotlinrunner():
    random.seed(2019)
    img = vgradient([(0, (8, 2, 24)), (0.45, (60, 14, 110)), (0.62, CORAL), (0.7, (40, 10, 70)), (1, (5, 2, 14))]).convert("RGBA")

    # Giant setting sun in the shape of the Kotlin mark
    glow(img, lambda d: d.polygon(kotlin_mark(W / 2, H * 0.47, 330 * S), fill=ORANGE + (235,)), 40)
    stripes = ImageDraw.Draw(img)
    for i in range(9):
        y = H * 0.47 + i * 18 * S
        stripes.rectangle([0, y, W, y + (3 + i) * S], fill=(60, 14, 110, 255))

    # Skyline of towers
    city = Image.new("RGBA", img.size, (0, 0, 0, 0))
    cd = ImageDraw.Draw(city)
    x = -20 * S
    while x < W:
        bw = random.randint(40, 110) * S
        bh = random.randint(160, 480) * S
        top = H * 0.78 - bh
        cd.rectangle([x, top, x + bw, H], fill=(10, 4, 26, 255))
        for wy in range(int(top + 12 * S), int(H * 0.8), 14 * S):
            for wx in range(int(x + 6 * S), int(x + bw - 6 * S), 12 * S):
                if random.random() < 0.18:
                    cd.rectangle([wx, wy, wx + 4 * S, wy + 6 * S], fill=random.choice([PURPLE, MAGENTA, ORANGE, BLUE]) + (230,))
        x += bw + random.randint(0, 14) * S
    img.alpha_composite(city)

    # Neon holographic sign
    def sign(d):
        d.rounded_rectangle([60 * S, 300 * S, 120 * S, 520 * S], radius=8 * S, outline=MAGENTA + (255,), width=4 * S)
        for i, ch in enumerate("コトリン"):
            d.text((72 * S, 312 * S + i * 50 * S), ch, font=ImageFont.truetype("/System/Library/Fonts/ヒラギノ角ゴシック W6.ttc", 36 * S), fill=MAGENTA + (255,))
    glow(img, sign, 12)

    # Kodee as a silhouetted replicant on a rooftop
    k = kodee(150 * S, tint=(4, 2, 12))
    img.alpha_composite(k, (int(W * 0.62), int(H * 0.78 - 150 * S - 120 * S)))
    ImageDraw.Draw(img).rectangle([W * 0.58, H * 0.78 - 120 * S, W * 0.86, H], fill=(4, 2, 12, 255))

    # Rain
    rain = Image.new("RGBA", img.size, (0, 0, 0, 0))
    rd = ImageDraw.Draw(rain)
    for _ in range(900):
        rx, ry = random.randint(0, W), random.randint(0, H)
        rd.line([(rx, ry), (rx - 6 * S, ry + 28 * S)], fill=(200, 190, 255, random.randint(30, 90)), width=S)
    img.alpha_composite(rain)

    d = ImageDraw.Draw(img)
    centered_text(d, 40 * S, "ALL THOSE NPES WILL BE LOST IN TIME", font(20, bold=False), (230, 220, 255), spacing=4)
    glow(img, lambda g: centered_text(g, 660 * S, "KOTLINRUNNER", font(74), (255, 255, 255, 255), spacing=4), 14)
    d = ImageDraw.Draw(img)
    centered_text(d, 760 * S, "THE FINAL CUT  ·  2049.1.0", font(20, bold=False), ORANGE)
    credits(d, (180, 160, 220))
    save(img, "poster_kotlinrunner.png")


# ---------------------------------------------------------- RUN, KODEE, RUN
def run_kodee_run():
    ROSE = (233, 84, 150)
    LILAC = (190, 160, 255)
    img = Image.new("RGBA", (W, H), ROSE + (255,))
    d = ImageDraw.Draw(img)

    # Hypnotic spiral (the clock is ticking) in Kotlin purple
    cx, cy = W / 2, H * 0.42
    for i in range(400, 0, -1):
        r = i * 2.2 * S
        a0 = i * 7
        d.pieslice([cx - r, cy - r, cx + r, cy + r], a0, a0 + 180, fill=LILAC + (255,) if i % 2 else ROSE + (255,))
    for r in range(40, 900, 70):
        d.ellipse([cx - r * S, cy - r * S, cx + r * S, cy + r * S], outline=(255, 255, 255, 255), width=2 * S)

    # Clock hands
    for ang, length, width in ((-60, 230, 14), (30, 320, 8)):
        rad = math.radians(ang)
        d.line([(cx, cy), (cx + math.sin(rad) * length * S, cy - math.cos(rad) * length * S)], fill=INK + (255,), width=width * S)
    d.ellipse([cx - 16 * S, cy - 16 * S, cx + 16 * S, cy + 16 * S], fill=INK + (255,))

    # Three runs: Kodee three times, each with a motion trail
    for idx, (x, y, h, color) in enumerate(((60, 470, 170, MAGENTA), (230, 450, 220, BLUE), (390, 440, 200, ORANGE))):
        k = kodee(h * S, src=KODEE_LOVE)
        for t in range(4, 0, -1):
            ghost = kodee(h * S, tint=color, src=KODEE_LOVE)
            ghost.putalpha(ghost.getchannel("A").point(lambda a, t=t: int(a * (0.18 + 0.06 * (4 - t)))))
            img.alpha_composite(ghost, (x * S - t * 26 * S, y * S))
        halo = kodee(h * S, tint=(255, 255, 255), src=KODEE_LOVE).filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(6 * S))
        img.alpha_composite(halo, (x * S, y * S))
        img.alpha_composite(halo, (x * S, y * S))
        img.alpha_composite(k, (x * S, y * S))
        ImageDraw.Draw(img).text((x * S + 10 * S, (y - 40) * S), f"RUN {idx + 1}", font=font(28), fill=INK)

    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, W, 110 * S], fill=INK + (255,))
    centered_text(d, 22 * S, "20 MINUTES. 3 COROUTINES. 1 KODEE.", font(30), (255, 210, 0))
    d.rectangle([0, 680 * S, W, H], fill=INK + (255,))
    centered_text(d, 690 * S, "RUN, KODEE,", font(80), (255, 255, 255))
    centered_text(d, 770 * S, "RUN!", font(60), (233, 84, 150), spacing=10)
    credits(d, (200, 180, 230))
    save(img, "poster_run_kodee_run.png")


# ----------------------------------------------------- THREE KODEE PROBLEM
def three_kodee_problem():
    random.seed(3)
    img = vgradient([(0, (2, 2, 10)), (0.7, (16, 8, 40)), (1, (36, 12, 60))]).convert("RGBA")
    d = ImageDraw.Draw(img)
    for _ in range(700):
        sx, sy = random.randint(0, W), random.randint(0, H)
        b = random.randint(80, 255)
        rr = random.choice([1, 1, 1, 2]) * S
        d.ellipse([sx, sy, sx + rr, sy + rr], fill=(b, b, 255, 255))

    # Chaotic orbits
    cx, cy = W / 2, H * 0.38
    orbit = Image.new("RGBA", img.size, (0, 0, 0, 0))
    od = ImageDraw.Draw(orbit)
    for k, color in enumerate((PURPLE, MAGENTA, ORANGE)):
        pts = []
        for i in range(1400):
            t = i / 90
            pts.append((cx + math.sin(t * (1.3 + k * 0.37) + k) * 230 * S * math.cos(t * 0.21 + k),
                        cy + math.cos(t * (1.1 + k * 0.29)) * 170 * S * math.sin(t * 0.17 + k * 2)))
        od.line(pts, fill=color + (70,), width=2 * S)
    img.alpha_composite(orbit)

    # Three suns
    suns = ((cx - 150 * S, cy - 90 * S, 70, PURPLE), (cx + 160 * S, cy - 20 * S, 52, MAGENTA), (cx - 10 * S, cy + 130 * S, 40, ORANGE))
    for sx, sy, r, color in suns:
        glow(img, lambda g, sx=sx, sy=sy, r=r, color=color: g.ellipse([sx - r * S, sy - r * S, sx + r * S, sy + r * S], fill=color + (255,)), 30)
        ImageDraw.Draw(img).ellipse([sx - r * 0.5 * S, sy - r * 0.5 * S, sx + r * 0.5 * S, sy + r * 0.5 * S], fill=(255, 245, 230, 220))

    # Planet horizon with the Kotlin mark as a monolith and Kodee contemplating it
    d = ImageDraw.Draw(img)
    d.ellipse([-W * 0.6, H * 0.66, W * 1.6, H * 1.8], fill=(6, 3, 16, 255), outline=PURPLE + (255,), width=3 * S)
    glow(img, lambda g: g.polygon(kotlin_mark(W * 0.68, H * 0.6, 110 * S), outline=PURPLE + (255,), width=4 * S), 10)
    img.alpha_composite(kodee(110 * S, flip=True, tint=(6, 3, 16)), (int(W * 0.22), int(H * 0.66 - 100 * S)))

    d = ImageDraw.Draw(img)
    centered_text(d, 44 * S, "YOUR CODEBASE IS NOT ALONE", font(20, bold=False), (200, 190, 255), spacing=6)
    centered_text(d, 650 * S, "T H R E E", font(40), (255, 255, 255), spacing=8)
    glow(img, lambda g: centered_text(g, 690 * S, "KODEE PROBLEM", font(72), (255, 255, 255, 255)), 10)
    d = ImageDraw.Draw(img)
    centered_text(d, 775 * S, "COUNTDOWN: 03:00:00 UNTIL STABLE RELEASE", font(16, bold=False), BLUE)
    credits(d, (150, 140, 200))
    save(img, "poster_three_kodee_problem.png")


if __name__ == "__main__":
    kotlinrunner()
    run_kodee_run()
    three_kodee_problem()
