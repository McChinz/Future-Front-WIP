# Built-in default game data. Generated - edit the data pack's data/game_data.json to override.
extends RefCounted

const DATA = {
 "version": 2,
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
    "ammo",
    "finish"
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
    "ammo",
    "finish"
   ],
   "desc": "Its delayed-blowback system tames recoil, so it can lay down a blistering rate of fire up close.",
   "category": "SMGs"
  },
  {
   "id": "m870",
   "name": "M870 Shotgun",
   "slot": "primary",
   "cls": "shotgun",
   "unlock": 5,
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
    "ammo",
    "finish"
   ],
   "desc": "A pump-action workhorse. Devastating inside ten meters.",
   "category": "Shotguns"
  },
  {
   "id": "ak74",
   "name": "AK-74",
   "slot": "primary",
   "cls": "ar",
   "unlock": 7,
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
    "ammo",
    "finish"
   ],
   "desc": "A rugged 5.45 mm rifle with punchy damage and a sharp recoil kick.",
   "category": "Assault Rifles"
  },
  {
   "id": "rpk",
   "name": "RPK Light MG",
   "slot": "primary",
   "cls": "lmg",
   "unlock": 11,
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
    "ammo",
    "finish"
   ],
   "desc": "Its long, heavy barrel and big magazine let you keep up the pressure.",
   "category": "LMGs"
  },
  {
   "id": "mp5",
   "name": "MP5 SMG",
   "slot": "primary",
   "cls": "smg",
   "unlock": 13,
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
    "ammo",
    "finish"
   ],
   "desc": "The classic close-quarters SMG: smooth, controllable and accurate.",
   "category": "SMGs"
  },
  {
   "id": "m14",
   "name": "M14 EBR",
   "slot": "primary",
   "cls": "dmr",
   "unlock": 15,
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
    "ammo",
    "finish"
   ],
   "desc": "A semi-auto battle rifle in a modern chassis that hits hard at range.",
   "category": "Marksman Rifles"
  },
  {
   "id": "scarh",
   "name": "SCAR-H",
   "slot": "primary",
   "cls": "ar",
   "unlock": 18,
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
    "ammo",
    "finish"
   ],
   "desc": "A 7.62 mm battle rifle with heavy damage per shot and a modular monolithic rail.",
   "category": "Assault Rifles"
  },
  {
   "id": "l115",
   "name": "L115 Sniper",
   "slot": "primary",
   "cls": "sniper",
   "unlock": 21,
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
    "ammo",
    "finish"
   ],
   "desc": "A bolt-action .338 sniper rifle. One body shot downs a target at almost any range.",
   "category": "Sniper Rifles"
  },
  {
   "id": "p90",
   "name": "P90",
   "slot": "primary",
   "cls": "smg",
   "unlock": 25,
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
    "ammo",
    "finish"
   ],
   "desc": "A bullpup PDW with a 50-round magazine mounted on top.",
   "category": "SMGs"
  },
  {
   "id": "aa12",
   "name": "AA-12 Auto Shotgun",
   "slot": "primary",
   "cls": "shotgun",
   "unlock": 28,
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
    "ammo",
    "finish"
   ],
   "desc": "A fully automatic shotgun with surprisingly manageable recoil.",
   "category": "Shotguns"
  },
  {
   "id": "ump45",
   "name": "UMP45",
   "slot": "primary",
   "cls": "smg",
   "unlock": 2,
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
    "ammo",
    "finish"
   ],
   "desc": "A slow-firing, hard-hitting .45 SMG that's easy to control.",
   "category": "SMGs"
  },
  {
   "id": "g36c",
   "name": "G36C",
   "slot": "primary",
   "cls": "ar",
   "unlock": 6,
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
    "ammo",
    "finish"
   ],
   "desc": "A compact polymer carbine with a smooth recoil impulse.",
   "category": "Assault Rifles"
  },
  {
   "id": "spas12",
   "name": "SPAS-12",
   "slot": "primary",
   "cls": "shotgun",
   "unlock": 8,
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
    "ammo",
    "finish"
   ],
   "desc": "A combat shotgun with a perforated heat shield and folding stock.",
   "category": "Shotguns"
  },
  {
   "id": "mp7",
   "name": "MP7A2",
   "slot": "primary",
   "cls": "smg",
   "unlock": 10,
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
    "ammo",
    "finish"
   ],
   "desc": "A tiny PDW whose armor-piercing 4.6 mm rounds fire at a frantic rate.",
   "category": "SMGs"
  },
  {
   "id": "aug",
   "name": "AUG A3",
   "slot": "primary",
   "cls": "ar",
   "unlock": 12,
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
    "ammo",
    "finish"
   ],
   "desc": "An iconic bullpup with a long barrel in a short package. Ships with an optic.",
   "category": "Assault Rifles"
  },
  {
   "id": "svd",
   "name": "Dragunov SVD",
   "slot": "primary",
   "cls": "sniper",
   "unlock": 14,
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
    "ammo",
    "finish"
   ],
   "desc": "A semi-auto marksman's rifle with a classic wooden skeleton stock.",
   "category": "Sniper Rifles"
  },
  {
   "id": "m249",
   "name": "M249 SAW",
   "slot": "primary",
   "cls": "lmg",
   "unlock": 16,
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
    "ammo",
    "finish"
   ],
   "desc": "A belt-fed squad automatic weapon with a 100-round box.",
   "category": "LMGs"
  },
  {
   "id": "ksg",
   "name": "KSG Bullpup",
   "slot": "primary",
   "cls": "shotgun",
   "unlock": 20,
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
    "ammo",
    "finish"
   ],
   "desc": "A bullpup pump shotgun with twin magazine tubes and huge capacity.",
   "category": "Shotguns"
  },
  {
   "id": "mcx",
   "name": "MCX Spear",
   "slot": "primary",
   "cls": "ar",
   "unlock": 23,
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
    "ammo",
    "finish"
   ],
   "desc": "A next-generation 6.8 mm rifle with a heavy punch and a folding stock.",
   "category": "Assault Rifles"
  },
  {
   "id": "m82",
   "name": "Barrett M82",
   "slot": "primary",
   "cls": "sniper",
   "unlock": 26,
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
    "ammo",
    "finish"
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
    "ammo",
    "finish"
   ],
   "desc": "A reliable .45 service pistol with a crisp trigger.",
   "category": "Pistols"
  },
  {
   "id": "python",
   "name": "Python .357",
   "slot": "secondary",
   "cls": "pistol",
   "unlock": 27,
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
    "ammo",
    "finish"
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
    "ammo",
    "finish"
   ],
   "desc": "The classic .45 sidearm, with heavy stopping power.",
   "category": "Pistols"
  },
  {
   "id": "glock18",
   "name": "Glock 18",
   "slot": "secondary",
   "cls": "pistol",
   "unlock": 3,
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
    "ammo",
    "finish"
   ],
   "desc": "A select-fire Glock that empties its magazine in a blink.",
   "category": "Pistols"
  },
  {
   "id": "deagle",
   "name": "Desert Eagle",
   "slot": "secondary",
   "cls": "pistol",
   "unlock": 9,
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
    "ammo",
    "finish"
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
    "zoom": 1.35
   },
   "desc": "Tiny tube dot, clear sight picture.",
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
    "ads_time": 1.12
   },
   "desc": "Classic 4x hunting-style scope.",
   "price": 500
  },
  {
   "id": "kobra",
   "name": "Kobra Reflex",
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
    "ads_time": 0.97
   },
   "desc": "Open reflex sight, fast to aim.",
   "price": 700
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
    "ads_time": 1.03
   },
   "desc": "Holographic window, quick target pickup.",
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
    "hip_spread": 0.97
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
    "ads_time": 1.2
   },
   "desc": "High magnification.",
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
    "ads_time": 1.07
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
    "move": 0.99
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
    "ads_time": 1.15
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
    "ads_time": 1.28,
    "move": 0.98
   },
   "desc": "Extreme range glass.",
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
    "recoil": 0.97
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
    "recoil": 0.85,
    "hip_spread": 1.05
   },
   "desc": "Less muzzle rise.",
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
    "range": 1.2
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
    "recoil": 0.9,
    "hip_spread": 0.9,
    "ads_spread": 1.05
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
    "recoil": 0.94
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
    "recoil": 0.78,
    "ads_time": 1.04
   },
   "desc": "Big recoil reduction.",
   "price": 1450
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
    "recoil": 0.74,
    "hip_spread": 1.1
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
    "range": 0.9,
    "ads_time": 0.97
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
    "ads_time": 1.1,
    "move": 0.97
   },
   "desc": "Long can: quiet and stable.",
   "price": 3050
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
    "hip_spread": 0.95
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
    "range": 0.85,
    "max_range": 0.9,
    "ads_time": 0.86,
    "move": 1.03,
    "hip_spread": 0.85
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
    "recoil": 0.95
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
    "range": 0.97
   },
   "desc": "Lighter, cools fast.",
   "price": 2100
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
    "damage": 1.03
   },
   "desc": "Precision-cut, very accurate.",
   "price": 2750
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
    "recoil": 0.87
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
    "hip_spread": 0.85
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
    "recoil": 0.92,
    "ads_time": 0.97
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
    "hip_spread": 0.9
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
    "recoil": 0.95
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
    "hip_spread": 0.65
   },
   "desc": "Tighter hip fire.",
   "price": 1350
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
    "recoil": 0.97
   },
   "desc": "C-clamp style control.",
   "price": 1600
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
    "recoil": 0.84,
    "ads_time": 1.05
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
    "ads_time": 1.06,
    "move": 0.96
   },
   "desc": "Heavy recoil control.",
   "price": 2850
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
   "name": "Lightweight Mag",
   "slot": "magazine",
   "unlock": 3,
   "classes": [
    "all"
   ],
   "mods": {
    "ads_time": 0.95,
    "reload": 0.95,
    "move": 1.01
   },
   "desc": "Polymer, quicker handling.",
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
    "reload": 0.7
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
    "ads_time": 1.1
   },
   "desc": "Huge capacity box mag.",
   "price": 3350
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
    "recoil": 0.85,
    "ads_time": 1.07,
    "move": 0.98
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
    "recoil": 0.82,
    "ads_time": 1.09,
    "move": 0.97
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
    "recoil": 0.9,
    "ads_time": 0.95
   },
   "desc": "Balanced all-rounder.",
   "price": 2600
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
    "hip_spread": 0.9
   },
   "desc": "Stripped for speed.",
   "price": 3500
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
    "hip_spread": 0.82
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
    "ads_time": 0.98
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
    "rangefinder": true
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
    "ads_time": 1.02
   },
   "desc": "Projects a lock-on halo: stronger aim assist.",
   "price": 2750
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
    "ads_spread": 0.9
   },
   "desc": "Neural fire-control: assist and accuracy.",
   "price": 4100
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
    "recoil": 0.93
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
    "ads_time": 1.02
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
    "reload": 0.9
   },
   "desc": "Spare rounds on the stock: faster reloads.",
   "price": 1450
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
    "recoil": 0.88,
    "move": 0.98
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
    "recoil": 0.82,
    "ads_spread": 0.9,
    "ads_time": 1.05
   },
   "desc": "Spinning gyro cancels recoil.",
   "price": 3800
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
    "ads_time": 0.96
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
    "recoil": 0.95,
    "ads_time": 1.03,
    "move": 0.98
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
    "recoil": 1.03
   },
   "desc": "Featherweight weave: fastest handling.",
   "price": 1900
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
    "hip_spread": 0.95
   },
   "desc": "Glowing cooling fins dump barrel heat.",
   "price": 2650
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
    "recoil": 0.85,
    "ads_time": 1.06
   },
   "desc": "Floating magnetic barrel damping.",
   "price": 3900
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
    "recoil": 0.96
   },
   "desc": "Soft overmold soaks up recoil.",
   "price": 400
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
    "ads_time": 0.94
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
   "id": "stipplegrip",
   "name": "Stippled Battle Grip",
   "slot": "grip",
   "unlock": 24,
   "classes": [
    "all"
   ],
   "mods": {
    "recoil": 0.92,
    "hip_spread": 0.95
   },
   "desc": "Aggressive texture, locked-in hold.",
   "price": 2500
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
    "reload": 0.95
   },
   "desc": "Reads your pulse and steadies the gun.",
   "price": 4400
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
    "ads_time": 0.98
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
    "reload": 0.88
   },
   "desc": "Wide ambidextrous wings.",
   "price": 2300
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
    "reload": 0.92
   },
   "desc": "Tuned gas system cycles faster.",
   "price": 3350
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
    "move": 0.98
   },
   "desc": "Motorised bolt: chambers by itself.",
   "price": 4650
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
    "rpm": 1.04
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
    "recoil": 0.97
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
    "hip_spread": 1.06
   },
   "desc": "Hair-light break: faster, twitchier.",
   "price": 2000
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
    "recoil": 1.08
   },
   "desc": "Fires on pull and release.",
   "price": 3150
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
    "rpm": 0.96
   },
   "desc": "Fire-control chip times each shot.",
   "price": 4500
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
    "max_range": 0.85
   },
   "desc": "More damage up close.",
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
    "ads_spread": 0.1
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
    "recoil": 0.9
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
    "recoil": 1.05
   },
   "desc": "Keeps damage at range.",
   "price": 1700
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
    "min_damage": 1.1
   },
   "desc": "Burning rounds.",
   "price": 2950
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
    "range": 1.1
   },
   "desc": "Precision loads.",
   "price": 3700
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
   "desc": "Get 10 kills from 50 m or more",
   "goal": 10,
   "level": 3,
   "finish": "fin_tan"
  },
  {
   "id": "headshot",
   "name": "Headhunter",
   "desc": "Get 15 headshot kills",
   "goal": 15,
   "level": 5,
   "finish": "fin_olive"
  },
  {
   "id": "jetkill",
   "name": "Sky Hunter",
   "desc": "Get 5 kills while flying on your jetpack",
   "goal": 5,
   "level": 8,
   "finish": "fin_urban"
  },
  {
   "id": "wallkill",
   "name": "Wall Runner",
   "desc": "Get 3 kills while wall running",
   "goal": 3,
   "level": 11,
   "finish": "fin_woodland"
  },
  {
   "id": "cqb",
   "name": "Close Quarters",
   "desc": "Get 15 kills within 8 m",
   "goal": 15,
   "level": 14,
   "finish": "fin_arctic"
  },
  {
   "id": "hipfire",
   "name": "Hip Shooter",
   "desc": "Get 15 kills without aiming down sights",
   "goal": 15,
   "level": 17,
   "finish": "fin_crimson"
  },
  {
   "id": "double",
   "name": "Double Down",
   "desc": "Get 5 double kills (2 kills within 3 s)",
   "goal": 5,
   "level": 20,
   "finish": "fin_carbon"
  },
  {
   "id": "above",
   "name": "Death From Above",
   "desc": "Get 5 kills on enemies at least 6 m below you",
   "goal": 5,
   "level": 24,
   "finish": "fin_cobalt"
  },
  {
   "id": "antiair",
   "name": "Anti-Air",
   "desc": "Get 5 kills on enemies in mid-air",
   "goal": 5,
   "level": 28,
   "finish": "fin_damascus"
  },
  {
   "id": "clutch",
   "name": "Clutch",
   "desc": "Get 5 kills with less than 35 health",
   "goal": 5,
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
