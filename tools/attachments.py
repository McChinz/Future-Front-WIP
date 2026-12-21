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
    for sx in (-1, 1):
        box(sx * 0.0155, 0.020, 0.040, 0.002, 0.006, 0.010, "rubber", 0.0008, m)  # side buttons
    box(0, 0.0275, 0.025, 0.020, 0.002, 0.040, "dark", 0.0, m)              # battery cap seam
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
    for k in range(12):   # turret click ridges
        a = k * math.pi / 6
        box(math.cos(a) * 0.0102, h + 0.026, -0.01 + math.sin(a) * 0.0102, 0.0012, 0.012, 0.0012, "dark", 0.0, m)
    m.extend(lathe([(0.0, 0.010), (0.018, 0.010), (0.020, 0.008)], "finish", 20, 0, 0), chain(T_translate(0.012, h, -0.01), T_rot("y", math.pi / 2)))
    if name == "scope8":
        m.extend(lathe([(0.0, 0.011), (0.016, 0.011)], "finish", 20, 0, 0), chain(T_translate(-0.012, h, -0.01), T_rot("y", -math.pi / 2)))
    return m, h


def rmr():
    m = Mesh(); h = 0.016
    box(0, 0.004, 0.0, 0.024, 0.008, 0.042, "finish", 0.002, m)
    box(0, 0.0265, -0.012, 0.024, 0.003, 0.014, "finish", 0.0008, m)          # hood top bar (open window)
    box(0, 0.0095, -0.016, 0.024, 0.003, 0.008, "finish", 0.0006, m)          # front lip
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
    for k in range(16):   # knurling on the mount
        a = k * math.pi / 8
        box(math.cos(a) * r * 0.74, math.sin(a) * r * 0.74, -0.016, 0.0012, 0.0012, 0.008, "dark", 0.0, m)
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


def kobra():
    """Kobra-H: frameless hologram pane on a single side stalk (restyled from the framed reflex)."""
    m = Mesh(); h = 0.036
    rail_clamp(m, 0.05)
    box(0, 0.014, 0.008, 0.026, 0.014, 0.065, "finish", 0.002, m)
    box(0, 0.0215, 0.030, 0.014, 0.004, 0.014, "dark", 0.0006, m)                  # emitter window
    box(0, 0.0236, 0.030, 0.006, 0.0008, 0.004, "neon", 0.0, m)
    side_x(m, [(-0.018, 0.018), (-0.008, 0.018), (-0.008, 0.050), (-0.014, 0.050)], 0.0016, "finish", 0.0005, x0=-0.0158)  # one stalk
    box(0, h, -0.012, 0.027, 0.032, 0.0015, "glass", 0.0, m)
    box(0, h - 0.0163, -0.012, 0.027, 0.0007, 0.0017, "neon", 0.0, m)              # lit lower edge
    cyl_axis((0.017, 0.018, 0.02), (0.022, 0.018, 0.02), 0.005, "steel", 12, m)
    return m, h


def glassdot():
    """Bezel-less micro dot: a bare pane of glass on a low emitter base."""
    m = Mesh(); h = 0.031
    rail_clamp(m, 0.03)
    box(0, 0.011, 0.004, 0.022, 0.010, 0.032, "finish", 0.0018, m)
    box(0, 0.018, 0.014, 0.010, 0.007, 0.010, "finish", 0.0015, m)                  # emitter pod
    box(0, 0.018, 0.0088, 0.005, 0.003, 0.0008, "neon_red", 0.0, m)
    box(0, 0.0185, -0.008, 0.024, 0.005, 0.0026, "glass", 0.0, m)                   # glass foot
    box(0, h, -0.008, 0.024, 0.021, 0.0016, "glass", 0.0, m)
    box(0, h - 0.0108, -0.008, 0.024, 0.0007, 0.0018, "neon", 0.0, m)
    box(0.0118, 0.013, 0.004, 0.0016, 0.004, 0.010, "rubber", 0.0005, m)           # brightness rocker
    return m, h


def holopane():
    """Hologram pane HUD: slim housing, one big frameless pane, readouts projected on the glass."""
    m = Mesh(); h = 0.038
    rail_clamp(m, 0.05)
    box(0, 0.014, 0.012, 0.028, 0.018, 0.064, "finish", 0.0025, m)
    for sx in (-1, 1):
        box(sx * 0.01405, 0.016, 0.012, 0.0006, 0.002, 0.05, "neon", 0.0, m)
    box(0, 0.0245, 0.032, 0.014, 0.004, 0.014, "dark", 0.0008, m)                   # projector window
    box(0, 0.0268, 0.032, 0.008, 0.0007, 0.006, "neon", 0.0, m)
    box(0, 0.0178, -0.022, 0.034, 0.010, 0.002, "glass", 0.0, m)                    # glass fin
    box(0, h, -0.022, 0.034, 0.032, 0.0018, "glass", 0.0, m)
    box(0, h - 0.0163, -0.022, 0.034, 0.0007, 0.002, "neon", 0.0, m)
    for sx in (-1, 1):
        box(sx * 0.0142, 0.024, 0.040, 0.003, 0.004, 0.008, "rubber", 0.0008, m)
    return m, h


def projector():
    """Holo projector: no glass at all - two emitter prongs throw a floating reticle between them."""
    m = Mesh(); h = 0.036
    rail_clamp(m, 0.045)
    box(0, 0.013, 0.008, 0.026, 0.014, 0.050, "finish", 0.0022, m)
    for sx in (-1, 1):
        side_x(m, [(-0.020, 0.018), (-0.008, 0.018), (-0.010, 0.050), (-0.018, 0.052)], 0.0016, "finish", 0.0005, x0=sx * 0.0145 - 0.0008)
        box(sx * 0.0125, 0.036, -0.014, 0.0007, 0.024, 0.004, "neon", 0.0, m)       # emitter strips facing in
    box(0, 0.024, 0.022, 0.012, 0.008, 0.012, "dark", 0.001, m)
    box(0, 0.0283, 0.022, 0.006, 0.0007, 0.006, "neon", 0.0, m)
    return m, h


def dataglass():
    """Data-glass 2x: wide smart pane with a thin top bar - ammo, mag and status on the glass."""
    m = Mesh(); h = 0.040
    rail_clamp(m, 0.06)
    box(0, 0.015, 0.006, 0.030, 0.020, 0.070, "finish", 0.0025, m)
    box(0, 0.0262, 0.024, 0.022, 0.003, 0.03, "dark", 0.0006, m)
    for sx in (-1, 1):
        cyl_axis((sx * 0.0195, 0.024, -0.024), (sx * 0.0195, h + 0.0135, -0.024), 0.0011, "steel", 8, m)
    box(0, h, -0.024, 0.040, 0.028, 0.002, "glass", 0.0, m)
    box(0, h + 0.0148, -0.024, 0.042, 0.0028, 0.0042, "finish", 0.0008, m)
    box(0, h + 0.0131, -0.024, 0.038, 0.0006, 0.0022, "neon", 0.0, m)
    box(0, 0.023, -0.024, 0.040, 0.004, 0.003, "finish", 0.0008, m)
    return m, h


def mro():
    m = Mesh(); h = 0.040
    rail_clamp(m, 0.04)
    box(0, 0.019, 0.002, 0.020, 0.024, 0.030, "finish", 0.002, m)
    lathe([(-0.034, 0.0175), (-0.030, 0.0185), (-0.018, 0.0185), (-0.010, 0.016), (0.018, 0.0145), (0.024, 0.0145)], "finish", 32, 0, h, m, caps=False)
    tube(-0.034, 0.024, 0.0150, 0.0162, 0, h, "finish", 32, m)
    disc(-0.026, 0.0155, 0, h, "glass", 28, m)
    disc(0.020, 0.0140, 0, h, "glass", 28, m, normal=-1)
    m.extend(lathe([(0.0, 0.0065), (0.008, 0.0065)], "finish", 16, 0, 0), chain(T_translate(0.0, h + 0.016, 0.004), T_rot("x", -math.pi / 2)))
    return m, h


def prism():
    m = Mesh(); h = 0.036
    rail_clamp(m, 0.05)
    box(0, 0.018, 0.0, 0.034, 0.016, 0.070, "finish", 0.003, m)
    extrude_z(rounded([(-0.017, 0.020), (0.017, 0.020), (0.019, 0.050), (0.012, 0.056), (-0.012, 0.056), (-0.019, 0.050)], 0.004, 2), -0.034, 0.030, "finish", 0.002, 30, m)
    lathe([(-0.044, 0.0165), (-0.034, 0.0165)], "finish", 28, 0, h, m)
    lathe([(0.030, 0.0145), (0.040, 0.0145), (0.042, 0.013)], "rubber", 28, 0, h, m)
    disc(-0.0445, 0.0145, 0, h, "glass", 28, m, normal=-1)
    disc(0.0425, 0.0125, 0, h, "glass", 28, m)
    m.extend(lathe([(0.0, 0.007), (0.008, 0.007)], "finish", 16, 0, 0), chain(T_translate(0.019, h, -0.002), T_rot("y", math.pi / 2)))
    return m, h


def lpvo():
    m, h = scope(0.27, 0.0185, 0.044, "lpvo")
    lathe([(0.07, 0.021), (0.085, 0.021)], "rubber", 28, 0, 0.044, m)          # magnification ring
    box(0.022, 0.044, 0.078, 0.004, 0.008, 0.010, "finish", 0.001, m)          # throw lever
    return m, h


def flashhider():
    m = Mesh()
    lathe([(-0.050, 0.0105), (-0.046, 0.0112), (-0.006, 0.0112), (0.0, 0.0095)], "steel", 24, 0, 0, m)
    for k in range(3):
        a = math.pi / 2 + k * 2 * math.pi / 3
        box(math.cos(a) * 0.0085, math.sin(a) * 0.0085, -0.035, 0.0045, 0.0045, 0.032, "dark", 0.0, m)
    disc(-0.0505, 0.008, 0, 0, "dark", 16, m, normal=-1)
    return m


def linear():
    m = Mesh()
    lathe([(-0.060, 0.0128), (-0.056, 0.0138), (-0.004, 0.0138), (0.0, 0.0118)], "steel", 24, 0, 0, m)
    for k in range(12):
        a = k * math.pi / 6
        box(math.cos(a) * 0.0137, math.sin(a) * 0.0137, -0.040, 0.0022, 0.0022, 0.010, "dark", 0.0, m)
    return m


def duckbill():
    m = Mesh()
    lathe([(-0.030, 0.0135), (-0.026, 0.0145), (0.0, 0.0145)], "steel", 24, 0, 0, m)
    box(0, 0, -0.050, 0.040, 0.010, 0.040, "steel", 0.002, m)
    box(0, 0, -0.060, 0.034, 0.004, 0.022, "dark", 0.0, m)
    return m


def tacbrake():
    m = Mesh()
    extrude_z(rounded([(-0.014, -0.012), (0.014, -0.012), (0.014, 0.012), (-0.014, 0.012)], 0.004, 2), -0.070, 0.0, "steel", 0.0015, 30, m)
    for sx in (-1, 1):
        for k in range(4):
            box(sx * 0.0142, 0.0, -0.012 - k * 0.015, 0.002, 0.016, 0.008, "dark", 0.0, m)
    for k in range(3):
        box(0, 0.0122, -0.020 - k * 0.016, 0.010, 0.002, 0.005, "dark", 0.0, m)
    return m


def osprey():
    m = Mesh()
    lathe([(-0.016, 0.0125), (0.0, 0.0125)], "steel", 20, 0, 0, m)
    tmp = Mesh()
    lathe([(-0.170, 0.012), (-0.166, 0.020), (-0.020, 0.020), (-0.016, 0.014)], "finish", 32, 0, 0, tmp)
    m.extend(tmp, chain(T_translate(0, -0.007, 0), T_scale(1.0, 1.35, 1.0)))
    disc(-0.1705, 0.004, 0, 0, "dark", 12, m, normal=-1)
    return m


def heavysup():
    m = Mesh(); r = 0.0225; L = 0.24
    lathe([(-L, r * 0.55), (-L + 0.003, r * 0.9), (-L + 0.010, r), (-0.032, r), (-0.024, r * 0.8), (0.0, r * 0.7)], "finish", 36, 0, 0, m)
    for z in np.linspace(-0.030, -0.022, 3):
        lathe([(z - 0.0015, r * 0.83), (z, r * 0.83)], "steel", 28, 0, 0, m)
    disc(-L - 0.0005, r * 0.25, 0, 0, "dark", 16, m, normal=-1)
    return m


def stubby():
    m = Mesh(); under_rail(m, 0.035)
    g = lathe([(0.0, 0.0150), (0.004, 0.0158), (0.042, 0.0160), (0.048, 0.0150), (0.050, 0.010)], "polymer", 24)
    m.extend(g, chain(T_translate(0, -0.010, 0.0), T_rot("x", math.pi / 2)))
    return m


def weapon_light():
    m = Mesh()
    box(0.004, 0.0, 0.0, 0.008, 0.024, 0.030, "finish", 0.0012, m)
    lathe([(-0.060, 0.0145), (-0.052, 0.0150), (-0.040, 0.0125), (0.020, 0.0125), (0.024, 0.011)], "finish", 24, 0.022, 0.0, m)
    disc(-0.0605, 0.0125, 0.022, 0.0, "lens", 20, m, normal=-1)
    cyl_axis((0.022, 0.0, 0.024), (0.022, 0.0, 0.030), 0.006, "rubber", 12, m)
    return m


def handstop():
    m = Mesh(); under_rail(m, 0.04)
    side_x(m, rounded([(0.018, -0.008), (-0.010, -0.008), (-0.022, -0.026), (-0.014, -0.030), (0.010, -0.014)], 0.004, 3), 0.012, "polymer", 0.002, 35)
    return m


def grippod():
    m = Mesh(); under_rail(m, 0.04)
    g = lathe([(0.0, 0.0165), (0.11, 0.0172), (0.118, 0.0165), (0.121, 0.012)], "polymer", 24)
    m.extend(g, chain(T_translate(0, -0.010, 0.0), T_rot("x", math.pi / 2)))
    box(0, -0.131, 0.0, 0.010, 0.010, 0.010, "steel", 0.001, m)
    for sx in (-1, 1):
        box(sx * 0.010, -0.122, 0.0, 0.006, 0.012, 0.006, "rubber", 0.001, m)
    return m


def plight():
    m = Mesh()
    box(0, -0.006, 0.0, 0.024, 0.012, 0.040, "finish", 0.0018, m)
    lathe([(-0.052, 0.0135), (-0.044, 0.0140), (-0.036, 0.0118), (0.012, 0.0118)], "finish", 24, 0.0, -0.022, m)
    disc(-0.0525, 0.0118, 0.0, -0.022, "lens", 20, m, normal=-1)
    return m


def build_all():
    out = {}; optics = {}
    for name, fn in [("reddot", reddot), ("holo", holo), ("acog", acog), ("rmr", rmr), ("kobra", kobra), ("mro", mro), ("prism", prism), ("lpvo", lpvo),
                     ("glassdot", glassdot), ("holopane", holopane), ("projector", projector), ("dataglass", dataglass)]:
        mm, h = fn(); out[name] = mm; optics[name] = h
    mm, h = scope(0.30, 0.025, 0.045, "scope4"); out["scope4"] = mm; optics["scope4"] = h
    mm, h = scope(0.36, 0.031, 0.052, "scope8"); out["scope8"] = mm; optics["scope8"] = h
    mm, h = scope(0.42, 0.036, 0.058, "scope8"); out["scope12"] = mm; optics["scope12"] = h
    out["comp"] = comp(); out["suppressor"] = suppressor(); out["suppressor_pistol"] = suppressor(True)
    out["brake"] = brake(); out["choke"] = choke()
    out["vgrip"] = vgrip(); out["agrip"] = agrip(); out["laser"] = laser(); out["bipod"] = bipod()
    out["flashhider"] = flashhider(); out["linear"] = linear(); out["duckbill"] = duckbill(); out["tacbrake"] = tacbrake()
    out["osprey"] = osprey(); out["heavysup"] = heavysup(); out["stubby"] = stubby(); out["light"] = weapon_light()
    out["handstop"] = handstop(); out["grippod"] = grippod(); out["plight"] = plight()
    return out, optics
