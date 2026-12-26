class_name Outskirts
extends RefCounted
## The land either side of the city on the Neon District map: woods with a winding road to the west (blue team
## spawns in a camp in the trees) and a beach, pier and open sea with boats to the east (red team spawns on the
## sand). Also the play-area bounds used by the return-to-battle countdown.

const WOODS := 64.0        # playable depth of the woods west of the city edge
const BEACH := 64.0        # playable depth of the beach east of the city edge
const SHORE := 67.0        # the sand meets the sea this far east of the city edge
const WATER_Y := -0.55
const SPAWN_W := Vector2(-58.0, -38.0)     # blue spawn band (x), in the woods camp
const SPAWN_E := Vector2(30.0, 50.0)       # red spawn band (x past the city edge), on the beach
const EXTRA_W := 190.0     # terrain built this far past the city edge (west)
const EXTRA_E := 200.0     # and east

const SEA_SHADER := """
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform vec3 deep : source_color = vec3(0.02, 0.1, 0.17);
uniform vec3 shallow : source_color = vec3(0.07, 0.3, 0.34);
uniform float shore_x = 0.0;
varying vec3 wpos;
varying float wave;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float calm = smoothstep(-2.0, 14.0, w.x - shore_x);
	float h = sin(w.x * 0.075 + TIME * 1.05) * 0.28 + sin(w.z * 0.11 - TIME * 0.8) * 0.18 + sin((w.x + w.z) * 0.23 + TIME * 1.7) * 0.07;
	h *= mix(0.25, 1.0, calm);
	VERTEX.y += h;
	wave = h;
	wpos = w;
	float dx = 0.075 * cos(w.x * 0.075 + TIME * 1.05) * 0.28 + 0.23 * cos((w.x + w.z) * 0.23 + TIME * 1.7) * 0.07;
	float dz = 0.11 * cos(w.z * 0.11 - TIME * 0.8) * 0.18 + 0.23 * cos((w.x + w.z) * 0.23 + TIME * 1.7) * 0.07;
	NORMAL = normalize(vec3(-dx * mix(0.25, 1.0, calm), 1.0, -dz * mix(0.25, 1.0, calm)));
}
void fragment() {
	float off = wpos.x - shore_x;
	vec3 c = mix(shallow, deep, smoothstep(0.0, 70.0, off));
	float ripple = sin(wpos.x * 1.3 + TIME * 2.1) * sin(wpos.z * 1.1 - TIME * 1.6);
	float foam = (1.0 - smoothstep(0.0, 4.5 + wave * 3.0, off)) * (0.65 + 0.35 * ripple);
	c = mix(c, vec3(0.92, 0.95, 0.95), clamp(foam, 0.0, 1.0));
	ALBEDO = c;
	ROUGHNESS = 0.06 + foam * 0.5;
	METALLIC = 0.1;
	SPECULAR = 0.6;
}
"""

var city
var props: PropKit
var rng: RandomNumberGenerator
var boats: Array = []


func _init(c) -> void:
	city = c
	props = c.props
	rng = c.rng


# ------------------------------------------------------------------ terrain
static func _ss(a: float, b: float, x: float) -> float:
	var t := clampf((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


## Woods west of the city (d = metres past the city edge): gentle near the city, rolling hills further out.
static func woods_h(noise: FastNoiseLite, x: float, z: float) -> float:
	var d := -x
	var amp := lerpf(0.5, 5.0, _ss(50.0, 150.0, d))
	var h := noise.get_noise_2d(x * 0.6 + 400.0, z * 0.6) * amp
	h += maxf(0.0, d - 75.0) * 0.055
	return h * _ss(0.0, 14.0, d)


## Promenade, sand sloping to the sea, then the sea bed.
static func beach_h(noise: FastNoiseLite, d: float, z: float) -> float:
	if d < 14.0:
		return 0.0
	var h := -0.5 * _ss(14.0, 66.0, d)
	h += noise.get_noise_2d(d * 1.4, z * 0.8) * 0.22 * _ss(14.0, 22.0, d) * (1.0 - _ss(44.0, 60.0, d))
	if d > 66.0:
		h = -0.5 - (d - 66.0) * 0.06
	if d > 90.0:
		h = -1.94 - (d - 90.0) * 0.09
	return maxf(h, -10.0)


static func woods_col(noise: FastNoiseLite, x: float, z: float, n: Vector3) -> Color:
	var k := 0.5 + 0.5 * noise.get_noise_2d(x * 3.0, z * 3.0)
	var c := Color(0.56, 0.66, 0.38).lerp(Color(0.62, 0.5, 0.34), k * 0.6)
	var steep := clampf((1.0 - n.y) * 6.0, 0.0, 1.0)
	return c.lerp(Color(0.55, 0.5, 0.45), steep * 0.6)


static func beach_col(noise: FastNoiseLite, d: float, z: float, h: float) -> Color:
	if d < 13.0:
		return Color(0.5, 0.49, 0.47)
	var dry := Color(0.9, 0.82, 0.62).lerp(Color(0.84, 0.75, 0.56), 0.5 + 0.5 * noise.get_noise_2d(d * 2.0, z * 2.0))
	var wet := Color(0.6, 0.52, 0.38)
	var c := dry.lerp(wet, _ss(56.0, 66.0, d))
	if h < WATER_Y:
		c = c.lerp(Color(0.42, 0.38, 0.3), clampf((WATER_Y - h) / 3.0, 0.0, 1.0))
	return c


func in_bounds(p: Vector3) -> bool:
	var s: float = city.size
	return p.x >= -WOODS and p.x <= s + BEACH and p.z >= -1.0 and p.z <= s + 1.0


func spawn_band(team: int) -> Vector2:
	if team == 0:
		return SPAWN_W
	var s: float = city.size
	return Vector2(s + SPAWN_E.x, s + SPAWN_E.y)


# ------------------------------------------------------------------ layout (before the road net is finalised)
## The winding country road through the woods, from the hills out west to a junction on the city's west edge.
func add_roads(lp: Array) -> void:
	var lat: int = city.lat_n
	var j := lat / 2
	var A: Vector2 = lp[0][j]
	var far := Vector2(-WOODS - EXTRA_W + 20.0, A.y + rng.randf_range(-40.0, 40.0))
	var poly := RoadNet.wiggle(far, A, 26.0, 2.5, 0.3, 60)
	# straighten the last stretch so it meets the junction squarely
	for i: int in poly.size():
		var t := float(i) / float(poly.size() - 1)
		var k := _ss(0.82, 1.0, t)
		poly[i] = poly[i].lerp(Vector2(poly[i].x, A.y), k * 0.9)
	city.net.add_road(poly, 5.0, RoadNet.KIND_STREET)
	city._placed.append([RoadNet.resample(poly, 3.0), 5.0, far, A])


# ------------------------------------------------------------------ ground meshes
func ground(city_mat: Material) -> void:
	var s: float = city.size
	if city_mat is StandardMaterial3D:
		(city_mat as StandardMaterial3D).vertex_color_is_srgb = true
	var net: RoadNet = city.net
	net.terrain_mesh(city.root, city_mat, city._ground_col, func(x: float, _z: float) -> bool: return x < 0.0 or x > s)
	var wm: Material
	if Game.textures.has("ground_grass"):
		wm = Look.terrain_material(1.0, Color(0.85, 0.95, 0.8))     # forest floor: grass, dirt on the slopes
		city.wet_mats.append([wm, 0.0, Color.WHITE, 0.0])
	else:
		var wsm := (Game.mat("grass", Color(0.25, 0.37, 0.17), 4.0, 1.0) as StandardMaterial3D).duplicate() as StandardMaterial3D
		wsm.albedo_color = Color(0.5, 0.6, 0.34)
		wm = wsm
	var nz: FastNoiseLite = city._noise
	net.terrain_mesh(city.root, wm, func(x: float, z: float, _h: float, n: Vector3) -> Color: return woods_col(nz, x, z, n), func(x: float, _z: float) -> bool: return x >= 0.0)
	# sand: soft noise ripples, no paving lines
	var bm := StandardMaterial3D.new()
	var nt := NoiseTexture2D.new()
	var fn := FastNoiseLite.new()
	fn.frequency = 0.03
	fn.fractal_octaves = 4
	nt.noise = fn
	nt.seamless = true
	nt.width = 256
	nt.height = 256
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.8, 0.7, 0.5))
	ramp.set_color(1, Color(0.95, 0.88, 0.7))
	nt.color_ramp = ramp
	bm.albedo_texture = nt
	bm.uv1_triplanar = true
	bm.uv1_world_triplanar = true
	bm.uv1_scale = Vector3.ONE / 6.0
	bm.albedo_color = Color(0.92, 0.85, 0.7)
	bm.roughness = 0.95
	net.terrain_mesh(city.root, bm, func(x: float, z: float, h: float, _n: Vector3) -> Color: return beach_col(nz, x - s, z, h), func(x: float, _z: float) -> bool: return x <= s)
	city.wet_mats.append([bm, bm.roughness, bm.albedo_color, 0.5])


# ------------------------------------------------------------------ build
func build() -> void:
	_sea()
	_pier_and_boats()
	_beach()
	_woods()
	_bounds()


func _sea() -> void:
	var s: float = city.size
	var pm := PlaneMesh.new()
	var w := 900.0
	var l := s + 900.0
	pm.size = Vector2(w, l)
	pm.subdivide_width = 150
	pm.subdivide_depth = 170
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SEA_SHADER
	sm.shader = sh
	sm.set_shader_parameter("shore_x", s + SHORE)
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(s + SHORE - 14.0 + w * 0.5, WATER_Y, s * 0.5)
	city.root.add_child(mi)


func _boat(kind: String, p: Vector3, yaw: float, bob: float) -> void:
	var m := PropKit.mesh(kind)
	if m == null:
		return
	var pivot := Node3D.new()
	pivot.position = p
	pivot.rotation.y = yaw
	city.root.add_child(pivot)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	pivot.add_child(mi)
	# navigation lights
	for e: Array in [[Vector3(-1.0, 1.2, -1.2), Color(1.0, 0.15, 0.1)], [Vector3(1.0, 1.2, -1.2), Color(0.2, 1.0, 0.35)], [Vector3(0, 2.6, 1.5), Color(1, 1, 1)]]:
		var lb := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.14, 0.14, 0.14)
		lb.mesh = bm
		lb.material_override = Game.glow_mat(e[1], 3.0)
		lb.position = e[0]
		mi.add_child(lb)
	if bob > 0.0:
		var per := rng.randf_range(2.6, 3.8)
		var tw := pivot.create_tween().set_loops()
		tw.tween_property(pivot, "position:y", p.y + bob, per * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(pivot, "position:y", p.y - bob * 0.6, per * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		var tr := mi.create_tween().set_loops()
		var roll := rng.randf_range(0.03, 0.07)
		tr.tween_property(mi, "rotation", Vector3(roll * 0.4, 0, roll), per * 0.62).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tr.tween_property(mi, "rotation", Vector3(-roll * 0.3, 0, -roll), per * 0.62).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	boats.append(pivot)


func _pier_and_boats() -> void:
	var s: float = city.size
	var deck := Game.flat_mat(Color(0.46, 0.34, 0.22), 0.9)
	var post := Game.flat_mat(Color(0.28, 0.22, 0.16), 1.0)
	var rail := Game.flat_mat(Color(0.75, 0.74, 0.7), 0.6, 0.5)
	for pz: float in [s * 0.3, s * 0.72]:
		var x0 := s + 40.0
		var x1 := s + 150.0
		var y := 0.85
		var cx := (x0 + x1) * 0.5
		props.add_box(deck, Transform3D(Basis.from_scale(Vector3(x1 - x0, 0.18, 4.2)), Vector3(cx, y, pz)), 400.0)
		props.collider(Transform3D(Basis(), Vector3(cx, y - 0.1, pz)), Vector3(x1 - x0, 0.4, 4.2))
		# T head
		props.add_box(deck, Transform3D(Basis.from_scale(Vector3(8.0, 0.18, 22.0)), Vector3(x1 - 4.0, y, pz)), 400.0)
		props.collider(Transform3D(Basis(), Vector3(x1 - 4.0, y - 0.1, pz)), Vector3(8.0, 0.4, 22.0))
		var x := x0
		while x <= x1:
			for sz: float in [-1.9, 1.9]:
				props.add_box(post, Transform3D(Basis.from_scale(Vector3(0.3, 6.0, 0.3)), Vector3(x, y - 3.0, pz + sz)), 300.0)
				props.add_box(rail, Transform3D(Basis.from_scale(Vector3(0.06, 1.0, 0.06)), Vector3(x, y + 0.55, pz + sz * 1.05)), 200.0)
			x += 5.0
		for sz2: float in [-2.0, 2.0]:
			props.add_box(rail, Transform3D(Basis.from_scale(Vector3(x1 - x0 - 8.0, 0.06, 0.06)), Vector3((x0 + x1 - 8.0) * 0.5, y + 1.05, pz + sz2)), 200.0)
		for k: int in 5:
			props.add("lamp", Transform3D(Basis(Vector3.UP, PI * 0.5 if k % 2 == 0 else -PI * 0.5), Vector3(x0 + 10.0 + k * 22.0, y + 0.1, pz + (1.7 if k % 2 == 0 else -1.7))))
		# boats tied up along the pier and the T head
		var kinds := ["boat_speed", "boat_fish", "boat_sail", "boat_speed"]
		for k2: int in 4:
			var bx := x0 + 46.0 + k2 * 15.0
			var side := 1.0 if k2 % 2 == 0 else -1.0
			_boat(kinds[k2], Vector3(bx, WATER_Y + 0.05, pz + side * 5.2), PI * 0.5 + rng.randf_range(-0.05, 0.05), 0.12)
		_boat("boat_fish", Vector3(x1 + 3.5, WATER_Y + 0.05, pz + 7.5), 0.0, 0.12)
	# boats at anchor and out at sea
	for k3: int in 16:
		var kind: String = ["boat_sail", "boat_speed", "boat_fish", "boat_sail"][k3 % 4]
		var bp := Vector3(s + rng.randf_range(110.0, 520.0), WATER_Y + 0.05, rng.randf_range(-120.0, s + 120.0))
		_boat(kind, bp, rng.randf() * TAU, rng.randf_range(0.18, 0.3))
	for k4: int in 10:
		var bq := Vector3(s + rng.randf_range(78.0, 140.0), WATER_Y - 0.1, rng.randf_range(10.0, s - 10.0))
		_boat("buoy", bq, 0.0, 0.15)


func _beach() -> void:
	var s: float = city.size
	var net: RoadNet = city.net
	var z := -60.0
	# palms along the promenade, huts at the back of the sand, lifeguard towers, umbrellas and loungers
	while z < s + 60.0:
		var pp := Vector3(s + rng.randf_range(8.5, 11.5), 0.0, z + rng.randf_range(-2.0, 2.0))
		props.add("palm", Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * rng.randf_range(0.85, 1.2)), pp))
		props.collider(Transform3D(Basis(), pp + Vector3(0, 2.0, 0)), Vector3(0.5, 4.0, 0.5))
		z += rng.randf_range(11.0, 17.0)
	z = 10.0
	while z < s - 10.0:
		var hp := Vector3(s + rng.randf_range(16.0, 20.0), 0.0, z)
		hp.y = net.height_at(hp.x, hp.z)
		var hb := Basis(Vector3.UP, -PI * 0.5)
		props.add("beach_hut", Transform3D(hb, hp))
		props.collider(Transform3D(hb, hp + Vector3(0, 1.4, 0)), Vector3(3.0, 2.8, 2.6))
		z += rng.randf_range(34.0, 60.0)
	z = 30.0
	while z < s - 20.0:
		var lp := Vector3(s + rng.randf_range(54.0, 58.0), 0.0, z)
		lp.y = net.height_at(lp.x, lp.z)
		var lb := Basis(Vector3.UP, -PI * 0.5)
		props.add("lifeguard", Transform3D(lb, lp))
		props.collider(Transform3D(lb, lp + Vector3(0, 3.3, 0)), Vector3(2.4, 2.2, 2.0))
		for sx: float in [-1.1, 1.1]:
			for sz: float in [-1.1, 1.1]:
				props.collider(Transform3D(Basis(), lp + Vector3(sx, 1.1, sz)), Vector3(0.2, 2.2, 0.2))
		z += rng.randf_range(80.0, 110.0)
	for i: int in 70:
		var up := Vector3(s + rng.randf_range(22.0, 58.0), 0.0, rng.randf_range(-40.0, s + 40.0))
		up.y = net.height_at(up.x, up.z)
		props.add("umbrella", Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.12, 0.12)), up))
		for k: int in rng.randi_range(0, 2):
			var lo := up + Vector3(rng.randf_range(-1.6, 1.6), 0, rng.randf_range(-1.6, 1.6))
			lo.y = net.height_at(lo.x, lo.z)
			props.add("lounger", Transform3D(Basis(Vector3.UP, -PI * 0.5 + rng.randf_range(-0.4, 0.4)), lo))
	# beached boats and rock groynes (cover on the sand)
	for k2: int in 7:
		var bp := Vector3(s + rng.randf_range(36.0, 60.0), 0.0, rng.randf_range(20.0, s - 20.0))
		bp.y = net.height_at(bp.x, bp.z) - 0.35
		var yaw := rng.randf_range(-0.6, 0.6) + (PI * 0.5 if rng.randf() < 0.5 else -PI * 0.5)
		var bb := Basis(Vector3.UP, yaw) * Basis(Vector3(0, 0, 1), rng.randf_range(0.06, 0.14))
		var kind := "boat_speed" if k2 % 2 == 0 else "boat_fish"
		var m := PropKit.mesh(kind)
		if m != null:
			var mi := MeshInstance3D.new()
			mi.mesh = m
			mi.transform = Transform3D(bb, bp)
			city.root.add_child(mi)
			if k2 == 0:
				print("BEACHED boat y=%.2f ground=%.2f raw=%.2f" % [bp.y, net.height_at(bp.x, bp.z), float(city.raw_h(bp.x, bp.z))])
			props.collider(Transform3D(Basis(Vector3.UP, yaw), bp + Vector3(0, 0.8, 0)), Vector3(2.6, 1.6, 7.5 if kind == "boat_speed" else 9.5))
	var rock := Game.flat_mat(Color(0.4, 0.39, 0.37), 0.95)
	for gz: float in [s * 0.15, s * 0.5, s * 0.88]:
		for k3: int in 14:
			var rp := Vector3(s + 56.0 + k3 * 4.2 + rng.randf_range(-1.0, 1.0), 0.0, gz + rng.randf_range(-2.5, 2.5))
			rp.y = net.height_at(rp.x, rp.z)
			var rs := rng.randf_range(1.6, 3.2)
			props.add_box(rock, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.3, 0.3)) * Basis.from_scale(Vector3(rs, rs * 0.7, rs * 1.2)), rp + Vector3(0, rs * 0.2, 0)), 350.0)
			if k3 < 4:
				props.collider(Transform3D(Basis(), rp + Vector3(0, rs * 0.25, 0)), Vector3(rs, rs * 0.7, rs))
	# red team camp cover on the sand
	var crate := Game.flat_mat(Color(0.45, 0.22, 0.18), 0.7, 0.2)
	for i2: int in 14:
		var cp := Vector3(s + rng.randf_range(SPAWN_E.x - 4.0, SPAWN_E.y + 4.0), 0.0, rng.randf_range(20.0, s - 20.0))
		cp.y = net.height_at(cp.x, cp.z)
		var cyaw := rng.randf() * PI
		if rng.randf() < 0.35:
			city.box(cp + Vector3(0, 1.3, 0), Vector3(6.0, 2.6, 2.4), crate, true, cyaw)
		else:
			city.box(cp + Vector3(0, 0.6, 0), Vector3(1.2, 1.2, 1.2), Game.flat_mat(Color(0.3, 0.28, 0.24), 0.9), true, cyaw)


func _woods() -> void:
	var s: float = city.size
	var net: RoadNet = city.net
	var pines: Array = []
	var crowns: Array = []
	var trunks: Array = []
	var rocks: Array = []
	var tufts: Array = []
	var x := -7.0
	while x > -WOODS - EXTRA_W + 6.0:
		var step := 6.0 if x > -150.0 else 8.5
		var z := -80.0 + rng.randf() * step
		while z < s + 80.0:
			var px := x + rng.randf_range(-step * 0.45, step * 0.45)
			var pz := z + rng.randf_range(-step * 0.45, step * 0.45)
			z += step
			var camp := px < SPAWN_W.y + 4.0 and px > SPAWN_W.x - 4.0 and pz > 0.0 and pz < s
			if camp and rng.randf() > 0.06:
				continue
			if px > -14.0 and rng.randf() < 0.55:          # thinning out toward the city edge
				continue
			if net.road_excess(px, pz) < 3.5:
				continue
			var h := net.height_at(px, pz)
			var sc := rng.randf_range(0.8, 1.45)
			var yaw := Basis(Vector3.UP, rng.randf() * TAU)
			if rng.randf() < 0.62:
				pines.append(Transform3D(yaw.scaled(Vector3.ONE * sc), Vector3(px, h - 0.1, pz)))
			else:
				var th := rng.randf_range(3.0, 4.6) * sc
				trunks.append(Transform3D(yaw * Basis.from_scale(Vector3(0.36, th, 0.36) * sc), Vector3(px, h + th * 0.5, pz)))
				crowns.append(Transform3D(yaw * Basis.from_scale(Vector3(1.0, 0.8, 1.0) * sc * rng.randf_range(1.0, 1.5)), Vector3(px, h + th + 1.2 * sc, pz)))
			if px > -WOODS - 6.0 and pz > -2.0 and pz < s + 2.0:
				props.collider(Transform3D(Basis(), Vector3(px, h + 2.0, pz)), Vector3(0.5, 4.0, 0.5))
			if rng.randf() < 0.12:
				rocks.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(1.4, 0.8, 1.1) * rng.randf_range(0.6, 1.6)), Vector3(px + 2.0, h, pz + 1.0)))
			for k: int in 3:
				var tx := px + rng.randf_range(-2.5, 2.5)
				var tz := pz + rng.randf_range(-2.5, 2.5)
				if net.road_excess(tx, tz) > 1.5:
					tufts.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.3)), Vector3(tx, net.height_at(tx, tz), tz)))
		x -= step
	Foliage.scatter(city.root, Foliage.pine_mesh(false), Foliage.pine_mat(), pines, 300.0, true)
	var cm := SphereMesh.new()
	cm.radius = 2.2
	cm.height = 3.6
	cm.radial_segments = 10
	cm.rings = 5
	Foliage.scatter(city.root, cm, Foliage.canopy_mat(Color(0.24, 0.42, 0.2)), crowns, 300.0, true)
	var tm := CylinderMesh.new()
	tm.top_radius = 0.35
	tm.bottom_radius = 0.5
	tm.height = 1.0
	tm.radial_segments = 7
	tm.rings = 1
	Foliage.scatter(city.root, tm, Game.flat_mat(Color(0.3, 0.22, 0.15), 1.0), trunks, 300.0)
	var rm := SphereMesh.new()
	rm.radius = 1.0
	rm.height = 1.4
	rm.radial_segments = 7
	rm.rings = 4
	Foliage.scatter(city.root, rm, Game.flat_mat(Color(0.42, 0.41, 0.38), 0.95), rocks, 220.0)
	Foliage.scatter(city.root, Foliage.tuft_mesh(), Foliage.grass_mat(Color(0.34, 0.52, 0.22)), tufts, 70.0)
	# blue team camp in a clearing: tents, logs, fires, crates
	var crate := Game.flat_mat(Color(0.25, 0.32, 0.4), 0.7, 0.2)
	var z2 := 18.0
	while z2 < s - 18.0:
		var cx := rng.randf_range(SPAWN_W.x, SPAWN_W.y)
		var cp := Vector3(cx, 0.0, z2)
		if net.road_excess(cp.x, cp.z) > 4.0:
			cp.y = net.height_at(cp.x, cp.z)
			var r := rng.randf()
			var yaw2 := rng.randf() * TAU
			if r < 0.3:
				props.add("tent", Transform3D(Basis(Vector3.UP, yaw2), cp))
				props.collider(Transform3D(Basis(Vector3.UP, yaw2), cp + Vector3(0, 0.75, 0)), Vector3(3.2, 1.5, 2.4))
			elif r < 0.55:
				props.add("log", Transform3D(Basis(Vector3.UP, yaw2), cp))
				props.collider(Transform3D(Basis(Vector3.UP, yaw2), cp + Vector3(0, 0.32, 0)), Vector3(5.2, 0.64, 0.64))
			elif r < 0.65:
				props.add("campfire", Transform3D(Basis(), cp))
				city.lamp_lights.append([cp + Vector3(0, 1.0, 0), Color(1.0, 0.55, 0.2)])
			elif r < 0.85:
				city.box(cp + Vector3(0, 1.3, 0), Vector3(6.0, 2.6, 2.4), crate, true, yaw2)
			else:
				city.box(cp + Vector3(0, 0.6, 0), Vector3(1.2, 1.2, 1.2), Game.flat_mat(Color(0.25, 0.26, 0.24), 0.9), true, yaw2)
		z2 += rng.randf_range(12.0, 22.0)


## Invisible walls well past the play area so nobody wanders off forever (the countdown handles the rest).
func _bounds() -> void:
	var s: float = city.size
	var x0 := -WOODS - 50.0
	var x1 := s + BEACH + 70.0
	var z0 := -60.0
	var z1 := s + 60.0
	for b: Array in [[Vector3(x0, 20, s * 0.5), Vector3(1, 60, z1 - z0)], [Vector3(x1, 20, s * 0.5), Vector3(1, 60, z1 - z0)],
			[Vector3((x0 + x1) * 0.5, 20, z0), Vector3(x1 - x0, 60, 1)], [Vector3((x0 + x1) * 0.5, 20, z1), Vector3(x1 - x0, 60, 1)]]:
		props.collider(Transform3D(Basis(), b[0]), b[1])
