extends "res://scripts/match.gd"
## Firing range: a test lane for loadouts. No bots, no score and no rewards.
## Pop-up dummies at marked distances, strafing movers, long-range steel, a recoil board that keeps every hole,
## and a small wall-run course. SELECT opens the range menu (loadout, class, armor, target armor, respawn, exit).

const DISTS := [10, 25, 50, 75, 100, 150, 200, 300]
const DUMMY_X := [-7.0, -3.5, 0.0, 3.5, 7.0, -5.0, 0.0, 5.0]
const TARGET_HP := {"light": 80.0, "medium": 110.0, "heavy": 170.0}
const TARGET_ORDER := ["light", "medium", "heavy"]
const BOARD_POS := Vector3(-16.0, 1.7, -15.0)
const BOARD_SIZE := Vector2(4.0, 3.0)

class RangeMap:
	var size: float = 60.0
	var spawn_depth: float = 10.0
	var team_size: int = 1
	var match_time: float = 99999.0
	var map_name := "Firing Range"
	var net := RoadNet.new()
	var foot: Array = []
	var perches: Array = []
	var lamp_lights: Array = []
	var jump_pads: Array = []
	var landmark_pts: Dictionary = {}
	var banner_xf: Array = []
	var roof_holos: Array = []
	var park_pts: Array = []
	var plaza_pts: Array = []
	var tunnels: Array = []
	var wet_mats: Array = []

	func node_pos(_i: int) -> Vector3:
		return Vector3.ZERO

	func nearest_node(_p: Vector3) -> int:
		return 0

var targets: Array = []          # {node, pivot, base, pos, kind, hp, down_t, first_t, shots, hits, dmg, last_hit_t, dist, phase, amp, speed}
var target_armor := "medium"
var board_pos: Vector3 = BOARD_POS
var board_mm: MultiMesh
var board_i := 0
var board_count := 0
var info_lbl: Label
var last_lbl: Label
var menu_layer: CanvasLayer
var menu_panel: PanelContainer
var menu_btns: Dictionary = {}
var dirty := false
var respawn_t := -1.0
var nade_t := 0.0
var last_target: Dictionary = {}
var floaters: Array = []         # {node, t}
var menu_cool := 0.0


func _ready() -> void:
	is_range = true
	rng.randomize()
	map_id = 2
	is_day = true
	Game.is_day = true
	city = RangeMap.new()
	TEAM_SIZE = 1
	MATCH_TIME = 99999.0
	time_left = MATCH_TIME
	alive_count = [0, 0]
	_environment()
	_build_range()
	weather = WeatherFX.new()
	add_child(weather)
	weather.setup(self, _env, _sun, _psm, false, true, 1)     # always clear
	Game.make_3d_pool(self, 18)
	_make_pools()
	_spawn_range_player()
	spec_cam = Camera3D.new()
	spec_cam.far = 700.0
	add_child(spec_cam)
	player.cam.make_current()
	hud = HudScript.new()
	hud.match_ref = self
	add_child(hud)
	_build_overlay()
	_build_menu()
	Game.play_ambience(true)
	print("RANGE ready: ", targets.size(), " targets")


# ------------------------------------------------------------------ building
func _solid(pos: Vector3, sz: Vector3, mat: Material, rot_y: float = 0.0) -> MeshInstance3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation.y = rot_y
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	cs.shape = bs
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	body.add_child(mi)
	add_child(body)
	return mi


func _deco(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _sign(text: String, pos: Vector3, size: int = 96, col: Color = Color(1, 1, 1)) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.01
	l.outline_size = 18
	l.modulate = col
	l.position = pos
	l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	add_child(l)
	return l


func _build_range() -> void:
	var concrete := Game.flat_mat(Color(0.42, 0.43, 0.45), 0.95)
	var dirt := Game.flat_mat(Color(0.45, 0.38, 0.28), 1.0)
	var wall := Game.flat_mat(Color(0.3, 0.32, 0.35), 0.9)
	var line := Game.flat_mat(Color(0.95, 0.85, 0.2), 0.8)
	var neon := Game.glow_mat(Color(0.3, 0.95, 1.0), 1.6)
	# firing line pad and the long dirt lane
	_solid(Vector3(0, -0.5, 2.0), Vector3(90, 1.0, 24), concrete)
	_solid(Vector3(0, -0.5, -170.0), Vector3(90, 1.0, 320), dirt)
	_solid(Vector3(0, 0.02, -10.0 + 0.0), Vector3(40, 0.04, 0.25), line)        # firing line
	# side berms and the backstop
	_solid(Vector3(-46, 4.0, -150), Vector3(2, 8, 360), wall)
	_solid(Vector3(46, 4.0, -150), Vector3(2, 8, 360), wall)
	_solid(Vector3(0, 9.0, -332), Vector3(92, 18, 4), wall)
	_solid(Vector3(0, 3.0, 14.5), Vector3(92, 6, 1), wall)
	# booth roof over the firing line
	for x: float in [-20.0, -10.0, 0.0, 10.0, 20.0]:
		_solid(Vector3(x, 1.6, 9.5), Vector3(0.25, 3.2, 0.25), wall)
	_solid(Vector3(0, 3.3, 7.0), Vector3(44, 0.25, 7), wall)
	_deco(self, Vector3(0, 3.15, 3.6), Vector3(44, 0.06, 0.08), neon)
	# distance lines and markers
	for d: int in DISTS:
		_deco(self, Vector3(0, 0.03, -float(d)), Vector3(70, 0.02, 0.18), Game.flat_mat(Color(0.85, 0.85, 0.8), 0.9))
		_sign("%d m" % d, Vector3(-28, 3.5 + d * 0.02, -float(d)), 120 + d / 2, Color(0.4, 0.95, 1.0))
		_sign("%d m" % d, Vector3(28, 3.5 + d * 0.02, -float(d)), 120 + d / 2, Color(0.4, 0.95, 1.0))
	# minimap footprint: the lane, the berms and the course
	city.foot.append([PackedVector2Array([Vector2(-45, 14), Vector2(45, 14), Vector2(45, -330), Vector2(-45, -330)]), Color(0.36, 0.33, 0.27, 0.8)])
	city.foot.append([PackedVector2Array([Vector2(-45, 14), Vector2(45, 14), Vector2(45, -10), Vector2(-45, -10)]), Color(0.45, 0.46, 0.48, 0.85)])
	# pop-up dummies (steel plates past 100 m)
	for i: int in DISTS.size():
		var d := float(DISTS[i])
		var kind := "steel" if d > 100.0 else "dummy"
		_add_target(Vector3(DUMMY_X[i], 0.0, -d), kind)
	# strafing movers
	_add_target(Vector3(14.0, 0.0, -30.0), "mover", 4.5, 2.8)
	_add_target(Vector3(14.0, 0.0, -60.0), "mover", 6.0, 3.6)
	_sign("MOVING", Vector3(14, 3.2, -30), 90, Color(1.0, 0.6, 0.3))
	_sign("MOVING", Vector3(14, 3.2, -60), 90, Color(1.0, 0.6, 0.3))
	_build_board()
	_build_course(wall, neon)


func _build_board() -> void:
	var white := Game.flat_mat(Color(0.92, 0.92, 0.9), 0.95)
	var board := _solid(BOARD_POS, Vector3(BOARD_SIZE.x, BOARD_SIZE.y, 0.12), white)
	var grid := Game.flat_mat(Color(0.35, 0.37, 0.4), 0.9)
	for k: int in 9:
		var x := -BOARD_SIZE.x * 0.5 + k * BOARD_SIZE.x / 8.0
		_deco(self, BOARD_POS + Vector3(x, 0, 0.065), Vector3(0.012, BOARD_SIZE.y, 0.005), grid)
	for k: int in 7:
		var y := -BOARD_SIZE.y * 0.5 + k * BOARD_SIZE.y / 6.0
		_deco(self, BOARD_POS + Vector3(0, y, 0.065), Vector3(BOARD_SIZE.x, 0.012, 0.005), grid)
	var dot := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.06
	cm.bottom_radius = 0.06
	cm.height = 0.01
	dot.mesh = cm
	dot.material_override = Game.glow_mat(Color(1.0, 0.15, 0.15), 1.5)
	dot.rotation.x = PI * 0.5
	dot.position = BOARD_POS + Vector3(0, 0, 0.07)
	add_child(dot)
	_sign("RECOIL BOARD  -  aim at the red dot", BOARD_POS + Vector3(0, 2.0, 0), 64, Color(1.0, 0.9, 0.4))
	for s: float in [-1.0, 1.0]:
		_solid(BOARD_POS + Vector3(s * 1.2, -1.3, -0.1), Vector3(0.12, 1.6, 0.12), Game.flat_mat(Color(0.2, 0.2, 0.22)))
	# bullet holes: one multimesh, ring buffer
	board_mm = MultiMesh.new()
	board_mm.transform_format = MultiMesh.TRANSFORM_3D
	var hm := QuadMesh.new()
	hm.size = Vector2(0.035, 0.035)
	board_mm.mesh = hm
	board_mm.instance_count = 400
	board_mm.visible_instance_count = 0
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = board_mm
	mmi.material_override = Game.flat_mat(Color(0.05, 0.05, 0.06), 1.0)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	board.set_meta("board", true)
	(board.get_parent() as Node).set_meta("board", true)


func _build_course(wall: Material, neon: Material) -> void:
	# wall-run lane, a jump box and a tower on the right side of the firing line
	_sign("MOVEMENT COURSE", Vector3(32, 5.0, -4), 90, Color(0.6, 1.0, 0.6))
	_solid(Vector3(30, 2.0, -22), Vector3(0.6, 4.0, 22), wall)
	_solid(Vector3(38, 2.5, -40), Vector3(0.6, 5.0, 22), wall)
	_deco(self, Vector3(29.68, 3.6, -22), Vector3(0.04, 0.08, 22), neon)
	_deco(self, Vector3(37.68, 4.6, -40), Vector3(0.04, 0.08, 22), neon)
	_solid(Vector3(34, 1.0, -8), Vector3(4, 2.0, 4), wall)
	_solid(Vector3(40, 3.5, -60), Vector3(6, 7.0, 6), wall)
	_solid(Vector3(40, 0.9, -52.5), Vector3(4, 0.3, 9), wall, 0.0)


func _add_target(base: Vector3, kind: String, amp: float = 0.0, speed: float = 0.0) -> void:
	var root := Node3D.new()
	root.position = base
	add_child(root)
	var pivot := Node3D.new()        # hinge at the feet: the dummy tips back when it drops
	root.add_child(pivot)
	var body_m := Game.flat_mat(Color(0.95, 0.45, 0.12), 0.7) if kind != "steel" else Game.flat_mat(Color(0.55, 0.57, 0.6), 0.35, 0.8)
	var head_m := Game.flat_mat(Color(1.0, 0.82, 0.2), 0.6) if kind != "steel" else body_m
	if kind == "steel":
		# big steel silhouette (same hit zones as a soldier)
		_deco(pivot, Vector3(0, 0.75, 0), Vector3(0.62, 1.5, 0.05), body_m)
		var hd := MeshInstance3D.new()
		var sm := CylinderMesh.new()
		sm.top_radius = 0.17
		sm.bottom_radius = 0.17
		sm.height = 0.05
		hd.mesh = sm
		hd.material_override = head_m
		hd.rotation.x = PI * 0.5
		hd.position = Vector3(0, 1.62, 0)
		pivot.add_child(hd)
	else:
		_deco(pivot, Vector3(-0.11, 0.42, 0), Vector3(0.16, 0.84, 0.18), body_m)       # legs
		_deco(pivot, Vector3(0.11, 0.42, 0), Vector3(0.16, 0.84, 0.18), body_m)
		_deco(pivot, Vector3(0, 0.92, 0), Vector3(0.44, 0.22, 0.24), body_m)          # hips
		_deco(pivot, Vector3(0, 1.22, 0), Vector3(0.56, 0.42, 0.28), body_m)          # chest
		_deco(pivot, Vector3(-0.34, 1.1, 0), Vector3(0.12, 0.6, 0.14), body_m)        # arms
		_deco(pivot, Vector3(0.34, 1.1, 0), Vector3(0.12, 0.6, 0.14), body_m)
		_deco(pivot, Vector3(0, 1.47, 0), Vector3(0.12, 0.08, 0.12), body_m)          # neck
		var hd := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.17
		sm.height = 0.34
		hd.mesh = sm
		hd.material_override = head_m
		hd.position = Vector3(0, 1.62, 0)
		pivot.add_child(hd)
		_deco(pivot, Vector3(0, 1.24, 0.15), Vector3(0.2, 0.2, 0.01), Game.flat_mat(Color(0.1, 0.1, 0.1)))   # chest ring
	# stand
	_deco(root, Vector3(0, 0.05, 0.25), Vector3(0.8, 0.1, 0.5), Game.flat_mat(Color(0.2, 0.21, 0.23), 0.6, 0.5))
	var hp_lbl := Label3D.new()
	hp_lbl.font_size = 48
	hp_lbl.pixel_size = 0.0009
	hp_lbl.fixed_size = true
	hp_lbl.visible = false
	hp_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	hp_lbl.position = Vector3(0, 2.15, 0)
	hp_lbl.outline_size = 10
	root.add_child(hp_lbl)
	targets.append({"node": root, "pivot": pivot, "base": base, "pos": base, "kind": kind, "hp": TARGET_HP[target_armor],
		"down_t": 0.0, "first_t": -1.0, "shots": 0, "hits": 0, "dmg": 0.0, "last_hit_t": -100.0, "amp": amp, "speed": speed,
		"phase": rng.randf() * TAU, "label": hp_lbl})


# ------------------------------------------------------------------ player
func _spawn_range_player() -> void:
	if player != null and is_instance_valid(player):
		player.queue_free()
	player = PlayerController.new()
	add_child(player)
	player.setup(self, Vector3(0, 0.1, 4.0), 0.0)
	if hud != null:
		player.cam.make_current()
	stats = {"kills": 0, "headshots": 0, "assists": 0, "damage": 0.0, "shots": 0, "hits": 0,
		"gun_kills": {}, "gun_heads": {}, "gun_damage": {}, "chal": {}}
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if OS.get_name() != "Android" and not Game.shots else Input.MOUSE_MODE_VISIBLE


func _player_killed(_killer, _w: Dictionary, _head: bool) -> void:
	respawn_t = 1.5
	_toast("You were caught in your own blast - respawning")


func quit_match() -> void:
	_exit_to_menu(true)


func _exit_to_menu(to_loadout: bool) -> void:
	if ended:
		return
	ended = true
	get_tree().paused = false
	set_physics_process(false)
	Engine.time_scale = 1.0
	main_ref.call_deferred("leave_range", to_loadout)


# ------------------------------------------------------------------ frame
func _physics_process(dt: float) -> void:
	if ended:
		return
	elapsed += dt
	sound_budget = 4
	_update_fx(dt)
	_update_grenades(dt)
	_update_emp(dt)
	_update_class_gear(dt)
	_update_targets(dt)
	_update_floaters(dt)
	if respawn_t > 0.0:
		respawn_t -= dt
		if respawn_t <= 0.0:
			respawn_t = -1.0
			_spawn_range_player()
	if player != null and player.alive:
		# endless ammo and gear on the range
		for i: int in player.weapons_st.size():
			var st: Dictionary = player.weapons_st[i]
			player.reserve[i] = maxi(int(player.reserve[i]), int(st["mag"]) * 3)
		nade_t -= dt
		if nade_t <= 0.0:
			nade_t = 4.0
			player.grenades = mini(player.grenades + 1, Game.max_grenades())
			player.tac_left = mini(player.tac_left + 1, int(Game.CLASSES[player.pclass]["tac_count"]))
	menu_cool -= dt
	if Input.is_action_just_pressed("scoreboard") and not get_tree().paused and menu_cool <= 0.0:
		_open_menu()
	_update_overlay()
	if Game.autotest:
		_autotest_range(dt)


var _at := 0.0
var _at_n := 0


## Headless check: shoots every target and the recoil board, swaps loadout/class/armor, opens the menu.
func _autotest_range(dt: float) -> void:
	_at -= dt
	if _at > 0.0 or player == null or not player.alive:
		return
	_at = 0.12
	_at_n += 1
	var st: Dictionary = player.cur_stats()
	var o: Vector3 = player.cam.global_position
	if _at_n % 5 == 0:
		player_shot(o, (BOARD_POS + Vector3(randf_range(-0.3, 0.3), randf_range(-0.3, 0.3), 0) - o).normalized(), st, o, true)
	else:
		var t: Dictionary = targets[_at_n % targets.size()]
		var aim: Vector3 = t["pos"] + Vector3(0, 1.62 if _at_n % 3 == 0 else 1.1, 0)
		player_shot(o, (aim - o).normalized(), st, o, true)
	if _at_n == 60:
		_open_menu()
		for k: String in ["loadout", "class", "armor", "targets"]:
			_menu_pressed(k)
		_refresh_menu()
		close_menu()
		print("AUTOTEST: range respawned with ", Game.player_class(), " / ", Game.player_armor(), " targets ", target_armor)
	if _at_n == 90:
		clear_board()


func _update_targets(dt: float) -> void:
	for t: Dictionary in targets:
		var node: Node3D = t["node"]
		if str(t["kind"]) == "mover":
			t["phase"] = float(t["phase"]) + dt * float(t["speed"]) / maxf(float(t["amp"]), 0.1)
			var p: Vector3 = t["base"] + Vector3(sin(float(t["phase"])) * float(t["amp"]), 0, 0)
			t["pos"] = p
			node.position = p
		var pivot: Node3D = t["pivot"]
		var hpmax := float(TARGET_HP[target_armor])
		if float(t["down_t"]) > 0.0:
			t["down_t"] = float(t["down_t"]) - dt
			pivot.rotation.x = move_toward(pivot.rotation.x, -1.45, dt * 9.0)
			if float(t["down_t"]) <= 0.0:
				_reset_target(t)
		else:
			pivot.rotation.x = move_toward(pivot.rotation.x, 0.0, dt * 6.0)
			# partial damage heals after a pause so every string starts fresh
			if float(t["hp"]) < hpmax and elapsed - float(t["last_hit_t"]) > 2.5:
				_reset_target(t)
			if str(t["kind"]) == "steel":
				pivot.rotation.x = move_toward(pivot.rotation.x, 0.0, dt * 2.0)
		var lbl: Label3D = t["label"]
		var hurt := float(t["hp"]) < hpmax and str(t["kind"]) != "steel"
		lbl.visible = hurt or float(t["down_t"]) > 0.0
		if lbl.visible:
			lbl.text = "%d / %d" % [int(ceilf(maxf(float(t["hp"]), 0.0))), int(hpmax)] if float(t["down_t"]) <= 0.0 else "DOWN"
			lbl.modulate = Color(1, 1, 1, 0.9) if float(t["down_t"]) <= 0.0 else Color(0.5, 1.0, 0.6)


func _reset_target(t: Dictionary) -> void:
	if int(t["shots"]) > 0:
		t["prev_dmg"] = float(t["dmg"])
		t["prev_shots"] = int(t["shots"])
	t["hp"] = float(TARGET_HP[target_armor])
	t["down_t"] = 0.0
	t["first_t"] = -1.0
	t["shots"] = 0
	t["hits"] = 0
	t["dmg"] = 0.0


# ------------------------------------------------------------------ shooting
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
	var best: Dictionary = {}
	var best_head := false
	for t: Dictionary in targets:
		if float(t["down_t"]) > 0.0:
			continue
		var tp: Vector3 = t["pos"]
		var th := _ray_sphere(origin, dir, tp + Vector3(0.0, 1.62, 0.0), 0.17)
		if th > 0.0 and th < best_t:
			best = t
			best_t = th
			best_head = true
		var tb := _ray_cyl(origin, dir, tp, 0.3, 0.0, 1.5)
		if tb > 0.0 and tb < best_t:
			best = t
			best_t = tb
			best_head = false
	var hitp := origin + dir * best_t
	if not best.is_empty():
		_hit_target(best, best_t, best_head, st, first_pellet, hitp)
	elif not hitw.is_empty():
		_puff(hitp, false)
		var col = hitw.get("collider")
		if col != null and (col as Node).has_meta("board"):
			_board_hole(hitp)
	if first_pellet and rng.randf() < 0.6:
		_tracer(muzzle, hitp)


func _hit_target(t: Dictionary, dist: float, head: bool, st: Dictionary, first_pellet: bool, hitp: Vector3) -> void:
	var dmg := _falloff(st, dist) * (float(st["headshot"]) if head else 1.0)
	if float(t["first_t"]) < 0.0:
		t["first_t"] = elapsed
	if first_pellet:
		t["shots"] = int(t["shots"]) + 1
		stats["hits"] = int(stats["hits"]) + 1
	t["hits"] = int(t["hits"]) + 1
	t["dmg"] = float(t["dmg"]) + dmg
	t["hp"] = float(t["hp"]) - dmg
	t["last_hit_t"] = elapsed
	hud.hitmarker(head)
	var f := Engine.get_physics_frames()
	if f != _hit_sfx_frame:
		_hit_sfx_frame = f
		Game.sfx("headshot" if head else "hitmarker", -3.0, 1.35 if str(t["kind"]) == "steel" else 1.0)
	_puff(hitp, false)
	_floater(hitp + Vector3(0, 0.25, 0), "%d" % int(roundf(dmg)), Color(1.0, 0.85, 0.2) if head else Color(1, 1, 1))
	if str(t["kind"]) == "steel":
		(t["pivot"] as Node3D).rotation.x = -0.25     # plate swings back
	last_target = t
	t["last_dist"] = dist
	t["last_dmg"] = dmg
	t["last_head"] = head
	t["gun"] = str(st["name"])
	t["expect"] = _expected(st, dist)
	if float(t["hp"]) <= 0.0 and str(t["kind"]) != "steel":
		t["down_t"] = 1.6
		t["ttk"] = (elapsed - float(t["first_t"])) * 1000.0
		t["kill_shots"] = int(t["shots"])
		stats["kills"] = int(stats["kills"]) + 1
		hud.xp_popup("TARGET DOWN  %d SHOTS" % int(t["shots"]))
		if head:
			stats["headshots"] = int(stats["headshots"]) + 1
		Game.sfx("kill", -6.0)
	elif float(t["hp"]) <= 0.0:
		t["ttk"] = (elapsed - float(t["first_t"])) * 1000.0
		t["kill_shots"] = int(t["shots"])
		_reset_target(t)


## What the gun should do at this range against the current target armor (every pellet on target).
func _expected(st: Dictionary, dist: float) -> Dictionary:
	var hp := float(TARGET_HP[target_armor])
	var per := _falloff(st, dist) * float(st["pellets"])
	var stk := int(ceil(hp / maxf(per, 0.01)))
	return {"stk": stk, "ttk": float(stk - 1) * 60000.0 / maxf(float(st["rpm"]), 1.0), "per": per}


func _board_hole(p: Vector3) -> void:
	var xf := Transform3D(Basis.IDENTITY, Vector3(p.x, p.y, BOARD_POS.z + 0.075))
	board_mm.set_instance_transform(board_i, xf)
	board_i = (board_i + 1) % board_mm.instance_count
	board_count = mini(board_count + 1, board_mm.instance_count)
	board_mm.visible_instance_count = board_count


func clear_board() -> void:
	board_count = 0
	board_i = 0
	board_mm.visible_instance_count = 0


func aim_assist_query(origin: Vector3, fwd: Vector3, max_deg: float) -> Dictionary:
	var best: Dictionary = {}
	var best_eff := deg_to_rad(max_deg)
	var best_dir := Vector3.ZERO
	var idx := -1
	for i: int in targets.size():
		var t: Dictionary = targets[i]
		if float(t["down_t"]) > 0.0:
			continue
		var aimp: Vector3 = t["pos"] + Vector3(0.0, 1.35, 0.0)
		var rel := aimp - origin
		var d := rel.length()
		if d > 140.0 or d < 1.0:
			continue
		var dirn := rel / d
		var eff := fwd.angle_to(dirn) - atan(0.45 / d)
		if eff < best_eff:
			best_eff = eff
			best = t
			best_dir = dirn
			idx = i
	if best.is_empty():
		return {}
	var want_yaw := atan2(-best_dir.x, -best_dir.z)
	var want_pitch := asin(clampf(best_dir.y, -1.0, 1.0))
	return {"dyaw": wrapf(want_yaw - player.yaw, -PI, PI), "dpitch": want_pitch - player.pitch,
		"want_yaw": want_yaw, "want_pitch": want_pitch, "id": 100000 + idx}


func _floater(p: Vector3, text: String, col: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 56
	l.pixel_size = 0.0009
	l.fixed_size = true
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.outline_size = 12
	l.modulate = col
	add_child(l)
	l.global_position = p + Vector3(rng.randf_range(-0.15, 0.15), 0, 0)
	floaters.append({"node": l, "t": 0.0})
	if floaters.size() > 40:
		(floaters[0]["node"] as Node).queue_free()
		floaters.remove_at(0)


func _update_floaters(dt: float) -> void:
	for i: int in range(floaters.size() - 1, -1, -1):
		var e: Dictionary = floaters[i]
		e["t"] = float(e["t"]) + dt
		var l: Label3D = e["node"]
		l.position.y += dt * 0.9
		l.modulate.a = clampf(1.2 - float(e["t"]), 0.0, 1.0)
		if float(e["t"]) > 1.2:
			l.queue_free()
			floaters.remove_at(i)


# ------------------------------------------------------------------ overlay
func _build_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.04, 0.07, 0.72)
	sb.border_color = Color(0.3, 0.9, 1.0, 0.6)
	sb.set_border_width_all(2)
	sb.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", sb)
	panel.position = Vector2(1480, 330)
	panel.custom_minimum_size = Vector2(420, 0)
	layer.add_child(panel)
	var v := VBoxContainer.new()
	panel.add_child(v)
	info_lbl = Label.new()
	info_lbl.add_theme_font_size_override("font_size", 22)
	info_lbl.add_theme_color_override("font_color", Color(0.4, 0.95, 1.0))
	v.add_child(info_lbl)
	last_lbl = Label.new()
	last_lbl.add_theme_font_size_override("font_size", 21)
	v.add_child(last_lbl)


func _update_overlay() -> void:
	if player == null or not is_instance_valid(player) or player.weapons_st.is_empty():
		return
	var st: Dictionary = player.cur_stats()
	info_lbl.text = "%s\nTargets: %s armor (%d HP)\nRecoil  V %.2f  H %.2f" % [str(st["name"]).to_upper(),
		str(target_armor).capitalize(), int(TARGET_HP[target_armor]), float(st["recoil_v"]), float(st["recoil_h"])]
	if last_target.is_empty():
		last_lbl.text = "Shoot a target to see\ndamage, shots and time to kill."
		return
	var t := last_target
	var ex: Dictionary = t.get("expect", {})
	var txt := "LAST TARGET  %d m\n" % int(float(t.get("last_dist", 0.0)))
	txt += "Hit for %d%s\n" % [int(roundf(float(t.get("last_dmg", 0.0)))), "  HEADSHOT" if bool(t.get("last_head", false)) else ""]
	if int(t["shots"]) > 0:
		txt += "This string: %d dmg, %d shots\n" % [int(float(t["dmg"])), int(t["shots"])]
	elif t.has("prev_shots"):
		txt += "Last string: %d dmg, %d shots\n" % [int(float(t["prev_dmg"])), int(t["prev_shots"])]
	if t.has("ttk"):
		txt += "Last kill: %d shots in %d ms\n" % [int(t["kill_shots"]), int(float(t["ttk"]))]
	if not ex.is_empty():
		txt += "On paper: %d shots, %d ms" % [int(ex["stk"]), int(float(ex["ttk"]))]
	last_lbl.text = txt


func _toast(text: String) -> void:
	if hud != null and hud.has_method("add_killfeed"):
		hud.add_killfeed("RANGE", 0, "", text, 0, false)


# ------------------------------------------------------------------ range menu
func _build_menu() -> void:
	menu_layer = CanvasLayer.new()
	menu_layer.layer = 5
	menu_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(menu_layer)
	menu_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.03, 0.06, 0.93)
	sb.border_color = Color(0.3, 0.9, 1.0, 0.9)
	sb.set_border_width_all(3)
	sb.set_content_margin_all(26)
	menu_panel.add_theme_stylebox_override("panel", sb)
	menu_panel.position = Vector2(610, 150)
	menu_panel.custom_minimum_size = Vector2(700, 0)
	menu_panel.visible = false
	menu_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	menu_layer.add_child(menu_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	menu_panel.add_child(v)
	var title := Label.new()
	title.text = "FIRING RANGE"
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Color(0.4, 0.95, 1.0))
	v.add_child(title)
	for key: String in ["loadout", "class", "armor", "targets", "respawn", "board", "edit", "exit", "resume"]:
		var b := Button.new()
		b.custom_minimum_size = Vector2(640, 56)
		b.add_theme_font_size_override("font_size", 24)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.process_mode = Node.PROCESS_MODE_ALWAYS
		b.pressed.connect(_menu_pressed.bind(key))
		b.gui_input.connect(_menu_gui_input.bind(key))      # buttons keep working while the range is paused
		v.add_child(b)
		menu_btns[key] = b
	var hint := Label.new()
	hint.text = "A: change / select     B or SELECT: close (changes apply on respawn)"
	hint.add_theme_font_size_override("font_size", 18)
	hint.add_theme_color_override("font_color", Color(0.65, 0.68, 0.72))
	v.add_child(hint)
	_refresh_menu()


func _refresh_menu() -> void:
	var lo := Game.active_loadout()
	var ls: Array = Game.save["loadouts"]
	var li := int(Game.save.get("active_loadout", 0))
	var pg := Game.loadout_gun("primary")
	var sg := Game.loadout_gun("secondary")
	var names := "%s / %s" % [str(Game.weapons[pg]["name"]) if pg != "" else "-", str(Game.weapons[sg]["name"]) if sg != "" else "-"]
	menu_btns["loadout"].text = "LOADOUT  <  %02d / %02d  >    %s" % [li + 1, ls.size(), names]
	menu_btns["class"].text = "CLASS  <  %s  >" % Game.player_class().to_upper()
	menu_btns["armor"].text = "ARMOR  <  %s  >" % Game.player_armor().to_upper()
	menu_btns["targets"].text = "TARGET ARMOR  <  %s  (%d HP)  >" % [target_armor.to_upper(), int(TARGET_HP[target_armor])]
	menu_btns["respawn"].text = "RESPAWN WITH THIS LOADOUT" + ("   *" if dirty else "")
	menu_btns["board"].text = "CLEAR RECOIL BOARD"
	menu_btns["edit"].text = "EDIT LOADOUTS  (back to Customize)"
	menu_btns["exit"].text = "EXIT RANGE"
	menu_btns["resume"].text = "RESUME"
	var _unused = lo


func _open_menu() -> void:
	_refresh_menu()
	menu_panel.visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	(menu_btns["loadout"] as Button).grab_focus()
	Game.sfx("ui_select", -6.0)


func close_menu() -> void:
	menu_cool = 0.3
	menu_panel.visible = false
	get_tree().paused = false
	if dirty:
		dirty = false
		_spawn_range_player()
	elif OS.get_name() != "Android" and not Game.shots:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _cycle(key: String, dir: int) -> void:
	match key:
		"loadout":
			var n: int = (Game.save["loadouts"] as Array).size()
			Game.save["active_loadout"] = (int(Game.save["active_loadout"]) + dir + n) % n
			Game.save_game()
			dirty = true
		"class":
			var co: Array = Game.CLASS_ORDER
			var i := co.find(Game.player_class())
			Game.set_class(str(co[(i + dir + co.size()) % co.size()]))
			dirty = true
		"armor":
			var order: Array = ["light", "medium", "heavy"]
			var j := order.find(Game.player_armor())
			Game.set_armor(str(order[(j + dir + 3) % 3]))
			dirty = true
		"targets":
			target_armor = str(TARGET_ORDER[(TARGET_ORDER.find(target_armor) + dir + 3) % 3])
			for t: Dictionary in targets:
				_reset_target(t)


func _menu_pressed(key: String) -> void:
	Game.sfx("ui_select", -6.0)
	match key:
		"loadout", "class", "armor", "targets":
			_cycle(key, 1)
		"respawn":
			dirty = true
			close_menu()
			return
		"board":
			clear_board()
		"edit":
			menu_panel.visible = false
			_exit_to_menu(true)
			return
		"exit":
			menu_panel.visible = false
			_exit_to_menu(false)
			return
		"resume":
			close_menu()
			return
	_refresh_menu()


func _menu_gui_input(event: InputEvent, key: String) -> void:
	if not menu_panel.visible:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("scoreboard"):
		menu_panel.accept_event()
		close_menu()
	elif key in ["loadout", "class", "armor", "targets"] and (event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")):
		menu_panel.accept_event()
		Game.sfx("ui_select", -6.0)
		_cycle(key, -1 if event.is_action_pressed("ui_left") else 1)
		_refresh_menu()
