class_name Streets
extends RefCounted
## Street surfaces and dressing for the city map. Roads are smoothed (Catmull-Rom), trimmed back at every
## junction and joined by one junction plate with rounded kerbs, so no two road surfaces ever lie on top of each
## other. Raised sidewalks with kerbs run along every street and round the corners. Then the dressing: lane
## markings, crosswalks at some junctions, flashing amber mast-arm signals, street lights, parked and abandoned
## cars (angled, sideways, on the kerb, crashed, flipped), litter, rubble, patched and cracked asphalt, street
## trees and sidewalk furniture.

const SW := 3.2           # sidewalk width
const RC := 4.5           # kerb corner radius
const Y_ROAD := 0.12
const Y_WALK := 0.2
const SUB := 4            # smoothing subdivisions per road sample (6 m -> 1.5 m)

const BLINK_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec4 col : source_color = vec4(1.0, 0.6, 0.08, 1.0);
varying float ph;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	ph = fract(sin(dot(floor(w.xz / 26.0), vec2(12.9898, 78.233))) * 43758.5453);
}
void fragment() {
	float t = fract(TIME * 0.8 + ph);
	float on = smoothstep(0.0, 0.06, t) * (1.0 - smoothstep(0.48, 0.56, t));
	ALBEDO = col.rgb * mix(0.1, 2.2, on);
}
"""

var city
var net: RoadNet
var props: PropKit
var rng: RandomNumberGenerator
var roads: Array = []        # street roads: {"ri", "s": smoothed, "t": trimmed, "hw", "kind", "j0", "j1"}
var juncs: Array = []        # {"c": Vector3, "arms": [{"r": road idx, "end": 0|1, "w", "d": Vector2, "L"}], ...}
var blink: ShaderMaterial
var cross_pts: Array = []    # crosswalk centres (litter / cones avoid them)


func _init(c) -> void:
	city = c
	net = c.net
	props = c.props
	rng = c.rng


# ------------------------------------------------------------------ geometry helpers
static func smooth(p: PackedVector3Array, sub: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	var n := p.size()
	if n < 3:
		return p
	for i: int in n - 1:
		var p0 := p[maxi(i - 1, 0)]
		var p1 := p[i]
		var p2 := p[i + 1]
		var p3 := p[mini(i + 2, n - 1)]
		if i == 0:
			p0 = p1 * 2.0 - p2
		if i + 2 > n - 1:
			p3 = p2 * 2.0 - p1
		for s: int in sub:
			var t := float(s) / float(sub)
			var t2 := t * t
			var t3 := t2 * t
			out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	out.append(p[n - 1])
	return out


static func arc_len(p: PackedVector3Array) -> float:
	var l := 0.0
	for i: int in p.size() - 1:
		l += Vector2(p[i + 1].x - p[i].x, p[i + 1].z - p[i].z).length()
	return l


## Point at arc length a (flat distance) along p.
static func at_arc(p: PackedVector3Array, a: float) -> Vector3:
	var acc := 0.0
	for i: int in p.size() - 1:
		var sl := Vector2(p[i + 1].x - p[i].x, p[i + 1].z - p[i].z).length()
		if acc + sl >= a and sl > 0.0:
			return p[i].lerp(p[i + 1], (a - acc) / sl)
		acc += sl
	return p[p.size() - 1]


## Unit flat tangent at arc a (direction of travel along p).
static func tan_arc(p: PackedVector3Array, a: float) -> Vector3:
	var l := arc_len(p)
	var q0 := at_arc(p, clampf(a - 0.75, 0.0, l))
	var q1 := at_arc(p, clampf(a + 0.75, 0.0, l))
	var t := q1 - q0
	t.y = 0.0
	return t.normalized() if t.length_squared() > 1e-6 else Vector3(0, 0, -1)


## Sub-polyline from arc a to arc b.
static func cut(p: PackedVector3Array, a: float, b: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	if b - a < 0.05:
		return out
	out.append(at_arc(p, a))
	var acc := 0.0
	for i: int in p.size() - 1:
		acc += Vector2(p[i + 1].x - p[i].x, p[i + 1].z - p[i].z).length()
		if acc > a + 0.05 and acc < b - 0.05:
			out.append(p[i + 1])
	out.append(at_arc(p, b))
	return out


static func v2(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


static func side_of(t: Vector3) -> Vector3:
	return Vector3(-t.z, 0.0, t.x)


## Intersection of lines a + u*da and b + v*db (2D). Returns [u, v] or [] when parallel.
static func meet(a: Vector2, da: Vector2, b: Vector2, db: Vector2) -> Array:
	var den := da.x * db.y - da.y * db.x
	if absf(den) < 1e-4:
		return []
	var w := b - a
	return [(w.x * db.y - w.y * db.x) / den, (w.x * da.y - w.y * da.x) / den]


# ------------------------------------------------------------------ build
func build(asphalt: StandardMaterial3D, sidewalk: StandardMaterial3D) -> void:
	blink = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = BLINK_SHADER
	blink.shader = sh
	_collect()
	_junctions()
	_trim()
	_surfaces(asphalt, sidewalk)
	_markings()
	_signals()
	_lamps_and_parking()
	_wrecks()
	_litter()
	_sidewalk_life()
	_alleys()


## Cuts the terrain height grid down under every road surface, so no ground can show through asphalt,
## sidewalks, junction plates, alleys, paths or the feet of overpass ramps. Runs after the surfaces are
## laid and before the terrain mesh is built (the terrain mesh and its collision read the grid).
func carve() -> void:
	if net.th.is_empty():
		return
	# streets: their smoothed centrelines (and the junction plates) - ground well under the surface,
	# then eased back up over a couple of metres so the verge doesn't form a cliff
	for r: Dictionary in roads:
		var w := float(r["hw"]) + (0.6 if bool(r["rural"]) else SW + 0.4)
		_carve_line(r["s"] as PackedVector3Array, w, 0.4, 3.0)
	for j: Dictionary in juncs:
		var c: Vector3 = j["c"]
		var rr := 0.0
		for a: Dictionary in j["arms"]:
			rr = maxf(rr, float(roads[int(a["r"])]["hw"]) + SW + RC)
		if (j["arms"] as Array).size() >= 2:
			_carve_disc(c, rr + 0.5, 0.4)
	# alleys, footpaths and overpass ramps: a lighter cut just under their ribbons
	for rd: Dictionary in net.roads:
		var k := int(rd["kind"])
		if k == RoadNet.KIND_ALLEY or k == RoadNet.KIND_PATH:
			_carve_line(rd["p"] as PackedVector3Array, float(rd["hw"]) + 0.7, 0.12, 1.5)
		elif k == RoadNet.KIND_BRIDGE:
			_carve_line(rd["p"] as PackedVector3Array, float(rd["hw"]) + 1.0, 0.25, 1.5)


## Lowers every grid vertex within w of the polyline to (road height - depth), blending to no cut over ease.
func _carve_line(p: PackedVector3Array, w: float, depth: float, ease: float) -> void:
	var reach := w + ease
	for i: int in p.size() - 1:
		var a := p[i]
		var b := p[i + 1]
		var i0 := maxi(0, floori((minf(a.x, b.x) - reach - net.tx0) / net.tcell))
		var i1 := mini(net.tnx - 1, ceili((maxf(a.x, b.x) + reach - net.tx0) / net.tcell))
		var j0 := maxi(0, floori((minf(a.z, b.z) - reach - net.tz0) / net.tcell))
		var j1 := mini(net.tnz - 1, ceili((maxf(a.z, b.z) + reach - net.tz0) / net.tcell))
		var ab := Vector2(b.x - a.x, b.z - a.z)
		var l2 := maxf(ab.length_squared(), 0.0001)
		for jj: int in range(j0, j1 + 1):
			for ii: int in range(i0, i1 + 1):
				var q := Vector2(net.tx0 + ii * net.tcell, net.tz0 + jj * net.tcell)
				var t := clampf((q - Vector2(a.x, a.z)).dot(ab) / l2, 0.0, 1.0)
				var d := q.distance_to(Vector2(a.x, a.z) + ab * t)
				if d > reach:
					continue
				var y := lerpf(a.y, b.y, t) - depth
				var lim := y if d <= w else lerpf(y, y + 4.0, (d - w) / ease)
				var idx := jj * net.tnx + ii
				if net.th[idx] > lim:
					net.th[idx] = lim


func _carve_disc(c: Vector3, r: float, depth: float) -> void:
	var i0 := maxi(0, floori((c.x - r - 2.0 - net.tx0) / net.tcell))
	var i1 := mini(net.tnx - 1, ceili((c.x + r + 2.0 - net.tx0) / net.tcell))
	var j0 := maxi(0, floori((c.z - r - 2.0 - net.tz0) / net.tcell))
	var j1 := mini(net.tnz - 1, ceili((c.z + r + 2.0 - net.tz0) / net.tcell))
	for jj: int in range(j0, j1 + 1):
		for ii: int in range(i0, i1 + 1):
			var d := Vector2(net.tx0 + ii * net.tcell - c.x, net.tz0 + jj * net.tcell - c.z).length()
			if d > r + 2.0:
				continue
			var lim := c.y - depth if d <= r else lerpf(c.y - depth, c.y + 3.0, (d - r) / 2.0)
			var idx := jj * net.tnx + ii
			if net.th[idx] > lim:
				net.th[idx] = lim


func _collect() -> void:
	for ri: int in net.roads.size():
		var rd: Dictionary = net.roads[ri]
		var k := int(rd["kind"])
		if k != RoadNet.KIND_MAIN and k != RoadNet.KIND_STREET:
			continue
		var s := smooth(rd["p"] as PackedVector3Array, SUB)
		var mx := 0.0
		for q: Vector3 in s:
			mx += q.x
		mx /= float(maxi(s.size(), 1))
		# country roads outside the city: no kerbs, sidewalks, street lights or city clutter
		var rural := mx < 0.0 or mx > float(city.size)
		roads.append({"ri": ri, "s": s, "t": s, "hw": float(rd["hw"]), "kind": k, "len": arc_len(s), "j0": -1, "j1": -1, "a0": 0.0, "a1": 0.0, "rural": rural})


func _junc_at(p: Vector3) -> int:
	for i: int in juncs.size():
		var c: Vector3 = juncs[i]["c"]
		if Vector2(c.x - p.x, c.z - p.z).length() < 1.5:
			return i
	juncs.append({"c": p, "arms": [], "cross": false, "signal": false, "corners": []})
	return juncs.size() - 1


func _junctions() -> void:
	for k: int in roads.size():
		var r: Dictionary = roads[k]
		var s: PackedVector3Array = r["s"]
		for e: int in 2:
			var p := s[0] if e == 0 else s[s.size() - 1]
			var j := _junc_at(p)
			r["j%d" % e] = j
			var probe := minf(10.0, float(r["len"]) * 0.45)
			var q := at_arc(s, probe if e == 0 else float(r["len"]) - probe)
			var d := v2(q - p).normalized()
			(juncs[j]["arms"] as Array).append({"r": k, "end": e, "w": float(r["hw"]), "d": d, "ang": atan2(d.y, d.x), "L": 0.0})
	for jd: Dictionary in juncs:
		var arms: Array = jd["arms"]
		arms.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["ang"]) < float(b["ang"]))
		var wmax := 0.0
		for a: Dictionary in arms:
			wmax = maxf(wmax, float(a["w"]))
		for a2: Dictionary in arms:
			a2["L"] = wmax + 1.0 if arms.size() >= 2 else 0.0
		if arms.size() < 2:
			continue
		# trim each arm back past the rounded kerb of both of its corners
		var c2 := v2(jd["c"] as Vector3)
		for i: int in arms.size():
			var A: Dictionary = arms[i]
			var B: Dictionary = arms[(i + 1) % arms.size()]
			var gap := fposmod(float(B["ang"]) - float(A["ang"]), TAU)
			if gap < 0.3 or gap > 2.7:
				continue
			var da: Vector2 = A["d"]
			var db: Vector2 = B["d"]
			var sa := Vector2(-da.y, da.x)
			var sb := Vector2(-db.y, db.x)
			var m := meet(c2 + sa * float(A["w"]), da, c2 - sb * float(B["w"]), db)
			if m.is_empty():
				continue
			A["L"] = maxf(float(A["L"]), float(m[0]) + RC)
			B["L"] = maxf(float(B["L"]), float(m[1]) + RC)
		for a3: Dictionary in arms:
			a3["L"] = clampf(float(a3["L"]), 0.0, 24.0)
		var deg := arms.size()
		var has_main := false
		for a4: Dictionary in arms:
			has_main = has_main or float(a4["w"]) >= 7.5
		jd["cross"] = deg >= 3 and rng.randf() < (0.75 if has_main else 0.5)
		jd["signal"] = deg >= 3 and rng.randf() < 0.85


func _trim() -> void:
	for jd: Dictionary in juncs:
		for a: Dictionary in (jd["arms"] as Array):
			var r: Dictionary = roads[int(a["r"])]
			r["a%d" % int(a["end"])] = float(a["L"])
	for r: Dictionary in roads:
		var l := float(r["len"])
		var a0 := float(r["a0"])
		var a1 := float(r["a1"])
		if a0 + a1 > l - 1.0:          # very short link: split what there is
			var k := (l - 1.0) / maxf(a0 + a1, 0.01)
			a0 *= k
			a1 *= k
			r["a0"] = a0
			r["a1"] = a1
		r["t"] = cut(r["s"] as PackedVector3Array, a0, l - a1)


## Arm end in world: [centre, outward tangent, side (toward increasing angle)].
func _arm_end(a: Dictionary) -> Array:
	var r: Dictionary = roads[int(a["r"])]
	var t: PackedVector3Array = r["t"]
	if t.size() < 2:
		var s: PackedVector3Array = r["s"]
		var e := s[0] if int(a["end"]) == 0 else s[s.size() - 1]
		var d: Vector2 = a["d"]
		var tv := Vector3(d.x, 0.0, d.y)
		return [e + tv * float(a["L"]), tv, side_of(tv)]
	var ce := t[0] if int(a["end"]) == 0 else t[t.size() - 1]
	var tt := tan_arc(t, 0.0) if int(a["end"]) == 0 else -tan_arc(t, arc_len(t))
	return [ce, tt, side_of(tt)]


# ------------------------------------------------------------------ surfaces
func _strip(V: PackedVector3Array, I: PackedInt32Array, p: PackedVector3Array, o0: float, o1: float, y: float) -> void:
	if p.size() < 2:
		return
	var base := V.size()
	var l := arc_len(p)
	var acc := 0.0
	for i: int in p.size():
		if i > 0:
			acc += v2(p[i] - p[i - 1]).length()
		var sd := side_of(tan_arc(p, acc if i < p.size() - 1 else l))
		if i == 0:
			sd = side_of(tan_arc(p, 0.0))
		V.append(p[i] + sd * o0 + Vector3(0, y, 0))
		V.append(p[i] + sd * o1 + Vector3(0, y, 0))
	for i2: int in p.size() - 1:
		var a := base + i2 * 2
		I.append_array(PackedInt32Array([a, a + 1, a + 2, a + 1, a + 3, a + 2]))


func _mesh(V: PackedVector3Array, I: PackedInt32Array, mat: Material, uvs: float) -> void:
	if V.is_empty():
		return
	var N := PackedVector3Array()
	var U := PackedVector2Array()
	for v: Vector3 in V:
		N.append(Vector3.UP)
		U.append(Vector2(v.x, v.z) * uvs)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = V
	arr[Mesh.ARRAY_NORMAL] = N
	arr[Mesh.ARRAY_TEX_UV] = U
	arr[Mesh.ARRAY_INDEX] = I
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	city.root.add_child(mi)
	# the ground is cut a little under the streets, so the street surfaces themselves are walked on
	var faces := PackedVector3Array()
	for k: int in I.size():
		faces.append(V[I[k]])
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shp := ConcavePolygonShape3D.new()
	shp.backface_collision = true
	shp.set_faces(faces)
	cs.shape = shp
	sb.add_child(cs)
	city.root.add_child(sb)


func _surfaces(asphalt: StandardMaterial3D, sidewalk: StandardMaterial3D) -> void:
	asphalt.cull_mode = BaseMaterial3D.CULL_DISABLED
	sidewalk.cull_mode = BaseMaterial3D.CULL_DISABLED
	# paving reads apart from the open ground of the blocks: a touch darker and warmer, smaller slabs
	sidewalk.albedo_color = Color(0.44, 0.43, 0.41)
	var curb := Game.flat_mat(Color(0.36, 0.36, 0.38), 0.85)
	var AV := PackedVector3Array()
	var AI := PackedInt32Array()
	var SV := PackedVector3Array()
	var SI := PackedInt32Array()
	for r: Dictionary in roads:
		var t: PackedVector3Array = r["t"]
		var w := float(r["hw"])
		_strip(AV, AI, t, -w, w, Y_ROAD)
		if bool(r["rural"]):
			continue
		_strip(SV, SI, t, w + 0.2, w + SW, Y_WALK)
		_strip(SV, SI, t, -w - SW, -w - 0.2, Y_WALK)
		_curb_line(curb, t, w, 1.0)
		_curb_line(curb, t, w, -1.0)
	# junction plates: fan of the arm ends and rounded kerb corners; sidewalk ring round the corners
	for jd: Dictionary in juncs:
		var arms: Array = jd["arms"]
		if arms.size() < 2:
			continue
		var c: Vector3 = jd["c"]
		var ends: Array = []
		for a: Dictionary in arms:
			ends.append(_arm_end(a))
		var poly := PackedVector3Array()
		var corners: Array = []
		for i: int in arms.size():
			var j := (i + 1) % arms.size()
			var ei: Array = ends[i]
			var ej: Array = ends[j]
			var wi := float((arms[i] as Dictionary)["w"])
			var wj := float((arms[j] as Dictionary)["w"])
			var p0: Vector3 = (ei[0] as Vector3) + (ei[2] as Vector3) * wi
			var p2: Vector3 = (ej[0] as Vector3) - (ej[2] as Vector3) * wj
			poly.append((ei[0] as Vector3) - (ei[2] as Vector3) * wi)
			poly.append(p0)
			var curve := PackedVector3Array([p0])
			var gap := fposmod(float((arms[j] as Dictionary)["ang"]) - float((arms[i] as Dictionary)["ang"]), TAU)
			var m: Array = []
			if gap > 0.3 and gap < 2.7:
				m = meet(v2(p0), -v2(ei[1] as Vector3), v2(p2), -v2(ej[1] as Vector3))
			if not m.is_empty() and float(m[0]) > 0.3 and float(m[1]) > 0.3:
				var k2 := v2(p0) - v2(ei[1] as Vector3) * float(m[0])
				var kk := Vector3(k2.x, (p0.y + p2.y) * 0.5, k2.y)
				for q: int in range(1, 9):
					var tq := float(q) / 9.0
					curve.append(p0.lerp(kk, tq).lerp(kk.lerp(p2, tq), tq))
			else:
				for q2: int in range(1, 4):
					curve.append(p0.lerp(p2, float(q2) / 4.0))
			curve.append(p2)
			for q3: int in range(1, curve.size() - 1):
				poly.append(curve[q3])
			corners.append(curve)
		jd["corners"] = corners
		var base := AV.size()
		AV.append(c + Vector3(0, Y_ROAD, 0))
		for pv: Vector3 in poly:
			AV.append(pv + Vector3(0, Y_ROAD, 0))
		for k: int in poly.size():
			AI.append_array(PackedInt32Array([base, base + 1 + (k + 1) % poly.size(), base + 1 + k]))   # same winding as the road strips
		# sidewalk ring + kerb round every corner (offset outward from the curve)
		for cv: PackedVector3Array in corners:
			var outer := PackedVector3Array()
			var inner := PackedVector3Array()
			for q4: int in cv.size():
				var tg := cv[mini(q4 + 1, cv.size() - 1)] - cv[maxi(q4 - 1, 0)]
				tg.y = 0.0
				tg = tg.normalized()
				var nrm := Vector3(tg.z, 0.0, -tg.x)          # outward (away from the road) for a CCW outline
				inner.append(cv[q4] + nrm * 0.2 + Vector3(0, Y_WALK, 0))
				outer.append(cv[q4] + nrm * SW + Vector3(0, Y_WALK, 0))
			var b2 := SV.size()
			for q5: int in cv.size():
				SV.append(outer[q5])
				SV.append(inner[q5])
			for q6: int in cv.size() - 1:
				var a2 := b2 + q6 * 2
				SI.append_array(PackedInt32Array([a2, a2 + 1, a2 + 2, a2 + 1, a2 + 3, a2 + 2]))
			var top_a := PackedVector3Array()
			var top_b := PackedVector3Array()
			var face_a := PackedVector3Array()
			var face_b := PackedVector3Array()
			for q7: int in cv.size():
				var tg7 := cv[mini(q7 + 1, cv.size() - 1)] - cv[maxi(q7 - 1, 0)]
				tg7.y = 0.0
				tg7 = tg7.normalized()
				var nn := Vector3(tg7.z, 0.0, -tg7.x)
				top_a.append(cv[q7] + Vector3(0, 0.24, 0))
				top_b.append(cv[q7] + nn * 0.3 + Vector3(0, 0.24, 0))
				face_a.append(cv[q7] + Vector3(0, 0.1, 0))
				face_b.append(cv[q7] + Vector3(0, 0.24, 0))
			bag_strip(curb, top_a, top_b, Vector3.UP)
			bag_strip(curb, face_a, face_b, Vector3.ZERO)
	_mesh(AV, AI, asphalt, 0.125)
	_mesh(SV, SI, sidewalk, 0.3)
	bag_flush()


func _curb_line(curb: Material, t: PackedVector3Array, w: float, sg: float) -> void:
	if t.size() < 2:
		return
	var sd := sides(t)
	var top_a := PackedVector3Array()
	var top_b := PackedVector3Array()
	var face_a := PackedVector3Array()
	var face_b := PackedVector3Array()
	for i: int in t.size():
		var e := t[i] + sd[i] * sg * w
		top_a.append(e + Vector3(0, 0.24, 0))
		top_b.append(e + sd[i] * sg * 0.3 + Vector3(0, 0.24, 0))
		face_a.append(e + Vector3(0, 0.1, 0))
		face_b.append(e + Vector3(0, 0.24, 0))
	bag_strip(curb, top_a, top_b, Vector3.UP)
	bag_strip(curb, face_a, face_b, Vector3.ZERO)


# ------------------------------------------------------------------ continuous strip meshes (kerbs, paint)
var _bag: Dictionary = {}      # material -> [V, N, I]


## Per-point flat side vectors (left of travel) from neighbouring points.
static func sides(p: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i: int in p.size():
		var t := p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]
		t.y = 0.0
		t = t.normalized() if t.length_squared() > 1e-8 else Vector3(0, 0, -1)
		out.append(side_of(t))
	return out


## Quad strip between two matching point rows. n = Vector3.ZERO: normal from the strip itself (walls).
func bag_strip(mat: Material, A: PackedVector3Array, B: PackedVector3Array, n: Vector3) -> void:
	if A.size() < 2:
		return
	if not _bag.has(mat):
		_bag[mat] = [PackedVector3Array(), PackedVector3Array(), PackedInt32Array()]
	var e: Array = _bag[mat]
	var V: PackedVector3Array = e[0]
	var N: PackedVector3Array = e[1]
	var I: PackedInt32Array = e[2]
	var base := V.size()
	for i: int in A.size():
		var nn := n
		if n == Vector3.ZERO:
			var along := A[mini(i + 1, A.size() - 1)] - A[maxi(i - 1, 0)]
			nn = along.cross(B[i] - A[i]).normalized()
		V.append(A[i])
		V.append(B[i])
		N.append(nn)
		N.append(nn)
	for k: int in A.size() - 1:
		var a := base + k * 2
		I.append_array(PackedInt32Array([a, a + 1, a + 2, a + 1, a + 3, a + 2]))
	e[0] = V
	e[1] = N
	e[2] = I


## A painted band along p between lateral offsets o0..o1 (optionally dashed: dash/gap in metres).
func paint(mat: Material, p: PackedVector3Array, o0: float, o1: float, dash: float = 0.0, gap: float = 0.0, from: float = 0.0, to: float = -1.0) -> void:
	var l := arc_len(p)
	var a0 := from
	var a1 := l if to < 0.0 else minf(to, l)
	var runs: Array = []
	if dash <= 0.0:
		runs.append([a0, a1])
	else:
		var a := a0
		while a < a1 - 0.3:
			runs.append([a, minf(a + dash, a1)])
			a += dash + gap
	for r: Array in runs:
		var sub := cut(p, float(r[0]), float(r[1]))
		if sub.size() < 2:
			continue
		# keep paint vertices close together so it hugs curves
		var fine := PackedVector3Array([sub[0]])
		for i: int in range(1, sub.size()):
			var seg := v2(sub[i] - sub[i - 1]).length()
			var n := maxi(1, int(ceil(seg / 0.75)))
			for k: int in range(1, n + 1):
				fine.append(sub[i - 1].lerp(sub[i], float(k) / float(n)))
		var sd := sides(fine)
		var A := PackedVector3Array()
		var B := PackedVector3Array()
		for i2: int in fine.size():
			A.append(fine[i2] + sd[i2] * o0 + Vector3(0, Y_ROAD + 0.012, 0))
			B.append(fine[i2] + sd[i2] * o1 + Vector3(0, Y_ROAD + 0.012, 0))
		bag_strip(mat, A, B, Vector3.UP)


func bag_flush() -> void:
	for mat: Material in _bag.keys():
		var e: Array = _bag[mat]
		var V: PackedVector3Array = e[0]
		if V.is_empty():
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = V
		arr[Mesh.ARRAY_NORMAL] = e[1]
		arr[Mesh.ARRAY_INDEX] = e[2]
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mi := MeshInstance3D.new()
		mi.mesh = am
		var m2 := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
		m2.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = m2
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		city.root.add_child(mi)
	_bag.clear()


# ------------------------------------------------------------------ markings
func _markings() -> void:
	var white := Game.flat_mat(Color(0.84, 0.84, 0.86), 0.7)
	var yellow := Game.flat_mat(Color(0.88, 0.72, 0.25), 0.7)
	var patch := Game.flat_mat(Color(0.15, 0.15, 0.16), 0.95)
	var crack := Game.flat_mat(Color(0.08, 0.08, 0.09), 1.0)
	var cover := Game.flat_mat(Color(0.2, 0.2, 0.21), 0.5, 0.7)
	for r: Dictionary in roads:
		var t: PackedVector3Array = r["t"]
		var l := arc_len(t)
		var w := float(r["hw"])
		var main := int(r["kind"]) == RoadNet.KIND_MAIN
		var rural := bool(r["rural"])
		if rural:
			paint(white, t, -0.08, 0.08, 3.0, 4.5, 3.0, l - 3.0)
			paint(white, t, w - 0.5, w - 0.36, 0.0, 0.0, 4.6, l - 4.6)
			paint(white, t, -w + 0.36, -w + 0.5, 0.0, 0.0, 4.6, l - 4.6)
		elif main:
			paint(yellow, t, 0.08, 0.2, 0.0, 0.0, 4.6, l - 4.6)
			paint(yellow, t, -0.2, -0.08, 0.0, 0.0, 4.6, l - 4.6)
			paint(white, t, w - 0.62, w - 0.48, 0.0, 0.0, 4.6, l - 4.6)
			paint(white, t, -w + 0.48, -w + 0.62, 0.0, 0.0, 4.6, l - 4.6)
		else:
			paint(yellow, t, -0.08, 0.08, 2.4, 3.2, 4.6, l - 4.6)
		# wear: patches, cracks, utility covers
		var b := 4.0
		while b < l - 4.0:
			var p2 := at_arc(t, b)
			var sd2 := side_of(tan_arc(t, b))
			var ry := Basis(Vector3.UP, rng.randf() * TAU)
			if rng.randf() < 0.3:
				var sz := rng.randf_range(0.9, 2.8)
				props.add_box(patch, Transform3D(ry * Basis.from_scale(Vector3(sz, 0.02, sz * rng.randf_range(0.5, 1.0))), p2 + sd2 * rng.randf_range(-w + 1.5, w - 1.5) + Vector3(0, Y_ROAD + 0.006, 0)), 90.0)
			if rng.randf() < 0.45:
				var cp := p2 + sd2 * rng.randf_range(-w + 0.8, w - 0.8) + Vector3(0, Y_ROAD + 0.008, 0)
				var ang := rng.randf() * TAU
				for k: int in rng.randi_range(2, 4):
					var ln := rng.randf_range(0.5, 1.6)
					var dv := Vector3(cos(ang), 0, sin(ang))
					props.add_box(crack, Transform3D(Basis(Vector3.UP, -ang) * Basis.from_scale(Vector3(ln, 0.015, 0.04)), cp + dv * ln * 0.5), 60.0)
					cp += dv * ln
					ang += rng.randf_range(-0.9, 0.9)
			if rng.randf() < 0.08:
				props.add_box(cover, Transform3D(ry * Basis.from_scale(Vector3(0.85, 0.02, 0.85)), p2 + sd2 * rng.randf_range(-w * 0.5, w * 0.5) + Vector3(0, Y_ROAD + 0.01, 0)), 80.0)
			b += 6.0
	# crosswalks and stop lines on every arm of the chosen junctions
	for jd: Dictionary in juncs:
		if not bool(jd["cross"]):
			continue
		for am: Dictionary in (jd["arms"] as Array):
			var r2: Dictionary = roads[int(am["r"])]
			var tt: PackedVector3Array = r2["t"]
			var ll := arc_len(tt)
			if ll < 9.0:
				continue
			var w2 := float(r2["hw"])
			var fwd := int(am["end"]) == 0
			var ac := 1.7 if fwd else ll - 1.7
			var cc := at_arc(tt, ac)
			var tg2 := tan_arc(tt, ac) * (1.0 if fwd else -1.0)       # outward from the junction
			var sd3 := side_of(tg2)
			var db := Basis.looking_at(tg2, Vector3.UP)
			var n := int((2.0 * w2 - 1.0) / 1.2)
			for st: int in n:
				var o := (float(st) - float(n - 1) * 0.5) * 1.2
				props.add_box(white, Transform3D(db * Basis.from_scale(Vector3(0.55, 0.02, 2.4)), cc + sd3 * o + Vector3(0, Y_ROAD + 0.014, 0)), 120.0)
			cross_pts.append(cc)
			# stop line across the inbound half (traffic arriving drives on the -side half)
			var sp := at_arc(tt, 3.6 if fwd else ll - 3.6)
			props.add_box(white, Transform3D(db * Basis.from_scale(Vector3(w2 - 0.4, 0.02, 0.45)), sp - sd3 * (w2 * 0.5) + Vector3(0, Y_ROAD + 0.014, 0)), 110.0)
	bag_flush()


# ------------------------------------------------------------------ flashing signals
func _signals() -> void:
	for jd: Dictionary in juncs:
		if not bool(jd["signal"]):
			continue
		for am: Dictionary in (jd["arms"] as Array):
			var e: Array = _arm_end(am)
			var ce: Vector3 = e[0]
			var t: Vector3 = e[1]
			var sd: Vector3 = e[2]
			var w := float(am["w"])
			var pole := ce - sd * (w + 1.0) + t * 0.6
			# prop: arm along local -Z (here +side, over the inbound lanes), heads face local -X (here outward)
			var b := Basis(-t, Vector3.UP, -sd)
			props.add("signal_mast", Transform3D(b, pole))
			props.collider(Transform3D(Basis(), pole + Vector3(0, 2.5, 0)), Vector3(0.35, 5.0, 0.35))
			for zh: float in [-5.6, -3.2]:
				# the middle (amber) lens of each head flashes; red and green stay dark
				var lens := pole + b * Vector3(-0.165, 5.55 - 0.34, zh)
				props.add_box(blink, Transform3D(b * Basis.from_scale(Vector3(0.02, 0.22, 0.22)), lens), 260.0)
			props.add_box(blink, Transform3D(b * Basis.from_scale(Vector3(0.02, 0.3, 0.2)), pole + b * Vector3(-0.222, 3.2, 0)), 160.0)


# ------------------------------------------------------------------ lamps, parked cars
func _near_any_junction(p: Vector3, extra: float) -> bool:
	for jd: Dictionary in juncs:
		var c: Vector3 = jd["c"]
		var lmax := 0.0
		for am: Dictionary in (jd["arms"] as Array):
			lmax = maxf(lmax, float(am["L"]))
		if Vector2(c.x - p.x, c.z - p.z).length() < lmax + extra:
			return true
	return false


func _lamps_and_parking() -> void:
	var ri := 0
	for r: Dictionary in roads:
		ri += 1
		if bool(r["rural"]):
			continue
		var t: PackedVector3Array = r["t"]
		var l := arc_len(t)
		var w := float(r["hw"])
		var neon_edge := rng.randf() < 0.4
		var nci: int = rng.randi() % (city.neon_cols as Array).size()
		if neon_edge:
			for i: int in t.size() - 1:
				var sg := t[i + 1] - t[i]
				var sl := Vector2(sg.x, sg.z).length()
				if sl < 0.05:
					continue
				var sb := Basis.looking_at(sg.normalized(), Vector3.UP)
				for s: float in [-1.0, 1.0]:
					(city.neon_xf[nci] as Array).append(Transform3D(sb * Basis.from_scale(Vector3(0.05, 0.05, sl)), (t[i] + t[i + 1]) * 0.5 + sb.x * s * (w + 0.32) + Vector3(0, 0.3, 0)))
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var a := rng.randf_range(4.0, 12.0)
		while a < l - 4.0:
			var p := at_arc(t, a)
			var tg := tan_arc(t, a)
			var sd := side_of(tg)
			side = -side
			var lp := p + sd * side * (w + 1.6)
			var to_road := -sd * side
			if city.near_bridge(lp, 10.0):
				a += rng.randf_range(26.0, 40.0)
				continue
			city.props.add("lamp", Transform3D(Basis(Vector3.UP, city._yaw_to(to_road)), lp + Vector3(0, Y_WALK - 0.12, 0)))
			props.collider(Transform3D(Basis(), lp + Vector3(0, 2.0, 0)), Vector3(0.4, 4.0, 0.4))
			var head := lp + to_road * 3.5 + Vector3(0, 7.5, 0)
			var lc := Color(1.0, 0.92, 0.8).lerp((city.neon_cols as Array)[(ri + int(a)) % (city.neon_cols as Array).size()], 0.45)
			city.lamp_lights.append([head, lc])
			city.pool_xf.append([Transform3D(Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3(10, 10, 1)), Vector3(head.x, p.y + 0.16, head.z)), lc])
			a += 24.0
		# parked cars along the kerb on side streets
		if int(r["kind"]) == RoadNet.KIND_STREET:
			var b := 6.0
			while b < l - 6.0:
				if rng.randf() < 0.22:
					var s2 := 1.0 if rng.randf() < 0.5 else -1.0
					var p2 := at_arc(t, b)
					var tg2 := tan_arc(t, b)
					var cb := Basis.looking_at(tg2 if rng.randf() < 0.5 else -tg2, Vector3.UP)
					_car(p2 + side_of(tg2) * s2 * (w - 1.1), cb, false)
					b += 6.0
				b += 6.0


func _car(p: Vector3, b: Basis, wreck: bool, flipped: bool = false, roll: float = 0.0) -> void:
	var r := rng.randf()
	var kind_c := "car_sedan" if r < 0.5 else ("car_coupe" if r < 0.8 else "car_van")
	var csz := Vector3(2.1, 1.95, 5.1) if kind_c == "car_van" else Vector3(1.95, 1.4, 4.6)
	var col: Color = (city.car_cols as Array)[rng.randi() % (city.car_cols as Array).size()]
	if wreck:
		col = col.darkened(rng.randf_range(0.35, 0.8))
		if rng.randf() < 0.25:
			col = Color(0.07, 0.06, 0.055)       # burnt out
	var xb := b
	var off := Vector3.ZERO
	if flipped:
		xb = b * Basis(Vector3(0, 0, 1), PI)
		off = Vector3(0, csz.y, 0)
	elif roll != 0.0:
		xb = b * Basis(Vector3(0, 0, 1), roll)
	props.add(kind_c, Transform3D(xb, p + off), col)
	props.collider(Transform3D(b, p + Vector3(0, csz.y * 0.5, 0)), csz)
	city.add_obstacle(p, Vector2(csz.x * 0.5, csz.z * 0.5), atan2(b.z.x, b.z.z))


# ------------------------------------------------------------------ abandoned cars
func _wrecks() -> void:
	for r: Dictionary in roads:
		var t: PackedVector3Array = r["t"]
		var l := arc_len(t)
		var w := float(r["hw"])
		var a := rng.randf_range(8.0, 20.0)
		while a < l - 6.0:
			if rng.randf() < (0.1 if bool(r["rural"]) else 0.32):
				var p := at_arc(t, a)
				var tg := tan_arc(t, a)
				var sd := side_of(tg)
				var s := 1.0 if rng.randf() < 0.5 else -1.0
				var yaw0 := atan2(-tg.x, -tg.z)
				var pick := rng.randf()
				if pick < 0.3:             # left at an angle across a lane
					_car(p + sd * s * (w - 2.6), Basis(Vector3.UP, yaw0 + s * rng.randf_range(0.35, 1.1) + (PI if rng.randf() < 0.5 else 0.0)), true)
				elif pick < 0.5:           # broadside across a lane
					_car(p + sd * s * (w - 2.5), Basis(Vector3.UP, yaw0 + PI * 0.5 + rng.randf_range(-0.2, 0.2)), true)
				elif pick < 0.65:          # mounted the kerb
					_car(p + sd * s * (w + 0.5), Basis(Vector3.UP, yaw0 + rng.randf_range(-0.3, 0.3)), true, false, s * 0.09)
				elif pick < 0.8:           # two-car crash
					var c0 := p + sd * s * (w - 2.8)
					var y1 := yaw0 + rng.randf_range(-0.5, 0.5)
					_car(c0, Basis(Vector3.UP, y1), true)
					var fwd := Vector3(-sin(y1), 0, -cos(y1))
					_car(c0 + fwd * 4.3 + sd * s * 0.6, Basis(Vector3.UP, y1 + PI * 0.5 + rng.randf_range(-0.4, 0.4)), true)
					props.add("rubble_s", Transform3D(Basis(Vector3.UP, rng.randf() * TAU), c0 + fwd * 2.4))
				elif pick < 0.9:           # on its roof
					_car(p + sd * s * (w - 2.4), Basis(Vector3.UP, yaw0 + rng.randf_range(-1.2, 1.2)), true, true)
				else:                      # burnt shell, slewed
					_car(p + sd * s * (w - 2.2), Basis(Vector3.UP, yaw0 + rng.randf_range(-0.6, 0.6)), true)
				a += rng.randf_range(22.0, 40.0)
			else:
				a += 12.0
	# stalled cars in some junctions, slewed round at odd angles
	for jd: Dictionary in juncs:
		var arms: Array = jd["arms"]
		if arms.size() < 3 or rng.randf() > 0.4:
			continue
		var c: Vector3 = jd["c"]
		for k: int in rng.randi_range(1, 2):
			var ang := rng.randf() * TAU
			var rr := rng.randf_range(3.5, 6.0)
			_car(c + Vector3(cos(ang), 0, sin(ang)) * rr, Basis(Vector3.UP, rng.randf() * TAU), true)


# ------------------------------------------------------------------ litter, rubble
func _clear_of_cross(p: Vector3) -> bool:
	for q: Vector3 in cross_pts:
		if Vector2(q.x - p.x, q.z - p.z).length() < 4.0:
			return false
	return true


func _litter() -> void:
	for r: Dictionary in roads:
		if bool(r["rural"]):
			continue
		var t: PackedVector3Array = r["t"]
		var l := arc_len(t)
		var w := float(r["hw"])
		var a := 1.5
		while a < l - 1.5:
			var p := at_arc(t, a)
			var tg := tan_arc(t, a)
			var sd := side_of(tg)
			var s := 1.0 if rng.randf() < 0.5 else -1.0
			var ry := Basis(Vector3.UP, rng.randf() * TAU)
			var roll := rng.randf()
			if roll < 0.16:                                        # paper and cans in the gutter
				props.add("litter", Transform3D(ry, p + sd * s * rng.randf_range(w - 1.3, w - 0.5) + Vector3(0, Y_ROAD, 0)))
			elif roll < 0.24:                                      # and on the sidewalk
				props.add("litter", Transform3D(ry, p + sd * s * rng.randf_range(w + 0.8, w + SW - 0.4) + Vector3(0, Y_WALK, 0)))
			elif roll < 0.29:                                      # loose rubble anywhere on the road
				var rp := p + sd * rng.randf_range(-w + 0.8, w - 0.8) + Vector3(0, Y_ROAD, 0)
				if _clear_of_cross(rp):
					props.add("rubble_s", Transform3D(ry, rp))
			elif roll < 0.33:                                      # bin bags piled at the back of the sidewalk
				var bp := p + sd * s * (w + SW - 0.6) + Vector3(0, Y_WALK, 0)
				for k: int in rng.randi_range(1, 3):
					props.add("trash_bag", Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * rng.randf_range(0.8, 1.2)), bp + tg * (k * 0.9)))
			elif roll < 0.355:
				props.add("cardboard", Transform3D(ry, p + sd * s * rng.randf_range(w + 1.0, w + SW - 0.6) + Vector3(0, Y_WALK, 0)))
			elif roll < 0.365:
				props.add("tire", Transform3D(ry * Basis(Vector3.RIGHT, rng.randf_range(-0.2, 0.2)), p + sd * rng.randf_range(-w + 1.0, w - 1.0) + Vector3(0, Y_ROAD, 0)))
			elif roll < 0.372:
				props.add("pallet", Transform3D(ry, p + sd * s * (w + SW - 0.9) + Vector3(0, Y_WALK, 0)))
			elif roll < 0.382:                                     # rubble heap spilling off the kerb, coned off
				var hp := p + sd * s * (w - 1.6) + Vector3(0, Y_ROAD, 0)
				if _clear_of_cross(hp):
					props.add("rubble_l", Transform3D(ry, hp))
					props.collider(Transform3D(ry, hp + Vector3(0, 0.35, 0)), Vector3(2.6, 0.7, 2.6))
					for k2: int in 3:
						props.add("cone", Transform3D(Basis(Vector3.UP, rng.randf() * TAU), hp - sd * s * 2.6 + tg * (float(k2) - 1.0) * 1.6))
			a += 3.0
	# junction plates collect litter too
	for jd: Dictionary in juncs:
		if (jd["arms"] as Array).size() < 2:
			continue
		var c: Vector3 = jd["c"]
		for k3: int in rng.randi_range(1, 4):
			var ang := rng.randf() * TAU
			props.add("litter", Transform3D(Basis(Vector3.UP, rng.randf() * TAU), c + Vector3(cos(ang), 0, sin(ang)) * rng.randf_range(1.0, 7.0) + Vector3(0, Y_ROAD, 0)))
		if rng.randf() < 0.3:
			var ang2 := rng.randf() * TAU
			props.add("rubble_s", Transform3D(Basis(Vector3.UP, rng.randf() * TAU), c + Vector3(cos(ang2), 0, sin(ang2)) * rng.randf_range(2.0, 6.0) + Vector3(0, Y_ROAD, 0)))


# ------------------------------------------------------------------ sidewalk life
func _sidewalk_life() -> void:
	var leaf := Foliage.canopy_mat(Color(0.22, 0.42, 0.2))
	var trunk := Game.flat_mat(Color(0.25, 0.18, 0.13), 1.0)
	for r: Dictionary in roads:
		if bool(r["rural"]):
			continue
		var t: PackedVector3Array = r["t"]
		var l := arc_len(t)
		var w := float(r["hw"])
		var a := rng.randf_range(8.0, 16.0)
		var s := 1.0
		while a < l - 6.0:
			var p := at_arc(t, a)
			var tg := tan_arc(t, a)
			var sd := side_of(tg)
			s = -s
			var roll := rng.randf()
			var wp := p + sd * s * (w + 2.0) + Vector3(0, Y_WALK, 0)
			if (roll < 0.45 and int(r["kind"]) == RoadNet.KIND_STREET or roll < 0.3) and not city.near_bridge(wp, 9.0):
				# street tree in a grated pit
				var tp := p + sd * s * (w + 1.7) + Vector3(0, Y_WALK, 0)
				props.add("tree_pit", Transform3D(Basis(Vector3.UP, city._yaw_to(tg)), tp))
				var th := rng.randf_range(3.2, 4.4)
				props.add_box(trunk, Transform3D(Basis.from_scale(Vector3(0.32, th, 0.32)), tp + Vector3(0, th * 0.5, 0)), 160.0)
				props.collider(Transform3D(Basis(), tp + Vector3(0, th * 0.5, 0)), Vector3(0.4, th, 0.4))
				var mi := MeshInstance3D.new()
				var sm := SphereMesh.new()
				sm.radius = 1.7
				sm.height = 2.8
				sm.radial_segments = 10
				sm.rings = 5
				mi.mesh = sm
				mi.material_override = leaf
				mi.position = tp + Vector3(0, th + 0.9, 0)
				mi.scale = Vector3.ONE * rng.randf_range(0.85, 1.2)
				mi.visibility_range_end = 220.0
				city.root.add_child(mi)
			elif roll < 0.62:
				city._furniture(wp, -sd * s)
			elif roll < 0.7:
				props.add("newsbox", Transform3D(Basis(Vector3.UP, city._yaw_to(-sd * s)), wp))
			a += rng.randf_range(9.0, 15.0)
	# a newsbox or bin by some junction corners
	for jd: Dictionary in juncs:
		for cv: PackedVector3Array in (jd["corners"] as Array):
			if cv.size() < 3 or rng.randf() > 0.4:
				continue
			var mid := cv[cv.size() / 2]
			var c: Vector3 = jd["c"]
			var out := Vector3(mid.x - c.x, 0, mid.z - c.z).normalized()
			var pp := mid + out * 1.8 + Vector3(0, Y_WALK, 0)
			if rng.randf() < 0.5:
				props.add("newsbox", Transform3D(Basis(Vector3.UP, city._yaw_to(-out)), pp))
			else:
				props.add("bin", Transform3D(Basis(), pp))


# ------------------------------------------------------------------ back alleys
func _alleys() -> void:
	var puddle := Game.flat_mat(Color(0.06, 0.07, 0.09), 0.04, 0.4)
	for rd: Dictionary in net.roads:
		if int(rd["kind"]) != RoadNet.KIND_ALLEY:
			continue
		var p := smooth(rd["p"] as PackedVector3Array, 2)
		var l := arc_len(p)
		var w := float(rd["hw"])
		var a := 9.0
		var nci: int = rng.randi() % (city.neon_cols as Array).size()
		while a < l - 9.0:
			var q := at_arc(p, a)
			var tg := tan_arc(p, a)
			var sd := side_of(tg)
			var s := 1.0 if rng.randf() < 0.5 else -1.0
			var face := Basis(Vector3.UP, city._yaw_to(-sd * s))
			var r := rng.randf()
			var edge := q + sd * s * (w + 0.9)
			if r < 0.22:
				props.add("dumpster", Transform3D(face * Basis(Vector3.UP, PI * 0.5), edge + Vector3(0, 0.1, 0)))
				props.collider(Transform3D(face, edge + Vector3(0, 0.8, 0)), Vector3(1.2, 1.6, 2.1))
				city.add_obstacle(edge, Vector2(0.6, 1.05), atan2(face.z.x, face.z.z))
			elif r < 0.45:
				for k: int in rng.randi_range(2, 4):
					props.add("trash_bag", Transform3D(Basis(Vector3.UP, rng.randf() * TAU), edge + tg * (k * 0.8) + Vector3(0, 0.1, 0)))
			elif r < 0.6:
				props.add("pallet", Transform3D(face * Basis(Vector3.RIGHT, -1.3), edge + sd * s * 0.4 + Vector3(0, 0.6, 0)))
			elif r < 0.72:
				props.add("cardboard", Transform3D(Basis(Vector3.UP, rng.randf() * TAU), edge + Vector3(0, 0.1, 0)))
			if rng.randf() < 0.5:
				props.add("litter", Transform3D(Basis(Vector3.UP, rng.randf() * TAU), q + sd * rng.randf_range(-w, w) + Vector3(0, 0.1, 0)))
			if rng.randf() < 0.3:
				var sz := rng.randf_range(0.8, 2.0)
				props.add_box(puddle, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(sz, 0.01, sz * 0.7)), q + sd * rng.randf_range(-w * 0.6, w * 0.6) + Vector3(0, 0.115, 0)), 70.0)
			# strings of lights slung across the lane
			if rng.randf() < 0.35:
				var y := q.y + rng.randf_range(4.5, 6.5)
				(city.neon_xf[nci] as Array).append(Transform3D(Basis(Vector3.UP, city._yaw_to(sd)) * Basis.from_scale(Vector3(0.05, 0.05, w * 2.0 + 4.0)), Vector3(q.x, y, q.z)))
			a += rng.randf_range(5.0, 9.0)
