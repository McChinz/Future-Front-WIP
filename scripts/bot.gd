class_name Bot
extends RefCounted
## Plain data object for one AI soldier. Logic lives in match.gd for speed.

var id: int = 0
var team: int = 0
var callsign: String = ""
var is_player: bool = false
var alive: bool = true
var hp: float = 100.0
var last_hit: float = -100.0
var pos: Vector3 = Vector3.ZERO
var yaw: float = 0.0
var moving: bool = false
var crouching: bool = false
var weapon: Dictionary = {}
const RUSHER := 0
const RIFLEMAN := 1
const FLANKER := 2
const ANCHOR := 3
const ROOF := 4
const ROLE_NAMES := ["Rusher", "Rifleman", "Flanker", "Anchor", "Roof sniper"]

var role: int = 1
var gun_id: String = "m4"
var on_roof: bool = false
var flying: bool = false
var fly_t: float = 0.0
var fly_from: Vector3 = Vector3.ZERO
var fly_to: Vector3 = Vector3.ZERO
var perch: int = -1
var hop_t: float = -1.0
var hop_cd: float = 3.0
var flanked: bool = false
var mm_i: int = 0
var gun_i: int = 0
var flash_on: bool = false
var jet_on: bool = false
var fuel: float = 100.0        # jetpack: hops and roof flights spend it, it refills on the ground
var fuel_cd: float = 0.0
var lift_state: int = 0        # skyscraper lift: 0 none, 1 walk in, 2 wait, 3 ride, 4 walk to the perch
var lift_stop: int = -1
var lift_wp: Array = []
var lift_t: float = 0.0
var has_cover: bool = false    # crouched behind a car
var cover_pt: Vector3 = Vector3.ZERO
var cover_t: float = 0.0
var peek_t: float = 0.0
var detour_t: float = 0.0      # side-stepping round a car in the way
var detour_dir: Vector3 = Vector3.ZERO
var settled: bool = false
var offset: Vector2 = Vector2.ZERO
var cur_node: int = 0
var next_node: int = 0
var goal: int = 0
var base_y: float = 0.0       # ground height under the bot (roads climb and dip)
var in_spawn: bool = true
var hold_t: float = 0.0
var speed: float = 5.0

var target = null            # Bot or player
var target_seen_t: float = 0.0
var last_seen: Vector3 = Vector3.ZERO
var engage_t: float = 0.0
var react_t: float = 0.0
var fire_cd: float = 0.0
var burst_left: int = 0
var lost_t: float = 0.0
var think_t: float = 0.0
var strafe_dir: float = 1.0
var strafe_t: float = 0.0
var last_fired: float = -100.0
var suppressed: bool = false

# squad play
var squad: int = -1          # index into match.squads (-1 = lone roof sniper)
var slot: int = 0            # position within the squad
var support_node: int = -1   # where to go to back up / flank the squad's fight
var support_ver: int = -1
var pinned_t: float = 0.0    # under fire: stay down
var emp_t: float = 0.0       # hit by an EMP: optics and fire control glitching
var frags: int = 1
var emps: int = 0
var throw_cd: float = 0.0
# progression / class / armour
var level: int = 1
var cls: String = "assault"
var armor: String = "medium"
var max_hp: float = 100.0
var downed_t: float = 0.0     # > 0: down and waiting for a medic
var revive_tgt = null         # support: the teammate being saved (Bot or player)
var revive_t: float = 0.0
var tac_left: int = 0         # ammo packs / radars left

var kills: int = 0
var player_dmg: float = 0.0
var death_t: float = 0.0
var flash_t: float = 0.0
var walk_phase: float = 0.0

var swing: float = 0.0
var fall: float = 0.0
