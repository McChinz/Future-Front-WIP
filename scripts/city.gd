extends RefCounted
## Builds the city map: a grid of streets with buildings, parks, plazas, cars and cover.
## Bots walk the street grid; intersections are the path nodes.

const N := 8                 # blocks per side
const BLOCK := 36.0
const STREET := 14.0
const PITCH := BLOCK + STREET
const SPAWN_DEPTH := 36.0
const LANE := 3.6            # how far bots may stray from a street centreline

var size: float = N * PITCH + STREET
# map interface shared with the mountain map
var grid_n: int = N
var spawn_depth: float = SPAWN_DEPTH
var team_size: int = 100
var match_time: float = 900.0
var map_name := "Neon District"
var jump_pads: Array = []      # [position, radius, launch speed]
var ruin_blocks: Dictionary = {}
var landmark_pts: Dictionary = {}
const FOUNTAIN_BLOCK := Vector2i(4, 3)
const SPIRE_BLOCK := Vector2i(3, 4)
var nodes_n: int = N + 1
var root: Node3D
var rng := RandomNumberGenerator.new()
var block_type: Array = []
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
GLYPHS
void fragment() {
	float seed = floor(COLOR.a * 97.0);
	float rows = 7.0;
	float y = UV.y * rows - TIME * (0.8 + hsh(vec2(seed, 2.0)) * 1.2) + seed * 3.0;
	vec2 cell = vec2(seed, floor(y));
	float on = glyph(cell, vec2(UV.x, fract(y)), seed);
	float edge = step(0.92, abs(UV.x * 2.0 - 1.0)) + step(0.985, abs(UV.y * 2.0 - 1.0));
	float flick = 0.82 + 0.18 * step(0.5, hsh(vec2(floor(TIME * 8.0), seed)));
	float scan = 0.8 + 0.2 * sin(UV.y * 300.0 + TIME * 4.0);
	ALBEDO = COLOR.rgb * (on * 1.7 * flick * scan + edge * 1.1 + 0.05);
}
"""
const TICKER_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
GLYPHS
varying vec2 tc;
void vertex() {
	tc = INSTANCE_CUSTOM.xy;
}
void fragment() {
	float len = tc.x;
	float seed = tc.y;
	float cols = len / 0.62;
	float x = UV.x * cols + TIME * 2.2 + seed * 11.0;
	vec2 cell = vec2(floor(x), seed);
	float gap = step(0.18, hsh(vec2(floor(x / 7.0), seed)));   // word gaps
	float on = glyph(cell, vec2(fract(x), UV.y * 1.25 - 0.12), seed) * gap;
	float rule = step(0.9, abs(UV.y * 2.0 - 1.0));
	ALBEDO = COLOR.rgb * (on * 1.8 + rule * 1.2 + 0.04);
}
"""
const HOLO3D_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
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
	float fres = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.0);
	float scan = 0.55 + 0.45 * sin(lh * 18.0 - TIME * 5.0);
	float glitch = step(0.97, fract(sin(floor(TIME * 6.0 + lh * 3.0) * 91.7) * 4375.5));
	ALBEDO = col.rgb * (fres * 1.6 + 0.12) * scan * (1.0 + glitch * 1.5);
}
"""
const HOLO_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
void fragment() {
	vec4 c = texture(tex, UV);
	float wy = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).x * 0.37;
	float scan = 0.72 + 0.28 * sin((UV.y * 140.0) - TIME * 6.0);
	float flick = 0.86 + 0.14 * step(0.93, fract(sin(floor(TIME * 9.0 + wy) * 12.9898) * 43758.55));
	float glitch = step(0.985, fract(sin(floor(TIME * 3.0 + UV.y * 9.0 + wy) * 78.233) * 43758.55));
	c = texture(tex, UV + vec2(glitch * 0.03, 0.0));
	ALBEDO = c.rgb * tint.rgb * scan * flick * 1.6;
	ALPHA = c.a * 0.9;
}
"""
const GLOBE_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
uniform vec4 col : source_color = vec4(0.2, 0.9, 1.0, 1.0);
void vertex() {
	float a = TIME * 0.6;
	VERTEX.xz = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a))) * VERTEX.xz;
	VERTEX.y += sin(TIME * 1.3) * 0.15;
}
void fragment() {
	float lat = abs(fract(UV.y * 10.0) - 0.5);
	float lon = abs(fract(UV.x * 16.0) - 0.5);
	float line = max(step(0.44, lat), step(0.44, lon));
	float scan = 0.6 + 0.4 * sin(UV.y * 60.0 - TIME * 4.0);
	ALBEDO = col.rgb * (line * 1.6 + 0.08) * scan;
	ALPHA = 1.0;
}
"""
const BEAM_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
uniform vec4 col : source_color = vec4(0.2, 0.9, 1.0, 1.0);
void fragment() {
	float f = (1.0 - UV.y) * (0.6 + 0.4 * sin(UV.y * 40.0 + TIME * 5.0));
	ALBEDO = col.rgb * f * 0.55;
}
"""
const POOL_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	float f = pow(clamp(1.0 - d, 0.0, 1.0), 2.2);
	ALBEDO = COLOR.rgb * f * 0.55;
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


func node_pos(ix: int, iz: int) -> Vector3:
	return Vector3(ix * PITCH + STREET * 0.5, 0.0, iz * PITCH + STREET * 0.5)


func nearest_node(p: Vector3) -> Vector2i:
	var ix := clampi(roundi((p.x - STREET * 0.5) / PITCH), 0, N)
	var iz := clampi(roundi((p.z - STREET * 0.5) / PITCH), 0, N)
	return Vector2i(ix, iz)


## Keeps a street position on the road (used for bot strafing).
func clamp_to_street(p: Vector3) -> Vector3:
	var nn := nearest_node(p)
	var c := node_pos(nn.x, nn.y)
	var dx := absf(p.x - c.x)
	var dz := absf(p.z - c.z)
	var out := p
	if dz <= dx:
		out.z = clampf(p.z, c.z - LANE, c.z + LANE)   # on an east-west street
	else:
		out.x = clampf(p.x, c.x - LANE, c.x + LANE)   # on a north-south street
	return out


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


func build(parent: Node3D, seed_value: int) -> void:
	rng.seed = seed_value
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
	props = PropKit.new(root)
	var asphalt := Game.mat("asphalt", Color(0.22, 0.22, 0.23), 6.0, 0.42, Color(0.55, 0.55, 0.62))
	asphalt.metallic = 0.25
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
	]
	var line_mat := Game.flat_mat(Color(0.85, 0.8, 0.55), 0.8)

	# Ground (whole playable area incl. spawn plazas)
	var total_w := size + SPAWN_DEPTH * 2.0
	box(Vector3(size * 0.5, -0.5, size * 0.5), Vector3(total_w + 40.0, 1.0, size + 40.0), asphalt, true, 0.0, false)

	# Road centre dashes (one MultiMesh, visual only)
	var dashes: Array = []
	for i: int in nodes_n:
		var c := node_pos(i, 0)
		for k: int in int(size / 6.0):
			var z: float = 2.0 + k * 6.0
			if fmod(z - STREET * 0.5 + PITCH * 0.5, PITCH) > STREET * 0.9:
				dashes.append(Transform3D(Basis(), Vector3(c.x, 0.01, z)))
				dashes.append(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(z, 0.01, c.x)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var dm := BoxMesh.new()
	dm.size = Vector3(0.18, 0.02, 2.4)
	mm.mesh = dm
	mm.instance_count = dashes.size()
	for di: int in dashes.size():
		mm.set_instance_transform(di, dashes[di])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = line_mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi)

	# Blocks: two landmark blocks near the centre, a handful of bombed-out blocks
	block_type.clear()
	ruin_blocks.clear()
	landmark_pts.clear()
	while ruin_blocks.size() < 5:
		var rb := Vector2i(rng.randi_range(0, N - 1), rng.randi_range(0, N - 1))
		if rb != FOUNTAIN_BLOCK and rb != SPIRE_BLOCK:
			ruin_blocks[rb] = true
	for bx: int in N:
		var col: Array = []
		for bz: int in N:
			var x0 := bx * PITCH + STREET
			var z0 := bz * PITCH + STREET
			var cx := x0 + BLOCK * 0.5
			var cz := z0 + BLOCK * 0.5
			var centre_dist := Vector2(bx - (N - 1) * 0.5, bz - (N - 1) * 0.5).length()
			var r := rng.randf()
			var t := 0
			if r < 0.1:
				t = 2     # park
			elif r < 0.2:
				t = 3     # plaza
			elif r < 0.55:
				t = 1     # 4 buildings w/ alleys
			if ruin_blocks.has(Vector2i(bx, bz)) and t >= 2:
				t = 1     # bombed blocks always have buildings to wreck
			col.append(t)
			var hscale := clampf(1.6 - centre_dist * 0.25, 0.6, 1.6)
			if Vector2i(bx, bz) == FOUNTAIN_BLOCK or Vector2i(bx, bz) == SPIRE_BLOCK:
				col[col.size() - 1] = 3
			if Vector2i(bx, bz) == FOUNTAIN_BLOCK:
				box(Vector3(cx, 0.04, cz), Vector3(BLOCK, 0.08, BLOCK), sidewalk, true, 0.0, false)
				_grand_fountain(cx, cz, concrete)
			elif Vector2i(bx, bz) == SPIRE_BLOCK:
				box(Vector3(cx, 0.04, cz), Vector3(BLOCK, 0.08, BLOCK), sidewalk, true, 0.0, false)
				_mega_spire(cx, cz, facades)
			elif t == 2:
				box(Vector3(cx, 0.04, cz), Vector3(BLOCK, 0.08, BLOCK), grass, true, 0.0, false)
				_park(cx, cz, grass)
			elif t == 3:
				box(Vector3(cx, 0.04, cz), Vector3(BLOCK, 0.08, BLOCK), sidewalk, true, 0.0, false)
				_plaza(cx, cz, concrete, sidewalk)
			else:
				box(Vector3(cx, 0.04, cz), Vector3(BLOCK, 0.08, BLOCK), sidewalk, true, 0.0, false)
				if t == 0:
					_building(cx, cz, BLOCK - 6.0, BLOCK - 6.0, hscale, facades, roof, bx, bz)
				else:
					var q := (BLOCK - 6.0 - 4.0) * 0.5
					for qx: float in [-1.0, 1.0]:
						for qz: float in [-1.0, 1.0]:
							if rng.randf() < 0.85:
								_building(cx + qx * (q * 0.5 + 2.0), cz + qz * (q * 0.5 + 2.0), q, q, hscale, facades, roof, bx, bz)
							else:
								box(Vector3(cx + qx * (q * 0.5 + 2.0), 0.6, cz + qz * (q * 0.5 + 2.0)), Vector3(2.0, 1.0, 1.4), Game.flat_mat(Color(0.18, 0.3, 0.2)), true)
		block_type.append(col)

	_street_props(concrete)
	_craters()
	_skybridges()
	_maglev(concrete)
	_spawn_areas(concrete, facades, roof)
	_boundary(concrete, facades)
	_curb_neon()
	_finish_neon()
	_finish_holos()
	_hover_traffic()
	props.finish(root)
	print("CITY lamps ", lamp_lights.size(), " buildings ", bldgs.size())


func _building(cx: float, cz: float, w: float, d: float, hscale: float, facades: Array, roof: Material, bx: int = -1, bz: int = -1) -> void:
	var h := roundf(rng.randf_range(10.0, 30.0) * hscale / 4.0) * 4.0 + 0.5
	h = clampf(h, 8.5, 48.5)
	var fm: Material = facades[rng.randi() % facades.size()]
	var r := rng.randf()
	if ruin_blocks.has(Vector2i(bx, bz)) and r < 0.8:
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
	var leaf := Game.flat_mat(Color(0.16, 0.34, 0.2), 1.0)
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
	var x_min := -SPAWN_DEPTH
	var x_max := size + SPAWN_DEPTH
	var wall_h := 7.0
	box(Vector3((x_min + x_max) * 0.5, wall_h * 0.5, -0.5), Vector3(x_max - x_min, wall_h, 1.0), concrete, true)
	box(Vector3((x_min + x_max) * 0.5, wall_h * 0.5, size + 0.5), Vector3(x_max - x_min, wall_h, 1.0), concrete, true)
	box(Vector3(x_min - 0.5, wall_h * 0.5, size * 0.5), Vector3(1.0, wall_h, size), concrete, true)
	box(Vector3(x_max + 0.5, wall_h * 0.5, size * 0.5), Vector3(1.0, wall_h, size), concrete, true)
	# Distant skyline beyond the walls (no collision, no shadows)
	for i: int in 44:
		var t := float(i) / 44.0
		var per := 2.0 * ((x_max - x_min) + size)
		var d := t * per
		var p := Vector3.ZERO
		var off := rng.randf_range(18.0, 40.0)
		if d < x_max - x_min:
			p = Vector3(x_min + d, 0, -off)
		elif d < (x_max - x_min) + size:
			p = Vector3(x_max + off, 0, d - (x_max - x_min))
		elif d < 2.0 * (x_max - x_min) + size:
			p = Vector3(x_max - (d - (x_max - x_min) - size), 0, size + off)
		else:
			p = Vector3(x_min - off, 0, size - (d - 2.0 * (x_max - x_min) - size))
		var h := rng.randf_range(20.0, 60.0)
		var w := rng.randf_range(16.0, 30.0)
		var fm: Material = facades[rng.randi() % facades.size()]
		box(p + Vector3(0, h * 0.5, 0), Vector3(w, h, w), fm, false, 0.0, false)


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
		bs.code = BANNER_SHADER.replace("GLYPHS", GLYPH_FN)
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
		ts.code = TICKER_SHADER.replace("GLYPHS", GLYPH_FN)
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
	hs.code = HOLO3D_SHADER
	var bsh := Shader.new()
	bsh.code = BEAM_SHADER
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


func _curb_neon() -> void:
	for bx: int in N:
		for bz: int in N:
			if rng.randf() < 0.5:
				continue
			var x0 := bx * PITCH + STREET
			var z0 := bz * PITCH + STREET
			var ci := (bx + bz * 2) % NEON.size()
			var y := 0.10
			_neon_box(Vector3(x0 + BLOCK * 0.5, y, z0 - 0.02), Vector3(BLOCK, 0.05, 0.05), ci)
			_neon_box(Vector3(x0 + BLOCK * 0.5, y, z0 + BLOCK + 0.02), Vector3(BLOCK, 0.05, 0.05), ci)
			_neon_box(Vector3(x0 - 0.02, y, z0 + BLOCK * 0.5), Vector3(0.05, 0.05, BLOCK), ci)
			_neon_box(Vector3(x0 + BLOCK + 0.02, y, z0 + BLOCK * 0.5), Vector3(0.05, 0.05, BLOCK), ci)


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
		mmi.material_override = Game.glow_mat(NEON[ci], 3.2)
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mmi)
	# holographic billboards
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var hs := Shader.new()
	hs.code = HOLO_SHADER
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
		ps.code = POOL_SHADER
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
	gsh.code = GLOBE_SHADER
	var bsh := Shader.new()
	bsh.code = BEAM_SHADER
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


func _hover_traffic() -> void:
	var lane_len := size + 240.0
	var xfs: Array = []
	for i: int in nodes_n:
		var c := node_pos(i, 0).x
		for hk: int in 3:
			var y := 30.0 + hk * 11.0 + (i % 2) * 3.0
			for dir: int in 2:
				var off := 3.0 if dir == 0 else -3.0
				for k: int in 2:
					var phase := rng.randf() * lane_len
					var spd := rng.randf_range(14.0, 26.0)
					var col: Color = NEON[rng.randi() % NEON.size()]
					# along +z / -z (north-south) and along x (east-west)
					var start_z := size + 120.0 if dir == 0 else -120.0
					var bz := Basis() if dir == 0 else Basis(Vector3.UP, PI)
					xfs.append([Transform3D(bz, Vector3(c + off, y, start_z)), spd, phase, col])
					var start_x := size + 120.0 if dir == 0 else -120.0
					var bx := Basis(Vector3.UP, PI * 0.5) if dir == 0 else Basis(Vector3.UP, -PI * 0.5)
					xfs.append([Transform3D(bx, Vector3(start_x, y + 1.5, c + off)), spd, phase, col])
		# low street-level hover traffic gliding just above head height
		for dir2: int in 2:
			var off2 := 2.6 if dir2 == 0 else -2.6
			for k2: int in 2:
				var ph := rng.randf() * lane_len
				var sp := rng.randf_range(9.0, 15.0)
				var cc: Color = CAR_COLS[rng.randi() % CAR_COLS.size()].lerp(NEON[rng.randi() % NEON.size()], 0.35)
				var yl := 4.7 + rng.randf_range(0.0, 0.7)
				var sz0 := size + 120.0 if dir2 == 0 else -120.0
				var b0 := Basis() if dir2 == 0 else Basis(Vector3.UP, PI)
				xfs.append([Transform3D(b0, Vector3(c + off2, yl, sz0)), sp, ph, cc])
				var b1 := Basis(Vector3.UP, PI * 0.5) if dir2 == 0 else Basis(Vector3.UP, -PI * 0.5)
				xfs.append([Transform3D(b1, Vector3(sz0, yl + 0.3, c + off2)), sp, ph + 40.0, cc])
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
	for i: int in xfs.size():
		var e: Array = xfs[i]
		mm.set_instance_transform(i, e[0])
		mm.set_instance_custom_data(i, Color(float(e[1]), float(e[2]), 0, 0))
		mm.set_instance_color(i, e[3])
	var sh := Shader.new()
	sh.code = CAR_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("lane_len", lane_len)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = m
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(-200, 0, -200), Vector3(size + 400, 120, size + 400))
	mmi.extra_cull_margin = 0.0
	root.add_child(mmi)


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


## Point on a street: `horizontal` streets run along X. `lat` is the signed offset from the centreline.
func _street_pt(horizontal: bool, line: float, along: float, lat: float) -> Vector3:
	return Vector3(along, 0.0, line + lat) if horizontal else Vector3(line + lat, 0.0, along)


func _street_props(concrete: Material) -> void:
	var white := Game.flat_mat(Color(0.82, 0.82, 0.86), 0.7)
	var curb := Game.flat_mat(Color(0.32, 0.32, 0.35), 0.8)
	for i: int in nodes_n:
		var line := node_pos(i, 0).x
		for j: int in N:
			var a0 := j * PITCH + STREET
			for horizontal: bool in [true, false]:
				var yaw_along := PI * 0.5 if horizontal else 0.0
				for side: float in [-1.0, 1.0]:
					var outer := (i == 0 and side < 0.0) or (i == N and side > 0.0)
					var to_centre := Vector3(0, 0, -side) if horizontal else Vector3(-side, 0, 0)
					# parked cars in the parking lane
					var slot := a0 + 3.4
					while slot < a0 + BLOCK - 3.4:
						if rng.randf() < 0.42:
							var r := rng.randf()
							var kind := "car_sedan" if r < 0.5 else ("car_coupe" if r < 0.8 else "car_van")
							var flip := 0.0 if rng.randf() < 0.5 else PI
							var p := _street_pt(horizontal, line, slot + rng.randf_range(-0.4, 0.4), side * 5.25)
							var yaw := yaw_along + flip + rng.randf_range(-0.05, 0.05)
							props.add(kind, Transform3D(Basis(Vector3.UP, yaw), p), CAR_COLS[rng.randi() % CAR_COLS.size()])
							var csz := Vector3(1.95, 1.4, 4.6)
							var cy := 0.7
							if kind == "car_van":
								csz = Vector3(2.1, 1.95, 5.1)
								cy = 1.25
							elif kind == "car_coupe":
								csz = Vector3(2.0, 1.15, 4.5)
								cy = 0.6
							props.collider(Transform3D(Basis(Vector3.UP, yaw), p + Vector3(0, cy, 0)), csz)
						slot += 6.4
					if outer:
						continue
					# curb along the block edge
					props.add_box(curb, PropKit.box_xf(_street_pt(horizontal, line, a0 + BLOCK * 0.5, side * 7.05) + Vector3(0, 0.1, 0),
						Vector3(BLOCK, 0.2, 0.3) if horizontal else Vector3(0.3, 0.2, BLOCK)), 160.0)
					# street lights (arm over the road) with light pools
					for la: float in [a0 + 9.0, a0 + 27.0]:
						var lp := _street_pt(horizontal, line, la, side * 7.8)
						props.add("lamp", Transform3D(Basis(Vector3.UP, _yaw_to(to_centre)), lp))
						props.collider(Transform3D(Basis(), lp + Vector3(0, 2.0, 0)), Vector3(0.4, 4.0, 0.4))
						var head := lp + to_centre * 3.5 + Vector3(0, 7.5, 0)
						var ci := (i * 3 + j + int(side + 1.0)) % NEON.size()
						var lc := Color(1.0, 0.92, 0.8).lerp(NEON[ci], 0.45)
						lamp_lights.append([head, lc])
						pool_xf.append([Transform3D(Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3(10, 10, 1)), Vector3(head.x, 0.03, head.z)), lc])
					# sidewalk furniture
					var fa := a0 + 2.5
					while fa < a0 + BLOCK - 2.5:
						if absf(fa - (a0 + 9.0)) > 1.6 and absf(fa - (a0 + 27.0)) > 1.6:
							_furniture(horizontal, line, fa, side, to_centre)
						fa += rng.randf_range(3.5, 6.0)
	# intersections: crosswalks, stop lines, signals, barriers
	for ix: int in nodes_n:
		for iz: int in nodes_n:
			var c := node_pos(ix, iz)
			for k: int in 4:
				var dirv := [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)][k] as Vector3
				var across := Vector3(dirv.z, 0, dirv.x)
				var centre := c + dirv * 8.6
				if centre.x < 0.0 or centre.z < 0.0 or centre.x > size or centre.z > size:
					continue
				var db := Basis(Vector3.UP, _yaw_to(dirv))
				for st: int in 11:
					var o := (st - 5) * 1.2
					props.add_box(white, Transform3D(db * Basis.from_scale(Vector3(0.55, 0.02, 2.6)), centre + across * o + Vector3(0, 0.012, 0)), 120.0)
				props.add_box(white, Transform3D(db * Basis.from_scale(Vector3(6.4, 0.02, 0.35)), c + dirv * 10.4 + across * 3.4 + Vector3(0, 0.012, 0)), 120.0)
			if (ix + iz) % 2 == 1:
				for corner: int in 2:
					var sx := 1.0 if corner == 0 else -1.0
					var p := c + Vector3(sx * 7.8, 0, sx * 7.8)
					if p.x < 1.0 or p.z < 1.0 or p.x > size - 1.0 or p.z > size - 1.0:
						continue
					props.add("signal", Transform3D(Basis(Vector3.UP, _yaw_to(Vector3(-sx, 0, 0))), p))
					props.collider(Transform3D(Basis(), p + Vector3(0, 2.0, 0)), Vector3(0.3, 4.0, 0.3))
			for k2: int in 2:
				if rng.randf() < 0.45:
					var sx2 := 1.0 if rng.randf() < 0.5 else -1.0
					var sz2 := 1.0 if rng.randf() < 0.5 else -1.0
					var bp := c + Vector3(sx2 * 5.6, 0, sz2 * 5.6)
					var by := PI * 0.25 * sx2 * sz2
					props.add("barrier", Transform3D(Basis(Vector3.UP, by + PI * 0.5), bp))
					props.collider(Transform3D(Basis(Vector3.UP, by), bp + Vector3(0, 0.42, 0)), Vector3(3.2, 0.84, 0.64))


func _furniture(horizontal: bool, line: float, along: float, side: float, to_centre: Vector3) -> void:
	var r := rng.randf()
	var p := _street_pt(horizontal, line, along, side * 8.9)
	var face := Basis(Vector3.UP, _yaw_to(to_centre))
	var back := Basis(Vector3.UP, _yaw_to(-to_centre))
	if r < 0.16:
		props.add("bench", Transform3D(face, p))
		props.collider(Transform3D(face, p + Vector3(0, 0.4, 0)), Vector3(1.9, 0.8, 0.5))
	elif r < 0.32:
		props.add("bin", Transform3D(Basis(), p))
	elif r < 0.44:
		props.add("planter", Transform3D(Basis(Vector3.UP, rng.randf() * 0.2), p))
		props.collider(Transform3D(Basis(), p + Vector3(0, 0.35, 0)), Vector3(1.6, 0.7, 1.6))
	elif r < 0.52:
		var vp := p - to_centre * 0.4
		props.add("vending", Transform3D(face, vp))
		props.collider(Transform3D(face, vp + Vector3(0, 1.0, 0)), Vector3(1.0, 2.0, 0.8))
	elif r < 0.58:
		props.add("kiosk", Transform3D(face, p))
		props.collider(Transform3D(face, p + Vector3(0, 1.2, 0)), Vector3(0.6, 2.4, 0.4))
	elif r < 0.72:
		for k: int in 3:
			props.add("bollard", Transform3D(Basis(), _street_pt(horizontal, line, along + (k - 1) * 1.4, side * 7.5)))
	elif r < 0.78:
		props.add("hydrant", Transform3D(back, _street_pt(horizontal, line, along, side * 7.6)))


# ------------------------------------------------------------------ elevation
func slab(xf: Transform3D, sz: Vector3, m: Material, collide: bool = true) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh(sz)
	mi.material_override = m
	mi.transform = xf
	root.add_child(mi)
	if collide:
		props.collider(xf, sz)


func _skybridges() -> void:
	var deck := Game.flat_mat(Color(0.12, 0.12, 0.15), 0.4, 0.5)
	var rail := Game.flat_mat(Color(0.05, 0.06, 0.09), 0.15, 0.6)
	var count := 0
	for a: Dictionary in bldgs:
		for b: Dictionary in bldgs:
			if count >= 22:
				return
			var dx := int(b["bx"]) - int(a["bx"])
			var dz := int(b["bz"]) - int(a["bz"])
			if not ((dx == 1 and dz == 0) or (dx == 0 and dz == 1)):
				continue
			var along_x := dx == 1     # bridge spans in X across a north-south street
			var fa := (float(a["cx"]) + float(a["w"]) * 0.5) if along_x else (float(a["cz"]) + float(a["d"]) * 0.5)
			var fb := (float(b["cx"]) - float(b["w"]) * 0.5) if along_x else (float(b["cz"]) - float(b["d"]) * 0.5)
			var span := fb - fa
			if span < 12.0 or span > 24.0:
				continue
			var lo := 0.0
			var hi := 0.0
			if along_x:
				lo = maxf(float(a["cz"]) - float(a["d"]) * 0.5, float(b["cz"]) - float(b["d"]) * 0.5)
				hi = minf(float(a["cz"]) + float(a["d"]) * 0.5, float(b["cz"]) + float(b["d"]) * 0.5)
			else:
				lo = maxf(float(a["cx"]) - float(a["w"]) * 0.5, float(b["cx"]) - float(b["w"]) * 0.5)
				hi = minf(float(a["cx"]) + float(a["w"]) * 0.5, float(b["cx"]) + float(b["w"]) * 0.5)
			if hi - lo < 7.0 or rng.randf() > 0.3:
				continue
			var top_h := minf(float(a["h"]), float(b["h"]))
			if top_h < 13.0:
				continue
			var y := 4.0 * floorf(rng.randf_range(8.0, top_h - 4.0) / 4.0) + 0.08
			var mid := (lo + hi) * 0.5
			var c := Vector3((fa + fb) * 0.5, y, mid) if along_x else Vector3(mid, y, (fa + fb) * 0.5)
			var bs := Basis(Vector3.UP, PI * 0.5 if along_x else 0.0)
			var glow := Game.glow_mat(NEON[count % NEON.size()], 2.6)
			# the bridge runs along its local Z
			bridge_pts.append([c, bs])
			slab(Transform3D(bs, c), Vector3(4.2, 0.5, span + 0.4), deck)
			for sx: float in [-1.0, 1.0]:
				slab(Transform3D(bs, c + bs * Vector3(sx * 2.0, 0.85, 0)), Vector3(0.12, 1.2, span), rail)
				props.add_box(glow, Transform3D(bs * Basis.from_scale(Vector3(0.06, 0.06, span)), c + bs * Vector3(sx * 2.0, 1.48, 0)))
				props.add_box(glow, Transform3D(bs * Basis.from_scale(Vector3(0.08, 0.05, span)), c + bs * Vector3(sx * 1.9, -0.27, 0)))
				for k: int in int(span / 3.0):   # canopy ribs
					var z := -span * 0.5 + 1.5 + k * 3.0
					props.add_box(rail, Transform3D(bs * Basis.from_scale(Vector3(0.1, 2.6, 0.12)), c + bs * Vector3(sx * 2.05, 1.5, z)))
			for k2: int in int(span / 3.0):
				var z2 := -span * 0.5 + 1.5 + k2 * 3.0
				props.add_box(rail, Transform3D(bs * Basis.from_scale(Vector3(4.2, 0.1, 0.12)), c + bs * Vector3(0, 2.8, z2)))
			# lit doorways on both buildings
			for e: float in [-1.0, 1.0]:
				props.add_box(Game.glow_mat(Color(1.0, 0.85, 0.6), 1.4), Transform3D(bs * Basis.from_scale(Vector3(2.4, 2.4, 0.05)), c + bs * Vector3(0, 1.45, e * (span * 0.5 + 0.02))))
			count += 1


func _maglev(concrete: Material) -> void:
	var beam_mat := Game.flat_mat(Color(0.16, 0.16, 0.19), 0.45, 0.5)
	var lines := [[false, 3, 15.0], [true, 5, 19.5]]   # [horizontal, street index, deck height]
	var trains: Array = []
	var lane_len := size + 240.0
	for ln: Array in lines:
		var horizontal: bool = ln[0]
		var line := node_pos(int(ln[1]), 0).x
		var y: float = ln[2]
		var yaw := PI * 0.5 if horizontal else 0.0
		var bs := Basis(Vector3.UP, yaw)
		var c := _street_pt(horizontal, line, size * 0.5, 0.0) + Vector3(0, y, 0)
		slab(Transform3D(bs, c), Vector3(4.6, 0.9, size + 2.0), beam_mat)
		for sx: float in [-1.0, 1.0]:
			props.add_box(Game.glow_mat(Color(0.2, 0.9, 1.0), 3.0), Transform3D(bs * Basis.from_scale(Vector3(0.12, 0.08, size)), c + bs * Vector3(sx * 1.1, 0.5, 0)))
			props.add_box(Game.glow_mat(Color(1.0, 0.25, 0.65), 2.5), Transform3D(bs * Basis.from_scale(Vector3(0.1, 0.06, size)), c + bs * Vector3(sx * 2.3, -0.2, 0)))
		# T-pillars at the street edges, mid-segment (between the street lights)
		for j: int in N:
			var a := j * PITCH + STREET + BLOCK * 0.5
			for sx2: float in [-1.0, 1.0]:
				var pp := _street_pt(horizontal, line, a, sx2 * 7.7)
				slab(Transform3D(bs, pp + Vector3(0, (y - 0.45) * 0.5, 0)), Vector3(1.1, y - 0.45, 1.1), concrete)
			slab(Transform3D(bs, _street_pt(horizontal, line, a, 0.0) + Vector3(0, y - 0.9, 0)), Vector3(16.6, 0.9, 1.4), concrete, false)
		# two trains (one each way), three cars each
		for dir: int in 2:
			var lat := 1.1 if dir == 0 else -1.1
			var start := size + 120.0 if dir == 0 else -120.0
			var tb := bs if dir == 0 else Basis(Vector3.UP, yaw + PI)
			var phase := rng.randf() * lane_len
			for car: int in 3:
				var o := _street_pt(horizontal, line, start, lat) + Vector3(0, y + 1.6, 0)
				trains.append([Transform3D(tb, o), 22.0, phase + car * 15.0, NEON[(car + dir) % NEON.size()]])
	var tm := BoxMesh.new()
	tm.size = Vector3(2.0, 2.2, 14.6)
	var sh := Shader.new()
	sh.code = TRAIN_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("lane_len", lane_len)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = tm
	mm.instance_count = trains.size()
	for i: int in trains.size():
		var e: Array = trains[i]
		mm.set_instance_transform(i, e[0])
		mm.set_instance_custom_data(i, Color(float(e[1]), float(e[2]), 0, 0))
		mm.set_instance_color(i, e[3])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-200, 0, -200), Vector3(size + 400, 60, size + 400))
	root.add_child(mi)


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
	hs.code = HOLO3D_SHADER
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
	hs.code = HOLO3D_SHADER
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


## Shell craters and scorch marks on the roads (visual), more of them near ruins.
func _craters() -> void:
	var scorch := Game.flat_mat(Color(0.03, 0.03, 0.03), 1.0)
	var rim := Game.flat_mat(Color(0.18, 0.17, 0.16), 1.0)
	var spots: Array = []
	for key: String in landmark_pts.keys():
		if key.begins_with("ruin"):
			var rp: Vector3 = landmark_pts[key]
			var nn := nearest_node(rp)
			spots.append(node_pos(nn.x, nn.y))
	for i: int in 10:
		spots.append(node_pos(rng.randi_range(0, N), rng.randi_range(0, N)))
	for sp: Vector3 in spots:
		var along_x := rng.randf() < 0.5
		var off := rng.randf_range(10.0, 30.0)
		var p := sp + (Vector3(off, 0, rng.randf_range(-3.0, 3.0)) if along_x else Vector3(rng.randf_range(-3.0, 3.0), 0, off))
		if p.x < 2.0 or p.z < 2.0 or p.x > size - 2.0 or p.z > size - 2.0:
			continue
		var r := rng.randf_range(1.6, 3.2)
		var sc := _mi(_cylmesh(r * 1.6, r * 1.6, 0.012, 20), scorch, p + Vector3(0, 0.012, 0))
		sc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for k: int in 9:
			var a := k * TAU / 9.0 + rng.randf() * 0.4
			var s3 := rng.randf_range(0.25, 0.6)
			props.add_box(rim, Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf() * TAU, rng.randf())) * Basis.from_scale(Vector3(s3 * 1.6, s3 * 0.5, s3)), p + Vector3(cos(a) * r, s3 * 0.15, sin(a) * r)), 120.0)
		if rng.randf() < 0.4:
			_fire(p + Vector3(0, 0.1, 0), 0.5)
