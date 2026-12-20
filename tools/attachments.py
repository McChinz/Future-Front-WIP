"""Attachment models. Optics/underbarrel origin = rail top surface centre; muzzle origin = barrel muzzle; -Z forward."""
import math
import numpy as np
from meshkit import *
from gunsmith import extrude_z, side_x, rounded, RAIL_H


def rail_clamp(m, length=0.03, y=0.0):
    box(0, y + 0.004, 0, 0.028, 0.008, length, "finish", 0.0015, m)
    box(0.0155, y + 0.002, 0, 0.004, 0.010, length * 0.7, "finish", 0.001, m)
    cyl_axis((0.017, y + 0.003, 0.0), (0.022, y + 0.003, 0.0), 0.0035, "steel", 10, m)


def under_rail(m, length=0.05):
    """Short rail section hanging under the handguard plus clamp (teeth face up into the handguard)."""
    box(0, -0.004, 0, 0.026, 0.008, length, "finish", 0.0012, m)
    for i in range(int(length / 0.01)):
        box(0, -0.009, -length / 2 + 0.005 + i * 0.01, 0.0212, 0.002, 0.005, "finish", 0.0005, m)


def reddot():
    m = Mesh(); h = 0.038
    rail_clamp(m, 0.032)
    box(0, 0.017, 0.0, 0.018, 0.020, 0.026, "finish", 0.002, m)
    tube(-0.024, 0.022, 0.0108, 0.0132, 0, h, "finish", 32, m)
    tube(-0.030, -0.024, 0.0118, 0.0142, 0, h, "rubber", 32, m)                # front hood
    disc(-0.010, 0.0109, 0, h, "glass", 28, m)
    disc(0.010, 0.0109, 0, h, "glass", 28, m, normal=-1)
    m.extend(lathe([(0.0, 0.006), (0.009, 0.006)], "finish", 16, 0, 0), chain(T_translate(0, h + 0.012, 0), T_rot("x", -math.pi / 2)))
    m.extend(lathe([(0.0, 0.006), (0.009, 0.006)], "finish", 16, 0, 0), chain(T_translate(0.012, h, 0), T_rot("y", math.pi / 2)))
    return m, h


def holo():
    m = Mesh(); h = 0.040
    rail_clamp(m, 0.05)
    box(0, 0.016, 0.012, 0.030, 0.022, 0.075, "finish", 0.003, m)              # base housing
    box(0, 0.022, 0.046, 0.024, 0.010, 0.010, "rubber", 0.002, m)              # buttons
    box(-0.017, 0.012, 0.025, 0.004, 0.012, 0.018, "steel", 0.001, m)          # QD lever
    # hood: two side walls + top bar around the window
    for sx in (-1, 1):
        extrude_z(rounded([(sx * 0.013, 0.024), (sx * 0.0175, 0.024), (sx * 0.0175, 0.058), (sx * 0.013, 0.054)], 0.002, 2), -0.034, 0.010, "finish", 0.0012, 30, m)
    extrude_z(rounded([(-0.0175, 0.054), (0.0175, 0.054), (0.0175, 0.060), (-0.0175, 0.060)], 0.002, 2), -0.034, 0.010, "finish", 0.0012, 30, m)
    box(0, h, -0.030, 0.026, 0.030, 0.0015, "glass", 0.0, m)
    box(0, h, 0.004, 0.026, 0.030, 0.0015, "glass", 0.0, m)
    return m, h


def acog():
    m = Mesh(); h = 0.036
    box(0, 0.006, 0.0, 0.026, 0.012, 0.07, "finish", 0.002, m)
    box(0, 0.016, 0.0, 0.020, 0.010, 0.05, "finish", 0.002, m)
    lathe([(-0.085, 0.017), (-0.080, 0.021), (-0.050, 0.021), (-0.035, 0.0145), (0.040, 0.0135), (0.055, 0.015), (0.075, 0.015), (0.078, 0.013)],
          "finish", 32, 0, h, m)
    disc(-0.0855, 0.017, 0, h, "lens", 28, m, normal=-1)
    disc(0.0785, 0.012, 0, h, "lens", 24, m)
    box(0, h + 0.017, 0.0, 0.014, 0.008, 0.03, "finish", 0.0015, m)
    cyl(0, h + 0.022, -0.04, 0.03, 0.0028, "fiber", 10, 0.0, m)
    m.extend(lathe([(0.0, 0.007), (0.008, 0.007)], "finish", 16, 0, 0), chain(T_translate(0.0145, h, 0.0), T_rot("y", math.pi / 2)))
    return m, h


def scope(length=0.30, obj_r=0.025, h=0.045, name="scope4"):
    m = Mesh()
    zb = length * 0.45; zf = -length * 0.55
    prof = [(zf - 0.002, obj_r - 0.002), (zf, obj_r), (zf + 0.055, obj_r), (zf + 0.085, 0.0152), (zb - 0.075, 0.0152),
            (zb - 0.05, 0.0195), (zb, 0.0195), (zb + 0.002, 0.0175)]
    lathe(prof, "finish", 36, 0, h, m)
    disc(zf - 0.0025, obj_r - 0.003, 0, h, "lens", 32, m, normal=-1)
    disc(zb + 0.0025, 0.016, 0, h, "lens", 28, m)
    for z in (zb - 0.085, zf + 0.10):                                        # rings
        lathe([(z - 0.008, 0.0175), (z + 0.008, 0.0175)], "finish", 32, 0, h, m)
        box(0, (h - 0.017) / 2 + 0.004, z, 0.026, h - 0.012, 0.016, "finish", 0.002, m)
        box(0.0155, 0.003, z, 0.004, 0.008, 0.012, "finish", 0.001, m)
    m.extend(lathe([(0.0, 0.010), (0.020, 0.010), (0.022, 0.008)], "finish", 20, 0, 0), chain(T_translate(0, h + 0.012, -0.01), T_rot("x", -math.pi / 2)))
    m.extend(lathe([(0.0, 0.010), (0.018, 0.010), (0.020, 0.008)], "finish", 20, 0, 0), chain(T_translate(0.012, h, -0.01), T_rot("y", math.pi / 2)))
    if name == "scope8":
        m.extend(lathe([(0.0, 0.011), (0.016, 0.011)], "finish", 20, 0, 0), chain(T_translate(-0.012, h, -0.01), T_rot("y", -math.pi / 2)))
    return m, h


def rmr():
    m = Mesh(); h = 0.016
    box(0, 0.004, 0.0, 0.024, 0.008, 0.042, "finish", 0.002, m)
    side_x(m, rounded([(-0.020, 0.008), (-0.012, 0.028), (-0.008, 0.028), (-0.004, 0.008)], 0.002, 2), 0.012, "finish", 0.0012)
    for sx in (-1, 1):
        extrude_z([(sx * 0.0095, 0.008), (sx * 0.012, 0.008), (sx * 0.012, 0.026), (sx * 0.0095, 0.024)], -0.014, -0.004, "finish", 0.0006, 20, m)
    box(0, h, -0.010, 0.019, 0.016, 0.001, "glass", 0.0, m)
    return m, h


# ------------------------------------------------------------------ muzzle devices
def comp():
    m = Mesh()
    lathe([(-0.052, 0.0105), (-0.049, 0.0118), (-0.004, 0.0118), (0.0, 0.0105)], "steel", 24, 0, 0, m)
    for k in range(3):
        box(0, 0.0115, -0.012 - k * 0.012, 0.010, 0.002, 0.005, "dark", 0.0, m)
    for sx in (-1, 1):
        box(sx * 0.0115, 0.002, -0.030, 0.002, 0.008, 0.020, "dark", 0.0, m)
    return m


def suppressor(pistol=False):
    m = Mesh(); r = 0.0155 if pistol else 0.0195; L = 0.13 if pistol else 0.18
    lathe([(-L, r * 0.55), (-L + 0.002, r * 0.85), (-L + 0.008, r), (-0.020, r), (-0.012, r * 0.72), (0.0, r * 0.62)], "finish", 32, 0, 0, m)
    for z in np.linspace(-0.018, -0.012, 1):
        lathe([(z - 0.004, r * 0.74), (z, r * 0.74)], "steel", 24, 0, 0, m)
    disc(-L - 0.0005, r * 0.3, 0, 0, "dark", 16, m, normal=-1)
    return m


def brake():
    m = Mesh()
    lathe([(-0.066, 0.0125), (-0.062, 0.0138), (-0.004, 0.0138), (0.0, 0.012)], "steel", 24, 0, 0, m)
    for sx in (-1, 1):
        for k in range(3):
            box(sx * 0.0135, 0.0, -0.014 - k * 0.017, 0.003, 0.010, 0.009, "dark", 0.0, m)
    return m


def choke():
    m = Mesh()
    lathe([(-0.045, 0.0128), (-0.042, 0.0142), (-0.004, 0.0142), (0.0, 0.0128)], "steel", 24, 0, 0, m)
    for z in (-0.036, -0.030):
        lathe([(z - 0.002, 0.0147), (z + 0.002, 0.0147)], "steel", 24, 0, 0, m)
    return m


# ------------------------------------------------------------------ underbarrel
def vgrip():
    m = Mesh(); under_rail(m, 0.04)
    g = lathe([(0.0, 0.0145), (0.006, 0.0152), (0.085, 0.0158), (0.092, 0.0145), (0.095, 0.010)], "polymer", 24)
    m.extend(g, chain(T_translate(0, -0.010, 0.0), T_rot("x", math.pi / 2)))
    return m


def agrip():
    m = Mesh(); under_rail(m, 0.06)
    side_x(m, rounded([(0.032, -0.008), (-0.040, -0.008), (-0.055, -0.040), (-0.045, -0.046), (0.020, -0.020)], 0.006, 3), 0.016, "polymer", 0.003, 35)
    return m


def laser():
    m = Mesh()
    # origin on the right-side rail face: body extends +X
    box(0.004, 0.0, 0.0, 0.008, 0.026, 0.040, "finish", 0.0012, m)
    box(0.024, 0.0, -0.004, 0.032, 0.034, 0.068, "tan", 0.003, m)
    for dy in (-0.008, 0.008):
        lathe([(-0.040, 0.0055), (-0.036, 0.0055)], "finish", 16, 0.024, dy, m)
        disc(-0.0405, 0.0045, 0.024, dy, "lens" if dy > 0 else "emit", 16, m, normal=-1)
    box(0.024, 0.019, 0.016, 0.014, 0.004, 0.018, "rubber", 0.001, m)
    return m


def bipod():
    m = Mesh(); under_rail(m, 0.03)
    box(0, -0.016, 0.0, 0.040, 0.016, 0.028, "steel", 0.002, m)
    for sx in (-1, 1):
        cyl_axis((sx * 0.014, -0.020, -0.006), (sx * 0.016, -0.024, -0.20), 0.0045, "steel", 12, m)
        cyl_axis((sx * 0.016, -0.024, -0.20), (sx * 0.016, -0.024, -0.215), 0.0065, "rubber", 12, m)
    return m


def build_all():
    out = {}; optics = {}
    for name, fn in [("reddot", reddot), ("holo", holo), ("acog", acog), ("rmr", rmr)]:
        mm, h = fn(); out[name] = mm; optics[name] = h
    mm, h = scope(0.30, 0.025, 0.045, "scope4"); out["scope4"] = mm; optics["scope4"] = h
    mm, h = scope(0.36, 0.031, 0.052, "scope8"); out["scope8"] = mm; optics["scope8"] = h
    out["comp"] = comp(); out["suppressor"] = suppressor(); out["suppressor_pistol"] = suppressor(True)
    out["brake"] = brake(); out["choke"] = choke()
    out["vgrip"] = vgrip(); out["agrip"] = agrip(); out["laser"] = laser(); out["bipod"] = bipod()
    return out, optics
