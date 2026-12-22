class_name Skyscraper
extends RefCounted
## An enterable glass skyscraper: open lobby with doors on all four sides, twelve office floors with cover,
## a roof with a parapet, and a lift in the central core that stops at the lobby, floors 3/6/9/12 and the roof.

const HALF := 11.0         # half width of the footprint
const FH := 4.2            # floor-to-floor height
const FLOORS := 12         # office floors above the lobby
const CORE := 1.75         # half size of the lift shaft (outside)
const SERVED := [0, 3, 6, 9, 12, 13]   # 13 = roof
# switchback stairwell in the north-west corner: flight A climbs +Z, landing, flight B climbs back -Z
const ST_X0 := -HALF + 0.55
const ST_LANE := 1.8
const ST_ZS := -HALF + 2.2     # flights start/finish here; a strip of floor runs along the wall behind
const ST_RUN := 3.8
const ST_LAND := 1.6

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
		var holes: Array = [Rect2(-CORE, -CORE, CORE * 2.0, CORE * 2.0)]
		holes.append(Rect2(ST_X0, ST_ZS, ST_LANE * 2.0 + 0.2, ST_RUN + ST_LAND))
		_slab(y, sm, holes)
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
	_stairs(frame, slab)
	# office cover on the floors and a reception desk in the lobby
	_b(Vector3(-6.5, 0.75, 4.0), Vector3(1.0, 1.1, 6.0), desk)
	for k4: int in range(1, FLOORS + 2):
		var y4 := float(k4) * FH + 0.15
		for d: int in 5:
			var px: float = city.rng.randf_range(-HALF + 2.0, HALF - 2.0)
			var pz: float = city.rng.randf_range(-HALF + 2.0, HALF - 2.0)
			if absf(px) < CORE + 2.0 and absf(pz) < CORE + 3.0:
				continue
			if px < ST_X0 + ST_LANE * 2.0 + 2.0 and pz < ST_ZS + ST_RUN + ST_LAND + 1.5:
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
	city.tower_info = {"car": car, "entry": entry, "door": Vector3(cx, y0 + 0.2, cz + CORE + 1.2), "stairs": _stair_route()}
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
	# window perches on the floors the lift skips: bots climb the stairs to these
	for fl2: int in [2, 4, 5, 7, 8, 10, 11]:
		var e7 := Vector2(-9.0 if fl2 % 2 == 0 else 9.0, 6.5)
		var pp3 := Vector3(cx + e7.x, y0 + float(fl2) * FH + 0.15, cz + e7.y)
		var fw3 := Vector3(signf(e7.x), 0, 0.4).normalized()
		city.perches.append({"pos": pp3, "node": enode, "yaw": atan2(-fw3.x, -fw3.z), "taken": false, "stairs": fl2, "shared": true})
	city.landmark_pts["tower"] = Vector3(cx, y0, cz)
	var c2 := Vector2(cx, cz)
	city.foot.append([PackedVector2Array([c2 + Vector2(-HALF, -HALF), c2 + Vector2(HALF, -HALF), c2 + Vector2(HALF, HALF), c2 + Vector2(-HALF, HALF)]), Color(0.3, 0.75, 0.95, 0.75)])



## Floor slab with rectangular holes (lift core, stairwell), split into as few boxes as is easy.
func _slab(y: float, m: Material, holes: Array) -> void:
	var xs := [-HALF, HALF]
	var zs := [-HALF, HALF]
	for h: Rect2 in holes:
		xs.append(h.position.x)
		xs.append(h.end.x)
		zs.append(h.position.y)
		zs.append(h.end.y)
	xs.sort()
	zs.sort()
	for j: int in zs.size() - 1:
		var z0 := float(zs[j])
		var z1 := float(zs[j + 1])
		if z1 - z0 < 0.01:
			continue
		var run_start := INF
		for i: int in xs.size():
			var solid := false
			if i < xs.size() - 1:
				var x0 := float(xs[i])
				var x1 := float(xs[i + 1])
				solid = x1 - x0 > 0.01
				var mid := Vector2((x0 + x1) * 0.5, (z0 + z1) * 0.5)
				for h2: Rect2 in holes:
					if h2.has_point(mid):
						solid = false
			if solid and run_start == INF:
				run_start = float(xs[i])
			elif not solid and run_start != INF:
				var xe := float(xs[i])
				if xe - run_start > 0.01:
					_b(Vector3((run_start + xe) * 0.5, y, (z0 + z1) * 0.5), Vector3(xe - run_start, 0.3, z1 - z0), m)
				run_start = INF


## Switchback stairs from the lobby to the roof: walkable ramps under visual steps, landings and rails.
func _stairs(rail_m: Material, step_m: Material) -> void:
	var base := Vector3(cx, y0, cz)
	var xa := ST_X0 + ST_LANE * 0.5
	var xb := ST_X0 + ST_LANE * 1.5 + 0.2
	var half_h := FH * 0.5
	var ang := atan2(half_h, ST_RUN)
	var slope := sqrt(ST_RUN * ST_RUN + half_h * half_h)
	for k: int in FLOORS + 1:
		var y := float(k) * FH + (0.2 if k == 0 else 0.15)
		# flight A: up +Z in lane A
		var ca := base + Vector3(xa, y + half_h * 0.5, ST_ZS + ST_RUN * 0.5)
		city.props.collider(Transform3D(Basis(Vector3.RIGHT, ang), ca - Vector3(0, 0.08, 0)), Vector3(ST_LANE, 0.12, slope))
		# flight B: up -Z in lane B, from the landing
		var cb := base + Vector3(xb, y + half_h * 1.5, ST_ZS + ST_RUN * 0.5)
		city.props.collider(Transform3D(Basis(Vector3.RIGHT, -ang), cb - Vector3(0, 0.08, 0)), Vector3(ST_LANE, 0.12, slope))
		var n := 12
		for i: int in n:
			var t := (float(i) + 0.5) / float(n)
			var sh := half_h / float(n)
			city.props.add_box(step_m, Transform3D(Basis.from_scale(Vector3(ST_LANE, sh, ST_RUN / float(n) + 0.02)), base + Vector3(xa, y + half_h * t - sh * 0.5, ST_ZS + ST_RUN * t)), 160.0)
			city.props.add_box(step_m, Transform3D(Basis.from_scale(Vector3(ST_LANE, sh, ST_RUN / float(n) + 0.02)), base + Vector3(xb, y + half_h + half_h * t - sh * 0.5, ST_ZS + ST_RUN * (1.0 - t))), 160.0)
		# landing across both lanes, and the rails round the open well
		_b(Vector3(ST_X0 + ST_LANE + 0.1, y + half_h - 0.1, ST_ZS + ST_RUN + ST_LAND * 0.5), Vector3(ST_LANE * 2.0 + 0.2, 0.2, ST_LAND), step_m)
		_b(Vector3(ST_X0 + ST_LANE + 0.1, y + half_h * 0.5 + 0.6, ST_ZS + ST_RUN * 0.5 + 0.2), Vector3(0.12, half_h + 1.2, ST_RUN - 0.6), rail_m)
		if k >= 1:
			var yf := float(k) * FH
			_b(Vector3(ST_X0 + ST_LANE * 2.0 + 0.3, yf + 0.65, ST_ZS + (ST_RUN + ST_LAND) * 0.5), Vector3(0.08, 1.0, ST_RUN + ST_LAND), rail_m)
			_b(Vector3(ST_X0 + ST_LANE + 0.1, yf + 0.65, ST_ZS + ST_RUN + ST_LAND + 0.04), Vector3(ST_LANE * 2.0 + 0.2, 1.0, 0.08), rail_m)
		var sign2 := Label3D.new()
		sign2.text = "STAIRS  %s" % ("L" if k == 0 else str(k))
		sign2.font_size = 48
		sign2.pixel_size = 0.006
		sign2.modulate = Color(0.95, 0.85, 0.4)
		sign2.position = base + Vector3(ST_X0 + 0.1, y + 2.4, ST_ZS - 0.6)
		sign2.rotation.y = PI * 0.5
		city.root.add_child(sign2)


## Waypoints for each storey of the stairs: route[k] takes you from floor k (lane A foot) to floor k+1.
func _stair_route() -> Array:
	var base := Vector3(cx, y0, cz)
	var xa := ST_X0 + ST_LANE * 0.5
	var xb := ST_X0 + ST_LANE * 1.5 + 0.2
	var route: Array = []
	for k: int in FLOORS + 1:
		var y := float(k) * FH + (0.2 if k == 0 else 0.15)
		var y1 := float(k + 1) * FH + 0.15
		route.append([
			base + Vector3(xa, y, ST_ZS - 0.5),
			base + Vector3(xa, y, ST_ZS + 0.2),
			base + Vector3(xa, y + FH * 0.5, ST_ZS + ST_RUN + 0.1),
			base + Vector3(xa, y + FH * 0.5, ST_ZS + ST_RUN + ST_LAND * 0.5),
			base + Vector3(xb, y + FH * 0.5, ST_ZS + ST_RUN + ST_LAND * 0.5),
			base + Vector3(xb, y + FH * 0.5, ST_ZS + ST_RUN + 0.1),
			base + Vector3(xb, y1, ST_ZS - 0.1),
			base + Vector3(xb, y1, ST_ZS - 0.6),
		])
	return route
