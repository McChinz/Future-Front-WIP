"""Small hard-surface modelling kit: beveled extrusions, lathes, boxes, rails, GLB export and a preview renderer.
Coordinates match Godot: +X right, +Y up, -Z forward (muzzle). Units are metres."""
import json, struct, math
import numpy as np

# ------------------------------------------------------------------ materials
MATERIALS = {   # colours are sRGB (converted to linear on export)
    "finish":  dict(color=(0.16, 0.16, 0.17), metal=0.35, rough=0.5),   # receiver / handguard (recolourable)
    "steel":   dict(color=(0.17, 0.17, 0.18), metal=0.85, rough=0.38),  # barrels, bolts, pins
    "polymer": dict(color=(0.11, 0.11, 0.115), metal=0.0, rough=0.72),  # grips, stocks, mags
    "rubber":  dict(color=(0.07, 0.07, 0.07), metal=0.0, rough=0.95),
    "wood":    dict(color=(0.46, 0.26, 0.13), metal=0.0, rough=0.55),
    "plum":    dict(color=(0.36, 0.17, 0.13), metal=0.0, rough=0.6),    # AK-74 plum polymer
    "glass":   dict(color=(0.55, 0.72, 0.82), metal=0.6, rough=0.05, alpha=0.18),
    "lens":    dict(color=(0.12, 0.2, 0.28), metal=0.9, rough=0.05),
    "fiber":   dict(color=(0.5, 1.0, 0.5), metal=0.0, rough=0.4, emissive=(0.2, 0.8, 0.2)),
    "alu":     dict(color=(0.72, 0.73, 0.75), metal=0.9, rough=0.35),
    "dark":    dict(color=(0.04, 0.04, 0.045), metal=0.2, rough=0.8),  # slots / recesses
    "brass":   dict(color=(0.82, 0.66, 0.36), metal=1.0, rough=0.3),
    "emit":    dict(color=(1.0, 0.2, 0.15), metal=0.0, rough=0.5, emissive=(1.0, 0.1, 0.05)),
    "tan":     dict(color=(0.62, 0.53, 0.40), metal=0.0, rough=0.7),
    "neon":    dict(color=(0.3, 0.95, 1.0), metal=0.0, rough=0.4, emissive=(0.3, 0.95, 1.0)),
    "neon_red": dict(color=(1.0, 0.25, 0.2), metal=0.0, rough=0.4, emissive=(1.0, 0.25, 0.2)),
    "glow":    dict(color=(0.3, 0.8, 1.0), metal=0.0, rough=0.4, emissive=(0.3, 0.8, 1.0)),
}


class Mesh:
    """Geometry grouped by material: mat -> list of (V, N, I)."""
    def __init__(self):
        self.parts = {}

    def add(self, mat, V, N, I):
        V = np.asarray(V, np.float64); N = np.asarray(N, np.float64); I = np.asarray(I, np.int64).reshape(-1, 3)
        self.parts.setdefault(mat, []).append((V, N, I))
        return self

    def extend(self, other, T=None):
        for mat, chunks in other.parts.items():
            for V, N, I in chunks:
                if T is not None:
                    V, N = apply(T, V, N)
                self.parts.setdefault(mat, []).append((V, N, I))
        return self

    def transformed(self, T):
        m = Mesh(); m.extend(self, T); return m

    def compiled(self):
        out = {}
        for mat, chunks in self.parts.items():
            Vs, Ns, Is, off = [], [], [], 0
            for V, N, I in chunks:
                Vs.append(V); Ns.append(N); Is.append(I + off); off += len(V)
            out[mat] = (np.concatenate(Vs), np.concatenate(Ns), np.concatenate(Is))
        return out

    def tri_count(self):
        return sum(len(I) for ch in self.parts.values() for _, _, I in ch)

    def bounds(self):
        allv = np.concatenate([V for ch in self.parts.values() for V, _, _ in ch])
        return allv.min(0), allv.max(0)


# ------------------------------------------------------------------ transforms
def T_translate(x, y, z):
    T = np.eye(4); T[:3, 3] = (x, y, z); return T

def T_rot(axis, ang):
    c, s = math.cos(ang), math.sin(ang); T = np.eye(4)
    if axis == "x": T[1:3, 1:3] = [[c, -s], [s, c]]
    elif axis == "y": T[0, 0], T[0, 2], T[2, 0], T[2, 2] = c, s, -s, c
    else: T[0:2, 0:2] = [[c, -s], [s, c]]
    return T

def T_scale(sx, sy, sz):
    return np.diag([sx, sy, sz, 1.0])

def chain(*Ts):
    M = np.eye(4)
    for T in Ts: M = M @ T
    return M

def apply(T, V, N):
    V2 = V @ T[:3, :3].T + T[:3, 3]
    Ninv = np.linalg.inv(T[:3, :3]).T
    N2 = N @ Ninv.T
    N2 /= np.linalg.norm(N2, axis=1, keepdims=True) + 1e-12
    return V2, N2


def fix_winding(V, N, I):
    a, b, c = V[I[:, 0]], V[I[:, 1]], V[I[:, 2]]
    fn = np.cross(b - a, c - a)
    vn = N[I[:, 0]] + N[I[:, 1]] + N[I[:, 2]]
    flip = (fn * vn).sum(1) < 0
    I = I.copy(); I[flip] = I[flip][:, [0, 2, 1]]
    return I


# ------------------------------------------------------------------ 2D helpers
def poly_area(P):
    P = np.asarray(P); x, y = P[:, 0], P[:, 1]
    return 0.5 * np.sum(x * np.roll(y, -1) - np.roll(x, -1) * y)

def ensure_ccw(P):
    P = [tuple(p) for p in P]
    if poly_area(P) < 0: P = P[::-1]
    return P

def triangulate(P):
    """Ear clipping. P: CCW list of (u,v). Returns index triples."""
    n = len(P); idx = list(range(n)); tris = []
    pts = np.asarray(P)
    def is_convex(a, b, c):
        return (pts[b][0] - pts[a][0]) * (pts[c][1] - pts[a][1]) - (pts[b][1] - pts[a][1]) * (pts[c][0] - pts[a][0]) > 1e-12
    def inside(p, a, b, c):
        def s(p1, p2, p3): return (p1[0] - p3[0]) * (p2[1] - p3[1]) - (p2[0] - p3[0]) * (p1[1] - p3[1])
        d1, d2, d3 = s(p, a, b), s(p, b, c), s(p, c, a)
        return not ((d1 < 0 or d2 < 0 or d3 < 0) and (d1 > 0 or d2 > 0 or d3 > 0))
    guard = 0
    while len(idx) > 3 and guard < 10000:
        guard += 1; ear = False
        for k in range(len(idx)):
            a, b, c = idx[k - 1], idx[k], idx[(k + 1) % len(idx)]
            if not is_convex(a, b, c): continue
            if any(inside(pts[j], pts[a], pts[b], pts[c]) for j in idx if j not in (a, b, c)): continue
            tris.append((a, b, c)); idx.pop(k); ear = True; break
        if not ear:  # degenerate: fan the rest
            for k in range(1, len(idx) - 1): tris.append((idx[0], idx[k], idx[k + 1]))
            return tris
    if len(idx) == 3: tris.append(tuple(idx))
    return tris

def inset(P, d):
    P = np.asarray(P, float); n = len(P); out = []
    for i in range(n):
        p0, p1, p2 = P[i - 1], P[i], P[(i + 1) % n]
        e0 = p1 - p0; e1 = p2 - p1
        n0 = np.array([e0[1], -e0[0]]); n0 /= np.linalg.norm(n0) + 1e-12
        n1 = np.array([e1[1], -e1[0]]); n1 /= np.linalg.norm(n1) + 1e-12
        m = n0 + n1; ml = np.linalg.norm(m)
        if ml < 1e-6: m = n0; ml = 1
        m /= ml
        cosh = max(0.35, np.dot(m, n1))
        out.append(p1 - m * d / cosh)
    return out

def round_corners(P, r, segs=3):
    """Rounds every corner of polygon P by radius r (fillet approximation)."""
    P = np.asarray(P, float); n = len(P); out = []
    for i in range(n):
        p0, p1, p2 = P[i - 1], P[i], P[(i + 1) % n]
        a = p0 - p1; b = p2 - p1
        la, lb = np.linalg.norm(a), np.linalg.norm(b)
        if la < 1e-9 or lb < 1e-9: out.append(p1); continue
        rr = min(r, la * 0.45, lb * 0.45)
        s = p1 + a / la * rr; e = p1 + b / lb * rr
        for k in range(segs + 1):
            t = k / segs
            q = (1 - t) ** 2 * s + 2 * (1 - t) * t * p1 + t ** 2 * e
            out.append(q)
    return [tuple(p) for p in out]

def chamfer_rect(z0, y0, z1, y1, c):
    return [(z0 + c, y0), (z1 - c, y0), (z1, y0 + c), (z1, y1 - c), (z1 - c, y1), (z0 + c, y1), (z0, y1 - c), (z0, y0 + c)]


# ------------------------------------------------------------------ primitives
def extrude(P, x0, x1, mat="finish", bevel=0.0015, smooth_deg=28.0, mesh=None):
    """Extrude a 2D profile P [(z,y)...] between x0 and x1 with chamfered cap edges."""
    m = mesh or Mesh()
    P = ensure_ccw(P)
    n = len(P)
    b = min(bevel, abs(x1 - x0) * 0.3)
    Pi = ensure_ccw(inset(P, b)) if b > 0 else P
    if b > 0 and len(Pi) != n: Pi = P
    Pa = np.asarray(P); Pb = np.asarray(Pi)
    xa0, xa1 = x0 + b, x1 - b
    # wall normals per edge
    edges = np.roll(Pa, -1, 0) - Pa
    en = np.stack([edges[:, 1], -edges[:, 0]], 1)
    en /= np.linalg.norm(en, axis=1, keepdims=True) + 1e-12
    cos_thr = math.cos(math.radians(smooth_deg))
    V, N, I = [], [], []
    for i in range(n):
        j = (i + 1) % n
        nprev, ncur, nnext = en[i - 1], en[i], en[j]
        ni = ncur if np.dot(nprev, ncur) < cos_thr else (nprev + ncur) / np.linalg.norm(nprev + ncur)
        nj = ncur if np.dot(ncur, nnext) < cos_thr else (ncur + nnext) / np.linalg.norm(ncur + nnext)
        pi, pj = Pa[i], Pa[j]
        base = len(V)
        for (x, p, nn) in [(xa0, pi, ni), (xa1, pi, ni), (xa1, pj, nj), (xa0, pj, nj)]:
            V.append((x, p[1], p[0])); N.append((0, nn[1], nn[0]))
        I += [(base, base + 1, base + 2), (base, base + 2, base + 3)]
        if b > 0:
            qi, qj = Pb[i], Pb[j]
            for xs, xo, sgn in [(xa1, x1, 1), (xa0, x0, -1)]:
                base = len(V)
                ch_n = np.array([sgn * 0.7071, ncur[1] * 0.7071, ncur[0] * 0.7071])
                for (x, p) in [(xs, pi), (xo, qi), (xo, qj), (xs, pj)]:
                    V.append((x, p[1], p[0])); N.append(tuple(ch_n))
                I += [(base, base + 1, base + 2), (base, base + 2, base + 3)]
    tris = triangulate([tuple(p) for p in Pb])
    for x, sgn in [(x1, 1), (x0, -1)]:
        base = len(V)
        for p in Pb:
            V.append((x, p[1], p[0])); N.append((sgn, 0, 0))
        I += [(base + a, base + bb, base + c) for a, bb, c in tris]
    V = np.array(V); N = np.array(N); I = np.array(I)
    m.add(mat, V, N, fix_winding(V, N, I))
    return m

def box(cx, cy, cz, sx, sy, sz, mat="finish", bevel=0.0012, mesh=None):
    c = min(bevel, sy * 0.3, sz * 0.3)
    P = chamfer_rect(cz - sz / 2, cy - sy / 2, cz + sz / 2, cy + sy / 2, c) if c > 0 else \
        [(cz - sz / 2, cy - sy / 2), (cz + sz / 2, cy - sy / 2), (cz + sz / 2, cy + sy / 2), (cz - sz / 2, cy + sy / 2)]
    return extrude(P, cx - sx / 2, cx + sx / 2, mat, bevel, smooth_deg=10, mesh=mesh)

def lathe(profile, mat="steel", segs=24, cx=0.0, cy=0.0, mesh=None, smooth=True, caps=True):
    """Revolve [(z, r), ...] (ordered along z) around an axis parallel to Z through (cx, cy)."""
    m = mesh or Mesh()
    prof = np.asarray(profile, float)
    k = len(prof)
    ang = np.linspace(0, 2 * math.pi, segs, endpoint=False)
    ca, sa = np.cos(ang), np.sin(ang)
    V, N, I = [], [], []
    for i in range(k - 1):
        (z0, r0), (z1, r1) = prof[i], prof[i + 1]
        dz, dr = z1 - z0, r1 - r0
        L = math.hypot(dz, dr) or 1.0
        # outward normal of the profile segment in (z, r): (-dr, dz) rotated -> radial = dz, axial = -dr
        nr, nz = abs(dz) / L, -dr / L * (1 if dz >= 0 else -1)
        base = len(V)
        for s in range(segs):
            for (z, r) in [(z0, r0), (z1, r1)]:
                V.append((cx + r * ca[s], cy + r * sa[s], z)); N.append((nr * ca[s], nr * sa[s], nz))
        for s in range(segs):
            a = base + 2 * s; b2 = base + 2 * ((s + 1) % segs)
            I += [(a, a + 1, b2 + 1), (a, b2 + 1, b2)]
    if caps:
        for (z, r), sgn in [(prof[0], -1 if prof[-1][0] > prof[0][0] else 1), (prof[-1], 1 if prof[-1][0] > prof[0][0] else -1)]:
            if r <= 1e-6: continue
            base = len(V); V.append((cx, cy, z)); N.append((0, 0, sgn))
            for s in range(segs):
                V.append((cx + r * ca[s], cy + r * sa[s], z)); N.append((0, 0, sgn))
            for s in range(segs):
                I.append((base, base + 1 + s, base + 1 + (s + 1) % segs))
    V = np.array(V); N = np.array(N); I = np.array(I)
    m.add(mat, V, N, fix_winding(V, N, I))
    return m

def cyl(cx, cy, z0, z1, r, mat="steel", segs=20, bevel=0.0008, mesh=None):
    if z0 > z1: z0, z1 = z1, z0
    b = min(bevel, r * 0.3, (z1 - z0) * 0.3)
    prof = [(z0, r - b), (z0 + b, r), (z1 - b, r), (z1, r - b)] if b > 0 else [(z0, r), (z1, r)]
    return lathe(prof, mat, segs, cx, cy, mesh)

def cyl_axis(p0, p1, r, mat="steel", segs=14, mesh=None):
    """Cylinder between two arbitrary points."""
    p0 = np.asarray(p0, float); p1 = np.asarray(p1, float)
    d = p1 - p0; L = np.linalg.norm(d)
    tmp = cyl(0, 0, 0, L, r, mat, segs, bevel=0)
    z = d / L
    up = np.array([0, 1, 0]) if abs(z[1]) < 0.9 else np.array([1, 0, 0])
    x = np.cross(up, z); x /= np.linalg.norm(x); y = np.cross(z, x)
    T = np.eye(4); T[:3, 0], T[:3, 1], T[:3, 2], T[:3, 3] = x, y, z, p0
    out = mesh or Mesh(); out.extend(tmp, T); return out

def picatinny(z_front, z_back, y_base, x=0.0, mat="finish", mesh=None, side=None):
    """MIL-STD-1913 rail along -Z from z_back to z_front, sitting on y_base (top). side rotates it: 'left','right','bottom'."""
    m = Mesh()
    L = z_back - z_front
    zc = (z_front + z_back) / 2
    box(0, 0.0028, zc, 0.0156, 0.0056, L, mat, 0.0006, m)              # spine
    box(0, 0.0066, zc, 0.0212, 0.0034, L, mat, 0.0009, m)              # dovetail top
    nt = int(L / 0.01)
    start = zc - (nt - 1) * 0.005
    for i in range(nt):
        z = start + i * 0.01
        box(0, 0.0096, z, 0.0212, 0.0028, 0.0052, mat, 0.0007, m)       # teeth
    T = T_translate(x, y_base, 0)
    if side == "left": T = chain(T_translate(x, y_base, 0), T_rot("z", math.pi / 2))
    elif side == "right": T = chain(T_translate(x, y_base, 0), T_rot("z", -math.pi / 2))
    elif side == "bottom": T = chain(T_translate(x, y_base, 0), T_rot("z", math.pi))
    out = mesh or Mesh(); out.extend(m, T); return out

def mlok_slots(z0, z1, y, x_side, n, mat="dark", mesh=None, w=0.007, h=0.032):
    """Row of M-LOK slots on a side face (x_side = face x, sign gives side)."""
    m = mesh or Mesh()
    span = z1 - z0; step = span / n
    for i in range(n):
        z = z0 + step * (i + 0.5)
        P = round_corners(chamfer_rect(z - h / 2, y - w / 2, z + h / 2, y + w / 2, 0.0), 0.0032, 3)
        sgn = 1 if x_side > 0 else -1
        extrude(P, x_side - 0.0006 * sgn if sgn > 0 else x_side - 0.0004, x_side + 0.0004 if sgn > 0 else x_side + 0.0006, mat, 0.0, mesh=m)
    return m

def knurl_ring(z, r, mat="steel", n=18, mesh=None):
    m = mesh or Mesh()
    for i in range(n):
        a = 2 * math.pi * i / n
        box(math.cos(a) * r, math.sin(a) * r, z, 0.002, 0.002, 0.006, mat, 0.0, m)
    return m


# ------------------------------------------------------------------ GLB export
def write_glb(path, nodes, materials_used=None):
    """nodes: list of dicts {name, mesh (Mesh or None), translation (x,y,z)}"""
    mats = sorted({mat for n in nodes if n.get("mesh") for mat in n["mesh"].parts})
    mat_index = {m: i for i, m in enumerate(mats)}
    gl_mats = []
    for mname in mats:
        d = MATERIALS.get(mname, MATERIALS["finish"])
        lin = [float(c) ** 2.2 for c in d["color"]]
        g = {"name": mname, "pbrMetallicRoughness": {"baseColorFactor": lin + [1.0],
             "metallicFactor": d["metal"], "roughnessFactor": d["rough"]}}
        if "emissive" in d: g["emissiveFactor"] = list(d["emissive"])
        if "alpha" in d:
            g["pbrMetallicRoughness"]["baseColorFactor"][3] = d["alpha"]; g["alphaMode"] = "BLEND"; g["doubleSided"] = True
        gl_mats.append(g)
    bin_parts = []; offset = 0
    buffer_views = []; accessors = []; meshes = []; gl_nodes = []
    def push(arr, target):
        nonlocal offset
        data = arr.tobytes(); pad = (4 - len(data) % 4) % 4
        bin_parts.append(data + b"\0" * pad)
        buffer_views.append({"buffer": 0, "byteOffset": offset, "byteLength": len(data), "target": target})
        offset += len(data) + pad
        return len(buffer_views) - 1
    for nd in nodes:
        node = {"name": nd["name"]}
        if nd.get("translation") is not None: node["translation"] = [float(v) for v in nd["translation"]]
        mesh = nd.get("mesh")
        if mesh is not None and mesh.parts:
            prims = []
            for mat, (V, N, I) in mesh.compiled().items():
                V32 = V.astype(np.float32); N32 = N.astype(np.float32); I32 = I.astype(np.uint32).reshape(-1)
                bv = push(V32, 34962)
                accessors.append({"bufferView": bv, "componentType": 5126, "count": len(V32), "type": "VEC3",
                                  "min": V32.min(0).tolist(), "max": V32.max(0).tolist()})
                pa = len(accessors) - 1
                bv = push(N32, 34962)
                accessors.append({"bufferView": bv, "componentType": 5126, "count": len(N32), "type": "VEC3"}); na = len(accessors) - 1
                bv = push(I32, 34963)
                accessors.append({"bufferView": bv, "componentType": 5125, "count": len(I32), "type": "SCALAR"}); ia = len(accessors) - 1
                prims.append({"attributes": {"POSITION": pa, "NORMAL": na}, "indices": ia, "material": mat_index[mat]})
            meshes.append({"name": nd["name"], "primitives": prims})
            node["mesh"] = len(meshes) - 1
        gl_nodes.append(node)
    gltf = {"asset": {"version": "2.0", "generator": "future-front gunsmith"}, "scene": 0,
            "scenes": [{"nodes": list(range(len(gl_nodes)))}], "nodes": gl_nodes, "meshes": meshes,
            "materials": gl_mats, "accessors": accessors, "bufferViews": buffer_views,
            "buffers": [{"byteLength": offset}]}
    js = json.dumps(gltf, separators=(",", ":")).encode()
    js += b" " * ((4 - len(js) % 4) % 4)
    binb = b"".join(bin_parts)
    total = 12 + 8 + len(js) + 8 + len(binb)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, total))
        f.write(struct.pack("<II", len(js), 0x4E4F534A)); f.write(js)
        f.write(struct.pack("<II", len(binb), 0x004E4942)); f.write(binb)


# ------------------------------------------------------------------ preview renderer
def render(mesh, path, W=1400, H=700, yaw=-90.0, pitch=8.0, dist=None, fov=24.0, bg=(0.82, 0.83, 0.85),
           target=None, finish=None):
    import cv2
    lo, hi = mesh.bounds()
    ctr = (lo + hi) / 2 if target is None else np.asarray(target)
    rad = np.linalg.norm(hi - lo) / 2
    f0 = (H / 2) / math.tan(math.radians(fov / 2))
    if dist is None: dist = (np.max(hi - lo) * 0.56) / ((W / 2) / f0) + rad * 0.3
    ya, pa = math.radians(yaw), math.radians(pitch)
    fwd = np.array([math.cos(pa) * math.sin(ya), -math.sin(pa), -math.cos(pa) * math.cos(ya)])
    eye = ctr - fwd * dist
    up = np.array([0, 1, 0.0]); right = np.cross(fwd, up); right /= np.linalg.norm(right); up2 = np.cross(right, fwd)
    f = (H / 2) / math.tan(math.radians(fov / 2))
    zbuf = np.full((H, W), np.inf); img = np.zeros((H, W, 3)); img[:] = bg
    L1 = np.array([-0.4, 0.8, 0.5]); L1 /= np.linalg.norm(L1)
    L2 = np.array([0.6, 0.2, -0.5]); L2 /= np.linalg.norm(L2)
    for mat, (V, N, I) in mesh.compiled().items():
        d = dict(MATERIALS.get(mat, MATERIALS["finish"]))
        if mat == "finish" and finish is not None: d["color"] = finish
        col = np.array(d["color"]); metal = d["metal"]; rough = d["rough"]
        rel = V - eye
        cx = rel @ right; cy = rel @ up2; cz = rel @ fwd
        sx = W / 2 + cx / cz * f; sy = H / 2 - cy / cz * f
        # shading per vertex
        view = -rel / np.linalg.norm(rel, axis=1, keepdims=True)
        diff = 0.9 + 2.6 * np.clip(N @ L1, 0, 1) + 1.0 * np.clip(N @ L2, 0, 1) + 0.5 * np.clip(N[:, 1], 0, 1)
        h1 = L1 + view; h1 /= np.linalg.norm(h1, axis=1, keepdims=True)
        shin = 8 + (1 - rough) * 90
        spec = np.clip((N * h1).sum(1), 0, 1) ** shin * (0.25 + 0.9 * (1 - rough)) * (0.5 + metal)
        rim = np.clip(1 - (N * view).sum(1), 0, 1) ** 3 * 0.22
        base = col * (1 - metal * 0.5)
        shade = base[None, :] * diff[:, None] + (spec + rim)[:, None] * (0.6 + 0.4 * col)[None, :]
        if "emissive" in d: shade = np.tile(np.array(d["emissive"]), (len(V), 1))
        for tri in I:
            xs, ys, zs = sx[tri], sy[tri], cz[tri]
            if (zs <= 0.01).any(): continue
            x0, x1 = int(max(0, math.floor(xs.min()))), int(min(W - 1, math.ceil(xs.max())))
            y0, y1 = int(max(0, math.floor(ys.min()))), int(min(H - 1, math.ceil(ys.max())))
            if x0 > x1 or y0 > y1: continue
            gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
            (ax, ay), (bx, by), (cx2, cy2) = (xs[0], ys[0]), (xs[1], ys[1]), (xs[2], ys[2])
            den = (by - cy2) * (ax - cx2) + (cx2 - bx) * (ay - cy2)
            if abs(den) < 1e-9: continue
            w0 = ((by - cy2) * (gx - cx2) + (cx2 - bx) * (gy - cy2)) / den
            w1 = ((cy2 - ay) * (gx - cx2) + (ax - cx2) * (gy - cy2)) / den
            w2 = 1 - w0 - w1
            msk = (w0 >= -1e-4) & (w1 >= -1e-4) & (w2 >= -1e-4)
            if not msk.any(): continue
            z = w0 * zs[0] + w1 * zs[1] + w2 * zs[2]
            sub = zbuf[y0:y1 + 1, x0:x1 + 1]
            msk &= z < sub
            if not msk.any(): continue
            sub[msk] = z[msk]
            c = (w0[..., None] * shade[tri[0]] + w1[..., None] * shade[tri[1]] + w2[..., None] * shade[tri[2]])
            img[y0:y1 + 1, x0:x1 + 1][msk] = c[msk]
    out = np.clip(img ** (1 / 1.15), 0, 1)
    out = (out * 255).astype(np.uint8)
    out = cv2.resize(out, (W // 2, H // 2), interpolation=cv2.INTER_AREA) if W >= 1200 else out
    cv2.imwrite(path, cv2.cvtColor(out, cv2.COLOR_RGB2BGR))


def tube(zf, zb, rin, rout, cx=0.0, cy=0.0, mat="finish", segs=28, mesh=None):
    """Open tube (visible inside and out) from zf (front, more negative) to zb."""
    m = mesh or Mesh()
    lathe([(zf, rin), (zf, rout), (zb, rout), (zb, rin)], mat, segs, cx, cy, m, caps=False)
    inner = lathe([(zf, rin), (zb, rin)], mat, segs, cx, cy, None, caps=False)
    for mm, chunks in inner.parts.items():
        for V, N, I in chunks:
            m.add(mm, V, -N, fix_winding(V, -N, I))
    return m

def disc(z, r, cx, cy, mat, segs=24, mesh=None, normal=1):
    m = mesh or Mesh()
    ang = np.linspace(0, 2 * math.pi, segs, endpoint=False)
    V = [(cx, cy, z)] + [(cx + r * math.cos(a), cy + r * math.sin(a), z) for a in ang]
    N = [(0, 0, normal)] * len(V)
    I = [(0, 1 + i, 1 + (i + 1) % segs) for i in range(segs)]
    V = np.array(V); N = np.array(N, float); I = np.array(I)
    m.add(mat, V, N, fix_winding(V, N, I))
    return m
