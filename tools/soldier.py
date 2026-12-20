"""Cyber exosuit soldier model for bots: upper body posed holding a rifle, two legs (pivot at hip). Origin at feet, facing -Z."""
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

def facet_plate(m, P_xy, z0, z1, mat, bevel=0.012):
    extrude_z(P_xy, z0, z1, mat, bevel, 18, m)


def build():
    """Cyber exosuit trooper: enclosed helmet with a glowing visor, angular plate armour,
    power core and pack, exo struts on the limbs. 'uniform' = team colour, 'gear' = armour tint."""
    up = Mesh()
    # undersuit torso + angular chest plate + segmented abdomen
    extrude_z(rounded([(-0.17, 0.92), (0.17, 0.92), (0.19, 1.30), (0.16, 1.46), (-0.16, 1.46), (-0.19, 1.30)], 0.05, 3), -0.11, 0.11, "uniform", 0.03, 40, up)
    facet_plate(up, [(-0.20, 1.16), (0.20, 1.16), (0.23, 1.30), (0.16, 1.44), (-0.16, 1.44), (-0.23, 1.30)], -0.155, -0.02, "gear", 0.02)
    facet_plate(up, [(-0.21, 1.14), (0.21, 1.14), (0.22, 1.40), (-0.22, 1.40)], 0.02, 0.14, "gear", 0.02)        # back plate
    for k in range(3):                                                                                              # abdomen segments
        y = 1.10 - k * 0.055
        box(0, y, -0.128, 0.26 - k * 0.02, 0.045, 0.03, "gear", 0.01, up)
        box(0, y - 0.024, -0.142, 0.20 - k * 0.02, 0.006, 0.004, "visor", 0.001, up)
    # glowing power core in the chest
    cyl_axis((0, 1.32, -0.158), (0, 1.32, -0.170), 0.040, "polymer", 18, up)
    cyl_axis((0, 1.32, -0.170), (0, 1.32, -0.176), 0.028, "visor", 18, up)
    for sx in (-1, 1):
        box(sx * 0.11, 1.36, -0.160, 0.10, 0.010, 0.008, "visor", 0.002, up)                 # chest light lines
        box(sx * 0.165, 1.27, -0.150, 0.010, 0.10, 0.008, "visor", 0.002, up)
    # power pack: two glowing cells + spine
    box(0, 1.22, 0.20, 0.26, 0.30, 0.09, "polymer", 0.025, up)
    for sx in (-1, 1):
        cyl_axis((sx * 0.07, 1.08, 0.255), (sx * 0.07, 1.36, 0.255), 0.032, "steel", 14, up)
        box(sx * 0.07, 1.22, 0.288, 0.016, 0.22, 0.006, "visor", 0.002, up)
    for k in range(6):
        box(0, 0.98 + k * 0.08, 0.135, 0.05, 0.035, 0.03, "steel", 0.006, up)                # exo spine
    box(0, 0.94, 0.0, 0.40, 0.07, 0.26, "polymer", 0.015, up)                                   # belt
    box(0, 0.94, -0.131, 0.36, 0.010, 0.004, "visor", 0.002, up)
    # collar + enclosed angular helmet
    cyl_axis((0, 1.44, 0.0), (0, 1.53, 0.0), 0.075, "polymer", 14, up)
    ellipsoid((0, 1.635, 0.0), 0.118, (0.95, 1.05, 1.08), "gear", up, 16)
    facet_plate(up, [(-0.105, 1.555), (0.105, 1.555), (0.118, 1.62), (0.09, 1.70), (-0.09, 1.70), (-0.118, 1.62)], -0.14, -0.06, "gear", 0.015)  # faceplate
    facet_plate(up, [(-0.11, 1.615), (0.11, 1.615), (0.105, 1.655), (-0.105, 1.655)], -0.152, -0.10, "visor", 0.006)  # visor band
    box(0, 1.585, -0.146, 0.012, 0.035, 0.012, "visor", 0.002, up)                              # chin slit
    for sx in (-1, 1):
        box(sx * 0.122, 1.63, -0.01, 0.03, 0.07, 0.08, "polymer", 0.01, up)                     # ear modules
        box(sx * 0.138, 1.63, -0.01, 0.004, 0.04, 0.05, "visor", 0.001, up)
    cyl_axis((-0.13, 1.66, 0.02), (-0.13, 1.82, 0.04), 0.004, "steel", 6, up)                   # antenna
    facet_plate(up, [(-0.012, 1.70), (0.012, 1.70), (0.008, 1.765), (-0.008, 1.765)], -0.06, 0.10, "gear", 0.004)  # crest fin
    box(0, 1.762, 0.02, 0.006, 0.004, 0.14, "visor", 0.001, up)
    # arms: undersuit + forearm armour + gloves, angular pauldrons with light strips
    R_sh, R_el, R_h = (0.20, 1.40, 0.0), (0.26, 1.18, -0.12), (0.12, 1.24, -0.30)
    L_sh, L_el, L_h = (-0.20, 1.40, 0.0), (-0.20, 1.22, -0.28), (0.04, 1.29, -0.55)
    for a, b, r in [(R_sh, R_el, 0.052), (R_el, R_h, 0.044), (L_sh, L_el, 0.052), (L_el, L_h, 0.044)]:
        capsule(a, b, r, "uniform", up)
    for a, b in [(R_el, R_h), (L_el, L_h)]:
        a, b = np.array(a), np.array(b)
        p0 = a + (b - a) * 0.15; p1 = a + (b - a) * 0.8
        cyl_axis(tuple(p0), tuple(p1), 0.056, "gear", 8, up)                                   # forearm plate
        cyl_axis(tuple(p0 + (p1 - p0) * 0.45), tuple(p0 + (p1 - p0) * 0.55), 0.059, "visor", 8, up)
    for h in (R_h, L_h):
        ellipsoid(h, 0.046, (1.0, 1.0, 1.2), "polymer", up)
    for sx, sh in [(1, R_sh), (-1, L_sh)]:
        x, y, z = sh
        facet_plate(up, [(x - sx * 0.02, y + 0.07), (x + sx * 0.09, y + 0.04), (x + sx * 0.10, y - 0.05), (x + sx * 0.02, y - 0.07)],
                    z - 0.09, z + 0.09, "gear", 0.015)
        box(x + sx * 0.098, y - 0.005, z, 0.006, 0.010, 0.16, "visor", 0.002, up)
    legs = {}
    for name, sx in [("leg_l", -1), ("leg_r", 1)]:
        lg = Mesh(); x = sx * 0.10
        capsule((x, 0.0, 0.0), (x, -0.42, -0.01), 0.074, "uniform", lg)
        capsule((x, -0.42, -0.01), (x, -0.80, 0.02), 0.058, "uniform", lg)
        cyl_axis((x, -0.05, -0.005), (x, -0.34, -0.012), 0.082, "gear", 8, lg)                 # thigh armour
        cyl_axis((x, -0.50, 0.0), (x, -0.76, 0.016), 0.068, "gear", 8, lg)                     # shin guard
        box(x, -0.62, -0.068, 0.012, 0.18, 0.006, "visor", 0.002, lg)                         # shin light
        facet_plate(lg, [(x - 0.05, -0.47), (x + 0.05, -0.47), (x + 0.045, -0.37), (x, -0.34), (x - 0.045, -0.37)], -0.095, -0.03, "gear", 0.008)  # knee cap
        cyl_axis((x, -0.415, -0.098), (x, -0.415, -0.104), 0.016, "visor", 10, lg)            # knee light
        for sz in (-1, 1):                                                                     # exo struts down the outside
            pass
        cyl_axis((x + sx * 0.085, -0.02, 0.0), (x + sx * 0.075, -0.42, 0.0), 0.009, "steel", 6, lg)
        cyl_axis((x + sx * 0.075, -0.42, 0.0), (x + sx * 0.068, -0.80, 0.02), 0.008, "steel", 6, lg)
        cyl_axis((x + sx * 0.06, -0.42, 0.0), (x + sx * 0.095, -0.42, 0.0), 0.022, "polymer", 10, lg)  # knee actuator
        box(x, -0.85, -0.03, 0.12, 0.10, 0.28, "polymer", 0.025, lg)                          # armoured boot
        box(x, -0.89, -0.03, 0.125, 0.03, 0.29, "rubber", 0.008, lg)
        box(x, -0.835, -0.172, 0.08, 0.008, 0.004, "visor", 0.001, lg)                        # toe light
        legs[name] = lg
    return up, legs, R_h

if __name__ == "__main__":
    import sys
    up, legs, rh = build()
    full = Mesh(); full.extend(up)
    for lg in legs.values(): full.extend(lg, T_translate(0, 0.9, 0))
    render(full, "/tmp/prev/soldier.png", W=700, H=900, yaw=-140, pitch=8, fov=30)
    print(up.tri_count(), legs["leg_l"].tri_count())
