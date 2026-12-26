import os, math
from PIL import Image, ImageDraw, ImageFilter

OUT = "/workspace/ramadanko/assets/art"
SS = 3


def make_icon_backgammon(size=256):
    W = size * SS
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    m = W * 0.07
    d.rounded_rectangle([m, m, W - m, W - m], radius=W * 0.07, fill=(126, 82, 46, 255),
                        outline=(198, 158, 88, 255), width=int(4 * SS))
    d.rounded_rectangle([m * 1.5, m * 1.5, W - m * 1.5, W - m * 1.5], radius=W * 0.04,
                        outline=(70, 44, 22, 200), width=int(2 * SS))
    inner_m = m * 1.5
    span = W - 2 * inner_m
    step = span / 6
    mid = W / 2
    light = (236, 226, 206, 255)
    dark = (74, 44, 26, 255)
    for k in range(6):
        x0 = inner_m + k * step
        x1 = x0 + step
        c = light if k % 2 == 0 else dark
        d.polygon([(x0, inner_m), (x1, inner_m), ((x0 + x1) / 2, mid - W * 0.03)], fill=c)
        c2 = dark if k % 2 == 0 else light
        d.polygon([(x0, W - inner_m), (x1, W - inner_m), ((x0 + x1) / 2, mid + W * 0.03)], fill=c2)
    # center bar
    d.rectangle([inner_m, mid - W * 0.028, W - inner_m, mid + W * 0.028], fill=(96, 58, 32, 255),
                outline=(198, 158, 88, 255), width=int(2 * SS))
    # checkers
    def checker(cx, cy, col):
        r = W * 0.048
        sh = Image.new("RGBA", (W, W), (0, 0, 0, 0))
        ImageDraw.Draw(sh).ellipse([cx - r, cy - r + 4 * SS, cx + r, cy + r + 4 * SS], fill=(0, 0, 0, 140))
        img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(3 * SS)))
        d2 = ImageDraw.Draw(img)
        d2.ellipse([cx - r, cy - r, cx + r, cy + r], fill=col + (255,), outline=(30, 20, 12, 255), width=int(2 * SS))
        d2.ellipse([cx - r * 0.6, cy - r * 0.65, cx + r * 0.1, cy - r * 0.1], fill=(255, 255, 255, 70))
    for i in range(3):
        checker(inner_m + step * (0.5 + 0.0), W * 0.78 - i * W * 0.075, (242, 240, 232))
    for i in range(2):
        checker(inner_m + step * 4.5, W * 0.22 + i * W * 0.075, (198, 52, 52))
    img.resize((size, size), Image.LANCZOS).save(os.path.join(OUT, "icon_backgammon.png"))
    print("backgammon ok")


def make_icon_chess(size=256):
    W = size * SS
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    m = W * 0.07
    d.rounded_rectangle([m, m, W - m, W - m], radius=W * 0.07, fill=(248, 244, 234, 255),
                        outline=(198, 158, 88, 255), width=int(4 * SS))
    n = 4
    step = (W - 2 * m) / n
    for i in range(n):
        for j in range(n):
            if (i + j) % 2 == 0:
                d.rectangle([m + i * step, m + j * step, m + (i + 1) * step, m + (j + 1) * step],
                            fill=(52, 36, 68, 255))
    # knight silhouette drawn as a clean horse-head shape
    body = [
        (0.36, 0.78), (0.35, 0.68), (0.40, 0.60), (0.36, 0.54), (0.40, 0.44),
        (0.48, 0.36), (0.52, 0.26), (0.56, 0.33), (0.62, 0.34), (0.63, 0.42),
        (0.68, 0.50), (0.68, 0.60), (0.64, 0.70), (0.64, 0.78),
    ]
    pts = [(x * W, y * W) for (x, y) in body]
    sh = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    ImageDraw.Draw(sh).polygon([(p[0] + 4 * SS, p[1] + 6 * SS) for p in pts], fill=(0, 0, 0, 130))
    img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(4 * SS)))
    d = ImageDraw.Draw(img)
    d.polygon(pts, fill=(250, 246, 236, 255), outline=(70, 52, 90, 255))
    d.line(pts + [pts[0]], fill=(70, 52, 90, 255), width=int(3 * SS))
    d.ellipse([W * 0.545, W * 0.375, W * 0.585, W * 0.415], fill=(52, 36, 68, 255))
    d.rounded_rectangle([W * 0.32, W * 0.775, W * 0.70, W * 0.825], radius=W * 0.02,
                        fill=(226, 210, 178, 255), outline=(70, 52, 90, 255), width=int(2 * SS))
    img.resize((size, size), Image.LANCZOS).save(os.path.join(OUT, "icon_chess.png"))
    print("chess ok")


make_icon_backgammon()
make_icon_chess()
