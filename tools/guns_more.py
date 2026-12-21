"""Remaining guns for Future Front (imported by gunsmith.py)."""
import math
import numpy as np
from meshkit import *
import sights as SG
from gunsmith import extrude_z, octagon, side_x, rounded, RAIL_H, flip_sight_front, flip_sight_rear, curve_mag, neon, sights, build_m4


def barrels(g, muzzle_std, r, z_start, mat="steel", heavy_r=None, long_add=0.08, short_sub=0.05, profile_extra=None):
    for name, mz, rr in [("barrel_std", muzzle_std, r), ("barrel_long", muzzle_std - long_add, r),
                         ("barrel_short", muzzle_std + short_sub, r), ("barrel_heavy", muzzle_std, heavy_r or r * 1.3),
                         ("barrel_fluted", muzzle_std - 0.02, r * 1.18), ("barrel_match", muzzle_std - long_add * 1.1, r * 1.06)]:
        b = Mesh()
        lathe([(mz, rr * 0.8), (mz + 0.003, rr), (z_start, rr)], mat, 24, 0, 0, b)
        if name in ("barrel_heavy", "barrel_fluted"):
            for k in range(6):
                a = k * math.pi / 3
                box(math.cos(a) * rr * 0.98, math.sin(a) * rr * 0.98, (mz + z_start) / 2, 0.0025, 0.0025, abs(mz - z_start) * 0.6, "dark", 0.0, b)
        g[name] = (b, mz)


def stock_tube_and_ctr(m, z0, y=-0.003):
    lathe([(z0, 0.0145), (z0 + 0.18, 0.0145), (z0 + 0.182, 0.012)], "finish", 20, 0, y, m)
    s = Mesh()
    P = [(z0 + 0.087, 0.018), (z0 + 0.192, 0.026), (z0 + 0.204, 0.018), (z0 + 0.204, -0.094), (z0 + 0.196, -0.100),
         (z0 + 0.174, -0.096), (z0 + 0.117, -0.036), (z0 + 0.087, -0.030)]
    side_x(s, rounded(P, 0.006, 3), 0.019, "polymer", 0.003, 35)
    box(0, -0.038, z0 + 0.208, 0.036, 0.120, 0.009, "rubber", 0.002, s)
    return s


def generic_stocks(g, z0, y=-0.003, drop=0.0):
    """Collapsible / skeleton / fixed stock variants mounted on a buffer tube starting at z0."""
    base = Mesh()
    lathe([(z0, 0.0145), (z0 + 0.18, 0.0145), (z0 + 0.182, 0.012)], "finish", 20, 0, y, base)
    s = Mesh(); s.extend(base)
    P = [(z0 + 0.087, 0.018), (z0 + 0.192, 0.026), (z0 + 0.204, 0.018), (z0 + 0.204, -0.094), (z0 + 0.196, -0.100),
         (z0 + 0.174, -0.096), (z0 + 0.117, -0.036), (z0 + 0.087, -0.030)]
    side_x(s, rounded(P, 0.006, 3), 0.019, "polymer", 0.003, 35)
    box(0, -0.038, z0 + 0.208, 0.036, 0.120, 0.009, "rubber", 0.002, s)
    g["stock_std"] = s
    s = Mesh(); s.extend(base)
    P = [(z0 + 0.077, 0.016), (z0 + 0.197, 0.022), (z0 + 0.204, 0.014), (z0 + 0.204, -0.088), (z0 + 0.196, -0.094), (z0 + 0.182, -0.090), (z0 + 0.117, -0.024), (z0 + 0.077, -0.022)]
    side_x(s, rounded(P, 0.005, 3), 0.013, "polymer", 0.0025, 35)
    side_x(s, rounded([(z0 + 0.127, -0.020), (z0 + 0.177, -0.010), (z0 + 0.180, -0.070), (z0 + 0.162, -0.072)], 0.006, 3), 0.0135, "dark", 0.0)
    box(0, -0.036, z0 + 0.208, 0.026, 0.110, 0.008, "rubber", 0.002, s)
    g["stock_light"] = s
    s = Mesh()
    P = [(z0, 0.020), (z0 + 0.24, 0.030), (z0 + 0.25, 0.020), (z0 + 0.25, -0.108), (z0 + 0.24, -0.115), (z0 + 0.21, -0.112), (z0 + 0.03, -0.040), (z0, -0.034)]
    side_x(s, rounded(P, 0.008, 3), 0.021, "polymer", 0.003, 35)
    box(0, -0.042, z0 + 0.255, 0.044, 0.140, 0.010, "rubber", 0.002, s)
    g["stock_heavy"] = s


def ar_grip(m, z, y, half=0.0135):
    P = [(z, y), (z + 0.040, y + 0.002), (z + 0.074, y - 0.082), (z + 0.072, y - 0.097), (z + 0.040, y - 0.097), (z + 0.032, y - 0.084), (z + 0.004, y - 0.018)]
    side_x(m, rounded(P, 0.008, 3), half, "polymer", 0.003, 35)


def trigger(m, z, y, guard_len=0.058, half=0.004):
    box(0, y - 0.018, z - 0.004, 0.008, 0.004, guard_len, "finish", 0.001, m)
    box(0, y - 0.010, z - guard_len / 2 - 0.002, 0.008, 0.018, 0.004, "finish", 0.001, m)
    extrude([(z, y), (z - 0.006, y), (z - 0.005, y - 0.008), (z - 0.008, y - 0.014), (z - 0.005, y - 0.016), (z, y - 0.008)],   # blade curls forward
            -0.002, 0.002, "steel", 0.0004, mesh=m)


def box_mag(mesh, z_front, z_back, y_top, drop, width, xoff=0.0, mat="polymer", rake=0.0):
    curve_mag(mesh, z_front, z_back, y_top, drop, rake, width, xoff, mat, segs=2)


def mags_from(g, fn):
    m = Mesh(); fn(m, 1.0, 0.0); g["mag_std"] = m
    m = Mesh(); fn(m, 1.55, 0.0); g["mag_ext"] = m
    m = Mesh(); fn(m, 2.1, 0.0); g["mag_quad"] = m
    m = Mesh(); fn(m, 1.0, 0.0); fn(m, 1.0, 0.026); box(0.013, -0.12, g.get("_magz", -0.06), 0.006, 0.03, 0.05, "steel", 0.001, m); g["mag_fast"] = m


def drum(g, z, y, r=0.052, w=0.06):
    m = Mesh()
    box(0, y + r * 0.6, z, 0.022, 0.05, 0.05, "polymer", 0.002, m)
    for sx in (-1, 1):
        cyl_axis((sx * 0.003, y, z), (sx * w * 0.6, y, z), r, "polymer", 32, m)
        cyl_axis((sx * w * 0.6, y, z), (sx * (w * 0.6 + 0.004), y, z), r * 0.8, "dark", 32, m)
    g["mag_drum"] = m


# ===================================================================== AK-74 / RPK
def build_ak(rpk=False):
    g = {}
    b = Mesh()
    W = 0.0125
    side_x(b, [(0.090, -0.040), (0.090, 0.010), (-0.165, 0.010), (-0.165, -0.040)], W, "finish", 0.0015)         # receiver
    side_x(b, rounded([(0.088, 0.010), (0.088, 0.020), (0.075, 0.027), (-0.118, 0.027), (-0.118, 0.010)], 0.004, 3), W - 0.0008, "finish", 0.004, 40)  # dust cover
    for k in range(6):
        box(0, 0.0275, 0.060 - k * 0.010, 0.012, 0.0008, 0.003, "dark", 0.0, b)
    box(0, 0.020, -0.140, 0.024, 0.020, 0.045, "finish", 0.0015, b)                     # rear sight block
    box(0, 0.033, -0.135, 0.016, 0.004, 0.070, "steel", 0.0008, b)                      # tangent leaf
    SG.ak_rear(b, -0.104, 0.044)                                                         # tangent leaf U-notch
    # selector lever (right side)
    extrude([(0.075, -0.004), (-0.050, -0.002), (-0.055, -0.010), (0.070, -0.018)], W, W + 0.002, "steel", 0.0004, mesh=b)
    box(W + 0.002, -0.020, -0.040, 0.003, 0.012, 0.010, "steel", 0.0006, b)
    box(-W - 0.0008, -0.012, 0.0, 0.0012, 0.006, 0.12, "finish", 0.0003, b)            # side rail (dovetail)
    trigger(b, 0.010, -0.040, 0.062)
    for sx in (1, -1):   # rivets on the trunnions
        for (z, y) in [(-0.150, -0.010), (-0.150, -0.028), (-0.135, -0.028), (0.075, -0.012), (0.075, -0.030), (0.060, -0.030), (-0.040, -0.034)]:
            cyl_axis((sx * W, y, z), (sx * (W + 0.0012), y, z), 0.0018, "steel", 8, b)
    box(0, -0.046, -0.028, 0.010, 0.012, 0.010, "steel", 0.001, b)                       # mag release paddle
    box(0, 0.013, 0.080, 0.026, 0.006, 0.012, "steel", 0.001, b)                         # rear trunnion top / dust cover latch
    box(W + 0.0002, 0.006, -0.045, 0.0008, 0.009, 0.075, "dark", 0.0, b)                 # ejection port (right)
    bolt = Mesh()                                                                         # bolt carrier: slams back on every shot
    box(W - 0.0004, 0.006, -0.045, 0.0012, 0.007, 0.07, "steel", 0.0003, bolt)
    cyl_axis((W, 0.006, -0.088), (W + 0.016, 0.007, -0.088), 0.0032, "steel", 10, bolt)  # charging handle
    lathe([(-0.093, 0.0052), (-0.083, 0.0052)], "steel", 12, W + 0.016, 0.007, Mesh())
    cyl_axis((W + 0.013, 0.007, -0.088), (W + 0.022, 0.0075, -0.088), 0.0048, "steel", 12, bolt)
    g["bolt"] = bolt
    cyl_axis((0.0, -0.016, -0.30 if not rpk else -0.34), (0.0, -0.016, -0.60 if not rpk else -0.69), 0.0028, "steel", 8, b)  # cleaning rod
    box(0, -0.018, -0.56 if not rpk else -0.65, 0.008, 0.008, 0.016, "steel", 0.0008, b)  # bayonet lug
    for k in range(4):
        lathe([(-0.40 - k * 0.02, 0.0087), (-0.395 - k * 0.02, 0.0087)], "dark", 12, 0, 0.026, Mesh())
    for sx in (1, -1):
        box(sx * 0.0124, 0.0, 0.085, 0.002, 0.010, 0.010, "steel", 0.0006, b)            # sling loop base
    # grip (plum)
    P = [(0.030, -0.040), (0.068, -0.040), (0.098, -0.130), (0.092, -0.142), (0.064, -0.142), (0.040, -0.060)]
    side_x(b, rounded(P, 0.008, 3), 0.0135, "plum", 0.003, 35)
    # handguards
    hg_end = -0.37 if not rpk else -0.40
    P = rounded([(-0.024, -0.024), (0.024, -0.024), (0.024, 0.008), (-0.024, 0.008)], 0.010, 3)
    extrude_z(P, hg_end, -0.168, "plum", 0.004, 35, b)
    for z in np.linspace(hg_end + 0.03, -0.20, 4):
        box(0, -0.0245, z, 0.016, 0.0012, 0.014, "dark", 0.0, b)
    lathe([(-0.47 if not rpk else -0.53, 0.0085), (-0.168, 0.0085)], "finish", 18, 0, 0.026, b)                    # gas tube
    extrude_z(rounded([(-0.018, 0.012), (0.018, 0.012), (0.018, 0.030), (-0.018, 0.030)], 0.009, 3), -0.33, -0.165, "plum", 0.004, 35, b)
    for z in [-0.172, hg_end]:
        lathe([(z - 0.006, 0.026), (z + 0.006, 0.026)], "steel", 20, 0, 0.0, b)
    gz = -0.47 if not rpk else -0.53
    box(0, 0.012, gz, 0.022, 0.034, 0.030, "finish", 0.002, b)                         # gas block
    fz = -0.555 if not rpk else -0.64
    box(0, 0.004, fz, 0.020, 0.024, 0.024, "finish", 0.002, b)                         # front sight block
    SG.ak_front(b, fz, 0.016, 0.044)                                                    # hooded post, open-top hood
    # stock
    if rpk:
        P = [(0.090, 0.004), (0.37, -0.018), (0.38, -0.030), (0.38, -0.14), (0.35, -0.15), (0.30, -0.09), (0.24, -0.11), (0.21, -0.075), (0.090, -0.040)]
    else:
        P = [(0.090, 0.006), (0.35, -0.012), (0.36, -0.022), (0.36, -0.135), (0.345, -0.14), (0.090, -0.040)]
    st = Mesh(); side_x(st, rounded(P, 0.008, 3), 0.019, "plum", 0.004, 35)
    box(0, -0.075, (0.365 if not rpk else 0.385), 0.040, 0.13, 0.008, "steel", 0.001, st)
    g["stock_std"] = st
    g["stock_light"] = st
    g["stock_heavy"] = st
    if rpk:
        for sx in (-1, 1):   # folded bipod
            cyl_axis((sx * 0.012, -0.012, -0.62), (sx * 0.014, -0.02, -0.40), 0.004, "steel", 8, b)
    g["body"] = b
    barrels(g, -0.575 if not rpk else -0.69, 0.0095 if not rpk else 0.0115, -0.168)
    g["_magz"] = -0.065
    def akmag(m, k, xo):
        curve_mag(m, -0.100, -0.035, -0.030, (0.115 if not rpk else 0.15) * k, 0.07 * k if not rpk else 0.09 * k, 0.025, xo, "plum")
    mags_from(g, akmag)
    drum(g, -0.09, -0.13, 0.054)
    # optional rail on dust cover (shown with optics)
    rail = Mesh()
    box(0, 0.032, -0.03, 0.024, 0.008, 0.15, "finish", 0.0015, rail)
    picatinny(-0.10, 0.04, 0.036, 0, "finish", rail)
    g["optic_rail"] = rail
    g["muzzle_default"] = "ak"
    irons = Mesh(); box(0, 0.036, -0.12, 0.002, 0.002, 0.002, "steel", 0.0, irons)
    g["irons"] = irons
    meta = dict(irons_h=0.044, mount_optic=[0, 0.036 + RAIL_H, -0.03], mount_under=[0, -0.024, -0.30], mount_laser=[0.024, -0.008, -0.32],
                grip=[0, -0.08, 0.07], hand=[0, -0.02, -0.28], rail=False)
    neon(b, -W - 0.0006, -W, -0.020, -0.12, 0.06)
    sights(meta, (0, 0.044, -0.104), (0, 0.044, fz), (-W - 0.001, -0.008, 0.02))
    meta["eye_d"] = 0.12
    return g, meta


def build_ak74(): return build_ak(False)
def build_rpk(): return build_ak(True)


# ===================================================================== SCAR-H
def build_scarh():
    g = {}; b = Mesh()
    side_x(b, [(0.105, -0.012), (0.105, 0.024), (0.095, 0.032), (-0.33, 0.032), (-0.33, -0.004), (-0.17, -0.012)], 0.0145, "finish", 0.002)
    picatinny(-0.33, 0.095, 0.032, 0, "finish", b)
    for sx, nm in [(1, "right"), (-1, "left")]:
        picatinny(-0.33, -0.20, 0.010, sx * 0.0145, "finish", b, nm)
    picatinny(-0.33, -0.19, -0.005, 0, "finish", b, "bottom")
    bolt = Mesh()                                                                          # reciprocating charging handle (left)
    box(-0.017, 0.014, -0.06, 0.008, 0.008, 0.020, "steel", 0.001, bolt)
    box(-0.0185, 0.014, -0.06, 0.004, 0.016, 0.010, "polymer", 0.001, bolt)
    box(-0.0147, 0.014, -0.02, 0.0006, 0.004, 0.11, "dark", 0.0, b)                        # handle slot
    g["bolt"] = bolt
    box(0.0138, -0.03, 0.06, 0.003, 0.005, 0.016, "steel", 0.0006, b)                      # ambi selector
    box(-0.0138, -0.03, 0.06, 0.003, 0.005, 0.016, "steel", 0.0006, b)
    box(0, -0.008, -0.345, 0.022, 0.026, 0.026, "finish", 0.002, b)                         # gas block
    box(0.0, 0.0, -0.33, 0.032, 0.012, 0.008, "finish", 0.001, b)
    box(0.0148, 0.010, -0.02, 0.001, 0.016, 0.06, "dark", 0.0, b)                       # ejection port
    # lower (polymer)
    P = [(0.105, -0.012), (-0.150, -0.012), (-0.152, -0.072), (-0.090, -0.072), (-0.086, -0.050), (0.0, -0.050), (0.060, -0.044), (0.105, -0.030)]
    side_x(b, rounded(P, 0.004, 2), 0.0135, "polymer", 0.002)
    trigger(b, -0.040, -0.050)
    ar_grip(b, -0.010, -0.046)
    # folding stock with cheek riser
    st = Mesh()
    box(0, 0.000, 0.115, 0.030, 0.040, 0.025, "polymer", 0.003, st)                      # hinge
    P = [(0.12, 0.018), (0.34, 0.030), (0.355, 0.020), (0.355, -0.10), (0.34, -0.11), (0.31, -0.10), (0.24, -0.03), (0.12, -0.022)]
    side_x(st, rounded(P, 0.008, 3), 0.018, "polymer", 0.003, 35)
    side_x(st, rounded([(0.18, -0.005), (0.27, 0.0), (0.29, -0.06), (0.25, -0.07)], 0.008, 3), 0.0185, "dark", 0.0)
    box(0, -0.04, 0.36, 0.040, 0.14, 0.010, "rubber", 0.002, st)
    g["stock_std"] = st; g["stock_light"] = st; g["stock_heavy"] = st
    g["body"] = b
    barrels(g, -0.52, 0.0105, -0.33)
    g["_magz"] = -0.12
    def mag(m, k, xo):
        curve_mag(m, -0.148, -0.092, -0.030, 0.06 * k, 0.012 * k, 0.026, xo, "polymer", segs=3)
    mags_from(g, mag); drum(g, -0.12, -0.13)
    irons = Mesh(); yl = 0.032 + RAIL_H + 0.0255
    SG.flip_front_ears(irons, -0.31, 0.032 + RAIL_H, yl); SG.ar_rear(irons, 0.075, 0.032 + RAIL_H, yl); g["irons"] = irons
    g["muzzle_default"] = "a2"
    meta = dict(irons_h=0.032 + RAIL_H + 0.0255, mount_optic=[0, 0.032 + RAIL_H, -0.02], mount_under=[0, -0.005 - RAIL_H, -0.27],
                mount_laser=[0.0145 + RAIL_H, 0.010, -0.29], grip=[0, -0.08, 0.04], hand=[0, -0.02, -0.26], rail=True)
    neon(b, -0.0151, -0.0145, -0.006, -0.18, 0.08)
    yl = 0.032 + RAIL_H + 0.0255
    sights(meta, (0, yl, 0.075), (0, yl, -0.31), (-0.0152, 0.016, 0.04))
    meta["eye_d"] = 0.065
    return g, meta


# ===================================================================== M14 EBR
def build_m14():
    g = {}; b = Mesh()
    # chassis
    side_x(b, rounded([(0.07, -0.050), (0.07, -0.004), (-0.42, -0.004), (-0.42, -0.050)], 0.004, 2), 0.026, "finish", 0.003)
    extrude_z(octagon(0.052, 0.022, -0.030, 0.010), -0.42, -0.10, "finish", 0.002, 30, b)
    picatinny(-0.42, 0.07, 0.022, 0, "finish", b)
    for sx, nm in [(1, "right"), (-1, "left")]:
        picatinny(-0.42, -0.14, -0.004, sx * 0.026, "finish", b, nm)
        for z in np.linspace(-0.12, 0.05, 4):
            box(sx * 0.026, -0.030, z, 0.001, 0.010, 0.026, "dark", 0.0, b)
    picatinny(-0.42, -0.16, -0.030, 0, "finish", b, "bottom")
    # M14 receiver + op rod
    side_x(b, [(0.07, -0.004), (0.07, 0.016), (-0.09, 0.016), (-0.09, -0.004)], 0.012, "steel", 0.002)
    bolt = Mesh()                                                                          # op rod + handle ride back on each shot
    cyl_axis((0.017, 0.006, -0.10), (0.017, 0.006, 0.02), 0.004, "steel", 10, bolt)
    box(0.020, 0.010, 0.025, 0.010, 0.010, 0.018, "steel", 0.001, bolt)
    g["bolt"] = bolt
    trigger(b, -0.02, -0.050)
    ar_grip(b, 0.005, -0.048)
    generic_stocks(g, 0.07, -0.01)
    g["body"] = b
    barrels(g, -0.60, 0.0105, -0.42)
    g["_magz"] = -0.06
    mags_from(g, lambda m, k, xo: curve_mag(m, -0.092, -0.030, -0.040, 0.06 * k, 0.008 * k, 0.026, xo, "steel", segs=2))
    drum(g, -0.06, -0.14)
    irons = Mesh(); yl = 0.022 + RAIL_H + 0.0255
    SG.ear_front(irons, -0.40, 0.012, yl, spread=0.0055, flare=0.0028, tall=0.0050); SG.m14_rear(irons, 0.05, 0.022 + RAIL_H, yl); g["irons"] = irons
    g["muzzle_default"] = "a2"
    meta = dict(irons_h=0.022 + RAIL_H + 0.0255, mount_optic=[0, 0.022 + RAIL_H, -0.05], mount_under=[0, -0.030 - RAIL_H, -0.33],
                mount_laser=[0.026 + RAIL_H, -0.004, -0.34], grip=[0, -0.08, 0.06], hand=[0, -0.03, -0.30], rail=True)
    neon(b, -0.0262, -0.0256, -0.040, -0.36, 0.04)
    yl = 0.022 + RAIL_H + 0.0255
    sights(meta, (0, yl, 0.05), (0, yl, -0.40), (-0.0265, -0.020, 0.02))
    meta["eye_d"] = 0.065
    return g, meta


# ===================================================================== L115 / AWM
def build_l115():
    g = {}; b = Mesh()
    # action
    lathe([(-0.12, 0.0165), (0.13, 0.0165)], "steel", 24, 0, 0.002, b)
    picatinny(-0.12, 0.12, 0.0175, 0, "steel", b)
    bolt = Mesh()                                                                         # bolt handle: cycled after each shot
    cyl_axis((0.0, 0.004, 0.09), (0.045, -0.006, 0.09), 0.0035, "steel", 10, bolt)
    bolt.extend(lathe([(0.084, 0.0082), (0.096, 0.0082)], "steel", 12, 0, 0, Mesh()), T_translate(0.046, -0.006, 0.0))
    g["bolt"] = bolt
    lathe([(0.13, 0.012), (0.17, 0.012), (0.175, 0.006)], "steel", 16, 0, 0.002, b)        # bolt shroud
    # chassis stock (thumbhole)
    P = [(-0.30, -0.012), (-0.30, -0.042), (-0.10, -0.050), (-0.02, -0.050), (0.02, -0.11), (0.05, -0.13), (0.09, -0.12), (0.12, -0.06),
         (0.20, -0.06), (0.42, -0.085), (0.43, -0.17), (0.40, -0.18), (0.32, -0.10), (0.18, -0.11), (0.15, -0.14), (0.10, -0.15),
         (0.07, -0.16), (0.04, -0.16), (0.0, -0.13), (-0.02, -0.085), (-0.10, -0.08), (-0.30, -0.05)]
    P = [(-0.30, -0.012), (0.20, -0.012), (0.20, 0.010), (0.40, 0.012), (0.44, 0.0), (0.44, -0.165), (0.40, -0.175),
         (0.30, -0.11), (0.16, -0.10), (0.10, -0.150), (0.055, -0.150), (0.04, -0.06), (-0.02, -0.055), (-0.30, -0.045)]
    side_x(b, rounded(P, 0.008, 3), 0.024, "finish", 0.004, 35)
    side_x(b, rounded([(0.13, -0.035), (0.29, -0.040), (0.29, -0.065), (0.15, -0.07)], 0.008, 3), 0.0245, "dark", 0.0)  # thumbhole shadow
    box(0, -0.075, 0.445, 0.050, 0.17, 0.012, "rubber", 0.003, b)
    trigger(b, 0.035, -0.055)
    g["body"] = b
    g["stock_std"] = Mesh(); g["stock_light"] = Mesh(); g["stock_heavy"] = Mesh()
    bm = Mesh()
    barrels(g, -0.78, 0.012, -0.12)
    g["_magz"] = -0.02
    mags_from(g, lambda m, k, xo: curve_mag(m, -0.045, 0.005, -0.040, 0.012 * k, 0.0, 0.03, xo, "steel", segs=1))
    drum(g, -0.02, -0.10, 0.05)
    g["irons"] = Mesh()
    g["muzzle_default"] = "brake"
    meta = dict(irons_h=0.06, mount_optic=[0, 0.0175 + RAIL_H, 0.0], mount_under=[0, -0.045, -0.25], mount_laser=[0.024, -0.02, -0.25],
                grip=[0, -0.10, 0.08], hand=[0, -0.04, -0.20], rail=True, factory_optic="scope4")
    neon(b, -0.0246, -0.0240, -0.030, -0.28, 0.18)
    meta["display"] = [-0.0247, -0.02, 0.02]
    return g, meta


# ===================================================================== MP5
def build_mp5():
    g = {}; b = Mesh()
    P = rounded([(-0.014, -0.022), (0.014, -0.022), (0.014, 0.010), (0.010, 0.022), (-0.010, 0.022), (-0.014, 0.010)], 0.004, 2)
    extrude_z(P, -0.19, 0.10, "finish", 0.002, 35, b)
    lathe([(-0.33, 0.0105), (-0.19, 0.0105)], "finish", 18, 0, 0.010, b)                       # cocking tube
    box(-0.016, 0.010, -0.28, 0.006, 0.006, 0.014, "steel", 0.001, b)                         # cocking handle
    extrude_z(rounded([(-0.018, -0.026), (0.018, -0.026), (0.018, 0.0), (-0.018, 0.0)], 0.009, 3), -0.33, -0.19, "polymer", 0.003, 35, b)
    lathe([(-0.345, 0.014), (-0.33, 0.014)], "finish", 18, 0, 0.012, b)
    SG.hk_hood_front(b, -0.3525, 0.020, 0.034)                                              # hooded post
    SG.hk_drum_rear(b, 0.055, 0.021, 0.034)                                                  # rotary diopter drum
    tube(0.050, 0.060, 0.0019, 0.0062, 0, 0.034, "finish", 18, b)                             # rear aperture
    # trigger group / grip
    P = [(0.09, -0.022), (-0.07, -0.022), (-0.07, -0.040), (0.00, -0.040), (0.03, -0.034), (0.09, -0.034)]
    side_x(b, P, 0.0125, "polymer", 0.002)
    P = [(0.005, -0.034), (0.045, -0.034), (0.085, -0.125), (0.08, -0.137), (0.05, -0.137), (0.012, -0.05)]
    side_x(b, rounded(P, 0.008, 3), 0.014, "polymer", 0.003, 35)
    trigger(b, 0.0, -0.036, 0.045)
    box(-0.0128, -0.030, 0.06, 0.003, 0.008, 0.016, "steel", 0.0005, b)
    g["body"] = b
    st = Mesh()
    for sx in (-1, 1): cyl_axis((sx * 0.012, 0.0, 0.10), (sx * 0.012, -0.02, 0.29), 0.0045, "steel", 10, st)
    box(0, -0.05, 0.29, 0.034, 0.10, 0.012, "rubber", 0.003, st)
    g["stock_std"] = st; g["stock_light"] = st
    hs = Mesh(); side_x(hs, rounded([(0.10, 0.018), (0.33, 0.012), (0.34, 0.0), (0.34, -0.11), (0.32, -0.115), (0.12, -0.035), (0.10, -0.02)], 0.008, 3), 0.019, "polymer", 0.004, 35)
    g["stock_heavy"] = hs
    barrels(g, -0.385, 0.0085, -0.33, long_add=0.06, short_sub=0.02)
    g["_magz"] = -0.09
    mags_from(g, lambda m, k, xo: curve_mag(m, -0.115, -0.080, -0.030, 0.10 * k, 0.05 * k, 0.020, xo, "steel"))
    drum(g, -0.10, -0.12, 0.055)
    rail = Mesh()
    box(0, 0.030, 0.0, 0.026, 0.012, 0.06, "finish", 0.002, rail)                             # claw mount
    picatinny(-0.06, 0.05, 0.036, 0, "finish", rail)
    g["optic_rail"] = rail
    g["irons"] = Mesh()
    g["muzzle_default"] = "lugs"
    meta = dict(irons_h=0.034, mount_optic=[0, 0.036 + RAIL_H, 0.0], mount_under=[0, -0.026, -0.26], mount_laser=[0.018, -0.012, -0.27],
                grip=[0, -0.075, 0.045], hand=[0, -0.02, -0.25], rail=False)
    neon(b, -0.0146, -0.014, -0.012, -0.17, 0.08)
    sights(meta, (0, 0.034, 0.055), (0, 0.034, -0.3525), (-0.0146, 0.002, 0.0))
    meta["eye_d"] = 0.065
    return g, meta


# ===================================================================== KRISS Vector
def build_vector():
    g = {}; b = Mesh()
    side_x(b, [(0.12, -0.010), (0.12, 0.020), (0.11, 0.028), (-0.19, 0.028), (-0.19, -0.010)], 0.0155, "finish", 0.002)
    picatinny(-0.19, 0.11, 0.028, 0, "finish", b)
    picatinny(-0.19, -0.11, -0.025, 0, "finish", b, "bottom")
    P = [(0.12, -0.010), (-0.19, -0.010), (-0.19, -0.025), (-0.11, -0.025), (-0.10, -0.07), (-0.05, -0.12), (-0.02, -0.08),
         (0.02, -0.06), (0.07, -0.055), (0.12, -0.03)]
    side_x(b, rounded(P, 0.006, 3), 0.0165, "finish", 0.003, 35)
    side_x(b, rounded([(-0.085, -0.035), (-0.03, -0.035), (-0.02, -0.06), (-0.055, -0.095), (-0.08, -0.07)], 0.006, 3), 0.0168, "dark", 0.0)
    side_x(b, rounded([(-0.195, -0.010), (-0.150, -0.010), (-0.150, -0.075), (-0.195, -0.075)], 0.004, 2), 0.0145, "finish", 0.002)  # mag well
    ar_grip(b, 0.03, -0.055)
    trigger(b, 0.005, -0.057, 0.045)
    box(0.017, 0.012, -0.05, 0.002, 0.012, 0.05, "dark", 0.0, b)
    g["body"] = b
    generic_stocks(g, 0.12, 0.004)
    barrels(g, -0.30, 0.0088, -0.19, long_add=0.07, short_sub=0.03)
    g["_magz"] = -0.17
    mags_from(g, lambda m, k, xo: curve_mag(m, -0.190, -0.155, -0.02, 0.10 * k, 0.0, 0.022, xo, "polymer", segs=2))
    drum(g, -0.16, -0.14, 0.055)
    irons = Mesh(); yl = 0.028 + RAIL_H + 0.0255
    SG.flip_front_ears(irons, -0.18, 0.028 + RAIL_H, yl); SG.ar_rear(irons, 0.10, 0.028 + RAIL_H, yl); g["irons"] = irons
    g["muzzle_default"] = "none"
    meta = dict(irons_h=0.028 + RAIL_H + 0.0255, mount_optic=[0, 0.028 + RAIL_H, -0.02], mount_under=[0, -0.025 - RAIL_H, -0.16],
                mount_laser=[0.0155, 0.008, -0.16], grip=[0, -0.09, 0.07], hand=[0, -0.06, -0.12], rail=True)
    neon(b, -0.0167, -0.0161, -0.020, -0.10, 0.10)
    yl = 0.028 + RAIL_H + 0.0255
    sights(meta, (0, yl, 0.10), (0, yl, -0.18), (-0.0162, 0.012, 0.02))
    meta["eye_d"] = 0.065
    return g, meta


# ===================================================================== P90
def build_p90():
    g = {}; b = Mesh()
    P = [(0.26, 0.030), (0.26, -0.11), (0.22, -0.125), (0.16, -0.09), (0.12, -0.12), (0.06, -0.125), (0.02, -0.095),
         (-0.05, -0.095), (-0.12, -0.06), (-0.20, -0.03), (-0.23, -0.01), (-0.23, 0.030)]
    side_x(b, rounded(P, 0.012, 3), 0.026, "finish", 0.005, 40)
    side_x(b, rounded([(-0.015, -0.03), (0.06, -0.03), (0.08, -0.095), (0.01, -0.09)], 0.012, 4), 0.0265, "dark", 0.0)   # thumbhole
    side_x(b, rounded([(-0.09, -0.045), (-0.035, -0.045), (-0.03, -0.085), (-0.07, -0.08)], 0.01, 4), 0.0265, "dark", 0.0)
    box(0, 0.032, 0.02, 0.042, 0.012, 0.39, "glass", 0.003, b)                                 # translucent mag on top
    box(0, 0.038, 0.02, 0.030, 0.004, 0.37, "brass", 0.0, b)
    box(0, 0.050, -0.06, 0.03, 0.022, 0.07, "finish", 0.003, b)                                # integrated sight housing
    picatinny(-0.10, 0.02, 0.061, 0, "finish", b)
    trigger(b, -0.02, -0.09, 0.04)
    g["body"] = b
    for k in ["stock_std", "stock_light", "stock_heavy"]: g[k] = Mesh()
    barrels(g, -0.30, 0.008, -0.22, long_add=0.06, short_sub=0.03)
    g["_magz"] = 0.0
    def mag(m, k, xo):
        if k > 1.2: box(xo, 0.046, 0.06, 0.042, 0.016, 0.10, "glass", 0.002, m)
    mags_from(g, mag); g["mag_drum"] = Mesh()
    g["irons"] = Mesh()
    g["muzzle_default"] = "none"
    meta = dict(irons_h=0.061 + RAIL_H + 0.03, mount_optic=[0, 0.061 + RAIL_H, -0.04], mount_under=[0, -0.03, -0.18], mount_laser=[0.026, -0.03, -0.17],
                grip=[0, -0.07, 0.05], hand=[0, -0.08, -0.06], rail=True, factory_optic="reddot")
    neon(b, -0.0266, -0.026, -0.005, -0.20, 0.22)
    meta["display"] = [-0.0268, 0.012, 0.08]
    return g, meta


# ===================================================================== Remington 870
def build_m870():
    g = {}; b = Mesh()
    side_x(b, rounded([(0.06, -0.035), (0.06, 0.022), (0.03, 0.030), (-0.16, 0.030), (-0.16, -0.035)], 0.004, 2), 0.0175, "steel", 0.002)
    box(0.0178, 0.004, -0.06, 0.001, 0.022, 0.07, "dark", 0.0, b)                              # ejection port
    trigger(b, -0.005, -0.035, 0.06)
    box(-0.020, 0.0, -0.06, 0.006, 0.034, 0.11, "polymer", 0.002, b)                             # side saddle
    for k in range(5):
        cyl_axis((-0.023, 0.016, -0.105 + k * 0.022), (-0.023, -0.016, -0.105 + k * 0.022), 0.0098, "plum", 12, b)
        cyl_axis((-0.023, 0.016, -0.105 + k * 0.022), (-0.023, 0.020, -0.105 + k * 0.022), 0.0102, "brass", 12, b)
    box(0, -0.034, 0.040, 0.020, 0.004, 0.006, "steel", 0.0006, b)                               # cross-bolt safety
    lathe([(-0.56, 0.0125), (-0.16, 0.0125)], "steel", 20, 0, -0.033, b)                       # mag tube
    lathe([(-0.575, 0.013), (-0.56, 0.013)], "steel", 16, 0, -0.033, b)
    # pump forend (ribbed) - racks back and forward after each shot
    pump = Mesh()
    for i in range(12):
        z = -0.40 + i * 0.016
        lathe([(z, 0.020), (z + 0.003, 0.0215), (z + 0.013, 0.0215), (z + 0.016, 0.020)], "polymer", 20, 0, -0.03, pump)
    g["pump"] = pump
    # stock (classic shotgun stock with wrist)
    st = Mesh()
    P = [(0.06, 0.020), (0.38, 0.006), (0.39, -0.004), (0.39, -0.15), (0.37, -0.155), (0.16, -0.07), (0.10, -0.065), (0.06, -0.035)]
    side_x(st, rounded(P, 0.010, 3), 0.019, "polymer", 0.004, 35)
    box(0, -0.075, 0.395, 0.040, 0.16, 0.010, "rubber", 0.002, st)
    g["stock_std"] = st; g["stock_light"] = st; g["stock_heavy"] = st
    g["body"] = b
    barrels(g, -0.63, 0.0125, -0.16, long_add=0.08, short_sub=0.12)
    for key in ["barrel_std", "barrel_long", "barrel_short", "barrel_heavy"]:
        mesh, mz = g[key]
        SG.ramp_front(mesh, mz + 0.014, 0.027, 0.040)                                            # ramp front, dot insert
        box(0, 0.0265, (mz - 0.16) / 2, 0.007, 0.003, abs(mz + 0.16), "steel", 0.0005, mesh)  # vent rib
        for k in range(int(abs(mz + 0.16) / 0.05)):
            box(0, 0.019, -0.18 - k * 0.05, 0.004, 0.012, 0.004, "steel", 0.0003, mesh)
    g["_magz"] = -0.05
    def mag(m, k, xo):
        if k > 1.2: lathe([(-0.66, 0.0125), (-0.56, 0.0125)], "steel", 20, 0, -0.033, m)
    mags_from(g, mag); g["mag_drum"] = Mesh()
    rail = Mesh(); picatinny(-0.15, 0.03, 0.030, 0, "steel", rail); g["optic_rail"] = rail
    irons = Mesh(); SG.ghost_ring_rear(irons, 0.05, 0.030, 0.040); g["irons"] = irons
    g["muzzle_default"] = "none"
    meta = dict(irons_h=0.040, mount_optic=[0, 0.030 + RAIL_H, -0.06], mount_under=[0, -0.052, -0.30], mount_laser=[0.022, -0.03, -0.30],
                grip=[0, -0.06, 0.09], hand=[0, -0.05, -0.32], rail=False)
    neon(b, 0.0178, 0.0184, -0.025, -0.15, 0.04)
    sights(meta, (0, 0.040, 0.05), (0, 0.040, -0.62), (-0.0215, -0.012, -0.02))
    meta["eye_d"] = 0.065
    return g, meta


# ===================================================================== AA-12
def build_aa12():
    g = {}; b = Mesh()
    side_x(b, rounded([(0.30, -0.06), (0.30, 0.050), (0.10, 0.060), (-0.30, 0.060), (-0.30, -0.035), (0.10, -0.06)], 0.010, 3), 0.026, "finish", 0.004, 35)
    side_x(b, rounded([(0.30, -0.05), (0.40, -0.06), (0.41, -0.16), (0.36, -0.17), (0.30, -0.12)], 0.01, 3), 0.022, "polymer", 0.004, 35)
    picatinny(-0.28, 0.05, 0.060, 0, "finish", b)
    for i in range(6):
        box(0.0262, 0.01, -0.27 + i * 0.03, 0.001, 0.02, 0.016, "dark", 0.0, b)
    P = [(0.10, -0.06), (0.14, -0.06), (0.17, -0.15), (0.165, -0.16), (0.135, -0.16), (0.11, -0.08)]
    side_x(b, rounded(P, 0.008, 3), 0.015, "polymer", 0.003, 35)
    trigger(b, 0.075, -0.062, 0.05)
    g["body"] = b
    for k in ["stock_std", "stock_light", "stock_heavy"]: g[k] = Mesh()
    barrels(g, -0.38, 0.013, -0.30, long_add=0.07, short_sub=0.03)
    g["_magz"] = -0.02
    mags_from(g, lambda m, k, xo: curve_mag(m, -0.05, 0.03, -0.04, 0.10 * k, 0.0, 0.04, xo, "polymer", segs=1))
    drum(g, -0.01, -0.13, 0.075, 0.08)
    irons = Mesh(); yl = 0.060 + RAIL_H + 0.0255
    SG.flip_front_ears(irons, -0.27, 0.060 + RAIL_H, yl); SG.ghost_ring_rear(irons, 0.03, 0.060 + RAIL_H, yl); g["irons"] = irons
    g["muzzle_default"] = "none"
    meta = dict(irons_h=0.060 + RAIL_H + 0.0255, mount_optic=[0, 0.060 + RAIL_H, -0.10], mount_under=[0, -0.035, -0.22], mount_laser=[0.026, 0.0, -0.22],
                grip=[0, -0.10, 0.13], hand=[0, -0.04, -0.20], rail=True)
    neon(b, -0.0266, -0.026, 0.035, -0.28, 0.25)
    yl = 0.060 + RAIL_H + 0.0255
    sights(meta, (0, yl, 0.03), (0, yl, -0.27), (-0.0267, 0.02, 0.05))
    meta["eye_d"] = 0.065
    return g, meta


# ===================================================================== Pistols
def build_pistol(kind):
    g = {}; frame = Mesh(); slide = Mesh()
    if kind == "m1911":
        L0, L1, top, sw = 0.105, -0.115, 0.017, 0.0115
        side_x(slide, [(L0, -0.006), (L0, 0.012), (L0 - 0.008, top), (L1 + 0.004, top), (L1, top - 0.004), (L1, -0.006)], sw, "finish", 0.0012)
        for i in range(9): box(0.0, 0.005, L0 - 0.008 - i * 0.003, 2 * sw + 0.0004, 0.014, 0.0011, "dark", 0.0, slide)
        box(0.0118, 0.006, -0.002, 0.0008, 0.010, 0.032, "dark", 0.0, slide)               # ejection port
        side_x(frame, [(L0 - 0.002, -0.006), (L1 + 0.002, -0.006), (L1 + 0.002, -0.018), (-0.02, -0.018), (0.02, -0.022), (L0 - 0.002, -0.022)], sw - 0.0005, "finish", 0.0012)
        P = [(0.052, -0.020), (0.100, -0.020), (0.125, -0.125), (0.118, -0.135), (0.082, -0.135), (0.058, -0.04)]
        side_x(frame, P, 0.0125, "finish", 0.002)
        side_x(frame, rounded([(0.060, -0.032), (0.098, -0.032), (0.116, -0.115), (0.082, -0.118)], 0.006, 3), 0.0135, "wood", 0.0015)
        cyl_axis((-0.009, 0.006, 0.108), (0.009, 0.006, 0.108), 0.005, "steel", 12, frame)  # hammer
        side_x(frame, rounded([(0.098, -0.016), (0.118, -0.012), (0.126, -0.020), (0.112, -0.050), (0.100, -0.046)], 0.004, 2), 0.0105, "finish", 0.0012)  # grip safety / beavertail
        box(-0.0125, -0.004, 0.084, 0.003, 0.005, 0.020, "steel", 0.0006, frame)            # thumb safety
        box(-0.0123, -0.010, 0.010, 0.0025, 0.006, 0.030, "steel", 0.0006, frame)           # slide stop
        cyl_axis((-0.0128, -0.012, -0.004), (-0.0108, -0.012, -0.004), 0.0035, "steel", 10, frame)
        lathe([(L1 - 0.002, 0.0075), (L1 + 0.006, 0.0075)], "steel", 16, 0, 0.002, slide)    # barrel bushing
        for (z, y) in [(0.066, -0.040), (0.105, -0.108)]:
            for sx in (1, -1):
                cyl_axis((sx * 0.0135, y, z), (sx * 0.0145, y, z), 0.0022, "steel", 8, frame)  # grip screws
        for k in range(9):   # checkering on the grips (follows the grip rake)
            y = -0.050 - k * 0.0068
            z = 0.080 + (-0.032 - y) * 0.235
            for sx in (1, -1):
                box(sx * 0.0137, y, z, 0.0006, 0.0011, 0.020, "dark", 0.0, frame)
        trigger(frame, 0.032, -0.020, 0.05)
        grip_bottom, grip_z = -0.135, 0.10
        mz = L1 - 0.003
        sight_h = top + 0.006
    elif kind == "glock18":
        L0, L1, top, sw = 0.095, -0.11, 0.019, 0.0128
        side_x(slide, [(L0, -0.006), (L0, top), (L1 + 0.006, top), (L1, top - 0.006), (L1, -0.006)], sw, "finish", 0.002)
        for i in range(6): box(0.0, 0.007, L0 - 0.010 - i * 0.004, 2 * sw + 0.0004, 0.016, 0.0016, "dark", 0.0, slide)
        box(0.0132, 0.009, -0.0, 0.0008, 0.012, 0.034, "dark", 0.0, slide)
        box(-0.0132, 0.006, 0.075, 0.003, 0.006, 0.008, "steel", 0.0006, slide)            # G18 selector
        side_x(frame, [(L0 - 0.004, -0.006), (L1 + 0.004, -0.006), (L1 + 0.004, -0.024), (-0.02, -0.024), (0.01, -0.03), (L0 - 0.004, -0.024)], sw - 0.0008, "polymer", 0.002)
        picatinny(L1 + 0.008, -0.03, -0.024, 0, "polymer", frame, "bottom")
        P = [(0.042, -0.024), (0.094, -0.024), (0.122, -0.122), (0.114, -0.132), (0.078, -0.132), (0.072, -0.11), (0.066, -0.096),
             (0.064, -0.08), (0.056, -0.066), (0.050, -0.045)]
        side_x(frame, rounded(P, 0.005, 2), 0.0145, "polymer", 0.0025, 30)
        trigger(frame, 0.026, -0.026, 0.05)
        box(0, -0.034, 0.024, 0.0012, 0.008, 0.002, "polymer", 0.0002, frame)               # trigger safety blade
        for sx in (1, -1):   # stippled grip panels
            side_x(frame, rounded([(0.050, -0.040), (0.088, -0.040), (0.112, -0.115), (0.080, -0.120)], 0.005, 2), 0.0007, "rubber", 0.0003, x0=sx * 0.0145 - 0.0003)
        box(-0.0130, -0.010, 0.020, 0.0025, 0.004, 0.012, "steel", 0.0005, frame)            # slide stop lever
        box(0, -0.012, -0.005, 0.0272, 0.004, 0.006, "steel", 0.0005, frame)                 # takedown lever
        box(0.0146, -0.034, 0.050, 0.0025, 0.008, 0.008, "polymer", 0.0005, frame)           # mag release
        for i in range(5): box(0.0, 0.007, L1 + 0.018 + i * 0.004, 2 * sw + 0.0004, 0.014, 0.0014, "dark", 0.0, slide)   # front serrations
        box(0.0133, 0.012, 0.022, 0.001, 0.004, 0.010, "steel", 0.0002, slide)               # extractor
        grip_bottom, grip_z = -0.132, 0.095
        mz = L1 - 0.002
        sight_h = top + 0.006
    elif kind == "usp":
        L0, L1, top, sw = 0.098, -0.105, 0.018, 0.0122
        side_x(slide, rounded([(L0, -0.006), (L0, top - 0.002), (L0 - 0.006, top), (L1 + 0.008, top), (L1, top - 0.008), (L1, -0.006)], 0.002, 2), sw, "finish", 0.0018)
        for i in range(7): box(0.0, 0.006, L0 - 0.010 - i * 0.0035, 2 * sw + 0.0004, 0.014, 0.0014, "dark", 0.0, slide)
        box(0.0126, 0.009, 0.0, 0.0008, 0.011, 0.032, "dark", 0.0, slide)
        side_x(frame, [(L0 - 0.004, -0.006), (L1 + 0.004, -0.006), (L1 + 0.004, -0.026), (-0.02, -0.026), (0.01, -0.03), (L0 - 0.004, -0.026)], sw - 0.0008, "polymer", 0.002)
        picatinny(L1 + 0.008, -0.03, -0.026, 0, "polymer", frame, "bottom")
        P = [(0.044, -0.026), (0.096, -0.026), (0.122, -0.124), (0.114, -0.134), (0.078, -0.134), (0.052, -0.05)]
        side_x(frame, rounded(P, 0.006, 3), 0.0145, "polymer", 0.0025, 30)
        cyl_axis((-0.008, 0.004, 0.103), (0.008, 0.004, 0.103), 0.0048, "steel", 12, frame)   # hammer
        box(-0.0130, -0.008, 0.075, 0.003, 0.006, 0.018, "steel", 0.0006, frame)          # decocker
        trigger(frame, 0.026, -0.028, 0.05)
        grip_bottom, grip_z = -0.134, 0.098
        mz = L1 - 0.002
        sight_h = top + 0.006
    else:  # deagle
        L0, L1, top, sw = 0.115, -0.15, 0.024, 0.0145
        side_x(slide, [(L0, -0.008), (L0, top - 0.004), (L0 - 0.01, top), (-0.03, top), (-0.03, -0.008)], sw, "finish", 0.0018)
        P = [(-0.03, -0.008), (-0.03, top), (L1, top), (L1, -0.004), (L1 + 0.01, -0.010), (-0.03, -0.010)]
        extrude(P, -sw + 0.003, sw - 0.003, "finish", 0.0025, mesh=slide)                  # triangular barrel
        picatinny(L1 + 0.005, -0.035, top, 0, "finish", slide)
        for i in range(8): box(0.0, 0.006, L0 - 0.008 - i * 0.004, 2 * sw + 0.0004, 0.020, 0.0016, "dark", 0.0, slide)
        side_x(frame, [(L0 - 0.004, -0.008), (-0.02, -0.008), (-0.02, -0.026), (0.02, -0.03), (L0 - 0.004, -0.028)], sw - 0.001, "finish", 0.0015)
        P = [(0.052, -0.026), (0.110, -0.026), (0.140, -0.140), (0.132, -0.150), (0.090, -0.150), (0.060, -0.05)]
        side_x(frame, rounded(P, 0.006, 3), 0.0165, "polymer", 0.003, 30)
        trigger(frame, 0.032, -0.028, 0.055)
        cyl_axis((-0.009, 0.006, 0.118), (0.009, 0.006, 0.118), 0.006, "steel", 12, frame)
        box(-0.0158, 0.004, 0.095, 0.003, 0.008, 0.018, "steel", 0.0008, slide)              # ambi safety
        box(0.0158, 0.004, 0.095, 0.003, 0.008, 0.018, "steel", 0.0008, slide)
        box(-0.0145, -0.016, 0.02, 0.003, 0.008, 0.016, "steel", 0.0006, frame)              # slide release
        for k in range(8):
            y = -0.045 - k * 0.010
            z = 0.086 + (-0.030 - y) * 0.29
            for sx in (1, -1):
                box(sx * 0.0166, y, z, 0.0006, 0.0013, 0.026, "dark", 0.0, frame)
        grip_bottom, grip_z = -0.150, 0.11
        mz = L1 - 0.002
        sight_h = top + RAIL_H + 0.0065   # front blade sits on the barrel rail
    g["body"] = frame
    g["slide"] = slide
    for k in ["stock_std", "stock_light", "stock_heavy"]: g[k] = Mesh()
    b = Mesh(); lathe([(mz, 0.0055), (mz + 0.003, 0.0055)], "steel", 16, 0, 0.002, b); lathe([(mz - 0.0005, 0.003), (mz, 0.003)], "dark", 10, 0, 0.002, b)
    g["barrel_std"] = (b, mz)
    # magazines: flush base plate / extended
    for key, ext in [("mag_std", 0.0), ("mag_ext", 0.035 if kind == "glock18" else 0.022)]:
        mm = Mesh()
        zc = grip_z
        P = [(zc - 0.018, grip_bottom + 0.02), (zc + 0.018, grip_bottom + 0.02), (zc + 0.018 + 0.006 * (ext > 0), grip_bottom - 0.004 - ext),
             (zc - 0.022, grip_bottom - 0.004 - ext)]
        side_x(mm, rounded(P, 0.003, 2), 0.012, "polymer" if kind == "glock18" else "steel", 0.0015)
        g[key] = mm
    g["mag_fast"] = g["mag_std"]; g["mag_drum"] = g["mag_ext"]
    g["irons"] = Mesh()
    g["muzzle_default"] = "none"
    meta = dict(irons_h=sight_h, mount_optic=[0, top if kind != "deagle" else top + RAIL_H, 0.03 if kind != "deagle" else -0.07],
                mount_under=[0, -0.03, -0.07], mount_laser=[0, -0.03, -0.07], grip=[0, -0.07, grip_z], hand=[0, -0.08, grip_z - 0.01],
                rail=False, slide=True, pistol=True)
    # real sight patterns: Glock white-U rear + dot front, 1911/USP three-dot, Desert Eagle notch + ramp on the rail
    rz = L0 - 0.011
    fzp = L1 + 0.012
    rstyle = {"glock18": "glock", "m1911": "3dot", "usp": "3dot"}.get(kind, "plain")
    fstyle = "ramp" if kind == "deagle" else "dot"
    SG.pistol_rear(slide, rz, top, sight_h, rstyle, half_w=sw - 0.0025, notch_w=0.0040 if kind != "m1911" else 0.0036)
    SG.pistol_front(slide, fzp, top if kind != "deagle" else top + RAIL_H, sight_h, fstyle)
    neon(slide, -sw - 0.0004, -sw, -0.003, L1 + 0.02, L0 - 0.03)
    sights(meta, (0, sight_h, rz), (0, sight_h, fzp), (0, top + 0.0004, L0 - 0.035))
    meta["eye_d"] = 0.17
    meta["display_top"] = True
    return g, meta


def build_m1911(): return build_pistol("m1911")
def build_glock18(): return build_pistol("glock18")
def build_deagle(): return build_pistol("deagle")

MORE = {"ak74": build_ak74, "rpk": build_rpk, "scarh": build_scarh, "m14": build_m14, "l115": build_l115, "mp5": build_mp5,
        "vector": build_vector, "p90": build_p90, "m870": build_m870, "aa12": build_aa12,
        "m1911": build_m1911, "glock18": build_glock18, "deagle": build_deagle}


# ===================================================================== new guns
def flip_meta(meta, rail_y, rear_z, front_z, display):
    yl = rail_y + RAIL_H + 0.0255
    meta["irons_h"] = yl
    meta["eye_d"] = 0.065
    return sights(meta, (0, yl, rear_z), (0, yl, front_z), display)


def yl_of(rail_y): return rail_y + RAIL_H + 0.0255


def skeleton_stock(z0, y=0.0, length=0.22, half=0.012):
    st = Mesh()
    side_x(st, rounded([(z0, y + 0.012), (z0 + length, y + 0.006), (z0 + length + 0.01, y - 0.006), (z0 + length + 0.01, y - 0.10),
                        (z0 + length - 0.01, y - 0.105), (z0 + 0.02, y - 0.03), (z0, y - 0.025)], 0.008, 3), half, "polymer", 0.003, 35)
    side_x(st, rounded([(z0 + 0.04, y - 0.005), (z0 + length - 0.03, y - 0.01), (z0 + length - 0.02, y - 0.07), (z0 + length - 0.06, y - 0.08)], 0.008, 3), half + 0.0005, "dark", 0.0)
    box(0, y - 0.045, z0 + length + 0.014, half * 2 + 0.01, 0.12, 0.008, "rubber", 0.002, st)
    return st


def set_stocks(g, st):
    g["stock_std"] = st; g["stock_light"] = st; g["stock_heavy"] = st


def build_g36c():
    g = {}; b = Mesh()
    side_x(b, rounded([(0.11, -0.012), (0.11, 0.020), (0.10, 0.030), (-0.17, 0.030), (-0.17, -0.012)], 0.004, 2), 0.0145, "finish", 0.003)
    picatinny(-0.17, 0.10, 0.030, 0, "finish", b)
    P = [(0.11, -0.012), (-0.11, -0.012), (-0.112, -0.07), (-0.06, -0.07), (-0.05, -0.048), (0.02, -0.048), (0.06, -0.04), (0.11, -0.03)]
    side_x(b, rounded(P, 0.004, 2), 0.0135, "polymer", 0.002)
    ar_grip(b, 0.0, -0.046)
    trigger(b, -0.03, -0.048)
    extrude_z(rounded([(-0.021, -0.024), (0.021, -0.024), (0.021, 0.012), (-0.021, 0.012)], 0.008, 3), -0.30, -0.17, "polymer", 0.003, 35, b)
    for z in np.linspace(-0.29, -0.19, 4):
        for sx in (-1, 1):
            box(sx * 0.0212, -0.006, z, 0.001, 0.012, 0.016, "dark", 0.0, b)
    box(0, 0.022, -0.13, 0.010, 0.010, 0.014, "steel", 0.001, b)
    neon(b, -0.0146, -0.014, 0.006, -0.16, 0.09)
    g["body"] = b
    set_stocks(g, skeleton_stock(0.11, 0.0))
    barrels(g, -0.38, 0.0095, -0.30)
    g["_magz"] = -0.085
    mags_from(g, lambda m, k, xo: curve_mag(m, -0.108, -0.062, -0.03, 0.09 * k, 0.03 * k, 0.022, xo, "polymer"))
    drum(g, -0.085, -0.12)
    irons = Mesh(); SG.hk_hood_front(irons, -0.16, 0.030 + RAIL_H, yl_of(0.030)); SG.hk_drum_rear(irons, 0.085, 0.030 + RAIL_H, yl_of(0.030)); g["irons"] = irons
    g["muzzle_default"] = "a2"
    meta = dict(mount_optic=[0, 0.030 + RAIL_H, -0.04], mount_under=[0, -0.024, -0.24], mount_laser=[0.021, -0.006, -0.25],
                grip=[0, -0.08, 0.04], hand=[0, -0.02, -0.24], rail=True)
    return g, flip_meta(meta, 0.030, 0.085, -0.16, (-0.0147, 0.012, 0.03))


def build_aug():
    g = {}; b = Mesh()
    P = [(0.31, -0.11), (0.31, 0.012), (0.27, 0.030), (-0.10, 0.030), (-0.10, -0.035), (0.13, -0.035), (0.16, -0.062), (0.27, -0.062)]
    side_x(b, rounded(P, 0.012, 3), 0.024, "finish", 0.006, 40)
    lathe([(-0.20, 0.020), (-0.10, 0.022)], "finish", 24, 0, 0.0, b)
    picatinny(-0.08, 0.22, 0.030, 0, "finish", b)
    # enclosed trigger guard + folding vertical foregrip
    box(0, -0.125, -0.055, 0.020, 0.008, 0.115, "polymer", 0.003, b)
    cyl_axis((0, -0.035, -0.115), (0, -0.135, -0.118), 0.014, "polymer", 16, b)
    side_x(b, rounded([(-0.035, -0.035), (0.005, -0.035), (0.030, -0.118), (0.0, -0.122)], 0.007, 3), 0.014, "polymer", 0.003)
    trigger(b, -0.045, -0.040, 0.05)
    neon(b, -0.0246, -0.024, -0.012, -0.08, 0.25)
    g["body"] = b
    set_stocks(g, Mesh())
    barrels(g, -0.44, 0.0095, -0.20)
    g["_magz"] = 0.12
    mags_from(g, lambda m, k, xo: curve_mag(m, 0.095, 0.145, -0.035, 0.09 * k, 0.03 * k, 0.022, xo, "polymer"))
    drum(g, 0.12, -0.11)
    g["irons"] = Mesh()
    g["muzzle_default"] = "a2"
    meta = dict(irons_h=0.06, mount_optic=[0, 0.030 + RAIL_H, 0.05], mount_under=[0, -0.035, -0.17], mount_laser=[0.024, 0.0, -0.06],
                grip=[0, -0.09, -0.02], hand=[0, -0.09, -0.115], rail=True, factory_optic="prism", bullpup=True)
    meta["display"] = [-0.0248, 0.0, 0.12]
    return g, meta


def build_mcx():
    g, meta = build_m4()
    set_stocks(g, skeleton_stock(0.088, -0.003, 0.20, 0.013))
    def mag(m, k, xo):
        curve_mag(m, -0.091, -0.030, -0.030, 0.07 * k, 0.012 * k, 0.024, xo, "polymer", segs=3)
    g["_magz"] = -0.06
    mags_from(g, mag)
    g["muzzle_default"] = "ak"
    meta["display"] = [-0.0125, 0.012, 0.030]
    return g, meta


def build_ump45():
    g = {}; b = Mesh()
    side_x(b, rounded([(0.10, -0.014), (0.10, 0.022), (0.09, 0.030), (-0.20, 0.030), (-0.20, -0.014)], 0.004, 2), 0.0145, "finish", 0.003)
    picatinny(-0.20, 0.09, 0.030, 0, "finish", b)
    side_x(b, [(0.10, -0.014), (-0.125, -0.014), (-0.125, -0.06), (-0.08, -0.06), (-0.075, -0.034), (0.10, -0.034)], 0.0135, "polymer", 0.002)
    ar_grip(b, 0.03, -0.032)
    trigger(b, -0.005, -0.034, 0.05)
    extrude_z(rounded([(-0.020, -0.020), (0.020, -0.020), (0.020, 0.010), (-0.020, 0.010)], 0.007, 3), -0.27, -0.20, "polymer", 0.003, 35, b)
    for z in np.linspace(-0.26, -0.21, 3):
        for sx in (-1, 1):
            box(sx * 0.0202, -0.004, z, 0.001, 0.010, 0.010, "dark", 0.0, b)
    box(-0.016, 0.014, -0.15, 0.008, 0.008, 0.016, "steel", 0.001, b)
    neon(b, -0.0146, -0.014, 0.004, -0.19, 0.08)
    g["body"] = b
    set_stocks(g, skeleton_stock(0.10, 0.004, 0.20, 0.012))
    barrels(g, -0.33, 0.009, -0.27, long_add=0.06, short_sub=0.02)
    g["_magz"] = -0.10
    mags_from(g, lambda m, k, xo: curve_mag(m, -0.122, -0.083, -0.03, 0.12 * k, 0.02 * k, 0.024, xo, "polymer", segs=2))
    drum(g, -0.10, -0.12, 0.055)
    irons = Mesh(); SG.hk_hood_front(irons, -0.19, 0.030 + RAIL_H, yl_of(0.030)); SG.hk_drum_rear(irons, 0.08, 0.030 + RAIL_H, yl_of(0.030)); g["irons"] = irons
    g["muzzle_default"] = "none"
    meta = dict(mount_optic=[0, 0.030 + RAIL_H, -0.05], mount_under=[0, -0.020, -0.24], mount_laser=[0.020, -0.004, -0.24],
                grip=[0, -0.08, 0.07], hand=[0, -0.02, -0.24], rail=True)
    return g, flip_meta(meta, 0.030, 0.08, -0.19, (-0.0147, 0.010, 0.02))


def build_mp7():
    g = {}; b = Mesh()
    side_x(b, rounded([(0.07, -0.022), (0.07, 0.020), (0.06, 0.028), (-0.12, 0.028), (-0.14, 0.0), (-0.14, -0.022)], 0.005, 2), 0.016, "finish", 0.003)
    picatinny(-0.12, 0.06, 0.028, 0, "finish", b)
    side_x(b, rounded([(-0.015, -0.022), (0.030, -0.022), (0.055, -0.115), (0.050, -0.125), (0.020, -0.125), (-0.005, -0.05)], 0.006, 3), 0.0145, "polymer", 0.003, 35)
    trigger(b, -0.025, -0.024, 0.04)
    cyl_axis((0, -0.022, -0.115), (0, -0.11, -0.12), 0.012, "polymer", 14, b)
    neon(b, -0.0163, -0.0157, 0.004, -0.11, 0.05)
    g["body"] = b
    st = Mesh()
    for sx in (-1, 1): cyl_axis((sx * 0.012, -0.008, 0.07), (sx * 0.012, -0.012, 0.25), 0.0045, "steel", 10, st)
    box(0, -0.045, 0.255, 0.034, 0.09, 0.012, "rubber", 0.003, st)
    set_stocks(g, st)
    barrels(g, -0.22, 0.0075, -0.14, long_add=0.05, short_sub=0.02)
    g["_magz"] = 0.035
    def mag(m, k, xo):
        P = [(0.008, -0.10), (0.036, -0.10), (0.050 + 0.012 * (k - 1), -0.13 - 0.06 * (k - 1)), (0.020 + 0.012 * (k - 1), -0.13 - 0.06 * (k - 1))]
        side_x(m, rounded(P, 0.003, 2), 0.0125, "polymer", 0.0015, x0=xo - 0.0125)
    mags_from(g, mag); drum(g, 0.03, -0.14, 0.05)
    irons = Mesh(); SG.flip_front_ears(irons, -0.11, 0.028 + RAIL_H, yl_of(0.028)); SG.ar_rear(irons, 0.05, 0.028 + RAIL_H, yl_of(0.028)); g["irons"] = irons
    g["muzzle_default"] = "none"
    meta = dict(mount_optic=[0, 0.028 + RAIL_H, -0.04], mount_under=[0, -0.022, -0.09], mount_laser=[0.016, 0.0, -0.09],
                grip=[0, -0.07, 0.025], hand=[0, -0.07, -0.115], rail=True)
    return g, flip_meta(meta, 0.028, 0.05, -0.11, (-0.0162, 0.008, 0.0))


def build_m82():
    g = {}; b = Mesh()
    side_x(b, rounded([(0.18, -0.012), (0.18, 0.040), (-0.30, 0.040), (-0.30, -0.012)], 0.004, 2), 0.022, "finish", 0.003)
    side_x(b, rounded([(0.18, -0.012), (-0.12, -0.012), (-0.12, -0.055), (0.18, -0.055)], 0.004, 2), 0.020, "finish", 0.003)
    picatinny(-0.30, 0.17, 0.040, 0, "finish", b)
    for k in range(10):
        box(0.0222, 0.014, -0.28 + k * 0.03, 0.001, 0.018, 0.012, "dark", 0.0, b)
    ar_grip(b, 0.05, -0.055, 0.0145)
    trigger(b, 0.035, -0.055, 0.05)
    side_x(b, rounded([(0.18, 0.020), (0.43, 0.010), (0.44, -0.002), (0.44, -0.12), (0.41, -0.125), (0.24, -0.06), (0.18, -0.055)], 0.01, 3), 0.019, "polymer", 0.004, 35)
    box(0, -0.06, 0.445, 0.044, 0.13, 0.012, "rubber", 0.003, b)
    cyl_axis((0, -0.12, 0.36), (0, -0.20, 0.36), 0.006, "steel", 10, b)          # monopod
    for sx in (-1, 1): cyl_axis((sx * 0.014, -0.02, -0.33), (sx * 0.016, -0.03, -0.62), 0.005, "steel", 10, b)   # folded bipod
    neon(b, -0.0226, -0.022, 0.028, -0.28, 0.16)
    g["body"] = b
    set_stocks(g, Mesh())
    barrels(g, -0.98, 0.0165, -0.30, long_add=0.08, short_sub=0.08)
    g["_magz"] = -0.06
    mags_from(g, lambda m, k, xo: curve_mag(m, -0.10, -0.02, -0.050, 0.05 * k, 0.0, 0.034, xo, "steel", segs=1))
    drum(g, -0.06, -0.12, 0.06)
    g["irons"] = Mesh()
    g["muzzle_default"] = "m82"
    meta = dict(irons_h=0.08, mount_optic=[0, 0.040 + RAIL_H, 0.0], mount_under=[0, -0.03, -0.40], mount_laser=[0.022, 0.0, -0.20],
                grip=[0, -0.10, 0.09], hand=[0, -0.06, -0.05], rail=True, factory_optic="scope8")
    meta["display"] = [-0.0226, 0.010, 0.10]
    return g, meta


def build_svd():
    g, meta = build_ak(False)
    b = g["body"]
    st = Mesh()
    P = [(0.090, 0.006), (0.40, -0.010), (0.41, -0.022), (0.41, -0.15), (0.38, -0.155), (0.30, -0.10), (0.20, -0.10), (0.16, -0.06), (0.090, -0.040)]
    side_x(st, rounded(P, 0.008, 3), 0.019, "wood", 0.004, 35)
    side_x(st, rounded([(0.13, -0.02), (0.30, -0.025), (0.30, -0.075), (0.17, -0.06)], 0.01, 3), 0.0195, "dark", 0.0)
    box(0, -0.08, 0.415, 0.040, 0.15, 0.008, "rubber", 0.002, st)
    set_stocks(g, st)
    barrels(g, -0.74, 0.0095, -0.168)
    g["_magz"] = -0.065
    mags_from(g, lambda m, k, xo: curve_mag(m, -0.098, -0.040, -0.030, 0.06 * k, 0.015 * k, 0.022, xo, "steel", segs=3))
    g["muzzle_default"] = "a2"
    meta["factory_optic"] = "scope4"
    meta["mount_under"] = [0, -0.024, -0.34]
    return g, meta


def build_m249():
    g = {}; b = Mesh()
    side_x(b, rounded([(0.12, -0.04), (0.12, 0.035), (0.10, 0.045), (-0.22, 0.045), (-0.22, -0.04)], 0.005, 2), 0.022, "finish", 0.003)
    box(0, 0.052, 0.01, 0.040, 0.014, 0.17, "finish", 0.003, b)               # feed tray cover
    picatinny(-0.07, 0.08, 0.059, 0, "finish", b)
    box(-0.024, 0.010, -0.02, 0.003, 0.020, 0.06, "dark", 0.0, b)            # feed port
    box(0, 0.026, -0.33, 0.012, 0.018, 0.06, "polymer", 0.003, b)            # carry handle
    box(0, 0.016, -0.34, 0.03, 0.004, 0.22, "finish", 0.001, b)              # heat shield
    extrude_z(rounded([(-0.024, -0.040), (0.024, -0.040), (0.024, -0.008), (-0.024, -0.008)], 0.009, 3), -0.40, -0.22, "polymer", 0.003, 35, b)
    for sx in (-1, 1): cyl_axis((sx * 0.012, -0.012, -0.42), (sx * 0.014, -0.02, -0.62), 0.0045, "steel", 10, b)
    ar_grip(b, 0.04, -0.040)
    trigger(b, 0.02, -0.042, 0.05)
    neon(b, -0.0226, -0.022, 0.030, -0.20, 0.10)
    g["body"] = b
    set_stocks(g, skeleton_stock(0.12, 0.0, 0.26, 0.016))
    barrels(g, -0.66, 0.0115, -0.22)
    g["_magz"] = -0.06
    def mag(m, k, xo):
        box(-0.012 + xo, -0.085 - 0.03 * (k - 1), -0.03, 0.05, 0.10 + 0.06 * (k - 1), 0.11, "tan", 0.008, m)
        box(-0.012 + xo, -0.035, -0.03, 0.03, 0.012, 0.04, "polymer", 0.002, m)
    mags_from(g, mag)
    m2 = Mesh(); mag(m2, 2.0, 0.0); g["mag_drum"] = m2
    irons = Mesh(); SG.hk_hood_front(irons, -0.47, 0.010, yl_of(0.059)); SG.m249_rear(irons, 0.07, 0.059 + RAIL_H, yl_of(0.059)); g["irons"] = irons
    g["muzzle_default"] = "a2"
    meta = dict(mount_optic=[0, 0.059 + RAIL_H, 0.0], mount_under=[0, -0.040, -0.32], mount_laser=[0.024, -0.024, -0.32],
                grip=[0, -0.08, 0.08], hand=[0, -0.04, -0.30], rail=True)
    return g, flip_meta(meta, 0.059, 0.07, -0.47, (-0.0226, 0.018, 0.06))


def build_python():
    g = {}; frame = Mesh(); slide = Mesh()
    side_x(frame, rounded([(0.075, -0.012), (0.075, 0.018), (0.045, 0.026), (-0.050, 0.026), (-0.050, -0.012)], 0.003, 2), 0.0118, "finish", 0.0015)
    lathe([(-0.036, 0.0195), (-0.032, 0.0205), (0.032, 0.0205), (0.036, 0.0195)], "finish", 24, 0, 0.004, frame)   # cylinder
    for k in range(6):
        a = k * math.pi / 3
        box(math.cos(a) * 0.0203, 0.004 + math.sin(a) * 0.0203, 0.0, 0.004, 0.004, 0.05, "dark", 0.0, frame)
    lathe([(-0.205, 0.0082), (-0.050, 0.0082)], "finish", 20, 0, 0.008, frame)                          # barrel
    box(0, -0.004, -0.128, 0.014, 0.014, 0.156, "finish", 0.003, frame)                                   # full underlug
    box(0, 0.020, -0.128, 0.008, 0.008, 0.156, "finish", 0.0015, frame)                                   # vent rib
    for k in range(6):
        box(0, 0.018, -0.07 - k * 0.022, 0.0082, 0.004, 0.010, "dark", 0.0, frame)
    SG.pistol_front(frame, -0.196, 0.024, 0.032, "ramp", w=0.0030, length=0.007)                       # red-insert ramp
    SG.pistol_rear(frame, 0.050, 0.026, 0.032, "python", half_w=0.0068, notch_w=0.0036, notch_d=0.0028)    # target rear
    box(0, 0.022, 0.080, 0.006, 0.014, 0.010, "steel", 0.001, frame)                                       # hammer
    P = [(0.045, -0.012), (0.080, -0.012), (0.110, -0.120), (0.100, -0.130), (0.066, -0.128), (0.050, -0.04)]
    side_x(frame, rounded(P, 0.008, 3), 0.0135, "wood", 0.003, 30)
    trigger(frame, 0.030, -0.014, 0.045)
    neon(frame, -0.0122, -0.0118, 0.012, -0.045, 0.04)
    g["body"] = frame
    g["slide"] = slide
    set_stocks(g, Mesh())
    b = Mesh(); lathe([(-0.2055, 0.004), (-0.205, 0.004)], "dark", 10, 0, 0.008, b)
    g["barrel_std"] = (b, -0.205)
    for k in ["mag_std", "mag_ext", "mag_fast", "mag_drum"]: g[k] = Mesh()
    g["irons"] = Mesh()
    g["muzzle_default"] = "none"
    meta = dict(irons_h=0.032, mount_optic=[0, 0.026, -0.02], mount_under=[0, -0.012, -0.10], mount_laser=[0, -0.012, -0.10],
                grip=[0, -0.07, 0.085], hand=[0, -0.08, 0.075], rail=False, pistol=True, slide=False)
    sights(meta, (0, 0.032, 0.050), (0, 0.032, -0.196), (0, 0.0262, 0.0))
    meta["eye_d"] = 0.17
    meta["display_top"] = True
    return g, meta


def build_spas12():
    g = {}; b = Mesh()
    side_x(b, rounded([(0.07, -0.04), (0.07, 0.025), (0.05, 0.032), (-0.14, 0.032), (-0.14, -0.04)], 0.004, 2), 0.018, "finish", 0.003)
    SG.spas_rear(b, 0.040, 0.032, 0.042)                                                                # circular aperture
    tube(-0.50, -0.14, 0.0125, 0.0165, 0, 0.002, "finish", 20, b)                                       # heat shield
    for k in range(9):
        for sx in (-1, 1):
            box(sx * 0.0163, 0.004, -0.17 - k * 0.036, 0.0012, 0.006, 0.014, "dark", 0.0, b)
    lathe([(-0.52, 0.013), (-0.14, 0.013)], "steel", 20, 0, -0.034, b)
    pump = Mesh()
    for i in range(8):
        z = -0.42 + i * 0.016
        lathe([(z, 0.020), (z + 0.003, 0.0215), (z + 0.013, 0.0215), (z + 0.016, 0.020)], "polymer", 20, 0, -0.03, pump)
    g["pump"] = pump
    SG.blade_front(b, -0.52, 0.011, 0.042)                                                              # big blade foresight
    ar_grip(b, 0.03, -0.04)
    trigger(b, 0.0, -0.04, 0.055)
    neon(b, -0.0184, -0.0178, 0.0, -0.13, 0.05)
    g["body"] = b
    st = Mesh()
    for sx in (-1, 1): cyl_axis((sx * 0.014, 0.012, 0.07), (sx * 0.014, -0.02, 0.33), 0.004, "steel", 8, st)
    box(0, -0.04, 0.335, 0.036, 0.13, 0.010, "steel", 0.002, st)
    box(0, 0.015, 0.30, 0.012, 0.03, 0.03, "steel", 0.002, st)                                         # stock hook
    set_stocks(g, st)
    barrels(g, -0.56, 0.0115, -0.14, long_add=0.08, short_sub=0.10)
    g["_magz"] = -0.05
    def mag(m, k, xo):
        if k > 1.2: lathe([(-0.62, 0.0125), (-0.52, 0.0125)], "steel", 20, 0, -0.034, m)
    mags_from(g, mag); g["mag_drum"] = Mesh()
    rail = Mesh(); picatinny(-0.13, 0.03, 0.032, 0, "finish", rail); g["optic_rail"] = rail
    g["irons"] = Mesh()
    g["muzzle_default"] = "none"
    meta = dict(irons_h=0.042, mount_optic=[0, 0.032 + RAIL_H, -0.05], mount_under=[0, -0.052, -0.30], mount_laser=[0.022, -0.03, -0.30],
                grip=[0, -0.08, 0.06], hand=[0, -0.05, -0.36], rail=False)
    sights(meta, (0, 0.042, 0.040), (0, 0.042, -0.52), (-0.0185, 0.006, -0.02))
    meta["eye_d"] = 0.065
    return g, meta


def build_ksg():
    g = {}; b = Mesh()
    P = [(0.28, -0.10), (0.28, 0.020), (0.24, 0.035), (-0.08, 0.035), (-0.08, -0.045), (0.06, -0.045), (0.10, -0.065), (0.20, -0.065)]
    side_x(b, rounded(P, 0.012, 3), 0.023, "finish", 0.006, 40)
    picatinny(-0.08, 0.24, 0.035, 0, "finish", b)
    for sx in (-1, 1): lathe([(-0.40, 0.011), (-0.08, 0.011)], "steel", 18, sx * 0.011, -0.030, b)        # twin tubes
    pump = Mesh()
    extrude_z(rounded([(-0.028, -0.048), (0.028, -0.048), (0.028, -0.010), (-0.028, -0.010)], 0.012, 3), -0.32, -0.18, "polymer", 0.004, 35, pump)
    cyl_axis((0, -0.048, -0.24), (0, -0.12, -0.245), 0.013, "polymer", 14, pump)
    g["pump"] = pump
    ar_grip(b, 0.02, -0.044)
    trigger(b, -0.01, -0.046, 0.05)
    neon(b, -0.0236, -0.023, 0.0, -0.06, 0.24)
    g["body"] = b
    set_stocks(g, Mesh())
    barrels(g, -0.47, 0.011, -0.08, long_add=0.07, short_sub=0.06)
    g["_magz"] = 0.0
    mags_from(g, lambda m, k, xo: None); g["mag_drum"] = Mesh()
    irons = Mesh(); SG.flip_front_ears(irons, -0.07, 0.035 + RAIL_H, yl_of(0.035)); SG.ghost_ring_rear(irons, 0.21, 0.035 + RAIL_H, yl_of(0.035)); g["irons"] = irons
    g["muzzle_default"] = "none"
    meta = dict(mount_optic=[0, 0.035 + RAIL_H, 0.05], mount_under=[0, -0.048, -0.40], mount_laser=[0.028, -0.03, -0.26],
                grip=[0, -0.09, 0.06], hand=[0, -0.10, -0.245], rail=True, bullpup=True)
    return g, flip_meta(meta, 0.035, 0.21, -0.07, (-0.0237, 0.010, 0.12))


def build_usp(): return build_pistol("usp")


MORE.update({"g36c": build_g36c, "aug": build_aug, "mcx": build_mcx, "ump45": build_ump45, "mp7": build_mp7, "m82": build_m82,
             "svd": build_svd, "m249": build_m249, "usp": build_usp, "python": build_python, "spas12": build_spas12, "ksg": build_ksg})
