extends RefCounted
## "Summit Vault": a 50v50 map. A military facility tunnelled into a mountain (a grid of lit
## corridors under a rock ceiling) with an open-air ring road around it, snowy spawn plateaus,
## ramps and jump pads up the cliffs, and a fortified summit you can fight over.
## Exposes the same interface as city.gd (grid nodes, lanes, perches) so the bot AI works unchanged.

const N := 4
const BLOCK := 24.0
const STREET := 10.0
const PITCH := BLOCK + STREET
const SPAWN_DEPTH := 26.0
const LANE := 3.0
const CEIL := 8.0              # corridor ceiling height
const ROCK_TOP := 9.2          # mountain surface at the facility edge
const PEAK := 44.0

var size: float = N * PITCH + STREET
var nodes_n: int = N + 1
var grid_n: int = N
var spawn_depth: float = SPAWN_DEPTH
var team_size: int = 50
var match_time: float = 600.0
var map_name := "Summit Vault"
var root: Node3D
var rng := RandomNumberGenerator.new()
var perches: Array = []
var lamp_lights: Array = []
var jump_pads: Array = []      # [position, radius, launch speed]
var props: PropKit
# unused city features (kept so shared tools can query them safely)
var banner_xf: Array = []
var roof_holos: Array = []
var plaza_pts: Array = []
var park_pts: Array = []
var bridge_pts: Array = []
var landmark_pts: Dictionary = {}
var _box_meshes: Dictionary = {}
var _noise := FastNoiseLite.new()


func node_pos(ix: int, iz: int) -> Vector3:
	return Vector3(ix * PITCH + STREET * 0.5, 0.0, iz * PITCH + STREET * 0.5)


func nearest_node(p: Vector3) -> Vector2i:
	var ix := clampi(roundi((p.x - STREET * 0.5) / PITCH), 0, N)
	var iz := clampi(roundi((p.z - STREET * 0.5) / PITCH), 0, N)
	return Vector2i(ix, iz)


func clamp_to_street(p: Vector3) -> Vector3:
	var nn := nearest_node(p)
	var c := node_pos(nn.x, nn.y)
	var out := p
	if absf(p.z - c.z) <= absf(p.x - c.x):
		out.z = clampf(p.z, c.z - LANE, c.z + LANE)
	else:
		out.x = clampf(p.x, c.x - LANE, c.x + LANE)
	return out


## True when a point is inside the tunnels (under the rock ceiling).
func covered(p: Vector3) -> bool:
	return p.x > STREET and p.x < size - STREET and p.z > STREET and p.z < size - STREET and p.y < CEIL


# ------------------------------------------------------------------ primitives
func _mesh(sz: Vector3) -> BoxMesh:
	var key := "%.2f_%.2f_%.2f" % [sz.x, sz.y, sz.z]
	if not _box_meshes.has(key):
		var bm := BoxMesh.new()
		bm.size = sz
		_box_meshes[key] = bm
	return _box_meshes[key]


func box(pos: Vector3, sz: Vector3, m: Material, collide: bool = true, rot_y: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh(sz)
	mi.material_override = m
	mi.position = pos
	mi.rotation.y = rot_y
	root.add_child(mi)
	if collide:
		props.collider(Transform3D(Basis(Vector3.UP, rot_y), pos), sz)
	return mi


func slab(xf: Transform3D, sz: Vector3, m: Material, collide: bool = true) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh(sz)
	mi.material_override = m
	mi.transform = xf
	root.add_child(mi)
	if collide:
		props.collider(xf, sz)


func _yaw_to(dir: Vector3) -> float:
	return atan2(-dir.x, -dir.z)


# ------------------------------------------------------------------ build
func build(parent: Node3D, seed_value: int) -> void:
	rng.seed = seed_value
	_noise.seed = seed_value
	_noise.frequency = 0.035
	_noise.fractal_octaves = 4
	root = Node3D.new()
	root.name = "Mountain"
	parent.add_child(root)
	props = PropKit.new(root)
	var floor_m := Game.flat_mat(Color(0.34, 0.36, 0.4), 0.85)
	var wall := Game.flat_mat(Color(0.16, 0.17, 0.19), 0.55, 0.45)
	var trim := Game.flat_mat(Color(0.07, 0.07, 0.08), 0.5, 0.6)
	var snow := Game.flat_mat(Color(0.76, 0.8, 0.86), 0.75)
	# ground everywhere (tunnel floor, ring road and spawn plateaus)
	box(Vector3(size * 0.5, -0.5, size * 0.5), Vector3(size + SPAWN_DEPTH * 2.0 + 60.0, 1.0, size + 60.0), floor_m)
	_terrain()
	_facility(wall, trim)
	_ring_road(snow)
	_spawn_ramps(wall, trim)
	_summit(wall, trim)
	_bounds()
	props.finish(root)
	print("MOUNTAIN lamps ", lamp_lights.size(), " perches ", perches.size(), " pads ", jump_pads.size())


# ------------------------------------------------------------------ terrain
func height(x: float, z: float) -> float:
	var inner := x > STREET and x < size - STREET and z > STREET and z < size - STREET
	var c := Vector2(size * 0.5, size * 0.5)
	var dpk := Vector2(x, z).distance_to(c)
	if inner:
		var hpk := (PEAK - ROCK_TOP) * exp(-pow(dpk / 52.0, 2.0)) + ROCK_TOP
		hpk += _noise.get_noise_2d(x, z) * 3.0 * clampf(dpk / 20.0, 0.0, 1.0)
		if dpk < 11.0:
			hpk = PEAK            # flat summit plateau
		elif dpk < 16.0:
			hpk = lerpf(PEAK, hpk, (dpk - 11.0) / 5.0)
		return maxf(hpk, ROCK_TOP)
	# outside the facility: flat snow on the ring road and plateaus, then enclosing mountains
	var ox := 0.0
	if x < -SPAWN_DEPTH:
		ox = -SPAWN_DEPTH - x
	elif x > size + SPAWN_DEPTH:
		ox = x - size - SPAWN_DEPTH
	var oz := 0.0
	if z < -2.0:
		oz = -2.0 - z
	elif z > size + 2.0:
		oz = z - size - 2.0
	var o := maxf(ox, oz)
	if o <= 0.0:
		return 0.03
	return 0.03 + minf(o * 2.2, 70.0) + (_noise.get_noise_2d(x * 1.7, z * 1.7) + 1.0) * 6.0 * clampf(o / 10.0, 0.0, 1.0)


func _terrain() -> void:
	var cell := 2.0
	var x0 := -SPAWN_DEPTH - 70.0
	var x1 := size + SPAWN_DEPTH + 70.0
	var z0 := -70.0
	var z1 := size + 70.0
	var nx := int((x1 - x0) / cell) + 1
	var nz := int((z1 - z0) / cell) + 1
	var hs := PackedFloat32Array()
	hs.resize(nx * nz)
	for iz: int in nz:
		for ix: int in nx:
			hs[iz * nx + ix] = height(x0 + ix * cell, z0 + iz * cell)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	verts.resize(nx * nz)
	norms.resize(nx * nz)
	cols.resize(nx * nz)
	for iz: int in nz:
		for ix: int in nx:
			var i := iz * nx + ix
			var hl := hs[iz * nx + maxi(ix - 1, 0)]
			var hr := hs[iz * nx + mini(ix + 1, nx - 1)]
			var hd := hs[maxi(iz - 1, 0) * nx + ix]
			var hu := hs[mini(iz + 1, nz - 1) * nx + ix]
			var n := Vector3(hl - hr, 2.0 * cell, hd - hu).normalized()
			verts[i] = Vector3(x0 + ix * cell, hs[i], z0 + iz * cell)
			norms[i] = n
			var steep := 1.0 - n.y
			var v := 0.04 * _noise.get_noise_2d(ix * 7.0, iz * 7.0)
			var snowc := Color(0.76 + v, 0.8 + v, 0.86 + v)
			var rock := Color(0.24 + v, 0.24 + v, 0.26 + v)
			cols[i] = snowc.lerp(rock, clampf((steep - 0.22) * 3.0, 0.0, 1.0))
	var idx := PackedInt32Array()
	var faces := PackedVector3Array()
	for iz: int in nz - 1:
		for ix: int in nx - 1:
			var a := iz * nx + ix
			var b := a + 1
			var c := a + nx
			var d := c + 1
			var ha := hs[a]
			var hb := hs[b]
			var hc := hs[c]
			var hd2 := hs[d]
			if maxf(maxf(ha, hb), maxf(hc, hd2)) < 0.1:
				continue   # flat ground: the floor slab already covers it
			var qx := x0 + (ix + 0.5) * cell
			var qz := z0 + (iz + 0.5) * cell
			if minf(minf(ha, hb), minf(hc, hd2)) < 0.1 and qx > STREET - 3.0 and qx < size - STREET + 3.0 and qz > STREET - 3.0 and qz < size - STREET + 3.0:
				continue   # facility edge: the walls form the cliff, keep tunnel mouths open
			idx.append_array(PackedInt32Array([a, c, b, b, c, d]))
			faces.append_array(PackedVector3Array([verts[a], verts[c], verts[b], verts[b], verts[c], verts[d]]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.82
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = m
	root.add_child(mi)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shp := ConcavePolygonShape3D.new()
	shp.set_faces(faces)
	cs.shape = shp
	sb.add_child(cs)
	root.add_child(sb)
	# snow-covered boulders on the slopes (cover up top)
	var rockm := Game.flat_mat(Color(0.3, 0.3, 0.33), 0.9)
	for k: int in 46:
		var p := Vector3(rng.randf_range(STREET + 4.0, size - STREET - 4.0), 0, rng.randf_range(STREET + 4.0, size - STREET - 4.0))
		if Vector2(p.x, p.z).distance_to(Vector2(size * 0.5, size * 0.5)) < 13.0:
			continue
		p.y = height(p.x, p.z)
		var r := rng.randf_range(0.8, 2.2)
		var sm := SphereMesh.new()
		sm.radius = r
		sm.height = r * 1.3
		sm.radial_segments = 8
		sm.rings = 4
		var bmi := MeshInstance3D.new()
		bmi.mesh = sm
		bmi.material_override = rockm
		bmi.position = p + Vector3(0, r * 0.35, 0)
		bmi.rotation = Vector3(rng.randf() * 0.4, rng.randf() * TAU, rng.randf() * 0.4)
		root.add_child(bmi)
		props.collider(Transform3D(Basis(), bmi.position), Vector3(r * 1.5, r * 1.1, r * 1.5))
	# sniper perches along the cliff top, overlooking the ring road
	for side: int in 4:
		for k2: int in 4:
			var t := (k2 + 0.5) / 4.0
			var along := STREET + 6.0 + t * (size - 2.0 * STREET - 12.0)
			var p2 := Vector3.ZERO
			var out := Vector3.ZERO
			if side == 0:
				p2 = Vector3(STREET + 3.0, 0, along)
				out = Vector3(-1, 0, 0)
			elif side == 1:
				p2 = Vector3(size - STREET - 3.0, 0, along)
				out = Vector3(1, 0, 0)
			elif side == 2:
				p2 = Vector3(along, 0, STREET + 2.0)
				out = Vector3(0, 0, -1)
			else:
				p2 = Vector3(along, 0, size - STREET - 2.0)
				out = Vector3(0, 0, 1)
			p2.y = height(p2.x, p2.z)
			perches.append({"pos": p2, "node": nearest_node(p2 + out * 8.0), "yaw": atan2(-out.x, -out.z), "taken": false})


# ------------------------------------------------------------------ facility (tunnels)
func _facility(wall: Material, trim: Material) -> void:
	var glow_w := Game.glow_mat(Color(0.85, 0.95, 1.0), 2.2)
	var glow_c := Game.glow_mat(Color(0.2, 0.9, 1.0), 2.6)
	var glow_r := Game.glow_mat(Color(1.0, 0.25, 0.3), 2.4)
	var hazard := Game.glow_mat(Color(1.0, 0.72, 0.1), 0.9)
	var window := Game.glow_mat(Color(0.35, 0.65, 0.85), 0.7)
	var rock_ceiling := Game.flat_mat(Color(0.12, 0.12, 0.13), 0.7, 0.3)
	var pipe := Game.flat_mat(Color(0.3, 0.32, 0.34), 0.4, 0.8)
	# solid blocks (rock behind facility walls) up to the ceiling
	for bx: int in N:
		for bz: int in N:
			var cx := bx * PITCH + STREET + BLOCK * 0.5
			var cz := bz * PITCH + STREET + BLOCK * 0.5
			box(Vector3(cx, CEIL * 0.5 + 0.5, cz), Vector3(BLOCK, CEIL + 1.0, BLOCK), wall)
			for f: int in 4:
				var n := [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)][f] as Vector3
				var lat := Vector3(n.z, 0, -n.x)
				var fb := Basis(Vector3.UP, _yaw_to(-n))
				var face := Vector3(cx, 0, cz) + n * (BLOCK * 0.5)
				# ribs, hazard skirting, pipe runs, light panels, windows and a door per wall
				for r: int in 8:
					var o := -BLOCK * 0.5 + 1.5 + r * 3.0
					props.add_box(trim, Transform3D(fb * Basis.from_scale(Vector3(0.35, CEIL, 0.3)), face + lat * o + n * 0.15 + Vector3(0, CEIL * 0.5, 0)), 90.0)
				for s: int in 12:
					var o2 := -BLOCK * 0.5 + 1.0 + s * 2.0
					props.add_box(hazard if s % 2 == 0 else trim, Transform3D(fb * Basis.from_scale(Vector3(1.0, 0.35, 0.06)), face + lat * o2 + n * 0.04 + Vector3(0, 0.25, 0)), 70.0)
				for pz: int in 3:
					props.add_box(pipe, Transform3D(fb * Basis.from_scale(Vector3(BLOCK, 0.16, 0.16)), face + n * (0.3 + pz * 0.2) + Vector3(0, 6.2 + pz * 0.25, 0)), 110.0)
				props.add_box(glow_c, Transform3D(fb * Basis.from_scale(Vector3(BLOCK - 1.0, 0.06, 0.05)), face + n * 0.05 + Vector3(0, 5.4, 0)), 120.0)
				if rng.randf() < 0.6:
					var wo := rng.randf_range(-6.0, 6.0)
					props.add_box(window, Transform3D(fb * Basis.from_scale(Vector3(5.0, 1.6, 0.05)), face + lat * wo + n * 0.03 + Vector3(0, 3.0, 0)), 110.0)
					props.add_box(trim, Transform3D(fb * Basis.from_scale(Vector3(5.3, 0.15, 0.2)), face + lat * wo + n * 0.08 + Vector3(0, 3.85, 0)), 110.0)
				var dz := rng.randf_range(-7.0, 7.0)
				props.add_box(trim, Transform3D(fb * Basis.from_scale(Vector3(2.6, 3.2, 0.25)), face + lat * dz + n * 0.1 + Vector3(0, 1.6, 0)), 110.0)
				props.add_box(glow_r if rng.randf() < 0.4 else glow_c, Transform3D(fb * Basis.from_scale(Vector3(2.8, 0.08, 0.08)), face + lat * dz + n * 0.2 + Vector3(0, 3.25, 0)), 110.0)
				if rng.randf() < 0.5:
					props.add("ac_unit", Transform3D(Basis(Vector3.UP, _yaw_to(n)) * Basis.from_scale(Vector3(0.6, 0.6, 0.6)), face + lat * rng.randf_range(-9.0, 9.0) + n * 0.35 + Vector3(0, 4.6, 0)))
	# rock ceiling over every street inside the facility, with light strips and real lamps
	for i: int in nodes_n:
		var line := node_pos(i, 0).x
		for horizontal: bool in [true, false]:
			for j: int in N:
				var a0 := j * PITCH + STREET
				if i == 0 or i == N:
					continue
				var c := Vector3(a0 + BLOCK * 0.5, CEIL + 0.5, line) if horizontal else Vector3(line, CEIL + 0.5, a0 + BLOCK * 0.5)
				var sz := Vector3(BLOCK, 1.0, STREET) if horizontal else Vector3(STREET, 1.0, BLOCK)
				box(c, sz, rock_ceiling)
				props.add_box(glow_w, Transform3D(Basis.from_scale(Vector3(BLOCK, 0.08, 0.5) if horizontal else Vector3(0.5, 0.08, BLOCK)), c - Vector3(0, 0.52, 0)), 160.0)
				# LED guide strips along the floor edges
				for fs: float in [-1.0, 1.0]:
					var fp := Vector3(c.x, 0.03, line + fs * 4.85) if horizontal else Vector3(line + fs * 4.85, 0.03, c.z)
					props.add_box(glow_c, Transform3D(Basis.from_scale(Vector3(BLOCK, 0.04, 0.18) if horizontal else Vector3(0.18, 0.04, BLOCK)), fp), 90.0)
				for k: int in 2:
					var along := a0 + 6.0 + k * 12.0
					var lp := Vector3(along, CEIL - 0.6, line) if horizontal else Vector3(line, CEIL - 0.6, along)
					lamp_lights.append([lp, Color(0.85, 0.93, 1.0)])
				# crates and barricades along the walls (outside the bot lanes)
				for side: float in [-1.0, 1.0]:
					if rng.randf() < 0.55:
						var along2 := a0 + rng.randf_range(3.0, BLOCK - 3.0)
						var p := Vector3(along2, 0.0, line + side * 4.4) if horizontal else Vector3(line + side * 4.4, 0.0, along2)
						var cs := rng.randf_range(0.9, 1.3)
						box(p + Vector3(0, cs * 0.5, 0), Vector3(cs, cs, cs), Game.flat_mat(Color(0.22, 0.25, 0.2), 0.8), true, rng.randf() * 0.4)
						if rng.randf() < 0.5:
							box(p + Vector3(0, cs + 0.4, 0), Vector3(0.8, 0.8, 0.8), Game.flat_mat(Color(0.3, 0.27, 0.2), 0.8), true, rng.randf())
		# intersections inside
		for iz: int in nodes_n:
			if i == 0 or i == N or iz == 0 or iz == N:
				continue
			var c2 := node_pos(i, iz) + Vector3(0, CEIL + 0.5, 0)
			box(c2, Vector3(STREET, 1.0, STREET), rock_ceiling)
			props.add_box(glow_c, Transform3D(Basis.from_scale(Vector3(3.0, 0.08, 3.0)), c2 - Vector3(0, 0.52, 0)), 160.0)
			lamp_lights.append([c2 - Vector3(0, 1.1, 0), Color(0.5, 0.9, 1.0)])
	# tunnel mouths where corridors meet the outdoor ring road
	for i2: int in range(1, N):
		for e: int in 4:
			var p := Vector3.ZERO
			var horizontal2 := e >= 2
			var line2 := node_pos(i2, 0).x
			if e == 0:
				p = Vector3(line2, 0, STREET)
			elif e == 1:
				p = Vector3(line2, 0, size - STREET)
			elif e == 2:
				p = Vector3(STREET, 0, line2)
			else:
				p = Vector3(size - STREET, 0, line2)
			var lat2 := Vector3(1, 0, 0) if not horizontal2 else Vector3(0, 0, 1)
			for sx: float in [-1.0, 1.0]:
				box(p + lat2 * (sx * (STREET * 0.5 + 0.2)) + Vector3(0, CEIL * 0.5 + 0.6, 0), Vector3(1.2, CEIL + 1.2, 1.2), trim)
			var head := p + Vector3(0, CEIL + 0.9, 0)
			slab(Transform3D(Basis(Vector3.UP, 0.0 if not horizontal2 else PI * 0.5), head), Vector3(STREET + 2.6, 1.6, 1.4), trim)
			props.add_box(hazard, Transform3D(Basis(Vector3.UP, 0.0 if not horizontal2 else PI * 0.5) * Basis.from_scale(Vector3(STREET + 2.0, 0.25, 0.05)), head + Vector3(0, -0.3, 0) + (Vector3(0, 0, -0.73) if not horizontal2 else Vector3(-0.73, 0, 0)) * (1.0 if e % 2 == 0 else -1.0)), 160.0)
			props.add_box(glow_r, Transform3D(Basis.from_scale(Vector3(0.4, 0.4, 0.4)), head + lat2 * (STREET * 0.5 + 0.2) + Vector3(0, 0.9, 0)), 200.0)
			props.add_box(glow_r, Transform3D(Basis.from_scale(Vector3(0.4, 0.4, 0.4)), head - lat2 * (STREET * 0.5 + 0.2) + Vector3(0, 0.9, 0)), 200.0)


# ------------------------------------------------------------------ outside
func _ring_road(snow: Material) -> void:
	# snowbanks along the outer edge, barriers, lamps and parked vehicles on the ring road
	for e: int in 4:
		var horizontal := e >= 2
		var line := 0.4 if e % 2 == 0 else size - 0.4
		for k: int in 12:
			var along := 6.0 + k * (size - 12.0) / 11.0
			var p := Vector3(along, 0, line) if horizontal else Vector3(line, 0, along)
			if not horizontal:
				continue   # west/east sides open onto the spawn plateaus
			var s := rng.randf_range(1.2, 2.4)
			var sm := SphereMesh.new()
			sm.radius = s
			sm.height = s
			var mi := MeshInstance3D.new()
			mi.mesh = sm
			mi.material_override = snow
			mi.position = p
			mi.scale = Vector3(2.2, 0.6, 1.0) if horizontal else Vector3(1.0, 0.6, 2.2)
			root.add_child(mi)
	for i: int in [0, N]:
		var line2 := node_pos(i, 0).x
		for horizontal2: bool in [true, false]:
			for j: int in N:
				var a0 := j * PITCH + STREET
				var mid := a0 + BLOCK * 0.5
				# floodlight masts against the cliff
				var side := 1.0 if i == 0 else -1.0
				var lp := Vector3(mid, 0, line2 + side * 4.6) if horizontal2 else Vector3(line2 + side * 4.6, 0, mid)
				var to_road := Vector3(0, 0, -side) if horizontal2 else Vector3(-side, 0, 0)
				props.add("lamp", Transform3D(Basis(Vector3.UP, _yaw_to(to_road)) * Basis.from_scale(Vector3(0.85, 0.85, 0.85)), lp))
				props.collider(Transform3D(Basis(), lp + Vector3(0, 2.0, 0)), Vector3(0.4, 4.0, 0.4))
				lamp_lights.append([lp + to_road * 3.0 + Vector3(0, 6.3, 0), Color(1.0, 0.9, 0.75)])
				if rng.randf() < 0.6:
					var bp := Vector3(mid + rng.randf_range(-8, 8), 0, line2 - side * 4.2) if horizontal2 else Vector3(line2 - side * 4.2, 0, mid + rng.randf_range(-8, 8))
					var kind := "car_van" if rng.randf() < 0.6 else "barrier"
					var yaw := PI * 0.5 if horizontal2 else 0.0
					props.add(kind, Transform3D(Basis(Vector3.UP, yaw), bp), Color(0.3, 0.33, 0.28))
					var csz := Vector3(2.1, 1.95, 5.1) if kind == "car_van" else Vector3(0.64, 0.84, 3.2)
					props.collider(Transform3D(Basis(Vector3.UP, yaw), bp + Vector3(0, csz.y * 0.5 + (0.3 if kind == "car_van" else 0.0), 0)), csz)
	# jump pads against the cliff: launch onto the mountainside
	var pad_m := Game.glow_mat(Color(0.2, 1.0, 0.6), 2.6)
	for pp: Vector3 in [Vector3(size * 0.5, 0, 3.5), Vector3(size * 0.5, 0, size - 3.5), Vector3(size * 0.25, 0, 3.5), Vector3(size * 0.75, 0, size - 3.5)]:
		var into := Vector3(0, 0, 1) if pp.z < size * 0.5 else Vector3(0, 0, -1)
		var p2 := pp + into * 2.5
		var cm := CylinderMesh.new()
		cm.top_radius = 1.5
		cm.bottom_radius = 1.7
		cm.height = 0.2
		var mi2 := MeshInstance3D.new()
		mi2.mesh = cm
		mi2.material_override = pad_m
		mi2.position = p2 + Vector3(0, 0.1, 0)
		root.add_child(mi2)
		jump_pads.append([p2, 1.7, 21.0, into * 7.0])


func _spawn_ramps(wall: Material, trim: Material) -> void:
	# a ramp from each spawn plateau that bridges over the ring road onto the cliff top
	var deck := Game.flat_mat(Color(0.2, 0.21, 0.23), 0.6, 0.5)
	var glow := Game.glow_mat(Color(1.0, 0.7, 0.2), 2.2)
	for team: int in 2:
		for zc: float in [STREET + BLOCK * 0.5, size - STREET - BLOCK * 0.5]:
			var dir := 1.0 if team == 0 else -1.0
			var x_cliff := STREET if team == 0 else size - STREET
			var x_bridge0 := 0.0 if team == 0 else size
			# bridge over the road at cliff-top height
			var bc := Vector3((x_cliff + x_bridge0) * 0.5, ROCK_TOP - 0.25, zc)
			slab(Transform3D(Basis(), bc), Vector3(STREET + 0.6, 0.5, 4.0), deck)
			for sz: float in [-1.0, 1.0]:
				slab(Transform3D(Basis(), bc + Vector3(0, 0.75, sz * 1.95)), Vector3(STREET + 0.6, 1.0, 0.12), trim)
				props.add_box(glow, Transform3D(Basis.from_scale(Vector3(STREET, 0.06, 0.06)), bc + Vector3(0, 1.28, sz * 1.95)))
			# the ramp itself climbing out of the spawn
			var run := 20.0
			var a := atan2(ROCK_TOP, run)
			var length := sqrt(run * run + ROCK_TOP * ROCK_TOP)
			var rc := Vector3(x_bridge0 - dir * run * 0.5, ROCK_TOP * 0.5 - 0.2, zc)
			var b := Basis(Vector3.UP, PI * 0.5 * dir) * Basis(Vector3.RIGHT, -a)
			slab(Transform3D(b, rc), Vector3(4.0, 0.4, length), deck)
			for sz2: float in [-1.0, 1.0]:
				slab(Transform3D(b, rc + b * Vector3(sz2 * 1.95, 0.6, 0)), Vector3(0.12, 0.9, length), trim)
			# support pillars under the bridge ends (at the road edges, clear of the lanes)
			for px: float in [x_bridge0 + dir * 0.4]:
				box(Vector3(px, ROCK_TOP * 0.5 - 0.3, zc), Vector3(0.8, ROCK_TOP - 0.6, 0.8), wall)


func _summit(wall: Material, trim: Material) -> void:
	var c := Vector3(size * 0.5, PEAK, size * 0.5)
	landmark_pts["summit"] = c
	# helipad
	var pad := MeshInstance3D.new()
	var pc := CylinderMesh.new()
	pc.top_radius = 6.0
	pc.bottom_radius = 6.2
	pc.height = 0.3
	pc.radial_segments = 32
	pad.mesh = pc
	pad.material_override = Game.flat_mat(Color(0.14, 0.15, 0.17), 0.6, 0.4)
	pad.position = c + Vector3(-2.0, 0.15, 2.0)
	root.add_child(pad)
	var hmark := Game.glow_mat(Color(1.0, 0.75, 0.2), 2.0)
	props.add_box(hmark, Transform3D(Basis.from_scale(Vector3(0.5, 0.05, 4.0)), pad.position + Vector3(-1.2, 0.17, 0)))
	props.add_box(hmark, Transform3D(Basis.from_scale(Vector3(0.5, 0.05, 4.0)), pad.position + Vector3(1.2, 0.17, 0)))
	props.add_box(hmark, Transform3D(Basis.from_scale(Vector3(2.4, 0.05, 0.5)), pad.position + Vector3(0, 0.17, 0)))
	for k: int in 16:
		var a := k * TAU / 16.0
		props.add_box(Game.glow_mat(Color(0.2, 1.0, 0.5), 2.5), Transform3D(Basis.from_scale(Vector3(0.25, 0.12, 0.25)), pad.position + Vector3(cos(a) * 5.8, 0.2, sin(a) * 5.8)))
	# radar dome + comm masts
	var dome := MeshInstance3D.new()
	var dm := SphereMesh.new()
	dm.radius = 3.4
	dm.height = 6.8
	dome.mesh = dm
	dome.material_override = Game.flat_mat(Color(0.85, 0.87, 0.9), 0.5, 0.1)
	dome.position = c + Vector3(6.0, 1.6, -5.0)
	root.add_child(dome)
	props.collider(Transform3D(Basis(), dome.position), Vector3(5.6, 6.0, 5.6))
	box(c + Vector3(6.0, 0.8, -5.0), Vector3(5.0, 1.6, 5.0), wall)
	for mp: Vector3 in [Vector3(-7.0, 0, -6.0), Vector3(8.0, 0, 6.0)]:
		props.add("antenna", Transform3D(Basis.from_scale(Vector3(1.6, 1.6, 1.6)), c + mp))
		props.collider(Transform3D(Basis(), c + mp + Vector3(0, 1.0, 0)), Vector3(1.2, 2.0, 1.2))
	props.add("dish", Transform3D(Basis(Vector3.UP, 2.0) * Basis.from_scale(Vector3(2.0, 2.0, 2.0)), c + Vector3(-6.0, 0, 6.0)))
	# command bunker with firing slits and sandbag walls ringing the summit
	box(c + Vector3(-6.5, 1.3, -1.0), Vector3(5.0, 2.6, 7.0), wall)
	props.add_box(Game.glow_mat(Color(1.0, 0.3, 0.3), 2.0), Transform3D(Basis.from_scale(Vector3(0.06, 0.25, 4.0)), c + Vector3(-4.0, 1.9, -1.0)))
	var sand := Game.flat_mat(Color(0.52, 0.5, 0.42), 0.95)
	for k2: int in 10:
		var a2 := k2 * TAU / 10.0 + 0.15
		var p := c + Vector3(cos(a2) * 10.0, 0.45, sin(a2) * 10.0)
		box(p, Vector3(3.2, 0.9, 0.8), sand, true, -a2 + PI * 0.5)
	# burning wreck of a downed VTOL on the slope
	var wreck := c + Vector3(-16.0, 0, 9.0)
	wreck.y = height(wreck.x, wreck.z)
	var burnt := Game.flat_mat(Color(0.07, 0.07, 0.07), 0.9, 0.3)
	slab(Transform3D(Basis.from_euler(Vector3(0.25, 0.6, 0.15)), wreck + Vector3(0, 1.0, 0)), Vector3(3.0, 2.0, 9.0), burnt)
	slab(Transform3D(Basis.from_euler(Vector3(0.1, 0.6, 0.9)), wreck + Vector3(2.5, 1.0, -1.0)), Vector3(7.0, 0.3, 2.0), burnt, false)
	_fire(wreck + Vector3(0, 1.8, 0))
	landmark_pts["wreck"] = wreck
	# beacon lights for the summit at night
	for k3: int in 4:
		var a3 := k3 * TAU / 4.0
		lamp_lights.append([c + Vector3(cos(a3) * 7.0, 4.5, sin(a3) * 7.0), Color(1.0, 0.9, 0.75)])


func _fire(p: Vector3) -> void:
	var f := CPUParticles3D.new()
	f.amount = 30
	f.lifetime = 1.2
	var q := QuadMesh.new()
	q.size = Vector2(2.0, 2.0)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	q.material = m
	f.mesh = q
	f.direction = Vector3.UP
	f.spread = 20.0
	f.initial_velocity_min = 1.5
	f.initial_velocity_max = 4.0
	f.gravity = Vector3(0, 2.0, 0)
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	f.emission_sphere_radius = 1.2
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.85, 0.4, 1.0))
	g.set_color(1, Color(0.8, 0.2, 0.05, 0.0))
	f.color_ramp = g
	f.position = p
	root.add_child(f)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.5, 0.2)
	l.light_energy = 3.0
	l.omni_range = 12.0
	l.position = p + Vector3(0, 1.0, 0)
	root.add_child(l)


func _bounds() -> void:
	# invisible walls keep players inside the playable area
	var h := 120.0
	var x_min := -SPAWN_DEPTH
	var x_max := size + SPAWN_DEPTH
	props.collider(Transform3D(Basis(), Vector3((x_min + x_max) * 0.5, h * 0.5, -1.0)), Vector3(x_max - x_min, h, 2.0))
	props.collider(Transform3D(Basis(), Vector3((x_min + x_max) * 0.5, h * 0.5, size + 1.0)), Vector3(x_max - x_min, h, 2.0))
	props.collider(Transform3D(Basis(), Vector3(x_min - 1.0, h * 0.5, size * 0.5)), Vector3(2.0, h, size))
	props.collider(Transform3D(Basis(), Vector3(x_max + 1.0, h * 0.5, size * 0.5)), Vector3(2.0, h, size))
