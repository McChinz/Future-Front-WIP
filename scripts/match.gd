extends Node3D
## One 100v100 match: city, 199 bots + the player, AI personalities, combat, grenades, effects, spectating.

const CityGen = preload("res://scripts/city.gd")
const MountainGen = preload("res://scripts/mountain.gd")
const SkyFX = preload("res://scripts/skyfx.gd")
const WeatherFX = preload("res://scripts/weather.gd")
const HudScript = preload("res://scripts/hud.gd")

signal finished(result: Dictionary)

var TEAM_SIZE := 200          # set per map (200v200 city, 100v100 mountain)
var mode := "war"             # "war" (one life) or "dom" (domination: 5 flags, respawns)
var dom: Domination = null
var force_mode := -1
var dom_respawn_t := -1.0
var _autotest_killed := false
const BOT_RESPAWN := 7.0
const PLAYER_RESPAWN := 6.0
var MATCH_TIME := 900.0
var HUNT_TIME := 200.0
var map_id := 0               # 0 Neon District (city), 1 Summit Vault (mountain), 2 firing range
var is_range := false         # set by range.gd (no bots, no score, no rewards)
var is_day := false
var entries: Array = [[], []]
var force_map := -1           # screenshot tool overrides
const OOB_TIME := 10.0
var oob_t := -1.0
var force_day := -1
var force_weather := -1
var weather: Node3D
var _env: Environment
var _sun: DirectionalLight3D
var _psm: ProceduralSkyMaterial
var _skym: ShaderMaterial
const DIFF_ACC := [0.16, 0.24, 0.32, 0.41]
const DIFF_REACT := [0.9, 0.62, 0.45, 0.32]
const DIFF_PDMG := [0.5, 0.72, 0.9, 1.0]
const DIFF_THINK := [0.34, 0.28, 0.23, 0.19]
const TEAM_COLORS := [Color(0.10, 0.14, 0.26), Color(0.26, 0.07, 0.10)]
const GEAR_COLORS := [Color(0.62, 0.67, 0.74), Color(0.15, 0.15, 0.17)]   # white-blue vs black exo armour
const TEAM_NAMES := ["BLUE", "RED"]
const FRAG := {"id": "frag", "name": "Frag Grenade", "headshot": 1.0}
const EMP_RADIUS := 15.0
const EMP_TIME := 6.0
const ROLE_WEAPONS := [
	{"smg": 45.0, "shotgun": 25.0, "ar": 30.0},
	{"ar": 55.0, "lmg": 12.0, "smg": 15.0, "dmr": 10.0, "shotgun": 8.0},
	{"smg": 40.0, "ar": 50.0, "shotgun": 10.0},
	{"lmg": 45.0, "ar": 40.0, "dmr": 15.0},
	{"sniper": 60.0, "dmr": 40.0},
]
const ROLE_SHARE := [0.20, 0.38, 0.14, 0.12, 0.16]

var main_ref = null
var city
var hud
var player: PlayerController
var street_lights: Array = []   # pool of OmniLights that follow the player to the nearest lamp heads
var street_light_t := 0.0
var teams: Array = [[], []]
var all_bots: Array = []
var alive_count: Array = [0, 0]
var rng := RandomNumberGenerator.new()
var difficulty: int = 1
var elapsed: float = 0.0
var time_left: float = 900.0
var ended: bool = false
var end_timer: float = 0.0
var outcome: String = ""
var spec_cam: Camera3D
var spec_bot: Bot = null
var fast_forward: bool = false
var killed_by: String = ""
var sound_budget: int = 0
var _hit_sfx_frame: int = -1

var tracers: Array = []
var tracer_data: Array = []
var tracer_i: int = 0
var puffs: Array = []
var puff_t: Array = []
var puff_i: int = 0
var grenades: Array = []
var emp_zones: Array = []     # {pos, t}
var ammo_packs: Array = []    # {pos, team, node, uses, t}
var radars: Array = []        # {pos, team, node, t, sweep, ring}
var pings: Array = []         # {pos, t, team (who sees it)}
var downed: Array = []        # bots and the player waiting for a revive
var player_down: Dictionary = {}
var player_bled := false
var revive_total := 0
var detected_t := -100.0
var squads: Array = []        # see _form_squads()
var _squad_t := 0.0
var fx: Array = []

var stats := {"kills": 0, "headshots": 0, "assists": 0, "damage": 0.0, "shots": 0, "hits": 0,
	"gun_kills": {}, "gun_heads": {}, "gun_damage": {}, "chal": {}}
var _last_kill_t: float = -100.0
var _autotest_t: float = 0.0

# MultiMesh rendering of all soldiers
var mm_upper: Array = []
var mm_leg_l: Array = []
var mm_leg_r: Array = []
var mm_marker: MultiMesh
var mm_flash: MultiMesh
var mm_jet: MultiMesh
var mm_guns: Array = [{}, {}]        # team -> gun_id -> MultiMesh
var gun_offsets: Dictionary = {}     # gun_id -> Transform3D (gun in soldier space)
var gun_muzzle: Dictionary = {}      # gun_id -> Vector3 (muzzle in soldier space)
var hidden_tr := Transform3D(Basis.from_scale(Vector3(0.0001, 0.0001, 0.0001)), Vector3(0, -50, 0))


func _ready() -> void:
	rng.randomize()
	difficulty = clampi(int(Game.setting("difficulty")), 0, 3)
	var ms := int(Game.setting("map"))
	map_id = ms if ms < 2 else rng.randi() % 2
	var ts := int(Game.setting("time"))
	is_day = ts == 1 or (ts == 2 and rng.randf() < 0.5)
	if force_map >= 0:
		map_id = force_map
	if force_day >= 0:
		is_day = force_day == 1
	Game.is_day = is_day
	city = MountainGen.new() if map_id == 1 else CityGen.new()
	TEAM_SIZE = int(city.team_size)
	MATCH_TIME = float(city.match_time)
	var md := int(Game.setting("mode")) if force_mode < 0 else force_mode
	mode = "dom" if md == 1 else "war"
	if mode == "dom":
		MATCH_TIME = 1500.0
	HUNT_TIME = MATCH_TIME * 0.22
	time_left = MATCH_TIME
	_environment()
	var t_build := Time.get_ticks_msec()
	city.build(self, rng.randi())
	print("MAP built in ", Time.get_ticks_msec() - t_build, " ms")
	var fx := SkyFX.new()
	fx.match_ref = self
	add_child(fx)
	weather = WeatherFX.new()
	add_child(weather)
	var wmode := int(Game.setting("weather")) if force_weather < 0 else force_weather
	weather.setup(self, _env, _sun, _psm, map_id == 1, is_day, wmode)
	print("WEATHER ", weather.NAMES[weather.state])
	for i: int in 8:
		var ol := OmniLight3D.new()
		ol.omni_range = 16.0
		ol.light_energy = 2.4
		ol.omni_attenuation = 1.4
		ol.shadow_enabled = false
		ol.light_specular = 0.6
		ol.visible = false
		add_child(ol)
		street_lights.append(ol)
	Game.make_3d_pool(self, 18)
	_make_pools()
	_spawn_player()
	_spawn_bots()
	if mode == "dom":
		dom = Domination.new(self)
		dom.setup()
		# everyone's first orders: the flags
		for sq: Dictionary in squads:
			sq["goal"] = _squad_goal(sq)
		for b: Bot in all_bots:
			b.goal = _pick_goal(b)
	_build_multimeshes()
	spec_cam = Camera3D.new()
	spec_cam.far = 700.0
	spec_cam.fov = 75.0
	add_child(spec_cam)
	player.cam.make_current()
	hud = HudScript.new()
	hud.match_ref = self
	add_child(hud)
	Game.play_ambience(true)
	if Game.autotest:
		Engine.time_scale = 4.0


func _exit_tree() -> void:
	Game.clear_3d_pool()
	Game.play_ambience(false)
	Engine.time_scale = 1.0


func _environment() -> void:
	var mood := rng.randi() % 3
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var psm := ProceduralSkyMaterial.new()
	var sun := DirectionalLight3D.new()
	var mountain := map_id == 1
	if is_day:
		psm.sky_top_color = Color(0.22, 0.42, 0.78) if not mountain else Color(0.25, 0.5, 0.9)
		psm.sky_horizon_color = Color(0.68, 0.74, 0.82) if mood != 2 else Color(0.85, 0.7, 0.55)
		sun.light_color = Color(1.0, 0.96, 0.88)
		sun.light_energy = 1.6 if not mountain else 1.25
		sun.rotation_degrees = Vector3(-52, 35 + mood * 40, 0)
		env.fog_light_color = Color(0.62, 0.68, 0.76) if not mountain else Color(0.8, 0.85, 0.92)
		# less flat fill, more sun: shadows and form read instead of a grey wash
		env.ambient_light_color = Color(0.58, 0.64, 0.76)
		env.ambient_light_energy = 0.85
		env.tonemap_exposure = 1.08 if not mountain else 0.85
		env.glow_intensity = 0.3
		env.glow_hdr_threshold = 1.2
		env.fog_density = 0.0017 if not mountain else 0.0032
	else:
		if mood == 0:      # neon night
			psm.sky_top_color = Color(0.02, 0.015, 0.05)
			psm.sky_horizon_color = Color(0.38, 0.07, 0.32)
			sun.light_color = Color(0.55, 0.6, 1.0)
			sun.light_energy = 0.38
			sun.rotation_degrees = Vector3(-48, 35, 0)
			env.fog_light_color = Color(0.22, 0.07, 0.24)
		elif mood == 1:    # acid haze
			psm.sky_top_color = Color(0.015, 0.04, 0.05)
			psm.sky_horizon_color = Color(0.06, 0.32, 0.30)
			sun.light_color = Color(0.55, 0.95, 0.9)
			sun.light_energy = 0.34
			sun.rotation_degrees = Vector3(-60, 60, 0)
			env.fog_light_color = Color(0.05, 0.20, 0.20)
		else:              # smog dusk
			psm.sky_top_color = Color(0.05, 0.03, 0.10)
			psm.sky_horizon_color = Color(0.70, 0.25, 0.18)
			sun.light_color = Color(1.0, 0.5, 0.4)
			sun.light_energy = 0.5
			sun.rotation_degrees = Vector3(-16, 110, 0)
			env.fog_light_color = Color(0.32, 0.12, 0.16)
		if mountain:       # cold moonlit snow
			psm.sky_top_color = Color(0.01, 0.02, 0.05)
			psm.sky_horizon_color = Color(0.10, 0.16, 0.30)
			sun.light_color = Color(0.6, 0.72, 1.0)
			sun.light_energy = 0.55
			env.fog_light_color = Color(0.12, 0.16, 0.26)
		env.ambient_light_color = Color(0.34, 0.32, 0.48) if not mountain else Color(0.32, 0.38, 0.52)
		env.ambient_light_energy = 0.75 if not mountain else 0.95
		env.tonemap_exposure = 1.15 if mountain else 1.05
		env.glow_intensity = 0.9 if mountain else 0.5
		env.glow_hdr_threshold = 0.85 if mountain else 1.1
		env.fog_density = 0.0045 if not mountain else 0.006
	psm.ground_horizon_color = psm.sky_horizon_color
	psm.ground_bottom_color = Color(0.02, 0.02, 0.03) if not is_day else Color(0.3, 0.3, 0.32)
	psm.sun_angle_max = 2.0 if not is_day else 20.0
	psm.sky_energy_multiplier = 1.0
	_skym = Look.sky_material(not is_day)
	Look.sync_sky(_skym, psm, 0.0)
	sky.sky_material = _skym
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 3.5
	env.fog_enabled = true
	env.fog_sky_affect = 0.2
	env.fog_aerial_perspective = 0.45       # distant blocks pick up the sky colour instead of flat grey
	env.glow_enabled = true
	env.glow_strength = 1.1
	env.glow_bloom = 0.04 if (is_day or mountain) else 0.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.1 if not is_day else 1.08
	env.adjustment_saturation = 1.15 if not is_day else 1.12
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	_env = env
	_sun = sun
	_psm = psm
	sun.shadow_enabled = bool(Game.setting("shadows"))
	sun.directional_shadow_max_distance = 70.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.shadow_blur = 1.5
	add_child(sun)


func _make_pools() -> void:
	var tm := StandardMaterial3D.new()
	tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	tm.albedo_color = Color(1.0, 0.82, 0.45, 0.85)
	var tmesh := BoxMesh.new()
	tmesh.size = Vector3(0.035, 0.035, 1.0)
	for i: int in 48:
		var mi := MeshInstance3D.new()
		mi.mesh = tmesh
		mi.material_override = tm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		tracers.append(mi)
		tracer_data.append({"a": Vector3.ZERO, "dir": Vector3.FORWARD, "len": 0.0, "t": 0.0, "on": false})
	var pmesh := SphereMesh.new()
	pmesh.radius = 0.12
	pmesh.height = 0.24
	pmesh.radial_segments = 8
	pmesh.rings = 4
	for i: int in 24:
		var mi := MeshInstance3D.new()
		mi.mesh = pmesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		puffs.append(mi)
		puff_t.append(0.0)


# ------------------------------------------------------------------ soldier rendering (MultiMesh)
func _mmi(mesh: Mesh, count: int, shadow: bool = false, mat: Material = null) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = maxi(count, 1)
	for i: int in mm.instance_count:
		mm.set_instance_transform(i, hidden_tr)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.custom_aabb = AABB(Vector3(-200, -60, -200), Vector3(900, 300, 900))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if mat != null:
		mi.material_override = mat
	add_child(mi)
	return mm


func _build_multimeshes() -> void:
	var hand := GunModel.soldier_hand()
	for t: int in 2:
		var meshes := GunModel.soldier_meshes(TEAM_COLORS[t], GEAR_COLORS[t])
		var n: int = teams[t].size()
		var up: Mesh = meshes.get("upper", BoxMesh.new())
		var ll: Mesh = meshes.get("leg_l", BoxMesh.new())
		var lr: Mesh = meshes.get("leg_r", BoxMesh.new())
		mm_upper.append(_mmi(up, n, true))
		mm_leg_l.append(_mmi(ll, n))
		mm_leg_r.append(_mmi(lr, n))
		# one MultiMesh per gun type carried by this team
		var counts := {}
		for b: Bot in teams[t]:
			b.gun_i = int(counts.get(b.gun_id, 0))
			counts[b.gun_id] = b.gun_i + 1
		var gun_mat := StandardMaterial3D.new()
		gun_mat.albedo_color = Color(0.09, 0.09, 0.1)
		gun_mat.metallic = 0.5
		gun_mat.roughness = 0.5
		for gid in counts.keys():
			mm_guns[t][gid] = _mmi(GunModel.lod_mesh(str(gid)), int(counts[gid]), false, gun_mat)
			if not gun_offsets.has(gid):
				var gm := GunModel.gun_meta(str(gid))
				var grip := GunModel._vec(gm.get("grip", [0, -0.08, 0.07]))
				var off := hand - grip
				gun_offsets[gid] = Transform3D(Basis(), off)
				var mzd: Dictionary = gm.get("muzzle_z", {})
				gun_muzzle[gid] = off + Vector3(0, 0, float(mzd.get("std", -0.5)) - 0.04)
	var pm := PrismMesh.new()
	pm.size = Vector3(0.28, 0.22, 0.05)
	var mk := StandardMaterial3D.new()
	mk.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mk.no_depth_test = true
	mk.albedo_color = Color(0.35, 0.65, 1.0)
	mk.render_priority = 10
	mm_marker = _mmi(pm, teams[0].size(), false, mk)
	var fs := SphereMesh.new()
	fs.radius = 0.5
	fs.height = 1.0
	fs.radial_segments = 8
	fs.rings = 4
	mm_flash = _mmi(fs, all_bots.size(), false, Game.glow_mat(Color(1.0, 0.72, 0.3), 6.0))
	var js := CylinderMesh.new()
	js.top_radius = 0.09
	js.bottom_radius = 0.01
	js.height = 0.7
	js.radial_segments = 8
	mm_jet = _mmi(js, all_bots.size(), false, Game.glow_mat(Color(0.45, 0.75, 1.0), 5.0))


func _bot_transform(b: Bot) -> Transform3D:
	var bas := Basis(Vector3.UP, b.yaw)
	if b.fall > 0.0:
		bas = bas * Basis(Vector3.RIGHT, b.fall)
	return Transform3D(bas, b.pos)


func _render_bot(b: Bot) -> void:
	var t := b.team
	var tr0 := _bot_transform(b)
	var crouch := 0.42 if (b.crouching and b.alive and not b.on_roof) else 0.0
	var tr := tr0
	tr.origin.y -= crouch
	var up_mm: MultiMesh = mm_upper[t]
	up_mm.set_instance_transform(b.mm_i, tr)
	var hip := Vector3(0, 0.9, 0)
	var sl := b.swing
	var sr := -b.swing
	if crouch > 0.0:
		sl = 1.25      # kneeling: one thigh forward, the other knee down
		sr = -0.35
	(mm_leg_l[t] as MultiMesh).set_instance_transform(b.mm_i, tr * Transform3D(Basis(Vector3.RIGHT, sl), hip))
	(mm_leg_r[t] as MultiMesh).set_instance_transform(b.mm_i, tr * Transform3D(Basis(Vector3.RIGHT, sr), hip))
	var gmm: MultiMesh = mm_guns[t][b.gun_id]
	var goff: Transform3D = gun_offsets[b.gun_id]
	gmm.set_instance_transform(b.gun_i, tr * goff)
	if t == 0:
		mm_marker.set_instance_transform(b.mm_i, Transform3D(Basis(Vector3.FORWARD, PI), b.pos + Vector3(0, 2.25 - crouch if b.alive else 0.9, 0)) if (b.alive or b.downed_t > 0.0) else hidden_tr)
	var fl := b.flash_t > 0.0 and b.alive
	if fl or b.flash_on:
		b.flash_on = fl
		if fl:
			var gmo: Vector3 = gun_muzzle[b.gun_id]
			var mp: Vector3 = tr * gmo
			mm_flash.set_instance_transform(b.id, Transform3D(Basis().scaled(Vector3.ONE * rng.randf_range(0.14, 0.24)), mp))
		else:
			mm_flash.set_instance_transform(b.id, hidden_tr)
	var jet := (b.flying or b.hop_t >= 0.0) and b.alive
	if jet or b.jet_on:
		b.jet_on = jet
		if jet:
			mm_jet.set_instance_transform(b.id, tr * Transform3D(Basis(), Vector3(0, 0.85, 0.26)))
		else:
			mm_jet.set_instance_transform(b.id, hidden_tr)


func _hide_bot(b: Bot) -> void:
	var t := b.team
	(mm_upper[t] as MultiMesh).set_instance_transform(b.mm_i, hidden_tr)
	(mm_leg_l[t] as MultiMesh).set_instance_transform(b.mm_i, hidden_tr)
	(mm_leg_r[t] as MultiMesh).set_instance_transform(b.mm_i, hidden_tr)
	(mm_guns[t][b.gun_id] as MultiMesh).set_instance_transform(b.gun_i, hidden_tr)
	mm_flash.set_instance_transform(b.id, hidden_tr)
	mm_jet.set_instance_transform(b.id, hidden_tr)


# ------------------------------------------------------------------ spawning
func _spawn_x(team: int) -> float:
	if city.has_method("spawn_band"):
		var sb: Vector2 = city.spawn_band(team)
		return rng.randf_range(sb.x, sb.y)
	if team == 0:
		return rng.randf_range(-city.spawn_depth + 5.0, -6.0)
	return rng.randf_range(city.size + 6.0, city.size + city.spawn_depth - 5.0)


func _spawn_player() -> void:
	player = PlayerController.new()
	add_child(player)
	var z: float = city.size * 0.5 + rng.randf_range(-city.size * 0.22, city.size * 0.22)
	var sx: float = -city.spawn_depth * 0.5
	if city.has_method("spawn_band"):
		var sb: Vector2 = city.spawn_band(0)
		sx = (sb.x + sb.y) * 0.5
	var sy: float = 0.1
	if city.has_method("spawn_band"):
		sy = (city.net as RoadNet).height_at(sx, z) + 0.3
	player.setup(self, Vector3(sx, sy, z), -PI * 0.5)


func _weapon_for(role: int) -> String:
	var weights: Dictionary = ROLE_WEAPONS[role]
	var pool: Array = []
	var wsum := 0.0
	for id in Game.weapons_for_slot("primary"):
		var cls := str(Game.weapons[id]["cls"])
		if weights.has(cls) and GunModel.has_model(str(id)):
			pool.append(id)
			wsum += float(weights[cls])
	if pool.is_empty():
		return "m4"
	var r := rng.randf() * wsum
	for id in pool:
		r -= float(weights[str(Game.weapons[id]["cls"])])
		if r <= 0.0:
			return str(id)
	return str(pool[0])


func _pick_role() -> int:
	var r := rng.randf()
	for i: int in ROLE_SHARE.size():
		r -= float(ROLE_SHARE[i])
		if r <= 0.0:
			return i
	return Bot.RIFLEMAN


## Road nodes near each team's spawn edge (where bots enter the map).
func _find_entries() -> void:
	var net: RoadNet = city.net
	entries = [[], []]
	for i: int in net.pts.size():
		var p := net.pts[i]
		if p.y > 3.0 or p.x < -2.0 or p.x > city.size + 2.0:
			continue
		if p.x < city.size * 0.07:
			(entries[0] as Array).append(i)
		elif p.x > city.size * 0.93:
			(entries[1] as Array).append(i)
	for t: int in 2:
		if (entries[t] as Array).is_empty():
			var best := 0
			for j: int in net.pts.size():
				if (net.pts[j].x < net.pts[best].x) == (t == 0):
					best = j
			(entries[t] as Array).append(best)


func _spawn_bots() -> void:
	_find_entries()
	var names: Array = Game.bot_names.duplicate()
	names.shuffle()
	for team: int in 2:
		var count := TEAM_SIZE - (1 if team == 0 else 0)
		for i: int in count:
			var b := Bot.new()
			b.id = all_bots.size()
			b.team = team
			b.mm_i = i
			b.callsign = str(names[b.id % names.size()])
			if b.id >= names.size():
				b.callsign += "-" + str(b.id / names.size() + 1)
			b.role = _pick_role()
			if b.role == Bot.ROOF:
				b.perch = _claim_perch(team)
				if b.perch < 0:
					b.role = Bot.RIFLEMAN
			b.gun_id = _weapon_for(b.role)
			# every bot is its own player: a level, a class, an armour type and a custom-built gun
			b.level = clampi(int(round(pow(rng.randf(), 0.8) * float(Game.MAX_GUN_LEVEL - 1))) + 1, 1, Game.MAX_GUN_LEVEL)
			var cr := rng.randf()
			b.cls = "assault" if cr < 0.45 else ("support" if cr < 0.75 else "recon")
			if b.role == Bot.ROOF:
				b.cls = "recon" if rng.randf() < 0.6 else "assault"
			var ar := rng.randf()
			b.armor = "medium"
			if b.role == Bot.RUSHER or b.role == Bot.ROOF:
				b.armor = "light" if ar < 0.7 else "medium"
			elif b.role == Bot.ANCHOR:
				b.armor = "heavy" if ar < 0.6 else "medium"
			elif ar < 0.25:
				b.armor = "light"
			elif ar > 0.8:
				b.armor = "heavy"
			var ad: Dictionary = Game.ARMORS[b.armor]
			b.max_hp = float(ad["hp"])
			b.hp = b.max_hp
			b.weapon = Game.compute_stats(b.gun_id, Game.random_build(b.gun_id, b.level, Game.att_limit(b.cls), rng))
			b.speed = rng.randf_range(4.5, 5.5) * float(ad["speed"])
			if b.role == Bot.RUSHER:
				b.speed = rng.randf_range(6.0, 6.8) * float(ad["speed"])
			b.tac_left = 2 if b.cls != "assault" else 0
			b.offset = Vector2(rng.randf_range(-3.0, 3.0), rng.randf_range(-3.0, 3.0))
			b.frags = 1 if rng.randf() < 0.6 else 0
			b.emps = 1 if b.cls == "assault" and rng.randf() < 0.6 else 0
			b.think_t = rng.randf() * 0.3
			b.yaw = -PI * 0.5 if team == 0 else PI * 0.5
			b.strafe_t = rng.randf()
			b.hop_cd = rng.randf_range(2.0, 6.0)
			b.in_spawn = true
			teams[team].append(b)
			all_bots.append(b)
		alive_count[team] = TEAM_SIZE
		_form_squads(team)
	# place each squad together at one spawn entry, leaving together
	for b2: Bot in all_bots:
		var ents: Array = entries[b2.team]
		var en: int = ents[rng.randi() % ents.size()]
		var hold := rng.randf_range(0.0, 3.0)
		if b2.squad >= 0:
			var sq: Dictionary = squads[b2.squad]
			en = int(sq["entry"])
			hold = float(sq["start"]) + b2.slot * 0.35
		var np: Vector3 = city.net.pts[en]
		b2.pos = Vector3(_spawn_x(b2.team) + rng.randf_range(-3.0, 3.0), 0.0, clampf(np.z + rng.randf_range(-5.0, 5.0), 3.0, city.size - 3.0))
		b2.base_y = 0.0
		if city.has_method("spawn_band"):
			b2.base_y = (city.net as RoadNet).height_at(b2.pos.x, b2.pos.z)
			b2.pos.y = b2.base_y
		b2.next_node = en
		b2.cur_node = en
		b2.hold_t = hold
		b2.goal = _pick_goal(b2)


## Splits a team (minus the roof snipers, who work alone) into fire teams of 4-6.
## Each squad gets a job from its members' roles: assault, flank, hold (anchor) or line.
func _form_squads(team: int) -> void:
	var pool: Array = []
	for b: Bot in teams[team]:
		if b.role != Bot.ROOF:
			pool.append(b)
	pool.sort_custom(func(a: Bot, c: Bot) -> bool: return a.role < c.role)   # similar roles end up together
	var i := 0
	while i < pool.size():
		var n := mini(rng.randi_range(4, 6), pool.size() - i)
		if pool.size() - i - n < 3 and pool.size() - i - n > 0:
			n = pool.size() - i
		var members: Array = pool.slice(i, i + n)
		i += n
		var counts := [0, 0, 0, 0, 0]
		for m: Bot in members:
			counts[m.role] += 1
		var kind := "line"
		if counts[Bot.RUSHER] >= maxi(counts[Bot.FLANKER], counts[Bot.ANCHOR]) and counts[Bot.RUSHER] >= 2:
			kind = "assault"
		elif counts[Bot.FLANKER] >= 2:
			kind = "flank"
		elif counts[Bot.ANCHOR] >= 2:
			kind = "anchor"
		var sq := {"id": squads.size(), "team": team, "members": members, "leader": members[0], "kind": kind,
			"state": "move", "goal": -1, "contact": Vector3.ZERO, "contact_t": -100.0, "ver": 0, "size0": members.size(),
			"nade_cd": rng.randf_range(4.0, 10.0), "side": 1.0 if rng.randf() < 0.5 else -1.0,
			"entry": int((entries[team] as Array)[rng.randi() % (entries[team] as Array).size()]), "start": rng.randf_range(0.0, 3.0)}
		for k: int in members.size():
			var mb: Bot = members[k]
			mb.squad = squads.size()
			mb.slot = k
			if kind == "assault":
				mb.speed = minf(mb.speed, 6.0)   # rushers keep pace with their team instead of sprinting off alone
		squads.append(sq)
		sq["goal"] = _squad_goal(sq)


func _claim_perch(team: int) -> int:
	var cands: Array = []
	var perches: Array = city.perches
	for i: int in perches.size():
		var pr: Dictionary = perches[i]
		if bool(pr["taken"]):
			continue
		var p: Vector3 = pr["pos"]
		var frac := p.x / float(city.size)
		if team == 1:
			frac = 1.0 - frac
		if bool(pr.get("shared", false)) or (frac > 0.08 and frac < 0.6):
			cands.append(i)
	if cands.is_empty():
		return -1
	var pick: int = cands[rng.randi() % cands.size()]
	# the skyscraper is a prize: some snipers head for its lift perches first
	if rng.randf() < 0.4:
		for ci: int in cands:
			if (perches[ci] as Dictionary).has("lift"):
				pick = ci
				break
	perches[pick]["taken"] = true
	return pick


# ------------------------------------------------------------------ main loop
## Real light only from the 8 lamp heads closest to the camera (the rest glow + light pools).
func _place_street_lights() -> void:
	if city == null or city.lamp_lights.is_empty() or player == null or (is_day and map_id == 0):
		return
	var eye := player.cam.global_position
	var vc := get_viewport().get_camera_3d()
	if vc != null:
		eye = vc.global_position
	var best: Array = []
	for e: Array in city.lamp_lights:
		var d2 := eye.distance_squared_to(e[0])
		if d2 > 3600.0:
			continue
		best.append([d2, e])
	best.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	for i: int in street_lights.size():
		var ol: OmniLight3D = street_lights[i]
		if i < best.size():
			var e2: Array = best[i][1]
			ol.global_position = (e2[0] as Vector3) + Vector3(0, -0.4, 0)
			ol.light_color = e2[1]
			ol.visible = not _in_emp(e2[0]) or rng.randf() < 0.15
		else:
			ol.visible = false


func _physics_process(dt: float) -> void:
	elapsed += dt
	Look.sync_sky(_skym, _psm, float(weather.cloud) if weather != null else 0.0)
	sound_budget = 4
	street_light_t -= dt
	if street_light_t <= 0.0:
		street_light_t = 0.3 if emp_zones.is_empty() else 0.08
		_place_street_lights()
	for b: Bot in all_bots:
		if b.alive:
			_bot_update(b, dt)
			_render_bot(b)
		elif not b.settled:
			_bot_dead(b, dt)
	_update_fx(dt)
	_update_grenades(dt)
	_update_emp(dt)
	_update_class_gear(dt)
	_squad_t -= dt
	if _squad_t <= 0.0:
		_squad_t = 0.5
		for sq: Dictionary in squads:
			_squad_think(sq)
	if not player.alive and player_down.is_empty():
		_spectate(dt)
		if dom != null and dom_respawn_t >= 0.0 and not ended:
			dom_respawn_t -= dt
			hud.respawn_countdown(dom_respawn_t)
			if dom_respawn_t <= 0.0:
				_respawn_player()
	if dom != null and not ended:
		dom.update(dt)
	if ended:
		end_timer -= dt / maxf(Engine.time_scale, 0.01)
		if end_timer <= 0.0:
			_finish()
		return
	time_left -= dt
	if time_left <= 0.0:
		time_left = 0.0
		_check_end()
	_check_bounds(dt)
	if Game.autotest:
		_autotest_step(dt)


## Return to battle: outside the play area a 10 s countdown runs, then the player is eliminated.
func _check_bounds(dt: float) -> void:
	if not city.has_method("in_bounds") or not player.alive or not player_down.is_empty():
		oob_t = -1.0
		hud.set_oob(-1.0)
		return
	if bool(city.in_bounds(player.pos)):
		if oob_t >= 0.0:
			oob_t = -1.0
			hud.set_oob(-1.0)
		return
	oob_t = maxf(oob_t, 0.0) + dt
	hud.set_oob(maxf(OOB_TIME - oob_t, 0.0))
	if oob_t >= OOB_TIME and not (Game.autotest or Game.shots):
		oob_t = -1.0
		hud.set_oob(-1.0)
		player.alive = false
		player.hp = 0.0
		player.vm_root.visible = false
		player_bled = true
		_player_killed(player, {"name": "Left the battle"}, false)


func _autotest_step(dt: float) -> void:
	_autotest_t += dt
	if int(_autotest_t * 2.0) != int((_autotest_t - dt) * 2.0):
		var fwd := Vector3(1, 0, 0)
		player_shot(player.cam.global_position, fwd, player.cur_stats(), player.cam.global_position, true)
		var aq := aim_assist_query(player.cam.global_position, fwd, 30.0)
		if not aq.is_empty():
			print("autotest: assist ok ", aq["dyaw"])
	if int(_autotest_t / 20.0) != int((_autotest_t - dt) / 20.0):
		var roofs := 0
		var flying := 0
		var lifting := 0
		var covering := 0
		for b: Bot in all_bots:
			if b.alive and b.on_roof:
				roofs += 1
			if b.alive and b.flying:
				flying += 1
			if b.alive and b.lift_state > 0:
				lifting += 1
			if b.alive and b.has_cover:
				covering += 1
		print("autotest t=%.0f blue=%d red=%d on_roof=%d flying=%d lift=%d cover=%d" % [elapsed, int(alive_count[0]), int(alive_count[1]), roofs, flying, lifting, covering])
		if dom != null:
			var fl := ""
			for f: Dictionary in dom.flags:
				fl += "%s:%s(%d/%d) " % [f["name"], ["-", "B", "R"][int(f["owner"]) + 1], int(f["n"][0]), int(f["n"][1])]
			print("DOM points %d-%d  %s player alive=%s respawn=%.1f" % [int(dom.points[0]), int(dom.points[1]), fl, str(player.alive), dom_respawn_t])
	if _autotest_t > 20.0 and player.alive and (dom == null or not _autotest_killed):
		_autotest_killed = true
		player.alive = false
		_player_killed(player, FRAG, false)
	if _autotest_t > 25.0 and grenades.is_empty() and _autotest_t < 26.0:
		spawn_grenade(Vector3(10, 2, city.size * 0.5), Vector3(5, 3, 0), player)
	if _autotest_t > 30.0 and _autotest_t - dt <= 30.0:
		spawn_grenade(player.pos + Vector3(0, 2, 0), Vector3(4, 3, 0), player, "emp")
		print("AUTOTEST: squads ", squads.size(), " emp thrown")
	if _autotest_t > 120.0 and _autotest_t - dt <= 120.0:
		var lv := 0
		for b0: Bot in all_bots:
			lv += b0.level
		print("AUTOTEST: revives ", revive_total, " downed now ", downed.size(), " radars ", radars.size(), " ammo packs ", ammo_packs.size(), " avg bot level ", lv / maxi(all_bots.size(), 1))
	if _autotest_t > 34.0 and _autotest_t - dt <= 34.0:
		var engaged := 0
		for sq: Dictionary in squads:
			if str(sq["state"]) == "engage":
				engaged += 1
		print("AUTOTEST: emp zones ", emp_zones.size(), " player emp ", player.emp_t, " squads engaged ", engaged)


# ------------------------------------------------------------------ bot AI
func _node_world(n: int, b: Bot) -> Vector3:
	var net: RoadNet = city.net
	var k := clampf((net.hw[n] - 1.2) / 3.0, 0.0, 1.0)
	return net.pts[n] + Vector3(b.offset.x * k, 0.0, b.offset.y * k)


func _nearest_enemy_pos(b: Bot) -> Vector3:
	var best := Vector3.INF
	var bd := INF
	for e: Bot in teams[1 - b.team]:
		if not e.alive:
			continue
		var d := e.pos.distance_squared_to(b.pos)
		if d < bd:
			bd = d
			best = e.pos
	if b.team == 1 and player.alive and player.pos.distance_squared_to(b.pos) < bd:
		best = player.pos
	return best


func _pick_goal(b: Bot) -> int:
	if b.role == Bot.ROOF and b.perch >= 0:
		return int(city.perches[b.perch]["node"])
	if b.squad >= 0:
		var sq: Dictionary = squads[b.squad]
		if sq["leader"] == b:
			if int(sq["goal"]) < 0 or b.cur_node == int(sq["goal"]):
				sq["goal"] = _squad_goal(sq)
			return int(sq["goal"])
		return _follow_goal(b, sq)
	if dom != null:
		var fd2 := dom.flag_for(b.team, b.pos, b.role == Bot.ANCHOR)
		if not fd2.is_empty():
			return int(fd2["node"])
	var hunt := elapsed > HUNT_TIME and rng.randf() < 0.7
	if b.role == Bot.RUSHER and not b.in_spawn:
		hunt = true
	if b.role == Bot.FLANKER and b.flanked:
		hunt = true
	if hunt:
		var ep := _nearest_enemy_pos(b)
		if ep != Vector3.INF:
			return city.nearest_node(ep)
	if b.role == Bot.RUSHER:
		return _node_in(b, 0.5, 1.0, false)
	if b.role == Bot.FLANKER:
		return _node_in(b, 0.62, 0.88, true)
	if b.role == Bot.ANCHOR:
		return _node_in(b, 0.25, 0.38, false)
	return _node_in(b, 0.25, 0.75, false)


## Random road node whose progress toward the enemy side is between f0 and f1
## (edge = only nodes near the north/south flanks).
func _node_in(b: Bot, f0: float, f1: float, edge: bool) -> int:
	var net: RoadNet = city.net
	var s: float = city.size
	var n := net.pts.size()
	for t: int in 60:
		var i := rng.randi() % n
		var p := net.pts[i]
		var f := p.x / s
		if b.team == 1:
			f = 1.0 - f
		if f < f0 or f > f1:
			continue
		if edge and t < 45:
			var zf := p.z / s
			if zf > 0.25 and zf < 0.75:
				continue
		return i
	return rng.randi() % n


# ------------------------------------------------------------------ class gear: revives, ammo packs, radar
## Is a support player/bot of this team alive and close enough to come and help?
func _medic_near(team: int, p: Vector3, for_player: bool = false) -> bool:
	if team == 0 and player.alive and player.pclass == "support" and player.pos.distance_to(p) < 70.0 and not for_player:
		return true
	for m: Bot in teams[team]:
		if m.alive and m.cls == "support" and m.pos.distance_to(p) < 70.0:
			return true
	return false


## Downed teammate the player (a support) is close enough to revive.
func revive_candidate(p: Vector3):
	for d in downed:
		if d is Bot and (d as Bot).team == 0 and (d as Bot).downed_t > 0.0 and ((d as Bot).pos.distance_to(p) < 2.4):
			return d
	return null


func revive(who, by) -> void:
	if who is Bot:
		var b := who as Bot
		if b.downed_t <= 0.0:
			return
		b.downed_t = 0.0
		b.alive = true
		b.hp = b.max_hp * 0.45
		b.last_hit = elapsed
		b.fall = 0.0
		b.death_t = 0.0
		b.settled = false
		b.pos.y = b.base_y
		b.target = null
		b.hold_t = 1.0
		alive_count[b.team] = int(alive_count[b.team]) + 1
		downed.erase(b)
		revive_total += 1
		hud.add_killfeed(str(by.callsign), int(by.team), "REVIVE", b.callsign, b.team, false)
		if bool(by.is_player):
			hud.xp_popup("+150  REVIVE")
			stats["revives"] = int(stats.get("revives", 0)) + 1
	elif who == player and not player.alive:
		player_down = {}
		player.revived()
		hud.add_killfeed(str(by.callsign), 0, "REVIVE", "YOU", 0, false)
		spec_bot = null


## Support bot reviving: walk over, kneel for 3 s (exposed), get them up. Returns true while busy.
func _bot_revive_step(b: Bot, dt: float) -> bool:
	var t = b.revive_tgt
	var tp: Vector3
	var still_down := false
	if t is Bot:
		still_down = (t as Bot).downed_t > 0.0
		tp = (t as Bot).pos
	else:
		still_down = not player.alive and player.downed_t > 0.0
		tp = player.pos
	if not still_down or (b.target != null and b.target.pos.distance_to(b.pos) < 12.0):
		b.revive_tgt = null
		b.revive_t = 0.0
		return false
	var to := tp - b.pos
	to.y = 0.0
	var d := to.length()
	if d > 1.6:
		if d < 8.0:
			var step := minf(b.speed * 1.2 * dt, d - 1.4)
			b.pos += to / d * step
			b.moving = true
			b.yaw = atan2(-to.x, -to.z)
			b.walk_phase += dt * 11.0
			b.swing = sin(b.walk_phase) * 0.6
			return true
		b.goal = city.nearest_node(tp)
		b.hold_t = 0.0
		return false
	b.crouching = true
	b.moving = false
	b.swing = 0.0
	b.revive_t += dt
	if b.revive_t >= 3.0:
		revive(t, b)
		b.revive_tgt = null
		b.revive_t = 0.0
	return true


## A friendly ammo pack already sits within r metres (so support bots don't pile them up).
func _pack_near(p: Vector3, team: int, r: float) -> bool:
	for a: Dictionary in ammo_packs:
		if int(a["team"]) == team and (a["pos"] as Vector3).distance_squared_to(p) < r * r:
			return true
	return false


func spawn_ammo_pack(p: Vector3, team: int) -> void:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 2.0, 0), p + Vector3(0, -6.0, 0), 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var gp: Vector3 = hit["position"] if not hit.is_empty() else p
	var n := Node3D.new()
	add_child(n)
	n.global_position = gp
	var bx := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.55, 0.3, 0.38)
	bx.mesh = bm
	bx.material_override = Game.flat_mat(Color(0.25, 0.3, 0.22), 0.7, 0.3)
	bx.position.y = 0.15
	n.add_child(bx)
	var band := MeshInstance3D.new()
	var bb := BoxMesh.new()
	bb.size = Vector3(0.56, 0.06, 0.39)
	band.mesh = bb
	band.material_override = Game.glow_mat(Color(0.3, 1.0, 0.5) if team == 0 else Color(1.0, 0.4, 0.3), 2.2)
	band.position.y = 0.25
	n.add_child(band)
	var l := OmniLight3D.new()
	l.light_color = Color(0.3, 1.0, 0.5) if team == 0 else Color(1.0, 0.4, 0.3)
	l.light_energy = 0.8
	l.omni_range = 3.0
	l.position.y = 0.6
	n.add_child(l)
	ammo_packs.append({"pos": gp, "team": team, "node": n, "uses": 4, "t": 45.0})


func deploy_radar(p: Vector3, team: int) -> void:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 2.0, 0), p + Vector3(0, -6.0, 0), 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var gp: Vector3 = hit["position"] if not hit.is_empty() else p
	var col := Color(0.3, 0.8, 1.0) if team == 0 else Color(1.0, 0.3, 0.35)
	var n := Node3D.new()
	add_child(n)
	n.global_position = gp
	var mast := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.04
	cm.bottom_radius = 0.18
	cm.height = 1.1
	mast.mesh = cm
	mast.material_override = Game.flat_mat(Color(0.15, 0.16, 0.18), 0.6, 0.5)
	mast.position.y = 0.55
	n.add_child(mast)
	var dish := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(0.7, 0.18, 0.04)
	dish.mesh = dm
	dish.material_override = Game.glow_mat(col, 2.0)
	dish.position.y = 1.15
	dish.name = "dish"
	n.add_child(dish)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.96
	tm.outer_radius = 1.0
	tm.rings = 48
	ring.mesh = tm
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	rm.albedo_color = Color(col.r, col.g, col.b, 0.8)
	ring.material_override = rm
	ring.position.y = 0.15
	ring.visible = false
	n.add_child(ring)
	radars.append({"pos": gp, "team": team, "node": n, "t": 40.0, "sweep": 0.5, "ring": ring, "ring_t": 9.0})


const RADAR_R := 45.0


func _update_class_gear(dt: float) -> void:
	# downed bleed-out timers
	for i: int in range(downed.size() - 1, -1, -1):
		var b: Bot = downed[i]
		b.downed_t -= dt
		if b.downed_t <= 0.0:
			b.downed_t = 0.0
			downed.remove_at(i)
	if not player_down.is_empty():
		player.downed_t -= dt
		if player.downed_t <= 0.0:
			var pd := player_down
			player_down = {}
			player.downed_t = 0.0
			player_bled = true
			_player_killed(pd["killer"], pd["w"], bool(pd["head"]))
	# support bots go for downed teammates (player too)
	if int(elapsed * 2.0) != int((elapsed - dt) * 2.0):
		for d in downed:
			_call_medic(d as Bot, (d as Bot).team, (d as Bot).pos)
		if not player_down.is_empty():
			_call_medic(null, 0, player.pos)
	# ammo packs
	for i2: int in range(ammo_packs.size() - 1, -1, -1):
		var a: Dictionary = ammo_packs[i2]
		a["t"] = float(a["t"]) - dt
		var n: Node3D = a["node"]
		n.rotation.y += dt * 0.8
		if int(a["team"]) == 0 and player.alive and player.pos.distance_to(a["pos"]) < 2.0 and player.resupply():
			a["uses"] = int(a["uses"]) - 1
			Game.sfx("reload", -2.0, 1.2)
			hud.popup("AMMO RESUPPLIED", Color(0.5, 1.0, 0.6))
		if float(a["t"]) <= 0.0 or int(a["uses"]) <= 0:
			n.queue_free()
			ammo_packs.remove_at(i2)
	# radar sweeps
	for i3: int in range(radars.size() - 1, -1, -1):
		var r: Dictionary = radars[i3]
		r["t"] = float(r["t"]) - dt
		var n2: Node3D = r["node"]
		(n2.get_node("dish") as Node3D).rotation.y += dt * 3.0
		var ring: MeshInstance3D = r["ring"]
		r["ring_t"] = float(r["ring_t"]) + dt
		var rk := float(r["ring_t"]) / 1.2
		ring.visible = rk < 1.0
		if ring.visible:
			ring.scale = Vector3.ONE * maxf(rk * RADAR_R, 0.1)
			(ring.material_override as StandardMaterial3D).albedo_color.a = 0.8 * (1.0 - rk)
		r["sweep"] = float(r["sweep"]) - dt
		if float(r["sweep"]) <= 0.0:
			r["sweep"] = 3.0
			r["ring_t"] = 0.0
			_radar_sweep(r)
		if float(r["t"]) <= 0.0 or _in_emp(r["pos"]):
			if float(r["t"]) <= 0.0:
				n2.queue_free()
				radars.remove_at(i3)
	for i4: int in range(pings.size() - 1, -1, -1):
		if elapsed - float((pings[i4] as Dictionary)["t"]) > 3.5:
			pings.remove_at(i4)


func _call_medic(d: Bot, team: int, p: Vector3) -> void:
	var best: Bot = null
	var bd := 45.0
	for m: Bot in teams[team]:
		if not m.alive or m.cls != "support" or m.revive_tgt != null or m.on_roof or m.flying:
			continue
		if m.target != null and m.target.pos.distance_to(m.pos) < 15.0:
			continue
		var dd := m.pos.distance_to(p)
		if dd < bd:
			bd = dd
			best = m
	if best != null:
		best.revive_tgt = d if d != null else player
		best.revive_t = 0.0
		best.goal = city.nearest_node(p)
		best.hold_t = 0.0


func _radar_sweep(r: Dictionary) -> void:
	var team := int(r["team"])
	var p: Vector3 = r["pos"]
	Game.sfx3d("ui_move", p, -6.0, 0.5)
	var found: Array = []
	for e: Bot in teams[1 - team]:
		if e.alive and e.pos.distance_to(p) < RADAR_R:
			found.append(e.pos)
	if team == 1 and player.alive and player.pos.distance_to(p) < RADAR_R:
		found.append(player.pos)
		detected_t = elapsed
	for fp: Vector3 in found:
		pings.append({"pos": fp, "t": elapsed, "team": team})
	# the radar's team acts on it: nearby squads get a contact
	if not found.is_empty():
		for sq: Dictionary in squads:
			if int(sq["team"]) == team and not (sq["members"] as Array).is_empty() and ((sq["leader"] as Bot).pos.distance_to(p) < 120.0):
				var best: Vector3 = found[0]
				for fp2: Vector3 in found:
					if fp2.distance_to((sq["leader"] as Bot).pos) < best.distance_to((sq["leader"] as Bot).pos):
						best = fp2
				_squad_contact(sq, best)


# ------------------------------------------------------------------ squads
## Where the squad heads next, by its job.
func _squad_goal(sq: Dictionary) -> int:
	var leader: Bot = sq["leader"]
	if dom != null:
		var fd := dom.flag_for(leader.team, leader.pos, str(sq["kind"]) == "anchor")
		if not fd.is_empty():
			return int(fd["node"])
	if elapsed > HUNT_TIME and str(sq["kind"]) != "anchor":
		var c := _enemy_cluster(leader)
		if c != Vector3.INF:
			return city.nearest_node(c)
	match str(sq["kind"]):
		"assault":
			return _node_in(leader, 0.42, 0.85, false)
		"flank":
			return _node_in(leader, 0.45, 0.85, true)
		"anchor":
			return _node_in(leader, 0.24, 0.4, false)
	return _node_in(leader, 0.3, 0.7, false)


## Centre of the nearest group of enemies the squad knows about (closest few).
func _enemy_cluster(b: Bot) -> Vector3:
	var best: Array = []
	for e: Bot in teams[1 - b.team]:
		if e.alive and not e.on_roof:
			best.append([e.pos.distance_squared_to(b.pos), e.pos])
	if b.team == 1 and player.alive:
		best.append([player.pos.distance_squared_to(b.pos), player.pos])
	if best.is_empty():
		return Vector3.INF
	best.sort_custom(func(a: Array, c: Array) -> bool: return float(a[0]) < float(c[0]))
	var sum := Vector3.ZERO
	var n := mini(4, best.size())
	for i: int in n:
		sum += best[i][1] as Vector3
	return sum / float(n)


## A member's destination: stay with the leader while moving; during a fight, take a
## supporting / flanking position around the contact instead of running straight at it.
func _follow_goal(b: Bot, sq: Dictionary) -> int:
	var leader: Bot = sq["leader"]
	if str(sq["state"]) == "engage":
		if b.support_node < 0 or b.support_ver != int(sq["ver"]):
			b.support_node = _support_node(sq, b)
			b.support_ver = int(sq["ver"])
		return b.support_node
	return leader.cur_node


func _support_node(sq: Dictionary, b: Bot) -> int:
	var leader: Bot = sq["leader"]
	var c: Vector3 = sq["contact"]
	var away := leader.pos - c
	away.y = 0.0
	var dist := away.length()
	away = away / dist if dist > 0.5 else Vector3(-1.0 if b.team == 0 else 1.0, 0, 0)
	var perp := Vector3(-away.z, 0.0, away.x)
	var side := float(sq["side"]) * (1.0 if b.slot % 2 == 0 else -1.0)
	var lat := 9.0 + 5.0 * float(b.slot / 2)
	var back := clampf(dist * 0.6, 14.0, 32.0)
	match str(sq["kind"]):
		"flank":
			side = float(sq["side"])          # the whole team swings round one side
			lat = 24.0 + 4.0 * b.slot
			back = clampf(dist * 0.35, 8.0, 20.0)
		"assault":
			back = clampf(dist * 0.45, 10.0, 22.0)
		"anchor":
			back = clampf(dist * 0.8, 20.0, 40.0)
			lat *= 0.6
	return city.nearest_node(c + away * back + perp * side * lat)


## Squad brain, twice a second: who leads, whether we're fighting, keeping together,
## merging broken squads and calling grenades.
func _squad_think(sq: Dictionary) -> void:
	var members: Array = sq["members"]
	for i: int in range(members.size() - 1, -1, -1):
		if not (members[i] as Bot).alive:
			members.remove_at(i)
	if members.is_empty():
		return
	var leader: Bot = sq["leader"]
	if not leader.alive or not members.has(leader):
		leader = members[0]
		sq["leader"] = leader
		leader.goal = int(sq["goal"]) if int(sq["goal"]) >= 0 else _squad_goal(sq)
	for k: int in members.size():
		(members[k] as Bot).slot = k
	# shared contact: anyone fighting tells the rest
	var fighting := 0
	for m: Bot in members:
		if m.target != null and bool(m.target.alive):
			fighting += 1
			if elapsed - float(sq["contact_t"]) > 0.4:
				_squad_contact(sq, m.target.pos)
	var state := str(sq["state"])
	if state == "engage" and elapsed - float(sq["contact_t"]) > 7.0:
		# fight's gone quiet: sweep the last contact as a group, then carry on
		sq["state"] = "move"
		if str(sq["kind"]) != "anchor":
			sq["goal"] = city.nearest_node(sq["contact"])
			leader.goal = int(sq["goal"])
			leader.hold_t = 0.0
	# cohesion: the leader waits for stragglers; nobody runs off ahead alone
	if str(sq["state"]) == "move":
		var far := 0.0
		for m2: Bot in members:
			if m2 != leader and not m2.in_spawn:
				far = maxf(far, m2.pos.distance_to(leader.pos))
		if far > 20.0 and leader.target == null:
			leader.hold_t = maxf(leader.hold_t, 0.7)
		for m3: Bot in members:
			if m3 == leader or m3.target != null:
				continue
			m3.goal = leader.cur_node
			if m3.pos.distance_to(leader.pos) < 6.0 + m3.slot * 1.5:
				m3.hold_t = maxf(m3.hold_t, 0.5)
	# broken squad: join the nearest friendly squad
	if members.size() <= 2 and int(sq["size0"]) >= 4:
		var best: Dictionary = {}
		var bd := 130.0
		for o: Dictionary in squads:
			if o == sq or int(o["team"]) != int(sq["team"]) or (o["members"] as Array).size() < 2:
				continue
			var d := ((o["leader"] as Bot).pos).distance_to(leader.pos)
			if d < bd:
				bd = d
				best = o
		if not best.is_empty():
			for m4: Bot in members:
				m4.squad = int(best["id"])
				(best["members"] as Array).append(m4)
				m4.support_node = -1
				m4.goal = (best["leader"] as Bot).cur_node
			members.clear()
			return
	# class gear: recon drops a radar near the fight, support throws ammo for the team
	for m6: Bot in members:
		if m6.tac_left <= 0 or m6.on_roof or m6.in_spawn:
			continue
		if m6.cls == "recon" and (str(sq["state"]) == "engage" or rng.randf() < 0.02) and rng.randf() < 0.25:
			m6.tac_left -= 1
			deploy_radar(m6.pos, m6.team)
		elif m6.cls == "support" and str(sq["state"]) == "engage" and rng.randf() < 0.08 and not _pack_near(m6.pos, m6.team, 25.0):
			m6.tac_left -= 1
			spawn_ammo_pack(m6.pos + Vector3(rng.randf_range(-1.5, 1.5), 0, rng.randf_range(-1.5, 1.5)), m6.team)
	# grenades: soften up a dug-in enemy instead of charging it
	sq["nade_cd"] = float(sq["nade_cd"]) - 0.5
	if str(sq["state"]) == "engage" and float(sq["nade_cd"]) <= 0.0:
		for m5: Bot in members:
			if m5.target == null or (m5.frags <= 0 and m5.emps <= 0) or m5.engage_t < 1.5:
				continue
			var tp: Vector3 = m5.target.pos
			var d2 := m5.pos.distance_to(tp)
			if d2 < 10.0 or d2 > 30.0:
				continue
			var kind := "frag" if m5.frags > 0 else "emp"
			if m5.emps > 0 and (bool(m5.target.is_player) or rng.randf() < 0.4):
				kind = "emp"
			if kind == "frag":
				m5.frags -= 1
			else:
				m5.emps -= 1
			_bot_throw(m5, tp, kind)
			sq["nade_cd"] = rng.randf_range(9.0, 16.0)
			break


func _squad_contact(sq: Dictionary, p: Vector3) -> void:
	var c: Vector3 = sq["contact"]
	if str(sq["state"]) != "engage" or c.distance_to(p) > 15.0:
		sq["ver"] = int(sq["ver"]) + 1      # new fight: members pick fresh support positions
	sq["contact"] = p
	sq["contact_t"] = elapsed
	if str(sq["state"]) != "engage":
		sq["state"] = "engage"
		sq["side"] = 1.0 if rng.randf() < 0.5 else -1.0
		for m: Bot in (sq["members"] as Array):
			if m.target == null and not m.in_spawn:
				m.hold_t = 0.0
				m.goal = _follow_goal(m, sq)


## Lobs a grenade so it lands near p (flight time ~1.1 s).
func _bot_throw(b: Bot, p: Vector3, kind: String) -> void:
	var from := b.pos + Vector3(0, 1.7, 0)
	var t := 1.1
	var v := (p - from) / t
	v.y = (p.y + 0.3 - from.y) / t + 0.5 * 9.8 * t
	spawn_grenade(from, v, b, kind)
	Game.sfx3d("throw", from, -2.0)


func _bot_update(b: Bot, dt: float) -> void:
	b.moving = false
	b.think_t -= dt
	if b.think_t <= 0.0:
		b.think_t = float(DIFF_THINK[difficulty]) + rng.randf() * 0.08
		_bot_think(b)
	if b.flash_t > 0.0:
		b.flash_t -= dt
	if b.hp < b.max_hp and elapsed - b.last_hit > 6.0:
		b.hp = minf(b.max_hp, b.hp + 12.0 * dt * b.max_hp / 100.0)
	if b.revive_tgt != null:
		if _bot_revive_step(b, dt):
			return
	if b.emp_t > 0.0:
		b.emp_t -= dt
	if b.pinned_t > 0.0:
		b.pinned_t -= dt
	if b.flying:
		_bot_fly(b, dt)
		return
	if b.hop_t < 0.0:
		if b.fuel_cd > 0.0:
			b.fuel_cd -= dt
		else:
			b.fuel = minf(100.0, b.fuel + 16.0 * dt)
	var spd := b.speed
	if b.target != null:
		var tp: Vector3 = b.target.pos
		var to := tp - b.pos
		b.yaw = lerp_angle(b.yaw, atan2(-to.x, -to.z), clampf(dt * 9.0, 0.0, 1.0))
		b.engage_t += dt
		if b.react_t > 0.0:
			b.react_t -= dt
		else:
			b.fire_cd -= dt
			if b.fire_cd <= 0.0:
				_bot_fire(b)
		var d_t := to.length()
		var sq_kind := str(squads[b.squad]["kind"]) if b.squad >= 0 else ""
		if b.pinned_t > 0.0:
			spd = 0.0
		elif sq_kind == "assault":
			# bounding overwatch: half the team pushes while the other half covers, swapping every 3 s
			var phase := int(elapsed / 3.0 + float(b.squad) * 0.5) % 2
			spd *= 0.6 if (b.slot % 2 == phase and d_t > 12.0) else 0.0
		elif sq_kind == "flank" or (b.squad < 0 and b.role == Bot.FLANKER):
			spd *= 0.4 if d_t > 18.0 else 0.0
		elif b.role == Bot.RUSHER and b.squad < 0:
			spd *= 0.85
		else:
			spd = 0.0
		# take a knee behind cover when holding at range
		b.crouching = spd == 0.0 and d_t > 16.0 and b.role != Bot.RUSHER
		# behind a car: stay low, pop up to shoot now and then
		if b.has_cover:
			b.cover_t -= dt
			var cto := tp - b.cover_pt
			var flanked := cto.length() < 6.0
			if b.cover_t <= 0.0 or flanked:
				b.has_cover = false
			else:
				var to_c := b.cover_pt - b.pos
				to_c.y = 0.0
				if to_c.length() > 0.4:
					var mv := to_c.normalized() * minf(b.speed * dt, to_c.length())
					b.pos = city.push_out(b.pos + mv, 0.42)
					b.pos.y = b.base_y
					b.moving = true
				else:
					b.peek_t -= dt
					if b.peek_t <= 0.0:
						b.peek_t = rng.randf_range(1.0, 2.4)
					b.crouching = b.peek_t > 0.7
				spd = 0.0
		if not b.on_roof and not b.in_spawn and b.lift_state == 0 and not b.has_cover:
			b.strafe_t -= dt
			if b.strafe_t <= 0.0:
				b.strafe_t = rng.randf_range(0.5, 1.5)
				b.strafe_dir = float(rng.randi_range(-1, 1))
			if b.strafe_dir != 0.0 and b.target != null:
				var mult := 3.2 if b.role == Bot.RUSHER else 2.4
				var side := Vector3(-to.z, 0.0, to.x).normalized() * b.strafe_dir * mult * dt
				var keep_y := b.pos.y
				b.pos = city.net.clamp_lane(b.pos + side, b.cur_node, b.next_node)
				if city.has_method("push_out"):
					b.pos = city.push_out(b.pos, 0.42)
				b.pos.y = keep_y
				b.moving = true
	else:
		b.crouching = b.pinned_t > 0.0
		# no target yet but the squad is fighting: face the contact while holding so we spot it
		if b.squad >= 0 and b.hold_t > 0.0:
			var sq2: Dictionary = squads[b.squad]
			if str(sq2["state"]) == "engage":
				var tc: Vector3 = (sq2["contact"] as Vector3) - b.pos
				b.yaw = lerp_angle(b.yaw, atan2(-tc.x, -tc.z), clampf(dt * 5.0, 0.0, 1.0))
	if b.lift_state > 0:
		_bot_lift(b, dt)
		return
	if b.on_roof:
		b.swing = lerpf(b.swing, 0.0, clampf(dt * 10.0, 0.0, 1.0))
		return
	# rusher jet hops
	if b.role == Bot.RUSHER and not b.in_spawn and b.pinned_t <= 0.0 and b.armor != "heavy":
		if b.hop_t >= 0.0:
			b.hop_t += dt
			b.pos.y = b.base_y + sin(clampf(b.hop_t, 0.0, 1.0) * PI) * 2.6
			if b.hop_t >= 1.0:
				b.hop_t = -1.0
				b.pos.y = b.base_y
				b.hop_cd = rng.randf_range(3.0, 7.0)
		else:
			b.hop_cd -= dt
			if b.hop_cd <= 0.0 and b.moving == false and spd > 0.0 and b.fuel >= 35.0:
				b.hop_t = 0.0
				b.fuel -= 35.0
				b.fuel_cd = 1.5
	if b.hold_t > 0.0:
		b.hold_t -= dt
	elif spd > 0.0:
		_bot_path(b, dt, spd * (1.35 if b.hop_t >= 0.0 else 1.0))
	if b.moving:
		b.walk_phase += dt * 9.5 * (b.speed / 5.0)
		b.swing = sin(b.walk_phase) * 0.6
	else:
		b.swing = lerpf(b.swing, 0.0, clampf(dt * 10.0, 0.0, 1.0))


func _bot_fly(b: Bot, dt: float) -> void:
	b.fly_t += dt / 2.4
	var k := clampf(b.fly_t, 0.0, 1.0)
	var e := k * k * (3.0 - 2.0 * k)
	b.pos = b.fly_from.lerp(b.fly_to, e) + Vector3(0, sin(k * PI) * 5.0, 0)
	b.swing = 0.3
	if k >= 1.0:
		b.flying = false
		b.on_roof = true
		b.pos = b.fly_to
		b.yaw = float(city.perches[b.perch]["yaw"])


func _bot_path(b: Bot, dt: float, spd: float) -> void:
	var tgt := _node_world(b.next_node, b)
	var to := tgt - b.pos
	to.y = 0.0
	var d := to.length()
	var dy := tgt.y - b.base_y
	if d < 0.5:
		b.in_spawn = false
		b.cur_node = b.next_node
		if b.cur_node == b.goal:
			if b.role == Bot.ROOF and b.perch >= 0:
				var pr: Dictionary = city.perches[b.perch]
				if (pr.has("lift") or pr.has("stairs")) and city.get("tower_info") != null and not (city.tower_info as Dictionary).is_empty():
					_bot_lift_start(b, pr)
					return
				# a roof flight burns fuel by height: wait on the ground until there is enough
				var dh := (pr["pos"] as Vector3).y - b.pos.y
				var need := clampf(dh * 2.6 + 20.0, 30.0, 100.0)
				if b.fuel < need:
					b.hold_t = (need - b.fuel) / 16.0 + 0.5
					return
				b.fuel -= need
				b.fuel_cd = 2.0
				b.flying = true
				b.fly_t = 0.0
				b.fly_from = b.pos
				b.fly_to = pr["pos"]
				Game.sfx3d("jet", b.pos, 0.0, 0.9)
				return
			if b.squad >= 0:
				var sq3: Dictionary = squads[b.squad]
				if sq3["leader"] == b:
					var kind3 := str(sq3["kind"])
					b.hold_t = rng.randf_range(15.0, 30.0) if kind3 == "anchor" else (rng.randf_range(0.5, 2.0) if kind3 == "assault" else rng.randf_range(1.5, 4.0))
					if dom != null:
						b.hold_t = _dom_hold(b)
					sq3["goal"] = _squad_goal(sq3)
					b.goal = int(sq3["goal"])
				else:
					b.hold_t = rng.randf_range(0.4, 1.2) if str(sq3["state"]) != "engage" else rng.randf_range(2.0, 5.0)
					b.goal = _follow_goal(b, sq3)
				b.next_node = city.net.next_hop(b.cur_node, b.goal)
				return
			if b.role == Bot.FLANKER:
				b.flanked = true
			if b.role == Bot.RUSHER:
				b.hold_t = 0.0
			elif b.role == Bot.RIFLEMAN:
				b.hold_t = rng.randf_range(2.0, 8.0)
			elif b.role == Bot.ANCHOR:
				b.hold_t = rng.randf_range(18.0, 40.0)
			else:
				b.hold_t = rng.randf_range(1.0, 3.0)
			b.goal = _pick_goal(b)
		b.next_node = city.net.next_hop(b.cur_node, b.goal)
		if b.next_node == b.cur_node:
			b.hold_t = maxf(b.hold_t, 1.0)
			b.goal = _pick_goal(b)
		return
	var step := minf(spd * dt * clampf(1.0 - absf(dy) / maxf(d, 0.5) * 0.4, 0.55, 1.0), d)
	b.base_y += dy * (step / d)
	var y := b.pos.y
	var mv := to / d * step
	if b.detour_t > 0.0:
		b.detour_t -= dt
		mv = (mv * 0.35 + b.detour_dir * step).normalized() * step
	var want := b.pos + mv
	if b.hop_t < 0.0 and city.has_method("push_out"):
		var got: Vector3 = city.push_out(want, 0.42)
		# walked into a car: side-step round it, toward the end nearer the way we're going
		if (got - b.pos).length() < step * 0.35 and b.detour_t <= 0.0:
			var side := Vector3(-to.z, 0.0, to.x).normalized()
			var oc: Vector3 = city.obstacle_centre(want)
			b.detour_dir = side * (1.0 if side.dot(b.pos - oc) >= 0.0 else -1.0)
			b.detour_t = 0.9
		want = got
	b.pos = want
	b.pos.y = b.base_y if b.hop_t < 0.0 else y + dy * (step / d)
	b.moving = true
	if b.target == null:
		b.yaw = lerp_angle(b.yaw, atan2(-to.x, -to.z), clampf(dt * 7.0, 0.0, 1.0))


## Domination: how long a squad leader sits on the flag it reached (until it's ours, then a short guard).
func _dom_hold(b: Bot) -> float:
	for f: Dictionary in dom.flags:
		if int(f["node"]) == b.cur_node:
			if int(f["owner"]) != b.team:
				return rng.randf_range(2.0, 3.5)       # keep capturing; re-checked when this runs out
			return rng.randf_range(4.0, 10.0)
	return rng.randf_range(0.5, 2.0)


## Domination respawns: back at base or at a flag the team holds.
func _respawn_bot(b: Bot) -> void:
	b.alive = true
	b.hp = b.max_hp
	b.death_t = 0.0
	b.fall = 0.0
	b.settled = false
	b.target = null
	b.lost_t = 0.0
	b.flying = false
	b.on_roof = false
	b.lift_state = 0
	b.has_cover = false
	b.hold_t = rng.randf_range(0.0, 1.0)
	b.downed_t = 0.0
	b.hop_t = -1.0
	b.fuel = 100.0
	b.pinned_t = 0.0
	b.crouching = false
	b.frags = 1 if rng.randf() < 0.6 else 0
	var sp := dom.spawn_point(b.team) if rng.randf() < 0.6 else Vector3.INF
	if sp == Vector3.INF:
		var ents: Array = entries[b.team]
		var en: int = ents[rng.randi() % ents.size()]
		var np: Vector3 = city.net.pts[en]
		b.pos = Vector3(_spawn_x(b.team) + rng.randf_range(-3.0, 3.0), 0.0, clampf(np.z + rng.randf_range(-5.0, 5.0), 3.0, city.size - 3.0))
		b.base_y = 0.0
		if city.has_method("spawn_band"):
			b.base_y = (city.net as RoadNet).height_at(b.pos.x, b.pos.z)
		b.pos.y = b.base_y
		b.cur_node = en
		b.next_node = en
		b.in_spawn = true
	else:
		var n: int = city.nearest_node(sp)
		b.cur_node = n
		b.next_node = n
		b.base_y = (city.net.pts[n] as Vector3).y
		b.pos = Vector3(sp.x, b.base_y, sp.z)
		b.in_spawn = false
	if b.role == Bot.ROOF:
		if b.perch >= 0:
			city.perches[b.perch]["taken"] = false
		b.perch = _claim_perch(b.team)
		if b.perch < 0:
			b.role = Bot.RIFLEMAN
	if b.squad >= 0:
		var mem: Array = squads[b.squad]["members"]
		if not mem.has(b):
			mem.append(b)
	alive_count[b.team] = int(alive_count[b.team]) + 1
	b.goal = _pick_goal(b)


func _respawn_player() -> void:
	dom_respawn_t = -1.0
	var sp := dom.spawn_point(0) if rng.randf() < 0.5 else Vector3.INF
	var z: float = city.size * 0.5 + rng.randf_range(-city.size * 0.25, city.size * 0.25)
	var pos := Vector3.ZERO
	if sp == Vector3.INF:
		var sb: Vector2 = city.spawn_band(0) if city.has_method("spawn_band") else Vector2(-city.spawn_depth, -4.0)
		var sx := (sb.x + sb.y) * 0.5
		pos = Vector3(sx, (city.net as RoadNet).height_at(sx, z) + 0.3, z)
	else:
		pos = sp + Vector3(0, 0.4, 0)
	player.respawn(pos, -PI * 0.5)
	alive_count[0] = int(alive_count[0]) + 1
	player_bled = false
	player.cam.make_current()
	if OS.get_name() != "Android" and not Game.autotest and not Game.shots:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hud.on_player_respawned()
	if Game.autotest:
		print("DOM player respawned at ", pos)


## Skyscraper lift for roof/window snipers: walk into the lobby, call and ride the car, walk to the perch.
func _bot_lift_start(b: Bot, pr: Dictionary) -> void:
	var ti: Dictionary = city.tower_info
	b.lift_t = 0.0
	# window perches on skipped floors are stairs-only; lift perches up to floor 9 are a coin toss
	var floor_n := int(pr["stairs"]) if pr.has("stairs") else int(Skyscraper.SERVED[int(pr["lift"])])
	if pr.has("stairs") or (floor_n <= 9 and rng.randf() < 0.4):
		var route: Array = ti["stairs"]
		var wp: Array = [ti["entry"], (route[0] as Array)[0]]
		for k: int in floor_n:
			wp.append_array(route[k] as Array)
		wp.append(pr["pos"])
		b.lift_wp = wp
		b.lift_state = 4
		if Game.autotest:
			print("STAIRS %s climbing to floor %d" % [b.callsign, floor_n])
		return
	b.lift_state = 1
	b.lift_stop = int(pr["lift"])
	b.lift_wp = [ti["entry"], ti["door"]]
	if Game.autotest:
		print("LIFT %s heading for stop %d" % [b.callsign, b.lift_stop])


func _bot_walk_wp(b: Bot, dt: float, spd: float) -> bool:
	if b.lift_wp.is_empty():
		return true
	var tgt: Vector3 = b.lift_wp[0]
	var to := tgt - b.pos
	var dy := to.y
	to.y = 0.0
	var d := to.length()
	if d < 0.3:
		b.pos.y = tgt.y
		b.base_y = tgt.y
		b.lift_wp.pop_front()
		return b.lift_wp.is_empty()
	var stp := minf(spd * dt, d)
	b.pos += to / d * stp
	# climb or drop with the walk (stairs), not in one jump
	b.pos.y += dy * (stp / d)
	b.base_y = b.pos.y
	b.moving = true
	if b.target == null:
		b.yaw = lerp_angle(b.yaw, atan2(-to.x, -to.z), clampf(dt * 8.0, 0.0, 1.0))
	return false


func _bot_lift(b: Bot, dt: float) -> void:
	var ti: Dictionary = city.tower_info
	var car: Elevator = ti["car"]
	b.lift_t += dt
	if b.lift_t > 90.0 or car == null:
		# something went wrong: settle at the perch
		b.lift_state = 0
		b.pos = city.perches[b.perch]["pos"]
		b.on_roof = true
		return
	var spd := b.speed * 0.8
	match b.lift_state:
		1:
			if _bot_walk_wp(b, dt, spd):
				b.lift_state = 2
		2:
			if car.target < 0 and car.at == 0:
				var cp := car.global_position
				b.lift_wp = [Vector3(cp.x + rng.randf_range(-0.6, 0.6), cp.y, cp.z + rng.randf_range(-0.6, 0.3))]
				b.lift_state = 3
			elif car.target < 0:
				car.bot_call(0)
		3:
			var cp2 := car.global_position
			if not b.lift_wp.is_empty():
				if _bot_walk_wp(b, dt, spd):
					b.offset = Vector2(b.pos.x - cp2.x, b.pos.z - cp2.z)
					car.bot_call(b.lift_stop)
				elif car.target >= 0:
					b.lift_wp.clear()
					b.offset = Vector2(b.pos.x - cp2.x, b.pos.z - cp2.z)
			else:
				# riding: stay where we stand in the car
				b.pos = Vector3(cp2.x + b.offset.x, cp2.y, cp2.z + b.offset.y)
				b.base_y = cp2.y
				if car.target < 0 and car.at == b.lift_stop:
					var pr: Dictionary = city.perches[b.perch]
					b.lift_wp = [Vector3(cp2.x, cp2.y, cp2.z + 2.6), Vector3((pr["pos"] as Vector3).x, cp2.y, (pr["pos"] as Vector3).z)]
					b.lift_state = 4
				elif car.target < 0:
					car.bot_call(b.lift_stop)
		4:
			if _bot_walk_wp(b, dt, spd):
				b.lift_state = 0
				b.on_roof = true
				b.yaw = float(city.perches[b.perch]["yaw"])
				if Game.autotest:
					print("TOWER %s reached its perch at y=%.1f after %.0f s" % [b.callsign, b.pos.y, b.lift_t])
	if b.moving:
		b.walk_phase += dt * 9.5 * (b.speed / 5.0)
		b.swing = sin(b.walk_phase) * 0.6
	else:
		b.swing = lerpf(b.swing, 0.0, clampf(dt * 10.0, 0.0, 1.0))


## Look for a car to hide behind from the current target: the spot on its far side, close to us.
func _bot_seek_cover(b: Bot) -> void:
	if not city.has_method("cover_near"):
		return
	var t = b.target
	var tp: Vector3 = t.pos
	var cp: Variant = city.cover_near(b.pos, tp, 14.0)
	if cp is Vector3:
		b.has_cover = true
		b.cover_pt = Vector3((cp as Vector3).x, b.base_y, (cp as Vector3).z)
		b.cover_t = rng.randf_range(6.0, 14.0)
		b.peek_t = rng.randf_range(0.8, 1.8)


func _chest(t) -> Vector3:
	var p: Vector3 = t.pos
	return p + Vector3(0.0, 0.8 if bool(t.crouching) else 1.2, 0.0)


func _los_points(a: Vector3, c: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a, c, 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _bot_think(b: Bot) -> void:
	var eye := b.pos + Vector3(0.0, 1.55, 0.0)
	if b.target != null:
		var t = b.target
		if not bool(t.alive):
			b.target = null
		elif _los_points(eye, _chest(t)):
			b.lost_t = 0.0
			b.last_seen = t.pos
			if not b.has_cover and not b.on_roof and b.lift_state == 0 and b.role != Bot.RUSHER and b.hop_t < 0.0 and rng.randf() < 0.35:
				_bot_seek_cover(b)
		else:
			b.lost_t += float(DIFF_THINK[difficulty])
			if b.lost_t > 1.4:
				b.target = null
				if b.squad >= 0:
					_squad_contact(squads[b.squad], b.last_seen)
				elif not b.in_spawn and not b.on_roof and b.role != Bot.ANCHOR:
					b.goal = city.nearest_node(b.last_seen)
					b.hold_t = 0.0
	if b.target == null and not b.flying:
		var t = _find_target(b, eye)
		if t != null:
			b.target = t
			b.engage_t = 0.0
			var tp: Vector3 = t.pos
			var d := b.pos.distance_to(tp)
			var react := float(DIFF_REACT[difficulty]) * rng.randf_range(0.8, 1.3) + d * 0.004
			if b.role == Bot.RUSHER:
				react *= 0.75
			elif b.role == Bot.ROOF:
				react += 0.3
			b.react_t = react
			b.burst_left = 0
			b.fire_cd = 0.0
			b.lost_t = 0.0
			b.last_seen = tp


func _find_target(b: Bot, eye: Vector3):
	var fwd := Vector3(-sin(b.yaw), 0.0, -cos(b.yaw))
	var cls := str(b.weapon["cls"])
	var max_r := 160.0 if (cls == "sniper" or cls == "dmr") else 100.0
	if b.on_roof:
		max_r = 230.0
	var cand: Array = []
	var cd: Array = []
	var enemies: Array = teams[1 - b.team]
	var n := enemies.size() + (1 if b.team == 1 else 0)
	for i: int in n:
		var e = player if i >= enemies.size() else enemies[i]
		if not bool(e.alive):
			continue
		var ep: Vector3 = e.pos
		var rel := ep - b.pos
		var d2 := rel.length_squared()
		var r := max_r
		if bool(e.crouching):
			r *= 0.75
		if d2 > r * r:
			continue
		var since := elapsed - float(e.last_fired)
		var heard := since < 1.5 and d2 < 4900.0 and (not bool(e.suppressed) or d2 < 225.0)
		if d2 > 144.0 and not heard and not b.on_roof:
			var flat := Vector3(rel.x, 0.0, rel.z).normalized()
			if fwd.dot(flat) < 0.2:
				continue
		var k := cand.size()
		while k > 0 and float(cd[k - 1]) > d2:
			k -= 1
		if k < 3:
			cand.insert(k, e)
			cd.insert(k, d2)
			if cand.size() > 3:
				cand.pop_back()
				cd.pop_back()
	for e in cand:
		if _los_points(eye, _chest(e)):
			return e
	return null


func _falloff(w: Dictionary, d: float) -> float:
	var r0 := float(w.get("range", 30.0))
	var r1 := maxf(float(w.get("max_range", 60.0)), r0 + 1.0)
	var k := clampf((d - r0) / (r1 - r0), 0.0, 1.0)
	return lerpf(float(w.get("damage", 25.0)), float(w.get("min_damage", 15.0)), k)


func _bot_fire(b: Bot) -> void:
	var t = b.target
	var w: Dictionary = b.weapon
	var cls := str(w["cls"])
	var tp := _chest(t)
	var tr := _bot_transform(b)
	var mo: Vector3 = gun_muzzle.get(b.gun_id, Vector3(0.12, 1.3, -0.8))
	var muzzle: Vector3 = tr * mo
	var d := muzzle.distance_to(tp)
	var auto := bool(w["auto"])
	if b.burst_left <= 0:
		b.burst_left = rng.randi_range(3, 8) if auto else 1
	b.burst_left -= 1
	var interval := 60.0 / float(w["rpm"])
	if not auto:
		interval = maxf(interval, rng.randf_range(0.35, 0.8))
	b.fire_cd = interval
	if auto and b.burst_left <= 0:
		b.fire_cd += rng.randf_range(0.25, 0.7)
	var p := float(DIFF_ACC[difficulty])
	p *= clampf(1.15 - d / (float(w["max_range"]) * 1.5), 0.2, 1.0)
	if weather != null:
		p *= lerpf(0.7, 1.0, float(weather.visibility))   # rain, snow and blizzards make long shots harder
	p *= clampf(0.5 + b.engage_t * 0.4, 0.5, 1.1)
	if bool(t.moving):
		p *= 0.78
	if bool(t.crouching):
		p *= 0.85
	if b.moving:
		p *= 0.75
	if b.hop_t >= 0.0:
		p *= 0.6
	if b.emp_t > 0.0:
		p *= 0.4      # optics and fire control fried
	if b.pinned_t > 0.0:
		p *= 0.7
	if cls == "sniper" or cls == "dmr":
		p *= 1.6
	if not bool(t.is_player):
		p *= 0.08   # bot-vs-bot fights are slower so 100v100 matches last ~8-12 minutes
		if t is Bot and ((t as Bot).hop_t >= 0.0 or (t as Bot).flying):
			p *= 0.5
	var pellets := int(w["pellets"])
	if pellets > 1:
		p *= 1.4 if d < float(w["range"]) else 0.6
	var hit := rng.randf() < p
	var dmg := _falloff(w, d) * (float(pellets) * 0.6 if pellets > 1 else 1.0)
	var head := hit and rng.randf() < 0.1 + 0.04 * difficulty
	if head:
		dmg *= float(w["headshot"])
	b.flash_t = 0.05
	b.last_fired = elapsed
	b.suppressed = false
	var endp := tp
	if not hit:
		endp = tp + Vector3(rng.randf_range(-1.6, 1.6), rng.randf_range(-0.9, 1.3), rng.randf_range(-1.6, 1.6))
	if rng.randf() < 0.3 or bool(t.is_player):
		_tracer(muzzle, endp)
	var listener := get_viewport().get_camera_3d()
	if listener != null and sound_budget > 0:
		var ld := listener.global_position.distance_to(muzzle)
		if ld < 200.0:
			sound_budget -= 1
			Game.sfx3d(str(w["sound"]), muzzle, -2.0, rng.randf_range(0.92, 1.06))
	if not hit and bool(t.is_player) and d > 6.0 and rng.randf() < 0.45:
		Game.sfx("whiz", -10.0, rng.randf_range(0.8, 1.2))
	if t is Bot:
		var tb := t as Bot
		if rng.randf() < 0.35:
			tb.pinned_t = maxf(tb.pinned_t, rng.randf_range(0.6, 1.4))
		if tb.squad >= 0:
			_squad_contact(squads[tb.squad], b.pos)
	if hit:
		_damage(t, dmg, b, head, w)


func _damage(t, dmg: float, attacker, head: bool, w: Dictionary) -> void:
	if not bool(t.alive):
		return
	if bool(t.is_player):
		var from_p: Vector3 = attacker.pos
		player.take_damage(dmg * float(DIFF_PDMG[difficulty]), from_p)
		if not player.alive:
			_player_killed(attacker, w, head)
		return
	var b: Bot = t
	var before := b.hp
	b.hp -= dmg
	b.last_hit = elapsed
	if bool(attacker.is_player):
		var dealt := minf(dmg, before)
		stats["damage"] = float(stats["damage"]) + dealt
		b.player_dmg += dealt
		var gid := str(w.get("id", ""))
		if Game.weapons.has(gid):
			stats["gun_damage"][gid] = float(stats["gun_damage"].get(gid, 0.0)) + dealt
	if b.squad >= 0 and attacker != null:
		_squad_contact(squads[b.squad], attacker.pos)
	b.pinned_t = maxf(b.pinned_t, 0.8)
	if b.target == null and bool(attacker.alive) and b.hp > 0.0 and not b.flying:
		b.target = attacker
		b.engage_t = 0.0
		b.react_t = float(DIFF_REACT[difficulty]) * 1.3
		b.last_seen = attacker.pos
	if b.hp <= 0.0:
		_bot_killed(b, attacker, w, head)


func _bot_killed(b: Bot, killer, w: Dictionary, head: bool) -> void:
	b.alive = false
	b.revive_tgt = null
	b.revive_t = 0.0
	if not b.on_roof and not b.flying and _medic_near(b.team, b.pos):
		b.downed_t = 10.0
		downed.append(b)
	b.death_t = 0.0
	b.target = null
	b.moving = false
	b.flying = false
	b.hop_t = -1.0
	b.lift_state = 0
	b.has_cover = false
	alive_count[b.team] = int(alive_count[b.team]) - 1
	var ktm := int(killer.team)
	if bool(killer.is_player):
		stats["kills"] = int(stats["kills"]) + 1
		player.kills += 1
		var gid := str(w.get("id", ""))
		if Game.weapons.has(gid):
			stats["gun_kills"][gid] = int(stats["gun_kills"].get(gid, 0)) + 1
			if head:
				stats["gun_heads"][gid] = int(stats["gun_heads"].get(gid, 0)) + 1
		if head:
			stats["headshots"] = int(stats["headshots"]) + 1
		if Game.weapons.has(gid):
			_track_challenges(gid, b, head)
		hud.on_kill(head)
		Game.sfx("kill", -3.0)
	else:
		var kb: Bot = killer
		kb.kills += 1
		if b.team == 1 and b.player_dmg >= 25.0:
			stats["assists"] = int(stats["assists"]) + 1
			hud.xp_popup("+40  ASSIST")
	hud.add_killfeed(str(killer.callsign), ktm, str(w.get("name", "")), b.callsign + (" (down)" if b.downed_t > 0.0 else ""), b.team, head)
	_check_end()


func _chal(gid: String, cid: String, label: String) -> void:
	var all_c: Dictionary = stats["chal"]
	if not all_c.has(gid):
		all_c[gid] = {}
	all_c[gid][cid] = int(all_c[gid].get(cid, 0)) + 1
	if Game.challenge_active(gid, cid):
		var c := Game.challenge_def(cid)
		var done := Game.challenge_progress(gid, cid) + int(all_c[gid][cid])
		hud.popup("%s  %d/%d" % [label, mini(done, int(c["goal"])), int(c["goal"])], Color(0.6, 0.9, 1.0))


func _track_challenges(gid: String, b: Bot, head: bool) -> void:
	var d := player.pos.distance_to(b.pos)
	if d >= 50.0:
		_chal(gid, "longshot", "LONG SHOT")
	if head:
		_chal(gid, "headshot", "HEADSHOT")
	if player.boosted_air and not player.is_on_floor():
		_chal(gid, "jetkill", "SKY HUNTER")
	if player.wallrunning:
		_chal(gid, "wallkill", "WALL RUN KILL")
	if d <= 8.0:
		_chal(gid, "cqb", "CLOSE QUARTERS")
	if player.ads_amt < 0.3:
		_chal(gid, "hipfire", "HIP FIRE")
	if elapsed - _last_kill_t <= 3.0:
		_chal(gid, "double", "DOUBLE KILL")
		_last_kill_t = -100.0
	else:
		_last_kill_t = elapsed
	if player.pos.y - b.pos.y >= 6.0:
		_chal(gid, "above", "DEATH FROM ABOVE")
	if b.flying or b.hop_t >= 0.0 or (b.pos.y > b.base_y + 0.6 and not b.on_roof):
		_chal(gid, "antiair", "ANTI-AIR")
	if player.hp < 35.0:
		_chal(gid, "clutch", "CLUTCH")


func _player_killed(killer, w: Dictionary, head: bool) -> void:
	if player_down.is_empty() and not player_bled and _medic_near(0, player.pos, true):
		# bleed out for up to 10 s - a support teammate can still get you up
		player_down = {"killer": killer, "w": w, "head": head}
		player.downed_t = 10.0
		player.head.position.y = 0.35
		hud.add_killfeed(str(killer.callsign), int(killer.team), str(w.get("name", "")), "YOU (down)", 0, head)
		return
	player_down = {}
	player.downed_t = 0.0
	alive_count[0] = int(alive_count[0]) - 1
	killed_by = str(killer.callsign)
	if not bool(killer.is_player):
		var kb: Bot = killer
		kb.kills += 1
	hud.add_killfeed(killed_by, int(killer.team), str(w.get("name", "")), "YOU", 0, head)
	hud.on_player_died(killed_by, str(w.get("name", "")))
	if dom != null:
		dom_respawn_t = PLAYER_RESPAWN
		stats["deaths"] = int(stats.get("deaths", 0)) + 1
	spec_bot = null
	spec_cam.global_position = player.cam.global_position
	spec_cam.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_check_end()


func _bot_dead(b: Bot, dt: float) -> void:
	b.death_t += dt
	if not b.on_roof and b.pos.y > b.base_y:
		b.pos.y = maxf(b.base_y, b.pos.y - dt * 14.0)
	if b.death_t < 0.8:
		var k := clampf(b.death_t / 0.5, 0.0, 1.0)
		b.fall = lerpf(0.0, PI * 0.5, k * k)
		b.swing = 0.0
		b.flash_t = 0.0
		_render_bot(b)
	elif dom != null and b.death_t > BOT_RESPAWN and b.downed_t <= 0.0 and not ended:
		_respawn_bot(b)
	elif b.death_t > 40.0:
		_hide_bot(b)
		b.settled = true
	else:
		if b.pos.y > b.base_y and not b.on_roof:
			_render_bot(b)


# ------------------------------------------------------------------ player combat
func player_shot(origin: Vector3, dir: Vector3, st: Dictionary, muzzle: Vector3, first_pellet: bool) -> void:
	if first_pellet:
		stats["shots"] = int(stats["shots"]) + 1
	var maxd := 500.0
	var q := PhysicsRayQueryParameters3D.create(origin, origin + dir * maxd, 1)
	var hitw := get_world_3d().direct_space_state.intersect_ray(q)
	var endp := origin + dir * maxd
	if not hitw.is_empty():
		endp = hitw["position"]
	var best_t := origin.distance_to(endp)
	var best: Bot = null
	var best_head := false
	for b: Bot in teams[1]:
		if not b.alive:
			continue
		var rel := b.pos - origin
		var along := rel.dot(dir)
		if along < 0.0 or along > best_t + 1.0:
			continue
		if rel.length_squared() - along * along > 9.0:
			continue
		var th := _ray_sphere(origin, dir, b.pos + Vector3(0.0, 1.62, 0.0), 0.17)
		if th > 0.0 and th < best_t:
			best = b
			best_t = th
			best_head = true
		var tb := _ray_cyl(origin, dir, b.pos, 0.3, 0.0, 1.5)
		if tb > 0.0 and tb < best_t:
			best = b
			best_t = tb
			best_head = false
	var hitp := endp
	if best != null:
		hitp = origin + dir * best_t
		var dmg := _falloff(st, best_t) * (float(st["headshot"]) if best_head else 1.0)
		if first_pellet:
			stats["hits"] = int(stats["hits"]) + 1
		hud.hitmarker(best_head)
		var f := Engine.get_physics_frames()
		if f != _hit_sfx_frame:
			_hit_sfx_frame = f
			Game.sfx("headshot" if best_head else "hitmarker", -3.0)
		_puff(hitp, true)
		_damage(best, dmg, player, best_head, st)
	elif not hitw.is_empty():
		_puff(hitp, false)
	if first_pellet and rng.randf() < 0.6:
		_tracer(muzzle, hitp)


func _ray_sphere(o: Vector3, d: Vector3, c: Vector3, r: float) -> float:
	var oc := o - c
	var bq := oc.dot(d)
	var cq := oc.dot(oc) - r * r
	var h := bq * bq - cq
	if h < 0.0:
		return -1.0
	var t := -bq - sqrt(h)
	return t if t > 0.0 else -1.0


func _ray_cyl(o: Vector3, d: Vector3, base: Vector3, r: float, y0: float, y1: float) -> float:
	var ox := o.x - base.x
	var oz := o.z - base.z
	var a := d.x * d.x + d.z * d.z
	if a < 0.000001:
		return -1.0
	var bq := ox * d.x + oz * d.z
	var cq := ox * ox + oz * oz - r * r
	var h := bq * bq - a * cq
	if h < 0.0:
		return -1.0
	var t := (-bq - sqrt(h)) / a
	if t < 0.0:
		return -1.0
	var y := o.y + d.y * t - base.y
	if y < y0 or y > y1:
		return -1.0
	return t


## Controller aim assist: nearest visible enemy inside a cone around the crosshair.
func aim_assist_query(origin: Vector3, fwd: Vector3, max_deg: float) -> Dictionary:
	var best: Bot = null
	var best_eff := deg_to_rad(max_deg)
	var best_dir := Vector3.ZERO
	for b: Bot in teams[1]:
		if not b.alive:
			continue
		var aimp := b.pos + Vector3(0.0, 1.35, 0.0)
		var rel := aimp - origin
		var d := rel.length()
		if d > 140.0 or d < 1.0:
			continue
		var dirn := rel / d
		var eff := fwd.angle_to(dirn) - atan(0.45 / d)
		if eff < best_eff:
			best_eff = eff
			best = b
			best_dir = dirn
	if best == null:
		return {}
	if not _los_points(origin, best.pos + Vector3(0.0, 1.35, 0.0)):
		return {}
	var want_yaw := atan2(-best_dir.x, -best_dir.z)
	var want_pitch := asin(clampf(best_dir.y, -1.0, 1.0))
	return {"dyaw": wrapf(want_yaw - player.yaw, -PI, PI), "dpitch": want_pitch - player.pitch,
		"want_yaw": want_yaw, "want_pitch": want_pitch, "id": best.id}


func spawn_grenade(p: Vector3, v: Vector3, thrower, kind: String = "frag") -> void:
	var rb := RigidBody3D.new()
	rb.collision_layer = 4
	rb.collision_mask = 1
	rb.continuous_cd = true
	rb.mass = 0.4
	rb.angular_damp = 2.0
	var pm := PhysicsMaterial.new()
	pm.bounce = 0.35
	pm.friction = 0.8
	rb.physics_material_override = pm
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.07
	cs.shape = sh
	rb.add_child(cs)
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.07
	sm.height = 0.14
	mi.mesh = sm
	mi.material_override = Game.flat_mat(Color(0.2, 0.26, 0.16), 0.7) if kind == "frag" else Game.glow_mat(Color(0.3, 0.7, 1.0), 2.5)
	rb.add_child(mi)
	if kind == "emp":
		var gl := OmniLight3D.new()
		gl.light_color = Color(0.3, 0.7, 1.0)
		gl.light_energy = 1.2
		gl.omni_range = 3.0
		rb.add_child(gl)
	add_child(rb)
	rb.global_position = p
	rb.linear_velocity = v
	grenades.append({"body": rb, "t": 2.6 if kind == "frag" else 1.7, "owner": thrower, "kind": kind})


func _update_grenades(dt: float) -> void:
	for i: int in range(grenades.size() - 1, -1, -1):
		var g: Dictionary = grenades[i]
		g["t"] = float(g["t"]) - dt
		if float(g["t"]) <= 0.0:
			var rb: RigidBody3D = g["body"]
			var p := rb.global_position
			rb.queue_free()
			grenades.remove_at(i)
			if str(g.get("kind", "frag")) == "emp":
				_emp(p, g["owner"])
			else:
				_explode(p, g["owner"])


func _explode(p: Vector3, thrower) -> void:
	Game.sfx3d("explosion", p, 6.0, rng.randf_range(0.9, 1.05))
	var ball := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	ball.mesh = sm
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.albedo_color = Color(1.0, 0.6, 0.2, 0.9)
	ball.material_override = bm
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ball)
	ball.global_position = p
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.65, 0.3)
	light.light_energy = 8.0
	light.omni_range = 16.0
	add_child(light)
	light.global_position = p + Vector3(0, 0.5, 0)
	fx.append({"node": ball, "light": light, "t": 0.0, "dur": 0.5})
	var oteam := int(thrower.team)
	var radius := 8.0
	for b: Bot in all_bots:
		if not b.alive or b.team == oteam:
			continue
		var d := b.pos.distance_to(p)
		if d < radius and _los_points(p + Vector3(0, 0.4, 0), b.pos + Vector3(0, 1.0, 0)):
			_damage(b, 160.0 * (1.0 - d / radius) + 10.0, thrower, false, FRAG)
	if player.alive:
		var d := player.pos.distance_to(p)
		if d < radius and _los_points(p + Vector3(0, 0.4, 0), player.pos + Vector3(0, 1.0, 0)):
			player.take_damage((160.0 * (1.0 - d / radius) + 10.0) * 0.6, p)
			if not player.alive:
				_player_killed(thrower, FRAG, false)
	var cam := get_viewport().get_camera_3d()
	if cam != null and hud != null:
		var cd := cam.global_position.distance_to(p)
		if cd < 30.0:
			hud.shake = maxf(hud.shake, (1.0 - cd / 30.0) * 0.6)


## EMP blast: knocks out lights, holograms and enemy electronics nearby for a few seconds.
func _emp(p: Vector3, thrower) -> void:
	Game.sfx3d("emp", p, 6.0, rng.randf_range(0.95, 1.05))
	var ball := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 24
	sm.rings = 12
	ball.mesh = sm
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bm.albedo_color = Color(0.35, 0.75, 1.0, 0.9)
	ball.material_override = bm
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ball)
	ball.global_position = p
	var light := OmniLight3D.new()
	light.light_color = Color(0.4, 0.75, 1.0)
	light.light_energy = 8.0
	light.omni_range = 22.0
	add_child(light)
	light.global_position = p + Vector3(0, 1.0, 0)
	fx.append({"node": ball, "light": light, "t": 0.0, "dur": 0.7})
	# arcs crawling over the ground
	for k: int in 6:
		var arc := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(0.05, 0.05, rng.randf_range(3.0, 7.0))
		arc.mesh = bx
		arc.material_override = bm
		add_child(arc)
		arc.global_position = p + Vector3(0, 0.3, 0)
		arc.rotation = Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, 0)
		var al := OmniLight3D.new()
		al.light_energy = 0.0
		al.omni_range = 0.01
		add_child(al)
		fx.append({"node": arc, "light": al, "t": 0.0, "dur": 0.35})
	emp_zones.append({"pos": p, "t": 0.0})
	if emp_zones.size() > 2:
		emp_zones.pop_front()
	var oteam := int(thrower.team)
	for b: Bot in all_bots:
		if not b.alive or b.team == oteam:
			continue
		if b.pos.distance_to(p) < EMP_RADIUS:
			b.emp_t = 5.0
			b.react_t += 0.8
			b.target = null
	if player.alive and oteam != 0 and player.pos.distance_to(p) < EMP_RADIUS:
		player.emp_t = 5.0
	var cam := get_viewport().get_camera_3d()
	if cam != null and hud != null and cam.global_position.distance_to(p) < 25.0:
		hud.shake = maxf(hud.shake, 0.25)


## Feeds the active EMP zones to every EMP-aware shader.
func _update_emp(dt: float) -> void:
	var slots := [Vector4(0, -9999, 0, 0), Vector4(0, -9999, 0, 0)]
	var strength := Vector2.ZERO
	for i: int in range(emp_zones.size() - 1, -1, -1):
		var z: Dictionary = emp_zones[i]
		z["t"] = float(z["t"]) + dt
		if float(z["t"]) > EMP_TIME:
			emp_zones.remove_at(i)
	for i2: int in emp_zones.size():
		var z2: Dictionary = emp_zones[i2]
		var p: Vector3 = z2["pos"]
		var t := float(z2["t"])
		var grow := clampf(t / 0.35, 0.0, 1.0)
		slots[i2] = Vector4(p.x, p.y, p.z, EMP_RADIUS * 1.6 * grow)
		var k := 1.0 - clampf((t - EMP_TIME * 0.6) / (EMP_TIME * 0.4), 0.0, 1.0)
		if i2 == 0:
			strength.x = k
		else:
			strength.y = k
	RenderingServer.global_shader_parameter_set("emp_zone_a", slots[0])
	RenderingServer.global_shader_parameter_set("emp_zone_b", slots[1])
	RenderingServer.global_shader_parameter_set("emp_str", strength)


func _in_emp(p: Vector3) -> bool:
	for z: Dictionary in emp_zones:
		if (z["pos"] as Vector3).distance_to(p) < EMP_RADIUS * 1.6 and float(z["t"]) < EMP_TIME * 0.85:
			return true
	return false


# ------------------------------------------------------------------ fx
func _tracer(a: Vector3, b: Vector3) -> void:
	var dv := b - a
	var ln := dv.length()
	if ln < 2.0:
		return
	var data: Dictionary = tracer_data[tracer_i]
	data["a"] = a
	data["dir"] = dv / ln
	data["len"] = ln
	data["t"] = 0.0
	data["on"] = true
	var tr: MeshInstance3D = tracers[tracer_i]
	tr.visible = true
	tracer_i = (tracer_i + 1) % tracers.size()


func _puff(p: Vector3, blood: bool) -> void:
	var mi: MeshInstance3D = puffs[puff_i]
	mi.material_override = Game.flat_mat(Color(0.6, 0.08, 0.06), 0.9) if blood else Game.flat_mat(Color(0.55, 0.53, 0.5), 1.0)
	mi.global_position = p
	mi.scale = Vector3.ONE * 0.4
	mi.visible = true
	puff_t[puff_i] = 0.0
	puff_i = (puff_i + 1) % puffs.size()


func _update_fx(dt: float) -> void:
	var real_dt := dt
	for i: int in tracers.size():
		var data: Dictionary = tracer_data[i]
		if not bool(data["on"]):
			continue
		data["t"] = float(data["t"]) + real_dt
		var head_d := float(data["t"]) * 380.0
		var ln := float(data["len"])
		var tr: MeshInstance3D = tracers[i]
		if head_d - 5.0 > ln:
			data["on"] = false
			tr.visible = false
			continue
		var dir: Vector3 = data["dir"]
		var a: Vector3 = data["a"]
		var s0 := clampf(head_d - 5.0, 0.0, ln)
		var s1 := clampf(head_d, 0.0, ln)
		var seg := maxf(s1 - s0, 0.05)
		var mid := a + dir * ((s0 + s1) * 0.5)
		var up := Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT
		var bas := Basis.looking_at(dir, up)
		bas.z = bas.z * seg
		tr.global_transform = Transform3D(bas, mid)
	for i: int in puffs.size():
		var mi: MeshInstance3D = puffs[i]
		if not mi.visible:
			continue
		puff_t[i] = float(puff_t[i]) + real_dt
		var k := float(puff_t[i]) / 0.35
		if k >= 1.0:
			mi.visible = false
		else:
			mi.scale = Vector3.ONE * (0.4 + k * 1.4)
	for i: int in range(fx.size() - 1, -1, -1):
		var e: Dictionary = fx[i]
		e["t"] = float(e["t"]) + real_dt
		var k := float(e["t"]) / float(e["dur"])
		var node: MeshInstance3D = e["node"]
		var light: OmniLight3D = e["light"]
		if k >= 1.0:
			node.queue_free()
			light.queue_free()
			fx.remove_at(i)
			continue
		node.scale = Vector3.ONE * (0.5 + k * 4.0)
		var m := node.material_override as StandardMaterial3D
		if m != null:
			m.albedo_color.a = 0.9 * (1.0 - k)
		light.light_energy = 8.0 * (1.0 - k)


# ------------------------------------------------------------------ spectating / end
func alive_teammates() -> Array:
	var out: Array = []
	for b: Bot in teams[0]:
		if b.alive:
			out.append(b)
	return out


func _spectate(dt: float) -> void:
	if Input.is_action_just_pressed("fast_forward") and not ended:
		fast_forward = not fast_forward
		Engine.time_scale = 4.0 if fast_forward else 1.0
	var mates := alive_teammates()
	if mates.is_empty():
		var c := Vector3(city.size * 0.5, 120.0, city.size * 0.5)
		spec_cam.global_position = spec_cam.global_position.lerp(c + Vector3(sin(elapsed * 0.1) * 150.0, 0, cos(elapsed * 0.1) * 150.0), clampf(dt * 0.8, 0.0, 1.0))
		spec_cam.look_at(Vector3(city.size * 0.5, 0, city.size * 0.5), Vector3.UP)
		hud.spectating = ""
		return
	var idx := mates.find(spec_bot)
	if idx < 0:
		idx = 0
	if Input.is_action_just_pressed("spec_next"):
		idx += 1
	elif Input.is_action_just_pressed("spec_prev"):
		idx -= 1
	idx = wrapi(idx, 0, mates.size())
	spec_bot = mates[idx]
	var b := spec_bot
	var back := Vector3(sin(b.yaw), 0.0, cos(b.yaw))
	var right := Vector3(cos(b.yaw), 0.0, -sin(b.yaw))
	var headp := b.pos + Vector3(0.0, 1.7, 0.0)
	var want := headp + back * 3.4 + right * 0.8 + Vector3(0.0, 0.6, 0.0)
	var q := PhysicsRayQueryParameters3D.create(headp, want, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		var hp: Vector3 = hit["position"]
		want = hp + (headp - hp).normalized() * 0.3
	spec_cam.global_position = spec_cam.global_position.lerp(want, clampf(dt * 7.0, 0.0, 1.0))
	var look := headp - back * 8.0
	if spec_cam.global_position.distance_to(look) > 0.1:
		spec_cam.look_at(look, Vector3.UP)
	hud.spectating = "%s  (%s, %s)  -  %d kills" % [b.callsign, Bot.ROLE_NAMES[b.role], b.weapon["name"], b.kills]


func _check_end() -> void:
	if ended:
		return
	var a := int(alive_count[0])
	var r := int(alive_count[1])
	if dom != null:
		# domination: first to the score (or ahead when time runs out)
		a = int(dom.points[0])
		r = int(dom.points[1])
		if a < Domination.WIN and r < Domination.WIN and time_left > 0.0:
			return
	elif a > 0 and r > 0 and time_left > 0.0:
		return
	ended = true
	end_timer = 4.5
	if r <= 0 and a > 0:
		outcome = "win"
	elif a <= 0 and r > 0:
		outcome = "loss"
	elif a > r:
		outcome = "win"
	elif r > a:
		outcome = "loss"
	else:
		outcome = "draw"
	fast_forward = false
	Engine.time_scale = 1.0
	hud.show_end(outcome)
	Game.sfx("levelup" if outcome == "win" else "kill", -2.0, 1.0 if outcome == "win" else 0.5)


func quit_match() -> void:
	if ended:
		return
	ended = true
	outcome = "loss"
	end_timer = 0.0
	_finish()


func _finish() -> void:
	set_physics_process(false)
	var team_best := 0
	for b: Bot in teams[0]:
		team_best = maxi(team_best, b.kills)
	var ranked: Array = all_bots.duplicate()
	ranked.sort_custom(func(x: Bot, y: Bot) -> bool: return x.kills > y.kills)
	var top: Array = []
	for i: int in mini(5, ranked.size()):
		var tb: Bot = ranked[i]
		top.append({"name": tb.callsign, "team": tb.team, "kills": tb.kills})
	var res := {
		"outcome": outcome,
		"kills": int(stats["kills"]),
		"headshots": int(stats["headshots"]),
		"assists": int(stats["assists"]),
		"revives": int(stats.get("revives", 0)),
		"captures": int(stats.get("captures", 0)),
		"mode": mode,
		"damage": float(stats["damage"]),
		"accuracy": float(stats["hits"]) / maxf(1.0, float(stats["shots"])),
		"survived": player.time_alive,
		"alive_end": player.alive,
		"mvp": player.kills > 0 and player.kills >= team_best,
		"gun_kills": stats["gun_kills"],
		"gun_heads": stats["gun_heads"],
		"gun_damage": stats["gun_damage"],
		"chal": stats["chal"],
		"guns_used": player.weapons_st.map(func(w): return str(w["id"])),
		"alive": [int(alive_count[0]), int(alive_count[1])],
		"top": top,
		"time": elapsed,
		"killed_by": killed_by,
	}
	Engine.time_scale = 1.0
	finished.emit(res)
