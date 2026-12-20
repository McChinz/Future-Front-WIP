"""City props for Future Front: cars, street lights, street furniture and rooftop equipment.
Origin at ground level, front faces -Z, units are metres. Written to models/props/props.glb, one node per prop.
'paint' surfaces are recoloured per instance in Godot (vertex colour)."""
import math, os, sys
import numpy as np
from meshkit import *
from gunsmith import extrude_z, rounded

MATERIALS.update({
    "paint":     dict(color=(0.8, 0.8, 0.8), metal=0.5, rough=0.35),
    "cglass":    dict(color=(0.05, 0.07, 0.10), metal=0.8, rough=0.08),
    "chrome":    dict(color=(0.7, 0.72, 0.75), metal=1.0, rough=0.2),
    "headlight": dict(color=(1.0, 0.97, 0.9), metal=0.0, rough=0.3, emissive=(1.0, 0.97, 0.9)),
    "tail":      dict(color=(1.0, 0.08, 0.12), metal=0.0, rough=0.3, emissive=(1.0, 0.08, 0.12)),
    "under":     dict(color=(1.0, 0.2, 0.7), metal=0.0, rough=0.4, emissive=(1.0, 0.2, 0.7)),
    "amber":     dict(color=(1.0, 0.6, 0.1), metal=0.0, rough=0.4, emissive=(1.0, 0.6, 0.1)),
    "green_l":   dict(color=(0.2, 1.0, 0.45), metal=0.0, rough=0.4, emissive=(0.2, 1.0, 0.45)),
    "screen":    dict(color=(0.25, 0.85, 1.0), metal=0.0, rough=0.3, emissive=(0.25, 0.85, 1.0)),
    "concrete":  dict(color=(0.42, 0.42, 0.43), metal=0.0, rough=0.9),
    "metal":     dict(color=(0.30, 0.31, 0.33), metal=0.7, rough=0.45),
    "darkmetal": dict(color=(0.10, 0.10, 0.12), metal=0.6, rough=0.5),
    "leaf":      dict(color=(0.16, 0.38, 0.22), metal=0.0, rough=0.9),
    "redpaint":  dict(color=(0.65, 0.08, 0.06), metal=0.2, rough=0.5),
    "hazard":    dict(color=(1.0, 0.75, 0.1), metal=0.0, rough=0.6, emissive=(0.6, 0.4, 0.0)),
})


def vcyl(x, y0, y1, z, r, mat, segs=14, m=None):
    cyl_axis((x, y0, z), (x, y1, z), r, mat, segs, m)


def vlathe(profile, mat, segs, x, z, m, y0=0.0):
    """Lathe around a vertical axis: profile [(y, r), ...]."""
    part = lathe(profile, mat, segs, 0, 0, None)
    m.extend(part, chain(T_translate(x, y0, z), T_rot("x", -math.pi / 2)))


def wheel(m, x, z, r=0.34, w=0.24, rim="chrome"):
    sx = 1 if x > 0 else -1
    lathe([(-w / 2, r * 0.78), (-w / 2, r), (w / 2, r), (w / 2, r * 0.78)], "rubber", 20, 0, 0, None)
    tyre = lathe([(-w / 2, r * 0.72), (-w / 2 + 0.02, r), (w / 2 - 0.02, r), (w / 2, r * 0.72)], "rubber", 20, 0, 0, None)
    m.extend(tyre, chain(T_translate(x, r, z), T_rot("y", math.pi / 2)))
    hub = lathe([(-w / 2 - 0.005, 0.02), (-w / 2 - 0.005, r * 0.7), (-w / 2 + 0.03, r * 0.72)], rim, 18, 0, 0, None)
    m.extend(hub, chain(T_translate(x, r, z), T_rot("y", math.pi / 2 if sx > 0 else -math.pi / 2)))
    ring = lathe([(-w / 2 - 0.008, r * 0.5), (-w / 2 - 0.008, r * 0.56)], "neon", 18, 0, 0, None)
    m.extend(ring, chain(T_translate(x, r, z), T_rot("y", math.pi / 2 if sx > 0 else -math.pi / 2)))


# ------------------------------------------------------------------ cars
def car_sedan():
    m = Mesh(); W = 0.96
    body = [(-2.30, 0.30), (2.25, 0.30), (2.32, 0.62), (2.20, 0.86), (1.55, 0.96), (-1.35, 0.88), (-2.18, 0.74), (-2.34, 0.52)]
    extrude(rounded(body, 0.06, 3), -W, W, "paint", 0.03, mesh=m)
    cab = [(-1.30, 0.86), (1.50, 0.94), (1.05, 1.36), (0.55, 1.42), (-0.35, 1.40)]
    extrude(rounded(cab, 0.05, 2), -W + 0.10, W - 0.10, "cglass", 0.02, mesh=m)
    extrude([(-0.25, 1.38), (0.95, 1.38), (0.95, 1.43), (-0.25, 1.43)], -W + 0.16, W - 0.16, "paint", 0.01, mesh=m)   # roof spine
    for sx in (-1, 1):
        box(sx * (W + 0.004), 0.62, 0.05, 0.006, 0.012, 3.6, "dark", 0.0, m)                    # door line
        box(sx * (W + 0.004), 0.75, -0.2, 0.006, 0.3, 0.008, "dark", 0.0, m)
        box(sx * (W + 0.004), 0.75, 0.75, 0.006, 0.3, 0.008, "dark", 0.0, m)
        box(sx * (W + 0.003), 0.36, 0.0, 0.006, 0.02, 3.2, "under", 0.0, m)                       # side skirt glow
        box(sx * (W + 0.06), 0.98, -0.9, 0.12, 0.06, 0.10, "paint", 0.01, m)                     # mirror
        wheel(m, sx * (W - 0.12), -1.45)
        wheel(m, sx * (W - 0.12), 1.40)
    box(0, 0.80, -2.30, 1.70, 0.035, 0.03, "headlight", 0.0, m)                                     # LED head bar
    box(0, 0.72, 2.31, 1.76, 0.05, 0.03, "tail", 0.0, m)                                            # full-width tail bar
    box(0, 0.45, -2.33, 1.2, 0.12, 0.04, "dark", 0.01, m)                                           # grille
    box(0, 0.26, 0, 1.5, 0.04, 3.6, "under", 0.0, m)                                                # underglow
    return m


def car_coupe():
    m = Mesh(); W = 0.98
    body = [(-2.20, 0.26), (2.15, 0.26), (2.24, 0.58), (2.0, 0.78), (1.0, 0.84), (-1.5, 0.74), (-2.24, 0.56)]
    extrude(rounded(body, 0.07, 3), -W, W, "paint", 0.03, mesh=m)
    cab = [(-1.05, 0.74), (1.35, 0.82), (0.75, 1.16), (0.05, 1.20)]
    extrude(rounded(cab, 0.06, 2), -W + 0.16, W - 0.16, "cglass", 0.02, mesh=m)
    extrude([(1.65, 0.80), (2.15, 0.80), (2.18, 0.96), (1.75, 0.96)], -W + 0.05, W - 0.05, "darkmetal", 0.01, mesh=m)   # spoiler
    for sx in (-1, 1):
        extrude_z([(sx * W, 0.30), (sx * (W + 0.05), 0.32), (sx * (W + 0.05), 0.62), (sx * W, 0.66)], -0.6, 1.0, "paint", 0.01, 18, m)
        box(sx * (W + 0.055), 0.47, 0.2, 0.006, 0.02, 1.5, "neon", 0.0, m)
        wheel(m, sx * (W - 0.12), -1.40, 0.33, 0.28)
        wheel(m, sx * (W - 0.12), 1.35, 0.35, 0.30)
    for sx in (-1, 1):
        box(sx * 0.62, 0.66, -2.22, 0.5, 0.03, 0.03, "headlight", 0.0, m)
        box(sx * 0.55, 0.66, 2.24, 0.62, 0.04, 0.03, "tail", 0.0, m)
    box(0, 0.22, 0, 1.6, 0.04, 3.4, "under", 0.0, m)
    return m


def car_van():
    """Boxy hover van: four glowing thruster pads instead of wheels."""
    m = Mesh(); W = 1.02
    body = [(-2.45, 0.55), (2.45, 0.55), (2.50, 2.05), (2.30, 2.20), (-1.55, 2.20), (-2.50, 1.30), (-2.55, 0.75)]
    extrude(rounded(body, 0.08, 3), -W, W, "paint", 0.04, mesh=m)
    extrude([(-2.48, 1.30), (-1.58, 2.12), (-1.2, 2.12), (-1.2, 1.25)], -W + 0.06, W - 0.06, "cglass", 0.01, mesh=m)   # windscreen
    for sx in (-1, 1):
        box(sx * (W + 0.004), 1.55, 0.6, 0.006, 0.42, 2.6, "cglass", 0.0, m)                      # side windows
        box(sx * (W + 0.004), 1.0, 0.0, 0.006, 0.04, 4.6, "neon", 0.0, m)
        for z in (-1.6, 1.6):
            vlathe([(0.0, 0.30), (0.12, 0.34), (0.22, 0.30)], "darkmetal", 16, sx * 0.7, z, m, 0.30)
            vlathe([(0.0, 0.001), (0.0, 0.24), (0.02, 0.24)], "under", 16, sx * 0.7, z, m, 0.28)
    box(0, 1.9, 2.52, 1.6, 0.06, 0.03, "tail", 0.0, m)
    box(0, 0.80, 2.52, 1.7, 0.05, 0.03, "tail", 0.0, m)
    box(0, 0.95, -2.57, 1.7, 0.05, 0.03, "headlight", 0.0, m)
    box(0, 2.26, 0.4, 1.0, 0.10, 1.6, "darkmetal", 0.02, m)                                       # roof unit
    box(0, 2.32, 0.4, 0.8, 0.02, 1.2, "amber", 0.0, m)
    return m


# ------------------------------------------------------------------ street furniture
def lamp():
    """Tall curved LED street light; the arm reaches toward -Z (the road)."""
    m = Mesh()
    vlathe([(0.0, 0.26), (0.30, 0.24), (0.34, 0.16), (0.5, 0.13)], "darkmetal", 16, 0, 0, m)        # plinth
    vlathe([(0.5, 0.11), (6.2, 0.075), (7.6, 0.065)], "metal", 14, 0, 0, m)                         # tapered pole
    box(0, 3.6, -0.072, 0.03, 5.4, 0.02, "neon", 0.0, m)                                             # light strip up the pole
    box(0, 2.4, -0.09, 0.36, 0.55, 0.04, "screen", 0.0, m)                                           # holo info plate
    box(0, 2.4, -0.075, 0.42, 0.61, 0.03, "darkmetal", 0.005, m)
    pts = [(0, 7.55, 0)] + [(0, 7.55 + 0.45 * math.sin(t * math.pi * 0.5), -2.0 * (1 - math.cos(t * math.pi * 0.5)) - 0.6 * t) for t in np.linspace(0.15, 1, 6)]
    for a, b in zip(pts[:-1], pts[1:]):
        cyl_axis(a, b, 0.055, "metal", 10, m)
    hx, hy, hz = pts[-1]
    box(0, hy - 0.02, hz - 0.9, 0.34, 0.12, 2.0, "darkmetal", 0.03, m)                              # LED head
    box(0, hy - 0.085, hz - 0.9, 0.24, 0.02, 1.8, "headlight", 0.0, m)
    box(0, hy + 0.045, hz - 0.9, 0.06, 0.02, 1.9, "neon", 0.0, m)
    return m


def bench():
    m = Mesh()
    for x in (-0.8, 0.8):
        extrude([(-0.25, 0.0), (0.25, 0.0), (0.22, 0.45), (0.30, 0.85), (0.24, 0.87), (0.14, 0.48), (-0.25, 0.48)], x - 0.04, x + 0.04, "darkmetal", 0.01, mesh=m)
    for k in range(4):
        box(0, 0.47, -0.2 + k * 0.105, 1.9, 0.035, 0.08, "metal", 0.008, m)
    for k in range(3):
        box(0, 0.6 + k * 0.1, 0.22 + k * 0.025, 1.9, 0.07, 0.025, "metal", 0.008, m)
    box(0, 0.44, -0.24, 1.7, 0.012, 0.01, "neon", 0.0, m)
    return m


def trash_bin():
    m = Mesh()
    vlathe([(0.0, 0.26), (0.9, 0.28), (0.95, 0.30), (1.0, 0.25)], "darkmetal", 16, 0, 0, m)
    vlathe([(0.74, 0.285), (0.78, 0.285)], "neon", 16, 0, 0, m)
    box(0, 0.98, -0.24, 0.3, 0.06, 0.06, "dark", 0.0, m)
    return m


def vending():
    m = Mesh()
    box(0, 1.0, 0, 1.0, 2.0, 0.8, "darkmetal", 0.04, m)
    box(0, 1.25, -0.405, 0.64, 1.3, 0.02, "screen", 0.0, m)                                          # lit display window
    for r in range(4):
        for c in range(3):
            box(-0.2 + c * 0.2, 0.75 + r * 0.32, -0.42, 0.14, 0.2, 0.02, "dark", 0.0, m)           # product slots
    box(0.38, 1.2, -0.405, 0.1, 0.5, 0.02, "amber", 0.0, m)                                        # keypad
    box(0, 1.98, -0.405, 0.9, 0.12, 0.02, "under", 0.0, m)                                         # logo strip
    box(0, 0.25, -0.41, 0.6, 0.18, 0.02, "dark", 0.0, m)                                           # pickup tray
    return m


def kiosk():
    """Holo information pylon."""
    m = Mesh()
    extrude_z([(-0.3, 0.0), (0.3, 0.0), (0.22, 2.4), (-0.22, 2.4)], -0.18, 0.18, "darkmetal", 0.02, 18, m)
    box(0, 1.5, -0.19, 0.34, 0.9, 0.01, "screen", 0.0, m)
    box(0, 2.38, 0, 0.5, 0.04, 0.4, "neon", 0.0, m)
    vlathe([(2.45, 0.02), (2.5, 0.18), (2.52, 0.2)], "screen", 16, 0, 0, m)
    return m


def bollard():
    m = Mesh()
    vlathe([(0.0, 0.11), (0.85, 0.10), (0.92, 0.06), (0.95, 0.001)], "metal", 12, 0, 0, m)
    vlathe([(0.70, 0.105), (0.76, 0.105)], "neon", 12, 0, 0, m)
    return m


def planter():
    m = Mesh()
    box(0, 0.35, 0, 1.6, 0.7, 1.6, "concrete", 0.03, m)
    box(0, 0.71, 0, 1.4, 0.02, 1.4, "dark", 0.0, m)
    for sx in (-1, 1):
        box(sx * 0.805, 0.6, 0, 0.01, 0.02, 1.4, "neon", 0.0, m)
    vcyl(0, 0.7, 2.0, 0, 0.07, "wood", 8, m)
    for k, (dx, dz, r, y) in enumerate([(0, 0, 0.75, 2.5), (0.3, 0.2, 0.55, 2.2), (-0.3, -0.2, 0.55, 2.3), (0.1, -0.3, 0.5, 2.8)]):
        sph = lathe([(-r, 0.001)] + [(-r * math.cos(t), r * math.sin(t)) for t in np.linspace(0.3, math.pi - 0.3, 5)] + [(r, 0.001)], "leaf", 10, 0, 0, None, caps=False)
        m.extend(sph, T_translate(dx, y, dz))
    return m


def hydrant():
    m = Mesh()
    vlathe([(0.0, 0.14), (0.08, 0.12), (0.1, 0.10), (0.62, 0.10), (0.68, 0.12), (0.72, 0.09), (0.82, 0.05), (0.84, 0.001)], "redpaint", 14, 0, 0, m)
    for sx in (-1, 1):
        cyl_axis((sx * 0.08, 0.45, 0), (sx * 0.17, 0.45, 0), 0.045, "redpaint", 10, m)
    cyl_axis((0, 0.45, -0.08), (0, 0.45, -0.16), 0.055, "redpaint", 10, m)
    return m


def signal():
    """Traffic signal: corner post with an arm over the road (-Z), three-light heads and a holo street sign."""
    m = Mesh()
    vcyl(0, 0, 5.6, 0, 0.1, "darkmetal", 12, m)
    cyl_axis((0, 5.4, 0), (0, 5.4, -5.0), 0.07, "darkmetal", 10, m)
    for zh, y in ((-4.6, 5.0), (-2.4, 5.0), (0.0, 3.0)):
        box(0, y, zh - 0.0, 0.34, 1.0, 0.3, "darkmetal", 0.03, m)
        for k, mat in enumerate(["tail", "amber", "green_l"]):
            lathe([(-0.02, 0.0), (-0.02, 0.1)], mat if k != 1 else "dark", 12, 0, 0, None)
            disc_m = lathe([(0, 0.001), (0, 0.1)], mat if k == 2 else "dark", 12, 0, 0, None)
            m.extend(disc_m, T_translate(0, y + 0.3 - k * 0.3, zh - 0.155))
            m.extend(lathe([(0.0, 0.12), (-0.12, 0.12)], "darkmetal", 12, 0, 0, None, caps=False), T_translate(0, y + 0.3 - k * 0.3, zh - 0.155))
    box(0, 4.6, -1.2, 0.04, 0.3, 1.6, "screen", 0.0, m)                                            # street-name holo sign
    box(0, 2.0, -0.12, 0.2, 0.3, 0.06, "darkmetal", 0.01, m)                                     # crossing button box
    return m


def barrier():
    m = Mesh()
    extrude([(-0.32, 0.0), (0.32, 0.0), (0.24, 0.18), (0.10, 0.36), (0.08, 0.82), (-0.08, 0.82), (-0.10, 0.36), (-0.24, 0.18)], -1.6, 1.6, "concrete", 0.02, mesh=m)
    for k in range(5):
        box(-1.2 + k * 0.6, 0.6, -0.096, 0.28, 0.08, 0.01, "hazard", 0.0, m)
        box(-1.2 + k * 0.6, 0.6, 0.096, 0.28, 0.08, 0.01, "hazard", 0.0, m)
    box(0, 0.83, 0, 3.0, 0.012, 0.05, "neon", 0.0, m)
    return m


# ------------------------------------------------------------------ rooftop / wall equipment
def ac_unit():
    m = Mesh()
    box(0, 0.6, 0, 1.4, 1.2, 1.0, "metal", 0.03, m)
    for sx in (-0.35, 0.35):
        fan = lathe([(0.0, 0.0), (0.0, 0.3), (0.02, 0.32)], "dark", 18, 0, 0, None)
        m.extend(fan, chain(T_translate(sx, 1.205, 0), T_rot("x", -math.pi / 2)))
        for k in range(3):
            a = k * math.pi / 3
            box(sx, 1.21, 0, 0.56 * abs(math.cos(a)) + 0.03, 0.01, 0.56 * abs(math.sin(a)) + 0.03, "metal", 0.0, m)
    for k in range(8):
        box(0, 0.2 + k * 0.11, -0.505, 1.25, 0.03, 0.01, "dark", 0.0, m)
    box(0.6, 0.15, -0.505, 0.1, 0.06, 0.01, "green_l", 0.0, m)
    return m


def water_tank():
    m = Mesh()
    for sx in (-1, 1):
        for sz in (-1, 1):
            vcyl(sx * 0.9, 0, 1.6, sz * 0.9, 0.06, "darkmetal", 8, m)
    box(0, 1.62, 0, 2.2, 0.08, 2.2, "darkmetal", 0.01, m)
    vlathe([(1.66, 1.2), (3.6, 1.2), (4.2, 0.4), (4.3, 0.001)], "metal", 20, 0, 0, m)
    for y in (2.2, 3.0):
        vlathe([(y, 1.215), (y + 0.06, 1.215)], "darkmetal", 20, 0, 0, m)
    vlathe([(2.6, 1.22), (2.66, 1.22)], "neon", 20, 0, 0, m)
    return m


def antenna():
    m = Mesh()
    box(0, 0.15, 0, 0.8, 0.3, 0.8, "concrete", 0.02, m)
    vcyl(0, 0.3, 7.5, 0, 0.06, "metal", 8, m)
    for k, y in enumerate((2.5, 4.0, 5.3, 6.4)):
        w = 1.6 - k * 0.3
        cyl_axis((-w / 2, y, 0), (w / 2, y, 0), 0.025, "metal", 6, m)
        cyl_axis((0, y, -w / 2), (0, y, w / 2), 0.025, "metal", 6, m)
    vlathe([(7.5, 0.001), (7.55, 0.09), (7.7, 0.09), (7.75, 0.001)], "tail", 10, 0, 0, m)
    return m


def dish():
    m = Mesh()
    box(0, 0.2, 0, 0.7, 0.4, 0.7, "metal", 0.02, m)
    vcyl(0, 0.4, 1.3, 0, 0.07, "darkmetal", 8, m)
    d = lathe([(0.0, 0.001), (0.05, 0.3), (0.16, 0.6), (0.20, 0.7)], "alu", 24, 0, 0, None)
    m.extend(d, chain(T_translate(0, 1.5, 0), T_rot("x", 0.7)))
    cyl_axis((0, 1.5, 0), (0, 1.95, -0.45), 0.02, "darkmetal", 6, m)
    return m


def vent():
    m = Mesh()
    box(0, 0.4, 0, 1.0, 0.8, 1.0, "metal", 0.02, m)
    vlathe([(0.8, 0.3), (1.3, 0.3), (1.4, 0.4), (1.45, 0.001)], "metal", 14, 0, 0, m)
    for k in range(5):
        box(0, 0.15 + k * 0.13, -0.505, 0.8, 0.04, 0.01, "dark", 0.0, m)
    return m


PROPS = {"car_sedan": car_sedan, "car_coupe": car_coupe, "car_van": car_van, "lamp": lamp, "bench": bench, "bin": trash_bin,
         "vending": vending, "kiosk": kiosk, "bollard": bollard, "planter": planter, "hydrant": hydrant, "signal": signal,
         "barrier": barrier, "ac_unit": ac_unit, "water_tank": water_tank, "antenna": antenna, "dish": dish, "vent": vent}

if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "models"
    prev = sys.argv[2] if len(sys.argv) > 2 else None
    nodes = []
    for name, fn in PROPS.items():
        mesh = fn()
        nodes.append(dict(name=name, mesh=mesh))
        print(name, mesh.tri_count())
        if prev:
            os.makedirs(prev, exist_ok=True)
            render(mesh, os.path.join(prev, name + ".png"), W=600, H=450, yaw=-140, pitch=14, fov=35)
    os.makedirs(os.path.join(out, "props"), exist_ok=True)
    write_glb(os.path.join(out, "props", "props.glb"), nodes)
