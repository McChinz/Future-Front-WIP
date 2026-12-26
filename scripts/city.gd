extends RefCounted
## Builds the city map: a grid of streets with buildings, parks, plazas, cars and cover.
## Bots walk the street grid; intersections are the path nodes.

const SPAWN_DEPTH := 36.0
const BLOCK := 36.0
const LAT := 8                # lattice cells per side (road junctions are a jittered 9x9 lattice)

var size: float = 560.0
var spawn_depth: float = SPAWN_DEPTH
var team_size: int = 200
var match_time: float = 900.0
var map_name := "Neon District"
var jump_pads: Array = []      # [position, radius, launch speed]
var landmark_pts: Dictionary = {}
var net: RoadNet
var foot: Array = []           # minimap shapes: [PackedVector2Array, Color]
var hill_a := Vector2.ZERO     # Uptown hill (spire on top)
var hill_b := Vector2.ZERO     # park hill
var basin := Vector2.ZERO      # sunken fountain district
var pads: Array = []           # flattened lots: [centre Vector2, half size, height]
var _noise := FastNoiseLite.new()
var _make_ruin := false
var wet_mats: Array = []      # [material, dry roughness] - the weather makes these glossy in rain
var root: Node3D
var rng := RandomNumberGenerator.new()
var perches: Array = []      # rooftop sniper spots: {pos, node, yaw, taken}
var _box_meshes: Dictionary = {}
const NEON := [Color(0.2, 0.9, 1.0), Color(1.0, 0.2, 0.65), Color(0.7, 0.3, 1.0), Color(1.0, 0.7, 0.2), Color(0.3, 1.0, 0.55)]
var neon_xf: Array = []       # per NEON colour: Array of Transform3D (unit cube scaled)
var holo_xf: Array = []       # per ad texture: Array of Transform3D (unit quad scaled)
var pool_xf: Array = []       # ground light pools: [Transform3D, Color]
var projectors: Array = []    # plaza hologram centres
var banner_xf: Array = []     # vertical glyph banners: [Transform3D, Color]
var ticker_xf: Array = []     # wrap-around news tickers: [Transform3D, Color, length]
var roof_holos: Array = []    # rooftop holograms: {pos, shape, col, size}
var props: PropKit            # chunked, instanced detail props
var neon_cols: Array = NEON
var car_cols: Array = CAR_COLS
var streets: Streets
var outskirts: Outskirts
var lat_n: int = LAT
var _placed: Array = []
var obstacles: Array = []    # cars etc. bots must walk round and can hide behind: [centre Vector2, half Vector2, yaw]
var _obs_grid: Dictionary = {}
var tower_info: Dictionary = {}
var bridges: Array = []      # overpasses: {"m", "axis", "d0", "rl", "deck_y", "s0" (street underneath), "a", "b"}      # roads laid so far in _layout: [resampled poly, half width, end A, end B]
var lamp_lights: Array = []   # [head position, colour] for the moving dynamic street lights
var bldgs: Array = []         # {cx, cz, w, d, h, bx, bz}
var plaza_pts: Array = []
var park_pts: Array = []
var bridge_pts: Array = []    # [centre, basis]
const SHOP_COLS := [Color(1.0, 0.78, 0.45), Color(1.0, 0.85, 0.6), Color(0.2, 0.9, 1.0), Color(1.0, 0.25, 0.65), Color(0.7, 0.35, 1.0)]
const CAR_COLS := [Color(0.85, 0.86, 0.9), Color(0.08, 0.08, 0.1), Color(0.75, 0.1, 0.18), Color(0.1, 0.35, 0.8), Color(0.95, 0.6, 0.1),
	Color(0.35, 0.35, 0.38), Color(0.55, 0.15, 0.75), Color(0.1, 0.6, 0.55)]
const TRAIN_SHADER := """
shader_type spatial;
render_mode cull_back;
uniform float lane_len = 600.0;
varying vec3 lp;
void vertex() {
	lp = VERTEX;
	VERTEX.z -= mod(TIME * INSTANCE_CUSTOM.x + INSTANCE_CUSTOM.y, lane_len);
}
void fragment() {
	ALBEDO = vec3(0.08, 0.08, 0.1);
	METALLIC = 0.8;
	ROUGHNESS = 0.25;
	vec3 e = vec3(0.0);
	float win = step(abs(lp.y - 0.35), 0.38) * step(0.12, fract(lp.z * 0.55)) * step(0.97, abs(lp.x));
	e += vec3(1.0, 0.85, 0.6) * win * 1.6;
	if (abs(lp.y + 0.95) < 0.06) { e = COLOR.rgb * 3.0; }
	if (abs(lp.y - 1.05) < 0.04) { e = COLOR.rgb * 2.0; }
	EMISSION = e;
}
"""
const GLYPH_FN := """
float hsh(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float glyph(vec2 cell, vec2 f, float seed) {
	vec2 g = floor(vec2(f.x * 5.0, f.y * 7.0));
	if (g.x < 1.0 || g.x > 3.0 || g.y < 1.0 || g.y > 5.0) { return 0.0; }
	return step(0.42, hsh(cell * 7.31 + g * 1.7 + seed));
}
"""
const BANNER_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
EMPFN
GLYPHS
void fragment() {
	vec3 emp_wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float emp_a = emp_amt(emp_wp);
	float ET = emp_time(emp_a, TIME);
	float seed = floor(COLOR.a * 97.0);
	float rows = 7.0;
	float y = UV.y * rows - ET * (0.8 + hsh(vec2(seed, 2.0)) * 1.2) + seed * 3.0;
	vec2 cell = vec2(seed, floor(y));
	float on = glyph(cell, vec2(UV.x, fract(y)), seed);
	float edge = step(0.92, abs(UV.x * 2.0 - 1.0)) + step(0.985, abs(UV.y * 2.0 - 1.0));
	float flick = 0.82 + 0.18 * step(0.5, hsh(vec2(floor(ET * 8.0), seed)));
	float scan = 0.8 + 0.2 * sin(UV.y * 300.0 + ET * 4.0);
	ALBEDO = COLOR.rgb * (on * 1.7 * flick * scan + edge * 1.1 + 0.05);
	ALBEDO *= emp_flicker(emp_a, emp_wp, TIME);
}
"""
const TICKER_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
EMPFN
GLYPHS
varying vec2 tc;
void vertex() {
	tc = INSTANCE_CUSTOM.xy;
}
void fragment() {
	vec3 emp_wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float emp_a = emp_amt(emp_wp);
	float ET = emp_time(emp_a, TIME);
	float len = tc.x;
	float seed = tc.y;
	float cols = len / 0.62;
	float x = UV.x * cols + ET * 2.2 + seed * 11.0;
	vec2 cell = vec2(floor(x), seed);
	float gap = step(0.18, hsh(vec2(floor(x / 7.0), seed)));   // word gaps
	float on = glyph(cell, vec2(fract(x), UV.y * 1.25 - 0.12), seed) * gap;
	float rule = step(0.9, abs(UV.y * 2.0 - 1.0));
	ALBEDO = COLOR.rgb * (on * 1.8 + rule * 1.2 + 0.04);
	ALBEDO *= emp_flicker(emp_a, emp_wp, TIME);
}
"""
const HOLO3D_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
EMPFN
uniform vec4 col : source_color = vec4(0.2, 0.9, 1.0, 1.0);
uniform float spin = 0.5;
varying float lh;
void vertex() {
	float a = TIME * spin;
	mat2 r = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a)));
	VERTEX.xz = r * VERTEX.xz;
	NORMAL.xz = r * NORMAL.xz;
	VERTEX.y += sin(TIME * 1.1 + spin * 7.0) * 0.25;
	lh = VERTEX.y;
}
void fragment() {
	vec3 emp_wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float emp_a = emp_amt(emp_wp);
	float ET = emp_time(emp_a, TIME);
	float fres = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.0);
	float scan = 0.55 + 0.45 * sin(lh * 18.0 - ET * 5.0);
	float glitch = step(0.97, fract(sin(floor(ET * 6.0 + lh * 3.0) * 91.7) * 4375.5));
	ALBEDO = col.rgb * (fres * 1.6 + 0.12) * scan * (1.0 + glitch * 1.5);
	ALBEDO *= emp_flicker(emp_a, emp_wp, TIME);
}
"""
const HOLO_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
EMPFN
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
void fragment() {
	vec3 emp_wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float emp_a = emp_amt(emp_wp);
	float ET = emp_time(emp_a, TIME);
	vec4 c = texture(tex, UV);
	float wy = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).x * 0.37;
	float scan = 0.72 + 0.28 * sin((UV.y * 140.0) - ET * 6.0);
	float flick = 0.86 + 0.14 * step(0.93, fract(sin(floor(ET * 9.0 + wy) * 12.9898) * 43758.55));
	float glitch = step(0.985, fract(sin(floor(ET * 3.0 + UV.y * 9.0 + wy) * 78.233) * 43758.55));
	c = texture(tex, UV + vec2(glitch * 0.03, 0.0));
	ALBEDO = c.rgb * tint.rgb * scan * flick * 1.6;
	ALPHA = c.a * 0.9;
	ALBEDO *= emp_flicker(emp_a, emp_wp, TIME);
}
"""
const GLOBE_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
EMPFN
uniform vec4 col : source_color = vec4(0.2, 0.9, 1.0, 1.0);
void vertex() {
	float a = TIME * 0.6;
	VERTEX.xz = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a))) * VERTEX.xz;
	VERTEX.y += sin(TIME * 1.3) * 0.15;
}
void fragment() {
	vec3 emp_wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float emp_a = emp_amt(emp_wp);
	float ET = emp_time(emp_a, TIME);
	float lat = abs(fract(UV.y * 10.0) - 0.5);
	float lon = abs(fract(UV.x * 16.0) - 0.5);
	float line = max(step(0.44, lat), step(0.44, lon));
	float scan = 0.6 + 0.4 * sin(UV.y * 60.0 - ET * 4.0);
	ALBEDO = col.rgb * (line * 1.6 + 0.08) * scan;
	ALPHA = 1.0;
	ALBEDO *= emp_flicker(emp_a, emp_wp, TIME);
}
"""
const BEAM_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
EMPFN
uniform vec4 col : source_color = vec4(0.2, 0.9, 1.0, 1.0);
void fragment() {
	vec3 emp_wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float emp_a = emp_amt(emp_wp);
	float ET = emp_time(emp_a, TIME);
	float f = (1.0 - UV.y) * (0.6 + 0.4 * sin(UV.y * 40.0 + ET * 5.0));
	ALBEDO = col.rgb * f * 0.55;
	ALBEDO *= emp_flicker(emp_a, emp_wp, TIME);
}
"""
const POOL_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
EMPFN
void fragment() {
	vec3 emp_wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float emp_a = emp_amt(emp_wp);
	float ET = emp_time(emp_a, TIME);
	float d = length(UV - vec2(0.5)) * 2.0;
	float f = pow(clamp(1.0 - d, 0.0, 1.0), 2.2);
	ALBEDO = COLOR.rgb * f * 0.55;
	ALBEDO *= emp_flicker(emp_a, emp_wp, TIME);
}
"""
const CAR_SHADER := """
shader_type spatial;
render_mode cull_back;
uniform float lane_len = 600.0;
varying vec3 lp;
void vertex() {
	lp = VERTEX;
	float t = mod(TIME * INSTANCE_CUSTOM.x + INSTANCE_CUSTOM.y, lane_len);
	VERTEX.z -= t;
	VERTEX.y += sin(TIME * 1.7 + INSTANCE_CUSTOM.y) * 0.25;
}
void fragment() {
	ALBEDO = mix(vec3(0.05, 0.05, 0.07), COLOR.rgb, 0.3);
	METALLIC = 0.8;
	ROUGHNESS = 0.3;
	vec3 e = vec3(0.0);
	if (lp.z > 2.18 && lp.y > 0.5) { e = vec3(1.0, 0.1, 0.15) * 3.0; }
	if (lp.z < -2.2 && lp.y > 0.5) { e = vec3(1.0, 0.95, 0.85) * 2.5; }
	if (lp.y < 0.33) { e = COLOR.rgb * 2.5; }
	EMISSION = e;
}
"""




func _mesh(sz: Vector3) -> BoxMesh:
	var key := "%.2f_%.2f_%.2f" % [sz.x, sz.y, sz.z]
	if _box_meshes.has(key):
		return _box_meshes[key]
	var bm := BoxMesh.new()
	bm.size = sz
	_box_meshes[key] = bm
	return bm


func box(pos: Vector3, sz: Vector3, m: Material, collide: bool = true, rot_y: float = 0.0, shadow: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh(sz)
	mi.material_override = m
	mi.position = pos
	mi.rotation.y = rot_y
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	if collide:
		var sb := StaticBody3D.new()
		sb.collision_layer = 1
		sb.collision_mask = 0
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = sz
		cs.shape = sh
		sb.add_child(cs)
		mi.add_child(sb)
	return mi


func cyl(pos: Vector3, r: float, h: float, m: Material, collide: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = 10
	mi.mesh = cm
	mi.material_override = m
	mi.position = pos
	root.add_child(mi)
	if collide:
		var sb := StaticBody3D.new()
		sb.collision_layer = 1
		sb.collision_mask = 0
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = r
		sh.height = h
		cs.shape = sh
		sb.add_child(cs)
		mi.add_child(sb)
	return mi



func _building(cx: float, cz: float, w: float, d: float, hscale: float, facades: Array, roof: Material, bx: int = -1, bz: int = -1) -> void:
	var h := roundf(rng.randf_range(10.0, 30.0) * hscale / 4.0) * 4.0 + 0.5
	h = clampf(h, 8.5, 48.5)
	var fm: Material = facades[rng.randi() % facades.size()]
	var r := rng.randf()
	if _make_ruin:
		_ruin(cx, cz, w, d, h, fm)
		return
	r = rng.randf()
	if r < 0.13 and minf(w, d) >= 12.0:
		_round_tower(cx, cz, minf(w, d) * 0.5, h + 8.0, fm, roof)
		return
	if r < 0.30:
		# rotated block: shrink the footprint so the turned building still fits its lot
		var yaw := rng.randf_range(0.18, 0.45) * (1.0 if rng.randf() < 0.5 else -1.0)
		var k := 1.0 / (cos(absf(yaw)) + sin(absf(yaw)))
		var w2 := w * k * 1.08
		var d2 := d * k * 1.08
		box(Vector3(cx, 0.08 + h * 0.5, cz), Vector3(w2, h, d2), fm, true, yaw)
		box(Vector3(cx, 0.08 + h + 0.2, cz), Vector3(w2 + 0.4, 0.4, d2 + 0.4), roof, true, yaw)
		_perches(cx, cz, w2, d2, 0.08 + h + 0.4, yaw, h)
		_building_detail(cx, cz, w2, d2, h, yaw)
		return
	if r < 0.52 and h > 16.0:
		# stepped tower: a podium with one or two setback tiers
		var h1 := roundf(h * rng.randf_range(0.4, 0.6) / 4.0) * 4.0 + 0.5
		box(Vector3(cx, 0.08 + h1 * 0.5, cz), Vector3(w, h1, d), fm, true)
		box(Vector3(cx, 0.08 + h1 + 0.2, cz), Vector3(w + 0.4, 0.4, d + 0.4), roof, true)
		_building_detail(cx, cz, w, d, h1)
		_building_neon(cx, cz, w, d, h1)
		bldgs.append({"cx": cx, "cz": cz, "w": w, "d": d, "h": h1, "bx": bx, "bz": bz})
		var base := 0.08 + h1 + 0.4
		var tw := w * rng.randf_range(0.55, 0.72)
		var td := d * rng.randf_range(0.55, 0.72)
		var ox := rng.randf_range(-1.0, 1.0) * (w - tw) * 0.3
		var oz := rng.randf_range(-1.0, 1.0) * (d - td) * 0.3
		var h2 := h * rng.randf_range(0.6, 1.0) + 4.0
		var fm2: Material = facades[rng.randi() % facades.size()]
		box(Vector3(cx + ox, base + h2 * 0.5, cz + oz), Vector3(tw, h2, td), fm2, true)
		box(Vector3(cx + ox, base + h2 + 0.2, cz + oz), Vector3(tw + 0.4, 0.4, td + 0.4), roof, true)
		_building_detail(cx + ox, cz + oz, tw, td, h2, 0.0, base, false)
		_perches(cx + ox, cz + oz, tw, td, base + h2 + 0.4, 0.0, base + h2)
		if rng.randf() < 0.5:
			var h3 := rng.randf_range(6.0, 14.0)
			var sw := tw * 0.5
			box(Vector3(cx + ox, base + h2 + 0.4 + h3 * 0.5, cz + oz), Vector3(sw, h3, sw), fm, true)
			_building_detail(cx + ox, cz + oz, sw, sw, h3, 0.0, base + h2 + 0.4, false, false)
			_neon_box(Vector3(cx + ox, base + h2 + 0.45 + h3, cz + oz), Vector3(sw + 0.2, 0.15, sw + 0.2), rng.randi() % NEON.size())
		return
	box(Vector3(cx, 0.08 + h * 0.5, cz), Vector3(w, h, d), fm, true)
	box(Vector3(cx, 0.08 + h + 0.2, cz), Vector3(w + 0.4, 0.4, d + 0.4), roof, true)
	_perches(cx, cz, w, d, 0.08 + h + 0.4, 0.0, h)
	_building_neon(cx, cz, w, d, h)
	if rng.randf() < 0.6:
		var dark := Game.flat_mat(Color(0.12, 0.13, 0.14), 0.6)
		box(Vector3(cx, 3.9, cz), Vector3(w + 0.8, 0.25, d + 0.8), dark, false, 0.0, true)
	bldgs.append({"cx": cx, "cz": cz, "w": w, "d": d, "h": h, "bx": bx, "bz": bz})
	_building_detail(cx, cz, w, d, h)


## Two rooftop sniper perches near random edges (rotated with the building).
func _perches(cx: float, cz: float, w: float, d: float, top: float, yaw: float, h: float) -> void:
	if h > 40.0:
		return
	var B := Basis(Vector3.UP, yaw)
	for k: int in 2:
		var ax := rng.randi() % 4
		var lp := Vector3.ZERO
		var face := Vector3.ZERO
		if ax == 0:
			lp = Vector3(w * 0.5 - 1.3, 0, rng.randf_range(-d * 0.3, d * 0.3))
			face = Vector3(1, 0, 0)
		elif ax == 1:
			lp = Vector3(-w * 0.5 + 1.3, 0, rng.randf_range(-d * 0.3, d * 0.3))
			face = Vector3(-1, 0, 0)
		elif ax == 2:
			lp = Vector3(rng.randf_range(-w * 0.3, w * 0.3), 0, d * 0.5 - 1.3)
			face = Vector3(0, 0, 1)
		else:
			lp = Vector3(rng.randf_range(-w * 0.3, w * 0.3), 0, -d * 0.5 + 1.3)
			face = Vector3(0, 0, -1)
		var p := Vector3(cx, top, cz) + B * lp
		var fw := B * face
		var street := p + fw * (w * 0.5 if ax < 2 else d * 0.5)
		perches.append({"pos": p, "node": nearest_node(street), "yaw": atan2(-fw.x, -fw.z), "taken": false})


func _round_tower(cx: float, cz: float, r: float, h: float, fm: Material, roof: Material) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = 24
	mi.mesh = cm
	mi.material_override = fm
	mi.position = Vector3(cx, 0.08 + h * 0.5, cz)
	root.add_child(mi)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = r
	sh.height = h
	cs.shape = sh
	sb.add_child(cs)
	mi.add_child(sb)
	cyl(Vector3(cx, 0.08 + h + 0.2, cz), r + 0.3, 0.4, roof, true)
	var trim := Game.flat_mat(Color(0.09, 0.09, 0.11), 0.55, 0.4)
	var ring := CylinderMesh.new()
	ring.top_radius = r + 0.25
	ring.bottom_radius = r + 0.25
	ring.height = 0.22
	ring.radial_segments = 24
	var y := 4.0
	while y < h - 1.0:
		var rm := MeshInstance3D.new()
		rm.mesh = ring
		rm.material_override = trim
		rm.position = Vector3(cx, 0.08 + y, cz)
		root.add_child(rm)
		y += 4.0
	var ci := rng.randi() % NEON.size()
	_neon_ring(Vector3(cx, 0.08 + h + 0.45, cz), r + 0.2, ci)
	_neon_ring(Vector3(cx, 0.08 + h * 0.5, cz), r + 0.3, (ci + 2) % NEON.size())
	# lit lobby ring and shop glow around the base
	var lobby := CylinderMesh.new()
	lobby.top_radius = r + 0.06
	lobby.bottom_radius = r + 0.06
	lobby.height = 2.6
	lobby.radial_segments = 24
	var lm := MeshInstance3D.new()
	lm.mesh = lobby
	lm.material_override = Game.glow_mat(SHOP_COLS[rng.randi() % SHOP_COLS.size()], 1.2)
	lm.position = Vector3(cx, 1.5, cz)
	root.add_child(lm)
	var top := 0.08 + h + 0.4
	props.add("antenna", Transform3D(Basis(), Vector3(cx, top, cz)))
	for k: int in 2:
		var a := rng.randf() * TAU
		var p := Vector3(cx + cos(a) * (r - 1.3), top, cz + sin(a) * (r - 1.3))
		var fw := Vector3(cos(a), 0, sin(a))
		if h <= 44.0:
			perches.append({"pos": p, "node": nearest_node(p + fw * r), "yaw": atan2(-fw.x, -fw.z), "taken": false})


func _ruin(cx: float, cz: float, w: float, d: float, h: float, fm: Material) -> void:
	# bombed-out shell: a broken lower section, tilted chunks, slabs hanging out, rebar, rubble and fires
	var hb := roundf(h * rng.randf_range(0.3, 0.55) / 4.0) * 4.0 + 0.5
	box(Vector3(cx, 0.08 + hb * 0.5, cz), Vector3(w, hb, d), fm, true)
	var burnt := Game.flat_mat(Color(0.06, 0.055, 0.05), 0.95)
	var conc := Game.flat_mat(Color(0.32, 0.31, 0.3), 0.95)
	var top := 0.08 + hb
	# charred top
	box(Vector3(cx, top + 0.05, cz), Vector3(w + 0.1, 0.1, d + 0.1), burnt, false, 0.0, false)
	for k: int in rng.randi_range(3, 5):
		var sz := Vector3(w * rng.randf_range(0.25, 0.5), rng.randf_range(3.0, 8.0), d * rng.randf_range(0.25, 0.5))
		var p := Vector3(cx + rng.randf_range(-w, w) * 0.28, top + sz.y * 0.45, cz + rng.randf_range(-d, d) * 0.28)
		var b := Basis.from_euler(Vector3(rng.randf_range(-0.25, 0.25), rng.randf() * TAU, rng.randf_range(-0.25, 0.25)))
		slab(Transform3D(b, p), sz, fm if rng.randf() < 0.6 else burnt)
	for k2: int in rng.randi_range(2, 4):   # floor slabs snapped and hanging over the edge
		var ax := rng.randi() % 4
		var n := [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)][ax] as Vector3
		var y := top - 4.0 * rng.randi_range(0, 2) + 0.2
		var p2 := Vector3(cx, y, cz) + n * ((w if ax < 2 else d) * 0.5 + 1.2)
		var b2 := Basis(Vector3.UP, _yaw_to(n)) * Basis(Vector3.RIGHT, rng.randf_range(0.2, 0.6))
		slab(Transform3D(b2, p2), Vector3(rng.randf_range(4.0, 8.0), 0.35, 3.0), conc, false)
	var rebar := Game.flat_mat(Color(0.25, 0.14, 0.1), 0.7, 0.6)
	for k3: int in 14:
		var p3 := Vector3(cx + rng.randf_range(-w, w) * 0.45, top, cz + rng.randf_range(-d, d) * 0.45)
		var len3 := rng.randf_range(1.5, 4.0)
		var b3 := Basis.from_euler(Vector3(rng.randf_range(-0.6, 0.6), 0, rng.randf_range(-0.6, 0.6)))
		props.add_box(rebar, Transform3D(b3 * Basis.from_scale(Vector3(0.06, len3, 0.06)), p3 + b3 * Vector3(0, len3 * 0.5, 0)), 160.0)
	# rubble spilling onto the sidewalk (big pieces are solid cover)
	for k4: int in 40:
		var a := rng.randf() * TAU
		var dist := rng.randf_range(0.5, 4.5)
		var edge := Vector3(cos(a) * (w * 0.5 + dist), 0, sin(a) * (d * 0.5 + dist))
		edge.x = clampf(edge.x, -BLOCK * 0.5 + 0.5, BLOCK * 0.5 - 0.5)
		edge.z = clampf(edge.z, -BLOCK * 0.5 + 0.5, BLOCK * 0.5 - 0.5)
		var s3 := rng.randf_range(0.3, 1.6)
		var rb := Basis.from_euler(Vector3(rng.randf() * 0.8, rng.randf() * TAU, rng.randf() * 0.8))
		var rp := Vector3(cx, s3 * 0.3, cz) + edge
		props.add_box(conc if rng.randf() < 0.7 else burnt, Transform3D(rb * Basis.from_scale(Vector3(s3, s3 * 0.6, s3 * 0.9)), rp), 150.0)
		if s3 > 1.1:
			props.collider(Transform3D(rb, rp), Vector3(s3, s3 * 0.6, s3 * 0.9))
	for k5: int in rng.randi_range(1, 3):
		_fire(Vector3(cx + rng.randf_range(-w, w) * 0.3, top + 0.2, cz + rng.randf_range(-d, d) * 0.3), rng.randf_range(0.8, 1.4))
	_smoke(Vector3(cx, top + 2.0, cz), 1.3)
	landmark_pts["ruin_%d" % landmark_pts.size()] = Vector3(cx, top, cz)


func _fire(p: Vector3, k: float) -> void:
	var f := CPUParticles3D.new()
	f.amount = 26
	f.lifetime = 1.1
	var q := QuadMesh.new()
	q.size = Vector2(1.6, 1.6) * k
	q.material = _fx_mat(true)
	f.mesh = q
	f.direction = Vector3.UP
	f.spread = 18.0
	f.initial_velocity_min = 1.5
	f.initial_velocity_max = 3.5
	f.gravity = Vector3(0, 2.0, 0)
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	f.emission_sphere_radius = 1.0 * k
	f.scale_amount_min = 0.6
	f.scale_amount_max = 1.3
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.85, 0.4, 1.0))
	g.set_color(1, Color(0.9, 0.2, 0.05, 0.0))
	f.color_ramp = g
	f.position = p
	f.visibility_range_end = 220.0
	root.add_child(f)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.5, 0.2)
	l.light_energy = 2.5 if not Game.is_day else 0.8
	l.omni_range = 9.0 * k
	l.position = p + Vector3(0, 1.0, 0)
	l.distance_fade_enabled = true
	l.distance_fade_begin = 60.0
	l.distance_fade_length = 20.0
	root.add_child(l)


func _smoke(p: Vector3, k: float) -> void:
	var sm := CPUParticles3D.new()
	sm.amount = 24
	sm.lifetime = 9.0
	var q := QuadMesh.new()
	q.size = Vector2(9.0, 9.0) * k
	q.material = _fx_mat(false)
	sm.mesh = q
	sm.direction = Vector3.UP
	sm.spread = 10.0
	sm.initial_velocity_min = 2.5
	sm.initial_velocity_max = 4.5
	sm.gravity = Vector3(0.8, 0.3, 0.2)
	sm.scale_amount_min = 0.7
	sm.scale_amount_max = 1.8
	var g := Gradient.new()
	var c := Color(0.12, 0.11, 0.12, 0.7) if not Game.is_day else Color(0.22, 0.21, 0.22, 0.65)
	g.set_color(0, c)
	g.set_color(1, Color(c.r, c.g, c.b, 0.0))
	sm.color_ramp = g
	sm.preprocess = 8.0
	sm.position = p
	root.add_child(sm)


var _fx_cache: Dictionary = {}


func _fx_mat(fire: bool) -> StandardMaterial3D:
	if _fx_cache.has(fire):
		return _fx_cache[fire]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	var img := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	for y: int in 48:
		for x: int in 48:
			var dd := Vector2(x - 23.5, y - 23.5).length() / 23.5
			var a := clampf(1.0 - dd, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	m.albedo_texture = ImageTexture.create_from_image(img)
	if fire:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_fx_cache[fire] = m
	return m


func _park(cx: float, cz: float, grass: Material) -> void:
	park_pts.append(Vector3(cx, 0, cz))
	# a raised grassy hill with a flat top (square frustum) you can walk up
	var hill := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.radial_segments = 4
	cm.rings = 1
	cm.bottom_radius = 11.0 * sqrt(2.0)
	cm.top_radius = 5.0 * sqrt(2.0)
	cm.height = 3.0
	hill.mesh = cm
	hill.material_override = grass
	hill.position = Vector3(cx, 0.08 + 1.5, cz)
	hill.rotation.y = PI * 0.25
	root.add_child(hill)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = cm.create_convex_shape()
	sb.add_child(cs)
	hill.add_child(sb)
	var top := 0.08 + 3.0
	var ci := rng.randi() % NEON.size()
	for k: int in 4:
		var along_x := k < 2
		var sgn := 1.0 if k % 2 == 0 else -1.0
		var pos := Vector3(cx, top + 0.03, cz + sgn * 5.0) if along_x else Vector3(cx + sgn * 5.0, top + 0.03, cz)
		_neon_box(pos, Vector3(10.0, 0.06, 0.12) if along_x else Vector3(0.12, 0.06, 10.0), ci)
	if park_pts.size() == 1:
		_monument(Vector3(cx, top, cz))
	props.add("bench", Transform3D(Basis(Vector3.UP, 0.0), Vector3(cx, top, cz + 3.0)))
	props.add("bench", Transform3D(Basis(Vector3.UP, PI), Vector3(cx, top, cz - 3.0)))
	props.add("kiosk", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(cx + 3.6, top, cz)))
	var trunk := Game.flat_mat(Color(0.25, 0.18, 0.13), 1.0)
	var leaf := Foliage.canopy_mat(Color(0.2, 0.42, 0.22))
	var spots: Array = [Vector3(cx - 2.5, top, cz - 0.5)]
	for i: int in 10:
		var a := rng.randf() * TAU
		var r := rng.randf_range(12.5, 16.0)
		spots.append(Vector3(cx + cos(a) * r, 0.08, cz + sin(a) * r).clamp(Vector3(cx - 16.5, 0, cz - 16.5), Vector3(cx + 16.5, 1, cz + 16.5)))
	for p: Vector3 in spots:
		var th := rng.randf_range(3.0, 4.4)
		cyl(p + Vector3(0, th * 0.5, 0), 0.22, th, trunk, true)
		for b: int in 3:
			var canopy := MeshInstance3D.new()
			var sm := SphereMesh.new()
			var rr := rng.randf_range(1.5, 2.3)
			sm.radius = rr
			sm.height = rr * 1.6
			sm.radial_segments = 10
			sm.rings = 5
			canopy.mesh = sm
			canopy.material_override = leaf
			canopy.position = p + Vector3(rng.randf_range(-0.9, 0.9), th + 0.6 + b * 0.6, rng.randf_range(-0.9, 0.9))
			root.add_child(canopy)
	var hedge := Game.flat_mat(Color(0.14, 0.28, 0.14), 1.0)
	for k2: int in 4:
		var a2 := k2 * PI * 0.5 + PI * 0.25
		box(Vector3(cx + cos(a2) * 13.0, 0.6, cz + sin(a2) * 13.0), Vector3(5.0, 1.0, 1.0), hedge, true, -a2 + PI * 0.5)


func _plaza(cx: float, cz: float, concrete: Material, sidewalk: Material) -> void:
	plaza_pts.append(Vector3(cx, 0, cz))
	# raised two-level plaza: a deck with ramps north and south, hologram projector on top
	var deck_h := 2.4
	var base := 0.08
	box(Vector3(cx, base + deck_h * 0.5, cz), Vector3(16.0, deck_h, 16.0), concrete, true)
	box(Vector3(cx, base + deck_h + 0.02, cz), Vector3(15.6, 0.04, 15.6), sidewalk, false, 0.0, false)
	var run := 7.0
	var a := atan2(deck_h, run)
	var length := sqrt(run * run + deck_h * deck_h)
	var tread := Game.flat_mat(Color(0.1, 0.1, 0.12), 0.6)
	var ci := rng.randi() % NEON.size()
	for sgn: float in [1.0, -1.0]:
		var bs := Basis(Vector3.RIGHT, a * sgn)
		var c := Vector3(cx, base + deck_h * 0.5 - 0.12, cz + sgn * (8.0 + run * 0.5))
		slab(Transform3D(bs, c), Vector3(6.0, 0.3, length), sidewalk)
		for k: int in 12:
			var z := -length * 0.5 + 0.35 + k * (length - 0.7) / 11.0
			props.add_box(tread, Transform3D(bs * Basis.from_scale(Vector3(5.8, 0.03, 0.12)), c + bs * Vector3(0, 0.16, z)), 120.0)
		for sx: float in [-1.0, 1.0]:
			slab(Transform3D(bs, c + bs * Vector3(sx * 3.05, 0.55, 0)), Vector3(0.12, 0.9, length), concrete)
			_neon_box(c + bs * Vector3(sx * 3.05, 1.02, 0), Vector3(0.1, 0.05, length * 0.95) , ci)
	# deck edge rails (gaps where the ramps arrive) and glowing edges
	for k2: int in 4:
		var along_x := k2 < 2
		var sgn2 := 1.0 if k2 % 2 == 0 else -1.0
		if along_x:
			for sx2: float in [-1.0, 1.0]:
				var rp := Vector3(cx + sx2 * 5.5, base + deck_h + 0.5, cz + sgn2 * 7.9)
				box(rp, Vector3(5.0, 1.0, 0.15), concrete, true)
		else:
			box(Vector3(cx + sgn2 * 7.9, base + deck_h + 0.5, cz), Vector3(0.15, 1.0, 16.0), concrete, true)
		var ep := Vector3(cx, base + deck_h - 0.1, cz + sgn2 * 8.02) if along_x else Vector3(cx + sgn2 * 8.02, base + deck_h - 0.1, cz)
		_neon_box(ep, Vector3(16.0, 0.08, 0.06) if along_x else Vector3(0.06, 0.08, 16.0), ci)
	var top := base + deck_h
	cyl(Vector3(cx, top + 0.5, cz), 3.4, 1.0, concrete, true)
	var plate := Game.flat_mat(Color(0.08, 0.09, 0.12), 0.3, 0.7)
	cyl(Vector3(cx, top + 1.02, cz), 3.0, 0.05, plate, false)
	_neon_ring(Vector3(cx, top + 1.06, cz), 2.8, ci)
	projectors.append({"pos": Vector3(cx, top + 1.05, cz), "col": NEON[ci]})
	# ground level: planters, benches and lamps around the deck
	for sx3: float in [-1.0, 1.0]:
		for k3: int in 3:
			var pz := cz + (k3 - 1) * 5.5
			props.add("planter", Transform3D(Basis(), Vector3(cx + sx3 * 10.5, base, pz)))
			props.collider(Transform3D(Basis(), Vector3(cx + sx3 * 10.5, base + 0.35, pz)), Vector3(1.6, 0.7, 1.6))
		props.add("bench", Transform3D(Basis(Vector3.UP, _yaw_to(Vector3(-sx3, 0, 0))), Vector3(cx + sx3 * 12.5, base, cz + 8.0)))
		props.add("vending", Transform3D(Basis(Vector3.UP, _yaw_to(Vector3(-sx3, 0, 0))), Vector3(cx + sx3 * 8.6, base, cz - 2.0)))
		props.collider(Transform3D(Basis(), Vector3(cx + sx3 * 8.6, base + 1.0, cz - 2.0)), Vector3(0.8, 2.0, 1.0))


func _spawn_areas(concrete: Material, facades: Array, roof: Material) -> void:
	var dark := Game.flat_mat(Color(0.25, 0.26, 0.24), 0.9)
	for side: int in [0, 1]:
		var x0 := -SPAWN_DEPTH if side == 0 else size
		var cx := x0 + SPAWN_DEPTH * 0.5
		# scattered crates and containers for cover in spawn
		for i: int in 10:
			var p := Vector3(cx + rng.randf_range(-10.0, 10.0), 0.0, rng.randf_range(20.0, size - 20.0))
			if rng.randf() < 0.3:
				box(p + Vector3(0, 1.3, 0), Vector3(6.0, 2.6, 2.4), Game.flat_mat(Color(0.25, 0.32, 0.4) if side == 0 else Color(0.45, 0.22, 0.18), 0.7, 0.2), true, rng.randf() * PI)
			else:
				box(p + Vector3(0, 0.6, 0), Vector3(1.2, 1.2, 1.2), dark, true, rng.randf() * PI)


func _boundary(concrete: Material, facades: Array) -> void:
	# walls close the city's north and south edges; the woods (west) and the beach (east) stay open
	var wall_h := 7.0
	box(Vector3(size * 0.5, wall_h * 0.5, -0.5), Vector3(size, wall_h, 1.0), concrete, true)
	box(Vector3(size * 0.5, wall_h * 0.5, size + 0.5), Vector3(size, wall_h, 1.0), concrete, true)
	# distant skyline beyond those walls (no collision, no shadows)
	for i: int in 30:
		var north := i % 2 == 0
		var x := rng.randf_range(10.0, size - 10.0)
		var off := rng.randf_range(22.0, 50.0)
		var p := Vector3(x, 0, -off if north else size + off)
		var h := rng.randf_range(20.0, 60.0)
		var w := rng.randf_range(16.0, 30.0)
		var fm: Material = facades[rng.randi() % facades.size()]
		box(p + Vector3(0, h * 0.5, 0), Vector3(w, h, w), fm, false, 0.0, false)


## Register a box bots can't walk through (and can take cover behind).
func add_obstacle(c: Vector3, half: Vector2, yaw: float) -> void:
	obstacles.append([Vector2(c.x, c.z), half, yaw])
	var k := Vector2i(floori(c.x / 16.0), floori(c.z / 16.0))
	if not _obs_grid.has(k):
		_obs_grid[k] = []
	(_obs_grid[k] as Array).append(obstacles.size() - 1)


func _obs_near(p: Vector3) -> Array:
	var out: Array = []
	var k := Vector2i(floori(p.x / 16.0), floori(p.z / 16.0))
	for gx: int in range(k.x - 1, k.x + 2):
		for gz: int in range(k.y - 1, k.y + 2):
			out.append_array(_obs_grid.get(Vector2i(gx, gz), []) as Array)
	return out


## Push a point (bot of radius r) out of any obstacle it overlaps.
func push_out(p: Vector3, r: float) -> Vector3:
	if obstacles.is_empty():
		return p
	var q := Vector2(p.x, p.z)
	for oi: int in _obs_near(p):
		var o: Array = obstacles[oi]
		var c: Vector2 = o[0]
		var h: Vector2 = o[1]
		var y := float(o[2])
		var ax := Vector2(cos(y), -sin(y))
		var az := Vector2(sin(y), cos(y))
		var d := q - c
		var lx := d.dot(ax)
		var lz := d.dot(az)
		var px := h.x + r - absf(lx)
		var pz := h.y + r - absf(lz)
		if px > 0.0 and pz > 0.0:
			if px < pz:
				q += ax * px * signf(lx if lx != 0.0 else 1.0)
			else:
				q += az * pz * signf(lz if lz != 0.0 else 1.0)
	return Vector3(q.x, p.y, q.y)


func obstacle_centre(p: Vector3) -> Vector3:
	var best := INF
	var bc := p
	for oi: int in _obs_near(p):
		var c: Vector2 = (obstacles[oi] as Array)[0]
		var dd := c.distance_squared_to(Vector2(p.x, p.z))
		if dd < best:
			best = dd
			bc = Vector3(c.x, p.y, c.y)
	return bc


## A spot behind the nearest car (away from the threat), within reach; null when there is none.
func cover_near(p: Vector3, threat: Vector3, reach: float) -> Variant:
	var best := reach
	var out: Variant = null
	for oi: int in _obs_near(p):
		var o: Array = obstacles[oi]
		var c: Vector2 = o[0]
		var h: Vector2 = o[1]
		var away := (c - Vector2(threat.x, threat.z))
		if away.length() < 8.0:
			continue
		away = away.normalized()
		var spot := c + away * (maxf(h.x, h.y) * 0.75 + 1.1)
		var dd := spot.distance_to(Vector2(p.x, p.z))
		if dd < best:
			best = dd
			out = Vector3(spot.x, p.y, spot.y)
	return out


## True near the raised part of an overpass (street lamps and trees keep out from under the deck).
func near_bridge(p: Vector3, r: float) -> bool:
	for br: Dictionary in bridges:
		if RoadNet._seg_dist(Vector2(p.x, p.z), br["a"], br["b"]) < r:
			return true
	return false


## Distance from a 2D point to the nearest overpass road (deck, ramps and the lead-in through the blocks).
func bridge_dist(p: Vector2) -> float:
	var best := INF
	for br: Dictionary in bridges:
		var poly: PackedVector2Array = br["poly"]
		for i: int in poly.size() - 1:
			best = minf(best, RoadNet._seg_dist(p, poly[i], poly[i + 1]))
	return best


func in_bounds(p: Vector3) -> bool:
	return outskirts.in_bounds(p)


func spawn_band(team: int) -> Vector2:
	return outskirts.spawn_band(team)


# ------------------------------------------------------------------ cyberpunk dressing
func _neon_box(pos: Vector3, sz: Vector3, ci: int, rot_y: float = 0.0) -> void:
	var b := Basis(Vector3.UP, rot_y) * Basis.from_scale(sz)
	neon_xf[ci % NEON.size()].append(Transform3D(b, pos))


func _neon_ring(c: Vector3, r: float, ci: int) -> void:
	for k: int in 16:
		var a := k * TAU / 16.0
		var seg := TAU * r / 16.0
		_neon_box(c + Vector3(cos(a) * r, 0, sin(a) * r), Vector3(seg * 1.02, 0.06, 0.14), ci, -a + PI * 0.5)


func _building_neon(cx: float, cz: float, w: float, d: float, h: float) -> void:
	var ci := rng.randi() % NEON.size()
	# roof edge band
	if rng.randf() < 0.6:
		var y := 0.08 + h + 0.05
		_neon_box(Vector3(cx, y, cz - d * 0.5 - 0.22), Vector3(w + 0.4, 0.14, 0.06), ci)
		_neon_box(Vector3(cx, y, cz + d * 0.5 + 0.22), Vector3(w + 0.4, 0.14, 0.06), ci)
		_neon_box(Vector3(cx - w * 0.5 - 0.22, y, cz), Vector3(0.06, 0.14, d + 0.4), ci)
		_neon_box(Vector3(cx + w * 0.5 + 0.22, y, cz), Vector3(0.06, 0.14, d + 0.4), ci)
	# vertical blade signs sticking out of a corner
	if rng.randf() < 0.55 and h > 14.0:
		var sh := minf(h - 6.0, rng.randf_range(6.0, 14.0))
		var sx := 1.0 if rng.randf() < 0.5 else -1.0
		var sz := 1.0 if rng.randf() < 0.5 else -1.0
		var p := Vector3(cx + sx * (w * 0.5 + 0.8), 5.0 + sh * 0.5, cz + sz * (d * 0.5 - 1.2))
		box(p, Vector3(1.4, sh, 0.35), Game.flat_mat(Color(0.05, 0.05, 0.07), 0.4, 0.5), false, 0.0, false)
		var c2 := (ci + 1 + rng.randi() % 3) % NEON.size()
		for k: int in int(sh / 1.6):
			_neon_box(p + Vector3(0, -sh * 0.5 + 0.9 + k * 1.6, 0), Vector3(1.0, 0.9, 0.42), c2)
		_neon_box(p + Vector3(0, sh * 0.5, 0), Vector3(1.5, 0.08, 0.45), c2)
		_neon_box(p - Vector3(0, sh * 0.5, 0), Vector3(1.5, 0.08, 0.45), c2)
	_building_holos(cx, cz, w, d, h)
	# holographic billboard on a street-facing wall
	if rng.randf() < 0.5 and h > 12.0:
		var ax := rng.randi() % 4
		var bw := minf(w, d) * 0.7
		var bh := bw * 0.5
		var y := rng.randf_range(7.0 + bh * 0.5, maxf(8.0 + bh * 0.5, h - bh * 0.5 - 1.0))
		var n := Vector3.ZERO
		var p := Vector3(cx, y, cz)
		if ax == 0:
			n = Vector3(1, 0, 0); p.x += w * 0.5 + 0.6
		elif ax == 1:
			n = Vector3(-1, 0, 0); p.x -= w * 0.5 + 0.6
		elif ax == 2:
			n = Vector3(0, 0, 1); p.z += d * 0.5 + 0.6
		else:
			n = Vector3(0, 0, -1); p.z -= d * 0.5 + 0.6
		var b := Basis.looking_at(-n, Vector3.UP) * Basis.from_scale(Vector3(bw, bh, 1.0))
		holo_xf[rng.randi() % 6].append(Transform3D(b, p))
		var fr := Game.flat_mat(Color(0.06, 0.06, 0.08), 0.4, 0.6)
		box(p - n * 0.5 + Vector3(0, -bh * 0.5 - 0.2, 0), Vector3(bw if ax > 1 else 0.3, 0.3, bw if ax < 2 else 0.3), fr, false, 0.0, false)


func _building_holos(cx: float, cz: float, w: float, d: float, h: float) -> void:
	# vertical scrolling glyph banner down a corner
	if rng.randf() < 0.6 and h > 10.0:
		var bh := minf(h - 4.0, rng.randf_range(7.0, 16.0))
		var sx := 1.0 if rng.randf() < 0.5 else -1.0
		var sz := 1.0 if rng.randf() < 0.5 else -1.0
		var p := Vector3(cx + sx * (w * 0.5 + 0.18), rng.randf_range(4.0 + bh * 0.5, h - bh * 0.5 - 0.5), cz + sz * (d * 0.5 - 1.2))
		var n := Vector3(sx, 0, 0)
		var c: Color = NEON[rng.randi() % NEON.size()]
		c.a = rng.randf()
		banner_xf.append([Transform3D(Basis.looking_at(-n, Vector3.UP) * Basis.from_scale(Vector3(1.5, bh, 1.0)), p), c])
	# wrap-around news ticker band
	if rng.randf() < 0.4 and h > 9.0:
		var y := h * rng.randf_range(0.45, 0.8)
		var c2: Color = NEON[rng.randi() % NEON.size()]
		var seed := rng.randf() * 50.0
		for f: int in 4:
			var n2 := [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)][f] as Vector3
			var flen := w if f % 2 == 0 else d
			var off := (d if f % 2 == 0 else w) * 0.5 + 0.14
			var p2 := Vector3(cx, y, cz) + n2 * off
			ticker_xf.append([Transform3D(Basis.looking_at(-n2, Vector3.UP) * Basis.from_scale(Vector3(flen + 0.3, 1.0, 1.0)), p2), c2, flen + 0.3, seed + f])
	# rooftop hologram projector
	if rng.randf() < 0.35 and h > 12.0:
		roof_holos.append({"pos": Vector3(cx + rng.randf_range(-w, w) * 0.2, h + 0.1, cz + rng.randf_range(-d, d) * 0.2),
			"shape": rng.randi() % 4, "col": NEON[rng.randi() % NEON.size()], "size": rng.randf_range(2.5, 4.5)})


func _finish_holos() -> void:
	print("CITY holo banners ", banner_xf.size(), " tickers ", ticker_xf.size() / 4, " rooftop holograms ", roof_holos.size())
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	if not banner_xf.is_empty():
		var bs := Shader.new()
		bs.code = BANNER_SHADER.replace("GLYPHS", GLYPH_FN).replace("EMPFN", Game.EMP_GLSL)
		var bm := ShaderMaterial.new()
		bm.shader = bs
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = quad
		mm.instance_count = banner_xf.size()
		for i: int in banner_xf.size():
			var e: Array = banner_xf[i]
			mm.set_instance_transform(i, e[0])
			mm.set_instance_color(i, e[1])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = bm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	if not ticker_xf.is_empty():
		var ts := Shader.new()
		ts.code = TICKER_SHADER.replace("GLYPHS", GLYPH_FN).replace("EMPFN", Game.EMP_GLSL)
		var tm := ShaderMaterial.new()
		tm.shader = ts
		var mm2 := MultiMesh.new()
		mm2.transform_format = MultiMesh.TRANSFORM_3D
		mm2.use_colors = true
		mm2.use_custom_data = true
		mm2.mesh = quad
		mm2.instance_count = ticker_xf.size()
		for i: int in ticker_xf.size():
			var e2: Array = ticker_xf[i]
			mm2.set_instance_transform(i, e2[0])
			mm2.set_instance_color(i, e2[1])
			mm2.set_instance_custom_data(i, Color(float(e2[2]), float(e2[3]), 0, 0))
		var mi2 := MultiMeshInstance3D.new()
		mi2.multimesh = mm2
		mi2.material_override = tm
		mi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi2)
	var hs := Shader.new()
	hs.code = HOLO3D_SHADER.replace("EMPFN", Game.EMP_GLSL)
	var bsh := Shader.new()
	bsh.code = BEAM_SHADER.replace("EMPFN", Game.EMP_GLSL)
	for rh: Dictionary in roof_holos:
		var sz := float(rh["size"])
		var base := rh["pos"] as Vector3
		var mesh: Mesh
		var shape := int(rh["shape"])
		if shape == 0:
			var oc := SphereMesh.new()   # octahedron crystal
			oc.radial_segments = 4
			oc.rings = 2
			oc.radius = sz * 0.5
			oc.height = sz * 1.4
			mesh = oc
		elif shape == 1:
			var tr := TorusMesh.new()   # spinning ring
			tr.inner_radius = sz * 0.38
			tr.outer_radius = sz * 0.5
			tr.rings = 32
			tr.ring_segments = 10
			mesh = tr
		elif shape == 2:
			var cb := BoxMesh.new()   # tumbling data cube
			cb.size = Vector3.ONE * sz * 0.7
			mesh = cb
		else:
			var pr := PrismMesh.new()   # pyramid
			pr.size = Vector3(sz * 0.8, sz, sz * 0.8)
			mesh = pr
		var m := ShaderMaterial.new()
		m.shader = hs
		m.set_shader_parameter("col", rh["col"])
		m.set_shader_parameter("spin", 0.35 + rng.randf() * 0.6)
		var mi3 := MeshInstance3D.new()
		mi3.mesh = mesh
		mi3.material_override = m
		mi3.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi3.position = base + Vector3(0, sz * 0.9 + 1.2, 0)
		if shape == 1:
			mi3.rotation = Vector3(PI * 0.5 * 0.6, 0, 0)
		elif shape == 2:
			mi3.rotation = Vector3(0.6, 0, 0.6)
		mi3.extra_cull_margin = sz
		root.add_child(mi3)
		var bm2 := ShaderMaterial.new()
		bm2.shader = bsh
		bm2.set_shader_parameter("col", rh["col"])
		var beam := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = sz * 0.55
		cm.bottom_radius = 0.35
		cm.height = sz * 0.9 + 1.2
		cm.cap_top = false
		cm.cap_bottom = false
		beam.mesh = cm
		beam.material_override = bm2
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.position = base + Vector3(0, (sz * 0.9 + 1.2) * 0.5, 0)
		root.add_child(beam)
		var plate := MeshInstance3D.new()
		var pc := CylinderMesh.new()
		pc.top_radius = 0.6
		pc.bottom_radius = 0.75
		pc.height = 0.25
		plate.mesh = pc
		plate.material_override = Game.glow_mat(rh["col"], 2.5)
		plate.position = base + Vector3(0, 0.12, 0)
		root.add_child(plate)



const NEON_EMP_SHADER := """
shader_type spatial;
render_mode unshaded;
EMPFN
uniform vec4 col : source_color;
uniform float boost = 2.4;
void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ALBEDO = col.rgb * boost * emp_flicker(emp_amt(wp), wp, TIME);
}
"""
static var _neon_sh: Shader = null


## Neon strips that an EMP can knock out.
func _neon_mat(c: Color) -> ShaderMaterial:
	if _neon_sh == null:
		_neon_sh = Shader.new()
		_neon_sh.code = NEON_EMP_SHADER.replace("EMPFN", Game.EMP_GLSL)
	var m := ShaderMaterial.new()
	m.shader = _neon_sh
	m.set_shader_parameter("col", c)
	m.set_shader_parameter("boost", 1.3 if Game.is_day else 2.4)
	return m


func _finish_neon() -> void:
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE
	for ci: int in NEON.size():
		var arr: Array = neon_xf[ci]
		if arr.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = cube
		mm.instance_count = arr.size()
		for i: int in arr.size():
			mm.set_instance_transform(i, arr[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = _neon_mat(NEON[ci])
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mmi)
	# holographic billboards
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var hs := Shader.new()
	hs.code = HOLO_SHADER.replace("EMPFN", Game.EMP_GLSL)
	for ai: int in holo_xf.size():
		var arr2: Array = holo_xf[ai]
		var key := "holo_ad_%d" % ai
		if arr2.is_empty() or not Game.textures.has(key):
			continue
		var mm2 := MultiMesh.new()
		mm2.transform_format = MultiMesh.TRANSFORM_3D
		mm2.mesh = quad
		mm2.instance_count = arr2.size()
		for i: int in arr2.size():
			mm2.set_instance_transform(i, arr2[i])
		var hm := ShaderMaterial.new()
		hm.shader = hs
		hm.set_shader_parameter("tex", Game.textures[key])
		var mmi2 := MultiMeshInstance3D.new()
		mmi2.multimesh = mm2
		mmi2.material_override = hm
		mmi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mmi2)
	# light pools on the wet street
	if not pool_xf.is_empty() and not Game.is_day:
		var ps := Shader.new()
		ps.code = POOL_SHADER.replace("EMPFN", Game.EMP_GLSL)
		var pm := ShaderMaterial.new()
		pm.shader = ps
		var mm3 := MultiMesh.new()
		mm3.transform_format = MultiMesh.TRANSFORM_3D
		mm3.use_colors = true
		mm3.mesh = quad
		mm3.instance_count = pool_xf.size()
		for i: int in pool_xf.size():
			var e: Array = pool_xf[i]
			mm3.set_instance_transform(i, e[0])
			mm3.set_instance_color(i, e[1])
		var mmi3 := MultiMeshInstance3D.new()
		mmi3.multimesh = mm3
		mmi3.material_override = pm
		mmi3.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mmi3)
	# plaza hologram projectors: wireframe globe + light beam
	var gsh := Shader.new()
	gsh.code = GLOBE_SHADER.replace("EMPFN", Game.EMP_GLSL)
	var bsh := Shader.new()
	bsh.code = BEAM_SHADER.replace("EMPFN", Game.EMP_GLSL)
	for pr: Dictionary in projectors:
		var gm := ShaderMaterial.new()
		gm.shader = gsh
		gm.set_shader_parameter("col", pr["col"])
		var globe := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 2.4
		sm.height = 4.8
		sm.radial_segments = 24
		sm.rings = 12
		globe.mesh = sm
		globe.material_override = gm
		globe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		globe.position = (pr["pos"] as Vector3) + Vector3(0, 5.2, 0)
		root.add_child(globe)
		var bm := ShaderMaterial.new()
		bm.shader = bsh
		bm.set_shader_parameter("col", pr["col"])
		var beam := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 2.2
		cm.bottom_radius = 0.5
		cm.height = 3.0
		cm.cap_top = false
		cm.cap_bottom = false
		beam.mesh = cm
		beam.material_override = bm
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.position = (pr["pos"] as Vector3) + Vector3(0, 1.5, 0)
		root.add_child(beam)



# ------------------------------------------------------------------ detail pass
func _yaw_to(dir: Vector3) -> float:
	return atan2(-dir.x, -dir.z)


func _building_detail(cx: float, cz: float, w: float, d: float, h: float, yaw: float = 0.0, base: float = 0.08, shops: bool = true, roofgear: bool = true) -> void:
	var trim := Game.flat_mat(Color(0.09, 0.09, 0.11), 0.55, 0.4)
	var B := Basis(Vector3.UP, yaw)
	var o := Vector3(cx, 0.0, cz)
	# floor ledges and corner pilasters
	var y := 4.0
	while y < h - 0.5:
		props.add_box(trim, Transform3D(B * Basis.from_scale(Vector3(w + 0.36, 0.16, d + 0.36)), o + Vector3(0, base + y, 0)), 180.0)
		y += 4.0
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			props.add_box(trim, Transform3D(B * Basis.from_scale(Vector3(0.7, h, 0.7)), o + B * Vector3(sx * w * 0.5, base + h * 0.5, sz * d * 0.5)))
	# roof parapet (solid, you can take cover behind it)
	var top := base + h + 0.4
	for k: int in 4:
		var along_x := k < 2
		var sgn := 1.0 if k % 2 == 0 else -1.0
		var lp := Vector3(0, top + 0.3, sgn * (d * 0.5 + 0.05)) if along_x else Vector3(sgn * (w * 0.5 + 0.05), top + 0.3, 0)
		var sz3 := Vector3(w + 0.4, 0.6, 0.3) if along_x else Vector3(0.3, 0.6, d + 0.4)
		props.add_box(trim, Transform3D(B * Basis.from_scale(sz3), o + B * lp), 220.0)
		props.collider(Transform3D(B, o + B * lp), sz3)
	var normals := [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)]
	if shops:
		# lit ground-floor shopfronts with canopies on every side
		for f: int in 4:
			var n := B * (normals[f] as Vector3)
			var nl := normals[f] as Vector3
			var face_len := w if f % 2 == 0 else d
			var off := (d if f % 2 == 0 else w) * 0.5
			var c: Color = SHOP_COLS[rng.randi() % SHOP_COLS.size()]
			var gm := Game.glow_mat(c, 1.3)
			var segs := maxi(1, int(face_len / 7.0))
			var fb := Basis(Vector3.UP, _yaw_to(-n))
			for k: int in segs:
				if rng.randf() < 0.25:
					continue
				var t := (k + 0.5) / segs - 0.5
				var lat := Vector3(nl.z, 0, -nl.x) * (t * face_len)
				var p := o + B * (nl * (off + 0.06) + lat) + Vector3(0, base + 1.6, 0)
				props.add_box(gm, Transform3D(fb * Basis.from_scale(Vector3(face_len / segs * 0.78, 2.4, 0.06)), p), 140.0)
				props.add_box(trim, Transform3D(fb * Basis.from_scale(Vector3(face_len / segs * 0.84, 0.18, 0.5)), p + Vector3(0, 1.3, 0) + n * 0.2), 140.0)
	# wall AC units
	for k: int in rng.randi_range(2, 6):
		var f2 := rng.randi() % 4
		var nl2 := normals[f2] as Vector3
		var len2 := w if f2 % 2 == 0 else d
		var off2 := (d if f2 % 2 == 0 else w) * 0.5
		var lat2 := Vector3(nl2.z, 0, -nl2.x) * rng.randf_range(-len2 * 0.4, len2 * 0.4)
		var py := 4.0 * rng.randi_range(1, maxi(1, int((h - 2.0) / 4.0))) - 1.2
		if py > h - 1.0 or py < 4.5:
			continue
		var p2 := o + B * (nl2 * (off2 + 0.25) + lat2) + Vector3(0, base + py, 0)
		props.add("ac_unit", Transform3D(Basis(Vector3.UP, _yaw_to(B * nl2)) * Basis.from_scale(Vector3(0.5, 0.5, 0.5)), p2))
	if not roofgear:
		return
	# rooftop equipment inside the perch ring
	var kinds := ["water_tank", "antenna", "dish", "vent", "ac_unit", "ac_unit", "vent"]
	var placed: Array = []
	for k: int in rng.randi_range(1, 4):
		var kind: String = kinds[rng.randi() % kinds.size()]
		var rx := maxf(0.0, w * 0.5 - 3.6)
		var rz := maxf(0.0, d * 0.5 - 3.6)
		var p3 := o + B * Vector3(rng.randf_range(-rx, rx), 0, rng.randf_range(-rz, rz)) + Vector3(0, top, 0)
		var clash := false
		for q: Vector3 in placed:
			if q.distance_to(p3) < 3.4:
				clash = true
		if clash:
			continue
		placed.append(p3)
		props.add(kind, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p3))
		var csz := Vector3(1.4, 1.2, 1.4)
		if kind == "water_tank":
			csz = Vector3(2.4, 4.3, 2.4)
		elif kind == "antenna":
			csz = Vector3(0.8, 7.5, 0.8)
		elif kind == "dish":
			csz = Vector3(0.8, 1.6, 0.8)
		props.collider(Transform3D(Basis(), p3 + Vector3(0, csz.y * 0.5, 0)), csz)




# ------------------------------------------------------------------ elevation
func slab(xf: Transform3D, sz: Vector3, m: Material, collide: bool = true) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh(sz)
	mi.material_override = m
	mi.transform = xf
	root.add_child(mi)
	if collide:
		props.collider(xf, sz)




# ------------------------------------------------------------------ landmarks
const WATER_SHADER := """
shader_type spatial;
render_mode cull_back;
uniform float night = 1.0;
void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float r = length(wp.xz - vec2(0.0));
	float w1 = sin(wp.x * 2.3 + TIME * 2.1) * cos(wp.z * 1.9 - TIME * 1.7);
	float w2 = sin((wp.x + wp.z) * 4.1 - TIME * 3.3) * 0.5;
	NORMAL = normalize(NORMAL + vec3(w1 * 0.08, 0.0, w2 * 0.08));
	ALBEDO = vec3(0.02, 0.12, 0.16);
	METALLIC = 0.2;
	ROUGHNESS = 0.04;
	SPECULAR = 0.9;
	EMISSION = vec3(0.0, 0.32, 0.42) * (0.55 + 0.45 * w1) * night;
}
"""
const JET_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;
uniform float night = 1.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5); }
void fragment() {
	float flow = fract(UV.y * 3.0 + TIME * 1.8 + h(vec2(floor(UV.x * 24.0), 0.0)));
	float streak = smoothstep(0.0, 0.5, flow) * (1.0 - smoothstep(0.5, 1.0, flow));
	float col = 0.35 + 0.65 * h(vec2(floor(UV.x * 40.0), floor(UV.y * 6.0 - TIME * 4.0)));
	vec3 tint = mix(vec3(0.55, 0.75, 0.85), vec3(0.3, 0.9, 1.0), night);
	ALBEDO = tint * (0.18 + streak * 0.5 * col);
}
"""


func _water_mat() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = WATER_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("night", 0.0 if Game.is_day else 1.0)
	return m


func _jet_mat() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = JET_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("night", 0.0 if Game.is_day else 1.0)
	return m


func _cylmesh(r_top: float, r_bot: float, hh: float, segs: int = 32, caps: bool = true) -> CylinderMesh:
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = hh
	cm.radial_segments = segs
	cm.cap_top = caps
	cm.cap_bottom = caps
	return cm


func _mi(m: Mesh, mat: Material, pos: Vector3, collide: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	root.add_child(mi)
	if collide:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		cs.shape = m.create_convex_shape()
		sb.add_child(cs)
		mi.add_child(sb)
	return mi


func _grand_fountain(cx: float, cz: float, concrete: Material) -> void:
	landmark_pts["fountain"] = Vector3(cx, 0, cz)
	var stone := Game.flat_mat(Color(0.62, 0.6, 0.58), 0.45, 0.1)
	var dark := Game.flat_mat(Color(0.1, 0.1, 0.12), 0.5, 0.3)
	var water := _water_mat()
	var jet := _jet_mat()
	var base := 0.08
	# paved circle and basin floor (shallow: you can wade in)
	_mi(_cylmesh(15.5, 15.5, 0.1, 48), concrete, Vector3(cx, base + 0.05, cz))
	_mi(_cylmesh(13.0, 13.0, 0.3, 48), dark, Vector3(cx, base + 0.15, cz), true)
	_mi(_cylmesh(12.9, 12.9, 0.04, 48), water, Vector3(cx, base + 0.52, cz))
	# rim: 32 stone segments (solid, waist high cover)
	for k: int in 32:
		var a := k * TAU / 32.0
		var p := Vector3(cx + cos(a) * 13.3, base + 0.42, cz + sin(a) * 13.3)
		box(p, Vector3(0.7, 0.85, 2.7), stone, true, -a)
	var ci := 0
	_neon_ring(Vector3(cx, base + 0.88, cz), 13.3, ci)
	_neon_ring(Vector3(cx, base + 0.55, cz), 12.6, 2)
	# three tiers of bowls on a central column with water sheets pouring over each lip
	_mi(_cylmesh(1.2, 1.6, 6.0, 20), stone, Vector3(cx, base + 3.0, cz), true)
	var tiers := [[6.0, 2.2], [3.6, 4.4], [1.8, 6.3]]
	for tr: Array in tiers:
		var r: float = tr[0]
		var y: float = tr[1]
		_mi(_cylmesh(r, r * 0.55, 0.7, 36), stone, Vector3(cx, base + y, cz), true)
		_mi(_cylmesh(r - 0.15, r - 0.15, 0.03, 36), water, Vector3(cx, base + y + 0.36, cz))
		var sheet := _mi(_cylmesh(r + 0.02, r + 0.35, y + 0.2, 36, false), jet, Vector3(cx, base + (y + 0.3) * 0.5, cz))
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# central jet and a ring of arcing jets (spray particles)
	var cj := _mi(_cylmesh(0.12, 0.35, 7.0, 12, false), jet, Vector3(cx, base + 6.6 + 3.5, cz))
	cj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var spray := CPUParticles3D.new()
	spray.amount = 160
	spray.lifetime = 1.8
	var q := QuadMesh.new()
	q.size = Vector2(0.35, 0.35)
	var sm := _fx_mat(true).duplicate() as StandardMaterial3D
	sm.albedo_color = Color(0.6, 0.85, 1.0) if not Game.is_day else Color(0.85, 0.92, 1.0)
	q.material = sm
	spray.mesh = q
	spray.direction = Vector3.UP
	spray.spread = 14.0
	spray.initial_velocity_min = 6.0
	spray.initial_velocity_max = 8.0
	spray.gravity = Vector3(0, -9.8, 0)
	spray.position = Vector3(cx, base + 13.8, cz)
	var g := Gradient.new()
	g.set_color(0, Color(0.7, 0.9, 1.0, 0.9))
	g.set_color(1, Color(0.7, 0.9, 1.0, 0.0))
	spray.color_ramp = g
	root.add_child(spray)
	for k2: int in 12:
		var a2 := k2 * TAU / 12.0
		var arc := CPUParticles3D.new()
		arc.amount = 40
		arc.lifetime = 1.3
		arc.mesh = q
		arc.direction = Vector3(-cos(a2) * 0.55, 1.0, -sin(a2) * 0.55)
		arc.spread = 3.0
		arc.initial_velocity_min = 7.5
		arc.initial_velocity_max = 8.0
		arc.gravity = Vector3(0, -9.8, 0)
		arc.color_ramp = g
		arc.position = Vector3(cx + cos(a2) * 12.2, base + 0.7, cz + sin(a2) * 12.2)
		root.add_child(arc)
		var nozzle := _mi(_cylmesh(0.18, 0.25, 0.5, 10), dark, arc.position)
		nozzle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# underwater lights + a soft glow at night
	if not Game.is_day:
		var l := OmniLight3D.new()
		l.light_color = Color(0.3, 0.85, 1.0)
		l.light_energy = 3.0
		l.omni_range = 18.0
		l.position = Vector3(cx, base + 3.0, cz)
		root.add_child(l)
	# benches and lamps around the paved circle
	for k3: int in 8:
		var a3 := k3 * TAU / 8.0 + 0.2
		var p3 := Vector3(cx + cos(a3) * 15.0, base, cz + sin(a3) * 15.0)
		var toward := Vector3(-cos(a3), 0, -sin(a3))
		if k3 % 2 == 0:
			props.add("bench", Transform3D(Basis(Vector3.UP, _yaw_to(-toward)), p3))
			props.collider(Transform3D(Basis(Vector3.UP, _yaw_to(-toward)), p3 + Vector3(0, 0.4, 0)), Vector3(1.9, 0.8, 0.5))
		else:
			props.add("planter", Transform3D(Basis(), p3))
			props.collider(Transform3D(Basis(), p3 + Vector3(0, 0.35, 0)), Vector3(1.6, 0.7, 1.6))
	plaza_pts.append(Vector3(cx, 0, cz))


func _mega_spire(cx: float, cz: float, facades: Array) -> void:
	landmark_pts["spire"] = Vector3(cx, 0, cz)
	var hh := 150.0
	var glass: Material = facades[2]
	var cm := _cylmesh(6.0, 12.5, hh, 40, true)
	_mi(cm, glass, Vector3(cx, 0.08 + hh * 0.5, cz), true)
	# glowing edges running up the eight corners
	var edge_mat := Game.glow_mat(Color(0.25, 0.9, 1.0), 3.0)
	for k: int in 8:
		var a := k * TAU / 8.0
		var b0 := Vector3(cx + cos(a) * 12.62, 0.08, cz + sin(a) * 12.62)
		var b1 := Vector3(cx + cos(a) * 6.12, 0.08 + hh, cz + sin(a) * 6.12)
		var dir := b1 - b0
		var up := dir.normalized()
		var side := up.cross(Vector3(cos(a), 0, sin(a))).normalized()
		var fwd := side.cross(up).normalized()
		var bas := Basis(side * 0.3, up * dir.length(), fwd * 0.3)
		props.add_box(edge_mat if k % 2 == 0 else Game.glow_mat(Color(1.0, 0.25, 0.65), 3.0), Transform3D(bas, (b0 + b1) * 0.5))
	# light bands every 12 m
	var y := 12.0
	while y < hh:
		var t := y / hh
		var r := lerpf(12.5, 6.0, t) + 0.08
		var band := _mi(_cylmesh(r, r + 0.02, 0.5, 40, false), Game.glow_mat(Color(1.0, 0.85, 0.55), 1.6), Vector3(cx, 0.08 + y, cz))
		band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		y += 12.0
	# holo crown: three tilted spinning rings and a beacon mast
	var hs := Shader.new()
	hs.code = HOLO3D_SHADER.replace("EMPFN", Game.EMP_GLSL)
	for k2: int in 3:
		var tm := TorusMesh.new()
		tm.inner_radius = 11.0 + k2 * 2.5
		tm.outer_radius = 11.6 + k2 * 2.5
		tm.rings = 48
		tm.ring_segments = 8
		var m := ShaderMaterial.new()
		m.shader = hs
		m.set_shader_parameter("col", [Color(0.2, 0.9, 1.0), Color(1.0, 0.2, 0.65), Color(0.7, 0.35, 1.0)][k2])
		m.set_shader_parameter("spin", 0.3 + k2 * 0.25)
		var ring := _mi(tm, m, Vector3(cx, 0.08 + hh + 6.0 + k2 * 4.0, cz))
		ring.rotation = Vector3(0.25 * (k2 - 1), 0, 0.2 * k2)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.extra_cull_margin = 20.0
	props.add("antenna", Transform3D(Basis.from_scale(Vector3(3, 3, 3)), Vector3(cx, 0.08 + hh, cz)))
	# lit atrium entrance canopies on the four sides
	for f: int in 4:
		var n := [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)][f] as Vector3
		var p := Vector3(cx, 3.2, cz) + n * 12.8
		props.add_box(Game.glow_mat(Color(1.0, 0.85, 0.6), 1.6), Transform3D(Basis(Vector3.UP, _yaw_to(n)) * Basis.from_scale(Vector3(7.0, 5.0, 0.1)), p + Vector3(0, -0.6, 0)), 260.0)
		props.add_box(Game.flat_mat(Color(0.08, 0.08, 0.1), 0.4, 0.6), Transform3D(Basis(Vector3.UP, _yaw_to(n)) * Basis.from_scale(Vector3(9.0, 0.35, 3.0)), p + Vector3(0, 2.3, 0) + n * 1.4), 260.0)


func _monument(p: Vector3) -> void:
	landmark_pts["monument"] = p
	var stone := Game.flat_mat(Color(0.08, 0.08, 0.1), 0.15, 0.7)
	var ob := _mi(_cylmesh(0.35, 1.3, 18.0, 4), stone, p + Vector3(0, 9.0, 0), true)
	ob.rotation.y = PI * 0.25
	var plinth := _mi(_cylmesh(2.2, 2.6, 0.6, 4), stone, p + Vector3(0, 0.3, 0), true)
	plinth.rotation.y = PI * 0.25
	var hs := Shader.new()
	hs.code = HOLO3D_SHADER.replace("EMPFN", Game.EMP_GLSL)
	for k: int in 2:
		var tm := TorusMesh.new()
		tm.inner_radius = 2.6 + k
		tm.outer_radius = 2.9 + k
		tm.rings = 32
		tm.ring_segments = 6
		var m := ShaderMaterial.new()
		m.shader = hs
		m.set_shader_parameter("col", Color(1.0, 0.75, 0.3) if k == 0 else Color(0.3, 0.9, 1.0))
		m.set_shader_parameter("spin", 0.6 - k * 0.9)
		var ring := _mi(tm, m, p + Vector3(0, 7.0 + k * 4.0, 0))
		ring.rotation = Vector3(0.3, 0, 0.15 * k)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	props.add_box(Game.glow_mat(Color(1.0, 0.8, 0.4), 4.0), Transform3D(Basis.from_scale(Vector3(0.3, 0.3, 0.3)), p + Vector3(0, 18.1, 0)))


func node_pos(i: int) -> Vector3:
	return net.pts[i]


func nearest_node(p: Vector3) -> int:
	return net.nearest(p)


static func _sstep(a: float, b: float, x: float) -> float:
	var t := clampf((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


## Natural ground height before roads are cut in: two hills, a sunken basin, gentle noise,
## flat at the spawn edges, and flat lots for landmarks/parks/plazas.
func raw_h(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var h := 22.0 * exp(-p.distance_squared_to(hill_a) / 7400.0)
	h += 16.0 * exp(-p.distance_squared_to(hill_b) / 4200.0)
	h -= 9.0 * exp(-p.distance_squared_to(basin) / 3600.0)
	# a long ridge and a knoll across the middle districts break up the sight lines
	var rd := absf((p - Vector2(size * 0.5, size * 0.5)).dot(Vector2(0.8, -0.6)) - size * 0.08)
	h += 9.0 * exp(-rd * rd / 1400.0) * _sstep(0.0, 90.0, size * 0.5 - absf(p.y - size * 0.5) + 60.0)
	h += 12.0 * exp(-p.distance_squared_to(Vector2(size * 0.72, size * 0.7)) / 3000.0)
	h += _noise.get_noise_2d(x, z) * 5.5
	h *= _sstep(0.0, 48.0, x) * _sstep(0.0, 48.0, size - x) * _sstep(0.0, 30.0, z) * _sstep(0.0, 30.0, size - z)
	if x < 0.0:
		h += Outskirts.woods_h(_noise, x, z)
	elif x > size:
		h += Outskirts.beach_h(_noise, x - size, z)
	for pd: Array in pads:
		var c: Vector2 = pd[0]
		var half: float = pd[1]
		var m := maxf(absf(x - c.x), absf(z - c.y))
		if m < half:
			h = float(pd[2])
		elif m < half + 12.0:
			h = lerpf(float(pd[2]), h, _sstep(half, half + 12.0, m))
	return h


func build(parent: Node3D, seed_value: int) -> void:
	rng.seed = seed_value
	seed(seed_value)
	_noise.seed = seed_value
	_noise.frequency = 0.012
	_noise.fractal_octaves = 3
	root = Node3D.new()
	root.name = "City"
	parent.add_child(root)

	neon_xf.clear()
	holo_xf.clear()
	for c in NEON:
		neon_xf.append([])
	for i: int in 6:
		holo_xf.append([])
	pool_xf.clear()
	projectors.clear()
	banner_xf.clear()
	ticker_xf.clear()
	roof_holos.clear()
	lamp_lights.clear()
	bldgs.clear()
	plaza_pts.clear()
	park_pts.clear()
	bridge_pts.clear()
	landmark_pts.clear()
	foot.clear()
	pads.clear()
	props = PropKit.new(root)
	outskirts = Outskirts.new(self)
	Foliage.reset()
	wet_mats.clear()
	_path_nodes.clear()
	var asphalt := Game.mat("asphalt", Color(0.2, 0.2, 0.21), 7.0, 0.72, Color(0.92, 0.92, 0.95))
	asphalt.metallic = 0.0
	var sidewalk := Game.mat("sidewalk", Color(0.6, 0.59, 0.56), 4.0, 0.9)
	var concrete := Game.mat("concrete", Color(0.55, 0.54, 0.52), 4.0, 0.9)
	var grass := Game.mat("grass", Color(0.25, 0.37, 0.17), 4.0, 1.0)
	var roof := Game.mat("roof", Color(0.3, 0.29, 0.28), 4.0, 1.0)
	var facades: Array = [
		Game.mat("facade_1", Color(0.5, 0.25, 0.19), 8.0, 0.85),
		Game.mat("facade_2", Color(0.55, 0.54, 0.52), 8.0, 0.85),
		Game.mat("facade_3", Color(0.3, 0.36, 0.42), 8.0, 0.35),
		Game.mat("facade_4", Color(0.66, 0.58, 0.45), 8.0, 0.85),
		Game.mat("facade_5", Color(0.36, 0.33, 0.31), 8.0, 0.85),
		Game.mat("facade_6", Color(0.58, 0.57, 0.55), 8.0, 0.9),
		Game.mat("facade_7", Color(0.2, 0.21, 0.24), 8.0, 0.5),
		Game.mat("facade_8", Color(0.8, 0.73, 0.62), 8.0, 0.9),
	]
	# deep backdrop ground far below (horizon fill beyond the walls)
	box(Vector3(size * 0.5, -12.5, size * 0.5), Vector3(size + 600.0, 1.0, size + 600.0), concrete, false, 0.0, false)

	var lots := _layout()
	net.sink = 0.3
	net.finalize(raw_h)
	net.build_heights(-Outskirts.WOODS - Outskirts.EXTRA_W, -90.0, size + Outskirts.EXTRA_E, size + 90.0, 3.0, raw_h)
	_ground(sidewalk, asphalt, grass)

	# landmark lots
	var fountain_lot: Array = lots["fountain"]
	if not fountain_lot.is_empty():
		_capture(func() -> void: _grand_fountain(0.0, 0.0, concrete), _lot_xf(fountain_lot))
		_lot_foot(fountain_lot, Color(0.25, 0.6, 0.85, 0.55))
	var tower_lot: Array = lots["tower"]
	if not tower_lot.is_empty():
		Skyscraper.new(self, tower_lot[0] as Vector2, float(tower_lot[2])).build()

	var spire_lot: Array = lots["spire"]
	if not spire_lot.is_empty():
		_capture(func() -> void: _mega_spire(0.0, 0.0, facades), _lot_xf(spire_lot))
		_lot_foot(spire_lot, Color(0.6, 0.35, 0.9, 0.6))
	for pl: Array in lots["parks"]:
		box(Vector3(pl[0].x, float(pl[2]) + 0.04, pl[0].y), Vector3(float(pl[1]) * 2.0, 0.08, float(pl[1]) * 2.0), grass, false, 0.0, false)
		_capture(func() -> void: _park(0.0, 0.0, grass), _lot_xf(pl))
		_lot_foot(pl, Color(0.2, 0.5, 0.25, 0.6))
	for pz: Array in lots["plazas"]:
		_capture(func() -> void: _plaza(0.0, 0.0, concrete, sidewalk), _lot_xf(pz))
		_lot_foot(pz, Color(0.45, 0.45, 0.5, 0.6))
	_buildings(facades, roof)
	_road_props()
	_path_trees()
	_grass()
	_craters()
	_skybridges()
	outskirts.build()             # sea, pier, boats, beach, woods and both spawn camps
	_boundary(concrete, facades)
	_finish_neon()
	_finish_holos()
	_hover_traffic()
	props.finish(root)
	print("CITY nodes ", net.pts.size(), " roads ", net.roads.size(), " lamps ", lamp_lights.size(), " buildings ", bldgs.size())


# ------------------------------------------------------------------ layout
## Jittered lattice of junctions joined by curved and S-bending roads, a few lattice edges dropped
## to make big irregular blocks, winding footpaths cutting through some blocks, and lots reserved
## for the fountain, the spire, parks and plazas. Returns the reserved lots.
func _layout() -> Dictionary:
	net = RoadNet.new()
	_placed.clear()
	bridges.clear()
	var P := (size - 16.0) / float(LAT)
	var lp: Array = []
	for i: int in LAT + 1:
		var col: Array = []
		for j: int in LAT + 1:
			var x := 8.0 + i * P
			var z := 8.0 + j * P
			var bi := i == 0 or i == LAT
			var bj := j == 0 or j == LAT
			if not bi:
				x += rng.randf_range(-12.0, 12.0) if bj else rng.randf_range(-20.0, 20.0)
			if not bj:
				z += rng.randf_range(-12.0, 12.0) if bi else rng.randf_range(-20.0, 20.0)
			col.append(Vector2(x, z))
		lp.append(col)
	# lattice edges; drop some interior ones while keeping everything connected
	var edges: Array = []
	for i2: int in LAT + 1:
		for j2: int in LAT + 1:
			if i2 < LAT:
				edges.append([Vector2i(i2, j2), Vector2i(i2 + 1, j2)])
			if j2 < LAT:
				edges.append([Vector2i(i2, j2), Vector2i(i2, j2 + 1)])
	var alive: Dictionary = {}
	for e: Array in edges:
		alive[_ekey(e[0], e[1])] = true
	var order := range(edges.size())
	order.shuffle()
	var dropped := 0
	for k: int in order:
		var e2: Array = edges[k]
		# drop more east-west links than north-south ones so no street runs spawn to spawn
		var horiz := (e2[0] as Vector2i).y == (e2[1] as Vector2i).y
		if _is_border(e2[0], e2[1]) or dropped >= 20 or rng.randf() > (0.5 if horiz else 0.22):
			continue
		alive.erase(_ekey(e2[0], e2[1]))
		if _lattice_connected(alive):
			dropped += 1
		else:
			alive[_ekey(e2[0], e2[1])] = true
	# road polylines
	var edge_poly: Dictionary = {}
	var edge_pair: Dictionary = {}
	var edge_idx: Dictionary = {}
	var centre := Vector2(size, size) * 0.5
	for e3: Array in edges:
		var a: Vector2i = e3[0]
		var b: Vector2i = e3[1]
		if not alive.has(_ekey(a, b)):
			continue
		var A: Vector2 = lp[a.x][a.y]
		var B: Vector2 = lp[b.x][b.y]
		var d := B - A
		var perp := Vector2(-d.y, d.x).normalized()
		var poly: PackedVector2Array
		var horizontal := a.y == b.y
		var main := (horizontal and (a.y == 2 or a.y == 6)) or (not horizontal and a.x == 4)
		var hwr := 8.0 if main else 6.0
		# pick the shape once, then relax it until it clears every road already laid (sidewalks included)
		var style := 0
		var amt := 0.0
		if _is_border(a, b):
			var inward := 1.0 if perp.dot(centre - (A + B) * 0.5) > 0.0 else -1.0
			amt = inward * rng.randf_range(0.0, 0.07)
		elif rng.randf() < 0.45 and not main:
			style = 1
			amt = rng.randf_range(0.09, 0.14)
		else:
			amt = rng.randf_range(0.12, 0.26) * (1.0 if rng.randf() < 0.5 else -1.0)
			if main:
				amt *= 0.75
		for k: float in [1.0, 0.7, 0.45, 0.25, 0.1, 0.0]:
			if style == 1 and k > 0.0:
				poly = RoadNet.wiggle(A, B, d.length() * amt * k, 2.0, 0.0, 36)
			else:
				poly = RoadNet.bezier(A, (A + B) * 0.5 + perp * d.length() * amt * k, B)
			if _road_fits(poly, hwr, A, B, 2.0 * Streets.SW + 1.0):
				break
		_placed.append([RoadNet.resample(poly, 3.0), hwr, A, B])
		edge_poly[_ekey(a, b)] = poly
		edge_pair[_ekey(a, b)] = [a, b, hwr]
		edge_idx[_ekey(a, b)] = _placed.size() - 1
		net.add_road(poly, hwr, RoadNet.KIND_MAIN if main else RoadNet.KIND_STREET)
	outskirts.add_roads(lp)       # winding road out through the woods
	# cells: centres and whether all four sides survived
	var cells: Array = []
	for ci: int in LAT:
		for cj: int in LAT:
			var c0: Vector2 = lp[ci][cj]
			var c1: Vector2 = lp[ci + 1][cj]
			var c2: Vector2 = lp[ci][cj + 1]
			var c3: Vector2 = lp[ci + 1][cj + 1]
			var intact := alive.has(_ekey(Vector2i(ci, cj), Vector2i(ci + 1, cj))) and alive.has(_ekey(Vector2i(ci, cj), Vector2i(ci, cj + 1))) \
				and alive.has(_ekey(Vector2i(ci + 1, cj), Vector2i(ci + 1, cj + 1))) and alive.has(_ekey(Vector2i(ci, cj + 1), Vector2i(ci + 1, cj + 1)))
			cells.append({"c": (c0 + c1 + c2 + c3) * 0.25, "ij": Vector2i(ci, cj), "intact": intact, "corners": [c0, c1, c2, c3], "used": false})
	# reserve lots (need room for a 36 m square)
	var lots := {"parks": [], "plazas": []}
	var fl := _pick_lot(cells, Vector2(size * 0.5, size * 0.62), 20.0)
	lots["fountain"] = fl
	var sl := _pick_lot(cells, Vector2(size * 0.56, size * 0.3), 20.0)
	lots["spire"] = sl
	lots["tower"] = _pick_lot(cells, Vector2(size * 0.4, size * 0.46), 17.0)
	for k2: int in 3:
		var pk := _pick_lot(cells, Vector2(rng.randf_range(0.2, 0.8), rng.randf_range(0.2, 0.8)) * size, 19.0)
		if not pk.is_empty():
			lots["parks"].append(pk)
	for k3: int in 3:
		var pz := _pick_lot(cells, Vector2(rng.randf_range(0.2, 0.8), rng.randf_range(0.2, 0.8)) * size, 15.0)
		if not pz.is_empty():
			lots["plazas"].append(pz)
	basin = (fl[0] as Vector2) if not fl.is_empty() else Vector2(size * 0.5, size * 0.62)
	hill_a = (sl[0] as Vector2) if not sl.is_empty() else Vector2(size * 0.56, size * 0.3)
	hill_b = ((lots["parks"][0] as Array)[0] as Vector2) if not (lots["parks"] as Array).is_empty() else Vector2(size * 0.27, size * 0.72)
	# lot heights come from the natural ground (in order, so later lots see earlier ones)
	for key: String in ["fountain", "spire", "tower"]:
		var lot: Array = lots[key]
		if not lot.is_empty():
			lot.append(raw_h(lot[0].x, lot[0].y))
			pads.append(lot)
	for key2: String in ["parks", "plazas"]:
		for lot2: Array in lots[key2]:
			lot2.append(raw_h(lot2[0].x, lot2[0].y))
			pads.append(lot2)
	# overpasses: a road that climbs over a street on a deck, through the blocks either side
	var cell_at: Dictionary = {}
	for cl: Dictionary in cells:
		cell_at[cl["ij"]] = cl
	var ekeys: Array = edge_pair.keys()
	for i9: int in ekeys.size():
		var j9 := rng.randi_range(i9, ekeys.size() - 1)
		var tmp9: Variant = ekeys[i9]
		ekeys[i9] = ekeys[j9]
		ekeys[j9] = tmp9
	for ek: Variant in ekeys:
		if bridges.size() >= 3:
			break
		var ep: Array = edge_pair[ek]
		var ea: Vector2i = ep[0]
		var eb: Vector2i = ep[1]
		if _is_border(ea, eb):
			continue
		var vert := ea.x == eb.x
		var lo := Vector2i(ea.x, mini(ea.y, eb.y)) if vert else Vector2i(mini(ea.x, eb.x), ea.y)
		var c1: Vector2i = lo - Vector2i(1, 0) if vert else lo - Vector2i(0, 1)
		var c2: Vector2i = lo
		if not cell_at.has(c1) or not cell_at.has(c2) or bool(cell_at[c1]["used"]) or bool(cell_at[c2]["used"]):
			continue
		var k1 := _ekey(lo - Vector2i(1, 0), lo + Vector2i(-1, 1)) if vert else _ekey(lo - Vector2i(0, 1), lo + Vector2i(1, -1))
		var k2b := _ekey(lo + Vector2i(1, 0), lo + Vector2i(1, 1)) if vert else _ekey(lo + Vector2i(0, 1), lo + Vector2i(1, 1))
		if not edge_poly.has(k1) or not edge_poly.has(k2b):
			continue
		var s1: PackedVector2Array = edge_poly[k1]
		var s0: PackedVector2Array = edge_poly[ek]
		var s2: PackedVector2Array = edge_poly[k2b]
		var p1 := s1[s1.size() / 2]
		var mm := s0[s0.size() / 2]
		var p2 := s2[s2.size() / 2]
		var bp := RoadNet.bezier(p1, mm * 2.0 - (p1 + p2) * 0.5, p2)
		var rs := RoadNet.resample(bp, 1.0)
		var total := 0.0
		var s_m := 0.0
		var bestm := INF
		for q9: int in rs.size():
			if q9 > 0:
				total += rs[q9].distance_to(rs[q9 - 1])
			var dm := rs[q9].distance_to(mm)
			if dm < bestm:
				bestm = dm
				s_m = total
		var d0 := float(ep[2]) + Streets.SW + 4.0
		var rl := 30.0
		if s_m < d0 + rl + 8.0 or total - s_m < d0 + rl + 8.0:
			continue
		if not _road_fits(bp, 4.0, p1, p2, 2.5, 14.0, [int(edge_idx[ek])]):
			continue
		var deck_y := raw_h(mm.x, mm.y) + 7.5
		var ln := total
		var sm2 := s_m
		var prof := func(q: Vector2, t: float) -> float:
			var g := raw_h(q.x, q.y)
			var dd := absf(t * ln - sm2)
			if dd <= d0:
				return deck_y
			if dd < d0 + rl:
				var u := (dd - d0) / rl
				return maxf(lerpf(deck_y, g, u * u * (3.0 - 2.0 * u)), g)
			return g
		net.add_road(bp, 4.0, RoadNet.KIND_BRIDGE, false, 3.0, prof)
		_placed.append([RoadNet.resample(bp, 3.0), 4.0, p1, p2])
		cell_at[c1]["used"] = true
		cell_at[c2]["used"] = true
		var ax := (p2 - p1).normalized()
		bridges.append({"m": mm, "axis": ax, "d0": d0, "rl": rl, "deck_y": deck_y, "s0": s0, "a": mm - ax * (d0 + rl * 0.6), "b": mm + ax * (d0 + rl * 0.6), "poly": RoadNet.resample(bp, 3.0)})
	# winding footpaths cutting diagonally through some of the remaining blocks
	for cell: Dictionary in cells:
		if bool(cell["used"]) or not bool(cell["intact"]) or rng.randf() > 0.4:
			continue
		var cs: Array = cell["corners"]
		var flip := rng.randf() < 0.5
		var pa: Vector2 = cs[0] if not flip else cs[1]
		var pb: Vector2 = cs[3] if not flip else cs[2]
		var amp := rng.randf_range(5.0, 9.0)
		var waves := float(rng.randi_range(2, 4))
		var ph := rng.randf() * PI
		for k2: float in [1.0, 0.6, 0.3, 0.0]:
			var fp := RoadNet.wiggle(pa, pb, amp * k2, waves, ph, 40)
			if _road_fits(fp, 2.6, pa, pb, Streets.SW + 1.0):
				net.add_road(fp, 2.6, RoadNet.KIND_PATH)
				_placed.append([RoadNet.resample(fp, 3.0), 2.6, pa, pb])
				cell["used"] = true
				break
	# back alleys: narrow lanes with a dog-leg, cutting a block from one street to the opposite one
	for cell2: Dictionary in cells:
		if bool(cell2["used"]) or rng.randf() > 0.65:
			continue
		var ij: Vector2i = cell2["ij"]
		var ew := rng.randf() < 0.5
		var k1 := _ekey(ij, ij + Vector2i(0, 1)) if ew else _ekey(ij, ij + Vector2i(1, 0))
		var k2 := _ekey(ij + Vector2i(1, 0), ij + Vector2i(1, 1)) if ew else _ekey(ij + Vector2i(0, 1), ij + Vector2i(1, 1))
		if not edge_poly.has(k1) or not edge_poly.has(k2):
			ew = not ew
			k1 = _ekey(ij, ij + Vector2i(0, 1)) if ew else _ekey(ij, ij + Vector2i(1, 0))
			k2 = _ekey(ij + Vector2i(1, 0), ij + Vector2i(1, 1)) if ew else _ekey(ij + Vector2i(0, 1), ij + Vector2i(1, 1))
			if not edge_poly.has(k1) or not edge_poly.has(k2):
				continue
		var e1: PackedVector2Array = edge_poly[k1]
		var e2p: PackedVector2Array = edge_poly[k2]
		for tries: int in 4:
			var q0 := e1[clampi(int(e1.size() * rng.randf_range(0.3, 0.7)), 1, e1.size() - 2)]
			var q3 := e2p[clampi(int(e2p.size() * rng.randf_range(0.3, 0.7)), 1, e2p.size() - 2)]
			var dq := q3 - q0
			var pq := Vector2(-dq.y, dq.x).normalized() * rng.randf_range(6.0, 13.0) * (1.0 if rng.randf() < 0.5 else -1.0)
			var al := PackedVector2Array([q0, q0.lerp(q3, 0.3), q0.lerp(q3, 0.4) + pq, q0.lerp(q3, 0.6) + pq, q0.lerp(q3, 0.7), q3])
			if _road_fits(al, 2.3, q0, q3, Streets.SW + 0.6, 14.0):
				net.add_road(al, 2.3, RoadNet.KIND_ALLEY, true, 4.0)
				_placed.append([RoadNet.resample(al, 3.0), 2.3, q0, q3])
				cell2["used"] = true
				break
	return lots


## True when the road stays clear of every road already laid (edge-to-edge gap), except near the junctions it
## shares with them, and leaves each shared junction at a clear angle from the roads already there.
func _road_fits(poly: PackedVector2Array, h: float, A: Vector2, B: Vector2, gap: float, end_skip: float = 0.0, ignore: Array = []) -> bool:
	var rp := RoadNet.resample(poly, 3.0)
	if rp.size() < 3:
		return true
	var bb := Rect2(rp[0], Vector2.ZERO)
	for q0: Vector2 in rp:
		bb = bb.expand(q0)
	for pi: int in _placed.size():
		if ignore.has(pi):
			continue
		var pr: Array = _placed[pi]
		var other: PackedVector2Array = pr[0]
		var oh := float(pr[1])
		var need := h + oh + gap
		var ob := Rect2(other[0], Vector2.ZERO)
		for q1: Vector2 in other:
			ob = ob.expand(q1)
		if not ob.grow(need).intersects(bb):
			continue
		var shared: Array = []
		for e: Vector2 in [pr[2] as Vector2, pr[3] as Vector2]:
			if e.distance_to(A) < 1.0 or e.distance_to(B) < 1.0:
				shared.append(e)
		# leaving a shared junction: the two roads must split at a clear angle
		for e2: Vector2 in shared:
			var mine := _dir_from(rp, e2)
			var theirs := _dir_from(other, e2)
			if mine.dot(theirs) > cos(0.75):
				return false
		for q: Vector2 in rp:
			var skip := end_skip > 0.0 and (q.distance_to(A) < end_skip or q.distance_to(B) < end_skip)
			for e3: Vector2 in shared:
				if q.distance_to(e3) < need + 12.0:
					skip = true
			if skip:
				continue
			for i: int in other.size() - 1:
				if RoadNet._seg_dist(q, other[i], other[i + 1]) < need:
					return false
	return true


static func _dir_from(p: PackedVector2Array, e: Vector2) -> Vector2:
	var near0 := p[0].distance_to(e) < p[p.size() - 1].distance_to(e)
	var q := p[mini(3, p.size() - 1)] if near0 else p[maxi(p.size() - 4, 0)]
	return (q - e).normalized()


static func _ekey(a: Vector2i, b: Vector2i) -> String:
	return "%d_%d_%d_%d" % [a.x, a.y, b.x, b.y]


func _is_border(a: Vector2i, b: Vector2i) -> bool:
	return (a.x == b.x and (a.x == 0 or a.x == LAT)) or (a.y == b.y and (a.y == 0 or a.y == LAT))


func _lattice_connected(alive: Dictionary) -> bool:
	var seen := {Vector2i.ZERO: true}
	var q: Array = [Vector2i.ZERO]
	while not q.is_empty():
		var c: Vector2i = q.pop_back()
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := c + d
			if n.x < 0 or n.y < 0 or n.x > LAT or n.y > LAT or seen.has(n):
				continue
			var key := _ekey(c, n) if (d.x > 0 or d.y > 0) else _ekey(n, c)
			if alive.has(key):
				seen[n] = true
				q.append(n)
	return seen.size() == (LAT + 1) * (LAT + 1)


## Picks the unused cell nearest a target whose centre square of the given half size is clear of roads.
func _pick_lot(cells: Array, target: Vector2, half: float) -> Array:
	var order: Array = cells.duplicate()
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["c"] as Vector2).distance_squared_to(target) < (b["c"] as Vector2).distance_squared_to(target))
	for cell: Dictionary in order:
		if bool(cell["used"]):
			continue
		var ij: Vector2i = cell["ij"]
		if ij.x == 0 or ij.y == 0 or ij.x == LAT - 1 or ij.y == LAT - 1:
			continue
		var c: Vector2 = cell["c"]
		# nudge the lot around the cell centre to find a clear spot
		for t: int in 9:
			var cc := c + Vector2((t % 3) - 1, (t / 3) - 1) * 5.0
			var ok := true
			for k: int in 8:
				var a := k * TAU / 8.0
				var off := Vector2(cos(a), sin(a))
				off = off / maxf(absf(off.x), absf(off.y)) * half
				if net.clearance(cc + off, 3.0) < 3.0:
					ok = false
					break
			if ok:
				cell["used"] = true
				return [cc, half]
	return []


func _lot_xf(lot: Array) -> Transform3D:
	return Transform3D(Basis(), Vector3(lot[0].x, float(lot[2]), lot[0].y))


func _lot_foot(lot: Array, col: Color) -> void:
	if lot.is_empty():
		return
	var c: Vector2 = lot[0]
	var h: float = lot[1]
	foot.append([PackedVector2Array([c + Vector2(-h, -h), c + Vector2(h, -h), c + Vector2(h, h), c + Vector2(-h, h)]), col])


# ------------------------------------------------------------------ ground + road surfaces
func _ground(sidewalk: Material, asphalt: Material, grass: Material) -> void:
	# textured ground: paving on the flats, grass and worn dirt on the banks (falls back if no textures)
	var tm: Material
	if Game.textures.has("ground_paving"):
		tm = Look.terrain_material()
	else:
		var tsm := (sidewalk as StandardMaterial3D).duplicate() as StandardMaterial3D
		tsm.vertex_color_use_as_albedo = true
		tm = tsm
	var am := (asphalt as StandardMaterial3D).duplicate() as StandardMaterial3D
	var sw := (sidewalk as StandardMaterial3D).duplicate() as StandardMaterial3D
	# streets: smoothed, trimmed at junctions, joined by kerbed junction plates, raised sidewalks + dressing
	streets = Streets.new(self)
	streets.build(am, sw)
	Overpass.build(self, am)
	print("OVERPASS %d built" % bridges.size())
	# cut the ground under every road surface so no terrain pokes through, then mesh it
	streets.carve()
	outskirts.ground(tm)          # city ground, woods floor, beach and sea bed
	if tm is StandardMaterial3D:
		wet_mats.append([tm, (tm as StandardMaterial3D).roughness, (tm as StandardMaterial3D).albedo_color, 0.55])
	else:
		wet_mats.append([tm, 0.0, Color.WHITE, 0.0])
	for wm: StandardMaterial3D in [am, sw]:
		wet_mats.append([wm, wm.roughness, wm.albedo_color, 0.06])
	var path_m := Game.flat_mat(Color(0.42, 0.38, 0.34), 0.9)
	net.ribbon(root, [RoadNet.KIND_PATH], 0.0, 0.1, path_m)
	net.ribbon(root, [RoadNet.KIND_PATH], 0.45, 0.09, Game.flat_mat(Color(0.58, 0.56, 0.52), 0.9))   # paver edging
	var alley_m := (asphalt as StandardMaterial3D).duplicate() as StandardMaterial3D
	alley_m.albedo_color = alley_m.albedo_color.darkened(0.25)
	net.ribbon(root, [RoadNet.KIND_ALLEY], 0.0, 0.1, alley_m)
	net.ribbon(root, [RoadNet.KIND_ALLEY], 0.5, 0.09, Game.flat_mat(Color(0.4, 0.39, 0.38), 0.9))     # gutters
	wet_mats.append([alley_m, alley_m.roughness, alley_m.albedo_color, 0.06])


## Paved flats, green embankments where the ground was cut or filled.
func _ground_col(_x: float, _z: float, _h: float, n: Vector3) -> Color:
	var steep := clampf((1.0 - n.y) * 9.0 - 0.15, 0.0, 1.0)
	return Color(0.46, 0.46, 0.48).lerp(Color(0.3, 0.45, 0.24), steep).lerp(Color(0.45, 0.4, 0.33), steep * 0.25)


# ------------------------------------------------------------------ placing pieces with a transform
## Runs a builder written in local coordinates (centred on 0,0 at ground 0) and moves everything
## it created into place with T (lift onto the terrain, turn to face the road).
func _capture(builder: Callable, T: Transform3D) -> void:
	var n_child := root.get_child_count()
	var nsz: Array = []
	for a: Array in neon_xf:
		nsz.append(a.size())
	var hsz: Array = []
	for a2: Array in holo_xf:
		hsz.append(a2.size())
	var lists := [banner_xf, ticker_xf, pool_xf, lamp_lights, roof_holos, projectors, perches, bldgs, plaza_pts, park_pts]
	var lsz: Array = []
	for l: Array in lists:
		lsz.append(l.size())
	var lm_keys := landmark_pts.keys()
	props.xform = T
	builder.call()
	props.xform = Transform3D.IDENTITY
	for i: int in range(n_child, root.get_child_count()):
		var nd := root.get_child(i)
		if nd is Node3D:
			(nd as Node3D).transform = T * (nd as Node3D).transform
	for ci: int in neon_xf.size():
		var arr: Array = neon_xf[ci]
		for i2: int in range(int(nsz[ci]), arr.size()):
			arr[i2] = T * (arr[i2] as Transform3D)
	for hi: int in holo_xf.size():
		var arr2: Array = holo_xf[hi]
		for i3: int in range(int(hsz[hi]), arr2.size()):
			arr2[i3] = T * (arr2[i3] as Transform3D)
	var yaw := T.basis.get_euler().y
	for li: int in lists.size():
		var l2: Array = lists[li]
		for i4: int in range(int(lsz[li]), l2.size()):
			l2[i4] = _xf_any(T, l2[i4], yaw)
	for key in landmark_pts.keys():
		if not lm_keys.has(key):
			landmark_pts[key] = T * (landmark_pts[key] as Vector3)


func _xf_any(T: Transform3D, v, yaw: float):
	if v is Transform3D:
		return T * (v as Transform3D)
	if v is Vector3:
		return T * (v as Vector3)
	if v is Array:
		var a: Array = (v as Array).duplicate()
		a[0] = _xf_any(T, a[0], yaw)
		return a
	if v is Dictionary:
		var d: Dictionary = (v as Dictionary).duplicate()
		if d.has("pos"):
			d["pos"] = T * (d["pos"] as Vector3)
		if d.has("yaw"):
			d["yaw"] = float(d["yaw"]) + yaw
		if d.has("node"):
			var fw := Vector3(-sin(float(d["yaw"])), 0, -cos(float(d["yaw"])))
			d["node"] = net.nearest((d["pos"] as Vector3) + fw * 14.0)
		if d.has("cx"):
			var c := T * Vector3(float(d["cx"]), 0.0, float(d["cz"]))
			d["cx"] = c.x
			d["cz"] = c.z
			d["y"] = c.y
			d["yaw"] = yaw
		return d
	return v


# ------------------------------------------------------------------ buildings
func _buildings(facades: Array, roof: Material) -> void:
	var placed: Array = []      # [centre Vector2, half Vector2, yaw]
	var grid: Dictionary = {}
	var cands: Array = []
	var step := 8.0
	var x := 12.0
	while x < size - 12.0:
		var z := 12.0
		while z < size - 12.0:
			cands.append(Vector2(x + rng.randf_range(-2.5, 2.5), z + rng.randf_range(-2.5, 2.5)))
			z += step
		x += step
	# two passes: blocks of big and mid-size buildings first, then narrow infill to close the gaps and line alleys
	for pass_i: int in 2:
		cands.shuffle()
		for c: Vector2 in cands:
			var n := net.nearest(Vector3(c.x, 0, c.y))
			var nb: PackedInt32Array = net.adj[n]
			var dir := Vector2(1, 0)
			if not nb.is_empty():
				var q := net.pts[nb[0]] - net.pts[n]
				dir = Vector2(q.x, q.z).normalized()
			var yaw := atan2(-dir.x, -dir.y)
			var w := 0.0
			var d := 0.0
			if pass_i == 0:
				var big := rng.randf() < 0.25
				w = rng.randf_range(22.0, 30.0) if big else rng.randf_range(10.0, 20.0)
				d = rng.randf_range(22.0, 30.0) if big else rng.randf_range(10.0, 20.0)
			else:
				w = rng.randf_range(6.5, 11.0)
				d = rng.randf_range(8.0, 15.0)
			var half := Vector2(w, d) * 0.5
			var ax := Vector2(cos(yaw), -sin(yaw))
			var az := Vector2(sin(yaw), cos(yaw))
			var ok := true
			var hmin := INF
			var hmax := -INF
			for k: int in 9:
				var sx := float(k % 3) - 1.0
				var sz := float(k / 3) - 1.0
				var p := c + ax * sx * half.x + az * sz * half.y
				if p.x < 4.0 or p.y < 4.0 or p.x > size - 4.0 or p.y > size - 4.0:
					ok = false
					break
				if net.road_excess(p.x, p.y) < net.flat_pad - (0.6 if pass_i == 0 else 1.2):
					ok = false
					break
				if k == 4 and not bridges.is_empty() and bridge_dist(p) < maxf(half.x, half.y) * 1.42 + 6.5:
					ok = false
					break
				for pd: Array in pads:
					var pc: Vector2 = pd[0]
					var ph: float = float(pd[1]) + 3.0
					if absf(p.x - pc.x) < ph and absf(p.y - pc.y) < ph:
						ok = false
						break
				if not ok:
					break
				var hh := net.height_at(p.x, p.y)
				hmin = minf(hmin, hh)
				hmax = maxf(hmax, hh)
			# hillside buildings are fine: they sit on their lowest corner and dig into the slope
			if not ok or hmax - hmin > (12.0 if pass_i == 0 else 8.0):
				continue
			var gk := Vector2i(floori(c.x / 40.0), floori(c.y / 40.0))
			var gap := 1.5 if pass_i == 0 else 0.9
			for gx: int in range(gk.x - 1, gk.x + 2):
				for gz: int in range(gk.y - 1, gk.y + 2):
					for oi: int in (grid.get(Vector2i(gx, gz), []) as Array):
						var o: Array = placed[oi]
						if _obb_overlap(c, half + Vector2(gap, gap), yaw, o[0], o[1], o[2]):
							ok = false
							break
					if not ok:
						break
				if not ok:
					break
			if not ok:
				continue
			placed.append([c, half, yaw, hmin - 0.3])
			if not grid.has(gk):
				grid[gk] = []
			(grid[gk] as Array).append(placed.size() - 1)
	print("CITY buildings placed ", placed.size())
	# a handful are bombed-out ruins
	var ruins := {}
	while ruins.size() < mini(6, placed.size()):
		ruins[rng.randi() % placed.size()] = true
	for bi: int in placed.size():
		var b: Array = placed[bi]
		var c2: Vector2 = b[0]
		var h2: Vector2 = b[1]
		var yaw2: float = b[2]
		var hscale := 0.65 + 0.95 * exp(-c2.distance_squared_to(hill_a) / 17000.0)
		_make_ruin = ruins.has(bi)
		var T := Transform3D(Basis(Vector3.UP, yaw2), Vector3(c2.x, float(b[3]), c2.y))
		_capture(func() -> void: _building(0.0, 0.0, h2.x * 2.0, h2.y * 2.0, hscale, facades, roof), T)
		_make_ruin = false
		var ax2 := Vector2(cos(yaw2), -sin(yaw2))
		var az2 := Vector2(sin(yaw2), cos(yaw2))
		foot.append([PackedVector2Array([c2 - ax2 * h2.x - az2 * h2.y, c2 + ax2 * h2.x - az2 * h2.y, c2 + ax2 * h2.x + az2 * h2.y, c2 - ax2 * h2.x + az2 * h2.y]),
			Color(0.32, 0.12, 0.1, 0.75) if ruins.has(bi) else Color(0.16, 0.15, 0.24, 0.8)])


static func _obb_overlap(c1: Vector2, h1: Vector2, y1: float, c2: Vector2, h2: Vector2, y2: float) -> bool:
	var axes := [Vector2(cos(y1), -sin(y1)), Vector2(sin(y1), cos(y1)), Vector2(cos(y2), -sin(y2)), Vector2(sin(y2), cos(y2))]
	var d := c2 - c1
	for a: Vector2 in axes:
		var r1 := h1.x * absf(a.dot(axes[0])) + h1.y * absf(a.dot(axes[1]))
		var r2 := h2.x * absf(a.dot(axes[2])) + h2.y * absf(a.dot(axes[3]))
		if absf(d.dot(a)) > r1 + r2:
			return false
	return true


# ------------------------------------------------------------------ street dressing along the curves
func _road_props() -> void:
	var ri := 0
	for rd: Dictionary in net.roads:
		ri += 1
		var kind := int(rd["kind"])
		var p: PackedVector3Array = rd["p"]
		var w := float(rd["hw"])
		if kind == RoadNet.KIND_PATH:
			# low bollard lights along footpaths
			for i: int in range(2, p.size() - 2, 3):
				var fb := RoadNet.frame_at(p, i)
				var side := 1.0 if i % 2 == 0 else -1.0
				var bp := p[i] + fb.x * side * (w + 0.85)
				if streets != null and streets._near_any_junction(bp, 3.5):
					continue
				props.add("bollard", Transform3D(Basis(), bp))
				props.add_box(Game.glow_mat(NEON[ri % NEON.size()], 2.4), Transform3D(Basis.from_scale(Vector3(0.22, 0.08, 0.22)), bp + Vector3(0, 1.0, 0)), 90.0)
				if i % 6 == 2:
					lamp_lights.append([bp + Vector3(0, 1.4, 0), NEON[ri % NEON.size()]])
			continue
		# streets are dressed by Streets (scripts/streets.gd)


func _near_junction(p: Vector3, r: float) -> bool:
	var n := net.nearest(p)
	return net.degree(n) >= 3 and Vector2(net.pts[n].x - p.x, net.pts[n].z - p.z).length() < r


func _furniture(p: Vector3, to_road: Vector3) -> void:
	var r := rng.randf()
	var face := Basis(Vector3.UP, _yaw_to(to_road))
	if r < 0.2:
		props.add("bench", Transform3D(face, p))
		props.collider(Transform3D(face, p + Vector3(0, 0.4, 0)), Vector3(1.9, 0.8, 0.5))
	elif r < 0.4:
		props.add("bin", Transform3D(Basis(), p))
	elif r < 0.55:
		props.add("planter", Transform3D(Basis(Vector3.UP, rng.randf() * 0.2), p))
		props.collider(Transform3D(Basis(), p + Vector3(0, 0.35, 0)), Vector3(1.6, 0.7, 1.6))
	elif r < 0.65:
		props.add("vending", Transform3D(face, p))
		props.collider(Transform3D(face, p + Vector3(0, 1.0, 0)), Vector3(1.0, 2.0, 0.8))
	elif r < 0.72:
		props.add("kiosk", Transform3D(face, p))
		props.collider(Transform3D(face, p + Vector3(0, 1.2, 0)), Vector3(0.6, 2.4, 0.4))
	elif r < 0.85:
		props.add("bollard", Transform3D(Basis(), p))
	else:
		props.add("hydrant", Transform3D(face, p))


## Trees along the footpaths, where nothing else stands.
func _path_trees() -> void:
	var trunk := Game.flat_mat(Color(0.25, 0.18, 0.13), 1.0)
	var leaf := Foliage.canopy_mat(Color(0.2, 0.42, 0.22))
	var sm := SphereMesh.new()
	sm.radius = 1.9
	sm.height = 3.0
	sm.radial_segments = 10
	sm.rings = 5
	for rd: Dictionary in net.roads:
		if int(rd["kind"]) != RoadNet.KIND_PATH:
			continue
		var p: PackedVector3Array = rd["p"]
		for i: int in range(1, p.size() - 1, 2):
			if rng.randf() < 0.35:
				continue
			var B := RoadNet.frame_at(p, i)
			var side := 1.0 if rng.randf() < 0.5 else -1.0
			var tp := p[i] + B.x * side * (float(rd["hw"]) + 3.0)
			if net.road_excess(tp.x, tp.z) < 1.5:
				continue
			tp.y = net.height_at(tp.x, tp.z)
			var thh := rng.randf_range(3.0, 4.2)
			props.add_box(trunk, Transform3D(Basis.from_scale(Vector3(0.4, thh, 0.4)), tp + Vector3(0, thh * 0.5, 0)), 150.0)
			props.collider(Transform3D(Basis(), tp + Vector3(0, thh * 0.5, 0)), Vector3(0.45, thh, 0.45))
			var mi := MeshInstance3D.new()
			mi.mesh = sm
			mi.material_override = leaf
			mi.position = tp + Vector3(0, thh + 1.0, 0)
			mi.scale = Vector3.ONE * rng.randf_range(0.85, 1.2)
			root.add_child(mi)


# ------------------------------------------------------------------ sky traffic
func _hover_traffic() -> void:
	var lane_len := size + 240.0
	var xfs: Array = []
	for i: int in LAT + 1:
		var c := 8.0 + i * (size - 16.0) / float(LAT) + 3.0
		for hk: int in 2:
			var y := 96.0 + hk * 12.0 + (i % 2) * 4.0
			for dir: int in 2:
				var off := 3.0 if dir == 0 else -3.0
				for k: int in 2:
					var phase := rng.randf() * lane_len
					var spd := rng.randf_range(14.0, 26.0)
					var col: Color = NEON[rng.randi() % NEON.size()]
					var start_z := size + 120.0 if dir == 0 else -120.0
					var bz := Basis() if dir == 0 else Basis(Vector3.UP, PI)
					xfs.append([Transform3D(bz, Vector3(c + off, y, start_z)), spd, phase, col])
					var start_x := size + 120.0 if dir == 0 else -120.0
					var bx := Basis(Vector3.UP, PI * 0.5) if dir == 0 else Basis(Vector3.UP, -PI * 0.5)
					xfs.append([Transform3D(bx, Vector3(start_x, y + 1.5, c + off)), spd, phase, col])
	var car: Mesh = PropKit.mesh("car_sedan")
	if car == null:
		var bm := BoxMesh.new()
		bm.size = Vector3(1.9, 0.75, 4.2)
		car = bm
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = car
	mm.instance_count = xfs.size()
	for i2: int in xfs.size():
		var e: Array = xfs[i2]
		mm.set_instance_transform(i2, e[0])
		mm.set_instance_custom_data(i2, Color(float(e[1]), float(e[2]), 0, 0))
		mm.set_instance_color(i2, e[3])
	var sh := Shader.new()
	sh.code = CAR_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("lane_len", lane_len)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = m
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(-200, 0, -200), Vector3(size + 400, 160, size + 400))
	mmi.extra_cull_margin = 0.0
	root.add_child(mmi)


# ------------------------------------------------------------------ skybridges between nearby towers
func _skybridges() -> void:
	var deck := Game.flat_mat(Color(0.12, 0.12, 0.15), 0.4, 0.5)
	var rail := Game.flat_mat(Color(0.05, 0.06, 0.09), 0.15, 0.6)
	var count := 0
	for ai: int in bldgs.size():
		var a: Dictionary = bldgs[ai]
		for bi: int in range(ai + 1, bldgs.size()):
			if count >= 16:
				return
			var b: Dictionary = bldgs[bi]
			var ca := Vector2(float(a["cx"]), float(a["cz"]))
			var cb := Vector2(float(b["cx"]), float(b["cz"]))
			var dist := ca.distance_to(cb)
			if dist < 16.0 or dist > 40.0 or rng.randf() > 0.35:
				continue
			var u := (cb - ca) / dist
			var ea := _extent(a, u)
			var eb := _extent(b, u)
			var span := dist - ea - eb
			if span < 8.0 or span > 24.0:
				continue
			var ya := float(a.get("y", 0.0))
			var yb := float(b.get("y", 0.0))
			var lo := maxf(ya, yb) + 9.0
			var hi := minf(ya + float(a["h"]), yb + float(b["h"])) - 3.0
			if hi < lo:
				continue
			var y := rng.randf_range(lo, hi)
			var p0 := ca + u * ea
			var p1 := cb - u * eb
			var c := Vector3((p0.x + p1.x) * 0.5, y, (p0.y + p1.y) * 0.5)
			var bs := Basis(Vector3.UP, atan2(-u.x, -u.y))
			bridge_pts.append([c, bs])
			var glow := Game.glow_mat(NEON[count % NEON.size()], 2.6)
			slab(Transform3D(bs, c), Vector3(4.2, 0.5, span + 1.2), deck)
			for sx: float in [-1.0, 1.0]:
				slab(Transform3D(bs, c + bs * Vector3(sx * 2.0, 0.85, 0)), Vector3(0.12, 1.2, span), rail)
				props.add_box(glow, Transform3D(bs * Basis.from_scale(Vector3(0.06, 0.06, span)), c + bs * Vector3(sx * 2.0, 1.48, 0)))
				for k: int in int(span / 3.0):
					var z := -span * 0.5 + 1.5 + k * 3.0
					props.add_box(rail, Transform3D(bs * Basis.from_scale(Vector3(0.1, 2.6, 0.12)), c + bs * Vector3(sx * 2.05, 1.5, z)))
			for k2: int in int(span / 3.0):
				var z2 := -span * 0.5 + 1.5 + k2 * 3.0
				props.add_box(rail, Transform3D(bs * Basis.from_scale(Vector3(4.2, 0.1, 0.12)), c + bs * Vector3(0, 2.8, z2)))
			for e: float in [-1.0, 1.0]:
				props.add_box(Game.glow_mat(Color(1.0, 0.85, 0.6), 1.4), Transform3D(bs * Basis.from_scale(Vector3(2.4, 2.4, 0.05)), c + bs * Vector3(0, 1.45, e * (span * 0.5 + 0.02))))
			count += 1


func _extent(b: Dictionary, u: Vector2) -> float:
	var yaw := float(b.get("yaw", 0.0))
	var ax := Vector2(cos(yaw), -sin(yaw))
	var az := Vector2(sin(yaw), cos(yaw))
	return float(b["w"]) * 0.5 * absf(u.dot(ax)) + float(b["d"]) * 0.5 * absf(u.dot(az))


## Shell craters and scorch marks on the roads (visual), more of them near ruins.
func _craters() -> void:
	var scorch := Game.flat_mat(Color(0.03, 0.03, 0.03), 1.0)
	var rim := Game.flat_mat(Color(0.18, 0.17, 0.16), 1.0)
	var spots: Array = []
	for key: String in landmark_pts.keys():
		if key.begins_with("ruin"):
			spots.append(net.pts[net.nearest(landmark_pts[key])])
	for i: int in 12:
		spots.append(net.pts[rng.randi() % net.pts.size()])
	for sp: Vector3 in spots:
		var p := sp + Vector3(rng.randf_range(-3.0, 3.0), 0, rng.randf_range(-3.0, 3.0))
		if p.x < 2.0 or p.z < 2.0 or p.x > size - 2.0 or p.z > size - 2.0:
			continue
		p.y = net.height_at(p.x, p.z) + 0.13
		var r := rng.randf_range(1.6, 3.2)
		var sc := _mi(_cylmesh(r * 1.6, r * 1.6, 0.012, 20), scorch, p)
		sc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for k: int in 9:
			var a := k * TAU / 9.0 + rng.randf() * 0.4
			var s3 := rng.randf_range(0.25, 0.6)
			props.add_box(rim, Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf() * TAU, rng.randf())) * Basis.from_scale(Vector3(s3 * 1.6, s3 * 0.5, s3)), p + Vector3(cos(a) * r, s3 * 0.15, sin(a) * r)), 120.0)
		if rng.randf() < 0.4:
			_fire(p + Vector3(0, 0.1, 0), 0.5)


## Grass tufts in the parks, along footpaths and on the green banks beside the roads.
func _grass() -> void:
	var xfs: Array = []
	for pk: Vector3 in park_pts:
		for i: int in 260:
			var p := pk + Vector3(rng.randf_range(-18.0, 18.0), 0, rng.randf_range(-18.0, 18.0))
			if net.road_excess(p.x, p.z) < 2.5:
				continue
			p.y = net.height_at(p.x, p.z)
			if absf(p.y - pk.y) > 6.0:
				continue
			xfs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.3)), p))
	var tries := 0
	while xfs.size() < 4200 and tries < 30000:
		tries += 1
		var x := rng.randf_range(4.0, size - 4.0)
		var z := rng.randf_range(4.0, size - 4.0)
		var ex := net.road_excess(x, z)
		if ex < 2.0:
			continue
		var h0 := net.height_at(x, z)
		var slope := absf(net.height_at(x + 1.0, z) - h0) + absf(net.height_at(x, z + 1.0) - h0)
		var near_path := ex < 6.0 and _near_kind(x, z, RoadNet.KIND_PATH)
		if slope < 0.12 and not near_path:
			continue
		if _in_building(x, z):
			continue
		for k: int in 4:
			var p2 := Vector3(x + rng.randf_range(-1.5, 1.5), 0, z + rng.randf_range(-1.5, 1.5))
			p2.y = net.height_at(p2.x, p2.z)
			xfs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.25)), p2))
	Foliage.scatter(root, Foliage.tuft_mesh(), Foliage.grass_mat(Color(0.36, 0.58, 0.24)), xfs, 70.0)


var _path_nodes: Dictionary = {}


func _near_kind(x: float, z: float, kind: int) -> bool:
	if _path_nodes.is_empty():
		for rd: Dictionary in net.roads:
			if int(rd["kind"]) == kind:
				for n0: int in (rd["n"] as PackedInt32Array):
					_path_nodes[n0] = true
		_path_nodes[-1] = false
	return _path_nodes.has(net.nearest(Vector3(x, net.height_at(x, z), z)))


func _in_building(x: float, z: float) -> bool:
	for f: Array in foot:
		var poly: PackedVector2Array = f[0]
		if Geometry2D.is_point_in_polygon(Vector2(x, z), poly):
			return true
	return false
