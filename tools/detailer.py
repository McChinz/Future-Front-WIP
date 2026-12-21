"""Surface detail pass for gun bodies and magazines.

Magazines: side ribs, stamped reinforcement ribs on steel mags, base-plate grip lines and a column of round-count
windows (their centres go to guns.json so the game can show live rounds behind them).
Bodies: rivets on stamped receivers, cross pins, recessed panels and grip ridges on machined/polymer receivers,
QD sockets and vent slots - every feature is snapped onto the real surface with ray probes, so it fits any gun.
"""
import math
import numpy as np
from meshkit import Mesh, box, cyl_axis, extrude

MAG_PROFILES = {}        # id(mesh) -> list of profiles registered by curve_mag

STAMPED = {"ak74", "rpk", "svd", "mp5", "m249", "aa12", "m82"}
MACHINED = {"m4", "mcx", "scarh", "g36c", "ump45", "vector", "aug", "p90", "mp7", "m14", "l115", "spas12", "ksg", "m870"}
VENTED = {"g36c", "ump45", "mp5", "aug", "p90", "vector", "spas12", "m870", "ksg", "mp7", "aa12"}
PISTOLS = {"m1911", "glock18", "deagle", "usp", "python"}
# magazines that get a smoked see-through window (PMAG-style / AK-12 / G36 / AUG); everything else stays solid
WINDOW_MAGS = {"m4": ("mag_std", "mag_ext"), "mcx": ("mag_std", "mag_ext"), "g36c": ("mag_std",), "ak74": ("mag_std",),
               "scarh": ("mag_std",), "aug": ("mag_std",)}
ROUND_PITCH = 0.0062


def _window_strip(add, front, back, xs, side, y_top, y_bot):
    """One continuous smoked plastic window following the mag's curve, with a moulded frame round it.
    Returns the round slots behind it (left side): [x, y, z, tilt, half length]."""
    if y_top - y_bot < 0.02:
        return []
    ys = np.linspace(y_top, y_bot, 12)
    def edges(y, grow=0.0):
        zf, zb = _interp(front, y), _interp(back, y)
        d = zb - zf
        return zf + d * 0.1 - grow, zf + d * 0.9 + grow
    left = [(edges(y)[0], y) for y in ys]
    right = [(edges(y)[1], y) for y in ys]
    poly = left + right[::-1]
    x_out = xs + side * 0.0015
    x0, x1 = sorted((xs + side * 0.0005, x_out))
    extrude(poly, x0, x1, "smoke", 0.0003, 40, add)
    # frame: lips along both long edges and caps top and bottom
    for e in (0, 1):
        pts = [(edges(y, 0.0011)[e], y) for y in ys]
        inner = [(edges(y)[e], y) for y in ys]
        lip = pts + inner[::-1] if e == 0 else inner + pts[::-1]
        fx0, fx1 = sorted((xs - side * 0.0002, xs + side * 0.0019))
        extrude(lip, fx0, fx1, "polymer", 0.0003, 40, add)
    for y in (y_top, y_bot):
        a, b = edges(y, 0.0011)
        fx0, fx1 = sorted((xs - side * 0.0002, xs + side * 0.0019))
        extrude([(a, y - 0.0011), (b, y - 0.0011), (b, y + 0.0011), (a, y + 0.0011)], fx0, fx1, "polymer", 0.0003, 40, add)
    slots = []
    n = int((y_top - y_bot - 0.003) // ROUND_PITCH)
    for k in range(n):
        y = y_top - 0.003 - k * ROUND_PITCH
        a, b = edges(y)
        y2 = y - 0.004
        a2, b2 = edges(y2)
        tilt = math.atan2((a2 + b2) / 2 - (a + b) / 2, 0.004)       # rounds lie square to the curve
        # full-length cartridges: they run under the frame lips at both ends, so the whole round shows
        slots.append([round(float(xs + side * 0.00015), 5), round(float(y), 5), round(float((a + b) / 2 + (0.0008 if k % 2 else -0.0008)), 5),
                      round(float(tilt), 4), round(float((b - a) / 2 + 0.0007), 5)])
    return slots


def register_profile(mesh, front, back, xoff, width, mat):
    MAG_PROFILES.setdefault(id(mesh), []).append(dict(mesh=mesh, front=list(front), back=list(back), xoff=xoff, width=width, mat=mat))


def _interp(poly, y):
    """z of a (z, y) polyline (y descending) at height y."""
    ys = [p[1] for p in poly]
    if y >= ys[0]:
        return poly[0][0]
    for i in range(len(poly) - 1):
        y0, y1 = poly[i][1], poly[i + 1][1]
        if y0 >= y >= y1:
            t = (y0 - y) / max(y0 - y1, 1e-9)
            return poly[i][0] + (poly[i + 1][0] - poly[i][0]) * t
    return poly[-1][0]


# ------------------------------------------------------------------ magazines
def mag_detail(gid, g, seat):
    """seat = {"sx": width scale, "y_wb": mag well lip} from seat_mags (or None). Returns {mag_key: [window centres]}."""
    wins = {}
    profs_out = {}
    if gid in PISTOLS:
        return wins, profs_out
    sx = seat["sx"] if seat else 1.0
    y_wb = seat["y_wb"] if seat else None
    for key, m in list(g.items()):
        if not (key.startswith("mag_") and isinstance(m, Mesh)) or key == "mag_drum":
            continue
        profs = [p for p in MAG_PROFILES.get(id(m), []) if p["mesh"] is m]
        if not profs:
            continue
        add = Mesh()
        key_wins = []
        for pi, pr in enumerate(profs):
            front, back = pr["front"], pr["back"]
            hw = pr["width"] / 2 * sx
            xo = pr["xoff"] * (sx if abs(pr["xoff"]) < 1e-6 else 1.0)
            y_top = front[0][1]
            y_bot = front[-1][1]
            y_vis = min(y_top, y_wb) - 0.004 if y_wb is not None else y_top - 0.01
            vis_h = y_vis - (y_bot + 0.012)
            if vis_h < 0.02:
                continue
            steel = pr["mat"] == "steel"
            if pi == 0:
                profs_out[key] = [[round(float(y), 5), round(float(_interp(front, y)), 5), round(float(_interp(back, y)), 5), round(float(hw), 5)]
                                  for y in np.linspace(y_vis, y_bot + 0.004, 7)]
            for side in (-1, 1):
                xs = xo + side * (hw + 0.0003)
                if steel:
                    # stamped reinforcement ribs following the curve
                    for frac in (0.3, 0.72):
                        ys = np.linspace(y_vis, y_bot + 0.014, 7)
                        for a, b in zip(ys[:-1], ys[1:]):
                            za = _interp(front, a) + (_interp(back, a) - _interp(front, a)) * frac
                            zb = _interp(front, b) + (_interp(back, b) - _interp(front, b)) * frac
                            cyl_axis((xs, a, za), (xs, b, zb), 0.0011, "steel", 8, add)
                else:
                    windowed = key in WINDOW_MAGS.get(gid, ()) and pi == 0
                    # horizontal grip ribs on the front of the lower half (only below the window on windowed mags)
                    for k in range(5):
                        y = y_bot + 0.016 + k * 0.0058
                        if y > y_vis - 0.004 or (windowed and y > y_bot + 0.03):
                            break
                        zf, zb = _interp(front, y), _interp(back, y)
                        d = zb - zf
                        box(xs + side * 0.0002, y, zf + d * 0.32, 0.0012, 0.0026, d * 0.42, pr["mat"], 0.0003, add)
                    # see-through smoked window strip near the rear edge (only some mags have one)
                    if key in WINDOW_MAGS.get(gid, ()) and pi == 0:
                        slots = _window_strip(add, front, back, xs, side, y_vis - 0.004, y_bot + 0.036)
                        if side == -1:
                            key_wins.extend(slots)
            # base plate: grip lines across the front and back
            zf, zb = front[-1][0], back[-1][0]
            yb = y_bot - 0.001
            box(xo, yb - 0.0045, zf - 0.0052, pr["width"] * sx + 0.0036, 0.0011, 0.0011, "dark", 0.0, add)
            for k in range(3):
                box(xo, yb - 0.0067 + k * 0.0022, zb + 0.0052, pr["width"] * sx + 0.0036, 0.0009, 0.0009, "dark", 0.0, add)
        if add.parts:
            m.extend(add)
        if key_wins:
            # order: top window first; left side then right side alternate per level
            key_wins.sort(key=lambda w: -w[1])
            wins[key] = key_wins
    return wins, profs_out


# ------------------------------------------------------------------ bodies
def _tris(mesh):
    out = []
    for ch in mesh.parts.values():
        for V, _, I in ch:
            out.append(V[I])
    return np.concatenate(out) if out else np.zeros((0, 3, 3))


def _probe(Tri, ray_hits, y, z, side):
    h = ray_hits(Tri, np.array([side * 0.3, y, z]), np.array([-side, 0.0, 0.0]))
    if len(h) == 0:
        return None
    return side * (0.3 - h[0])


def _flat(Tri, ray_hits, y, z, side, d=0.003, tol=0.0008):
    x0 = _probe(Tri, ray_hits, y, z, side)
    if x0 is None:
        return None
    for dy, dz in ((d, 0), (-d, 0), (0, d), (0, -d)):
        x = _probe(Tri, ray_hits, y + dy, z + dz, side)
        if x is None or abs(x - x0) > tol:
            return None
    return x0


def _rivet(m, x, y, z, side, r=0.0029):
    cyl_axis((x - side * 0.0004, y, z), (x + side * 0.0009, y, z), r, "steel", 12, m)
    cyl_axis((x + side * 0.0009, y, z), (x + side * 0.0013, y, z), r * 0.62, "steel", 10, m)


def _pin(m, x, y, z, side, r=0.0026):
    cyl_axis((x - side * 0.0004, y, z), (x + side * 0.0010, y, z), r, "steel", 12, m)
    cyl_axis((x + side * 0.0010, y, z), (x + side * 0.00125, y, z), r * 0.38, "dark", 8, m)


def _recess(m, x, y, z, side, h, l):
    """A machined dip: dark floor with a raised lip all round."""
    box(x + side * 0.0002, y, z, 0.0005, h, l, "dark", 0.0, m)
    t = 0.0012
    box(x + side * 0.0005, y + h / 2 + t / 2, z, 0.0011, t, l + 2 * t, "finish", 0.0002, m)
    box(x + side * 0.0005, y - h / 2 - t / 2, z, 0.0011, t, l + 2 * t, "finish", 0.0002, m)
    box(x + side * 0.0005, y, z - l / 2 - t / 2, 0.0011, h, t, "finish", 0.0002, m)
    box(x + side * 0.0005, y, z + l / 2 + t / 2, 0.0011, h, t, "finish", 0.0002, m)


def body_detail(gid, g, meta, ray_hits):
    if "body" not in g:
        return 0
    body = g["body"]
    Tri = _tris(body)
    if len(Tri) == 0:
        return 0
    add = Mesh()
    n = 0
    gz = float(meta.get("grip", [0, -0.08, 0.05])[2])
    mag = g.get("mag_std")
    if mag is not None and mag.parts:
        MV = np.concatenate([V for ch in mag.parts.values() for V, _, _ in ch])
        y_top = MV[:, 1].max()
        top = MV[MV[:, 1] > y_top - 0.004]
        zf, zb = top[:, 2].min(), top[:, 2].max()
    else:
        y_top, zf, zb = -0.03, gz - 0.13, gz - 0.07
    pistol = gid in PISTOLS
    for side in (-1, 1):
        # cross pins above the trigger
        for dz in (0.072, 0.045):
            y, z = (y_top - 0.002) if not pistol else -0.02, gz - dz if not pistol else gz - dz * 0.6
            x = _flat(Tri, ray_hits, y, z, side)
            if x is not None:
                _pin(add, x, y, z, side); n += 1
        if pistol:
            continue
        if gid in STAMPED:
            # rivet row above the mag well and the trunnion rivets in front of it
            for k in range(3):
                y, z = y_top + 0.007, zf + (zb - zf) * (0.15 + 0.35 * k)
                x = _flat(Tri, ray_hits, y, z, side)
                if x is not None:
                    _rivet(add, x, y, z, side); n += 1
            for k in range(2):
                y, z = y_top + 0.006 + k * 0.009, zf - 0.016
                x = _flat(Tri, ray_hits, y, z, side)
                if x is not None:
                    _rivet(add, x, y, z, side, 0.0021); n += 1
            # stamped dimple (mag guide) above the well
            y, z = y_top + 0.016, (zf + zb) / 2
            x = _flat(Tri, ray_hits, y, z, side)
            if x is not None:
                box(x + side * 0.0002, y, z, 0.0005, 0.005, 0.016, "dark", 0.0, add)
                box(x + side * 0.0005, y + 0.0032, z, 0.0009, 0.0011, 0.018, "finish", 0.0002, add); n += 1
        elif gid in MACHINED:
            # machined dips: one on the lower above the mag well, one on the upper receiver
            placed = 0
            for dy in (0.009, 0.013, 0.018, 0.024, 0.031, 0.038, 0.046):
                y, z = y_top + dy, (zf + zb) / 2
                l = (zb - zf) * 0.8
                xs = [_flat(Tri, ray_hits, y, z + l * f, side, 0.0035, 0.0006) for f in (-0.45, 0.0, 0.45)]
                if all(v is not None for v in xs) and max(xs) - min(xs) < 0.0006:
                    _recess(add, xs[1], y, z, side, 0.0062, l); n += 1
                    placed += 1
                    if placed == 2:
                        break
            # grip ridges down the front of the mag well
            for k in range(5):
                y, z = y_top - 0.012 - k * 0.0062, zf + 0.0045
                x = _flat(Tri, ray_hits, y, z, side, 0.002)
                if x is not None:
                    box(x + side * 0.0004, y, z, 0.0009, 0.0024, 0.0065, "finish", 0.0003, add); n += 1
        # QD sling socket at the back of the receiver
        y, z = y_top + 0.004, gz + 0.012
        x = _flat(Tri, ray_hits, y, z, side)
        if x is not None:
            cyl_axis((x - side * 0.0004, y, z), (x + side * 0.0012, y, z), 0.0052, "steel", 14, add)
            cyl_axis((x + side * 0.0012, y, z), (x + side * 0.0014, y, z), 0.0028, "dark", 12, add); n += 1
        # vent slots along the fore-end
        if gid in VENTED:
            for k in range(6):
                y, z = -0.004, zf - 0.045 - k * 0.026
                x = _flat(Tri, ray_hits, y, z, side, 0.004)
                if x is not None and abs(x) > 0.013:
                    box(x + side * 0.0002, y, z, 0.0006, 0.0055, 0.016, "dark", 0.0, add); n += 1
    if add.parts:
        body.extend(add)
    return n
