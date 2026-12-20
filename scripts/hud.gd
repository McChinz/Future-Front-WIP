extends CanvasLayer
## In-match HUD, scoreboard and pause menu.

var match_ref = null
var spectating: String = ""
var shake: float = 0.0

var root: Control
var overlay: Control
var minimap: Control
var team_lbl: Label
var timer_lbl: Label
var blue_bar: ColorRect
var red_bar: ColorRect
var ammo_lbl: Label
var reserve_lbl: Label
var weapon_lbl: Label
var nade_lbl: Label
var hp_bar: ColorRect
var hp_back: ColorRect
var fuel_bar: ColorRect
var fuel_back: ColorRect
var vignette: ColorRect
var killfeed: VBoxContainer
var popups: VBoxContainer
var center_msg: Label
var center_sub: Label
var spec_lbl: Label
var hint_lbl: Label
var score_panel: PanelContainer
var score_lbl: Label
var pause_panel: PanelContainer
var resume_btn: Button

var hit_t: float = 0.0
var hit_head: bool = false
var kill_t: float = 0.0
var dmg_marks: Array = []
var feed_items: Array = []
var popup_items: Array = []
var start_hint_t: float = 9.0
var dead: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 5
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var th := Theme.new()
	th.default_font_size = 28
	root.theme = th
	add_child(root)

	vignette = ColorRect.new()
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.color = Color(0.6, 0.0, 0.0, 0.0)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(vignette)

	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.draw.connect(_draw_overlay)
	root.add_child(overlay)

	# --- top centre team status
	var top := Control.new()
	_place(top, Control.PRESET_CENTER_TOP, Vector2(-330, 18), Vector2(660, 70))
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)
	var tb := ColorRect.new()
	tb.color = Color(0, 0, 0, 0.45)
	tb.size = Vector2(660, 70)
	top.add_child(tb)
	blue_bar = ColorRect.new()
	blue_bar.color = Color(0.3, 0.55, 1.0, 0.9)
	blue_bar.position = Vector2(10, 56)
	blue_bar.size = Vector2(250, 8)
	top.add_child(blue_bar)
	red_bar = ColorRect.new()
	red_bar.color = Color(1.0, 0.35, 0.28, 0.9)
	red_bar.position = Vector2(400, 56)
	red_bar.size = Vector2(250, 8)
	top.add_child(red_bar)
	team_lbl = _label(top, "", 34, HORIZONTAL_ALIGNMENT_CENTER)
	team_lbl.position = Vector2(0, 6)
	team_lbl.size = Vector2(660, 44)
	timer_lbl = _label(top, "10:00", 26, HORIZONTAL_ALIGNMENT_CENTER)
	timer_lbl.position = Vector2(260, 46)
	timer_lbl.size = Vector2(140, 26)

	# --- minimap
	minimap = Control.new()
	minimap.position = Vector2(24, 24)
	minimap.size = Vector2(300, 300)
	minimap.clip_contents = true
	minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	minimap.draw.connect(_draw_minimap)
	root.add_child(minimap)

	# --- bottom left health
	hp_back = ColorRect.new()
	hp_back.color = Color(0, 0, 0, 0.5)
	_place(hp_back, Control.PRESET_BOTTOM_LEFT, Vector2(30, -70), Vector2(380, 22))
	root.add_child(hp_back)
	hp_bar = ColorRect.new()
	hp_bar.color = Color(0.9, 0.92, 0.95)
	hp_bar.position = Vector2(3, 3)
	hp_bar.size = Vector2(374, 16)
	hp_back.add_child(hp_bar)
	var hp_t := _label(hp_back, "HEALTH", 20, HORIZONTAL_ALIGNMENT_LEFT)
	hp_t.position = Vector2(0, -30)
	fuel_back = ColorRect.new()
	fuel_back.color = Color(0, 0, 0, 0.5)
	_place(fuel_back, Control.PRESET_BOTTOM_LEFT, Vector2(30, -40), Vector2(380, 12))
	root.add_child(fuel_back)
	fuel_bar = ColorRect.new()
	fuel_bar.color = Color(0.45, 0.78, 1.0)
	fuel_bar.position = Vector2(2, 2)
	fuel_bar.size = Vector2(376, 8)
	fuel_back.add_child(fuel_bar)

	# --- bottom right weapon
	var wbox := Control.new()
	_place(wbox, Control.PRESET_BOTTOM_RIGHT, Vector2(-460, -170), Vector2(430, 150))
	wbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(wbox)
	weapon_lbl = _label(wbox, "", 26, HORIZONTAL_ALIGNMENT_RIGHT)
	weapon_lbl.size = Vector2(430, 30)
	ammo_lbl = _label(wbox, "30", 72, HORIZONTAL_ALIGNMENT_RIGHT)
	ammo_lbl.position = Vector2(0, 26)
	ammo_lbl.size = Vector2(300, 80)
	reserve_lbl = _label(wbox, "/ 120", 34, HORIZONTAL_ALIGNMENT_LEFT)
	reserve_lbl.position = Vector2(310, 60)
	reserve_lbl.size = Vector2(120, 40)
	nade_lbl = _label(wbox, "", 22, HORIZONTAL_ALIGNMENT_RIGHT)
	nade_lbl.position = Vector2(0, 112)
	nade_lbl.size = Vector2(430, 30)

	# --- killfeed
	killfeed = VBoxContainer.new()
	_place(killfeed, Control.PRESET_TOP_RIGHT, Vector2(-760, 24), Vector2(736, 300))
	killfeed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(killfeed)

	# --- popups under crosshair
	popups = VBoxContainer.new()
	_place(popups, Control.PRESET_CENTER, Vector2(-300, 90), Vector2(600, 200))
	popups.alignment = BoxContainer.ALIGNMENT_BEGIN
	popups.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(popups)

	center_msg = _label(root, "", 84, HORIZONTAL_ALIGNMENT_CENTER)
	_place(center_msg, Control.PRESET_CENTER, Vector2(-700, -260), Vector2(1400, 110))
	center_sub = _label(root, "", 32, HORIZONTAL_ALIGNMENT_CENTER)
	_place(center_sub, Control.PRESET_CENTER, Vector2(-700, -150), Vector2(1400, 90))
	spec_lbl = _label(root, "", 30, HORIZONTAL_ALIGNMENT_CENTER)
	_place(spec_lbl, Control.PRESET_CENTER_BOTTOM, Vector2(-700, -150), Vector2(1400, 40))
	hint_lbl = _label(root, "", 24, HORIZONTAL_ALIGNMENT_CENTER)
	_place(hint_lbl, Control.PRESET_CENTER_BOTTOM, Vector2(-800, -100), Vector2(1600, 40))
	hint_lbl.add_theme_font_size_override("font_size", 22)
	hint_lbl.text = "100 v 100  -  ONE LIFE.   R2 fire  L2 aim  R1 frag  X reload  Y swap  L3 sprint  B crouch  A+A jetpack (hold to fly)  run along walls to wall-run"

	# --- scoreboard
	score_panel = PanelContainer.new()
	_place(score_panel, Control.PRESET_CENTER, Vector2(-420, -330), Vector2(840, 660))
	score_panel.visible = false
	root.add_child(score_panel)
	score_lbl = _label(score_panel, "", 26, HORIZONTAL_ALIGNMENT_LEFT)

	# --- pause menu
	pause_panel = PanelContainer.new()
	_place(pause_panel, Control.PRESET_CENTER, Vector2(-260, -170), Vector2(520, 340))
	pause_panel.visible = false
	root.add_child(pause_panel)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 18)
	pause_panel.add_child(pv)
	_label(pv, "PAUSED", 44, HORIZONTAL_ALIGNMENT_CENTER)
	resume_btn = Button.new()
	resume_btn.text = "Resume"
	resume_btn.custom_minimum_size = Vector2(440, 70)
	resume_btn.pressed.connect(_resume)
	pv.add_child(resume_btn)
	var quit_btn := Button.new()
	quit_btn.text = "Leave Match (counts as a loss)"
	quit_btn.custom_minimum_size = Vector2(440, 70)
	quit_btn.pressed.connect(_quit)
	pv.add_child(quit_btn)


func _place(c: Control, preset: Control.LayoutPreset, ofs: Vector2, sz: Vector2) -> void:
	c.set_anchors_preset(preset)
	c.offset_left = ofs.x
	c.offset_top = ofs.y
	c.offset_right = ofs.x + sz.x
	c.offset_bottom = ofs.y + sz.y


func _label(parent: Node, txt: String, fsize: int, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.text = txt
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", maxi(4, fsize / 7))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


# ------------------------------------------------------------------ events from match
func hitmarker(head: bool) -> void:
	hit_t = 0.18
	hit_head = head


func on_kill(head: bool) -> void:
	kill_t = 0.35
	popup("+%d  %s" % [125 if head else 100, "HEADSHOT KILL" if head else "KILL"], Color(1.0, 0.85, 0.3) if head else Color.WHITE)


func popup(txt: String, col: Color) -> void:
	var l := _label(popups, txt, 30, HORIZONTAL_ALIGNMENT_CENTER)
	l.modulate = col
	popup_items.append({"node": l, "t": 1.6})
	if popup_items.size() > 4:
		var old: Dictionary = popup_items.pop_front()
		var n: Label = old["node"]
		n.queue_free()


func add_killfeed(kname: String, kteam: int, wname: String, vname: String, vteam: int, head: bool) -> void:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_OFF
	r.custom_minimum_size = Vector2(736, 34)
	r.add_theme_font_size_override("normal_font_size", 24)
	r.add_theme_constant_override("outline_size", 4)
	r.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var kc := "#7fb0ff" if kteam == 0 else "#ff7a66"
	var vc := "#7fb0ff" if vteam == 0 else "#ff7a66"
	var hs := "  [color=#ffd24a](HS)[/color]" if head else ""
	r.text = "[right][color=%s]%s[/color]  [color=#cfcfcf][lb]%s[rb][/color]  [color=%s]%s[/color]%s[/right]" % [kc, kname, wname, vc, vname, hs]
	killfeed.add_child(r)
	feed_items.append({"node": r, "t": 6.0})
	if feed_items.size() > 7:
		var old: Dictionary = feed_items.pop_front()
		var n: Node = old["node"]
		n.queue_free()


func damage_from(src: Vector3) -> void:
	dmg_marks.append({"src": src, "t": 1.2})
	if dmg_marks.size() > 6:
		dmg_marks.pop_front()


func on_player_died(killer: String, weapon: String) -> void:
	dead = true
	center_msg.text = "ELIMINATED"
	center_msg.modulate = Color(1.0, 0.4, 0.35)
	center_sub.text = "by %s  -  %s\nYour team fights on. Spectating..." % [killer, weapon]
	hint_lbl.text = "L1 / R1 switch teammate     Y fast-forward x4     START menu"
	start_hint_t = 99999.0


func show_end(outcome: String) -> void:
	var a := int(match_ref.alive_count[0])
	var r := int(match_ref.alive_count[1])
	if outcome == "win":
		center_msg.text = "VICTORY"
		center_msg.modulate = Color(0.5, 0.8, 1.0)
	elif outcome == "loss":
		center_msg.text = "DEFEAT"
		center_msg.modulate = Color(1.0, 0.4, 0.35)
	else:
		center_msg.text = "DRAW"
		center_msg.modulate = Color(0.9, 0.9, 0.9)
	center_sub.text = "Blue %d alive   -   Red %d alive" % [a, r]
	hint_lbl.text = ""


# ------------------------------------------------------------------ pause
func _resume() -> void:
	pause_panel.visible = false
	get_tree().paused = false
	var p: PlayerController = match_ref.player
	if p.alive and OS.get_name() != "Android":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _quit() -> void:
	pause_panel.visible = false
	get_tree().paused = false
	match_ref.quit_match()


# ------------------------------------------------------------------ frame update
func _process(dt: float) -> void:
	if match_ref == null:
		return
	var m = match_ref
	var p: PlayerController = m.player
	if Input.is_action_just_pressed("pause") and not bool(m.ended):
		if pause_panel.visible:
			_resume()
		else:
			pause_panel.visible = true
			get_tree().paused = true
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			resume_btn.grab_focus()
	elif pause_panel.visible and Input.is_action_just_pressed("ui_cancel"):
		_resume()
	if get_tree().paused:
		return

	var a := int(m.alive_count[0])
	var r := int(m.alive_count[1])
	team_lbl.text = "BLUE  %d          %d  RED" % [a, r]
	var ts := float(m.TEAM_SIZE)
	blue_bar.size.x = 250.0 * a / ts
	red_bar.size.x = 250.0 * r / ts
	red_bar.position.x = 400.0 + 250.0 - red_bar.size.x
	var tl := maxf(0.0, float(m.time_left))
	timer_lbl.text = "%d:%02d" % [int(tl) / 60, int(tl) % 60]

	if p.alive:
		var st := p.cur_stats()
		weapon_lbl.text = str(st["name"])
		ammo_lbl.text = str(p.ammo[p.cur])
		ammo_lbl.modulate = Color(1, 0.4, 0.3) if int(p.ammo[p.cur]) <= int(st["mag"]) / 4 else Color.WHITE
		reserve_lbl.text = "/ %d" % int(p.reserve[p.cur])
		nade_lbl.text = ("FRAG x%d" % p.grenades) + ("     RELOADING" if p.reload_t > 0.0 else "")
		hp_bar.size.x = 374.0 * p.hp / 100.0
		hp_bar.color = Color(0.9, 0.92, 0.95) if p.hp > 35.0 else Color(1.0, 0.3, 0.25)
		vignette.color.a = clampf((60.0 - p.hp) / 60.0, 0.0, 1.0) * 0.35
		fuel_bar.size.x = 376.0 * p.fuel / 100.0
		fuel_bar.color = Color(0.45, 0.78, 1.0) if p.fuel >= 20.0 else Color(0.5, 0.5, 0.55)
	else:
		weapon_lbl.text = ""
		ammo_lbl.text = ""
		reserve_lbl.text = ""
		nade_lbl.text = ""
		hp_bar.size.x = 0.0
		vignette.color.a = 0.0
		spec_lbl.text = ("SPECTATING  " + spectating) if spectating != "" else "No teammates left - overview"

	start_hint_t -= dt
	if start_hint_t < 0.0 and not dead and not bool(m.ended):
		hint_lbl.text = ""

	hit_t -= dt
	kill_t -= dt
	for i: int in range(dmg_marks.size() - 1, -1, -1):
		dmg_marks[i]["t"] = float(dmg_marks[i]["t"]) - dt
		if float(dmg_marks[i]["t"]) <= 0.0:
			dmg_marks.remove_at(i)
	for i: int in range(feed_items.size() - 1, -1, -1):
		feed_items[i]["t"] = float(feed_items[i]["t"]) - dt
		if float(feed_items[i]["t"]) <= 0.0:
			var n: Node = feed_items[i]["node"]
			n.queue_free()
			feed_items.remove_at(i)
	for i: int in range(popup_items.size() - 1, -1, -1):
		var it: Dictionary = popup_items[i]
		it["t"] = float(it["t"]) - dt
		var n: Label = it["node"]
		n.modulate.a = clampf(float(it["t"]) / 0.5, 0.0, 1.0)
		if float(it["t"]) <= 0.0:
			n.queue_free()
			popup_items.remove_at(i)

	score_panel.visible = Input.is_action_pressed("scoreboard")
	if score_panel.visible:
		score_lbl.text = _score_text()

	var cam := get_viewport().get_camera_3d()
	if cam != null:
		if shake > 0.0:
			shake = maxf(0.0, shake - dt * 1.5)
			cam.h_offset = randf_range(-1.0, 1.0) * shake * 0.12
			cam.v_offset = randf_range(-1.0, 1.0) * shake * 0.12
		else:
			cam.h_offset = 0.0
			cam.v_offset = 0.0
	overlay.queue_redraw()
	minimap.queue_redraw()


func _score_text() -> String:
	var m = match_ref
	var lines: Array = []
	lines.append("BLUE %d alive        RED %d alive        %s" % [int(m.alive_count[0]), int(m.alive_count[1]), timer_lbl.text])
	lines.append("")
	lines.append("YOU  -  %d kills   %d headshots   %d assists" % [int(m.stats["kills"]), int(m.stats["headshots"]), int(m.stats["assists"])])
	lines.append("")
	for t: int in 2:
		var list: Array = m.teams[t].duplicate()
		list.sort_custom(func(x: Bot, y: Bot) -> bool: return x.kills > y.kills)
		var tname: String = "BLUE" if t == 0 else "RED"
		lines.append(tname + " TOP")
		for i: int in mini(5, list.size()):
			var b: Bot = list[i]
			lines.append("   %-12s %2d kills   %s" % [b.callsign, b.kills, "" if b.alive else "(dead)"])
		lines.append("")
	return "\n".join(PackedStringArray(lines))


# ------------------------------------------------------------------ drawing
func _draw_overlay() -> void:
	var m = match_ref
	var p: PlayerController = m.player
	var c := overlay.size * 0.5
	if p.alive:
		var st := p.cur_stats()
		var zoom := float(st["zoom"])
		var optic := str(st["atts"].get("optic", "iron"))
		if zoom >= 2.4 and p.ads_amt > 0.85:
			var r := overlay.size.y * 0.46
			var w := overlay.size.x
			overlay.draw_arc(c, r + w * 0.5, 0.0, TAU, 96, Color.BLACK, w + 4.0)
			overlay.draw_arc(c, r, 0.0, TAU, 96, Color(0, 0, 0, 0.9), 10.0)
			overlay.draw_line(c - Vector2(r, 0), c - Vector2(14, 0), Color.BLACK, 2.0)
			overlay.draw_line(c + Vector2(14, 0), c + Vector2(r, 0), Color.BLACK, 2.0)
			overlay.draw_line(c - Vector2(0, r), c - Vector2(0, 14), Color.BLACK, 2.0)
			overlay.draw_line(c + Vector2(0, 14), c + Vector2(0, r), Color.BLACK, 2.0)
			overlay.draw_circle(c, 2.5, Color(1.0, 0.15, 0.1))
		elif p.ads_amt > 0.6 and optic in ["reddot", "holo", "kobra", "mro", "prism"]:
			var rc := Color(1.0, 0.15, 0.1)
			if optic == "prism":
				rc = Color(1.0, 0.35, 0.1)
				overlay.draw_line(c + Vector2(-10, 8), c, rc, 2.5)
				overlay.draw_line(c, c + Vector2(10, 8), rc, 2.5)
				overlay.draw_line(c + Vector2(0, 14), c + Vector2(0, 60), Color(0, 0, 0, 0.8), 2.0)
			elif optic == "kobra":
				overlay.draw_line(c + Vector2(-18, 0), c + Vector2(-6, 0), rc, 2.0)
				overlay.draw_line(c + Vector2(6, 0), c + Vector2(18, 0), rc, 2.0)
				overlay.draw_line(c + Vector2(0, 6), c + Vector2(0, 18), rc, 2.0)
				overlay.draw_circle(c, 2.0, rc)
			else:
				overlay.draw_circle(c, 3.5, rc)
			if optic == "holo":
				overlay.draw_arc(c, 18.0, 0.0, TAU, 32, Color(1.0, 0.3, 0.2, 0.9), 2.0)
		elif p.ads_amt < 0.5 and not p.sprinting:
			var spread := lerpf(float(st["hip_spread"]), float(st["ads_spread"]), p.ads_amt) + p.bloom
			if p.moving:
				spread *= 1.35
			var px := tan(deg_to_rad(spread)) * (overlay.size.y * 0.5) / tan(deg_to_rad(p.cam.fov * 0.5))
			var g := 6.0 + px
			var col := Color(1, 1, 1, 0.9)
			for d: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
				overlay.draw_line(c + d * g, c + d * (g + 14.0), Color(0, 0, 0, 0.6), 5.0)
				overlay.draw_line(c + d * g, c + d * (g + 14.0), col, 2.0)
			overlay.draw_circle(c, 2.0, col)
		if hit_t > 0.0:
			var hc := Color(1.0, 0.2, 0.15) if kill_t > 0.0 else (Color(1.0, 0.85, 0.3) if hit_head else Color.WHITE)
			for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				overlay.draw_line(c + d * 9.0, c + d * 22.0, hc, 3.0)
		for dm in dmg_marks:
			var src: Vector3 = dm["src"]
			var rel := src - p.pos
			var wa := atan2(-rel.x, -rel.z)
			var diff := wrapf(wa - p.yaw, -PI, PI)
			var sa := -PI * 0.5 - diff
			var al := clampf(float(dm["t"]), 0.0, 1.0)
			overlay.draw_arc(c, 170.0, sa - 0.3, sa + 0.3, 16, Color(1.0, 0.1, 0.05, 0.85 * al), 12.0)


func _draw_minimap() -> void:
	var m = match_ref
	var p: PlayerController = m.player
	var sz := minimap.size
	var c := sz * 0.5
	minimap.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.05, 0.06, 0.07, 0.6))
	var cam := get_viewport().get_camera_3d()
	var origin := p.pos
	var yaw := p.yaw
	if not p.alive and cam != null:
		origin = cam.global_position
		var f := -cam.global_transform.basis.z
		yaw = atan2(-f.x, -f.z)
	var sc := 1.6
	var right := Vector2(cos(yaw), -sin(yaw))
	var fwd := Vector2(-sin(yaw), -cos(yaw))
	var city = m.city
	var csize: float = city.size
	# streets
	for i: int in int(city.nodes_n):
		var np: Vector3 = city.node_pos(i, i)
		var a1 := _mm(Vector2(np.x, -20.0), origin, right, fwd, c, sc)
		var a2 := _mm(Vector2(np.x, csize + 20.0), origin, right, fwd, c, sc)
		minimap.draw_line(a1, a2, Color(0.35, 0.36, 0.38, 0.8), 14.0 * sc)
		var b1 := _mm(Vector2(-40.0, np.z), origin, right, fwd, c, sc)
		var b2 := _mm(Vector2(csize + 40.0, np.z), origin, right, fwd, c, sc)
		minimap.draw_line(b1, b2, Color(0.35, 0.36, 0.38, 0.8), 14.0 * sc)
	var now := float(m.elapsed)
	for b: Bot in m.all_bots:
		if not b.alive:
			continue
		var vis := b.team == 0 or (now - b.last_fired < 2.0 and not b.suppressed)
		if not vis:
			continue
		var mp := _mm(Vector2(b.pos.x, b.pos.z), origin, right, fwd, c, sc)
		if mp.x < -5 or mp.y < -5 or mp.x > sz.x + 5 or mp.y > sz.y + 5:
			continue
		minimap.draw_circle(mp, 4.5, Color(0.35, 0.65, 1.0) if b.team == 0 else Color(1.0, 0.3, 0.25))
	# player arrow
	var pts := PackedVector2Array([c + Vector2(0, -11), c + Vector2(8, 9), c + Vector2(-8, 9)])
	minimap.draw_colored_polygon(pts, Color.WHITE if p.alive else Color(0.7, 0.7, 0.7))
	minimap.draw_rect(Rect2(Vector2.ZERO, sz), Color(1, 1, 1, 0.25), false, 2.0)


func _mm(world: Vector2, origin: Vector3, right: Vector2, fwd: Vector2, c: Vector2, sc: float) -> Vector2:
	var rel := world - Vector2(origin.x, origin.z)
	return c + Vector2(rel.dot(right), -rel.dot(fwd)) * sc
