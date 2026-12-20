extends Node
## Screenshot mode (CI only): `godot -- --screenshots` walks the menus and a live match and saves PNGs to $SHOT_DIR.

var main_ref = null
var dir: String = ""


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _snap(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(dir + "/" + shot_name + ".png")
		print("SHOT saved ", shot_name)


## Waits on physics frames (CI renders slowly, so wall-clock waits don't advance physics enough).
func _settle(p: PlayerController, want_ads: bool) -> void:
	for i: int in 400:
		await get_tree().physics_frame
		if i > 45 and (not want_ads or p.ads_amt >= 1.0):
			break


func _save_frame(gname: String, k: int) -> void:
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.resize(720, 405, Image.INTERPOLATE_BILINEAR)
		img.save_jpg(dir + "/gif/%s_%03d.jpg" % [gname, k], 0.86)


## Close looks at a glyph banner and a rooftop hologram using a free camera.
func _holo_closeups(m, p: PlayerController) -> void:
	var c := Camera3D.new()
	c.fov = 60.0
	m.add_child(c)
	c.make_current()
	if not m.city.banner_xf.is_empty():
		var e: Array = m.city.banner_xf[0]
		var t: Transform3D = e[0]
		var n := t.basis.z.normalized()
		c.global_position = t.origin + n * 14.0 + Vector3(0, -t.basis.y.length() * 0.3, 0) + t.basis.x.normalized() * 4.0
		c.look_at(t.origin, Vector3.UP)
		await _wait(0.6)
		await _snap("07c_holo_banner")
	if not m.city.roof_holos.is_empty():
		var rh: Dictionary = m.city.roof_holos[0]
		var pos: Vector3 = rh["pos"]
		c.global_position = pos + Vector3(14.0, 2.0, 14.0)
		c.look_at(pos + Vector3(0, 4.0, 0), Vector3.UP)
		await _wait(0.6)
		await _snap("07d_roof_hologram")
		for f: int in 36:
			c.global_position = pos + Vector3(cos(f * 0.06) * 18.0, 3.0, sin(f * 0.06) * 18.0)
			c.look_at(pos + Vector3(0, 4.0, 0), Vector3.UP)
			for j: int in 2:
				await get_tree().physics_frame
			await RenderingServer.frame_post_draw
			_save_frame("roof_holo", f)
	p.cam.make_current()
	c.queue_free()


## Free-camera tour of the new street level: lamps, cars, plaza deck, park hill, skybridge, maglev.
func _city_tour(m, p: PlayerController) -> void:
	var c := Camera3D.new()
	c.fov = 70.0
	m.add_child(c)
	c.make_current()
	var city = m.city
	var n0: Vector3 = city.node_pos(4, 4)
	c.global_position = n0 + Vector3(4.0, 1.75, -9.0)
	c.look_at(n0 + Vector3(-2.0, 2.2, -60.0), Vector3.UP)
	await _wait(0.6)
	await _snap("07e_street_level")
	c.global_position = n0 + Vector3(9.0, 2.0, 3.0)
	c.look_at(n0 + Vector3(-40.0, 3.0, 8.0), Vector3.UP)
	await _wait(0.4)
	await _snap("07f_intersection")
	if not city.plaza_pts.is_empty():
		var pz: Vector3 = city.plaza_pts[0]
		c.global_position = pz + Vector3(14.0, 6.0, 22.0)
		c.look_at(pz + Vector3(0, 2.0, 0), Vector3.UP)
		await _wait(0.4)
		await _snap("07g_plaza_deck")
	if not city.park_pts.is_empty():
		var pk: Vector3 = city.park_pts[0]
		c.global_position = pk + Vector3(15.0, 4.5, 17.0)
		c.look_at(pk + Vector3(0, 2.0, 0), Vector3.UP)
		await _wait(0.4)
		await _snap("07h_park_hill")
	if not city.bridge_pts.is_empty():
		var br: Array = city.bridge_pts[0]
		var bc: Vector3 = br[0]
		var bb: Basis = br[1]
		c.global_position = Vector3(bc.x, 1.8, bc.z) + bb.x * 9.0
		c.look_at(bc, Vector3.UP)
		await _wait(0.4)
		await _snap("07i_skybridge")
	var ml: Vector3 = city.node_pos(3, 2)
	c.global_position = ml + Vector3(3.0, 2.0, 12.0)
	c.look_at(ml + Vector3(0.0, 15.0, 70.0), Vector3.UP)
	await _wait(0.4)
	await _snap("07j_maglev")
	# drive down a street for a GIF
	var s0: Vector3 = city.node_pos(2, 4)
	for f: int in 48:
		c.global_position = s0 + Vector3(-1.5, 2.1, 6.0 + f * 1.1)
		c.look_at(c.global_position + Vector3(0.18, -0.02, 1.0), Vector3.UP)
		for j: int in 2:
			await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		_save_frame("street_drive", f)
	p.cam.make_current()
	c.queue_free()


## Slow look across the skyline to show the holograms (viewmodel hidden).
func _city_pan(p: PlayerController) -> void:
	p.vm_root.visible = false
	p.yaw = -PI * 0.5 + 0.7
	p.pitch = 0.28
	await _settle(p, false)
	await _snap("07b_holo_skyline")
	for f: int in 44:
		p.yaw -= 0.032
		for j: int in 2:
			await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		_save_frame("city_holo", f)
	p.vm_root.visible = true
	p.pitch = 0.04


## Records an aim-in / hold / aim-out sequence as small JPG frames (turned into GIFs afterwards).
func _gif(p: PlayerController, gname: String, gid: String, atts: Array) -> void:
	DirAccess.make_dir_recursive_absolute(dir + "/gif")
	p.rebuild_weapon(0, gid, atts)
	p.select_weapon(0)
	p.force_ads = false
	p.ads_override = 0.0
	await _settle(p, false)
	var seq: Array = []
	for i: int in 5: seq.append(0.0)
	for i: int in 10:
		var t := float(i + 1) / 10.0
		seq.append(t * t * (3.0 - 2.0 * t))
	for i: int in 16: seq.append(1.0)
	for i: int in 8:
		var t2 := 1.0 - float(i + 1) / 8.0
		seq.append(t2 * t2 * (3.0 - 2.0 * t2))
	for i: int in 3: seq.append(0.0)
	var k := 0
	for a: float in seq:
		p.force_ads = a > 0.0
		p.ads_override = a
		if a >= 1.0:
			p.yaw -= 0.0045   # slow pan across the street while aimed
		for j: int in 2:
			await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		if img != null:
			img.resize(720, 405, Image.INTERPOLATE_BILINEAR)
			img.save_jpg(dir + "/gif/%s_%03d.jpg" % [gname, k], 0.86)
		k += 1
	p.ads_override = -1.0
	p.force_ads = false
	print("GIF frames ", gname, " ", k)


func _find_pair(m) -> Array:
	var best: Array = []
	for b: Bot in m.teams[0]:
		if not b.alive or b.target == null or b.in_spawn:
			continue
		var t = b.target
		if bool(t.is_player) or not bool(t.alive):
			continue
		var tp: Vector3 = t.pos
		var d := b.pos.distance_to(tp)
		if d > 12.0 and d < 55.0:
			return [b, t]
	return best


func run() -> void:
	dir = OS.get_environment("SHOT_DIR")
	if dir == "":
		dir = OS.get_user_data_dir() + "/shots"
	DirAccess.make_dir_recursive_absolute(dir)
	# A mid-progress profile so the menus show levels and unlocks
	Game.save["player_xp"] = 9500
	Game.save["gun_xp"] = {"m4": 5200, "vector": 1600, "m1911": 900, "glock18": 300, "m870": 400}
	Game.set_loadout_gun("primary", "m4")
	Game.set_loadout_gun("secondary", "m1911")
	Game.save["credits"] = 12850
	Game.save["owned"] = {"m4": {"holo": true, "comp": true, "longbarrel": true, "vgrip": true, "extmag": true, "fin_tan": true, "reddot": true, "kobra": true}}
	Game.set_att("m4", "optic", "holo")
	Game.set_att("m4", "muzzle", "comp")
	Game.set_att("m4", "barrel", "longbarrel")
	Game.set_att("m4", "underbarrel", "vgrip")
	Game.set_att("m4", "magazine", "extmag")
	Game.set_att("m4", "finish", "fin_tan")
	await _gun_range()
	main_ref.show_menu(null)
	await _wait(2.0)
	await _snap("01_main_menu")
	main_ref.menu.show_loadout()
	await _wait(1.5)
	await _snap("02_loadout")
	main_ref.menu._open_dropdown("primary")
	await _wait(0.8)
	await _snap("02a_loadout_dropdown")
	main_ref.menu.show_weapon_select("primary")
	await _wait(1.2)
	await _snap("02c_weapon_select")
	main_ref.menu.show_customize("m4")
	await _wait(1.2)
	await _snap("02d_customize")
	main_ref.menu._open_picker("m4", "optic")
	await _wait(1.0)
	await _snap("02b_attachment_picker")
	main_ref.menu._open_picker("m4", "finish")
	await _wait(1.0)
	await _snap("02e_finish_challenges")
	main_ref.menu.show_armory()
	await _wait(1.5)
	await _snap("03_armory")

	main_ref.force_map = 0
	main_ref.force_day = 0
	main_ref.start_match()
	await _wait(4.0)
	await _snap("04_spawn")
	var m = main_ref.match_node
	var p: PlayerController = m.player
	Engine.time_scale = 3.0
	var pair: Array = []
	for i: int in 150:
		await _wait(1.0)
		if float(m.elapsed) > 60.0:
			pair = _find_pair(m)
			if not pair.is_empty():
				break
	Engine.time_scale = 1.0
	print("SHOT match elapsed ", m.elapsed, " pair ", not pair.is_empty())
	if not pair.is_empty():
		var blue: Bot = pair[0]
		var red: Bot = pair[1]
		var d := red.pos - blue.pos
		d.y = 0.0
		d = d.normalized()
		var side := Vector3(-d.z, 0.0, d.x)
		var pp: Vector3 = m.city.clamp_to_street(blue.pos - d * 5.0 + side * 1.2)
		p.global_position = pp + Vector3(0, 0.1, 0)
		p.velocity = Vector3.ZERO
		var look := red.pos + Vector3(0, 1.2, 0) - (pp + Vector3(0, 1.62, 0))
		p.yaw = atan2(-look.x, -look.z)
		p.pitch = asin(clampf(look.normalized().y, -1.0, 1.0))
	await _wait(1.2)
	await _snap("05_firefight")
	p.sprinting = false
	p.force_ads = true
	await _settle(p, true)
	await _snap("06_aim_down_sights")
	p.force_ads = false
	# quiet spot for the sight pictures: blue spawn, looking into the city
	p.global_position = Vector3(-14.0, 0.2, float(m.city.size) * 0.5 + 3.0)
	p.velocity = Vector3.ZERO
	p.yaw = -PI * 0.5
	p.pitch = 0.04
	await _settle(p, false)
	# real ADS: measure every gun's sight line and every optic, snapshot a selection
	var snap_set := {"m4": "06b_ads_irons_m4", "ak74": "06c_ads_irons_ak74", "m1911": "06g_ads_pistol_irons",
		"aug": "06h_ads_aug_prism", "g36c": "06i_ads_irons_g36c", "python": "06j_ads_irons_python",
		"spas12": "06k_ads_irons_spas12", "m82": "06l_ads_m82_scope", "mp7": "06m_ads_irons_mp7", "usp": "06n_ads_irons_usp",
		"mp5": "06x1_ads_irons_mp5", "scarh": "06x2_ads_irons_scarh", "m14": "06x3_ads_irons_m14", "m870": "06x4_ads_irons_m870",
		"ump45": "06x5_ads_irons_ump45", "m249": "06x6_ads_irons_m249", "glock18": "06x7_ads_irons_glock18", "deagle": "06x8_ads_irons_deagle",
		"vector": "06x9_ads_irons_vector", "rpk": "06y1_ads_irons_rpk", "aa12": "06y2_ads_irons_aa12", "ksg": "06y3_ads_irons_ksg"}
	var worst := 0.0
	var gids: Array = Game.weapons.keys()
	gids.sort()
	for gid: String in gids:
		if not GunModel.has_model(gid):
			continue
		p.rebuild_weapon(0, gid, [])
		p.select_weapon(0)
		p.force_ads = true
		await _settle(p, true)
		await _wait(0.3)
		var e := p.sight_error()
		worst = maxf(worst, maxf(e.x, e.y))
		print("SIGHT ", gid, " iron/factory err_px=", snappedf(e.x, 0.01), ",", snappedf(e.y, 0.01))
		if snap_set.has(gid):
			await _snap(str(snap_set[gid]))
		p.force_ads = false
		await _settle(p, false)
	var optic_shots := {"reddot": "06o_ads_reddot", "holo": "06p_ads_holo", "acog": "06d_ads_acog", "kobra": "06f_ads_kobra",
		"mro": "06q_ads_mro", "prism": "06r_ads_prism", "lpvo": "06s_ads_lpvo", "scope4": "06t_ads_scope4",
		"scope8": "06e_ads_sniper_scope", "scope12": "06u_ads_scope12", "rmr": "06v_ads_rmr_pistol"}
	for o: String in optic_shots.keys():
		var host := "m4"
		if o == "scope8" or o == "scope12":
			host = "l115"
		elif o == "rmr":
			host = "glock18"
		elif o == "kobra":
			host = "ak74"
		p.rebuild_weapon(0, host, [o if o != "rmr" else "reddot"])
		p.select_weapon(0)
		p.force_ads = true
		await _settle(p, true)
		await _wait(0.3)
		var e2 := p.sight_error()
		worst = maxf(worst, maxf(e2.x, e2.y))
		print("SIGHT ", host, " ", o, " err_px=", snappedf(e2.x, 0.01), ",", snappedf(e2.y, 0.01))
		await _snap(str(optic_shots[o]))
		p.force_ads = false
		await _settle(p, false)
	print("SIGHT WORST px ", worst)
	# earlier passes' sight GIFs and city tour are already in the repo; this run covers landmarks and the new map
	await _landmarks(m, p)
	p.rebuild_weapon(0, "m4", ["holo", "comp", "vgrip", "extmag"])
	p.select_weapon(0)
	await _settle(p, false)
	await _snap("06w_hip_ammo_counter")
	# jetpack view: hovering above the street
	var keep := p.global_position
	p.global_position = keep + Vector3(0, 9.0, 0)
	p.velocity = Vector3.ZERO
	p.boosted_air = true
	p.pitch = -0.35
	await _wait(0.4)
	await _snap("10_jetpack")
	p.global_position = keep
	p.pitch = 0.0
	# rooftop sniper
	var roof_bot: Bot = null
	for b: Bot in m.teams[0]:
		if b.alive and b.on_roof:
			roof_bot = b
			break
	if roof_bot != null:
		var c2 := Camera3D.new()
		c2.far = 700.0
		m.add_child(c2)
		var bk := Vector3(sin(roof_bot.yaw), 0, cos(roof_bot.yaw))
		c2.global_position = roof_bot.pos + bk * 3.0 + Vector3(0.8, 2.0, 0)
		c2.look_at(roof_bot.pos + Vector3(0, 1.2, 0) - bk * 10.0, Vector3.UP)
		c2.make_current()
		await _wait(0.6)
		await _snap("11_roof_sniper")
		c2.queue_free()
		p.cam.make_current()
	print("SHOT roof bots: ", 0 if roof_bot == null else 1)
	# overview of the city from above
	var cam := Camera3D.new()
	cam.far = 900.0
	m.add_child(cam)
	cam.global_position = Vector3(-60.0, 120.0, float(m.city.size) * 0.5 + 160.0)
	cam.look_at(Vector3(float(m.city.size) * 0.5, 0.0, float(m.city.size) * 0.5), Vector3.UP)
	cam.make_current()
	await _wait(1.0)
	await _snap("07_city_overview")
	cam.queue_free()
	p.cam.make_current()
	# death -> spectate
	var killer: Bot = null
	for b: Bot in m.teams[1]:
		if b.alive:
			killer = b
			break
	if killer != null:
		p.alive = false
		p.vm_root.visible = false
		m._player_killed(killer, killer.weapon, false)
		await _wait(2.5)
		await _snap("08_spectating")
	# results screen
	m.quit_match()
	await _wait(2.5)
	await _snap("09_results")
	await _map_session(0, 1, "12_city_day")
	await _map_session(1, 0, "13_mountain_night")
	await _map_session(1, 1, "14_mountain_day")
	print("SHOTS DONE")
	get_tree().quit()


func _gun_range() -> void:
	var studio := Node3D.new()
	main_ref.add_child(studio)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.16, 0.17, 0.19)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.57, 0.6)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	studio.add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35, 40, 0)
	key.light_energy = 1.6
	studio.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20, -140, 0)
	rim.light_energy = 0.9
	studio.add_child(rim)
	var cam := Camera3D.new()
	cam.fov = 32.0
	studio.add_child(cam)
	cam.make_current()
	var setups := [
		["m4", {"optic": "holo", "muzzle": "comp", "barrel": "longbarrel", "underbarrel": "vgrip", "magazine": "extmag", "stock": "lightstock"}, Color("#8a7550")],
		["m4", {"optic": "acog", "muzzle": "suppressor", "underbarrel": "laser", "magazine": "drum", "stock": "heavystock"}, Color("#232427")],
		["m4", {"optic": "lpvo", "muzzle": "heavysup", "barrel": "fluted", "underbarrel": "light", "magazine": "fastmag", "stock": "precision"}, Color("#2e3238")],
		["m4", {"optic": "mro", "muzzle": "tacbrake", "barrel": "shortbarrel", "underbarrel": "handstop", "magazine": "quad", "stock": "nostock"}, Color("#d5d9dc")],
		["ak74", {}, Color("#232427")],
		["ak74", {"optic": "kobra", "muzzle": "osprey", "underbarrel": "stubby"}, Color("#232427")],
		["rpk", {}, Color("#232427")],
		["scarh", {"optic": "prism", "muzzle": "linear", "underbarrel": "grippod"}, Color("#8a7550")],
		["m14", {"optic": "scope4", "underbarrel": "bipod"}, Color("#4c5a3a")],
		["l115", {"optic": "scope12", "muzzle": "heavysup", "underbarrel": "bipod"}, Color("#4c5a3a")],
		["mp5", {"optic": "reddot", "muzzle": "suppressor"}, Color("#232427")],
		["vector", {"optic": "holo", "muzzle": "suppressor", "underbarrel": "agrip"}, Color("#6f747a")],
		["p90", {}, Color("#232427")],
		["m870", {"optic": "reddot", "muzzle": "duckbill"}, Color("#232427")],
		["aa12", {"magazine": "drum"}, Color("#232427")],
		["m1911", {}, Color("#6f747a")],
		["glock18", {"optic": "reddot", "muzzle": "suppressor", "magazine": "extmag", "underbarrel": "plight"}, Color("#232427")],
		["deagle", {}, Color("#d4ab4a")],
		["aug", {"muzzle": "flashhider"}, Color("#4c5a3a")],
		["g36c", {"optic": "reddot"}, Color("#232427")],
		["mcx", {"optic": "holo", "muzzle": "suppressor"}, Color("#232427")],
		["ump45", {"optic": "mro"}, Color("#232427")],
		["mp7", {"optic": "rmr", "muzzle": "suppressor"}, Color("#232427")],
		["svd", {}, Color("#232427")],
		["m82", {"underbarrel": "bipod"}, Color("#8a7550")],
		["m249", {"optic": "acog"}, Color("#232427")],
		["spas12", {}, Color("#232427")],
		["ksg", {"optic": "reddot"}, Color("#232427")],
		["usp", {}, Color("#232427")],
		["python", {}, Color("#6f747a")],
	]
	var idx := 0
	for su in setups:
		var gid := str(su[0])
		if not GunModel.has_model(gid):
			continue
		var d := GunModel.build(gid, su[1], su[2], Color.WHITE, false)
		var g: Node3D = d["node"]
		studio.add_child(g)
		var pistol := str(Game.weapons[gid]["cls"]) == "pistol"
		var span := 0.55 if pistol else 1.25
		var cz := -0.02 if pistol else -0.12
		cam.global_position = Vector3(span * 0.95, span * 0.22, cz + span * 0.42)
		cam.look_at(Vector3(0, -0.03, cz), Vector3.UP)
		await _wait(0.5)
		idx += 1
		await _snap("gun_%02d_%s" % [idx, gid])
		g.queue_free()
	# soldier turntable (both teams)
	DirAccess.make_dir_recursive_absolute(dir + "/gif")
	var pivot := Node3D.new()
	studio.add_child(pivot)
	for t: int in 2:
		var tcol: Color = [Color(0.10, 0.14, 0.26), Color(0.26, 0.07, 0.10)][t]
		var gcol: Color = [Color(0.62, 0.67, 0.74), Color(0.15, 0.15, 0.17)][t]
		var sm := GunModel.soldier_meshes(tcol, gcol)
		var holder := Node3D.new()
		holder.position = Vector3(-0.55 if t == 0 else 0.55, 0, 0)
		holder.rotation.y = 0.35 if t == 0 else -0.35
		pivot.add_child(holder)
		for k: String in ["upper", "leg_l", "leg_r"]:
			if sm.has(k):
				var mi := MeshInstance3D.new()
				mi.mesh = sm[k]
				mi.position = Vector3(0, 0.9 if k != "upper" else 0.0, 0)
				holder.add_child(mi)
		var rifle := GunModel.build("m4" if t == 0 else "ak74", {"optic": "holo"} if t == 0 else {}, Color("#232427"), Color.WHITE, false)
		var gn: Node3D = rifle["node"]
		gn.position = GunModel.soldier_hand() + Vector3(-0.03, 0.0, 0.08)
		gn.rotation.y = 0.12
		holder.add_child(gn)
	env.background_color = Color(0.05, 0.04, 0.09)
	cam.fov = 30.0
	cam.global_position = Vector3(0, 1.25, 4.6)
	cam.look_at(Vector3(0, 0.95, 0), Vector3.UP)
	await _wait(0.5)
	await _snap("09b_soldiers")
	for f: int in 40:
		pivot.rotation.y = f * TAU / 40.0
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		_save_frame("soldiers", f)
	studio.queue_free()
	await _wait(0.2)


func _free_cam(m) -> Camera3D:
	var c := Camera3D.new()
	c.far = 900.0
	c.fov = 70.0
	m.add_child(c)
	c.make_current()
	return c


func _cam_snap(c: Camera3D, pos: Vector3, target: Vector3, shot_name: String) -> void:
	c.global_position = pos
	c.look_at(target, Vector3.UP)
	await _wait(0.5)
	await _snap(shot_name)


## Fountain, spire, ruins and sky effects in the night city.
func _landmarks(m, p: PlayerController) -> void:
	p.vm_root.visible = false
	var city = m.city
	var lp: Dictionary = city.landmark_pts
	var c := _free_cam(m)
	if lp.has("fountain"):
		var f: Vector3 = lp["fountain"]
		await _cam_snap(c, f + Vector3(-15.0, 4.0, 15.0), f + Vector3(0, 2.5, 0), "15a_grand_fountain")
		for k: int in 40:
			var a := 0.8 + k * 0.035
			c.global_position = f + Vector3(cos(a) * 17.0, 3.6, sin(a) * 17.0)
			c.look_at(f + Vector3(0, 2.6, 0), Vector3.UP)
			for j: int in 2:
				await get_tree().physics_frame
			await RenderingServer.frame_post_draw
			_save_frame("fountain_orbit", k)
	if lp.has("spire"):
		var sp: Vector3 = lp["spire"]
		await _cam_snap(c, sp + Vector3(-22.0, 2.0, 26.0), sp + Vector3(0, 60.0, 0), "15b_mega_spire")
	for key: String in lp.keys():
		if key.begins_with("ruin"):
			var rp: Vector3 = lp[key]
			var nn: Vector2i = city.nearest_node(rp)
			var np: Vector3 = city.node_pos(nn.x, nn.y)
			var away := Vector3(np.x - rp.x, 0.0, np.z - rp.z).normalized()
			await _cam_snap(c, np + Vector3(0, 2.0, 0) + away * 6.0, Vector3(rp.x, 6.0, rp.z), "15c_ruined_block")
			break
	if lp.has("monument"):
		var mo: Vector3 = lp["monument"]
		await _cam_snap(c, mo + Vector3(10.0, 3.0, 10.0), mo + Vector3(0, 6.0, 0), "15d_park_monument")
	# horizon: wait for sky events (helicopters, explosions) and grab a few frames
	var s: float = city.size
	c.global_position = Vector3(s * 0.5, 60.0, s * 0.5)
	c.look_at(Vector3(s * 1.6, 40.0, s * 0.5), Vector3.UP)
	for k2: int in 4:
		await _wait(5.0)
		await _snap("15e_horizon_%d" % k2)
	c.queue_free()
	p.cam.make_current()
	p.vm_root.visible = true


## Starts a fresh match on a given map / time of day and photographs it.
func _map_session(map_id: int, day: int, prefix: String) -> void:
	main_ref.force_map = map_id
	main_ref.force_day = day
	main_ref.start_match()
	await _wait(4.0)
	var m = main_ref.match_node
	var p: PlayerController = m.player
	await _settle(p, false)
	await _snap(prefix + "_spawn")
	p.vm_root.visible = false
	var city = m.city
	var s: float = city.size
	var c := _free_cam(m)
	await _cam_snap(c, Vector3(-70.0, 95.0, s * 0.5 + 120.0), Vector3(s * 0.5, 0.0, s * 0.5), prefix + "_overview")
	if map_id == 0:
		var lp: Dictionary = city.landmark_pts
		if lp.has("fountain"):
			var f: Vector3 = lp["fountain"]
			await _cam_snap(c, f + Vector3(-15.0, 4.0, 15.0), f + Vector3(0, 2.5, 0), prefix + "_fountain")
		var n0: Vector3 = city.node_pos(2, 2)
		await _cam_snap(c, n0 + Vector3(-1.5, 1.7, 2.0), n0 + Vector3(0, 3.0, 40.0), prefix + "_street")
	else:
		var sm: Vector3 = city.landmark_pts["summit"]
		await _cam_snap(c, sm + Vector3(-22.0, 6.0, 18.0), sm + Vector3(0, 1.5, 0), prefix + "_summit")
		var t0: Vector3 = city.node_pos(1, 2)
		await _cam_snap(c, t0 + Vector3(1.5, 1.7, -2.0), t0 + Vector3(0, 1.8, -30.0), prefix + "_tunnel")
		var t1: Vector3 = city.node_pos(2, 0)
		await _cam_snap(c, t1 + Vector3(-12.0, 2.4, -2.5), t1 + Vector3(0, 4.0, 8.0), prefix + "_tunnel_mouth")
		await _cam_snap(c, Vector3(-24.0, 3.0, 14.0), Vector3(8.0, 9.0, 22.0), prefix + "_spawn_ramp")
		if day == 0:
			# walk-through GIF: down a tunnel and out the mouth
			for k: int in 48:
				c.global_position = Vector3(t0.x + 1.2, 1.7, s - 14.0 - k * 1.4)
				c.look_at(c.global_position + Vector3(-0.1, -0.02, -1.0), Vector3.UP)
				for j: int in 2:
					await get_tree().physics_frame
				await RenderingServer.frame_post_draw
				_save_frame("tunnel_run", k)
		else:
			for k: int in 40:
				var a := k * 0.05
				c.global_position = sm + Vector3(cos(a) * 26.0, 9.0, sin(a) * 26.0)
				c.look_at(sm + Vector3(0, 1.0, 0), Vector3.UP)
				for j: int in 2:
					await get_tree().physics_frame
				await RenderingServer.frame_post_draw
				_save_frame("summit_orbit", k)
	c.queue_free()
	p.cam.make_current()
	m.quit_match()
	await _wait(2.5)
