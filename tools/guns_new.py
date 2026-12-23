"""Third gun batch for Future Front: AN-94, PP-19 Bizon, MAC-10, PKM, MG3, Ultimax 100, FAL, Mk 12 SPR,
CheyTac Intervention, WA2000 and VSS Vintorez (imported by gunsmith.py). Same parts kit and detail level as the others."""
import math
import numpy as np
from meshkit import *
import sights as SG
from gunsmith import extrude_z, octagon, side_x, rounded, RAIL_H, curve_mag, neon, sights
from guns_more import (barrels, generic_stocks, ar_grip, trigger, box_mag, mags_from, drum, flip_meta, yl_of,
                       skeleton_stock, set_stocks)


def ak_receiver(b, W, z_front, z_back, mat="finish"):
    """Stamped Kalashnikov-pattern receiver with dust cover, rivets and ejection port."""
    side_x(b, [(z_back, -0.040), (z_back, 0.010), (z_front, 0.010), (z_front, -0.040)], W, mat, 0.0015)
    side_x(b, rounded([(z_back - 0.002, 0.010), (z_back - 0.002, 0.020), (z_back - 0.015, 0.027), (z_front + 0.045, 0.027),
                       (z_front + 0.045, 0.010)], 0.004, 3), W - 0.0008, mat, 0.004, 40)
    for k in range(6):
        box(0, 0.0275, z_back - 0.03 - k * 0.010, 0.012, 0.0008, 0.003, "dark", 0.0, b)
    for sx in (1, -1):
        for (z, y) in [(z_front + 0.015, -0.010), (z_front + 0.015, -0.028), (z_front + 0.030, -0.028), (z_back - 0.015, -0.012),
                       (z_back - 0.015, -0.030), (z_back - 0.030, -0.030)]:
            cyl_axis((sx * W, y, z), (sx * (W + 0.0012), y, z), 0.0018, "steel", 8, b)
    box(W + 0.0002, 0.006, (z_front + z_back) * 0.5, 0.0008, 0.009, 0.075, "dark", 0.0, b)


def belt_box(m, z, y, w, h, d, xo=0.0, mat="finish", belt=True):
    """Ammo box hung off the left of a belt-fed gun, with a short run of linked rounds into the feed tray."""
    box(-0.012 + xo, y, z, w, h, d, mat, 0.008, m)
    box(-0.012 + xo, y - h / 2 + 0.004, z, w + 0.004, 0.006, d + 0.004, "polymer", 0.002, m)        # skid
    box(-0.012 + xo - w / 2 - 0.001, y + 0.01, z, 0.002, h * 0.45, d * 0.6, "dark", 0.0, m)          # label recess
    if belt:
        for k in range(5):
            zz = z - d * 0.3 + k * d * 0.15
            cyl_axis((-0.004 + xo, y + h / 2 + 0.006, zz), (-0.022 + xo, y + h / 2 + 0.010 + k * 0.003, zz), 0.0045, "brass", 10, m)
            box(-0.013 + xo, y + h / 2 + 0.008 + k * 0.0015, zz, 0.006, 0.010, 0.004, "steel", 0.0005, m)


def mags_belt(g, z, y, w, h, d):
    m = Mesh(); belt_box(m, z, y, w, h, d); g["mag_std"] = m
    m = Mesh(); belt_box(m, z, y - 0.025, w, h + 0.05, d); g["mag_ext"] = m
    m = Mesh(); belt_box(m, z, y - 0.035, w + 0.01, h + 0.07, d + 0.02); g["mag_quad"] = m
    m = Mesh(); belt_box(m, z, y, w, h, d); box(0.016, y, z, 0.006, 0.03, 0.05, "steel", 0.001, m); g["mag_fast"] = m
    m = Mesh(); belt_box(m, z, y - 0.03, w + 0.02, h + 0.06, d + 0.03, mat="polymer"); g["mag_drum"] = m


def bipod_folded(b, z0, z1, y, mat="steel"):
    for sx in (-1, 1):
        cyl_axis((sx * 0.012, y, z0), (sx * 0.015, y - 0.008, z1), 0.0042, mat, 8, b)
        box(sx * 0.015, y - 0.008, z1 - 0.006, 0.008, 0.008, 0.012, "rubber", 0.002, b)
    box(0, y + 0.004, z0, 0.03, 0.012, 0.02, "finish", 0.002, b)


# ===================================================================== AN-94 "Abakan"
def build_an94():
    g = {}; b = Mesh()
    W = 0.0135
    ak_receiver(b, W, -0.17, 0.095)
    picatinny(-0.13, 0.08, 0.027, 0, "finish", b)
    # angled magazine well: the Abakan's mag sits canted 15 degrees to the right
    box(0, -0.050, -0.070, 0.030, 0.022, 0.060, "finish", 0.002, b)
    trigger(b, 0.012, -0.040, 0.060)
    P = [(0.032, -0.040), (0.068, -0.040), (0.092, -0.128), (0.086, -0.140), (0.060, -0.140), (0.042, -0.060)]
    side_x(b, rounded(P, 0.008, 3), 0.0135, "polymer", 0.003, 35)
    for k in range(5):
        box(0, -0.06 - k * 0.015, 0.072 + k * 0.004, 0.0275, 0.0015, 0.008, "dark", 0.0, b)         # grip ribs
    # long polymer handguard with lightening slots + bottom rail
    hg = rounded([(-0.025, -0.026), (0.025, -0.026), (0.025, 0.010), (-0.025, 0.010)], 0.011, 3)
    extrude_z(hg, -0.42, -0.17, "polymer", 0.004, 35, b)
    for z in np.linspace(-0.40, -0.20, 6):
        for sx in (-1, 1):
            box(sx * 0.0253, -0.006, z, 0.001, 0.014, 0.022, "dark", 0.0, b)
    picatinny(-0.40, -0.22, -0.026, 0, "finish", b, "bottom")
    lathe([(-0.46, 0.0085), (-0.17, 0.0085)], "finish", 18, 0, 0.026, b)                        # gas tube
    box(0, 0.010, -0.455, 0.022, 0.036, 0.030, "finish", 0.002, b)                               # gas block
    box(0, 0.026, -0.455, 0.016, 0.010, 0.020, "steel", 0.001, b)
    # selector + bolt (charging handle rides on the right)
    extrude([(0.075, -0.004), (-0.050, -0.002), (-0.055, -0.010), (0.070, -0.018)], W, W + 0.002, "steel", 0.0004, mesh=b)
    bolt = Mesh()
    box(W - 0.0004, 0.006, -0.040, 0.0012, 0.007, 0.07, "steel", 0.0003, bolt)
    cyl_axis((W, 0.006, -0.082), (W + 0.020, 0.008, -0.082), 0.0032, "steel", 10, bolt)
    cyl_axis((W + 0.016, 0.008, -0.082), (W + 0.025, 0.0085, -0.082), 0.0050, "steel", 12, bolt)
    g["bolt"] = bolt
    neon(b, -0.0254, -0.0248, -0.004, -0.40, -0.20)
    neon(b, -W - 0.0006, -W, -0.024, -0.14, 0.06)
    g["body"] = b
    # side-folding skeletal polymer stock
    st = Mesh()
    box(0, 0.0, 0.103, 0.030, 0.034, 0.020, "polymer", 0.003, st)
    side_x(st, rounded([(0.11, 0.012), (0.34, 0.004), (0.355, -0.008), (0.355, -0.125), (0.335, -0.130), (0.30, -0.10),
                        (0.15, -0.042), (0.11, -0.030)], 0.009, 3), 0.017, "polymer", 0.003, 35)
    side_x(st, rounded([(0.15, -0.006), (0.30, -0.010), (0.31, -0.075), (0.27, -0.082)], 0.008, 3), 0.0175, "dark", 0.0)
    box(0, -0.06, 0.36, 0.038, 0.135, 0.009, "rubber", 0.002, st)
    g["stock_std"] = st
    g["stock_light"] = skeleton_stock(0.11, 0.004, 0.20, 0.012)
    hv = Mesh(); hv.extend(st); box(0, 0.024, 0.24, 0.024, 0.014, 0.10, "polymer", 0.003, hv)      # with cheek riser
    g["stock_heavy"] = hv
    barrels(g, -0.56, 0.0095, -0.42)
    g["_magz"] = -0.070
    def mag(m, k, xo):   # canted AK-style mag
        curve_mag(m, -0.100, -0.040, -0.040, 0.11 * k, 0.065 * k, 0.025, xo, "polymer")
    mags_from(g, mag)
    cs = Mesh()      # 60-round casket mag (unique attachment)
    curve_mag(cs, -0.104, -0.036, -0.040, 0.16, 0.06, 0.044, 0.0, "polymer", segs=6)
    for k in range(4):
        box(0.0, -0.10 - k * 0.03, -0.068 - k * 0.012, 0.046, 0.002, 0.050, "dark", 0.0, cs)
    g["mag_quad"] = cs
    drum(g, -0.07, -0.13, 0.054)
    irons = Mesh(); SG.flip_front_ears(irons, -0.43, 0.026 + 0.012, yl_of(0.027))
    box(0, 0.035, -0.43, 0.016, 0.018, 0.020, "finish", 0.002, irons)
    SG.hk_drum_rear(irons, 0.06, 0.027 + RAIL_H, yl_of(0.027)); g["irons"] = irons
    g["muzzle_default"] = "lugs"
    meta = dict(mount_optic=[0, 0.027 + RAIL_H, -0.03], mount_under=[0, -0.026 - RAIL_H, -0.33], mount_laser=[0.025, -0.006, -0.34],
                grip=[0, -0.08, 0.07], hand=[0, -0.02, -0.30], rail=True)
    return g, flip_meta(meta, 0.027, 0.06, -0.43, (-0.0140, -0.012, 0.02))


# ===================================================================== PP-19 Bizon
def build_bizon():
    g = {}; b = Mesh()
    W = 0.0125
    ak_receiver(b, W, -0.14, 0.085)
    box(0, 0.020, -0.120, 0.024, 0.020, 0.045, "finish", 0.0015, b)
    SG.ak_rear(b, -0.098, 0.044)
    trigger(b, 0.010, -0.040, 0.058)
    P = [(0.030, -0.040), (0.066, -0.040), (0.094, -0.126), (0.088, -0.138), (0.062, -0.138), (0.040, -0.058)]
    side_x(b, rounded(P, 0.008, 3), 0.0135, "polymer", 0.003, 35)
    # short barrel shroud
    lathe([(-0.31, 0.0135), (-0.30, 0.0145), (-0.15, 0.0145), (-0.14, 0.0135)], "finish", 24, 0, 0.002, b)
    for z in np.linspace(-0.29, -0.17, 5):
        for a in range(6):
            ang = a * math.pi / 3
            box(math.cos(ang) * 0.0146, 0.002 + math.sin(ang) * 0.0146, z, 0.003, 0.003, 0.010, "dark", 0.0, b)
    fz = -0.305
    box(0, 0.020, fz, 0.018, 0.020, 0.020, "finish", 0.002, b)
    SG.ak_front(b, fz, 0.028, 0.044)
    extrude([(0.075, -0.004), (-0.040, -0.002), (-0.045, -0.010), (0.070, -0.018)], W, W + 0.002, "steel", 0.0004, mesh=b)
    bolt = Mesh()
    box(W - 0.0004, 0.006, -0.040, 0.0012, 0.007, 0.06, "steel", 0.0003, bolt)
    cyl_axis((W, 0.006, -0.075), (W + 0.016, 0.007, -0.075), 0.0032, "steel", 10, bolt)
    cyl_axis((W + 0.013, 0.007, -0.075), (W + 0.022, 0.0075, -0.075), 0.0048, "steel", 12, bolt)
    g["bolt"] = bolt
    neon(b, -W - 0.0006, -W, -0.024, -0.12, 0.06)
    g["body"] = b
    # folding wire stock
    st = Mesh()
    for y in (0.004, -0.060):
        for sx in (-1, 1):
            cyl_axis((sx * 0.010, y, 0.09), (sx * 0.010, y - 0.010, 0.33), 0.0040, "steel", 8, st)
    box(0, -0.045, 0.335, 0.030, 0.10, 0.012, "steel", 0.002, st)
    box(0, -0.045, 0.343, 0.034, 0.11, 0.006, "rubber", 0.002, st)
    set_stocks(g, st)
    g["stock_light"] = skeleton_stock(0.09, 0.004, 0.19, 0.011)
    barrels(g, -0.34, 0.0080, -0.31, long_add=0.05, short_sub=0.02)
    # helical magazine under the barrel: a long ribbed cylinder that doubles as the fore-grip
    def helix(m, k, xo):
        L = 0.24 * k
        z0 = -0.07
        lathe([(z0 - L, 0.020), (z0 - L + 0.008, 0.024), (z0 - 0.010, 0.024), (z0, 0.019)], "polymer", 28, xo, -0.040, m)
        for i in range(int(14 * k)):
            z = z0 - 0.02 - i * 0.016
            lathe([(z - 0.0025, 0.0245), (z + 0.0025, 0.0245)], "dark", 28, xo, -0.040, m)
        box(xo, -0.020, z0 - 0.005, 0.020, 0.012, 0.03, "polymer", 0.002, m)             # latch block
        lathe([(z0 - L - 0.003, 0.012), (z0 - L, 0.016)], "steel", 20, xo, -0.040, m)
    m = Mesh(); helix(m, 1.0, 0.0); g["mag_std"] = m
    m = Mesh(); helix(m, 1.35, 0.0); g["mag_ext"] = m
    m = Mesh(); helix(m, 1.35, 0.0); g["mag_quad"] = m
    m = Mesh(); helix(m, 1.0, 0.0); box(0.0, -0.068, -0.15, 0.012, 0.008, 0.06, "steel", 0.001, m); g["mag_fast"] = m
    m = Mesh(); helix(m, 1.5, 0.0); g["mag_drum"] = m
    g["_magz"] = -0.18
    rail = Mesh(); box(0, 0.032, -0.03, 0.024, 0.008, 0.13, "finish", 0.0015, rail); picatinny(-0.09, 0.03, 0.036, 0, "finish", rail)
    g["optic_rail"] = rail
    irons = Mesh(); box(0, 0.036, -0.10, 0.002, 0.002, 0.002, "steel", 0.0, irons); g["irons"] = irons
    g["muzzle_default"] = "none"
    meta = dict(irons_h=0.044, mount_optic=[0, 0.036 + RAIL_H, -0.03], mount_under=[0, -0.066, -0.20], mount_laser=[0.016, 0.0, -0.24],
                grip=[0, -0.08, 0.07], hand=[0, -0.04, -0.22], rail=False)
    sights(meta, (0, 0.044, -0.098), (0, 0.044, fz), (-W - 0.001, -0.008, 0.02))
    meta["eye_d"] = 0.12
    return g, meta


# ===================================================================== MAC-10
def build_mac10():
    g = {}; b = Mesh()
    # boxy stamped upper + lower, grip doubles as the mag well
    side_x(b, rounded([(0.085, -0.010), (0.085, 0.024), (0.078, 0.030), (-0.135, 0.030), (-0.135, -0.010)], 0.003, 2), 0.0205, "finish", 0.002)
    side_x(b, rounded([(0.085, -0.010), (-0.135, -0.010), (-0.135, -0.034), (0.085, -0.034)], 0.003, 2), 0.0195, "finish", 0.002)
    for sx in (-1, 1):
        for z in (-0.12, -0.02, 0.07):
            cyl_axis((sx * 0.0205, 0.008, z), (sx * 0.0218, 0.008, z), 0.0020, "steel", 8, b)
    box(0, 0.032, -0.03, 0.006, 0.004, 0.16, "dark", 0.0, b)                                   # cocking slot
    picatinny(-0.12, 0.06, 0.030, 0, "finish", b)
    side_x(b, rounded([(-0.040, -0.034), (0.000, -0.034), (0.006, -0.155), (-0.036, -0.155)], 0.006, 3), 0.0175, "finish", 0.003, 35)
    for k in range(7):
        box(0, -0.05 - k * 0.014, -0.037, 0.036, 0.0015, 0.0015, "dark", 0.0, b)                # grip serrations
    trigger(b, -0.055, -0.036, 0.045)
    box(0, 0.026, -0.145, 0.026, 0.010, 0.020, "finish", 0.002, b)                             # front lug / sling
    # threaded barrel stub
    lathe([(-0.185, 0.0078), (-0.135, 0.0078)], "steel", 18, 0, 0.006, b)
    for k in range(6):
        lathe([(-0.183 + k * 0.007, 0.0083), (-0.180 + k * 0.007, 0.0083)], "dark", 18, 0, 0.006, b)
    bolt = Mesh()                                                                                # top cocking knob
    box(0, 0.036, 0.02, 0.012, 0.010, 0.014, "steel", 0.0015, bolt)
    box(0, 0.043, 0.02, 0.016, 0.004, 0.018, "steel", 0.001, bolt)
    g["bolt"] = bolt
    neon(b, -0.0206, -0.0200, 0.010, -0.12, 0.06)
    g["body"] = b
    # wire stock: collapsed / extended (unique attachment) / none
    def wire(m, ext):
        L = 0.24 if ext else 0.10
        for sx in (-1, 1):
            cyl_axis((sx * 0.016, 0.004, 0.085), (sx * 0.016, -0.010, 0.085 + L), 0.0032, "steel", 8, m)
        box(0, -0.040, 0.09 + L, 0.036, 0.09, 0.010, "steel", 0.002, m)
        box(0, -0.040, 0.096 + L, 0.038, 0.10, 0.005, "rubber", 0.002, m)
    st = Mesh(); wire(st, False); g["stock_std"] = st
    g["stock_light"] = Mesh()
    st2 = Mesh(); wire(st2, True); g["stock_heavy"] = st2
    barrels(g, -0.20, 0.0078, -0.135, long_add=0.05, short_sub=0.015)
    g["_magz"] = -0.02
    def mag(m, k, xo):
        P = [(-0.036, -0.140), (-0.004, -0.140), (-0.004, -0.150 - 0.09 * k), (-0.036, -0.150 - 0.09 * k)]
        side_x(m, P, 0.014, "steel", 0.0015, x0=xo - 0.014)
        box(xo, -0.152 - 0.09 * k, -0.020, 0.032, 0.008, 0.038, "polymer", 0.002, m)
    mags_from(g, mag)
    m = Mesh(); mag(m, 1.9, 0.0); g["mag_drum"] = m
    irons = Mesh(); SG.flip_front_ears(irons, -0.12, 0.030 + RAIL_H, yl_of(0.030)); SG.ar_rear(irons, 0.05, 0.030 + RAIL_H, yl_of(0.030)); g["irons"] = irons
    g["muzzle_default"] = "none"
    meta = dict(mount_optic=[0, 0.030 + RAIL_H, -0.03], mount_under=[0, -0.034, -0.10], mount_laser=[0.0205, -0.010, -0.10],
                grip=[0, -0.08, -0.02], hand=[0, -0.06, -0.12], rail=True)
    return g, flip_meta(meta, 0.030, 0.05, -0.12, (-0.0207, 0.006, 0.0))


# ===================================================================== PKM
def build_pkm():
    g = {}; b = Mesh()
    side_x(b, rounded([(0.12, -0.045), (0.12, 0.020), (0.10, 0.032), (-0.20, 0.032), (-0.20, -0.045)], 0.004, 2), 0.020, "finish", 0.003)
    box(0, 0.042, -0.02, 0.038, 0.016, 0.17, "finish", 0.003, b)                                 # feed cover
    for k in range(4):
        box(0, 0.051, -0.08 + k * 0.04, 0.030, 0.002, 0.010, "dark", 0.0, b)
    picatinny(-0.06, 0.06, 0.050, 0, "finish", b)
    box(-0.022, 0.012, -0.02, 0.003, 0.022, 0.07, "dark", 0.0, b)                                # feed port (left)
    for sx in (1, -1):
        for (z, y) in [(-0.18, -0.02), (-0.18, -0.036), (0.10, -0.02), (0.10, -0.036), (-0.04, -0.038)]:
            cyl_axis((sx * 0.020, y, z), (sx * 0.0212, y, z), 0.0020, "steel", 8, b)
    # gas tube + barrel with fluted heavy profile and carry handle
    lathe([(-0.62, 0.010), (-0.20, 0.010)], "finish", 18, 0, -0.022, b)
    box(0, -0.020, -0.60, 0.024, 0.030, 0.030, "finish", 0.002, b)
    box(0, 0.032, -0.26, 0.010, 0.032, 0.012, "finish", 0.002, b)
    box(0, 0.052, -0.22, 0.012, 0.012, 0.10, "wood", 0.003, b)
    box(0, 0.032, -0.18, 0.010, 0.032, 0.012, "finish", 0.002, b)
    bipod_folded(b, -0.58, -0.36, -0.032)
    # grip, trigger
    P = [(0.030, -0.045), (0.066, -0.045), (0.090, -0.132), (0.084, -0.144), (0.058, -0.144), (0.040, -0.062)]
    side_x(b, rounded(P, 0.008, 3), 0.0140, "plum", 0.003, 35)
    trigger(b, 0.012, -0.045, 0.060)
    bolt = Mesh()
    box(0.022, -0.012, -0.08, 0.008, 0.010, 0.020, "steel", 0.001, bolt)
    cyl_axis((0.022, -0.012, -0.08), (0.036, -0.012, -0.08), 0.005, "steel", 12, bolt)
    g["bolt"] = bolt
    neon(b, -0.0206, -0.0200, -0.010, -0.18, 0.10)
    g["body"] = b
    # skeletonised wooden PK stock
    st = Mesh()
    P = [(0.12, 0.020), (0.40, -0.010), (0.41, -0.022), (0.41, -0.14), (0.38, -0.15), (0.30, -0.09), (0.20, -0.085), (0.12, -0.045)]
    side_x(st, rounded(P, 0.009, 3), 0.018, "plum", 0.004, 35)
    side_x(st, rounded([(0.17, -0.010), (0.36, -0.025), (0.36, -0.10), (0.32, -0.10), (0.24, -0.06), (0.17, -0.055)], 0.009, 3), 0.0185, "dark", 0.0)
    box(0, -0.08, 0.415, 0.038, 0.13, 0.008, "steel", 0.002, st)
    set_stocks(g, st)
    g["stock_light"] = skeleton_stock(0.12, 0.010, 0.24, 0.015)
    barrels(g, -0.74, 0.0120, -0.20, heavy_r=0.016)
    g["_magz"] = -0.03
    mags_belt(g, -0.03, -0.095, 0.054, 0.11, 0.12)
    irons = Mesh(); SG.hk_hood_front(irons, -0.70, 0.004, yl_of(0.050)); SG.m249_rear(irons, 0.05, 0.050 + RAIL_H, yl_of(0.050)); g["irons"] = irons
    g["muzzle_default"] = "ak"
    meta = dict(mount_optic=[0, 0.050 + RAIL_H, -0.01], mount_under=[0, -0.045, -0.30], mount_laser=[0.020, -0.03, -0.30],
                grip=[0, -0.085, 0.07], hand=[0, -0.05, -0.26], rail=True)
    return g, flip_meta(meta, 0.050, 0.05, -0.70, (-0.0207, 0.010, 0.04))


# ===================================================================== MG3
def build_mg3():
    g = {}; b = Mesh()
    side_x(b, rounded([(0.10, -0.040), (0.10, 0.028), (0.08, 0.036), (-0.17, 0.036), (-0.17, -0.040)], 0.004, 2), 0.021, "finish", 0.003)
    box(0, 0.044, 0.00, 0.040, 0.014, 0.16, "finish", 0.003, b)                                  # feed cover
    picatinny(-0.06, 0.07, 0.051, 0, "finish", b)
    box(-0.023, 0.012, -0.03, 0.003, 0.024, 0.07, "dark", 0.0, b)
    # perforated barrel jacket: the MG3 signature
    lathe([(-0.58, 0.020), (-0.57, 0.022), (-0.18, 0.022), (-0.17, 0.020)], "finish", 28, 0, 0.004, b)
    for z in np.linspace(-0.56, -0.20, 12):
        for a in range(4):
            ang = math.pi / 4 + a * math.pi / 2
            box(math.cos(ang) * 0.0222, 0.004 + math.sin(ang) * 0.0222, z, 0.008, 0.008, 0.016, "dark", 0.0, b)
    box(0.024, 0.0, -0.18, 0.006, 0.030, 0.04, "finish", 0.002, b)                               # barrel-change latch
    bipod_folded(b, -0.55, -0.34, -0.020)
    box(0, 0.034, -0.56, 0.006, 0.030, 0.012, "finish", 0.001, b)                               # front post base
    P = [(0.020, -0.040), (0.056, -0.040), (0.080, -0.128), (0.074, -0.140), (0.048, -0.140), (0.030, -0.058)]
    side_x(b, rounded(P, 0.008, 3), 0.0140, "polymer", 0.003, 35)
    trigger(b, 0.004, -0.040, 0.06)
    bolt = Mesh()
    box(0.024, -0.008, -0.07, 0.008, 0.010, 0.018, "steel", 0.001, bolt)
    cyl_axis((0.024, -0.008, -0.07), (0.040, -0.008, -0.07), 0.0055, "steel", 12, bolt)
    g["bolt"] = bolt
    neon(b, -0.0216, -0.0210, -0.012, -0.16, 0.08)
    g["body"] = b
    st = Mesh()
    P = [(0.10, 0.030), (0.38, 0.004), (0.39, -0.010), (0.39, -0.12), (0.36, -0.125), (0.24, -0.07), (0.10, -0.040)]
    side_x(st, rounded(P, 0.010, 3), 0.019, "polymer", 0.004, 35)
    box(0, -0.06, 0.395, 0.040, 0.12, 0.010, "steel", 0.002, st)
    cyl_axis((0, -0.12, 0.33), (0, -0.20, 0.33), 0.005, "steel", 10, st)                          # butt monopod
    set_stocks(g, st)
    g["stock_light"] = skeleton_stock(0.10, 0.012, 0.24, 0.015)
    barrels(g, -0.66, 0.0105, -0.58, long_add=0.06, short_sub=0.04, heavy_r=0.015)
    g["_magz"] = -0.04
    def drum50(m, k, xo):            # 50-round assault drum (std) / belt boxes (bigger)
        if k < 1.2:
            box(-0.034 + xo, -0.03, -0.04, 0.010, 0.030, 0.030, "finish", 0.002, m)
            cyl_axis((-0.030 + xo, -0.075, -0.04), (-0.072 + xo, -0.075, -0.04), 0.052, "finish", 28, m)
            cyl_axis((-0.072 + xo, -0.075, -0.04), (-0.075 + xo, -0.075, -0.04), 0.040, "dark", 28, m)
        else:
            belt_box(m, -0.04, -0.09 - 0.03 * (k - 1), 0.054, 0.10 + 0.06 * (k - 1), 0.12, xo)
    mags_from(g, drum50)
    m = Mesh(); belt_box(m, -0.04, -0.12, 0.07, 0.15, 0.14, mat="polymer"); g["mag_drum"] = m
    irons = Mesh(); SG.blade_front(irons, -0.56, 0.046, yl_of(0.051)); SG.m249_rear(irons, 0.06, 0.051 + RAIL_H, yl_of(0.051)); g["irons"] = irons
    g["muzzle_default"] = "brake"
    meta = dict(mount_optic=[0, 0.051 + RAIL_H, -0.01], mount_under=[0, -0.020, -0.30], mount_laser=[0.024, 0.0, -0.30],
                grip=[0, -0.08, 0.06], hand=[0, -0.02, -0.26], rail=True)
    return g, flip_meta(meta, 0.051, 0.06, -0.56, (-0.0217, 0.012, 0.03))


# ===================================================================== Ultimax 100
def build_ultimax():
    g = {}; b = Mesh()
    lathe([(-0.18, 0.022), (-0.17, 0.024), (0.10, 0.024), (0.11, 0.022)], "finish", 28, 0, 0.004, b)  # round tube receiver
    picatinny(-0.12, 0.08, 0.028, 0, "finish", b)
    side_x(b, rounded([(0.10, -0.012), (-0.10, -0.012), (-0.10, -0.050), (0.10, -0.050)], 0.004, 2), 0.0165, "finish", 0.002)
    for z in np.linspace(-0.16, 0.08, 7):
        lathe([(z - 0.002, 0.0245), (z + 0.002, 0.0245)], "dark", 28, 0, 0.004, b)
    lathe([(-0.42, 0.016), (-0.41, 0.018), (-0.19, 0.018), (-0.18, 0.016)], "finish", 24, 0, 0.002, b)  # barrel shroud
    for z in np.linspace(-0.40, -0.21, 8):
        for sx in (-1, 1):
            box(sx * 0.0178, 0.002, z, 0.002, 0.008, 0.012, "dark", 0.0, b)
    # fixed vertical fore-grip (it ships with one) and folding bipod
    cyl_axis((0, -0.014, -0.30), (0, -0.115, -0.305), 0.0135, "polymer", 16, b)
    for k in range(5):
        lathe([(-0.05 - k * 0.016, 0.0142), (-0.046 - k * 0.016, 0.0142)], "dark", 16, 0, 0, Mesh())
    bipod_folded(b, -0.40, -0.24, -0.016)
    P = [(0.020, -0.050), (0.058, -0.050), (0.084, -0.138), (0.078, -0.150), (0.052, -0.150), (0.032, -0.068)]
    side_x(b, rounded(P, 0.008, 3), 0.0138, "polymer", 0.003, 35)
    trigger(b, 0.004, -0.050, 0.058)
    bolt = Mesh()
    box(0.024, 0.006, -0.07, 0.010, 0.010, 0.020, "steel", 0.001, bolt)
    cyl_axis((0.024, 0.006, -0.07), (0.036, 0.006, -0.07), 0.005, "steel", 12, bolt)
    g["bolt"] = bolt
    neon(b, -0.0170, -0.0164, -0.030, -0.09, 0.09)
    g["body"] = b
    generic_stocks(g, 0.11, 0.002)
    barrels(g, -0.52, 0.0100, -0.42, long_add=0.07, short_sub=0.04)
    g["_magz"] = -0.06
    def bdrum(m, k, xo):       # 100-round drum on the bottom (twin drum for the unique mag)
        box(xo, -0.060, -0.06, 0.024, 0.024, 0.05, "polymer", 0.002, m)
        r = 0.058 if k < 1.2 else 0.066
        cyl_axis((xo - 0.030, -0.12, -0.06), (xo + 0.030, -0.12, -0.06), r, "polymer", 32, m)
        for sx in (-1, 1):
            cyl_axis((xo + sx * 0.030, -0.12, -0.06), (xo + sx * 0.034, -0.12, -0.06), r * 0.75, "dark", 32, m)
        if k > 1.2:
            cyl_axis((xo - 0.030, -0.12, -0.06), (xo - 0.064, -0.12, -0.06), r * 0.92, "polymer", 32, m)
    mags_from(g, bdrum)
    m = Mesh(); bdrum(m, 1.5, 0.0); g["mag_drum"] = m
    irons = Mesh(); SG.flip_front_ears(irons, -0.40, 0.018 + 0.006, yl_of(0.028))
    box(0, 0.030, -0.40, 0.012, 0.020, 0.016, "finish", 0.002, irons)
    SG.ar_rear(irons, 0.06, 0.028 + RAIL_H, yl_of(0.028)); g["irons"] = irons
    g["muzzle_default"] = "a2"
    meta = dict(mount_optic=[0, 0.028 + RAIL_H, -0.03], mount_under=[0, -0.016, -0.36], mount_laser=[0.018, 0.0, -0.30],
                grip=[0, -0.09, 0.06], hand=[0, -0.07, -0.305], rail=True)
    return g, flip_meta(meta, 0.028, 0.06, -0.40, (-0.0172, -0.020, 0.04))


# ===================================================================== FN FAL
def build_fal():
    g = {}; b = Mesh()
    side_x(b, rounded([(0.10, -0.030), (0.10, 0.018), (0.085, 0.028), (-0.16, 0.028), (-0.16, -0.030)], 0.004, 2), 0.0140, "finish", 0.002)
    side_x(b, [(0.10, -0.030), (-0.10, -0.030), (-0.10, -0.050), (0.10, -0.050)], 0.0150, "finish", 0.002)
    for k in range(8):
        box(-0.0142, 0.010, -0.14 + k * 0.016, 0.001, 0.014, 0.008, "dark", 0.0, b)              # milling cuts
    picatinny(-0.14, 0.08, 0.028, 0, "finish", b)
    box(0.015, 0.010, -0.04, 0.001, 0.014, 0.07, "dark", 0.0, b)                                 # ejection port
    # wooden/composite handguard with vent holes + gas block + carry handle
    P = rounded([(-0.024, -0.030), (0.024, -0.030), (0.024, 0.012), (-0.024, 0.012)], 0.012, 3)
    extrude_z(P, -0.40, -0.16, "wood", 0.004, 35, b)
    for z in np.linspace(-0.38, -0.20, 5):
        for sx in (-1, 1):
            cyl_axis((sx * 0.024, -0.002, z), (sx * 0.0252, -0.002, z), 0.005, "dark", 12, b)
    box(0, 0.006, -0.42, 0.024, 0.034, 0.032, "finish", 0.002, b)
    cyl_axis((-0.016, 0.010, -0.42), (-0.024, 0.010, -0.42), 0.006, "steel", 12, b)             # gas regulator
    box(0, 0.042, -0.05, 0.010, 0.010, 0.10, "polymer", 0.003, b)                                # folding carry handle
    for z in (-0.095, -0.005): box(0, 0.034, z, 0.010, 0.012, 0.008, "finish", 0.001, b)
    P = [(0.026, -0.050), (0.062, -0.050), (0.088, -0.138), (0.082, -0.150), (0.056, -0.150), (0.036, -0.068)]
    side_x(b, rounded(P, 0.008, 3), 0.0140, "polymer", 0.003, 35)
    trigger(b, 0.008, -0.050, 0.06)
    bolt = Mesh()
    box(-0.016, 0.010, -0.06, 0.008, 0.010, 0.018, "steel", 0.001, bolt)
    cyl_axis((-0.016, 0.010, -0.06), (-0.030, 0.012, -0.06), 0.0035, "steel", 10, bolt)
    g["bolt"] = bolt
    neon(b, -0.0146, -0.0140, -0.010, -0.15, 0.08)
    g["body"] = b
    # fixed wood stock / para folding skeleton (unique attachment) / heavy
    st = Mesh()
    P = [(0.10, 0.018), (0.38, -0.010), (0.39, -0.022), (0.39, -0.14), (0.36, -0.15), (0.10, -0.050)]
    side_x(st, rounded(P, 0.010, 3), 0.019, "wood", 0.004, 35)
    box(0, -0.08, 0.395, 0.040, 0.13, 0.010, "rubber", 0.002, st)
    g["stock_std"] = st; g["stock_heavy"] = st
    para = Mesh()
    box(0, 0.0, 0.11, 0.030, 0.040, 0.020, "finish", 0.002, para)
    for y in (0.010, -0.06):
        for sx in (-1, 1):
            cyl_axis((sx * 0.011, y, 0.11), (sx * 0.011, y - 0.016, 0.34), 0.0045, "steel", 8, para)
    box(0, -0.06, 0.345, 0.030, 0.11, 0.012, "steel", 0.002, para)
    box(0, -0.06, 0.352, 0.034, 0.12, 0.006, "rubber", 0.002, para)
    g["stock_light"] = para
    barrels(g, -0.58, 0.0105, -0.42)
    g["_magz"] = -0.06
    mags_from(g, lambda m, k, xo: curve_mag(m, -0.094, -0.028, -0.040, 0.06 * k, 0.012 * k, 0.026, xo, "steel", segs=2))
    drum(g, -0.06, -0.14)
    irons = Mesh(); SG.ear_front(irons, -0.42, 0.023, yl_of(0.028), spread=0.0058, flare=0.003, tall=0.0048)
    SG.m14_rear(irons, 0.07, 0.028 + RAIL_H, yl_of(0.028)); g["irons"] = irons
    g["muzzle_default"] = "a2"
    meta = dict(mount_optic=[0, 0.028 + RAIL_H, -0.03], mount_under=[0, -0.030, -0.32], mount_laser=[0.024, -0.008, -0.33],
                grip=[0, -0.085, 0.06], hand=[0, -0.03, -0.30], rail=True)
    return g, flip_meta(meta, 0.028, 0.07, -0.42, (-0.0147, 0.012, 0.03))


# ===================================================================== Mk 12 SPR
def build_mk12():
    from gunsmith import build_m4
    g, meta = build_m4()
    # free-floated round rail handguard (KAC/PRI style) and a fixed A2-style precision stock
    hg = Mesh()
    lathe([(-0.46, 0.022), (-0.455, 0.024), (-0.11, 0.024), (-0.105, 0.022)], "finish", 32, 0, 0.0, hg)
    for z in np.linspace(-0.44, -0.13, 11):
        for a in range(8):
            ang = a * math.pi / 4 + math.pi / 8
            box(math.cos(ang) * 0.0243, math.sin(ang) * 0.0243, z, 0.004, 0.004, 0.012, "dark", 0.0, hg)
    picatinny(-0.45, -0.12, 0.024, 0, "finish", hg, "hgtop")
    g["body"].extend(hg)
    st = Mesh()
    P = [(0.088, 0.010), (0.32, -0.004), (0.33, -0.016), (0.33, -0.13), (0.30, -0.14), (0.088, -0.040)]
    side_x(st, rounded(P, 0.010, 3), 0.018, "polymer", 0.004, 35)
    box(0, 0.020, 0.22, 0.026, 0.016, 0.12, "polymer", 0.003, st)                                 # cheek riser
    box(0, -0.07, 0.335, 0.038, 0.13, 0.010, "rubber", 0.002, st)
    g["stock_std"] = st; g["stock_heavy"] = st
    barrels(g, -0.66, 0.0110, -0.46, heavy_r=0.014)
    for k in range(6):          # stainless match barrel gets flutes on its visible length
        a = k * math.pi / 3
        bm, mz = g["barrel_match"]
        box(math.cos(a) * 0.0115, math.sin(a) * 0.0115, (mz - 0.46) / 2, 0.0022, 0.0022, abs(mz + 0.46) * 0.7, "dark", 0.0, bm)
    g["muzzle_default"] = "a2"
    meta["mount_under"] = [0, -0.024 - RAIL_H, -0.36]
    meta["mount_laser"] = [0.024, 0.0, -0.36]
    meta["hand"] = [0, -0.02, -0.32]
    meta["display"] = [-0.0125, 0.012, 0.030]
    return g, meta


# ===================================================================== CheyTac M200 Intervention
def build_intervention():
    g = {}; b = Mesh()
    # long angular chassis with the rail riding high over the action
    side_x(b, rounded([(0.10, -0.050), (0.10, 0.020), (-0.30, 0.020), (-0.34, -0.010), (-0.34, -0.050)], 0.006, 2), 0.026, "finish", 0.003)
    for z in np.linspace(-0.31, -0.06, 6):
        for sx in (-1, 1):
            box(sx * 0.026, -0.018, z, 0.001, 0.026, 0.028, "dark", 0.0, b)                      # lightening pockets
    lathe([(-0.12, 0.018), (0.12, 0.018)], "steel", 24, 0, 0.030, b)                              # action
    box(0, 0.052, -0.06, 0.024, 0.008, 0.36, "finish", 0.002, b)
    picatinny(-0.24, 0.10, 0.056, 0, "finish", b)
    lathe([(0.12, 0.013), (0.16, 0.013), (0.165, 0.007)], "steel", 16, 0, 0.030, b)
    bolt = Mesh()
    cyl_axis((0.0, 0.030, 0.085), (0.050, 0.016, 0.085), 0.0038, "steel", 10, bolt)
    cyl_axis((0.046, 0.016, 0.085), (0.060, 0.012, 0.085), 0.0085, "steel", 14, bolt)
    g["bolt"] = bolt
    # carry handle bar under the rail and the iconic folded bipod legs hugging the barrel
    for z in (-0.30, -0.20):
        box(0, 0.040, z, 0.012, 0.030, 0.012, "finish", 0.002, b)
    box(0, 0.074, -0.25, 0.012, 0.012, 0.12, "polymer", 0.004, b)
    bipod_folded(b, -0.34, -0.62, -0.012)
    P = [(0.030, -0.050), (0.068, -0.050), (0.092, -0.140), (0.086, -0.152), (0.058, -0.152), (0.040, -0.068)]
    side_x(b, rounded(P, 0.008, 3), 0.0145, "polymer", 0.003, 35)
    trigger(b, 0.012, -0.050, 0.055)
    neon(b, -0.0266, -0.0260, -0.030, -0.33, 0.08)
    g["body"] = b
    # collapsible skeleton stock with monopod
    st = Mesh()
    for y in (0.012, -0.040):
        for sx in (-1, 1):
            cyl_axis((sx * 0.014, y, 0.10), (sx * 0.014, y - 0.006, 0.36), 0.0055, "finish", 10, st)
    box(0, 0.030, 0.28, 0.032, 0.020, 0.12, "polymer", 0.004, st)                                # cheek piece
    box(0, -0.05, 0.37, 0.046, 0.15, 0.016, "finish", 0.003, st)
    box(0, -0.05, 0.381, 0.050, 0.16, 0.008, "rubber", 0.002, st)
    cyl_axis((0, -0.12, 0.33), (0, -0.21, 0.33), 0.006, "steel", 10, st)
    g["stock_std"] = st; g["stock_light"] = st
    hv = Mesh(); hv.extend(st); box(0, -0.13, 0.30, 0.040, 0.030, 0.10, "steel", 0.004, hv); cyl_axis((0, -0.14, 0.33), (0, -0.25, 0.33), 0.008, "steel", 12, hv)
    g["stock_heavy"] = hv
    barrels(g, -0.98, 0.0140, -0.34, long_add=0.08, short_sub=0.08, heavy_r=0.018)
    g["_magz"] = -0.04
    mags_from(g, lambda m, k, xo: curve_mag(m, -0.080, 0.000, -0.050, 0.020 * k, 0.0, 0.034, xo, "steel", segs=1))
    drum(g, -0.04, -0.11, 0.05)
    g["irons"] = Mesh()
    g["muzzle_default"] = "m82"
    meta = dict(irons_h=0.09, mount_optic=[0, 0.056 + RAIL_H, -0.02], mount_under=[0, -0.050, -0.40], mount_laser=[0.026, -0.02, -0.30],
                grip=[0, -0.10, 0.07], hand=[0, -0.06, -0.10], rail=True, factory_optic="scope8")
    meta["display"] = [-0.0268, -0.010, 0.04]
    return g, meta


# ===================================================================== Walther WA2000
def build_wa2000():
    g = {}; b = Mesh()
    # bullpup: the barrel is clamped in a beam frame; the action sits behind the grip
    lathe([(-0.10, 0.024), (-0.09, 0.026), (0.28, 0.026), (0.29, 0.024)], "finish", 28, 0, -0.010, b)     # action housing
    box(0, 0.034, 0.05, 0.022, 0.016, 0.62, "finish", 0.003, b)                                   # top beam
    box(0, -0.050, 0.05, 0.018, 0.012, 0.48, "finish", 0.003, b)                                   # bottom beam
    for z in (-0.25, -0.12):
        box(0, -0.008, z, 0.020, 0.08, 0.018, "finish", 0.003, b)                                  # barrel clamps
    picatinny(-0.20, 0.20, 0.042, 0, "finish", b)
    # thumbhole wood stock wrapping the action
    P = [(0.29, -0.020), (0.48, -0.020), (0.50, -0.032), (0.50, -0.15), (0.47, -0.16), (0.36, -0.11), (0.22, -0.12),
         (0.16, -0.16), (0.12, -0.16), (0.10, -0.06), (0.29, -0.06)]
    side_x(b, rounded(P, 0.010, 3), 0.0225, "wood", 0.004, 35)
    side_x(b, rounded([(0.17, -0.07), (0.30, -0.075), (0.30, -0.095), (0.18, -0.10)], 0.008, 3), 0.023, "dark", 0.0)
    box(0, -0.085, 0.505, 0.046, 0.14, 0.012, "rubber", 0.003, b)
    P = [(-0.06, -0.062), (0.00, -0.062), (0.03, -0.15), (0.024, -0.162), (-0.004, -0.162), (-0.035, -0.08)]
    side_x(b, rounded(P, 0.008, 3), 0.0150, "wood", 0.003, 35)                                     # wood pistol grip
    for k in range(6):
        box(0, -0.085 - k * 0.012, -0.012 + k * 0.004, 0.0305, 0.0012, 0.006, "dark", 0.0, b)
    trigger(b, -0.075, -0.062, 0.05)
    box(0.0262, -0.010, 0.18, 0.001, 0.014, 0.07, "dark", 0.0, b)                                  # ejection port
    bolt = Mesh()
    box(-0.026, -0.006, 0.12, 0.006, 0.010, 0.018, "steel", 0.001, bolt)
    cyl_axis((-0.026, -0.006, 0.12), (-0.040, -0.004, 0.12), 0.0045, "steel", 10, bolt)
    g["bolt"] = bolt
    neon(b, -0.0266, -0.0260, -0.010, -0.06, 0.26)
    g["body"] = b
    g["stock_std"] = Mesh(); g["stock_light"] = Mesh()
    cw = Mesh(); box(0, -0.12, 0.40, 0.030, 0.050, 0.12, "steel", 0.004, cw)                        # counter-mass (unique stock)
    box(0, -0.12, 0.40, 0.034, 0.020, 0.10, "dark", 0.0, cw)
    g["stock_heavy"] = cw
    barrels(g, -0.55, 0.0125, -0.10, heavy_r=0.016)
    for nm in ("barrel_std", "barrel_heavy", "barrel_fluted", "barrel_long", "barrel_match", "barrel_short"):
        bm, mz = g[nm]
        for k in range(8):       # WA2000's famous fluted barrel on every variant
            a = k * math.pi / 4
            box(math.cos(a) * 0.0128, math.sin(a) * 0.0128, (mz - 0.10) / 2, 0.0024, 0.0024, abs(mz + 0.10) * 0.75, "dark", 0.0, bm)
    g["_magz"] = 0.20
    mags_from(g, lambda m, k, xo: curve_mag(m, 0.165, 0.230, -0.050, 0.030 * k, 0.0, 0.028, xo, "steel", segs=1))
    drum(g, 0.20, -0.11, 0.05)
    g["irons"] = Mesh()
    g["muzzle_default"] = "brake"
    meta = dict(irons_h=0.09, mount_optic=[0, 0.042 + RAIL_H, 0.0], mount_under=[0, -0.056, -0.20], mount_laser=[0.022, -0.01, -0.20],
                grip=[0, -0.11, -0.01], hand=[0, -0.06, -0.20], rail=True, factory_optic="scope4", bullpup=True)
    meta["display"] = [-0.0268, 0.010, 0.10]
    return g, meta


# ===================================================================== VSS Vintorez
def build_vss():
    g = {}; b = Mesh()
    W = 0.0130
    ak_receiver(b, W, -0.15, 0.090)
    box(0, 0.020, -0.120, 0.024, 0.020, 0.045, "finish", 0.0015, b)
    SG.ak_rear(b, -0.098, 0.044)
    box(-W - 0.0008, -0.012, 0.0, 0.0012, 0.006, 0.12, "finish", 0.0003, b)                       # scope dovetail
    trigger(b, 0.010, -0.040, 0.060)
    box(0, -0.046, -0.028, 0.010, 0.012, 0.010, "steel", 0.001, b)
    extrude([(0.075, -0.004), (-0.050, -0.002), (-0.055, -0.010), (0.070, -0.018)], W, W + 0.002, "steel", 0.0004, mesh=b)
    # short wooden handguard over the start of the integral can
    P = rounded([(-0.022, -0.026), (0.022, -0.026), (0.022, 0.010), (-0.022, 0.010)], 0.010, 3)
    extrude_z(P, -0.26, -0.15, "wood", 0.004, 35, b)
    bolt = Mesh()
    box(W - 0.0004, 0.006, -0.045, 0.0012, 0.007, 0.07, "steel", 0.0003, bolt)
    cyl_axis((W, 0.006, -0.085), (W + 0.016, 0.007, -0.085), 0.0032, "steel", 10, bolt)
    cyl_axis((W + 0.013, 0.007, -0.085), (W + 0.022, 0.0075, -0.085), 0.0048, "steel", 12, bolt)
    g["bolt"] = bolt
    neon(b, -W - 0.0006, -W, -0.024, -0.13, 0.06)
    g["body"] = b
    # skeleton wood stock with a big thumb cut-out
    st = Mesh()
    P = [(0.090, 0.006), (0.36, -0.010), (0.37, -0.022), (0.37, -0.14), (0.34, -0.15), (0.28, -0.095), (0.18, -0.09), (0.15, -0.06), (0.090, -0.040)]
    side_x(st, rounded(P, 0.009, 3), 0.018, "wood", 0.004, 35)
    side_x(st, rounded([(0.13, -0.015), (0.31, -0.028), (0.31, -0.08), (0.17, -0.055)], 0.009, 3), 0.0185, "dark", 0.0)
    box(0, -0.08, 0.375, 0.038, 0.14, 0.008, "rubber", 0.002, st)
    P = [(0.030, -0.040), (0.068, -0.040), (0.098, -0.120), (0.07, -0.122), (0.040, -0.060)]
    side_x(st, rounded(P, 0.008, 3), 0.014, "wood", 0.003, 35)
    set_stocks(g, st)
    g["stock_light"] = skeleton_stock(0.09, 0.004, 0.20, 0.012)
    # the integral suppressor IS the standard barrel; the "bare barrel" is the unique attachment
    def can(mz, r, mat="finish"):
        m = Mesh()
        lathe([(mz, r * 0.85), (mz + 0.006, r), (-0.15, r)], mat, 28, 0, 0.0, m)
        for z in np.linspace(mz + 0.02, -0.28, 7):
            lathe([(z - 0.002, r + 0.0006), (z + 0.002, r + 0.0006)], "dark", 28, 0, 0.0, m)
        disc(mz - 0.0001, r * 0.35, 0, 0, "dark", 20, m, -1)
        return m
    for nm, mz, r in [("barrel_std", -0.44, 0.0195), ("barrel_long", -0.50, 0.0195), ("barrel_heavy", -0.44, 0.0225),
                      ("barrel_fluted", -0.46, 0.0200), ("barrel_match", -0.49, 0.0198)]:
        g[nm] = (can(mz, r), mz)
    bare = Mesh(); lathe([(-0.40, 0.0072), (-0.397, 0.0085), (-0.15, 0.0085)], "steel", 20, 0, 0.0, bare)
    box(0, 0.0115, -0.385, 0.004, 0.006, 0.010, "steel", 0.0005, bare)
    g["barrel_short"] = (bare, -0.40)
    g["_magz"] = -0.065
    mags_from(g, lambda m, k, xo: curve_mag(m, -0.098, -0.042, -0.030, 0.045 * k, 0.01 * k, 0.022, xo, "steel", segs=2))
    drum(g, -0.065, -0.12, 0.05)
    rail = Mesh(); box(0, 0.032, -0.03, 0.024, 0.008, 0.13, "finish", 0.0015, rail); picatinny(-0.09, 0.03, 0.036, 0, "finish", rail)
    g["optic_rail"] = rail
    irons = Mesh(); box(0, 0.036, -0.10, 0.002, 0.002, 0.002, "steel", 0.0, irons)
    SG.ak_front(irons, -0.15, 0.016, 0.044)
    g["irons"] = irons
    g["muzzle_default"] = "none"
    meta = dict(irons_h=0.044, mount_optic=[0, 0.036 + RAIL_H, -0.03], mount_under=[0, -0.026, -0.22], mount_laser=[0.022, -0.008, -0.22],
                grip=[0, -0.08, 0.07], hand=[0, -0.02, -0.21], rail=False, factory_optic="scope4")
    sights(meta, (0, 0.044, -0.098), (0, 0.044, -0.15), (-W - 0.001, -0.008, 0.02))
    meta["eye_d"] = 0.12
    return g, meta


# ===================================================================== AS Val (the VSS's assault-rifle sibling)
def build_asval():
    g, meta = build_vss()
    # polymer pistol grip instead of the thumbhole and a side-folding tubular steel stock
    st = Mesh()
    box(0, 0.0, 0.098, 0.028, 0.036, 0.016, "finish", 0.002, st)
    for sx in (-1, 1):
        cyl_axis((sx * 0.010, 0.006, 0.10), (sx * 0.010, -0.004, 0.33), 0.0050, "finish", 10, st)
    cyl_axis((0, -0.004, 0.10), (0, -0.090, 0.30), 0.0050, "finish", 10, st)
    box(0, -0.045, 0.335, 0.030, 0.11, 0.014, "finish", 0.002, st)
    box(0, -0.045, 0.344, 0.034, 0.12, 0.006, "rubber", 0.002, st)
    P = [(0.030, -0.040), (0.066, -0.040), (0.094, -0.128), (0.088, -0.140), (0.062, -0.140), (0.040, -0.058)]
    side_x(st, rounded(P, 0.008, 3), 0.0135, "polymer", 0.003, 35)
    set_stocks(g, st)
    g["stock_light"] = skeleton_stock(0.09, 0.004, 0.20, 0.012)
    sk = Mesh(); sk.extend(g["stock_light"]); side_x(sk, rounded(P, 0.008, 3), 0.0135, "polymer", 0.003, 35); g["stock_light"] = sk
    # 30-round mag
    mags_from(g, lambda m, k, xo: curve_mag(m, -0.098, -0.042, -0.030, 0.085 * k, 0.03 * k, 0.022, xo, "polymer", segs=3))
    meta.pop("factory_optic", None)
    return g, meta


NEW = {"asval": build_asval, "an94": build_an94, "bizon": build_bizon, "mac10": build_mac10, "pkm": build_pkm, "mg3": build_mg3,
       "ultimax": build_ultimax, "fal": build_fal, "mk12": build_mk12, "intervention": build_intervention,
       "wa2000": build_wa2000, "vss": build_vss}
