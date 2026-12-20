# Built-in default game data. Generated - edit the data pack's data/game_data.json to override.
extends RefCounted

const DATA = {
 "version": 1,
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
    "underbarrel",
    "magazine",
    "stock",
    "finish"
   ]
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
    "underbarrel",
    "magazine",
    "stock",
    "finish"
   ]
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
    "underbarrel",
    "magazine",
    "stock",
    "finish"
   ]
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
    "underbarrel",
    "magazine",
    "stock",
    "finish"
   ]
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
    "underbarrel",
    "magazine",
    "stock",
    "finish"
   ]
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
    "underbarrel",
    "magazine",
    "stock",
    "finish"
   ]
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
    "underbarrel",
    "magazine",
    "stock",
    "finish"
   ]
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
    "underbarrel",
    "magazine",
    "stock",
    "finish"
   ]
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
    "underbarrel",
    "magazine",
    "stock",
    "finish"
   ]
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
    "underbarrel",
    "magazine",
    "stock",
    "finish"
   ]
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
    "underbarrel",
    "magazine",
    "stock",
    "finish"
   ]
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
    "magazine",
    "finish"
   ]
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
    "magazine",
    "finish"
   ]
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
    "magazine",
    "finish"
   ]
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
   "desc": "Standard sights."
  },
  {
   "id": "reddot",
   "name": "Red Dot",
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
   "desc": "Clean dot, light zoom."
  },
  {
   "id": "holo",
   "name": "Holo Sight",
   "slot": "optic",
   "unlock": 4,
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
   "desc": "Wide window, quick target pickup."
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
   "desc": "Long range magnified optic."
  },
  {
   "id": "acog",
   "name": "3x ACOG",
   "slot": "optic",
   "unlock": 7,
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
   "desc": "Mid-range magnification."
  },
  {
   "id": "scope8",
   "name": "8x Scope",
   "slot": "optic",
   "unlock": 8,
   "classes": [
    "sniper"
   ],
   "mods": {
    "zoom": 7.0,
    "ads_time": 1.2
   },
   "desc": "Extreme magnification."
  },
  {
   "id": "nomuzzle",
   "name": "No Muzzle",
   "slot": "muzzle",
   "unlock": 1,
   "classes": [
    "all"
   ],
   "mods": {},
   "desc": "Bare muzzle."
  },
  {
   "id": "comp",
   "name": "Compensator",
   "slot": "muzzle",
   "unlock": 3,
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
   "desc": "Less recoil."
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
   "desc": "Tighter pellet spread."
  },
  {
   "id": "suppressor",
   "name": "Suppressor",
   "slot": "muzzle",
   "unlock": 6,
   "classes": [
    "all"
   ],
   "mods": {
    "suppressed": true,
    "range": 0.85,
    "max_range": 0.9,
    "recoil": 0.94
   },
   "desc": "Hidden from radar, bots hear you less."
  },
  {
   "id": "brake",
   "name": "Muzzle Brake",
   "slot": "muzzle",
   "unlock": 10,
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
   "desc": "Big recoil reduction."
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
   "desc": "Factory barrel."
  },
  {
   "id": "longbarrel",
   "name": "Long Barrel",
   "slot": "barrel",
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
    "range": 1.25,
    "max_range": 1.2,
    "ads_time": 1.08,
    "move": 0.98,
    "hip_spread": 0.95
   },
   "desc": "More range, slower handling."
  },
  {
   "id": "shortbarrel",
   "name": "Short Barrel",
   "slot": "barrel",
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
    "range": 0.85,
    "max_range": 0.9,
    "ads_time": 0.86,
    "move": 1.03,
    "hip_spread": 0.85
   },
   "desc": "Fast handling, less range."
  },
  {
   "id": "heavybarrel",
   "name": "Heavy Barrel",
   "slot": "barrel",
   "unlock": 12,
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
   "desc": "More damage, heavy."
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
   "desc": "Nothing mounted."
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
   "desc": "Steadier sustained fire."
  },
  {
   "id": "agrip",
   "name": "Angled Grip",
   "slot": "underbarrel",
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
    "ads_time": 0.9,
    "recoil": 0.95
   },
   "desc": "Faster aim down sights."
  },
  {
   "id": "laser",
   "name": "Tactical Laser",
   "slot": "underbarrel",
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
    "hip_spread": 0.65
   },
   "desc": "Tighter hip fire."
  },
  {
   "id": "bipod",
   "name": "Bipod",
   "slot": "underbarrel",
   "unlock": 13,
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
   "desc": "Heavy recoil control."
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
   "desc": "Factory magazine."
  },
  {
   "id": "extmag",
   "name": "Extended Mag",
   "slot": "magazine",
   "unlock": 5,
   "classes": [
    "all"
   ],
   "mods": {
    "mag_mult": 1.5,
    "reload": 1.15,
    "ads_time": 1.04
   },
   "desc": "+50% capacity."
  },
  {
   "id": "fastmag",
   "name": "Fast Mag",
   "slot": "magazine",
   "unlock": 10,
   "classes": [
    "all"
   ],
   "mods": {
    "reload": 0.7
   },
   "desc": "30% faster reloads."
  },
  {
   "id": "drum",
   "name": "Drum Mag",
   "slot": "magazine",
   "unlock": 14,
   "classes": [
    "ar",
    "smg",
    "lmg"
   ],
   "mods": {
    "mag_mult": 2.0,
    "reload": 1.35,
    "move": 0.95,
    "ads_time": 1.08
   },
   "desc": "Double capacity, heavy."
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
   "desc": "Factory stock."
  },
  {
   "id": "lightstock",
   "name": "Light Stock",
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
   "desc": "Move and aim faster."
  },
  {
   "id": "heavystock",
   "name": "Heavy Stock",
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
   "desc": "Less recoil, slower."
  },
  {
   "id": "fin_black",
   "name": "Black Finish",
   "slot": "finish",
   "unlock": 1,
   "classes": [
    "all"
   ],
   "mods": {
    "color": "#232427"
   },
   "desc": "Default finish."
  },
  {
   "id": "fin_tan",
   "name": "Desert Tan",
   "slot": "finish",
   "unlock": 5,
   "classes": [
    "all"
   ],
   "mods": {
    "color": "#8a7550"
   },
   "desc": "Gun finish."
  },
  {
   "id": "fin_olive",
   "name": "Olive Drab",
   "slot": "finish",
   "unlock": 8,
   "classes": [
    "all"
   ],
   "mods": {
    "color": "#4c5a3a"
   },
   "desc": "Gun finish."
  },
  {
   "id": "fin_urban",
   "name": "Urban Grey",
   "slot": "finish",
   "unlock": 12,
   "classes": [
    "all"
   ],
   "mods": {
    "color": "#6f747a"
   },
   "desc": "Gun finish."
  },
  {
   "id": "fin_gold",
   "name": "Gold Mastery",
   "slot": "finish",
   "unlock": 15,
   "classes": [
    "all"
   ],
   "mods": {
    "color": "#d4ab4a"
   },
   "desc": "Max level reward."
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
