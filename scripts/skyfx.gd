extends Node3D
## Ambient battle in the sky: helicopters sweeping searchlights, jet fly-bys, explosions and smoke
## columns on the horizon and anti-air tracer fire. Purely visual, no collision.

var match_ref = null
const BEAM_CODE := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
void fragment() {
	ALBEDO = vec3(0.55, 0.6, 0.65) * UV.y * 0.22;
}
"""
var rng := RandomNumberGenerator.new()
var heli_t := 4.0
var jet_t := 18.0
var boom_t := 3.0
var aa_t := 8.0
var movers: Array = []   # {node, vel, life, rotor, kind, blink}
var timed: Array = []    # {node, life}
var centre := Vector3.ZERO
var radius := 300.0
var night := true
var _smoke_mat: StandardMaterial3D
var _fire_mat: StandardMaterial3D
var _tracer_mat: StandardMaterial3D


func _ready() -> void:
	rng.randomize()
	var s: float = match_ref.city.size
	centre = Vector3(s * 0.5, 0, s * 0.5)
	radius = s * 0.5 + 220.0
	night = not bool(match_ref.is_day)
	_smoke_mat = _particle_mat(false)
	_fire_mat = _particle_mat(true)
	_tracer_mat = StandardMaterial3D.new()
	_tracer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tracer_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_tracer_mat.vertex_color_use_as_albedo = true
	_tracer_mat.albedo_color = Color(1.0, 0.75, 0.35)
	# a couple of permanent smoke columns far away so the horizon always shows the war
	for i: int in 3:
		var a := rng.randf() * TAU
		_smoke_column(centre + Vector3(cos(a), 0, sin(a)) * (radius + rng.randf_range(20.0, 120.0)), 9999.0, 1.6)


func _particle_mat(fire: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _soft_dot()
	if fire:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m


static var _dot: ImageTexture = null


static func _soft_dot() -> ImageTexture:
	if _dot == null:
		var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y: int in 64:
			for x: int in 64:
				var d := Vector2(x - 31.5, y - 31.5).length() / 31.5
				var a := clampf(1.0 - d, 0.0, 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, a * a))
		_dot = ImageTexture.create_from_image(img)
	return _dot


func _process(dt: float) -> void:
	heli_t -= dt
	jet_t -= dt
	boom_t -= dt
	aa_t -= dt
	if heli_t <= 0.0:
		heli_t = rng.randf_range(14.0, 30.0)
		_spawn_heli()
	if jet_t <= 0.0:
		jet_t = rng.randf_range(25.0, 50.0)
		_spawn_jets()
	if boom_t <= 0.0:
		boom_t = rng.randf_range(5.0, 12.0)
		var a := rng.randf() * TAU
		_explosion(centre + Vector3(cos(a), 0, sin(a)) * (radius + rng.randf_range(0.0, 140.0)))
	if aa_t <= 0.0 and night:
		aa_t = rng.randf_range(6.0, 14.0)
		_aa_burst()
	for i: int in range(movers.size() - 1, -1, -1):
		var mv: Dictionary = movers[i]
		var n: Node3D = mv["node"]
		mv["life"] = float(mv["life"]) - dt
		n.global_position += (mv["vel"] as Vector3) * dt
		if mv.has("rotor"):
			(mv["rotor"] as Node3D).rotate_y(dt * 28.0)
			(mv["tail"] as Node3D).rotate_x(dt * 40.0)
			var bl: Node3D = mv["blink"]
			bl.visible = fmod(Time.get_ticks_msec() * 0.001, 1.0) < 0.15
		if float(mv["life"]) <= 0.0:
			n.queue_free()
			movers.remove_at(i)
	for j: int in range(timed.size() - 1, -1, -1):
		var t: Dictionary = timed[j]
		t["life"] = float(t["life"]) - dt
		if t.has("light"):
			var l: OmniLight3D = t["light"]
			l.light_energy = maxf(0.0, l.light_energy - dt * 40.0)
		if t.has("ball"):
			var b: MeshInstance3D = t["ball"]
			b.scale *= 1.0 + dt * 1.6
			var bm := b.material_override as StandardMaterial3D
			bm.albedo_color.a = maxf(0.0, bm.albedo_color.a - dt * 0.9)
		if float(t["life"]) <= 0.0:
			(t["node"] as Node).queue_free()
			timed.remove_at(j)


# ------------------------------------------------------------------ helicopters
func _box(parent: Node3D, pos: Vector3, size: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _spawn_heli() -> void:
	var root := Node3D.new()
	add_child(root)
	var body := Game.flat_mat(Color(0.12, 0.13, 0.15), 0.5, 0.5)
	var glass := Game.flat_mat(Color(0.05, 0.08, 0.12), 0.1, 0.8)
	var fus := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 1.3
	cap.height = 6.2
	fus.mesh = cap
	fus.material_override = body
	fus.rotation.x = PI * 0.5
	root.add_child(fus)
	_box(root, Vector3(0, 0.3, -2.2), Vector3(1.8, 1.2, 1.6), glass)
	_box(root, Vector3(0, 0.4, 5.0), Vector3(0.45, 0.5, 5.5), body)            # tail boom
	_box(root, Vector3(0, 1.3, 7.4), Vector3(0.2, 2.0, 1.0), body)             # fin
	for sx: float in [-1.0, 1.0]:
		_box(root, Vector3(sx * 1.6, -0.2, 0.4), Vector3(0.6, 0.5, 2.6), body)  # stub wings / rocket pods
		_box(root, Vector3(sx * 0.9, -1.7, 0.0), Vector3(0.1, 0.1, 4.0), body)  # skids
	var rotor := Node3D.new()
	rotor.position = Vector3(0, 1.7, 0)
	root.add_child(rotor)
	var bm2 := Game.flat_mat(Color(0.05, 0.05, 0.06), 0.6)
	_box(rotor, Vector3.ZERO, Vector3(13.0, 0.06, 0.45), bm2)
	_box(rotor, Vector3.ZERO, Vector3(0.45, 0.06, 13.0), bm2)
	var tail := Node3D.new()
	tail.position = Vector3(0.35, 1.2, 7.6)
	root.add_child(tail)
	_box(tail, Vector3.ZERO, Vector3(0.05, 2.6, 0.25), bm2)
	var blink := Node3D.new()
	root.add_child(blink)
	_box(blink, Vector3(-2.0, -0.1, 0.4), Vector3(0.25, 0.25, 0.25), Game.glow_mat(Color(1, 0.1, 0.1), 6.0))
	_box(blink, Vector3(2.0, -0.1, 0.4), Vector3(0.25, 0.25, 0.25), Game.glow_mat(Color(0.1, 1, 0.3), 6.0))
	_box(root, Vector3(0, -1.2, -2.6), Vector3(0.5, 0.3, 0.5), Game.glow_mat(Color(1, 0.95, 0.8), 4.0))
	if night:
		var spot := SpotLight3D.new()
		spot.light_energy = 14.0
		spot.spot_range = 140.0
		spot.spot_angle = 9.0
		spot.light_color = Color(0.95, 0.97, 1.0)
		spot.position = Vector3(0, -1.3, -2.6)
		spot.rotation_degrees = Vector3(-62, 0, 0)
		root.add_child(spot)
		var beam := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.3
		cm.bottom_radius = 11.0
		cm.height = 70.0
		cm.cap_top = false
		cm.cap_bottom = false
		beam.mesh = cm
		var shm := ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = BEAM_CODE
		shm.shader = sh
		beam.material_override = shm
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spot.add_child(beam)
		beam.rotation_degrees = Vector3(90, 0, 0)
		beam.position = Vector3(0, 0, -35.0)
	# fly a line across the map
	var a := rng.randf() * TAU
	var start := centre + Vector3(cos(a), 0, sin(a)) * (radius - 60.0)
	var end := centre - Vector3(cos(a), 0, sin(a)) * (radius - 60.0) + Vector3(rng.randf_range(-80, 80), 0, rng.randf_range(-80, 80))
	var alt := rng.randf_range(48.0, 75.0)
	start.y = alt
	end.y = alt + rng.randf_range(-8, 8)
	root.global_position = start
	root.look_at(end, Vector3.UP)
	root.rotate_object_local(Vector3.RIGHT, -0.12)    # nose down in forward flight
	var speed := rng.randf_range(24.0, 34.0)
	movers.append({"node": root, "vel": (end - start).normalized() * speed, "life": start.distance_to(end) / speed,
		"rotor": rotor, "tail": tail, "blink": blink})


func _spawn_jets() -> void:
	var a := rng.randf() * TAU
	var dir := Vector3(cos(a), 0, sin(a))
	var side := Vector3(-dir.z, 0, dir.x)
	var body := Game.flat_mat(Color(0.18, 0.19, 0.22), 0.4, 0.6)
	var alt := rng.randf_range(95.0, 130.0)
	for k: int in rng.randi_range(1, 2):
		var root := Node3D.new()
		add_child(root)
		_box(root, Vector3.ZERO, Vector3(1.2, 1.0, 12.0), body)
		_box(root, Vector3(0, 0, 1.0), Vector3(9.0, 0.2, 4.0), body)
		_box(root, Vector3(0, 1.4, 4.6), Vector3(0.2, 2.4, 2.0), body)
		_box(root, Vector3(0, 0, 6.2), Vector3(0.9, 0.7, 0.4), Game.glow_mat(Color(1.0, 0.55, 0.2), 8.0))   # afterburner
		var start := centre - dir * (radius + 80.0) + side * (k * 22.0 + rng.randf_range(-60, 60)) + Vector3(0, alt + k * 6.0, 0)
		var end := start + dir * (radius * 2.0 + 160.0)
		root.global_position = start
		root.look_at(end, Vector3.UP)
		movers.append({"node": root, "vel": dir * 140.0, "life": (radius * 2.0 + 160.0) / 140.0})
		# contrail
		var trail := CPUParticles3D.new()
		trail.amount = 90
		trail.lifetime = 3.0
		trail.local_coords = false
		trail.mesh = _quad(3.0, _smoke_mat)
		trail.gravity = Vector3.ZERO
		trail.initial_velocity_min = 0.0
		trail.initial_velocity_max = 1.0
		trail.scale_amount_min = 0.6
		trail.scale_amount_max = 1.2
		trail.color_ramp = _ramp(Color(1, 1, 1, 0.5) if not night else Color(1.0, 0.7, 0.4, 0.6), Color(0.7, 0.7, 0.75, 0.0))
		trail.position = Vector3(0, 0, 6.6)
		root.add_child(trail)


# ------------------------------------------------------------------ explosions, smoke, tracers
func _quad(sz: float, m: Material) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(sz, sz)
	q.material = m
	return q


func _ramp(c0: Color, c1: Color) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, c0)
	g.set_color(1, c1)
	return g


func _explosion(p: Vector3) -> void:
	var root := Node3D.new()
	add_child(root)
	root.global_position = p
	var big := rng.randf() < 0.35
	var light := OmniLight3D.new()
	light.omni_range = 260.0 if big else 160.0
	light.light_energy = 20.0 if night else 6.0
	light.light_color = Color(1.0, 0.6, 0.25)
	light.position = Vector3(0, 25, 0)
	root.add_child(light)
	var ball := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 9.0 if big else 6.0
	sm.height = sm.radius * 2.0
	sm.radial_segments = 16
	sm.rings = 8
	ball.mesh = sm
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bmat.albedo_color = Color(1.0, 0.55, 0.15, 1.0)
	ball.material_override = bmat
	ball.position = Vector3(0, sm.radius, 0)
	root.add_child(ball)
	var fire := CPUParticles3D.new()
	fire.one_shot = true
	fire.explosiveness = 0.95
	fire.amount = 60
	fire.lifetime = 1.6
	fire.mesh = _quad(8.0 if big else 5.0, _fire_mat)
	fire.direction = Vector3.UP
	fire.spread = 80.0
	fire.initial_velocity_min = 10.0
	fire.initial_velocity_max = 30.0
	fire.gravity = Vector3(0, -6, 0)
	fire.scale_amount_min = 0.6
	fire.scale_amount_max = 1.6
	fire.color_ramp = _ramp(Color(1.0, 0.8, 0.4, 1.0), Color(0.8, 0.15, 0.05, 0.0))
	fire.position = Vector3(0, 6, 0)
	root.add_child(fire)
	fire.emitting = true
	timed.append({"node": root, "life": 3.5, "light": light, "ball": ball})
	if big or rng.randf() < 0.5:
		_smoke_column(p, 26.0, 1.0 if not big else 1.5)


func _smoke_column(p: Vector3, life: float, scale_k: float) -> void:
	var sm := CPUParticles3D.new()
	sm.amount = 40
	sm.lifetime = 12.0
	sm.mesh = _quad(22.0 * scale_k, _smoke_mat)
	sm.direction = Vector3.UP
	sm.spread = 12.0
	sm.initial_velocity_min = 5.0
	sm.initial_velocity_max = 9.0
	sm.gravity = Vector3(2.0, 0.6, 0.0)
	sm.scale_amount_min = 0.7
	sm.scale_amount_max = 1.8
	var col := Color(0.16, 0.15, 0.16, 0.75) if not night else Color(0.10, 0.08, 0.10, 0.8)
	sm.color_ramp = _ramp(col, Color(col.r, col.g, col.b, 0.0))
	sm.preprocess = 10.0
	add_child(sm)
	sm.global_position = p + Vector3(0, 6, 0)
	if life < 9000.0:
		timed.append({"node": sm, "life": life})
	# glowing fire base under the column at night
	if night:
		var glow := OmniLight3D.new()
		glow.omni_range = 60.0
		glow.light_energy = 3.0
		glow.light_color = Color(1.0, 0.45, 0.15)
		sm.add_child(glow)


func _aa_burst() -> void:
	var a := rng.randf() * TAU
	var p := centre + Vector3(cos(a), 0, sin(a)) * (radius + rng.randf_range(0, 80))
	var t := CPUParticles3D.new()
	t.amount = 70
	t.lifetime = 2.6
	t.mesh = _quad(1.4, _tracer_mat)
	t.direction = (centre - p).normalized() * 0.4 + Vector3.UP
	t.spread = 6.0
	t.initial_velocity_min = 150.0
	t.initial_velocity_max = 170.0
	t.gravity = Vector3(0, -4, 0)
	t.color_ramp = _ramp(Color(1.0, 0.85, 0.4), Color(1.0, 0.4, 0.2))
	t.one_shot = false
	add_child(t)
	t.global_position = p
	timed.append({"node": t, "life": 3.5})
