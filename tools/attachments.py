"""Attachment models. Optics/underbarrel origin = rail top surface centre; muzzle origin = barrel muzzle; -Z forward.

Refined pass: sculpted housings (rounded profiles instead of raw boxes), bevelled edges, machined seams, screws,
knurling, rubber armour and thin lit accents. Sight heights (h) and the clear windows are unchanged, so ADS
alignment and the reticle clipping in gunmodel.gd still line up.
"""
import math
import numpy as np
from meshkit import *
from gunsmith import extrude_z, side_x, rounded, RAIL_H

MATERIALS.setdefault("smoke", dict(color=(0.16, 0.17, 0.19), metal=0.2, rough=0.12, alpha=0.38))
MATERIALS.setdefault("smoke_mag", dict(color=(0.07, 0.065, 0.06), metal=0.1, rough=0.18, alpha=0.72))
MATERIALS.setdefault("ceram", dict(color=(0.58, 0.6, 0.62), metal=0.15, rough=0.42))
MATERIALS.setdefault("carbon", dict(color=(0.055, 0.055, 0.065), metal=0.45, rough=0.28))


# ------------------------------------------------------------------ shared detail helpers
def housing(m, hw, y0, y1, z0, z1, r=0.003, mat="finish", bevel=0.0012):
    """Rounded-rectangle cross-section extruded along Z."""
    extrude_z(rounded([(-hw, y0), (hw, y0), (hw, y1), (-hw, y1)], min(r, hw * 0.9, (y1 - y0) * 0.45), 3), z0, z1, mat, bevel, 30, m)


def profile(m, P, hw, mat="finish", r=0.002, bevel=0.0012, x0=None):
    """Side profile [(z, y)] with filleted corners, extruded across X."""
    side_x(m, rounded(P, r, 3), hw, mat, bevel, 30, x0)


def screw(m, x, y, z, axis="x", r=0.0013, sgn=1):
    a = {"x": (sgn * 0.0006, 0, 0), "y": (0, sgn * 0.0006, 0), "z": (0, 0, sgn * 0.0006)}[axis]
    cyl_axis((x, y, z), (x + a[0], y + a[1], z + a[2]), r, "steel", 10, m)
    cyl_axis((x + a[0], y + a[1], z + a[2]), (x + a[0] * 1.4, y + a[1] * 1.4, z + a[2] * 1.4), r * 0.45, "dark", 6, m)


def knurl_ring(m, z0, z1, r, cx=0.0, cy=0.0, n=18, mat="dark"):
    for k in range(n):
        a = k * 2 * math.pi / n
        box(cx + math.cos(a) * r, cy + math.sin(a) * r, (z0 + z1) / 2, 0.0011, 0.0011, abs(z1 - z0), mat, 0.0, m)


def turret(m, at, axis, r=0.0068, length=0.009, cap=True, lit=False):
    """Knurled adjustment turret standing out along +axis from point `at`."""
    T = {"y": T_rot("x", -math.pi / 2), "x": T_rot("y", math.pi / 2), "-x": T_rot("y", -math.pi / 2)}[axis]
    t = Mesh()
    lathe([(0.0, r * 0.82), (0.0015, r * 0.82), (0.002, r), (length - 0.0015, r), (length, r * 0.88)], "finish", 28, 0, 0, t)
    for k in range(20):
        a = k * math.pi / 10
        box(math.cos(a) * r, math.sin(a) * r, length * 0.55, 0.0009, 0.0009, length * 0.6, "dark", 0.0, t)
    if cap:
        disc(length + 0.0002, r * 0.62, 0, 0, "neon" if lit else "steel", 20, t)
    m.extend(t, chain(T_translate(*at), T))


def neon_strip(m, x, y, z, sx, sy, sz, mat="neon"):
    box(x, y, z, sx, sy, sz, mat, 0.0, m)


def rail_clamp(m, length=0.03, y=0.0):
    """Machined picatinny clamp: sculpted body, recoil lug, cross bolt with a hex nut and a throw lever."""
    housing(m, 0.0142, y, y + 0.0085, -length / 2, length / 2, 0.0024, "finish", 0.0012)
    for sx in (-1, 1):                                                  # dovetail jaws hugging the rail
        profile(m, [(-length * 0.42, y - 0.003), (length * 0.42, y - 0.003), (length * 0.45, y + 0.004), (-length * 0.45, y + 0.004)],
                0.0016, "finish", 0.0008, 0.0006, sx * 0.0146 - 0.0016)
    box(0, y + 0.0086, 0, 0.022, 0.0006, length * 0.86, "dark", 0.0, m)              # parting seam
    box(0, y - 0.0012, -length * 0.1, 0.012, 0.0025, 0.0042, "steel", 0.0006, m)     # recoil lug
    cyl_axis((-0.0175, y + 0.0028, 0.0), (0.0175, y + 0.0028, 0.0), 0.0019, "steel", 10, m)
    cyl_axis((0.0158, y + 0.0028, 0.0), (0.0192, y + 0.0028, 0.0), 0.0036, "steel", 6, m)   # hex nut
    cyl_axis((-0.0192, y + 0.0028, 0.0), (-0.0158, y + 0.0028, 0.0), 0.0031, "steel", 12, m)


def qd_lever(m, y=0.0, z=0.0, length=0.026):
    """Quick-detach throw lever on the right of the clamp."""
    profile(m, [(z - length * 0.5, y + 0.001), (z + length * 0.45, y + 0.001), (z + length * 0.5, y + 0.007), (z - length * 0.3, y + 0.0075)],
            0.0013, "steel", 0.0015, 0.0005, 0.0162)
    cyl_axis((0.0175, y + 0.004, z - length * 0.38), (0.0195, y + 0.004, z - length * 0.38), 0.0026, "steel", 12, m)


def under_rail(m, length=0.05):
    """Rail clamp hanging under the handguard (teeth face up into the handguard)."""
    housing(m, 0.0135, -0.0085, 0.0, -length / 2, length / 2, 0.002, "finish", 0.001)
    for i in range(int(length / 0.01)):
        box(0, -0.0092, -length / 2 + 0.005 + i * 0.01, 0.019, 0.0016, 0.005, "dark", 0.0, m)
    for sx in (-1, 1):
        screw(m, sx * 0.0136, -0.0042, length * 0.3, "x", 0.0012, sx)


# ------------------------------------------------------------------ optics
def reddot():
    """Micro tube dot: integral sculpted mount, tapered tube with a lit objective ring, knurled turrets."""
    m = Mesh(); h = 0.038
    rail_clamp(m, 0.032)
    profile(m, [(-0.016, 0.008), (0.016, 0.008), (0.012, h - 0.009), (-0.011, h - 0.009)], 0.0085, "finish", 0.003, 0.0012)
    box(-0.0086, 0.017, 0.0, 0.0006, 0.009, 0.016, "dark", 0.0, m)                    # lightening pocket
    box(0.0086, 0.017, 0.0, 0.0006, 0.009, 0.016, "dark", 0.0, m)
    tube(-0.0245, 0.0225, 0.0108, 0.0128, 0, h, "finish", 40, m)
    lathe([(-0.0245, 0.0128), (-0.024, 0.0137), (-0.019, 0.0137), (-0.0175, 0.0128)], "finish", 40, 0, h, m, caps=False)
    lathe([(0.0175, 0.0128), (0.019, 0.0134), (0.0225, 0.0134), (0.0228, 0.0127)], "rubber", 40, 0, h, m, caps=False)
    tube(-0.031, -0.0245, 0.0118, 0.0138, 0, h, "carbon", 40, m)                       # front hood
    tube(-0.0312, -0.0302, 0.0116, 0.0140, 0, h, "neon", 40, m)                         # lit rim
    for z in np.linspace(-0.012, 0.012, 5):                                               # machined rings
        lathe([(z - 0.0005, 0.01295), (z + 0.0005, 0.01295)], "dark", 40, 0, h, m, caps=False)
    disc(-0.010, 0.0109, 0, h, "glass", 32, m)
    disc(0.010, 0.0109, 0, h, "glass", 32, m, normal=-1)
    turret(m, (0, h + 0.0118, 0), "y", 0.0062, 0.008)
    turret(m, (0.0118, h, 0), "x", 0.0062, 0.008, lit=True)
    return m, h


def holo():
    """Holographic sight: sculpted battery housing, one-piece arched hood with a lit inner edge, twin panes."""
    m = Mesh(); h = 0.040
    rail_clamp(m, 0.05)
    profile(m, [(-0.030, 0.008), (0.048, 0.008), (0.050, 0.024), (0.040, 0.027), (-0.024, 0.027), (-0.032, 0.022)], 0.0152, "finish", 0.004, 0.0018)
    box(0, 0.0272, 0.030, 0.021, 0.0006, 0.026, "dark", 0.0, m)                        # battery door seam
    for z in (0.020, 0.040):
        screw(m, 0.0, 0.0274, z, "y", 0.0011)
    for k, z in enumerate((0.036, 0.044)):                                               # rubber buttons
        box(0, 0.0278, z, 0.010, 0.0024, 0.006, "rubber", 0.0009, m)
    box(0.0154, 0.018, 0.040, 0.0012, 0.006, 0.012, "rubber", 0.0005, m)
    box(-0.0154, 0.018, 0.040, 0.0012, 0.006, 0.012, "rubber", 0.0005, m)
    neon_strip(m, 0.0153, 0.012, 0.010, 0.0006, 0.0012, 0.05)
    neon_strip(m, -0.0153, 0.012, 0.010, 0.0006, 0.0012, 0.05)
    # arched hood: one U-shaped section round the window (inner edge just clears the clear aperture)
    U = [(-0.0188, 0.024), (-0.0140, 0.024), (-0.0140, h + 0.0148), (0.0140, h + 0.0148), (0.0140, 0.024), (0.0188, 0.024),
         (0.0188, h + 0.0165), (0.0150, h + 0.0205), (-0.0150, h + 0.0205), (-0.0188, h + 0.0165)]
    extrude_z(rounded(U, 0.0022, 3), -0.036, 0.012, "finish", 0.0014, 30, m)
    neon_strip(m, 0.0, h + 0.0152, -0.012, 0.022, 0.0005, 0.044)
    for sx in (-1, 1):
        box(sx * 0.0189, h + 0.006, -0.012, 0.0006, 0.004, 0.030, "dark", 0.0, m)       # side relief grooves
        box(sx * 0.0189, h - 0.002, -0.012, 0.0006, 0.004, 0.030, "dark", 0.0, m)
    box(0, h + 0.0208, -0.012, 0.016, 0.0007, 0.03, "dark", 0.0, m)
    box(0, h, -0.030, 0.0282, 0.0300, 0.0015, "glass", 0.0, m)
    box(0, h, 0.004, 0.0282, 0.0300, 0.0015, "glass", 0.0, m)
    qd_lever(m, 0.0, 0.0, 0.03)
    return m, h


def acog():
    """3x combat prism: tapered body with a ribbed objective bell, lit fibre housing and capped turrets."""
    m = Mesh(); h = 0.036
    housing(m, 0.0128, 0.0, 0.010, -0.036, 0.036, 0.002, "finish", 0.001)
    for z in (-0.024, 0.024):
        turret(m, (0.0128, 0.0045, z), "x", 0.0042, 0.004)
    profile(m, [(-0.030, 0.009), (0.030, 0.009), (0.024, 0.021), (-0.024, 0.021)], 0.0098, "finish", 0.002, 0.001)
    lathe([(-0.0855, 0.0168), (-0.084, 0.0205), (-0.052, 0.0212), (-0.040, 0.0158), (-0.030, 0.0142), (0.036, 0.0136),
           (0.050, 0.0152), (0.074, 0.0152), (0.078, 0.0134)], "finish", 40, 0, h, m)
    for z in np.linspace(-0.080, -0.056, 7):
        lathe([(z - 0.0008, 0.0216), (z + 0.0008, 0.0216)], "rubber", 40, 0, h, m)
    lathe([(0.052, 0.0158), (0.072, 0.0158)], "rubber", 40, 0, h, m)
    disc(-0.0857, 0.0168, 0, h, "lens", 32, m, normal=-1)
    tube(-0.0862, -0.0852, 0.0166, 0.0172, 0, h, "neon", 32, m)
    disc(0.0786, 0.012, 0, h, "lens", 28, m)
    profile(m, [(-0.024, h + 0.012), (0.026, h + 0.012), (0.022, h + 0.021), (-0.020, h + 0.021)], 0.0072, "finish", 0.002, 0.0008)
    cyl(0, h + 0.0218, -0.034, 0.022, 0.0024, "fiber", 10, 0.0, m)
    turret(m, (0, h + 0.0135, 0.0), "y", 0.0068, 0.007)
    turret(m, (0.0138, h, 0.0), "x", 0.0068, 0.007)
    return m, h


def scope(length=0.30, obj_r=0.025, h=0.045, name="scope4"):
    """Rifle scope: smooth tapered tube, rubber eyepiece, lit power ring, sculpted rings with cap screws."""
    m = Mesh()
    zb = length * 0.45; zf = -length * 0.55
    prof = [(zf - 0.002, obj_r - 0.003), (zf, obj_r), (zf + 0.05, obj_r), (zf + 0.065, obj_r * 0.92), (zf + 0.09, 0.0158),
            (zb - 0.085, 0.0152), (zb - 0.062, 0.0172), (zb - 0.05, 0.0198), (zb - 0.004, 0.0198), (zb, 0.0186)]
    lathe(prof, "finish", 44, 0, h, m)
    lathe([(zb - 0.045, 0.0204), (zb - 0.004, 0.0204)], "rubber", 44, 0, h, m)               # eyepiece armour
    for z in np.linspace(zb - 0.042, zb - 0.010, 6):
        lathe([(z - 0.0007, 0.0208), (z + 0.0007, 0.0208)], "dark", 44, 0, h, m)
    lathe([(zf + 0.004, obj_r + 0.0006), (zf + 0.012, obj_r + 0.0006)], "carbon", 44, 0, h, m)
    tube(zf - 0.0028, zf - 0.0016, obj_r - 0.003, obj_r + 0.0004, 0, h, "neon", 44, m)       # lit objective rim
    disc(zf - 0.0025, obj_r - 0.003, 0, h, "lens", 36, m, normal=-1)
    disc(zb + 0.0025, 0.0165, 0, h, "lens", 30, m)
    lathe([(zb - 0.07, 0.0175), (zb - 0.066, 0.0175)], "neon", 44, 0, h, m)                   # power ring
    for z in (zb - 0.09, zf + 0.105):                                                         # rings
        lathe([(z - 0.0085, 0.0176), (z - 0.006, 0.0182), (z + 0.006, 0.0182), (z + 0.0085, 0.0176)], "finish", 40, 0, h, m)
        profile(m, [(z - 0.008, 0.008), (z + 0.008, 0.008), (z + 0.007, h - 0.012), (z - 0.007, h - 0.012)], 0.0105, "finish", 0.002, 0.001)
        housing(m, 0.0142, 0.0, 0.0085, z - 0.009, z + 0.009, 0.002, "finish", 0.001)
        for sx in (-1, 1):
            screw(m, sx * 0.0186, h, z - 0.004, "x", 0.0012, sx)
            screw(m, sx * 0.0186, h, z + 0.004, "x", 0.0012, sx)
        cyl_axis((0.0142, 0.0035, z), (0.0185, 0.0035, z), 0.0032, "steel", 6, m)
    housing(m, 0.011, h - 0.004, h + 0.004, -0.024, 0.006, 0.003, "finish", 0.001)             # turret saddle
    turret(m, (0, h + 0.016, -0.01), "y", 0.0102, 0.013, lit=True)
    turret(m, (0.016, h, -0.01), "x", 0.0098, 0.012)
    if name == "scope8":
        turret(m, (-0.016, h, -0.01), "-x", 0.0108, 0.012)
    return m, h


def rmr():
    """Pistol micro dot: sculpted shell with a rounded window frame and a recessed emitter."""
    m = Mesh(); h = 0.016
    profile(m, [(-0.021, 0.0), (0.021, 0.0), (0.021, 0.0075), (-0.019, 0.0082)], 0.0118, "finish", 0.0025, 0.001)
    F = [(-0.0118, 0.006), (-0.0094, 0.006), (-0.0094, h + 0.0086), (0.0094, h + 0.0086), (0.0094, 0.006), (0.0118, 0.006),
         (0.0118, h + 0.0094), (0.0098, h + 0.0112), (-0.0098, h + 0.0112), (-0.0118, h + 0.0094)]
    extrude_z(rounded(F, 0.0018, 3), -0.017, -0.004, "finish", 0.001, 30, m)
    box(0, 0.0082, 0.010, 0.010, 0.0012, 0.008, "dark", 0.0, m)
    box(0, 0.0088, 0.010, 0.004, 0.0005, 0.003, "neon_red", 0.0, m)
    for sx in (-1, 1):
        box(sx * 0.0119, 0.004, 0.006, 0.0006, 0.004, 0.012, "rubber", 0.0002, m)
    box(0, h, -0.010, 0.0188, 0.0168, 0.001, "glass", 0.0, m)
    return m, h


def kobra():
    """Kobra-H: frameless hologram pane on one swept stalk, sculpted base with a lit emitter."""
    m = Mesh(); h = 0.036
    rail_clamp(m, 0.05)
    profile(m, [(-0.024, 0.008), (0.040, 0.008), (0.042, 0.016), (0.036, 0.021), (-0.010, 0.021), (-0.026, 0.015)], 0.0128, "finish", 0.003, 0.0014)
    box(0, 0.0213, 0.028, 0.012, 0.0008, 0.014, "dark", 0.0, m)
    box(0, 0.0219, 0.030, 0.006, 0.0006, 0.004, "neon", 0.0, m)
    neon_strip(m, 0.0129, 0.013, 0.010, 0.0005, 0.0012, 0.04)
    profile(m, [(-0.019, 0.016), (-0.006, 0.016), (-0.008, 0.032), (-0.011, h + 0.017), (-0.015, h + 0.017), (-0.016, 0.03)],
            0.0014, "finish", 0.002, 0.0005, -0.0164)
    box(0, h, -0.012, 0.0285, 0.0335, 0.0015, "glass", 0.0, m)
    box(0, h - 0.0168, -0.012, 0.0285, 0.0006, 0.0017, "neon", 0.0, m)
    turret(m, (0.0145, 0.016, 0.022), "x", 0.0046, 0.004, lit=True)
    return m, h


def glassdot():
    """Bezel-less micro dot: a bare pane on a sculpted low emitter base."""
    m = Mesh(); h = 0.031
    rail_clamp(m, 0.03)
    profile(m, [(-0.016, 0.008), (0.018, 0.008), (0.019, 0.0145), (0.013, 0.0168), (-0.012, 0.0168), (-0.017, 0.013)], 0.0112, "finish", 0.0025, 0.0012)
    profile(m, [(0.008, 0.016), (0.019, 0.016), (0.018, 0.0225), (0.010, 0.0225)], 0.0052, "finish", 0.002, 0.0008)   # emitter pod
    box(0, 0.0195, 0.0079, 0.0044, 0.0026, 0.0006, "neon_red", 0.0, m)
    box(0, 0.0182, -0.008, 0.0245, 0.0034, 0.0028, "smoke", 0.0, m)                    # glass foot
    box(0, h, -0.008, 0.0245, 0.0215, 0.0016, "glass", 0.0, m)
    box(0, h - 0.0109, -0.008, 0.0245, 0.0006, 0.0018, "neon", 0.0, m)
    box(0.0113, 0.0125, 0.004, 0.0012, 0.0036, 0.010, "rubber", 0.0004, m)
    neon_strip(m, -0.0113, 0.0125, 0.0, 0.0005, 0.001, 0.02)
    return m, h


def holopane():
    """Hologram pane HUD: slim sculpted housing, one big frameless pane fed by a projector window."""
    m = Mesh(); h = 0.038
    rail_clamp(m, 0.05)
    profile(m, [(-0.020, 0.008), (0.044, 0.008), (0.046, 0.020), (0.040, 0.0245), (-0.014, 0.0245), (-0.021, 0.018)], 0.0142, "finish", 0.0035, 0.0015)
    for sx in (-1, 1):
        neon_strip(m, sx * 0.0143, 0.016, 0.012, 0.0005, 0.0014, 0.05)
        box(sx * 0.0143, 0.012, 0.036, 0.0008, 0.004, 0.010, "rubber", 0.0003, m)
    box(0, 0.0248, 0.030, 0.016, 0.0007, 0.024, "dark", 0.0, m)
    box(0, 0.0252, 0.033, 0.010, 0.0005, 0.008, "neon", 0.0, m)                       # projector window
    for z in (0.018, 0.040):
        screw(m, 0, 0.025, z, "y", 0.001)
    box(0, 0.0175, -0.022, 0.0345, 0.0105, 0.0022, "smoke", 0.0, m)                    # glass fin
    box(0, h, -0.022, 0.0345, 0.0325, 0.0018, "glass", 0.0, m)
    box(0, h - 0.0165, -0.022, 0.0345, 0.0006, 0.002, "neon", 0.0, m)
    qd_lever(m, 0.0, 0.0, 0.03)
    return m, h


def projector():
    """Holo projector: no glass at all - two swept emitter prongs throw a floating reticle between them."""
    m = Mesh(); h = 0.036
    rail_clamp(m, 0.045)
    profile(m, [(-0.022, 0.008), (0.034, 0.008), (0.036, 0.016), (0.030, 0.0215), (-0.010, 0.0215), (-0.024, 0.0155)], 0.0132, "finish", 0.003, 0.0014)
    for sx in (-1, 1):
        profile(m, [(-0.022, 0.016), (-0.006, 0.016), (-0.010, 0.032), (-0.012, h + 0.016), (-0.018, h + 0.017), (-0.021, 0.034)],
                0.0016, "finish", 0.003, 0.0005, sx * 0.0142 - 0.0016)
        neon_strip(m, sx * 0.0124, h + 0.002, -0.0145, 0.0006, 0.022, 0.0035)          # emitter strips facing in
        neon_strip(m, sx * 0.0142, 0.02, -0.004, 0.0005, 0.0012, 0.03)
    box(0, 0.0218, 0.022, 0.012, 0.0008, 0.014, "dark", 0.0, m)
    box(0, 0.0224, 0.022, 0.007, 0.0005, 0.008, "neon", 0.0, m)
    turret(m, (0.0134, 0.014, 0.018), "x", 0.0042, 0.004, lit=True)
    return m, h


def dataglass():
    """Data-glass 2x: wide smart pane with a slim top bar and side rods, sculpted base with a status window."""
    m = Mesh(); h = 0.040
    rail_clamp(m, 0.06)
    profile(m, [(-0.032, 0.008), (0.040, 0.008), (0.042, 0.020), (0.034, 0.0255), (-0.022, 0.0255), (-0.034, 0.018)], 0.0152, "finish", 0.004, 0.0016)
    box(0, 0.0258, 0.020, 0.020, 0.0007, 0.024, "smoke", 0.0, m)
    box(0, 0.0255, 0.020, 0.016, 0.0004, 0.018, "neon", 0.0, m)
    for sx in (-1, 1):
        cyl_axis((sx * 0.0198, 0.024, -0.024), (sx * 0.0198, h + 0.0132, -0.024), 0.0012, "steel", 10, m)
        neon_strip(m, sx * 0.0153, 0.014, 0.004, 0.0005, 0.0012, 0.06)
    box(0, h, -0.024, 0.0405, 0.0285, 0.002, "glass", 0.0, m)
    housing(m, 0.0215, h + 0.0136, h + 0.0168, -0.027, -0.021, 0.0012, "finish", 0.0006)
    box(0, h + 0.0134, -0.024, 0.038, 0.0005, 0.0022, "neon", 0.0, m)
    housing(m, 0.0205, 0.0225, 0.0265, -0.027, -0.021, 0.0012, "finish", 0.0006)
    qd_lever(m, 0.0, 0.0, 0.032)
    return m, h


def mro():
    """Wide-field tube dot: flared objective with a lit rim, sculpted cantilever mount, capped turrets."""
    m = Mesh(); h = 0.040
    rail_clamp(m, 0.04)
    profile(m, [(-0.018, 0.008), (0.020, 0.008), (0.016, h - 0.012), (-0.012, h - 0.012)], 0.0095, "finish", 0.003, 0.0012)
    lathe([(-0.035, 0.0176), (-0.032, 0.0188), (-0.019, 0.0188), (-0.012, 0.0164), (0.016, 0.0150), (0.0245, 0.0150)], "finish", 44, 0, h, m, caps=False)
    tube(-0.035, 0.0245, 0.0150, 0.0160, 0, h, "finish", 44, m)
    tube(-0.0356, -0.0346, 0.0168, 0.0190, 0, h, "neon", 44, m)
    lathe([(0.017, 0.0154), (0.0245, 0.0154)], "rubber", 44, 0, h, m, caps=False)
    for z in np.linspace(-0.008, 0.012, 4):
        lathe([(z - 0.0005, 0.01535), (z + 0.0005, 0.01535)], "dark", 44, 0, h, m, caps=False)
    disc(-0.026, 0.0155, 0, h, "glass", 32, m)
    disc(0.020, 0.0140, 0, h, "glass", 32, m, normal=-1)
    turret(m, (0, h + 0.0148, 0.004), "y", 0.0062, 0.007)
    turret(m, (0.0148, h, 0.004), "x", 0.0062, 0.007, lit=True)
    return m, h


def prism():
    """2x prism: faceted sculpted body, rubber eyepiece, lit objective rim."""
    m = Mesh(); h = 0.036
    rail_clamp(m, 0.05)
    profile(m, [(-0.034, 0.008), (0.032, 0.008), (0.034, 0.018), (-0.036, 0.018)], 0.0168, "finish", 0.003, 0.0014)
    extrude_z(rounded([(-0.0172, 0.018), (0.0172, 0.018), (0.0192, 0.048), (0.0132, 0.0565), (-0.0132, 0.0565), (-0.0192, 0.048)], 0.0035, 3),
              -0.035, 0.031, "finish", 0.002, 30, m)
    for sx in (-1, 1):
        box(sx * 0.0186, 0.034, -0.002, 0.0007, 0.016, 0.046, "dark", 0.0, m)
        neon_strip(m, sx * 0.0175, 0.019, -0.002, 0.0005, 0.0012, 0.05)
    lathe([(-0.045, 0.0168), (-0.035, 0.0168)], "finish", 40, 0, h, m)
    tube(-0.0458, -0.0448, 0.0146, 0.0172, 0, h, "neon", 40, m)
    lathe([(0.031, 0.0148), (0.041, 0.0148), (0.043, 0.0135)], "rubber", 40, 0, h, m)
    disc(-0.0455, 0.0146, 0, h, "glass", 32, m, normal=-1)
    disc(0.0432, 0.0126, 0, h, "glass", 32, m)
    turret(m, (0.0192, h, -0.002), "x", 0.0066, 0.007, lit=True)
    turret(m, (0, 0.0565, -0.002), "y", 0.0062, 0.006)
    return m, h


def lpvo():
    m, h = scope(0.27, 0.0185, 0.044, "lpvo")
    lathe([(0.066, 0.0212), (0.084, 0.0212)], "rubber", 36, 0, 0.044, m)          # magnification ring
    for k in range(16):
        a = k * math.pi / 8
        box(math.cos(a) * 0.0213, 0.044 + math.sin(a) * 0.0213, 0.075, 0.0012, 0.0012, 0.016, "dark", 0.0, m)
    profile(m, [(0.072, 0.044), (0.082, 0.044), (0.081, 0.069), (0.074, 0.069)], 0.002, "steel", 0.0015, 0.0004, 0.0195)   # throw lever
    return m, h


# ------------------------------------------------------------------ muzzle devices (lengths match MUZZLE_LEN)
def comp():
    m = Mesh()
    lathe([(-0.052, 0.0104), (-0.0505, 0.0116), (-0.010, 0.0118), (-0.006, 0.0124), (-0.001, 0.0124), (0.0, 0.0110)], "steel", 32, 0, 0, m)
    for k in range(3):                                         # angled top ports
        box(0, 0.0112, -0.014 - k * 0.011, 0.0094, 0.0016, 0.0048, "dark", 0.0, m)
    for sx in (-1, 1):
        for k in range(2):
            box(sx * 0.0112, 0.002, -0.022 - k * 0.014, 0.0016, 0.0074, 0.0085, "dark", 0.0, m)
    knurl_ring(m, -0.006, -0.001, 0.0124, n=20)
    disc(-0.0522, 0.0058, 0, 0, "dark", 16, m, normal=-1)
    return m


def suppressor(pistol=False):
    """Multi-section can: knurled mount collar, flowing body with machined rings, stepped flash cap."""
    m = Mesh(); r = 0.0155 if pistol else 0.0195; L = 0.13 if pistol else 0.18
    lathe([(-L, r * 0.52), (-L + 0.0015, r * 0.8), (-L + 0.006, r * 0.95), (-L + 0.012, r), (-0.028, r), (-0.022, r * 0.86),
           (-0.010, r * 0.8), (0.0, r * 0.66)], "finish", 40, 0, 0, m)
    for z in np.linspace(-L + 0.02, -0.035, 6):
        lathe([(z - 0.0006, r * 1.004), (z + 0.0006, r * 1.004)], "dark", 40, 0, 0, m)
    lathe([(-L + 0.0125, r * 1.006), (-L + 0.0145, r * 1.006)], "neon", 40, 0, 0, m)
    lathe([(-0.022, r * 0.88), (-0.008, r * 0.82)], "steel", 32, 0, 0, m)
    knurl_ring(m, -0.021, -0.009, r * 0.85, n=22)
    for k in range(6):                                          # flash-cap vents
        a = k * math.pi / 3 + math.pi / 6
        box(math.cos(a) * r * 0.62, math.sin(a) * r * 0.62, -L - 0.0002, 0.003, 0.003, 0.001, "dark", 0.0, m)
    disc(-L - 0.0005, r * 0.3, 0, 0, "dark", 20, m, normal=-1)
    return m


def brake():
    m = Mesh()
    extrude_z(rounded([(-0.0135, -0.0125), (0.0135, -0.0125), (0.0138, 0.0110), (0.0080, 0.0138), (-0.0080, 0.0138), (-0.0138, 0.0110)], 0.004, 3),
              -0.066, -0.004, "steel", 0.0015, 30, m)
    lathe([(-0.004, 0.0122), (0.0, 0.0112)], "steel", 28, 0, 0, m)
    for sx in (-1, 1):
        for k in range(3):
            box(sx * 0.0136, -0.0005, -0.016 - k * 0.016, 0.0018, 0.0128, 0.0085, "dark", 0.0, m)
        neon_strip(m, sx * 0.0139, 0.0085, -0.035, 0.0005, 0.0009, 0.05)
    box(0, 0.0138, -0.035, 0.008, 0.0007, 0.040, "dark", 0.0, m)
    disc(-0.0662, 0.006, 0, 0, "dark", 16, m, normal=-1)
    return m


def choke():
    m = Mesh()
    lathe([(-0.045, 0.0126), (-0.043, 0.0142), (-0.008, 0.0142), (-0.004, 0.0148), (0.0, 0.0132)], "steel", 32, 0, 0, m)
    for z in (-0.038, -0.032, -0.026):
        lathe([(z - 0.0012, 0.0148), (z + 0.0012, 0.0148)], "steel", 32, 0, 0, m)
    knurl_ring(m, -0.008, -0.002, 0.0148, n=22)
    tube(-0.0453, -0.0446, 0.0108, 0.0128, 0, 0, "neon", 32, m)
    return m


def flashhider():
    """Three-prong hider with real separated tines."""
    m = Mesh()
    lathe([(-0.022, 0.0108), (-0.006, 0.0112), (-0.002, 0.0118), (0.0, 0.0098)], "steel", 32, 0, 0, m)
    for k in range(3):
        a = math.pi / 2 + k * 2 * math.pi / 3
        t = Mesh()
        extrude_z(rounded([(-0.0042, 0.0062), (0.0042, 0.0062), (0.0032, 0.0112), (-0.0032, 0.0112)], 0.0012, 2), -0.050, -0.021, "steel", 0.0008, 30, t)
        m.extend(t, T_rot("z", a - math.pi / 2))
    lathe([(-0.022, 0.0058), (-0.006, 0.0058)], "dark", 20, 0, 0, m)
    return m


def linear():
    m = Mesh()
    lathe([(-0.060, 0.0124), (-0.0585, 0.0138), (-0.006, 0.0138), (-0.002, 0.0132), (0.0, 0.0118)], "steel", 36, 0, 0, m)
    for k in range(12):
        a = k * math.pi / 6
        box(math.cos(a) * 0.0137, math.sin(a) * 0.0137, -0.044, 0.0024, 0.0024, 0.012, "dark", 0.0, m)
    lathe([(-0.030, 0.01395), (-0.028, 0.01395)], "neon", 36, 0, 0, m)
    knurl_ring(m, -0.012, -0.004, 0.0138, n=24)
    disc(-0.0602, 0.0092, 0, 0, "dark", 20, m, normal=-1)
    return m


def duckbill():
    m = Mesh()
    lathe([(-0.032, 0.0135), (-0.028, 0.0146), (-0.004, 0.0146), (0.0, 0.0136)], "steel", 32, 0, 0, m)
    extrude_z(rounded([(-0.020, -0.0055), (0.020, -0.0055), (0.020, 0.0055), (-0.020, 0.0055)], 0.0035, 3), -0.070, -0.030, "steel", 0.0012, 30, m)
    box(0, 0, -0.0702, 0.032, 0.0035, 0.002, "dark", 0.0, m)
    knurl_ring(m, -0.012, -0.004, 0.0146, n=22)
    return m


def tacbrake():
    m = Mesh()
    extrude_z(rounded([(-0.0145, -0.0122), (0.0145, -0.0122), (0.0145, 0.0122), (-0.0145, 0.0122)], 0.0045, 3), -0.070, -0.004, "steel", 0.0016, 30, m)
    lathe([(-0.004, 0.0122), (0.0, 0.0112)], "steel", 28, 0, 0, m)
    for sx in (-1, 1):
        for k in range(4):
            box(sx * 0.0146, 0.0, -0.013 - k * 0.0145, 0.0016, 0.0164, 0.0078, "dark", 0.0, m)
    for k in range(3):
        box(0, 0.0123, -0.021 - k * 0.0145, 0.010, 0.0014, 0.0048, "dark", 0.0, m)
    box(0, -0.0124, -0.037, 0.012, 0.0007, 0.05, "dark", 0.0, m)
    for sx in (-1, 1):
        neon_strip(m, sx * 0.0147, 0.0105, -0.037, 0.0005, 0.0009, 0.058)
    return m


def osprey():
    m = Mesh()
    lathe([(-0.018, 0.0122), (-0.002, 0.0124), (0.0, 0.0112)], "steel", 28, 0, 0, m)
    knurl_ring(m, -0.016, -0.004, 0.0124, n=20)
    tmp = Mesh()
    lathe([(-0.170, 0.012), (-0.168, 0.0185), (-0.163, 0.0200), (-0.024, 0.0200), (-0.018, 0.0150)], "finish", 40, 0, 0, tmp)
    for z in np.linspace(-0.15, -0.04, 5):
        lathe([(z - 0.0006, 0.0202), (z + 0.0006, 0.0202)], "dark", 40, 0, 0, tmp)
    lathe([(-0.1605, 0.02025), (-0.1585, 0.02025)], "neon", 40, 0, 0, tmp)
    m.extend(tmp, chain(T_translate(0, -0.007, 0), T_scale(1.0, 1.35, 1.0)))
    disc(-0.1705, 0.004, 0, 0, "dark", 16, m, normal=-1)
    return m


def heavysup():
    m = Mesh(); r = 0.0225; L = 0.24
    lathe([(-L, r * 0.55), (-L + 0.002, r * 0.85), (-L + 0.008, r * 0.97), (-L + 0.014, r), (-0.036, r), (-0.028, r * 0.84),
           (-0.010, r * 0.78), (0.0, r * 0.68)], "finish", 44, 0, 0, m)
    for z in np.linspace(-L + 0.03, -0.05, 9):                    # heat-sink fins
        lathe([(z - 0.0012, r * 1.03), (z + 0.0012, r * 1.03)], "carbon", 44, 0, 0, m)
    lathe([(-L + 0.016, r * 1.005), (-L + 0.019, r * 1.005)], "neon", 44, 0, 0, m)
    knurl_ring(m, -0.026, -0.010, r * 0.82, n=24)
    disc(-L - 0.0005, r * 0.25, 0, 0, "dark", 20, m, normal=-1)
    return m


# ------------------------------------------------------------------ underbarrel
def _grip_column(m, length, r, grooves=4):
    """Vertical foregrip body with finger grooves, rubber bands and a lit end cap (built along +Z, rotated down)."""
    prof = [(0.0, r * 0.94), (0.004, r)]
    for k in range(grooves):
        z = 0.012 + k * (length - 0.02) / grooves
        prof += [(z, r * 1.02), (z + 0.006, r * 0.93), (z + 0.012, r * 1.02)]
    prof += [(length - 0.006, r * 1.04), (length - 0.002, r * 0.98), (length, r * 0.6)]
    g = lathe(prof, "polymer", 32)
    for k in range(grooves):
        z = 0.009 + k * (length - 0.02) / grooves
        lathe([(z, r * 1.035), (z + 0.003, r * 1.035)], "rubber", 32, 0, 0, g)
    lathe([(length - 0.0045, r * 1.045), (length - 0.0035, r * 1.045)], "neon", 32, 0, 0, g)
    disc(length + 0.0002, r * 0.5, 0, 0, "steel", 20, g)
    m.extend(g, chain(T_translate(0, -0.010, 0.0), T_rot("x", math.pi / 2)))


def vgrip():
    m = Mesh(); under_rail(m, 0.04)
    _grip_column(m, 0.095, 0.0152, 4)
    return m


def stubby():
    m = Mesh(); under_rail(m, 0.035)
    _grip_column(m, 0.05, 0.0158, 2)
    return m


def agrip():
    m = Mesh(); under_rail(m, 0.06)
    P = [(0.032, -0.008), (-0.038, -0.008), (-0.050, -0.026), (-0.056, -0.040), (-0.046, -0.047), (-0.036, -0.040), (0.020, -0.020)]
    profile(m, P, 0.0082, "polymer", 0.005, 0.0025)
    for k in range(4):
        box(0, -0.0205 - k * 0.0018, 0.008 - k * 0.012, 0.0172, 0.0016, 0.006, "rubber", 0.0005, m)
    for sx in (-1, 1):
        neon_strip(m, sx * 0.0083, -0.016, -0.012, 0.0005, 0.0011, 0.03)
    return m


def laser():
    """Dual-emitter laser module: sculpted housing with rubber switch pad and lit indicators."""
    m = Mesh()
    box(0.004, 0.0, 0.0, 0.008, 0.026, 0.040, "finish", 0.0012, m)
    profile(m, [(-0.038, -0.016), (0.026, -0.016), (0.030, -0.006), (0.030, 0.012), (0.024, 0.017), (-0.032, 0.017), (-0.038, 0.010)],
            0.016, "tan", 0.004, 0.002, 0.008)
    box(0.024, 0.0175, 0.012, 0.016, 0.002, 0.020, "rubber", 0.0008, m)
    box(0.024, 0.0, 0.020, 0.0326, 0.0006, 0.014, "dark", 0.0, m)
    for dy in (-0.008, 0.008):
        lathe([(-0.042, 0.0058), (-0.038, 0.0058)], "steel", 20, 0.024, dy, m)
        disc(-0.0423, 0.0046, 0.024, dy, "lens" if dy > 0 else "emit", 20, m, normal=-1)
        tube(-0.0425, -0.0418, 0.0046, 0.0060, 0.024, dy, "neon" if dy > 0 else "neon_red", 20, m)
    neon_strip(m, 0.0402, 0.006, -0.01, 0.0005, 0.0012, 0.03)
    for z in (-0.02, 0.012):
        screw(m, 0.0402, -0.008, z, "x", 0.0011)
    return m


def bipod():
    m = Mesh(); under_rail(m, 0.03)
    housing(m, 0.020, -0.024, -0.008, -0.016, 0.016, 0.004, "steel", 0.0015)
    turret(m, (0.020, -0.016, 0.0), "x", 0.0048, 0.005)
    for sx in (-1, 1):
        cyl_axis((sx * 0.014, -0.020, -0.004), (sx * 0.016, -0.023, -0.12), 0.0048, "steel", 14, m)     # upper leg
        cyl_axis((sx * 0.016, -0.023, -0.12), (sx * 0.0165, -0.024, -0.20), 0.0038, "alu", 14, m)       # extension
        lathe([(-0.124, 0.0056), (-0.116, 0.0056)], "neon", 16, sx * 0.016, -0.023, m)
        cyl_axis((sx * 0.0165, -0.024, -0.198), (sx * 0.0165, -0.024, -0.214), 0.0068, "rubber", 14, m)
    return m


def stubby_light_head(m, cx, cy, z_front):
    lathe([(z_front, 0.0150), (z_front + 0.004, 0.0156), (z_front + 0.012, 0.0156), (z_front + 0.02, 0.0128)], "finish", 32, cx, cy, m)
    knurl_ring(m, z_front + 0.004, z_front + 0.011, 0.0157, cx, cy, n=24)
    disc(z_front - 0.0002, 0.0132, cx, cy, "lens", 24, m, normal=-1)
    tube(z_front - 0.0006, z_front + 0.0004, 0.0128, 0.0152, cx, cy, "neon", 32, m)


def weapon_light():
    m = Mesh()
    box(0.004, 0.0, 0.0, 0.008, 0.024, 0.030, "finish", 0.0012, m)
    lathe([(-0.040, 0.0126), (0.020, 0.0126), (0.024, 0.011)], "finish", 32, 0.022, 0.0, m)
    for z in np.linspace(-0.032, 0.012, 8):
        lathe([(z - 0.0008, 0.0129), (z + 0.0008, 0.0129)], "dark", 32, 0.022, 0.0, m)
    stubby_light_head(m, 0.022, 0.0, -0.060)
    cyl_axis((0.022, 0.0, 0.024), (0.022, 0.0, 0.031), 0.0062, "rubber", 16, m)
    return m


def handstop():
    m = Mesh(); under_rail(m, 0.04)
    profile(m, [(0.018, -0.008), (-0.010, -0.008), (-0.020, -0.020), (-0.024, -0.028), (-0.016, -0.031), (-0.008, -0.022), (0.010, -0.014)], 0.0062, "polymer", 0.004, 0.0022)
    neon_strip(m, 0.0063, -0.017, -0.006, 0.0005, 0.001, 0.016)
    neon_strip(m, -0.0063, -0.017, -0.006, 0.0005, 0.001, 0.016)
    return m


def grippod():
    m = Mesh(); under_rail(m, 0.04)
    _grip_column(m, 0.121, 0.0168, 5)
    housing(m, 0.0072, -0.137, -0.127, -0.006, 0.006, 0.002, "steel", 0.001)
    for sx in (-1, 1):
        box(sx * 0.0098, -0.124, 0.0, 0.0034, 0.014, 0.007, "rubber", 0.0012, m)
    return m


def plight():
    m = Mesh()
    housing(m, 0.012, -0.012, 0.0, -0.022, 0.02, 0.003, "finish", 0.0014)
    lathe([(-0.034, 0.0118), (0.012, 0.0118), (0.014, 0.0104)], "finish", 32, 0.0, -0.022, m)
    stubby_light_head(m, 0.0, -0.022, -0.052)
    box(0, -0.0123, 0.006, 0.010, 0.001, 0.008, "rubber", 0.0003, m)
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
