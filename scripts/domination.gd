class_name Domination
extends RefCounted
## Domination: five flags (A-E) across the map. Standing in a flag's ring captures it (faster with more
## soldiers, stalled while both teams are inside). Every few seconds each team scores a point per flag it
## holds; first to 500 wins. Everyone respawns - at base or at a flag their team holds.

const WIN := 500
const TICK := 3.0
const RADIUS := 13.0
const CAP_RATE := 0.15          # capture progress per second per soldier of advantage (max 4)
const NAMES := ["A", "B", "C", "D", "E"]
const BLUE := Color(0.2, 0.85, 1.0)
const RED := Color(1.0, 0.22, 0.55)
const NEUTRAL := Color(0.85, 0.85, 0.9)

var m                     # the match
var flags: Array = []     # {"pos", "node", "owner" (-1/0/1), "prog" (-1..1), "name", "n": [blue, red], "ring", "pillar", "label"}
var points: Array = [0, 0]
var tick_t := 0.0
var scan_t := 0.0
var rings_fitted := false
const RING_N := 72


func _init(match_node) -> void:
	m = match_node


func setup() -> void:
	var city = m.city
	var s: float = city.size
	var net: RoadNet = city.net
	var zs := [0.5, 0.3, 0.55, 0.72, 0.45]
	for i: int in 5:
		var fx := s * (0.14 + 0.18 * float(i))
		var fz: float = s * (float(zs[i]) + m.rng.randf_range(-0.07, 0.07))
		# flags sit on real streets (not footpaths or alleys), so every squad can path to them
		var n := -1
		var bd := INF
		for k: int in net.pts.size():
			if net.hw[k] < 4.5:
				continue
			var q: Vector3 = net.pts[k]
			var dd := Vector2(q.x - fx, q.z - fz).length_squared()
			if dd < bd and q.x > 0.0 and q.x < s:
				bd = dd
				n = k
		if n < 0:
			n = net.nearest(Vector3(fx, 0, fz))
		var p: Vector3 = net.pts[n]
		var owner := 0 if i == 0 else (1 if i == 4 else -1)
		var f := {"pos": p, "node": n, "owner": owner, "prog": float(owner == 0) - float(owner == 1), "name": NAMES[i], "n": [0, 0]}
		_visuals(f)
		flags.append(f)


func _visuals(f: Dictionary) -> void:
	var p: Vector3 = f["pos"]
	var ring := MeshInstance3D.new()
	ring.mesh = _ring_mesh(p, Callable())   # rebuilt to hug the real ground on the first update
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.cull_mode = BaseMaterial3D.CULL_DISABLED
	ring.material_override = rm
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(ring)
	var pillar := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.9
	cm.bottom_radius = 1.4
	cm.height = 26.0
	cm.radial_segments = 16
	cm.cap_top = false
	cm.cap_bottom = false
	pillar.mesh = cm
	pillar.position = p + Vector3(0, 13.0, 0)
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pm.cull_mode = BaseMaterial3D.CULL_DISABLED
	pillar.material_override = pm
	pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(pillar)
	var pole := MeshInstance3D.new()
	var pc := CylinderMesh.new()
	pc.top_radius = 0.06
	pc.bottom_radius = 0.09
	pc.height = 5.0
	pole.mesh = pc
	pole.position = p + Vector3(0, 2.5, 0)
	pole.material_override = Game.flat_mat(Color(0.2, 0.21, 0.24), 0.4, 0.8)
	m.add_child(pole)
	var lab := Label3D.new()
	lab.text = str(f["name"])
	lab.font_size = 160
	lab.pixel_size = 0.02
	lab.outline_size = 18
	lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lab.no_depth_test = true
	lab.fixed_size = false
	lab.position = p + Vector3(0, 7.5, 0)
	m.add_child(lab)
	f["ring"] = ring
	f["pillar"] = pillar
	f["label"] = lab
	_paint(f)


func _paint(f: Dictionary) -> void:
	var owner := int(f["owner"])
	var prog := float(f["prog"])
	var col := NEUTRAL if owner < 0 else (BLUE if owner == 0 else RED)
	# while it's being taken, the colour leans toward whoever is winning it
	if owner < 0 and absf(prog) > 0.02:
		col = NEUTRAL.lerp(BLUE if prog > 0.0 else RED, absf(prog))
	var contested := int(f["n"][0]) > 0 and int(f["n"][1]) > 0
	(f["ring"].material_override as StandardMaterial3D).albedo_color = col * (1.6 if not contested else 1.0)
	var pcol := col
	pcol.a = 0.12 if not contested else 0.06 + 0.06 * sin(Time.get_ticks_msec() * 0.01)
	(f["pillar"].material_override as StandardMaterial3D).albedo_color = pcol
	(f["label"] as Label3D).modulate = col


## Soldiers of each team inside a flag's ring.
func _count(f: Dictionary) -> Array:
	var p: Vector3 = f["pos"]
	var r2 := RADIUS * RADIUS
	var n := [0, 0]
	for b: Bot in m.all_bots:
		if b.alive and not b.on_roof and absf(b.pos.y - p.y) < 6.0:
			var dx := b.pos.x - p.x
			var dz := b.pos.z - p.z
			if dx * dx + dz * dz < r2:
				n[b.team] = int(n[b.team]) + 1
	var pl: PlayerController = m.player
	if pl.alive and absf(pl.pos.y - p.y) < 6.0 and Vector2(pl.pos.x - p.x, pl.pos.z - p.z).length() < RADIUS:
		n[0] = int(n[0]) + 1
	return n


## Ground height under a ring point: a ray down onto whatever is really there (street, sidewalk, kerb,
## terrain, junction plate), falling back to the height grid.
func _ground_y(space: PhysicsDirectSpaceState3D, x: float, z: float, top: float, ex: Array) -> float:
	var gy := (m.city.net as RoadNet).height_at(x, z)
	if space == null:
		return gy
	# skip anything standing on the ground (cars, poles, bins, crates): only the ground surfaces count
	var skip: Array = ex.duplicate()
	for tries: int in 6:
		var q := PhysicsRayQueryParameters3D.create(Vector3(x, top, z), Vector3(x, top - 40.0, z))
		q.exclude = skip
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			return gy
		var hp: Vector3 = hit["position"]
		if hp.y < gy + 0.9:
			return maxf(hp.y, gy)
		skip.append(hit["rid"])
	return gy + 0.5


## Capture ring as a band laid on the ground: a flat strip 0.18 m up plus a short glowing lip, so it
## follows kerbs, slopes and sidewalks instead of a flat torus sinking into rising ground.
func _ring_mesh(p: Vector3, ground: Callable) -> ArrayMesh:
	var V := PackedVector3Array()
	var I := PackedInt32Array()
	for i: int in RING_N + 1:
		var a := TAU * float(i % RING_N) / float(RING_N)
		var d := Vector3(cos(a), 0.0, sin(a))
		var o := p + d * RADIUS
		var inn := p + d * (RADIUS - 0.55)
		var yo: float = float(ground.call(o.x, o.z)) if ground.is_valid() else p.y
		var yi: float = float(ground.call(inn.x, inn.z)) if ground.is_valid() else p.y
		var y := maxf(yo, yi) + 0.18
		V.append(Vector3(inn.x, y, inn.z))
		V.append(Vector3(o.x, y, o.z))
		V.append(Vector3(o.x, y + 0.35, o.z))
	for i2: int in RING_N:
		var a0 := i2 * 3
		var b0 := a0 + 3
		for k: int in 2:
			I.append_array([a0 + k, b0 + k, a0 + k + 1, a0 + k + 1, b0 + k, b0 + k + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = V
	arr[Mesh.ARRAY_INDEX] = I
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


func _fit_rings() -> void:
	rings_fitted = true
	var space: PhysicsDirectSpaceState3D = (m as Node3D).get_world_3d().direct_space_state
	var ex: Array = []
	for pl: Node in (m as Node).get_tree().get_nodes_in_group("player"):
		if pl is CollisionObject3D:
			ex.append((pl as CollisionObject3D).get_rid())
	for f: Dictionary in flags:
		var p: Vector3 = f["pos"]
		var top := p.y + 5.0   # under any overpass deck
		var gfn := func(x: float, z: float) -> float: return _ground_y(space, x, z, top, ex)
		(f["ring"] as MeshInstance3D).mesh = _ring_mesh(p, gfn)


func update(dt: float) -> void:
	if not rings_fitted:
		_fit_rings()
	scan_t -= dt
	if scan_t <= 0.0:
		scan_t = 0.2
		for f: Dictionary in flags:
			f["n"] = _count(f)
	for f2: Dictionary in flags:
		var nb := int(f2["n"][0])
		var nr := int(f2["n"][1])
		var adv := clampi(nb - nr, -4, 4)
		var prog := float(f2["prog"])
		var owner := int(f2["owner"])
		var before := owner
		if nb > 0 and nr > 0:
			pass                          # contested: nothing moves
		elif adv != 0:
			prog = clampf(prog + CAP_RATE * float(adv) * dt, -1.0, 1.0)
		else:
			# nobody there: the ring settles back to whoever holds it
			var rest := 0.0 if owner < 0 else (1.0 if owner == 0 else -1.0)
			prog = move_toward(prog, rest, 0.05 * dt)
		if prog >= 1.0:
			owner = 0
		elif prog <= -1.0:
			owner = 1
		elif (owner == 0 and prog <= 0.0) or (owner == 1 and prog >= 0.0):
			owner = -1                    # knocked back to neutral
		f2["prog"] = prog
		f2["owner"] = owner
		if owner != before:
			_announce(f2, before, owner)
		_paint(f2)
	tick_t += dt
	if tick_t >= TICK:
		tick_t -= TICK
		for f3: Dictionary in flags:
			var o := int(f3["owner"])
			if o >= 0:
				points[o] = int(points[o]) + 1
		if int(points[0]) >= WIN or int(points[1]) >= WIN:
			m._check_end()


func _announce(f: Dictionary, before: int, owner: int) -> void:
	var nm := str(f["name"])
	var hud = m.hud
	if owner == 0:
		hud.popup("FLAG %s CAPTURED" % nm, BLUE)
		Game.sfx("levelup", -8.0, 1.3)
		var pl: PlayerController = m.player
		if pl.alive and Vector2(pl.pos.x - (f["pos"] as Vector3).x, pl.pos.z - (f["pos"] as Vector3).z).length() < RADIUS:
			hud.xp_popup("+150  FLAG CAPTURED")
			m.stats["captures"] = int(m.stats.get("captures", 0)) + 1
	elif owner == 1:
		hud.popup("FLAG %s LOST" % nm, RED)
		Game.sfx("kill", -8.0, 0.6)
	elif before >= 0:
		hud.popup("FLAG %s NEUTRALISED" % nm, NEUTRAL)


func owned(team: int) -> int:
	var k := 0
	for f: Dictionary in flags:
		if int(f["owner"]) == team:
			k += 1
	return k


## Where a squad should go: the closest flag the team doesn't hold (or one of ours under attack).
## Defend-type squads stick to the nearest flag we hold that has enemies on it, else the nearest we hold.
func flag_for(team: int, from: Vector3, defend: bool) -> Dictionary:
	var best: Dictionary = {}
	var bd := INF
	for f: Dictionary in flags:
		var o := int(f["owner"])
		var p: Vector3 = f["pos"]
		var d := Vector2(p.x - from.x, p.z - from.z).length()
		var under_attack := o == team and int(f["n"][1 - team]) > 0
		var want := (o != team) if not defend else (o == team)
		if under_attack:
			d = d * 0.4 - 40.0
		elif not want:
			d += 260.0 if not defend else 120.0      # added, not multiplied: standing on it is no reason to stay
		# a flag the team is already swarming is worth less to one more squad
		d += float(int(f["n"][team])) * 6.0
		if d < bd:
			bd = d
			best = f
	return best


## A respawn point at a flag the team holds and isn't fighting over; Vector3.INF = use the base.
func spawn_point(team: int) -> Vector3:
	var ok: Array = []
	for f: Dictionary in flags:
		if int(f["owner"]) == team and int(f["n"][1 - team]) == 0:
			ok.append(f)
	if ok.is_empty():
		return Vector3.INF
	var f2: Dictionary = ok[m.rng.randi() % ok.size()]
	var p: Vector3 = f2["pos"]
	var a: float = m.rng.randf() * TAU
	return p + Vector3(cos(a), 0, sin(a)) * m.rng.randf_range(3.0, RADIUS - 2.0)


## The flag the player is standing in, for the HUD: {} when none.
func player_flag() -> Dictionary:
	var pl: PlayerController = m.player
	if not pl.alive:
		return {}
	for f: Dictionary in flags:
		var p: Vector3 = f["pos"]
		if absf(pl.pos.y - p.y) < 6.0 and Vector2(pl.pos.x - p.x, pl.pos.z - p.z).length() < RADIUS:
			return f
	return {}
