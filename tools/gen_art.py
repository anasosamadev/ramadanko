import os, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageChops

OUT = "/workspace/ramadanko/assets/art"
os.makedirs(OUT, exist_ok=True)
SS = 3


def to_img(arr):
    a = np.clip(arr, 0, 255).astype(np.uint8)
    if a.shape[2] == 3:
        return Image.fromarray(a, "RGB").convert("RGBA")
    return Image.fromarray(a, "RGBA")


def noise(w, h, scale=8, seed=0):
    rng = np.random.default_rng(seed)
    sw, sh = max(2, w // scale), max(2, h // scale)
    small = rng.random((sh, sw)).astype(np.float32)
    im = Image.fromarray((small * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
    return np.asarray(im).astype(np.float32) / 255.0


def smoothstep(a, b, t):
    t = np.clip((t - a) / (b - a + 1e-9), 0, 1)
    return t * t * (3 - 2 * t)


def mix(c1, c2, t):
    c1 = np.array(c1, dtype=np.float32)
    c2 = np.array(c2, dtype=np.float32)
    if np.isscalar(t) or np.ndim(t) == 0:
        return c1 * (1 - t) + c2 * t
    return c1[None, None, :] * (1 - t[..., None]) + c2[None, None, :] * t[..., None]


def radial(w, h, cx, cy, rx, ry=None, power=2.0):
    ry = ry or rx
    y, x = np.mgrid[0:h, 0:w]
    d = np.sqrt(((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2)
    return np.clip(1 - d, 0, 1) ** power


def save(img, name):
    if img.mode != "RGBA":
        img = img.convert("RGBA")
    img.save(os.path.join(OUT, name))
    print("wrote", name, img.size)


def vignette(img, strength=0.6, power=1.5):
    w, h = img.size
    v = radial(w, h, w / 2, h / 2, w * 0.74, h * 0.74, power)
    v = 1 - (1 - v) * strength
    a = np.asarray(img).astype(np.float32)
    a[:, :, :3] *= v[..., None]
    return to_img(a)


def wood(w, h, seed=1, dark=(26, 16, 10), light=(104, 68, 42), vertical=True):
    tone = noise(w, h, 140, seed)
    warp = noise(w, h, 90, seed + 1)
    ring = noise(w, h, 34, seed + 2)
    pore = noise(w, h, 2, seed + 3)
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    axis = x if vertical else y
    across = y if vertical else x
    lines = np.sin((axis * 0.09 + warp * 7.0) * math.pi)
    fine = np.sin((axis * 0.42 + ring * 5.0) * math.pi)
    t = (lines * 0.5 + 0.5) * 0.34 + (fine * 0.5 + 0.5) * 0.12 + tone * 0.36 + pore * 0.18
    t = smoothstep(0.12, 0.88, t)
    col = mix(dark, light, t)
    col = col * (0.92 + tone[..., None] * 0.16)
    plank = 240.0
    gap = np.abs(((across % plank) - plank / 2) / (plank / 2))
    seam = smoothstep(0.975, 1.0, gap)[..., None]
    col = col * (1 - seam) + np.array([16, 10, 6], dtype=np.float32)[None, None, :] * seam
    return to_img(col)


def gold_bar(w, h):
    stops = [(0.0, (118, 82, 30)), (0.18, (196, 152, 68)), (0.42, (250, 226, 156)),
             (0.56, (214, 176, 92)), (0.78, (148, 104, 42)), (1.0, (92, 60, 22))]
    img = np.zeros((h, w, 3), dtype=np.float32)
    for y in range(h):
        t = y / max(1, h - 1)
        for i in range(len(stops) - 1):
            if stops[i][0] <= t <= stops[i + 1][0]:
                f = (t - stops[i][0]) / (stops[i + 1][0] - stops[i][0] + 1e-9)
                f = f * f * (3 - 2 * f)
                img[y, :, :] = mix(stops[i][1], stops[i + 1][1], f)
                break
    return to_img(img)


def make_table():
    w, h = 1920, 1080
    base = wood(w, h, seed=3, dark=(34, 21, 13), light=(132, 88, 54), vertical=False)
    a = np.asarray(base).astype(np.float32)
    pool = radial(w, h, w * 0.5, h * 0.3, w * 0.8, h * 0.9, 1.3)
    a[:, :, :3] *= (0.62 + pool[..., None] * 0.85)
    a[:, :, 0] *= 1.06
    a[:, :, 2] *= 0.88
    img = vignette(to_img(a), 0.65, 1.3)
    spec = np.clip(noise(w, h, 220, 55) - 0.72, 0, 1) * 2.0
    a = np.asarray(img).astype(np.float32)
    a[:, :, :3] += spec[..., None] * 18
    save(to_img(a), "bg_table.png")


def make_gold_frame():
    size, bw, radius = 96, 14, 18
    W = size * SS
    img = gold_bar(W, W)
    mask = Image.new("L", (W, W), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, W - 1, W - 1], radius=radius * SS, fill=255)
    img.putalpha(mask)
    hole = Image.new("L", (W, W), 0)
    ImageDraw.Draw(hole).rounded_rectangle([bw * SS, bw * SS, W - bw * SS, W - bw * SS],
                                           radius=max(2, (radius - bw // 2) * SS), fill=255)
    img.putalpha(ImageChops.subtract(img.split()[3], hole))
    sh = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle([bw * SS, bw * SS, W - bw * SS, W - bw * SS],
                                         radius=max(2, (radius - bw // 2) * SS), outline=(0, 0, 0, 160), width=2 * SS)
    img = Image.alpha_composite(img, sh.filter(ImageFilter.GaussianBlur(SS)))
    save(img.resize((size, size), Image.LANCZOS), "frame_gold.png")


def make_button(name="btn.png", w=420, h=130, top=(48, 33, 92), bot=(15, 9, 30)):
    W, H = w * SS, h * SS
    r = 26 * SS
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle([6 * SS, 10 * SS, W - 6 * SS, H - 4 * SS], radius=r, fill=(0, 0, 0, 175))
    img = Image.alpha_composite(img, sh.filter(ImageFilter.GaussianBlur(7 * SS)))
    body = np.zeros((H, W, 3), dtype=np.float32)
    for y in range(H):
        f = y / (H - 1)
        body[y, :, :] = mix(top, bot, f * f * (3 - 2 * f))
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, W - 1, H - 1], radius=r, fill=255)
    img = Image.composite(to_img(body), img, mask)
    g = gold_bar(W, H)
    ring = Image.new("L", (W, H), 0)
    ImageDraw.Draw(ring).rounded_rectangle([0, 0, W - 1, H - 1], radius=r, outline=255, width=5 * SS)
    img = Image.composite(g, img, ring.filter(ImageFilter.GaussianBlur(0.6)))
    spec = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(spec).rounded_rectangle([10 * SS, 6 * SS, W - 10 * SS, H // 2], radius=r, fill=(255, 255, 255, 24))
    img = Image.alpha_composite(img, spec.filter(ImageFilter.GaussianBlur(4 * SS)))
    save(img.resize((w, h), Image.LANCZOS), name)


def make_panel(size=1024):
    W = size * SS
    img = wood(W, W, seed=9, dark=(32, 19, 12), light=(112, 74, 44), vertical=False)
    a = np.asarray(img).astype(np.float32)
    pool = radial(W, W, W / 2, W / 2, W * 0.62, W * 0.62, 1.2)
    a[:, :, :3] *= (0.6 + pool[..., None] * 0.62)
    img = to_img(a)
    g = gold_bar(W, W)
    ring = Image.new("L", (W, W), 0)
    ImageDraw.Draw(ring).rounded_rectangle([26 * SS, 26 * SS, W - 26 * SS, W - 26 * SS],
                                           radius=18 * SS, outline=255, width=6 * SS)
    img = Image.composite(g, img, ring.filter(ImageFilter.GaussianBlur(1.2)))
    save(img.resize((size, size), Image.LANCZOS), "panel_wood.png")


def star_poly(cx, cy, r_out, r_in, points=8, rot=0.0):
    pts = []
    for i in range(points * 2):
        r = r_out if i % 2 == 0 else r_in
        a = rot + i * math.pi / points
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return pts


def make_token(name, base, light, dark):
    S = 256 * SS
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    cx = cy = S / 2
    R = 100 * SS
    sh = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(sh).ellipse([cx - R * 0.98, cy - R * 0.9 + 14 * SS, cx + R * 0.98, cy + R * 1.02 + 14 * SS],
                               fill=(0, 0, 0, 185))
    img = Image.alpha_composite(img, sh.filter(ImageFilter.GaussianBlur(9 * SS)))
    y, x = np.mgrid[0:S, 0:S].astype(np.float32)
    nx = (x - cx) / R
    ny = (y - cy) / R
    d = np.sqrt(nx ** 2 + ny ** 2)
    lam = np.clip(-0.55 * nx - 0.75 * ny + 0.42, 0, 1)
    col = mix(dark, light, np.clip(lam ** 1.25, 0, 1))
    body = to_img(np.dstack([col, np.where(d <= 1, 255, 0)]))
    img = Image.alpha_composite(img, body)
    d2 = ImageDraw.Draw(img)
    d2.ellipse([cx - R, cy - R, cx + R, cy + R], outline=tuple(int(c * 0.35) for c in base) + (255,), width=int(5 * SS))
    spec = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(spec).ellipse([cx - R * 0.62, cy - R * 0.8, cx + R * 0.05, cy - R * 0.3], fill=(255, 255, 255, 115))
    img = Image.alpha_composite(img, spec.filter(ImageFilter.GaussianBlur(7 * SS)))
    d3 = ImageDraw.Draw(img)
    d3.polygon(star_poly(cx, cy, R * 0.52, R * 0.24, 8, -math.pi / 8), fill=tuple(int(c * 0.5) for c in base) + (235,))
    d3.polygon(star_poly(cx - 2 * SS, cy - 3 * SS, R * 0.5, R * 0.22, 8, -math.pi / 8),
               outline=tuple(min(255, int(c * 1.6 + 50)) for c in base) + (120,))
    d3.ellipse([cx - R * 0.1, cy - R * 0.1, cx + R * 0.1, cy + R * 0.1], fill=(255, 238, 196, 200))
    save(img.resize((256, 256), Image.LANCZOS), name)


def make_dice_faces():
    layouts = {1: [(0, 0)], 2: [(-1, -1), (1, 1)], 3: [(-1, -1), (0, 0), (1, 1)],
               4: [(-1, -1), (1, -1), (-1, 1), (1, 1)],
               5: [(-1, -1), (1, -1), (0, 0), (-1, 1), (1, 1)],
               6: [(-1, -1), (1, -1), (-1, 0), (1, 0), (-1, 1), (1, 1)]}
    for face, lay in layouts.items():
        S = 220 * SS
        img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        m = 14 * SS
        r = 34 * SS
        sh = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        ImageDraw.Draw(sh).rounded_rectangle([m + 4 * SS, m + 10 * SS, S - m + 4 * SS, S - m + 10 * SS],
                                             radius=r, fill=(0, 0, 0, 195))
        img = Image.alpha_composite(img, sh.filter(ImageFilter.GaussianBlur(9 * SS)))
        body = np.zeros((S, S, 3), dtype=np.float32)
        for y in range(S):
            f = y / (S - 1)
            body[y, :, :] = mix((255, 251, 240), (208, 192, 164), f ** 0.9)
        mask = Image.new("L", (S, S), 0)
        ImageDraw.Draw(mask).rounded_rectangle([m, m, S - m, S - m], radius=r, fill=255)
        img = Image.composite(to_img(body), img, mask)
        bev = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        db = ImageDraw.Draw(bev)
        db.rounded_rectangle([m + 2 * SS, m + 2 * SS, S - m - 2 * SS, S - m - 2 * SS], radius=r,
                             outline=(255, 255, 255, 120), width=3 * SS)
        db.rounded_rectangle([m + 6 * SS, m + 6 * SS, S - m - 3 * SS, S - m - 3 * SS], radius=r,
                             outline=(120, 96, 64, 75), width=3 * SS)
        img = Image.alpha_composite(img, bev.filter(ImageFilter.GaussianBlur(1.5 * SS)))
        dd = ImageDraw.Draw(img)
        step = 44 * SS
        pr = 15 * SS
        for (gx, gy) in lay:
            px = S / 2 + gx * step
            py = S / 2 + gy * step
            dd.ellipse([px - pr, py - pr, px + pr, py + pr], fill=(26, 20, 24, 255))
            dd.ellipse([px - pr * 0.8, py - pr * 0.85, px + pr * 0.45, py + pr * 0.15], fill=(104, 96, 104, 110))
        save(img.resize((220, 220), Image.LANCZOS), "dice_%d.png" % face)


def make_ladder(w=190, h=900):
    W, H = w * SS, h * SS
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    railw = 24 * SS
    sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(sh)
    for x0 in (26 * SS, W - 26 * SS - railw):
        d.rounded_rectangle([x0 + 6 * SS, 8 * SS, x0 + railw + 6 * SS, H - 8 * SS], radius=10 * SS, fill=(0, 0, 0, 170))
    img = Image.alpha_composite(img, sh.filter(ImageFilter.GaussianBlur(7 * SS)))
    body = wood(W, H, seed=21, dark=(86, 50, 26), light=(202, 146, 88), vertical=True)
    mask = Image.new("L", (W, H), 0)
    dm = ImageDraw.Draw(mask)
    for x0 in (26 * SS, W - 26 * SS - railw):
        dm.rounded_rectangle([x0, 8 * SS, x0 + railw, H - 8 * SS], radius=10 * SS, fill=255)
    n = 7
    for i in range(n):
        y0 = 8 * SS + (H - 16 * SS) * (i + 0.5) / n - 13 * SS
        dm.rounded_rectangle([26 * SS, y0, W - 26 * SS, y0 + 26 * SS], radius=9 * SS, fill=255)
    img = Image.composite(body, img, mask)
    hl = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    dh = ImageDraw.Draw(hl)
    for i in range(n):
        y0 = 8 * SS + (H - 16 * SS) * (i + 0.5) / n - 13 * SS
        dh.rounded_rectangle([28 * SS, y0 + 2 * SS, W - 28 * SS, y0 + 8 * SS], radius=6 * SS, fill=(255, 236, 200, 85))
        dh.rounded_rectangle([28 * SS, y0 + 20 * SS, W - 28 * SS, y0 + 26 * SS], radius=6 * SS, fill=(40, 20, 8, 95))
    img = Image.alpha_composite(img, hl.filter(ImageFilter.GaussianBlur(1.2 * SS)))
    save(img.resize((w, h), Image.LANCZOS), "ladder.png")


def bezier(pts, t):
    p = list(pts)
    while len(p) > 1:
        p = [((1 - t) * p[i][0] + t * p[i + 1][0], (1 - t) * p[i][1] + t * p[i + 1][1]) for i in range(len(p) - 1)]
    return p[0]


def make_snake(name, w, h, ca, cb, ctrl):
    W, H = w * SS, h * SS
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    pts = [(p[0] * W, p[1] * H) for p in ctrl]
    N = 170
    samples = [bezier(pts, i / (N - 1)) for i in range(N)]
    left, right = [], []
    for i, (x, y) in enumerate(samples):
        t = i / (N - 1)
        rad = (44 - 20 * t) * SS
        x2, y2 = samples[min(i + 1, N - 1)]
        x1, y1 = samples[max(i - 1, 0)]
        dx, dy = x2 - x1, y2 - y1
        L = math.hypot(dx, dy) or 1
        nx, ny = -dy / L, dx / L
        left.append((x + nx * rad, y + ny * rad))
        right.append((x - nx * rad, y - ny * rad))
    poly = left + right[::-1]
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).polygon(poly, fill=255)
    sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(sh).polygon([(p[0] + 8 * SS, p[1] + 12 * SS) for p in poly], fill=(0, 0, 0, 150))
    img = Image.alpha_composite(img, sh.filter(ImageFilter.GaussianBlur(9 * SS)))
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    g = np.clip((y / H) * 0.5 + (x / W) * 0.5, 0, 1)
    img = Image.composite(to_img(mix(cb, ca, g)), img, mask)
    sc = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    dsc = ImageDraw.Draw(sc)
    for i in range(0, N, 4):
        x, y = samples[i]
        t = i / (N - 1)
        rad = (44 - 20 * t) * SS
        x2, y2 = samples[min(i + 1, N - 1)]
        x1, y1 = samples[max(i - 1, 0)]
        ang = math.atan2(y2 - y1, x2 - x1)
        for k in (-0.45, 0.0, 0.45):
            ox = math.cos(ang + math.pi / 2) * rad * k
            oy = math.sin(ang + math.pi / 2) * rad * k
            dsc.ellipse([x + ox - rad * 0.42, y + oy - rad * 0.42, x + ox + rad * 0.42, y + oy + rad * 0.42],
                        outline=(255, 255, 255, 45), width=max(1, int(1.4 * SS)))
    sc.putalpha(ImageChops.multiply(sc.split()[3], mask))
    img = Image.alpha_composite(img, sc)
    bl = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    dbl = ImageDraw.Draw(bl)
    for i in range(0, N, 2):
        x, y = samples[i]
        t = i / (N - 1)
        rad = (44 - 20 * t) * SS * 0.45
        x2, y2 = samples[min(i + 1, N - 1)]
        x1, y1 = samples[max(i - 1, 0)]
        dx, dy = x2 - x1, y2 - y1
        L = math.hypot(dx, dy) or 1
        nx, ny = -dy / L, dx / L
        dbl.ellipse([x + nx * rad * 0.9 - rad * 0.5, y + ny * rad * 0.9 - rad * 0.5,
                     x + nx * rad * 0.9 + rad * 0.5, y + ny * rad * 0.9 + rad * 0.5], fill=(250, 240, 210, 60))
    bl.putalpha(ImageChops.multiply(bl.split()[3], mask))
    img = Image.alpha_composite(img, bl)
    hx, hy = samples[0]
    hd = ImageDraw.Draw(img)
    hr = 46 * SS
    hd.ellipse([hx - hr, hy - hr * 0.9, hx + hr, hy + hr * 0.9], fill=ca + (255,))
    hd.ellipse([hx - hr * 0.95, hy - hr * 0.95, hx + hr * 0.55, hy + hr * 0.05], fill=(255, 255, 255, 38))
    for sx in (-1, 1):
        ex, ey = hx + sx * 18 * SS, hy - 13 * SS
        hd.ellipse([ex - 10 * SS, ey - 10 * SS, ex + 10 * SS, ey + 10 * SS], fill=(250, 246, 210, 255))
        hd.ellipse([ex - 4.5 * SS, ey - 4.5 * SS, ex + 4.5 * SS, ey + 4.5 * SS], fill=(18, 10, 6, 255))
    hd.line([hx, hy + hr * 0.6, hx, hy + hr * 1.1], fill=(220, 60, 80, 255), width=int(3 * SS))
    hd.line([hx, hy + hr * 1.1, hx - 7 * SS, hy + hr * 1.35], fill=(220, 60, 80, 255), width=int(3 * SS))
    hd.line([hx, hy + hr * 1.1, hx + 7 * SS, hy + hr * 1.35], fill=(220, 60, 80, 255), width=int(3 * SS))
    save(img.resize((w, h), Image.LANCZOS), name)


def make_lantern(w=260, h=420):
    W, H = w * SS, h * SS
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    cx = W / 2
    halo = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    hv = radial(W, H, cx, H * 0.55, W * 0.55, H * 0.45, 2.0)
    halo.putalpha(Image.fromarray((np.clip(hv, 0, 1) * 90).astype(np.uint8)))
    halo = Image.composite(Image.new("RGBA", (W, H), (255, 178, 80, 255)), Image.new("RGBA", (W, H), (0, 0, 0, 0)), halo.split()[3])
    img = Image.alpha_composite(img, halo.filter(ImageFilter.GaussianBlur(10 * SS)))
    d = ImageDraw.Draw(img)
    gold = (198, 152, 74, 255)
    gold_l = (255, 228, 154, 255)
    gold_d = (118, 84, 32, 255)
    d.line([cx, 0, cx, H * 0.16], fill=gold, width=int(4 * SS))
    d.polygon([(cx - W * 0.16, H * 0.22), (cx + W * 0.16, H * 0.22), (cx + W * 0.10, H * 0.15), (cx - W * 0.10, H * 0.15)],
              fill=gold, outline=gold_d)
    d.ellipse([cx - 10 * SS, H * 0.12, cx + 10 * SS, H * 0.19], outline=gold_l, width=int(3 * SS))
    body = [(cx - W * 0.26, H * 0.24), (cx + W * 0.26, H * 0.24), (cx + W * 0.22, H * 0.72), (cx - W * 0.22, H * 0.72)]
    glass = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(glass).polygon(body, fill=(246, 160, 74, 255))
    fl = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    fv = radial(W, H, cx, H * 0.58, W * 0.10, H * 0.13, 2.2)
    fl.putalpha(Image.fromarray((np.clip(fv, 0, 1) * 255).astype(np.uint8)))
    fl = Image.composite(Image.new("RGBA", (W, H), (255, 246, 210, 255)), Image.new("RGBA", (W, H), (0, 0, 0, 0)), fl.split()[3])
    img = Image.alpha_composite(img, glass)
    img = Image.alpha_composite(img, fl)
    d = ImageDraw.Draw(img)
    d.polygon(body, outline=gold_d, width=int(4 * SS))
    for k in (-1, 1):
        d.line([cx + k * W * 0.26, H * 0.24, cx + k * W * 0.22, H * 0.72], fill=gold, width=int(5 * SS))
    d.line([cx, H * 0.24, cx, H * 0.72], fill=(150, 110, 50, 180), width=int(3 * SS))
    d.polygon([(cx - W * 0.24, H * 0.72), (cx + W * 0.24, H * 0.72), (cx + W * 0.16, H * 0.82), (cx - W * 0.16, H * 0.82)],
              fill=gold, outline=gold_d)
    d.polygon([(cx - W * 0.10, H * 0.82), (cx + W * 0.10, H * 0.82), (cx + W * 0.05, H * 0.90), (cx - W * 0.05, H * 0.90)],
              fill=gold_d)
    hl = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(hl).line([cx - W * 0.20, H * 0.28, cx - W * 0.17, H * 0.66], fill=(255, 255, 230, 95), width=int(4 * SS))
    img = Image.alpha_composite(img, hl.filter(ImageFilter.GaussianBlur(3 * SS)))
    save(img.resize((w, h), Image.LANCZOS), "lantern.png")


def make_glow(name="glow.png", size=256, color=(255, 190, 110)):
    v = radial(size, size, size / 2, size / 2, size / 2, size / 2, 2.2)
    img = Image.new("RGBA", (size, size), color + (0,))
    img.putalpha(Image.fromarray((np.clip(v, 0, 1) * 255).astype(np.uint8)))
    save(img, name)


def make_star4(size=64, color=(255, 226, 150)):
    W = size * SS
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = W / 2
    d.polygon([(c, 2), (c + W * 0.10, c - W * 0.10), (W - 2, c), (c + W * 0.10, c + W * 0.10),
               (c, W - 2), (c - W * 0.10, c + W * 0.10), (2, c), (c - W * 0.10, c - W * 0.10)], fill=color + (255,))
    img = img.filter(ImageFilter.GaussianBlur(0.8 * SS)).resize((size, size), Image.LANCZOS)
    save(img, "star4.png")


def make_moon(size=320):
    W = size * SS
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    m = Image.new("L", (W, W), 0)
    dm = ImageDraw.Draw(m)
    dm.ellipse([W * 0.08, W * 0.08, W * 0.92, W * 0.92], fill=255)
    dm.ellipse([W * 0.30, W * 0.02, W * 1.14, W * 0.86], fill=0)
    img = Image.composite(gold_bar(W, W), img, m)
    sh = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    sh.paste((120, 80, 26, 95), (0, 0, W, W), m)
    img = Image.alpha_composite(img, sh)
    save(img.resize((size, size), Image.LANCZOS), "moon.png")


def make_tile(size=128):
    W = size * SS
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    r = 12 * SS
    arr = np.zeros((W, W, 3), dtype=np.float32)
    for y in range(W):
        f = y / (W - 1)
        arr[y, :, :] = mix((255, 250, 232), (224, 208, 174), f)
    mask = Image.new("L", (W, W), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, W - 1, W - 1], radius=r, fill=255)
    img = Image.composite(to_img(arr), img, mask)
    hl = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    ImageDraw.Draw(hl).rounded_rectangle([2 * SS, 2 * SS, W - 2 * SS, W - 2 * SS], radius=r,
                                         outline=(255, 255, 255, 160), width=int(2 * SS))
    img = Image.alpha_composite(img, hl)
    sh = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle([0, 0, W - 1, W - 1], radius=r, outline=(120, 96, 60, 120), width=int(2 * SS))
    img = Image.alpha_composite(img, sh)
    save(img.resize((size, size), Image.LANCZOS), "tile.png")


def make_arabesque(size=256):
    W = size * SS
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for i in range(4):
        for j in range(4):
            cx = (i + 0.5) * W / 4
            cy = (j + 0.5) * W / 4
            r = W / 8 * 0.85
            d.polygon(star_poly(cx, cy, r, r * 0.45, 8, -math.pi / 8), outline=(255, 220, 150, 46), width=int(1.2 * SS))
            d.ellipse([cx - r * 0.55, cy - r * 0.55, cx + r * 0.55, cy + r * 0.55], outline=(255, 220, 150, 30), width=int(1 * SS))
    save(img.resize((size, size), Image.LANCZOS), "arabesque.png")


def make_icon_ludo(size=256):
    W = size * SS
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    m = W * 0.06
    d.rounded_rectangle([m, m, W - m, W - m], radius=W * 0.08, fill=(250, 244, 226, 255), outline=(190, 150, 80, 255), width=int(3 * SS))
    q = W * 0.44
    cols = [(214, 62, 62), (52, 150, 90), (52, 110, 200), (230, 180, 60)]
    for i, (x, y) in enumerate([(m, m), (W - m - q, m), (m, W - m - q), (W - m - q, W - m - q)]):
        d.rounded_rectangle([x + 4 * SS, y + 4 * SS, x + q - 4 * SS, y + q - 4 * SS], radius=W * 0.03, fill=cols[i] + (255,))
    d.ellipse([W * 0.42, W * 0.42, W * 0.58, W * 0.58], fill=(255, 255, 255, 255), outline=(120, 90, 40, 255), width=int(2 * SS))
    save(img.resize((size, size), Image.LANCZOS), "icon_ludo.png")


def make_icon_snakes(size=256):
    W = size * SS
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    m = W * 0.08
    d.rounded_rectangle([m, m, W - m, W - m], radius=W * 0.06, fill=(248, 240, 220, 255), outline=(190, 150, 80, 255), width=int(3 * SS))
    n = 5
    step = (W - 2 * m) / n
    for i in range(n + 1):
        d.line([m + i * step, m, m + i * step, W - m], fill=(200, 180, 140, 140), width=int(1 * SS))
        d.line([m, m + i * step, W - m, m + i * step], fill=(200, 180, 140, 140), width=int(1 * SS))
    d.line([W * 0.22, W * 0.80, W * 0.44, W * 0.30], fill=(160, 104, 52, 255), width=int(6 * SS))
    d.line([W * 0.34, W * 0.84, W * 0.56, W * 0.34], fill=(160, 104, 52, 255), width=int(6 * SS))
    for k in range(5):
        t = k / 4
        x1 = W * 0.22 + (W * 0.44 - W * 0.22) * t
        y1 = W * 0.80 + (W * 0.30 - W * 0.80) * t
        x2 = W * 0.34 + (W * 0.56 - W * 0.34) * t
        y2 = W * 0.84 + (W * 0.34 - W * 0.84) * t
        d.line([x1, y1, x2, y2], fill=(190, 130, 66, 255), width=int(4 * SS))
    pts = [(W * 0.62, W * 0.20), (W * 0.80, W * 0.36), (W * 0.62, W * 0.52), (W * 0.80, W * 0.70), (W * 0.66, W * 0.82)]
    d.line(pts, fill=(46, 140, 96, 255), width=int(11 * SS), joint="curve")
    d.ellipse([W * 0.78, W * 0.14, W * 0.92, W * 0.28], fill=(46, 140, 96, 255))
    save(img.resize((size, size), Image.LANCZOS), "icon_snakes.png")


def make_icon_chess(size=256):
    W = size * SS
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    m = W * 0.08
    d.rounded_rectangle([m, m, W - m, W - m], radius=W * 0.06, fill=(250, 246, 236, 255), outline=(190, 150, 80, 255), width=int(3 * SS))
    n = 6
    step = (W - 2 * m) / n
    for i in range(n):
        for j in range(n):
            if (i + j) % 2 == 0:
                d.rectangle([m + i * step, m + j * step, m + (i + 1) * step, m + (j + 1) * step], fill=(56, 40, 70, 255))
    d.polygon([(W * 0.40, W * 0.74), (W * 0.38, W * 0.60), (W * 0.46, W * 0.50), (W * 0.42, W * 0.42),
               (W * 0.52, W * 0.34), (W * 0.60, W * 0.40), (W * 0.62, W * 0.52), (W * 0.66, W * 0.60),
               (W * 0.64, W * 0.74)], fill=(248, 244, 232, 255))
    d.ellipse([W * 0.52, W * 0.40, W * 0.57, W * 0.45], fill=(56, 40, 70, 255))
    d.rectangle([W * 0.34, W * 0.74, W * 0.68, W * 0.79], fill=(210, 190, 150, 255))
    save(img.resize((size, size), Image.LANCZOS), "icon_chess.png")


def make_icon_backgammon(size=256):
    W = size * SS
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    m = W * 0.08
    d.rounded_rectangle([m, m, W - m, W - m], radius=W * 0.06, fill=(122, 78, 44, 255), outline=(190, 150, 80, 255), width=int(3 * SS))
    d.line([W / 2, m, W / 2, W - m], fill=(200, 170, 120, 255), width=int(2 * SS))
    for k in range(6):
        x0 = m + k * (W - 2 * m) / 6
        x1 = x0 + (W - 2 * m) / 12
        if k % 2 == 0:
            d.polygon([(x0, m), (x1, m), ((x0 + x1) / 2, W * 0.42)], fill=(58, 40, 26, 255))
        else:
            d.polygon([(x0, W - m), (x1, W - m), ((x0 + x1) / 2, W * 0.58)], fill=(58, 40, 26, 255))
    for (cx, cy, c) in [(W * 0.22, W * 0.66, (240, 238, 230)), (W * 0.72, W * 0.34, (210, 60, 60))]:
        d.ellipse([cx - W * 0.05, cy - W * 0.05, cx + W * 0.05, cy + W * 0.05], fill=c + (255,), outline=(40, 30, 20, 255), width=int(2 * SS))
    save(img.resize((size, size), Image.LANCZOS), "icon_backgammon.png")


def make_icon_domino(size=256):
    W = size * SS
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    m = W * 0.16
    d.rounded_rectangle([m, m, W - m, W - m], radius=W * 0.06, fill=(250, 246, 236, 255), outline=(150, 120, 80, 255), width=int(3 * SS))
    d.line([m, W / 2, W - m, W / 2], fill=(120, 100, 70, 255), width=int(3 * SS))
    def pip(x, y):
        d.ellipse([x - 6 * SS, y - 6 * SS, x + 6 * SS, y + 6 * SS], fill=(40, 36, 44, 255))
    pip(W * 0.36, W * 0.33); pip(W * 0.64, W * 0.33); pip(W * 0.50, W * 0.33)
    pip(W * 0.34, W * 0.60); pip(W * 0.66, W * 0.60); pip(W * 0.34, W * 0.78); pip(W * 0.66, W * 0.78); pip(W * 0.50, W * 0.69)
    save(img.resize((size, size), Image.LANCZOS), "icon_domino.png")


if __name__ == "__main__":
    make_table()
    make_gold_frame()
    make_button()
    make_panel()
    make_token("token_red.png", (200, 54, 54), (255, 140, 120), (110, 20, 20))
    make_token("token_green.png", (44, 150, 92), (140, 230, 170), (16, 74, 44))
    make_token("token_blue.png", (48, 104, 196), (150, 190, 255), (18, 44, 110))
    make_token("token_yellow.png", (222, 170, 52), (255, 232, 150), (120, 86, 16))
    make_dice_faces()
    make_ladder()
    make_snake("snake_green.png", 520, 720, (60, 160, 96), (24, 88, 54),
               [(0.5, 0.96), (0.02, 0.72), (0.98, 0.52), (0.10, 0.30), (0.62, 0.06)])
    make_snake("snake_teal.png", 520, 720, (52, 150, 168), (18, 74, 96),
               [(0.38, 0.96), (0.95, 0.72), (0.04, 0.50), (0.85, 0.26), (0.35, 0.05)])
    make_snake("snake_copper.png", 520, 720, (198, 110, 52), (110, 52, 20),
               [(0.22, 0.96), (0.85, 0.74), (0.10, 0.52), (0.78, 0.30), (0.46, 0.05)])
    make_lantern()
    make_glow()
    make_glow("spark.png", 64, (255, 236, 190))
    make_star4()
    make_moon()
    make_tile()
    make_arabesque()
    make_icon_ludo()
    make_icon_snakes()
    make_icon_chess()
    make_icon_backgammon()
    make_icon_domino()
    print("done")
