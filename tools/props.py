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
    "cardboard": dict(color=(0.55, 0.42, 0.27), metal=0.0, rough=0.95),
    "bag":       dict(color=(0.05, 0.05, 0.06), metal=0.1, rough=0.35),
    "bag_blue":  dict(color=(0.12, 0.2, 0.35), metal=0.1, rough=0.4),
    "paper":     dict(color=(0.82, 0.8, 0.74), metal=0.0, rough=0.9),
    "rust":      dict(color=(0.35, 0.17, 0.08), metal=0.5, rough=0.8),
    "rubble":    dict(color=(0.47, 0.46, 0.44), metal=0.0, rough=0.95),
    "brick":     dict(color=(0.46, 0.22, 0.16), metal=0.0, rough=0.95),
    "orange":    dict(color=(1.0, 0.36, 0.05), metal=0.0, rough=0.6),
    "reflect":   dict(color=(0.9, 0.9, 0.9), metal=0.4, rough=0.3),
    "wood":      dict(color=(0.5, 0.38, 0.24), metal=0.0, rough=0.9),
    "hull":      dict(color=(0.92, 0.93, 0.94), metal=0.2, rough=0.3),
    "hull_red":  dict(color=(0.62, 0.1, 0.1), metal=0.2, rough=0.4),
    "hull_blue": dict(color=(0.1, 0.22, 0.45), metal=0.2, rough=0.4),
    "teak":      dict(color=(0.55, 0.36, 0.2), metal=0.0, rough=0.7),
    "sail":      dict(color=(0.95, 0.94, 0.9), metal=0.0, rough=0.9),
    "canvas_r":  dict(color=(0.85, 0.2, 0.22), metal=0.0, rough=0.9),
    "canvas_y":  dict(color=(0.95, 0.75, 0.2), metal=0.0, rough=0.9),
    "canvas_t":  dict(color=(0.1, 0.6, 0.62), metal=0.0, rough=0.9),
    "canvas_g":  dict(color=(0.3, 0.38, 0.22), metal=0.0, rough=0.9),
    "bark":      dict(color=(0.33, 0.25, 0.17), metal=0.0, rough=1.0),
    "frond":     dict(color=(0.22, 0.48, 0.2), metal=0.0, rough=0.8),
    "rope":      dict(color=(0.75, 0.68, 0.5), metal=0.0, rough=0.9),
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


def signal_mast():
    """Mast-arm signal: corner pole with an arm over the road (-Z); heads face -X (oncoming traffic).
    Lenses are left dark - the game puts flashing amber lenses on them."""
    m = Mesh()
    vlathe([(0.0, 0.22), (0.25, 0.2), (0.3, 0.13), (6.0, 0.1), (6.05, 0.001)], "darkmetal", 14, 0, 0, m)
    cyl_axis((0, 5.75, 0), (0, 5.75, -6.2), 0.08, "darkmetal", 10, m)
    cyl_axis((0, 4.9, -0.05), (0, 5.72, -1.6), 0.04, "darkmetal", 8, m)     # brace
    for zh in (-5.6, -3.2):
        box(0, 5.2, zh, 0.3, 1.05, 0.36, "darkmetal", 0.03, m)
        box(-0.02, 5.2, zh, 0.36, 1.18, 0.52, "dark", 0.0, m)               # backplate
        for k in range(3):
            y = 5.55 - k * 0.34
            m.extend(lathe([(0.0, 0.135), (0.16, 0.135), (0.16, 0.12)], "darkmetal", 12, 0, 0, None, caps=False),
                     chain(T_translate(-0.16, y, zh), T_rot("y", -math.pi / 2)))      # visor
            box(-0.155, y, zh, 0.01, 0.22, 0.22, "dark", 0.0, m)
        cyl_axis((0, 5.75, zh), (0, 5.72, zh), 0.03, "darkmetal", 6, m)
    box(-0.06, 3.2, 0, 0.3, 0.5, 0.3, "darkmetal", 0.02, m)                 # pedestrian head on the pole
    box(-0.215, 3.2, 0, 0.01, 0.36, 0.22, "dark", 0.0, m)
    box(0, 5.95, -1.6, 0.03, 0.34, 1.7, "screen", 0.0, m)                  # street-name sign
    box(-0.12, 1.1, 0, 0.08, 0.2, 0.12, "darkmetal", 0.01, m)              # push button
    return m


def trash_bag():
    m = Mesh()
    vlathe([(0.0, 0.001), (0.04, 0.22), (0.22, 0.27), (0.42, 0.2), (0.5, 0.06), (0.56, 0.03), (0.6, 0.001)], "bag", 10, 0, 0, m)
    vlathe([(0.0, 0.001), (0.03, 0.18), (0.18, 0.22), (0.34, 0.16), (0.4, 0.04), (0.45, 0.001)], "bag", 9, 0.38, 0.12, m)
    return m


def cardboard():
    m = Mesh()
    box(0, 0.2, 0, 0.6, 0.4, 0.45, "cardboard", 0.01, m)
    m.extend(box(0, 0, 0, 0.6, 0.008, 0.22, "cardboard", 0.0), chain(T_translate(0, 0.42, 0.3), T_rot("x", 0.9)))
    m.extend(box(0, 0, 0, 0.6, 0.008, 0.22, "cardboard", 0.0), chain(T_translate(0, 0.43, -0.29), T_rot("x", -1.2)))
    box(0, 0.2, 0.226, 0.56, 0.05, 0.002, "dark", 0.0, m)
    box(0.9, 0.006, 0.1, 0.7, 0.012, 0.5, "cardboard", 0.0, m)           # flattened one beside it
    return m


def litter():
    """Cans, a bottle, cups and paper scraps in one small scatter (about 1.6 m across)."""
    m = Mesh()
    rnd = np.random.default_rng(7)
    for k in range(5):
        x, z, a = rnd.uniform(-0.7, 0.7), rnd.uniform(-0.7, 0.7), rnd.uniform(0, math.pi)
        mat = ["alu", "redpaint", "screen", "alu", "paint"][k]
        p = lathe([(-0.06, 0.032), (0.06, 0.032)], mat, 10, 0, 0, None)
        m.extend(p, chain(T_translate(x, 0.032, z), T_rot("y", a)))
    p = lathe([(-0.12, 0.038), (0.04, 0.038), (0.08, 0.014), (0.12, 0.014)], "glass", 10, 0, 0, None)
    m.extend(p, chain(T_translate(0.3, 0.038, -0.5), T_rot("y", 2.2)))
    for k in range(9):
        x, z, a = rnd.uniform(-0.8, 0.8), rnd.uniform(-0.8, 0.8), rnd.uniform(0, math.pi)
        sz = rnd.uniform(0.12, 0.3)
        m.extend(box(0, 0, 0, sz, 0.004, sz * 0.75, "paper" if k % 3 else "cardboard", 0.0), chain(T_translate(x, 0.004 + k * 0.001, z), T_rot("y", a), T_rot("x", rnd.uniform(-0.12, 0.12))))
    return m


def tire():
    m = Mesh()
    t = lathe([(-0.11, 0.2), (-0.11, 0.34), (0.11, 0.34), (0.11, 0.2), (-0.11, 0.2)], "rubber", 18, 0, 0, None, caps=False)
    m.extend(t, chain(T_translate(0, 0.11, 0), T_rot("x", math.pi / 2)))
    return m


def _chunks(m, rnd, n, spread, smin, smax, mats, y0=0.0, heap=0.0):
    for k in range(n):
        r = math.sqrt(rnd.uniform(0, 1)) * spread
        a = rnd.uniform(0, 2 * math.pi)
        sx, sy, sz = rnd.uniform(smin, smax), rnd.uniform(smin, smax) * 0.6, rnd.uniform(smin, smax)
        y = y0 + sy * 0.4 + heap * (1 - r / spread) * rnd.uniform(0.5, 1.0)
        mat = mats[k % len(mats)]
        m.extend(box(0, 0, 0, sx, sy, sz, mat, 0.01), chain(T_translate(r * math.cos(a), y, r * math.sin(a)),
                 T_rot("y", rnd.uniform(0, 3)), T_rot("x", rnd.uniform(-0.5, 0.5)), T_rot("z", rnd.uniform(-0.5, 0.5))))


def rubble_s():
    m = Mesh()
    _chunks(m, np.random.default_rng(3), 14, 1.1, 0.08, 0.3, ["rubble", "rubble", "brick", "concrete"])
    return m


def rubble_l():
    """Collapsed-masonry heap with slabs and bent rebar (about 4 m across, 1 m tall)."""
    m = Mesh()
    rnd = np.random.default_rng(11)
    _chunks(m, rnd, 30, 2.0, 0.25, 0.7, ["rubble", "concrete", "brick", "rubble"], heap=0.75)
    for k in range(3):
        a = k * 2.1 + 0.4
        m.extend(box(0, 0, 0, 1.6, 0.16, 1.0, "concrete", 0.02), chain(T_translate(math.cos(a) * 0.9, 0.35, math.sin(a) * 0.9),
                 T_rot("y", a), T_rot("z", 0.35 - k * 0.2)))
    for k in range(5):
        a = rnd.uniform(0, 2 * math.pi)
        x, z = math.cos(a) * rnd.uniform(0.2, 1.2), math.sin(a) * rnd.uniform(0.2, 1.2)
        cyl_axis((x, 0.4, z), (x + rnd.uniform(-0.6, 0.6), 1.3 + rnd.uniform(0, 0.5), z + rnd.uniform(-0.6, 0.6)), 0.014, "rust", 5, m)
    return m


def cone():
    m = Mesh()
    box(0, 0.015, 0, 0.36, 0.03, 0.36, "orange", 0.01, m)
    vlathe([(0.03, 0.13), (0.7, 0.025), (0.71, 0.001)], "orange", 14, 0, 0, m)
    vlathe([(0.3, 0.1), (0.42, 0.08)], "reflect", 14, 0, 0, m)
    return m


def pallet():
    m = Mesh()
    for k in range(5):
        box(0, 0.13, -0.5 + k * 0.25, 1.2, 0.02, 0.1, "wood", 0.002, m)
    for x in (-0.55, 0, 0.55):
        box(x, 0.06, 0, 0.1, 0.12, 1.1, "wood", 0.002, m)
    return m


def tree_pit():
    m = Mesh()
    box(0, 0.005, 0, 1.3, 0.01, 1.3, "darkmetal", 0.0, m)
    for k in range(6):
        box(0, 0.012, -0.5 + k * 0.2, 1.1, 0.006, 0.05, "dark", 0.0, m)
    return m


def dumpster():
    m = Mesh()
    extrude([(-0.9, 0.12), (0.9, 0.12), (1.0, 1.25), (-0.9, 1.35)], -1.0, 1.0, "hull_blue", 0.03, mesh=m)
    m.extend(box(0, 0, 0, 2.05, 0.06, 1.0, "darkmetal", 0.01), chain(T_translate(0, 1.38, -0.45), T_rot("x", 0.08)))
    m.extend(box(0, 0, 0, 2.05, 0.06, 0.95, "darkmetal", 0.01), chain(T_translate(0, 1.52, 0.35), T_rot("x", -0.5)))
    for x in (-0.8, 0.8):
        for z in (-0.7, 0.7):
            vcyl(x, 0, 0.12, z, 0.07, "rubber", 8, m)
    box(1.01, 0.9, 0, 0.04, 0.12, 1.2, "darkmetal", 0.0, m)
    box(-1.01, 0.7, 0, 0.02, 0.5, 0.8, "hazard", 0.0, m)
    return m


def newsbox():
    m = Mesh()
    box(0, 0.55, 0, 0.5, 0.75, 0.45, "bag_blue", 0.02, m)
    box(0, 0.62, -0.23, 0.38, 0.28, 0.01, "glass", 0.0, m)
    for x in (-0.2, 0.2):
        box(x, 0.09, 0, 0.04, 0.18, 0.4, "darkmetal", 0.0, m)
    return m


# ------------------------------------------------------------------ beach, sea and woods
def extrude_y(P, y0, y1, mat, bevel=0.01):
    """Prism from a plan outline P [(x, z)...] between heights y0..y1."""
    tmp = extrude([(z, x) for x, z in P], y0, y1, mat, bevel, 30)
    out = Mesh()
    for mt, chunks in tmp.parts.items():
        for V, N, I in chunks:
            V2 = V[:, [1, 0, 2]].copy(); N2 = N[:, [1, 0, 2]].copy()
            out.add(mt, V2, N2, fix_winding(V2, N2, I))
    return out


def _hull(m, L, B, D, mat, deck="teak"):
    """Boat hull along Z (bow at -Z): pointed bow, flat transom, flaring out toward the deck at y=D."""
    prof = [(-L * 0.5, 0.0), (-L * 0.36, 0.38), (-L * 0.18, 0.47), (0.0, 0.5), (L * 0.5, 0.46)]
    for k in range(4):
        y0, y1 = D * k / 4.0, D * (k + 1) / 4.0
        sc = 0.55 + 0.45 * ((k + 1) / 4.0) ** 0.7
        P = [(w * B * sc, z) for z, w in prof] + [(-w * B * sc, z) for z, w in prof[::-1]][1:]
        m.extend(extrude_y(P, y0, y1, mat, 0.0))
    P = [(w * B * 0.97, z) for z, w in prof] + [(-w * B * 0.97, z) for z, w in prof[::-1]][1:]
    m.extend(extrude_y(P, D, D + 0.05, deck, 0.0))


def boat_speed():
    m = Mesh()
    _hull(m, 7.0, 2.4, 0.9, "hull")
    box(0, 0.9 + 0.5, 0.2, 1.8, 0.9, 1.6, "hull", 0.05, m)
    box(0, 1.55, -0.62, 1.7, 0.6, 0.06, "cglass", 0.0, m)
    box(0, 0.4, 3.45, 0.5, 0.6, 0.4, "darkmetal", 0.03, m)                 # outboard
    box(0, 0.65, 0.0, 2.45, 0.08, 6.0, "hull_blue", 0.0, m)               # rub stripe
    return m


def boat_sail():
    m = Mesh()
    _hull(m, 9.0, 2.8, 1.0, "hull")
    box(0, 1.35, 1.2, 1.6, 0.6, 2.6, "hull", 0.05, m)
    vcyl(0, 1.0, 11.5, -0.6, 0.07, "alu", 8, m)
    cyl_axis((0, 2.4, -0.6), (0, 2.4, 3.4), 0.05, "alu", 8, m)            # boom
    extrude([(-0.55, 2.5), (3.3, 2.5), (-0.55, 11.0)], -0.015, 0.015, "sail", 0.0, mesh=m)
    extrude([(-0.65, 2.0), (-4.2, 1.15), (-0.65, 10.6)], -0.012, 0.012, "sail", 0.0, mesh=m)
    cyl_axis((0, 11.4, -0.6), (0, 1.2, -4.4), 0.012, "rope", 4, m)
    return m


def boat_fish():
    m = Mesh()
    _hull(m, 10.0, 3.4, 1.4, "hull_red")
    box(0, 2.4, 1.4, 2.2, 2.0, 2.6, "hull", 0.05, m)
    box(0, 2.9, -0.12, 2.0, 0.6, 0.05, "cglass", 0.0, m)
    box(0, 3.45, 1.4, 2.4, 0.1, 2.8, "hull_blue", 0.0, m)
    vcyl(0, 3.5, 6.5, 1.8, 0.06, "metal", 8, m)
    cyl_axis((0, 6.0, 1.8), (0, 3.0, -3.6), 0.04, "metal", 6, m)
    cyl_axis((0, 6.0, 1.8), (0, 2.2, 4.6), 0.03, "rope", 4, m)
    for z in (-2.6, 3.8):
        box(1.3, 1.7, z, 0.5, 0.5, 0.5, "orange", 0.02, m)                # floats
    return m


def buoy():
    m = Mesh()
    vlathe([(-0.6, 0.001), (-0.5, 0.55), (0.3, 0.55), (0.6, 0.2), (1.6, 0.05), (1.7, 0.001)], "redpaint", 12, 0, 0, m)
    vlathe([(1.6, 0.12), (1.85, 0.12), (1.9, 0.001)], "amber", 10, 0, 0, m)
    return m


def umbrella():
    m = Mesh()
    vcyl(0, 0, 2.4, 0, 0.03, "alu", 6, m)
    vlathe([(2.12, 1.45), (2.2, 1.4), (2.3, 0.9)], "canvas_r", 16, 0, 0, m)
    vlathe([(2.3, 0.9), (2.38, 0.45)], "sail", 16, 0, 0, m)
    vlathe([(2.38, 0.45), (2.48, 0.001)], "canvas_r", 16, 0, 0, m)
    vlathe([(2.1, 1.45), (2.12, 1.45)], "canvas_r", 16, 0, 0, m)
    return m


def lounger():
    m = Mesh()
    box(0, 0.3, 0.3, 0.7, 0.06, 1.2, "sail", 0.01, m)
    m.extend(box(0, 0, 0, 0.7, 0.06, 0.75, "sail", 0.01), chain(T_translate(0, 0.55, -0.55), T_rot("x", -0.7)))
    for x in (-0.3, 0.3):
        for z in (-0.4, 0.8):
            vcyl(x, 0, 0.3, z, 0.02, "alu", 5, m)
    return m


def lifeguard():
    m = Mesh()
    for x in (-1.1, 1.1):
        for z in (-1.1, 1.1):
            cyl_axis((x * 1.2, 0, z * 1.2), (x, 2.2, z), 0.08, "wood", 6, m)
    box(0, 2.25, 0, 2.6, 0.12, 2.6, "wood", 0.01, m)
    box(0, 3.25, 0.2, 2.2, 1.9, 1.8, "canvas_t", 0.03, m)
    box(0, 3.4, -0.72, 1.6, 0.7, 0.05, "cglass", 0.0, m)
    extrude([(-1.4, 4.2), (1.4, 4.2), (0, 4.9)], -1.4, 1.4, "canvas_r", 0.01, mesh=m)
    for k in range(6):
        box(0, 0.35 * k + 0.2, 1.75 + k * 0.12, 0.8, 0.05, 0.25, "wood", 0.0, m)   # ladder
    box(0.0, 4.95, 0, 0.05, 0.6, 0.05, "alu", 0.0, m)
    box(0.25, 5.15, 0, 0.5, 0.3, 0.02, "canvas_y", 0.0, m)
    return m


def beach_hut():
    m = Mesh()
    box(0, 1.3, 0, 3.0, 2.6, 2.6, "canvas_t", 0.03, m)
    extrude([(-1.6, 2.6), (1.6, 2.6), (0, 3.7)], -1.7, 1.7, "sail", 0.01, mesh=m)
    box(0, 1.1, -1.31, 1.0, 2.0, 0.04, "wood", 0.0, m)
    for k in range(5):
        box(0, 0.3 + k * 0.55, -1.315, 3.0, 0.05, 0.02, "sail", 0.0, m)
    box(0, 0.06, -2.0, 3.2, 0.12, 1.4, "wood", 0.0, m)
    return m


def palm():
    m = Mesh()
    pts = [(0, 0, 0)]
    for k in range(1, 9):
        t = k / 8.0
        pts.append((0.9 * t * t, 7.5 * t, 0.2 * t))
    for a, b in zip(pts[:-1], pts[1:]):
        cyl_axis(a, b, 0.22 - 0.1 * (a[1] / 7.5), "bark", 8, m)
    top = pts[-1]
    for k in range(9):
        ang = k * 2 * math.pi / 9
        dx, dz = math.cos(ang), math.sin(ang)
        prev = top
        for s in range(1, 5):
            t = s / 4.0
            p = (top[0] + dx * 3.2 * t, top[1] + 0.6 * t - 1.9 * t * t, top[2] + dz * 3.2 * t)
            w = 0.55 * (1.0 - t * 0.8)
            m.extend(box(0, 0, 0, w, 0.03, math.dist(prev, p) + 0.05, "frond"), chain(T_translate((prev[0] + p[0]) / 2, (prev[1] + p[1]) / 2, (prev[2] + p[2]) / 2),
                     T_rot("y", math.atan2(-(p[0] - prev[0]), -(p[2] - prev[2]))), T_rot("x", math.atan2(p[1] - prev[1], math.hypot(p[0] - prev[0], p[2] - prev[2])))))
            prev = p
    for k in range(4):
        vlathe([(0, 0.001), (0.13, 0.13), (0.26, 0.001)], "bark", 8, top[0] + 0.25 * math.cos(k * 1.6), top[2] + 0.25 * math.sin(k * 1.6), m, top[1] - 0.45)
    return m


def tent():
    m = Mesh()
    extrude([(-1.3, 0.0), (1.3, 0.0), (0.0, 1.5)], -1.6, 1.6, "canvas_g", 0.01, mesh=m)
    box(-1.61, 0.55, 0, 0.02, 1.0, 0.8, "dark", 0.0, m)
    for x in (-1.7, 1.7):
        vcyl(x, 0, 1.65, 0, 0.025, "wood", 5, m)
    return m


def log():
    m = Mesh()
    cyl_axis((-2.6, 0.32, 0), (2.6, 0.3, 0), 0.32, "bark", 10, m)
    m.extend(lathe([(0.0, 0.001), (0.0, 0.3)], "wood", 10, 0, 0, None), chain(T_translate(2.6, 0.3, 0), T_rot("y", math.pi / 2)))
    cyl_axis((0.6, 0.45, 0), (1.1, 1.0, 0.25), 0.06, "bark", 5, m)
    return m


def campfire():
    m = Mesh()
    for k in range(8):
        a = k * math.pi / 4
        box(math.cos(a) * 0.6, 0.1, math.sin(a) * 0.6, 0.3, 0.2, 0.25, "rubble", 0.02, m)
    for k in range(4):
        a = k * math.pi / 2 + 0.3
        cyl_axis((math.cos(a) * 0.4, 0.05, math.sin(a) * 0.4), (0, 0.45, 0), 0.06, "bark", 5, m)
    vlathe([(0.05, 0.25), (0.5, 0.001)], "amber", 8, 0, 0, m)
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
         "barrier": barrier, "signal_mast": signal_mast, "trash_bag": trash_bag, "cardboard": cardboard, "litter": litter,
         "tire": tire, "rubble_s": rubble_s, "rubble_l": rubble_l, "cone": cone, "pallet": pallet, "tree_pit": tree_pit, "newsbox": newsbox, "dumpster": dumpster,
         "boat_speed": boat_speed, "boat_sail": boat_sail, "boat_fish": boat_fish, "buoy": buoy, "umbrella": umbrella, "lounger": lounger,
         "lifeguard": lifeguard, "beach_hut": beach_hut, "palm": palm, "tent": tent, "log": log, "campfire": campfire, "ac_unit": ac_unit, "water_tank": water_tank, "antenna": antenna, "dish": dish, "vent": vent}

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
