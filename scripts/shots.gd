extends Node
const WX = preload("res://scripts/weather.gd")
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
	Game.save["gun_xp"] = {"m4": 62000, "vector": 1600, "m1911": 900, "glock18": 300, "m870": 400}
	Game.set_loadout_gun("primary", "m4")
	Game.set_loadout_gun("secondary", "m1911")
	Game.save["credits"] = 12850
	Game.save["owned"] = {"m4": {"holo": true, "comp": true, "longbarrel": true, "vgrip": true, "extmag": true, "fin_tan": true, "reddot": true, "kobra": true, "peq": true, "ergogrip": true, "intsup": true, "halfangle": true, "matchtrigger": true}}
	Game.set_class("assault")
	Game.set_armor("light")
	Game.set_att("m4", "optic", "holo")
	Game.set_att("m4", "muzzle", "comp")
	Game.set_att("m4", "barrel", "intsup")      # integral suppressor: the muzzle slot shows as blocked
	Game.set_att("m4", "underbarrel", "vgrip")
	Game.set_att("m4", "magazine", "extmag")
	Game.set_att("m4", "finish", "fin_tan")
	Game.set_att("m4", "siderail", "peq")
	Game.set_att("m4", "grip", "ergogrip")
	if not "--full-shots" in OS.get_cmdline_user_args():
		await _look_session(1)
		await _look_session(0)
		if "--fights" in OS.get_cmdline_user_args():
			await _fight_gifs()          # quick pass: only what this update changed (older shots stay in the repo)
		print("SHOTS DONE")
		get_tree().quit()
		return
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
	main_ref.menu.show_loadout()
	await _wait(1.0)
	main_ref.menu._class_info(true)
	await _wait(0.6)
	await _snap("02f_class_select")
	main_ref.menu._class_info(false)
	await _wait(0.6)
	await _snap("02g_armor_select")
	main_ref.menu.show_weapon_select("primary")
	await _wait(1.2)
	await _snap("02c_weapon_select")
	main_ref.menu.show_customize("m4")
	for k: int in 36:
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		if k % 2 == 0:
			_save_frame("explode", k / 2)
	await _wait(0.8)
	await _snap("02d_customize")
	main_ref.menu._set_cosmetics(true)
	for k2: int in 30:
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		if k2 % 2 == 0:
			_save_frame("explode", 18 + k2 / 2)
	await _wait(0.6)
	await _snap("02h_cosmetics_assembled")
	main_ref.menu._set_tab(2)
	await _wait(1.0)
	await _snap("02i_advanced_stats")
	main_ref.menu.adv_scroll.scroll_vertical = 520
	await _wait(0.5)
	await _snap("02j_advanced_stats_2")
	main_ref.menu._set_cosmetics(false)
	await _wait(1.0)
	main_ref.menu._open_picker("m4", "barrel")
	await _wait(0.6)
	main_ref.menu._preview("railbarrel")
	await _wait(0.5)
	await _snap("02k_tradeoff_preview")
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
	main_ref.force_weather = 1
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
		var pp: Vector3 = blue.pos - d * 5.0 + side * 1.2
		pp.y = blue.base_y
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
	p.ammo[0] = 8
	await _wait(0.3)
	await _snap("06w2_counter_low")
	p.ammo[0] = 30
	p.rebuild_weapon(0, "m4", ["holo", "peq", "cheekriser", "smarttrigger", "extmag"])
	p.select_weapon(0)
	await _settle(p, false)
	await _snap("06w3_hip_new_attachments")
	p.rebuild_weapon(0, "m14", ["scope4", "intsup_dmr", "monopod", "extmag"])
	p.select_weapon(0)
	await _settle(p, false)
	await _snap("06w4_hip_integral_can")
	p.ammo[0] = 5
	p.force_ads = true
	await _settle(p, true)
	await _wait(0.4)
	await _snap("06s_scope_holo_counter")
	p.ammo[0] = 3
	p.rebuild_weapon(0, "l115", ["scope8", "intsup_dmr"])
	p.select_weapon(0)
	p.ammo[0] = 2
	await _settle(p, true)
	await _wait(0.4)
	await _snap("06s2_scope8_holo_counter")
	p.force_ads = false
	await _settle(p, false)
	await _emp_and_squads(m, p)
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
	await _weather_session(0, 0, 3, "16_city_rain_night")
	await _weather_session(0, 1, 5, "17_city_windy_day")
	print("SHOTS DONE")
	get_tree().quit()


## First-person firefight clips: a live match, the player dropped in behind a blue bot that is trading fire,
## aiming at the nearest red soldier and shooting (aim is steered, recoil and spread are the real ones).
func _fight_gifs() -> void:
	var scenes := [
		["fight_city_m4", 0, 1, 1, "m4", ["holo", "comp", "vgrip", "extmag"]],
		["fight_city_night_ak", 0, 0, 1, "ak74", ["kobra", "", "", ""]],
		["fight_city_rain_shotgun", 0, 0, 3, "m870", ["", "", "", ""]],
		["fight_mountain_svd", 1, 1, 1, "svd", ["scope4", "", "", ""]],
		["fight_mountain_night_lmg", 1, 0, 1, "m249", ["reddot", "", "", ""]],
	]
	for sc: Array in scenes:
		await _fight_gif(str(sc[0]), int(sc[1]), int(sc[2]), int(sc[3]), str(sc[4]), sc[5])


func _fight_gif(gname: String, map_id: int, day: int, wx: int, gid: String, att_ids: Array) -> void:
	DirAccess.make_dir_recursive_absolute(dir + "/gif")
	main_ref.force_map = map_id
	main_ref.force_day = day
	main_ref.force_weather = wx
	main_ref.start_match()
	await _wait(3.0)
	var m = main_ref.match_node
	var p: PlayerController = m.player
	Engine.time_scale = 4.0
	var pair: Array = []
	for i: int in 160:
		await _wait(0.5)
		if float(m.elapsed) > 40.0:
			pair = _find_pair(m)
			if not pair.is_empty():
				break
	Engine.time_scale = 1.0
	if pair.is_empty():
		print("GIF ", gname, " no fight found")
		m.quit_match()
		await _wait(2.0)
		return
	var atts: Array = []
	var slots := ["optic", "muzzle", "underbarrel", "magazine"]
	for k: int in att_ids.size():
		if str(att_ids[k]) != "":
			Game.set_att(gid, slots[k], str(att_ids[k]))
	atts = Game.equipped_atts(gid) if Game.has_method("equipped_atts") else []
	p.rebuild_weapon(0, gid, atts)
	p.select_weapon(0)
	var blue: Bot = pair[0]
	var red: Bot = pair[1]
	var d := red.pos - blue.pos
	d.y = 0.0
	d = d.normalized()
	var side := Vector3(-d.z, 0.0, d.x)
	var pp: Vector3 = blue.pos - d * 4.0 + side * 1.6
	pp.y = blue.base_y
	p.global_position = pp + Vector3(0, 0.2, 0)
	p.velocity = Vector3.ZERO
	var look := red.pos + Vector3(0, 1.2, 0) - (pp + Vector3(0, 1.62, 0))
	p.yaw = atan2(-look.x, -look.z)
	p.pitch = asin(clampf(look.normalized().y, -1.0, 1.0))
	p.vm_root.visible = true
	await _settle(p, false)
	p.force_ads = true
	var st: Dictionary = p.cur_stats()
	var auto := bool(st["auto"])
	var frames := 0
	var held := false
	for f: int in 96:
		# nearest live enemy roughly in front
		var tgt: Bot = null
		var best := 90.0
		var eye := p.cam.global_position
		var fwd := -p.cam.global_transform.basis.z
		for b: Bot in m.teams[1]:
			if not b.alive:
				continue
			var to := b.pos + Vector3(0, 1.25, 0) - eye
			var dist := to.length()
			if dist < best and to.normalized().dot(fwd) > 0.55:
				best = dist
				tgt = b
		var fire := false
		if tgt != null:
			var to2 := tgt.pos + Vector3(0, 1.25, 0) - eye
			var want_yaw := atan2(-to2.x, -to2.z)
			var want_pitch := asin(clampf(to2.normalized().y, -1.0, 1.0))
			p.yaw = lerp_angle(p.yaw, want_yaw, 0.28)
			p.pitch = lerpf(p.pitch, want_pitch, 0.28)
			var err := absf(angle_difference(p.yaw, want_yaw)) + absf(p.pitch - want_pitch)
			fire = err < 0.05 and p.ads_amt > 0.8
		if int(p.ammo[p.cur]) <= 0 and p.reload_t <= 0.0:
			p._start_reload(st)
		if fire and (auto or f % 5 < 2):
			if not held:
				Input.action_press("fire")
				held = true
		elif held:
			Input.action_release("fire")
			held = false
		for j: int in 2:
			await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		if img != null:
			img.resize(720, 405, Image.INTERPOLATE_BILINEAR)
			img.save_jpg(dir + "/gif/%s_%03d.jpg" % [gname, frames], 0.84)
		frames += 1
	if held:
		Input.action_release("fire")
	p.force_ads = false
	print("GIF frames ", gname, " ", frames, " kills ", int(p.kills) if "kills" in p else -1)
	m.quit_match()
	await _wait(2.5)


## Domination: flags from above and from the ground, the HUD strip while capturing, and the tower stairs.
## Visual pass check: street level and rooftop views of the city by day (1) or night (0).
func _look_session(day: int) -> void:
	main_ref.force_map = 0
	main_ref.force_day = day
	main_ref.force_weather = 1
	main_ref.start_match()
	await _wait(4.0)
	var m = main_ref.match_node
	var p: PlayerController = m.player
	var city = m.city
	var s: float = float(city.size)
	var tag := "day" if day == 1 else "night"
	# first person on a street
	p.global_position = Vector3(-14.0, 0.2, s * 0.5 + 3.0)
	p.velocity = Vector3.ZERO
	p.yaw = -PI * 0.5
	p.pitch = 0.06
	await _settle(p, false)
	await _wait(0.4)
	await _snap("28_look_%s_fp" % tag)
	p.vm_root.visible = false
	var c := _free_cam(m)
	var net: RoadNet = city.net
	var spots: Array = [Vector2(s * 0.3, s * 0.4), Vector2(s * 0.55, s * 0.62), Vector2(s * 0.7, s * 0.3)]
	var k := 0
	for sp: Vector2 in spots:
		var nd: int = city.nearest_node(Vector3(sp.x, 0, sp.y))
		var np: Vector3 = net.pts[nd]
		await _cam_snap(c, np + Vector3(6.0, 1.7, 5.0), np + Vector3(-30.0, 5.0, -24.0), "28_look_%s_street_%d" % [tag, k])
		await _cam_snap(c, np + Vector3(0.0, 3.0, 0.0), np + Vector3(25.0, 12.0, 0.0), "28_look_%s_facade_%d" % [tag, k])
		k += 1
	await _cam_snap(c, Vector3(s * 0.2, 55.0, s * 0.2), Vector3(s * 0.55, 0.0, s * 0.55), "28_look_%s_wide" % tag)
	await _cam_snap(c, Vector3(-40.0, 12.0, s * 0.3), Vector3(-10.0, 4.0, s * 0.55), "28_look_%s_woods" % tag)
	p.vm_root.visible = true
	main_ref.force_day = 1


## The newest guns, at the hip and aimed, with one of their own parts fitted on the second shot.
func _newguns_session() -> void:
	main_ref.force_map = 0
	main_ref.force_day = 1
	main_ref.force_weather = 1
	main_ref.start_match()
	await _wait(4.0)
	var m = main_ref.match_node
	var p: PlayerController = m.player
	p.global_position = Vector3(-14.0, 0.2, float(m.city.size) * 0.5 + 3.0)
	p.velocity = Vector3.ZERO
	p.yaw = -PI * 0.5
	p.pitch = 0.04
	await _settle(p, false)
	var sets: Array = [["an94", ["an94_casket"]], ["asval", ["val_bare"]], ["bizon", ["bizon_helix"]], ["mac10", ["mac10_wire"]],
		["pkm", ["pkm_200"]], ["mg3", []], ["ultimax", ["ultimax_twin"]], ["fal", ["fal_para"]], ["mk12", ["mk12_spr"]],
		["intervention", []], ["wa2000", ["wa2000_mass"]], ["vss", ["vss_20"]]]
	for st: Array in sets:
		var gid: String = st[0]
		if not GunModel.has_model(gid):
			print("NEWGUN missing model ", gid)
			continue
		p.rebuild_weapon(0, gid, [])
		p.select_weapon(0)
		await _settle(p, false)
		await _wait(0.25)
		await _snap("27_%s_hip" % gid)
		p.rebuild_weapon(0, gid, st[1] as Array)
		p.select_weapon(0)
		p.force_ads = true
		await _settle(p, true)
		await _wait(0.3)
		await _snap("27_%s_ads" % gid)
		var sts: Dictionary = p.weapons_st[0]
		print("NEWGUN %s dmg %.0f rpm %.0f mag %d supp %s hyper %.0f" % [gid, float(sts["damage"]), float(sts["rpm"]), int(sts["mag"]), str(sts["suppressed"]), float(sts.get("hyper", 0))])
		p.force_ads = false
	main_ref.force_day = 1


## Ammo holograms in ADS and at the hip, at night in the city (bloom, glare and readability check).
func _holo_session() -> void:
	main_ref.force_map = 0
	main_ref.force_day = 0
	main_ref.force_weather = 1
	main_ref.start_match()
	await _wait(4.0)
	var m = main_ref.match_node
	var p: PlayerController = m.player
	p.global_position = Vector3(-14.0, 0.2, float(m.city.size) * 0.5 + 3.0)
	p.velocity = Vector3.ZERO
	p.yaw = -PI * 0.5
	p.pitch = 0.04
	await _settle(p, false)
	var sets: Array = [["m4", [], "25_holo_m4_irons"], ["m4", ["holo"], "25_holo_m4_holo"], ["m4", ["acog"], "25_holo_m4_acog"],
		["ak74", [], "25_holo_ak74"], ["mp7", [], "25_holo_mp7"], ["m1911", [], "25_holo_m1911"], ["usp", [], "25_holo_usp"],
		["glock18", ["reddot"], "25_holo_glock_rmr"], ["deagle", [], "25_holo_deagle"]]
	for st: Array in sets:
		var gid: String = st[0]
		if not GunModel.has_model(gid):
			continue
		p.rebuild_weapon(0, gid, st[1] as Array)
		p.select_weapon(0)
		p.ammo[0] = 7
		p.force_ads = true
		await _settle(p, true)
		await _wait(0.3)
		await _snap(str(st[2]))
		p.force_ads = false
		await _settle(p, false)
		if gid == "m4" and (st[1] as Array).is_empty() or gid == "m1911":
			await _wait(0.3)
			await _snap(str(st[2]) + "_hip")
	# reload: old mag dropping out, then the new one going in
	for gid2: String in ["m4", "m1911"]:
		p.rebuild_weapon(0, gid2, [])
		p.select_weapon(0)
		await _settle(p, false)
		var rl: float = float(p.weapons_st[0]["reload"])
		p.ammo[0] = 3
		p.reload_t = rl * 0.74
		await _wait(0.12)
		await _snap("26_reload_out_" + gid2)
		p.reload_t = rl * 0.33
		await _wait(0.12)
		await _snap("26_reload_in_" + gid2)
		p.reload_t = 0.0
		await _wait(0.3)
	main_ref.force_day = 1


func _dom_session() -> void:
	main_ref.force_map = 0
	main_ref.force_day = 1
	main_ref.force_weather = 1
	main_ref.force_mode = 1
	main_ref.start_match()
	await _wait(3.0)
	var m = main_ref.match_node
	var p: PlayerController = m.player
	Engine.time_scale = 4.0
	await _wait(14.0)
	Engine.time_scale = 1.0
	var d: Domination = m.dom
	var c := _free_cam(m)
	c.fov = 62.0
	var fb: Dictionary = d.flags[1]
	var fpos: Vector3 = fb["pos"]
	await _cam_snap(c, fpos + Vector3(-26.0, 16.0, 24.0), fpos + Vector3(0, 2.0, 0), "22_dom_flag")
	var fc: Dictionary = d.flags[2]
	await _cam_snap(c, (fc["pos"] as Vector3) + Vector3(20.0, 30.0, -22.0), fc["pos"], "22_dom_flag_c")
	for fi: int in d.flags.size():
		var fp: Vector3 = (d.flags[fi] as Dictionary)["pos"]
		await _cam_snap(c, fp + Vector3(17.0, 3.2, 15.0), fp + Vector3(-6.0, 0.5, -4.0), "24_flag_ring_%d" % fi)
	c.queue_free()
	p.cam.make_current()
	p.vm_root.visible = true
	p.global_position = fpos + Vector3(4.0, 0.6, 3.0)
	p.velocity = Vector3.ZERO
	p.yaw = atan2(4.0, 3.0)
	for i: int in 90:
		await get_tree().physics_frame
	await _snap("22_dom_capturing")
	if m.city.tower_info.size() > 0:
		var tw: Vector3 = m.city.landmark_pts["tower"]
		var route: Array = m.city.tower_info["stairs"]
		var w0: Array = route[1]
		p.global_position = (w0[1] as Vector3) + Vector3(0, 0.4, -0.2)
		p.yaw = PI
		p.pitch = 0.25
		for i2: int in 60:
			await get_tree().physics_frame
		await _snap("22_tower_stairs")
		print("SHOT stairs: player y %.1f (lobby %.1f)" % [p.global_position.y, tw.y])
	p.pitch = 0.0
	m.quit_match()
	await _wait(2.0)


## City street pass: overhead and street-level looks at junctions, kerbs, crosswalks, signals, wrecks and litter.
func _roads_session() -> void:
	main_ref.force_map = 0
	main_ref.force_day = 1
	main_ref.force_weather = 1          # 1 = fixed CLEAR (0 means dynamic)
	main_ref.start_match()
	await _wait(4.0)
	var m = main_ref.match_node
	var p: PlayerController = m.player
	await _settle(p, false)
	p.vm_root.visible = false
	var city = m.city
	var st: Streets = city.streets
	var s: float = city.size
	# health on the wrist, thrust meter by the crosshair
	p.vm_root.visible = true
	p.hp = 58.0
	p.regen_delay = 30.0
	p.fuel = 42.0
	p.pitch = -0.25
	await _wait(0.6)
	await _snap("21_wrist_health")
	p.fuel = 0.0
	p.burnout = true
	await _wait(0.4)
	await _snap("21_thrust_overheat")
	p.burnout = false
	p.fuel = 100.0
	p.hp = p.max_hp
	p.pitch = 0.0
	p.vm_root.visible = false
	var c := _free_cam(m)
	c.fov = 60.0
	await _cam_snap(c, Vector3(s * 0.32, 150.0, s * 0.32 + 1.0), Vector3(s * 0.32, 0.0, s * 0.32), "18_roads_top_a")
	await _cam_snap(c, Vector3(s * 0.15, 60.0, s * 0.9), Vector3(s * 0.55, 0.0, s * 0.45), "21_city_filled")
	await _cam_snap(c, Vector3(s * 0.6, 22.0, s * 0.62), Vector3(s * 0.45, 2.0, s * 0.45), "21_city_filled_low")
	await _cam_snap(c, Vector3(s * 0.68, 150.0, s * 0.62 + 1.0), Vector3(s * 0.68, 0.0, s * 0.62), "18_roads_top_b")
	# overpasses: from the side, from the street underneath, and up on the deck
	var bn := 0
	for br: Dictionary in city.bridges:
		var m2: Vector2 = br["m"]
		var ax: Vector2 = br["axis"]
		var pv := Vector2(-ax.y, ax.x)
		var dy: float = br["deck_y"]
		var gy: float = (city.net as RoadNet).height_at(m2.x, m2.y)
		var mid := Vector3(m2.x, dy, m2.y)
		var side := Vector3(m2.x, 0, m2.y) + Vector3(pv.x, 0, pv.y) * 46.0 + Vector3(ax.x, 0, ax.y) * 18.0
		side.y = dy + 14.0
		await _cam_snap(c, side, mid + Vector3(0, -2.0, 0), "23_overpass_%d" % bn)
		var under := Vector3(m2.x, gy + 1.7, m2.y) + Vector3(pv.x, 0, pv.y) * 30.0
		await _cam_snap(c, under, Vector3(m2.x, gy + 3.5, m2.y), "23_overpass_%d_under" % bn)
		var deck := mid - Vector3(ax.x, 0, ax.y) * (float(br["d0"]) + float(br["rl"]) * 0.7) + Vector3(0, 1.0, 0)
		await _cam_snap(c, deck + Vector3(0, 1.0, 0), mid + Vector3(ax.x, 0, ax.y) * 20.0 + Vector3(0, 1.4, 0), "23_overpass_%d_deck" % bn)
		# can the player actually stand on it? drop them onto the deck and see where they land
		p.global_position = mid + Vector3(0, 3.0, 0)
		p.velocity = Vector3.ZERO
		for i9: int in 60:
			await get_tree().physics_frame
		print("BRIDGE %d deck %.1f ground %.1f player landed y %.2f" % [bn, dy, gy, p.global_position.y])
		bn += 1
		if bn >= 3:
			break
	print("BRIDGES %d" % (city.bridges as Array).size())
	# best junctions: four-way with a crosswalk and signals, then a three-way
	var picks: Array = []
	for want: int in [4, 3]:
		for jd: Dictionary in st.juncs:
			var cc: Vector3 = jd["c"]
			if (jd["arms"] as Array).size() == want and bool(jd["cross"]) and bool(jd["signal"]) and cc.x > 40.0 and cc.x < s - 40.0 and cc.z > 40.0 and cc.z < s - 40.0:
				picks.append(jd)
				break
	var n := 0
	for jd2: Dictionary in picks:
		n += 1
		var c2: Vector3 = jd2["c"]
		var arm: Dictionary = (jd2["arms"] as Array)[0]
		var d: Vector2 = arm["d"]
		var out := Vector3(d.x, 0, d.y)
		var sd := Vector3(-out.z, 0, out.x)
		await _cam_snap(c, c2 + Vector3(0, 42.0, 0.5), c2, "18_roads_junction_%d_top" % n)
		await _cam_snap(c, c2 + out * 18.0 - sd * 2.0 + Vector3(0, 14.0, 0), c2, "18_roads_junction_%d" % n)
		await _cam_snap(c, c2 + out * 22.0 - sd * 3.0 + Vector3(0, 2.4, 0), c2 + Vector3(0, 2.0, 0), "18_roads_junction_%d_street" % n)
		await _wait(0.35)
		await _snap("18_roads_junction_%d_street_b" % n)
	# a long street at eye level and its most curved stretch from above
	var best: Dictionary = {}
	var bl := 0.0
	var curvy: Dictionary = {}
	var bc := 0.0
	for r: Dictionary in st.roads:
		var t: PackedVector3Array = r["t"]
		var l := Streets.arc_len(t)
		if l > bl and int(r["kind"]) == RoadNet.KIND_STREET:
			bl = l
			best = r
		if t.size() > 4:
			var a0 := Streets.tan_arc(t, 0.0)
			var a1 := Streets.tan_arc(t, l * 0.5)
			var bend := 1.0 - a0.dot(a1)
			if bend > bc:
				bc = bend
				curvy = r
	if not best.is_empty():
		var t2: PackedVector3Array = best["t"]
		var q := Streets.at_arc(t2, 4.0)
		var tg := Streets.tan_arc(t2, 4.0)
		await _cam_snap(c, q + Streets.side_of(tg) * 2.5 + Vector3(0, 2.2, 0), q + tg * 30.0 + Vector3(0, 1.4, 0), "18_roads_street")
		var q2 := Streets.at_arc(t2, Streets.arc_len(t2) * 0.5)
		await _cam_snap(c, q2 + Vector3(10.0, 14.0, 10.0), q2, "18_roads_street_above")
	if not curvy.is_empty():
		var t3: PackedVector3Array = curvy["t"]
		var q3 := Streets.at_arc(t3, Streets.arc_len(t3) * 0.3)
		await _cam_snap(c, q3 + Vector3(0, 55.0, 0.5), q3, "18_roads_curve")
	print("ROADS juncs ", st.juncs.size(), " roads ", st.roads.size())
	var net: RoadNet = city.net
	# a back alley, the hills, and the enterable skyscraper
	for ra: Dictionary in net.roads:
		if int(ra["kind"]) == RoadNet.KIND_ALLEY:
			var ap := Streets.smooth(ra["p"] as PackedVector3Array, 2)
			var aq := Streets.at_arc(ap, 6.0)
			var atg := Streets.tan_arc(ap, 6.0)
			await _cam_snap(c, aq + Vector3(0, 1.8, 0), aq + atg * 20.0 + Vector3(0, 1.4, 0), "20_alley")
			break
	await _cam_snap(c, Vector3(-40.0, 35.0, -40.0), Vector3(s * 0.5, 4.0, s * 0.5), "20_city_elevation")
	if city.landmark_pts.has("tower"):
		var tw: Vector3 = city.landmark_pts["tower"]
		await _cam_snap(c, tw + Vector3(-45.0, 14.0, 52.0), tw + Vector3(0, 26.0, 0), "20_tower_outside")
		await _cam_snap(c, tw + Vector3(-8.0, 1.7, 9.0), tw + Vector3(0, 1.4, 1.75), "20_tower_lobby")
		c.queue_free()
		p.cam.make_current()
		p.vm_root.visible = true
		p.global_position = tw + Vector3(0, 0.6, 0)
		p.velocity = Vector3.ZERO
		p.yaw = 0.0
		p.pitch = -0.1
		for i: int in 120:
			await get_tree().physics_frame
		await _snap("20_tower_lift_doors")
		for i2: int in 240:
			await get_tree().physics_frame
		print("SHOT lift: player y %.1f (lobby %.1f)" % [p.global_position.y, tw.y])
		p.yaw = PI
		await _snap("20_tower_lift_floor")
		p.global_position = tw + Vector3(-6.0, float(Skyscraper.FLOORS + 1) * Skyscraper.FH + 1.0, 6.0)
		p.velocity = Vector3.ZERO
		p.yaw = PI * 0.75
		for i3: int in 60:
			await get_tree().physics_frame
		await _snap("20_tower_roof")
		p.vm_root.visible = false
		c = _free_cam(m)
		c.fov = 60.0
	# the outskirts: woods with the country road and blue camp, the beach, pier and boats
	var mid := s * 0.5
	await _cam_snap(c, Vector3(-150.0, 95.0, mid + 150.0), Vector3(s * 0.25, 0.0, mid), "19_outskirts_woods_overview")
	await _cam_snap(c, Vector3(s + 230.0, 70.0, mid - 160.0), Vector3(s + 20.0, 0.0, mid), "19_outskirts_beach_overview")
	var wy := net.height_at(-48.0, mid)
	await _cam_snap(c, Vector3(-30.0, wy + 2.2, mid + 8.0), Vector3(-60.0, wy + 1.0, mid - 6.0), "19_outskirts_woods_camp")
	for rr: Dictionary in st.roads:
		if bool(rr["rural"]):
			var t4: PackedVector3Array = rr["t"]
			var q4 := Streets.at_arc(t4, Streets.arc_len(t4) * 0.55)
			var tg4 := Streets.tan_arc(t4, Streets.arc_len(t4) * 0.55)
			await _cam_snap(c, q4 + Vector3(0, 2.2, 0) - tg4 * 6.0, q4 + tg4 * 30.0 + Vector3(0, 1.0, 0), "19_outskirts_woods_road")
			await _cam_snap(c, q4 + Vector3(0, 60.0, 0.5), q4, "19_outskirts_woods_road_top")
			break
	var by := net.height_at(s + 40.0, s * 0.4)
	await _cam_snap(c, Vector3(s + 26.0, by + 2.2, s * 0.4), Vector3(s + 90.0, by + 0.5, s * 0.34), "19_outskirts_beach")
	await _cam_snap(c, Vector3(s + 70.0, 9.0, s * 0.3 - 30.0), Vector3(s + 110.0, 0.0, s * 0.3), "19_outskirts_pier")
	# return-to-battle warning: walk the player out into the sea
	c.queue_free()
	p.cam.make_current()
	p.vm_root.visible = true
	p.global_position = Vector3(s + 90.0, 2.0, s * 0.5)
	p.velocity = Vector3.ZERO
	p.yaw = -PI * 0.5
	for i: int in 150:
		await get_tree().physics_frame
	await _snap("19_out_of_bounds")
	c = _free_cam(m)
	p.cam.make_current()
	m.quit_match()
	await _wait(2.0)


## Mag wells, triggers and the barrel in the exploded view, then the firing range.
func _update_shots() -> void:
	var studio := Node3D.new()
	main_ref.add_child(studio)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.16, 0.17, 0.19)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.57, 0.6)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	studio.add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35, -60, 0)
	key.light_energy = 1.7
	studio.add_child(key)
	var key2 := DirectionalLight3D.new()
	key2.rotation_degrees = Vector3(-30, 120, 0)
	key2.light_energy = 1.0
	studio.add_child(key2)
	var cam := Camera3D.new()
	cam.fov = 30.0
	studio.add_child(cam)
	cam.make_current()
	# magazines with smoked windows (rounds part spent) and receivers
	for gid: String in ["m4", "ak74", "g36c", "aug", "scarh"]:
		var d := GunModel.build(gid, {}, Color("#2a2b2e"), Color.WHITE, false)
		var g: Node3D = d["node"]
		studio.add_child(g)
		GunModel.update_mag_rounds(d["mag_rounds"], 0.55)
		await get_tree().process_frame
		var mg := _find_prefix(g, "mag_")
		if mg != null:
			_frame(cam, g, mg, Vector3(-1.0, 0.15, 0.25), 1.6)
			await _wait(0.3)
			await _snap("magwin_" + gid)
			# cut-away: lift the round stack out of the mag body and hide the body, so the whole stack shows
			for nm: String in ["rounds", "follower"]:
				var rn := mg.find_child(nm, true, false) as Node3D
				if rn != null:
					var gt := rn.global_transform
					rn.get_parent().remove_child(rn)
					g.add_child(rn)
					rn.global_transform = gt
			var mr: Dictionary = d["mag_rounds"]
			if not mr.is_empty():
				print("SHOT magstack %s: %d of %d rounds" % [gid, (mr["mm"] as MultiMesh).visible_instance_count, int(mr["cap"])])
			mg.visible = false
			_frame(cam, g, mg, Vector3(-1.0, 0.1, 0.1), 1.3)
			await _wait(0.2)
			await _snap("magstack_" + gid)
		g.queue_free()
	# every model attachment, framed close on the gun
	var groups := [["optic", ["reddot", "holo", "kobra", "mro", "glassdot", "holopane", "projector", "dataglass", "prism", "acog", "lpvo", "scope4"]],
		["muzzle", ["flashhider", "comp", "linear", "brake", "tacbrake", "suppressor", "osprey", "heavysup", "boxsup", "slabsup", "bladesup", "hexsup", "monocore", "plasmabrake"]],
		["underbarrel", ["vgrip", "stubby", "agrip", "handstop", "grippod", "laser", "light", "cobragrip", "halfangle", "dualbeam"]]]
	for grp: Array in groups:
		for aid: String in grp[1]:
			var gid2 := "m4" if aid != "scope4" and aid != "acog" else "m14"
			if aid == "acog":
				gid2 = "m4"
			var atts := {str(grp[0]): aid}
			var d2 := GunModel.build(gid2, atts, Color("#2a2b2e"), Color.WHITE, false)
			var g2: Node3D = d2["node"]
			studio.add_child(g2)
			await get_tree().process_frame
			var part := _find_slot(g2, str(grp[0]))
			if part != null:
				_frame(cam, g2, part, Vector3(-1.0, 0.45, 0.55), 2.4)
				await _wait(0.25)
				await _snap("att_%s_%s" % [grp[0], aid])
			g2.queue_free()
	# procedural parts in kits
	var kits := [["m4", {"siderail": "smartlink", "stockmod": "gyro", "handguard": "heatsink", "charging": "raptor", "trigger": "smarttrigger", "grip": "biogrip"}, "kit_smart"],
		["m4", {"siderail": "thermalpip", "stockmod": "buttpack", "handguard": "coolant", "charging": "autocharge", "trigger": "overclock", "grip": "servogrip"}, "kit_heavy"],
		["scarh", {"siderail": "peq", "stockmod": "cheekriser", "handguard": "extguard", "charging": "ambicharge", "grip": "honeycomb", "barrel": "intsup_box"}, "kit_precision"],
		["ak74", {"siderail": "strobe", "stockmod": "slingswivel", "handguard": "shortguard", "grip": "checkgrip", "magazine": "tapemag"}, "kit_cqb"]]
	for kt: Array in kits:
		var d3 := GunModel.build(str(kt[0]), kt[1], Color("#2a2b2e"), Color.WHITE, false)
		var g3: Node3D = d3["node"]
		studio.add_child(g3)
		await get_tree().process_frame
		cam.fov = 30.0
		cam.global_position = Vector3(-1.05, 0.22, 0.25)
		cam.look_at(Vector3(0, -0.02, -0.14), Vector3.UP)
		await _wait(0.3)
		await _snap(str(kt[2]))
		cam.global_position = Vector3(-0.42, 0.12, 0.08)
		cam.look_at(Vector3(0, 0.0, -0.08), Vector3.UP)
		await _wait(0.25)
		await _snap(str(kt[2]) + "_close")
		g3.queue_free()
	studio.queue_free()
	# sight pictures in the range
	main_ref.show_menu(null)
	await _wait(0.5)
	main_ref.start_range()
	await _wait(3.0)
	var m = main_ref.match_node
	var p: PlayerController = m.player
	await _settle(p, false)
	var t25: Dictionary = m.targets[1]
	var o: Vector3 = p.cam.global_position
	var look: Vector3 = t25["pos"] + Vector3(0, 1.3, 0) - o
	p.yaw = atan2(-look.x, -look.z)
	p.pitch = asin(clampf(look.normalized().y, -1.0, 1.0))
	for opt: String in ["reddot", "holo", "kobra", "mro", "glassdot", "holopane", "projector", "dataglass", "prism"]:
		p.rebuild_weapon(0, "m4", [opt])
		p.select_weapon(0)
		p.ammo[0] = 17
		p.force_ads = true
		await _settle(p, true)
		await _wait(0.3)
		await _snap("11_sight_" + opt)
		p.force_ads = false
	await _settle(p, false)
	p.rebuild_weapon(0, "ak74", ["kobra"])
	p.select_weapon(0)
	p.ammo[0] = 14
	await _settle(p, false)
	await _wait(0.3)
	await _snap("14_hip_ak_window")


func _find_prefix(g: Node3D, prefix: String) -> Node3D:
	for n in g.find_children("*", "Node3D", true, false):
		if str(n.name).begins_with(prefix) and (n as Node3D).is_visible_in_tree():
			return n as Node3D
	return null


func _find_slot(g: Node3D, slot: String) -> Node3D:
	for n in g.find_children("*", "Node3D", true, false):
		if n.has_meta("slot") and str(n.get_meta("slot")) == slot:
			return n as Node3D
	return null


func _frame(cam: Camera3D, g: Node3D, part: Node3D, dir: Vector3, fill: float) -> void:
	var bb := GunModel._node_aabb(part, g)
	var c := g.global_transform * bb.get_center()
	var r := maxf(bb.size.length() * 0.5, 0.03)
	cam.fov = 30.0
	cam.global_position = c + dir.normalized() * r * fill / tan(deg_to_rad(15.0))
	cam.look_at(c, Vector3.UP)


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
	# earlier gun-range shots are already in the repo: this pass shows the new trade-off parts
	var setups := [
		["m4", {"optic": "holo", "barrel": "intsup", "underbarrel": "halfangle", "handguard": "shortguard", "grip": "vertgrip", "charging": "lightbolt", "trigger": "matchtrigger"}, Color("#232427"), true],
		["scarh", {"optic": "lpvo", "barrel": "intsup_dmr", "underbarrel": "barricade", "handguard": "extguard", "stock": "mmstock", "siderail": "thermalpip"}, Color("#8a7550"), true],
		["mp5", {"optic": "reddot", "barrel": "intsup_cqb", "siderail": "strobe", "grip": "palmshelf", "stock": "foldstock"}, Color("#232427"), true],
		["ak74", {"optic": "kobra", "muzzle": "tripleport", "handguard": "coolant", "grip": "servogrip", "trigger": "overclock", "stockmod": "buttpack", "underbarrel": "dualbeam"}, Color("#232427"), true],
		["m14", {"optic": "scope4", "barrel": "railbarrel", "siderail": "recoilfield", "stockmod": "monopod", "charging": "heavybolt"}, Color("#4c5a3a"), true],
		["l115", {"optic": "scope12", "barrel": "intsup_dmr", "stockmod": "monopod", "trigger": "governor"}, Color("#4c5a3a"), true],
		["m4", {"optic": "mro", "muzzle": "monocore", "underbarrel": "cobragrip", "stock": "buffertube", "stockmod": "slingswivel", "magazine": "smartmag", "charging": "quickcharge"}, Color("#2e3238"), true],
		["m4", {"optic": "acog", "muzzle": "plasmabrake", "barrel": "polygonal", "magazine": "slimext"}, Color("#6f747a"), true],
		["vector", {"optic": "holo", "muzzle": "booster", "magazine": "hpmag"}, Color("#6f747a"), true],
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
		var left: bool = su.size() > 3 and bool(su[3])
		cam.global_position = Vector3(span * 0.95 * (-1.0 if left else 1.0), span * 0.22, cz + span * 0.42)
		cam.look_at(Vector3(0, -0.03, cz), Vector3.UP)
		await _wait(0.5)
		idx += 1
		await _snap(("gun_%02d_%s" % [idx, gid]) + ("_newatts" if left else ""))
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
	if lp.has("spire"):
		var sp: Vector3 = lp["spire"]
		await _cam_snap(c, sp + Vector3(-22.0, 2.0, 26.0), sp + Vector3(0, 60.0, 0), "15b_mega_spire")
	for key: String in lp.keys():
		if key.begins_with("ruin"):
			var rp: Vector3 = lp[key]
			var np: Vector3 = city.node_pos(city.nearest_node(rp))
			var away := Vector3(np.x - rp.x, 0.0, np.z - rp.z).normalized()
			await _cam_snap(c, np + Vector3(0, 2.0, 0) + away * 6.0, Vector3(rp.x, 6.0, rp.z), "15c_ruined_block")
			break
	if lp.has("monument"):
		var mo: Vector3 = lp["monument"]
		await _cam_snap(c, mo + Vector3(10.0, 3.0, 10.0), mo + Vector3(0, 6.0, 0), "15d_park_monument")
	# ride up the steepest winding road
	var climb := _steepest(city.net, [RoadNet.KIND_MAIN, RoadNet.KIND_STREET])
	if climb.size() > 4:
		await _road_run(c, climb, "city_climb", 0, climb.size() - 1, 60, 2.4)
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


## The road with the biggest climb among the given kinds.
func _steepest(net: RoadNet, kinds: Array) -> PackedVector3Array:
	var best := PackedVector3Array()
	var bd := -1.0
	for rd: Dictionary in net.roads:
		if not kinds.has(int(rd["kind"])):
			continue
		var rp: PackedVector3Array = rd["p"]
		if rp.size() < 8:
			continue
		var lo := INF
		var hi := -INF
		for q: Vector3 in rp:
			lo = minf(lo, q.y)
			hi = maxf(hi, q.y)
		if hi - lo > bd:
			bd = hi - lo
			best = rp
	return best


## Camera ride along a road polyline (samples i0..i1), saved as GIF frames.
func _road_run(c: Camera3D, rp: PackedVector3Array, gname: String, i0: int, i1: int, frames: int, h: float) -> void:
	var span := float(i1 - i0)
	for k: int in frames:
		var f := float(i0) + span * float(k) / float(frames - 1)
		var i := clampi(int(f), 0, rp.size() - 2)
		var t := f - float(i)
		var pos := rp[i].lerp(rp[i + 1], t) + Vector3(0, h, 0)
		var ahead := rp[mini(i + 4, rp.size() - 1)] + Vector3(0, h * 0.85, 0)
		if ahead.distance_to(pos) < 1.0:
			ahead = pos + (rp[i + 1] - rp[i]).normalized() * 5.0
		c.global_position = pos
		c.look_at(ahead, Vector3.UP)
		for j: int in 2:
			await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		_save_frame(gname, k)


## Puts the player on a road at a given node, facing along it (HUD + minimap in shot).
func _stand_on(p: PlayerController, net: RoadNet, n: int) -> void:
	var nb: PackedInt32Array = net.adj[n]
	var q := net.pts[n]
	p.global_position = q + Vector3(0, 0.3, 0)
	p.velocity = Vector3.ZERO
	if not nb.is_empty():
		var d := net.pts[nb[0]] - q
		p.yaw = atan2(-d.x, -d.z)
	p.pitch = -0.05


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
	var city = m.city
	var net: RoadNet = city.net
	var s: float = city.size
	# player on the highest road (HUD + minimap)
	var hi := 0
	for i: int in net.pts.size():
		if net.pts[i].y > net.pts[hi].y and (map_id == 0 or net.pts[i].y < 30.0):
			hi = i
	_stand_on(p, net, hi)
	await _settle(p, false)
	await _snap(prefix + "_hud_high")
	p.vm_root.visible = false
	var c := _free_cam(m)
	await _cam_snap(c, Vector3(-70.0, 110.0 if map_id == 0 else 80.0, s * 0.5 + (150.0 if map_id == 0 else 110.0)), Vector3(s * 0.5, 0.0, s * 0.5), prefix + "_overview")
	await _cam_snap(c, Vector3(s * 0.5, 260.0 if map_id == 0 else 170.0, s * 0.5 + 1.0), Vector3(s * 0.5, 0.0, s * 0.5), prefix + "_topdown")
	if map_id == 0:
		var lp: Dictionary = city.landmark_pts
		if lp.has("fountain"):
			var f: Vector3 = lp["fountain"]
			await _cam_snap(c, f + Vector3(-22.0, 9.0, 22.0), f + Vector3(0, 1.5, 0), prefix + "_fountain_basin")
		# a winding road seen from above its bend, and a footpath
		var rp := _steepest(net, [RoadNet.KIND_MAIN, RoadNet.KIND_STREET])
		if rp.size() > 4:
			var mid := rp[rp.size() / 2]
			await _cam_snap(c, mid + Vector3(14.0, 16.0, 14.0), mid, prefix + "_hill_road")
			await _cam_snap(c, rp[0] + Vector3(0, 2.2, 0), rp[mini(6, rp.size() - 1)] + Vector3(0, 2.0, 0), prefix + "_street_climb")
		for rd: Dictionary in net.roads:
			if int(rd["kind"]) == RoadNet.KIND_PATH:
				var pp: PackedVector3Array = rd["p"]
				var q := pp[pp.size() / 2]
				await _cam_snap(c, q + Vector3(6.0, 7.0, 6.0), q + Vector3(0, 1.0, 0), prefix + "_footpath")
				break
	else:
		var sm: Vector3 = city.landmark_pts["summit"]
		await _cam_snap(c, sm + Vector3(-24.0, 8.0, 20.0), sm + Vector3(0, 1.5, 0), prefix + "_summit")
		var hub: Vector3 = city.landmark_pts["hub"]
		await _cam_snap(c, hub + Vector3(-9.0, 4.5, -9.0), hub + Vector3(4.0, 2.0, 4.0), prefix + "_hub")
		var t0: Dictionary = city.tunnels[0]
		var dir: Vector2 = t0["dir"]
		var d3 := Vector3(dir.x, 0, dir.y)
		var cpos: Vector3 = hub + d3 * 22.0 + Vector3(0, 2.0, 0)
		await _cam_snap(c, cpos, hub + d3 * 60.0 + Vector3(0, -1.0, 0) + Vector3(0, float(t0["yp"]) - hub.y, 0), prefix + "_tunnel")
		var portal: Vector3 = Vector3(city.size * 0.5, 0, city.size * 0.5) + d3 * 76.0 + Vector3(0, float(t0["yp"]), 0)
		await _cam_snap(c, portal + d3 * 16.0 + Vector3(4.0, 5.0, 0), portal + Vector3(0, 3.0, 0), prefix + "_portal")
		var tr := _steepest(net, [RoadNet.KIND_TRAIL])
		if tr.size() > 50:
			var q2 := tr[40]
			await _cam_snap(c, q2 + Vector3(0, 3.0, 0), tr[46] + Vector3(0, 2.5, 0), prefix + "_trail")
			if day == 1:
				await _road_run(c, tr, "trail_climb", 30, 70, 70, 2.3)
		if day == 0:
			# walk-through: down a tunnel from the hub and out of the portal
			for k: int in 56:
				var along := 4.0 + k * 1.45
				var y := float(city.tunnel_y(along, float(t0["yp"]))) + 1.8
				c.global_position = Vector3(hub.x, 0, hub.z) + d3 * along + Vector3(0, y, 0) + Vector3(d3.z, 0, -d3.x) * 1.0
				c.look_at(c.global_position + d3 * 6.0 + Vector3(0, (float(city.tunnel_y(along + 6.0, float(t0["yp"]))) - y + 1.8) , 0), Vector3.UP)
				for j: int in 2:
					await get_tree().physics_frame
				await RenderingServer.frame_post_draw
				_save_frame("tunnel_run", k)
	c.queue_free()
	p.cam.make_current()
	m.quit_match()
	await _wait(2.5)


## A match in a given weather: HUD view on a street/trail, a look at trees, and a GIF.
func _weather_session(map_id: int, day: int, wx: int, prefix: String) -> void:
	main_ref.force_map = map_id
	main_ref.force_day = day
	main_ref.force_weather = wx
	main_ref.start_match()
	await _wait(3.0)
	var m = main_ref.match_node
	var p: PlayerController = m.player
	var city = m.city
	var net: RoadNet = city.net
	# skip the transition: snap straight to the chosen weather
	var w = m.weather
	var st: Array = WX.STATE[int(w.state)]
	w.cloud = float(st[0])
	w.rain = float(st[1])
	w.snow = float(st[2]) if not (int(w.state) == 5 and bool(w.mountain)) else 1.0
	w.wind = float(st[3])
	w.wet = w.rain
	# stand on a mid-height road
	var best := 0
	for i: int in net.pts.size():
		var q := net.pts[i]
		if absf(q.y - 8.0) < absf(net.pts[best].y - 8.0) and net.hw[i] >= 3.5 and q.x > city.size * 0.25 and q.x < city.size * 0.75:
			best = i
	_stand_on(p, net, best)
	await _settle(p, false)
	await _wait(2.5)
	await _snap(prefix + "_hud")
	p.vm_root.visible = false
	var c := _free_cam(m)
	var s: float = city.size
	await _cam_snap(c, Vector3(-40.0, 70.0, s * 0.5 + 90.0), Vector3(s * 0.5, 10.0, s * 0.5), prefix + "_wide")
	# find some trees: a park in the city, a pine grove on the mountain
	var tree_at := Vector3.ZERO
	if map_id == 0 and not (city.park_pts as Array).is_empty():
		tree_at = city.park_pts[0]
	else:
		tree_at = Vector3(s * 0.5 - 50.0, 0, s * 0.5)
		tree_at.y = net.height_at(tree_at.x, tree_at.z)
	var eye := tree_at + Vector3(14.0, 3.5, 14.0)
	eye.y = maxf(eye.y, net.height_at(eye.x, eye.z) + 2.0)
	c.global_position = eye
	c.look_at(tree_at + Vector3(0, 3.0, 0), Vector3.UP)
	await _wait(1.0)
	await _snap(prefix + "_trees")
	var gname := prefix.substr(3)
	for k: int in 36:
		for j: int in 3:
			await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		_save_frame(gname, k)
	c.queue_free()
	p.cam.make_current()
	p.vm_root.visible = true
	m.quit_match()
	await _wait(2.5)


## An enemy EMP going off in front of the player (reticle/counter/HUD glitch, lights and
## holograms knocked out), then a look down on a squad moving together.
func _emp_and_squads(m, p: PlayerController) -> void:
	var red: Bot = null
	for b: Bot in m.teams[1]:
		if b.alive:
			red = b
			break
	if red != null:
		var fwd := -p.cam.global_transform.basis.z
		fwd.y = 0.0
		fwd = fwd.normalized()
		# a hologram billboard first: before / after an EMP pops next to it
		if not (m.city.banner_xf as Array).is_empty():
			var bxf: Transform3D = (m.city.banner_xf[0] as Array)[0]
			var bp := bxf.origin
			var c0 := _free_cam(m)
			var view := bp + bxf.basis.z.normalized() * 22.0 + Vector3(0, -4.0, 0)
			await _cam_snap(c0, view, bp, "21c_holo_before_emp")
			m._emp(bp + Vector3(0, -3.0, 0), red)
			await _wait(0.9)
			await _snap("21d_holo_emp")
			for k0: int in 24:
				for j0: int in 2:
					await get_tree().physics_frame
				await RenderingServer.frame_post_draw
				_save_frame("emp_holo", k0)
			c0.queue_free()
			p.cam.make_current()
		m._emp(p.global_position + fwd * 5.0 + Vector3(0, 0.3, 0), red)
		print("SHOT emp player_t=", p.emp_t)
		p.force_ads = true
		await _settle(p, true)
		await _wait(0.6)
		await _snap("21_emp_hit_ads")
		p.force_ads = false
		await _settle(p, false)
		await _wait(0.2)
		await _snap("21b_emp_hit_hip")
		for k: int in 30:
			for j: int in 2:
				await get_tree().physics_frame
			await RenderingServer.frame_post_draw
			_save_frame("emp_glitch", k)
	# find a moving blue squad and follow it from above
	var best: Dictionary = {}
	for sq: Dictionary in m.squads:
		if int(sq["team"]) == 0 and (sq["members"] as Array).size() >= 4 and not (sq["leader"] as Bot).in_spawn:
			best = sq
			break
	if best.is_empty():
		return
	p.vm_root.visible = false
	var c := _free_cam(m)
	for k2: int in 48:
		var ld: Bot = best["leader"]
		if not ld.alive:
			break
		var back := Vector3(sin(ld.yaw), 0, cos(ld.yaw))
		c.global_position = c.global_position.lerp(ld.pos + back * 14.0 + Vector3(0, 13.0, 0), 1.0 if k2 == 0 else 0.25)
		c.look_at(ld.pos + Vector3(0, 0.5, 0), Vector3.UP)
		for j2: int in 4:
			await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		_save_frame("squad_move", k2)
		if k2 == 20:
			await _snap("22_squad_overhead")
	c.queue_free()
	p.cam.make_current()
	p.vm_root.visible = true
