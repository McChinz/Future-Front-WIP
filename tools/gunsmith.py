"""Builds every gun and attachment for Future Front from real-world dimensions.
Run: python3 tools/gunsmith.py [out_dir] [--preview dir]
Writes models/guns/<id>.glb, models/attachments/<id>.glb and models/guns/guns.json (mount points / sight heights)."""
import sys, os, json, math
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from meshkit import *

# ===================================================================== helpers
def extrude_z(P_xy, z0, z1, mat="finish", bevel=0.0012, smooth_deg=28.0, mesh=None):
    """Extrude a cross-section [(x,y)] along Z from z0 to z1."""
    tmp = extrude([(p[0], p[1]) for p in P_xy], z0, z1, mat, bevel, smooth_deg)
    out = mesh or Mesh()
    for m, chunks in tmp.parts.items():
        for V, N, I in chunks:
            V2 = V[:, [2, 1, 0]].copy(); N2 = N[:, [2, 1, 0]].copy()
            out.add(m, V2, N2, fix_winding(V2, N2, I))
    return out

def octagon(w, top, bot, c):
    h = w / 2
    return [(-h + c, bot), (h - c, bot), (h, bot + c), (h, top - c), (h - c, top), (-h + c, top), (-h, top - c), (-h, bot + c)]

def side_x(m, P, half, mat="finish", bevel=0.0012, smooth=28.0, x0=None):
    """Extrude profile P [(z,y)] symmetric about x=0 with given half width."""
    return extrude(P, -half if x0 is None else x0, half if x0 is None else x0 + 2 * half, mat, bevel, smooth, mesh=m)

def rounded(P, r, segs=3):
    return round_corners(P, r, segs)

RAIL_H = 0.0110   # rail top above rail base


def neon(m, x0, x1, y, z0, z1):
    """Thin emissive accent strip on a face (cyberpunk lighting)."""
    box((x0 + x1) / 2, y, (z0 + z1) / 2, abs(x1 - x0), 0.0022, abs(z1 - z0), "neon", 0.0, m)


def sights(meta, rear, front, display=None):
    meta["sight_rear"] = [float(v) for v in rear]
    meta["sight_front"] = [float(v) for v in front]
    if display is not None:
        meta["display"] = [float(v) for v in display]
    return meta

# ===================================================================== shared AR / modern parts
def flip_sight_front(m, z, y):
    box(0, y + 0.004, z, 0.018, 0.008, 0.03, "polymer", 0.0015, m)
    P = [(z - 0.010, y + 0.006), (z + 0.010, y + 0.006), (z + 0.004, y + 0.030), (z - 0.004, y + 0.030)]
    extrude(rounded(P, 0.002), -0.0085, -0.0055, "polymer", 0.0005, mesh=m)
    extrude(rounded(P, 0.002), 0.0055, 0.0085, "polymer", 0.0005, mesh=m)
    box(0, y + 0.0175, z, 0.0022, 0.016, 0.0022, "steel", 0.0003, m)         # post (tip on the sight line)

def flip_sight_rear(m, z, y):
    box(0, y + 0.004, z, 0.020, 0.008, 0.028, "polymer", 0.0015, m)
    P = [(z - 0.006, y + 0.006), (z + 0.008, y + 0.006), (z + 0.004, y + 0.034), (z - 0.004, y + 0.034)]
    for sx in (-1, 1):   # two uprights holding an open peep aperture
        extrude(rounded(P, 0.002), sx * 0.0085 - 0.0015, sx * 0.0085 + 0.0015, "polymer", 0.0006, mesh=m)
    box(0, y + 0.0335, z, 0.020, 0.003, 0.008, "polymer", 0.0008, m)
    box(0, y + 0.0185, z, 0.020, 0.0035, 0.007, "polymer", 0.0008, m)
    tube(z - 0.0035, z + 0.0035, 0.0017, 0.0048, 0, y + 0.0255, "steel", 20, m)
    for sx in (-1, 1):
        box(sx * 0.0066, y + 0.0255, z, 0.0036, 0.0028, 0.005, "steel", 0.0004, m)

def a2_flash_hider(m, z, r=0.0112):
    lathe([(z - 0.055, r * 0.95), (z - 0.052, r), (z - 0.008, r), (z - 0.004, r * 0.85), (z, r * 0.85)], "steel", 20, 0, 0, m)
    for i in range(5):
        a = math.pi / 2 + (i - 2) * 0.55
        box(math.cos(a) * r, math.sin(a) * r, z - 0.030, 0.003, 0.003, 0.03, "dark", 0.0, m)

def curve_mag(mesh, z_front, z_back, y_top, drop, fwd, width, xoff=0.0, mat="polymer", segs=8, base=True):
    """Curved box magazine: top opening between z_front..z_back at y_top, bottom moved forward by fwd."""
    front, back = [], []
    depth = z_back - z_front
    for i in range(segs + 1):
        t = i / segs
        y = y_top - t * (drop + 0.07)
        shift = -fwd * t ** 1.6
        front.append((z_front + shift, y)); back.append((z_back + shift + depth * 0.05 * t, y))
    P = front + back[::-1]
    extrude(P, xoff - width / 2, xoff + width / 2, mat, 0.0018, 40, mesh)
    import detailer
    detailer.register_profile(mesh, front, back, xoff, width, mat)
    if base:
        zf, yb = front[-1]; zb, _ = back[-1]
        extrude([(zf - 0.004, yb + 0.004), (zb + 0.004, yb + 0.004), (zb + 0.005, yb - 0.006), (zf - 0.005, yb - 0.006)],
                xoff - width / 2 - 0.0015, xoff + width / 2 + 0.0015, mat, 0.0015, 20, mesh)


# ===================================================================== GUN: M4
def build_m4():
    g = {}
    body = Mesh()
    # upper receiver
    P = [(0.085, -0.012), (0.085, 0.022), (0.078, 0.030), (-0.088, 0.030), (-0.088, -0.012)]
    side_x(body, P, 0.0115, "finish", 0.0014)
    box(0.0128, 0.012, 0.050, 0.004, 0.012, 0.018, "finish", 0.001, body)        # brass deflector
    box(0.0118, 0.012, -0.010, 0.0012, 0.016, 0.062, "dark", 0.0, body)         # ejection port
    box(0.0123, 0.012, -0.012, 0.0008, 0.015, 0.052, "finish", 0.0003, body)    # dust cover
    cyl_axis((0.0145, 0.016, 0.075), (0.0145, 0.016, 0.040), 0.0055, "finish", 16, body)  # forward assist
    lathe([(0.030, 0.0072), (0.040, 0.0072)], "steel", 16, 0.0145, 0.016, body)
    bolt = Mesh()
    box(0.0110, 0.012, -0.010, 0.0010, 0.012, 0.050, "steel", 0.0002, bolt)    # bolt carrier seen through the port
    g["bolt"] = bolt
    cyl_axis((0.0128, 0.0035, -0.042), (0.0128, 0.0035, 0.022), 0.0012, "steel", 8, body)   # dust cover hinge rod
    for z in (-0.084, 0.080):
        cyl_axis((-0.0122, 0.004, z), (0.0122, 0.004, z), 0.0016, "steel", 8, body)       # upper pins
    box(-0.0119, 0.010, 0.020, 0.0008, 0.010, 0.012, "steel", 0.0003, body)            # bolt release detail
    box(0, 0.026, 0.095, 0.020, 0.006, 0.024, "finish", 0.001, body)             # charging handle
    box(0.012, 0.026, 0.104, 0.010, 0.006, 0.006, "finish", 0.001, body)
    # lower receiver
    P = [(0.088, -0.012), (-0.092, -0.012), (-0.095, -0.074), (-0.028, -0.074), (-0.024, -0.050), (0.040, -0.050),
         (0.060, -0.044), (0.080, -0.038), (0.088, -0.026)]
    side_x(body, rounded(P, 0.003, 2), 0.0112, "finish", 0.0014)
    for z in (-0.075, 0.075):
        cyl_axis((-0.0125, -0.020, z), (0.0125, -0.020, z), 0.0025, "steel", 10, body)   # takedown pins
    box(-0.0118, -0.030, 0.048, 0.003, 0.004, 0.016, "steel", 0.0005, body)            # selector
    box(0.0118, -0.032, -0.022, 0.0025, 0.007, 0.007, "steel", 0.0005, body)           # mag release
    box(-0.0118, -0.022, -0.040, 0.0025, 0.012, 0.016, "steel", 0.0005, body)          # bolt catch
    # trigger guard + trigger
    box(0, -0.068, 0.005, 0.008, 0.004, 0.058, "finish", 0.001, body)
    box(0, -0.060, -0.022, 0.008, 0.018, 0.004, "finish", 0.001, body)
    extrude([(0.008, -0.050), (0.002, -0.050), (0.003, -0.058), (0.000, -0.064), (0.003, -0.066), (0.008, -0.058)],     # blade curls forward
            -0.002, 0.002, "steel", 0.0004, mesh=body)
    # pistol grip (MOE style)
    P = [(0.032, -0.046), (0.072, -0.044), (0.106, -0.128), (0.104, -0.143), (0.072, -0.143), (0.064, -0.13), (0.036, -0.064)]
    side_x(body, rounded(P, 0.008, 3), 0.0135, "polymer", 0.003, 35)
    for sx in (1, -1):   # textured grip panels
        side_x(body, rounded([(0.046, -0.06), (0.070, -0.058), (0.094, -0.118), (0.074, -0.124)], 0.005, 2), 0.0007, "rubber", 0.0003, x0=sx * 0.0135 - 0.0003)
    # buffer tube + castle nut
    lathe([(0.088, 0.0145), (0.27, 0.0145), (0.272, 0.012)], "finish", 20, 0, -0.003, body)
    lathe([(0.088, 0.018), (0.098, 0.018)], "steel", 12, 0, -0.003, body)
    for k in range(6):   # castle nut notches
        a = k * math.pi / 3
        box(math.cos(a) * 0.018, -0.003 + math.sin(a) * 0.018, 0.093, 0.004, 0.004, 0.011, "dark", 0.0, body)
    box(0, -0.027, 0.092, 0.024, 0.010, 0.006, "steel", 0.001, body)                  # QD end plate
    cyl_axis((-0.013, -0.027, 0.092), (0.013, -0.027, 0.092), 0.0045, "steel", 12, body)
    # free-float M-LOK handguard
    oct_ = octagon(0.050, 0.030, -0.021, 0.011)
    extrude_z(oct_, -0.42, -0.088, "finish", 0.002, 30, body)
    for sx in (1, -1):
        mlok_slots(-0.41, -0.10, 0.004, sx * 0.025, 6, mesh=body)
    for z in np.linspace(-0.40, -0.12, 6):
        box(0, -0.0212, z, 0.007, 0.0012, 0.032, "dark", 0.0, body)
    for sx in (1, -1):   # M-LOK slots on the lower 45-degree faces
        for z in np.linspace(-0.39, -0.13, 5):
            m45 = Mesh(); box(0, 0, 0, 0.0012, 0.007, 0.030, "dark", 0.0, m45)
            body.extend(m45, chain(T_translate(sx * 0.0195, -0.0155, z), T_rot("z", sx * math.pi / 4)))
    lathe([(-0.425, 0.0262), (-0.419, 0.0268)], "finish", 8, 0, 0.0045, body)            # handguard end cap
    for z, sx in ((-0.40, 1), (-0.40, -1), (-0.12, -1)):
        lathe([(z - 0.006, 0.0058), (z + 0.006, 0.0058)], "steel", 14, 0, 0, Mesh())
        cyl_axis((sx * 0.0255, -0.005, z), (sx * 0.0285, -0.005, z), 0.0058, "steel", 14, body)   # QD sling cups
        cyl_axis((sx * 0.0286, -0.005, z), (sx * 0.0290, -0.005, z), 0.0032, "dark", 10, body)
    # continuous top rail
    picatinny(-0.42, 0.078, 0.030, 0, "finish", body)
    for sx in (1, -1):
        neon(body, sx * 0.0250, sx * 0.0256, 0.021, -0.40, -0.11)
    neon(body, -0.0118, -0.0112, -0.004, -0.08, 0.06)
    g["body"] = body
    # barrels: exposed section length varies
    for name, muzzle, r in [("barrel_std", -0.505, 0.0095), ("barrel_long", -0.585, 0.0095), ("barrel_short", -0.46, 0.0095), ("barrel_heavy", -0.505, 0.0125),
                            ("barrel_fluted", -0.525, 0.0115), ("barrel_match", -0.60, 0.0102)]:
        b = Mesh()
        lathe([(muzzle, r * 0.8), (muzzle + 0.003, r), (-0.09, r)], "steel", 24, 0, 0, b)
        if name in ("barrel_heavy", "barrel_fluted"):
            for k in range(6 if name == "barrel_heavy" else 8):
                a = k * math.pi / (3 if name == "barrel_heavy" else 4)
                box(math.cos(a) * r, math.sin(a) * r, (muzzle - 0.42) / 2, 0.003, 0.003, abs(muzzle + 0.43) * 0.8, "dark", 0.0, b)
        if name == "barrel_match":
            lathe([(-0.43, 0.0118), (-0.425, 0.0118)], "steel", 20, 0, 0, b)
        g[name] = (b, muzzle)
    # stocks
    s = Mesh()
    P = [(0.175, 0.018), (0.280, 0.026), (0.292, 0.018), (0.292, -0.094), (0.284, -0.100), (0.262, -0.096), (0.205, -0.036), (0.175, -0.030)]
    side_x(s, rounded(P, 0.006, 3), 0.019, "polymer", 0.003, 35)
    box(0, -0.038, 0.296, 0.036, 0.120, 0.009, "rubber", 0.002, s)
    box(0, -0.040, 0.250, 0.006, 0.020, 0.020, "steel", 0.001, s)
    box(0, -0.050, 0.210, 0.010, 0.022, 0.030, "polymer", 0.002, s)                    # adjustment lever
    side_x(s, rounded([(0.215, -0.048), (0.262, -0.052), (0.262, -0.074), (0.238, -0.072)], 0.004, 2), 0.0193, "dark", 0.0)  # sling slot
    g["stock_std"] = s
    s = Mesh()
    P = [(0.165, 0.016), (0.285, 0.022), (0.292, 0.014), (0.292, -0.088), (0.284, -0.094), (0.270, -0.090), (0.205, -0.024), (0.165, -0.022)]
    side_x(s, rounded(P, 0.005, 3), 0.013, "polymer", 0.0025, 35)
    side_x(s, rounded([(0.215, -0.020), (0.265, -0.010), (0.268, -0.070), (0.250, -0.072)], 0.006, 3), 0.0135, "dark", 0.0)
    box(0, -0.036, 0.296, 0.026, 0.110, 0.008, "rubber", 0.002, s)
    g["stock_light"] = s
    s = Mesh()
    P = [(0.09, 0.020), (0.33, 0.030), (0.34, 0.020), (0.34, -0.108), (0.33, -0.115), (0.30, -0.112), (0.12, -0.040), (0.09, -0.034)]
    side_x(s, rounded(P, 0.008, 3), 0.021, "polymer", 0.003, 35)
    box(0, -0.042, 0.345, 0.044, 0.140, 0.010, "rubber", 0.002, s)
    g["stock_heavy"] = s
    # magazines (curved STANAG)
    def stanag(drop, mesh, xoff=0.0):
        curve_mag(mesh, -0.091, -0.030, -0.030, drop, 0.030 + drop * 0.25, 0.0225, xoff, "polymer")
    def ribs(mesh, xoff=0.0):
        for sx in (1, -1):
            for k in range(4):
                box(xoff + sx * 0.0113, -0.045 - k * 0.006, -0.062, 0.0012, 0.0025, 0.056, "polymer", 0.0004, mesh)
            box(xoff + sx * 0.0112, -0.075, -0.058, 0.0008, 0.010, 0.020, "dark", 0.0, mesh)
    mg = Mesh(); stanag(0.085, mg); g["mag_std"] = mg          # windowed: no side ribs over the window
    mg = Mesh(); stanag(0.17, mg); ribs(mg); g["mag_quad"] = mg
    mg = Mesh(); stanag(0.14, mg); g["mag_ext"] = mg
    mg = Mesh(); stanag(0.085, mg); stanag(0.085, mg, 0.025); box(0.0125, -0.14, -0.072, 0.006, 0.03, 0.05, "steel", 0.001, mg); g["mag_fast"] = mg
    mg = Mesh()
    box(0, -0.05, -0.062, 0.022, 0.05, 0.058, "polymer", 0.002, mg)
    for sx in (-1, 1):
        cyl_axis((sx * 0.003, -0.125, -0.065), (sx * 0.036, -0.125, -0.065), 0.052, "polymer", 32, mg)
        cyl_axis((sx * 0.036, -0.125, -0.065), (sx * 0.039, -0.125, -0.065), 0.042, "dark", 32, mg)
    g["mag_drum"] = mg
    # iron sights (flip-up)
    from sights import ar_rear, ar_front
    irons = Mesh()
    yl0 = 0.030 + RAIL_H + 0.0255
    ar_front(irons, -0.405, 0.030 + RAIL_H, yl0)
    ar_rear(irons, 0.060, 0.030 + RAIL_H, yl0)
    g["irons"] = irons
    g["muzzle_default"] = "a2"
    meta = dict(irons_h=0.030 + RAIL_H + 0.0255, mount_optic=[0, 0.030 + RAIL_H, -0.03], mount_under=[0, -0.021, -0.33],
                mount_laser=[0.025, 0.004, -0.36], grip=[0.0, -0.08, 0.075], hand=[0.0, -0.02, -0.30], rail=True)
    yl = 0.030 + RAIL_H + 0.0255
    sights(meta, (0, yl, 0.060), (0, yl, -0.405), (-0.0125, 0.012, 0.030))
    meta["eye_d"] = 0.065
    return g, meta


# ===================================================================== driver
def cyberize(g, meta):
    """Futuristic dressing shared by every gun: a segmented charge bar under the holo ammo counter,
    a glowing cell window, and emissive coil rings near the muzzle of each barrel."""
    d = meta.get("display")
    if d and not meta.get("display_top"):
        x, y, z = d
        for k in range(5):
            box(x - 0.0003, y - 0.0085, z - 0.009 + k * 0.0045, 0.0008, 0.0020, 0.0034, "neon", 0.0, g["body"])
        box(x - 0.0003, y + 0.0002, z - 0.040, 0.0008, 0.0050, 0.016, "neon_red", 0.0, g["body"])
    if meta.get("pistol"):
        return
    for key, val in list(g.items()):
        if not (key.startswith("barrel_") and isinstance(val, tuple)):
            continue
        mesh, mz = val
        allv = np.concatenate([V for ch in mesh.parts.values() for V, _, _ in ch])
        for zc in (mz + 0.030, mz + 0.040, mz + 0.050):
            sl = allv[np.abs(allv[:, 2] - zc) < 0.004]
            if len(sl) < 4:
                continue
            r = (sl[:, 0].max() - sl[:, 0].min()) / 2
            if r < 0.004 or r > 0.03:
                continue
            cy = sl[:, 1].min() + r
            tube(zc - 0.0014, zc + 0.0014, r + 0.0002, r + 0.0013, 0, cy, "neon", 20, mesh)


SEAT_SKIP = {"m1911", "glock18", "deagle", "usp", "python", "mp7", "p90", "m870", "spas12", "ksg",
             "bizon", "pkm", "mg3", "ultimax", "mac10", "wa2000"}


def _ray_hits(Tri, o, d):
    """Distances along ray o + t*d (t > 0) where it crosses any triangle of Tri [n,3,3]."""
    e1 = Tri[:, 1] - Tri[:, 0]; e2 = Tri[:, 2] - Tri[:, 0]
    p = np.cross(d, e2); det = (e1 * p).sum(1)
    ok = np.abs(det) > 1e-12
    inv = np.where(ok, 1.0 / np.where(ok, det, 1.0), 0.0)
    tv = o - Tri[:, 0]
    u = (tv * p).sum(1) * inv
    q = np.cross(tv, e1)
    v = (q * d).sum(1) * inv
    t = (q * e2).sum(1) * inv
    hit = ok & (u >= 0) & (v >= 0) & (u + v <= 1) & (t > 1e-6)
    return np.sort(t[hit])


def seat_mags(gid, g):
    """Fit every magazine inside its mag well: the mag is narrowed to slide between the well's walls and the part
    that sits in the well is clamped between its front and back faces, so nothing shows through the outside."""
    if gid in SEAT_SKIP or "body" not in g or "mag_std" not in g or not g["mag_std"].parts:
        return
    tris = []
    for ch in g["body"].parts.values():
        for V, _, I in ch:
            tris.append(V[I])
    Tri = np.concatenate(tris)
    MV = np.concatenate([V for ch in g["mag_std"].parts.values() for V, _, _ in ch])
    y_top = MV[:, 1].max()
    top = MV[MV[:, 1] > y_top - 0.004]
    zmid = (top[:, 2].min() + top[:, 2].max()) / 2
    mag_hw = np.abs(top[:, 0]).max()
    # lowest body surface right above the magazine's centre line = bottom lip of the well
    h = _ray_hits(Tri, np.array([0.0, y_top - 0.25, zmid]), np.array([0.0, 1.0, 0.0]))
    if len(h) == 0:
        return
    y_wb = y_top - 0.25 + h[0]
    if y_top - y_wb < 0.006:
        print(gid, "no mag well (mag hangs below the receiver)")
        return
    # measure the well from the outside in (overlapping inner parts can't fool it): side walls sampled along the
    # well, front/back faces sampled at several heights; the tightest sample wins
    hw, zf_w, zb_w = 1.0, -1.0, 1.0
    zs = np.linspace(top[:, 2].min() + 0.004, top[:, 2].max() - 0.004, 5)
    for yc in np.linspace(y_wb + 0.004, y_top - 0.002, 4):
        for zc in zs:
            for sgn in (1.0, -1.0):
                h = _ray_hits(Tri, np.array([sgn * 0.3, yc, zc]), np.array([-sgn, 0.0, 0.0]))
                if len(h):
                    hw = min(hw, 0.3 - h[0])
        # front/back from inside the well outward (outside rays would hit the grip or trigger guard)
        o = np.array([0.0, yc, zmid])
        hf = _ray_hits(Tri, o, np.array([0.0, 0.0, -1.0])); hb = _ray_hits(Tri, o, np.array([0.0, 0.0, 1.0]))
        if len(hf):
            zf_w = max(zf_w, zmid - hf[0])
        if len(hb):
            zb_w = min(zb_w, zmid + hb[0])
    if hw > 0.5:
        return
    top_len = top[:, 2].max() - top[:, 2].min()
    if zb_w - zf_w < top_len * 0.8:          # inner parts confused the front/back probe: leave length alone
        zf_w, zb_w = -1.0, 1.0
    lim_x = hw - 0.0016
    sx = min(1.0, lim_x / mag_hw)
    for key, m in g.items():
        if not (key.startswith("mag_") and isinstance(m, Mesh)):
            continue
        for mat, chunks in m.parts.items():
            for k, (V, N, I) in enumerate(chunks):
                V = V.copy()
                col = np.abs(V[:, 0]) <= mag_hw + 0.0012          # the magazine column that enters the well
                V[col, 0] *= sx
                inw = col & (V[:, 1] > y_wb - 0.001)
                V[inw, 2] = np.clip(V[inw, 2], zf_w + 0.003, zb_w - 0.003)
                chunks[k] = (V, N, I)
    print(gid, "mag seated: well half-width %.4f  z %.3f..%.3f  lip y %.3f  width x%.2f" % (hw, zf_w, zb_w, y_wb, sx))
    return {"sx": sx, "y_wb": y_wb, "zf": zf_w + 0.003, "zb": zb_w - 0.003}


SHELLS = {"m870": "shell", "spas12": "shell", "ksg": "shell", "aa12": "shell", "m1911": "pistol", "glock18": "pistol",
          "deagle": "pistol", "usp": "pistol", "mp5": "pistol", "vector": "pistol", "ump45": "pistol", "mp7": "pistol",
          "p90": "pistol", "m82": "fifty", "python": ""}
ACTIONS = {"m870": "pump", "spas12": "pump", "ksg": "pump", "l115": "bolt", "python": "none"}


def eject_info(gid, g, meta):
    """Where spent cases leave the gun (model space), which way they fly and how the action cycles."""
    out = {"shell": SHELLS.get(gid, "rifle"), "action": ACTIONS.get(gid, "auto"), "eject_dir": [1.0, 0.55, 0.3]}
    if gid == "mp7":
        out["eject"] = [0.016, 0.012, -0.03]
        return out
    if gid in ("p90", "ksg"):
        out["eject_dir"] = [0.15, -1.0, 0.1]          # bottom ejection
        out["eject"] = [0.0, -0.05, 0.04] if gid == "p90" else [0.0, -0.065, 0.12]
        return out
    if "slide" in g and isinstance(g["slide"], Mesh) and g["slide"].parts:
        lo, hi = g["slide"].bounds()
        out["eject"] = [round(float(hi[0]) * 0.4, 4), round(float(hi[1]) - 0.004, 4), round(float(hi[2] - (hi[2] - lo[2]) * 0.42), 4)]
        out["eject_dir"] = [1.0, 0.8, 0.2]
        return out
    if gid == "m870":
        out["eject"] = [0.0185, 0.004, -0.06]
        return out
    Tri = np.concatenate([V[I] for ch in g["body"].parts.values() for V, _, I in ch])
    mag = g.get("mag_std")
    if mag is not None and mag.parts:
        MV = np.concatenate([V for ch in mag.parts.values() for V, _, _ in ch])
        y_top = MV[:, 1].max(); zb = MV[MV[:, 1] > y_top - 0.004][:, 2].max()
    else:
        y_top, zb = -0.03, float(meta.get("grip", [0, 0, 0.05])[2]) - 0.08
    y, z = y_top + 0.04, zb + 0.004
    h = _ray_hits(Tri, np.array([0.3, y, z]), np.array([-1.0, 0.0, 0.0]))
    x = 0.3 - h[0] if len(h) else 0.013
    out["eject"] = [round(float(x), 4), round(float(y), 4), round(float(z), 4)]
    return out


def handguard_box(gid, g, meta):
    """Envelope of the factory fore-end around the support hand: [z_front, z_back, y_bot, y_top, half width].
    Handguard and side-rail parts are fitted to it so they wrap the real handguard instead of clipping through it."""
    if "body" not in g or "hand" not in meta:
        return None
    tris = [V[I] for ch in g["body"].parts.values() for V, _, I in ch]
    if not tris:
        return None
    Tri = np.concatenate(tris)
    hz = float(meta["hand"][2]); hy = float(meta["hand"][1])
    rows = []
    for z in np.arange(hz - 0.16, hz + 0.16, 0.008):
        up = _ray_hits(Tri, np.array([0.0, -0.4, z]), np.array([0.0, 1.0, 0.0]))
        dn = _ray_hits(Tri, np.array([0.0, 0.4, z]), np.array([0.0, -1.0, 0.0]))
        if len(up) == 0 or len(dn) == 0:
            rows.append(None); continue
        yb, yt = -0.4 + up[0], 0.4 - dn[0]
        hw = 0.0
        for y in np.linspace(yb + 0.002, yt - 0.002, 5):
            sx = _ray_hits(Tri, np.array([0.3, y, z]), np.array([-1.0, 0.0, 0.0]))
            if len(sx):
                hw = max(hw, 0.3 - sx[0])
        rows.append((z, yb, yt, hw) if hw > 0.0 else None)
    # contiguous run through the hand that is fatter than a bare barrel
    mid = min(range(len(rows)), key=lambda i: abs(np.arange(hz - 0.16, hz + 0.16, 0.008)[i] - hz))
    def fat(r):
        return r is not None and r[3] > 0.014 and r[2] - r[1] > 0.022
    if not fat(rows[mid]):
        return None
    a = b = mid
    while a > 0 and fat(rows[a - 1]):
        a -= 1
    while b < len(rows) - 1 and fat(rows[b + 1]):
        b += 1
    run = rows[a:b + 1]
    zf, zb = run[0][0], run[-1][0]
    yb = float(np.median([r[1] for r in run])); yt = float(np.median([r[2] for r in run]))
    hw = max(r[3] for r in run)
    return [round(float(zf), 4), round(float(zb), 4), round(yb, 4), round(yt, 4), round(float(hw), 4)]


def finalize(gid, g, meta, out_dir, preview_dir=None):
    import detailer, attachments  # noqa: F401  (attachments registers the smoke material)
    seat = seat_mags(gid, g)
    nb = detailer.body_detail(gid, g, meta, _ray_hits)
    wins, profs = detailer.mag_detail(gid, g, seat)
    meta = dict(meta)
    if wins:
        meta["mag_win"] = wins
    if profs:
        meta["mag_prof"] = profs
    print(gid, "detail: %d body features, windows %s" % (nb, {k: len(v) for k, v in wins.items()}))
    meta.update(eject_info(gid, g, meta))
    hgb = handguard_box(gid, g, meta)
    if hgb:
        meta["hg"] = hgb
    print(gid, "handguard", hgb)
    detailer.MAG_PROFILES.clear()
    cyberize(g, meta)
    nodes = []
    meta = dict(meta)
    muzzles = {}
    for key, val in g.items():
        if isinstance(val, tuple):
            mesh, mz = val
            nodes.append(dict(name=key, mesh=mesh)); muzzles[key.replace("barrel_", "")] = mz
            # default muzzle device on each barrel when no attachment
            dev = Mesh()
            md = g.get("muzzle_default")
            if md == "a2":
                a2_flash_hider(dev, mz)
            elif md == "ak":
                lathe([(mz - 0.085, 0.0115), (mz - 0.08, 0.0125), (mz - 0.006, 0.0125), (mz, 0.0105)], "steel", 20, 0, 0, dev)
                for sx in (-1, 1):
                    box(sx * 0.0125, 0.0, mz - 0.03, 0.002, 0.007, 0.012, "dark", 0.0, dev)
                box(0, 0.0125, mz - 0.06, 0.004, 0.002, 0.004, "dark", 0.0, dev)
            elif md == "brake":
                lathe([(mz - 0.075, 0.016), (mz, 0.016)], "steel", 20, 0, 0, dev)
                for sx in (-1, 1):
                    for k in range(3):
                        box(sx * 0.0162, 0.0, mz - 0.015 - k * 0.02, 0.002, 0.012, 0.010, "dark", 0.0, dev)
            elif md == "m82":
                box(0, 0, mz - 0.06, 0.06, 0.034, 0.12, "steel", 0.004, dev)
                for k in range(2):
                    for sx in (-1, 1):
                        box(sx * 0.0302, 0.0, mz - 0.03 - k * 0.06, 0.002, 0.024, 0.036, "dark", 0.0, dev)
            elif md == "lugs":
                lathe([(mz - 0.025, 0.0105), (mz, 0.0105)], "steel", 16, 0, 0, dev)
                for k in range(3):
                    a = math.pi / 2 + k * 2 * math.pi / 3
                    box(math.cos(a) * 0.012, math.sin(a) * 0.012, mz - 0.012, 0.004, 0.004, 0.02, "steel", 0.0005, dev)
            if dev.parts:
                nodes.append(dict(name="muzzledev_" + key.replace("barrel_", ""), mesh=dev))
        elif isinstance(val, Mesh) and not key.startswith("_"):
            nodes.append(dict(name=key, mesh=val))
    meta["muzzle_z"] = muzzles
    # LOD for bots: body + std barrel + std mag + std stock + irons, single material
    lod = Mesh()
    for key in ["body", "slide", "stock_std", "mag_std", "irons", "muzzledev_std"]:
        src = g.get(key) if key in g else next((n["mesh"] for n in nodes if n["name"] == key), None)
        if isinstance(src, Mesh): lod.extend(src)
    if "barrel_std" in g: lod.extend(g["barrel_std"][0])
    single = Mesh()
    for mat, chunks in lod.parts.items():
        for V, N, I in chunks: single.add("polymer", V, N, I)
    nodes.append(dict(name="lod", mesh=single))
    os.makedirs(out_dir, exist_ok=True)
    write_glb(os.path.join(out_dir, gid + ".glb"), nodes)
    if preview_dir:
        full = Mesh()
        for key in ["body", "slide", "stock_std", "mag_std", "irons", "muzzledev_std"]:
            src = next((n["mesh"] for n in nodes if n["name"] == key), None)
            if src: full.extend(src)
        if "barrel_std" in g: full.extend(g["barrel_std"][0])
        render(full, os.path.join(preview_dir, gid + "_side.png"), yaw=-90, pitch=4)
        render(full, os.path.join(preview_dir, gid + "_34.png"), yaw=-125, pitch=14)
        print(gid, "tris", full.tri_count())
    return meta


GUNS = {"m4": build_m4}
if __name__ == "__main__":
    import guns_more, guns_new
    GUNS.update(guns_more.MORE)
    GUNS.update(guns_new.NEW)

if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 and not sys.argv[1].startswith("--") else "models"
    prev = None
    only = None
    if "--preview" in sys.argv: prev = sys.argv[sys.argv.index("--preview") + 1]; os.makedirs(prev, exist_ok=True)
    if "--only" in sys.argv: only = sys.argv[sys.argv.index("--only") + 1].split(",")
    metas = {}
    for gid, fn in GUNS.items():
        if only and gid not in only: continue
        g, meta = fn()
        metas[gid] = finalize(gid, g, meta, os.path.join(out, "guns"), prev)
    import attachments, soldier
    atts, optics = attachments.build_all()
    up, legs, rhand = soldier.build()
    os.makedirs(os.path.join(out, "soldier"), exist_ok=True)
    write_glb(os.path.join(out, "soldier", "soldier.glb"), [dict(name="upper", mesh=up), dict(name="leg_l", mesh=legs["leg_l"]), dict(name="leg_r", mesh=legs["leg_r"])])
    os.makedirs(os.path.join(out, "attachments"), exist_ok=True)
    write_glb(os.path.join(out, "attachments", "attachments.glb"), [dict(name=k, mesh=v) for k, v in atts.items()])
    if not only:
        with open(os.path.join(out, "guns", "guns.json"), "w") as f: json.dump({"guns": metas, "optics": optics, "soldier_hand": list(rhand)}, f, indent=1)
    if prev:
        for k, v in atts.items():
            render(v, os.path.join(prev, "att_" + k + ".png"), W=600, H=400, yaw=-120, pitch=15)
        # kitted M4 check
        if "m4" in metas:
            import gunsmith as gs
            g, meta = build_m4()
            kit = Mesh()
            for key in ["body", "stock_std", "mag_ext"]: kit.extend(g[key])
            kit.extend(g["barrel_std"][0])
            T = lambda p: T_translate(*p)
            kit.extend(atts["holo"], T(meta["mount_optic"]))
            kit.extend(atts["suppressor"], T((0, 0, g["barrel_std"][1])))
            kit.extend(atts["vgrip"], T(meta["mount_under"]))
            kit.extend(atts["laser"], T(meta["mount_laser"]))
            render(kit, os.path.join(prev, "kit_m4_side.png"), yaw=-90, pitch=3)
            render(kit, os.path.join(prev, "kit_m4_34.png"), yaw=-128, pitch=14)
            k2 = Mesh()
            for key in ["body", "stock_heavy", "mag_drum"]: k2.extend(g[key])
            k2.extend(g["barrel_long"][0])
            k2.extend(atts["acog"], T(meta["mount_optic"])); k2.extend(atts["brake"], T((0, 0, g["barrel_long"][1])))
            k2.extend(atts["bipod"], T(meta["mount_under"]))
            render(k2, os.path.join(prev, "kit_m4b_34.png"), yaw=-128, pitch=14)
