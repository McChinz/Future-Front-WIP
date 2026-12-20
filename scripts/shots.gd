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
	Game.save["loadout"]["primary"] = "m4"
	Game.save["loadout"]["secondary"] = "m1911"
	Game.set_att("m4", "optic", "holo")
	Game.set_att("m4", "muzzle", "comp")
	Game.set_att("m4", "barrel", "longbarrel")
	Game.set_att("m4", "underbarrel", "vgrip")
	Game.set_att("m4", "magazine", "extmag")
	Game.set_att("m4", "finish", "fin_tan")
	main_ref.show_menu(null)
	await _wait(2.0)
	await _snap("01_main_menu")
	main_ref.menu.show_loadout()
	await _wait(1.5)
	await _snap("02_loadout")
	main_ref.menu.show_armory()
	await _wait(1.5)
	await _snap("03_armory")

	main_ref.start_match()
	await _wait(4.0)
	await _snap("04_spawn")
	var m = main_ref.match_node
	var p: PlayerController = m.player
	Engine.time_scale = 3.0
	var pair: Array = []
	for i: int in 150:
		await _wait(1.0)
		if float(m.elapsed) > 35.0:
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
	p.force_ads = true
	await _wait(1.0)
	await _snap("06_aim_down_sights")
	p.force_ads = false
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
	print("SHOTS DONE")
	get_tree().quit()
