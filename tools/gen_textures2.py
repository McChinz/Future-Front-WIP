#!/usr/bin/env python3
"""Second-generation world textures for Future Front, bundled into the APK (res://textures).

Facades: 1024px tiles covering 8 m x 8 m (2 floors x 2 window bays), with recessed frames, sills and lintels,
ambient occlusion in the reveals, rain streaks under the sills, and per-window interiors (blinds, curtains,
lit rooms, sky reflections, the odd AC unit). Also a darker asphalt with patch repairs and tyre wear,
and a paving / grass / dirt set for the ground shader.

Each texture gets an albedo, a normal map (_n) and, for facades, an emission map (_e) for lit windows.
"""
import os, sys, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = sys.argv[1] if len(sys.argv) > 1 else "textures"
os.makedirs(OUT, exist_ok=True)
F = 1024
rng = np.random.default_rng(42)


def tile_noise(size, scale, octaves=4, seed=0):
    r = np.random.default_rng(seed)
    out = np.zeros((size, size)); amp = 1.0; tot = 0.0
    fy = np.fft.fftfreq(size)[:, None]; fx = np.fft.fftfreq(size)[None, :]
    for o in range(octaves):
        f = np.fft.fft2(r.standard_normal((size, size)))
        cut = (scale * (2 ** o)) / size
        layer = np.real(np.fft.ifft2(f * np.exp(-(fx ** 2 + fy ** 2) / (2 * cut ** 2))))
        layer = (layer - layer.mean()) / (layer.std() + 1e-9)
        out += layer * amp; tot += amp; amp *= 0.5
    out /= tot
    return (out - out.min()) / (out.max() - out.min())


def save(name, arr):
    Image.fromarray((np.clip(arr, 0, 1) * 255).astype(np.uint8), "RGB").save(os.path.join(OUT, name + ".png"))


def save_normal(name, h, strength):
    gx = np.roll(h, -1, 1) - np.roll(h, 1, 1)
    gy = np.roll(h, -1, 0) - np.roll(h, 1, 0)
    nx = -gx * strength; ny = gy * strength; nz = np.ones_like(h)
    l = np.sqrt(nx * nx + ny * ny + nz * nz)
    save(name + "_n", np.stack([nx / l, ny / l, nz / l], -1) * 0.5 + 0.5)


def blur(a, r):
    import cv2
    k = int(r * 3) * 2 + 1
    return cv2.GaussianBlur(np.ascontiguousarray(a, dtype=np.float32), (k, k), r, borderType=cv2.BORDER_WRAP if False else cv2.BORDER_REFLECT)


def rect_mask(y0, y1, x0, x1, S=F):
    m = np.zeros((S, S)); m[max(y0, 0):y1, max(x0, 0):x1] = 1; return m


NEONS = [np.array(c) for c in ([0.25, 0.9, 1.0], [1.0, 0.25, 0.7], [0.75, 0.3, 1.0], [1.0, 0.75, 0.3])]
WARM = np.array([1.0, 0.80, 0.52]); COOL = np.array([0.75, 0.88, 1.0])


def window_interior(h, w, r):
    """Contents of one window pane: reflection, room, blinds or curtains. Returns albedo, emission, height."""
    yy = np.linspace(0, 1, h)[:, None] * np.ones((1, w)); xx = np.ones((h, 1)) * np.linspace(0, 1, w)[None, :]
    # sky reflection: bright at the top, a diagonal sheen, a dark reflected skyline at the bottom
    sky = np.array([0.42, 0.55, 0.68]) * (1.0 - 0.45 * yy)[..., None]
    sheen = np.clip(1.0 - np.abs((xx * 0.8 + yy * 0.6) - r.uniform(0.3, 1.1)) * 6.0, 0, 1) * 0.35
    cols = np.repeat(r.uniform(0.62, 0.9, int(w // 18) + 2), 18)[:w]      # blocky reflected skyline
    skyline = (yy > cols[None, :]).astype(float)
    refl = sky + sheen[..., None] - skyline[..., None] * 0.25
    room = np.array([0.08, 0.08, 0.09]) * np.ones((h, w, 3))
    em = np.zeros((h, w, 3))
    kind = r.random()
    lit = r.random() < 0.5
    tint = (NEONS[int(r.integers(0, len(NEONS)))] if r.random() < 0.35 else (WARM if r.random() < 0.75 else COOL))
    if kind < 0.3:      # blinds: horizontal slats, part-drawn
        down = r.uniform(0.25, 1.0)
        slats = (np.sin(yy * h / 7.0 * math.pi) * 0.5 + 0.5)
        bcol = np.array([0.72, 0.70, 0.64]) * (0.75 + 0.25 * slats)[..., None]
        m = (yy < down)[..., None]
        room = np.where(m, bcol, room)
        if lit:
            em += np.where(m, tint * 0.35 * slats[..., None], tint * 0.8)
    elif kind < 0.55:   # curtains, drawn to the sides
        cc = [np.array([0.55, 0.18, 0.16]), np.array([0.70, 0.62, 0.45]), np.array([0.25, 0.32, 0.45]), np.array([0.5, 0.5, 0.48])][int(r.integers(0, 4))]
        gap = r.uniform(0.1, 0.6)
        folds = 0.75 + 0.25 * np.sin(xx * w / 9.0)
        m = ((xx < 0.5 - gap / 2) | (xx > 0.5 + gap / 2))[..., None]
        room = np.where(m, cc * folds[..., None], room)
        if lit:
            em += np.where(m, tint * 0.25 * cc, tint * 0.9)
    else:               # open room: ceiling light falling off down the pane
        if lit:
            fall = np.clip(1.1 - yy * 0.9, 0, 1)
            room = room + tint * 0.25 * fall[..., None]
            em += tint * (0.55 + 0.45 * fall)[..., None]
            # furniture silhouette
            fh = r.uniform(0.55, 0.75)
            sil = (yy > fh) & (np.abs(xx - r.uniform(0.2, 0.8)) < r.uniform(0.1, 0.25))
            room[sil] *= 0.25; em[sil] *= 0.15
    mix = 0.65 if not lit else 0.25
    alb = room * (1 - mix) + refl * mix
    em *= 0.85 if lit else 0.0
    return alb, em, lit


def facade(name, wall, var, frame, style, seed, neon=None):
    r = np.random.default_rng(seed)
    n = tile_noise(F, 30, 5, seed); n2 = tile_noise(F, 6, 3, seed + 1)
    a = np.array(wall)[None, None, :] * (1 - var + 2 * var * (0.7 * n + 0.3 * n2))[..., None]
    h = n * 0.15
    em = np.zeros((F, F, 3))
    # ---- wall surface pattern
    if style in ("brick", "brick_dark"):
        bh, bw = 16, 48
        rows = np.arange(F) // bh
        mortar_y = (np.arange(F) % bh) < 2
        tone = r.random((F // bh + 1, F // bw + 2))
        for y in range(0, F, bh):
            off = 0 if (y // bh) % 2 == 0 else bw // 2
            row = tone[y // bh]
            for i, x in enumerate(range(-bw, F, bw)):
                xs = x + off
                a[y + 2:y + bh, max(xs + 2, 0):max(xs + bw, 0)] *= 0.86 + 0.26 * row[i % len(row)]
                if 0 <= xs < F:
                    a[y:y + bh, xs:xs + 2] = np.array(wall) * 0.55 + 0.12
                    h[y:y + bh, xs:xs + 2] -= 0.5
        a[mortar_y] = np.array(wall) * 0.55 + 0.12
        h[mortar_y] -= 0.5
    elif style == "panel":
        for k in range(0, F, F // 4):
            a[k:k + 3, :] *= 0.62; a[:, k:k + 3] *= 0.62; h[k:k + 3, :] -= 0.7; h[:, k:k + 3] -= 0.7
            for (yb, xb) in [(k + 18, j + 18) for j in range(0, F, F // 4)]:      # fixing bolts
                a[yb - 3:yb + 3, xb - 3:xb + 3] *= 0.6
    elif style == "tech":
        for k in range(0, F, F // 8):
            a[:, k:k + 2] *= 0.55; h[:, k:k + 2] -= 0.6
        for k in range(0, F, F // 4):
            a[k:k + 4, :] *= 0.45; h[k:k + 4, :] -= 0.8
        if neon is not None:
            for k in range(F // 8, F, F // 2):
                em[k:k + 3, :] = neon; a[k:k + 3, :] = neon * 0.55
    elif style == "stucco":
        a *= (0.9 + 0.1 * tile_noise(F, 90, 2, seed + 2))[..., None]
    elif style == "brutal":
        for k in range(0, F, F // 8):
            a[k:k + 2, :] *= 0.8                      # board-form lines
        holes = r.integers(0, F, (60, 2))
        for (y, x) in holes:
            a[y - 2:y + 2, x - 2:x + 2] *= 0.55
    elif style == "stone":
        for k in range(0, F, 64):
            a[k:k + 2, :] *= 0.72; h[k:k + 2, :] -= 0.4
            off = 0 if (k // 64) % 2 == 0 else 80
            for x in range(off, F, 160):
                a[k:k + 64, x:x + 2] *= 0.75
    # ---- floors: slab band, then two bays of windows
    ao = np.zeros((F, F))
    for fl in range(2):
        y0 = fl * 512
        slab = 28 if style != "glass" else 40
        sc = np.array(wall) * (0.72 if style != "glass" else 0.5) + 0.05
        a[y0:y0 + slab] = sc * (0.9 + 0.1 * n2[y0:y0 + slab, :, None])
        h[y0:y0 + slab] += 0.7
        a[y0 + slab:y0 + slab + 4] *= 0.6                       # shadow under the slab edge
        if style == "stone":                                    # cornice
            a[y0 + slab:y0 + slab + 12] = sc * 1.1; h[y0 + slab:y0 + slab + 12] += 0.9
        for bay in range(2):
            if style == "glass":
                x0, x1, wy0, wy1 = bay * 512 + 14, bay * 512 + 498, y0 + slab + 10, y0 + 500
            elif style == "brutal":
                x0, x1, wy0, wy1 = bay * 512 + 110, bay * 512 + 402, y0 + 150, y0 + 400
            elif style == "tech":
                x0, x1, wy0, wy1 = bay * 512 + 60, bay * 512 + 452, y0 + 130, y0 + 380
            else:
                x0, x1, wy0, wy1 = bay * 512 + 136, bay * 512 + 376, y0 + 140, y0 + 420
            panes = 2 if style != "glass" else 3
            alb, e, lit = window_interior(wy1 - wy0, x1 - x0, r)
            a[wy0:wy1, x0:x1] = alb
            em[wy0:wy1, x0:x1] = e
            h[wy0:wy1, x0:x1] = -1.0
            ao[wy0:wy1, x0:x1] = 1.0
            fw = 10 if style != "glass" else 8
            fc = np.array(frame)
            a[wy0:wy0 + fw, x0:x1] = fc; a[wy1 - fw:wy1, x0:x1] = fc
            a[wy0:wy1, x0:x0 + fw] = fc; a[wy0:wy1, x1 - fw:x1] = fc
            for p in range(1, panes):
                mx = x0 + (x1 - x0) * p // panes
                a[wy0:wy1, mx - 4:mx + 4] = fc; em[wy0:wy1, mx - 4:mx + 4] = 0
            if style not in ("glass",):
                tr = wy0 + int((wy1 - wy0) * 0.22)            # transom bar
                a[tr - 3:tr + 3, x0:x1] = fc; em[tr - 3:tr + 3, x0:x1] = 0
            for (ya, yb, xa, xb) in [(wy0, wy0 + fw, x0, x1), (wy1 - fw, wy1, x0, x1), (wy0, wy1, x0, x0 + fw), (wy0, wy1, x1 - fw, x1)]:
                em[ya:yb, xa:xb] = 0
                h[ya:yb, xa:xb] = -0.4
            if style in ("brick", "brick_dark", "stucco", "stone", "plain"):
                # stone sill + lintel, and rain streaks dripping off the sill ends
                a[wy1:wy1 + 16, x0 - 14:x1 + 14] = np.array(wall) * 0.6 + 0.3; h[wy1:wy1 + 16, x0 - 14:x1 + 14] = 0.9
                a[wy1 + 16:wy1 + 20, x0 - 14:x1 + 14] *= 0.6
                a[wy0 - 18:wy0, x0 - 10:x1 + 10] = np.array(wall) * 0.6 + 0.25; h[wy0 - 18:wy0, x0 - 10:x1 + 10] = 0.8
                streak = np.zeros((F, F))
                for xs in list(r.integers(x0 - 10, x1 + 10, 6)) + [x0 - 10, x1 + 10]:
                    L = int(r.integers(40, 200))
                    streak[wy1 + 20:min(wy1 + 20 + L, F), max(xs - 2, 0):xs + 2] = np.linspace(1, 0, min(L, F - wy1 - 20))[:, None]
                streak = blur(streak, 3.0)
                a *= (1 - 0.35 * streak)[..., None]
            if style == "stucco":               # louvred shutters either side
                for sx in (x0 - 70, x1 + 6):
                    sh = np.array([0.2, 0.32, 0.26]) if seed % 2 else np.array([0.45, 0.2, 0.15])
                    lv = 0.8 + 0.2 * np.sin(np.arange(wy1 - wy0) / 3.0)[:, None]
                    a[wy0:wy1, sx:sx + 64] = sh * lv[..., None]
                    a[wy0:wy1, sx:sx + 3] *= 0.5; a[wy0:wy1, sx + 61:sx + 64] *= 0.5
            if r.random() < 0.28 and style not in ("glass",):     # AC unit under the window
                ax = int(r.integers(x0, x1 - 130)); ay = wy1 + 24
                a[ay:ay + 80, ax:ax + 130] = np.array([0.62, 0.62, 0.6]) * (0.85 + 0.15 * np.sin(np.arange(130) / 2.0))[None, :, None]
                a[ay + 80:ay + 86, ax:ax + 130] *= 0.4; h[ay:ay + 80, ax:ax + 130] = 1.0
                drip = np.zeros((F, F)); drip[ay + 86:min(ay + 230, F), ax + 60:ax + 64] = 1
                a *= (1 - 0.3 * blur(drip, 2.5))[..., None]
    # ambient occlusion in the window reveals
    aom = blur(ao, 12.0)
    edge = np.clip((aom - ao * 0.85) * 3.0, 0, 1)
    a *= (1 - 0.35 * np.clip(edge - 0.0, 0, 1))[..., None]
    # overall grime: heavier towards the bottom of each floor, plus soot from the slab
    grime = tile_noise(F, 3, 3, seed + 50)
    vert = (np.arange(F) % 512 / 512.0)[:, None] * np.ones((1, F))
    a *= (0.80 + 0.2 * grime[..., None]) * (1 - 0.12 * vert[..., None])
    if neon is not None and style in ("panel", "glass", "brutal"):
        for fl in range(2):
            em[fl * 512 + 18:fl * 512 + 22, :] = neon
            a[fl * 512 + 18:fl * 512 + 22, :] = neon * 0.6
    a *= 0.62       # the material brightens by 1.5x in daylight
    save(name, a); save_normal(name, h, 2.2); save(name + "_e", np.clip(em, 0, 1))
    print("facade", name, style)


facade("facade_1", [0.52, 0.25, 0.18], 0.10, [0.16, 0.15, 0.14], "brick", 11)
facade("facade_2", [0.58, 0.57, 0.54], 0.08, [0.28, 0.28, 0.30], "panel", 12, NEONS[0])
facade("facade_3", [0.26, 0.30, 0.34], 0.05, [0.12, 0.13, 0.15], "glass", 13, NEONS[2])
facade("facade_4", [0.70, 0.62, 0.48], 0.08, [0.34, 0.29, 0.23], "stone", 14)
facade("facade_5", [0.34, 0.31, 0.30], 0.10, [0.10, 0.10, 0.10], "brick_dark", 15)
facade("facade_6", [0.60, 0.59, 0.56], 0.12, [0.20, 0.20, 0.21], "brutal", 16, NEONS[1])
facade("facade_7", [0.20, 0.21, 0.24], 0.06, [0.08, 0.09, 0.10], "tech", 17, NEONS[0])
facade("facade_8", [0.82, 0.74, 0.62], 0.06, [0.85, 0.82, 0.76], "stucco", 18)

# ---------------------------------------------------------------- asphalt: darker, patched, tyre-polished
S = 1024
n1 = tile_noise(S, 60, 5, 1); n2 = tile_noise(S, 8, 3, 2)
agg = rng.random((S, S)); agg = (agg > 0.86) * agg
v = 0.5 * n1 + 0.3 * n2 + 0.25 * agg
asph = np.array([0.31, 0.31, 0.32])[None, None, :] * (0.7 + 0.6 * v)[..., None]
hgt = v * 0.5
patch = np.zeros((S, S))
for _ in range(5):                                    # repair patches: darker, smoother rectangles
    x, y = rng.integers(0, S - 300, 2); w, hh = rng.integers(120, 300, 2)
    patch[y:y + hh, x:x + w] = 1
pb = blur(patch, 1.5)
asph = asph * (1 - 0.12 * pb[..., None])
edge = np.clip(blur(patch, 3) - blur(patch, 0.8), -1, 1)
asph *= (1 - 0.45 * np.abs(edge))[..., None]
img = Image.new("L", (S, S), 0); d = ImageDraw.Draw(img)
for _ in range(14):
    x, y = rng.integers(0, S, 2); pts = [(x, y)]
    for _ in range(30):
        x = (x + rng.integers(-22, 23)) % S; y = (y + rng.integers(-22, 23)) % S; pts.append((x, y))
    for p0, p1 in zip(pts, pts[1:]):
        if abs(p0[0] - p1[0]) < 60 and abs(p0[1] - p1[1]) < 60:
            d.line([p0, p1], fill=255, width=2)
cr = np.array(img.filter(ImageFilter.GaussianBlur(0.7))) / 255.0
asph *= (1 - 0.55 * cr[..., None])
wear = tile_noise(S, 2, 2, 9)
asph *= (0.88 + 0.24 * wear[..., None])
oil = blur((rng.random((S, S)) > 0.9994).astype(float), 18) * 60
asph *= (1 - 0.35 * np.clip(oil, 0, 1))[..., None]
save("asphalt", asph); save_normal("asphalt", hgt - cr * 0.8 - np.abs(edge) * 0.5, 3.0)
print("asphalt")

# ---------------------------------------------------------------- ground set for the terrain shader
S2 = 1024
# paving: 1 m concrete slabs with chipped joints, stains and moss in the cracks
n = tile_noise(S2, 40, 4, 21)
pav = np.array([0.55, 0.54, 0.51])[None, None, :] * (0.85 + 0.3 * n)[..., None]
ph = n * 0.3
slab = np.random.default_rng(3).random((8, 8))
for i in range(8):
    for j in range(8):
        pav[i * 128:(i + 1) * 128, j * 128:(j + 1) * 128] *= 0.9 + 0.18 * slab[i, j]
joint = np.zeros((S2, S2))
for k in range(0, S2, 128):
    joint[k:k + 4, :] = 1; joint[:, k:k + 4] = 1
moss = blur(joint, 2.0) * tile_noise(S2, 12, 2, 22)
pav *= (1 - 0.5 * joint)[..., None]
pav = pav * (1 - 0.5 * moss[..., None]) + np.array([0.20, 0.28, 0.12]) * 0.5 * moss[..., None]
stain = tile_noise(S2, 4, 3, 23)
pav *= (0.78 + 0.22 * stain[..., None])
save("ground_paving", pav); save_normal("ground_paving", ph - joint * 0.9, 2.5)
# grass: blades and clumps, some clover
g1 = tile_noise(S2, 140, 3, 31); g2 = tile_noise(S2, 14, 3, 32); bl = rng.random((S2, S2))
blades = blur(bl, 0.6)
gr = np.array([0.20, 0.33, 0.12])[None, None, :] * (0.65 + 0.45 * (0.4 * g1 + 0.3 * g2 + 0.3 * blades))[..., None]
dry = np.clip(tile_noise(S2, 5, 2, 33) * 1.6 - 0.8, 0, 1)
gr = gr * (1 - 0.45 * dry[..., None]) + np.array([0.45, 0.42, 0.22]) * 0.45 * dry[..., None]
save("ground_grass", gr); save_normal("ground_grass", blades * 0.5 + g2 * 0.3, 2.0)
# dirt: packed earth with pebbles
d1 = tile_noise(S2, 50, 5, 41); peb = rng.random((S2, S2)); peb = blur((peb > 0.995).astype(float), 1.2) * 5
dirt = np.array([0.38, 0.31, 0.23])[None, None, :] * (0.7 + 0.5 * d1)[..., None]
dirt = dirt * (1 - 0.3 * np.clip(peb, 0, 1)[..., None]) + np.array([0.6, 0.58, 0.55]) * 0.3 * np.clip(peb, 0, 1)[..., None]
save("ground_dirt", dirt); save_normal("ground_dirt", d1 * 0.5 + np.clip(peb, 0, 1) * 0.8, 2.5)
print("ground set")
