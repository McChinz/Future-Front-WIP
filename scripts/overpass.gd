class_name Overpass
extends RefCounted
## Road overpasses: a two-lane road climbs on ramps out of the blocks either side of a street, crosses it
## on a concrete deck about 7 m up and comes back down. You can drive... well, run, over the top, and the
## street keeps going underneath it, between the piers. Each one is a KIND_BRIDGE road in the RoadNet
## (heights fixed by its own profile), so bots path over the deck on the graph and under it on the street.

const SLAB := 1.1        # deck thickness
const EDGE := 0.7        # walkway strip outside the lanes, under the parapets
const PARAPET_H := 1.05
const PARAPET_W := 0.35
const END_TRIM := 11.0   # start the ramp surface clear of the cross streets' asphalt and sidewalks


static func build(city, asphalt: Material) -> void:
	var net: RoadNet = city.net
	var bi := 0
	var concrete := Game.flat_mat(Color(0.6, 0.59, 0.57), 0.92)
	var dark := Game.flat_mat(Color(0.36, 0.36, 0.37), 0.95)
	var yellow := Game.flat_mat(Color(0.88, 0.72, 0.25), 0.7)
	var white := Game.flat_mat(Color(0.86, 0.86, 0.84), 0.7)
	for rd: Dictionary in net.roads:
		if int(rd["kind"]) != RoadNet.KIND_BRIDGE:
			continue
		if bi >= (city.bridges as Array).size():
			break
		var br: Dictionary = city.bridges[bi]
		bi += 1
		var raw: PackedVector3Array = rd["p"]
		var hw := float(rd["hw"])
		var full := Streets.smooth(raw, 2)
		var L := Streets.arc_len(full)
		var p := Streets.cut(full, END_TRIM, L - END_TRIM)
		if p.size() < 4:
			continue
		# re-sample evenly (1.5 m) so the slab sides and parapets stay smooth on the ramps
		var n := maxi(4, int(Streets.arc_len(p) / 1.5))
		var q := PackedVector3Array()
		var pl := Streets.arc_len(p)
		for i: int in n + 1:
			q.append(Streets.at_arc(p, pl * float(i) / float(n)))
		var sd := Streets.sides(q)
		var top := hw + EDGE
		# --- deck + ramp body: top (asphalt lanes + concrete edges), sides and underside, all solid
		var VA := PackedVector3Array()
		var IA := PackedInt32Array()
		var VC := PackedVector3Array()
		var IC := PackedInt32Array()
		_strip(VA, IA, q, sd, -hw, hw, Streets.Y_ROAD, Streets.Y_ROAD)
		_strip(VC, IC, q, sd, -top, -hw, Streets.Y_ROAD + 0.05, Streets.Y_ROAD + 0.05)
		_strip(VC, IC, q, sd, hw, top, Streets.Y_ROAD + 0.05, Streets.Y_ROAD + 0.05)
		_wall(VC, IC, q, sd, -top, Streets.Y_ROAD + 0.05, Streets.Y_ROAD - SLAB, true)
		_wall(VC, IC, q, sd, top, Streets.Y_ROAD + 0.05, Streets.Y_ROAD - SLAB, false)
		_strip(VC, IC, q, sd, top, -top, Streets.Y_ROAD - SLAB, Streets.Y_ROAD - SLAB)   # underside (faces down)
		_mesh(city, VA, IA, asphalt, 0.25, true)
		_mesh(city, VC, IC, concrete, 0.25, true)
		# --- parapets along both edges (solid, so you can't fall off; low enough to shoot over)
		var VP := PackedVector3Array()
		var IP := PackedInt32Array()
		for s: float in [-1.0, 1.0]:
			var o0 := s * top
			var o1 := s * (top - PARAPET_W)
			var y0 := Streets.Y_ROAD + 0.05
			var y1 := y0 + PARAPET_H
			_wall(VP, IP, q, sd, o0, y1, y0 - 0.02, s < 0.0)
			_wall(VP, IP, q, sd, o1, y1, y0 - 0.02, s > 0.0)
			_strip(VP, IP, q, sd, minf(o0, o1), maxf(o0, o1), y1, y1)
		_mesh(city, VP, IP, concrete, 0.25, true)
		# --- lane paint on the deck: double yellow centre, white edge lines
		var streets: Streets = city.streets
		streets.paint(yellow, q, 0.08, 0.2)
		streets.paint(yellow, q, -0.2, -0.08)
		streets.paint(white, q, hw - 0.4, hw - 0.25)
		streets.paint(white, q, -hw + 0.25, -hw + 0.4)
		streets.bag_flush()
		# --- piers: two pairs either side of the street underneath, plus one pair half way up each ramp
		var m2: Vector2 = br["m"]
		var ax: Vector2 = br["axis"]
		var d0 := float(br["d0"])
		var rl := float(br["rl"])
		for along: float in [-(d0 - 1.4), d0 - 1.4, -(d0 + rl * 0.45), d0 + rl * 0.45]:
			var c2 := m2 + ax * along
			var ci := _closest(q, c2)
			var cpt := q[ci]
			var g := net.height_at(cpt.x, cpt.z)
			var under := cpt.y + Streets.Y_ROAD - SLAB
			if under - g < 1.6:
				continue
			var tg := (q[mini(ci + 1, q.size() - 1)] - q[maxi(ci - 1, 0)]).normalized()
			var sv := sd[ci]
			var yaw := atan2(tg.x, tg.z)
			# pier cap (cross beam) under the deck
			var cap_h := 0.7
			_box(city, dark, Basis(Vector3.UP, yaw), cpt + Vector3(0, Streets.Y_ROAD - SLAB - cap_h * 0.5, 0), Vector3(top * 2.0 - 0.6, cap_h, 1.4))
			for s2: float in [-1.0, 1.0]:
				var col_c := cpt + sv * s2 * (hw - 1.3)
				var gy := net.height_at(col_c.x, col_c.z) - 0.4
				var h := under - cap_h - gy
				if h < 0.5:
					continue
				_box(city, concrete, Basis(Vector3.UP, yaw), Vector3(col_c.x, gy + h * 0.5, col_c.z), Vector3(1.1, h, 1.1))
				city.add_obstacle(col_c, Vector2(0.65, 0.65), yaw)
		# a sign on the deck fascia over the street, facing both ways
		var mi := _closest(q, m2)
		var mp := q[mi]
		for s3: float in [-1.0, 1.0]:
			var lab := Label3D.new()
			lab.text = "OVERPASS %d" % bi
			lab.font_size = 96
			lab.pixel_size = 0.01
			lab.modulate = Color(0.95, 0.85, 0.3)
			lab.outline_size = 10
			var fwd := sd[mi] * s3
			lab.position = mp + fwd * (top + 0.03) + Vector3(0, Streets.Y_ROAD - SLAB * 0.5, 0)
			lab.basis = Basis.looking_at(-fwd, Vector3.UP)
			city.root.add_child(lab)


## Flat strip between lateral offsets o0 (left) and o1 at heights y0/y1 above the centreline. With o0 < o1
## the strip faces up; swapped it faces down.
static func _strip(V: PackedVector3Array, I: PackedInt32Array, p: PackedVector3Array, sd: PackedVector3Array, o0: float, o1: float, y0: float, y1: float) -> void:
	var base := V.size()
	for i: int in p.size():
		V.append(p[i] + sd[i] * o0 + Vector3(0, y0, 0))
		V.append(p[i] + sd[i] * o1 + Vector3(0, y1, 0))
	for i2: int in p.size() - 1:
		var a := base + i2 * 2
		I.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])


## Vertical wall at lateral offset o from height ya down to yb. left=true faces -side (outwards on the left).
static func _wall(V: PackedVector3Array, I: PackedInt32Array, p: PackedVector3Array, sd: PackedVector3Array, o: float, ya: float, yb: float, left: bool) -> void:
	var base := V.size()
	for i: int in p.size():
		V.append(p[i] + sd[i] * o + Vector3(0, ya, 0))
		V.append(p[i] + sd[i] * o + Vector3(0, yb, 0))
	for i2: int in p.size() - 1:
		var a := base + i2 * 2
		if left:
			I.append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3])
		else:
			I.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])


static func _mesh(city, V: PackedVector3Array, I: PackedInt32Array, mat: Material, uvs: float, solid: bool) -> void:
	if V.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: int in I.size():
		var v := V[I[k]]
		st.set_uv(Vector2(v.x + v.y, v.z + v.y) * uvs)
		st.add_vertex(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	city.root.add_child(mi)
	if not solid:
		return
	var faces := PackedVector3Array()
	for k2: int in I.size():
		faces.append(V[I[k2]])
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


static func _box(city, mat: Material, b: Basis, c: Vector3, size: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.transform = Transform3D(b, c)
	city.root.add_child(mi)
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shp := BoxShape3D.new()
	shp.size = size
	cs.shape = shp
	sb.add_child(cs)
	sb.transform = Transform3D(b, c)
	city.root.add_child(sb)


static func _closest(p: PackedVector3Array, c: Vector2) -> int:
	var best := 0
	var bd := INF
	for i: int in p.size():
		var d := Vector2(p[i].x - c.x, p[i].z - c.y).length_squared()
		if d < bd:
			bd = d
			best = i
	return best
