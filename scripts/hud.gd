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
var emp_fx: ColorRect
const EMP_SCREEN := """
shader_type canvas_item;
uniform float amt = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	float t = floor(TIME * 24.0);
	float band = step(0.82, h(vec2(floor(UV.y * 40.0), t)));
	float n = h(UV * vec2(320.0, 180.0) + t);
	float edge = smoothstep(0.35, 0.75, length(UV - 0.5));
	vec3 c = mix(vec3(n), vec3(0.3, 0.8, 1.0), 0.5);
	COLOR = vec4(c, amt * (0.05 + band * 0.18 + edge * 0.25) * (0.6 + 0.4 * h(vec2(t, 1.0))));
}
"""
var vignette: ColorRect
var killfeed: VBoxContainer
var popups: VBoxContainer
var center_msg: Label
var oob_fx: ColorRect
var thrust: Control
var dom_strip: Control
var thrust_a := 0.0          # meter opacity: shows while used or refilling, fades when full
var oob_title: Label
var oob_count: Label
var oob_sub: Label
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
var xp_col: VBoxContainer
var xp_items: Array = []           # {holder, main, ghosts, text, t}
const XP_GLYPHS := "#%@&$01<>/\\|=+*_-"
const XP_BLUE := Color(0.35, 0.78, 1.0)
var start_hint_t: float = 9.0
var dead: bool = false


const OOB_SHADER := """
shader_type canvas_item;
uniform float amt = 0.3;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 uv = UV;
	float t = floor(TIME * 18.0);
	float line = step(0.82, h(vec2(floor(uv.y * 140.0), t))) * 0.5;
	float grain = h(floor(uv * vec2(320.0, 180.0)) + t) * 0.35;
	float edge = smoothstep(0.25, 0.75, length(uv - 0.5) * 1.3);
	float a = (edge * 0.55 + grain * 0.35 + line * 0.25) * amt;
	COLOR = vec4(0.75 + grain * 0.3, 0.06, 0.05, a);
}
"""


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

	emp_fx = ColorRect.new()
	emp_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	emp_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var esh := Shader.new()
	esh.code = EMP_SCREEN
	var em := ShaderMaterial.new()
	em.shader = esh
	emp_fx.material = em
	emp_fx.visible = false
	root.add_child(emp_fx)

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
	blue_bar.color = Color(0.2, 0.85, 1.0, 0.9)
	blue_bar.position = Vector2(10, 56)
	blue_bar.size = Vector2(250, 8)
	top.add_child(blue_bar)
	red_bar = ColorRect.new()
	red_bar.color = Color(1.0, 0.22, 0.55, 0.9)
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
	minimap.clip_contents = true
	minimap.draw.connect(_draw_minimap)
	root.add_child(minimap)

	# --- bottom left health
	hp_back = ColorRect.new()
	hp_back.color = Color(0, 0, 0, 0.5)
	_place(hp_back, Control.PRESET_BOTTOM_LEFT, Vector2(30, -70), Vector2(380, 22))
	root.add_child(hp_back)
	hp_bar = ColorRect.new()
	hp_bar.color = Color(0.4, 1.0, 0.85)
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
	# health now lives on the wrist device and thrust on the meter by the crosshair
	hp_back.visible = false
	fuel_back.visible = false
	thrust = Control.new()
	thrust.set_anchors_preset(Control.PRESET_FULL_RECT)
	thrust.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thrust.draw.connect(_draw_thrust)
	root.add_child(thrust)

	# --- bottom right weapon
	var wbox := Control.new()
	_place(wbox, Control.PRESET_BOTTOM_RIGHT, Vector2(-460, -170), Vector2(430, 150))
	wbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(wbox)
	weapon_lbl = _label(wbox, "", 26, HORIZONTAL_ALIGNMENT_RIGHT)
	weapon_lbl.size = Vector2(430, 30)
	# rounds are shown on the gun's holo counter (and inside 4x+ scopes), not on the HUD
	ammo_lbl = _label(wbox, "", 72, HORIZONTAL_ALIGNMENT_RIGHT)
	ammo_lbl.visible = false
	ammo_lbl.position = Vector2(0, 26)
	ammo_lbl.size = Vector2(300, 80)
	reserve_lbl = _label(wbox, "", 34, HORIZONTAL_ALIGNMENT_LEFT)
	reserve_lbl.visible = false
	reserve_lbl.position = Vector2(310, 60)
	reserve_lbl.size = Vector2(120, 40)
	nade_lbl = _label(wbox, "", 22, HORIZONTAL_ALIGNMENT_RIGHT)
	nade_lbl.position = Vector2(0, 112)  # bottom of the box, under the weapon name
	nade_lbl.size = Vector2(430, 30)

	# --- killfeed
	killfeed = VBoxContainer.new()
	_place(killfeed, Control.PRESET_TOP_RIGHT, Vector2(-760, 24), Vector2(736, 300))
	killfeed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(killfeed)

	# --- XP column right of the crosshair (newest entries stack underneath)
	xp_col = VBoxContainer.new()
	_place(xp_col, Control.PRESET_CENTER, Vector2(64, -30), Vector2(380, 320))
	xp_col.alignment = BoxContainer.ALIGNMENT_BEGIN
	xp_col.add_theme_constant_override("separation", 2)
	xp_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(xp_col)
	# --- popups under crosshair
	popups = VBoxContainer.new()
	_place(popups, Control.PRESET_CENTER, Vector2(-300, 90), Vector2(600, 200))
	popups.alignment = BoxContainer.ALIGNMENT_BEGIN
	popups.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(popups)

	# return-to-battle warning: red static over the screen, title and countdown
	oob_fx = ColorRect.new()
	oob_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	oob_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var osm := ShaderMaterial.new()
	var osh := Shader.new()
	osh.code = OOB_SHADER
	osm.shader = osh
	oob_fx.material = osm
	oob_fx.visible = false
	root.add_child(oob_fx)
	oob_title = _label(root, "RETURN TO THE BATTLE", 64, HORIZONTAL_ALIGNMENT_CENTER)
	_place(oob_title, Control.PRESET_CENTER, Vector2(-700, -230), Vector2(1400, 80))
	oob_title.add_theme_color_override("font_color", Color(1.0, 0.32, 0.28))
	oob_count = _label(root, "10", 120, HORIZONTAL_ALIGNMENT_CENTER)
	_place(oob_count, Control.PRESET_CENTER, Vector2(-300, -150), Vector2(600, 140))
	oob_sub = _label(root, "You are leaving the combat zone", 28, HORIZONTAL_ALIGNMENT_CENTER)
	_place(oob_sub, Control.PRESET_CENTER, Vector2(-700, -10), Vector2(1400, 40))
	for c: Control in [oob_title, oob_count, oob_sub]:
		c.visible = false
	center_msg = _label(root, "", 84, HORIZONTAL_ALIGNMENT_CENTER)
	_place(center_msg, Control.PRESET_CENTER, Vector2(-700, -260), Vector2(1400, 110))
	center_sub = _label(root, "", 32, HORIZONTAL_ALIGNMENT_CENTER)
	_place(center_sub, Control.PRESET_CENTER, Vector2(-700, -150), Vector2(1400, 90))
	spec_lbl = _label(root, "", 30, HORIZONTAL_ALIGNMENT_CENTER)
	_place(spec_lbl, Control.PRESET_CENTER_BOTTOM, Vector2(-700, -150), Vector2(1400, 40))
	hint_lbl = _label(root, "", 24, HORIZONTAL_ALIGNMENT_CENTER)
	_place(hint_lbl, Control.PRESET_CENTER_BOTTOM, Vector2(-800, -100), Vector2(1600, 40))
	hint_lbl.add_theme_font_size_override("font_size", 22)
	var ts := int(match_ref.TEAM_SIZE) if match_ref != null else 200
	var mtxt := "WAR  -  ONE LIFE" if match_ref == null or match_ref.dom == null else "DOMINATION  -  TAKE THE FLAGS, FIRST TO 500"
	hint_lbl.text = "%d v %d  -  %s.   R2 fire" % [ts, ts, mtxt] + "  L2 aim  R1 frag  X reload  Y swap  L3 sprint  B crouch  A+A jetpack (hold to fly)  run along walls to wall-run"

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
	xp_popup("+%d  %s" % [125 if head else 100, "HEADSHOT" if head else "KILL"])


## XP gain beside the crosshair: glitches in as scrambled blue glyphs, holds, then tears apart and vanishes.
func xp_popup(txt: String) -> void:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(360, 34)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	xp_col.add_child(holder)
	var ghosts: Array = []
	for gc: Color in [Color(1.0, 0.2, 0.75, 0.55), Color(0.2, 1.0, 1.0, 0.55)]:
		var gl := _label(holder, txt, 26, HORIZONTAL_ALIGNMENT_LEFT)
		gl.modulate = gc
		ghosts.append(gl)
	var main := _label(holder, txt, 26, HORIZONTAL_ALIGNMENT_LEFT)
	main.modulate = XP_BLUE
	xp_items.append({"holder": holder, "main": main, "ghosts": ghosts, "text": txt, "t": 0.0})
	Game.sfx("ui_move", -10.0, 1.6)
	while xp_items.size() > 6:
		var old: Dictionary = xp_items.pop_front()
		(old["holder"] as Node).queue_free()


func _scramble(txt: String, keep: float) -> String:
	var out := ""
	for i: int in txt.length():
		var ch := txt[i]
		if ch == " " or float(i) / float(maxi(txt.length(), 1)) < keep:
			out += ch
		else:
			out += XP_GLYPHS[randi() % XP_GLYPHS.length()]
	return out


func _update_xp(dt: float) -> void:
	for i: int in range(xp_items.size() - 1, -1, -1):
		var it: Dictionary = xp_items[i]
		it["t"] = float(it["t"]) + dt
		var t := float(it["t"])
		var main: Label = it["main"]
		var ghosts: Array = it["ghosts"]
		var txt := str(it["text"])
		var jitter := 0.0
		var split := 0.0
		var a := 1.0
		var shown := txt
		if t < 0.32:                      # glitch in: glyphs resolve left to right
			var k := t / 0.32
			shown = _scramble(txt, k)
			jitter = randf_range(-7.0, 7.0) * (1.0 - k)
			split = 5.0 * (1.0 - k)
			a = 1.0 if randf() > 0.25 * (1.0 - k) else 0.25
		elif t < 1.9:                     # hold, with the odd micro-glitch
			if randf() < 0.04:
				jitter = randf_range(-4.0, 4.0)
				split = 2.5
				shown = _scramble(txt, 0.85)
		elif t < 2.25:                    # tear apart and fade
			var k2 := (t - 1.9) / 0.35
			shown = _scramble(txt, 1.0 - k2)
			jitter = randf_range(-14.0, 14.0) * k2
			split = 3.0 + 9.0 * k2
			a = (1.0 - k2) * (1.0 if randf() > 0.3 else 0.3)
		else:
			(it["holder"] as Node).queue_free()
			xp_items.remove_at(i)
			continue
		main.text = shown
		main.position = Vector2(jitter, 0)
		main.modulate = Color(XP_BLUE.r, XP_BLUE.g, XP_BLUE.b, a)
		for gi: int in ghosts.size():
			var gl: Label = ghosts[gi]
			gl.text = shown
			gl.position = Vector2(jitter + (split if gi == 0 else -split), (1.0 if gi == 0 else -1.0) * split * 0.25)
			gl.modulate.a = 0.55 * a * clampf(split / 3.0, 0.0, 1.0)


## Domination: five flag badges under the score, and capture progress while you stand on one.
func _draw_dom() -> void:
	var d: Domination = match_ref.dom
	if d == null:
		return
	var fnt := ThemeDB.fallback_font
	var cx := dom_strip.size.x * 0.5
	var y := 112.0
	for i: int in d.flags.size():
		var f: Dictionary = d.flags[i]
		var x := cx + (float(i) - 2.0) * 52.0
		var o := int(f["owner"])
		var col := Domination.NEUTRAL if o < 0 else (Domination.BLUE if o == 0 else Domination.RED)
		var prog := float(f["prog"])
		dom_strip.draw_circle(Vector2(x, y), 19.0, Color(0.03, 0.03, 0.08, 0.75))
		dom_strip.draw_arc(Vector2(x, y), 19.0, -PI * 0.5, -PI * 0.5 + TAU * absf(prog), 32, Domination.BLUE if prog > 0.0 else Domination.RED, 4.0, true)
		var contested := int(f["n"][0]) > 0 and int(f["n"][1]) > 0
		if contested and int(Time.get_ticks_msec() / 250) % 2 == 0:
			col = Color(1, 1, 1)
		dom_strip.draw_string(fnt, Vector2(x - 8.0, y + 8.0), str(f["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, col)
	var pf := d.player_flag()
	if not pf.is_empty():
		var o2 := int(pf["owner"])
		var nb := int(pf["n"][0])
		var nr := int(pf["n"][1])
		var txt := ""
		if nb > 0 and nr > 0:
			txt = "CONTESTED  %s" % pf["name"]
		elif o2 == 0:
			txt = "HOLDING  %s" % pf["name"]
		else:
			txt = "CAPTURING  %s   %d%%" % [pf["name"], int(maxf(float(pf["prog"]), 0.0) * 100.0)]
		dom_strip.draw_string(fnt, Vector2(cx - 140.0, dom_strip.size.y * 0.5 + 140.0), txt, HORIZONTAL_ALIGNMENT_CENTER, 280, 24, Domination.BLUE if o2 == 0 else Color(1, 1, 1))


## Black Ops 3 style thrust meter: a segmented arc hugging the left of the crosshair.
func _draw_thrust() -> void:
	var p = match_ref.player if match_ref != null else null
	if p == null or not bool(p.alive) or thrust_a <= 0.01:
		return
	var c := thrust.size * 0.5
	var r := 70.0
	var segs := 12
	var a0 := PI * 0.62
	var a1 := PI * 1.38
	var f := clampf(float(p.fuel) / 100.0, 0.0, 1.0)
	var burn := bool(p.burnout)
	for i: int in segs:
		var t0 := float(i) / float(segs)
		var t1 := (float(i) + 0.78) / float(segs)
		var sa := lerpf(a1, a0, t0)
		var sb := lerpf(a1, a0, t1)
		var lit := t0 < f
		var col := Color(0.45, 0.85, 1.0) if lit else Color(0.15, 0.2, 0.25)
		if burn:
			col = Color(1.0, 0.3, 0.2) if lit else Color(0.3, 0.08, 0.06)
		elif lit and f < 0.25:
			col = Color(1.0, 0.7, 0.25)
		col.a = thrust_a * (0.9 if lit else 0.45)
		thrust.draw_arc(c, r, sa, sb, 4, col, 5.0, true)
	if burn:
		var fnt := ThemeDB.fallback_font
		thrust.draw_string(fnt, c + Vector2(-r - 70.0, 6.0), "OVERHEAT", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.35, 0.25, thrust_a))


## left < 0 hides the warning; otherwise shows the seconds left before the player is eliminated.
func set_oob(left: float) -> void:
	var on := left >= 0.0
	if oob_fx == null:
		return
	if oob_fx.visible != on:
		for c: Control in [oob_fx, oob_title, oob_count, oob_sub]:
			c.visible = on
	if not on:
		return
	var k := 1.0 - clampf(left / 10.0, 0.0, 1.0)
	(oob_fx.material as ShaderMaterial).set_shader_parameter("amt", 0.25 + k * 0.75)
	oob_count.text = "%d" % ceili(left)
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012)
	oob_count.modulate = Color(1.0, 0.55 + 0.35 * pulse, 0.5 + 0.3 * pulse)
	oob_count.scale = Vector2.ONE
	oob_title.modulate.a = 0.75 + 0.25 * pulse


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
	center_sub.text = "by %s  -  %s\n%s" % [killer, weapon, "Respawning..." if match_ref.dom != null else "Your team fights on. Spectating..."]
	hint_lbl.text = "L1 / R1 switch teammate     Y fast-forward x4     START menu"
	start_hint_t = 99999.0


func respawn_countdown(t: float) -> void:
	center_sub.text = "%s\nRespawning in %d" % [center_sub.text.split("\n")[0], ceili(maxf(t, 0.0))]


func on_player_respawned() -> void:
	dead = false
	center_msg.text = ""
	center_sub.text = ""
	hint_lbl.text = ""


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
	if match_ref.dom != null:
		center_sub.text = "Blue %d   -   Red %d   points" % [int(match_ref.dom.points[0]), int(match_ref.dom.points[1])]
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

	if bool(m.is_range):
		if hint_lbl.text.begins_with("100 v 100"):
			hint_lbl.text = "FIRING RANGE  -  endless ammo.   SELECT range menu (loadout, class, armor, targets, respawn)   R2 fire  L2 aim  X reload  Y swap"
		team_lbl.text = "FIRING RANGE"
		blue_bar.visible = false
		red_bar.visible = false
		timer_lbl.text = "SELECT: range menu"
		timer_lbl.position = Vector2(180, 46)
		timer_lbl.size = Vector2(300, 26)
	else:
		var a := int(m.alive_count[0])
		var r := int(m.alive_count[1])
		team_lbl.text = "BLUE  %d          %d  RED" % [a, r]
		var ts := float(m.TEAM_SIZE)
		blue_bar.size.x = 250.0 * a / ts
		red_bar.size.x = 250.0 * r / ts
		if m.dom != null:
			var dpb := int(m.dom.points[0])
			var dpr := int(m.dom.points[1])
			team_lbl.text = "BLUE  %d          %d  RED" % [dpb, dpr]
			blue_bar.size.x = 250.0 * dpb / float(Domination.WIN)
			red_bar.size.x = 250.0 * dpr / float(Domination.WIN)
			if dom_strip == null:
				dom_strip = Control.new()
				dom_strip.set_anchors_preset(Control.PRESET_FULL_RECT)
				dom_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
				dom_strip.draw.connect(_draw_dom)
				root.add_child(dom_strip)
			dom_strip.queue_redraw()
		red_bar.position.x = 400.0 + 250.0 - red_bar.size.x
		var tl := maxf(0.0, float(m.time_left))
		timer_lbl.text = "%d:%02d" % [int(tl) / 60, int(tl) % 60]

	if p.alive:
		var st := p.cur_stats()
		weapon_lbl.text = str(st["name"])
		var tac_names := {"emp": "EMP", "ammo": "AMMO PACK", "radar": "RADAR"}
		nade_lbl.text = ("FRAG x%d    %s x%d" % [p.grenades, tac_names.get(p.tac_kind, "TAC"), p.tac_left]) + ("     RELOADING" if p.reload_t > 0.0 else "")
		_rangefinder(p, st)
		hp_bar.size.x = 374.0 * p.hp / p.max_hp
		hp_bar.color = Color(0.4, 1.0, 0.85) if p.hp > 35.0 else Color(1.0, 0.3, 0.25)
		vignette.color.a = clampf((60.0 - p.hp / p.max_hp * 100.0) / 60.0, 0.0, 1.0) * 0.35
		fuel_bar.size.x = 376.0 * p.fuel / 100.0
		var want_a := 1.0 if (p.fuel < 99.5 or p.thrusting or p.burnout) else 0.0
		thrust_a = move_toward(thrust_a, want_a, get_process_delta_time() * (5.0 if want_a > thrust_a else 1.2))
		thrust.queue_redraw()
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
	_update_xp(dt)
	for i: int in range(popup_items.size() - 1, -1, -1):
		var it: Dictionary = popup_items[i]
		it["t"] = float(it["t"]) - dt
		var n: Label = it["node"]
		n.modulate.a = clampf(float(it["t"]) / 0.5, 0.0, 1.0)
		if float(it["t"]) <= 0.0:
			n.queue_free()
			popup_items.remove_at(i)

	score_panel.visible = Input.is_action_pressed("scoreboard") and not bool(m.is_range)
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
	if m.player != null:
		_status(m, m.player)
	var ea: float = m.player.emp_amt() if m.player != null and m.player.alive else 0.0
	emp_fx.visible = ea > 0.01
	if emp_fx.visible:
		(emp_fx.material as ShaderMaterial).set_shader_parameter("amt", ea)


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
		if false:
			pass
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
	minimap.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.03, 0.02, 0.08, 0.65))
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
	var emp_g: float = p.emp_amt() if p.alive else 0.0
	if emp_g > 0.35:
		for k: int in 40:
			var y := randf() * sz.y
			minimap.draw_rect(Rect2(0, y, sz.x, randf_range(1.0, 4.0)), Color(0.5, 0.8, 1.0, randf() * 0.35))
		minimap.draw_string(minimap.get_theme_default_font(), Vector2(10, sz.y * 0.5), "SIGNAL LOST", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.6, 0.9, 1.0, 0.8 + randf() * 0.2))
		return
	# map shapes (buildings, lots, the hub) then the road network, shaded by elevation
	var view := sz.length() * 0.5 / sc + 20.0
	var o2 := Vector2(origin.x, origin.z)
	for fe: Array in city.foot:
		var poly: PackedVector2Array = fe[0]
		if poly[0].distance_to(o2) > view + 40.0:
			continue
		var pts2 := PackedVector2Array()
		for q: Vector2 in poly:
			pts2.append(_mm(q, origin, right, fwd, c, sc))
		minimap.draw_colored_polygon(pts2, fe[1])
	var net: RoadNet = city.net
	var vr := Rect2(o2 - Vector2(view, view), Vector2(view, view) * 2.0)
	for rd: Dictionary in net.roads:
		if not (rd["bb"] as Rect2).intersects(vr):
			continue
		var kind := int(rd["kind"])
		var rp: PackedVector3Array = rd["p"]
		var w := float(rd["hw"]) * 2.0 * sc
		for i in rp.size() - 1:
			var q0 := rp[i]
			if Vector2(q0.x, q0.z).distance_to(o2) > view:
				continue
			var q1 := rp[i + 1]
			var hk := clampf((q0.y + q1.y) * 0.5 / 40.0, -0.2, 1.0)
			var col := Color(0.3, 0.31, 0.36, 0.85).lerp(Color(0.75, 0.78, 0.85, 0.9), hk)
			if kind == RoadNet.KIND_TUNNEL:
				col = Color(0.95, 0.6, 0.2, 0.55)
			elif kind == RoadNet.KIND_PATH:
				col = col.lerp(Color(0.55, 0.5, 0.35, 0.85), 0.5)
			minimap.draw_line(_mm(Vector2(q0.x, q0.z), origin, right, fwd, c, sc), _mm(Vector2(q1.x, q1.z), origin, right, fwd, c, sc), col, maxf(w, 2.0))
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
		minimap.draw_circle(mp, 4.5, Color(0.2, 0.85, 1.0) if b.team == 0 else Color(1.0, 0.22, 0.55))
	if m.dom != null:
		for f: Dictionary in m.dom.flags:
			var fp := _mm(Vector2((f["pos"] as Vector3).x, (f["pos"] as Vector3).z), origin, right, fwd, c, sc)
			var fo := int(f["owner"])
			var fc := Domination.NEUTRAL if fo < 0 else (Domination.BLUE if fo == 0 else Domination.RED)
			fp = fp.clamp(Vector2(12, 12), sz - Vector2(12, 12))
			minimap.draw_circle(fp, 11.0, Color(0.02, 0.02, 0.06, 0.85))
			minimap.draw_arc(fp, 11.0, 0.0, TAU, 24, fc, 2.0)
			minimap.draw_string(minimap.get_theme_default_font(), fp + Vector2(-6, 7), str(f["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, fc)
	# radar beacons, radar pings (red diamonds, fading) and downed teammates (green crosses)
	for r: Dictionary in m.radars:
		if int(r["team"]) != 0:
			continue
		var rp2 := _mm(Vector2((r["pos"] as Vector3).x, (r["pos"] as Vector3).z), origin, right, fwd, c, sc)
		minimap.draw_arc(rp2, m.RADAR_R * sc, 0.0, TAU, 40, Color(0.3, 0.8, 1.0, 0.35), 1.5)
		minimap.draw_circle(rp2, 3.5, Color(0.3, 0.8, 1.0))
	for pg: Dictionary in m.pings:
		if int(pg["team"]) != 0:
			continue
		var a := 1.0 - clampf((now - float(pg["t"])) / 3.5, 0.0, 1.0)
		var pp := _mm(Vector2((pg["pos"] as Vector3).x, (pg["pos"] as Vector3).z), origin, right, fwd, c, sc)
		var dm := PackedVector2Array([pp + Vector2(0, -6), pp + Vector2(6, 0), pp + Vector2(0, 6), pp + Vector2(-6, 0)])
		minimap.draw_colored_polygon(dm, Color(1.0, 0.25, 0.35, a))
	for d in m.downed:
		var db: Bot = d
		if db.team != 0:
			continue
		var dp := _mm(Vector2(db.pos.x, db.pos.z), origin, right, fwd, c, sc)
		minimap.draw_rect(Rect2(dp - Vector2(1.5, 5), Vector2(3, 10)), Color(0.4, 1.0, 0.5))
		minimap.draw_rect(Rect2(dp - Vector2(5, 1.5), Vector2(10, 3)), Color(0.4, 1.0, 0.5))
	# player arrow
	var pts := PackedVector2Array([c + Vector2(0, -11), c + Vector2(8, 9), c + Vector2(-8, 9)])
	minimap.draw_colored_polygon(pts, Color.WHITE if p.alive else Color(0.7, 0.7, 0.7))
	minimap.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.2, 0.9, 1.0, 0.55), false, 2.0)


func _mm(world: Vector2, origin: Vector3, right: Vector2, fwd: Vector2, c: Vector2, sc: float) -> Vector2:
	var rel := world - Vector2(origin.x, origin.z)
	return c + Vector2(rel.dot(right), -rel.dot(fwd)) * sc


var range_lbl: Label = null


## Laser rangefinder side-rail module: distance to whatever you're aiming at.
func _rangefinder(p: PlayerController, st: Dictionary) -> void:
	var on := bool(st.get("rangefinder", false)) and p.ads_amt > 0.6 and p.emp_amt() < 0.3
	if range_lbl == null:
		range_lbl = Label.new()
		range_lbl.add_theme_font_size_override("font_size", 20)
		range_lbl.add_theme_color_override("font_color", Color(1.0, 0.6, 0.25))
		range_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		range_lbl.add_theme_constant_override("outline_size", 4)
		range_lbl.anchor_left = 0.5
		range_lbl.anchor_right = 0.5
		range_lbl.anchor_top = 0.5
		range_lbl.anchor_bottom = 0.5
		range_lbl.offset_left = 60
		range_lbl.offset_top = 40
		root.add_child(range_lbl)
	range_lbl.visible = on
	if not on:
		return
	var o := p.cam.global_position
	var q := PhysicsRayQueryParameters3D.create(o, o - p.cam.global_transform.basis.z * 500.0, 1)
	var hit := p.get_world_3d().direct_space_state.intersect_ray(q)
	range_lbl.text = ("RNG %d m" % int(o.distance_to(hit["position"]))) if not hit.is_empty() else "RNG ---"


var status_lbl: Label = null


## Big centre-screen status: bleeding out, reviving someone, radar detection, revive prompt.
func _status(m, p: PlayerController) -> void:
	if status_lbl == null:
		status_lbl = Label.new()
		status_lbl.add_theme_font_size_override("font_size", 34)
		status_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
		status_lbl.add_theme_constant_override("outline_size", 6)
		status_lbl.anchor_left = 0.5
		status_lbl.anchor_right = 0.5
		status_lbl.anchor_top = 0.62
		status_lbl.offset_left = -400
		status_lbl.offset_right = 400
		status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		root.add_child(status_lbl)
	var t := ""
	var col := Color(1, 1, 1)
	if not p.alive and p.downed_t > 0.0:
		t = "DOWNED  -  a medic can still revive you  (%d)" % int(ceil(p.downed_t))
		col = Color(1.0, 0.45, 0.4)
	elif p.revive_t > 0.0:
		t = "REVIVING  %d%%" % int(p.revive_t / 3.0 * 100.0)
		col = Color(0.5, 1.0, 0.6)
	elif p.alive and p.revive_who != null:
		t = "HOLD RELOAD TO REVIVE %s  (%d)" % [str(p.revive_who.callsign), int(ceil(float(p.revive_who.downed_t)))]
		col = Color(0.5, 1.0, 0.6)
	elif p.alive and float(m.elapsed) - float(m.detected_t) < 2.0:
		t = "ENEMY RADAR - YOU'VE BEEN DETECTED"
		col = Color(1.0, 0.35, 0.35)
	status_lbl.text = t
	status_lbl.add_theme_color_override("font_color", col)
	status_lbl.visible = t != ""
