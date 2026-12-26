import os, math, wave, random
import numpy as np
from PIL import Image

ART = "/workspace/ramadanko/assets/art"
AUD = "/workspace/ramadanko/assets/audio"
os.makedirs(AUD, exist_ok=True)

SR = 22050


def write_wav(name, samples):
    data = np.clip(samples, -1, 1)
    pcm = (data * 32767).astype("<i2")
    with wave.open(os.path.join(AUD, name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    print("wrote", name, round(len(data) / SR, 2), "s")


def env(n, attack=0.005, decay=0.15):
    t = np.linspace(0, n / SR, n)
    a = np.clip(t / max(attack, 1e-4), 0, 1)
    d = np.exp(-t / max(decay, 1e-4))
    return a * d


def tone(freq, dur, decay=0.15, harmonics=(1.0, 0.35, 0.15), detune=0.0):
    n = int(SR * dur)
    t = np.arange(n) / SR
    s = np.zeros(n)
    for i, h in enumerate(harmonics):
        s += h * np.sin(2 * math.pi * freq * (i + 1) * t + detune)
    return s * env(n, 0.004, decay) / sum(harmonics)


def noise_burst(dur, decay=0.08, lp=0.5):
    n = int(SR * dur)
    s = np.random.default_rng(7).normal(0, 1, n)
    # simple one-pole low pass
    out = np.zeros(n)
    prev = 0.0
    for i in range(n):
        prev = prev + lp * (s[i] - prev)
        out[i] = prev
    return out * env(n, 0.002, decay)


def mix_seq(parts):
    total = sum(len(p) for p in parts)
    out = np.zeros(total)
    i = 0
    for p in parts:
        out[i:i + len(p)] += p
        i += len(p)
    return out


def overlay(parts):
    total = max(len(p) for p in parts)
    out = np.zeros(total)
    for p in parts:
        out[:len(p)] += p
    return out


# tap: soft wooden click
write_wav("tap.wav", overlay([tone(880, 0.10, 0.03, (1.0, 0.4)), noise_burst(0.05, 0.02, 0.6) * 0.3]))

# hop: small blip
write_wav("hop.wav", tone(660, 0.12, 0.05, (1.0, 0.3, 0.1)) * 0.7)

# dice: rattle
parts = []
for i in range(7):
    b = noise_burst(0.06, 0.03, 0.75) * (0.9 - i * 0.09)
    parts.append(b)
write_wav("dice.wav", np.concatenate(parts) * 0.9)

# ladder: rising arpeggio
seq = [tone(523.25, 0.14, 0.12), tone(659.25, 0.14, 0.12), tone(783.99, 0.14, 0.12), tone(1046.5, 0.26, 0.2)]
write_wav("ladder.wav", np.concatenate(seq) * 0.55)

# snake: descending
seq = [tone(659.25, 0.13, 0.1), tone(523.25, 0.13, 0.1), tone(392.0, 0.13, 0.1), tone(261.63, 0.3, 0.22)]
write_wav("snake.wav", np.concatenate(seq) * 0.55)

# win: bright chord arpeggio with tail
seq = [tone(523.25, 0.16, 0.14), tone(659.25, 0.16, 0.14), tone(783.99, 0.16, 0.14),
       overlay([tone(1046.5, 0.7, 0.4), tone(1318.5, 0.7, 0.4) * 0.6, tone(1567.98, 0.7, 0.4) * 0.5])]
write_wav("win.wav", np.concatenate(seq) * 0.6)

# ---------------------------------------------------------------- vignette
w, h = 1920, 1080
y, x = np.mgrid[0:h, 0:w]
d = np.sqrt(((x - w / 2) / (w * 0.62)) ** 2 + ((y - h / 2) / (h * 0.66)) ** 2)
a = np.clip((d - 0.45) / 0.75, 0, 1) ** 1.4
img = Image.new("RGBA", (w, h), (6, 3, 12, 0))
img.putalpha(Image.fromarray((a * 225).astype(np.uint8)))
img.save(os.path.join(ART, "vignette.png"))
print("vignette ok")
