import os, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = "/workspace/ramadanko/assets/art"
SS = 3


def lerp(c1, c2, t):
    return tuple(int(c1[i] + (c2[i] - c1[i]) * t) for i in range(3))


def pawn(name, base, light, dark, accent=(255, 255, 255)):
    W, H = 200 * SS, 260 * SS
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    cx = W / 2
    # shadow
    sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(sh).ellipse([cx - 62 * SS, H - 52 * SS, cx + 62 * SS, H - 6 * SS], fill=(0, 0, 0, 170))
    img = Image.alpha_composite(img, sh.filter(ImageFilter.GaussianBlur(9 * SS)))

    d = ImageDraw.Draw(img)
    # base disc (ellipse) with vertical shading
    base_top = H - 44 * SS
    for i in range(int(30 * SS)):
        t = i / (30 * SS)
        y0 = base_top + i
        w = (60 - 6 * t) * SS
        d.line([cx - w, y0, cx + w, y0], fill=lerp(light, dark, t) + (255,), width=1)
    d.ellipse([cx - 60 * SS, base_top - 16 * SS, cx + 60 * SS, base_top + 20 * SS], fill=lerp(base, light, 0.45) + (255,))
    d.ellipse([cx - 46 * SS, base_top - 10 * SS, cx + 46 * SS, base_top + 12 * SS], fill=lerp(base, dark, 0.25) + (255,))

    # stem (tapered)
    top_y = 118 * SS
    steps = int(base_top - top_y)
    for i in range(steps):
        t = i / max(1, steps - 1)
        w = (22 + 26 * t) * SS
        y = top_y + i
        col = lerp(light, base, 0.15 + 0.5 * t)
        d.line([cx - w, y, cx + w, y], fill=col + (255,), width=1)
    # stem side shading
    shade = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ds = ImageDraw.Draw(shade)
    ds.polygon([(cx + 8 * SS, top_y), (cx + 48 * SS, base_top), (cx + 30 * SS, base_top), (cx + 2 * SS, top_y)],
               fill=(0, 0, 0, 70))
    img = Image.alpha_composite(img, shade.filter(ImageFilter.GaussianBlur(4 * SS)))
    d = ImageDraw.Draw(img)

    # neck ring
    d.ellipse([cx - 26 * SS, top_y - 8 * SS, cx + 26 * SS, top_y + 10 * SS], fill=lerp(base, dark, 0.35) + (255,))

    # head sphere
    hr = 46 * SS
    hy = top_y - hr * 0.75
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    nx = (x - cx) / hr
    ny = (y - hy) / hr
    dist = np.sqrt(nx ** 2 + ny ** 2)
    lam = np.clip(-0.5 * nx - 0.7 * ny + 0.45, 0, 1)
    col = np.zeros((H, W, 3), dtype=np.float32)
    for i in range(3):
        col[:, :, i] = dark[i] + (light[i] - dark[i]) * (lam ** 1.1)
    alpha = np.where(dist <= 1, 255, 0)
    head = np.dstack([col, alpha]).astype(np.uint8)
    img = Image.alpha_composite(img, Image.fromarray(head, "RGBA"))
    d = ImageDraw.Draw(img)
    # gloss
    gl = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(gl).ellipse([cx - hr * 0.6, hy - hr * 0.75, cx - hr * 0.05, hy - hr * 0.2],
                               fill=accent + (120,))
    img = Image.alpha_composite(img, gl.filter(ImageFilter.GaussianBlur(6 * SS)))
    # rim light on the right edge
    rim = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(rim).arc([cx - hr, hy - hr, cx + hr, hy + hr], start=-70, end=40,
                            fill=accent + (90,), width=int(3 * SS))
    img = Image.alpha_composite(img, rim.filter(ImageFilter.GaussianBlur(2 * SS)))
    img.resize((200, 260), Image.LANCZOS).save(os.path.join(OUT, name))
    print("wrote", name)


def felt(name="felt_green.png", size=1024, base=(22, 78, 56), dark=(12, 46, 34), light=(38, 104, 76)):
    w = h = size
    rng = np.random.default_rng(11)
    n1 = rng.random((h // 2, w // 2)).astype(np.float32)
    n1 = np.asarray(Image.fromarray((n1 * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)).astype(np.float32) / 255
    n2 = rng.random((h // 8, w // 8)).astype(np.float32)
    n2 = np.asarray(Image.fromarray((n2 * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)).astype(np.float32) / 255
    t = np.clip(n1 * 0.55 + n2 * 0.45, 0, 1)
    col = np.zeros((h, w, 3), dtype=np.float32)
    for i in range(3):
        col[:, :, i] = dark[i] + (light[i] - dark[i]) * t
    # fine fibre
    fib = rng.normal(0, 6, (h, w, 1)).astype(np.float32)
    col = np.clip(col + fib, 0, 255)
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    vig = 1 - 0.35 * (((x - w / 2) / (w * 0.7)) ** 2 + ((y - h / 2) / (h * 0.7)) ** 2)
    col = np.clip(col * np.clip(vig, 0.35, 1)[..., None], 0, 255)
    Image.fromarray(col.astype(np.uint8)).convert("RGBA").save(os.path.join(OUT, name))
    print("wrote", name)


def domino_tile(name="domino_tile.png", w=200, h=100):
    W, H = w * SS, h * SS
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle([10 * SS, 14 * SS, W - 6 * SS, H - 2 * SS], radius=14 * SS, fill=(0, 0, 0, 170))
    img = Image.alpha_composite(img, sh.filter(ImageFilter.GaussianBlur(7 * SS)))
    body = np.zeros((H, W, 3), dtype=np.float32)
    for yy in range(H):
        f = yy / (H - 1)
        for i in range(3):
            body[yy, :, i] = 250 - (250 - 214) * f
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).rounded_rectangle([6 * SS, 6 * SS, W - 6 * SS, H - 6 * SS], radius=12 * SS, fill=255)
    img = Image.composite(Image.fromarray(body.astype(np.uint8)).convert("RGBA"), img, mask)
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([6 * SS, 6 * SS, W - 6 * SS, H - 6 * SS], radius=12 * SS,
                        outline=(255, 255, 255, 160), width=int(2 * SS))
    d.line([W / 2, 16 * SS, W / 2, H - 16 * SS], fill=(120, 110, 92, 190), width=int(2 * SS))
    img.resize((w, h), Image.LANCZOS).save(os.path.join(OUT, name))
    print("wrote", name)


pawn("pawn_red.png", (198, 46, 40), (255, 132, 108), (104, 12, 10))
pawn("pawn_green.png", (34, 140, 78), (130, 226, 160), (12, 62, 34))
pawn("pawn_yellow.png", (226, 176, 40), (255, 236, 150), (118, 82, 10))
pawn("pawn_blue.png", (40, 96, 196), (140, 190, 255), (14, 40, 100))
felt()
domino_tile()
