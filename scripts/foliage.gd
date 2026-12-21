class_name Foliage
extends RefCounted
## Wind-driven plants: tree canopies, pines and grass tufts share one sway shader whose wind
## direction/strength the weather system sets every frame.

const SWAY := """
shader_type spatial;
render_mode cull_back;
uniform vec4 col : source_color = vec4(1.0);
uniform vec3 wind_dir = vec3(1.0, 0.0, 0.0);
uniform float wind = 0.2;
uniform float sway = 0.4;      // metres of bend at the top in full wind
uniform float y0 = 0.0;        // local height of the plant's base below the mesh origin
uniform float height = 4.0;    // plant height used to grade the bend
uniform bool grass = false;
varying float hgt;
void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float h = clamp((VERTEX.y + y0) / height, 0.0, 1.4);
	hgt = h;
	float ph = dot(base.xz, vec2(0.37, 0.21));
	float gust = 0.55 + 0.45 * sin(TIME * 0.7 + ph * 0.13) * sin(TIME * 0.31 + ph * 0.07);
	float osc = sin(TIME * (1.3 + wind * 2.8) + ph) * 0.5 + 0.5;
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float flutter = sin(TIME * (6.0 + wind * 8.0) + wp.x * 3.1 + wp.z * 2.7) * (0.015 + 0.05 * wind) * h;
	vec3 off = wind_dir * (sway * h * h * (wind * (0.4 + 0.6 * osc) * (0.6 + 0.8 * gust) + 0.04 * osc));
	off += vec3(flutter, flutter * 0.4, -flutter * 0.7);
	off.y -= length(off.xz) * 0.25 * h;
	wp += off;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
}
void fragment() {
	vec3 c = col.rgb * COLOR.rgb;
	if (grass) {
		// procedural blades: 6 tapered blades per quad, alpha-tested
		float n = 6.0;
		float id = floor(UV.x * n);
		float bx = fract(UV.x * n) - 0.5;
		float t = 1.0 - UV.y;
		float tall = 0.55 + 0.45 * fract(sin(id * 12.9898) * 43758.5453);
		float bend = (fract(sin(id * 7.13) * 3758.5) - 0.5) * 0.5 * t;
		float half_w = 0.42 * (1.0 - t / tall);
		ALPHA = (abs(bx - bend) < half_w && t < tall) ? 1.0 : 0.0;
		ALPHA_SCISSOR_THRESHOLD = 0.5;
		c *= mix(0.45, 1.15, t / tall);
	} else {
		c *= 0.72 + 0.32 * clamp(hgt, 0.0, 1.0);
	}
	ALBEDO = c;
	ROUGHNESS = 0.88;
	SPECULAR = 0.25;
}
"""

static var _shader: Shader = null
static var mats: Array = []


static func _make(col: Color, sway: float, y0: float, height: float, grass: bool) -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SWAY
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("col", col)
	m.set_shader_parameter("sway", sway)
	m.set_shader_parameter("y0", y0)
	m.set_shader_parameter("height", height)
	m.set_shader_parameter("grass", grass)
	mats.append(m)
	return m


static func reset() -> void:
	mats.clear()


## Leafy canopy sphere (mesh origin at the canopy centre, roughly 4 m up a tree).
static func canopy_mat(col: Color) -> ShaderMaterial:
	return _make(col, 0.55, 4.5, 6.5, false)


static func pine_mat() -> ShaderMaterial:
	return _make(Color.WHITE, 0.75, 0.0, 10.0, false)


static func grass_mat(col: Color) -> ShaderMaterial:
	var m := _make(col, 0.28, 0.0, 0.55, true)
	return m


static func set_wind(dir: Vector3, strength: float) -> void:
	for m: ShaderMaterial in mats:
		m.set_shader_parameter("wind_dir", dir)
		m.set_shader_parameter("wind", strength)


## Three crossed quads with blade-shaped alpha (UV y = 0 at the top).
static func tuft_mesh(w: float = 0.9, h: float = 0.55) -> ArrayMesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	for k: int in 3:
		var a := k * PI / 3.0
		var d := Vector3(cos(a), 0, sin(a)) * w * 0.5
		var n := Vector3(-sin(a), 0.6, cos(a)).normalized()
		var b := verts.size()
		verts.append_array(PackedVector3Array([-d, d, d + Vector3(0, h, 0), -d + Vector3(0, h, 0)]))
		uvs.append_array(PackedVector2Array([Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]))
		norms.append_array(PackedVector3Array([n, n, n, n]))
		idx.append_array(PackedInt32Array([b, b + 1, b + 2, b, b + 2, b + 3, b, b + 2, b + 1, b, b + 3, b + 2]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am


## Pine: trunk plus three stacked cones, coloured per vertex (snow on upward faces if snowy).
static func pine_mesh(snowy: bool) -> ArrayMesh:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var parts := [[0.0, 2.2, 0.22, 0.16, Color(0.3, 0.22, 0.15)], [1.6, 4.6, 2.3, 0.0, Color(0.12, 0.26, 0.16)],
		[3.6, 7.6, 1.8, 0.0, Color(0.13, 0.28, 0.17)], [5.8, 9.8, 1.25, 0.0, Color(0.14, 0.3, 0.18)]]
	for pt: Array in parts:
		var cm := CylinderMesh.new()
		cm.height = float(pt[1]) - float(pt[0])
		cm.bottom_radius = float(pt[2])
		cm.top_radius = float(pt[3])
		cm.radial_segments = 9
		cm.rings = 1
		var a: Array = cm.get_mesh_arrays()
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var nr: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var b := verts.size()
		var c: Color = pt[4]
		for i: int in v.size():
			verts.append(v[i] + Vector3(0, (float(pt[0]) + float(pt[1])) * 0.5, 0))
			norms.append(nr[i])
			var cc := c
			if snowy and float(pt[3]) == 0.0 and nr[i].y > 0.25:
				cc = c.lerp(Color(0.85, 0.88, 0.93), clampf(nr[i].y * 1.4, 0.0, 0.85))
			cols.append(cc)
		for i2: int in ix.size():
			idx.append(ix[i2] + b)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am


## Places many copies of a mesh as chunked MultiMeshes (60 m cells) with a draw distance.
static func scatter(parent: Node3D, mesh: Mesh, mat: Material, xforms: Array, vis_range: float, shadows: bool = false) -> void:
	var cells: Dictionary = {}
	for xf: Transform3D in xforms:
		var key := Vector2i(floori(xf.origin.x / 60.0), floori(xf.origin.z / 60.0))
		if not cells.has(key):
			cells[key] = []
		(cells[key] as Array).append(xf)
	for key2: Vector2i in cells.keys():
		var list: Array = cells[key2]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = list.size()
		for i: int in list.size():
			mm.set_instance_transform(i, list[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = vis_range
		mmi.visibility_range_end_margin = 10.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		parent.add_child(mmi)
