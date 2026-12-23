class_name RoadNet
extends RefCounted
## Road network shared by both maps: curved roads/paths/tunnels as polylines with elevation,
## a navigation graph built from them (crossings weld together), BFS routing for bots,
## a heightfield terrain that is flattened under the roads, and ribbon meshes for the road surfaces.

const KIND_MAIN := 0      # boulevard
const KIND_STREET := 1
const KIND_PATH := 2      # footpath / alley
const KIND_TRAIL := 3     # mountain trail
const KIND_TUNNEL := 4
const KIND_ALLEY := 5      # narrow back lane between buildings
const KIND_BRIDGE := 6     # overpass: climbs over a street on a deck (heights fixed, ground not flattened)
const HC := 12.0          # hash cell size

var pts := PackedVector3Array()   # graph nodes
var hw := PackedFloat32Array()    # road half width at each node
var adj: Array = []               # PackedInt32Array per node
var roads: Array = []             # {"p": PackedVector3Array, "hw", "kind", "flat", "n": PackedInt32Array, "bb": Rect2}
var weld := 4.6
var no_cut := false                # roads may fill but never cut below the natural ground (keeps tunnel roofs covered)
var _raw2: Array = []             # pending roads: [PackedVector2Array, hw, kind, flat, ys]
var _nh: Dictionary = {}          # cell -> PackedInt32Array of nodes
var _sh: Dictionary = {}          # cell -> PackedInt32Array of (road, seg) pairs for terrain flattening
var _bfs: Dictionary = {}
var flat_pad := 4.0               # flat shoulder beyond the road edge (sidewalks)
var sink := 0.0                   # ground is cut this far below main roads/streets (their surfaces carry collision)
var blend := 7.0                  # embankment blend distance
# terrain grid
var tx0 := 0.0
var tz0 := 0.0
var tcell := 2.5
var tnx := 0
var tnz := 0
var th := PackedFloat32Array()


# ------------------------------------------------------------------ curve helpers
static func bezier(a: Vector2, c: Vector2, b: Vector2, n: int = 24) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i: int in n + 1:
		var t := float(i) / float(n)
		out.append(a.lerp(c, t).lerp(c.lerp(b, t), t))
	return out


## A path between a and b that wiggles side to side (zero offset at both ends).
static func wiggle(a: Vector2, b: Vector2, amp: float, waves: float, phase: float = 0.0, n: int = 32) -> PackedVector2Array:
	var out := PackedVector2Array()
	var d := b - a
	var perp := Vector2(-d.y, d.x).normalized()
	for i: int in n + 1:
		var t := float(i) / float(n)
		out.append(a + d * t + perp * sin(t * PI * waves + phase) * sin(t * PI) * amp)
	return out


static func resample(poly: PackedVector2Array, spacing: float) -> PackedVector2Array:
	if poly.size() < 2:
		return poly
	var cum := PackedFloat32Array([0.0])
	for i: int in range(1, poly.size()):
		cum.append(cum[i - 1] + poly[i].distance_to(poly[i - 1]))
	var total := cum[cum.size() - 1]
	var n := maxi(1, roundi(total / spacing))
	var out := PackedVector2Array([poly[0]])
	var seg := 1
	for k: int in range(1, n):
		var target := total * float(k) / float(n)
		while seg < poly.size() - 1 and cum[seg] < target:
			seg += 1
		var l := cum[seg] - cum[seg - 1]
		var t := 0.0 if l <= 0.0 else (target - cum[seg - 1]) / l
		out.append(poly[seg - 1].lerp(poly[seg], t))
	out.append(poly[poly.size() - 1])
	return out


# ------------------------------------------------------------------ building the network
## Queue a road. ys (optional) gives fixed heights per resampled point (tunnels); otherwise the
## height comes from the terrain function at finalize().
func add_road(poly: PackedVector2Array, half_w: float, kind: int, flat: bool = true, spacing: float = 6.0, ys: Callable = Callable()) -> void:
	var rp := resample(poly, spacing)
	var bb := Rect2(rp[0], Vector2.ZERO)
	for q: Vector2 in rp:
		bb = bb.expand(q)
	_raw2.append([rp, half_w, kind, flat, ys, bb.grow(half_w)])


## Minimum (distance - half width) from a 2D point to any queued road (used before finalize).
## Stops early once the answer is known to be below stop_below.
func clearance(p: Vector2, stop_below: float = -INF) -> float:
	var best := INF
	for r: Array in _raw2:
		var bb: Rect2 = r[5]
		var dx := maxf(maxf(bb.position.x - p.x, p.x - bb.end.x), 0.0)
		var dz := maxf(maxf(bb.position.y - p.y, p.y - bb.end.y), 0.0)
		if Vector2(dx, dz).length() > best:
			continue
		var poly: PackedVector2Array = r[0]
		var h: float = r[1]
		for i: int in poly.size() - 1:
			var d := _seg_dist(p, poly[i], poly[i + 1])
			if d - h < best:
				best = d - h
				if best < stop_below:
					return best
	return best


static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	var t := 0.0 if l2 <= 0.0 else clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return p.distance_to(a + ab * t)


func _cell(x: float, z: float) -> Vector2i:
	return Vector2i(floori(x / HC), floori(z / HC))


func finalize(height_fn: Callable) -> void:
	for r: Array in _raw2:
		var poly: PackedVector2Array = r[0]
		var ys := PackedFloat32Array()
		ys.resize(poly.size())
		var fixed: Callable = r[4]
		for i: int in poly.size():
			ys[i] = float(fixed.call(poly[i], float(i) / float(maxi(1, poly.size() - 1)))) if fixed.is_valid() else float(height_fn.call(poly[i].x, poly[i].y))
		if not fixed.is_valid():   # smooth the grade so roads don't follow every bump
			for pass_i: int in 2:
				var sm := ys.duplicate()
				for i: int in range(1, poly.size() - 1):
					var a := maxi(0, i - 2)
					var b := mini(poly.size() - 1, i + 2)
					var s := 0.0
					for j: int in range(a, b + 1):
						s += ys[j]
					sm[i] = s / float(b - a + 1)
				if no_cut:
					for i2: int in poly.size():
						sm[i2] = maxf(sm[i2], float(height_fn.call(poly[i2].x, poly[i2].y)))
				ys = sm
		var p3 := PackedVector3Array()
		var bb := Rect2(poly[0], Vector2.ZERO)
		for i: int in poly.size():
			p3.append(Vector3(poly[i].x, ys[i], poly[i].y))
			bb = bb.expand(poly[i])
		roads.append({"p": p3, "hw": float(r[1]), "kind": int(r[2]), "flat": bool(r[3]), "n": PackedInt32Array(), "bb": bb.grow(float(r[1]) + 2.0)})
	_raw2.clear()
	# graph nodes (welding crossings) and links
	for ri: int in roads.size():
		var rd: Dictionary = roads[ri]
		var p3: PackedVector3Array = rd["p"]
		var ns := PackedInt32Array()
		var prev := -1
		for i: int in p3.size():
			var n := _add_node(p3[i], float(rd["hw"]))
			if n != prev and prev >= 0:
				_link(prev, n)
			if n != prev:
				ns.append(n)
			prev = n
		rd["n"] = ns
	# segment hash for terrain flattening
	for ri2: int in roads.size():
		var rd2: Dictionary = roads[ri2]
		if not bool(rd2["flat"]):
			continue
		var p: PackedVector3Array = rd2["p"]
		var infl := float(rd2["hw"]) + flat_pad + blend + 1.0
		for s: int in p.size() - 1:
			var lo := Vector2(minf(p[s].x, p[s + 1].x) - infl, minf(p[s].z, p[s + 1].z) - infl)
			var hi := Vector2(maxf(p[s].x, p[s + 1].x) + infl, maxf(p[s].z, p[s + 1].z) + infl)
			var c0 := _cell(lo.x, lo.y)
			var c1 := _cell(hi.x, hi.y)
			for cx: int in range(c0.x, c1.x + 1):
				for cz: int in range(c0.y, c1.y + 1):
					var key := Vector2i(cx, cz)
					if not _sh.has(key):
						_sh[key] = PackedInt32Array()
					var arr: PackedInt32Array = _sh[key]
					arr.append(ri2)
					arr.append(s)
					_sh[key] = arr


func _add_node(p: Vector3, half_w: float) -> int:
	var c := _cell(p.x, p.z)
	var best := -1
	var bd := weld * weld
	for dx: int in range(-1, 2):
		for dz: int in range(-1, 2):
			var key := Vector2i(c.x + dx, c.y + dz)
			if not _nh.has(key):
				continue
			for i: int in (_nh[key] as PackedInt32Array):
				if absf(pts[i].y - p.y) > 2.0:
					continue
				var d := Vector2(pts[i].x - p.x, pts[i].z - p.z).length_squared()
				if d < bd:
					bd = d
					best = i
	if best >= 0:
		hw[best] = maxf(hw[best], half_w)
		return best
	pts.append(p)
	hw.append(half_w)
	adj.append(PackedInt32Array())
	var id := pts.size() - 1
	if not _nh.has(c):
		_nh[c] = PackedInt32Array()
	var arr: PackedInt32Array = _nh[c]
	arr.append(id)
	_nh[c] = arr
	return id


func _link(a: int, b: int) -> void:
	var la: PackedInt32Array = adj[a]
	if la.has(b):
		return
	la.append(b)
	adj[a] = la
	var lb: PackedInt32Array = adj[b]
	lb.append(a)
	adj[b] = lb


# ------------------------------------------------------------------ queries
func nearest(p: Vector3) -> int:
	var c := _cell(p.x, p.z)
	var best := -1
	var bd := INF
	for r: int in 6:
		for dx: int in range(-r, r + 1):
			for dz: int in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) != r:
					continue
				var key := Vector2i(c.x + dx, c.y + dz)
				if not _nh.has(key):
					continue
				for i: int in (_nh[key] as PackedInt32Array):
					var q := pts[i]
					var d := (q.x - p.x) * (q.x - p.x) + (q.z - p.z) * (q.z - p.z) + (q.y - p.y) * (q.y - p.y) * 4.0
					if d < bd:
						bd = d
						best = i
		if best >= 0 and bd < pow(r * HC, 2.0):
			return best
	if best >= 0:
		return best
	for i2: int in pts.size():
		var d2 := pts[i2].distance_squared_to(p)
		if d2 < bd:
			bd = d2
			best = i2
	return best


func degree(i: int) -> int:
	return (adj[i] as PackedInt32Array).size()


## Next node on a shortest route from cur to goal (random among equally short options).
func next_hop(cur: int, goal: int) -> int:
	if cur == goal or cur < 0 or goal < 0:
		return cur
	var d: PackedInt32Array
	if _bfs.has(goal):
		d = _bfs[goal]
	else:
		d = _run_bfs(goal)
		_bfs[goal] = d
	var dc := d[cur]
	if dc <= 0:
		return cur
	var opts := PackedInt32Array()
	for nb: int in (adj[cur] as PackedInt32Array):
		if d[nb] == dc - 1:
			opts.append(nb)
	if opts.is_empty():
		return cur
	return opts[randi() % opts.size()]


func _run_bfs(goal: int) -> PackedInt32Array:
	var d := PackedInt32Array()
	d.resize(pts.size())
	d.fill(-1)
	d[goal] = 0
	var q := PackedInt32Array([goal])
	var h := 0
	while h < q.size():
		var c := q[h]
		h += 1
		for nb: int in (adj[c] as PackedInt32Array):
			if d[nb] < 0:
				d[nb] = d[c] + 1
				q.append(nb)
	return d


func reachable(a: int, b: int) -> bool:
	if a == b:
		return true
	if not _bfs.has(b):
		_bfs[b] = _run_bfs(b)
	return (_bfs[b] as PackedInt32Array)[a] >= 0


## Keeps a position within the lane between nodes a and b (bot strafing).
func clamp_lane(p: Vector3, a: int, b: int, margin: float = 1.2) -> Vector3:
	var A := Vector2(pts[a].x, pts[a].z)
	var B := Vector2(pts[b].x, pts[b].z)
	var P := Vector2(p.x, p.z)
	var ab := B - A
	var l2 := ab.length_squared()
	var t := 0.0 if l2 <= 0.0 else clampf((P - A).dot(ab) / l2, 0.0, 1.0)
	var q := A + ab * t
	var lat := P - q
	var lim := maxf(minf(hw[a], hw[b]) - margin, 0.4)
	if lat.length() > lim:
		lat = lat.normalized() * lim
	return Vector3(q.x + lat.x, p.y, q.y + lat.y)


## Distance from a point to the nearest flattened road edge (negative = on the road). INF if far.
func road_excess(x: float, z: float) -> float:
	var key := _cell(x, z)
	if not _sh.has(key):
		return INF
	var arr: PackedInt32Array = _sh[key]
	var best := INF
	var P := Vector2(x, z)
	var k := 0
	while k < arr.size():
		var rd: Dictionary = roads[arr[k]]
		var p: PackedVector3Array = rd["p"]
		var s := arr[k + 1]
		k += 2
		var d := _seg_dist(P, Vector2(p[s].x, p[s].z), Vector2(p[s + 1].x, p[s + 1].z)) - float(rd["hw"])
		if d < best:
			best = d
	return best


func _flatten(x: float, z: float, h: float) -> float:
	var key := _cell(x, z)
	if not _sh.has(key):
		return h
	var arr: PackedInt32Array = _sh[key]
	var best := INF
	var by := h
	var bsink := 0.0
	var P := Vector2(x, z)
	var k := 0
	while k < arr.size():
		var rd: Dictionary = roads[arr[k]]
		var p: PackedVector3Array = rd["p"]
		var s := arr[k + 1]
		k += 2
		var A := Vector2(p[s].x, p[s].z)
		var B := Vector2(p[s + 1].x, p[s + 1].z)
		var ab := B - A
		var l2 := ab.length_squared()
		var t := 0.0 if l2 <= 0.0 else clampf((P - A).dot(ab) / l2, 0.0, 1.0)
		var d := P.distance_to(A + ab * t) - float(rd["hw"])
		if d < best:
			best = d
			by = lerpf(p[s].y, p[s + 1].y, t)
			var kd := int(rd["kind"])
			bsink = sink if kd == KIND_MAIN or kd == KIND_STREET else 0.0
	if best < flat_pad:
		return by - bsink
	if best < flat_pad + blend:
		var u := (best - flat_pad) / blend
		return lerpf(by - bsink, h, u * u * (3.0 - 2.0 * u))
	return h


# ------------------------------------------------------------------ terrain
func build_heights(x0: float, z0: float, x1: float, z1: float, cell: float, raw: Callable) -> void:
	tx0 = x0
	tz0 = z0
	tcell = cell
	tnx = int((x1 - x0) / cell) + 1
	tnz = int((z1 - z0) / cell) + 1
	th.resize(tnx * tnz)
	for iz: int in tnz:
		var z := z0 + iz * cell
		for ix: int in tnx:
			var x := x0 + ix * cell
			th[iz * tnx + ix] = _flatten(x, z, float(raw.call(x, z)))


## Terrain height exactly as the mesh is triangulated.
func height_at(x: float, z: float) -> float:
	var fx := (x - tx0) / tcell
	var fz := (z - tz0) / tcell
	var ix := clampi(floori(fx), 0, tnx - 2)
	var iz := clampi(floori(fz), 0, tnz - 2)
	var u := clampf(fx - ix, 0.0, 1.0)
	var v := clampf(fz - iz, 0.0, 1.0)
	var a := th[iz * tnx + ix]
	var b := th[iz * tnx + ix + 1]
	var c := th[(iz + 1) * tnx + ix]
	var d := th[(iz + 1) * tnx + ix + 1]
	if u + v <= 1.0:
		return a + (b - a) * u + (c - a) * v
	return d + (c - d) * (1.0 - u) + (b - d) * (1.0 - v)


## Builds the terrain mesh + collision. color_fn(x, z, h, normal) -> Color; skip_fn(cx, cz) -> bool drops a cell.
func terrain_mesh(parent: Node3D, mat: Material, color_fn: Callable, skip_fn: Callable = Callable(), uv_scale: float = 0.125) -> void:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	verts.resize(tnx * tnz)
	norms.resize(tnx * tnz)
	cols.resize(tnx * tnz)
	uvs.resize(tnx * tnz)
	for iz: int in tnz:
		for ix: int in tnx:
			var i := iz * tnx + ix
			var hl := th[iz * tnx + maxi(ix - 1, 0)]
			var hr := th[iz * tnx + mini(ix + 1, tnx - 1)]
			var hd := th[maxi(iz - 1, 0) * tnx + ix]
			var hu := th[mini(iz + 1, tnz - 1) * tnx + ix]
			var n := Vector3(hl - hr, 2.0 * tcell, hd - hu).normalized()
			var x := tx0 + ix * tcell
			var z := tz0 + iz * tcell
			verts[i] = Vector3(x, th[i], z)
			norms[i] = n
			uvs[i] = Vector2(x, z) * uv_scale
			cols[i] = color_fn.call(x, z, th[i], n)
	var idx := PackedInt32Array()
	var faces := PackedVector3Array()
	for iz2: int in tnz - 1:
		for ix2: int in tnx - 1:
			if skip_fn.is_valid() and bool(skip_fn.call(tx0 + (ix2 + 0.5) * tcell, tz0 + (iz2 + 0.5) * tcell)):
				continue
			var a := iz2 * tnx + ix2
			var b := a + 1
			var c := a + tnx
			var d := c + 1
			# clockwise seen from above = front face (the old order faced down, so the ground was culled)
			idx.append_array(PackedInt32Array([a, b, c, b, d, c]))
			faces.append_array(PackedVector3Array([verts[a], verts[b], verts[c], verts[b], verts[d], verts[c]]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = mat
	parent.add_child(mi)
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shp := ConcavePolygonShape3D.new()
	shp.set_faces(faces)
	cs.shape = shp
	sb.add_child(cs)
	parent.add_child(sb)


## One mesh of road surfaces for the given kinds (extra widens it, e.g. for sidewalks).
func ribbon(parent: Node3D, kinds: Array, extra: float, yoff: float, mat: Material, uv_scale: float = 0.125) -> void:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	for rd: Dictionary in roads:
		if not kinds.has(int(rd["kind"])):
			continue
		var p: PackedVector3Array = rd["p"]
		var w := float(rd["hw"]) + extra
		var base := verts.size()
		for i: int in p.size():
			var t := p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]
			t.y = 0.0
			t = t.normalized()
			var perp := Vector3(-t.z, 0.0, t.x)
			var c := p[i] + Vector3(0, yoff, 0)
			for s: float in [1.0, -1.0]:
				var v := c + perp * w * s
				verts.append(v)
				uvs.append(Vector2(v.x, v.z) * uv_scale)
				norms.append(Vector3.UP)
		for i2: int in p.size() - 1:
			var a := base + i2 * 2
			idx.append_array(PackedInt32Array([a, a + 1, a + 2, a + 1, a + 3, a + 2]))
	if verts.is_empty():
		return
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


## Frame along a road at sample i: origin on the road, -Z along the road (3D, follows the grade), X to the right.
static func frame_at(p: PackedVector3Array, i: int) -> Basis:
	var t := p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]
	if t.length_squared() < 0.0001:
		t = Vector3(0, 0, -1)
	return Basis.looking_at(t.normalized(), Vector3.UP)
