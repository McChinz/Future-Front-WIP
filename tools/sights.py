"""Iron sights modelled after the real sight pictures.

Every builder takes the sight-line height `ly` (the height the eye looks along) and places
the aiming reference exactly on it:
  * aperture rears: the aperture centre sits on ly
  * notch rears:    the top of the blade (notch shoulders) sits on ly
  * front posts:    the tip of the post sits on ly
Hoods / rings around front posts are centred on ly, like the real thing, so a correctly
aligned sight picture shows concentric circles with the post tip in the middle.
"""
import math
from meshkit import Mesh, box, tube, cyl_axis, extrude
from gunsmith import extrude_z, rounded

DARK = "polymer"      # sight bodies (matte black)
STEEL = "steel"


# ------------------------------------------------------------------ helpers
def arc(m, cx, cy, z0, z1, rin, rout, a0, a1, mat=STEEL, segs=18):
    """Annular arc band (convex pieces) in the X-Y plane between angles a0..a1 (radians)."""
    for i in range(segs):
        t0 = a0 + (a1 - a0) * i / segs
        t1 = a0 + (a1 - a0) * (i + 1) / segs
        P = [(cx + rin * math.cos(t0), cy + rin * math.sin(t0)), (cx + rout * math.cos(t0), cy + rout * math.sin(t0)),
             (cx + rout * math.cos(t1), cy + rout * math.sin(t1)), (cx + rin * math.cos(t1), cy + rin * math.sin(t1))]
        extrude_z(P, z0, z1, mat, 0.0, 10, m)


def post(m, z, y_bottom, ly, w=0.0018, d=0.0020, mat=STEEL, tip=None):
    """Square-top front post from y_bottom up to the sight line."""
    box(0, (y_bottom + ly) / 2, z, w, ly - y_bottom, d, mat, 0.0002, m)
    if tip:   # glowing tip insert (night sight)
        box(0, ly - 0.0008, z + d * 0.5 + 0.0002, w * 0.8, 0.0012, 0.0004, tip, 0.0, m)


def rail_clamp(m, z, y_rail, length=0.024, width=0.021):
    box(0, y_rail + 0.0035, z, width, 0.007, length, DARK, 0.0012, m)
    box(0.0115, y_rail + 0.002, z, 0.003, 0.006, length * 0.7, DARK, 0.0006, m)
    cyl_axis((0.012, y_rail + 0.003, z), (0.016, y_rail + 0.003, z), 0.0028, STEEL, 12, m)   # clamp knob


# ------------------------------------------------------------------ AR family (M4, MCX)
def ar_rear(m, z, y_rail, ly):
    """Flip-up rear: round dual-aperture disc between two protective wings (Troy/MBUS style)."""
    rail_clamp(m, z, y_rail, 0.026)
    yb = y_rail + 0.007
    # wings: tall, slightly tapered, standing either side of the aperture
    for sx in (-1, 1):
        P = [(sx * 0.0068, yb), (sx * 0.0094, yb), (sx * 0.0092, ly + 0.0016), (sx * 0.0072, ly + 0.0026)]
        extrude_z(rounded(P, 0.0006, 2), z - 0.0055, z + 0.0055, DARK, 0.0007, 30, m)
    # aperture disc: 5.8 mm large aperture in a slim ring (blurs into a "ghost ring" up close)
    tube(z - 0.0016, z + 0.0016, 0.0029, 0.0047, 0, ly, DARK, 32, m)
    box(0, (yb + ly - 0.0044) / 2, z, 0.0050, ly - 0.0044 - yb, 0.0028, DARK, 0.0005, m)   # stem
    box(0, yb + 0.0015, z, 0.019, 0.003, 0.010, DARK, 0.0006, m)                         # web between wings
    cyl_axis((0.0094, ly - 0.012, z), (0.0130, ly - 0.012, z), 0.0030, STEEL, 16, m)     # windage drum


def ring_front(m, z, y_base, ly, rin=0.0096, rout=0.0122, depth=0.0055, post_w=0.0018):
    """Hooded front: full circular hood centred on the sight line with the post tip at its centre."""
    tube(z - depth / 2, z + depth / 2, rin, rout, 0, ly, DARK, 36, m)
    box(0, (y_base + ly - rout) / 2 + 0.0005, z, 0.0065, ly - rout - y_base + 0.002, depth, DARK, 0.0006, m)
    post(m, z, ly - rin - 0.0005, ly, post_w)


def ar_front(m, z, y_rail, ly):
    rail_clamp(m, z, y_rail, 0.024)
    ring_front(m, z, y_rail + 0.007, ly)
    cyl_axis((-0.004, ly - 0.0125, z), (0.004, ly - 0.0125, z), 0.0030, STEEL, 14, m)   # elevation wheel


# ------------------------------------------------------------------ "Y ear" front posts (SCAR, MP7, Vector, AA-12, KSG, M14)
def ear_front(m, z, y_base, ly, spread=0.0060, flare=0.0034, w=0.0030, depth=0.0045, tall=0.0040):
    """Post standing between two protective ears that flare outward (A2 / M14 style)."""
    x_in, x_out = spread, spread + w
    ym = ly - 0.0045
    lower = [(x_in, y_base), (x_out, y_base), (x_out, ym), (x_in, ym + 0.0012)]
    upper = [(x_in, ym + 0.0012), (x_out, ym), (x_out + flare, ly + tall), (x_in + flare, ly + tall)]
    for sx in (-1, 1):
        for P in (lower, upper):
            extrude_z([(sx * x, y) for (x, y) in P], z - depth / 2, z + depth / 2, DARK, 0.0, 10, m)
    box(0, y_base + 0.002, z, 2 * (spread + w), 0.004, depth, DARK, 0.0006, m)
    post(m, z, y_base, ly, 0.0020)


def flip_front_ears(m, z, y_rail, ly):
    rail_clamp(m, z, y_rail, 0.022)
    ear_front(m, z, y_rail + 0.007, ly)


# ------------------------------------------------------------------ HK diopter family (MP5, UMP, G36C)
def hk_drum_rear(m, z, y_base, ly, aperture=0.0026):
    """Rotary diopter drum: a deep drum with a small peep, held between two tall side plates."""
    R = 0.0085
    # drum (axis across the gun) – front/back faces carry the peep tunnel
    tube(z - 0.0045, z + 0.0045, aperture, R, 0, ly, STEEL, 32, m)
    for sx in (-1, 1):
        cyl_axis((sx * 0.0050, ly, z), (sx * 0.0068, ly, z), R + 0.0006, STEEL, 24, m)          # drum ends
        P = [(sx * 0.0070, y_base), (sx * 0.0102, y_base), (sx * 0.0102, ly + 0.0062), (sx * 0.0070, ly + 0.0062)]
        extrude_z(P if sx > 0 else P[::-1], z - 0.0075, z + 0.0075, DARK, 0.0008, 30, m)         # side plates
    box(0, (y_base + ly - R) / 2 + 0.0004, z, 0.012, ly - R - y_base + 0.001, 0.012, DARK, 0.0008, m)
    for k in range(4):   # click marks on the drum
        a = math.pi * 0.5 + k * math.pi * 0.5
        box(0.0069, ly + math.sin(a) * 0.006, z + math.cos(a) * 0.006, 0.0006, 0.0015, 0.0015, "neon", 0.0, m)


def hk_hood_front(m, z, y_base, ly):
    ring_front(m, z, y_base, ly, rin=0.0092, rout=0.0120, depth=0.0070, post_w=0.0017)
    box(0, ly - 0.0009, z + 0.0037, 0.0012, 0.0012, 0.0004, "neon", 0.0, m)   # tritium dot on the post


# ------------------------------------------------------------------ AK family (AK-74, RPK, SVD)
def ak_rear(m, z, ly, half_w=0.0110, notch_w=0.0036, notch_d=0.0036, h=0.0085):
    """Tangent-leaf rear: a wide flat blade with a small U-notch centred on top."""
    y0 = ly - h
    for sx in (-1, 1):
        x0, x1 = sx * notch_w / 2, sx * half_w
        P = [(min(x0, x1), y0), (max(x0, x1), y0), (max(x0, x1), ly), (min(x0, x1), ly)]
        extrude_z(P, z - 0.0020, z + 0.0020, STEEL, 0.0004, 10, m)
    box(0, y0 + (h - notch_d) / 2, z, notch_w + 0.0002, h - notch_d, 0.004, STEEL, 0.0002, m)
    arc(m, 0, ly - notch_d + notch_w / 2, z - 0.002, z + 0.002, notch_w / 2 - 0.0001, notch_w / 2 + 0.0008, math.pi, 2 * math.pi, STEEL, 8)


def ak_front(m, z, y_base, ly, rin=0.0086, rout=0.0110, gap_deg=24.0):
    """Front post inside a round hood that is open at the top."""
    cy = ly - 0.0006
    g = math.radians(gap_deg)
    arc(m, 0, cy, z - 0.003, z + 0.003, rin, rout, math.pi / 2 + g, math.pi * 2.5 - g, STEEL, 30)
    box(0, (y_base + cy - rout) / 2 + 0.0006, z, 0.0085, cy - rout - y_base + 0.0016, 0.006, STEEL, 0.0006, m)
    post(m, z, cy - rin - 0.0006, ly, 0.0021, 0.0021)


# ------------------------------------------------------------------ M14
def m14_rear(m, z, y_base, ly):
    """Receiver aperture with tall protective ears (the drums sit either side)."""
    tube(z - 0.0016, z + 0.0016, 0.0024, 0.0072, 0, ly, STEEL, 28, m)
    box(0, (y_base + ly - 0.0068) / 2, z, 0.010, ly - 0.0068 - y_base, 0.0032, STEEL, 0.0005, m)
    for sx in (-1, 1):
        P = [(sx * 0.0090, y_base), (sx * 0.0125, y_base), (sx * 0.0122, ly + 0.0055), (sx * 0.0094, ly + 0.0070)]
        extrude_z(P if sx > 0 else P[::-1], z - 0.010, z + 0.004, "finish", 0.0012, 30, m)
        cyl_axis((sx * 0.0125, ly - 0.010, z - 0.004), (sx * 0.0175, ly - 0.010, z - 0.004), 0.0052, STEEL, 18, m)


# ------------------------------------------------------------------ M249 (aperture on the feed cover, hooded front)
def m249_rear(m, z, y_base, ly):
    box(0, y_base + 0.004, z + 0.006, 0.020, 0.008, 0.030, DARK, 0.001, m)
    box(0, (y_base + ly) / 2, z, 0.012, ly - y_base - 0.004, 0.004, DARK, 0.0006, m)       # upright leaf
    tube(z - 0.0016, z + 0.0016, 0.0028, 0.0070, 0, ly, STEEL, 28, m)
    cyl_axis((0.010, y_base + 0.006, z + 0.010), (0.018, y_base + 0.006, z + 0.010), 0.0060, STEEL, 20, m)   # elevation knob


# ------------------------------------------------------------------ shotguns
def ghost_ring_rear(m, z, y_base, ly):
    """Thick 'ghost ring' aperture with protective wings (tactical pump guns)."""
    tube(z - 0.002, z + 0.002, 0.0046, 0.0086, 0, ly, STEEL, 32, m)
    box(0, (y_base + ly - 0.008) / 2, z, 0.008, ly - 0.008 - y_base, 0.004, STEEL, 0.0006, m)
    for sx in (-1, 1):
        P = [(sx * 0.0100, y_base), (sx * 0.0132, y_base), (sx * 0.0128, ly + 0.0050), (sx * 0.0104, ly + 0.0062)]
        extrude_z(P if sx > 0 else P[::-1], z - 0.006, z + 0.006, STEEL, 0.0008, 30, m)
    box(0, y_base + 0.002, z, 0.026, 0.004, 0.016, STEEL, 0.0008, m)


def ramp_front(m, z, y_base, ly, w=0.0032, length=0.020, insert="neon"):
    """Ramp/blade front sight: sloped back, vertical face toward the eye, insert dot on the face."""
    P = [(z - length * 0.5, y_base), (z + length * 0.5, y_base), (z + length * 0.5 - 0.001, ly), (z + length * 0.5 - 0.004, ly)]
    extrude(P, -w / 2, w / 2, STEEL, 0.0004, mesh=m)
    for k in range(5):   # glare serrations
        box(0, y_base + (ly - y_base) * (0.3 + 0.12 * k), z + length * 0.5 - 0.0006, w + 0.0002, 0.0005, 0.0004, "dark", 0.0, m)
    if insert:
        box(0, ly - 0.0016, z + length * 0.5 + 0.0002, w * 0.7, 0.0018, 0.0004, insert, 0.0, m)


def spas_rear(m, z, y_base, ly):
    """SPAS-12: fixed circular aperture in a solid block on the receiver."""
    tube(z - 0.004, z + 0.004, 0.0032, 0.0080, 0, ly, STEEL, 32, m)
    box(0, (y_base + ly - 0.007) / 2, z, 0.016, ly - 0.007 - y_base, 0.008, STEEL, 0.001, m)
    for sx in (-1, 1):
        box(sx * 0.0095, (y_base + ly) / 2 + 0.001, z, 0.004, ly - y_base + 0.004, 0.008, STEEL, 0.0008, m)


def blade_front(m, z, y_base, ly, w=0.0034, depth=0.010):
    """Big flat blade foresight integrated on the barrel (SPAS-12)."""
    P = [(z - depth, y_base), (z + depth * 0.4, y_base), (z + depth * 0.4, ly), (z - depth * 0.2, ly)]
    extrude(P, -w / 2, w / 2, STEEL, 0.0004, mesh=m)


# ------------------------------------------------------------------ handguns
def pistol_rear(m, z, top, ly, style, half_w=0.0105, notch_w=0.0038, notch_d=0.0030, depth=0.0055):
    """Dovetailed rear sight on the slide. style: 'glock' (white U), '3dot', 'plain', 'python'."""
    y0 = top
    for sx in (-1, 1):
        x0, x1 = sx * notch_w / 2, sx * half_w
        P = [(min(x0, x1), y0), (max(x0, x1), y0), (max(x0, x1), ly - (0.0006 if style != "python" else 0.0)), (min(x0, x1), ly)]
        extrude_z(P, z - depth / 2, z + depth / 2, STEEL, 0.0005, 10, m)
        if style == "3dot":
            cyl_axis((sx * (notch_w / 2 + 0.0024), ly - 0.0018, z + depth / 2), (sx * (notch_w / 2 + 0.0024), ly - 0.0018, z + depth / 2 + 0.0003),
                     0.0010, "neon", 12, m)
    box(0, y0 + (ly - notch_d - y0) / 2, z, notch_w + 0.0002, ly - notch_d - y0, depth, STEEL, 0.0003, m)
    if style == "glock":   # white "U" outline around the notch
        f = z + depth / 2 + 0.0002
        for sx in (-1, 1):
            box(sx * (notch_w / 2 + 0.0007), ly - notch_d * 0.5 - 0.0004, f, 0.0008, notch_d + 0.0006, 0.0004, "neon", 0.0, m)
        box(0, ly - notch_d - 0.0007, f, notch_w + 0.0022, 0.0008, 0.0004, "neon", 0.0, m)
    if style == "python":   # adjustable target sight body on the top strap
        box(0, top + 0.0015, z + 0.010, 0.0090, 0.0030, 0.026, STEEL, 0.0008, m)
        cyl_axis((0.0, ly + 0.0004, z + 0.006), (0.0, ly + 0.0010, z + 0.006), 0.0018, STEEL, 10, m)   # elevation screw


def pistol_front(m, z, top, ly, style, w=0.0034, length=0.0075):
    """Front blade: tip on the sight line; 'dot' white dot, 'ramp' serrated red-insert ramp, 'plain'."""
    if style == "ramp":
        P = [(z - length * 2.4, top), (z + length * 0.5, top), (z + length * 0.5, ly), (z + length * 0.1, ly)]
        extrude(P, -w / 2, w / 2, STEEL, 0.0003, mesh=m)
        box(0, (top + ly) / 2 + 0.0006, z + length * 0.5 + 0.0001, w * 0.75, (ly - top) * 0.7, 0.0004, "neon_red", 0.0, m)
        for k in range(4):
            box(0, top + (ly - top) * (0.2 + 0.18 * k), z - length * (0.2 + 0.5 * k), w + 0.0003, 0.0005, 0.001, "dark", 0.0, m)
        return
    P = [(z - length * 0.5, top), (z + length * 0.5, top), (z + length * 0.5, ly), (z - length * 0.3, ly)]
    extrude(P, -w / 2, w / 2, STEEL, 0.0004, mesh=m)
    if style == "dot":
        cyl_axis((0, ly - 0.0018, z + length * 0.5), (0, ly - 0.0018, z + length * 0.5 + 0.0003), 0.0011, "neon", 12, m)
