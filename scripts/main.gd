extends Node
## Switches between the menus and a match.

const MenuScript = preload("res://scripts/menu.gd")
const MatchScript = preload("res://scripts/match.gd")
const RangeScript = preload("res://scripts/range.gd")

var menu = null   # menu.gd instance
var match_node = null   # match.gd instance
var force_map := -1     # screenshot/autotest overrides for the next match
var force_weather := -1
var force_mode := -1
var force_day := -1
var _autotest_clock: float = 0.0
var ui_layer: CanvasLayer = null


func _ready() -> void:
	if Game.shots:
		var sh = preload("res://scripts/shots.gd").new()
		sh.main_ref = self
		add_child(sh)
		sh.run()
		return
	if Game.autotest:
		for arg: String in OS.get_cmdline_user_args():
			if arg.begins_with("--map="):
				force_map = int(arg.substr(6))
			if arg.begins_with("--day="):
				force_day = int(arg.substr(6))
			if arg.begins_with("--weather="):
				force_weather = int(arg.substr(10))
			if arg.begins_with("--mode="):
				force_mode = int(arg.substr(7))
		if "--range" in OS.get_cmdline_user_args():
			print("AUTOTEST: starting firing range")
			start_range()
			return
		print("AUTOTEST: starting match map=", force_map, " day=", force_day)
		start_match()
	else:
		show_menu(null)


func _process(dt: float) -> void:
	if Game.autotest:
		_autotest_clock += dt / maxf(Engine.time_scale, 0.01)
		if _autotest_clock > 45.0:
			if match_node != null:
				var m = match_node
				print("AUTOTEST: alive blue=%d red=%d elapsed=%.1f" % [int(m.alive_count[0]), int(m.alive_count[1]), float(m.elapsed)])
				if bool(m.is_range):
					print("AUTOTEST: range kills=%d shots=%d hits=%d holes=%d" % [int(m.stats["kills"]), int(m.stats["shots"]), int(m.stats["hits"]), int(m.board_count)])
			print("AUTOTEST DONE")
			get_tree().quit()


func show_menu(summary) -> void:
	if match_node != null:
		match_node.queue_free()
		match_node = null
	get_tree().paused = false
	Engine.time_scale = 1.0
	if ui_layer == null:
		ui_layer = CanvasLayer.new()
		ui_layer.layer = 1
		add_child(ui_layer)
	menu = MenuScript.new()
	menu.main_ref = self
	ui_layer.add_child(menu)
	if summary != null:
		menu.show_results(summary)
	else:
		menu.show_main()


func start_match() -> void:
	if menu != null:
		menu.queue_free()
		menu = null
	if match_node != null and is_instance_valid(match_node):
		match_node.queue_free()      # never two matches (and two skies/lights) alive at once
	match_node = MatchScript.new()
	match_node.main_ref = self
	match_node.force_map = force_map
	match_node.force_day = force_day
	match_node.force_weather = force_weather
	match_node.force_mode = force_mode
	force_mode = -1
	force_weather = -1
	force_map = -1     # one-shot overrides (quick match, screenshots, autotest)
	force_day = -1
	match_node.finished.connect(_on_match_finished)
	add_child(match_node)


## Firing range: same player and HUD as a match, no bots or rewards.
func start_range() -> void:
	if menu != null:
		menu.queue_free()
		menu = null
	match_node = RangeScript.new()
	match_node.main_ref = self
	add_child(match_node)


func leave_range(to_loadout: bool) -> void:
	show_menu(null)
	if to_loadout and menu != null:
		menu.show_loadout()


func _on_match_finished(result: Dictionary) -> void:
	var summary := Game.apply_match_results(result)
	if Game.autotest:
		print("AUTOTEST: match finished: ", result["outcome"], " xp=", summary["total"], " game_time=", result["time"])
		print("AUTOTEST DONE")
		get_tree().quit()
		return
	call_deferred("show_menu", summary)
