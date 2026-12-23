#!/usr/bin/env python3
"""Generates the weapon/attachment data for Concrete Front.
Writes: project/scripts/game_data.gd (built-in defaults) and pack/data/game_data.json (editable copy)."""
import json, os, sys

PROJ = sys.argv[1]
PACK = sys.argv[2]

PRI_SLOTS = ["optic", "muzzle", "barrel", "handguard", "underbarrel", "siderail", "magazine", "grip", "stock", "stockmod", "charging", "trigger", "ammo"]
SEC_SLOTS = ["optic", "muzzle", "underbarrel", "magazine", "grip", "trigger", "ammo"]

def w(id, name, slot, cls, unlock, damage, min_damage, rng, max_range, rpm, auto, mag, reserve, reload,
      hip, ads, recoil, ads_time, move, zoom, sound, pellets=1, headshot=1.5, extra=None, slots=None):
    d = dict(id=id, name=name, slot=slot, cls=cls, unlock=unlock, damage=damage, min_damage=min_damage,
                range=rng, max_range=max_range, rpm=rpm, auto=auto, mag=mag, reserve=reserve, reload=reload,
                hip_spread=hip, ads_spread=ads, recoil=recoil, ads_time=ads_time, move=move, zoom=zoom,
                recoil_v=recoil, recoil_h=round(recoil * H_RECOIL.get(id, 0.4), 3),
                pellets=pellets, headshot=headshot, sound=sound,
                slots=slots or (PRI_SLOTS if slot == "primary" else SEC_SLOTS))
    d.update(extra or {})
    return d

# horizontal recoil as a fraction of vertical, per gun (how much the muzzle wanders side to side)
H_RECOIL = {"m4": 0.35, "vector": 0.55, "m870": 0.3, "ak74": 0.6, "rpk": 0.5, "mp5": 0.35, "m14": 0.3, "scarh": 0.45,
            "l115": 0.15, "p90": 0.4, "aa12": 0.6, "m1911": 0.35, "glock18": 0.8, "deagle": 0.45, "ump45": 0.3, "g36c": 0.3,
            "spas12": 0.35, "mp7": 0.6, "aug": 0.3, "svd": 0.35, "m249": 0.55, "ksg": 0.3, "mcx": 0.4, "m82": 0.2,
            "usp": 0.3, "python": 0.35, "an94": 0.35, "asval": 0.45, "bizon": 0.45, "mac10": 0.8, "pkm": 0.5, "mg3": 0.65,
    "ultimax": 0.3, "fal": 0.35, "mk12": 0.25, "intervention": 0.15, "wa2000": 0.2, "vss": 0.4}
# attachments whose recoil effect is split: id -> (vertical, horizontal) multipliers (replaces their "recoil")
RECOIL_SPLIT = {
    "flashhider": (0.97, 0.96), "comp": (0.8, 1.05), "linear": (0.97, 0.85), "brake": (0.9, 0.7), "tacbrake": (0.82, 0.7),
    "tripleport": (0.6, 0.85), "plasmabrake": (0.75, 0.68), "monocore": (1.12, 1.04), "booster": (1.03, 1.1),
    "vgrip": (0.82, 0.97), "stubby": (0.95, 0.9), "agrip": (1.0, 0.92), "handstop": (0.95, 1.0), "cobragrip": (0.97, 0.85),
    "grippod": (0.82, 0.9), "halfangle": (1.06, 1.0), "barricade": (0.95, 0.85), "heavystock": (0.85, 0.88),
    "precision": (0.88, 0.8), "mmstock": (0.72, 0.85), "foldstock": (1.02, 1.1), "recoilpad": (0.92, 0.97),
    "counterweight": (0.85, 1.0), "gyro": (0.92, 0.75), "quadrail": (0.98, 0.93), "magguard": (0.85, 0.9),
    "shortguard": (1.02, 1.08), "rubbergrip": (0.99, 0.94), "stipplegrip": (0.96, 0.9), "servogrip": (0.88, 0.78),
    "heavybolt": (0.82, 0.92), "lightbolt": (1.1, 1.04), "governor": (0.88, 0.75), "recoilfield": (0.92, 0.8),
    "subsonic": (0.88, 0.95), "plusp": (1.18, 1.08),
}
DESCS = {
    "m4": "The M4 Carbine's versatility makes it a force to be reckoned with. Light, accurate and endlessly customizable.",
    "vector": "Its delayed-blowback system tames recoil, so it can lay down a blistering rate of fire up close.",
    "m870": "A pump-action workhorse. Devastating inside ten meters.",
    "ak74": "A rugged 5.45 mm rifle with punchy damage and a sharp recoil kick.",
    "rpk": "Its long, heavy barrel and big magazine let you keep up the pressure.",
    "mp5": "The classic close-quarters SMG: smooth, controllable and accurate.",
    "m14": "A semi-auto battle rifle in a modern chassis that hits hard at range.",
    "scarh": "A 7.62 mm battle rifle with heavy damage per shot and a modular monolithic rail.",
    "l115": "A bolt-action .338 sniper rifle. One body shot downs a target at almost any range.",
    "p90": "A bullpup PDW with a 50-round magazine mounted on top.",
    "aa12": "A fully automatic shotgun with surprisingly manageable recoil.",
    "m1911": "The classic .45 sidearm, with heavy stopping power.",
    "glock18": "A select-fire Glock that empties its magazine in a blink.",
    "deagle": "A massive .50 AE hand cannon.",
    "ump45": "A slow-firing, hard-hitting .45 SMG that's easy to control.",
    "g36c": "A compact polymer carbine with a smooth recoil impulse.",
    "spas12": "A combat shotgun with a perforated heat shield and folding stock.",
    "mp7": "A tiny PDW whose armor-piercing 4.6 mm rounds fire at a frantic rate.",
    "aug": "An iconic bullpup with a long barrel in a short package. Ships with an optic.",
    "svd": "A semi-auto marksman's rifle with a classic wooden skeleton stock.",
    "m249": "A belt-fed squad automatic weapon with a 100-round box.",
    "ksg": "A bullpup pump shotgun with twin magazine tubes and huge capacity.",
    "mcx": "A next-generation 6.8 mm rifle with a heavy punch and a folding stock.",
    "m82": "A .50 BMG anti-materiel rifle. Nothing survives a hit.",
    "usp": "A reliable .45 service pistol with a crisp trigger.",
    "python": "A .357 revolver with a ventilated rib and enormous stopping power.",
    "an94": "The Abakan. Hyperburst: the first two rounds of every pull leave at 1800 rpm, before the recoil reaches you.",
    "asval": "A silent 9x39 assault rifle with an integral suppressor. Deadly up close, drops off fast.",
    "bizon": "A 64-round helical magazine runs under the barrel and doubles as the fore-grip.",
    "mac10": "A brick of a machine pistol. 1150 rpm and wild recoil: point, pull, pray.",
    "pkm": "A belt-fed 7.62 general-purpose machine gun. Heavy, slow to aim, hits like a battle rifle.",
    "mg3": "A buzzsaw. 1200 rpm out of a perforated jacket with a 50-round drum.",
    "ultimax": "A constant-recoil LMG: the softest-shooting machine gun there is, fed from a 100-round drum.",
    "fal": "The right arm of the free world. A semi-auto 7.62 battle rifle with a heavy, honest kick.",
    "mk12": "A special-purpose rifle: a match-grade AR that shoots fast, flat and accurate.",
    "intervention": "A .408 CheyTac bolt gun. The hardest-hitting rifle in the game, with a 7-round mag.",
    "wa2000": "A semi-auto bullpup sniper built around a fluted barrel. Rare, precise and quick follow-ups.",
    "vss": "A silent auto sniper: integral suppressor, 4x scope and full-auto 9x39.",
}
CATS = {"ar": "Assault Rifles", "smg": "SMGs", "lmg": "LMGs", "shotgun": "Shotguns", "dmr": "Marksman Rifles", "sniper": "Sniper Rifles", "pistol": "Pistols"}
WEAPONS = [
    w("m4", "M4 Carbine", "primary", "ar", 1, 28, 20, 40, 85, 780, True, 30, 4, 2.1, 4.0, 0.25, 0.9, 0.22, 0.95, 1.25, "ar_shot"),
    w("vector", "Vector SMG", "primary", "smg", 1, 22, 14, 18, 45, 1050, True, 25, 5, 1.8, 3.0, 0.45, 0.65, 0.16, 1.03, 1.15, "smg_shot"),
    w("m870", "M870 Shotgun", "primary", "shotgun", 1, 16, 4, 7, 22, 75, False, 6, 5, 2.8, 5.5, 3.8, 3.0, 0.20, 0.98, 1.10, "shotgun_shot", pellets=8, headshot=1.2),
    w("ak74", "AK-74", "primary", "ar", 20, 32, 23, 45, 90, 650, True, 30, 4, 2.4, 4.2, 0.30, 1.25, 0.25, 0.93, 1.25, "ak_shot"),
    w("rpk", "RPK Light MG", "primary", "lmg", 1, 30, 22, 50, 100, 700, True, 75, 2, 4.6, 5.5, 0.35, 1.05, 0.38, 0.86, 1.30, "lmg_shot"),
    w("mp5", "MP5 SMG", "primary", "smg", 25, 24, 16, 22, 50, 820, True, 30, 5, 2.0, 2.8, 0.35, 0.55, 0.17, 1.02, 1.15, "smg_shot"),
    w("m14", "M14 EBR", "primary", "dmr", 1, 52, 40, 70, 140, 330, False, 20, 3, 2.6, 5.0, 0.10, 2.0, 0.30, 0.92, 1.60, "dmr_shot", headshot=1.75),
    w("scarh", "SCAR-H", "primary", "ar", 57, 38, 28, 50, 100, 560, True, 20, 5, 2.3, 4.5, 0.28, 1.5, 0.26, 0.92, 1.25, "dmr_shot"),
    w("l115", "L115 Sniper", "primary", "sniper", 1, 105, 90, 120, 250, 45, False, 5, 5, 3.2, 9.0, 0.0, 4.5, 0.40, 0.88, 3.5, "sniper_shot", headshot=2.0),
    w("p90", "P90", "primary", "smg", 65, 20, 15, 20, 45, 950, True, 50, 3, 2.9, 3.2, 0.40, 0.50, 0.20, 1.00, 1.15, "smg_shot"),
    w("aa12", "AA-12 Auto Shotgun", "primary", "shotgun", 71, 13, 3, 8, 20, 300, True, 8, 4, 3.0, 6.0, 4.5, 2.0, 0.24, 0.95, 1.10, "shotgun_shot", pellets=7, headshot=1.2),
    w("ump45", "UMP45", "primary", "smg", 4, 30, 18, 15, 40, 600, True, 25, 5, 2.0, 3.0, 0.40, 0.75, 0.18, 1.02, 1.15, "smg_shot"),
    w("g36c", "G36C", "primary", "ar", 8, 27, 19, 35, 75, 750, True, 30, 4, 2.0, 3.6, 0.28, 0.80, 0.21, 0.97, 1.25, "ar_shot"),
    w("spas12", "SPAS-12", "primary", "shotgun", 11, 17, 4, 8, 22, 90, False, 8, 4, 3.0, 5.0, 3.6, 2.8, 0.22, 0.97, 1.10, "shotgun_shot", pellets=8, headshot=1.2),
    w("mp7", "MP7A2", "primary", "smg", 38, 20, 14, 18, 40, 950, True, 40, 4, 1.9, 2.8, 0.40, 0.55, 0.15, 1.04, 1.15, "smg_shot"),
    w("aug", "AUG A3", "primary", "ar", 30, 30, 22, 45, 90, 680, True, 30, 4, 2.3, 3.8, 0.22, 0.85, 0.26, 0.94, 1.6, "ar_shot"),
    w("svd", "Dragunov SVD", "primary", "sniper", 23, 80, 65, 100, 200, 150, False, 10, 4, 2.7, 7.0, 0.05, 3.0, 0.34, 0.90, 3.0, "dmr_shot", headshot=1.9),
    w("m249", "M249 SAW", "primary", "lmg", 35, 29, 21, 45, 95, 800, True, 100, 2, 5.5, 5.8, 0.40, 1.0, 0.40, 0.84, 1.3, "lmg_shot"),
    w("ksg", "KSG Bullpup", "primary", "shotgun", 43, 15, 4, 9, 24, 80, False, 14, 3, 3.2, 5.2, 3.6, 2.6, 0.20, 0.99, 1.10, "shotgun_shot", pellets=8, headshot=1.2),
    w("mcx", "MCX Spear", "primary", "ar", 68, 40, 30, 55, 110, 600, True, 25, 4, 2.4, 4.4, 0.25, 1.4, 0.27, 0.91, 1.25, "dmr_shot"),
    w("m82", "Barrett M82", "primary", "sniper", 80, 140, 120, 150, 300, 90, False, 10, 3, 3.6, 10.0, 0.0, 6.0, 0.48, 0.84, 3.5, "sniper_shot", headshot=2.0),
    w("usp", "USP45", "secondary", "pistol", 2, 40, 26, 14, 40, 400, False, 12, 5, 1.6, 2.6, 0.35, 1.5, 0.13, 1.06, 1.10, "pistol_shot"),
    w("python", "Python .357", "secondary", "pistol", 60, 70, 45, 22, 55, 150, False, 6, 6, 2.6, 3.0, 0.25, 3.5, 0.15, 1.04, 1.15, "magnum_shot", headshot=1.8),
    w("m1911", "M1911", "secondary", "pistol", 1, 34, 22, 14, 40, 450, False, 8, 5, 1.5, 2.6, 0.35, 1.4, 0.12, 1.07, 1.10, "pistol_shot"),
    w("glock18", "Glock 18", "secondary", "pistol", 15, 19, 13, 10, 30, 1100, True, 19, 4, 1.6, 3.2, 0.70, 0.80, 0.12, 1.07, 1.10, "pistol_shot"),
    w("an94", "AN-94 Abakan", "primary", "ar", 41, 30, 22, 45, 90, 600, True, 30, 4, 2.3, 4.0, 0.22, 1.05, 0.25, 0.94, 1.25, "ak_shot", extra=dict(hyper=2, hyper_rpm=1800)),
    w("asval", "AS Val", "primary", "ar", 51, 30, 18, 25, 55, 900, True, 20, 5, 2.0, 3.4, 0.30, 0.85, 0.21, 0.97, 1.25, "ar_shot", headshot=1.6, extra=dict(suppressed=True), slots=[x for x in PRI_SLOTS if x != "muzzle"]),
    w("bizon", "PP-19 Bizon", "primary", "smg", 48, 21, 13, 16, 38, 780, True, 64, 3, 2.8, 3.0, 0.42, 0.55, 0.18, 1.02, 1.15, "smg_shot"),
    w("mac10", "MAC-10", "primary", "smg", 18, 23, 12, 10, 30, 1150, True, 30, 5, 1.7, 2.2, 0.55, 0.95, 0.14, 1.06, 1.12, "smg_shot"),
    w("pkm", "PKM", "primary", "lmg", 54, 36, 27, 55, 110, 650, True, 100, 2, 5.8, 6.0, 0.38, 1.2, 0.42, 0.83, 1.3, "lmg_shot"),
    w("mg3", "MG3", "primary", "lmg", 77, 28, 20, 40, 85, 1200, True, 50, 3, 5.2, 6.5, 0.48, 1.15, 0.40, 0.84, 1.3, "lmg_shot"),
    w("ultimax", "Ultimax 100", "primary", "lmg", 13, 26, 19, 40, 85, 600, True, 100, 2, 5.0, 5.0, 0.30, 0.55, 0.36, 0.87, 1.3, "lmg_shot"),
    w("fal", "FN FAL", "primary", "dmr", 33, 48, 38, 60, 120, 380, False, 20, 3, 2.5, 5.0, 0.12, 1.9, 0.28, 0.93, 1.6, "dmr_shot", headshot=1.7),
    w("mk12", "Mk 12 SPR", "primary", "dmr", 6, 40, 30, 55, 115, 480, False, 20, 4, 2.2, 4.2, 0.08, 1.2, 0.25, 0.96, 1.6, "ar_shot", headshot=1.8),
    w("intervention", "Intervention", "primary", "sniper", 74, 125, 105, 140, 280, 40, False, 7, 4, 3.4, 9.5, 0.0, 5.2, 0.42, 0.87, 3.5, "sniper_shot", headshot=2.2),
    w("wa2000", "WA2000", "primary", "sniper", 46, 85, 70, 110, 220, 160, False, 6, 5, 2.9, 7.0, 0.03, 3.0, 0.36, 0.90, 3.0, "dmr_shot", headshot=1.9),
    w("vss", "VSS Vintorez", "primary", "sniper", 62, 42, 30, 40, 90, 700, True, 10, 6, 2.2, 4.0, 0.10, 1.0, 0.28, 0.95, 3.0, "sniper_shot", headshot=1.8, extra=dict(suppressed=True), slots=[x for x in PRI_SLOTS if x != "muzzle"]),
    w("deagle", "Desert Eagle", "secondary", "pistol", 27, 58, 35, 22, 55, 220, False, 7, 5, 1.9, 3.5, 0.30, 3.2, 0.15, 1.04, 1.15, "magnum_shot", headshot=1.6),
]

ALL = ["all"]
LONG = ["ar", "smg", "lmg", "dmr", "shotgun", "sniper"]

def price(unlock, slot):
    if unlock <= 1: return 0
    if slot == "finish": return int(round((300 + unlock * 140) / 50.0) * 50)
    return int(round((200 + unlock * 95) / 50.0) * 50)

def a(id, name, slot, unlock, classes, mods, desc):
    return dict(id=id, name=name, slot=slot, unlock=unlock, classes=classes, mods=mods, desc=desc, price=price(unlock, slot))

RIFLES = ["ar", "smg", "lmg", "dmr"]
NO_PISTOL = ["ar", "smg", "lmg", "dmr", "shotgun", "sniper"]
ATTACHMENTS = [
    # Every attachment is a trade-off: the bigger the upside, the bigger the cost.
    # Extra stat keys: sprint_fire (sprint-to-fire time), swap (weapon swap time), headshot, reserve (spare mags),
    # add_pellets, blocks (an integral suppressor barrel takes over the muzzle slot).
    # ---------------- optics
    a("iron", "Factory Sights", "optic", 1, ALL, {}, "Standard sights."),
    a("reddot", "Micro Red Dot", "optic", 2, RIFLES + ["shotgun", "pistol"], {"zoom": 1.35, "ads_time": 1.02}, "Tiny tube dot with a round count under the dot."),
    a("scope4", "4x Scope", "optic", 3, ["dmr", "sniper"], {"zoom": 4.0, "ads_time": 1.14, "sprint_fire": 1.08}, "Classic 4x hunting-style scope with a holo ammo readout."),
    a("kobra", "Kobra-H Hologram", "optic", 5, ["ar", "smg", "lmg", "shotgun"], {"zoom": 1.3, "ads_time": 0.97, "ads_spread": 1.05}, "Frameless hologram pane on one stalk with an ammo readout: fast, less steady."),
    a("glassdot", "Bezel-less Micro Dot", "optic", 9, RIFLES + ["shotgun"], {"zoom": 1.3, "ads_time": 0.97, "ads_spread": 1.03}, "Just a pane of glass: the clearest view and an ammo readout, a little less steady."),
    a("holopane", "Hologram Pane HUD", "optic", 16, RIFLES + ["shotgun"], {"zoom": 1.4, "ads_time": 1.04, "assist": 1.05}, "Frameless holographic pane with ammo, magazine and status projected on the glass."),
    a("projector", "Holo Projector", "optic", 24, RIFLES + ["shotgun"], {"zoom": 1.25, "ads_time": 0.94, "ads_spread": 1.07}, "No glass at all: two emitters float a reticle and a round count in mid-air."),
    a("dataglass", "Data-Glass 2x", "optic", 32, RIFLES, {"zoom": 1.9, "ads_time": 1.07, "assist": 1.08, "sprint_fire": 1.03}, "Wide smart glass with a 2x view and a full ammo readout."),
    a("holo", "Holo Sight", "optic", 8, RIFLES + ["shotgun"], {"zoom": 1.45, "ads_time": 1.04}, "Holographic window with ammo and status on the glass."),
    a("mro", "MRO Tube Dot", "optic", 11, RIFLES + ["shotgun"], {"zoom": 1.4, "hip_spread": 0.97, "ads_time": 1.03}, "Wide-field tube dot."),
    a("scope8", "8x Scope", "optic", 12, ["sniper"], {"zoom": 7.0, "ads_time": 1.22, "move": 0.985, "sprint_fire": 1.12}, "High magnification with a holo ammo readout."),
    a("prism", "2x Prism", "optic", 14, RIFLES, {"zoom": 2.0, "ads_time": 1.08, "sprint_fire": 1.04}, "Compact etched-reticle prism."),
    a("acog", "3x ACOG", "optic", 18, RIFLES, {"zoom": 2.5, "ads_time": 1.12, "move": 0.99, "sprint_fire": 1.06}, "Battle-proven 3x optic."),
    a("lpvo", "1-6x LPVO", "optic", 22, ["ar", "lmg", "dmr"], {"zoom": 3.2, "ads_time": 1.16, "move": 0.985, "sprint_fire": 1.08}, "Low-power variable scope."),
    a("scope12", "12x Long Range", "optic", 26, ["sniper"], {"zoom": 10.0, "ads_time": 1.3, "move": 0.97, "sprint_fire": 1.16, "swap": 1.1}, "Extreme range glass with a holo ammo readout."),
    # ---------------- muzzles
    a("nomuzzle", "Factory Muzzle", "muzzle", 1, ALL, {}, "Standard muzzle device."),
    a("flashhider", "3-Prong Flash Hider", "muzzle", 2, RIFLES + ["sniper"], {"hip_spread": 0.97, "recoil": 0.97, "ads_time": 1.01}, "Hides flash, slight control."),
    a("comp", "Compensator", "muzzle", 4, RIFLES + ["sniper", "pistol"], {"recoil": 0.85, "hip_spread": 1.08}, "Less muzzle rise, wider hip fire."),
    a("choke", "Full Choke", "muzzle", 4, ["shotgun"], {"hip_spread": 0.7, "ads_spread": 0.7, "range": 1.2, "ads_time": 1.04}, "Tighter pellet spread."),
    a("linear", "Linear Comp", "muzzle", 7, RIFLES, {"recoil": 0.9, "hip_spread": 0.9, "ads_spread": 1.06}, "Pushes blast forward."),
    a("duckbill", "Duckbill Choke", "muzzle", 9, ["shotgun"], {"hip_spread": 1.1, "range": 1.1, "damage": 1.05}, "Horizontal spread pattern."),
    a("suppressor", "Suppressor", "muzzle", 10, ALL, {"suppressed": True, "range": 0.85, "max_range": 0.9, "recoil": 0.94, "ads_time": 1.04}, "Hidden from radar, bots hear you less."),
    a("brake", "Muzzle Brake", "muzzle", 13, ["ar", "lmg", "dmr", "sniper"], {"recoil": 0.78, "ads_time": 1.04, "hip_spread": 1.05}, "Big recoil reduction."),
    a("booster", "Muzzle Booster", "muzzle", 16, ["smg", "pistol"], {"rpm": 1.08, "recoil": 1.07}, "Boosts the bolt: faster fire, more kick."),
    a("spreader", "Spreader Choke", "muzzle", 18, ["shotgun"], {"add_pellets": 2, "damage": 0.85, "range": 0.9, "hip_spread": 1.15}, "Two extra pellets in a wide, weaker cone."),
    a("tacbrake", "Tactical Brake", "muzzle", 19, RIFLES + ["sniper", "pistol"], {"recoil": 0.74, "hip_spread": 1.12, "ads_time": 1.02}, "Aggressive ported brake."),
    a("osprey", "Oval Suppressor", "muzzle", 24, ["smg", "ar", "pistol"], {"suppressed": True, "range": 0.88, "ads_time": 0.98, "recoil": 1.03}, "Offset oval can, light and quiet."),
    a("heavysup", "Heavy Suppressor", "muzzle", 30, ["ar", "lmg", "dmr", "sniper"], {"suppressed": True, "recoil": 0.85, "range": 1.05, "ads_time": 1.12, "move": 0.97}, "Long can: quiet, stable and slow."),
    a("slabsup", "Slab Suppressor", "muzzle", 29, ["ar", "smg", "pistol"], {"suppressed": True, "recoil_h": 0.88, "range": 0.94, "ads_time": 1.05}, "Wide, flat can that damps side-to-side wander."),
    a("boxsup", "Rectangular Suppressor", "muzzle", 38, ["ar", "smg", "lmg", "dmr", "sniper"], {"suppressed": True, "recoil_v": 0.88, "range": 1.02, "ads_time": 1.09, "move": 0.975}, "Flat-sided box can: huge baffle volume, quiet and steady, heavy."),
    a("bladesup", "Blade Suppressor", "muzzle", 46, ["ar", "smg", "dmr", "sniper"], {"suppressed": True, "recoil_h": 0.84, "recoil_v": 0.94, "ads_time": 1.07, "move": 0.98, "range": 0.97}, "Tall, slim blade-shaped can: cuts side-to-side wander, heavy up front."),
    a("hexsup", "Hex-Core Suppressor", "muzzle", 56, ["ar", "lmg", "dmr", "sniper"], {"suppressed": True, "damage": 1.03, "recoil": 1.03, "ads_time": 1.06, "move": 0.985}, "Hexagonal titanium can tuned for velocity."),
    a("tripleport", "Triple-Port Comp", "muzzle", 36, RIFLES + ["sniper"], {"recoil": 0.68, "hip_spread": 1.2, "ads_spread": 1.08, "sprint_fire": 1.05}, "Three huge ports: recoil nearly gone, accuracy suffers."),
    a("monocore", "Monocore Can", "muzzle", 42, ["ar", "smg", "lmg", "dmr"], {"suppressed": True, "damage": 1.04, "rpm": 1.05, "recoil": 1.1, "ads_time": 1.06}, "Back-pressure can: quiet, faster and harder hitting, but jumpy."),
    a("plasmabrake", "Plasma Vent Brake", "muzzle", 52, ["ar", "lmg", "dmr", "sniper"], {"recoil": 0.7, "damage": 1.03, "range": 0.9, "hip_spread": 1.15, "move": 0.98}, "Superheated vents: huge recoil cut, shorter effective range."),
    # ---------------- barrels
    a("stockbarrel", "Standard Barrel", "barrel", 1, ALL, {}, "Factory barrel."),
    a("longbarrel", "Long Barrel", "barrel", 5, LONG, {"range": 1.25, "max_range": 1.2, "ads_time": 1.08, "move": 0.98, "hip_spread": 0.95, "sprint_fire": 1.05}, "More range, slower handling."),
    a("shortbarrel", "Short Barrel", "barrel", 9, LONG, {"range": 0.82, "max_range": 0.88, "ads_time": 0.86, "move": 1.03, "hip_spread": 0.85, "recoil": 1.05}, "Fast handling, less range."),
    a("heavybarrel", "Heavy Barrel", "barrel", 14, ["ar", "lmg", "dmr", "sniper"], {"damage": 1.08, "min_damage": 1.08, "ads_time": 1.1, "move": 0.96, "recoil": 0.95, "sprint_fire": 1.06}, "More damage, heavy."),
    a("fluted", "Fluted Barrel", "barrel", 20, ["ar", "lmg", "dmr", "sniper"], {"move": 1.02, "recoil": 0.95, "ads_time": 0.96, "range": 0.97, "max_range": 0.96}, "Lighter, cools fast."),
    a("intsup", "Integral Suppressor Barrel", "barrel", 21, ["ar", "smg", "lmg", "dmr", "sniper"], {"suppressed": True, "blocks": "muzzle", "range": 0.9, "max_range": 0.95, "ads_time": 1.06, "move": 0.985}, "Built-in can: always suppressed, no muzzle device fits."),
    a("matchbarrel", "Match Barrel", "barrel", 27, ["ar", "smg", "dmr", "sniper"], {"hip_spread": 0.9, "ads_spread": 0.6, "range": 1.15, "damage": 1.03, "rpm": 0.94, "ads_time": 1.05}, "Precision-cut, very accurate, slower cycling."),
    a("intsup_cqb", "Integral CQB Can", "barrel", 34, ["ar", "smg"], {"suppressed": True, "blocks": "muzzle", "ads_time": 0.94, "move": 1.02, "range": 0.8, "max_range": 0.85, "recoil": 1.05}, "Stubby integral can: quiet and quick, short range."),
    a("polygonal", "Polygonal Barrel", "barrel", 40, ["ar", "lmg", "dmr", "sniper"], {"max_range": 1.15, "min_damage": 1.08, "hip_spread": 1.06, "ads_time": 1.03}, "Polygonal rifling keeps velocity: hits harder far away."),
    a("intsup_dmr", "Whisper Long Barrel", "barrel", 48, ["ar", "dmr", "sniper"], {"suppressed": True, "blocks": "muzzle", "range": 1.15, "max_range": 1.1, "damage": 1.02, "ads_time": 1.14, "move": 0.96, "sprint_fire": 1.08}, "Long integral suppressor: quiet, long reach, very heavy."),
    a("intsup_box", "Integral Box Can", "barrel", 50, ["ar", "smg", "dmr"], {"suppressed": True, "blocks": "muzzle", "recoil_v": 0.9, "ads_time": 1.1, "move": 0.97, "range": 0.95}, "Rectangular integral suppressor shroud: rock steady, front heavy."),
    a("railbarrel", "Coil-Assist Barrel", "barrel", 58, ["ar", "lmg", "dmr", "sniper"], {"damage": 1.12, "min_damage": 1.12, "range": 1.2, "rpm": 0.88, "recoil": 1.12, "ads_time": 1.08}, "Magnetic coils push every round harder. Slower and kicks hard."),
    # ---------------- underbarrel
    a("nounder", "No Underbarrel", "underbarrel", 1, ALL, {}, "Nothing mounted."),
    a("vgrip", "Vertical Grip", "underbarrel", 2, LONG, {"recoil": 0.87, "ads_time": 1.03}, "Steadier sustained fire."),
    a("plight", "Pistol Light", "underbarrel", 4, ["pistol"], {"hip_spread": 0.85, "swap": 1.05}, "Rail light, tighter hip fire."),
    a("stubby", "Stubby Grip", "underbarrel", 6, LONG, {"recoil": 0.92, "ads_time": 0.97}, "Short grip, balanced."),
    a("light", "Weapon Light", "underbarrel", 8, LONG, {"hip_spread": 0.9, "ads_time": 1.01}, "Side-mounted light."),
    a("agrip", "Angled Grip", "underbarrel", 10, LONG, {"ads_time": 0.9, "recoil": 0.98}, "Faster aim down sights."),
    a("laser", "Tactical Laser", "underbarrel", 12, LONG, {"hip_spread": 0.65, "ads_time": 1.03}, "Much tighter hip fire."),
    a("plaser", "Pistol Laser", "underbarrel", 14, ["pistol"], {"hip_spread": 0.7, "ads_time": 1.04}, "Frame laser for snap shots."),
    a("handstop", "Handstop", "underbarrel", 15, LONG, {"ads_time": 0.93, "hip_spread": 0.95, "recoil": 0.97, "move": 0.99}, "C-clamp style control."),
    a("cobragrip", "Cobra Grip", "underbarrel", 20, LONG, {"recoil": 0.9, "sprint_fire": 0.9, "ads_time": 1.02}, "Swept-back grip: quick out of a sprint."),
    a("grippod", "Grip Pod", "underbarrel", 23, ["ar", "lmg", "dmr"], {"recoil": 0.84, "ads_time": 1.05}, "Grip with hidden bipod legs."),
    a("bipod", "Bipod", "underbarrel", 28, ["lmg", "dmr", "sniper"], {"recoil": 0.78, "ads_time": 1.08, "move": 0.96, "sprint_fire": 1.06}, "Heavy recoil control."),
    a("halfangle", "Half-Angle Grip", "underbarrel", 31, LONG, {"ads_time": 0.86, "sprint_fire": 0.92, "recoil": 1.04}, "Fastest aim, less recoil control."),
    a("barricade", "Barricade Stop", "underbarrel", 44, ["ar", "lmg", "dmr", "sniper"], {"ads_spread": 0.82, "recoil": 0.9, "move": 0.96, "ads_time": 1.06}, "Braces on cover: pinpoint aim, heavy."),
    a("dualbeam", "Dual-Beam Laser", "underbarrel", 54, LONG, {"hip_spread": 0.55, "sprint_fire": 0.9, "ads_spread": 1.08}, "Twin lasers: hip fire like aiming, scope shakes."),
    # ---------------- magazines
    a("stdmag", "Standard Mag", "magazine", 1, ALL, {}, "Factory magazine."),
    a("lightmag", "Short Polymer Mag", "magazine", 3, ALL, {"ads_time": 0.95, "reload": 0.92, "move": 1.01, "mag_mult": 0.85}, "Lighter and quicker, fewer rounds."),
    a("extmag", "Extended Mag", "magazine", 7, ALL, {"mag_mult": 1.5, "reload": 1.15, "ads_time": 1.04}, "+50% capacity."),
    a("fastmag", "Coupled Mags", "magazine", 12, ALL, {"reload": 0.7, "ads_time": 1.03, "move": 0.99}, "Two mags clamped: 30% faster reloads."),
    a("drum", "Drum Mag", "magazine", 21, ["ar", "smg", "lmg", "shotgun"], {"mag_mult": 2.0, "reload": 1.35, "move": 0.95, "ads_time": 1.08}, "Double capacity, heavy."),
    a("tapemag", "Tape-Wrapped Mag", "magazine", 15, ALL, {"reload": 0.93, "ads_time": 1.01}, "Cloth tape and a pull loop: easier grabs, slightly bulkier."),
    a("stipplemag", "Stippled Mag", "magazine", 24, ALL, {"reload": 0.9, "recoil_h": 0.98, "move": 0.995}, "Hand-stippled sides for a sure grip on fast reloads."),
    a("hpmag", "Overpressure Mag", "magazine", 28, ["ar", "smg", "lmg", "pistol"], {"damage": 1.06, "mag_mult": 0.8, "recoil": 1.06}, "Hot-loaded follower: harder hits, fewer rounds."),
    a("quad", "Quad-Stack Mag", "magazine", 33, ["ar", "smg"], {"mag_mult": 2.4, "reload": 1.45, "move": 0.93, "ads_time": 1.1, "sprint_fire": 1.08}, "Huge capacity box mag."),
    a("slimext", "Slim Extended Mag", "magazine", 39, ALL, {"mag_mult": 1.3, "reload": 1.05, "move": 0.99}, "A few extra rounds without the bulk."),
    a("pulltab", "Pull-Tab Mag", "magazine", 44, ALL, {"reload": 0.86, "mag_mult": 0.93}, "Big pull tab on the base plate: fastest pulls, a couple fewer rounds."),
    a("smartmag", "Printer-Fed Mag", "magazine", 50, ALL, {"reserve": 1.5, "mag_mult": 1.2, "reload": 1.1, "ads_time": 1.03}, "Prints spare rounds: far more reserve ammo."),
    # ---------------- stocks
    a("stdstock", "Standard Stock", "stock", 1, ALL, {}, "Factory stock."),
    a("lightstock", "Skeleton Stock", "stock", 6, LONG, {"move": 1.04, "ads_time": 0.92, "recoil": 1.08}, "Move and aim faster."),
    a("heavystock", "Fixed Rifle Stock", "stock", 11, LONG, {"recoil": 0.85, "ads_time": 1.07, "move": 0.98}, "Less recoil, slower."),
    a("precision", "Precision Stock", "stock", 17, LONG, {"recoil": 0.82, "ads_spread": 0.9, "ads_time": 1.1, "move": 0.97}, "Adjustable cheek riser."),
    a("tactical", "Tactical Stock", "stock", 25, LONG, {"recoil": 0.92, "ads_time": 0.96, "sprint_fire": 1.03}, "Balanced all-rounder."),
    a("foldstock", "Folding Stock", "stock", 29, LONG, {"swap": 0.8, "sprint_fire": 0.9, "recoil": 1.06}, "Folds out of the way: fast swaps."),
    a("nostock", "No Stock", "stock", 35, LONG, {"move": 1.08, "ads_time": 0.82, "recoil": 1.35, "hip_spread": 0.9, "ads_spread": 1.2, "sprint_fire": 0.85}, "Stripped for speed."),
    a("mmstock", "Mag-Lev Stock", "stock", 46, LONG, {"recoil": 0.75, "move": 0.95, "ads_time": 1.1, "swap": 1.1}, "Magnetic buffer soaks recoil. Very heavy."),
    a("buffertube", "Bare Buffer Tube", "stock", 55, LONG, {"move": 1.06, "ads_time": 0.86, "recoil": 1.2, "sprint_fire": 0.88}, "Just the tube: almost as fast as no stock."),
    # ---------------- side rail (left side of the handguard)
    a("noside", "No Side Rail", "siderail", 1, ALL, {}, "Bare side rail."),
    a("peq", "PEQ Laser Box", "siderail", 4, LONG, {"hip_spread": 0.82, "ads_time": 1.02}, "IR/visible laser module: tighter hip fire."),
    a("sidelight", "Side Flashlight", "siderail", 9, LONG, {"hip_spread": 0.9, "ads_time": 0.98, "swap": 1.03}, "Offset light, slim and quick."),
    a("rangefinder", "Laser Rangefinder", "siderail", 16, LONG, {"ads_spread": 0.9, "rangefinder": True, "ads_time": 1.02}, "Shows target range while aiming."),
    a("holomarker", "Holo Target Marker", "siderail", 27, LONG, {"assist": 1.25, "ads_time": 1.03}, "Projects a lock-on halo: stronger aim assist."),
    a("strobe", "Strobe Module", "siderail", 33, LONG, {"hip_spread": 0.85, "swap": 0.95, "ads_time": 1.04}, "Blinding strobe for room clearing."),
    a("smartlink", "Smart-Link Module", "siderail", 41, LONG, {"assist": 1.35, "hip_spread": 0.85, "ads_spread": 0.9, "ads_time": 1.06, "move": 0.98}, "Neural fire-control: assist and accuracy, heavy."),
    a("thermalpip", "Thermal Piggyback", "siderail", 50, LONG, {"assist": 1.15, "ads_spread": 0.88, "ads_time": 1.08, "move": 0.98}, "Clip-on thermal: targets pop, slower aim."),
    a("recoilfield", "Recoil Field Emitter", "siderail", 62, LONG, {"recoil": 0.85, "hip_spread": 1.08, "ads_time": 1.05}, "Projected field damps recoil, scatters hip fire."),
    # ---------------- stock accessories
    a("nostockmod", "No Stock Accessory", "stockmod", 1, ALL, {}, "Bare stock."),
    a("recoilpad", "Recoil Pad", "stockmod", 3, LONG, {"recoil": 0.93, "ads_time": 1.01}, "Thick rubber butt pad."),
    a("cheekriser", "Cheek Riser", "stockmod", 8, LONG, {"ads_spread": 0.88, "ads_time": 1.03}, "Consistent cheek weld, steadier aim."),
    a("shellcuff", "Ammo Cuff", "stockmod", 13, LONG, {"reload": 0.9, "move": 0.99}, "Spare rounds on the stock: faster reloads."),
    a("slingswivel", "QD Sling Swivel", "stockmod", 18, LONG, {"swap": 0.85, "sprint_fire": 0.95}, "Quick-detach sling: faster swaps."),
    a("counterweight", "Battery Counterweight", "stockmod", 21, LONG, {"recoil": 0.88, "move": 0.98}, "Rear weight balances muzzle rise."),
    a("gyro", "Gyro Stabilizer", "stockmod", 38, LONG, {"recoil": 0.82, "ads_spread": 0.9, "ads_time": 1.07, "move": 0.98}, "Spinning gyro cancels recoil."),
    a("buttpack", "Battery Butt Pack", "stockmod", 52, LONG, {"rpm": 1.04, "assist": 1.1, "move": 0.97, "ads_time": 1.03}, "Powers the smart systems: faster cycling, more assist."),
    a("monopod", "Rear Monopod", "stockmod", 60, ["lmg", "dmr", "sniper"], {"ads_spread": 0.78, "recoil": 0.9, "ads_time": 1.08, "sprint_fire": 1.08}, "Rear leg for dead-steady aim."),
    # ---------------- handguards (Tarkov-style: the rail system around the barrel)
    a("stdhand", "Factory Handguard", "handguard", 1, ALL, {}, "Standard handguard."),
    a("mlok", "M-LOK Slim Rail", "handguard", 4, LONG, {"move": 1.02, "ads_time": 0.96, "recoil": 1.02}, "Slim and light: quicker handling."),
    a("quadrail", "Quad Rail", "handguard", 10, LONG, {"recoil": 0.95, "ads_time": 1.03, "move": 0.98}, "Heavy picatinny tube: steadier, slower."),
    a("carbonguard", "Carbon Fiber Guard", "handguard", 18, LONG, {"move": 1.03, "ads_time": 0.93, "recoil": 1.04}, "Featherweight weave: fastest handling."),
    a("shortguard", "Short CQB Handguard", "handguard", 23, LONG, {"ads_time": 0.92, "sprint_fire": 0.92, "recoil": 1.05, "hip_spread": 0.95}, "Cut down for close quarters."),
    a("heatsink", "Heat-Sink Handguard", "handguard", 26, LONG, {"rpm": 1.03, "hip_spread": 0.95, "move": 0.99}, "Glowing cooling fins dump barrel heat."),
    a("extguard", "Extended Free-Float", "handguard", 36, LONG, {"ads_spread": 0.85, "range": 1.05, "ads_time": 1.05, "move": 0.985}, "Long free-floated rail: very accurate, front heavy."),
    a("magguard", "Mag-Lev Stabilizer", "handguard", 39, LONG, {"recoil": 0.85, "ads_time": 1.06, "move": 0.98}, "Floating magnetic barrel damping."),
    a("coolant", "Liquid-Cooled Shroud", "handguard", 57, LONG, {"rpm": 1.08, "recoil": 1.04, "move": 0.96, "ads_time": 1.05}, "Coolant loop lets the gun run hot and fast. Heavy."),
    # ---------------- pistol grips
    a("stdgrip", "Factory Grip", "grip", 1, ALL, {}, "Standard pistol grip."),
    a("rubbergrip", "Rubberized Grip", "grip", 2, ALL, {"recoil": 0.96}, "Soft overmold soaks up recoil."),
    a("tapegrip", "Grip-Tape Wrap", "grip", 11, ALL, {"recoil": 0.97, "ads_time": 0.99, "sprint_fire": 1.02}, "Skate tape wrapped round the grip: cheap, grippy, a little bulky."),
    a("ergogrip", "Ergo Grip", "grip", 9, ALL, {"ads_time": 0.94, "recoil": 1.02}, "Contoured palm swell: faster aiming."),
    a("skelgrip", "Skeleton Grip", "grip", 15, ALL, {"move": 1.03, "ads_time": 0.92, "recoil": 1.04}, "Cut-out frame, very light."),
    a("checkgrip", "Checkered Grip", "grip", 20, ALL, {"recoil_h": 0.93, "ads_time": 1.01}, "Sharp diamond checkering locks the gun against side wander."),
    a("stipplegrip", "Stippled Battle Grip", "grip", 24, ALL, {"recoil": 0.92, "hip_spread": 0.95, "ads_time": 1.02}, "Aggressive texture, locked-in hold."),
    a("honeycomb", "Honeycomb Stipple Grip", "grip", 33, ALL, {"recoil_v": 0.95, "hip_spread": 0.97, "ads_time": 1.03}, "Hex-pattern stippling: steadier climb, a touch slower to aim."),
    a("vertgrip", "Vertical-Angle Grip", "grip", 30, ALL, {"sprint_fire": 0.88, "ads_time": 1.03}, "Upright grip: snaps up out of a sprint."),
    a("palmshelf", "Palm Shelf Grip", "grip", 37, ALL, {"ads_spread": 0.88, "ads_time": 1.04}, "Shelf locks your hand: steadier aim."),
    a("biogrip", "Bio-Sync Grip", "grip", 44, ALL, {"ads_time": 0.9, "recoil": 0.92, "reload": 0.95, "sprint_fire": 1.06, "swap": 1.05}, "Reads your pulse and steadies the gun. Slow to wake up."),
    a("servogrip", "Servo-Lock Grip", "grip", 64, ALL, {"recoil": 0.82, "sprint_fire": 1.1, "move": 0.97, "ads_time": 1.04}, "Servos lock your wrist: huge control, sluggish."),
    # ---------------- charging handles
    a("stdcharge", "Factory Charging Handle", "charging", 1, ALL, {}, "Standard charging handle."),
    a("extcharge", "Extended Latch", "charging", 6, LONG, {"reload": 0.94}, "Bigger latch, faster to grab."),
    a("ambicharge", "Ambi Charging Handle", "charging", 14, LONG, {"reload": 0.9, "ads_time": 0.98, "swap": 1.03}, "Latches both sides."),
    a("raptor", "Raptor Handle", "charging", 22, LONG, {"reload": 0.88, "move": 0.99}, "Wide ambidextrous wings."),
    a("lightbolt", "Lightweight Bolt Carrier", "charging", 26, LONG, {"rpm": 1.08, "recoil": 1.08, "ads_spread": 1.05}, "Light bolt: faster fire, bouncier."),
    a("gascharge", "Gas-Assist Charger", "charging", 33, LONG, {"rpm": 1.04, "reload": 0.92, "recoil": 1.04}, "Tuned gas system cycles faster."),
    a("heavybolt", "Heavy Buffer Bolt", "charging", 41, LONG, {"rpm": 0.9, "recoil": 0.85}, "Heavy bolt: slower, much smoother."),
    a("autocharge", "Auto-Cycle Servo", "charging", 47, LONG, {"reload": 0.82, "rpm": 1.03, "move": 0.98, "recoil": 1.03}, "Motorised bolt: chambers by itself."),
    a("quickcharge", "Quick-Strip Latch", "charging", 59, LONG, {"reload": 0.78, "swap": 0.9, "recoil": 1.05, "ads_time": 1.03}, "Strip-and-go latch for the fastest reloads."),
    # ---------------- triggers
    a("stdtrigger", "Factory Trigger", "trigger", 1, ALL, {}, "Standard trigger pull."),
    a("lighttrigger", "Light Trigger", "trigger", 5, ALL, {"rpm": 1.04, "hip_spread": 1.02}, "Lighter pull: slightly faster fire."),
    a("flattrigger", "Flat-Face Trigger", "trigger", 12, ALL, {"ads_spread": 0.92, "recoil": 0.97, "rpm": 0.98}, "Straight-back pull, cleaner shots."),
    a("hairtrigger", "Hair Trigger", "trigger", 19, ALL, {"rpm": 1.09, "hip_spread": 1.08, "ads_spread": 1.05}, "Hair-light break: faster, twitchier."),
    a("matchtrigger", "Two-Stage Match", "trigger", 25, ALL, {"ads_spread": 0.85, "headshot": 1.05, "rpm": 0.95}, "Crisp second stage for precise headshots."),
    a("binary", "Binary Trigger", "trigger", 31, ["dmr", "pistol", "shotgun", "sniper"], {"rpm": 1.3, "recoil": 1.12, "ads_spread": 1.1}, "Fires on pull and release."),
    a("governor", "Burst Governor", "trigger", 43, ALL, {"recoil": 0.8, "rpm": 0.85}, "Caps the cyclic rate for control."),
    a("smarttrigger", "Smart Trigger", "trigger", 45, ALL, {"ads_spread": 0.82, "hip_spread": 0.9, "rpm": 0.94}, "Fire-control chip times each shot."),
    a("overclock", "Overclock Sear", "trigger", 65, ALL, {"rpm": 1.18, "recoil": 1.15, "hip_spread": 1.12, "reload": 1.05}, "Illegal sear mod: blistering fire rate, wild recoil."),
    # ---------------- ammo
    a("fmj", "FMJ", "ammo", 1, ALL, {}, "Standard ball ammo."),
    a("hollow", "Hollow Point", "ammo", 6, ["ar", "smg", "lmg", "dmr", "pistol", "shotgun"], {"damage": 1.1, "min_damage": 0.9, "max_range": 0.85}, "More damage up close, falls off fast."),
    a("slug", "Slug Rounds", "ammo", 10, ["shotgun"], {"set_pellets": 1, "damage": 5.0, "min_damage": 6.0, "range": 3.5, "max_range": 3.0, "hip_spread": 0.5, "ads_spread": 0.1, "recoil": 1.15}, "Single heavy slug."),
    a("subsonic", "Subsonic", "ammo", 13, ALL, {"range": 0.9, "min_damage": 0.95, "recoil": 0.9}, "Softer recoil, pairs with suppressors."),
    a("ap", "Armor Piercing", "ammo", 16, ALL, {"min_damage": 1.25, "damage": 1.02, "recoil": 1.05, "reserve": 0.85}, "Keeps damage at range."),
    a("flechette", "Flechette Shells", "ammo", 22, ["shotgun"], {"range": 1.4, "max_range": 1.4, "damage": 0.82}, "Darts carry further but hit softer."),
    a("plusp", "+P+ Overpressure", "ammo", 23, ["ar", "smg", "lmg", "dmr", "pistol", "sniper"], {"damage": 1.12, "min_damage": 1.05, "recoil": 1.15}, "Hot loads: much harder hits, harder kick."),
    a("incendiary", "Incendiary", "ammo", 29, ALL, {"damage": 1.06, "min_damage": 1.1, "recoil": 1.05, "reserve": 0.8}, "Burning rounds, fewer spares."),
    a("frangible", "Frangible", "ammo", 34, ["ar", "smg", "pistol", "shotgun"], {"damage": 1.15, "min_damage": 0.7, "headshot": 0.9}, "Shatters on impact: brutal close, weak far."),
    a("matchammo", "Match Grade", "ammo", 37, ALL, {"hip_spread": 0.9, "ads_spread": 0.7, "range": 1.1, "reserve": 0.8}, "Precision loads, fewer spares."),
    a("dragon", "Dragon's Breath", "ammo", 40, ["shotgun"], {"damage": 1.1, "range": 0.7, "max_range": 0.7, "hip_spread": 1.1}, "Fire shells: scorching up close, short reach."),
    a("headhunter", "Hydra-Shock HS", "ammo", 49, ALL, {"headshot": 1.25, "damage": 0.92}, "Rewards headshots, punishes body shots."),
    a("tungsten", "Tungsten Core", "ammo", 63, ALL, {"min_damage": 1.35, "range": 1.15, "damage": 0.96, "reserve": 0.7, "recoil": 1.08}, "Dense core: barely loses damage at range. Rare."),
    # ---------------- gun-specific parts (only fit the gun(s) they were made for)
    dict(a("an94_hyper3", "Hyperburst-3 Sear", "trigger", 12, ALL, {"hyper": 3, "recoil": 1.08, "ads_spread": 1.05}, "AN-94 only. Three rounds per pull at hyperburst speed instead of two. Kicks a bit harder."), guns=["an94"]),
    dict(a("an94_casket", "60-Rd Casket Mag", "magazine", 18, ALL, {"mag_mult": 2.0, "reload": 1.3, "move": 0.96, "ads_time": 1.08}, "AN-94 only. A fat quad-column casket: double capacity, heavy."), guns=["an94"]),
    dict(a("val_bare", "Unsuppressed Barrel", "barrel", 10, ALL, {"unsuppress": True, "damage": 1.1, "min_damage": 1.1, "range": 1.25, "max_range": 1.2, "recoil": 1.12, "ads_time": 0.94}, "AS Val and VSS. Pulls the integral can: loud, but harder hitting and longer reach."), guns=["asval", "vss"]),
    dict(a("vss_20", "20-Rd Val Mag", "magazine", 8, ALL, {"mag_mult": 2.0, "reload": 1.1, "ads_time": 1.03}, "VSS only. Borrows the Val's 20-round mag."), guns=["vss"]),
    dict(a("bizon_helix", "Twin-Helix 96 Mag", "magazine", 12, ALL, {"mag_mult": 1.5, "reload": 1.2, "ads_time": 1.06, "move": 0.97}, "Bizon only. A longer helical drum: 96 rounds before you reload."), guns=["bizon"]),
    dict(a("mac10_wire", "Extended Wire Stock", "stock", 8, ALL, {"recoil": 0.75, "hip_spread": 0.92, "ads_time": 1.08, "move": 0.98}, "MAC-10 only. Pull the wire stock all the way out and actually tame it."), guns=["mac10"]),
    dict(a("pkm_200", "200-Rd Belt Box", "magazine", 14, ALL, {"mag_mult": 2.0, "reload": 1.35, "move": 0.94, "ads_time": 1.06}, "PKM only. Double belt box: 200 rounds of suppression."), guns=["pkm"]),
    dict(a("mg3_bolt", "Heavy Bolt 900", "charging", 10, ALL, {"rpm": 0.75, "recoil": 0.72, "hip_spread": 0.85}, "MG3 only. The heavy bolt slows it to 900 rpm and makes it far easier to hold."), guns=["mg3"]),
    dict(a("ultimax_twin", "Twin Drum", "magazine", 12, ALL, {"mag_mult": 1.5, "reload": 1.25, "move": 0.96}, "Ultimax only. A second drum coupled on: 150 rounds."), guns=["ultimax"]),
    dict(a("fal_para", "Para Folding Stock", "stock", 8, ALL, {"move": 1.05, "ads_time": 0.88, "swap": 0.85, "recoil": 1.1}, "FAL only. The paratrooper skeleton stock: fast and light, kicks harder."), guns=["fal"]),
    dict(a("mk12_spr", "SPR Match Barrel", "barrel", 10, ALL, {"ads_spread": 0.5, "range": 1.25, "max_range": 1.2, "rpm": 0.9, "ads_time": 1.04}, "Mk 12 only. Stainless fluted match barrel: pinpoint and long-reaching."), guns=["mk12"]),
    dict(a("int_408", ".408 Overbore Rounds", "ammo", 12, ALL, {"damage": 1.15, "min_damage": 1.15, "max_range": 1.3, "recoil": 1.2, "reload": 1.1}, "Intervention only. Hand-loaded hot .408: nothing gets back up."), guns=["intervention"]),
    dict(a("wa2000_mass", "Counter-Mass Stock", "stock", 10, ALL, {"recoil": 0.72, "ads_time": 1.1, "move": 0.97}, "WA2000 only. A steel counter-mass under the stock soaks the kick."), guns=["wa2000"]),
    # ---------------- finishes (earned through weapon challenges, not bought)
    a("fin_black", "Black", "finish", 1, ALL, {"color": "#232427"}, "Default finish."),
    dict(id="fin_tan", name="Desert Tan", slot="finish", unlock=3, classes=ALL, mods={"color": "#8a7550"}, desc="Challenge: Marksman. Get 10 kills from 50 m or more.", price=0, challenge="longshot"),
    dict(id="fin_olive", name="Olive Drab", slot="finish", unlock=5, classes=ALL, mods={"color": "#4c5a3a"}, desc="Challenge: Headhunter. Get 15 headshot kills.", price=0, challenge="headshot"),
    dict(id="fin_urban", name="Urban Grey", slot="finish", unlock=8, classes=ALL, mods={"color": "#6f747a"}, desc="Challenge: Sky Hunter. Get 5 kills while flying on your jetpack.", price=0, challenge="jetkill"),
    dict(id="fin_woodland", name="Woodland", slot="finish", unlock=11, classes=ALL, mods={"color": "#5d6a3e"}, desc="Challenge: Wall Runner. Get 3 kills while wall running.", price=0, challenge="wallkill"),
    dict(id="fin_arctic", name="Arctic White", slot="finish", unlock=14, classes=ALL, mods={"color": "#d5d9dc"}, desc="Challenge: Close Quarters. Get 15 kills within 8 m.", price=0, challenge="cqb"),
    dict(id="fin_crimson", name="Crimson", slot="finish", unlock=17, classes=ALL, mods={"color": "#7a1f1f"}, desc="Challenge: Hip Shooter. Get 15 kills without aiming down sights.", price=0, challenge="hipfire"),
    dict(id="fin_carbon", name="Carbon", slot="finish", unlock=20, classes=ALL, mods={"color": "#2e3238"}, desc="Challenge: Double Down. Get 5 double kills (2 kills within 3 s).", price=0, challenge="double"),
    dict(id="fin_cobalt", name="Cobalt", slot="finish", unlock=24, classes=ALL, mods={"color": "#2a4a7a"}, desc="Challenge: Death From Above. Get 5 kills on enemies at least 6 m below you.", price=0, challenge="above"),
    dict(id="fin_damascus", name="Damascus Steel", slot="finish", unlock=28, classes=ALL, mods={"color": "#8d9298"}, desc="Challenge: Anti-Air. Get 5 kills on enemies in mid-air.", price=0, challenge="antiair"),
    dict(id="fin_obsidian", name="Obsidian", slot="finish", unlock=32, classes=ALL, mods={"color": "#0d0d10"}, desc="Challenge: Clutch. Get 5 kills with less than 35 health.", price=0, challenge="clutch"),
    dict(id="fin_gold", name="Gold Mastery", slot="finish", unlock=1, classes=ALL, mods={"color": "#d4ab4a"}, desc="Complete every weapon challenge for this gun.", price=0, challenge="all"),
]

BOT_NAMES = """Ace Viper Ghost Reaper Hawk Bishop Rook Raven Wolf Cobra Falcon Mako Dagger Saber Hammer Anvil Blaze Frost Stone
Echo Nomad Ranger Spartan Titan Havoc Jester Maverick Phoenix Razor Shadow Sniper Spectre Talon Thunder Tracer Vandal Warden
Zulu Bravo Delta Kilo Oscar Sierra Tango Victor Yankee Hotel Juliet Lima Mike Papa Quebec Romeo Whiskey X-Ray Gunner Brick
Chief Dutch Fang Grit Hex Ironside Jinx Kodiak Lynx Moose Nails Outlaw Patch Quill Rebel Scout Tank Ugly Vortex Wraith Yeti
Zero Atlas Banshee Cutter Drifter Ember Flint Gator Hollow Icarus Jackal Knox Lancer Mantis Nova Onyx Pike Quake Rogue Sledge
Torch Union Vex Wasp Axel Bandit Crow Diesel Edge Fury Gauge Husk Ivory Jolt Kestrel Locust Mongrel Night Orbit""".split()

CHALLENGES = [dict(id=c[0], name=c[1], desc=c[2].format(g=c[3]), goal=c[3], level=c[4], finish=c[5]) for c in [('longshot', 'Marksman', 'Get {g} kills from 50 m or more', 40, 3, 'fin_tan', 'Desert Tan', '#8a7550'), ('headshot', 'Headhunter', 'Get {g} headshot kills', 60, 5, 'fin_olive', 'Olive Drab', '#4c5a3a'), ('jetkill', 'Sky Hunter', 'Get {g} kills while flying on your jetpack', 20, 8, 'fin_urban', 'Urban Grey', '#6f747a'), ('wallkill', 'Wall Runner', 'Get {g} kills while wall running', 12, 11, 'fin_woodland', 'Woodland', '#5d6a3e'), ('cqb', 'Close Quarters', 'Get {g} kills within 8 m', 60, 14, 'fin_arctic', 'Arctic White', '#d5d9dc'), ('hipfire', 'Hip Shooter', 'Get {g} kills without aiming down sights', 60, 17, 'fin_crimson', 'Crimson', '#7a1f1f'), ('double', 'Double Down', 'Get {g} double kills (2 kills within 3 s)', 20, 20, 'fin_carbon', 'Carbon', '#2e3238'), ('above', 'Death From Above', 'Get {g} kills on enemies at least 6 m below you', 20, 24, 'fin_cobalt', 'Cobalt', '#2a4a7a'), ('antiair', 'Anti-Air', 'Get {g} kills on enemies in mid-air', 20, 28, 'fin_damascus', 'Damascus Steel', '#8d9298'), ('clutch', 'Clutch', 'Get {g} kills with less than 35 health', 20, 32, 'fin_obsidian', 'Obsidian', '#0d0d10')]]
for _w in WEAPONS:
    _w["desc"] = DESCS.get(_w["id"], ""); _w["category"] = CATS[_w["cls"]]
for _a in ATTACHMENTS:
    if _a["id"] in RECOIL_SPLIT:
        _a["mods"].pop("recoil", None)
        rv, rh = RECOIL_SPLIT[_a["id"]]
        if abs(rv - 1.0) > 1e-6: _a["mods"]["recoil_v"] = rv
        if abs(rh - 1.0) > 1e-6: _a["mods"]["recoil_h"] = rh
DATA = dict(version=3, categories=["ar", "smg", "lmg", "shotgun", "dmr", "sniper", "pistol"], category_names=CATS, weapons=WEAPONS, attachments=ATTACHMENTS, challenges=CHALLENGES, bot_names=BOT_NAMES)

os.makedirs(os.path.join(PROJ, "scripts"), exist_ok=True)
with open(os.path.join(PROJ, "scripts", "game_data.gd"), "w") as f:
    f.write("# Built-in default game data. Generated - edit the data pack's data/game_data.json to override.\n")
    f.write("extends RefCounted\n\nconst DATA = ")
    f.write(json.dumps(DATA, indent=1))
    f.write("\n")

os.makedirs(os.path.join(PACK, "data"), exist_ok=True)
with open(os.path.join(PACK, "data", "game_data.json"), "w") as f:
    json.dump(DATA, f, indent=1)
print("weapons", len(WEAPONS), "attachments", len(ATTACHMENTS), "names", len(BOT_NAMES))
