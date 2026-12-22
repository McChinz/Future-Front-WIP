class_name Skyscraper
extends RefCounted
## An enterable glass skyscraper: open lobby with doors on all four sides, twelve office floors with cover,
## a roof with a parapet, and a lift in the central core that stops at the lobby, floors 3/6/9/12 and the roof.

const HALF := 11.0         # half width of the footprint
const FH := 4.2            # floor-to-floor height
const FLOORS := 12         # office floors above the lobby
const CORE := 1.75         # half size of the lift shaft (outside)
const SERVED := [0, 3, 6, 9, 12, 13]   # 13 = roof

var city
var cx := 0.0
var cz := 0.0
var y0 := 0.0


func _init(c, centre: Vector2, ground_y: float) -> void:
	city = c
	cx = centre.x
	cz = centre.y
	y0 = ground_y


func _b(p: Vector3, sz: Vector3, m: Material, collide: bool = true) -> void:
	city.box(Vector3(cx, y0, cz) + p, sz, m, collide)


func build() -> void:
	var frame := Game.flat_mat(Color(0.16, 0.17, 0.2), 0.45, 0.6)
	var slab := Game.flat_mat(Color(0.5, 0.5, 0.52), 0.85)
	var floor_m := Game.flat_mat(Color(0.32, 0.33, 0.36), 0.6)
	var core_m := Game.flat_mat(Color(0.62, 0.6, 0.56), 0.8)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.35, 0.6, 0.75, 0.32)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.metallic = 0.6
	glass.roughness = 0.05
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var desk := Game.flat_mat(Color(0.42, 0.33, 0.25), 0.7)
	var top := float(FLOORS + 1) * FH
	# lobby floor and every floor slab (with the lift hole)
	_b(Vector3(0, 0.1, 0), Vector3(HALF * 2.0 + 6.0, 0.2, HALF * 2.0 + 6.0), floor_m)
	for k: int in range(1, FLOORS + 2):
		var y := float(k) * FH
		var sm: Material = slab if k <= FLOORS else floor_m
		var w := HALF * 2.0
		var side := (w * 0.5 - CORE)
		_b(Vector3(0, y, -(CORE + side * 0.5)), Vector3(w, 0.3, side), sm)
		_b(Vector3(0, y, CORE + side * 0.5), Vector3(w, 0.3, side), sm)
		_b(Vector3(-(CORE + side * 0.5), y, 0), Vector3(side, 0.3, CORE * 2.0), sm)
		_b(Vector3(CORE + side * 0.5, y, 0), Vector3(side, 0.3, CORE * 2.0), sm)
	# facade per storey: spandrel, mullions, glass, beam (lobby: tall glass with door gaps)
	for k2: int in FLOORS + 1:
		var y2 := float(k2) * FH
		for sd: int in 4:
			var along_x := sd < 2
			var sg := -1.0 if sd % 2 == 0 else 1.0
			var off := Vector3(0, 0, sg * HALF) if along_x else Vector3(sg * HALF, 0, 0)
			var span := Vector3(HALF * 2.0, 0, 0.3) if along_x else Vector3(0.3, 0, HALF * 2.0)
			if k2 == 0:
				# lobby: glass between doors, door gaps 3 m wide at the middle
				for e: float in [-1.0, 1.0]:
					var seg := HALF - 1.5
					var c2 := e * (1.5 + seg * 0.5)
					var pos := off + (Vector3(c2, 0, 0) if along_x else Vector3(0, 0, c2))
					var sz := (Vector3(seg, 0, 0.12) if along_x else Vector3(0.12, 0, seg))
					_b(pos + Vector3(0, 1.6, 0), sz + Vector3(0, 3.2, 0), glass, true)
				_b(off + Vector3(0, 3.7, 0), span + Vector3(0, 1.0, 0), frame)
			else:
				_b(off + Vector3(0, y2 + 0.6, 0), span + Vector3(0, 0.9, 0), frame)
				_b(off + Vector3(0, y2 + 2.45, 0) + (Vector3(0, 0, -sg * 0.05) if along_x else Vector3(-sg * 0.05, 0, 0)), (Vector3(HALF * 2.0, 2.8, 0.06) if along_x else Vector3(0.06, 2.8, HALF * 2.0)), glass, false)
				_b(off + Vector3(0, y2 + FH - 0.2, 0), span + Vector3(0, 0.4, 0), frame)
			# mullions / columns
			var n := 7
			for m: int in n:
				var t := -HALF + float(m) * (HALF * 2.0) / float(n - 1)
				var cp := off + (Vector3(t, 0, 0) if along_x else Vector3(0, 0, t))
				_b(cp + Vector3(0, y2 + FH * 0.5, 0), Vector3(0.45, FH, 0.45), frame)
	# lift core: walls round the shaft with landing doors on the +Z side at the served floors
	var inner := CORE - 0.25
	for k3: int in FLOORS + 2:
		var y3 := float(k3) * FH
		var hh := FH if k3 <= FLOORS else 3.4
		var cy := y3 + hh * 0.5
		_b(Vector3(0, cy, -CORE + 0.125), Vector3(CORE * 2.0, hh, 0.25), core_m)
		_b(Vector3(-CORE + 0.125, cy, 0), Vector3(0.25, hh, CORE * 2.0), core_m)
		_b(Vector3(CORE - 0.125, cy, 0), Vector3(0.25, hh, CORE * 2.0), core_m)
		if SERVED.has(k3):
			var jamb := (CORE * 2.0 - 2.2) * 0.5
			for e2: float in [-1.0, 1.0]:
				_b(Vector3(e2 * (1.1 + jamb * 0.5), cy, CORE - 0.125), Vector3(jamb, hh, 0.25), core_m)
			_b(Vector3(0, y3 + 2.8 + (hh - 2.8) * 0.5, CORE - 0.125), Vector3(2.2, hh - 2.8, 0.25), core_m)
			var sign := Label3D.new()
			sign.text = "LOBBY" if k3 == 0 else ("ROOF" if k3 == FLOORS + 1 else "FLOOR %d" % k3)
			sign.font_size = 64
			sign.pixel_size = 0.006
			sign.modulate = Color(0.4, 0.95, 1.0)
			sign.outline_size = 8
			sign.position = Vector3(cx, y0 + y3 + 3.1, cz + CORE + 0.02)
			city.root.add_child(sign)
		else:
			_b(Vector3(0, cy, CORE - 0.125), Vector3(CORE * 2.0, hh, 0.25), core_m)
	_b(Vector3(0, top + 3.4 + 0.15, 0), Vector3(CORE * 2.0, 0.3, CORE * 2.0), core_m)
	# roof: parapet, helipad, masts, neon crown
	for sd2: int in 4:
		var ax := sd2 < 2
		var sg2 := -1.0 if sd2 % 2 == 0 else 1.0
		var o2 := Vector3(0, top + 0.75, sg2 * HALF) if ax else Vector3(sg2 * HALF, top + 0.75, 0)
		_b(o2, Vector3(HALF * 2.0, 1.2, 0.4) if ax else Vector3(0.4, 1.2, HALF * 2.0), frame)
		city._neon_box(Vector3(cx, y0, cz) + o2 + Vector3(0, 0.62, 0), Vector3(HALF * 2.0, 0.06, 0.06) if ax else Vector3(0.06, 0.06, HALF * 2.0), 0)
	var pad := Game.flat_mat(Color(0.9, 0.75, 0.15), 0.6)
	_b(Vector3(-5.5, top + 0.17, -5.5), Vector3(6.0, 0.04, 0.6), pad, false)
	_b(Vector3(-5.5, top + 0.17, -5.5), Vector3(0.6, 0.04, 6.0), pad, false)
	for e3: Vector3 in [Vector3(7.5, 0, 7.5), Vector3(-7.5, 0, 7.5)]:
		_b(e3 + Vector3(0, top + 0.8, 0), Vector3(2.2, 1.4, 1.6), frame)          # roof plant: cover
	city.props.add("antenna", Transform3D(Basis(), Vector3(cx + 6.5, y0 + top + 0.15, cz - 6.5)))
	# office cover on the floors and a reception desk in the lobby
	_b(Vector3(-6.5, 0.75, 4.0), Vector3(1.0, 1.1, 6.0), desk)
	for k4: int in range(1, FLOORS + 2):
		var y4 := float(k4) * FH + 0.15
		for d: int in 5:
			var px: float = city.rng.randf_range(-HALF + 2.0, HALF - 2.0)
			var pz: float = city.rng.randf_range(-HALF + 2.0, HALF - 2.0)
			if absf(px) < CORE + 2.0 and absf(pz) < CORE + 3.0:
				continue
			if k4 <= FLOORS:
				_b(Vector3(px, y4 + 0.5, pz), Vector3(city.rng.randf_range(1.6, 3.2), 1.0, 0.9), desk)
	# the lift car
	var car := Elevator.new()
	car.position = Vector3(cx, y0 + 0.2, cz)
	var cm := Game.flat_mat(Color(0.75, 0.76, 0.8), 0.25, 0.85)
	for e4: Array in [[Vector3(0, -0.1, 0), Vector3(inner * 2.0 - 0.1, 0.2, inner * 2.0 - 0.1)],
			[Vector3(0, 2.9, 0), Vector3(inner * 2.0 - 0.1, 0.12, inner * 2.0 - 0.1)],
			[Vector3(0, 1.4, -inner + 0.1), Vector3(inner * 2.0 - 0.1, 2.8, 0.08)],
			[Vector3(-inner + 0.1, 1.4, 0), Vector3(0.08, 2.8, inner * 2.0 - 0.1)],
			[Vector3(inner - 0.1, 1.4, 0), Vector3(0.08, 2.8, inner * 2.0 - 0.1)]]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = e4[1]
		mi.mesh = bm
		mi.material_override = cm
		mi.position = e4[0]
		car.add_child(mi)
		var cs := CollisionShape3D.new()
		var shp := BoxShape3D.new()
		shp.size = e4[1]
		cs.shape = shp
		cs.position = e4[0]
		car.add_child(cs)
	var lamp := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(1.6, 0.04, 1.6)
	lamp.mesh = lm
	lamp.material_override = Game.glow_mat(Color(0.75, 0.95, 1.0), 2.0)
	lamp.position = Vector3(0, 2.83, 0)
	car.add_child(lamp)
	var lab := Label3D.new()
	lab.font_size = 40
	lab.pixel_size = 0.0022
	lab.modulate = Color(1.0, 0.75, 0.3)
	lab.outline_size = 8
	lab.position = Vector3(0, 2.3, -inner + 0.16)
	car.add_child(lab)
	car.label = lab
	for f: int in SERVED:
		car.stops.append(y0 + float(f) * FH + (0.2 if f == 0 else 0.15))
		car.names.append("LOBBY" if f == 0 else ("ROOF" if f == FLOORS + 1 else "FLOOR %d" % f))
	city.root.add_child(car)
	# sniper perches for the bots: they reach them by the lift (roof and three window floors)
	var entry := Vector3(cx, y0 + 0.2, cz + HALF + 3.0)
	city.tower_info = {"car": car, "entry": entry, "door": Vector3(cx, y0 + 0.2, cz + CORE + 1.2)}
	var enode: int = city.nearest_node(entry)
	for e5: Vector2 in [Vector2(-8, -8), Vector2(8, -8), Vector2(-8, 8), Vector2(8, 8)]:
		var pp := Vector3(cx + e5.x, y0 + top + 0.2, cz + e5.y)
		var fw := Vector3(e5.x, 0, e5.y).normalized()
		city.perches.append({"pos": pp, "node": enode, "yaw": atan2(-fw.x, -fw.z), "taken": false, "lift": SERVED.size() - 1, "shared": true})
	for fi: int in [2, 3, 4]:
		var fl: int = SERVED[fi]
		for e6: Vector2 in [Vector2(-9.2, 3.0), Vector2(9.2, -3.0)]:
			var pp2 := Vector3(cx + e6.x, y0 + float(fl) * FH + 0.15, cz + e6.y)
			var fw2 := Vector3(signf(e6.x), 0, 0)
			city.perches.append({"pos": pp2, "node": enode, "yaw": atan2(-fw2.x, -fw2.z), "taken": false, "lift": fi, "shared": true})
	city.landmark_pts["tower"] = Vector3(cx, y0, cz)
	var c2 := Vector2(cx, cz)
	city.foot.append([PackedVector2Array([c2 + Vector2(-HALF, -HALF), c2 + Vector2(HALF, -HALF), c2 + Vector2(HALF, HALF), c2 + Vector2(-HALF, HALF)]), Color(0.3, 0.75, 0.95, 0.75)])
