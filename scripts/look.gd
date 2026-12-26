class_name Look
extends RefCounted
## Shared look-development pieces: the textured terrain shader and the sky shader.

const TERRAIN := """
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
uniform sampler2D pav_t : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pav_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grs_t : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grs_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D drt_t : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D drt_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float bright = 1.0;
uniform float wet = 0.0;
uniform float grass_bias = 0.0;
uniform vec3 grass_tint = vec3(1.0);
varying vec3 wpos;
varying vec3 wnrm;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	TANGENT = normalize(cross(NORMAL, vec3(0.0, 0.0, 1.0)));
	BINORMAL = normalize(cross(TANGENT, NORMAL));
}

void fragment() {
	vec2 uv = wpos.xz;
	float macro = vnoise(uv * 0.035) * 0.6 + vnoise(uv * 0.13) * 0.4;
	// vertex colour says what the ground is: grey = paved flats, green = grassy banks
	float g = clamp((COLOR.g - max(COLOR.r, COLOR.b)) * 9.0, 0.0, 1.0);
	g = max(g, grass_bias);
	float steep = clamp((1.0 - wnrm.y) * 2.6 - 0.25, 0.0, 1.0);
	float dirt = clamp(steep * 0.9 + (macro - 0.6) * 2.2, 0.0, 1.0) * g;
	vec3 pav = texture(pav_t, uv / 8.0).rgb * (0.86 + 0.28 * macro);
	vec3 grs = texture(grs_t, uv / 5.0).rgb * (0.8 + 0.4 * texture(grs_t, uv / 41.0).g) * grass_tint;
	vec3 drt = texture(drt_t, uv / 6.0).rgb;
	vec3 col = mix(mix(pav, grs, g), drt, dirt);
	ALBEDO = col * bright * (1.0 - 0.32 * wet);
	vec3 nm = mix(mix(texture(pav_n, uv / 8.0).rgb, texture(grs_n, uv / 5.0).rgb, g), texture(drt_n, uv / 6.0).rgb, dirt);
	NORMAL_MAP = nm;
	NORMAL_MAP_DEPTH = 0.7;
	ROUGHNESS = mix(0.93, mix(0.3, 0.62, g), wet);
	SPECULAR = 0.4;
}
"""

const SKY := """
shader_type sky;
uniform vec3 top_col = vec3(0.22, 0.42, 0.78);
uniform vec3 hor_col = vec3(0.68, 0.74, 0.82);
uniform vec3 ground_col = vec3(0.3, 0.3, 0.32);
uniform float night = 0.0;
uniform float energy = 1.0;
uniform float cirrus = 0.5;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) { float a = 0.5, s = 0.0; for (int i = 0; i < 4; i++) { s += a * vnoise(p); p *= 2.03; a *= 0.5; } return s; }

void sky() {
	vec3 d = EYEDIR;
	float up = clamp(d.y, -1.0, 1.0);
	// gradient with a soft bright haze band right at the horizon
	vec3 c = mix(hor_col, top_col, pow(clamp(up, 0.0, 1.0), 0.55));
	c += hor_col * 0.18 * exp(-abs(up) * 18.0);
	if (up < 0.0) c = mix(hor_col, ground_col, clamp(-up * 6.0, 0.0, 1.0));
	// sun: a hard disc, a tight glow and a wide warm bloom
	float sd = dot(d, normalize(LIGHT0_DIRECTION));
	if (LIGHT0_ENABLED) {
		// energy is clamped: renderers disagree on its units, and the wide glow would wash out the whole sky
		vec3 lc = LIGHT0_COLOR * clamp(LIGHT0_ENERGY, 0.0, 1.6);
		c += lc * (smoothstep(0.9994, 0.9997, sd) * mix(12.0, 1.6, night) + pow(max(sd, 0.0), 220.0) * mix(1.0, 0.25, night)
			+ pow(max(sd, 0.0), 12.0) * mix(0.14, 0.015, night));
	}
	// high thin cirrus streaks, stretched along one direction
	if (up > 0.02) {
		vec2 p = d.xz / (up + 0.12);
		float cl = fbm(p * vec2(0.9, 3.2) + vec2(TIME * 0.004, 0.0));
		cl = smoothstep(0.55, 0.85, cl) * cirrus * smoothstep(0.02, 0.25, up);
		vec3 cc = mix(vec3(1.0), hor_col * 1.2, 0.35) * (1.0 - night * 0.85);
		c = mix(c, cc, cl * 0.55);
	}
	// stars at night, fading out toward the light-polluted horizon
	if (night > 0.0 && up > 0.0) {
		vec2 sp = d.xz / (up + 0.35) * 260.0;
		vec2 cell = floor(sp);
		float h = hash(cell);
		float star = step(0.9965, h) * smoothstep(0.45, 0.0, length(fract(sp) - 0.5));
		star *= 0.6 + 0.4 * sin(TIME * (2.0 + h * 5.0) + h * 40.0);
		c += vec3(0.9, 0.95, 1.0) * star * night * smoothstep(0.05, 0.45, up) * 1.6;
	}
	COLOR = c * energy;
}
"""

static var _terrain_shader: Shader
static var _sky_shader: Shader


static func terrain_material(grass_bias: float = 0.0, tint: Color = Color.WHITE) -> ShaderMaterial:
	if _terrain_shader == null:
		_terrain_shader = Shader.new()
		_terrain_shader.code = TERRAIN
	var m := ShaderMaterial.new()
	m.shader = _terrain_shader
	for pair: Array in [["pav", "ground_paving"], ["grs", "ground_grass"], ["drt", "ground_dirt"]]:
		if Game.textures.has(pair[1]):
			m.set_shader_parameter(str(pair[0]) + "_t", Game.textures[pair[1]])
		if Game.textures.has(str(pair[1]) + "_n"):
			m.set_shader_parameter(str(pair[0]) + "_n", Game.textures[str(pair[1]) + "_n"])
	m.set_shader_parameter("bright", 1.12 if Game.is_day else 0.8)
	m.set_shader_parameter("grass_bias", grass_bias)
	m.set_shader_parameter("grass_tint", Vector3(tint.r, tint.g, tint.b))
	return m


static func sky_material(night: bool) -> ShaderMaterial:
	if _sky_shader == null:
		_sky_shader = Shader.new()
		_sky_shader.code = SKY
	var m := ShaderMaterial.new()
	m.shader = _sky_shader
	m.set_shader_parameter("night", 1.0 if night else 0.0)
	return m


## Copies the procedural sky's colours (which the weather animates) into the shader sky each frame.
static func sync_sky(sm: ShaderMaterial, psm: ProceduralSkyMaterial, cloud: float) -> void:
	if sm == null or psm == null:
		return
	sm.set_shader_parameter("top_col", Vector3(psm.sky_top_color.r, psm.sky_top_color.g, psm.sky_top_color.b))
	sm.set_shader_parameter("hor_col", Vector3(psm.sky_horizon_color.r, psm.sky_horizon_color.g, psm.sky_horizon_color.b))
	sm.set_shader_parameter("ground_col", Vector3(psm.ground_bottom_color.r, psm.ground_bottom_color.g, psm.ground_bottom_color.b))
	sm.set_shader_parameter("cirrus", clampf(0.6 - cloud * 0.6, 0.0, 0.6))
