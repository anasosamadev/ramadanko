#!/usr/bin/env python3
"""عناصر واجهة مجسّمة: إطار ذهبي، كروت لاعبين، زر ذهبي، شريحة الدور."""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = "/workspace/ramadanko/assets3d/"


def wood(w, h, dark=0.35):
    src = Image.open("/workspace/ramadanko/assets3d/wood_table/Wood066_1K-JPG_Color.jpg").convert("RGB")
    src = src.resize((w, h), Image.LANCZOS)
    a = np.asarray(src).astype(np.float32) * dark
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def gold_frame(w, h, t=26, r=34):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # جسم الإطار: تدرّج ذهبي
    body = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    bd = ImageDraw.Draw(body)
    bd.rounded_rectangle([0, 0, w - 1, h - 1], radius=r, fill=(120, 86, 34, 255))
    arr = np.array(body).astype(np.float32)
    yy = np.linspace(0, 1, h)[:, None, None]
    shade = 0.55 + 0.75 * (1.0 - np.abs(yy - 0.18) * 1.6)
    arr[..., :3] = np.clip(arr[..., :3] * shade, 0, 255)
    body = Image.fromarray(arr.clip(0, 255).astype(np.uint8))
    img = Image.alpha_composite(img, body)
    d = ImageDraw.Draw(img)
    # حواف لامعة
    d.rounded_rectangle([2, 2, w - 3, h - 3], radius=r, outline=(255, 226, 150, 255), width=4)
    d.rounded_rectangle([t // 2, t // 2, w - t // 2, h - t // 2], radius=max(8, r - 12),
                        outline=(58, 38, 14, 255), width=6)
    # داخلي خشب
    inner = wood(w - t, h - t, 0.30).convert("RGBA")
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).rounded_rectangle([t, t, w - t - 1, h - t - 1], radius=max(6, r - 16), fill=255)
    img.paste(inner, (t // 2 + t // 4, t // 2 + t // 4), mask.crop((t // 2 + t // 4, t // 2 + t // 4,
                                                                   t // 2 + t // 4 + inner.width,
                                                                   t // 2 + t // 4 + inner.height)))
    d = ImageDraw.Draw(img)
    # زخرفة الأركان
    for (cx, cy) in [(t, t), (w - t, t), (t, h - t), (w - t, h - t)]:
        d.ellipse([cx - 11, cy - 11, cx + 11, cy + 11], fill=(212, 168, 84, 255), outline=(90, 62, 22, 255), width=2)
        d.ellipse([cx - 5, cy - 5, cx + 5, cy + 5], fill=(255, 232, 168, 255))
    return img


def card(w=520, h=128):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    base = wood(w - 8, h - 8, 0.26).convert("RGBA")
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).rounded_rectangle([4, 4, w - 5, h - 5], radius=18, fill=255)
    img.paste(base, (4, 4), mask.crop((4, 4, w - 4, h - 4)))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([4, 4, w - 5, h - 5], radius=18, outline=(196, 154, 74, 235), width=3)
    d.rounded_rectangle([9, 9, w - 10, h - 10], radius=14, outline=(255, 228, 160, 70), width=2)
    d.line([18, 16, w - 18, 16], fill=(255, 240, 200, 60), width=2)
    return img


def button(w=560, h=150):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([0, 0, w - 1, h - 1], radius=26, fill=(92, 62, 20, 255))
    grad = np.zeros((h, w, 4), dtype=np.float32)
    yy = np.linspace(0, 1, h)[:, None]
    base = np.array([214, 166, 74], dtype=np.float32)
    top = np.array([255, 224, 150], dtype=np.float32)
    bot = np.array([128, 88, 30], dtype=np.float32)
    for i in range(h):
        k = yy[i, 0]
        col = top * (1 - k) * 0.9 + base * (1 - abs(k - 0.45) * 1.2) + bot * k * 0.5
        grad[i, :, :3] = np.clip(col, 0, 255)
    grad[..., 3] = 255
    g = Image.fromarray(grad.clip(0, 255).astype(np.uint8))
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, w - 1, h - 1], radius=26, fill=255)
    img.paste(g, (0, 0), mask)
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([3, 3, w - 4, h - 4], radius=24, outline=(255, 236, 176, 230), width=3)
    d.rounded_rectangle([10, 8, w - 11, h - 12], radius=18, outline=(255, 250, 220, 90), width=2)
    d.rounded_rectangle([6, h - 22, w - 7, h - 6], radius=10, fill=(120, 80, 26, 120))
    return img


def chip(w=520, h=96):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([0, 0, w - 1, h - 1], radius=20, fill=(58, 30, 12, 235))
    d.rounded_rectangle([3, 3, w - 4, h - 4], radius=18, outline=(255, 206, 108, 255), width=3)
    glow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ImageDraw.Draw(glow).rounded_rectangle([8, 8, w - 9, h - 9], radius=16, fill=(255, 170, 60, 70))
    glow = glow.filter(ImageFilter.GaussianBlur(10))
    return Image.alpha_composite(glow, img)


if __name__ == "__main__":
    gold_frame(600, 980).save(OUT + "ui_frame.png")
    card().save(OUT + "ui_card.png")
    button().save(OUT + "ui_btn.png")
    chip().save(OUT + "ui_chip.png")
    print("ui kit ok")
