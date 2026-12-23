extends Control
## Front-end menus: main, loadout, armory (progression), settings, data pack, results.

var main_ref = null
var content: MarginContainer
var current: String = ""
var edit_gun: String = ""
var mid_box: VBoxContainer
var stats_box: VBoxContainer
var desc_lbl: Label
var weapon_buttons: Dictionary = {}
var reset_armed: bool = false
var picker_slot: String = ""
var picker_gun: String = ""
var credits_lbl: Label = null
var slot_focus: String = ""

const ACCENT := Color(0.15, 0.92, 1.0)
const ACCENT2 := Color(1.0, 0.22, 0.62)
const GOOD := Color(0.45, 0.9, 0.5)
const BAD := Color(1.0, 0.45, 0.4)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = _make_theme()
	var bgc := ColorRect.new()
	bgc.color = Color(0.06, 0.065, 0.075)
	bgc.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bgc)
	if Game.textures.has("menu_bg"):
		var tr := TextureRect.new()
		tr.texture = Game.textures["menu_bg"]
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.modulate = Color(0.75, 0.75, 0.75)
		add_child(tr)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.35)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	content = MarginContainer.new()
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		content.add_theme_constant_override("margin_" + side, 56)
	add_child(content)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


# ------------------------------------------------------------------ theme / helpers
func _sb(bg: Color, border: Color = Color(0.4, 0.3, 1.0, 0.22), bw: int = 2, draw_center: bool = true) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(2)
	s.corner_detail = 1
	s.set_content_margin_all(12)
	s.content_margin_left = 20
	s.content_margin_right = 20
	s.draw_center = draw_center
	return s


func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 30
	t.set_stylebox("normal", "Button", _sb(Color(0.05, 0.04, 0.10, 0.88)))
	t.set_stylebox("hover", "Button", _sb(Color(0.10, 0.07, 0.20, 0.95), ACCENT2))
	t.set_stylebox("pressed", "Button", _sb(Color(0.05, 0.18, 0.22, 0.95), ACCENT))
	t.set_stylebox("focus", "Button", _sb(Color(0, 0, 0, 0), ACCENT, 4, false))
	t.set_stylebox("disabled", "Button", _sb(Color(0.08, 0.08, 0.09, 0.7)))
	t.set_color("font_color", "Button", Color(0.92, 0.93, 0.95))
	t.set_color("font_focus_color", "Button", Color(1, 1, 1))
	t.set_color("font_hover_color", "Button", Color(1, 1, 1))
	t.set_color("font_disabled_color", "Button", Color(0.5, 0.5, 0.52))
	t.set_stylebox("panel", "PanelContainer", _sb(Color(0.04, 0.03, 0.08, 0.84)))
	t.set_stylebox("background", "ProgressBar", _sb(Color(0.12, 0.1, 0.18), Color(0, 0, 0, 0), 0))
	t.set_stylebox("fill", "ProgressBar", _sb(ACCENT, Color(0, 0, 0, 0), 0))
	t.set_stylebox("focus", "HSlider", _sb(Color(0, 0, 0, 0), ACCENT, 3, false))
	return t


func _clear() -> void:
	if dropdown != null and is_instance_valid(dropdown):
		dropdown.queue_free()
	dropdown = null
	soldier_root = null
	for c in content.get_children():
		c.queue_free()
	weapon_buttons.clear()


func _lbl(parent: Node, txt: String, fsize: int = 30, col: Color = Color(0.92, 0.93, 0.95)) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", col)
	parent.add_child(l)
	return l


func _btn(parent: Node, txt: String, cb: Callable, min_w: float = 420.0, h: float = 66.0) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(min_w, h)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(cb)
	b.focus_entered.connect(func() -> void: Game.sfx("ui_move", -10.0))
	parent.add_child(b)
	return b


func _panel(parent: Node) -> VBoxContainer:
	var p := PanelContainer.new()
	parent.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	return v


func _bar(parent: Node, frac: float, col: Color = ACCENT, w: float = 420.0, h: float = 14.0) -> void:
	var back := ColorRect.new()
	back.color = Color(0.16, 0.16, 0.18)
	back.custom_minimum_size = Vector2(w, h)
	parent.add_child(back)
	var fill := ColorRect.new()
	fill.color = col
	fill.size = Vector2(w * clampf(frac, 0.0, 1.0), h)
	back.add_child(fill)


func _focus_first(b: Control) -> void:
	if b != null:
		b.call_deferred("grab_focus")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("firing_range") and (current == "loadout" or current == "customize") and main_ref != null:
		Game.sfx("ui_select", -4.0, 1.2)
		get_viewport().set_input_as_handled()
		main_ref.start_range()
		return
	if event.is_action_pressed("ui_cancel") and picker_slot != "":
		Game.sfx("ui_move", -6.0, 0.8)
		_close_picker()
		get_viewport().set_input_as_handled()
		return
	if current == "loadout":
		if event.is_action_pressed("ui_cancel") and dropdown != null and is_instance_valid(dropdown):
			_close_dropdown()
			get_viewport().set_input_as_handled()
			return
		var dir := 0
		if event.is_action_pressed("spec_prev"):
			dir = -1
		elif event.is_action_pressed("spec_next"):
			dir = 1
		if dir != 0:
			var lsx: Array = Game.save["loadouts"]
			var n := lsx.size()
			Game.save["active_loadout"] = (int(Game.save["active_loadout"]) + dir + n) % n
			Game.save_game()
			Game.sfx("ui_select", -6.0)
			show_loadout()
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("ui_modify"):
			var f := get_viewport().gui_get_focus_owner()
			for k in card_buttons.keys():
				if card_buttons[k] == f and (str(k) == "primary" or str(k) == "secondary") and Game.loadout_gun(str(k)) != "":
					show_customize(Game.loadout_gun(str(k)))
					get_viewport().set_input_as_handled()
					return
	if current == "customize" and (event.is_action_pressed("spec_prev") or event.is_action_pressed("spec_next")):
		var tab := 2 if adv_stats else (1 if cosmetics else 0)
		tab = clampi(tab + (1 if event.is_action_pressed("spec_next") else -1), 0, 2)
		_set_tab(tab)
		get_viewport().set_input_as_handled()
		return
	if current == "customize" and adv_stats and adv_scroll != null and is_instance_valid(adv_scroll) \
			and (event.is_action_pressed("ui_down") or event.is_action_pressed("ui_up")):
		adv_scroll.scroll_vertical += 90 if event.is_action_pressed("ui_down") else -90
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel") and (current == "customize" or current == "weaponselect"):
		Game.sfx("ui_move", -6.0, 0.8)
		Game.save_game()
		show_loadout()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel") and current != "main" and current != "results":
		Game.sfx("ui_move", -6.0, 0.8)
		Game.save_game()
		show_main()
		get_viewport().set_input_as_handled()


func _cr(n: int) -> String:
	var t := str(absi(n))
	var out := ""
	while t.length() > 3:
		out = "," + t.substr(t.length() - 3) + out
		t = t.substr(0, t.length() - 3)
	return ("-" if n < 0 else "") + t + out + " CR"


func _rank_card(parent: Node) -> void:
	var v := _panel(parent)
	var lv := Game.player_level()
	var info := Game.level_info(int(Game.save["player_xp"]), false)
	_lbl(v, "RANK %d   %s" % [lv, Game.rank_title(lv)], 34, ACCENT)
	if lv >= Game.MAX_PLAYER_LEVEL:
		_lbl(v, "MAX RANK", 24)
		_bar(v, 1.0)
	else:
		_bar(v, float(info[1]) / float(info[2]))
		_lbl(v, "%d / %d XP to Rank %d" % [int(info[1]), int(info[2]), lv + 1], 22, Color(0.75, 0.76, 0.8))
	_lbl(v, "CREDITS  " + _cr(Game.credits()), 26, Color(0.55, 0.9, 0.55))


# ------------------------------------------------------------------ main
func show_main(focus: String = "") -> void:
	current = "main"
	_clear()
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 60)
	content.add_child(h)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 14)
	h.add_child(left)
	_lbl(left, "FUTURE FRONT", 92, Color(1, 1, 1))
	_lbl(left, "WAR  /  DOMINATION   |   JETPACKS   |   200v200 CITY  /  100v100 MOUNTAIN", 28, ACCENT)
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 16)
	left.add_child(sp)
	_rank_card(left)
	var diff := int(Game.setting("difficulty"))
	var deploy := _btn(left, "DEPLOY   (%s)" % Game.DIFF_NAMES[diff], _deploy)
	_btn(left, "QUICK MATCH   (random map, time + weather)", _quick_match)
	var mode_b := _btn(left, "MODE:  %s" % Game.MODE_NAMES[int(Game.setting("mode"))], _cycle_mode)
	var map_b := _btn(left, "MAP:  %s" % Game.MAP_NAMES[int(Game.setting("map"))], _cycle_map)
	var time_b := _btn(left, "TIME:  %s" % Game.TIME_NAMES[int(Game.setting("time"))], _cycle_time)
	var wx_b := _btn(left, "WEATHER:  %s" % Game.WEATHER_NAMES[int(Game.setting("weather"))], _cycle_weather)
	_btn(left, "LOADOUT", show_loadout)
	_btn(left, "ARMORY  &  PROGRESS", show_armory)
	_btn(left, "SETTINGS", show_settings)
	_btn(left, "DATA PACK", show_pack)
	_btn(left, "QUIT", func() -> void: get_tree().quit())
	_focus_first(mode_b if focus == "mode" else map_b if focus == "map" else (time_b if focus == "time" else (wx_b if focus == "weather" else deploy)))

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 16)
	h.add_child(right)
	var sp2 := Control.new()
	sp2.custom_minimum_size = Vector2(0, 150)
	right.add_child(sp2)
	for slot: String in ["primary", "secondary"]:
		var gid := Game.loadout_gun(slot)
		if gid == "":
			continue
		var v := _panel(right)
		var gl := Game.gun_level(gid)
		_lbl(v, "%s   -   %s" % [slot.to_upper(), Game.weapons[gid]["name"]], 32, Color(1, 1, 1))
		var parts: Array = []
		for aid in Game.equipped_atts(gid):
			var a: Dictionary = Game.attachments[aid]
			if int(a["unlock"]) > 1:
				parts.append(str(a["name"]))
		_lbl(v, "Gun Level %d   |   %s" % [gl, ", ".join(PackedStringArray(parts)) if parts.size() > 0 else "No attachments"], 22, Color(0.75, 0.76, 0.8))
	var stt: Dictionary = Game.save["stats"]
	var v2 := _panel(right)
	var deaths := maxi(1, int(stt["deaths"]))
	_lbl(v2, "Matches %d    Wins %d    Kills %d    K/D %.2f" % [int(stt["matches"]), int(stt["wins"]), int(stt["kills"]), float(stt["kills"]) / float(deaths)], 24)
	if Game.pack_path == "":
		_lbl(v2, "No data pack found - see DATA PACK for setup.", 22, BAD)


func _cycle_mode() -> void:
	Game.sfx("ui_select")
	Game.set_setting("mode", (int(Game.setting("mode")) + 1) % Game.MODE_NAMES.size())
	show_main("mode")


func _cycle_map() -> void:
	Game.sfx("ui_select")
	Game.set_setting("map", (int(Game.setting("map")) + 1) % Game.MAP_NAMES.size())
	show_main("map")


func _cycle_weather() -> void:
	Game.sfx("ui_select")
	Game.set_setting("weather", (int(Game.setting("weather")) + 1) % Game.WEATHER_NAMES.size())
	show_main("weather")


func _cycle_time() -> void:
	Game.sfx("ui_select")
	Game.set_setting("time", (int(Game.setting("time")) + 1) % Game.TIME_NAMES.size())
	show_main("time")


## Deploy straight into a random map, time of day and weather (menu settings stay as they are).
func _quick_match() -> void:
	Game.sfx("ui_select")
	Game.save_game()
	if main_ref != null:
		main_ref.force_map = randi() % 2
		main_ref.force_day = randi() % 2
		main_ref.force_weather = randi() % (Game.WEATHER_NAMES.size() - 1) + 1
		main_ref.force_mode = randi() % 2
		main_ref.start_match()


func _deploy() -> void:
	Game.sfx("ui_select")
	Game.save_game()
	if main_ref != null:
		main_ref.start_match()


# ------------------------------------------------------------------ loadout
const SEG_ON := Color(0.2, 0.92, 1.0)
const SEG_OFF := Color(0.12, 0.1, 0.18)
var info_box: VBoxContainer = null
var dropdown: VBoxContainer = null
var dropdown_slot: String = ""
var card_buttons: Dictionary = {}
var soldier_root: Node3D = null
var preview_cache: Dictionary = {}
var select_slot: String = ""
var select_cat: String = ""
var select_info: VBoxContainer = null
var select_prev: Dictionary = {}
var custom_prev: Dictionary = {}
var _t: float = 0.0
var cosmetics := false
var explode_amt := 0.0
var explode_parts: Array = []
var stage_gun: Node3D = null
var point_buttons: Dictionary = {}
var point_layer: Control = null
var leader_pts: Array = []
var tab_att: Button = null
var tab_cos: Button = null
var tab_adv: Button = null
var adv_stats := false
var adv_scroll: ScrollContainer = null
var cap_lbl: Label = null


func _process(dt: float) -> void:
	_t += dt
	_update_stage(dt)
	if soldier_root != null and is_instance_valid(soldier_root):
		soldier_root.rotation.y = sin(_t * 0.5) * 0.5 - 0.35


# ------------------------------------------------------------------ 3D previews (own worlds)
func _make_preview(size: Vector2) -> Dictionary:
	var c := SubViewportContainer.new()
	c.stretch = true
	c.custom_minimum_size = size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.size = Vector2i(int(size.x), int(size.y))
	vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	c.add_child(vp)
	var world := Node3D.new()
	vp.add_child(world)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.62, 0.66)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35, 40, 0)
	key.light_energy = 1.6
	world.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-15, -140, 0)
	rim.light_energy = 1.0
	world.add_child(rim)
	var cam := Camera3D.new()
	cam.fov = 26.0
	world.add_child(cam)
	cam.current = true
	var holder := Node3D.new()
	world.add_child(holder)
	return {"container": c, "vp": vp, "cam": cam, "holder": holder, "world": world}


func _show_gun(prev: Dictionary, gid: String, side: bool = true) -> void:
	var holder: Node3D = prev["holder"]
	for ch in holder.get_children():
		ch.queue_free()
	if gid == "" or not GunModel.has_model(gid):
		return
	var st := Game.compute_stats(gid)
	var d := GunModel.build(gid, st["atts"], st["finish"], Color.WHITE, false)
	holder.add_child(d["node"])
	var cam: Camera3D = prev["cam"]
	var pistol := str(Game.weapons[gid]["cls"]) == "pistol"
	var span := 0.42 if pistol else 1.05
	var cz := -0.02 if pistol else -0.12
	if side:
		cam.position = Vector3(span * 1.25, span * 0.10, cz + span * 0.18)
		cam.look_at(Vector3(0, -0.035 if not pistol else -0.03, cz), Vector3.UP)
	else:
		# customize stage: from the gun's left (where the side rail and ammo hologram live), wide enough for the exploded parts
		cam.position = Vector3(-span * 1.75, span * 0.42, cz + span * 0.55)
		cam.look_at(Vector3(0, -0.015 if not pistol else -0.02, cz), Vector3.UP)


func _seg_bar(parent: Node, title: String, v: float) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)
	var l := _lbl(row, title, 22, Color(0.85, 0.86, 0.9))
	l.custom_minimum_size = Vector2(170, 0)
	var n := clampi(roundi(v * 10.0), 0, 10)
	for i: int in 10:
		var r := ColorRect.new()
		r.custom_minimum_size = Vector2(30, 12)
		r.color = SEG_ON if i < n else SEG_OFF
		row.add_child(r)


func _weapon_info(parent: VBoxContainer, gid: String, slot_title: String) -> void:
	for c in parent.get_children():
		c.queue_free()
	if gid == "":
		_lbl(parent, slot_title, 30, ACCENT)
		_lbl(parent, "Empty slot. Press A and choose Swap to pick a weapon.", 24)
		return
	var w: Dictionary = Game.weapons[gid]
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", _sb(Color(0.85, 0.86, 0.88, 0.95), Color(0, 0, 0, 0), 0))
	parent.add_child(bar)
	_lbl(bar, Game.category_name(str(w["cls"])), 30, Color(0.1, 0.1, 0.12))
	var box := _panel(parent)
	_lbl(box, str(w["name"]), 32, Color(1, 1, 1))
	var dl := _lbl(box, str(w.get("desc", "")), 22, Color(0.8, 0.81, 0.85))
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dl.custom_minimum_size = Vector2(600, 0)
	var s := Game.compute_stats(gid)
	_seg_bar(box, "Damage", float(s["damage"]) * float(s["pellets"]) / 110.0)
	_seg_bar(box, "Accuracy", 1.0 - float(s["ads_spread"]) / 1.2 - float(s["recoil"]) / 9.0)
	_seg_bar(box, "Hip Fire", 1.0 - float(s["hip_spread"]) / 9.0)
	_seg_bar(box, "Range", (float(s["range"]) + float(s["max_range"])) * 0.5 / 160.0)
	_seg_bar(box, "Rate of Fire", float(s["rpm"]) / 1100.0)
	_seg_bar(box, "Mobility", (float(s["move"]) - 0.8) / 0.3)
	_lbl(box, "Gun Level %d   |   Challenges %d/%d   |   Mag %d" % [Game.gun_level(gid), Game.challenges_done(gid), Game.challenges.size(), int(s["mag"])], 20, ACCENT)
	var parts: Array = []
	for aid in Game.equipped_atts(gid):
		var a: Dictionary = Game.attachments[aid]
		if int(a.get("price", 0)) > 0 or str(a.get("challenge", "")) != "":
			parts.append(str(a["name"]))
	var al := _lbl(box, ("Attachments: " + ", ".join(PackedStringArray(parts))) if parts.size() > 0 else "No attachments", 20, Color(0.7, 0.72, 0.76))
	al.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	al.custom_minimum_size = Vector2(600, 0)


# ------------------------------------------------------------------ loadout overview
func show_loadout() -> void:
	current = "loadout"
	_clear()       # also frees an open Customize/Swap/Remove dropdown
	card_buttons.clear()
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 12)
	content.add_child(outer)
	# loadout tabs
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	outer.add_child(tabs)
	_tab_label(tabs, "LB", false)
	var ls: Array = Game.save["loadouts"]
	for i: int in ls.size():
		_tab_label(tabs, "Loadout %02d" % (i + 1), i == int(Game.save["active_loadout"]))
	_tab_label(tabs, "RB", false)
	var spc := Control.new()
	spc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_child(spc)
	credits_lbl = _lbl(tabs, "CREDITS  " + _cr(Game.credits()), 26, Color(0.55, 0.9, 0.55))

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 24)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(h)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 10)
	h.add_child(left)
	var first: Button = null
	for slot: String in ["primary", "secondary", "equipment"]:
		var b := _card(left, slot)
		if first == null:
			first = b
	var crow := HBoxContainer.new()
	crow.add_theme_constant_override("separation", 10)
	left.add_child(crow)
	var cls := Game.player_class()
	var arm := Game.player_armor()
	var cb := _btn(crow, "CLASS  >  %s" % str(Game.CLASSES[cls]["name"]).to_upper(), _cycle_class, 255.0, 64.0)
	cb.focus_entered.connect(func() -> void: _class_info(true))
	var ab := _btn(crow, "ARMOR  >  %s" % str(Game.ARMORS[arm]["name"]).to_upper(), _cycle_armor, 255.0, 64.0)
	ab.focus_entered.connect(func() -> void: _class_info(false))
	card_buttons["class"] = cb
	card_buttons["armor"] = ab
	info_box = VBoxContainer.new()
	info_box.custom_minimum_size = Vector2(640, 0)
	info_box.add_theme_constant_override("separation", 8)
	h.add_child(info_box)
	# soldier preview
	var sp := _make_preview(Vector2(520, 760))
	h.add_child(sp["container"])
	_build_soldier(sp)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 30)
	outer.add_child(foot)
	for t: String in ["A  Select", "X  Modify", "B  Exit", "LB / RB  Switch loadout", "SELECT  Firing Range"]:
		_lbl(foot, t, 22, Color(0.8, 0.82, 0.86))
	_focus_first(first)


func _tab_label(parent: Node, txt: String, active: bool) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _sb(Color(0.85, 0.86, 0.88, 0.95) if active else Color(0.1, 0.11, 0.13, 0.9), Color(1, 1, 1, 0.1), 2))
	parent.add_child(p)
	_lbl(p, txt, 24, Color(0.1, 0.1, 0.12) if active else Color(0.85, 0.86, 0.9))


func _card(parent: Node, slot: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(520, 196)
	parent.add_child(b)
	card_buttons[slot] = b
	var gid := Game.loadout_gun(slot) if slot != "equipment" else ""
	if slot != "equipment":
		var pv := _make_preview(Vector2(500, 168))
		var cont: Control = pv["container"]
		cont.position = Vector2(10, 4)
		cont.size = Vector2(500, 168)
		b.add_child(cont)
		_show_gun(pv, gid, true)
	var titles := {"primary": "Primary Weapon", "secondary": "Secondary Weapon", "equipment": "Equipment"}
	var title: String = titles[slot]
	var tl := _lbl(b, title, 22, Color(0.85, 0.86, 0.9))
	tl.position = Vector2(16, 164)
	var name_txt := "Empty"
	if slot == "equipment":
		var cd: Dictionary = Game.CLASSES[Game.player_class()]
		var tn := {"emp": "EMP", "ammo": "Ammo Pack", "radar": "Radar"}
		name_txt = "Frag x%d  +  %s x%d" % [Game.max_grenades(), tn.get(str(cd["tactical"]), "?"), int(cd["tac_count"])]
		var gl := _lbl(b, "FRAG  /  " + str(tn.get(str(cd["tactical"]), "")).to_upper(), 48, Color(0.4, 0.45, 0.35))
		gl.position = Vector2(170, 60)
	elif gid != "":
		name_txt = str(Game.weapons[gid]["name"])
	var nl := _lbl(b, name_txt, 24, Color(1, 1, 1))
	nl.position = Vector2(300, 164)
	b.focus_entered.connect(func() -> void: _on_card_focus(slot))
	b.pressed.connect(func() -> void: _open_dropdown(slot))
	return b


func _on_card_focus(slot: String) -> void:
	Game.sfx("ui_move", -10.0)
	if slot == "equipment":
		for c in info_box.get_children():
			c.queue_free()
		var bar := PanelContainer.new()
		bar.add_theme_stylebox_override("panel", _sb(Color(0.85, 0.86, 0.88, 0.95), Color(0, 0, 0, 0), 0))
		info_box.add_child(bar)
		_lbl(bar, "Equipment", 30, Color(0.1, 0.1, 0.12))
		var box := _panel(info_box)
		_lbl(box, "Frag Grenade", 32)
		var dl := _lbl(box, "Cookable fragmentation grenade. Thrown with R1. You carry 1, or 2 from Rank 12.", 22, Color(0.8, 0.81, 0.85))
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.custom_minimum_size = Vector2(600, 0)
		_seg_bar(box, "Damage", 0.9)
		_seg_bar(box, "Radius", 0.6)
		return
	_weapon_info(info_box, Game.loadout_gun(slot), "Primary Weapon" if slot == "primary" else "Secondary Weapon")


func _cycle_class() -> void:
	var i := Game.CLASS_ORDER.find(Game.player_class())
	Game.set_class(Game.CLASS_ORDER[(i + 1) % Game.CLASS_ORDER.size()])
	Game.sfx("ui_select")
	show_loadout()
	_focus_first(card_buttons["class"])


func _cycle_armor() -> void:
	var i := Game.ARMOR_ORDER.find(Game.player_armor())
	Game.set_armor(Game.ARMOR_ORDER[(i + 1) % Game.ARMOR_ORDER.size()])
	Game.sfx("ui_select")
	show_loadout()
	_focus_first(card_buttons["armor"])


func _class_info(is_class: bool) -> void:
	Game.sfx("ui_move", -10.0)
	for c in info_box.get_children():
		c.queue_free()
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", _sb(Color(0.85, 0.86, 0.88, 0.95), Color(0, 0, 0, 0), 0))
	info_box.add_child(bar)
	_lbl(bar, "Class" if is_class else "Armor", 30, Color(0.1, 0.1, 0.12))
	var box := _panel(info_box)
	var order: Array = Game.CLASS_ORDER if is_class else Game.ARMOR_ORDER
	var cur := Game.player_class() if is_class else Game.player_armor()
	for k: String in order:
		var d: Dictionary = Game.CLASSES[k] if is_class else Game.ARMORS[k]
		_lbl(box, ("> " if k == cur else "   ") + str(d["name"]).to_upper(), 30, ACCENT if k == cur else Color(0.75, 0.76, 0.8))
		var dl := _lbl(box, str(d["desc"]), 21, Color(0.8, 0.81, 0.85))
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.custom_minimum_size = Vector2(600, 0)
		if not is_class:
			_seg_bar(box, "Health", float(d["hp"]) / 180.0)
			_seg_bar(box, "Speed", (float(d["speed"]) - 0.6) / 0.6)
			_seg_bar(box, "Wall run", float(d["wallrun"]) / 3.6)
	_lbl(box, "A: change", 20, Color(0.6, 0.62, 0.66))


func _build_soldier(prev: Dictionary) -> void:
	var holder: Node3D = prev["holder"]
	var cam: Camera3D = prev["cam"]
	cam.fov = 30.0
	cam.position = Vector3(1.3, 1.25, -2.9)
	cam.look_at(Vector3(0.0, 0.92, 0.0), Vector3.UP)
	soldier_root = Node3D.new()
	holder.add_child(soldier_root)
	var meshes := GunModel.soldier_meshes(Color(0.24, 0.32, 0.44), Color(0.20, 0.23, 0.24))
	for k in meshes.keys():
		var mi := MeshInstance3D.new()
		mi.mesh = meshes[k]
		if str(k) != "upper":
			mi.position = Vector3(0, 0.9, 0)
		soldier_root.add_child(mi)
	var gid := Game.loadout_gun("primary")
	if gid == "":
		gid = Game.loadout_gun("secondary")
	if gid != "" and GunModel.has_model(gid):
		var st := Game.compute_stats(gid)
		var d := GunModel.build(gid, st["atts"], st["finish"], Color.WHITE, false)
		var g: Node3D = d["node"]
		var grip := GunModel._vec(GunModel.gun_meta(gid).get("grip", [0, -0.08, 0.07]))
		g.position = GunModel.soldier_hand() - grip
		soldier_root.add_child(g)


func _open_dropdown(slot: String) -> void:
	if slot == "equipment":
		Game.sfx("empty")
		return
	Game.sfx("ui_select", -6.0)
	if dropdown != null and is_instance_valid(dropdown):
		dropdown.queue_free()
	dropdown_slot = slot
	var card: Button = card_buttons[slot]
	dropdown = VBoxContainer.new()
	dropdown.add_theme_constant_override("separation", 4)
	add_child(dropdown)
	dropdown.position = card.global_position + Vector2(card.size.x - 230, 30)
	var b1 := _btn(dropdown, "Customize", func() -> void: _dd("customize"), 240.0, 54.0)
	_btn(dropdown, "Swap", func() -> void: _dd("swap"), 240.0, 54.0)
	_btn(dropdown, "Remove", func() -> void: _dd("remove"), 240.0, 54.0)
	_focus_first(b1)


func _close_dropdown() -> void:
	if dropdown != null and is_instance_valid(dropdown):
		dropdown.queue_free()
	dropdown = null
	if card_buttons.has(dropdown_slot):
		_focus_first(card_buttons[dropdown_slot])


func _dd(action: String) -> void:
	var slot := dropdown_slot
	if dropdown != null and is_instance_valid(dropdown):
		dropdown.queue_free()
	dropdown = null
	if action == "customize":
		var gid := Game.loadout_gun(slot)
		if gid == "":
			show_weapon_select(slot)
		else:
			show_customize(gid)
	elif action == "swap":
		show_weapon_select(slot)
	else:
		var other := "secondary" if slot == "primary" else "primary"
		if Game.loadout_gun(other) == "":
			Game.sfx("empty")
			_close_dropdown()
			return
		Game.set_loadout_gun(slot, "")
		Game.sfx("ui_move", -4.0, 0.7)
		show_loadout()
		_focus_first(card_buttons[slot])


# ------------------------------------------------------------------ weapon selection with category filters
func show_weapon_select(slot: String) -> void:
	current = "weaponselect"
	select_slot = slot
	_clear()
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 12)
	content.add_child(outer)
	_lbl(outer, "SELECT %s WEAPON" % slot.to_upper(), 48, Color(1, 1, 1))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 26)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(h)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(560, 0)
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.follow_focus = true
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	h.add_child(sc)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	sc.add_child(list)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	h.add_child(right)
	select_prev = _make_preview(Vector2(760, 300))
	right.add_child(select_prev["container"])
	select_info = VBoxContainer.new()
	select_info.add_theme_constant_override("separation", 8)
	right.add_child(select_info)
	var cats: Array = ["pistol"] if slot == "secondary" else ["ar", "smg", "lmg", "shotgun", "dmr", "sniper"]
	var cur_gid := Game.loadout_gun(slot)
	if select_cat == "" or not cats.has(select_cat):
		select_cat = str(Game.weapons[cur_gid]["cls"]) if cur_gid != "" else str(cats[0])
	var focus_btn: Button = null
	for cat in cats:
		var c := str(cat)
		var hb := Button.new()
		hb.text = ("v  " if c == select_cat else ">  ") + Game.category_name(c)
		hb.custom_minimum_size = Vector2(540, 48)
		hb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		hb.add_theme_stylebox_override("normal", _sb(Color(0.85, 0.86, 0.88, 0.95) if c == select_cat else Color(0.14, 0.15, 0.17, 0.92)))
		if c == select_cat:
			hb.add_theme_color_override("font_color", Color(0.1, 0.1, 0.12))
		hb.pressed.connect(_on_cat.bind(c))
		list.add_child(hb)
		if c != select_cat:
			continue
		for id in Game.weapon_order:
			var gid := str(id)
			if str(Game.weapons[gid]["cls"]) != c or str(Game.weapons[gid]["slot"]) != slot:
				continue
			var locked := not Game.is_weapon_unlocked(gid)
			var txt := "      %s" % Game.weapons[gid]["name"]
			if locked:
				txt += "      LOCKED  Rank %d  -  %s" % [int(Game.weapons[gid]["unlock"]), _cr(Game.gun_price(gid))]
			elif not Game.is_gun_owned(gid):
				txt += "      BUY  " + _cr(Game.gun_price(gid))
			else:
				txt += "      Lv %d" % Game.gun_level(gid) + ("      EQUIPPED" if gid == cur_gid else "")
			var wb := _btn(list, txt, func() -> void: _choose_weapon(gid), 540.0, 46.0)
			if locked:
				wb.modulate = Color(0.55, 0.55, 0.58)
			elif not Game.is_gun_owned(gid):
				wb.add_theme_color_override("font_color", GOOD if Game.credits() >= Game.gun_price(gid) else BAD)
			wb.focus_entered.connect(_on_select_focus.bind(gid))
			if focus_btn == null or gid == cur_gid:
				focus_btn = wb
		if focus_btn == null:
			focus_btn = hb
	_focus_first(focus_btn)


func _on_cat(c: String) -> void:
	select_cat = c
	Game.sfx("ui_select", -6.0)
	show_weapon_select(select_slot)


func _on_select_focus(gid: String) -> void:
	Game.sfx("ui_move", -10.0)
	_show_gun(select_prev, gid, false)
	_weapon_info(select_info, gid, "")
	if not Game.is_gun_owned(gid):
		var pr := "PRICE  %s   (you have %s)" % [_cr(Game.gun_price(gid)), _cr(Game.credits())]
		if not Game.is_weapon_unlocked(gid):
			pr = "Reach rank %d, then buy for %s" % [int(Game.weapons[gid]["unlock"]), _cr(Game.gun_price(gid))]
		_lbl(select_info, pr, 26, GOOD if Game.credits() >= Game.gun_price(gid) else BAD)


func _choose_weapon(gid: String) -> void:
	if not Game.is_weapon_unlocked(gid):
		Game.sfx("empty")
		return
	if not Game.is_gun_owned(gid):
		if not Game.buy_gun(gid):
			Game.sfx("empty")
			if select_info != null and is_instance_valid(select_info):
				_weapon_info(select_info, gid, "")
				var warn := Label.new()
				warn.text = "Not enough credits: %s needed, you have %s." % [_cr(Game.gun_price(gid)), _cr(Game.credits())]
				warn.add_theme_color_override("font_color", BAD)
				select_info.add_child(warn)
			return
		Game.sfx("levelup", -8.0, 1.4)
	Game.set_loadout_gun(select_slot, gid)
	Game.sfx("ui_select")
	var slot := select_slot
	show_loadout()
	_focus_first(card_buttons[slot])


# ------------------------------------------------------------------ customize (gunsmith)
func show_customize(gid: String) -> void:
	current = "customize"
	cosmetics = false
	adv_stats = false
	_clear()
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 8)
	content.add_child(outer)
	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 30)
	outer.add_child(hrow)
	_lbl(hrow, "CUSTOMIZE", 44, Color(1, 1, 1))
	tab_att = _btn(hrow, "ATTACHMENTS", func() -> void: _set_cosmetics(false), 230.0, 48.0)
	tab_cos = _btn(hrow, "COSMETICS", func() -> void: _set_cosmetics(true), 210.0, 48.0)
	tab_adv = _btn(hrow, "ADVANCED STATS", func() -> void: _set_tab(2), 250.0, 48.0)
	cap_lbl = _lbl(hrow, "", 24, ACCENT)
	credits_lbl = _lbl(hrow, "CREDITS  " + _cr(Game.credits()), 26, Color(0.55, 0.9, 0.55))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(h)
	# exploded-view stage with selectable attachment points
	var stage := Control.new()
	stage.custom_minimum_size = Vector2(1160, 700)
	h.add_child(stage)
	custom_prev = _make_preview(Vector2(1160, 700))
	stage.add_child(custom_prev["container"])
	point_layer = Control.new()
	point_layer.size = Vector2(1160, 700)
	point_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	point_layer.draw.connect(_draw_leaders)
	stage.add_child(point_layer)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 6)
	h.add_child(right)
	mid_box = VBoxContainer.new()
	mid_box.custom_minimum_size = Vector2(600, 0)
	mid_box.add_theme_constant_override("separation", 6)
	right.add_child(mid_box)
	stats_box = VBoxContainer.new()
	stats_box.custom_minimum_size = Vector2(600, 0)
	stats_box.add_theme_constant_override("separation", 4)
	right.add_child(stats_box)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 30)
	outer.add_child(foot)
	for t: String in ["A  Select point", "B  Back", "LB / RB  Tabs", "SELECT  Firing Range"]:
		_lbl(foot, t, 20, Color(0.8, 0.82, 0.86))
	edit_gun = gid
	_show_gun(custom_prev, gid, false)
	explode_amt = 0.0
	Game.sfx("reload", -6.0, 0.7)
	_set_edit(gid)


## Exploded view stage: build the gun, remember its parts and where each slot's point is.
func _stage_gun() -> void:
	explode_parts = []
	if custom_prev.is_empty():
		return
	var holder: Node3D = custom_prev["holder"]
	if holder.get_child_count() == 0:
		return
	var gun: Node3D = holder.get_child(holder.get_child_count() - 1)
	explode_parts = GunModel.explode_parts(gun)
	for p: Dictionary in explode_parts:
		var n: Node3D = p["node"]
		var bb := GunModel._node_aabb(n, n)
		p["center"] = bb.get_center()
	stage_gun = gun


func _slot_anchor(slot: String) -> Vector3:
	if stage_gun == null or not is_instance_valid(stage_gun):
		return Vector3.ZERO
	var look := slot if slot != "ammo" else "magazine"
	for p: Dictionary in explode_parts:
		if str(p["slot"]) == look:
			var n: Node3D = p["node"]
			var w := n.to_global(p["center"])
			return w + (Vector3(0, -0.07, 0) if slot == "ammo" else Vector3.ZERO)
	var body: Node3D = stage_gun.get_node("body")
	var gm := GunModel.gun_meta(edit_gun)
	var mo := GunModel._vec(gm.get("mount_optic", [0, 0.04, -0.03]))
	var mu := GunModel._vec(gm.get("mount_under", [0, -0.021, -0.33]))
	var ml := GunModel._vec(gm.get("mount_laser", [0.025, 0.004, -0.33]))
	var grip := GunModel._vec(gm.get("grip", [0, -0.08, 0.07]))
	var hand := GunModel._vec(gm.get("hand", [0, -0.02, -0.3]))
	var mz := mu.z - 0.25
	var pts := {"optic": mo + Vector3(0, 0.03, 0), "muzzle": Vector3(0, 0, mz), "barrel": Vector3(0, 0, mz * 0.6),
		"handguard": hand + Vector3(0, 0.03, 0), "underbarrel": mu, "siderail": Vector3(-absf(ml.x) - 0.02, ml.y, ml.z),
		"grip": grip, "stock": Vector3(0, -0.01, 0.22), "stockmod": Vector3(0, 0.03, 0.26),
		"charging": Vector3(0, mo.y - 0.01, mo.z + 0.1), "trigger": grip + Vector3(0, 0.024, -0.072),
		"magazine": Vector3(0, -0.07, grip.z - 0.1), "ammo": Vector3(0, -0.13, grip.z - 0.1)}
	var lp: Vector3 = pts.get(slot, Vector3.ZERO)
	var v: Vector3 = GunModel.EXPLODE.get(slot, Vector3.ZERO)
	var e := explode_amt * explode_amt * (3.0 - 2.0 * explode_amt)
	return body.to_global(lp + v * e)


func _update_stage(dt: float) -> void:
	if current != "customize" or custom_prev.is_empty():
		return
	if stage_gun == null or not is_instance_valid(stage_gun):
		_stage_gun()
	var target := 0.0 if cosmetics or adv_stats else 1.0
	explode_amt = move_toward(explode_amt, target, dt / 0.7)
	GunModel.set_explode(explode_parts, explode_amt)
	if stage_gun != null and is_instance_valid(stage_gun):
		stage_gun.rotation.y = sin(_t * 0.35) * 0.12
	var cam: Camera3D = custom_prev["cam"]
	var centre := cam.unproject_position(stage_gun.global_position) if stage_gun != null and is_instance_valid(stage_gun) else Vector2(580, 350)
	leader_pts.clear()
	var tg := {}
	var anchors := {}
	for sl in point_buttons.keys():
		var b: Button = point_buttons[sl]
		if not is_instance_valid(b):
			continue
		b.visible = not cosmetics and not adv_stats and picker_slot == ""
		if not b.visible:
			continue
		var a2 := cam.unproject_position(_slot_anchor(str(sl)))
		var out := a2 - centre
		if out.length() < 1.0:
			out = Vector2(0, -1)
		anchors[sl] = a2
		tg[sl] = a2 + out.normalized() * 85.0 + Vector2(-b.size.x * 0.5, -b.size.y * 0.5)
	# push overlapping labels apart so every point stays readable
	var keys: Array = tg.keys()
	for it: int in 12:
		for i: int in keys.size():
			for j: int in range(i + 1, keys.size()):
				var bi: Button = point_buttons[keys[i]]
				var bj: Button = point_buttons[keys[j]]
				var pi: Vector2 = tg[keys[i]]
				var pj: Vector2 = tg[keys[j]]
				var ri := Rect2(pi, bi.size).grow(5.0)
				var rj := Rect2(pj, bj.size)
				if not ri.intersects(rj):
					continue
				var ov := ri.intersection(rj)
				var ci := pi + bi.size * 0.5
				var cj := pj + bj.size * 0.5
				if ov.size.y <= ov.size.x:
					var dy := ov.size.y * 0.5 + 1.0
					var sgn := 1.0 if cj.y >= ci.y else -1.0
					tg[keys[i]] = pi - Vector2(0, dy * sgn)
					tg[keys[j]] = pj + Vector2(0, dy * sgn)
				else:
					var dx := ov.size.x * 0.5 + 1.0
					var sgx := 1.0 if cj.x >= ci.x else -1.0
					tg[keys[i]] = pi - Vector2(dx * sgx, 0)
					tg[keys[j]] = pj + Vector2(dx * sgx, 0)
		for k2 in keys:
			var bk: Button = point_buttons[k2]
			var q: Vector2 = tg[k2]
			tg[k2] = Vector2(clampf(q.x, 4.0, 1160.0 - bk.size.x - 4.0), clampf(q.y, 4.0, 700.0 - bk.size.y - 4.0))
	for sl2 in keys:
		var b2: Button = point_buttons[sl2]
		b2.position = b2.position.lerp(tg[sl2], clampf(dt * 12.0, 0.0, 1.0))
		leader_pts.append([anchors[sl2], b2.position + b2.size * 0.5, b2.has_focus()])
	point_layer.queue_redraw()


func _draw_leaders() -> void:
	for lp: Array in leader_pts:
		var hot: bool = lp[2]
		point_layer.draw_line(lp[0], lp[1], ACCENT if hot else Color(0.6, 0.8, 1.0, 0.45), 2.0 if hot else 1.2)
		point_layer.draw_circle(lp[0], 5.0 if hot else 3.5, ACCENT if hot else Color(0.7, 0.9, 1.0, 0.8))


func _set_tab(i: int) -> void:
	if current != "customize":
		return
	if i == 2:
		cosmetics = false
		adv_stats = true
		picker_slot = ""
		picker_gun = ""
		Game.sfx("ui_select", -6.0, 1.4)
		_show_adv_stats(edit_gun)
		_tab_marks()
	else:
		_set_cosmetics(i == 1)


func _tab_marks() -> void:
	var on := 2 if adv_stats else (1 if cosmetics else 0)
	var tabs := [tab_att, tab_cos, tab_adv]
	for k: int in tabs.size():
		var t = tabs[k]
		if t != null and is_instance_valid(t):
			(t as Button).modulate = ACCENT.lerp(Color.WHITE, 0.3) if k == on else Color(0.75, 0.77, 0.8)


func _set_cosmetics(on: bool) -> void:
	if current != "customize":
		return
	adv_stats = false
	if stats_box != null and is_instance_valid(stats_box):
		stats_box.visible = true
	cosmetics = on
	Game.sfx("reload" if not on else "ui_select", -6.0, 1.2 if on else 0.8)
	if on:
		_open_picker(edit_gun, "finish")
	else:
		picker_slot = ""
		picker_gun = ""
		_set_edit(edit_gun)
	_tab_marks()


func _refresh_weapon_buttons() -> void:
	var lv := Game.player_level()
	for gid in weapon_buttons.keys():
		var b: Button = weapon_buttons[gid]
		var w: Dictionary = Game.weapons[gid]
		var slot := str(w["slot"])
		var equipped: bool = Game.loadout_gun(slot) == str(gid)
		if lv < int(w["unlock"]):
			b.text = "   %s      LOCKED - Rank %d" % [w["name"], int(w["unlock"])]
			b.modulate = Color(0.6, 0.6, 0.62)
		else:
			b.text = "%s %s      Lv %d" % [">" if equipped else "  ", w["name"], Game.gun_level(str(gid))]
			b.modulate = ACCENT.lerp(Color.WHITE, 0.35) if equipped else Color.WHITE


func _equip(gid: String) -> void:
	if not Game.is_weapon_unlocked(gid):
		Game.sfx("empty")
		return
	var slot := str(Game.weapons[gid]["slot"])
	Game.save["loadout"][slot] = gid
	Game.sfx("ui_select")
	_refresh_weapon_buttons()
	_set_edit(gid)


func _set_edit(gid: String) -> void:
	edit_gun = gid
	for c in mid_box.get_children():
		c.queue_free()
	var w: Dictionary = Game.weapons[gid]
	var info := Game.level_info(Game.gun_total_xp(gid), true)
	var gl := int(info[0])
	_lbl(mid_box, str(w["name"]).to_upper(), 40, Color(1, 1, 1))
	var cls_names := {"ar": "Assault Rifle", "smg": "SMG", "lmg": "Light Machine Gun", "dmr": "Marksman Rifle",
		"sniper": "Sniper Rifle", "shotgun": "Shotgun", "pistol": "Pistol"}
	_lbl(mid_box, "%s   |   Gun Level %d / %d" % [cls_names.get(str(w["cls"]), "Weapon"), gl, Game.MAX_GUN_LEVEL], 24, ACCENT)
	if gl < Game.MAX_GUN_LEVEL:
		_bar(mid_box, float(info[1]) / float(info[2]), ACCENT, 520.0)
		_lbl(mid_box, "%d / %d XP to Lv %d" % [int(info[1]), int(info[2]), gl + 1], 20, Color(0.7, 0.72, 0.76))
	else:
		_bar(mid_box, 1.0, Color(0.85, 0.7, 0.3), 520.0)
		_lbl(mid_box, "MASTERED", 20, Color(0.85, 0.7, 0.3))
	_lbl(mid_box, "Challenges %d/%d   (finishes - all 10 = Gold)" % [Game.challenges_done(gid), Game.challenges.size()], 20, Color(0.6, 0.8, 0.95))
	if not Game.is_weapon_unlocked(gid):
		_lbl(mid_box, "Reach Rank %d to unlock this weapon." % int(w["unlock"]), 24, BAD)
	_cap_text(gid)
	# attachment points around the exploded gun
	for k in point_buttons.keys():
		if is_instance_valid(point_buttons[k]):
			(point_buttons[k] as Button).queue_free()
	point_buttons.clear()
	var focus_b: Button = null
	if point_layer != null and is_instance_valid(point_layer):
		for slot in Game.gun_slots(gid):
			var s := str(slot)
			var b := Button.new()
			b.custom_minimum_size = Vector2(150, 0)
			b.add_theme_font_size_override("font_size", 15)
			b.mouse_filter = Control.MOUSE_FILTER_STOP
			b.pressed.connect(func() -> void: _open_picker(gid, s))
			b.focus_entered.connect(func() -> void: _describe(gid, s); Game.sfx("ui_move", -12.0))
			b.set_meta("slot", s)
			point_layer.add_child(b)
			b.position = Vector2(560, 330)
			point_buttons[s] = b
			_slot_text(b, gid, s)
			if s == slot_focus or focus_b == null:
				focus_b = b
	desc_lbl = _lbl(mid_box, "", 21, Color(0.78, 0.8, 0.84))
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.custom_minimum_size = Vector2(580, 80)
	slot_focus = ""
	_refresh_stats()
	if focus_b != null:
		_focus_first(focus_b)


func _cap_text(gid: String) -> void:
	if cap_lbl == null or not is_instance_valid(cap_lbl):
		return
	var cls := Game.player_class()
	cap_lbl.text = "MODS  %d / %d   (%s)" % [Game.att_count(gid), Game.att_limit(), str(Game.CLASSES[cls]["name"])]
	cap_lbl.add_theme_color_override("font_color", BAD if Game.att_count(gid) > Game.att_limit() else ACCENT)


func _slot_text(b: Button, gid: String, slot: String) -> void:
	var cur := Game.get_att(gid, slot)
	var opts := Game.options_for(gid, slot)
	var owned := 0
	var avail := 0
	for o in opts:
		if Game.is_owned(gid, str(o)) and Game.is_att_unlocked(gid, str(o)):
			owned += 1
		elif Game.is_att_unlocked(gid, str(o)):
			avail += 1
	var extra := ("  +%d" % avail) if avail > 0 else ""
	if Game.slot_blocked(gid, slot):
		b.text = "%s\nBLOCKED - INTEGRAL CAN" % Game.SLOT_NAMES[slot].to_upper()
		b.modulate = Color(0.6, 0.62, 0.66)
		return
	b.text = "%s%s\n%s" % [Game.SLOT_NAMES[slot].to_upper(), extra, Game.attachments[cur]["name"]]
	b.modulate = Color.WHITE if cur == Game.default_att(gid, slot) else ACCENT.lerp(Color.WHITE, 0.5)


func _describe(gid: String, slot: String) -> void:
	if desc_lbl == null or not is_instance_valid(desc_lbl):
		return
	var cur := Game.get_att(gid, slot)
	if Game.slot_blocked(gid, slot):
		desc_lbl.text = "The %s barrel has an integral suppressor: no muzzle device fits. Fit another barrel to use the muzzle slot." % str(Game.attachments[Game.get_att(gid, "barrel")]["name"])
		return
	var txt := str(Game.attachments[cur]["desc"]) + _mod_text(cur)
	var next_txt := ""
	for o in Game.options_for(gid, slot):
		var a: Dictionary = Game.attachments[o]
		if not Game.is_att_unlocked(gid, str(o)):
			next_txt = "Next unlock: %s at Gun Lv %d" % [a["name"], int(a["unlock"])]
			break
	desc_lbl.text = txt + ("\n" + next_txt if next_txt != "" else "\nAll %s options unlocked." % Game.SLOT_NAMES[slot].to_lower())


func _open_picker(gid: String, slot: String) -> void:
	if Game.slot_blocked(gid, slot):
		Game.sfx("empty")
		_describe(gid, slot)
		return
	picker_gun = gid
	picker_slot = slot
	Game.sfx("ui_select", -6.0)
	for c in mid_box.get_children():
		c.queue_free()
	var w: Dictionary = Game.weapons[gid]
	_lbl(mid_box, "%s  -  %s" % [Game.SLOT_NAMES[slot].to_upper(), str(w["name"]).to_upper()], 32, Color(1, 1, 1))
	_lbl(mid_box, "Gun Level %d     A: equip / buy     B: back" % Game.gun_level(gid), 20, ACCENT)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(580, 300)
	sc.follow_focus = true
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	mid_box.add_child(sc)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	sc.add_child(list)
	var first: Button = null
	var cur := Game.get_att(gid, slot) if slot != "finish" else Game.get_finish(gid)
	for o in Game.options_for(gid, slot):
		var aid := str(o)
		var b := _btn(list, "", func() -> void: _pick(aid), 540.0, 44.0)
		b.set_meta("aid", aid)
		b.focus_entered.connect(func() -> void: _preview(aid))
		_option_text(b, gid, aid)
		if aid == cur or first == null:
			first = b
	desc_lbl = _lbl(mid_box, "", 22, Color(0.78, 0.8, 0.84))
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.custom_minimum_size = Vector2(540, 70)
	_focus_first(first)


func _option_text(b: Button, gid: String, aid: String) -> void:
	var a: Dictionary = Game.attachments[aid]
	var status := ""
	var col := Color.WHITE
	var ch := str(a.get("challenge", ""))
	if not Game.is_att_unlocked(gid, aid) and ch != "":
		col = Color(0.6, 0.8, 0.95)
		if ch == "all":
			status = "%d/%d CHALLENGES" % [Game.challenges_done(gid), Game.challenges.size()]
		else:
			var c := Game.challenge_def(ch)
			if Game.gun_level(gid) < int(c["level"]):
				status = "CHALLENGE AT Lv %d" % int(c["level"])
				col = Color(0.55, 0.55, 0.58)
			else:
				status = "%s %d/%d" % [str(c["name"]).to_upper(), Game.challenge_progress(gid, ch), int(c["goal"])]
	elif not Game.is_att_unlocked(gid, aid):
		status = "LOCKED  Lv %d" % int(a["unlock"])
		col = Color(0.55, 0.55, 0.58)
	elif (Game.get_att(gid, picker_slot) if picker_slot != "finish" else Game.get_finish(gid)) == aid:
		status = "EQUIPPED"
		col = ACCENT.lerp(Color.WHITE, 0.3)
	elif Game.is_owned(gid, aid):
		status = "OWNED"
	else:
		status = "BUY  " + _cr(Game.att_price(aid))
		col = GOOD if Game.credits() >= Game.att_price(aid) else BAD
	b.text = "%-20s %s" % [str(a["name"]), status]
	b.modulate = col


func _preview(aid: String) -> void:
	if picker_gun == "":
		return
	var a: Dictionary = Game.attachments[aid]
	var extra := ""
	var ch := str(a.get("challenge", ""))
	if ch != "" and not Game.is_att_unlocked(picker_gun, aid):
		if ch == "all":
			extra = "\nProgress: %d of %d challenges complete." % [Game.challenges_done(picker_gun), Game.challenges.size()]
		else:
			var c := Game.challenge_def(ch)
			extra = "\nUnlocks at gun level %d.  Progress %d/%d" % [int(c["level"]), Game.challenge_progress(picker_gun, ch), int(c["goal"])]
	elif not Game.is_att_unlocked(picker_gun, aid):
		extra = "\nReach gun level %d to unlock, then buy for %s." % [int(a["unlock"]), _cr(Game.att_price(aid))]
	elif not Game.is_owned(picker_gun, aid):
		extra = "\nPrice %s  (you have %s)" % [_cr(Game.att_price(aid)), _cr(Game.credits())]
	if desc_lbl != null and is_instance_valid(desc_lbl):
		var warn := ""
		if picker_slot == "barrel" and Game.blocks_muzzle(aid) and Game.get_att(picker_gun, "muzzle") != Game.default_att(picker_gun, "muzzle"):
			warn = "\nReplaces your %s: the muzzle slot is blocked." % str(Game.attachments[Game.get_att(picker_gun, "muzzle")]["name"])
		desc_lbl.text = str(a["desc"]) + _mod_text(aid) + extra + warn
	_refresh_stats(Game.atts_with(picker_gun, picker_slot, aid))


func _pick(aid: String) -> void:
	var gid := picker_gun
	if not Game.is_att_unlocked(gid, aid):
		Game.sfx("empty")
		return
	if picker_slot != "finish" and aid != Game.default_att(gid, picker_slot) and Game.get_att(gid, picker_slot) == Game.default_att(gid, picker_slot) \
			and Game.att_count(gid) >= Game.att_limit():
		Game.sfx("empty")
		if desc_lbl != null:
			desc_lbl.text = "Mod limit reached (%d/%d). Remove a part first, or play Assault to fit up to 10." % [Game.att_count(gid), Game.att_limit()]
		return
	if not Game.is_owned(gid, aid):
		if not Game.buy_att(gid, aid):
			Game.sfx("empty")
			if desc_lbl != null:
				desc_lbl.text = "Not enough credits. Earn credits by playing matches."
			return
		Game.sfx("levelup", -8.0, 1.4)
		if credits_lbl != null and is_instance_valid(credits_lbl):
			credits_lbl.text = "CREDITS  " + _cr(Game.credits())
	else:
		Game.sfx("ui_select", -4.0)
	var was_finish := picker_slot == "finish"
	Game.set_att(gid, picker_slot, aid)
	Game.save_game()
	if current == "customize" and not custom_prev.is_empty():
		_show_gun(custom_prev, gid, false)
		stage_gun = null
	if was_finish and current == "customize":
		_open_picker(gid, "finish")
		return
	_close_picker()


func _close_picker() -> void:
	var gid := picker_gun
	cosmetics = false
	slot_focus = picker_slot
	picker_slot = ""
	picker_gun = ""
	if gid != "":
		_set_edit(gid)


func _refresh_stats(preview = null) -> void:
	for c in stats_box.get_children():
		c.queue_free()
	var s := Game.compute_stats(edit_gun, preview)
	var base := Game.compute_stats(edit_gun, [])
	_lbl(stats_box, "STATS", 30, ACCENT)
	var rows := [
		["Damage", _f_dmg(s), _f_dmg(base), "%d x%d" % [int(s["damage"]), int(s["pellets"])] if int(s["pellets"]) > 1 else "%d" % int(roundf(float(s["damage"])))],
		["Fire Rate", float(s["rpm"]) / 1100.0, float(base["rpm"]) / 1100.0, "%d rpm" % int(s["rpm"])],
		["Range", (float(s["range"]) + float(s["max_range"])) * 0.5 / 160.0, (float(base["range"]) + float(base["max_range"])) * 0.5 / 160.0, "%dm" % int(s["range"])],
		["Hip Fire", 1.0 - float(s["hip_spread"]) / 10.0, 1.0 - float(base["hip_spread"]) / 10.0, "%.1f" % float(s["hip_spread"])],
		["Vertical Recoil", 1.0 - float(s["recoil_v"]) / 5.0, 1.0 - float(base["recoil_v"]) / 5.0, "%.2f" % float(s["recoil_v"])],
		["Horizontal Recoil", 1.0 - float(s["recoil_h"]) / 2.5, 1.0 - float(base["recoil_h"]) / 2.5, "%.2f" % float(s["recoil_h"])],
		["ADS Speed", 1.0 - (float(s["ads_time"]) - 0.08) / 0.45, 1.0 - (float(base["ads_time"]) - 0.08) / 0.45, "%dms" % int(float(s["ads_time"]) * 1000.0)],
		["Mobility", (float(s["move"]) - 0.8) / 0.32, (float(base["move"]) - 0.8) / 0.32, "%d%%" % int(float(s["move"]) * 100.0)],
	]
	for r in rows:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		stats_box.add_child(row)
		var nl := _lbl(row, str(r[0]), 24)
		nl.custom_minimum_size = Vector2(210, 0)
		var cv := float(r[1])
		var bv := float(r[2])
		var col := Color(0.9, 0.9, 0.92)
		if cv > bv + 0.005:
			col = GOOD
		elif cv < bv - 0.005:
			col = BAD
		var holder := VBoxContainer.new()
		holder.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(holder)
		_bar(holder, cv, col, 300.0, 14.0)
		_lbl(row, str(r[3]), 22, col)
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 10)
	stats_box.add_child(sp)
	_lbl(stats_box, "Magazine  %d   (+%d spare)" % [int(s["mag"]), int(s["mag"]) * int(s["reserve"])], 24)
	_lbl(stats_box, "Reload  %.1fs     Zoom  %.1fx" % [float(s["reload"]), float(s["zoom"])], 24)
	_lbl(stats_box, "Fire mode  %s%s" % ["Full auto" if bool(s["auto"]) else "Semi / bolt", "     SUPPRESSED" if bool(s["suppressed"]) else ""], 24)


const MOD_NAMES := {"damage": ["Damage", true], "min_damage": ["Far damage", true], "range": ["Full-dmg range", true],
	"max_range": ["Drop-off range", true], "rpm": ["Fire rate", true], "reload": ["Reload time", false],
	"hip_spread": ["Hip spread", false], "ads_spread": ["ADS spread", false], "recoil": ["Recoil", false],
	"recoil_v": ["Vertical recoil", false], "recoil_h": ["Horizontal recoil", false],
	"ads_time": ["ADS time", false], "move": ["Move speed", true], "mag_mult": ["Mag size", true], "assist": ["Aim assist", true],
	"sprint_fire": ["Sprint-to-fire", false], "swap": ["Swap time", false], "headshot": ["Headshot mult", true],
	"reserve": ["Spare mags", true]}


## "+ 15% Recoil control  - 8% ADS speed ..." for an attachment's stat changes (green pros first, then red cons).
func _mod_text(aid: String) -> String:
	if not Game.attachments.has(aid):
		return ""
	var mods: Dictionary = Game.attachments[aid].get("mods", {})
	var pros: Array = []
	var cons: Array = []
	for k in mods.keys():
		var key := str(k)
		var v = mods[k]
		if key == "suppressed":
			pros.append("Suppressed")
		elif key == "blocks":
			cons.append("Blocks muzzle slot")
		elif key == "rangefinder":
			pros.append("Rangefinder")
		elif key == "add_pellets":
			pros.append("+%d pellets" % int(v))
		elif key == "set_pellets" or key == "zoom" or key == "color":
			continue
		elif MOD_NAMES.has(key):
			var nm: Array = MOD_NAMES[key]
			var pct := (float(v) - 1.0) * 100.0
			if absf(pct) < 0.5:
				continue
			var good: bool = (pct > 0.0) == bool(nm[1])
			var t := "%s%d%% %s" % ["+" if pct > 0.0 else "-", int(roundf(absf(pct))), str(nm[0])]
			if good:
				pros.append(t)
			else:
				cons.append(t)
	if pros.is_empty() and cons.is_empty():
		return ""
	var out := "\n"
	if not pros.is_empty():
		out += "[+] " + ",  ".join(PackedStringArray(pros))
	if not cons.is_empty():
		out += ("\n" if not pros.is_empty() else "") + "[-] " + ",  ".join(PackedStringArray(cons))
	return out


## Shots to kill a target with `hp` when every pellet lands.
func _stk(per_shot: float, hp: float) -> int:
	return int(ceil(hp / maxf(per_shot, 0.01)))


func _ttk_ms(per_shot: float, hp: float, rpm: float) -> float:
	return float(_stk(per_shot, hp) - 1) * 60000.0 / maxf(rpm, 1.0)


## Advanced stats tab: every number behind the gun, base vs current build.
func _show_adv_stats(gid: String) -> void:
	for c in mid_box.get_children():
		c.queue_free()
	stats_box.visible = false
	var fo := get_viewport().gui_get_focus_owner()
	if fo != null:
		fo.release_focus()
	var s := Game.compute_stats(gid)
	var b := Game.compute_stats(gid, [])
	var arm: Dictionary = Game.ARMORS[Game.player_armor()]
	_lbl(mid_box, "ADVANCED STATS  -  %s" % str(Game.weapons[gid]["name"]).to_upper(), 30, Color(1, 1, 1))
	_lbl(mid_box, "Factory  vs  your build.  Up/Down to scroll.", 18, Color(0.65, 0.68, 0.72))
	adv_scroll = ScrollContainer.new()
	adv_scroll.custom_minimum_size = Vector2(600, 760)
	adv_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	mid_box.add_child(adv_scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 2)
	adv_scroll.add_child(list)
	var hdr := HBoxContainer.new()
	list.add_child(hdr)
	for col: Array in [["STAT", 270], ["FACTORY", 120], ["BUILD", 120], ["", 80]]:
		var l := _lbl(hdr, str(col[0]), 17, ACCENT)
		l.custom_minimum_size = Vector2(float(col[1]), 0)
	var ps := float(s["damage"]) * float(s["pellets"])
	var pb := float(b["damage"]) * float(b["pellets"])
	var fs := float(s["min_damage"]) * float(s["pellets"])
	var fb := float(b["min_damage"]) * float(b["pellets"])
	var mhp := 110.0
	var sections := [
		["DAMAGE", [
			["Damage (close)", ps, pb, "%.0f", true],
			["Damage (far)", fs, fb, "%.0f", true],
			["Pellets", float(s["pellets"]), float(b["pellets"]), "%.0f", true],
			["Headshot multiplier", float(s["headshot"]), float(b["headshot"]), "x%.2f", true],
			["Headshot damage", ps * float(s["headshot"]), pb * float(b["headshot"]), "%.0f", true],
			["Damage per second", ps * float(s["rpm"]) / 60.0, pb * float(b["rpm"]) / 60.0, "%.0f", true],
		]],
		["RANGE & DROP-OFF", [
			["Full-damage range", float(s["range"]), float(b["range"]), "%.0f m", true],
			["Min-damage range", float(s["max_range"]), float(b["max_range"]), "%.0f m", true],
			["Damage drop-off", (1.0 - fs / maxf(ps, 0.01)) * 100.0, (1.0 - fb / maxf(pb, 0.01)) * 100.0, "%.0f%%", false],
		]],
		["TIME TO KILL  (body, every pellet hits)", [
			["TTK close vs Medium", _ttk_ms(ps, mhp, float(s["rpm"])), _ttk_ms(pb, mhp, float(b["rpm"])), "%.0f ms", false],
			["TTK far vs Medium", _ttk_ms(fs, mhp, float(s["rpm"])), _ttk_ms(fb, mhp, float(b["rpm"])), "%.0f ms", false],
			["Shots to kill Light (80)", float(_stk(ps, 80.0)), float(_stk(pb, 80.0)), "%.0f", false],
			["Shots to kill Medium (110)", float(_stk(ps, 110.0)), float(_stk(pb, 110.0)), "%.0f", false],
			["Shots to kill Heavy (170)", float(_stk(ps, 170.0)), float(_stk(pb, 170.0)), "%.0f", false],
			["Headshots to kill Medium", float(_stk(ps * float(s["headshot"]), mhp)), float(_stk(pb * float(b["headshot"]), mhp)), "%.0f", false],
		]],
		["FIRE & AMMO", [
			["Fire rate", float(s["rpm"]), float(b["rpm"]), "%.0f rpm", true],
			["Magazine", float(s["mag"]), float(b["mag"]), "%.0f", true],
			["Spare rounds", float(s["mag"] * s["reserve"]), float(b["mag"] * b["reserve"]), "%.0f", true],
			["Reload time", float(s["reload"]), float(b["reload"]), "%.2f s", false],
			["Mag dump time", float(s["mag"]) * 60.0 / float(s["rpm"]), float(b["mag"]) * 60.0 / float(b["rpm"]), "%.2f s", true],
		]],
		["ACCURACY", [
			["Hip-fire spread", float(s["hip_spread"]), float(b["hip_spread"]), "%.2f deg", false],
			["ADS spread", float(s["ads_spread"]), float(b["ads_spread"]), "%.2f deg", false],
			["Vertical recoil", float(s["recoil_v"]), float(b["recoil_v"]), "%.2f deg", false],
			["Horizontal recoil", float(s["recoil_h"]), float(b["recoil_h"]), "%.2f deg", false],
			["Aim assist", float(s["assist"]) * 100.0, float(b["assist"]) * 100.0, "%.0f%%", true],
			["Zoom", float(s["zoom"]), float(b["zoom"]), "%.1fx", true],
		]],
		["HANDLING  (%s armor)" % str(arm["name"]), [
			["ADS time", float(s["ads_time"]) * 1000.0, float(b["ads_time"]) * 1000.0, "%.0f ms", false],
			["Sprint-to-fire", float(s["sprint_fire"]) * 1000.0, float(b["sprint_fire"]) * 1000.0, "%.0f ms", false],
			["Weapon swap", float(s["swap"]) * 1000.0, float(b["swap"]) * 1000.0, "%.0f ms", false],
			["Move speed", 5.2 * float(s["move"]) * float(arm["speed"]), 5.2 * float(b["move"]) * float(arm["speed"]), "%.2f m/s", true],
			["Sprint speed", 5.2 * float(s["move"]) * float(arm["speed"]) * float(arm["sprint"]), 5.2 * float(b["move"]) * float(arm["speed"]) * float(arm["sprint"]), "%.2f m/s", true],
			["ADS move speed", 3.12 * float(s["move"]) * float(arm["speed"]), 3.12 * float(b["move"]) * float(arm["speed"]), "%.2f m/s", true],
		]],
	]
	for sec: Array in sections:
		var sp := Control.new()
		sp.custom_minimum_size = Vector2(0, 6)
		list.add_child(sp)
		_lbl(list, str(sec[0]), 19, ACCENT)
		for r: Array in sec[1]:
			_adv_row(list, str(r[0]), float(r[1]), float(r[2]), str(r[3]), bool(r[4]))
	var sp2 := Control.new()
	sp2.custom_minimum_size = Vector2(0, 6)
	list.add_child(sp2)
	_lbl(list, "OTHER", 19, ACCENT)
	var flags: Array = ["Fire mode: %s" % ("Full auto" if bool(s["auto"]) else "Semi / bolt")]
	if bool(s["suppressed"]):
		flags.append("Suppressed" + (" (integral)" if bool(s["integral"]) else ""))
	if bool(s["rangefinder"]):
		flags.append("Rangefinder")
	flags.append("Mods %d / %d" % [Game.att_count(gid), Game.att_limit()])
	_lbl(list, "   ".join(PackedStringArray(flags)), 18, Color(0.85, 0.87, 0.9))


func _adv_row(parent: Node, label: String, cur: float, base: float, fmt: String, higher_better: bool) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var nl := _lbl(row, label, 18, Color(0.86, 0.88, 0.9))
	nl.custom_minimum_size = Vector2(270, 0)
	var bl := _lbl(row, fmt % base, 18, Color(0.6, 0.62, 0.66))
	bl.custom_minimum_size = Vector2(120, 0)
	var col := Color(0.9, 0.9, 0.92)
	var diff := cur - base
	var rel := diff / maxf(absf(base), 0.0001)
	if absf(rel) > 0.004:
		col = GOOD if (diff > 0.0) == higher_better else BAD
	var cl := _lbl(row, fmt % cur, 18, col)
	cl.custom_minimum_size = Vector2(120, 0)
	var dt := ""
	if absf(rel) > 0.004 and absf(base) > 0.0001:
		dt = "%s%d%%" % ["+" if diff > 0.0 else "-", int(roundf(absf(rel) * 100.0))]
	var dl := _lbl(row, dt, 16, col)
	dl.custom_minimum_size = Vector2(80, 0)


func _f_dmg(s: Dictionary) -> float:
	return float(s["damage"]) * float(s["pellets"]) / 120.0


# ------------------------------------------------------------------ armory / progression
func show_armory() -> void:
	current = "armory"
	_clear()
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 12)
	content.add_child(outer)
	_lbl(outer, "ARMORY  &  PROGRESS", 56, Color(1, 1, 1))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 30)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(h)

	var sc1 := ScrollContainer.new()
	sc1.custom_minimum_size = Vector2(820, 0)
	sc1.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc1.follow_focus = true
	sc1.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	h.add_child(sc1)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 6)
	sc1.add_child(left)
	_rank_card(left)
	_lbl(left, "RANK UNLOCKS", 28, ACCENT)
	var lv := Game.player_level()
	var first: Button = null
	for r: int in range(1, Game.MAX_PLAYER_LEVEL + 1):
		var items: Array = []
		for id in Game.weapon_order:
			if int(Game.weapons[id]["unlock"]) == r:
				items.append(str(Game.weapons[id]["name"]))
		if r == 12:
			items.append("Second frag grenade")
		if items.is_empty():
			continue
		var b := _btn(left, "%s Rank %-3d %s" % ["[x]" if lv >= r else "[  ]", r, ", ".join(PackedStringArray(items))], func() -> void: pass, 780.0, 50.0)
		b.modulate = Color.WHITE if lv >= r else Color(0.6, 0.6, 0.62)
		if first == null:
			first = b
	var stt: Dictionary = Game.save["stats"]
	_lbl(left, "CAREER", 28, ACCENT)
	var deaths := maxi(1, int(stt["deaths"]))
	_btn(left, "Matches %d   Wins %d   Win rate %d%%" % [int(stt["matches"]), int(stt["wins"]), int(100.0 * float(stt["wins"]) / maxf(1.0, float(stt["matches"])))], func() -> void: pass, 780.0, 50.0)
	_btn(left, "Kills %d   Deaths %d   K/D %.2f" % [int(stt["kills"]), int(stt["deaths"]), float(stt["kills"]) / float(deaths)], func() -> void: pass, 780.0, 50.0)
	_btn(left, "Headshots %d   Best match %d kills" % [int(stt["headshots"]), int(stt["best_kills"])], func() -> void: pass, 780.0, 50.0)

	var sc2 := ScrollContainer.new()
	sc2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc2.follow_focus = true
	sc2.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	h.add_child(sc2)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 6)
	sc2.add_child(right)
	_lbl(right, "GUN MASTERY  (max level %d)" % Game.MAX_GUN_LEVEL, 28, ACCENT)
	for id in Game.weapon_order:
		var gid := str(id)
		var info := Game.level_info(Game.gun_total_xp(gid), true)
		var gl := int(info[0])
		var nxt := ""
		for aid in Game.attachments.keys():
			var a: Dictionary = Game.attachments[aid]
			if int(a["unlock"]) == gl + 1 and Game.att_allowed(gid, str(aid)):
				nxt = str(a["name"])
				break
		var locked := not Game.is_weapon_unlocked(gid)
		var txt := "%-18s Lv %2d  Chal %d/%d  %s" % [Game.weapons[gid]["name"], gl, Game.challenges_done(gid), Game.challenges.size(), ("next: " + nxt) if nxt != "" else ("MASTERED" if gl >= Game.MAX_GUN_LEVEL else "")]
		if locked:
			txt = "%-18s LOCKED (Rank %d)" % [Game.weapons[gid]["name"], int(Game.weapons[gid]["unlock"])]
		var b := _btn(right, txt, func() -> void: pass, 780.0, 50.0)
		if locked:
			b.modulate = Color(0.6, 0.6, 0.62)
		_bar(right, 1.0 if gl >= Game.MAX_GUN_LEVEL else float(info[1]) / maxf(1.0, float(info[2])), ACCENT, 780.0, 6.0)
	_focus_first(first)


# ------------------------------------------------------------------ settings
func show_settings() -> void:
	current = "settings"
	reset_armed = false
	_clear()
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	content.add_child(outer)
	_lbl(outer, "SETTINGS", 56, Color(1, 1, 1))
	_lbl(outer, "Sliders: left/right to adjust.   B: back (saves)", 22, Color(0.7, 0.72, 0.76))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 30)
	grid.add_theme_constant_override("v_separation", 10)
	outer.add_child(grid)
	var first := _toggle_row(grid, "Difficulty", func() -> String: return Game.DIFF_NAMES[int(Game.setting("difficulty"))],
		func() -> void: Game.set_setting("difficulty", (int(Game.setting("difficulty")) + 1) % 4))
	_slider_row(grid, "Look sensitivity", "sens", 0.3, 2.5, 0.05)
	_slider_row(grid, "Field of view", "fov", 65.0, 100.0, 1.0)
	_toggle_row(grid, "Invert look Y", func() -> String: return "On" if bool(Game.setting("invert_y")) else "Off",
		func() -> void: Game.set_setting("invert_y", not bool(Game.setting("invert_y"))))
	_toggle_row(grid, "Aim assist", func() -> String: return "On" if bool(Game.setting("aim_assist")) else "Off",
		func() -> void: Game.set_setting("aim_assist", not bool(Game.setting("aim_assist"))))
	_slider_row(grid, "Aim assist strength", "assist_strength", 0.1, 1.0, 0.05)
	_toggle_row(grid, "Fire / aim buttons", func() -> String: return "R1 / L1 (bumpers)" if bool(Game.setting("bumper_fire")) else "R2 / L2 (triggers)",
		func() -> void: Game.set_setting("bumper_fire", not bool(Game.setting("bumper_fire"))))
	_toggle_row(grid, "Shadows", func() -> String: return "On" if bool(Game.setting("shadows")) else "Off",
		func() -> void: Game.set_setting("shadows", not bool(Game.setting("shadows"))))
	_slider_row(grid, "Render scale", "render_scale", 0.5, 1.0, 0.05)
	_slider_row(grid, "Volume", "volume", 0.0, 1.0, 0.05)
	_toggle_row(grid, "Reset all progress", func() -> String: return "Press again to confirm" if reset_armed else "Reset", _reset_progress)
	_focus_first(first)


func _toggle_row(grid: GridContainer, title: String, getter: Callable, action: Callable) -> Button:
	var l := _lbl(grid, title, 28)
	l.custom_minimum_size = Vector2(380, 60)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var b := Button.new()
	b.custom_minimum_size = Vector2(520, 60)
	b.text = str(getter.call())
	b.pressed.connect(_on_toggle.bind(b, getter, action))
	b.focus_entered.connect(func() -> void: Game.sfx("ui_move", -10.0))
	grid.add_child(b)
	return b


func _slider_row(grid: GridContainer, title: String, key: String, lo: float, hi: float, step: float) -> void:
	var l := _lbl(grid, title, 28)
	l.custom_minimum_size = Vector2(380, 60)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	grid.add_child(h)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = float(Game.setting(key))
	s.custom_minimum_size = Vector2(400, 60)
	s.focus_mode = Control.FOCUS_ALL
	h.add_child(s)
	var vl := _lbl(h, _fmt(key, s.value), 26)
	s.value_changed.connect(_on_slider.bind(key, vl))


func _on_toggle(b: Button, getter: Callable, action: Callable) -> void:
	action.call()
	b.text = str(getter.call())
	Game.sfx("ui_select", -4.0)


func _on_slider(v: float, key: String, vl: Label) -> void:
	Game.set_setting(key, v)
	vl.text = _fmt(key, v)


func _reset_progress() -> void:
	if reset_armed:
		var keep: Dictionary = Game.save["settings"].duplicate(true)
		Game.save = Game.default_save()
		Game.save["settings"] = keep
		Game.save_game()
		reset_armed = false
		Game.sfx("explosion", -8.0)
	else:
		reset_armed = true


func _rescan() -> void:
	Game.reload_pack()
	Game.sfx("ui_select")
	show_pack()


func _fmt(key: String, v: float) -> String:
	if key == "fov":
		return "%d" % int(v)
	if key == "volume" or key == "render_scale" or key == "assist_strength":
		return "%d%%" % int(roundf(v * 100.0))
	return "%.2f" % v


# ------------------------------------------------------------------ data pack
func show_pack() -> void:
	current = "pack"
	_clear()
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 14)
	content.add_child(outer)
	_lbl(outer, "DATA PACK", 56, Color(1, 1, 1))
	var v := _panel(outer)
	var st := _lbl(v, Game.pack_info, 26, GOOD if Game.pack_path != "" else BAD)
	st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	st.custom_minimum_size = Vector2(1500, 0)
	var how := _lbl(v, "Copy the FutureFront folder from the data pack zip to the root of your internal storage, so this file exists:\n   /storage/emulated/0/FutureFront/datapack.json\nThen press GRANT FILE ACCESS, turn on 'Allow access to manage all files' for Future Front, come back and press RESCAN.\nYou can replace any texture or sound in the pack with your own file of the same name (PNG / WAV 16-bit / OGG), and edit data/game_data.json to tune guns and attachments.", 22, Color(0.8, 0.82, 0.86))
	how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	how.custom_minimum_size = Vector2(1500, 0)
	var r := _btn(outer, "RESCAN", _rescan)
	_btn(outer, "GRANT FILE ACCESS", func() -> void: Game.request_file_access())
	_btn(outer, "BACK", show_main)
	_focus_first(r)


# ------------------------------------------------------------------ results
func show_results(summary: Dictionary) -> void:
	current = "results"
	_clear()
	var r: Dictionary = summary["result"]
	var outcome := str(r["outcome"])
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 40)
	content.add_child(h)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 10)
	left.custom_minimum_size = Vector2(860, 0)
	h.add_child(left)
	var title := "VICTORY" if outcome == "win" else ("DRAW" if outcome == "draw" else "DEFEAT")
	_lbl(left, title, 96, Color(0.5, 0.8, 1.0) if outcome == "win" else (Color(0.9, 0.9, 0.9) if outcome == "draw" else BAD))
	var alive: Array = r.get("alive", [0, 0])
	_lbl(left, "Blue %d alive  -  Red %d alive      Match time %d:%02d" % [int(alive[0]), int(alive[1]), int(float(r["time"])) / 60, int(float(r["time"])) % 60], 24, Color(0.75, 0.76, 0.8))
	var v := _panel(left)
	_lbl(v, "Kills %d    Headshots %d    Assists %d" % [int(r["kills"]), int(r["headshots"]), int(r["assists"])], 28)
	_lbl(v, "Damage %d    Accuracy %d%%    Survived %d:%02d" % [int(float(r["damage"])), int(float(r["accuracy"]) * 100.0), int(float(r["survived"])) / 60, int(float(r["survived"])) % 60], 28)
	if bool(r["alive_end"]):
		_lbl(v, "You survived the battle.", 24, GOOD)
	elif str(r.get("killed_by", "")) != "":
		_lbl(v, "Killed by %s" % r["killed_by"], 24, BAD)
	var xv := _panel(left)
	_lbl(xv, "XP EARNED", 28, ACCENT)
	for line in summary["lines"]:
		var row := HBoxContainer.new()
		xv.add_child(row)
		var a := _lbl(row, str(line[0]), 24)
		a.custom_minimum_size = Vector2(560, 0)
		_lbl(row, "+%d" % int(line[1]), 24, GOOD)
	_lbl(xv, "TOTAL   +%d XP" % int(summary["total"]), 30, Color(1, 1, 1))
	var cr_line := "CREDITS  +" + _cr(int(summary.get("credits", 0)))
	if int(summary.get("gun_levelups", 0)) > 0:
		cr_line += "   (includes gun level-up bonuses)"
	_lbl(xv, cr_line, 26, GOOD)
	_lbl(xv, "Balance  " + _cr(Game.credits()), 22, Color(0.75, 0.76, 0.8))
	var cl: Array = summary.get("chal_lines", [])
	if cl.size() > 0:
		var cv := _panel(left)
		_lbl(cv, "WEAPON CHALLENGES", 24, Color(0.6, 0.8, 0.95))
		for line in cl:
			_lbl(cv, str(line), 21, Color(1.0, 0.85, 0.35) if str(line).begins_with("CHALLENGE COMPLETE") else Color(0.85, 0.86, 0.9))
	var top: Array = r.get("top", [])
	if top.size() > 0:
		var tv := _panel(left)
		_lbl(tv, "TOP SOLDIERS", 24, ACCENT)
		var names: Array = []
		for t in top:
			names.append("%s (%s) %d" % [t["name"], "Blue" if int(t["team"]) == 0 else "Red", int(t["kills"])])
		var tl := _lbl(tv, "   ".join(PackedStringArray(names)), 22)
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tl.custom_minimum_size = Vector2(820, 0)

	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 10)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(right)
	var old: Array = summary["old"]
	var nw: Array = summary["new"]
	var rv := _panel(right)
	var ranked_up := int(nw[0]) > int(old[0])
	_lbl(rv, ("RANK UP!   %d  ->  %d" % [int(old[0]), int(nw[0])]) if ranked_up else "RANK %d" % int(nw[0]), 34, ACCENT)
	_lbl(rv, Game.rank_title(int(nw[0])), 24)
	if int(nw[2]) > 0:
		_bar(rv, float(nw[1]) / float(nw[2]), ACCENT, 760.0)
		_lbl(rv, "%d / %d XP" % [int(nw[1]), int(nw[2])], 20, Color(0.75, 0.76, 0.8))
	for u in summary["unlocks"]:
		_lbl(rv, "UNLOCKED  " + str(u), 26, Color(1.0, 0.85, 0.35))
	for g in summary["guns"]:
		var gv := _panel(right)
		var go: Array = g["old"]
		var gn: Array = g["new"]
		var up := int(gn[0]) > int(go[0])
		_lbl(gv, "%s   +%d XP   %s" % [g["name"], int(g["xp"]), ("Lv %d -> %d" % [int(go[0]), int(gn[0])]) if up else "Lv %d" % int(gn[0])], 26, Color(1, 1, 1) if not up else ACCENT)
		_bar(gv, 1.0 if int(gn[2]) == 0 else float(gn[1]) / float(gn[2]), ACCENT, 760.0, 10.0)
		for u in g["unlocks"]:
			_lbl(gv, "Unlocked to buy: " + str(u), 22, Color(1.0, 0.85, 0.35))
	var cont := _btn(right, "CONTINUE", show_main)
	_focus_first(cont)
	if ranked_up:
		Game.sfx("levelup")
