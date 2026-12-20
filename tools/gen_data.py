#!/usr/bin/env python3
"""Generates the weapon/attachment data for Concrete Front.
Writes: project/scripts/game_data.gd (built-in defaults) and pack/data/game_data.json (editable copy)."""
import json, os, sys

PROJ = sys.argv[1]
PACK = sys.argv[2]

PRI_SLOTS = ["optic", "muzzle", "barrel", "underbarrel", "magazine", "stock", "finish"]
SEC_SLOTS = ["optic", "muzzle", "magazine", "finish"]

def w(id, name, slot, cls, unlock, damage, min_damage, rng, max_range, rpm, auto, mag, reserve, reload,
      hip, ads, recoil, ads_time, move, zoom, sound, pellets=1, headshot=1.5):
    return dict(id=id, name=name, slot=slot, cls=cls, unlock=unlock, damage=damage, min_damage=min_damage,
                range=rng, max_range=max_range, rpm=rpm, auto=auto, mag=mag, reserve=reserve, reload=reload,
                hip_spread=hip, ads_spread=ads, recoil=recoil, ads_time=ads_time, move=move, zoom=zoom,
                pellets=pellets, headshot=headshot, sound=sound,
                slots=PRI_SLOTS if slot == "primary" else SEC_SLOTS)

WEAPONS = [
    w("m4", "M4 Carbine", "primary", "ar", 1, 28, 20, 40, 85, 780, True, 30, 4, 2.1, 4.0, 0.25, 0.9, 0.22, 0.95, 1.25, "ar_shot"),
    w("vector", "Vector SMG", "primary", "smg", 1, 22, 14, 18, 45, 1050, True, 25, 5, 1.8, 3.0, 0.45, 0.65, 0.16, 1.03, 1.15, "smg_shot"),
    w("m870", "M870 Shotgun", "primary", "shotgun", 5, 16, 4, 7, 22, 75, False, 6, 5, 2.8, 5.5, 3.8, 3.0, 0.20, 0.98, 1.10, "shotgun_shot", pellets=8, headshot=1.2),
    w("ak74", "AK-74", "primary", "ar", 7, 32, 23, 45, 90, 650, True, 30, 4, 2.4, 4.2, 0.30, 1.25, 0.25, 0.93, 1.25, "ak_shot"),
    w("rpk", "RPK Light MG", "primary", "lmg", 11, 30, 22, 50, 100, 700, True, 75, 2, 4.6, 5.5, 0.35, 1.05, 0.38, 0.86, 1.30, "lmg_shot"),
    w("mp5", "MP5 SMG", "primary", "smg", 13, 24, 16, 22, 50, 820, True, 30, 5, 2.0, 2.8, 0.35, 0.55, 0.17, 1.02, 1.15, "smg_shot"),
    w("m14", "M14 EBR", "primary", "dmr", 15, 52, 40, 70, 140, 330, False, 20, 3, 2.6, 5.0, 0.10, 2.0, 0.30, 0.92, 1.60, "dmr_shot", headshot=1.75),
    w("scarh", "SCAR-H", "primary", "ar", 18, 38, 28, 50, 100, 560, True, 20, 5, 2.3, 4.5, 0.28, 1.5, 0.26, 0.92, 1.25, "dmr_shot"),
    w("l115", "L115 Sniper", "primary", "sniper", 21, 105, 90, 120, 250, 45, False, 5, 5, 3.2, 9.0, 0.0, 4.5, 0.40, 0.88, 3.5, "sniper_shot", headshot=2.0),
    w("p90", "P90", "primary", "smg", 25, 20, 15, 20, 45, 950, True, 50, 3, 2.9, 3.2, 0.40, 0.50, 0.20, 1.00, 1.15, "smg_shot"),
    w("aa12", "AA-12 Auto Shotgun", "primary", "shotgun", 28, 13, 3, 8, 20, 300, True, 8, 4, 3.0, 6.0, 4.5, 2.0, 0.24, 0.95, 1.10, "shotgun_shot", pellets=7, headshot=1.2),
    w("m1911", "M1911", "secondary", "pistol", 1, 34, 22, 14, 40, 450, False, 8, 5, 1.5, 2.6, 0.35, 1.4, 0.12, 1.07, 1.10, "pistol_shot"),
    w("glock18", "Glock 18", "secondary", "pistol", 3, 19, 13, 10, 30, 1100, True, 19, 4, 1.6, 3.2, 0.70, 0.80, 0.12, 1.07, 1.10, "pistol_shot"),
    w("deagle", "Desert Eagle", "secondary", "pistol", 9, 58, 35, 22, 55, 220, False, 7, 5, 1.9, 3.5, 0.30, 3.2, 0.15, 1.04, 1.15, "magnum_shot", headshot=1.6),
]

ALL = ["all"]
LONG = ["ar", "smg", "lmg", "dmr", "shotgun", "sniper"]

def a(id, name, slot, unlock, classes, mods, desc):
    return dict(id=id, name=name, slot=slot, unlock=unlock, classes=classes, mods=mods, desc=desc)

ATTACHMENTS = [
    a("iron", "Factory Sights", "optic", 1, ALL, {}, "Standard sights."),
    a("reddot", "Red Dot", "optic", 2, ["ar", "smg", "lmg", "dmr", "shotgun", "pistol"], {"zoom": 1.35}, "Clean dot, light zoom."),
    a("holo", "Holo Sight", "optic", 4, ["ar", "smg", "lmg", "dmr", "shotgun"], {"zoom": 1.45, "ads_time": 1.03}, "Wide window, quick target pickup."),
    a("scope4", "4x Scope", "optic", 3, ["dmr", "sniper"], {"zoom": 4.0, "ads_time": 1.12}, "Long range magnified optic."),
    a("acog", "3x ACOG", "optic", 7, ["ar", "smg", "lmg", "dmr"], {"zoom": 2.5, "ads_time": 1.12, "move": 0.99}, "Mid-range magnification."),
    a("scope8", "8x Scope", "optic", 8, ["sniper"], {"zoom": 7.0, "ads_time": 1.2}, "Extreme magnification."),

    a("nomuzzle", "No Muzzle", "muzzle", 1, ALL, {}, "Bare muzzle."),
    a("comp", "Compensator", "muzzle", 3, ["ar", "smg", "lmg", "dmr", "sniper", "pistol"], {"recoil": 0.85, "hip_spread": 1.05}, "Less recoil."),
    a("choke", "Full Choke", "muzzle", 4, ["shotgun"], {"hip_spread": 0.7, "ads_spread": 0.7, "range": 1.2}, "Tighter pellet spread."),
    a("suppressor", "Suppressor", "muzzle", 6, ALL, {"suppressed": True, "range": 0.85, "max_range": 0.9, "recoil": 0.94}, "Hidden from radar, bots hear you less."),
    a("brake", "Muzzle Brake", "muzzle", 10, ["ar", "lmg", "dmr", "sniper"], {"recoil": 0.78, "ads_time": 1.04}, "Big recoil reduction."),

    a("stockbarrel", "Standard Barrel", "barrel", 1, ALL, {}, "Factory barrel."),
    a("longbarrel", "Long Barrel", "barrel", 4, LONG, {"range": 1.25, "max_range": 1.2, "ads_time": 1.08, "move": 0.98, "hip_spread": 0.95}, "More range, slower handling."),
    a("shortbarrel", "Short Barrel", "barrel", 8, LONG, {"range": 0.85, "max_range": 0.9, "ads_time": 0.86, "move": 1.03, "hip_spread": 0.85}, "Fast handling, less range."),
    a("heavybarrel", "Heavy Barrel", "barrel", 12, ["ar", "lmg", "dmr", "sniper"], {"damage": 1.08, "min_damage": 1.08, "ads_time": 1.1, "move": 0.96, "recoil": 0.95}, "More damage, heavy."),

    a("nounder", "No Underbarrel", "underbarrel", 1, ALL, {}, "Nothing mounted."),
    a("vgrip", "Vertical Grip", "underbarrel", 2, LONG, {"recoil": 0.87}, "Steadier sustained fire."),
    a("agrip", "Angled Grip", "underbarrel", 5, LONG, {"ads_time": 0.9, "recoil": 0.95}, "Faster aim down sights."),
    a("laser", "Tactical Laser", "underbarrel", 9, LONG, {"hip_spread": 0.65}, "Tighter hip fire."),
    a("bipod", "Bipod", "underbarrel", 13, ["lmg", "dmr", "sniper"], {"recoil": 0.78, "ads_time": 1.06, "move": 0.96}, "Heavy recoil control."),

    a("stdmag", "Standard Mag", "magazine", 1, ALL, {}, "Factory magazine."),
    a("extmag", "Extended Mag", "magazine", 5, ALL, {"mag_mult": 1.5, "reload": 1.15, "ads_time": 1.04}, "+50% capacity."),
    a("fastmag", "Fast Mag", "magazine", 10, ALL, {"reload": 0.7}, "30% faster reloads."),
    a("drum", "Drum Mag", "magazine", 14, ["ar", "smg", "lmg"], {"mag_mult": 2.0, "reload": 1.35, "move": 0.95, "ads_time": 1.08}, "Double capacity, heavy."),

    a("stdstock", "Standard Stock", "stock", 1, ALL, {}, "Factory stock."),
    a("lightstock", "Light Stock", "stock", 6, LONG, {"move": 1.04, "ads_time": 0.92, "recoil": 1.08}, "Move and aim faster."),
    a("heavystock", "Heavy Stock", "stock", 11, LONG, {"recoil": 0.85, "ads_time": 1.07, "move": 0.98}, "Less recoil, slower."),

    a("fin_black", "Black Finish", "finish", 1, ALL, {"color": "#232427"}, "Default finish."),
    a("fin_tan", "Desert Tan", "finish", 5, ALL, {"color": "#8a7550"}, "Gun finish."),
    a("fin_olive", "Olive Drab", "finish", 8, ALL, {"color": "#4c5a3a"}, "Gun finish."),
    a("fin_urban", "Urban Grey", "finish", 12, ALL, {"color": "#6f747a"}, "Gun finish."),
    a("fin_gold", "Gold Mastery", "finish", 15, ALL, {"color": "#d4ab4a"}, "Max level reward."),
]

BOT_NAMES = """Ace Viper Ghost Reaper Hawk Bishop Rook Raven Wolf Cobra Falcon Mako Dagger Saber Hammer Anvil Blaze Frost Stone
Echo Nomad Ranger Spartan Titan Havoc Jester Maverick Phoenix Razor Shadow Sniper Spectre Talon Thunder Tracer Vandal Warden
Zulu Bravo Delta Kilo Oscar Sierra Tango Victor Yankee Hotel Juliet Lima Mike Papa Quebec Romeo Whiskey X-Ray Gunner Brick
Chief Dutch Fang Grit Hex Ironside Jinx Kodiak Lynx Moose Nails Outlaw Patch Quill Rebel Scout Tank Ugly Vortex Wraith Yeti
Zero Atlas Banshee Cutter Drifter Ember Flint Gator Hollow Icarus Jackal Knox Lancer Mantis Nova Onyx Pike Quake Rogue Sledge
Torch Union Vex Wasp Axel Bandit Crow Diesel Edge Fury Gauge Husk Ivory Jolt Kestrel Locust Mongrel Night Orbit""".split()

DATA = dict(version=1, weapons=WEAPONS, attachments=ATTACHMENTS, bot_names=BOT_NAMES)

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
