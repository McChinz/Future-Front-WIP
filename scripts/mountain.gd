extends RefCounted
## "Summit Vault": a 50v50 map. Two switchback trails spiral up a snowy mountain to a fortified
## summit, crossed by a mid-slope ring trail and goat paths. Four tunnels climb from portals at the
## foot of the mountain into a round command hub inside it, and a lift shaft in the hub launches
## you up onto the peak. Same interface as city.gd so the bot AI and HUD work on either map.

const SPAWN_DEPTH := 26.0
const PEAK := 44.0
const SIG := 52.0
const HUB_Y := 10.0
const HUB_R := 18.0
const HUB_H := 14.0
const R_P := 70.0          # tunnel portal face (distance from the centre)
const R_O := 76.0          # end of the concrete portal structure
const T_HALF := 5.0        # tunnel inner half width
const T_H := 7.0           # tunnel inner height

var size: float = 180.0
var spawn_depth: float = SPAWN_DEPTH
var team_size: int = 100
var match_time: float = 600.0
var map_name := "Summit Vault"
var root: Node3D
var rng := RandomNumberGenerator.new()
var net: RoadNet
var perches: Array = []
var lamp_lights: Array = []
var jump_pads: Array = []      # [position, radius, launch speed, push, exit height, exit push]
var props: PropKit
var foot: Array = []
var landmark_pts: Dictionary = {}
# unused city features (kept so shared tools can query them safely)
var banner_xf: Array = []
var roof_holos: Array = []
var plaza_pts: Array = []
var park_pts: Array = []
var bridge_pts: Array = []
var tunnels: Array = []        # {"a": angle, "dir": Vector2, "yp": portal floor height}
var pads: Array = []           # [centre Vector2, half, height]
var shaft := Vector2.ZERO      # lift shaft position (hub floor -> summit)
var _c := Vector2.ZERO
var _box_meshes: Dictionary = {}
var _noise := FastNoiseLite.new()


func node_pos(i: int) -> Vector3:
	return net.pts[i]


func nearest_node(p: Vector3) -> int:
	return net.nearest(p)


static func _sstep(a: float, b: float, x: float) -> float:
	var t := clampf((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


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


func _ring_pt(a: float, r: float) -> Vector2:
	return _c + Vector2(cos(a), sin(a)) * r


# ------------------------------------------------------------------ heights
func base_h(r: float) -> float:
	return PEAK * exp(-pow(r / SIG, 2.0))


func tunnel_y(along: float, yp: float) -> float:
	if along <= HUB_R:
		return HUB_Y
	if along >= R_P:
		return yp
	return lerpf(HUB_Y, yp, (along - HUB_R) / (R_P - HUB_R))


func raw_h(x: float, z: float) -> float:
	var d := Vector2(x, z) - _c
	var r := d.length()
	var h := base_h(r) + _noise.get_noise_2d(x, z) * 4.5 * clampf((r - 12.0) / 20.0, 0.0, 1.0)
	if r < 10.0:
		h = PEAK
	elif r < 16.0:
		h = lerpf(PEAK, h, _sstep(10.0, 16.0, r))
	h *= _sstep(0.0, 18.0, x) * _sstep(0.0, 18.0, size - x) * _sstep(0.0, 14.0, z) * _sstep(0.0, 14.0, size - z)
	# enclosing peaks outside the play area
	var ox := maxf(-SPAWN_DEPTH - x, x - size - SPAWN_DEPTH)
	var oz := maxf(-2.0 - z, z - size - 2.0)
	var o := maxf(ox, oz)
	if o > 0.0:
		h = minf(o * 2.2, 70.0) + (_noise.get_noise_2d(x * 1.7, z * 1.7) + 1.0) * 6.0 * clampf(o / 10.0, 0.0, 1.0)
	# flat aprons in front of the portals
	for pd: Array in pads:
		var c: Vector2 = pd[0]
		var half: float = pd[1]
		var m := maxf(absf(x - c.x), absf(z - c.y))
		if m < half:
			h = float(pd[2])
		elif m < half + 8.0:
			h = lerpf(float(pd[2]), h, _sstep(half, half + 8.0, m))
	# keep rock over the tunnels and the hub
	for t: Dictionary in tunnels:
		var dir: Vector2 = t["dir"]
		var along := d.dot(dir)
		var lat := absf(d.cross(dir))
		if along > 0.0 and along < R_P and lat < T_HALF + 4.5:
			h = maxf(h, tunnel_y(along, float(t["yp"])) + T_H + 1.6)
	if r < HUB_R + 5.0:
		h = maxf(h, HUB_Y + HUB_H + 2.0)
	return h


# ------------------------------------------------------------------ build
func build(parent: Node3D, seed_value: int) -> void:
	rng.seed = seed_value
	seed(seed_value)
	_noise.seed = seed_value
	_noise.frequency = 0.035
	_noise.fractal_octaves = 4
	root = Node3D.new()
	root.name = "Mountain"
	parent.add_child(root)
	props = PropKit.new(root)
	Foliage.reset()
	_c = Vector2(size, size) * 0.5
	var wall := Game.flat_mat(Color(0.16, 0.17, 0.19), 0.55, 0.45)
	var trim := Game.flat_mat(Color(0.07, 0.07, 0.08), 0.5, 0.6)
	var snow := Game.flat_mat(Color(0.76, 0.8, 0.86), 0.75)
	# backdrop ground far below
	box(Vector3(size * 0.5, -12.5, size * 0.5), Vector3(size + 600.0, 1.0, size + 600.0), snow, false)
	_layout()
	net.finalize(raw_h)
	net.build_heights(-SPAWN_DEPTH - 60.0, -60.0, size + SPAWN_DEPTH + 60.0, size + 60.0, 2.5, raw_h)
	_terrain()
	for t: Dictionary in tunnels:
		_tunnel(t, wall, trim)
	_hub(wall, trim)
	_summit(wall, trim)
	_trail_props()
	_boulders()
	_pines()
	_perch_spots()
	_spawn_areas()
	_bounds()
	props.finish(root)
	print("MOUNTAIN nodes ", net.pts.size(), " lamps ", lamp_lights.size(), " perches ", perches.size())


# ------------------------------------------------------------------ layout
func _layout() -> void:
	net = RoadNet.new()
	net.no_cut = true
	net.flat_pad = 2.0
	net.blend = 6.0
	net.weld = 4.2
	# tunnel directions: each sits where a spiral trail is still on the outer slope
	for a: float in [PI + 0.5, PI + 1.6, 0.5, 1.6]:
		var dir := Vector2(cos(a), sin(a))
		var apron := _c + dir * (R_O + 4.0)
		var yp := raw_h(apron.x, apron.y)
		tunnels.append({"a": a, "dir": dir, "yp": yp})
		pads.append([apron, 5.0, yp])
	# lift shaft between the two eastern tunnels
	var sa := 1.05
	shaft = _c + Vector2(cos(sa), sin(sa)) * 7.0
	# tunnels (fixed heights, not cut into the terrain): centre of the hub out past the portal
	for t: Dictionary in tunnels:
		var dir2: Vector2 = t["dir"]
		var yp2: float = t["yp"]
		var a2 := _c
		var b2 := _c + dir2 * (R_O + 8.0)
		net.add_road(PackedVector2Array([a2, b2]), 4.4, RoadNet.KIND_TUNNEL, false, 5.0,
			func(p: Vector2, _t: float) -> float: return tunnel_y((p - _c).dot(dir2), yp2))
	# circular walkway inside the hub
	var ring_hub := PackedVector2Array()
	for k: int in 33:
		ring_hub.append(_ring_pt(k * TAU / 32.0, 12.0))
	net.add_road(ring_hub, 3.0, RoadNet.KIND_TUNNEL, false, 5.0, func(_p: Vector2, _t: float) -> float: return HUB_Y)
	# two spiral switchback trails (rotationally symmetric), each ending on the summit
	for k2: int in 2:
		var th0 := (PI if k2 == 0 else 0.0) + 0.35
		var sp := PackedVector2Array()
		for i: int in 160:
			var s := float(i) / 159.0
			var r := 82.0 - 71.0 * pow(s, 1.6)
			sp.append(_ring_pt(th0 + s * 1.25 * TAU, r))
		sp.append(_c)
		net.add_road(sp, 3.6, RoadNet.KIND_TRAIL, true, 5.0)
	# base ring around the foot of the mountain and a mid-slope ring
	for rr: float in [80.0, 44.0]:
		var ring := PackedVector2Array()
		for k3: int in 73:
			ring.append(_ring_pt(k3 * TAU / 72.0, rr))
		net.add_road(ring, 4.0 if rr > 60.0 else 3.6, RoadNet.KIND_TRAIL, true, 5.0)
	# steep goat paths between the rings
	for k4: int in 4:
		var ga := k4 * PI * 0.5 + PI * 0.25 + rng.randf_range(-0.15, 0.15)
		var g0 := _ring_pt(ga, 80.0)
		var g1 := _ring_pt(ga + rng.randf_range(-0.3, 0.3), 44.0)
		net.add_road(RoadNet.wiggle(g0, g1, rng.randf_range(4.0, 7.0), 3.0, rng.randf() * PI, 30), 2.4, RoadNet.KIND_PATH, true, 5.0)
	# spawn feeders from each side onto the base ring
	for side: int in 2:
		var x0 := -4.0 if side == 0 else size + 4.0
		var base_a := PI if side == 0 else 0.0
		for zz: float in [size * 0.36, size * 0.64]:
			var ra := base_a + (asin(clampf((zz - _c.y) / 80.0, -1.0, 1.0)) * (-1.0 if side == 0 else 1.0))
			var e := _ring_pt(ra, 80.0)
			net.add_road(RoadNet.bezier(Vector2(x0, zz), Vector2((x0 + e.x) * 0.5, zz), e, 10), 3.6, RoadNet.KIND_TRAIL, true, 5.0)


# ------------------------------------------------------------------ terrain
func _terrain() -> void:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.82
	net.terrain_mesh(root, m, _snow_col, _skip_cell)
	var trail_m := Game.flat_mat(Color(0.42, 0.4, 0.38), 0.95)
	net.ribbon(root, [RoadNet.KIND_TRAIL, RoadNet.KIND_PATH], 0.0, 0.08, trail_m)
	foot.append([_circle(_c, HUB_R, 24), Color(0.25, 0.2, 0.12, 0.7)])
	for pd: Array in pads:
		var c: Vector2 = pd[0]
		foot.append([_circle(c, 5.0, 8), Color(0.5, 0.45, 0.2, 0.7)])


func _snow_col(x: float, z: float, _h: float, n: Vector3) -> Color:
	var steep := 1.0 - n.y
	var v := 0.04 * _noise.get_noise_2d(x * 7.0, z * 7.0)
	var snowc := Color(0.76 + v, 0.8 + v, 0.86 + v)
	var rock := Color(0.24 + v, 0.24 + v, 0.26 + v)
	return snowc.lerp(rock, clampf((steep - 0.22) * 3.0, 0.0, 1.0))


## Holes in the terrain: over each portal (so the concrete portal shows) and the lift shaft top.
func _skip_cell(x: float, z: float) -> bool:
	if absf(x - shaft.x) < 3.8 and absf(z - shaft.y) < 3.8:
		return true
	var d := Vector2(x, z) - _c
	for t: Dictionary in tunnels:
		var dir: Vector2 = t["dir"]
		var along := d.dot(dir)
		if along > R_P - 4.0 and along < R_O + 1.0 and absf(d.cross(dir)) < T_HALF + 0.9:
			return true
	return false


static func _circle(c: Vector2, r: float, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k: int in n:
		var a := k * TAU / n
		out.append(c + Vector2(cos(a), sin(a)) * r)
	return out


# ------------------------------------------------------------------ tunnels
func _corridor(a: Vector3, b: Vector3, wall: Material, trim: Material, glow: Material, floor_m: Material) -> void:
	var ln := a.distance_to(b)
	var B := Basis.looking_at((b - a).normalized(), Vector3.UP)
	var mid := (a + b) * 0.5
	var w := T_HALF * 2.0 + 1.2
	slab(Transform3D(B, mid - B.y * 0.3), Vector3(w, 0.6, ln + 0.6), floor_m)
	for s: float in [-1.0, 1.0]:
		slab(Transform3D(B, mid + B.x * s * (T_HALF + 0.3) + B.y * T_H * 0.5), Vector3(0.6, T_H, ln + 0.6), wall)
		props.add_box(glow, Transform3D(B * Basis.from_scale(Vector3(0.05, 0.06, ln)), mid + B.x * s * (T_HALF - 0.02) + B.y * 0.15), 110.0)
		props.add_box(trim, Transform3D(B * Basis.from_scale(Vector3(0.18, 0.18, ln)), mid + B.x * s * (T_HALF - 0.15) + B.y * 5.6), 110.0)
	slab(Transform3D(B, mid + B.y * (T_H + 0.8)), Vector3(w, 1.6, ln + 0.6), wall)
	props.add_box(Game.glow_mat(Color(0.85, 0.95, 1.0), 2.2), Transform3D(B * Basis.from_scale(Vector3(0.6, 0.06, ln)), mid + B.y * (T_H - 0.04)), 140.0)
	# ribs every 4 m
	var n := maxi(1, int(ln / 4.0))
	for k: int in n:
		var p := a.lerp(b, (k + 0.5) / float(n))
		for s2: float in [-1.0, 1.0]:
			props.add_box(trim, Transform3D(B * Basis.from_scale(Vector3(0.3, T_H, 0.35)), p + B.x * s2 * (T_HALF - 0.12) + B.y * T_H * 0.5), 100.0)
		props.add_box(trim, Transform3D(B * Basis.from_scale(Vector3(T_HALF * 2.0, 0.3, 0.35)), p + B.y * (T_H - 0.2)), 100.0)
		if k % 3 == 1:
			lamp_lights.append([p + B.y * (T_H - 0.8), Color(0.85, 0.93, 1.0)])


func _tunnel(t: Dictionary, wall: Material, trim: Material) -> void:
	var dir: Vector2 = t["dir"]
	var yp: float = t["yp"]
	var d3 := Vector3(dir.x, 0, dir.y)
	var c3 := Vector3(_c.x, 0, _c.y)
	var glow := Game.glow_mat(Color(0.2, 0.9, 1.0), 2.6)
	var floor_m := Game.flat_mat(Color(0.2, 0.21, 0.23), 0.7, 0.3)
	var hazard := Game.glow_mat(Color(1.0, 0.72, 0.1), 0.9)
	var red := Game.glow_mat(Color(1.0, 0.25, 0.3), 2.6)
	var a := c3 + d3 * HUB_R + Vector3(0, HUB_Y, 0)
	var p := c3 + d3 * R_P + Vector3(0, yp, 0)
	var o := c3 + d3 * R_O + Vector3(0, yp, 0)
	_corridor(a, p, wall, trim, glow, floor_m)
	_corridor(p, o, wall, trim, glow, floor_m)
	# portal frame
	var B := Basis(Vector3.UP, _yaw_to(d3))
	var lat := Vector3(d3.z, 0, -d3.x)
	for s: float in [-1.0, 1.0]:
		slab(Transform3D(B, o + lat * s * (T_HALF + 1.0) + Vector3(0, (T_H + 2.0) * 0.5, 0)), Vector3(2.0, T_H + 2.0, 1.6), trim)
		props.add_box(red, Transform3D(Basis.from_scale(Vector3(0.4, 0.4, 0.4)), o + lat * s * (T_HALF + 1.0) + Vector3(0, T_H + 2.3, 0) + d3 * 0.5))
	slab(Transform3D(B, o + Vector3(0, T_H + 1.2, 0)), Vector3(T_HALF * 2.0 + 4.0, 2.4, 1.6), trim)
	for k: int in 8:
		var off := -T_HALF - 1.0 + k * (T_HALF * 2.0 + 2.0) / 7.0
		props.add_box(hazard if k % 2 == 0 else trim, Transform3D(B * Basis.from_scale(Vector3(1.4, 0.5, 0.05)), o + lat * off + d3 * 0.82 + Vector3(0, T_H + 0.5, 0)), 160.0)
	lamp_lights.append([o + d3 * 3.0 + Vector3(0, T_H + 1.5, 0), Color(1.0, 0.85, 0.6)])
	# crates along the tunnel walls (outside the bot lanes)
	for k2: int in 6:
		var along := rng.randf_range(HUB_R + 6.0, R_O - 3.0)
		var s2 := 1.0 if rng.randf() < 0.5 else -1.0
		var cp := c3 + d3 * along + lat * s2 * (T_HALF - 0.9)
		cp.y = tunnel_y(along, yp)
		var cs := rng.randf_range(0.9, 1.2)
		box(cp + Vector3(0, cs * 0.5, 0), Vector3(cs, cs, cs), Game.flat_mat(Color(0.22, 0.25, 0.2), 0.8), true, rng.randf() * 0.3)
	landmark_pts["portal_%d" % landmark_pts.size()] = o


# ------------------------------------------------------------------ hub
func _hub(wall: Material, trim: Material) -> void:
	var c := Vector3(_c.x, HUB_Y, _c.y)
	landmark_pts["hub"] = c
	var floor_m := Game.flat_mat(Color(0.2, 0.21, 0.23), 0.7, 0.3)
	var glow := Game.glow_mat(Color(0.2, 0.9, 1.0), 2.6)
	var amber := Game.glow_mat(Color(1.0, 0.7, 0.2), 2.4)
	box(c - Vector3(0, 0.5, 0), Vector3(HUB_R * 2.0 + 6.0, 1.0, HUB_R * 2.0 + 6.0), floor_m)
	# round wall with doorways where the tunnels come in
	var segs := 36
	for k: int in segs:
		var a := (k + 0.5) * TAU / segs
		var gap := false
		for t: Dictionary in tunnels:
			if absf(angle_difference(a, float(t["a"]))) < 0.3:
				gap = true
		var wp := c + Vector3(cos(a), 0, sin(a)) * (HUB_R + 0.4)
		var seg_w := TAU * (HUB_R + 0.4) / segs + 0.2
		var wb := Basis(Vector3.UP, -a + PI * 0.5)
		if gap:
			slab(Transform3D(wb, wp + Vector3(0, T_H + (HUB_H - T_H) * 0.5, 0)), Vector3(seg_w, HUB_H - T_H, 0.8), wall)
			continue
		slab(Transform3D(wb, wp + Vector3(0, HUB_H * 0.5, 0)), Vector3(seg_w, HUB_H, 0.8), wall)
		var inward := -Vector3(cos(a), 0, sin(a)) * 0.42
		props.add_box(glow, Transform3D(wb * Basis.from_scale(Vector3(seg_w, 0.08, 0.06)), wp + inward + Vector3(0, 3.2, 0)), 120.0)
		if k % 3 == 0:
			props.add_box(Game.glow_mat(Color(0.35, 0.65, 0.85), 0.8), Transform3D(wb * Basis.from_scale(Vector3(seg_w * 0.8, 2.6, 0.05)), wp + inward + Vector3(0, 6.5, 0)), 120.0)
	# ceiling with the shaft opening
	var cy := HUB_Y + HUB_H + 0.75
	var hole := 3.6
	var ext := HUB_R + 3.0
	var x0 := _c.x - ext
	var x1 := _c.x + ext
	var z0 := _c.y - ext
	var z1 := _c.y + ext
	box(Vector3((x0 + shaft.x - hole) * 0.5, cy, _c.y), Vector3(shaft.x - hole - x0, 1.5, ext * 2.0), wall)
	box(Vector3((shaft.x + hole + x1) * 0.5, cy, _c.y), Vector3(x1 - shaft.x - hole, 1.5, ext * 2.0), wall)
	box(Vector3(shaft.x, cy, (z0 + shaft.y - hole) * 0.5), Vector3(hole * 2.0, 1.5, shaft.y - hole - z0), wall)
	box(Vector3(shaft.x, cy, (shaft.y + hole + z1) * 0.5), Vector3(hole * 2.0, 1.5, z1 - shaft.y - hole), wall)
	# shaft walls from the hub ceiling up through the mountain
	var top := PEAK + 0.2
	var bot := cy - 0.75
	var sh_h := top - bot
	for k2: int in 4:
		var n := [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)][k2] as Vector3
		var wc := Vector3(shaft.x, (bot + top) * 0.5, shaft.y) + n * (hole + 0.3)
		box(wc, Vector3(0.6, sh_h, hole * 2.0 + 1.2) if k2 < 2 else Vector3(hole * 2.0 + 1.2, sh_h, 0.6), wall)
		for k3: int in int(sh_h / 4.0):
			props.add_box(amber, Transform3D(Basis.from_scale(Vector3(0.06, 0.1, hole * 1.8) if k2 < 2 else Vector3(hole * 1.8, 0.1, 0.06)), Vector3(shaft.x, bot + 2.0 + k3 * 4.0, shaft.y) + n * (hole - 0.02)), 120.0)
	# lift pad on the hub floor
	var lp := Vector3(shaft.x, HUB_Y, shaft.y)
	var pm := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 2.6
	cm.bottom_radius = 2.8
	cm.height = 0.2
	pm.mesh = cm
	pm.material_override = Game.glow_mat(Color(0.2, 1.0, 0.6), 2.6)
	pm.position = lp + Vector3(0, 0.1, 0)
	root.add_child(pm)
	var to_peak := (Vector3(_c.x, 0, _c.y) - Vector3(shaft.x, 0, shaft.y)).normalized() * 6.0
	jump_pads.append([lp, 2.6, 42.0, Vector3.ZERO, PEAK + 0.8, to_peak])
	lamp_lights.append([lp + Vector3(0, 3.0, 0), Color(0.3, 1.0, 0.6)])
	# cover pillars between the tunnels, consoles and lights
	var angs: Array = []
	for t2: Dictionary in tunnels:
		angs.append(float(t2["a"]))
	angs.sort()
	for i: int in angs.size():
		var a0: float = angs[i]
		var a1: float = float(angs[(i + 1) % angs.size()]) + (TAU if i == angs.size() - 1 else 0.0)
		var am := (a0 + a1) * 0.5
		var pp := c + Vector3(cos(am), 0, sin(am)) * 7.0
		if Vector2(pp.x, pp.z).distance_to(shaft) > 4.5:
			box(pp + Vector3(0, HUB_H * 0.5, 0), Vector3(2.2, HUB_H, 2.2), wall)
			props.add_box(glow, Transform3D(Basis.from_scale(Vector3(2.3, 0.1, 2.3)), pp + Vector3(0, 2.8, 0)), 120.0)
		var cp := c + Vector3(cos(am), 0, sin(am)) * 16.2
		box(cp + Vector3(0, 0.6, 0), Vector3(2.6, 1.2, 1.0), trim, true, -am + PI * 0.5)
		props.add_box(Game.glow_mat(Color(0.3, 0.9, 1.0), 1.6), Transform3D(Basis(Vector3.UP, -am + PI * 0.5) * Basis.from_scale(Vector3(2.2, 0.05, 0.7)), cp + Vector3(0, 1.22, 0)), 120.0)
	for k4: int in 8:
		var a4 := k4 * TAU / 8.0
		lamp_lights.append([c + Vector3(cos(a4) * 12.0, HUB_H - 1.0, sin(a4) * 12.0), Color(0.85, 0.93, 1.0)])
	props.add_box(Game.glow_mat(Color(0.85, 0.95, 1.0), 2.0), Transform3D(Basis.from_scale(Vector3(10.0, 0.08, 0.6)), c + Vector3(0, HUB_H - 0.05, 0)), 140.0)
	props.add_box(Game.glow_mat(Color(0.85, 0.95, 1.0), 2.0), Transform3D(Basis.from_scale(Vector3(0.6, 0.08, 10.0)), c + Vector3(0, HUB_H - 0.05, 0)), 140.0)


# ------------------------------------------------------------------ summit
func _summit(wall: Material, trim: Material) -> void:
	var c := Vector3(_c.x, PEAK, _c.y)
	landmark_pts["summit"] = c
	var away := (_c - shaft).normalized()
	var side := Vector2(-away.y, away.x)
	# guard rail around the shaft opening (open toward the summit so you can drop in)
	var rail := Game.glow_mat(Color(1.0, 0.75, 0.2), 2.0)
	var sb := Basis(Vector3.UP, atan2(-away.x, -away.y))
	for k: int in 3:
		var n := [-away, side, -side][k] as Vector2
		var rp := shaft + n * 4.2
		var along_n := k > 0
		var sz := Vector3(8.0, 1.0, 0.2) if not along_n else Vector3(0.2, 1.0, 8.0)
		slab(Transform3D(sb, Vector3(rp.x, PEAK + 0.5, rp.y)), sz, trim)
		props.add_box(rail, Transform3D(sb * Basis.from_scale(Vector3(sz.x, 0.08, sz.z)), Vector3(rp.x, PEAK + 1.05, rp.y)))
	# helipad on the far side of the peak
	var hp2 := _c + away * 5.5
	var pad := MeshInstance3D.new()
	var pc := CylinderMesh.new()
	pc.top_radius = 5.0
	pc.bottom_radius = 5.2
	pc.height = 0.3
	pc.radial_segments = 32
	pad.mesh = pc
	pad.material_override = Game.flat_mat(Color(0.14, 0.15, 0.17), 0.6, 0.4)
	pad.position = Vector3(hp2.x, PEAK + 0.15, hp2.y)
	root.add_child(pad)
	var hmark := Game.glow_mat(Color(1.0, 0.75, 0.2), 2.0)
	props.add_box(hmark, Transform3D(Basis.from_scale(Vector3(0.5, 0.05, 3.4)), pad.position + Vector3(-1.0, 0.17, 0)))
	props.add_box(hmark, Transform3D(Basis.from_scale(Vector3(0.5, 0.05, 3.4)), pad.position + Vector3(1.0, 0.17, 0)))
	props.add_box(hmark, Transform3D(Basis.from_scale(Vector3(2.0, 0.05, 0.5)), pad.position + Vector3(0, 0.17, 0)))
	for k2: int in 16:
		var a := k2 * TAU / 16.0
		props.add_box(Game.glow_mat(Color(0.2, 1.0, 0.5), 2.5), Transform3D(Basis.from_scale(Vector3(0.25, 0.12, 0.25)), pad.position + Vector3(cos(a) * 4.8, 0.2, sin(a) * 4.8)))
	# radar dome and command bunker on either side
	var rd2 := _c + side * 7.5 + away * 1.0
	var dome := MeshInstance3D.new()
	var dm := SphereMesh.new()
	dm.radius = 3.0
	dm.height = 6.0
	dome.mesh = dm
	dome.material_override = Game.flat_mat(Color(0.85, 0.87, 0.9), 0.5, 0.1)
	dome.position = Vector3(rd2.x, PEAK + 2.2, rd2.y)
	root.add_child(dome)
	props.collider(Transform3D(Basis(), dome.position), Vector3(4.8, 5.2, 4.8))
	box(Vector3(rd2.x, PEAK + 0.6, rd2.y), Vector3(4.4, 1.2, 4.4), wall)
	var bk := _c - side * 7.5 + away * 1.0
	box(Vector3(bk.x, PEAK + 1.3, bk.y), Vector3(5.0, 2.6, 5.0), wall)
	props.add_box(Game.glow_mat(Color(1.0, 0.3, 0.3), 2.0), Transform3D(Basis.from_scale(Vector3(5.05, 0.25, 0.06)), Vector3(bk.x, PEAK + 1.9, bk.y + 2.5)))
	for mp: Vector2 in [_c + side * 9.0 - away * 4.0, _c - side * 9.0 - away * 4.0]:
		props.add("antenna", Transform3D(Basis.from_scale(Vector3(1.6, 1.6, 1.6)), Vector3(mp.x, PEAK, mp.y)))
		props.collider(Transform3D(Basis(), Vector3(mp.x, PEAK + 1.0, mp.y)), Vector3(1.2, 2.0, 1.2))
	props.add("dish", Transform3D(Basis(Vector3.UP, 2.0) * Basis.from_scale(Vector3(1.8, 1.8, 1.8)), Vector3(rd2.x, PEAK + 1.2, rd2.y) + Vector3(away.x, 0, away.y) * 3.5))
	# sandbag ring (skipping the shaft side)
	var sand := Game.flat_mat(Color(0.52, 0.5, 0.42), 0.95)
	for k3: int in 12:
		var a2 := k3 * TAU / 12.0 + 0.15
		var p := _c + Vector2(cos(a2), sin(a2)) * 11.0
		if p.distance_to(shaft) < 6.5:
			continue
		box(Vector3(p.x, net.height_at(p.x, p.y) + 0.45, p.y), Vector3(3.2, 0.9, 0.8), sand, true, -a2 + PI * 0.5)
	# burning wreck of a downed VTOL on the slope
	var w2 := _c + Vector2(-17.0, 10.0)
	var wreck := Vector3(w2.x, net.height_at(w2.x, w2.y), w2.y)
	var burnt := Game.flat_mat(Color(0.07, 0.07, 0.07), 0.9, 0.3)
	slab(Transform3D(Basis.from_euler(Vector3(0.25, 0.6, 0.15)), wreck + Vector3(0, 1.0, 0)), Vector3(3.0, 2.0, 9.0), burnt)
	slab(Transform3D(Basis.from_euler(Vector3(0.1, 0.6, 0.9)), wreck + Vector3(2.5, 1.0, -1.0)), Vector3(7.0, 0.3, 2.0), burnt, false)
	_fire(wreck + Vector3(0, 1.8, 0))
	landmark_pts["wreck"] = wreck
	for k4: int in 4:
		var a3 := k4 * TAU / 4.0
		lamp_lights.append([c + Vector3(cos(a3) * 7.0, 4.5, sin(a3) * 7.0), Color(1.0, 0.9, 0.75)])


# ------------------------------------------------------------------ trail dressing
func _trail_props() -> void:
	var sand := Game.flat_mat(Color(0.52, 0.5, 0.42), 0.95)
	var post := Game.flat_mat(Color(0.12, 0.12, 0.13), 0.6, 0.5)
	var amber := Game.glow_mat(Color(1.0, 0.75, 0.35), 2.4)
	var ri := 0
	for rd: Dictionary in net.roads:
		ri += 1
		var kind := int(rd["kind"])
		if kind != RoadNet.KIND_TRAIL and kind != RoadNet.KIND_PATH:
			continue
		var p: PackedVector3Array = rd["p"]
		var w := float(rd["hw"])
		for i: int in range(2, p.size() - 1):
			var B := RoadNet.frame_at(p, i)
			if i % 7 == 0:
				# marker posts with lights at the trail edge
				var s := 1.0 if (ri + i) % 2 == 0 else -1.0
				var mp := p[i] + B.x * s * (w + 0.6)
				mp.y = net.height_at(mp.x, mp.z)
				props.add_box(post, Transform3D(Basis.from_scale(Vector3(0.18, 1.6, 0.18)), mp + Vector3(0, 0.8, 0)), 120.0)
				props.add_box(amber, Transform3D(Basis.from_scale(Vector3(0.24, 0.14, 0.24)), mp + Vector3(0, 1.65, 0)), 160.0)
				if i % 14 == 0:
					lamp_lights.append([mp + Vector3(0, 2.2, 0), Color(1.0, 0.85, 0.65)])
			elif kind == RoadNet.KIND_TRAIL and rng.randf() < 0.06:
				# sandbag cover at the trail edge
				var s2 := 1.0 if rng.randf() < 0.5 else -1.0
				var sp := p[i] + B.x * s2 * (w - 0.4)
				slab(Transform3D(B, sp + B.y * 0.45), Vector3(0.8, 0.9, 3.0), sand)


func _boulders() -> void:
	var rockm := Game.flat_mat(Color(0.3, 0.3, 0.33), 0.9)
	var n := 0
	var tries := 0
	while n < 60 and tries < 400:
		tries += 1
		var x := rng.randf_range(10.0, size - 10.0)
		var z := rng.randf_range(10.0, size - 10.0)
		var r0 := Vector2(x, z).distance_to(_c)
		if r0 < 14.0 or r0 > 84.0 or net.road_excess(x, z) < 2.0 or _skip_cell(x, z):
			continue
		var r := rng.randf_range(0.8, 2.2)
		var sm := SphereMesh.new()
		sm.radius = r
		sm.height = r * 1.3
		sm.radial_segments = 8
		sm.rings = 4
		var bmi := MeshInstance3D.new()
		bmi.mesh = sm
		bmi.material_override = rockm
		bmi.position = Vector3(x, net.height_at(x, z) + r * 0.35, z)
		bmi.rotation = Vector3(rng.randf() * 0.4, rng.randf() * TAU, rng.randf() * 0.4)
		root.add_child(bmi)
		props.collider(Transform3D(Basis(), bmi.position), Vector3(r * 1.5, r * 1.1, r * 1.5))
		n += 1


## Snow-dusted pine groves on the lower and middle slopes, plus hardy grass at the foot.
func _pines() -> void:
	var xfs: Array = []
	var tries := 0
	while xfs.size() < 140 and tries < 3000:
		tries += 1
		# clump trees into groves
		var gc := _ring_pt(rng.randf() * TAU, rng.randf_range(24.0, 86.0))
		for k: int in rng.randi_range(3, 7):
			var p2 := gc + Vector2(rng.randf_range(-9.0, 9.0), rng.randf_range(-9.0, 9.0))
			if p2.x < 4.0 or p2.y < 4.0 or p2.x > size - 4.0 or p2.y > size - 4.0:
				continue
			if net.road_excess(p2.x, p2.y) < 3.0 or _skip_cell(p2.x, p2.y) or p2.distance_to(_c) < 18.0:
				continue
			var p := Vector3(p2.x, net.height_at(p2.x, p2.y) - 0.3, p2.y)
			var sc := rng.randf_range(0.65, 1.25)
			xfs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(0.9, 1.15), sc)), p))
			props.collider(Transform3D(Basis(), p + Vector3(0, 1.5 * sc, 0)), Vector3(0.5, 3.0 * sc, 0.5))
	Foliage.scatter(root, Foliage.pine_mesh(true), Foliage.pine_mat(), xfs, 260.0, true)
	var gx: Array = []
	tries = 0
	while gx.size() < 1400 and tries < 9000:
		tries += 1
		var p3 := Vector2(rng.randf_range(2.0, size - 2.0), rng.randf_range(2.0, size - 2.0))
		if p3.distance_to(_c) < 62.0 or net.road_excess(p3.x, p3.y) < 1.0:
			continue
		for k2: int in 3:
			var q := p3 + Vector2(rng.randf_range(-1.2, 1.2), rng.randf_range(-1.2, 1.2))
			gx.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.6, 1.1)), Vector3(q.x, net.height_at(q.x, q.y), q.y)))
	Foliage.scatter(root, Foliage.tuft_mesh(0.7, 0.5), Foliage.grass_mat(Color(0.55, 0.55, 0.36)), gx, 60.0)


## Sniper crags on the slopes, off the trails, looking down the mountain.
func _perch_spots() -> void:
	var lip := Game.flat_mat(Color(0.28, 0.28, 0.3), 0.9)
	var tries := 0
	while perches.size() < 18 and tries < 600:
		tries += 1
		var a := rng.randf() * TAU
		var r := rng.randf_range(26.0, 70.0)
		var p2 := _ring_pt(a, r)
		if net.road_excess(p2.x, p2.y) < 2.5 or _skip_cell(p2.x, p2.y):
			continue
		var p := Vector3(p2.x, net.height_at(p2.x, p2.y), p2.y)
		var out := Vector3(cos(a), 0, sin(a))
		perches.append({"pos": p, "node": net.nearest(p + out * 10.0), "yaw": atan2(-out.x, -out.z), "taken": false})
		slab(Transform3D(Basis(Vector3.UP, atan2(-out.x, -out.z)), p + out * 1.2 + Vector3(0, 0.4, 0)), Vector3(2.4, 0.8, 0.6), lip)


func _spawn_areas() -> void:
	var crate := Game.flat_mat(Color(0.22, 0.25, 0.2), 0.8)
	for side: int in 2:
		var cx := -SPAWN_DEPTH * 0.5 if side == 0 else size + SPAWN_DEPTH * 0.5
		for k: int in 8:
			var p := Vector3(cx + rng.randf_range(-8.0, 8.0), 0.0, rng.randf_range(15.0, size - 15.0))
			if rng.randf() < 0.3:
				box(p + Vector3(0, 1.3, 0), Vector3(6.0, 2.6, 2.4), Game.flat_mat(Color(0.25, 0.32, 0.4) if side == 0 else Color(0.45, 0.22, 0.18), 0.7, 0.2), true, rng.randf() * PI)
			else:
				box(p + Vector3(0, 0.6, 0), Vector3(1.2, 1.2, 1.2), crate, true, rng.randf() * PI)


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
	var h := 120.0
	var x_min := -SPAWN_DEPTH
	var x_max := size + SPAWN_DEPTH
	props.collider(Transform3D(Basis(), Vector3((x_min + x_max) * 0.5, h * 0.5, -1.0)), Vector3(x_max - x_min, h, 2.0))
	props.collider(Transform3D(Basis(), Vector3((x_min + x_max) * 0.5, h * 0.5, size + 1.0)), Vector3(x_max - x_min, h, 2.0))
	props.collider(Transform3D(Basis(), Vector3(x_min - 1.0, h * 0.5, size * 0.5)), Vector3(2.0, h, size))
	props.collider(Transform3D(Basis(), Vector3(x_max + 1.0, h * 0.5, size * 0.5)), Vector3(2.0, h, size))
