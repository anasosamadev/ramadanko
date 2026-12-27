#!/usr/bin/env python3
"""يولّد تكستشر بورد اللودو بدقة عالية (2048) لاستخدامه في المشهد ثلاثي الأبعاد."""
import math
from PIL import Image, ImageDraw, ImageFilter
import numpy as np

OUT = "/workspace/ramadanko/assets3d/ludo_board.png"
SS = 4096            # super-sample canvas
N = 15
S = SS / N
FINAL = 2048

CREAM = (238, 231, 214)
WHITE = (250, 247, 238)
LINE = (58, 46, 36)
PCOL = [(196, 58, 52), (52, 140, 88), (226, 170, 46), (56, 102, 190)]
BASES = [(0, 0), (9, 0), (9, 9), (0, 9)]
SAFE = [1, 9, 14, 22, 27, 35, 40, 48]

# ---- نفس هندسة اللعبة بالضبط ----
ring = []
for x in range(0, 6):
    ring.append((x, 6))
for y in range(5, -1, -1):
    ring.append((6, y))
ring.append((7, 0))
for y in range(0, 6):
    ring.append((8, y))
for x in range(9, 15):
    ring.append((x, 6))
ring.append((14, 7))
for x in range(14, 8, -1):
    ring.append((x, 8))
for y in range(9, 15):
    ring.append((8, y))
ring.append((7, 14))
for y in range(14, 8, -1):
    ring.append((6, y))
for x in range(5, -1, -1):
    ring.append((x, 8))
ring.append((0, 7))
assert len(ring) == 52, len(ring)

home_cols = [
    [(1, 7), (2, 7), (3, 7), (4, 7), (5, 7)],
    [(7, 1), (7, 2), (7, 3), (7, 4), (7, 5)],
    [(13, 7), (12, 7), (11, 7), (10, 7), (9, 7)],
    [(7, 13), (7, 12), (7, 11), (7, 10), (7, 9)],
]


def cc(c):
    return ((c[0] + 0.5) * S, (c[1] + 0.5) * S)


def star_pts(cx, cy, ro, ri, pts=5, rot=-90):
    out = []
    for k in range(pts * 2):
        a = math.radians(rot + k * 180.0 / pts)
        r = ro if k % 2 == 0 else ri
        out.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return out


def main():
    img = Image.new("RGB", (SS, SS), CREAM)
    d = ImageDraw.Draw(img)

    # خشونة ورقية خفيفة تحت الرسم
    rng = np.random.default_rng(7)
    grain = (rng.normal(0, 3.2, (SS // 4, SS // 4, 1)).repeat(3, axis=2)).astype(np.int16)
    grain = np.array(Image.fromarray(((grain + 128).clip(0, 255)).astype(np.uint8)).resize((SS, SS), Image.BICUBIC)).astype(np.int16) - 128
    base = np.array(img).astype(np.int16) + grain
    img = Image.fromarray(base.clip(0, 255).astype(np.uint8))
    d = ImageDraw.Draw(img)

    lw = int(S * 0.055)

    # خانات الحلقة + أعمدة البيت: مربعات بيضاء بحدود داكنة
    for cell in ring + [c for col in home_cols for c in col]:
        x, y = cell
        pad = S * 0.045
        d.rounded_rectangle([x * S + pad, y * S + pad, (x + 1) * S - pad, (y + 1) * S - pad],
                            radius=S * 0.08, fill=WHITE, outline=LINE, width=lw)

    # أعمدة البيت ملوّنة
    for p in range(4):
        for i, cell in enumerate(home_cols[p]):
            x, y = cell
            pad = S * 0.045
            d.rounded_rectangle([x * S + pad, y * S + pad, (x + 1) * S - pad, (y + 1) * S - pad],
                                radius=S * 0.08, fill=PCOL[p], outline=LINE, width=lw)

    # قواعد اللاعبين: مربع ملوّن + مربع كريمي داخلي + ٤ حفر بيضاء
    for p, b in enumerate(BASES):
        x0, y0 = b[0] * S, b[1] * S
        x1, y1 = (b[0] + 6) * S, (b[1] + 6) * S
        d.rounded_rectangle([x0 + S * 0.06, y0 + S * 0.06, x1 - S * 0.06, y1 - S * 0.06],
                            radius=S * 0.22, fill=PCOL[p], outline=LINE, width=int(lw * 1.4))
        m = S * 0.62
        d.rounded_rectangle([x0 + m, y0 + m, x1 - m, y1 - m], radius=S * 0.16,
                            fill=(250, 246, 235), outline=(120, 104, 86), width=int(lw * 0.8))
        for dx in (1.95, 4.05):
            for dy in (1.95, 4.05):
                cx, cy = x0 + dx * S, y0 + dy * S
                r = S * 0.78
                d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(255, 253, 248),
                          outline=(112, 96, 80), width=int(lw * 0.9))
                r2 = S * 0.6
                d.ellipse([cx - r2, cy - r2, cx + r2, cy + r2], outline=(214, 205, 190), width=int(lw * 0.6))

    # المركز: أربع مثلثات
    cx, cy = 7.5 * S, 7.5 * S
    corners = [(6 * S, 6 * S), (9 * S, 6 * S), (9 * S, 9 * S), (6 * S, 9 * S)]
    for p in range(4):
        a = corners[(p + 3) % 4]
        b = corners[p]
        d.polygon([a, b, (cx, cy)], fill=PCOL[p], outline=LINE)
    d.polygon([(cx, cy - S * 0.1), (cx + S * 0.1, cy), (cx, cy + S * 0.1), (cx - S * 0.1, cy)],
              fill=(250, 246, 235), outline=LINE, width=int(lw * 0.8))
    d.rectangle([6 * S, 6 * S, 9 * S, 9 * S], outline=LINE, width=int(lw * 1.2))

    # مربعات البداية بلون كل لاعب
    for p, idx in enumerate(SAFE[0::2][:4]):
        cell = ring[idx]
        x, y = cell
        pad = S * 0.045
        d.rounded_rectangle([x * S + pad, y * S + pad, (x + 1) * S - pad, (y + 1) * S - pad],
                            radius=S * 0.08, fill=PCOL[p], outline=LINE, width=lw)

    # نجوم الأمان
    for idx in SAFE:
        x, y = ring[idx]
        sx, sy = cc((x, y))
        d.polygon(star_pts(sx, sy, S * 0.34, S * 0.14), fill=(252, 248, 236), outline=LINE)
        d.line(star_pts(sx, sy, S * 0.34, S * 0.14) + [star_pts(sx, sy, S * 0.34, S * 0.14)[0]],
               fill=LINE, width=int(lw * 0.7))

    # حد البورد
    d.rectangle([0, 0, SS - 1, SS - 1], outline=(44, 34, 26), width=int(lw * 2.2))

    # ظل داخلي خفيف على الحواف (عمق)
    img = img.convert("RGB")
    mask = Image.new("L", (SS, SS), 0)
    md = ImageDraw.Draw(mask)
    md.rectangle([0, 0, SS, SS], fill=255)
    inner = Image.new("L", (SS, SS), 0)
    ImageDraw.Draw(inner).rectangle([S * 0.35, S * 0.35, SS - S * 0.35, SS - S * 0.35], fill=255)
    edge = Image.eval(Image.merge("L", [mask]).filter(ImageFilter.GaussianBlur(S * 0.35)), lambda v: v)
    edge = Image.fromarray((255 - np.array(inner.filter(ImageFilter.GaussianBlur(S * 0.3)))).astype(np.uint8))
    shade = np.array(img).astype(np.float32)
    e = (np.array(edge).astype(np.float32) / 255.0)[..., None] * 0.35
    shade = shade * (1.0 - e)
    img = Image.fromarray(shade.clip(0, 255).astype(np.uint8))

    img = img.resize((FINAL, FINAL), Image.LANCZOS)
    img.save(OUT)
    print("saved", OUT, img.size)


if __name__ == "__main__":
    main()
