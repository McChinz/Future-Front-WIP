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
	ALBEDO = vec3(0.05, 0.05, 0.07) + COLOR.rgb * 0.1;
	METALLIC = 0.8;
	ROUGHNESS = 0.3;
	vec3 e = vec3(0.0);
	if (lp.z > 1.95) { e = vec3(1.0, 0.1, 0.15) * 3.0; }
	if (lp.z < -1.95) { e = vec3(1.0, 0.95, 0.85) * 2.5; }
	if (lp.y < -0.30) { e = COLOR.rgb * 2.5; }
	if (abs(lp.y - 0.05) < 0.04 && abs(lp.x) > 0.85) { e = COLOR.rgb * 2.0; }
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

	# Blocks
	block_type.clear()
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
			col.append(t)
			var hscale := clampf(1.6 - centre_dist * 0.25, 0.6, 1.6)
			if t == 2:
				box(Vector3(cx, 0.04, cz), Vector3(BLOCK, 0.08, BLOCK), grass, true, 0.0, false)
				_park(cx, cz)
			elif t == 3:
				box(Vector3(cx, 0.04, cz), Vector3(BLOCK, 0.08, BLOCK), sidewalk, true, 0.0, false)
				_plaza(cx, cz, concrete)
			else:
				box(Vector3(cx, 0.04, cz), Vector3(BLOCK, 0.08, BLOCK), sidewalk, true, 0.0, false)
				if t == 0:
					_building(cx, cz, BLOCK - 6.0, BLOCK - 6.0, hscale, facades, roof)
				else:
					var q := (BLOCK - 6.0 - 4.0) * 0.5
					for qx: float in [-1.0, 1.0]:
						for qz: float in [-1.0, 1.0]:
							if rng.randf() < 0.85:
								_building(cx + qx * (q * 0.5 + 2.0), cz + qz * (q * 0.5 + 2.0), q, q, hscale, facades, roof)
							else:
								box(Vector3(cx + qx * (q * 0.5 + 2.0), 0.6, cz + qz * (q * 0.5 + 2.0)), Vector3(2.0, 1.0, 1.4), Game.flat_mat(Color(0.18, 0.3, 0.2)), true)
		block_type.append(col)

	_street_props(concrete)
	_spawn_areas(concrete, facades, roof)
	_boundary(concrete, facades)
	_curb_neon()
	_finish_neon()
	_finish_holos()
	_hover_traffic()


func _building(cx: float, cz: float, w: float, d: float, hscale: float, facades: Array, roof: Material) -> void:
	var h := roundf(rng.randf_range(10.0, 30.0) * hscale / 4.0) * 4.0 + 0.5
	h = clampf(h, 8.5, 48.5)
	var fm: Material = facades[rng.randi() % facades.size()]
	box(Vector3(cx, 0.08 + h * 0.5, cz), Vector3(w, h, d), fm, true)
	box(Vector3(cx, 0.08 + h + 0.2, cz), Vector3(w + 0.4, 0.4, d + 0.4), roof, true)
	if h <= 40.0:
		var top := 0.08 + h + 0.4
		for k: int in 2:
			var ax := rng.randi() % 4
			var p := Vector3(cx, top, cz)
			var face := Vector3.ZERO
			if ax == 0:
				p.x += w * 0.5 - 1.3
				face = Vector3(1, 0, 0)
			elif ax == 1:
				p.x -= w * 0.5 - 1.3
				face = Vector3(-1, 0, 0)
			elif ax == 2:
				p.z += d * 0.5 - 1.3
				face = Vector3(0, 0, 1)
			else:
				p.z -= d * 0.5 - 1.3
				face = Vector3(0, 0, -1)
			if ax < 2:
				p.z += rng.randf_range(-d * 0.3, d * 0.3)
			else:
				p.x += rng.randf_range(-w * 0.3, w * 0.3)
			var street := p + face * (w * 0.5 if ax < 2 else d * 0.5)
			perches.append({"pos": p, "node": nearest_node(street), "yaw": atan2(-face.x, -face.z), "taken": false})
	_building_neon(cx, cz, w, d, h)
	# ground floor awning / ledge for detail
	if rng.randf() < 0.6:
		var dark := Game.flat_mat(Color(0.12, 0.13, 0.14), 0.6)
		box(Vector3(cx, 3.9, cz), Vector3(w + 0.8, 0.25, d + 0.8), dark, false, 0.0, true)
	# rooftop clutter
	if rng.randf() < 0.7:
		var ac := Game.flat_mat(Color(0.55, 0.56, 0.57), 0.5, 0.3)
		box(Vector3(cx + rng.randf_range(-w * 0.2, w * 0.2), 0.08 + h + 1.2, cz + rng.randf_range(-d * 0.2, d * 0.2)), Vector3(3.0, 1.6, 2.0), ac, true)


func _park(cx: float, cz: float) -> void:
	var trunk := Game.flat_mat(Color(0.3, 0.22, 0.15), 1.0)
	var leaf := Game.flat_mat(Color(0.2, 0.36, 0.15), 1.0)
	for i: int in 7:
		var p := Vector3(cx + rng.randf_range(-14.0, 14.0), 0.0, cz + rng.randf_range(-14.0, 14.0))
		cyl(p + Vector3(0, 1.8, 0), 0.25, 3.6, trunk, true)
		var canopy := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 2.4
		sm.height = 3.8
		sm.radial_segments = 12
		sm.rings = 6
		canopy.mesh = sm
		canopy.material_override = leaf
		canopy.position = p + Vector3(0, 4.6, 0)
		root.add_child(canopy)
	var hedge := Game.flat_mat(Color(0.17, 0.3, 0.13), 1.0)
	for i: int in 4:
		var rot := rng.randf() * PI
		box(Vector3(cx + rng.randf_range(-12.0, 12.0), 0.7, cz + rng.randf_range(-12.0, 12.0)), Vector3(5.0, 1.1, 1.0), hedge, true, rot)


func _plaza(cx: float, cz: float, concrete: Material) -> void:
	cyl(Vector3(cx, 0.6, cz), 4.0, 1.0, concrete, true)
	var plate := Game.flat_mat(Color(0.08, 0.09, 0.12), 0.3, 0.7)
	cyl(Vector3(cx, 1.12, cz), 3.6, 0.05, plate, false)
	var ci := rng.randi() % NEON.size()
	_neon_ring(Vector3(cx, 1.16, cz), 3.4, ci)
	projectors.append({"pos": Vector3(cx, 1.15, cz), "col": NEON[ci]})
	for i: int in 6:
		var a := i * TAU / 6.0 + 0.3
		box(Vector3(cx + cos(a) * 11.0, 0.65, cz + sin(a) * 11.0), Vector3(3.0, 1.0, 3.0), concrete, true, a)


func _street_props(concrete: Material) -> void:
	var car_cols := [Color(0.55, 0.1, 0.1), Color(0.12, 0.2, 0.42), Color(0.8, 0.8, 0.78), Color(0.1, 0.1, 0.11),
		Color(0.45, 0.45, 0.47), Color(0.78, 0.62, 0.15), Color(0.2, 0.33, 0.24)]
	var glass := Game.flat_mat(Color(0.12, 0.15, 0.18), 0.1, 0.4)
	var tyre := Game.flat_mat(Color(0.05, 0.05, 0.05), 0.9)
	# Parked cars along each street segment
	for i: int in nodes_n:
		for j: int in N:
			for horizontal: bool in [true, false]:
				for side: float in [-1.0, 1.0]:
					if rng.randf() < 0.55:
						continue
					var along := j * PITCH + STREET * 0.5 + rng.randf_range(13.0, PITCH - 13.0)
					var lat := node_pos(i, 0).x + side * 5.3
					var pos := Vector3(along, 0.0, lat) if horizontal else Vector3(lat, 0.0, along)
					var col: Color = car_cols[rng.randi() % car_cols.size()]
					var paint := Game.flat_mat(col, 0.35, 0.5)
					box(pos + Vector3(0, 0.75, 0), Vector3(4.3, 0.9, 1.9) if horizontal else Vector3(1.9, 0.9, 4.3), paint, true, 0.0)
					box(pos + Vector3(0, 1.5, 0), Vector3(2.3, 0.65, 1.7) if horizontal else Vector3(1.7, 0.65, 2.3), glass, true, 0.0)
					box(pos + Vector3(0, 0.33, 0), Vector3(3.6, 0.5, 2.0) if horizontal else Vector3(2.0, 0.5, 3.6), tyre, false, 0.0, false)
	# Jersey barriers and sandbag walls at intersection corners (outside bot lanes)
	var sand := Game.flat_mat(Color(0.55, 0.48, 0.34), 1.0)
	for ix: int in nodes_n:
		for iz: int in nodes_n:
			var c := node_pos(ix, iz)
			for k: int in 2:
				if rng.randf() < 0.45:
					var sx := 1.0 if rng.randf() < 0.5 else -1.0
					var sz := 1.0 if rng.randf() < 0.5 else -1.0
					var m: Material = concrete if rng.randf() < 0.6 else sand
					box(c + Vector3(sx * 5.6, 0.55, sz * 5.6), Vector3(3.2, 1.1, 0.7), m, true, PI * 0.25 * sx * sz)
	# Street lights
	var pole := Game.flat_mat(Color(0.2, 0.21, 0.22), 0.5, 0.6)
	for ix: int in nodes_n:
		for iz: int in nodes_n:
			if (ix + iz) % 2 == 0:
				var c := node_pos(ix, iz)
				cyl(c + Vector3(6.6, 3.5, 6.6), 0.12, 7.0, pole, true)
				var ci := (ix * 3 + iz) % NEON.size()
				box(c + Vector3(5.6, 7.0, 5.6), Vector3(2.2, 0.12, 0.12), pole, false, PI * 0.25, false)
				_neon_box(c + Vector3(4.9, 6.92, 4.9), Vector3(1.0, 0.06, 0.22), ci, PI * 0.25)
				_neon_box(c + Vector3(6.6, 3.0, 6.6), Vector3(0.05, 4.0, 0.26), ci, PI * 0.25)
				pool_xf.append([Transform3D(Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3(11, 11, 1)), c + Vector3(4.9, 0.03, 4.9)), NEON[ci]])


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
	if not pool_xf.is_empty():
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
	var car := BoxMesh.new()
	car.size = Vector3(1.9, 0.75, 4.2)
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
