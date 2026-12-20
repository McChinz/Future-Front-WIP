extends Node3D
## One 50v50 match: city, 99 bots + the player, combat, grenades, effects, spectating, results.

const CityGen = preload("res://scripts/city.gd")
const HudScript = preload("res://scripts/hud.gd")

signal finished(result: Dictionary)

const TEAM_SIZE := 50
const MATCH_TIME := 600.0
const HUNT_TIME := 150.0
const DIFF_ACC := [0.16, 0.24, 0.32, 0.41]
const DIFF_REACT := [0.9, 0.62, 0.45, 0.32]
const DIFF_PDMG := [0.5, 0.72, 0.9, 1.0]
const DIFF_THINK := [0.34, 0.28, 0.23, 0.19]
const TEAM_COLORS := [Color(0.2, 0.3, 0.46), Color(0.52, 0.22, 0.16)]
const TEAM_NAMES := ["BLUE", "RED"]
const FRAG := {"id": "frag", "name": "Frag Grenade", "headshot": 1.0}

var main_ref = null
var city
var hud
var player: PlayerController
var teams: Array = [[], []]
var all_bots: Array = []
var alive_count: Array = [0, 0]
var rng := RandomNumberGenerator.new()
var difficulty: int = 1
var elapsed: float = 0.0
var time_left: float = MATCH_TIME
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
var fx: Array = []

var stats := {"kills": 0, "headshots": 0, "assists": 0, "damage": 0.0, "shots": 0, "hits": 0,
	"gun_kills": {}, "gun_heads": {}, "gun_damage": {}}
var _bm: Dictionary = {}
var _team_mats: Array = []
var _autotest_t: float = 0.0


func _ready() -> void:
	rng.randomize()
	difficulty = clampi(int(Game.setting("difficulty")), 0, 3)
	_environment()
	city = CityGen.new()
	city.build(self, rng.randi())
	Game.make_3d_pool(self, 16)
	_make_pools()
	_bot_assets()
	_spawn_player()
	_spawn_bots()
	spec_cam = Camera3D.new()
	spec_cam.far = 600.0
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


# ------------------------------------------------------------------ world
func _environment() -> void:
	var mood := rng.randi() % 3
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var psm := ProceduralSkyMaterial.new()
	var sun := DirectionalLight3D.new()
	if mood == 0:      # clear day
		psm.sky_top_color = Color(0.28, 0.45, 0.68)
		psm.sky_horizon_color = Color(0.68, 0.72, 0.76)
		sun.light_color = Color(1.0, 0.96, 0.88)
		sun.light_energy = 1.25
		sun.rotation_degrees = Vector3(-52, 35, 0)
		env.fog_light_color = Color(0.66, 0.71, 0.76)
	elif mood == 1:    # overcast
		psm.sky_top_color = Color(0.42, 0.45, 0.5)
		psm.sky_horizon_color = Color(0.62, 0.63, 0.64)
		sun.light_color = Color(0.92, 0.94, 0.98)
		sun.light_energy = 0.75
		sun.rotation_degrees = Vector3(-65, 60, 0)
		env.fog_light_color = Color(0.6, 0.62, 0.64)
	else:              # dusk
		psm.sky_top_color = Color(0.2, 0.24, 0.38)
		psm.sky_horizon_color = Color(0.85, 0.52, 0.32)
		sun.light_color = Color(1.0, 0.7, 0.45)
		sun.light_energy = 1.0
		sun.rotation_degrees = Vector3(-18, 110, 0)
		env.fog_light_color = Color(0.62, 0.45, 0.36)
	psm.ground_horizon_color = psm.sky_horizon_color
	psm.ground_bottom_color = Color(0.2, 0.2, 0.2)
	sky.sky_material = psm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.75 if mood != 1 else 0.95
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.fog_enabled = true
	env.fog_density = 0.0055
	env.fog_sky_affect = 0.4
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 0.95
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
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


func _bot_assets() -> void:
	var torso := BoxMesh.new()
	torso.size = Vector3(0.5, 0.62, 0.32)
	var head := SphereMesh.new()
	head.radius = 0.13
	head.height = 0.26
	head.radial_segments = 10
	head.rings = 5
	var helmet := SphereMesh.new()
	helmet.radius = 0.16
	helmet.height = 0.2
	helmet.radial_segments = 10
	helmet.rings = 5
	var leg := BoxMesh.new()
	leg.size = Vector3(0.18, 0.84, 0.21)
	var arms := BoxMesh.new()
	arms.size = Vector3(0.56, 0.13, 0.42)
	var gun := BoxMesh.new()
	gun.size = Vector3(0.07, 0.12, 0.78)
	var pack := BoxMesh.new()
	pack.size = Vector3(0.36, 0.42, 0.16)
	var marker := PrismMesh.new()
	marker.size = Vector3(0.28, 0.22, 0.05)
	var fq := QuadMesh.new()
	fq.size = Vector2(0.35, 0.35)
	_bm = {"torso": torso, "head": head, "helmet": helmet, "leg": leg, "arms": arms, "gun": gun, "pack": pack,
		"marker": marker, "flash": fq}
	for t: int in 2:
		var c: Color = TEAM_COLORS[t]
		var mm := StandardMaterial3D.new()
		mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mm.no_depth_test = true
		mm.albedo_color = Color(0.35, 0.65, 1.0)
		mm.render_priority = 10
		var fm := StandardMaterial3D.new()
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		fm.albedo_color = Color(1.0, 0.75, 0.35, 0.95)
		_team_mats.append({
			"uni": Game.flat_mat(c, 0.95),
			"vest": Game.flat_mat(c.darkened(0.45), 0.9),
			"pants": Game.flat_mat(c.lerp(Color(0.25, 0.24, 0.2), 0.55), 0.95),
			"skin": Game.flat_mat(Color(0.72, 0.55, 0.42), 0.8),
			"gun": Game.flat_mat(Color(0.08, 0.08, 0.09), 0.5, 0.5),
			"marker": mm,
			"flash": fm,
		})


func _mi(parent: Node3D, mesh: Mesh, m: Material, p: Vector3, shadow: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = p
	mi.visibility_range_end = 240.0
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _make_bot_visual(b: Bot) -> void:
	var m: Dictionary = _team_mats[b.team]
	var n := Node3D.new()
	add_child(n)
	n.position = b.pos
	var body := Node3D.new()
	n.add_child(body)
	b.node = n
	b.body = body
	b.leg_l = Node3D.new()
	b.leg_l.position = Vector3(-0.12, 0.84, 0)
	body.add_child(b.leg_l)
	_mi(b.leg_l, _bm["leg"], m["pants"], Vector3(0, -0.42, 0))
	b.leg_r = Node3D.new()
	b.leg_r.position = Vector3(0.12, 0.84, 0)
	body.add_child(b.leg_r)
	_mi(b.leg_r, _bm["leg"], m["pants"], Vector3(0, -0.42, 0))
	_mi(body, _bm["torso"], m["vest"], Vector3(0, 1.15, 0), true)
	_mi(body, _bm["pack"], m["uni"], Vector3(0, 1.18, 0.22))
	_mi(body, _bm["head"], m["skin"], Vector3(0, 1.6, 0))
	_mi(body, _bm["helmet"], m["uni"], Vector3(0, 1.68, 0.01))
	var arms := _mi(body, _bm["arms"], m["uni"], Vector3(0.02, 1.3, -0.2))
	arms.rotation.y = 0.15
	_mi(body, _bm["gun"], m["gun"], Vector3(0.12, 1.32, -0.42))
	b.flash = _mi(body, _bm["flash"], m["flash"], Vector3(0.12, 1.33, -0.86))
	b.flash.visible = false
	if b.team == 0:
		var mk := _mi(n, _bm["marker"], m["marker"], Vector3(0, 2.25, 0))
		mk.rotation.z = PI
		mk.visibility_range_end = 0.0
		b.marker = mk


# ------------------------------------------------------------------ spawning
func _spawn_x(team: int) -> float:
	if team == 0:
		return rng.randf_range(-CityGen.SPAWN_DEPTH + 5.0, -6.0)
	return rng.randf_range(city.size + 6.0, city.size + CityGen.SPAWN_DEPTH - 5.0)


func _spawn_player() -> void:
	player = PlayerController.new()
	add_child(player)
	var z: float = city.size * 0.5 + rng.randf_range(-40.0, 40.0)
	player.setup(self, Vector3(-CityGen.SPAWN_DEPTH * 0.5, 0.1, z), -PI * 0.5)


func _random_bot_weapon(role: int) -> String:
	var weights := {"ar": 40.0, "smg": 24.0, "lmg": 9.0, "shotgun": 8.0, "dmr": 10.0, "sniper": 6.0}
	if role == 2:
		weights = {"ar": 25.0, "lmg": 15.0, "dmr": 30.0, "sniper": 30.0}
	elif role == 0:
		weights = {"ar": 35.0, "smg": 45.0, "shotgun": 20.0}
	var pool: Array = []
	var wsum := 0.0
	for id in Game.weapons_for_slot("primary"):
		var cls := str(Game.weapons[id]["cls"])
		if weights.has(cls):
			pool.append(id)
			wsum += float(weights[cls])
	var r := rng.randf() * wsum
	for id in pool:
		r -= float(weights[str(Game.weapons[id]["cls"])])
		if r <= 0.0:
			return str(id)
	return str(pool[0])


func _spawn_bots() -> void:
	var names: Array = Game.bot_names.duplicate()
	names.shuffle()
	for team: int in 2:
		var count := TEAM_SIZE - (1 if team == 0 else 0)
		for i: int in count:
			var b := Bot.new()
			b.id = all_bots.size()
			b.team = team
			b.callsign = str(names[b.id % names.size()])
			var r := rng.randf()
			b.role = 0 if r < 0.35 else (1 if r < 0.82 else 2)
			b.weapon = Game.compute_stats(_random_bot_weapon(b.role), [])
			b.speed = rng.randf_range(4.5, 5.6)
			b.offset = Vector2(rng.randf_range(-3.0, 3.0), rng.randf_range(-3.0, 3.0))
			var row := rng.randi_range(0, CityGen.N)
			var np: Vector3 = city.node_pos(0, row)
			b.pos = Vector3(_spawn_x(team), 0.0, clampf(np.z + rng.randf_range(-6.0, 6.0), 3.0, city.size - 3.0))
			b.next_node = Vector2i(0 if team == 0 else CityGen.N, row)
			b.cur_node = b.next_node
			b.in_spawn = true
			b.hold_t = rng.randf_range(0.0, 3.0)
			b.goal = _pick_goal(b)
			b.think_t = rng.randf() * 0.3
			b.yaw = -PI * 0.5 if team == 0 else PI * 0.5
			b.strafe_t = rng.randf()
			_make_bot_visual(b)
			teams[team].append(b)
			all_bots.append(b)
		alive_count[team] = TEAM_SIZE


# ------------------------------------------------------------------ main loop
func _physics_process(dt: float) -> void:
	elapsed += dt
	sound_budget = 4
	for b: Bot in all_bots:
		if b.alive:
			_bot_update(b, dt)
		else:
			_bot_dead(b, dt)
	_update_fx(dt)
	_update_grenades(dt)
	if not player.alive:
		_spectate(dt)
	if ended:
		end_timer -= dt / maxf(Engine.time_scale, 0.01)
		if end_timer <= 0.0:
			_finish()
		return
	time_left -= dt
	if time_left <= 0.0:
		time_left = 0.0
		_check_end()
	if Game.autotest:
		_autotest_step(dt)


func _autotest_step(dt: float) -> void:
	_autotest_t += dt
	if int(_autotest_t * 2.0) != int((_autotest_t - dt) * 2.0):
		var fwd := Vector3(1, 0, 0)
		player_shot(player.cam.global_position, fwd, player.cur_stats(), player.cam.global_position, true)
		var aq := aim_assist_query(player.cam.global_position, fwd, 30.0)
		if not aq.is_empty():
			print("autotest: assist ok ", aq["dyaw"])
	if _autotest_t > 20.0 and player.alive:
		player.alive = false
		_player_killed(player, FRAG, false)
	if _autotest_t > 25.0 and grenades.is_empty() and _autotest_t < 26.0:
		spawn_grenade(Vector3(10, 2, city.size * 0.5), Vector3(5, 3, 0), player)


# ------------------------------------------------------------------ bots
func _node_world(n: Vector2i, b: Bot) -> Vector3:
	return city.node_pos(n.x, n.y) + Vector3(b.offset.x, 0.0, b.offset.y)


func _pick_goal(b: Bot) -> Vector2i:
	var hunt := elapsed > HUNT_TIME or (b.role == 0 and elapsed > 50.0 and rng.randf() < 0.45)
	if hunt:
		var enemies: Array = teams[1 - b.team]
		for tries: int in 8:
			if b.team == 1 and player.alive and rng.randf() < 0.04:
				return city.nearest_node(player.pos)
			var e: Bot = enemies[rng.randi() % enemies.size()]
			if e.alive:
				return city.nearest_node(e.pos)
	var lo := 3
	var hi := 7
	if b.role == 1:
		lo = 2
		hi = 5
	elif b.role == 2:
		lo = 1
		hi = 3
	var col := rng.randi_range(lo, hi)
	if b.team == 1:
		col = CityGen.N - col
	return Vector2i(col, rng.randi_range(0, CityGen.N))


func _step_toward(cur: Vector2i, goal: Vector2i) -> Vector2i:
	var dx := signi(goal.x - cur.x)
	var dz := signi(goal.y - cur.y)
	if dx != 0 and dz != 0:
		var ax := absi(goal.x - cur.x)
		var az := absi(goal.y - cur.y)
		if rng.randf() < float(ax) / float(ax + az):
			dz = 0
		else:
			dx = 0
	return cur + Vector2i(dx, dz)


func _bot_update(b: Bot, dt: float) -> void:
	b.moving = false
	b.think_t -= dt
	if b.think_t <= 0.0:
		b.think_t = float(DIFF_THINK[difficulty]) + rng.randf() * 0.08
		_bot_think(b)
	if b.flash_t > 0.0:
		b.flash_t -= dt
		if b.flash_t <= 0.0:
			b.flash.visible = false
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
		spd *= 0.45 if b.role == 0 else 0.0
		b.strafe_t -= dt
		if b.strafe_t <= 0.0:
			b.strafe_t = rng.randf_range(0.5, 1.5)
			b.strafe_dir = float(rng.randi_range(-1, 1))
		if b.strafe_dir != 0.0 and not b.in_spawn and b.target != null:
			var side := Vector3(-to.z, 0.0, to.x).normalized() * b.strafe_dir * 2.4 * dt
			b.pos = city.clamp_to_street(b.pos + side)
			b.moving = true
	if b.hold_t > 0.0:
		b.hold_t -= dt
	elif spd > 0.0:
		_bot_path(b, dt, spd)
	_bot_visual(b, dt)


func _bot_path(b: Bot, dt: float, spd: float) -> void:
	var tgt := _node_world(b.next_node, b)
	var to := tgt - b.pos
	to.y = 0.0
	var d := to.length()
	if d < 0.5:
		b.in_spawn = false
		b.cur_node = b.next_node
		if b.cur_node == b.goal:
			if b.role == 0:
				b.hold_t = rng.randf_range(0.0, 1.5)
			elif b.role == 1:
				b.hold_t = rng.randf_range(2.0, 8.0)
			else:
				b.hold_t = rng.randf_range(6.0, 16.0)
			b.goal = _pick_goal(b)
		b.next_node = _step_toward(b.cur_node, b.goal)
		if b.next_node == b.cur_node:
			b.hold_t = maxf(b.hold_t, 1.0)
			b.goal = _pick_goal(b)
		return
	var step := minf(spd * dt, d)
	b.pos += to / d * step
	b.moving = true
	if b.target == null:
		b.yaw = lerp_angle(b.yaw, atan2(-to.x, -to.z), clampf(dt * 7.0, 0.0, 1.0))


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
		else:
			b.lost_t += float(DIFF_THINK[difficulty])
			if b.lost_t > 1.4:
				b.target = null
				if not b.in_spawn:
					b.goal = city.nearest_node(b.last_seen)
					b.hold_t = 0.0
	if b.target == null:
		var t = _find_target(b, eye)
		if t != null:
			b.target = t
			b.engage_t = 0.0
			var tp: Vector3 = t.pos
			var d := b.pos.distance_to(tp)
			b.react_t = float(DIFF_REACT[difficulty]) * rng.randf_range(0.8, 1.3) + d * 0.004
			b.burst_left = 0
			b.fire_cd = 0.0
			b.lost_t = 0.0
			b.last_seen = tp


func _find_target(b: Bot, eye: Vector3):
	var fwd := Vector3(-sin(b.yaw), 0.0, -cos(b.yaw))
	var cls := str(b.weapon["cls"])
	var max_r := 160.0 if (cls == "sniper" or cls == "dmr") else 100.0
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
		if d2 > 144.0 and not heard:
			var flat := Vector3(rel.x, 0.0, rel.z).normalized()
			if fwd.dot(flat) < 0.2:
				continue
		# keep the 3 nearest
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
	var fwd := Vector3(-sin(b.yaw), 0.0, -cos(b.yaw))
	var muzzle := b.pos + Vector3(0.0, 1.33, 0.0) + fwd * 0.8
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
	p *= clampf(0.5 + b.engage_t * 0.4, 0.5, 1.1)
	if bool(t.moving):
		p *= 0.78
	if bool(t.crouching):
		p *= 0.85
	if b.moving:
		p *= 0.75
	if cls == "sniper" or cls == "dmr":
		p *= 1.6
	if not bool(t.is_player):
		p *= 0.4   # bot-vs-bot fights are slower so matches last several minutes
	var pellets := int(w["pellets"])
	if pellets > 1:
		p *= 1.4 if d < float(w["range"]) else 0.6
	var hit := rng.randf() < p
	var dmg := _falloff(w, d) * (float(pellets) * 0.6 if pellets > 1 else 1.0)
	var head := hit and rng.randf() < 0.1 + 0.04 * difficulty
	if head:
		dmg *= float(w["headshot"])
	b.flash_t = 0.05
	b.flash.visible = true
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
	if bool(attacker.is_player):
		var dealt := minf(dmg, before)
		stats["damage"] = float(stats["damage"]) + dealt
		b.player_dmg += dealt
		var gid := str(w.get("id", ""))
		if Game.weapons.has(gid):
			stats["gun_damage"][gid] = float(stats["gun_damage"].get(gid, 0.0)) + dealt
	# getting shot makes a bot turn and fight back
	if b.target == null and bool(attacker.alive) and b.hp > 0.0:
		b.target = attacker
		b.engage_t = 0.0
		b.react_t = float(DIFF_REACT[difficulty]) * 1.3
		b.last_seen = attacker.pos
	if b.hp <= 0.0:
		_bot_killed(b, attacker, w, head)


func _bot_killed(b: Bot, killer, w: Dictionary, head: bool) -> void:
	b.alive = false
	b.death_t = 0.0
	b.target = null
	b.moving = false
	b.flash.visible = false
	if b.marker != null:
		b.marker.visible = false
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
		hud.on_kill(head)
		Game.sfx("kill", -3.0)
	else:
		var kb: Bot = killer
		kb.kills += 1
		if b.team == 1 and b.player_dmg >= 25.0:
			stats["assists"] = int(stats["assists"]) + 1
			hud.popup("+40  ASSIST", Color(0.8, 0.85, 1.0))
	hud.add_killfeed(str(killer.callsign), ktm, str(w.get("name", "")), b.callsign, b.team, head)
	_check_end()


func _player_killed(killer, w: Dictionary, head: bool) -> void:
	alive_count[0] = int(alive_count[0]) - 1
	killed_by = str(killer.callsign)
	if not bool(killer.is_player):
		var kb: Bot = killer
		kb.kills += 1
	hud.add_killfeed(killed_by, int(killer.team), str(w.get("name", "")), "YOU", 0, head)
	hud.on_player_died(killed_by, str(w.get("name", "")))
	spec_bot = null
	spec_cam.global_position = player.cam.global_position
	spec_cam.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_check_end()


func _bot_visual(b: Bot, dt: float) -> void:
	b.node.position = b.pos
	b.node.rotation.y = b.yaw
	var swing := 0.0
	if b.moving:
		b.walk_phase += dt * 9.5
		swing = sin(b.walk_phase) * 0.6
	b.leg_l.rotation.x = lerpf(b.leg_l.rotation.x, swing, clampf(dt * 12.0, 0.0, 1.0))
	b.leg_r.rotation.x = lerpf(b.leg_r.rotation.x, -swing, clampf(dt * 12.0, 0.0, 1.0))


func _bot_dead(b: Bot, dt: float) -> void:
	if not b.node.visible:
		return
	b.death_t += dt
	if b.death_t < 0.6:
		var k := clampf(b.death_t / 0.5, 0.0, 1.0)
		b.body.rotation.x = lerpf(0.0, PI * 0.5, k * k)
		b.body.position.y = -k * 0.1
	elif b.death_t > 40.0:
		b.node.visible = false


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
	return {"dyaw": wrapf(want_yaw - player.yaw, -PI, PI), "dpitch": want_pitch - player.pitch}


func spawn_grenade(p: Vector3, v: Vector3, thrower) -> void:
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
	mi.material_override = Game.flat_mat(Color(0.2, 0.26, 0.16), 0.7)
	rb.add_child(mi)
	add_child(rb)
	rb.global_position = p
	rb.linear_velocity = v
	grenades.append({"body": rb, "t": 2.6, "owner": thrower})


func _update_grenades(dt: float) -> void:
	for i: int in range(grenades.size() - 1, -1, -1):
		var g: Dictionary = grenades[i]
		g["t"] = float(g["t"]) - dt
		if float(g["t"]) <= 0.0:
			var rb: RigidBody3D = g["body"]
			var p := rb.global_position
			rb.queue_free()
			grenades.remove_at(i)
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
	hud.spectating = "%s  (%s)  -  %d kills" % [b.callsign, b.weapon["name"], b.kills]


func _check_end() -> void:
	if ended:
		return
	var a := int(alive_count[0])
	var r := int(alive_count[1])
	if a > 0 and r > 0 and time_left > 0.0:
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
		"damage": float(stats["damage"]),
		"accuracy": float(stats["hits"]) / maxf(1.0, float(stats["shots"])),
		"survived": player.time_alive,
		"alive_end": player.alive,
		"mvp": player.kills > 0 and player.kills >= team_best,
		"gun_kills": stats["gun_kills"],
		"gun_heads": stats["gun_heads"],
		"gun_damage": stats["gun_damage"],
		"guns_used": [str(player.weapons_st[0]["id"]), str(player.weapons_st[1]["id"])],
		"alive": [int(alive_count[0]), int(alive_count[1])],
		"top": top,
		"time": elapsed,
		"killed_by": killed_by,
	}
	Engine.time_scale = 1.0
	finished.emit(res)
