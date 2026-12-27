import os, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = "/workspace/ramadanko/assets/art"
SS = 4


def lin(c1, c2, t):
    return tuple(int(c1[i] + (c2[i] - c1[i]) * t) for i in range(3))


def metal_grad(w, h, dark=(52, 40, 30), mid=(120, 96, 62), light=(214, 176, 112)):
    """Horizontal brushed-metal gradient."""
    img = np.zeros((h, w, 3), dtype=np.float32)
    for x in range(w):
        t = x / max(1, w - 1)
        f = math.sin(t * math.pi) ** 0.6
        for i in range(3):
            img[:, x, i] = dark[i] + (light[i] - dark[i]) * f
    return img


def make_lantern(name="lantern.png", w=300, h=560):
    W, H = w * SS, h * SS
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    cx = W / 2

    # ---- outer halo
    halo = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    d = np.sqrt(((x - cx) / (W * 0.46)) ** 2 + ((y - H * 0.55) / (H * 0.42)) ** 2)
    a = np.clip(1 - d, 0, 1) ** 2.0
    halo.putalpha(Image.fromarray((a * 120).astype(np.uint8)))
    halo = Image.composite(Image.new("RGBA", (W, H), (255, 150, 50, 255)),
                           Image.new("RGBA", (W, H), (0, 0, 0, 0)), halo.split()[3])
    img = Image.alpha_composite(img, halo.filter(ImageFilter.GaussianBlur(14 * SS)))

    d = ImageDraw.Draw(img)
    gold = (196, 156, 84, 255)
    gold_dark = (74, 54, 30, 255)
    gold_light = (240, 208, 140, 255)

    # ---- chain
    d.line([cx, 0, cx, H * 0.175], fill=(150, 120, 66, 255), width=int(3 * SS))
    d.line([cx - 1 * SS, 0, cx - 1 * SS, H * 0.175], fill=(220, 190, 130, 140), width=int(1 * SS))

    # ---- top ring
    ring_y = H * 0.11
    d.ellipse([cx - 13 * SS, ring_y - 13 * SS, cx + 13 * SS, ring_y + 13 * SS],
              outline=gold, width=int(4 * SS))

    # ---- dome cap
    cap_top = H * 0.155
    cap_bot = H * 0.245
    cap_w = W * 0.175
    dome = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    dd = ImageDraw.Draw(dome)
    dd.polygon([(cx, cap_top), (cx + cap_w, cap_bot), (cx - cap_w, cap_bot)], fill=(255, 255, 255, 255))
    # rounded dome by drawing an ellipse bottom
    dd.ellipse([cx - cap_w, cap_bot - cap_w * 0.55, cx + cap_w, cap_bot + cap_w * 0.55], fill=(255, 255, 255, 255))
    dome_mask = dome.split()[3]
    metal = np.zeros((H, W, 3), dtype=np.float32)
    for xx in range(W):
        t = xx / max(1, W - 1)
        f = math.sin(t * math.pi) ** 0.7
        for i in range(3):
            metal[:, xx, i] = (34, 26, 18)[i] + ((176, 138, 80)[i] - (34, 26, 18)[i]) * f
    vgrad = np.clip((np.arange(H) - cap_top) / max(1.0, (cap_bot - cap_top)), 0, 1)
    metal *= (0.55 + 0.55 * np.sin(vgrad * math.pi))[:, None, None]
    cap_img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    cap_img.paste(Image.fromarray(np.clip(metal,0,255).astype(np.uint8)).convert("RGBA"), (0, 0), dome_mask)
    img = Image.alpha_composite(img, cap_img)
    d = ImageDraw.Draw(img)
    # perforation dots on the dome
    for i in range(-4, 5):
        for j in range(2):
            px = cx + i * cap_w * 0.22
            py = cap_top + (cap_bot - cap_top) * (0.35 + j * 0.32)
            if abs(px - cx) < cap_w * 0.85:
                d.ellipse([px - 2.6 * SS, py - 2.6 * SS, px + 2.6 * SS, py + 2.6 * SS], fill=(255, 186, 96, 230))
    d.polygon([(cx, cap_top), (cx + cap_w, cap_bot), (cx - cap_w, cap_bot)],
              outline=gold_dark, width=int(3 * SS))
    d.line([cx - cap_w, cap_bot, cx + cap_w, cap_bot], fill=gold_light, width=int(3 * SS))

    # ---- body
    top = H * 0.245
    bot = H * 0.80
    w_top = W * 0.235
    w_bot = W * 0.20
    body_poly = [(cx - w_top, top), (cx + w_top, top), (cx + w_bot, bot), (cx - w_bot, bot)]

    glass = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(glass).polygon(body_poly, fill=(255, 255, 255, 255))
    glass_mask = glass.split()[3]

    # amber glass gradient: hot core near the bulb
    g = np.zeros((H, W, 3), dtype=np.float32)
    bulb_y = top + (bot - top) * 0.58
    radial = np.sqrt(((x - cx) / (W * 0.30)) ** 2 + ((y - bulb_y) / (H * 0.26)) ** 2)
    hot = np.clip(1 - radial, 0, 1) ** 1.3
    base = np.zeros((H, W, 3), dtype=np.float32)
    base[:, :, 0] = 246
    base[:, :, 1] = 138
    base[:, :, 2] = 48
    core = np.zeros((H, W, 3), dtype=np.float32)
    core[:, :, 0] = 255
    core[:, :, 1] = 238
    core[:, :, 2] = 176
    for i in range(3):
        g[:, :, i] = base[:, :, i] + (core[:, :, i] - base[:, :, i]) * hot
    # darken toward the frame edges so each panel reads as recessed
    edge = np.clip(1 - np.abs(x - cx) / (w_top * 1.05), 0, 1) ** 0.5
    g *= (0.62 + 0.5 * edge)[..., None]
    # vertical falloff
    fall = np.clip((y - top) / (bot - top), 0, 1)
    g *= (0.85 + 0.35 * np.sin(fall * math.pi))[..., None]
    glass_layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    glass_layer.paste(Image.fromarray(np.clip(g, 0, 255).astype(np.uint8)).convert("RGBA"), (0, 0), glass_mask)
    img = Image.alpha_composite(img, glass_layer)

    # filigree over the glass
    fil = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    df = ImageDraw.Draw(fil)
    for k in range(-3, 4):
        x0 = cx + k * w_top * 0.42
        df.line([(x0, top), (x0 * 0.98 + cx * 0.02, bot)], fill=(46, 28, 14, 210), width=int(3 * SS))
    for j in range(6):
        yy = top + (bot - top) * (j + 0.5) / 6
        df.line([(cx - w_top, yy), (cx + w_top, yy)], fill=(46, 28, 14, 120), width=int(1.5 * SS))
    for k in range(-2, 3):
        for j in range(5):
            px = cx + k * w_top * 0.42
            py = top + (bot - top) * (j + 0.5) / 5
            r = w_top * 0.16
            df.ellipse([px - r, py - r, px + r, py + r], outline=(60, 34, 16, 170), width=int(2 * SS))
    fil.putalpha(Image.composite(fil.split()[3], Image.new("L", (W, H), 0), glass_mask))
    img = Image.alpha_composite(img, fil)

    # metal frame: outer struts + bands
    d = ImageDraw.Draw(img)
    d.line([(cx - w_top, top), (cx - w_bot, bot)], fill=gold, width=int(7 * SS))
    d.line([(cx + w_top, top), (cx + w_bot, bot)], fill=gold, width=int(7 * SS))
    d.line([(cx - w_top + 2 * SS, top), (cx - w_bot + 2 * SS, bot)], fill=(255, 226, 160, 150), width=int(2 * SS))
    for yy in (top, top + (bot - top) * 0.5, bot):
        ww = w_top if yy == top else (w_bot if yy == bot else (w_top + w_bot) / 2)
        d.line([(cx - ww, yy), (cx + ww, yy)], fill=gold_dark, width=int(9 * SS))
        d.line([(cx - ww, yy - 2 * SS), (cx + ww, yy - 2 * SS)], fill=gold_light, width=int(3 * SS))

    # bulb core
    v = np.clip(1 - np.sqrt(((x - cx) / (W * 0.16)) ** 2 + ((y - bulb_y) / (H * 0.13)) ** 2), 0, 1) ** 1.15
    core_mask = Image.fromarray((np.clip(v, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(6 * SS))
    core_img = Image.composite(Image.new("RGBA", (W, H), (255, 226, 158, 255)),
                               Image.new("RGBA", (W, H), (0, 0, 0, 0)), core_mask)
    img = Image.alpha_composite(img, core_img)
    # wide warm bloom around the bulb
    bloom_v = np.clip(1 - np.sqrt(((x - cx) / (W * 0.26)) ** 2 + ((y - bulb_y) / (H * 0.20)) ** 2), 0, 1) ** 2.0
    bloom_mask = Image.fromarray((np.clip(bloom_v, 0, 1) * 120).astype(np.uint8)).filter(ImageFilter.GaussianBlur(10 * SS))
    bloom = Image.composite(Image.new("RGBA", (W, H), (255, 170, 70, 255)),
                            Image.new("RGBA", (W, H), (0, 0, 0, 0)), bloom_mask)
    img = Image.alpha_composite(img, bloom)

    # ---- bottom taper + finial
    d = ImageDraw.Draw(img)
    tip = H * 0.885
    d.polygon([(cx - w_bot, bot), (cx + w_bot, bot), (cx + w_bot * 0.45, bot + (tip - bot) * 0.55),
               (cx - w_bot * 0.45, bot + (tip - bot) * 0.55)], fill=(96, 70, 38, 255),
              outline=gold_dark)
    d.polygon([(cx - w_bot * 0.45, bot + (tip - bot) * 0.55), (cx + w_bot * 0.45, bot + (tip - bot) * 0.55),
               (cx, tip)], fill=(120, 90, 48, 255), outline=gold_dark)
    d.ellipse([cx - 7 * SS, tip - 4 * SS, cx + 7 * SS, tip + 10 * SS], fill=gold)

    # rim light down the left edge of the body
    rl = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(rl).line([(cx - w_top + 6 * SS, top + 10 * SS), (cx - w_bot + 6 * SS, bot - 10 * SS)],
                            fill=(255, 236, 190, 110), width=int(4 * SS))
    img = Image.alpha_composite(img, rl.filter(ImageFilter.GaussianBlur(4 * SS)))

    img = img.resize((w, h), Image.LANCZOS)
    img.save(os.path.join(OUT, name))
    print("wrote", name, img.size)


make_lantern()
