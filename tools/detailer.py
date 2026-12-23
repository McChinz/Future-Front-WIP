"""Surface detail pass for gun bodies and magazines.

Magazines: side ribs, stamped reinforcement ribs on steel mags, base-plate grip lines and a column of round-count
windows (their centres go to guns.json so the game can show live rounds behind them).
Bodies: rivets on stamped receivers, cross pins, recessed panels and grip ridges on machined/polymer receivers,
QD sockets and vent slots - every feature is snapped onto the real surface with ray probes, so it fits any gun.
"""
import math
import numpy as np
from meshkit import Mesh, box, cyl_axis, extrude, ensure_ccw, inset

MAG_PROFILES = {}        # id(mesh) -> list of profiles registered by curve_mag

STAMPED = {"ak74", "rpk", "svd", "mp5", "m249", "aa12", "m82", "an94", "bizon", "mac10", "pkm", "mg3", "vss", "asval"}
MACHINED = {"ultimax", "fal", "mk12", "intervention", "wa2000", "m4", "mcx", "scarh", "g36c", "ump45", "vector", "aug", "p90", "mp7", "m14", "l115", "spas12", "ksg", "m870"}
VENTED = {"g36c", "ump45", "mp5", "aug", "p90", "vector", "spas12", "m870", "ksg", "mp7", "aa12"}
PISTOLS = {"m1911", "glock18", "deagle", "usp", "python"}
# magazines that get a smoked see-through window (PMAG-style / AK-12 / G36 / AUG); everything else stays solid
WINDOW_MAGS = {"m4": ("mag_std", "mag_ext"), "mcx": ("mag_std", "mag_ext"), "g36c": ("mag_std",), "ak74": ("mag_std",),
               "scarh": ("mag_std",), "aug": ("mag_std",), "an94": ("mag_std", "mag_ext"),
               "mk12": ("mag_std", "mag_ext"), "asval": ("mag_std",)}
ROUND_PITCH = 0.0062


WIN_FRAC = (0.62, 0.8)      # narrow window near the rear of the mag (fraction of the mag depth)


def _win_edges(front, back, y, grow=0.0):
    zf, zb = _interp(front, y), _interp(back, y)
    d = zb - zf
    return zf + d * WIN_FRAC[0] - grow, zf + d * WIN_FRAC[1] + grow


def _quad(m, mat, pts, n):
    V = np.array(pts, float)
    N = np.array([n] * 4, float)
    I = np.array([(0, 1, 2), (0, 2, 3)])
    from meshkit import fix_winding
    m.add(mat, V, N, fix_winding(V, N, I))


def cut_window(m, pr, hw, xo, seat, y_top_w, y_bot_w):
    """Open a real slot through both side walls of the magazine: the flat side caps are removed and rebuilt as
    bands that skip the window, so the rounds modelled inside show through it. A dark liner on the centre plane
    stops you seeing straight through the mag."""
    front, back = pr["front"], pr["back"]
    mat = pr["mat"]
    chunks = m.parts.get(mat, [])
    for k, (V, N, I) in enumerate(chunks):
        T = V[I]                                  # [n,3,3]
        TN = N[I]
        dx = np.abs(T[:, :, 0] - xo)
        on_cap = (np.abs(dx - hw) < 4e-5).all(1) & (np.abs(TN[:, :, 0]) > 0.9).all(1)
        if on_cap.any():
            chunks[k] = (V, N, I[~on_cap])
    # exact inset outline the extrude used for its caps
    b = min(0.0018, pr["width"] * 0.3)
    P = list(front) + list(back)[::-1]
    Pc = ensure_ccw(P)
    rev = tuple(Pc[0]) != tuple(P[0])
    Pb = inset(Pc, b)
    if len(Pb) != len(P):
        Pb = Pc
    Pb = list(Pb)[::-1] if rev else list(Pb)
    nf = len(front)
    fb = [tuple(p) for p in Pb[:nf]]
    bb = [tuple(p) for p in Pb[nf:]][::-1]
    y_hi = min(fb[0][1], bb[0][1]); y_lo = max(fb[-1][1], bb[-1][1])
    ys = set(np.linspace(y_hi, y_lo, 48).tolist())
    ys |= {p[1] for p in fb + bb if y_lo <= p[1] <= y_hi}
    ys |= {y_top_w, y_bot_w}
    if seat and seat.get("y_wb") is not None:
        ys.add(seat["y_wb"] - 0.001)
    ys = sorted((y for y in ys if y_lo <= y <= y_hi), reverse=True)

    def zr(y):
        a, c = _interp(fb, y), _interp(bb, y)
        if seat and "zf" in seat and y > seat["y_wb"] - 0.001:
            a, c = np.clip(a, seat["zf"], seat["zb"]), np.clip(c, seat["zf"], seat["zb"])
        return a, c
    for side in (-1, 1):
        x = xo + side * hw
        for y0, y1 in zip(ys[:-1], ys[1:]):
            f0, k0 = zr(y0); f1, k1 = zr(y1)
            ym = (y0 + y1) / 2
            if y_bot_w <= ym <= y_top_w:
                a0, c0 = _win_edges(front, back, y0); a1, c1 = _win_edges(front, back, y1)
                spans = [((f0, a0), (f1, a1)), ((c0, k0), (c1, k1))]
            else:
                spans = [((f0, k0), (f1, k1))]
            for (za0, zb0), (za1, zb1) in spans:
                _quad(m, mat, [(x, y0, za0), (x, y0, zb0), (x, y1, zb1), (x, y1, za1)], (side, 0, 0))
    # liner on the centre plane behind the window (both faces)
    for side in (-1, 1):
        for y0, y1 in zip(ys[:-1], ys[1:]):
            ym = (y0 + y1) / 2
            if not (y_bot_w <= ym <= y_top_w):
                continue
            a0, c0 = _win_edges(front, back, y0, 0.002); a1, c1 = _win_edges(front, back, y1, 0.002)
            _quad(m, "dark", [(xo + side * 1e-4, y0, a0), (xo + side * 1e-4, y0, c0), (xo + side * 1e-4, y1, c1), (xo + side * 1e-4, y1, a1)], (side, 0, 0))


def _window_strip(add, front, back, xs, side, y_top, y_bot, hw_wall):
    """Narrow, mostly opaque smoked pane set into the slot cut by cut_window, with a moulded frame round it."""
    if y_top - y_bot < 0.02:
        return
    ys = np.linspace(y_top, y_bot, 14)
    left = [(_win_edges(front, back, y)[0], y) for y in ys]
    right = [(_win_edges(front, back, y)[1], y) for y in ys]
    poly = left + right[::-1]
    xw = xs - side * 0.0003                     # the wall surface
    x0, x1 = sorted((xw - side * 0.0011, xw - side * 0.0003))    # pane recessed into the wall
    extrude(poly, x0, x1, "smoke_mag", 0.0002, 40, add)
    fx0, fx1 = sorted((xw - side * 0.0011, xw + side * 0.0013))
    for e in (0, 1):
        pts = [(_win_edges(front, back, y, 0.001)[e], y) for y in ys]
        inner = [(_win_edges(front, back, y)[e], y) for y in ys]
        lip = pts + inner[::-1] if e == 0 else inner + pts[::-1]
        extrude(lip, fx0, fx1, "polymer", 0.0003, 40, add)
    for y, sg in ((y_top, 1), (y_bot, -1)):
        a, c = _win_edges(front, back, y, 0.001)
        extrude([(a, y), (c, y), (c, y + sg * 0.001), (a, y + sg * 0.001)], fx0, fx1, "polymer", 0.0003, 40, add)


def mag_column(front, back, seat, hw):
    """Centre line of the round stack, top (feed lips) to bottom: [[y, z centre, tilt]...], plus the cartridge
    length and the inner half width - the game lays the real round count along it."""
    y_top = front[0][1] - 0.004
    y_bot = front[-1][1] + 0.01
    pts = []
    for y in np.linspace(y_top, y_bot, 24):
        zf, zb = _interp(front, y), _interp(back, y)
        zf2, zb2 = _interp(front, y - 0.004), _interp(back, y - 0.004)
        tilt = math.atan2((zf2 + zb2) / 2 - (zf + zb) / 2, 0.004)
        pts.append([round(float(y), 5), round(float((zf + zb) / 2 + (zb - zf) * 0.02), 5), round(float(tilt), 4)])
    depth = _interp(back, (y_top + y_bot) / 2) - _interp(front, (y_top + y_bot) / 2)
    return {"pts": pts, "len": round(float(depth - 0.0045), 5), "hw": round(float(hw - 0.0013), 5)}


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
            if pi == 0 and key in WINDOW_MAGS.get(gid, ()) and not steel:
                cut_window(m, pr, hw, xo, seat, y_vis - 0.004, y_bot + 0.036)
                key_wins.append(mag_column(front, back, seat, hw))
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
                    # narrow smoked window near the rear edge (only some mags have one)
                    if windowed:
                        _window_strip(add, front, back, xs, side, y_vis - 0.004, y_bot + 0.036, hw)
            # base plate: grip lines across the front and back
            zf, zb = front[-1][0], back[-1][0]
            yb = y_bot - 0.001
            box(xo, yb - 0.0045, zf - 0.0052, pr["width"] * sx + 0.0036, 0.0011, 0.0011, "dark", 0.0, add)
            for k in range(3):
                box(xo, yb - 0.0067 + k * 0.0022, zb + 0.0052, pr["width"] * sx + 0.0036, 0.0009, 0.0009, "dark", 0.0, add)
        if add.parts:
            m.extend(add)
        if key_wins:
            wins[key] = key_wins[0]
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
