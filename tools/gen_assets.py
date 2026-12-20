#!/usr/bin/env python3
"""Procedurally generates textures (PNG) and sounds (16-bit WAV) for the Future Front data pack."""
import os, sys, wave, json, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

PACK = sys.argv[1]
TEX = os.path.join(PACK, "textures"); SND = os.path.join(PACK, "sounds")
os.makedirs(TEX, exist_ok=True); os.makedirs(SND, exist_ok=True)
rng = np.random.default_rng(7)
S = 512

# ---------------------------------------------------------------- noise helpers
def tile_noise(size, scale, octaves=4, seed=0):
    """Seamless value noise via FFT-filtered white noise (tiles perfectly)."""
    r = np.random.default_rng(seed)
    out = np.zeros((size, size))
    amp = 1.0; tot = 0
    for o in range(octaves):
        n = r.standard_normal((size, size))
        f = np.fft.fft2(n)
        fy = np.fft.fftfreq(size)[:, None]; fx = np.fft.fftfreq(size)[None, :]
        cut = (scale * (2 ** o)) / size
        filt = np.exp(-(fx ** 2 + fy ** 2) / (2 * cut ** 2))
        layer = np.real(np.fft.ifft2(f * filt))
        layer = (layer - layer.mean()) / (layer.std() + 1e-9)
        out += layer * amp; tot += amp; amp *= 0.5
    out /= tot
    return (out - out.min()) / (out.max() - out.min())

def save_rgb(name, arr):
    arr = np.clip(arr, 0, 1)
    Image.fromarray((arr * 255).astype(np.uint8), "RGB").save(os.path.join(TEX, name + ".png"))

def save_normal(name, height, strength=2.0):
    gx = np.roll(height, -1, 1) - np.roll(height, 1, 1)
    gy = np.roll(height, -1, 0) - np.roll(height, 1, 0)
    nx = -gx * strength; ny = gy * strength; nz = np.ones_like(height)
    l = np.sqrt(nx * nx + ny * ny + nz * nz)
    n = np.stack([nx / l, ny / l, nz / l], -1) * 0.5 + 0.5
    save_rgb(name + "_n", n)

def colorize(base, v, var=0.15):
    return np.clip(np.array(base)[None, None, :] * (1 - var + 2 * var * v[..., None]), 0, 1)

# ---------------------------------------------------------------- asphalt
n1 = tile_noise(S, 40, 5, 1); n2 = tile_noise(S, 200, 2, 2)
speck = (rng.random((S, S)) > 0.93) * rng.random((S, S)) * 0.35
v = 0.55 * n1 + 0.25 * n2 + speck
asph = colorize([0.23, 0.23, 0.24], v, 0.35)
# cracks
img = Image.new("L", (S, S), 0); d = ImageDraw.Draw(img)
for _ in range(7):
    x, y = rng.integers(0, S, 2); pts = [(x, y)]
    for _ in range(25):
        x = (x + rng.integers(-14, 15)) % S; y = (y + rng.integers(-14, 15)) % S; pts.append((x, y))
    for p0, p1 in zip(pts, pts[1:]):
        if abs(p0[0] - p1[0]) < 40 and abs(p0[1] - p1[1]) < 40: d.line([p0, p1], fill=255, width=1)
cr = np.array(img) / 255.0
asph *= (1 - 0.5 * cr[..., None])
save_rgb("asphalt", asph); save_normal("asphalt", v * 0.6 - cr * 0.6, 3.0)

# ---------------------------------------------------------------- sidewalk (2x2 slabs per tile)
n = tile_noise(S, 30, 4, 3)
side = colorize([0.62, 0.61, 0.58], n, 0.12)
h = n * 0.3
grid = np.zeros((S, S))
for k in range(0, S, S // 2):
    grid[k:k + 3, :] = 1; grid[:, k:k + 3] = 1
side *= (1 - 0.45 * grid[..., None]); h -= grid * 0.8
stain = tile_noise(S, 6, 2, 4); side *= (0.85 + 0.15 * stain[..., None])
save_rgb("sidewalk", side); save_normal("sidewalk", h, 2.0)

# ---------------------------------------------------------------- concrete
n = tile_noise(S, 20, 5, 5); st = tile_noise(S, 4, 3, 6)
conc = colorize([0.56, 0.55, 0.53], 0.7 * n + 0.3 * st, 0.18)
for k in range(0, S, S // 4): conc[k:k + 2, :] *= 0.75   # form lines
save_rgb("concrete", conc); save_normal("concrete", n * 0.5, 1.5)

# ---------------------------------------------------------------- roof gravel
n = tile_noise(S, 90, 3, 7); sp = rng.random((S, S))
roof = colorize([0.3, 0.29, 0.28], 0.6 * n + 0.4 * sp, 0.3)
save_rgb("roof", roof)

# ---------------------------------------------------------------- grass
n = tile_noise(S, 60, 5, 8); bl = rng.random((S, S))
grass = colorize([0.24, 0.36, 0.16], 0.5 * n + 0.5 * bl, 0.3)
save_rgb("grass", grass); save_normal("grass", bl * 0.3, 1.5)

# ---------------------------------------------------------------- facades (tile = 8m x 8m: 2 floors x 2 window bays)
def facade(name, wall, wall_var, win_col, frame_col, style, seed):
    n = tile_noise(S, 30, 4, seed)
    a = colorize(wall, n, wall_var)
    h = n * 0.2
    em = np.zeros((S, S, 3))
    NEONS = [np.array(c) for c in ([0.25, 0.9, 1.0], [1.0, 0.25, 0.7], [0.75, 0.3, 1.0], [1.0, 0.75, 0.3], [1.0, 0.85, 0.6])]
    if style == "brick":
        bh = 8
        for y in range(0, S, bh):
            a[y:y + 1, :] *= 0.72; h[y:y + 1, :] -= 0.5
            off = 0 if (y // bh) % 2 == 0 else 12
            for x in range(off, S, 24):
                a[y:y + bh, x:x + 1] *= 0.75
        br = rng.random((S // bh + 1, S // 24 + 2))
        for y in range(0, S, bh):
            row = br[y // bh]
            for i, x in enumerate(range(0, S, 24)):
                a[y + 1:y + bh, x:x + 24] *= 0.9 + 0.18 * row[i]
    elif style == "panel":
        for k in range(0, S, S // 4): a[k:k + 2, :] *= 0.7; a[:, k:k + 2] *= 0.7; h[k:k + 2, :] -= 0.6; h[:, k:k + 2] -= 0.6
    # floor slab band
    for fl in range(2):
        y0 = fl * 256
        a[y0:y0 + 14, :] = a[y0:y0 + 14, :] * 0.8 + 0.06; h[y0:y0 + 14, :] += 0.6
        for bay in range(2):
            if style == "glass":
                x0, x1, wy0, wy1 = bay * 256 + 8, bay * 256 + 248, y0 + 30, y0 + 246
            else:
                x0, x1, wy0, wy1 = bay * 256 + 64, bay * 256 + 192, y0 + 70, y0 + 210
            yy = np.linspace(0, 1, wy1 - wy0)[:, None]
            xx = np.linspace(0, 1, x1 - x0)[None, :]
            lit = rng.random() < 0.55
            refl = 0.55 + 0.45 * np.clip(1.2 - yy * 1.1 + 0.25 * np.sin(xx * 3 + yy * 2), 0, 1)
            col = np.array(win_col)[None, None, :] * refl[..., None] * 0.6
            if lit:
                tint = NEONS[int(rng.integers(0, len(NEONS)))] if rng.random() < 0.45 else np.array([1.0, 0.82, 0.55])
                glow = (0.45 + 0.55 * np.clip(1.0 - np.abs(yy - 0.45) * 1.4, 0, 1)) * (0.8 + 0.2 * rng.random())
                col = col * 0.4 + tint[None, None, :] * 0.45
                em[wy0:wy1, x0:x1] = tint[None, None, :] * glow[..., None] * np.ones((1, x1 - x0, 1)) * 0.85
            a[wy0:wy1, x0:x1] = col
            h[wy0:wy1, x0:x1] = -0.8
            fw = 6
            a[wy0:wy0 + fw, x0:x1] = frame_col; a[wy1 - fw:wy1, x0:x1] = frame_col
            a[wy0:wy1, x0:x0 + fw] = frame_col; a[wy0:wy1, x1 - fw:x1] = frame_col
            mx = (x0 + x1) // 2; a[wy0:wy1, mx - 3:mx + 3] = frame_col
            for (ya, yb, xa, xb) in [(wy0, wy0 + fw, x0, x1), (wy1 - fw, wy1, x0, x1), (wy0, wy1, x0, x0 + fw), (wy0, wy1, x1 - fw, x1), (wy0, wy1, mx - 3, mx + 3)]:
                em[ya:yb, xa:xb] = 0
            if style != "glass":
                a[wy1:wy1 + 10, x0 - 8:x1 + 8] = np.array(wall) * 1.15; h[wy1:wy1 + 10, x0 - 8:x1 + 8] = 0.7
    grime = tile_noise(S, 3, 2, seed + 50)
    vert = np.linspace(0, 1, S)[:, None] * np.ones((1, S))
    a *= (0.82 + 0.18 * grime[..., None]) * (1 - 0.1 * (vert[..., None] % 0.5))
    # neon trim line along each floor slab on some facades
    if style in ("panel", "glass"):
        c = NEONS[seed % len(NEONS)]
        for fl in range(2):
            em[fl * 256 + 12:fl * 256 + 14, :] = c
            a[fl * 256 + 12:fl * 256 + 14, :] = c * 0.6
    a *= 0.62   # night: darker walls
    save_rgb(name, a); save_normal(name, h, 2.5)
    save_rgb(name + "_e", np.clip(em, 0, 1))

facade("facade_1", [0.50, 0.24, 0.18], 0.12, [0.25, 0.32, 0.38], [0.18, 0.17, 0.16], "brick", 11)
facade("facade_2", [0.55, 0.54, 0.52], 0.10, [0.22, 0.30, 0.36], [0.30, 0.30, 0.31], "panel", 12)
facade("facade_3", [0.30, 0.34, 0.38], 0.06, [0.28, 0.40, 0.50], [0.15, 0.16, 0.18], "glass", 13)
facade("facade_4", [0.66, 0.58, 0.45], 0.10, [0.24, 0.30, 0.33], [0.35, 0.30, 0.24], "plain", 14)
facade("facade_5", [0.36, 0.33, 0.31], 0.10, [0.20, 0.26, 0.30], [0.12, 0.12, 0.12], "brick", 15)

# ---------------------------------------------------------------- metal / car paint grime
n = tile_noise(256, 30, 4, 20)
Image.fromarray((np.clip(colorize([0.8, 0.8, 0.8], n, 0.12), 0, 1) * 255).astype(np.uint8)).save(os.path.join(TEX, "metal.png"))

# ---------------------------------------------------------------- gun surface detail (tiling, object-space triplanar)
G = 512
fine = tile_noise(G, 120, 3, 31)
coarse = tile_noise(G, 10, 2, 32)
scr = Image.new("L", (G, G), 0); dd = ImageDraw.Draw(scr)
for _ in range(90):
    x, y = rng.integers(0, G, 2); L = rng.integers(8, 60); ang = rng.uniform(0, math.pi)
    dd.line([(x, y), (x + math.cos(ang) * L, y + math.sin(ang) * L)], fill=int(rng.integers(90, 255)), width=1)
scr = np.array(scr.filter(ImageFilter.GaussianBlur(0.4))) / 255.0
gm = 0.86 + 0.08 * fine + 0.05 * coarse + 0.12 * scr
save_rgb("gun_metal", np.repeat(np.clip(gm, 0, 1)[..., None], 3, -1))
brushed = np.array(Image.fromarray((fine * 255).astype(np.uint8)).filter(ImageFilter.BoxBlur(0))) / 255.0
save_normal("gun_metal", fine * 0.25 - scr * 0.6 + coarse * 0.1, 2.0)
# stippled polymer: dense small bumps
st = np.zeros((G, G))
pts = rng.integers(0, G, (5000, 2))
for (x, y) in pts:
    st[y % G, x % G] = 1.0
st = np.array(Image.fromarray((st * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.6))) / 255.0
st = st / (st.max() + 1e-9)
save_normal("polymer", st * 1.0 + fine * 0.15, 3.0)
# wood grain (light grey so the material colour tints it)
yy, xx = np.mgrid[0:G, 0:G] / G
warp = tile_noise(G, 6, 3, 33)
grain = 0.5 + 0.5 * np.sin((yy * 38 + warp * 4.0) * 2 * math.pi)
wood = 0.68 + 0.22 * grain ** 3 + 0.1 * tile_noise(G, 80, 2, 34)
save_rgb("wood_grain", np.repeat(np.clip(wood, 0, 1)[..., None], 3, -1))

# ---------------------------------------------------------------- menu background (1920x1080): neon night skyline
from PIL import ImageFont
FONT_SIGN = "/usr/share/fonts/truetype/google-fonts/ofl/anton/Anton-Regular.ttf"
FONT_BLK = "/usr/share/fonts/truetype/google-fonts/ofl/archivoblack/ArchivoBlack-Regular.ttf"
def font(path, size):
    try: return ImageFont.truetype(path, size)
    except Exception: return ImageFont.load_default(size)
W, H = 1920, 1080
yy = np.linspace(0, 1, H)[:, None, None]
sky = np.array([0.03, 0.02, 0.07]) * (1 - yy) ** 1.5 + np.array([0.42, 0.08, 0.36]) * yy ** 2.2 + np.array([0.05, 0.10, 0.22]) * yy
bg = np.repeat(sky, W, axis=1)
img = Image.fromarray((np.clip(bg, 0, 1) * 255).astype(np.uint8))
glowl = Image.new("RGB", (W, H)); gd = ImageDraw.Draw(glowl)
d = ImageDraw.Draw(img)
NE = [(60, 230, 255), (255, 60, 180), (190, 80, 255), (255, 190, 70)]
for layer, (col, hmin, hmax, wmin, wmax) in enumerate([((28, 22, 44), 300, 720, 60, 160), ((16, 13, 28), 200, 560, 80, 220), ((7, 6, 12), 110, 380, 100, 260)]):
    x = -50
    while x < W:
        bw = int(rng.integers(wmin, wmax)); bh = int(rng.integers(hmin, hmax))
        d.rectangle([x, H - bh, x + bw, H], fill=col)
        if layer < 2:
            for wy in range(H - bh + 20, H - 20, 26):
                for wx in range(x + 10, x + bw - 10, 22):
                    if rng.random() < 0.18:
                        c = NE[int(rng.integers(0, 4))] if rng.random() < 0.4 else (230, 190, 120)
                        c = tuple(int(v * (0.55 if layer == 0 else 0.85)) for v in c)
                        d.rectangle([wx, wy, wx + 8, wy + 12], fill=c)
        if rng.random() < 0.45:
            c = NE[int(rng.integers(0, 4))]
            sx = x + bw // 2 - 10; sy = H - bh + 40
            gd.rectangle([sx, sy, sx + 20, sy + int(rng.integers(80, 220))], fill=c)
            d.rectangle([sx + 4, sy + 4, sx + 16, sy + 4 + int(rng.integers(60, 200))], fill=tuple(min(255, v + 60) for v in c))
        if rng.random() < 0.5:
            c = NE[int(rng.integers(0, 4))]
            gd.line([x, H - bh, x + bw, H - bh], fill=c, width=4); d.line([x, H - bh, x + bw, H - bh], fill=c, width=2)
        x += bw + int(rng.integers(0, 30))
# hover cars light trails
for k in range(9):
    y0 = int(rng.integers(120, 520)); c = NE[k % 4]
    x0 = int(rng.integers(0, W - 600)); L = int(rng.integers(200, 600))
    gd.line([x0, y0, x0 + L, y0 + int(rng.integers(-30, 30))], fill=c, width=3)
img = Image.blend(img, Image.fromarray(np.maximum(np.array(img), np.array(glowl.filter(ImageFilter.GaussianBlur(10))))), 0.9)
img = Image.fromarray(np.clip(np.array(img).astype(np.int32) + np.array(glowl.filter(ImageFilter.GaussianBlur(26))) // 2, 0, 255).astype(np.uint8))
img = img.filter(ImageFilter.GaussianBlur(0.6))
img.save(os.path.join(TEX, "menu_bg.png"))

# ---------------------------------------------------------------- holographic billboards (fictional brands)
ADS = [("NEO-COLA", "TASTE THE VOLTAGE", (255, 60, 160), "ring"),
       ("KAIJU NOODLE", "24H  //  SECTOR 9", (255, 190, 60), "bars"),
       ("AXIOM ARMS", "CHROME THAT KILLS", (60, 230, 255), "tri"),
       ("SYNAPSE+", "UPGRADE YOUR MIND", (190, 90, 255), "grid"),
       ("FUTURE FRONT", "ENLIST TODAY", (90, 255, 170), "chevron"),
       ("HOLO-DATE", "NEVER BE ALONE", (255, 90, 120), "ring")]
for i, (title, sub, col, motif) in enumerate(ADS):
    AW, AH = 512, 256
    im = Image.new("RGBA", (AW, AH), (0, 0, 0, 0)); dd = ImageDraw.Draw(im)
    dim = tuple(int(v * 0.35) for v in col)
    dd.rectangle([4, 4, AW - 5, AH - 5], outline=col + (255,), width=5)
    dd.rectangle([14, 14, AW - 15, AH - 15], outline=dim + (200,), width=2)
    if motif == "ring":
        for r in (40, 58): dd.ellipse([AW - 120 - r, AH // 2 - r, AW - 120 + r, AH // 2 + r], outline=col + (255,), width=6)
    elif motif == "bars":
        for k in range(6): dd.rectangle([AW - 200 + k * 28, 170 - k * 18, AW - 182 + k * 28, 200], fill=col + (230,))
    elif motif == "tri":
        dd.polygon([(AW - 120, 50), (AW - 50, 190), (AW - 190, 190)], outline=col + (255,), width=6)
    elif motif == "grid":
        for k in range(5):
            dd.line([AW - 200, 60 + k * 30, AW - 40, 60 + k * 30], fill=dim + (255,), width=2)
            dd.line([AW - 200 + k * 40, 60, AW - 200 + k * 40, 180], fill=dim + (255,), width=2)
        dd.ellipse([AW - 140, 100, AW - 100, 140], fill=col + (255,))
    else:
        for k in range(3): dd.line([AW - 190 + k * 45, 70, AW - 150 + k * 45, 128, AW - 190 + k * 45, 186], fill=col + (255,), width=10)
    fs = 80
    f1 = font(FONT_SIGN, fs)
    while fs > 30 and dd.textlength(title, font=f1) > AW - 250:
        fs -= 4; f1 = font(FONT_SIGN, fs)
    f2 = font(FONT_BLK, 22)
    dd.text((34, 40), title, font=f1, fill=(255, 255, 255, 255))
    dd.text((36, 180), sub, font=f2, fill=col + (255,))
    glow = im.filter(ImageFilter.GaussianBlur(6))
    out = Image.alpha_composite(glow, im)
    out.save(os.path.join(TEX, "holo_ad_%d.png" % i))

# ================================================================ SOUNDS
SR = 22050
def write_wav(name, x):
    x = np.clip(x, -1, 1)
    data = (x * 32000).astype(np.int16)
    with wave.open(os.path.join(SND, name + ".wav"), "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR); f.writeframes(data.tobytes())

def t_(dur): return np.arange(int(SR * dur)) / SR
def lp(x, a):
    y = np.zeros_like(x); acc = 0.0
    # simple one-pole lowpass (vectorised via lfilter-like recursion in chunks)
    for i in range(len(x)):
        acc += a * (x[i] - acc); y[i] = acc
    return y
def env(t, attack, decay): return np.minimum(t / max(attack, 1e-4), 1) * np.exp(-t / decay)
def noise(n): return rng.standard_normal(n)
def norm(x, peak=0.95): return x / (np.abs(x).max() + 1e-9) * peak

def gunshot(dur, crack_decay, body_freq, body_decay, tail_decay, lp_a, tail_amt=0.25, peak=0.95):
    t = t_(dur); n = noise(len(t))
    crack = n * env(t, 0.0005, crack_decay)
    body = np.sin(2 * np.pi * body_freq * t * (1 - 0.4 * t / dur)) * env(t, 0.001, body_decay) * 1.4
    tail = lp(n, lp_a) * env(t, 0.01, tail_decay) * tail_amt * 6
    return norm(crack + body + tail, peak)

write_wav("ar_shot", gunshot(0.6, 0.018, 95, 0.06, 0.22, 0.08))
write_wav("ak_shot", gunshot(0.65, 0.022, 80, 0.07, 0.25, 0.06))
write_wav("smg_shot", gunshot(0.4, 0.012, 140, 0.04, 0.14, 0.12))
write_wav("lmg_shot", gunshot(0.7, 0.022, 70, 0.08, 0.28, 0.06))
write_wav("dmr_shot", gunshot(1.0, 0.03, 60, 0.1, 0.4, 0.05, 0.35))
write_wav("sniper_shot", gunshot(1.6, 0.04, 45, 0.14, 0.7, 0.035, 0.45))
write_wav("shotgun_shot", gunshot(0.9, 0.035, 55, 0.12, 0.35, 0.04, 0.4))
write_wav("pistol_shot", gunshot(0.45, 0.014, 160, 0.04, 0.15, 0.1))
write_wav("magnum_shot", gunshot(0.8, 0.025, 75, 0.09, 0.32, 0.06, 0.35))
t = t_(0.3); write_wav("suppressed", norm(lp(noise(len(t)), 0.15) * env(t, 0.001, 0.03) + 0.4 * np.sin(2 * np.pi * 180 * t) * env(t, 0.001, 0.02), 0.6))

def click(freq, dur=0.04, amp=1.0):
    t = t_(dur); return (np.sin(2 * np.pi * freq * t) * 0.5 + noise(len(t)) * 0.5) * env(t, 0.0005, dur / 5) * amp
def place(buf, snd, at):
    i = int(at * SR); buf[i:i + len(snd)] += snd[:max(0, len(buf) - i)]
r = np.zeros(int(SR * 1.2))
place(r, click(900, 0.05), 0.05); place(r, lp(noise(int(SR * 0.15)), 0.2) * 0.4, 0.1)
place(r, click(600, 0.06, 1.2), 0.55); place(r, click(1400, 0.03), 0.6)
place(r, click(1100, 0.05), 0.95); place(r, click(700, 0.06), 1.02)
write_wav("reload", norm(r, 0.7))
write_wav("empty", norm(click(2200, 0.05), 0.5))
t = t_(0.08); write_wav("hitmarker", norm(np.sin(2 * np.pi * 2600 * t) * env(t, 0.0005, 0.015) + noise(len(t)) * env(t, 0.0005, 0.005) * 0.5, 0.6))
t = t_(0.35); write_wav("headshot", norm((np.sin(2 * np.pi * 3100 * t) + 0.5 * np.sin(2 * np.pi * 4650 * t)) * env(t, 0.0005, 0.07), 0.55))
t = t_(0.4); write_wav("kill", norm(np.sin(2 * np.pi * 1800 * t) * env(t, 0.0005, 0.03) + np.sin(2 * np.pi * 90 * t) * env(t, 0.002, 0.08) * 1.5, 0.7))
t = t_(2.2); n = noise(len(t))
write_wav("explosion", norm(lp(n, 0.03) * env(t, 0.003, 0.5) * 3 + n * env(t, 0.0005, 0.03) + np.sin(2 * np.pi * 40 * t) * env(t, 0.005, 0.3) * 2, 0.95))
t = t_(0.15); write_wav("footstep", norm(lp(noise(len(t)), 0.25) * env(t, 0.002, 0.03), 0.4))
t = t_(0.25); write_wav("whiz", norm(noise(len(t)) * np.sin(np.pi * t / 0.25) ** 2 * np.sin(2 * np.pi * (1200 - 2400 * t) * t), 0.4))
t = t_(0.3); write_wav("throw", norm(lp(noise(len(t)), 0.15) * np.sin(np.pi * t / 0.3), 0.4))
t = t_(0.06); write_wav("ui_move", norm(np.sin(2 * np.pi * 1300 * t) * env(t, 0.001, 0.012), 0.35))
t = t_(0.12); write_wav("ui_select", norm(np.sin(2 * np.pi * 900 * t) * env(t, 0.001, 0.03) + np.sin(2 * np.pi * 1800 * t) * env(t, 0.03, 0.03) * 0.6, 0.45))
lv = np.zeros(int(SR * 1.4))
for i, f in enumerate([523, 659, 784, 1046, 1318]):
    t = t_(0.6); place(lv, (np.sin(2 * np.pi * f * t) + 0.3 * np.sin(4 * np.pi * f * t)) * env(t, 0.002, 0.18), i * 0.12)
write_wav("levelup", norm(lv, 0.6))
# ambience loop: wind + distant hum; crossfade ends for a seamless loop
dur = 8.0; t = t_(dur); n = noise(len(t))
wind = lp(n, 0.01) * (0.6 + 0.4 * np.sin(2 * np.pi * t / dur * 2)) * 8
hum = np.sin(2 * np.pi * 55 * t) * 0.05 + lp(noise(len(t)), 0.002) * 3
amb = wind + hum
xf = int(SR * 1.0); fade = np.linspace(0, 1, xf)
amb[:xf] = amb[:xf] * fade + amb[-xf:] * (1 - fade); amb = amb[:-xf]
write_wav("ambience", norm(amb, 0.5))

t = t_(0.6); n = noise(len(t))
jet = lp(n, 0.35) * env(t, 0.02, 0.25) * 2 + lp(n, 0.05) * env(t, 0.01, 0.3) * 4 + np.sin(2 * np.pi * 70 * t) * env(t, 0.01, 0.2) * 0.4
write_wav("jet", norm(jet, 0.8))
with open(os.path.join(PACK, "datapack.json"), "w") as f:
    json.dump({"name": "Future Front Base Pack", "version": 2}, f, indent=1)
print("textures:", sorted(os.listdir(TEX)))
print("sounds:", sorted(os.listdir(SND)))
