"""Modern soldier model for bots: upper body posed holding a rifle, two legs (pivot at hip). Origin at feet, facing -Z."""
import math
import numpy as np
from meshkit import *
from gunsmith import extrude_z, side_x, rounded

MATERIALS["uniform"] = dict(color=(0.45, 0.45, 0.42), metal=0.0, rough=0.95)
MATERIALS["gear"] = dict(color=(0.32, 0.30, 0.24), metal=0.0, rough=0.9)
MATERIALS["visor"] = dict(color=(0.4, 0.9, 1.0), metal=0.0, rough=0.3, emissive=(0.4, 0.9, 1.0))
MATERIALS["skin"] = dict(color=(0.84, 0.66, 0.54), metal=0.0, rough=0.75)

def capsule(p0, p1, r, mat, m, segs=12):
    cyl_axis(p0, p1, r, mat, segs, m)
    for p in (p0, p1):
        sph = lathe([(-r, 0.0001)] + [(-r * math.cos(t), r * math.sin(t)) for t in np.linspace(0.3, math.pi - 0.3, 5)] + [(r, 0.0001)], mat, segs, 0, 0, None, caps=False)
        m.extend(sph, T_translate(*p))

def ellipsoid(c, r, sc, mat, m, segs=14):
    sph = lathe([(-r, 0.0001)] + [(-r * math.cos(t), r * math.sin(t)) for t in np.linspace(0.25, math.pi - 0.25, 7)] + [(r, 0.0001)], mat, segs, 0, 0, None, caps=False)
    m.extend(sph, chain(T_translate(*c), T_scale(*sc)))

def build():
    up = Mesh()
    # torso (uniform shirt) + plate carrier
    extrude_z(rounded([(-0.18, 0.92), (0.18, 0.92), (0.20, 1.30), (0.17, 1.46), (-0.17, 1.46), (-0.20, 1.30)], 0.05, 3), -0.11, 0.11, "uniform", 0.03, 40, up)
    extrude_z(rounded([(-0.19, 1.02), (0.19, 1.02), (0.20, 1.38), (-0.20, 1.38)], 0.03, 2), -0.145, 0.135, "gear", 0.02, 30, up)
    for x in (-0.12, -0.04, 0.04, 0.12):
        box(x, 1.10, -0.165, 0.07, 0.10, 0.05, "gear", 0.012, up)                 # mag pouches
    box(0, 1.24, -0.152, 0.30, 0.06, 0.02, "gear", 0.008, up)
    for sx in (-1, 1):
        box(sx * 0.12, 1.43, 0.0, 0.07, 0.04, 0.27, "gear", 0.01, up)            # shoulder straps
    box(0, 1.20, 0.19, 0.30, 0.34, 0.11, "gear", 0.03, up)                        # assault pack
    box(0, 0.94, 0.0, 0.40, 0.07, 0.26, "gear", 0.015, up)                        # belt
    capsule((0, 1.46, 0.0), (0, 1.54, 0.0), 0.055, "skin", up)                   # neck
    ellipsoid((0, 1.63, -0.005), 0.105, (0.92, 1.12, 1.0), "skin", up)          # head
    helm = lathe([(-0.012, 0.128)] + [(0.135 * math.sin(t), 0.126 * math.cos(t) + 0.0001) for t in np.linspace(0.0, math.pi / 2, 8)], "gear", 20, 0, 0, None, caps=False)
    up.extend(helm, chain(T_translate(0, 1.635, 0.005), T_rot("x", -math.pi / 2)))
    box(0, 1.69, -0.12, 0.05, 0.035, 0.03, "polymer", 0.006, up)                 # NVG mount
    # cyber visor wrapping the face + neon accent lines
    vis = lathe([(-0.022, 0.112), (0.022, 0.112)], "visor", 20, 0, 0, None, caps=False)
    up.extend(vis, chain(T_translate(0, 1.64, -0.004), T_rot("x", -math.pi / 2), T_scale(0.94, 1.0, 1.0)))
    box(0, 1.735, -0.03, 0.012, 0.006, 0.20, "visor", 0.002, up)                  # helmet crest strip
    box(0, 1.19, -0.153, 0.26, 0.012, 0.012, "visor", 0.003, up)                  # chest light bar
    for sx in (-1, 1):
        box(sx * 0.205, 1.42, 0.0, 0.012, 0.012, 0.10, "visor", 0.003, up)        # shoulder lights
    box(0, 1.33, 0.247, 0.20, 0.012, 0.004, "visor", 0.002, up)                   # pack status light
    box(0, 0.94, -0.131, 0.36, 0.010, 0.004, "visor", 0.002, up)                  # belt line
    # arms holding a rifle at the shoulder
    R_sh, R_el, R_h = (0.20, 1.40, 0.0), (0.26, 1.18, -0.12), (0.12, 1.24, -0.30)
    L_sh, L_el, L_h = (-0.20, 1.40, 0.0), (-0.20, 1.22, -0.28), (0.04, 1.29, -0.55)
    for a, b, r in [(R_sh, R_el, 0.058), (R_el, R_h, 0.048), (L_sh, L_el, 0.058), (L_el, L_h, 0.048)]:
        capsule(a, b, r, "uniform", up)
    for h in (R_h, L_h):
        ellipsoid(h, 0.045, (1.0, 1.0, 1.2), "polymer", up)
    for sh in (R_sh, L_sh):
        ellipsoid(sh, 0.075, (1.0, 0.9, 1.0), "gear", up)
    legs = {}
    for name, sx in [("leg_l", -1), ("leg_r", 1)]:
        lg = Mesh(); x = sx * 0.10
        capsule((x, 0.0, 0.0), (x, -0.42, -0.01), 0.078, "uniform", lg)
        capsule((x, -0.42, -0.01), (x, -0.80, 0.02), 0.062, "uniform", lg)
        box(x, -0.42, -0.07, 0.09, 0.11, 0.04, "polymer", 0.015, lg)             # knee pad
        box(x, -0.42, -0.092, 0.06, 0.010, 0.004, "visor", 0.002, lg)
        box(x, -0.85, -0.03, 0.11, 0.10, 0.27, "rubber", 0.02, lg)              # boot
        box(x, -0.88, -0.03, 0.115, 0.03, 0.28, "polymer", 0.008, lg)
        box(x + sx * 0.08, -0.15, 0.0, 0.05, 0.14, 0.12, "gear", 0.012, lg)      # thigh pocket
        legs[name] = lg
    return up, legs, R_h

if __name__ == "__main__":
    import sys
    up, legs, rh = build()
    full = Mesh(); full.extend(up)
    for lg in legs.values(): full.extend(lg, T_translate(0, 0.9, 0))
    render(full, "/tmp/prev/soldier.png", W=700, H=900, yaw=-140, pitch=8, fov=30)
    print(up.tri_count(), legs["leg_l"].tri_count())
