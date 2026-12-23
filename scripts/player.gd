class_name PlayerController
extends CharacterBody3D
## First-person player: movement, look (with controller aim assist), weapons, grenades.

var emp_t := 0.0             # EMP hit: electronics glitch while > 0
var lift_exit := INF          # lift shafts: height where the sideways push kicks in
var lift_push := Vector3.ZERO
var match_ref = null   # match.gd (untyped so its methods resolve at runtime)
var alive: bool = true
var team: int = 0
var is_player: bool = true
var callsign: String = "YOU"
var pos: Vector3 = Vector3.ZERO
var hp: float = 100.0
var max_hp: float = 100.0
var armor := "medium"
var armor_d: Dictionary = {}
var pclass := "assault"
var tac_kind := "emp"         # class tactical: emp / ammo / radar
var tac_left: int = 1
var downed_t := 0.0           # > 0 while bleeding out waiting for a medic
var revive_t := 0.0           # progress of reviving a teammate (support)
var revive_who = null
var crouching: bool = false
var slide_t: float = 0.0       # sliding after sprint + crouch
var carry_t: float = 0.0       # air momentum is kept (wall jump, slide jump)
const SLIDE_TIME := 0.85
var moving: bool = false
var sprinting: bool = false
var ads: bool = false
var last_fired: float = -100.0
var suppressed: bool = false
var kills: int = 0

var head: Node3D
var cam: Camera3D
var vm_root: Node3D
var guns: Array = []         # Node3D per weapon
var gun_meta: Array = []     # Dictionary per weapon: sight_h, muzzle
var flashes: Array = []
var weapons_st: Array = []
var ammo: Array = [0, 0]
var reserve: Array = [0, 0]
var cur: int = 0
var fire_cd: float = 0.0
var reload_t: float = 0.0
var switch_t: float = 0.0
var sprint_out: float = 0.0      # sprint-to-fire delay left after leaving a sprint
var was_sprinting := false
var ads_amt: float = 0.0
var kick: float = 0.0
var bloom: float = 0.0
var yaw: float = 0.0
var pitch: float = 0.0
var grenades: int = 1
var emps: int = 1
var regen_delay: float = 0.0
var regen_t: float = 0.0
const REGEN_DELAY := 5.0     # seconds without taking damage before health starts coming back
const REGEN_RATE := 9.0      # health per second once it does (a full refill takes ~11 s)
var burnout: bool = false    # thrusters emptied: no boosting until the meter is full again (like BO3)
var step_t: float = 0.0
var bob_t: float = 0.0
var flash_t: float = 0.0
var vm_kick: float = 0.0
var h_drift: float = 0.0
var base_fov: float = 80.0
var sens: float = 1.0
var invert_y: bool = false
var aim_assist: bool = true
var mouse_delta: Vector2 = Vector2.ZERO
var cam_h: float = 1.62
var empty_clicked: bool = false
var time_alive: float = 0.0
var fuel: float = 100.0
var fuel_delay: float = 0.0
var boosted_air: bool = false
var thrusting: bool = false
var wallrunning: bool = false
var wall_n: Vector3 = Vector3.ZERO
var wallrun_t: float = 0.0
var wall_cd: float = 0.0
var roll: float = 0.0
var slide_kick: float = 0.0
var cycle_t: float = 99.0          # time since the last shot, drives bolt / pump / bolt-action animation
var cycle_dur: float = 0.08
var cycle_ejected := true
var shells: Array = []             # pooled spent cases {node, vel, spin, t}
var shell_i := 0
var vm_off: Vector3 = Vector3.ZERO
var vm_rot: Vector3 = Vector3.ZERO
var jet_snd_t: float = 0.0
var force_ads: bool = false
var _fire_was := false
var pull_shots := 0
var _nade_was := false
var _tac_was := false
var ads_override: float = -1.0   # screenshot tool: drive the aim blend directly
const IRON_ZOOM := 1.6           # tight "lean into the sights" view through irons
const PISTOL_IRON_ZOOM := 1.45
const DOT_ZOOM := 1.35
var scope_vp: SubViewport = null
var scope_cam: Camera3D = null
var scope_quads: Array = []      # per weapon: MeshInstance3D or null
var assist_strength: float = 0.6
var aa_id: int = -1
var aa_yaw: float = 0.0
var aa_pitch: float = 0.0
const SCOPE_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;
uniform sampler2D scope_tex : source_color, filter_linear;
uniform int style = 0;
uniform float glitch = 0.0;
uniform float ammo_on = 0.0;
uniform int ammo_n = 30;
uniform float ammo_frac = 1.0;
uniform float ammo_segs = 30.0;
uniform float ammo_reload = 0.0;
// seven-segment digit for the in-scope holo counter; p is 0..1 across, 0..1 down the cell
float seg7(vec2 p, int dg) {
	int m = 63;
	if (dg == 1) { m = 6; } else if (dg == 2) { m = 91; } else if (dg == 3) { m = 79; } else if (dg == 4) { m = 102; }
	else if (dg == 5) { m = 109; } else if (dg == 6) { m = 125; } else if (dg == 7) { m = 7; } else if (dg == 8) { m = 127; }
	else if (dg == 9) { m = 111; } else if (dg == 10) { m = 64; }
	float t = 0.14;
	float r = 0.0;
	float hx = step(0.12, p.x) * step(p.x, 0.88);
	float vt = step(0.08, p.y) * step(p.y, 0.48);
	float vb = step(0.52, p.y) * step(p.y, 0.92);
	if ((m & 1) != 0) { r += hx * step(abs(p.y - 0.04), t * 0.5); }
	if ((m & 2) != 0) { r += vt * step(abs(p.x - 0.93), t * 0.5); }
	if ((m & 4) != 0) { r += vb * step(abs(p.x - 0.93), t * 0.5); }
	if ((m & 8) != 0) { r += hx * step(abs(p.y - 0.96), t * 0.5); }
	if ((m & 16) != 0) { r += vb * step(abs(p.x - 0.07), t * 0.5); }
	if ((m & 32) != 0) { r += vt * step(abs(p.x - 0.07), t * 0.5); }
	if ((m & 64) != 0) { r += hx * step(abs(p.y - 0.5), t * 0.5); }
	return clamp(r, 0.0, 1.0);
}
float hsh(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float ln(float v, float w) { return 1.0 - smoothstep(w * 0.6, w, abs(v)); }
void fragment() {
	vec2 uv = UV;
	vec2 q = uv - vec2(0.5);
	float d = length(q);
	if (d > 0.5) { discard; }
	float tt = floor(TIME * 22.0);
	uv.x += (hsh(vec2(floor(uv.y * 30.0), tt)) - 0.5) * 0.06 * glitch * step(0.5, hsh(vec2(tt, 3.0)));
	vec3 c = texture(scope_tex, uv).rgb;
	float w = 0.0035;
	vec3 ink = vec3(0.01, 0.01, 0.02);
	vec3 neon = vec3(0.15, 0.95, 1.0);
	vec3 hot = vec3(1.0, 0.15, 0.55);
	if (style == 1) {
		// ACOG: illuminated chevron with bullet-drop stadia
		float chev = ln(q.y - (abs(q.x) * 0.9 - 0.012), w) * step(abs(q.x), 0.03) * step(q.y, 0.016);
		float stem = ln(q.x, w * 0.6) * step(0.03, q.y) * step(q.y, 0.25);
		float stad = 0.0;
		for (int k = 1; k < 5; k++) {
			float y = 0.03 + float(k) * 0.045;
			stad += ln(q.y - y, w * 0.6) * step(abs(q.x), 0.03 - float(k) * 0.005);
		}
		c = mix(c, ink, clamp(stem + stad, 0.0, 1.0));
		c = mix(c, hot * 1.6, chev);
	} else if (style == 5) {
		// prism BDC: illuminated ring + chevron, drop dots below
		vec3 lime = vec3(0.35, 1.0, 0.35);
		float ring = ln(d - 0.07, w * 0.7);
		float chev = ln(q.y - (abs(q.x) * 0.9 - 0.010), w) * step(abs(q.x), 0.025) * step(q.y, 0.012);
		float drops = 0.0;
		for (int k = 1; k < 4; k++) {
			drops += 1.0 - smoothstep(0.003, 0.0045, length(vec2(q.x, q.y - 0.02 - float(k) * 0.03)));
		}
		c = mix(c, ink, clamp(drops, 0.0, 1.0));
		c = mix(c, lime * 1.6, clamp(ring + chev, 0.0, 1.0));
	} else if (style == 3) {
		// mil-dot: fine crosshair with dots every mil, thick outer posts
		float thin = max(ln(q.y, w * 0.45), ln(q.x, w * 0.45));
		float thick = ln(q.y, w * 1.8) * step(0.3, abs(q.x)) + ln(q.x, w * 1.8) * step(0.3, abs(q.y));
		float dots = 0.0;
		for (int k = 1; k < 6; k++) {
			float o = float(k) * 0.05;
			dots += 1.0 - smoothstep(0.004, 0.0055, length(vec2(abs(q.x) - o, q.y)));
			dots += 1.0 - smoothstep(0.004, 0.0055, length(vec2(q.x, abs(q.y) - o)));
		}
		c = mix(c, ink, clamp(thin + thick + dots, 0.0, 1.0));
		c = mix(c, neon * 1.5, 1.0 - smoothstep(0.0025, 0.004, d));
	} else if (style == 4) {
		// tactical: open centre with an illuminated dot, ranging hash marks, holographic ring
		float gap = step(0.03, max(abs(q.x), abs(q.y)));
		float thin = max(ln(q.y, w * 0.45), ln(q.x, w * 0.45)) * gap;
		float hashes = 0.0;
		for (int k = 1; k < 9; k++) {
			float o = float(k) * 0.035;
			float l = (k % 2 == 0) ? 0.014 : 0.008;
			hashes += ln(abs(q.x) - o, w * 0.5) * step(abs(q.y), l);
			hashes += ln(q.y - o, w * 0.5) * step(abs(q.x), l);
		}
		c = mix(c, ink, clamp(thin + hashes, 0.0, 1.0));
		c = mix(c, neon * 1.3, ln(d - 0.11, w * 0.5) * 0.7);
		c = mix(c, hot * 1.8, 1.0 - smoothstep(0.003, 0.0045, d));
	} else {
		// duplex crosshair (thick outer posts, fine centre); LPVO adds an illuminated ring
		float thin = max(ln(q.y, w * 0.5), ln(q.x, w * 0.5));
		float thick = ln(q.y, w * 1.8) * step(0.2, abs(q.x)) + ln(q.x, w * 1.8) * step(0.2, abs(q.y));
		c = mix(c, ink, clamp(thin + thick, 0.0, 1.0));
		if (style == 2) {
			c = mix(c, neon * 1.4, ln(d - 0.06, w * 0.6));
			c = mix(c, neon * 1.6, 1.0 - smoothstep(0.004, 0.0055, d));
		} else {
			c = mix(c, hot * 1.4, 1.0 - smoothstep(0.004, 0.0055, d));
		}
	}
	// EMP: static and the illuminated reticle flickering out
	float stat = hsh(uv * 300.0 + tt);
	c = mix(c, vec3(stat) * 0.6, glitch * 0.45 * step(0.3, hsh(vec2(tt, 9.0))));
	c *= smoothstep(0.5, 0.42, d);
	// holo ammo readout projected along the bottom of the sight picture (4x and up)
	if (ammo_on > 0.5) {
		float tt2 = floor(TIME * 24.0);
		float lowa = 1.0 - smoothstep(0.15, 0.35, ammo_frac);
		vec3 hc = mix(vec3(0.35, 1.0, 1.0), vec3(1.0, 0.25, 0.35), lowa);
		float flick = (0.88 + 0.12 * sin(TIME * 41.0)) * (1.0 - step(1.0 - glitch * 0.8, hsh(vec2(tt2, 9.0))));
		vec2 hq = q;
		hq.x += (hsh(vec2(floor(hq.y * 60.0), tt2)) - 0.5) * 0.05 * glitch;
		// dark glass strip behind the readout so it reads on bright scenes
		float strip = step(0.205, hq.y) * step(hq.y, 0.345) * step(abs(hq.x), 0.3);
		c = mix(c, c * 0.3, strip * 0.75 * flick);
		float ha = 0.0;
		// two big digits, left of the bottom post
		vec2 cell = vec2(0.062, 0.1);
		vec2 o = vec2(-0.165, 0.225);
		for (int k = 0; k < 2; k++) {
			vec2 p = (hq - o - vec2(float(k) * 0.075, 0.0)) / cell;
			if (p.x >= 0.0 && p.x <= 1.0 && p.y >= 0.0 && p.y <= 1.0) {
				int dg = (k == 0) ? (ammo_n / 10) % 10 : ammo_n % 10;
				if (ammo_reload > 0.5) { dg = 10; }
				ha += seg7(p, dg);
			}
		}
		// segmented magazine bar, right of the bottom post
		if (hq.y > 0.255 && hq.y < 0.29 && hq.x > 0.025 && hq.x < 0.24) {
			float bx = (hq.x - 0.025) / 0.215;
			float n = clamp(ammo_segs, 1.0, 40.0);
			float cl = fract(bx * n);
			float on = step(floor(bx * n) + 0.5, ammo_frac * n);
			ha += step(0.18, cl) * step(cl, 0.85) * (on * 1.0 + (1.0 - on) * 0.2);
		}
		// frame lines top and bottom of the strip
		ha += (step(abs(hq.y - 0.205), 0.0015) + step(abs(hq.y - 0.345), 0.0015)) * step(abs(hq.x), 0.28) * 0.55;
		c = mix(c, hc * 1.7, clamp(ha, 0.0, 1.0) * flick);
	}
	ALBEDO = c;
}
"""

const HIP_POS := Vector3(0.135, -0.142, -0.255)
const HIP_ROT := Vector3(0.0, 0.075, -0.035)   # slight inward cant at the hip shows the gun's side
const PISTOL_HIP := Vector3(0.125, -0.125, -0.36)
const ADS_Z := -0.17
const VM_SCALE := 1.0
const JET_BOOST := 7.6
const JET_THRUST := 31.0
const WALLRUN_TIME := 1.8


func setup(m: Node, spawn: Vector3, face_yaw: float) -> void:
	add_to_group("player")
	armor = Game.player_armor()
	armor_d = Game.ARMORS[armor]
	pclass = Game.player_class()
	tac_kind = str(Game.CLASSES[pclass]["tactical"])
	tac_left = int(Game.CLASSES[pclass]["tac_count"])
	max_hp = float(armor_d["hp"])
	hp = max_hp
	match_ref = m
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 0.4
	floor_max_angle = deg_to_rad(55.0)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	add_child(cs)
	head = Node3D.new()
	head.position.y = cam_h
	add_child(head)
	cam = Camera3D.new()
	cam.near = 0.03
	cam.far = 600.0
	head.add_child(cam)
	vm_root = Node3D.new()
	vm_root.scale = Vector3.ONE * VM_SCALE
	cam.add_child(vm_root)
	position = spawn
	yaw = face_yaw
	rotation.y = yaw
	base_fov = float(Game.setting("fov"))
	sens = float(Game.setting("sens"))
	invert_y = bool(Game.setting("invert_y"))
	aim_assist = bool(Game.setting("aim_assist"))
	cam.fov = base_fov
	cam.make_current()
	grenades = Game.max_grenades()
	emps = Game.max_emps()
	for slot: String in ["primary", "secondary"]:
		var gid := Game.loadout_gun(slot)
		if gid == "":
			continue
		var st := Game.compute_stats(gid)
		weapons_st.append(st)
		if GunModel.has_model(gid):
			var d := GunModel.build(gid, st["atts"], st["finish"], Color(0.17, 0.22, 0.30))
			var mz: Node3D = d["muzzle"]
			flashes.append(_make_flash(mz, bool(st["suppressed"])))
			guns.append(d["node"])
			gun_meta.append(d)
		else:
			var built := _build_gun(st)
			guns.append(built[0])
			gun_meta.append(built[1])
	ammo.resize(weapons_st.size())
	reserve.resize(weapons_st.size())
	for i: int in weapons_st.size():
		var st: Dictionary = weapons_st[i]
		ammo[i] = int(st["mag"])
		reserve[i] = int(st["mag"]) * int(st["reserve"])
		vm_root.add_child(guns[i])
		guns[i].visible = i == 0
		scope_quads.append(_make_scope_lens(guns[i], gun_meta[i]))
	assist_strength = float(Game.setting("assist_strength"))
	vm_root.position = HIP_POS
	if not weapons_st.is_empty() and str(weapons_st[0]["cls"]) == "pistol":
		vm_root.position = PISTOL_HIP
	var fill := OmniLight3D.new()
	fill.position = Vector3(0.25, 0.3, 0.15)
	fill.omni_range = 1.4
	fill.light_energy = 0.8
	fill.light_specular = 1.2
	cam.add_child(fill)
	# viewmodel-only key + rim lights: gives the gun real specular highlights and edge definition
	# in any lighting, so metal reads as metal instead of flat plastic
	var key := OmniLight3D.new()
	key.position = Vector3(-0.35, 0.35, -0.15)
	key.omni_range = 1.6
	key.light_energy = 0.9
	key.light_specular = 1.6
	key.light_cull_mask = 2
	cam.add_child(key)
	var rim := OmniLight3D.new()
	rim.position = Vector3(0.3, 0.12, -0.75)
	rim.omni_range = 1.2
	rim.light_energy = 0.7
	rim.light_specular = 2.0
	rim.light_color = Color(0.75, 0.9, 1.0)
	rim.light_cull_mask = 2
	cam.add_child(rim)
	if not Game.is_day:
		# at night these were blinding next to the dim street light: keep the shape, lose the glare
		fill.light_energy = 0.45
		fill.light_specular = 0.45
		key.light_energy = 0.5
		key.light_specular = 0.55
		rim.light_energy = 0.35
		rim.light_specular = 0.6
	pos = global_position
	if OS.get_name() != "Android" and not Game.autotest and not Game.shots:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Domination respawn: full health, full ammo, fresh thrusters.
func respawn(at: Vector3, face_yaw: float) -> void:
	alive = true
	downed_t = 0.0
	hp = max_hp
	regen_delay = 0.0
	fuel = 100.0
	burnout = false
	velocity = Vector3.ZERO
	global_position = at
	pos = at
	yaw = face_yaw
	pitch = 0.0
	reload_t = 0.0
	for i: int in weapons_st.size():
		ammo[i] = int(weapons_st[i]["mag"])
		reserve[i] = int(weapons_st[i]["mag"]) * int(weapons_st[i]["reserve"])
	grenades = maxi(grenades, 1)
	vm_root.visible = true
	head.position.y = cam_h
	cam.make_current()


## Back on your feet after a medic's revive.
func revived() -> void:
	alive = true
	downed_t = 0.0
	hp = max_hp * 0.45
	regen_delay = 2.0
	vm_root.visible = true
	head.position.y = 1.62
	cam.make_current()


## Ammo pack pickup: a magazine for each gun and a frag back.
func resupply() -> bool:
	var got := false
	for i: int in weapons_st.size():
		var mag := int(weapons_st[i]["mag"])
		var cap := mag * int(weapons_st[i]["reserve"])
		if int(reserve[i]) < cap:
			reserve[i] = mini(cap, int(reserve[i]) + mag)
			got = true
	if grenades < Game.max_grenades():
		grenades += 1
		got = true
	return got


## Pushes the EMP glitch into the current gun's reticle, scope lens and neon.
func _apply_emp_glitch() -> void:
	var g := emp_amt()
	var meta: Dictionary = gun_meta[cur]
	var ret = meta.get("reticle", null)
	if ret != null:
		((ret as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("glitch", g)
	var lens = scope_quads[cur] if cur < scope_quads.size() else null
	if lens != null:
		((lens as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("glitch", g)
	GunModel.neon_material().set_shader_parameter("glitch", g)


## 0..1 strength of the EMP glitch on this player's electronics.
func emp_amt() -> float:
	return clampf(emp_t / 2.5, 0.0, 1.0)


func cur_stats() -> Dictionary:
	return weapons_st[cur]


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mm := event as InputEventMouseMotion
		mouse_delta += mm.relative


func _physics_process(dt: float) -> void:
	if match_ref == null:
		return
	pos = global_position
	if emp_t > 0.0:
		emp_t = maxf(0.0, emp_t - dt)
	if not alive:
		return
	time_alive += dt
	_apply_emp_glitch()
	var st: Dictionary = weapons_st[cur]
	_look(dt, st)
	_move(dt, st)
	_weapon(dt, st)
	_viewmodel(dt, st)
	# health regen, CoD style: nothing for a few seconds after a hit, then a slow climb back
	if regen_delay > 0.0:
		regen_delay -= dt
		regen_t = 0.0
	elif hp < max_hp:
		regen_t += dt
		hp = minf(max_hp, hp + REGEN_RATE * dt * minf(regen_t / 1.5, 1.0) * max_hp / 100.0)
	if cur < guns.size():
		GunModel.update_wrist(guns[cur], hp, max_hp, regen_delay <= 0.0 and hp < max_hp)
	pos = global_position


func _look(dt: float, st: Dictionary) -> void:
	var lv := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	var m := lv.length()
	if m > 0.0:
		lv = lv / m * pow(m, 1.7)
	var zoom := lerpf(1.0, float(st["zoom"]), ads_amt)
	var cam_zoom := lerpf(1.0, ads_view_zoom(st), ads_amt)
	if (gun_meta[cur].get("eyepiece", {}) as Dictionary).is_empty():
		zoom = maxf(zoom, cam_zoom)   # sensitivity follows the tighter view
	var rate := deg_to_rad(250.0) * sens / lerpf(1.0, sqrt(zoom) * 1.25, ads_amt)
	var assist: Dictionary = {}
	if aim_assist and match_ref.has_method("aim_assist_query"):
		assist = match_ref.aim_assist_query(cam.global_position, -cam.global_transform.basis.z, 5.0 if ads_amt > 0.5 else 7.0)
	var a_str := clampf(assist_strength * float(st.get("assist", 1.0)), 0.0, 1.0)
	if not assist.is_empty():
		rate *= lerpf(1.0, 0.45, a_str)   # slowdown over targets
	var dyaw := -lv.x * rate * dt
	var dpitch := -lv.y * rate * dt * (-1.0 if invert_y else 1.0)
	dyaw -= mouse_delta.x * 0.0025 * sens / zoom
	dpitch -= mouse_delta.y * 0.0025 * sens / zoom * (-1.0 if invert_y else 1.0)
	mouse_delta = Vector2.ZERO
	yaw += dyaw
	pitch += dpitch
	# "cursor drag" aim assist: the aim is dragged along with the target's movement,
	# plus a gentle pull toward the target's centre.
	if not assist.is_empty():
		var wy: float = assist["want_yaw"]
		var wp: float = assist["want_pitch"]
		var tid := int(assist["id"])
		if tid == aa_id:
			var follow := 0.8 * a_str * (1.0 if (m > 0.1 or moving or ads) else 0.45)
			yaw += wrapf(wy - aa_yaw, -PI, PI) * follow
			pitch += (wp - aa_pitch) * follow
		aa_id = tid
		aa_yaw = wy
		aa_pitch = wp
		var pull := (2.6 if (m > 0.15 or moving) else 0.7) * a_str
		if ads and ads_amt > 0.05 and ads_amt < 0.98:
			pull = 9.0 * a_str
		var ay: float = assist["dyaw"]
		var ap: float = assist["dpitch"]
		yaw += ay * clampf(pull * dt, 0.0, 0.5)
		pitch += ap * clampf(pull * dt, 0.0, 0.5)
	else:
		aa_id = -1
	pitch = clampf(pitch, deg_to_rad(-85.0), deg_to_rad(85.0))
	kick = move_toward(kick, 0.0, dt * (0.6 + kick * 7.0))
	rotation.y = yaw
	head.rotation.x = pitch + kick
	head.rotation.z = roll
	var target_fov := base_fov / cam_zoom
	if sprinting:
		target_fov += 6.0
	if ads_override >= 0.0:
		cam.fov = target_fov
	else:
		cam.fov = lerpf(cam.fov, target_fov, clampf(dt * 14.0, 0.0, 1.0))


func _move(dt: float, st: Dictionary) -> void:
	var iv := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var on_floor := is_on_floor()
	if on_floor and match_ref != null:
		var pads: Array = match_ref.city.jump_pads
		for pad: Array in pads:
			var pp: Vector3 = pad[0]
			if Vector2(global_position.x - pp.x, global_position.z - pp.z).length() < float(pad[1]) and absf(global_position.y - pp.y) < 1.5:
				velocity.y = float(pad[2])
				if pad.size() > 3:
					var push: Vector3 = pad[3]
					velocity.x = push.x
					velocity.z = push.z
				if pad.size() > 5:
					lift_exit = float(pad[4])
					lift_push = pad[5]
				on_floor = false
				break
	if lift_exit < INF and global_position.y > lift_exit:
		velocity.x = lift_push.x
		velocity.z = lift_push.z
		lift_exit = INF
	if Input.is_action_just_pressed("sprint") and iv.y < -0.3:
		sprinting = not sprinting
		crouching = false
	if iv.y > -0.3 or ads:
		sprinting = false
	if Input.is_action_just_pressed("crouch") and on_floor:
		var hs := Vector2(velocity.x, velocity.z).length()
		if sprinting and hs > 5.0 and slide_t <= 0.0:
			# sprint + crouch: drop into a slide that carries (and briefly boosts) your speed
			slide_t = SLIDE_TIME
			var sd := Vector3(velocity.x, 0.0, velocity.z).normalized()
			var ss := minf(hs * 1.35, 12.5)
			velocity.x = sd.x * ss
			velocity.z = sd.z * ss
			crouching = true
			Game.sfx("footstep", -3.0, 0.6)
			if match_ref.hud != null:
				match_ref.hud.shake = maxf(match_ref.hud.shake, 0.1)
		else:
			crouching = not crouching
		sprinting = false
	if slide_t > 0.0:
		slide_t -= dt
		if not on_floor and slide_t > 0.15:
			slide_t = 0.15
	wall_cd -= dt
	thrusting = false
	if on_floor:
		boosted_air = false
		if wallrunning:
			_end_wallrun()
		if fuel_delay > 0.0:
			fuel_delay -= dt
		else:
			fuel = minf(100.0, fuel + (30.0 if burnout else 40.0) * dt)
			if burnout and fuel >= 100.0:
				burnout = false
	var spd := 5.2 * float(st["move"]) * float(armor_d.get("speed", 1.0))
	if revive_t > 0.0:
		spd = 0.0         # kneeling over a teammate
	if sprinting:
		spd *= float(armor_d.get("sprint", 1.45))
	if crouching:
		spd *= 0.55
	spd *= lerpf(1.0, 0.6, ads_amt)
	var dir := transform.basis * Vector3(iv.x, 0.0, iv.y)
	dir.y = 0.0
	var hv := Vector3(velocity.x, 0.0, velocity.z)
	if wallrunning:
		_wallrun(dt, iv)
	else:
		if not on_floor and wall_cd <= 0.0 and iv.y < -0.5 and hv.length() > 3.5 and float(armor_d.get("wallrun", 1.6)) > 0.0:
			var n := _find_wall()
			if n != Vector3.ZERO:
				wallrunning = true
				wall_n = n
				wallrun_t = 0.0
				velocity.y = maxf(velocity.y, 1.5)
				sprinting = true
		if not wallrunning:
			var want := dir * spd
			var accel := 14.0 if on_floor else 3.5
			if carry_t > 0.0:
				carry_t -= dt
				if on_floor:
					carry_t = 0.0
				else:
					accel = 0.6          # wall-jump momentum: barely bleeds off in the air
			if slide_t > 0.0 and on_floor:
				# sliding: steer a little, friction eats the speed, slopes don't matter
				want = Vector3(velocity.x, 0.0, velocity.z) * (1.0 - 1.15 * dt) + dir * 0.6
				accel = 30.0
				if slide_t <= 0.05 or want.length() < 3.0:
					slide_t = 0.0
			hv = hv.lerp(want, clampf(accel * dt, 0.0, 1.0))
			velocity.x = hv.x
			velocity.z = hv.z
			if not on_floor:
				velocity.y -= 22.0 * dt
			if Input.is_action_just_pressed("jump"):
				if on_floor:
					velocity.y = 6.8
					crouching = false
					if slide_t > 0.0:
						slide_t = 0.0
						carry_t = 0.6     # slide-jump keeps the slide speed
				elif fuel >= 20.0 and not burnout and bool(armor_d.get("jet", true)):
					# jetpack boost on the second jump
					velocity.y = minf(maxf(velocity.y, 0.0) + JET_BOOST, 8.4)
					var push := dir * 2.5
					velocity.x += push.x
					velocity.z += push.z
					fuel = maxf(0.0, fuel - 25.0)
					if fuel <= 0.0:
						burnout = true
					fuel_delay = 1.2
					boosted_air = true
					Game.sfx("jet", -4.0, randf_range(0.95, 1.05))
					if match_ref.hud != null:
						match_ref.hud.shake = maxf(match_ref.hud.shake, 0.15)
			if not on_floor and boosted_air and not burnout and Input.is_action_pressed("jump") and fuel > 0.0 and velocity.y < 6.0:
				velocity.y = minf(velocity.y + JET_THRUST * dt, 6.0)
				fuel = maxf(0.0, fuel - 70.0 * dt)      # held thrust burns the meter in about a second
				if fuel <= 0.0:
					burnout = true
					Game.sfx("ui_back", -6.0, 0.7)
				fuel_delay = 1.2
				thrusting = true
				jet_snd_t -= dt
				if jet_snd_t <= 0.0:
					jet_snd_t = 0.28
					Game.sfx("jet", -9.0, randf_range(1.05, 1.15))
	move_and_slide()
	hv = Vector3(velocity.x, 0.0, velocity.z)
	moving = hv.length() > 1.0
	var target_roll := 0.0
	if wallrunning:
		var side := signf(wall_n.dot(transform.basis.x))
		target_roll = -side * 0.16       # lean away from the wall, head tipped toward open air
	roll = lerpf(roll, target_roll, clampf(dt * 8.0, 0.0, 1.0))
	var h := (0.8 if slide_t > 0.0 else 1.0) if crouching else 1.62
	cam_h = lerpf(cam_h, h, clampf(dt * 12.0, 0.0, 1.0))
	head.position.y = cam_h
	if moving and (is_on_floor() or wallrunning):
		bob_t += dt * hv.length() * 1.6
		step_t += dt * hv.length()
		if step_t > 2.3:
			step_t = 0.0
			Game.sfx("footstep", -14.0 if crouching else -8.0, randf_range(0.85, 1.15))


func _find_wall() -> Vector3:
	var space := get_world_3d().direct_space_state
	var o := global_position + Vector3(0, 1.0, 0)
	for side: float in [1.0, -1.0]:
		var to := o + transform.basis.x * side * 0.95
		var q := PhysicsRayQueryParameters3D.create(o, to, 1)
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			var n: Vector3 = hit["normal"]
			if absf(n.y) < 0.3:
				return Vector3(n.x, 0.0, n.z).normalized()
	return Vector3.ZERO


func _wallrun(dt: float, iv: Vector2) -> void:
	wallrun_t += dt
	var n := _find_wall()
	if n == Vector3.ZERO or wallrun_t > float(armor_d.get("wallrun", WALLRUN_TIME)) or iv.y > -0.2:
		_end_wallrun()
		return
	wall_n = n
	var fwd := -transform.basis.z
	fwd.y = 0.0
	var along := (fwd - n * fwd.dot(n)).normalized()
	var sp := maxf(Vector3(velocity.x, 0.0, velocity.z).length(), 7.2)
	velocity.x = along.x * sp - n.x * 0.8
	velocity.z = along.z * sp - n.z * 0.8
	# light armour glides flat along the wall; medium sinks noticeably
	var sink := float(armor_d.get("wall_sink", 1.2))
	velocity.y = move_toward(velocity.y, -sink - wallrun_t * sink * 0.6, (12.0 if sink < 1.0 else 5.0) * dt)
	if Input.is_action_just_pressed("jump"):
		# kick off: keep the run speed and add to it, pushing out from the wall
		var run := minf(sp * 1.3 + 1.5, 14.0)
		var kick := along * run + n * 6.0
		velocity = Vector3(kick.x, 7.4, kick.z)
		carry_t = 1.1
		_end_wallrun()
		wall_cd = 0.3
		Game.sfx("footstep", -4.0, 0.8)


func _end_wallrun() -> void:
	wallrunning = false
	wall_cd = maxf(wall_cd, 0.2)


func _weapon(dt: float, st: Dictionary) -> void:
	fire_cd -= dt
	flash_t -= dt
	if was_sprinting and not sprinting:
		sprint_out = float(st.get("sprint_fire", 0.2))
	was_sprinting = sprinting
	if sprint_out > 0.0:
		sprint_out -= dt
	if switch_t > 0.0:
		switch_t -= dt
	if reload_t > 0.0:
		reload_t -= dt
		if reload_t <= 0.0:
			var need: int = int(st["mag"]) - int(ammo[cur])
			var take: int = mini(need, int(reserve[cur]))
			ammo[cur] = int(ammo[cur]) + take
			reserve[cur] = int(reserve[cur]) - take
	ads = (Game.held("ads") or force_ads) and reload_t <= 0.0 and switch_t <= 0.0
	if ads:
		sprinting = false
	var ads_speed := 1.0 / float(st["ads_time"])
	if ads_override >= 0.0:
		ads_amt = ads_override
	else:
		ads_amt = move_toward(ads_amt, 1.0 if ads else 0.0, dt * ads_speed)
	bloom = move_toward(bloom, 0.0, dt * 6.0)

	if Input.is_action_just_pressed("switch_weapon") and switch_t <= 0.0 and guns.size() > 1:
		guns[cur].visible = false
		cur = (cur + 1) % guns.size()
		guns[cur].visible = true
		switch_t = float(weapons_st[cur].get("swap", 0.45))
		reload_t = 0.0
		ads_amt = 0.0
		Game.sfx("ui_move", -6.0, 0.7)
		return
	# support: hold reload next to a downed teammate to revive them (you can't shoot meanwhile)
	revive_who = match_ref.revive_candidate(global_position) if pclass == "support" else null
	if revive_who != null and Input.is_action_pressed("reload"):
		revive_t += dt
		if revive_t >= 3.0:
			match_ref.revive(revive_who, self)
			revive_t = 0.0
		return
	revive_t = 0.0
	if Input.is_action_just_pressed("reload") and revive_who == null and reload_t <= 0.0 and int(ammo[cur]) < int(st["mag"]) and int(reserve[cur]) > 0:
		_start_reload(st)
	var nade_now := Game.held("grenade")
	var nade_edge := nade_now and not _nade_was
	_nade_was = nade_now
	var tac_now := Game.held("tactical")
	var tac_edge := tac_now and not _tac_was
	_tac_was = tac_now
	if nade_edge and grenades > 0 and reload_t <= 0.0:
		grenades -= 1
		var fwd := -cam.global_transform.basis.z
		match_ref.spawn_grenade(cam.global_position + fwd * 0.6, fwd * 19.0 + Vector3.UP * 4.0 + velocity * 0.5, self)
		Game.sfx("throw", -4.0)
	if tac_edge and tac_left > 0 and reload_t <= 0.0:
		var fwd2 := -cam.global_transform.basis.z
		tac_left -= 1
		if tac_kind == "emp":
			match_ref.spawn_grenade(cam.global_position + fwd2 * 0.6, fwd2 * 20.0 + Vector3.UP * 4.0 + velocity * 0.5, self, "emp")
			Game.sfx("throw", -4.0, 1.15)
		elif tac_kind == "ammo":
			match_ref.spawn_ammo_pack(global_position + Vector3(fwd2.x, 0, fwd2.z).normalized() * 2.2, 0)
			Game.sfx("throw", -4.0, 0.8)
		else:
			match_ref.deploy_radar(global_position + Vector3(fwd2.x, 0, fwd2.z).normalized() * 1.6, 0)
			Game.sfx("ui_select", -2.0, 0.6)
	# semi-auto, pump and bolt guns fire once per full pull: the trigger has to be let go between shots
	var pressed := Game.held("fire")
	var trigger := pressed if bool(st["auto"]) else (pressed and not _fire_was)
	_fire_was = pressed
	if not pressed:
		empty_clicked = false
		pull_shots = 0
	if trigger and sprinting:
		sprinting = false          # firing breaks the sprint; the gun comes up after the sprint-to-fire time
		was_sprinting = false
		sprint_out = float(st.get("sprint_fire", 0.2))
	if trigger and fire_cd <= 0.0 and reload_t <= 0.0 and switch_t <= 0.0 and sprint_out <= 0.0:
		if int(ammo[cur]) > 0:
			_fire(st)
		else:
			if not empty_clicked:
				Game.sfx("empty", -4.0)
				empty_clicked = true
			if int(reserve[cur]) > 0:
				_start_reload(st)


func _start_reload(st: Dictionary) -> void:
	reload_t = float(st["reload"])
	sprinting = false
	Game.sfx("reload", -4.0, 2.1 / maxf(0.6, float(st["reload"])) * 0.5 + 0.5)


func _fire(st: Dictionary) -> void:
	ammo[cur] = int(ammo[cur]) - 1
	fire_cd = 60.0 / float(st["rpm"])
	# hyperburst (AN-94): the first rounds of every pull leave at 1800 rpm, before the recoil reaches you
	pull_shots += 1
	if pull_shots < int(st.get("hyper", 0.0)):
		fire_cd = 60.0 / float(st.get("hyper_rpm", 1800.0))
	sprinting = false
	var spread := lerpf(float(st["hip_spread"]), float(st["ads_spread"]), ads_amt)
	spread += bloom * (1.0 - ads_amt * 0.75)
	if moving:
		spread *= lerpf(1.35, 1.1, ads_amt)
	if crouching:
		spread *= 0.85
	if not is_on_floor():
		spread *= 2.0
	var origin := cam.global_position
	var meta: Dictionary = gun_meta[cur]
	var muzzle_node: Node3D = meta["muzzle"]
	var muzzle := muzzle_node.global_position
	for i: int in int(st["pellets"]):
		var dir := _spread_dir(spread)
		match_ref.player_shot(origin, dir, st, muzzle, i == 0)
	var rmul := lerpf(1.0, 0.75, ads_amt) * (0.85 if crouching else 1.0)
	var rec := float(st["recoil_v"]) * rmul
	var rec_h := float(st["recoil_h"]) * rmul
	pitch += deg_to_rad(rec * 0.55)
	kick += deg_to_rad(rec * 0.5)
	# horizontal: random side-to-side, with a slight drift that builds over a burst
	h_drift = clampf(h_drift * 0.85 + randf_range(-0.35, 0.35), -1.0, 1.0)
	yaw += deg_to_rad((randf_range(-1.0, 1.0) * 0.75 + h_drift * 0.5) * rec_h)
	bloom = minf(bloom + rec * 0.45, 5.0)
	vm_kick = minf(vm_kick + 0.03 + rec * 0.012, 0.12)
	flash_t = 0.045
	slide_kick = 1.0
	cycle_t = 0.0
	cycle_dur = clampf(60.0 / maxf(float(st["rpm"]), 1.0) * 0.85, 0.045, 0.1)
	cycle_ejected = false
	last_fired = float(match_ref.elapsed)
	suppressed = bool(st["suppressed"])
	var snd: String = "suppressed" if suppressed else str(st["sound"])
	Game.sfx(snd, -3.0 if not suppressed else -6.0, randf_range(0.94, 1.06))


func _spread_dir(deg: float) -> Vector3:
	var b := cam.global_transform.basis
	var f := -b.z
	var a := randf() * TAU
	var m := tan(deg_to_rad(deg)) * sqrt(randf())
	return (f + (b.x * cos(a) + b.y * sin(a)) * m).normalized()


## Bolt carriers / charging handles slam back on each shot, pumps rack, bolt-actions get worked,
## and the spent case flies out of the port at the right moment.
func _cycle_action(dt: float, meta: Dictionary) -> void:
	cycle_t += dt
	var action := str(meta.get("action", "auto"))
	var bolt = meta.get("bolt", null)
	var pump = meta.get("pump", null)
	var eject_at := 0.012
	if action == "auto":
		if bolt != null:
			var u := clampf(cycle_t / cycle_dur, 0.0, 1.0)
			(bolt as Node3D).position = (meta["bolt_rest"] as Vector3) + Vector3(0, 0, sin(u * PI) * float(meta["bolt_travel"]))
	elif action == "pump":
		eject_at = 0.26
		if pump != null:
			var u2 := clampf((cycle_t - 0.12) / 0.34, 0.0, 1.0)
			(pump as Node3D).position = (meta["pump_rest"] as Vector3) + Vector3(0, 0, sin(u2 * PI) * 0.06)
	elif action == "bolt":
		eject_at = 0.42
		if bolt != null:
			var u3 := clampf((cycle_t - 0.2) / 0.5, 0.0, 1.0)
			var lift := clampf(u3 * 5.0, 0.0, 1.0) * clampf((1.0 - u3) * 5.0, 0.0, 1.0)
			(bolt as Node3D).position = (meta["bolt_rest"] as Vector3) + Vector3(0, lift * 0.006, sin(u3 * PI) * float(meta["bolt_travel"]))
	else:
		cycle_ejected = true        # revolver: cases stay in the cylinder
	if not cycle_ejected and cycle_t >= eject_at:
		cycle_ejected = true
		_eject_shell(meta)
	_update_shells(dt)


func _eject_shell(meta: Dictionary) -> void:
	var port = meta.get("eject", null)
	var kind := str(meta.get("shell", "rifle"))
	if port == null or kind == "" or not (port as Node3D).is_inside_tree():
		return
	if shells.is_empty():
		var defs := {"rifle": [0.0042, 0.044, Color(0.85, 0.66, 0.3)], "pistol": [0.0046, 0.021, Color(0.86, 0.68, 0.32)],
			"shell": [0.0105, 0.066, Color(0.75, 0.1, 0.08)], "fifty": [0.0075, 0.1, Color(0.84, 0.64, 0.28)]}
		for i: int in 14:
			var mi := MeshInstance3D.new()
			mi.top_level = true
			mi.visible = false
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.layers = 2
			add_child(mi)
			shells.append({"node": mi, "vel": Vector3.ZERO, "spin": Vector3.ZERO, "t": 9.0, "kind": ""})
		set_meta("shell_defs", defs)
	var defs2: Dictionary = get_meta("shell_defs")
	var d: Array = defs2.get(kind, defs2["rifle"])
	var e: Dictionary = shells[shell_i]
	shell_i = (shell_i + 1) % shells.size()
	var mi2: MeshInstance3D = e["node"]
	if str(e["kind"]) != kind:
		var cm := CylinderMesh.new()
		cm.top_radius = float(d[0]) * 0.92
		cm.bottom_radius = float(d[0])
		cm.height = float(d[1])
		cm.radial_segments = 10
		cm.rings = 1
		mi2.mesh = cm
		var m := StandardMaterial3D.new()
		m.albedo_color = d[2]
		m.metallic = 0.85 if kind != "shell" else 0.1
		m.roughness = 0.3 if kind != "shell" else 0.6
		mi2.material_override = m
		e["kind"] = kind
	var pn := port as Node3D
	var gb := pn.global_transform.basis.orthonormalized()
	var dir := (gb * (meta["eject_dir"] as Vector3)).normalized()
	mi2.global_transform = Transform3D(gb * Basis(Vector3(1, 0, 0), PI * 0.5), pn.global_position)
	mi2.visible = true
	e["vel"] = dir * randf_range(2.2, 3.1) + velocity * 0.9
	e["spin"] = Vector3(randf_range(-25, 25), randf_range(-30, 30), randf_range(-20, 20))
	e["t"] = 0.0


func _update_shells(dt: float) -> void:
	for e: Dictionary in shells:
		if float(e["t"]) > 1.1:
			continue
		e["t"] = float(e["t"]) + dt
		var mi: MeshInstance3D = e["node"]
		if float(e["t"]) > 1.1:
			mi.visible = false
			continue
		e["vel"] = (e["vel"] as Vector3) + Vector3(0, -9.8, 0) * dt
		var xf := mi.global_transform
		var sp: Vector3 = e["spin"]
		xf.basis = xf.basis.rotated(Vector3.RIGHT, sp.x * dt).rotated(Vector3.UP, sp.y * dt).rotated(Vector3.FORWARD, sp.z * dt)
		xf.origin += (e["vel"] as Vector3) * dt
		mi.global_transform = xf


func _viewmodel(dt: float, st: Dictionary) -> void:
	var meta: Dictionary = gun_meta[cur]
	var hip := PISTOL_HIP if str(st["cls"]) == "pistol" else HIP_POS
	var ads_t := ads_transform(meta)
	var base_t := Transform3D(Basis.from_euler(HIP_ROT), hip).interpolate_with(ads_t, ads_amt)
	var p := Vector3.ZERO
	var sl = meta.get("slide", null)
	if sl != null:
		slide_kick = move_toward(slide_kick, 0.0, dt * 12.0)
		(sl as Node3D).position.z = slide_kick * 0.03
	_cycle_action(dt, meta)
	var bob_amt := (0.012 if not sprinting else 0.03) * (1.0 - ads_amt)
	if moving:
		p.x += sin(bob_t) * bob_amt
		p.y += absf(cos(bob_t)) * bob_amt
	vm_kick = move_toward(vm_kick, 0.0, dt * 0.6)
	p.z += vm_kick
	var rot := Vector3.ZERO
	if sprinting:
		p += Vector3(-0.05, -0.06, 0.04)
		rot = Vector3(-0.35, 0.6, 0.15)
	if reload_t > 0.0:
		var u := clampf(1.0 - reload_t / float(st["reload"]), 0.0, 1.0)
		var rf := sin(u * PI)
		# bring the gun in toward the middle and roll it over so you can see the mag well
		p.x -= rf * 0.09
		p.y += rf * 0.05
		p.z += rf * 0.04
		rot.x += rf * 0.18
		rot.z += rf * 0.95
	_reload_mag(u_reload(st))
	if switch_t > 0.0:
		p.y -= switch_t * 0.5
	if revive_t > 0.0:
		p.y -= 0.22
		rot.x -= 0.5
	vm_off = vm_off.lerp(p, clampf(dt * 20.0, 0.0, 1.0))
	vm_rot = vm_rot.lerp(rot, clampf(dt * 10.0, 0.0, 1.0))
	var tgt := base_t
	tgt.origin += vm_off
	tgt.basis = Basis.from_euler(vm_rot) * tgt.basis
	# follow the target closely; snaps exactly onto the sight line once fully aimed
	vm_root.transform = vm_root.transform.interpolate_with(tgt, clampf(dt * 24.0, 0.0, 1.0))
	if (ads_amt >= 0.999 and vm_off.length() < 0.002 and vm_rot.length() < 0.002) or ads_override >= 0.0:
		vm_root.transform = tgt
	_update_counter()
	var fl: Node3D = flashes[cur]
	fl.visible = flash_t > 0.0
	if fl.visible:
		fl.rotation.z = randf() * TAU
	# hide the gun while looking through a magnified scope
	# picture-in-picture scope: render a zoomed view into the eyepiece while aiming
	var lens = scope_quads[cur] if cur < scope_quads.size() else null
	if scope_vp != null:
		var want := lens != null and ads_amt > 0.15
		scope_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if want else SubViewport.UPDATE_DISABLED
		if want:
			scope_cam.global_transform = cam.global_transform
			var ep: Dictionary = meta.get("eyepiece", {})
			var epos: Vector3 = ep.get("pos", Vector3.ZERO)
			var eye_d := maxf(0.04, float(meta.get("eye_z", 0.21)) - epos.z)
			var lens_ang := rad_to_deg(2.0 * atan(float(ep.get("r", 0.016)) / eye_d))
			scope_cam.fov = clampf(lens_ang / maxf(float(st["zoom"]), 1.0), 0.5, 60.0)


## How much the camera narrows when fully aimed: irons and dots get a tighter view;
## magnified optics keep a mild zoom outside the scope picture.
func ads_view_zoom(st: Dictionary) -> float:
	var meta: Dictionary = gun_meta[cur]
	if not (meta.get("eyepiece", {}) as Dictionary).is_empty():
		return 1.25
	var z := float(st["zoom"])
	if str(meta.get("optic", "")) == "":
		return maxf(z, PISTOL_IRON_ZOOM if str(st["cls"]) == "pistol" else IRON_ZOOM)
	return maxf(z, DOT_ZOOM)


## Camera-space transform that puts the eye exactly on the gun's sight line, looking down it.
func ads_transform(meta: Dictionary) -> Transform3D:
	var sh := float(meta.get("sight_h", 0.06))
	var a: Vector3 = meta.get("sight_a", Vector3(0, sh, 0.05))
	var b: Vector3 = meta.get("sight_b", Vector3(0, sh, -0.3))
	var dir := (b - a).normalized()
	if dir.z > -0.5:
		dir = Vector3(0, 0, -1)
	var eye_z := float(meta.get("eye_z", -float(meta.get("ads_z", ADS_Z))))
	var e := a + dir * ((eye_z - a.z) / dir.z)
	var bas := Basis(Quaternion(dir, Vector3(0, 0, -1)))
	return Transform3D(bas, -(bas * e))


## Screen-space offset (pixels) of the sight line from the centre; used to verify alignment.
func sight_error() -> Vector2:
	var meta: Dictionary = gun_meta[cur]
	var g: Node3D = guns[cur]
	var vp := get_viewport().get_visible_rect().size
	var a: Vector3 = meta.get("sight_a", Vector3.ZERO)
	var b: Vector3 = meta.get("sight_b", Vector3.ZERO)
	var pb := cam.unproject_position(g.global_transform * b) - vp * 0.5
	var pa := cam.unproject_position(g.global_transform * a) - vp * 0.5
	return Vector2(maxf(absf(pa.x), absf(pb.x)), maxf(absf(pa.y), absf(pb.y)))


func u_reload(st: Dictionary) -> float:
	# tube-fed shotguns and revolvers load differently: their mags stay put
	if str(st["cls"]) == "shotgun" and str(st.get("id", "")) != "aa12":
		return -1.0
	if cur < gun_meta.size() and str((gun_meta[cur] as Dictionary).get("action", "auto")) == "revolver":
		return -1.0
	return clampf(1.0 - reload_t / float(st["reload"]), 0.0, 1.0) if reload_t > 0.0 else -1.0


## Magazine swap: the old mag drops out of the well, a beat for the hand to fetch a fresh one,
## then the new one rises in and seats with a little bump.
func _reload_mag(u: float) -> void:
	if cur >= gun_meta.size():
		return
	var meta: Dictionary = gun_meta[cur]
	var mag = meta.get("mag", null)
	if mag == null or not is_instance_valid(mag):
		return
	var mn := mag as Node3D
	var rest: Vector3 = meta.get("mag_rest", Vector3.ZERO)
	var off := Vector3.ZERO
	var show := true
	if u >= 0.0:
		var out_dir := Vector3(0.0, -1.0, 0.12)
		if u < 0.12:
			off = Vector3.ZERO
		elif u < 0.34:
			var k := (u - 0.12) / 0.22
			off = out_dir * 0.32 * k * k
		elif u < 0.56:
			show = false
		elif u < 0.82:
			var k2 := (u - 0.56) / 0.26
			var e := 1.0 - (1.0 - k2) * (1.0 - k2)
			off = out_dir * 0.26 * (1.0 - e)
		elif u < 0.88:
			off = Vector3(0, 0.006 * sin((u - 0.82) / 0.06 * PI), 0)      # seat bump
	mn.position = rest + off
	mn.visible = show


func _update_counter() -> void:
	var mag0 := int(weapons_st[cur]["mag"])
	GunModel.update_mag_rounds(gun_meta[cur].get("mag_rounds", {}), float(ammo[cur]) / float(maxi(mag0, 1)))
	GunModel.update_readouts(gun_meta[cur].get("readouts", []), int(ammo[cur]), mag0, reload_t > 0.0, emp_amt())
	var c = gun_meta[cur].get("counter", null)
	if c == null:
		return
	var mag := int(weapons_st[cur]["mag"])
	GunModel.update_holo(c as Node3D, int(ammo[cur]), mag, reload_t > 0.0, emp_amt(), lerpf(1.0, 0.85, ads_amt), int(reserve[cur]))
	var lens = scope_quads[cur] if cur < scope_quads.size() else null
	if lens != null:
		var lm := (lens as MeshInstance3D).material_override as ShaderMaterial
		lm.set_shader_parameter("ammo_on", 1.0 if float(weapons_st[cur]["zoom"]) >= 3.9 else 0.0)
		lm.set_shader_parameter("ammo_n", int(ammo[cur]))
		lm.set_shader_parameter("ammo_frac", clampf(float(ammo[cur]) / float(maxi(mag, 1)), 0.0, 1.0))
		lm.set_shader_parameter("ammo_segs", float(mini(mag, 40)))
		lm.set_shader_parameter("ammo_reload", 1.0 if reload_t > 0.0 else 0.0)


## Replaces weapon slot i (used by the screenshot tool to show different sights).
func rebuild_weapon(i: int, gid: String, atts: Array) -> void:
	if i >= guns.size():
		return
	var st := Game.compute_stats(gid, atts)
	var d := GunModel.build(gid, st["atts"], st["finish"], Color(0.17, 0.22, 0.30))
	(guns[i] as Node3D).queue_free()
	weapons_st[i] = st
	guns[i] = d["node"]
	gun_meta[i] = d
	flashes[i] = _make_flash(d["muzzle"], bool(st["suppressed"]))
	vm_root.add_child(guns[i])
	scope_quads[i] = _make_scope_lens(guns[i], d)
	ammo[i] = int(st["mag"])
	for k: int in guns.size():
		(guns[k] as Node3D).visible = k == cur


func select_weapon(i: int) -> void:
	if i < guns.size():
		cur = i
		for k: int in guns.size():
			(guns[k] as Node3D).visible = k == cur
			var mg = (gun_meta[k] as Dictionary).get("mag", null) if k < gun_meta.size() else null
			if mg != null and is_instance_valid(mg):
				(mg as Node3D).position = (gun_meta[k] as Dictionary).get("mag_rest", Vector3.ZERO)
				(mg as Node3D).visible = true


func _make_scope_lens(gun: Node3D, meta: Dictionary):
	var ep: Dictionary = meta.get("eyepiece", {})
	if ep.is_empty():
		return null
	if scope_vp == null:
		scope_vp = SubViewport.new()
		scope_vp.size = Vector2i(512, 512)
		scope_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(scope_vp)
		scope_cam = Camera3D.new()
		scope_cam.cull_mask = 1
		scope_cam.near = 0.1
		scope_cam.far = 900.0
		scope_vp.add_child(scope_cam)
		scope_cam.current = true
	var q := QuadMesh.new()
	var r := float(ep["r"])
	q.size = Vector2(r * 2.0, r * 2.0)
	var sh := Shader.new()
	sh.code = SCOPE_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("scope_tex", scope_vp.get_texture())
	mat.set_shader_parameter("style", int(ep.get("style", 0)))
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = mat
	mi.position = ep["pos"]
	mi.layers = 2
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gun.add_child(mi)
	return mi


func _make_flash(muzzle: Node3D, suppressed_gun: bool) -> MeshInstance3D:
	var fl := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.14, 0.14)
	fl.mesh = q
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fm.albedo_color = Color(1.0, 0.75, 0.35, 0.9)
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fl.material_override = fm
	fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fl.visible = false
	if suppressed_gun:
		fl.scale = Vector3.ONE * 0.35
	muzzle.add_child(fl)
	return fl


func take_damage(dmg: float, from_pos: Vector3) -> void:
	if not alive:
		return
	if Game.autotest or Game.shots:
		return
	hp -= dmg
	regen_delay = REGEN_DELAY
	if match_ref.hud != null:
		match_ref.hud.damage_from(from_pos)
	if hp <= 0.0:
		hp = 0.0
		alive = false
		revive_t = 0.0
		vm_root.visible = false


# ------------------------------------------------------------------ viewmodel construction
func _part(parent: Node3D, mesh: Mesh, m: Material, p: Vector3, r: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = p
	mi.rotation = r
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _bx(sz: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = sz
	return b


func _cy(r: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 12
	return c


## Returns [gun_node, meta]
func _build_gun(st: Dictionary) -> Array:
	var g := Node3D.new()
	var cls: String = st["cls"]
	var atts: Dictionary = st["atts"]
	var fin: Color = st["finish"]
	var body := Game.flat_mat(fin, 0.45, 0.55)
	var dark := Game.flat_mat(fin.darkened(0.45), 0.6, 0.4)
	var black := Game.flat_mat(Color(0.05, 0.05, 0.06), 0.5, 0.5)
	var sleeve := Game.flat_mat(Color(0.2, 0.28, 0.38), 0.9)
	var glove := Game.flat_mat(Color(0.12, 0.11, 0.1), 0.8)
	var pistol := cls == "pistol"
	var barrel_len := 0.32
	var barrel_r := 0.012
	var front_z := -0.3
	var sight_h := 0.062

	if pistol:
		_part(g, _bx(Vector3(0.036, 0.05, 0.2)), body, Vector3(0, 0.02, -0.04))
		_part(g, _bx(Vector3(0.032, 0.035, 0.17)), dark, Vector3(0, -0.015, -0.05))
		_part(g, _bx(Vector3(0.032, 0.11, 0.05)), dark, Vector3(0, -0.07, 0.04), Vector3(-0.25, 0, 0))
		_part(g, _bx(Vector3(0.006, 0.012, 0.006)), black, Vector3(0, 0.051, -0.13))
		_part(g, _bx(Vector3(0.02, 0.01, 0.006)), black, Vector3(0, 0.051, 0.05))
		sight_h = 0.056
		barrel_len = 0.04
		front_z = -0.14
	else:
		var rl := 0.42 if cls != "smg" else 0.32
		var rh := 0.09 if cls != "lmg" else 0.11
		_part(g, _bx(Vector3(0.07, rh, rl)), body, Vector3(0, 0, 0))
		_part(g, _bx(Vector3(0.062, 0.075, 0.3)), dark, Vector3(0, -0.005, -rl * 0.5 - 0.14))
		_part(g, _bx(Vector3(0.04, 0.12, 0.05)), dark, Vector3(0, -0.09, 0.13), Vector3(-0.3, 0, 0))
		front_z = -rl * 0.5 - 0.29
		if cls == "sniper":
			barrel_len = 0.55
		elif cls == "dmr" or cls == "lmg":
			barrel_len = 0.42
		elif cls == "smg":
			barrel_len = 0.16
		elif cls == "shotgun":
			barrel_len = 0.4
			barrel_r = 0.018
			_part(g, _cy(0.016, 0.38), dark, Vector3(0, -0.04, front_z - 0.1), Vector3(PI * 0.5, 0, 0))
		# iron sights
		if str(atts.get("optic", "iron")) == "iron":
			_part(g, _bx(Vector3(0.024, 0.02, 0.012)), black, Vector3(0, rh * 0.5 + 0.01, 0.16))
			_part(g, _bx(Vector3(0.005, 0.022, 0.006)), black, Vector3(0, rh * 0.5 + 0.012, front_z + 0.02))
			sight_h = rh * 0.5 + 0.017
		# stock
		var stock := str(atts.get("stock", "stdstock"))
		if stock == "lightstock":
			_part(g, _bx(Vector3(0.03, 0.05, 0.24)), black, Vector3(0, -0.01, rl * 0.5 + 0.12))
		elif stock == "heavystock":
			_part(g, _bx(Vector3(0.062, 0.1, 0.26)), dark, Vector3(0, -0.02, rl * 0.5 + 0.13))
		elif cls != "smg":
			_part(g, _bx(Vector3(0.05, 0.08, 0.24)), dark, Vector3(0, -0.015, rl * 0.5 + 0.12))
		# barrel attachment
		var bar := str(atts.get("barrel", "stockbarrel"))
		if bar == "longbarrel":
			barrel_len += 0.12
		elif bar == "shortbarrel":
			barrel_len *= 0.6
		elif bar == "heavybarrel":
			barrel_r *= 1.5
		# magazine
		var mag := str(atts.get("magazine", "stdmag"))
		var mag_len := 0.16 if cls != "lmg" else 0.1
		if mag == "drum":
			_part(g, _cy(0.07, 0.06), black, Vector3(0, -0.12, -0.05), Vector3(0, 0, PI * 0.5))
		elif cls == "lmg" and mag != "extmag":
			_part(g, _bx(Vector3(0.08, 0.1, 0.12)), black, Vector3(0.0, -0.1, -0.04))
		elif cls != "shotgun":
			if mag == "extmag":
				mag_len *= 1.5
			_part(g, _bx(Vector3(0.042, mag_len, 0.075)), black, Vector3(0, -0.045 - mag_len * 0.5, -0.06), Vector3(0.15, 0, 0))
			if mag == "fastmag":
				_part(g, _bx(Vector3(0.05, 0.02, 0.08)), Game.flat_mat(Color(0.6, 0.15, 0.1)), Vector3(0, -0.06 - mag_len, -0.06))
		# underbarrel
		var ub := str(atts.get("underbarrel", "nounder"))
		var ubz := front_z + 0.12
		if ub == "vgrip":
			_part(g, _bx(Vector3(0.03, 0.1, 0.03)), black, Vector3(0, -0.09, ubz))
		elif ub == "agrip":
			_part(g, _bx(Vector3(0.03, 0.05, 0.09)), black, Vector3(0, -0.06, ubz), Vector3(0.6, 0, 0))
		elif ub == "laser":
			_part(g, _bx(Vector3(0.025, 0.025, 0.07)), black, Vector3(0.042, -0.015, ubz - 0.04))
			var dot := _part(g, SphereMesh.new(), Game.glow_mat(Color(1.0, 0.1, 0.05), 4.0), Vector3(0.042, -0.015, ubz - 0.08))
			dot.scale = Vector3.ONE * 0.012
		elif ub == "bipod":
			_part(g, _bx(Vector3(0.012, 0.16, 0.012)), black, Vector3(0.025, -0.1, ubz - 0.05), Vector3(0.3, 0, 0.2))
			_part(g, _bx(Vector3(0.012, 0.16, 0.012)), black, Vector3(-0.025, -0.1, ubz - 0.05), Vector3(0.3, 0, -0.2))
		# optics
		var opt := str(atts.get("optic", "iron"))
		var top := rh * 0.5
		if opt == "reddot" or opt == "holo":
			_part(g, _bx(Vector3(0.03, 0.02, 0.05)), black, Vector3(0, top + 0.01, 0.02))
			var tor := TorusMesh.new()
			tor.inner_radius = 0.019 if opt == "reddot" else 0.024
			tor.outer_radius = tor.inner_radius + 0.006
			_part(g, tor, black, Vector3(0, top + 0.045, 0.02), Vector3(PI * 0.5, 0, 0))
			sight_h = top + 0.045
		elif opt == "acog" or opt == "scope4" or opt == "scope8":
			var ln := 0.12 if opt == "acog" else (0.22 if opt == "scope4" else 0.3)
			var rr := 0.022 if opt == "acog" else 0.028
			_part(g, _bx(Vector3(0.03, 0.03, 0.06)), black, Vector3(0, top + 0.015, 0.02))
			_part(g, _cy(rr, ln), black, Vector3(0, top + 0.05, 0.02), Vector3(PI * 0.5, 0, 0))
			_part(g, _cy(rr * 1.3, 0.03), black, Vector3(0, top + 0.05, 0.02 - ln * 0.5), Vector3(PI * 0.5, 0, 0))
			sight_h = top + 0.05
	# barrel
	_part(g, _cy(barrel_r, barrel_len), black, Vector3(0, 0.005, front_z - barrel_len * 0.5), Vector3(PI * 0.5, 0, 0))
	var mz := front_z - barrel_len
	# muzzle device
	var muz := str(atts.get("muzzle", "nomuzzle"))
	if muz == "suppressor":
		_part(g, _cy(0.024 if not pistol else 0.018, 0.18 if not pistol else 0.12), black, Vector3(0, 0.005, mz - 0.08), Vector3(PI * 0.5, 0, 0))
		mz -= 0.17
	elif muz == "comp" or muz == "choke":
		_part(g, _cy(barrel_r * 1.6, 0.05), dark, Vector3(0, 0.005, mz - 0.025), Vector3(PI * 0.5, 0, 0))
		mz -= 0.05
	elif muz == "brake":
		_part(g, _bx(Vector3(0.045, 0.03, 0.06)), dark, Vector3(0, 0.005, mz - 0.03))
		mz -= 0.06
	# muzzle flash + marker
	var muzzle := Node3D.new()
	muzzle.position = Vector3(0, 0.005, mz - 0.02)
	g.add_child(muzzle)
	var fl := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.14, 0.14)
	fl.mesh = q
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fm.albedo_color = Color(1.0, 0.75, 0.35, 0.9)
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fl.material_override = fm
	fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fl.visible = false
	muzzle.add_child(fl)
	if muz == "suppressor":
		fl.scale = Vector3.ONE * 0.35
	flashes.append(fl)
	# arms
	var grip_z := 0.13 if not pistol else 0.04
	_part(g, _bx(Vector3(0.06, 0.07, 0.09)), glove, Vector3(0.012, -0.09, grip_z + 0.01))
	_part(g, _bx(Vector3(0.09, 0.09, 0.38)), sleeve, Vector3(0.05, -0.13, grip_z + 0.22), Vector3(0.25, -0.15, 0))
	var lh_z := front_z + 0.16 if not pistol else 0.06
	_part(g, _bx(Vector3(0.06, 0.06, 0.08)), glove, Vector3(-0.02, -0.055, lh_z))
	_part(g, _bx(Vector3(0.085, 0.085, 0.45)), sleeve, Vector3(-0.11, -0.12, lh_z + 0.24), Vector3(0.2, 0.45, 0))
	return [g, {"sight_h": sight_h, "muzzle": muzzle}]
