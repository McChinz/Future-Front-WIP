extends Node3D
## Dynamic weather: clear, overcast, rain, snow, windy and storms that drift from one to the next
## during a match. Drives the sky, sun, fog, a scrolling cloud layer, rain/snow/debris particles
## that follow the camera (and stop under cover), wet glossy streets, lightning with thunder,
## wind that bends trees and grass, and looping rain/wind audio.

enum { CLEAR, CLOUDY, RAIN, SNOW, WINDY, STORM }
const NAMES := ["CLEAR", "OVERCAST", "RAIN", "SNOW", "WINDY", "STORM"]
# per state: cloud cover, rain, snow, wind (0..1)
const STATE := [
	[0.08, 0.0, 0.0, 0.12],
	[0.8, 0.0, 0.0, 0.3],
	[0.92, 1.0, 0.0, 0.35],
	[0.85, 0.0, 1.0, 0.3],
	[0.45, 0.0, 0.0, 1.0],
	[1.0, 1.0, 0.0, 0.85],
]
const CLOUD_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform float cover = 0.3;
uniform vec4 col : source_color = vec4(1.0);
uniform vec4 dark : source_color = vec4(0.5, 0.5, 0.55, 1.0);
uniform vec2 scroll = vec2(0.0);
uniform float flash = 0.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) {
	float v = 0.0; float a = 0.5;
	for (int i = 0; i < 5; i++) { v += a * noise(p); p *= 2.03; a *= 0.5; }
	return v;
}
void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 p = wp.xz * 0.0022 + scroll;
	float n = fbm(p);
	float d = smoothstep(1.0 - cover - 0.12, 1.0 - cover + 0.25, n);
	float thick = smoothstep(0.4, 1.0, n + cover * 0.3);
	float edge = 1.0 - smoothstep(900.0, 1900.0, length(wp.xz - CAMERA_POSITION_WORLD.xz));
	ALBEDO = mix(col.rgb, dark.rgb, thick) + vec3(0.8, 0.85, 1.0) * flash * d;
	ALPHA = d * edge * clamp(0.35 + cover, 0.0, 0.97);
}
"""

var m: Node3D            # match
var env: Environment
var sun: DirectionalLight3D
var psm: ProceduralSkyMaterial
var city
var mountain := false
var day := false
var fixed := -1          # -1 dynamic, else a state index
var state := CLEAR
var next_t := 90.0
var cloud := 0.0
var rain := 0.0
var snow := 0.0
var wind := 0.1
var wet := 0.0
var wind_dir := Vector3(1, 0, 0.3).normalized()
var wind_yaw := 0.3
var visibility := 1.0
var covered := false
var _cover_t := 0.0
var _flash := 0.0
var _bolt_t := 12.0
var _thunder_at := -1.0
var _base: Dictionary = {}
var _rain_p: CPUParticles3D
var _snow_p: CPUParticles3D
var _debris_p: CPUParticles3D
var _rain_mat: StandardMaterial3D
var _snow_mat: StandardMaterial3D
var _clouds: MeshInstance3D
var _cloud_mat: ShaderMaterial
var _rain_snd: AudioStreamPlayer
var _wind_snd: AudioStreamPlayer
var _label: Label
var _rng := RandomNumberGenerator.new()
var _scroll := Vector2.ZERO


func setup(match_node: Node3D, e: Environment, s: DirectionalLight3D, sky: ProceduralSkyMaterial, is_mountain: bool, is_day: bool, mode: int) -> void:
	m = match_node
	env = e
	sun = s
	psm = sky
	city = m.city
	mountain = is_mountain
	day = is_day
	_rng.randomize()
	_base = {"sun": sun.light_energy, "fog": env.fog_density, "amb": env.ambient_light_energy, "top": psm.sky_top_color,
		"hor": psm.sky_horizon_color, "fogc": env.fog_light_color, "exp": env.tonemap_exposure, "glow": env.glow_intensity}
	wind_yaw = _rng.randf() * TAU
	if mode > 0:
		fixed = mode - 1
		state = _fit(fixed)
	else:
		state = _pick(-1)
	var st: Array = STATE[state]
	cloud = float(st[0])
	rain = float(st[1])
	snow = float(st[2])
	wind = float(st[3])
	wet = rain
	next_t = _rng.randf_range(70.0, 130.0)
	_build()
	_apply(0.0)


## Mountain is above the snow line: rain falls as snow there.
func _fit(s: int) -> int:
	if mountain and s == RAIN:
		return SNOW
	return s


func _pick(from: int) -> int:
	var w := [30.0, 22.0, 14.0, 9.0 if not mountain else 22.0, 12.0, 8.0]
	if from >= 0:
		w[from] *= 0.15
	var total := 0.0
	for x: float in w:
		total += x
	var r := _rng.randf() * total
	for i: int in w.size():
		r -= w[i]
		if r <= 0.0:
			return _fit(i)
	return CLEAR


func _build() -> void:
	# rain streaks
	_rain_p = CPUParticles3D.new()
	_rain_p.amount = 1100
	_rain_p.lifetime = 0.8
	_rain_p.local_coords = false
	_rain_p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_rain_p.emission_box_extents = Vector3(22, 1, 22)
	_rain_p.direction = Vector3(0, -1, 0)
	_rain_p.spread = 3.0
	_rain_p.initial_velocity_min = 24.0
	_rain_p.initial_velocity_max = 28.0
	_rain_p.gravity = Vector3.ZERO
	var rq := QuadMesh.new()
	rq.size = Vector2(0.018, 0.75)
	_rain_mat = StandardMaterial3D.new()
	_rain_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_rain_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_rain_mat.albedo_color = Color(0.75, 0.8, 0.9, 0.32)
	_rain_mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	_rain_mat.billboard_keep_scale = true
	_rain_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	rq.material = _rain_mat
	_rain_p.mesh = rq
	_rain_p.emitting = false
	add_child(_rain_p)
	# snowflakes
	_snow_p = CPUParticles3D.new()
	_snow_p.amount = 1300
	_snow_p.lifetime = 6.0
	_snow_p.preprocess = 6.0
	_snow_p.local_coords = false
	_snow_p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_snow_p.emission_box_extents = Vector3(26, 6, 26)
	_snow_p.direction = Vector3(0, -1, 0)
	_snow_p.spread = 25.0
	_snow_p.initial_velocity_min = 1.2
	_snow_p.initial_velocity_max = 2.4
	_snow_p.gravity = Vector3(0, -0.4, 0)
	_snow_p.angular_velocity_min = -90.0
	_snow_p.angular_velocity_max = 90.0
	_snow_p.scale_amount_min = 0.6
	_snow_p.scale_amount_max = 1.4
	var sq := QuadMesh.new()
	sq.size = Vector2(0.07, 0.07)
	_snow_mat = StandardMaterial3D.new()
	_snow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_snow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_snow_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_snow_mat.albedo_texture = _flake_tex()
	_snow_mat.albedo_color = Color(1, 1, 1, 0.9)
	sq.material = _snow_mat
	_snow_p.mesh = sq
	_snow_p.emitting = false
	add_child(_snow_p)
	# wind-blown debris: litter and leaves in the city, spindrift on the mountain
	_debris_p = CPUParticles3D.new()
	_debris_p.amount = 70 if not mountain else 220
	_debris_p.lifetime = 3.5
	_debris_p.local_coords = false
	_debris_p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_debris_p.emission_box_extents = Vector3(24, 1.5, 24)
	_debris_p.spread = 20.0
	_debris_p.initial_velocity_min = 6.0
	_debris_p.initial_velocity_max = 13.0
	_debris_p.gravity = Vector3(0, -0.6, 0)
	_debris_p.angular_velocity_min = -400.0
	_debris_p.angular_velocity_max = 400.0
	var dq := QuadMesh.new()
	dq.size = Vector2(0.12, 0.09) if not mountain else Vector2(0.6, 0.05)
	var dm := StandardMaterial3D.new()
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.cull_mode = BaseMaterial3D.CULL_DISABLED
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED if not mountain else BaseMaterial3D.BILLBOARD_FIXED_Y
	if mountain:
		dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		dm.albedo_color = Color(0.95, 0.97, 1.0, 0.35)
	else:
		dm.albedo_color = Color(0.55, 0.45, 0.3, 0.9)
	dq.material = dm
	_debris_p.mesh = dq
	_debris_p.emitting = false
	add_child(_debris_p)
	# cloud deck
	var pm := PlaneMesh.new()
	pm.size = Vector2(4200, 4200)
	_cloud_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = CLOUD_SHADER
	_cloud_mat.shader = sh
	_clouds = MeshInstance3D.new()
	_clouds.mesh = pm
	_clouds.material_override = _cloud_mat
	_clouds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_clouds.extra_cull_margin = 4000.0
	add_child(_clouds)
	# audio
	_rain_snd = _loop("rain_loop")
	_wind_snd = _loop("wind_loop")
	# HUD readout
	var cl := CanvasLayer.new()
	cl.layer = 5
	add_child(cl)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 18)
	_label.add_theme_color_override("font_color", Color(0.75, 0.9, 1.0, 0.85))
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_label.add_theme_constant_override("outline_size", 4)
	_label.anchor_left = 0.5
	_label.anchor_right = 0.5
	_label.offset_left = -200
	_label.offset_right = 200
	_label.offset_top = 62
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cl.add_child(_label)


func _loop(sname: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.volume_db = -60.0
	add_child(p)
	if Game.sounds.has(sname):
		p.stream = Game.sounds[sname]
		p.play()
	return p


static func _flake_tex() -> ImageTexture:
	var n := 32
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y: int in n:
		for x: int in n:
			var d := Vector2(x + 0.5 - n * 0.5, y + 0.5 - n * 0.5).length() / (n * 0.5)
			img.set_pixel(x, y, Color(1, 1, 1, pow(clampf(1.0 - d, 0.0, 1.0), 1.5)))
	return ImageTexture.create_from_image(img)


func _process(dt: float) -> void:
	if m == null:
		return
	# drift between states
	if fixed < 0:
		next_t -= dt
		if next_t <= 0.0:
			state = _pick(state)
			next_t = _rng.randf_range(75.0, 150.0)
	var st: Array = STATE[state]
	var k := clampf(dt / 18.0, 0.0, 1.0)      # ~20 s transitions
	cloud = lerpf(cloud, float(st[0]), k)
	rain = move_toward(rain, float(st[1]), dt / 14.0)
	snow = move_toward(snow, float(st[2]), dt / 16.0)
	wind = lerpf(wind, float(st[3]), k)
	if state == STORM and mountain:
		rain = move_toward(rain, 0.0, dt)
		snow = move_toward(snow, 1.0, dt / 16.0)
	wet = move_toward(wet, 1.0 if rain > 0.3 else 0.0, dt / (12.0 if rain > 0.3 else 60.0))
	wind_yaw += sin(Time.get_ticks_msec() * 0.00007) * dt * 0.05
	wind_dir = Vector3(cos(wind_yaw), 0, sin(wind_yaw))
	_scroll += Vector2(wind_dir.x, wind_dir.z) * (0.004 + wind * 0.02) * dt
	# lightning in storms
	_flash = maxf(0.0, _flash - dt * 4.0)
	if state == STORM and cloud > 0.8:
		_bolt_t -= dt
		if _bolt_t <= 0.0:
			_bolt_t = _rng.randf_range(7.0, 18.0)
			_flash = 1.0
			_thunder_at = _rng.randf_range(0.4, 2.5)
	if _thunder_at >= 0.0:
		_thunder_at -= dt
		if _thunder_at < 0.0:
			Game.sfx("thunder", -4.0 + _rng.randf_range(-3.0, 2.0), _rng.randf_range(0.85, 1.1))
		elif _thunder_at < 1.9 and _thunder_at > 1.85:
			_flash = maxf(_flash, 0.6)   # double flicker
	_apply(dt)


func _apply(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var cp := cam.global_position if cam != null else Vector3.ZERO
	# under cover? (tunnels, the hub, skybridges, awnings) - checked a few times a second
	_cover_t -= dt
	if _cover_t <= 0.0 and cam != null:
		_cover_t = 0.25
		var q := PhysicsRayQueryParameters3D.create(cp + Vector3(0, 0.3, 0), cp + Vector3(0, 45.0, 0))
		q.collision_mask = 1
		covered = not get_world_3d().direct_space_state.intersect_ray(q).is_empty()
	var cl := cloud
	# sun, sky, fog, ambient
	var lit := 1.0 - (0.7 if day else 0.45) * cl
	sun.light_energy = float(_base["sun"]) * lit + _flash * 2.5
	var grey := Color(0.5, 0.53, 0.57) if day else Color(0.06, 0.06, 0.08)
	var storm_dark := Color(0.28, 0.3, 0.33) if day else Color(0.03, 0.03, 0.04)
	var g2 := grey.lerp(storm_dark, clampf(rain + snow * 0.5, 0.0, 1.0) * cl)
	psm.sky_top_color = (_base["top"] as Color).lerp(g2, cl * 0.85).lerp(Color(0.7, 0.75, 0.9), _flash * 0.6)
	psm.sky_horizon_color = (_base["hor"] as Color).lerp(g2.lightened(0.15), cl * 0.75)
	psm.ground_horizon_color = psm.sky_horizon_color
	env.fog_density = float(_base["fog"]) * (1.0 + cl * 0.6 + rain * 1.6 + snow * 2.6 + (wind * snow) * 1.5)
	env.fog_light_color = (_base["fogc"] as Color).lerp(g2.lightened(0.2), cl * 0.6)
	env.ambient_light_energy = float(_base["amb"]) * (1.0 - 0.2 * cl) + _flash * 1.5
	env.glow_intensity = float(_base["glow"]) * (1.0 + rain * 0.25 * (0.0 if day else 1.0))
	visibility = clampf(1.0 - rain * 0.2 - snow * 0.3 - wind * snow * 0.15, 0.4, 1.0)
	# clouds
	_clouds.global_position = Vector3(cp.x, 230.0, cp.z)
	_cloud_mat.set_shader_parameter("cover", cl)
	_cloud_mat.set_shader_parameter("scroll", _scroll)
	_cloud_mat.set_shader_parameter("flash", _flash)
	_cloud_mat.set_shader_parameter("col", Color(0.92, 0.93, 0.95) if day else Color(0.09, 0.08, 0.13))
	_cloud_mat.set_shader_parameter("dark", Color(0.42, 0.44, 0.48) if day else Color(0.03, 0.03, 0.05))
	# precipitation follows the camera, offset upwind so it drifts across view
	var up := wind_dir * wind * 6.0
	var show_rain := rain > 0.05 and not covered
	var show_snow := snow > 0.05 and not covered
	_rain_p.global_position = cp + Vector3(0, 13.0, 0) - up
	_rain_p.direction = (Vector3(0, -1, 0) + wind_dir * wind * 0.45).normalized()
	_rain_p.emitting = show_rain
	_rain_mat.albedo_color.a = 0.32 * rain
	_snow_p.global_position = cp + Vector3(0, 7.0, 0) - wind_dir * wind * 14.0
	_snow_p.gravity = Vector3(0, -0.4, 0) + wind_dir * wind * 5.0
	_snow_p.emitting = show_snow
	_snow_mat.albedo_color.a = 0.9 * snow
	_debris_p.global_position = cp + Vector3(0, 1.2, 0) - wind_dir * 16.0
	_debris_p.direction = (wind_dir + Vector3(0, 0.15, 0)).normalized()
	_debris_p.emitting = wind > 0.6 and not covered and (not mountain or snow > 0.2 or wind > 0.8)
	# wind on plants
	Foliage.set_wind(wind_dir, wind)
	# wet streets
	if city != null and "wet_mats" in city:
		for e: Array in city.wet_mats:
			if e[0] is ShaderMaterial:
				(e[0] as ShaderMaterial).set_shader_parameter("wet", wet)
				continue
			var mat: StandardMaterial3D = e[0]
			mat.roughness = lerpf(float(e[1]), float(e[3]) if e.size() > 3 else 0.06, wet * 0.85)   # open ground stays matt-ish
			mat.albedo_color = (e[2] as Color).darkened(0.35 * wet)
	# audio (muffled under cover)
	var muff := 0.25 if covered else 1.0
	_rain_snd.volume_db = linear_to_db(maxf(rain * 0.9 * muff, 0.0001))
	_wind_snd.volume_db = linear_to_db(maxf(clampf((wind - 0.15) * 0.9 + snow * wind * 0.4, 0.0, 1.0) * muff, 0.0001))
	var kmh := int(round(5.0 + wind * 55.0))
	_label.text = "%s   |   WIND %d km/h" % [NAMES[state] if not (state == STORM and mountain) else "BLIZZARD", kmh]
