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

	var asphalt := Game.mat("asphalt", Color(0.22, 0.22, 0.23), 6.0, 0.95)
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


func _building(cx: float, cz: float, w: float, d: float, hscale: float, facades: Array, roof: Material) -> void:
	var h := roundf(rng.randf_range(10.0, 30.0) * hscale / 4.0) * 4.0 + 0.5
	h = clampf(h, 8.5, 48.5)
	var fm: Material = facades[rng.randi() % facades.size()]
	box(Vector3(cx, 0.08 + h * 0.5, cz), Vector3(w, h, d), fm, true)
	box(Vector3(cx, 0.08 + h + 0.2, cz), Vector3(w + 0.4, 0.4, d + 0.4), roof, true)
	if h <= 30.0:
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
	var water := Game.flat_mat(Color(0.2, 0.35, 0.45), 0.05, 0.2)
	cyl(Vector3(cx, 1.12, cz), 3.6, 0.05, water, false)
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
