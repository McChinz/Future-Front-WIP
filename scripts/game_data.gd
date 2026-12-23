# Built-in default game data. Generated - edit the data pack's data/game_data.json to override.
extends RefCounted

const DATA = {
 "version": 3,
 "categories": [
  "ar",
  "smg",
  "lmg",
  "shotgun",
  "dmr",
  "sniper",
  "pistol"
 ],
 "category_names": {
  "ar": "Assault Rifles",
  "smg": "SMGs",
  "lmg": "LMGs",
  "shotgun": "Shotguns",
  "dmr": "Marksman Rifles",
  "sniper": "Sniper Rifles",
  "pistol": "Pistols"
 },
 "weapons": [
  {
   "id": "m4",
   "name": "M4 Carbine",
   "slot": "primary",
   "cls": "ar",
   "unlock": 1,
   "damage": 28,
   "min_damage": 20,
   "range": 40,
   "max_range": 85,
   "rpm": 780,
   "auto": true,
   "mag": 30,
   "reserve": 4,
   "reload": 2.1,
   "hip_spread": 4.0,
   "ads_spread": 0.25,
   "recoil": 0.9,
   "ads_time": 0.22,
   "move": 0.95,
   "zoom": 1.25,
   "recoil_v": 0.9,
   "recoil_h": 0.315,
   "pellets": 1,
   "headshot": 1.5,
   "sound": "ar_shot",
   "slots": [
    "optic",
    "muzzle",
    "barrel",
    "handguard",
    "underbarrel",
    "siderail",
    "magazine",
    "grip",
    "stock",
    "stockmod",
    "charging",
    "trigger",
    "ammo"
   ],
   "desc": "The M4 Carbine's versatility makes it a force to be reckoned with. Light, accurate and endlessly customizable.",
   "category": "Assault Rifles"
  },
  {
   "id": "vector",
   "name": "Vector SMG",
   "slot": "primary",
   "cls": "smg",
   "unlock": 1,
   "damage": 22,
   "min_damage": 14,
   "range": 18,
   "max_range": 45,
   "rpm": 1050,
   "auto": true,
   "mag": 25,
   "reserve": 5,
   "reload": 1.8,
   "hip_spread": 3.0,
   "ads_spread": 0.45,
   "recoil": 0.65,
   "ads_time": 0.16,
   "move": 1.03,
   "zoom": 1.15,
   "recoil_v": 0.65,
   "recoil_h": 0.358,
   "pellets": 1,
   "headshot": 1.5,
   "sound": "smg_shot",
   "slots": [
    "optic",
    "muzzle",
    "barrel",
    "handguard",
    "underbarrel",
    "siderail",
    "magazine",
    "grip",
    "stock",
    "stockmod",
    "charging",
    "trigger",
    "ammo"
   ],
   "desc": "Its delayed-blowback system tames recoil, so it can lay down a blistering rate of fire up close.",
   "category": "SMGs"
  },
  {
   "id": "m870",
   "name": "M870 Shotgun",
   "slot": "primary",
   "cls": "shotgun",
   "unlock": 1,
   "damage": 16,
   "min_damage": 4,
   "range": 7,
   "max_range": 22,
   "rpm": 75,
   "auto": false,
   "mag": 6,
   "reserve": 5,
   "reload": 2.8,
   "hip_spread": 5.5,
   "ads_spread": 3.8,
   "recoil": 3.0,
   "ads_time": 0.2,
   "move": 0.98,
   "zoom": 1.1,
   "recoil_v": 3.0,
   "recoil_h": 0.9,
   "pellets": 8,
   "headshot": 1.2,
   "sound": "shotgun_shot",
   "slots": [
    "optic",
    "muzzle",
    "barrel",
    "handguard",
    "underbarrel",
    "siderail",
    "magazine",
    "grip",
    "stock",
    "stockmod",
    "charging",
    "trigger",
    "ammo"
   ],
   "desc": "A pump-action workhorse. Devastating inside ten meters.",
   "category": "Shotguns"
  },
  {
   "id": "ak74",
   "name": "AK-74",
   "slot": "primary",
   "cls": "ar",
   "unlock": 20,
   "damage": 32,
   "min_damage": 23,
   "range": 45,
   "max_range": 90,
   "rpm": 650,
   "auto": true,
   "mag": 30,
   "reserve": 4,
   "reload": 2.4,
   "hip_spread": 4.2,
   "ads_spread": 0.3,
   "recoil": 1.25,
   "ads_time": 0.25,
   "move": 0.93,
   "zoom": 1.25,
   "recoil_v": 1.25,
   "recoil_h": 0.75,
   "pellets": 1,
   "headshot": 1.5,
   "sound": "ak_shot",
   "slots": [
    "optic",
    "muzzle",
    "barrel",
    "handguard",
    "underbarrel",
    "siderail",
    "magazine",
    "grip",
    "stock",
    "stockmod",
    "charging",
    "trigger",
    "ammo"
   ],
   "desc": "A rugged 5.45 mm rifle with punchy damage and a sharp recoil kick.",
   "category": "Assault Rifles"
  },
  {
   "id": "rpk",
   "name": "RPK Light MG",
   "slot": "primary",
   "cls": "lmg",
   "unlock": 1,
   "damage": 30,
   "min_damage": 22,
   "range": 50,
   "max_range": 100,
   "rpm": 700,
   "auto": true,
   "mag": 75,
   "reserve": 2,
   "reload": 4.6,
   "hip_spread": 5.5,
   "ads_spread": 0.35,
   "recoil": 1.05,
   "ads_time": 0.38,
   "move": 0.86,
   "zoom": 1.3,
   "recoil_v": 1.05,
   "recoil_h": 0.525,
   "pellets": 1,
   "headshot": 1.5,
   "sound": "lmg_shot",
   "slots": [
    "optic",
    "muzzle",
    "barrel",
    "handguard",
    "underbarrel",
    "siderail",
    "magazine",
    "grip",
    "stock",
    "stockmod",
    "charging",
    "trigger",
    "ammo"
   ],
   "desc": "Its long, heavy barrel and big magazine let you keep up the pressure.",
   "category": "LMGs"
  },
  {
   "id": "mp5",
   "name": "MP5 SMG",
   "slot": "primary",
   "cls": "smg",
   "unlock": 25,
   "damage": 24,
   "min_damage": 16,
   "range": 22,
   "max_range": 50,
   "rpm": 820,
   "auto": true,
   "mag": 30,
   "reserve": 5,
   "reload": 2.0,
   "hip_spread": 2.8,
   "ads_spread": 0.35,
   "recoil": 0.55,
   "ads_time": 0.17,
   "move": 1.02,
   "zoom": 1.15,
   "recoil_v": 0.55,
   "recoil_h": 0.193,
   "pellets": 1,
   "headshot": 1.5,
   "sound": "smg_shot",
   "slots": [
    "optic",
    "muzzle",
    "barrel",
    "handguard",
    "underbarrel",
    "siderail",
    "magazine",
    "grip",
    "stock",
    "stockmod",
    "charging",
    "trigger",
    "ammo"
   ],
   "desc": "The classic close-quarters SMG: smooth, controllable and accurate.",
   "category": "SMGs"
  },
  {
   "id": "m14",
   "name": "M14 EBR",
   "slot": "primary",
   "cls": "dmr",
   "unlock": 1,
   "damage": 52,
   "min_damage": 40,
   "range": 70,
   "max_range": 140,
   "rpm": 330,
   "auto": false,
   "mag": 20,
   "reserve": 3,
   "reload": 2.6,
   "hip_spread": 5.0,
   "ads_spread": 0.1,
   "recoil": 2.0,
   "ads_time": 0.3,
   "move": 0.92,
   "zoom": 1.6,
   "recoil_v": 2.0,
   "recoil_h": 0.6,
   "pellets": 1,
   "headshot": 1.75,
   "sound": "dmr_shot",
   "slots": [
    "optic",
    "muzzle",
    "barrel",
    "handguard",
    "underbarrel",
    "siderail",
    "magazine",
    "grip",
    "stock",
    "stockmod",
    "charging",
    "trigger",
    "ammo"
   ],
   "desc": "A semi-auto battle rifle in a modern chassis that hits hard at range.",
   "category": "Marksman Rifles"
  },
  {
   "id": "scarh",
   "name": "SCAR-H",
   "slot": "primary",
   "cls": "ar",
   "unlock": 57,
   "damage": 38,
   "min_damage": 28,
   "range": 50,
   "max_range": 100,
   "rpm": 560,
   "auto": true,
   "mag": 20,
   "reserve": 5,
   "reload": 2.3,
   "hip_spread": 4.5,
   "ads_spread": 0.28,
   "recoil": 1.5,
   "ads_time": 0.26,
   "move": 0.92,
   "zoom": 1.25,
   "recoil_v": 1.5,
   "recoil_h": 0.675,
   "pellets": 1,
   "headshot": 1.5,
   "sound": "dmr_shot",
   "slots": [
    "optic",
    "muzzle",
    "barrel",
    "handguard",
    "underbarrel",
    "siderail",
    "magazine",
    "grip",
    "stock",
    "stockmod",
    "charging",
    "trigger",
    "ammo"
   ],
   "desc": "A 7.62 mm battle rifle with heavy damage per shot and a modular monolithic rail.",
   "category": "Assault Rifles"
  },
  {
   "id": "l115",
   "name": "L115 Sniper",
   "slot": "primary",
   "cls": "sniper",
   "unlock": 1,
   "damage": 105,
   "min_damage": 90,
   "range": 120,
   "max_range": 250,
   "rpm": 45,
   "auto": false,
   "mag": 5,
   "reserve": 5,
   "reload": 3.2,
   "hip_spread": 9.0,
   "ads_spread": 0.0,
   "recoil": 4.5,
   "ads_time": 0.4,
   "move": 0.88,
   "zoom": 3.5,
   "recoil_v": 4.5,
   "recoil_h": 0.675,
   "pellets": 1,
   "headshot": 2.0,
   "sound": "sniper_shot",
   "slots": [
    "optic",
    "muzzle",
    "barrel",
    "handguard",
    "underbarrel",
    "siderail",
    "magazine",
    "grip",
    "stock",
    "stockmod",
    "charging",
    "trigger",
    "ammo"
   ],
   "desc": "A bolt-action .338 sniper rifle. One body shot downs a target at almost any range.",
   "category": "Sniper Rifles"
  },
  {
   "id": "p90",
   "name": "P90",
   "slot": "primary",
   "cls": "smg",
   "unlock": 65,
   "damage": 20,
   "min_damage": 15,
   "range": 20,
   "max_range": 45,
   "rpm": 950,
   "auto": true,
   "mag": 50,
   "reserve": 3,
   "reload": 2.9,
   "hip_spread": 3.2,
   "ads_spread": 0.4,
   "recoil": 0.5,
   "ads_time": 0.2,
   "move": 1.0,
   "zoom": 1.15,
   "recoil_v": 0.5,
   "recoil_h": 0.2,
   "pellets": 1,
   "headshot": 1.5,
   "sound": "smg_shot",
   "slots": [
    "optic",
    "muzzle",
    "barrel",
    "handguard",
    "underbarrel",
    "siderail",
    "magazine",
    "grip",
    "stock",
    "stockmod",
    "charging",
    "trigger",
    "ammo"
   ],
   "desc": "A bullpup PDW with a 50-round magazine mounted on top.",
   "category": "SMGs"
  },
  {
   "id": "aa12",
   "name": "AA-12 Auto Shotgun",
   "slot": "primary",
   "cls": "shotgun",
   "unlock": 71,
   "damage": 13,
   "min_damage": 3,
   "range": 8,
   "max_range": 20,
   "rpm": 300,
   "auto": true,
   "mag": 8,
   "reserve": 4,
   "reload": 3.0,
   "hip_spread": 6.0,
   "ads_spread": 4.5,
   "recoil": 2.0,
   "ads_time": 0.24,
   "move": 0.95,
   "zoom": 1.1,
   "recoil_v": 2.0,
   "recoil_h": 1.2,
   "pellets": 7,
   "headshot": 1.2,
   "sound": "shotgun_shot",
   "slots": [
    "optic",
    "muzzle",
    "barrel",
    "handguard",
    "underbarrel",
    "siderail",
    "magazine",
    "grip",
    "stock",
    "stockmod",
    "charging",
    "trigger",
    "ammo"
   ],
   "desc": "A fully automatic shotgun with surprisingly manageable recoil.",
   "category": "Shotguns"
  },
  {
   "id": "ump45",
   "name": "UMP45",
   "slot": "primary",
   "cls": "smg",
   "unlock": 4,
   "damage": 30,
   "min_damage": 18,
   "range": 15,
   "max_range": 40,
   "rpm": 600,
   "auto": true,
   "mag": 25,
   "reserve": 5,
   "reload": 2.0,
   "hip_spread": 3.0,
   "ads_spread": 0.4,
   "recoil": 0.75,
   "ads_time": 0.18,
   "move": 1.02,
   "zoom": 1.15,
   "recoil_v": 0.75,
   "recoil_h": 0.225,
   "pellets": 1,
   "headshot": 1.5,
   "sound": "smg_shot",
   "slots": [
    "optic",
    "muzzle",
    "barrel",
    "handguard",
    "underbarrel",
    "siderail",
    "magazine",
    "grip",
    "stock",
    "stockmod",
    "charging",
    "trigger",
    "ammo"
   ],
   "desc": "A slow-firing, hard-hitting .45 SMG that's easy to control.",
   "category": "SMGs"
  },
  {
   "id": "g36c",
   "name": "G36C",
   "slot": "primary",
   "cls": "ar",
   "unlock": 8,
   "damage": 27,
   "min_damage": 19,
   "range": 35,
   "max_range": 75,
   "rpm": 750,
   "auto": true,
   "mag": 30,
   "reserve": 4,
   "reload": 2.0,
   "hip_spread": 3.6,
   "ads_spread": 0.28,
   "recoil": 0.8,
   "ads_time": 0.21,
   "move": 0.97,
   "zoom": 1.25,
   "recoil_v": 0.8,
   "recoil_h": 0.24,
   "pellets": 1,
   "headshot": 1.5,
   "sound": "ar_shot",
   "slots": [
    "optic",
    "muzzle",
    "barrel",
    "handguard",
    "underbarrel",
    "siderail",
    "magazine",
    "grip",
    "stock",
    "stockmod",
    "charging",
    "trigger",
    "ammo"
   ],
   "desc": "A compact polymer carbine with a smooth recoil impulse.",
   "category": "Assault Rifles"
  },
  {
   "id": "spas12",
   "name": "SPAS-12",
   "slot": "primary",
   "cls": "shotgun",
   "unlock": 11,
   "damage": 17,
   "min_damage": 4,
   "range": 8,
   "max_range": 22,
   "rpm": 90,
   "auto": false,
   "mag": 8,
   "reserve": 4,
   "reload": 3.0,
   "hip_spread": 5.0,
   "ads_spread": 3.6,
   "recoil": 2.8,
   "ads_time": 0.22,
   "move": 0.97,
   "zoom": 1.1,
   "recoil_v": 2.8,
   "recoil_h": 0.98,
   "pellets": 8,
   "headshot": 1.2,
   "sound": "shotgun_shot",
   "slots": [
    "optic",
    "muzzle",
    "barrel",
    "handguard",
    "underbarrel",
    "siderail",
    "magazine",
    "grip",
    "stock",
    "stockmod",
    "charging",
    "trigger",
    "ammo"
   ],
   "desc": "A combat shotgun with a perforated heat shield and folding stock.",
   "category": "Shotguns"
  },
  {
   "id": "mp7",
   "name": "MP7A2",
   "slot": "primary",
   "cls": "smg",
   "unlock": 38,
   "damage": 20,
   "min_damage": 14,
   "range": 18,
   "max_range": 40,
   "rpm": 950,
   "auto": true,
   "mag": 40,
   "reserve": 4,
   "reload": 1.9,
   "hip_spread": 2.8,
   "ads_spread": 0.4,
   "recoil": 0.55,
   "ads_time": 0.15,
   "move": 1.04,
   "zoom": 1.15,
   "recoil_v": 0.55,
   "recoil_h": 0.33,
   "pellets": 1,
   "headshot": 1.5,
   "sound": "smg_shot",
   "slots": [
    "optic",
    "muzzle",
    "barrel",
    "handguard",
    "underbarrel",
    "siderail",
    "magazine",
    "grip",
    "stock",
    "stockmod",
    "charging",
    "trigger",
    "ammo"
   ],
   "desc": "A tiny PDW whose armor-piercing 4.6 mm rounds fire at a frantic rate.",
   "category": "SMGs"
  },
  {
   "id": "aug",
   "name": "AUG A3",
   "slot": "primary",
   "cls": "ar",
   "unlock": 30,
   "damage": 30,
   "min_damage": 22,
   "range": 45,
   "max_range": 90,
   "rpm": 680,
   "auto": true,
   "mag": 30,
   "reserve": 4,
   "reload": 2.3,
   "hip_spread": 3.8,
   "ads_spread": 0.22,
   "recoil": 0.85,
   "ads_time": 0.26,
   "move": 0.94,
   "zoom": 1.6,
   "recoil_v": 0.85,
   "recoil_h": 0.255,
   "pellets": 1,
   "headshot": 1.5,
   "sound": "ar_shot",
   "slots": [
    "optic",
    "muzzle",
    "barrel",
    "handguard",
    "underbarrel",
    "siderail",
    "magazine",
    "grip",
    "stock",
    "stockmod",
    "charging",
    "trigger",
    "ammo"
   ],
   "desc": "An iconic bullpup with a long barrel in a short package. Ships with an optic.",
   "category": "Assault Rifles"
  },
  {
   "id": "svd",
   "name": "Dragunov SVD",
   "slot": "primary",
   "cls": "sniper",
   "unlock": 23,
   "damage": 80,
   "min_damage": 65,
   "range": 100,
   "max_range": 200,
   "rpm": 150,
   "auto": false,
   "mag": 10,
   "reserve": 4,
   "reload": 2.7,
   "hip_spread": 7.0,
   "ads_spread": 0.05,
   "recoil": 3.0,
   "ads_time": 0.34,
   "move": 0.9,
   "zoom": 3.0,
   "recoil_v": 3.0,
   "recoil_h": 1.05,
   "pellets": 1,
   "headshot": 1.9,
   "sound": "dmr_shot",
   "slots": [
    "optic",
    "muzzle",
    "barrel",
    "handguard",
    "underbarrel",
    "siderail",
    "magazine",
    "grip",
    "stock",
    "stockmod",
    "charging",
    "trigger",
    "ammo"
   ],
   "desc": "A semi-auto marksman's rifle with a classic wooden skeleton stock.",
   "category": "Sniper Rifles"
  },
  {
   "id": "m249",
   "name": "M249 SAW",
   "slot": "primary",
   "cls": "lmg",
   "unlock": 35,
   "damage": 29,
   "min_damage": 21,
   "range": 45,
   "max_range": 95,
   "rpm": 800,
   "auto": true,
   "mag": 100,
   "reserve": 2,
   "reload": 5.5,
   "hip_spread": 5.8,
   "ads_spread": 0.4,
   "recoil": 1.0,
   "ads_time": 0.4,
   "move": 0.84,
   "zoom": 1.3,
   "recoil_v": 1.0,
   "recoil_h": 0.55,
   "pellets": 1,
   "headshot": 1.5,
   "sound": "lmg_shot",
   "slots": [
    "optic",
    "muzzle",
    "barrel",
    "handguard",
    "underbarrel",
    "siderail",
    "magazine",
    "grip",
    "stock",
    "stockmod",
    "charging",
    "trigger",
    "ammo"
   ],
   "desc": "A belt-fed squad automatic weapon with a 100-round box.",
   "category": "LMGs"
  },
  {
   "id": "ksg",
   "name": "KSG Bullpup",
   "slot": "primary",
   "cls": "shotgun",
   "unlock": 43,
   "damage": 15,
   "min_damage": 4,
   "range": 9,
   "max_range": 24,
   "rpm": 80,
   "auto": false,
   "mag": 14,
   "reserve": 3,
   "reload": 3.2,
   "hip_spread": 5.2,
   "ads_spread": 3.6,
   "recoil": 2.6,
   "ads_time": 0.2,
   "move": 0.99,
   "zoom": 1.1,
   "recoil_v": 2.6,
   "recoil_h": 0.78,
   "pellets": 8,
   "headshot": 1.2,
   "sound": "shotgun_shot",
   "slots": [
    "optic",
    "muzzle",
    "barrel",
    "handguard",
    "underbarrel",
    "siderail",
    "magazine",
    "grip",
    "stock",
    "stockmod",
    "charging",
    "trigger",
    "ammo"
   ],
   "desc": "A bullpup pump shotgun with twin magazine tubes and huge capacity.",
   "category": "Shotguns"
  },
  {
   "id": "mcx",
   "name": "MCX Spear",
   "slot": "primary",
   "cls": "ar",
   "unlock": 68,
   "damage": 40,
   "min_damage": 30,
   "range": 55,
   "max_range": 110,
   "rpm": 600,
   "auto": true,
   "mag": 25,
   "reserve": 4,
   "reload": 2.4,
   "hip_spread": 4.4,
   "ads_spread": 0.25,
   "recoil": 1.4,
   "ads_time": 0.27,
   "move": 0.91,
   "zoom": 1.25,
   "recoil_v": 1.4,
   "recoil_h": 0.56,
   "pellets": 1,
   "headshot": 1.5,
   "sound": "dmr_shot",
   "slots": [
    "optic",
    "muzzle",
    "barrel",
    "handguard",
    "underbarrel",
    "siderail",
    "magazine",
    "grip",
    "stock",
    "stockmod",
    "charging",
    "trigger",
    "ammo"
   ],
   "desc": "A next-generation 6.8 mm rifle with a heavy punch and a folding stock.",
   "category": "Assault Rifles"
  },
  {
   "id": "m82",
   "name": "Barrett M82",
   "slot": "primary",
   "cls": "sniper",
   "unlock": 80,
   "damage": 140,
   "min_damage": 120,
   "range": 150,
   "max_range": 300,
   "rpm": 90,
   "auto": false,
   "mag": 10,
   "reserve": 3,
   "reload": 3.6,
   "hip_spread": 10.0,
   "ads_spread": 0.0,
   "recoil": 6.0,
   "ads_time": 0.48,
   "move": 0.84,
   "zoom": 3.5,
   "recoil_v": 6.0,
   "recoil_h": 1.2,
   "pellets": 1,
   "headshot": 2.0,
   "sound": "sniper_shot",
   "slots": [
    "optic",
    "muzzle",
    "barrel",
    "handguard",
    "underbarrel",
    "siderail",
    "magazine",
    "grip",
    "stock",
    "stockmod",
    "charging",
    "trigger",
    "ammo"
   ],
   "desc": "A .50 BMG anti-materiel rifle. Nothing survives a hit.",
   "category": "Sniper Rifles"
  },
  {
   "id": "usp",
   "name": "USP45",
   "slot": "secondary",
   "cls": "pistol",
   "unlock": 2,
   "damage": 40,
   "min_damage": 26,
   "range": 14,
   "max_range": 40,
   "rpm": 400,
   "auto": false,
   "mag": 12,
   "reserve": 5,
   "reload": 1.6,
   "hip_spread": 2.6,
   "ads_spread": 0.35,
   "recoil": 1.5,
   "ads_time": 0.13,
   "move": 1.06,
   "zoom": 1.1,
   "recoil_v": 1.5,
   "recoil_h": 0.45,
   "pellets": 1,
   "headshot": 1.5,
   "sound": "pistol_shot",
   "slots": [
    "optic",
    "muzzle",
    "underbarrel",
    "magazine",
    "grip",
    "trigger",
    "ammo"
   ],
   "desc": "A reliable .45 service pistol with a crisp trigger.",
   "category": "Pistols"
  },
  {
   "id": "python",
   "name": "Python .357",
   "slot": "secondary",
   "cls": "pistol",
   "unlock": 60,
   "damage": 70,
   "min_damage": 45,
   "range": 22,
   "max_range": 55,
   "rpm": 150,
   "auto": false,
   "mag": 6,
   "reserve": 6,
   "reload": 2.6,
   "hip_spread": 3.0,
   "ads_spread": 0.25,
   "recoil": 3.5,
   "ads_time": 0.15,
   "move": 1.04,
   "zoom": 1.15,
   "recoil_v": 3.5,
   "recoil_h": 1.225,
   "pellets": 1,
   "headshot": 1.8,
   "sound": "magnum_shot",
   "slots": [
    "optic",
    "muzzle",
    "underbarrel",
    "magazine",
    "grip",
    "trigger",
    "ammo"
   ],
   "desc": "A .357 revolver with a ventilated rib and enormous stopping power.",
   "category": "Pistols"
  },
  {
   "id": "m1911",
   "name": "M1911",
   "slot": "secondary",
   "cls": "pistol",
   "unlock": 1,
   "damage": 34,
   "min_damage": 22,
   "range": 14,
   "max_range": 40,
   "rpm": 450,
   "auto": false,
   "mag": 8,
   "reserve": 5,
   "reload": 1.5,
   "hip_spread": 2.6,
   "ads_spread": 0.35,
   "recoil": 1.4,
   "ads_time": 0.12,
   "move": 1.07,
   "zoom": 1.1,
   "recoil_v": 1.4,
   "recoil_h": 0.49,
   "pellets": 1,
   "headshot": 1.5,
   "sound": "pistol_shot",
   "slots": [
    "optic",
    "muzzle",
    "underbarrel",
    "magazine",
    "grip",
    "trigger",
    "ammo"
   ],
   "desc": "The classic .45 sidearm, with heavy stopping power.",
   "category": "Pistols"
  },
  {
   "id": "glock18",
   "name": "Glock 18",
   "slot": "secondary",
   "cls": "pistol",
   "unlock": 15,
   "damage": 19,
   "min_damage": 13,
   "range": 10,
   "max_range": 30,
   "rpm": 1100,
   "auto": true,
   "mag": 19,
   "reserve": 4,
   "reload": 1.6,
   "hip_spread": 3.2,
   "ads_spread": 0.7,
   "recoil": 0.8,
   "ads_time": 0.12,
   "move": 1.07,
   "zoom": 1.1,
   "recoil_v": 0.8,
   "recoil_h": 0.64,
   "pellets": 1,
   "headshot": 1.5,
   "sound": "pistol_shot",
   "slots": [
    "optic",
    "muzzle",
    "underbarrel",
    "magazine",
    "grip",
    "trigger",
    "ammo"
   ],
   "desc": "A select-fire Glock that empties its magazine in a blink.",
   "category": "Pistols"
  },
  {
   "id": "an94",
   "name": "AN-94 Abakan",
   "slot": "primary",
   "cls": "ar",
   "unlock": 41,
   "damage": 30,
   "min_damage": 22,
   "range": 45,
   "max_range": 90,
   "rpm": 600,
   "auto": true,
   "mag": 30,
   "reserve": 4,
   "reload": 2.3,
   "hip_spread": 4.0,
   "ads_spread": 0.22,
   "recoil": 1.05,
   "ads_time": 0.25,
   "move": 0.94,
   "zoom": 1.25,
   "recoil_v": 1.05,
   "recoil_h": 0.367,
   "pellets": 1,
   "headshot": 1.5,
   "sound": "ak_shot",
   "slots": [
    "optic",
    "muzzle",
    "barrel",
    "handguard",
    "underbarrel",
    "siderail",
    "magazine",
    "grip",
    "stock",
    "stockmod",
    "charging",
    "trigger",
    "ammo"
   ],
   "hyper": 2,
   "hyper_rpm": 1800,
   "desc": "The Abakan. Hyperburst: the first two rounds of every pull leave at 1800 rpm, before the recoil reaches you.",
   "category": "Assault Rifles"
  },
  {
   "id": "asval",
   "name": "AS Val",
   "slot": "primary",
   "cls": "ar",
   "unlock": 51,
   "damage": 30,
   "min_damage": 18,
   "range": 25,
   "max_range": 55,
   "rpm": 900,
   "auto": true,
   "mag": 20,
   "reserve": 5,
   "reload": 2.0,
   "hip_spread": 3.4,
   "ads_spread": 0.3,
   "recoil": 0.85,
   "ads_time": 0.21,
   "move": 0.97,
   "zoom": 1.25,
   "recoil_v": 0.85,
   "recoil_h": 0.383,
   "pellets": 1,
   "headshot": 1.6,
   "sound": "ar_shot",
   "slots": [
    "optic",
    "barrel",
    "handguard",
    "underbarrel",
    "siderail",
    "magazine",
    "grip",
    "stock",
    "stockmod",
    "charging",
    "trigger",
    "ammo"
   ],
   "suppressed": true,
   "desc": "A silent 9x39 assault rifle with an integral suppressor. Deadly up close, drops off fast.",
   "category": "Assault Rifles"
  },
  {
   "id": "bizon",
   "name": "PP-19 Bizon",
   "slot": "primary",
   "cls": "smg",
   "unlock": 48,
   "damage": 21,
   "min_damage": 13,
   "range": 16,
   "max_range": 38,
   "rpm": 780,
   "auto": true,
   "mag": 64,
   "reserve": 3,
   "reload": 2.8,
   "hip_spread": 3.0,
   "ads_spread": 0.42,
   "recoil": 0.55,
   "ads_time": 0.18,
   "move": 1.02,
   "zoom": 1.15,
   "recoil_v": 0.55,
   "recoil_h": 0.248,
   "pellets": 1,
   "headshot": 1.5,
   "sound": "smg_shot",
   "slots": [
    "optic",
    "muzzle",
    "barrel",
    "handguard",
    "underbarrel",
    "siderail",
    "magazine",
    "grip",
    "stock",
    "stockmod",
    "charging",
    "trigger",
    "ammo"
   ],
   "desc": "A 64-round helical magazine runs under the barrel and doubles as the fore-grip.",
   "category": "SMGs"
  },
  {
   "id": "mac10",
   "name": "MAC-10",
   "slot": "primary",
   "cls": "smg",
   "unlock": 18,
   "damage": 23,
   "min_damage": 12,
   "range": 10,
   "max_range": 30,
   "rpm": 1150,
   "auto": true,
   "mag": 30,
   "reserve": 5,
   "reload": 1.7,
   "hip_spread": 2.2,
   "ads_spread": 0.55,
   "recoil": 0.95,
   "ads_time": 0.14,
   "move": 1.06,
   "zoom": 1.12,
   "recoil_v": 0.95,
   "recoil_h": 0.76,
   "pellets": 1,
   "headshot": 1.5,
   "sound": "smg_shot",
   "slots": [
    "optic",
    "muzzle",
    "barrel",
    "handguard",
    "underbarrel",
    "siderail",
    "magazine",
    "grip",
    "stock",
    "stockmod",
    "charging",
    "trigger",
    "ammo"
   ],
   "desc": "A brick of a machine pistol. 1150 rpm and wild recoil: point, pull, pray.",
   "category": "SMGs"
  },
  {
   "id": "pkm",
   "name": "PKM",
   "slot": "primary",
   "cls": "lmg",
   "unlock": 54,
   "damage": 36,
   "min_damage": 27,
   "range": 55,
   "max_range": 110,
   "rpm": 650,
   "auto": true,
   "mag": 100,
   "reserve": 2,
   "reload": 5.8,
   "hip_spread": 6.0,
   "ads_spread": 0.38,
   "recoil": 1.2,
   "ads_time": 0.42,
   "move": 0.83,
   "zoom": 1.3,
   "recoil_v": 1.2,
   "recoil_h": 0.6,
   "pellets": 1,
   "headshot": 1.5,
   "sound": "lmg_shot",
   "slots": [
    "optic",
    "muzzle",
    "barrel",
    "handguard",
    "underbarrel",
    "siderail",
    "magazine",
    "grip",
    "stock",
    "stockmod",
    "charging",
    "trigger",
    "ammo"
   ],
   "desc": "A belt-fed 7.62 general-purpose machine gun. Heavy, slow to aim, hits like a battle rifle.",
   "category": "LMGs"
  },
  {
   "id": "mg3",
   "name": "MG3",
   "slot": "primary",
   "cls": "lmg",
   "unlock": 77,
   "damage": 28,
   "min_damage": 20,
   "range": 40,
   "max_range": 85,
   "rpm": 1200,
   "auto": true,
   "mag": 50,
   "reserve": 3,
   "reload": 5.2,
   "hip_spread": 6.5,
   "ads_spread": 0.48,
   "recoil": 1.15,
   "ads_time": 0.4,
   "move": 0.84,
   "zoom": 1.3,
   "recoil_v": 1.15,
   "recoil_h": 0.747,
   "pellets": 1,
   "headshot": 1.5,
   "sound": "lmg_shot",
   "slots": [
    "optic",
    "muzzle",
    "barrel",
    "handguard",
    "underbarrel",
    "siderail",
    "magazine",
    "grip",
    "stock",
    "stockmod",
    "charging",
    "trigger",
    "ammo"
   ],
   "desc": "A buzzsaw. 1200 rpm out of a perforated jacket with a 50-round drum.",
   "category": "LMGs"
  },
  {
   "id": "ultimax",
   "name": "Ultimax 100",
   "slot": "primary",
   "cls": "lmg",
   "unlock": 13,
   "damage": 26,
   "min_damage": 19,
   "range": 40,
   "max_range": 85,
   "rpm": 600,
   "auto": true,
   "mag": 100,
   "reserve": 2,
   "reload": 5.0,
   "hip_spread": 5.0,
   "ads_spread": 0.3,
   "recoil": 0.55,
   "ads_time": 0.36,
   "move": 0.87,
   "zoom": 1.3,
   "recoil_v": 0.55,
   "recoil_h": 0.165,
   "pellets": 1,
   "headshot": 1.5,
   "sound": "lmg_shot",
   "slots": [
    "optic",
    "muzzle",
    "barrel",
    "handguard",
    "underbarrel",
    "siderail",
    "magazine",
    "grip",
    "stock",
    "stockmod",
    "charging",
    "trigger",
    "ammo"
   ],
   "desc": "A constant-recoil LMG: the softest-shooting machine gun there is, fed from a 100-round drum.",
   "category": "LMGs"
  },
  {
   "id": "fal",
   "name": "FN FAL",
   "slot": "primary",
   "cls": "dmr",
   "unlock": 33,
   "damage": 48,
   "min_damage": 38,
   "range": 60,
   "max_range": 120,
   "rpm": 380,
   "auto": false,
   "mag": 20,
   "reserve": 3,
   "reload": 2.5,
   "hip_spread": 5.0,
   "ads_spread": 0.12,
   "recoil": 1.9,
   "ads_time": 0.28,
   "move": 0.93,
   "zoom": 1.6,
   "recoil_v": 1.9,
   "recoil_h": 0.665,
   "pellets": 1,
   "headshot": 1.7,
   "sound": "dmr_shot",
   "slots": [
    "optic",
    "muzzle",
    "barrel",
    "handguard",
    "underbarrel",
    "siderail",
    "magazine",
    "grip",
    "stock",
    "stockmod",
    "charging",
    "trigger",
    "ammo"
   ],
   "desc": "The right arm of the free world. A semi-auto 7.62 battle rifle with a heavy, honest kick.",
   "category": "Marksman Rifles"
  },
  {
   "id": "mk12",
   "name": "Mk 12 SPR",
   "slot": "primary",
   "cls": "dmr",
   "unlock": 6,
   "damage": 40,
   "min_damage": 30,
   "range": 55,
   "max_range": 115,
   "rpm": 480,
   "auto": false,
   "mag": 20,
   "reserve": 4,
   "reload": 2.2,
   "hip_spread": 4.2,
   "ads_spread": 0.08,
   "recoil": 1.2,
   "ads_time": 0.25,
   "move": 0.96,
   "zoom": 1.6,
   "recoil_v": 1.2,
   "recoil_h": 0.3,
   "pellets": 1,
   "headshot": 1.8,
   "sound": "ar_shot",
   "slots": [
    "optic",
    "muzzle",
    "barrel",
    "handguard",
    "underbarrel",
    "siderail",
    "magazine",
    "grip",
    "stock",
    "stockmod",
    "charging",
    "trigger",
    "ammo"
   ],
   "desc": "A special-purpose rifle: a match-grade AR that shoots fast, flat and accurate.",
   "category": "Marksman Rifles"
  },
  {
   "id": "intervention",
   "name": "Intervention",
   "slot": "primary",
   "cls": "sniper",
   "unlock": 74,
   "damage": 125,
   "min_damage": 105,
   "range": 140,
   "max_range": 280,
   "rpm": 40,
   "auto": false,
   "mag": 7,
   "reserve": 4,
   "reload": 3.4,
   "hip_spread": 9.5,
   "ads_spread": 0.0,
   "recoil": 5.2,
   "ads_time": 0.42,
   "move": 0.87,
   "zoom": 3.5,
   "recoil_v": 5.2,
   "recoil_h": 0.78,
   "pellets": 1,
   "headshot": 2.2,
   "sound": "sniper_shot",
   "slots": [
    "optic",
    "muzzle",
    "barrel",
    "handguard",
    "underbarrel",
    "siderail",
    "magazine",
    "grip",
    "stock",
    "stockmod",
    "charging",
    "trigger",
    "ammo"
   ],
   "desc": "A .408 CheyTac bolt gun. The hardest-hitting rifle in the game, with a 7-round mag.",
   "category": "Sniper Rifles"
  },
  {
   "id": "wa2000",
   "name": "WA2000",
   "slot": "primary",
   "cls": "sniper",
   "unlock": 46,
   "damage": 85,
   "min_damage": 70,
   "range": 110,
   "max_range": 220,
   "rpm": 160,
   "auto": false,
   "mag": 6,
   "reserve": 5,
   "reload": 2.9,
   "hip_spread": 7.0,
   "ads_spread": 0.03,
   "recoil": 3.0,
   "ads_time": 0.36,
   "move": 0.9,
   "zoom": 3.0,
   "recoil_v": 3.0,
   "recoil_h": 0.6,
   "pellets": 1,
   "headshot": 1.9,
   "sound": "dmr_shot",
   "slots": [
    "optic",
    "muzzle",
    "barrel",
    "handguard",
    "underbarrel",
    "siderail",
    "magazine",
    "grip",
    "stock",
    "stockmod",
    "charging",
    "trigger",
    "ammo"
   ],
   "desc": "A semi-auto bullpup sniper built around a fluted barrel. Rare, precise and quick follow-ups.",
   "category": "Sniper Rifles"
  },
  {
   "id": "vss",
   "name": "VSS Vintorez",
   "slot": "primary",
   "cls": "sniper",
   "unlock": 62,
   "damage": 42,
   "min_damage": 30,
   "range": 40,
   "max_range": 90,
   "rpm": 700,
   "auto": true,
   "mag": 10,
   "reserve": 6,
   "reload": 2.2,
   "hip_spread": 4.0,
   "ads_spread": 0.1,
   "recoil": 1.0,
   "ads_time": 0.28,
   "move": 0.95,
   "zoom": 3.0,
   "recoil_v": 1.0,
   "recoil_h": 0.4,
   "pellets": 1,
   "headshot": 1.8,
   "sound": "sniper_shot",
   "slots": [
    "optic",
    "barrel",
    "handguard",
    "underbarrel",
    "siderail",
    "magazine",
    "grip",
    "stock",
    "stockmod",
    "charging",
    "trigger",
    "ammo"
   ],
   "suppressed": true,
   "desc": "A silent auto sniper: integral suppressor, 4x scope and full-auto 9x39.",
   "category": "Sniper Rifles"
  },
  {
   "id": "deagle",
   "name": "Desert Eagle",
   "slot": "secondary",
   "cls": "pistol",
   "unlock": 27,
   "damage": 58,
   "min_damage": 35,
   "range": 22,
   "max_range": 55,
   "rpm": 220,
   "auto": false,
   "mag": 7,
   "reserve": 5,
   "reload": 1.9,
   "hip_spread": 3.5,
   "ads_spread": 0.3,
   "recoil": 3.2,
   "ads_time": 0.15,
   "move": 1.04,
   "zoom": 1.15,
   "recoil_v": 3.2,
   "recoil_h": 1.44,
   "pellets": 1,
   "headshot": 1.6,
   "sound": "magnum_shot",
   "slots": [
    "optic",
    "muzzle",
    "underbarrel",
    "magazine",
    "grip",
    "trigger",
    "ammo"
   ],
   "desc": "A massive .50 AE hand cannon.",
   "category": "Pistols"
  }
 ],
 "attachments": [
  {
   "id": "iron",
   "name": "Factory Sights",
   "slot": "optic",
   "unlock": 1,
   "classes": [
    "all"
   ],
   "mods": {},
   "desc": "Standard sights.",
   "price": 0
  },
  {
   "id": "reddot",
   "name": "Micro Red Dot",
   "slot": "optic",
   "unlock": 2,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "pistol"
   ],
   "mods": {
    "zoom": 1.35,
    "ads_time": 1.02
   },
   "desc": "Tiny tube dot with a round count under the dot.",
   "price": 400
  },
  {
   "id": "scope4",
   "name": "4x Scope",
   "slot": "optic",
   "unlock": 3,
   "classes": [
    "dmr",
    "sniper"
   ],
   "mods": {
    "zoom": 4.0,
    "ads_time": 1.14,
    "sprint_fire": 1.08
   },
   "desc": "Classic 4x hunting-style scope with a holo ammo readout.",
   "price": 500
  },
  {
   "id": "kobra",
   "name": "Kobra-H Hologram",
   "slot": "optic",
   "unlock": 5,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "shotgun"
   ],
   "mods": {
    "zoom": 1.3,
    "ads_time": 0.97,
    "ads_spread": 1.05
   },
   "desc": "Frameless hologram pane on one stalk with an ammo readout: fast, less steady.",
   "price": 700
  },
  {
   "id": "glassdot",
   "name": "Bezel-less Micro Dot",
   "slot": "optic",
   "unlock": 9,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun"
   ],
   "mods": {
    "zoom": 1.3,
    "ads_time": 0.97,
    "ads_spread": 1.03
   },
   "desc": "Just a pane of glass: the clearest view and an ammo readout, a little less steady.",
   "price": 1050
  },
  {
   "id": "holopane",
   "name": "Hologram Pane HUD",
   "slot": "optic",
   "unlock": 16,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun"
   ],
   "mods": {
    "zoom": 1.4,
    "ads_time": 1.04,
    "assist": 1.05
   },
   "desc": "Frameless holographic pane with ammo, magazine and status projected on the glass.",
   "price": 1700
  },
  {
   "id": "projector",
   "name": "Holo Projector",
   "slot": "optic",
   "unlock": 24,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun"
   ],
   "mods": {
    "zoom": 1.25,
    "ads_time": 0.94,
    "ads_spread": 1.07
   },
   "desc": "No glass at all: two emitters float a reticle and a round count in mid-air.",
   "price": 2500
  },
  {
   "id": "dataglass",
   "name": "Data-Glass 2x",
   "slot": "optic",
   "unlock": 32,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr"
   ],
   "mods": {
    "zoom": 1.9,
    "ads_time": 1.07,
    "assist": 1.08,
    "sprint_fire": 1.03
   },
   "desc": "Wide smart glass with a 2x view and a full ammo readout.",
   "price": 3250
  },
  {
   "id": "holo",
   "name": "Holo Sight",
   "slot": "optic",
   "unlock": 8,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun"
   ],
   "mods": {
    "zoom": 1.45,
    "ads_time": 1.04
   },
   "desc": "Holographic window with ammo and status on the glass.",
   "price": 950
  },
  {
   "id": "mro",
   "name": "MRO Tube Dot",
   "slot": "optic",
   "unlock": 11,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun"
   ],
   "mods": {
    "zoom": 1.4,
    "hip_spread": 0.97,
    "ads_time": 1.03
   },
   "desc": "Wide-field tube dot.",
   "price": 1250
  },
  {
   "id": "scope8",
   "name": "8x Scope",
   "slot": "optic",
   "unlock": 12,
   "classes": [
    "sniper"
   ],
   "mods": {
    "zoom": 7.0,
    "ads_time": 1.22,
    "move": 0.985,
    "sprint_fire": 1.12
   },
   "desc": "High magnification with a holo ammo readout.",
   "price": 1350
  },
  {
   "id": "prism",
   "name": "2x Prism",
   "slot": "optic",
   "unlock": 14,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr"
   ],
   "mods": {
    "zoom": 2.0,
    "ads_time": 1.08,
    "sprint_fire": 1.04
   },
   "desc": "Compact etched-reticle prism.",
   "price": 1550
  },
  {
   "id": "acog",
   "name": "3x ACOG",
   "slot": "optic",
   "unlock": 18,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr"
   ],
   "mods": {
    "zoom": 2.5,
    "ads_time": 1.12,
    "move": 0.99,
    "sprint_fire": 1.06
   },
   "desc": "Battle-proven 3x optic.",
   "price": 1900
  },
  {
   "id": "lpvo",
   "name": "1-6x LPVO",
   "slot": "optic",
   "unlock": 22,
   "classes": [
    "ar",
    "lmg",
    "dmr"
   ],
   "mods": {
    "zoom": 3.2,
    "ads_time": 1.16,
    "move": 0.985,
    "sprint_fire": 1.08
   },
   "desc": "Low-power variable scope.",
   "price": 2300
  },
  {
   "id": "scope12",
   "name": "12x Long Range",
   "slot": "optic",
   "unlock": 26,
   "classes": [
    "sniper"
   ],
   "mods": {
    "zoom": 10.0,
    "ads_time": 1.3,
    "move": 0.97,
    "sprint_fire": 1.16,
    "swap": 1.1
   },
   "desc": "Extreme range glass with a holo ammo readout.",
   "price": 2650
  },
  {
   "id": "nomuzzle",
   "name": "Factory Muzzle",
   "slot": "muzzle",
   "unlock": 1,
   "classes": [
    "all"
   ],
   "mods": {},
   "desc": "Standard muzzle device.",
   "price": 0
  },
  {
   "id": "flashhider",
   "name": "3-Prong Flash Hider",
   "slot": "muzzle",
   "unlock": 2,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "sniper"
   ],
   "mods": {
    "hip_spread": 0.97,
    "ads_time": 1.01,
    "recoil_v": 0.97,
    "recoil_h": 0.96
   },
   "desc": "Hides flash, slight control.",
   "price": 400
  },
  {
   "id": "comp",
   "name": "Compensator",
   "slot": "muzzle",
   "unlock": 4,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "sniper",
    "pistol"
   ],
   "mods": {
    "hip_spread": 1.08,
    "recoil_v": 0.8,
    "recoil_h": 1.05
   },
   "desc": "Less muzzle rise, wider hip fire.",
   "price": 600
  },
  {
   "id": "choke",
   "name": "Full Choke",
   "slot": "muzzle",
   "unlock": 4,
   "classes": [
    "shotgun"
   ],
   "mods": {
    "hip_spread": 0.7,
    "ads_spread": 0.7,
    "range": 1.2,
    "ads_time": 1.04
   },
   "desc": "Tighter pellet spread.",
   "price": 600
  },
  {
   "id": "linear",
   "name": "Linear Comp",
   "slot": "muzzle",
   "unlock": 7,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr"
   ],
   "mods": {
    "hip_spread": 0.9,
    "ads_spread": 1.06,
    "recoil_v": 0.97,
    "recoil_h": 0.85
   },
   "desc": "Pushes blast forward.",
   "price": 850
  },
  {
   "id": "duckbill",
   "name": "Duckbill Choke",
   "slot": "muzzle",
   "unlock": 9,
   "classes": [
    "shotgun"
   ],
   "mods": {
    "hip_spread": 1.1,
    "range": 1.1,
    "damage": 1.05
   },
   "desc": "Horizontal spread pattern.",
   "price": 1050
  },
  {
   "id": "suppressor",
   "name": "Suppressor",
   "slot": "muzzle",
   "unlock": 10,
   "classes": [
    "all"
   ],
   "mods": {
    "suppressed": true,
    "range": 0.85,
    "max_range": 0.9,
    "recoil": 0.94,
    "ads_time": 1.04
   },
   "desc": "Hidden from radar, bots hear you less.",
   "price": 1150
  },
  {
   "id": "brake",
   "name": "Muzzle Brake",
   "slot": "muzzle",
   "unlock": 13,
   "classes": [
    "ar",
    "lmg",
    "dmr",
    "sniper"
   ],
   "mods": {
    "ads_time": 1.04,
    "hip_spread": 1.05,
    "recoil_v": 0.9,
    "recoil_h": 0.7
   },
   "desc": "Big recoil reduction.",
   "price": 1450
  },
  {
   "id": "booster",
   "name": "Muzzle Booster",
   "slot": "muzzle",
   "unlock": 16,
   "classes": [
    "smg",
    "pistol"
   ],
   "mods": {
    "rpm": 1.08,
    "recoil_v": 1.03,
    "recoil_h": 1.1
   },
   "desc": "Boosts the bolt: faster fire, more kick.",
   "price": 1700
  },
  {
   "id": "spreader",
   "name": "Spreader Choke",
   "slot": "muzzle",
   "unlock": 18,
   "classes": [
    "shotgun"
   ],
   "mods": {
    "add_pellets": 2,
    "damage": 0.85,
    "range": 0.9,
    "hip_spread": 1.15
   },
   "desc": "Two extra pellets in a wide, weaker cone.",
   "price": 1900
  },
  {
   "id": "tacbrake",
   "name": "Tactical Brake",
   "slot": "muzzle",
   "unlock": 19,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "sniper",
    "pistol"
   ],
   "mods": {
    "hip_spread": 1.12,
    "ads_time": 1.02,
    "recoil_v": 0.82,
    "recoil_h": 0.7
   },
   "desc": "Aggressive ported brake.",
   "price": 2000
  },
  {
   "id": "osprey",
   "name": "Oval Suppressor",
   "slot": "muzzle",
   "unlock": 24,
   "classes": [
    "smg",
    "ar",
    "pistol"
   ],
   "mods": {
    "suppressed": true,
    "range": 0.88,
    "ads_time": 0.98,
    "recoil": 1.03
   },
   "desc": "Offset oval can, light and quiet.",
   "price": 2500
  },
  {
   "id": "heavysup",
   "name": "Heavy Suppressor",
   "slot": "muzzle",
   "unlock": 30,
   "classes": [
    "ar",
    "lmg",
    "dmr",
    "sniper"
   ],
   "mods": {
    "suppressed": true,
    "recoil": 0.85,
    "range": 1.05,
    "ads_time": 1.12,
    "move": 0.97
   },
   "desc": "Long can: quiet, stable and slow.",
   "price": 3050
  },
  {
   "id": "slabsup",
   "name": "Slab Suppressor",
   "slot": "muzzle",
   "unlock": 29,
   "classes": [
    "ar",
    "smg",
    "pistol"
   ],
   "mods": {
    "suppressed": true,
    "recoil_h": 0.88,
    "range": 0.94,
    "ads_time": 1.05
   },
   "desc": "Wide, flat can that damps side-to-side wander.",
   "price": 2950
  },
  {
   "id": "boxsup",
   "name": "Rectangular Suppressor",
   "slot": "muzzle",
   "unlock": 38,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "sniper"
   ],
   "mods": {
    "suppressed": true,
    "recoil_v": 0.88,
    "range": 1.02,
    "ads_time": 1.09,
    "move": 0.975
   },
   "desc": "Flat-sided box can: huge baffle volume, quiet and steady, heavy.",
   "price": 3800
  },
  {
   "id": "bladesup",
   "name": "Blade Suppressor",
   "slot": "muzzle",
   "unlock": 46,
   "classes": [
    "ar",
    "smg",
    "dmr",
    "sniper"
   ],
   "mods": {
    "suppressed": true,
    "recoil_h": 0.84,
    "recoil_v": 0.94,
    "ads_time": 1.07,
    "move": 0.98,
    "range": 0.97
   },
   "desc": "Tall, slim blade-shaped can: cuts side-to-side wander, heavy up front.",
   "price": 4550
  },
  {
   "id": "hexsup",
   "name": "Hex-Core Suppressor",
   "slot": "muzzle",
   "unlock": 56,
   "classes": [
    "ar",
    "lmg",
    "dmr",
    "sniper"
   ],
   "mods": {
    "suppressed": true,
    "damage": 1.03,
    "recoil": 1.03,
    "ads_time": 1.06,
    "move": 0.985
   },
   "desc": "Hexagonal titanium can tuned for velocity.",
   "price": 5500
  },
  {
   "id": "tripleport",
   "name": "Triple-Port Comp",
   "slot": "muzzle",
   "unlock": 36,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "sniper"
   ],
   "mods": {
    "hip_spread": 1.2,
    "ads_spread": 1.08,
    "sprint_fire": 1.05,
    "recoil_v": 0.6,
    "recoil_h": 0.85
   },
   "desc": "Three huge ports: recoil nearly gone, accuracy suffers.",
   "price": 3600
  },
  {
   "id": "monocore",
   "name": "Monocore Can",
   "slot": "muzzle",
   "unlock": 42,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr"
   ],
   "mods": {
    "suppressed": true,
    "damage": 1.04,
    "rpm": 1.05,
    "ads_time": 1.06,
    "recoil_v": 1.12,
    "recoil_h": 1.04
   },
   "desc": "Back-pressure can: quiet, faster and harder hitting, but jumpy.",
   "price": 4200
  },
  {
   "id": "plasmabrake",
   "name": "Plasma Vent Brake",
   "slot": "muzzle",
   "unlock": 52,
   "classes": [
    "ar",
    "lmg",
    "dmr",
    "sniper"
   ],
   "mods": {
    "damage": 1.03,
    "range": 0.9,
    "hip_spread": 1.15,
    "move": 0.98,
    "recoil_v": 0.75,
    "recoil_h": 0.68
   },
   "desc": "Superheated vents: huge recoil cut, shorter effective range.",
   "price": 5150
  },
  {
   "id": "stockbarrel",
   "name": "Standard Barrel",
   "slot": "barrel",
   "unlock": 1,
   "classes": [
    "all"
   ],
   "mods": {},
   "desc": "Factory barrel.",
   "price": 0
  },
  {
   "id": "longbarrel",
   "name": "Long Barrel",
   "slot": "barrel",
   "unlock": 5,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "range": 1.25,
    "max_range": 1.2,
    "ads_time": 1.08,
    "move": 0.98,
    "hip_spread": 0.95,
    "sprint_fire": 1.05
   },
   "desc": "More range, slower handling.",
   "price": 700
  },
  {
   "id": "shortbarrel",
   "name": "Short Barrel",
   "slot": "barrel",
   "unlock": 9,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "range": 0.82,
    "max_range": 0.88,
    "ads_time": 0.86,
    "move": 1.03,
    "hip_spread": 0.85,
    "recoil": 1.05
   },
   "desc": "Fast handling, less range.",
   "price": 1050
  },
  {
   "id": "heavybarrel",
   "name": "Heavy Barrel",
   "slot": "barrel",
   "unlock": 14,
   "classes": [
    "ar",
    "lmg",
    "dmr",
    "sniper"
   ],
   "mods": {
    "damage": 1.08,
    "min_damage": 1.08,
    "ads_time": 1.1,
    "move": 0.96,
    "recoil": 0.95,
    "sprint_fire": 1.06
   },
   "desc": "More damage, heavy.",
   "price": 1550
  },
  {
   "id": "fluted",
   "name": "Fluted Barrel",
   "slot": "barrel",
   "unlock": 20,
   "classes": [
    "ar",
    "lmg",
    "dmr",
    "sniper"
   ],
   "mods": {
    "move": 1.02,
    "recoil": 0.95,
    "ads_time": 0.96,
    "range": 0.97,
    "max_range": 0.96
   },
   "desc": "Lighter, cools fast.",
   "price": 2100
  },
  {
   "id": "intsup",
   "name": "Integral Suppressor Barrel",
   "slot": "barrel",
   "unlock": 21,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "sniper"
   ],
   "mods": {
    "suppressed": true,
    "blocks": "muzzle",
    "range": 0.9,
    "max_range": 0.95,
    "ads_time": 1.06,
    "move": 0.985
   },
   "desc": "Built-in can: always suppressed, no muzzle device fits.",
   "price": 2200
  },
  {
   "id": "matchbarrel",
   "name": "Match Barrel",
   "slot": "barrel",
   "unlock": 27,
   "classes": [
    "ar",
    "smg",
    "dmr",
    "sniper"
   ],
   "mods": {
    "hip_spread": 0.9,
    "ads_spread": 0.6,
    "range": 1.15,
    "damage": 1.03,
    "rpm": 0.94,
    "ads_time": 1.05
   },
   "desc": "Precision-cut, very accurate, slower cycling.",
   "price": 2750
  },
  {
   "id": "intsup_cqb",
   "name": "Integral CQB Can",
   "slot": "barrel",
   "unlock": 34,
   "classes": [
    "ar",
    "smg"
   ],
   "mods": {
    "suppressed": true,
    "blocks": "muzzle",
    "ads_time": 0.94,
    "move": 1.02,
    "range": 0.8,
    "max_range": 0.85,
    "recoil": 1.05
   },
   "desc": "Stubby integral can: quiet and quick, short range.",
   "price": 3450
  },
  {
   "id": "polygonal",
   "name": "Polygonal Barrel",
   "slot": "barrel",
   "unlock": 40,
   "classes": [
    "ar",
    "lmg",
    "dmr",
    "sniper"
   ],
   "mods": {
    "max_range": 1.15,
    "min_damage": 1.08,
    "hip_spread": 1.06,
    "ads_time": 1.03
   },
   "desc": "Polygonal rifling keeps velocity: hits harder far away.",
   "price": 4000
  },
  {
   "id": "intsup_dmr",
   "name": "Whisper Long Barrel",
   "slot": "barrel",
   "unlock": 48,
   "classes": [
    "ar",
    "dmr",
    "sniper"
   ],
   "mods": {
    "suppressed": true,
    "blocks": "muzzle",
    "range": 1.15,
    "max_range": 1.1,
    "damage": 1.02,
    "ads_time": 1.14,
    "move": 0.96,
    "sprint_fire": 1.08
   },
   "desc": "Long integral suppressor: quiet, long reach, very heavy.",
   "price": 4750
  },
  {
   "id": "intsup_box",
   "name": "Integral Box Can",
   "slot": "barrel",
   "unlock": 50,
   "classes": [
    "ar",
    "smg",
    "dmr"
   ],
   "mods": {
    "suppressed": true,
    "blocks": "muzzle",
    "recoil_v": 0.9,
    "ads_time": 1.1,
    "move": 0.97,
    "range": 0.95
   },
   "desc": "Rectangular integral suppressor shroud: rock steady, front heavy.",
   "price": 4950
  },
  {
   "id": "railbarrel",
   "name": "Coil-Assist Barrel",
   "slot": "barrel",
   "unlock": 58,
   "classes": [
    "ar",
    "lmg",
    "dmr",
    "sniper"
   ],
   "mods": {
    "damage": 1.12,
    "min_damage": 1.12,
    "range": 1.2,
    "rpm": 0.88,
    "recoil": 1.12,
    "ads_time": 1.08
   },
   "desc": "Magnetic coils push every round harder. Slower and kicks hard.",
   "price": 5700
  },
  {
   "id": "nounder",
   "name": "No Underbarrel",
   "slot": "underbarrel",
   "unlock": 1,
   "classes": [
    "all"
   ],
   "mods": {},
   "desc": "Nothing mounted.",
   "price": 0
  },
  {
   "id": "vgrip",
   "name": "Vertical Grip",
   "slot": "underbarrel",
   "unlock": 2,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "ads_time": 1.03,
    "recoil_v": 0.82,
    "recoil_h": 0.97
   },
   "desc": "Steadier sustained fire.",
   "price": 400
  },
  {
   "id": "plight",
   "name": "Pistol Light",
   "slot": "underbarrel",
   "unlock": 4,
   "classes": [
    "pistol"
   ],
   "mods": {
    "hip_spread": 0.85,
    "swap": 1.05
   },
   "desc": "Rail light, tighter hip fire.",
   "price": 600
  },
  {
   "id": "stubby",
   "name": "Stubby Grip",
   "slot": "underbarrel",
   "unlock": 6,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "ads_time": 0.97,
    "recoil_v": 0.95,
    "recoil_h": 0.9
   },
   "desc": "Short grip, balanced.",
   "price": 750
  },
  {
   "id": "light",
   "name": "Weapon Light",
   "slot": "underbarrel",
   "unlock": 8,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "hip_spread": 0.9,
    "ads_time": 1.01
   },
   "desc": "Side-mounted light.",
   "price": 950
  },
  {
   "id": "agrip",
   "name": "Angled Grip",
   "slot": "underbarrel",
   "unlock": 10,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "ads_time": 0.9,
    "recoil_h": 0.92
   },
   "desc": "Faster aim down sights.",
   "price": 1150
  },
  {
   "id": "laser",
   "name": "Tactical Laser",
   "slot": "underbarrel",
   "unlock": 12,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "hip_spread": 0.65,
    "ads_time": 1.03
   },
   "desc": "Much tighter hip fire.",
   "price": 1350
  },
  {
   "id": "plaser",
   "name": "Pistol Laser",
   "slot": "underbarrel",
   "unlock": 14,
   "classes": [
    "pistol"
   ],
   "mods": {
    "hip_spread": 0.7,
    "ads_time": 1.04
   },
   "desc": "Frame laser for snap shots.",
   "price": 1550
  },
  {
   "id": "handstop",
   "name": "Handstop",
   "slot": "underbarrel",
   "unlock": 15,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "ads_time": 0.93,
    "hip_spread": 0.95,
    "move": 0.99,
    "recoil_v": 0.95
   },
   "desc": "C-clamp style control.",
   "price": 1600
  },
  {
   "id": "cobragrip",
   "name": "Cobra Grip",
   "slot": "underbarrel",
   "unlock": 20,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "sprint_fire": 0.9,
    "ads_time": 1.02,
    "recoil_v": 0.97,
    "recoil_h": 0.85
   },
   "desc": "Swept-back grip: quick out of a sprint.",
   "price": 2100
  },
  {
   "id": "grippod",
   "name": "Grip Pod",
   "slot": "underbarrel",
   "unlock": 23,
   "classes": [
    "ar",
    "lmg",
    "dmr"
   ],
   "mods": {
    "ads_time": 1.05,
    "recoil_v": 0.82,
    "recoil_h": 0.9
   },
   "desc": "Grip with hidden bipod legs.",
   "price": 2400
  },
  {
   "id": "bipod",
   "name": "Bipod",
   "slot": "underbarrel",
   "unlock": 28,
   "classes": [
    "lmg",
    "dmr",
    "sniper"
   ],
   "mods": {
    "recoil": 0.78,
    "ads_time": 1.08,
    "move": 0.96,
    "sprint_fire": 1.06
   },
   "desc": "Heavy recoil control.",
   "price": 2850
  },
  {
   "id": "halfangle",
   "name": "Half-Angle Grip",
   "slot": "underbarrel",
   "unlock": 31,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "ads_time": 0.86,
    "sprint_fire": 0.92,
    "recoil_v": 1.06
   },
   "desc": "Fastest aim, less recoil control.",
   "price": 3150
  },
  {
   "id": "barricade",
   "name": "Barricade Stop",
   "slot": "underbarrel",
   "unlock": 44,
   "classes": [
    "ar",
    "lmg",
    "dmr",
    "sniper"
   ],
   "mods": {
    "ads_spread": 0.82,
    "move": 0.96,
    "ads_time": 1.06,
    "recoil_v": 0.95,
    "recoil_h": 0.85
   },
   "desc": "Braces on cover: pinpoint aim, heavy.",
   "price": 4400
  },
  {
   "id": "dualbeam",
   "name": "Dual-Beam Laser",
   "slot": "underbarrel",
   "unlock": 54,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "hip_spread": 0.55,
    "sprint_fire": 0.9,
    "ads_spread": 1.08
   },
   "desc": "Twin lasers: hip fire like aiming, scope shakes.",
   "price": 5350
  },
  {
   "id": "stdmag",
   "name": "Standard Mag",
   "slot": "magazine",
   "unlock": 1,
   "classes": [
    "all"
   ],
   "mods": {},
   "desc": "Factory magazine.",
   "price": 0
  },
  {
   "id": "lightmag",
   "name": "Short Polymer Mag",
   "slot": "magazine",
   "unlock": 3,
   "classes": [
    "all"
   ],
   "mods": {
    "ads_time": 0.95,
    "reload": 0.92,
    "move": 1.01,
    "mag_mult": 0.85
   },
   "desc": "Lighter and quicker, fewer rounds.",
   "price": 500
  },
  {
   "id": "extmag",
   "name": "Extended Mag",
   "slot": "magazine",
   "unlock": 7,
   "classes": [
    "all"
   ],
   "mods": {
    "mag_mult": 1.5,
    "reload": 1.15,
    "ads_time": 1.04
   },
   "desc": "+50% capacity.",
   "price": 850
  },
  {
   "id": "fastmag",
   "name": "Coupled Mags",
   "slot": "magazine",
   "unlock": 12,
   "classes": [
    "all"
   ],
   "mods": {
    "reload": 0.7,
    "ads_time": 1.03,
    "move": 0.99
   },
   "desc": "Two mags clamped: 30% faster reloads.",
   "price": 1350
  },
  {
   "id": "drum",
   "name": "Drum Mag",
   "slot": "magazine",
   "unlock": 21,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "shotgun"
   ],
   "mods": {
    "mag_mult": 2.0,
    "reload": 1.35,
    "move": 0.95,
    "ads_time": 1.08
   },
   "desc": "Double capacity, heavy.",
   "price": 2200
  },
  {
   "id": "tapemag",
   "name": "Tape-Wrapped Mag",
   "slot": "magazine",
   "unlock": 15,
   "classes": [
    "all"
   ],
   "mods": {
    "reload": 0.93,
    "ads_time": 1.01
   },
   "desc": "Cloth tape and a pull loop: easier grabs, slightly bulkier.",
   "price": 1600
  },
  {
   "id": "stipplemag",
   "name": "Stippled Mag",
   "slot": "magazine",
   "unlock": 24,
   "classes": [
    "all"
   ],
   "mods": {
    "reload": 0.9,
    "recoil_h": 0.98,
    "move": 0.995
   },
   "desc": "Hand-stippled sides for a sure grip on fast reloads.",
   "price": 2500
  },
  {
   "id": "hpmag",
   "name": "Overpressure Mag",
   "slot": "magazine",
   "unlock": 28,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "pistol"
   ],
   "mods": {
    "damage": 1.06,
    "mag_mult": 0.8,
    "recoil": 1.06
   },
   "desc": "Hot-loaded follower: harder hits, fewer rounds.",
   "price": 2850
  },
  {
   "id": "quad",
   "name": "Quad-Stack Mag",
   "slot": "magazine",
   "unlock": 33,
   "classes": [
    "ar",
    "smg"
   ],
   "mods": {
    "mag_mult": 2.4,
    "reload": 1.45,
    "move": 0.93,
    "ads_time": 1.1,
    "sprint_fire": 1.08
   },
   "desc": "Huge capacity box mag.",
   "price": 3350
  },
  {
   "id": "slimext",
   "name": "Slim Extended Mag",
   "slot": "magazine",
   "unlock": 39,
   "classes": [
    "all"
   ],
   "mods": {
    "mag_mult": 1.3,
    "reload": 1.05,
    "move": 0.99
   },
   "desc": "A few extra rounds without the bulk.",
   "price": 3900
  },
  {
   "id": "pulltab",
   "name": "Pull-Tab Mag",
   "slot": "magazine",
   "unlock": 44,
   "classes": [
    "all"
   ],
   "mods": {
    "reload": 0.86,
    "mag_mult": 0.93
   },
   "desc": "Big pull tab on the base plate: fastest pulls, a couple fewer rounds.",
   "price": 4400
  },
  {
   "id": "smartmag",
   "name": "Printer-Fed Mag",
   "slot": "magazine",
   "unlock": 50,
   "classes": [
    "all"
   ],
   "mods": {
    "reserve": 1.5,
    "mag_mult": 1.2,
    "reload": 1.1,
    "ads_time": 1.03
   },
   "desc": "Prints spare rounds: far more reserve ammo.",
   "price": 4950
  },
  {
   "id": "stdstock",
   "name": "Standard Stock",
   "slot": "stock",
   "unlock": 1,
   "classes": [
    "all"
   ],
   "mods": {},
   "desc": "Factory stock.",
   "price": 0
  },
  {
   "id": "lightstock",
   "name": "Skeleton Stock",
   "slot": "stock",
   "unlock": 6,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "move": 1.04,
    "ads_time": 0.92,
    "recoil": 1.08
   },
   "desc": "Move and aim faster.",
   "price": 750
  },
  {
   "id": "heavystock",
   "name": "Fixed Rifle Stock",
   "slot": "stock",
   "unlock": 11,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "ads_time": 1.07,
    "move": 0.98,
    "recoil_v": 0.85,
    "recoil_h": 0.88
   },
   "desc": "Less recoil, slower.",
   "price": 1250
  },
  {
   "id": "precision",
   "name": "Precision Stock",
   "slot": "stock",
   "unlock": 17,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "ads_spread": 0.9,
    "ads_time": 1.1,
    "move": 0.97,
    "recoil_v": 0.88,
    "recoil_h": 0.8
   },
   "desc": "Adjustable cheek riser.",
   "price": 1800
  },
  {
   "id": "tactical",
   "name": "Tactical Stock",
   "slot": "stock",
   "unlock": 25,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "recoil": 0.92,
    "ads_time": 0.96,
    "sprint_fire": 1.03
   },
   "desc": "Balanced all-rounder.",
   "price": 2600
  },
  {
   "id": "foldstock",
   "name": "Folding Stock",
   "slot": "stock",
   "unlock": 29,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "swap": 0.8,
    "sprint_fire": 0.9,
    "recoil_v": 1.02,
    "recoil_h": 1.1
   },
   "desc": "Folds out of the way: fast swaps.",
   "price": 2950
  },
  {
   "id": "nostock",
   "name": "No Stock",
   "slot": "stock",
   "unlock": 35,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "move": 1.08,
    "ads_time": 0.82,
    "recoil": 1.35,
    "hip_spread": 0.9,
    "ads_spread": 1.2,
    "sprint_fire": 0.85
   },
   "desc": "Stripped for speed.",
   "price": 3500
  },
  {
   "id": "mmstock",
   "name": "Mag-Lev Stock",
   "slot": "stock",
   "unlock": 46,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "move": 0.95,
    "ads_time": 1.1,
    "swap": 1.1,
    "recoil_v": 0.72,
    "recoil_h": 0.85
   },
   "desc": "Magnetic buffer soaks recoil. Very heavy.",
   "price": 4550
  },
  {
   "id": "buffertube",
   "name": "Bare Buffer Tube",
   "slot": "stock",
   "unlock": 55,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "move": 1.06,
    "ads_time": 0.86,
    "recoil": 1.2,
    "sprint_fire": 0.88
   },
   "desc": "Just the tube: almost as fast as no stock.",
   "price": 5400
  },
  {
   "id": "noside",
   "name": "No Side Rail",
   "slot": "siderail",
   "unlock": 1,
   "classes": [
    "all"
   ],
   "mods": {},
   "desc": "Bare side rail.",
   "price": 0
  },
  {
   "id": "peq",
   "name": "PEQ Laser Box",
   "slot": "siderail",
   "unlock": 4,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "hip_spread": 0.82,
    "ads_time": 1.02
   },
   "desc": "IR/visible laser module: tighter hip fire.",
   "price": 600
  },
  {
   "id": "sidelight",
   "name": "Side Flashlight",
   "slot": "siderail",
   "unlock": 9,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "hip_spread": 0.9,
    "ads_time": 0.98,
    "swap": 1.03
   },
   "desc": "Offset light, slim and quick.",
   "price": 1050
  },
  {
   "id": "rangefinder",
   "name": "Laser Rangefinder",
   "slot": "siderail",
   "unlock": 16,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "ads_spread": 0.9,
    "rangefinder": true,
    "ads_time": 1.02
   },
   "desc": "Shows target range while aiming.",
   "price": 1700
  },
  {
   "id": "holomarker",
   "name": "Holo Target Marker",
   "slot": "siderail",
   "unlock": 27,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "assist": 1.25,
    "ads_time": 1.03
   },
   "desc": "Projects a lock-on halo: stronger aim assist.",
   "price": 2750
  },
  {
   "id": "strobe",
   "name": "Strobe Module",
   "slot": "siderail",
   "unlock": 33,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "hip_spread": 0.85,
    "swap": 0.95,
    "ads_time": 1.04
   },
   "desc": "Blinding strobe for room clearing.",
   "price": 3350
  },
  {
   "id": "smartlink",
   "name": "Smart-Link Module",
   "slot": "siderail",
   "unlock": 41,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "assist": 1.35,
    "hip_spread": 0.85,
    "ads_spread": 0.9,
    "ads_time": 1.06,
    "move": 0.98
   },
   "desc": "Neural fire-control: assist and accuracy, heavy.",
   "price": 4100
  },
  {
   "id": "thermalpip",
   "name": "Thermal Piggyback",
   "slot": "siderail",
   "unlock": 50,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "assist": 1.15,
    "ads_spread": 0.88,
    "ads_time": 1.08,
    "move": 0.98
   },
   "desc": "Clip-on thermal: targets pop, slower aim.",
   "price": 4950
  },
  {
   "id": "recoilfield",
   "name": "Recoil Field Emitter",
   "slot": "siderail",
   "unlock": 62,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "hip_spread": 1.08,
    "ads_time": 1.05,
    "recoil_v": 0.92,
    "recoil_h": 0.8
   },
   "desc": "Projected field damps recoil, scatters hip fire.",
   "price": 6100
  },
  {
   "id": "nostockmod",
   "name": "No Stock Accessory",
   "slot": "stockmod",
   "unlock": 1,
   "classes": [
    "all"
   ],
   "mods": {},
   "desc": "Bare stock.",
   "price": 0
  },
  {
   "id": "recoilpad",
   "name": "Recoil Pad",
   "slot": "stockmod",
   "unlock": 3,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "ads_time": 1.01,
    "recoil_v": 0.92,
    "recoil_h": 0.97
   },
   "desc": "Thick rubber butt pad.",
   "price": 500
  },
  {
   "id": "cheekriser",
   "name": "Cheek Riser",
   "slot": "stockmod",
   "unlock": 8,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "ads_spread": 0.88,
    "ads_time": 1.03
   },
   "desc": "Consistent cheek weld, steadier aim.",
   "price": 950
  },
  {
   "id": "shellcuff",
   "name": "Ammo Cuff",
   "slot": "stockmod",
   "unlock": 13,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "reload": 0.9,
    "move": 0.99
   },
   "desc": "Spare rounds on the stock: faster reloads.",
   "price": 1450
  },
  {
   "id": "slingswivel",
   "name": "QD Sling Swivel",
   "slot": "stockmod",
   "unlock": 18,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "swap": 0.85,
    "sprint_fire": 0.95
   },
   "desc": "Quick-detach sling: faster swaps.",
   "price": 1900
  },
  {
   "id": "counterweight",
   "name": "Battery Counterweight",
   "slot": "stockmod",
   "unlock": 21,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "move": 0.98,
    "recoil_v": 0.85
   },
   "desc": "Rear weight balances muzzle rise.",
   "price": 2200
  },
  {
   "id": "gyro",
   "name": "Gyro Stabilizer",
   "slot": "stockmod",
   "unlock": 38,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "ads_spread": 0.9,
    "ads_time": 1.07,
    "move": 0.98,
    "recoil_v": 0.92,
    "recoil_h": 0.75
   },
   "desc": "Spinning gyro cancels recoil.",
   "price": 3800
  },
  {
   "id": "buttpack",
   "name": "Battery Butt Pack",
   "slot": "stockmod",
   "unlock": 52,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "rpm": 1.04,
    "assist": 1.1,
    "move": 0.97,
    "ads_time": 1.03
   },
   "desc": "Powers the smart systems: faster cycling, more assist.",
   "price": 5150
  },
  {
   "id": "monopod",
   "name": "Rear Monopod",
   "slot": "stockmod",
   "unlock": 60,
   "classes": [
    "lmg",
    "dmr",
    "sniper"
   ],
   "mods": {
    "ads_spread": 0.78,
    "recoil": 0.9,
    "ads_time": 1.08,
    "sprint_fire": 1.08
   },
   "desc": "Rear leg for dead-steady aim.",
   "price": 5900
  },
  {
   "id": "stdhand",
   "name": "Factory Handguard",
   "slot": "handguard",
   "unlock": 1,
   "classes": [
    "all"
   ],
   "mods": {},
   "desc": "Standard handguard.",
   "price": 0
  },
  {
   "id": "mlok",
   "name": "M-LOK Slim Rail",
   "slot": "handguard",
   "unlock": 4,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "move": 1.02,
    "ads_time": 0.96,
    "recoil": 1.02
   },
   "desc": "Slim and light: quicker handling.",
   "price": 600
  },
  {
   "id": "quadrail",
   "name": "Quad Rail",
   "slot": "handguard",
   "unlock": 10,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "ads_time": 1.03,
    "move": 0.98,
    "recoil_v": 0.98,
    "recoil_h": 0.93
   },
   "desc": "Heavy picatinny tube: steadier, slower.",
   "price": 1150
  },
  {
   "id": "carbonguard",
   "name": "Carbon Fiber Guard",
   "slot": "handguard",
   "unlock": 18,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "move": 1.03,
    "ads_time": 0.93,
    "recoil": 1.04
   },
   "desc": "Featherweight weave: fastest handling.",
   "price": 1900
  },
  {
   "id": "shortguard",
   "name": "Short CQB Handguard",
   "slot": "handguard",
   "unlock": 23,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "ads_time": 0.92,
    "sprint_fire": 0.92,
    "hip_spread": 0.95,
    "recoil_v": 1.02,
    "recoil_h": 1.08
   },
   "desc": "Cut down for close quarters.",
   "price": 2400
  },
  {
   "id": "heatsink",
   "name": "Heat-Sink Handguard",
   "slot": "handguard",
   "unlock": 26,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "rpm": 1.03,
    "hip_spread": 0.95,
    "move": 0.99
   },
   "desc": "Glowing cooling fins dump barrel heat.",
   "price": 2650
  },
  {
   "id": "extguard",
   "name": "Extended Free-Float",
   "slot": "handguard",
   "unlock": 36,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "ads_spread": 0.85,
    "range": 1.05,
    "ads_time": 1.05,
    "move": 0.985
   },
   "desc": "Long free-floated rail: very accurate, front heavy.",
   "price": 3600
  },
  {
   "id": "magguard",
   "name": "Mag-Lev Stabilizer",
   "slot": "handguard",
   "unlock": 39,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "ads_time": 1.06,
    "move": 0.98,
    "recoil_v": 0.85,
    "recoil_h": 0.9
   },
   "desc": "Floating magnetic barrel damping.",
   "price": 3900
  },
  {
   "id": "coolant",
   "name": "Liquid-Cooled Shroud",
   "slot": "handguard",
   "unlock": 57,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "rpm": 1.08,
    "recoil": 1.04,
    "move": 0.96,
    "ads_time": 1.05
   },
   "desc": "Coolant loop lets the gun run hot and fast. Heavy.",
   "price": 5600
  },
  {
   "id": "stdgrip",
   "name": "Factory Grip",
   "slot": "grip",
   "unlock": 1,
   "classes": [
    "all"
   ],
   "mods": {},
   "desc": "Standard pistol grip.",
   "price": 0
  },
  {
   "id": "rubbergrip",
   "name": "Rubberized Grip",
   "slot": "grip",
   "unlock": 2,
   "classes": [
    "all"
   ],
   "mods": {
    "recoil_v": 0.99,
    "recoil_h": 0.94
   },
   "desc": "Soft overmold soaks up recoil.",
   "price": 400
  },
  {
   "id": "tapegrip",
   "name": "Grip-Tape Wrap",
   "slot": "grip",
   "unlock": 11,
   "classes": [
    "all"
   ],
   "mods": {
    "recoil": 0.97,
    "ads_time": 0.99,
    "sprint_fire": 1.02
   },
   "desc": "Skate tape wrapped round the grip: cheap, grippy, a little bulky.",
   "price": 1250
  },
  {
   "id": "ergogrip",
   "name": "Ergo Grip",
   "slot": "grip",
   "unlock": 9,
   "classes": [
    "all"
   ],
   "mods": {
    "ads_time": 0.94,
    "recoil": 1.02
   },
   "desc": "Contoured palm swell: faster aiming.",
   "price": 1050
  },
  {
   "id": "skelgrip",
   "name": "Skeleton Grip",
   "slot": "grip",
   "unlock": 15,
   "classes": [
    "all"
   ],
   "mods": {
    "move": 1.03,
    "ads_time": 0.92,
    "recoil": 1.04
   },
   "desc": "Cut-out frame, very light.",
   "price": 1600
  },
  {
   "id": "checkgrip",
   "name": "Checkered Grip",
   "slot": "grip",
   "unlock": 20,
   "classes": [
    "all"
   ],
   "mods": {
    "recoil_h": 0.93,
    "ads_time": 1.01
   },
   "desc": "Sharp diamond checkering locks the gun against side wander.",
   "price": 2100
  },
  {
   "id": "stipplegrip",
   "name": "Stippled Battle Grip",
   "slot": "grip",
   "unlock": 24,
   "classes": [
    "all"
   ],
   "mods": {
    "hip_spread": 0.95,
    "ads_time": 1.02,
    "recoil_v": 0.96,
    "recoil_h": 0.9
   },
   "desc": "Aggressive texture, locked-in hold.",
   "price": 2500
  },
  {
   "id": "honeycomb",
   "name": "Honeycomb Stipple Grip",
   "slot": "grip",
   "unlock": 33,
   "classes": [
    "all"
   ],
   "mods": {
    "recoil_v": 0.95,
    "hip_spread": 0.97,
    "ads_time": 1.03
   },
   "desc": "Hex-pattern stippling: steadier climb, a touch slower to aim.",
   "price": 3350
  },
  {
   "id": "vertgrip",
   "name": "Vertical-Angle Grip",
   "slot": "grip",
   "unlock": 30,
   "classes": [
    "all"
   ],
   "mods": {
    "sprint_fire": 0.88,
    "ads_time": 1.03
   },
   "desc": "Upright grip: snaps up out of a sprint.",
   "price": 3050
  },
  {
   "id": "palmshelf",
   "name": "Palm Shelf Grip",
   "slot": "grip",
   "unlock": 37,
   "classes": [
    "all"
   ],
   "mods": {
    "ads_spread": 0.88,
    "ads_time": 1.04
   },
   "desc": "Shelf locks your hand: steadier aim.",
   "price": 3700
  },
  {
   "id": "biogrip",
   "name": "Bio-Sync Grip",
   "slot": "grip",
   "unlock": 44,
   "classes": [
    "all"
   ],
   "mods": {
    "ads_time": 0.9,
    "recoil": 0.92,
    "reload": 0.95,
    "sprint_fire": 1.06,
    "swap": 1.05
   },
   "desc": "Reads your pulse and steadies the gun. Slow to wake up.",
   "price": 4400
  },
  {
   "id": "servogrip",
   "name": "Servo-Lock Grip",
   "slot": "grip",
   "unlock": 64,
   "classes": [
    "all"
   ],
   "mods": {
    "sprint_fire": 1.1,
    "move": 0.97,
    "ads_time": 1.04,
    "recoil_v": 0.88,
    "recoil_h": 0.78
   },
   "desc": "Servos lock your wrist: huge control, sluggish.",
   "price": 6300
  },
  {
   "id": "stdcharge",
   "name": "Factory Charging Handle",
   "slot": "charging",
   "unlock": 1,
   "classes": [
    "all"
   ],
   "mods": {},
   "desc": "Standard charging handle.",
   "price": 0
  },
  {
   "id": "extcharge",
   "name": "Extended Latch",
   "slot": "charging",
   "unlock": 6,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "reload": 0.94
   },
   "desc": "Bigger latch, faster to grab.",
   "price": 750
  },
  {
   "id": "ambicharge",
   "name": "Ambi Charging Handle",
   "slot": "charging",
   "unlock": 14,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "reload": 0.9,
    "ads_time": 0.98,
    "swap": 1.03
   },
   "desc": "Latches both sides.",
   "price": 1550
  },
  {
   "id": "raptor",
   "name": "Raptor Handle",
   "slot": "charging",
   "unlock": 22,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "reload": 0.88,
    "move": 0.99
   },
   "desc": "Wide ambidextrous wings.",
   "price": 2300
  },
  {
   "id": "lightbolt",
   "name": "Lightweight Bolt Carrier",
   "slot": "charging",
   "unlock": 26,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "rpm": 1.08,
    "ads_spread": 1.05,
    "recoil_v": 1.1,
    "recoil_h": 1.04
   },
   "desc": "Light bolt: faster fire, bouncier.",
   "price": 2650
  },
  {
   "id": "gascharge",
   "name": "Gas-Assist Charger",
   "slot": "charging",
   "unlock": 33,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "rpm": 1.04,
    "reload": 0.92,
    "recoil": 1.04
   },
   "desc": "Tuned gas system cycles faster.",
   "price": 3350
  },
  {
   "id": "heavybolt",
   "name": "Heavy Buffer Bolt",
   "slot": "charging",
   "unlock": 41,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "rpm": 0.9,
    "recoil_v": 0.82,
    "recoil_h": 0.92
   },
   "desc": "Heavy bolt: slower, much smoother.",
   "price": 4100
  },
  {
   "id": "autocharge",
   "name": "Auto-Cycle Servo",
   "slot": "charging",
   "unlock": 47,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "reload": 0.82,
    "rpm": 1.03,
    "move": 0.98,
    "recoil": 1.03
   },
   "desc": "Motorised bolt: chambers by itself.",
   "price": 4650
  },
  {
   "id": "quickcharge",
   "name": "Quick-Strip Latch",
   "slot": "charging",
   "unlock": 59,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "reload": 0.78,
    "swap": 0.9,
    "recoil": 1.05,
    "ads_time": 1.03
   },
   "desc": "Strip-and-go latch for the fastest reloads.",
   "price": 5800
  },
  {
   "id": "stdtrigger",
   "name": "Factory Trigger",
   "slot": "trigger",
   "unlock": 1,
   "classes": [
    "all"
   ],
   "mods": {},
   "desc": "Standard trigger pull.",
   "price": 0
  },
  {
   "id": "lighttrigger",
   "name": "Light Trigger",
   "slot": "trigger",
   "unlock": 5,
   "classes": [
    "all"
   ],
   "mods": {
    "rpm": 1.04,
    "hip_spread": 1.02
   },
   "desc": "Lighter pull: slightly faster fire.",
   "price": 700
  },
  {
   "id": "flattrigger",
   "name": "Flat-Face Trigger",
   "slot": "trigger",
   "unlock": 12,
   "classes": [
    "all"
   ],
   "mods": {
    "ads_spread": 0.92,
    "recoil": 0.97,
    "rpm": 0.98
   },
   "desc": "Straight-back pull, cleaner shots.",
   "price": 1350
  },
  {
   "id": "hairtrigger",
   "name": "Hair Trigger",
   "slot": "trigger",
   "unlock": 19,
   "classes": [
    "all"
   ],
   "mods": {
    "rpm": 1.09,
    "hip_spread": 1.08,
    "ads_spread": 1.05
   },
   "desc": "Hair-light break: faster, twitchier.",
   "price": 2000
  },
  {
   "id": "matchtrigger",
   "name": "Two-Stage Match",
   "slot": "trigger",
   "unlock": 25,
   "classes": [
    "all"
   ],
   "mods": {
    "ads_spread": 0.85,
    "headshot": 1.05,
    "rpm": 0.95
   },
   "desc": "Crisp second stage for precise headshots.",
   "price": 2600
  },
  {
   "id": "binary",
   "name": "Binary Trigger",
   "slot": "trigger",
   "unlock": 31,
   "classes": [
    "dmr",
    "pistol",
    "shotgun",
    "sniper"
   ],
   "mods": {
    "rpm": 1.3,
    "recoil": 1.12,
    "ads_spread": 1.1
   },
   "desc": "Fires on pull and release.",
   "price": 3150
  },
  {
   "id": "governor",
   "name": "Burst Governor",
   "slot": "trigger",
   "unlock": 43,
   "classes": [
    "all"
   ],
   "mods": {
    "rpm": 0.85,
    "recoil_v": 0.88,
    "recoil_h": 0.75
   },
   "desc": "Caps the cyclic rate for control.",
   "price": 4300
  },
  {
   "id": "smarttrigger",
   "name": "Smart Trigger",
   "slot": "trigger",
   "unlock": 45,
   "classes": [
    "all"
   ],
   "mods": {
    "ads_spread": 0.82,
    "hip_spread": 0.9,
    "rpm": 0.94
   },
   "desc": "Fire-control chip times each shot.",
   "price": 4500
  },
  {
   "id": "overclock",
   "name": "Overclock Sear",
   "slot": "trigger",
   "unlock": 65,
   "classes": [
    "all"
   ],
   "mods": {
    "rpm": 1.18,
    "recoil": 1.15,
    "hip_spread": 1.12,
    "reload": 1.05
   },
   "desc": "Illegal sear mod: blistering fire rate, wild recoil.",
   "price": 6400
  },
  {
   "id": "fmj",
   "name": "FMJ",
   "slot": "ammo",
   "unlock": 1,
   "classes": [
    "all"
   ],
   "mods": {},
   "desc": "Standard ball ammo.",
   "price": 0
  },
  {
   "id": "hollow",
   "name": "Hollow Point",
   "slot": "ammo",
   "unlock": 6,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "pistol",
    "shotgun"
   ],
   "mods": {
    "damage": 1.1,
    "min_damage": 0.9,
    "max_range": 0.85
   },
   "desc": "More damage up close, falls off fast.",
   "price": 750
  },
  {
   "id": "slug",
   "name": "Slug Rounds",
   "slot": "ammo",
   "unlock": 10,
   "classes": [
    "shotgun"
   ],
   "mods": {
    "set_pellets": 1,
    "damage": 5.0,
    "min_damage": 6.0,
    "range": 3.5,
    "max_range": 3.0,
    "hip_spread": 0.5,
    "ads_spread": 0.1,
    "recoil": 1.15
   },
   "desc": "Single heavy slug.",
   "price": 1150
  },
  {
   "id": "subsonic",
   "name": "Subsonic",
   "slot": "ammo",
   "unlock": 13,
   "classes": [
    "all"
   ],
   "mods": {
    "range": 0.9,
    "min_damage": 0.95,
    "recoil_v": 0.88,
    "recoil_h": 0.95
   },
   "desc": "Softer recoil, pairs with suppressors.",
   "price": 1450
  },
  {
   "id": "ap",
   "name": "Armor Piercing",
   "slot": "ammo",
   "unlock": 16,
   "classes": [
    "all"
   ],
   "mods": {
    "min_damage": 1.25,
    "damage": 1.02,
    "recoil": 1.05,
    "reserve": 0.85
   },
   "desc": "Keeps damage at range.",
   "price": 1700
  },
  {
   "id": "flechette",
   "name": "Flechette Shells",
   "slot": "ammo",
   "unlock": 22,
   "classes": [
    "shotgun"
   ],
   "mods": {
    "range": 1.4,
    "max_range": 1.4,
    "damage": 0.82
   },
   "desc": "Darts carry further but hit softer.",
   "price": 2300
  },
  {
   "id": "plusp",
   "name": "+P+ Overpressure",
   "slot": "ammo",
   "unlock": 23,
   "classes": [
    "ar",
    "smg",
    "lmg",
    "dmr",
    "pistol",
    "sniper"
   ],
   "mods": {
    "damage": 1.12,
    "min_damage": 1.05,
    "recoil_v": 1.18,
    "recoil_h": 1.08
   },
   "desc": "Hot loads: much harder hits, harder kick.",
   "price": 2400
  },
  {
   "id": "incendiary",
   "name": "Incendiary",
   "slot": "ammo",
   "unlock": 29,
   "classes": [
    "all"
   ],
   "mods": {
    "damage": 1.06,
    "min_damage": 1.1,
    "recoil": 1.05,
    "reserve": 0.8
   },
   "desc": "Burning rounds, fewer spares.",
   "price": 2950
  },
  {
   "id": "frangible",
   "name": "Frangible",
   "slot": "ammo",
   "unlock": 34,
   "classes": [
    "ar",
    "smg",
    "pistol",
    "shotgun"
   ],
   "mods": {
    "damage": 1.15,
    "min_damage": 0.7,
    "headshot": 0.9
   },
   "desc": "Shatters on impact: brutal close, weak far.",
   "price": 3450
  },
  {
   "id": "matchammo",
   "name": "Match Grade",
   "slot": "ammo",
   "unlock": 37,
   "classes": [
    "all"
   ],
   "mods": {
    "hip_spread": 0.9,
    "ads_spread": 0.7,
    "range": 1.1,
    "reserve": 0.8
   },
   "desc": "Precision loads, fewer spares.",
   "price": 3700
  },
  {
   "id": "dragon",
   "name": "Dragon's Breath",
   "slot": "ammo",
   "unlock": 40,
   "classes": [
    "shotgun"
   ],
   "mods": {
    "damage": 1.1,
    "range": 0.7,
    "max_range": 0.7,
    "hip_spread": 1.1
   },
   "desc": "Fire shells: scorching up close, short reach.",
   "price": 4000
  },
  {
   "id": "headhunter",
   "name": "Hydra-Shock HS",
   "slot": "ammo",
   "unlock": 49,
   "classes": [
    "all"
   ],
   "mods": {
    "headshot": 1.25,
    "damage": 0.92
   },
   "desc": "Rewards headshots, punishes body shots.",
   "price": 4850
  },
  {
   "id": "tungsten",
   "name": "Tungsten Core",
   "slot": "ammo",
   "unlock": 63,
   "classes": [
    "all"
   ],
   "mods": {
    "min_damage": 1.35,
    "range": 1.15,
    "damage": 0.96,
    "reserve": 0.7,
    "recoil": 1.08
   },
   "desc": "Dense core: barely loses damage at range. Rare.",
   "price": 6200
  },
  {
   "id": "an94_hyper3",
   "name": "Hyperburst-3 Sear",
   "slot": "trigger",
   "unlock": 12,
   "classes": [
    "all"
   ],
   "mods": {
    "hyper": 3,
    "recoil": 1.08,
    "ads_spread": 1.05
   },
   "desc": "AN-94 only. Three rounds per pull at hyperburst speed instead of two. Kicks a bit harder.",
   "price": 1350,
   "guns": [
    "an94"
   ]
  },
  {
   "id": "an94_casket",
   "name": "60-Rd Casket Mag",
   "slot": "magazine",
   "unlock": 18,
   "classes": [
    "all"
   ],
   "mods": {
    "mag_mult": 2.0,
    "reload": 1.3,
    "move": 0.96,
    "ads_time": 1.08
   },
   "desc": "AN-94 only. A fat quad-column casket: double capacity, heavy.",
   "price": 1900,
   "guns": [
    "an94"
   ]
  },
  {
   "id": "val_bare",
   "name": "Unsuppressed Barrel",
   "slot": "barrel",
   "unlock": 10,
   "classes": [
    "all"
   ],
   "mods": {
    "unsuppress": true,
    "damage": 1.1,
    "min_damage": 1.1,
    "range": 1.25,
    "max_range": 1.2,
    "recoil": 1.12,
    "ads_time": 0.94
   },
   "desc": "AS Val and VSS. Pulls the integral can: loud, but harder hitting and longer reach.",
   "price": 1150,
   "guns": [
    "asval",
    "vss"
   ]
  },
  {
   "id": "vss_20",
   "name": "20-Rd Val Mag",
   "slot": "magazine",
   "unlock": 8,
   "classes": [
    "all"
   ],
   "mods": {
    "mag_mult": 2.0,
    "reload": 1.1,
    "ads_time": 1.03
   },
   "desc": "VSS only. Borrows the Val's 20-round mag.",
   "price": 950,
   "guns": [
    "vss"
   ]
  },
  {
   "id": "bizon_helix",
   "name": "Twin-Helix 96 Mag",
   "slot": "magazine",
   "unlock": 12,
   "classes": [
    "all"
   ],
   "mods": {
    "mag_mult": 1.5,
    "reload": 1.2,
    "ads_time": 1.06,
    "move": 0.97
   },
   "desc": "Bizon only. A longer helical drum: 96 rounds before you reload.",
   "price": 1350,
   "guns": [
    "bizon"
   ]
  },
  {
   "id": "mac10_wire",
   "name": "Extended Wire Stock",
   "slot": "stock",
   "unlock": 8,
   "classes": [
    "all"
   ],
   "mods": {
    "recoil": 0.75,
    "hip_spread": 0.92,
    "ads_time": 1.08,
    "move": 0.98
   },
   "desc": "MAC-10 only. Pull the wire stock all the way out and actually tame it.",
   "price": 950,
   "guns": [
    "mac10"
   ]
  },
  {
   "id": "pkm_200",
   "name": "200-Rd Belt Box",
   "slot": "magazine",
   "unlock": 14,
   "classes": [
    "all"
   ],
   "mods": {
    "mag_mult": 2.0,
    "reload": 1.35,
    "move": 0.94,
    "ads_time": 1.06
   },
   "desc": "PKM only. Double belt box: 200 rounds of suppression.",
   "price": 1550,
   "guns": [
    "pkm"
   ]
  },
  {
   "id": "mg3_bolt",
   "name": "Heavy Bolt 900",
   "slot": "charging",
   "unlock": 10,
   "classes": [
    "all"
   ],
   "mods": {
    "rpm": 0.75,
    "recoil": 0.72,
    "hip_spread": 0.85
   },
   "desc": "MG3 only. The heavy bolt slows it to 900 rpm and makes it far easier to hold.",
   "price": 1150,
   "guns": [
    "mg3"
   ]
  },
  {
   "id": "ultimax_twin",
   "name": "Twin Drum",
   "slot": "magazine",
   "unlock": 12,
   "classes": [
    "all"
   ],
   "mods": {
    "mag_mult": 1.5,
    "reload": 1.25,
    "move": 0.96
   },
   "desc": "Ultimax only. A second drum coupled on: 150 rounds.",
   "price": 1350,
   "guns": [
    "ultimax"
   ]
  },
  {
   "id": "fal_para",
   "name": "Para Folding Stock",
   "slot": "stock",
   "unlock": 8,
   "classes": [
    "all"
   ],
   "mods": {
    "move": 1.05,
    "ads_time": 0.88,
    "swap": 0.85,
    "recoil": 1.1
   },
   "desc": "FAL only. The paratrooper skeleton stock: fast and light, kicks harder.",
   "price": 950,
   "guns": [
    "fal"
   ]
  },
  {
   "id": "mk12_spr",
   "name": "SPR Match Barrel",
   "slot": "barrel",
   "unlock": 10,
   "classes": [
    "all"
   ],
   "mods": {
    "ads_spread": 0.5,
    "range": 1.25,
    "max_range": 1.2,
    "rpm": 0.9,
    "ads_time": 1.04
   },
   "desc": "Mk 12 only. Stainless fluted match barrel: pinpoint and long-reaching.",
   "price": 1150,
   "guns": [
    "mk12"
   ]
  },
  {
   "id": "int_408",
   "name": ".408 Overbore Rounds",
   "slot": "ammo",
   "unlock": 12,
   "classes": [
    "all"
   ],
   "mods": {
    "damage": 1.15,
    "min_damage": 1.15,
    "max_range": 1.3,
    "recoil": 1.2,
    "reload": 1.1
   },
   "desc": "Intervention only. Hand-loaded hot .408: nothing gets back up.",
   "price": 1350,
   "guns": [
    "intervention"
   ]
  },
  {
   "id": "wa2000_mass",
   "name": "Counter-Mass Stock",
   "slot": "stock",
   "unlock": 10,
   "classes": [
    "all"
   ],
   "mods": {
    "recoil": 0.72,
    "ads_time": 1.1,
    "move": 0.97
   },
   "desc": "WA2000 only. A steel counter-mass under the stock soaks the kick.",
   "price": 1150,
   "guns": [
    "wa2000"
   ]
  },
  {
   "id": "fin_black",
   "name": "Black",
   "slot": "finish",
   "unlock": 1,
   "classes": [
    "all"
   ],
   "mods": {
    "color": "#232427"
   },
   "desc": "Default finish.",
   "price": 0
  },
  {
   "id": "fin_tan",
   "name": "Desert Tan",
   "slot": "finish",
   "unlock": 3,
   "classes": [
    "all"
   ],
   "mods": {
    "color": "#8a7550"
   },
   "desc": "Challenge: Marksman. Get 10 kills from 50 m or more.",
   "price": 0,
   "challenge": "longshot"
  },
  {
   "id": "fin_olive",
   "name": "Olive Drab",
   "slot": "finish",
   "unlock": 5,
   "classes": [
    "all"
   ],
   "mods": {
    "color": "#4c5a3a"
   },
   "desc": "Challenge: Headhunter. Get 15 headshot kills.",
   "price": 0,
   "challenge": "headshot"
  },
  {
   "id": "fin_urban",
   "name": "Urban Grey",
   "slot": "finish",
   "unlock": 8,
   "classes": [
    "all"
   ],
   "mods": {
    "color": "#6f747a"
   },
   "desc": "Challenge: Sky Hunter. Get 5 kills while flying on your jetpack.",
   "price": 0,
   "challenge": "jetkill"
  },
  {
   "id": "fin_woodland",
   "name": "Woodland",
   "slot": "finish",
   "unlock": 11,
   "classes": [
    "all"
   ],
   "mods": {
    "color": "#5d6a3e"
   },
   "desc": "Challenge: Wall Runner. Get 3 kills while wall running.",
   "price": 0,
   "challenge": "wallkill"
  },
  {
   "id": "fin_arctic",
   "name": "Arctic White",
   "slot": "finish",
   "unlock": 14,
   "classes": [
    "all"
   ],
   "mods": {
    "color": "#d5d9dc"
   },
   "desc": "Challenge: Close Quarters. Get 15 kills within 8 m.",
   "price": 0,
   "challenge": "cqb"
  },
  {
   "id": "fin_crimson",
   "name": "Crimson",
   "slot": "finish",
   "unlock": 17,
   "classes": [
    "all"
   ],
   "mods": {
    "color": "#7a1f1f"
   },
   "desc": "Challenge: Hip Shooter. Get 15 kills without aiming down sights.",
   "price": 0,
   "challenge": "hipfire"
  },
  {
   "id": "fin_carbon",
   "name": "Carbon",
   "slot": "finish",
   "unlock": 20,
   "classes": [
    "all"
   ],
   "mods": {
    "color": "#2e3238"
   },
   "desc": "Challenge: Double Down. Get 5 double kills (2 kills within 3 s).",
   "price": 0,
   "challenge": "double"
  },
  {
   "id": "fin_cobalt",
   "name": "Cobalt",
   "slot": "finish",
   "unlock": 24,
   "classes": [
    "all"
   ],
   "mods": {
    "color": "#2a4a7a"
   },
   "desc": "Challenge: Death From Above. Get 5 kills on enemies at least 6 m below you.",
   "price": 0,
   "challenge": "above"
  },
  {
   "id": "fin_damascus",
   "name": "Damascus Steel",
   "slot": "finish",
   "unlock": 28,
   "classes": [
    "all"
   ],
   "mods": {
    "color": "#8d9298"
   },
   "desc": "Challenge: Anti-Air. Get 5 kills on enemies in mid-air.",
   "price": 0,
   "challenge": "antiair"
  },
  {
   "id": "fin_obsidian",
   "name": "Obsidian",
   "slot": "finish",
   "unlock": 32,
   "classes": [
    "all"
   ],
   "mods": {
    "color": "#0d0d10"
   },
   "desc": "Challenge: Clutch. Get 5 kills with less than 35 health.",
   "price": 0,
   "challenge": "clutch"
  },
  {
   "id": "fin_gold",
   "name": "Gold Mastery",
   "slot": "finish",
   "unlock": 1,
   "classes": [
    "all"
   ],
   "mods": {
    "color": "#d4ab4a"
   },
   "desc": "Complete every weapon challenge for this gun.",
   "price": 0,
   "challenge": "all"
  }
 ],
 "challenges": [
  {
   "id": "longshot",
   "name": "Marksman",
   "desc": "Get 40 kills from 50 m or more",
   "goal": 40,
   "level": 3,
   "finish": "fin_tan"
  },
  {
   "id": "headshot",
   "name": "Headhunter",
   "desc": "Get 60 headshot kills",
   "goal": 60,
   "level": 5,
   "finish": "fin_olive"
  },
  {
   "id": "jetkill",
   "name": "Sky Hunter",
   "desc": "Get 20 kills while flying on your jetpack",
   "goal": 20,
   "level": 8,
   "finish": "fin_urban"
  },
  {
   "id": "wallkill",
   "name": "Wall Runner",
   "desc": "Get 12 kills while wall running",
   "goal": 12,
   "level": 11,
   "finish": "fin_woodland"
  },
  {
   "id": "cqb",
   "name": "Close Quarters",
   "desc": "Get 60 kills within 8 m",
   "goal": 60,
   "level": 14,
   "finish": "fin_arctic"
  },
  {
   "id": "hipfire",
   "name": "Hip Shooter",
   "desc": "Get 60 kills without aiming down sights",
   "goal": 60,
   "level": 17,
   "finish": "fin_crimson"
  },
  {
   "id": "double",
   "name": "Double Down",
   "desc": "Get 20 double kills (2 kills within 3 s)",
   "goal": 20,
   "level": 20,
   "finish": "fin_carbon"
  },
  {
   "id": "above",
   "name": "Death From Above",
   "desc": "Get 20 kills on enemies at least 6 m below you",
   "goal": 20,
   "level": 24,
   "finish": "fin_cobalt"
  },
  {
   "id": "antiair",
   "name": "Anti-Air",
   "desc": "Get 20 kills on enemies in mid-air",
   "goal": 20,
   "level": 28,
   "finish": "fin_damascus"
  },
  {
   "id": "clutch",
   "name": "Clutch",
   "desc": "Get 20 kills with less than 35 health",
   "goal": 20,
   "level": 32,
   "finish": "fin_obsidian"
  }
 ],
 "bot_names": [
  "Ace",
  "Viper",
  "Ghost",
  "Reaper",
  "Hawk",
  "Bishop",
  "Rook",
  "Raven",
  "Wolf",
  "Cobra",
  "Falcon",
  "Mako",
  "Dagger",
  "Saber",
  "Hammer",
  "Anvil",
  "Blaze",
  "Frost",
  "Stone",
  "Echo",
  "Nomad",
  "Ranger",
  "Spartan",
  "Titan",
  "Havoc",
  "Jester",
  "Maverick",
  "Phoenix",
  "Razor",
  "Shadow",
  "Sniper",
  "Spectre",
  "Talon",
  "Thunder",
  "Tracer",
  "Vandal",
  "Warden",
  "Zulu",
  "Bravo",
  "Delta",
  "Kilo",
  "Oscar",
  "Sierra",
  "Tango",
  "Victor",
  "Yankee",
  "Hotel",
  "Juliet",
  "Lima",
  "Mike",
  "Papa",
  "Quebec",
  "Romeo",
  "Whiskey",
  "X-Ray",
  "Gunner",
  "Brick",
  "Chief",
  "Dutch",
  "Fang",
  "Grit",
  "Hex",
  "Ironside",
  "Jinx",
  "Kodiak",
  "Lynx",
  "Moose",
  "Nails",
  "Outlaw",
  "Patch",
  "Quill",
  "Rebel",
  "Scout",
  "Tank",
  "Ugly",
  "Vortex",
  "Wraith",
  "Yeti",
  "Zero",
  "Atlas",
  "Banshee",
  "Cutter",
  "Drifter",
  "Ember",
  "Flint",
  "Gator",
  "Hollow",
  "Icarus",
  "Jackal",
  "Knox",
  "Lancer",
  "Mantis",
  "Nova",
  "Onyx",
  "Pike",
  "Quake",
  "Rogue",
  "Sledge",
  "Torch",
  "Union",
  "Vex",
  "Wasp",
  "Axel",
  "Bandit",
  "Crow",
  "Diesel",
  "Edge",
  "Fury",
  "Gauge",
  "Husk",
  "Ivory",
  "Jolt",
  "Kestrel",
  "Locust",
  "Mongrel",
  "Night",
  "Orbit"
 ]
}
