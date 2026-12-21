class_name GunModel
extends RefCounted
## Builds realistic gun models (imported .glb) with the selected attachments, plus first-person arms.

const BARREL_KEYS := {"stockbarrel": "std", "longbarrel": "long", "shortbarrel": "short", "heavybarrel": "heavy",
	"fluted": "fluted", "matchbarrel": "match"}
const MAG_KEYS := {"stdmag": "mag_std", "lightmag": "mag_std", "extmag": "mag_ext", "fastmag": "mag_fast", "drum": "mag_drum", "quad": "mag_quad"}
const STOCK_KEYS := {"stdstock": "stock_std", "lightstock": "stock_light", "heavystock": "stock_heavy", "precision": "stock_heavy",
	"tactical": "stock_std", "nostock": ""}
const MUZZLE_LEN := {"comp": 0.052, "suppressor": 0.185, "suppressor_pistol": 0.13, "brake": 0.066, "choke": 0.045,
	"flashhider": 0.05, "linear": 0.06, "duckbill": 0.07, "tacbrake": 0.07, "osprey": 0.17, "heavysup": 0.24}
const SIDE_MOUNT := ["laser", "light"]
const SURFACE := {
	"steel": [Color(0.21, 0.21, 0.22), 0.9, 0.3, "gun_metal_n"],
	"polymer": [Color(0.15, 0.15, 0.155), 0.0, 0.6, "polymer_n"],
	"rubber": [Color(0.085, 0.085, 0.085), 0.0, 0.9, "polymer_n"],
	"wood": [Color(0.55, 0.32, 0.17), 0.0, 0.55, ""],
	"plum": [Color(0.40, 0.19, 0.14), 0.0, 0.62, "polymer_n"],
}
static var _surface_cache: Dictionary = {}
static var _reticle_tex: Dictionary = {}
# dot-sight reticles: [style, z offset from the optic mount (inside the front glass)]
const RETICLES := {"reddot": ["dot", -0.012, Color(1.0, 0.15, 0.55)], "rmr": ["tri", -0.011, Color(0.2, 1.0, 0.6)],
	"mro": ["circledot", -0.024, Color(1.0, 0.65, 0.1)], "holo": ["holo", -0.028, Color(0.25, 0.9, 1.0)],
	"kobra": ["kobra", -0.012, Color(0.5, 1.0, 0.2)]}
const SCOPE_STYLE := {"acog": 1, "lpvo": 2, "scope4": 0, "scope8": 3, "scope12": 4, "prism": 5}
const EYEPIECE_R := {"acog": 0.0115, "prism": 0.0118, "lpvo": 0.0160, "scope4": 0.0160, "scope8": 0.0160, "scope12": 0.0160}
const DEFAULT_DEV_LEN := {"m4": 0.055, "scarh": 0.055, "m14": 0.055, "ak74": 0.085, "rpk": 0.085, "l115": 0.075, "mp5": 0.025}
const OPTIC_REAR := {"reddot": 0.022, "holo": 0.05, "acog": 0.078, "scope4": 0.137, "scope8": 0.164, "rmr": 0.02,
	"kobra": 0.04, "mro": 0.024, "prism": 0.042, "lpvo": 0.122, "scope12": 0.19}

# viewmodel/world guns are built a little chunkier than real life so they read well on a handheld
# screen (depth kept the same so length and ADS eye relief don't change)
const BULK := Vector3(1.2, 1.16, 1.0)
# clear window of each dot sight relative to its mount: [shape (0 round, 1 rect), rear z, rear size, front z, front size]
const APERTURE := {"reddot": [0, 0.022, Vector2(0.0104, 0.0104), -0.030, Vector2(0.0114, 0.0114)],
	"mro": [0, 0.024, Vector2(0.0146, 0.0146), -0.034, Vector2(0.0168, 0.0168)],
	"holo": [1, 0.010, Vector2(0.0128, 0.0142), -0.034, Vector2(0.0128, 0.0142)],
	"rmr": [1, -0.004, Vector2(0.0092, 0.0082), -0.016, Vector2(0.0092, 0.0082)],
	"kobra": [1, -0.006, Vector2(0.0132, 0.0165), -0.018, Vector2(0.0132, 0.0165)]}
const RETICLE_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_test_disabled, cull_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec4 col : source_color = vec4(1.0);
uniform int shape = 0;
uniform float z_rear = 0.03;
uniform vec2 rear_ext = vec2(0.01);
uniform float z_front = -0.03;
uniform vec2 front_ext = vec2(0.01);
varying vec3 lp;
varying vec3 lcam;
void vertex() {
	lp = VERTEX;
	lcam = (inverse(MODEL_MATRIX) * vec4(INV_VIEW_MATRIX[3].xyz, 1.0)).xyz;
}
float inside(vec2 p, vec2 e) {
	// 1 inside the window, fading to 0 over a thin rim so the edge isn't jagged
	if (shape == 0) {
		return clamp((e.x - length(p)) / (e.x * 0.08), 0.0, 1.0);
	}
	vec2 d = e - abs(p);
	return clamp(min(d.x, d.y) / (e.x * 0.08), 0.0, 1.0);
}
void fragment() {
	vec3 d = lp - lcam;
	float vis = 1.0;
	if (abs(d.z) > 1e-6) {
		vec3 pr = lcam + d * ((z_rear - lcam.z) / d.z);
		vec3 pf = lcam + d * ((z_front - lcam.z) / d.z);
		vis = inside(pr.xy, rear_ext) * inside(pf.xy, front_ext);
	}
	if (vis <= 0.0) {
		discard;
	}
	vec4 t = texture(tex, UV);
	ALBEDO = col.rgb * t.rgb * 2.2;
	ALPHA = t.a * col.a * vis;
}
"""
static var _reticle_shader: Shader = null

static var _meta: Dictionary = {}
static var _att_scene: Node3D = null
static var _lod_cache: Dictionary = {}
static var _soldier: Dictionary = {}


static func meta() -> Dictionary:
	if _meta.is_empty():
		var txt := FileAccess.get_file_as_string("res://models/guns/guns.json")
		var p = JSON.parse_string(txt)
		if p is Dictionary:
			_meta = p
	return _meta


static func gun_meta(gid: String) -> Dictionary:
	var m := meta()
	if m.has("guns") and m["guns"].has(gid):
		return m["guns"][gid]
	return {}


static func has_model(gid: String) -> bool:
	return ResourceLoader.exists("res://models/guns/%s.glb" % gid)


static func _vec(a) -> Vector3:
	if a is Array and a.size() >= 3:
		return Vector3(float(a[0]), float(a[1]), float(a[2]))
	return Vector3.ZERO


static func _attachment(aname: String) -> Node3D:
	if _att_scene == null:
		var scn: PackedScene = load("res://models/attachments/attachments.glb")
		if scn == null:
			return null
		_att_scene = scn.instantiate() as Node3D
	var n := _att_scene.find_child(aname, true, false)
	if n == null:
		return null
	var d := n.duplicate() as Node3D
	if d == null:
		return null
	d.transform = Transform3D.IDENTITY
	return d


static func _walk_meshes(n: Node, out: Array) -> void:
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		_walk_meshes(c, out)


static func _detail(m: StandardMaterial3D, albedo_key: String, normal_key: String, scale: float) -> void:
	if albedo_key != "" and Game.textures.has(albedo_key):
		m.albedo_texture = Game.textures[albedo_key]
	if normal_key != "" and Game.textures.has(normal_key):
		m.normal_enabled = true
		m.normal_texture = Game.textures[normal_key]
		m.normal_scale = 0.6
	m.uv1_triplanar = true
	m.uv1_triplanar_sharpness = 4.0
	m.uv1_scale = Vector3.ONE * scale
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC


static func finish_material(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = 0.62
	m.roughness = 0.36
	m.metallic_specular = 0.6
	# anodised / cerakote sheen
	m.clearcoat_enabled = true
	m.clearcoat = 0.35
	m.clearcoat_roughness = 0.45
	_detail(m, "gun_metal", "gun_metal_n", 9.0)
	m.normal_scale = 0.85
	return m


static var _neon: ShaderMaterial = null
const NEON_PULSE := """
shader_type spatial;
render_mode unshaded, cull_back;
uniform vec4 col : source_color = vec4(0.3, 0.95, 1.0, 1.0);
void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float p = 0.72 + 0.38 * sin(TIME * 3.2 - (wp.x + wp.z) * 35.0);
	ALBEDO = col.rgb * p * 1.9;
}
"""


## Pulsing energy-line material for the guns' neon accents.
static func neon_material() -> ShaderMaterial:
	if _neon == null:
		var sh := Shader.new()
		sh.code = NEON_PULSE
		_neon = ShaderMaterial.new()
		_neon.shader = sh
	return _neon


static func surface_material(mname: String) -> StandardMaterial3D:
	if _surface_cache.has(mname):
		return _surface_cache[mname]
	var d: Array = SURFACE[mname]
	var m := StandardMaterial3D.new()
	m.albedo_color = d[0]
	m.metallic = float(d[1])
	m.roughness = float(d[2])
	_detail(m, "wood_grain" if mname == "wood" or mname == "plum" else "gun_metal", str(d[3]), 7.0 if mname == "wood" else 12.0)
	if mname == "plum":
		m.albedo_texture = null
	_surface_cache[mname] = m
	return m


## Returns {node, sight_h, muzzle (Node3D), slide (Node3D or null), ads_z, cheek}
static func build(gid: String, atts: Dictionary, finish: Color, sleeve: Color, with_arms: bool = true) -> Dictionary:
	var gm := gun_meta(gid)
	var scn: PackedScene = load("res://models/guns/%s.glb" % gid)
	var root := Node3D.new()
	var body := Node3D.new()      # everything gun-shaped, scaled by BULK
	body.name = "body"
	body.scale = BULK
	root.add_child(body)
	var model: Node3D = null
	if scn != null:
		model = scn.instantiate() as Node3D
	if model == null:
		model = Node3D.new()
	body.add_child(model)
	var pistol := bool(gm.get("pistol", false))
	var opt := str(atts.get("optic", "iron"))
	var optic_model := ""
	if opt != "iron":
		optic_model = opt
	elif str(gm.get("factory_optic", "")) != "":
		optic_model = str(gm["factory_optic"])
	if pistol and optic_model == "reddot":
		optic_model = "rmr"
	var bar_key: String = BARREL_KEYS.get(str(atts.get("barrel", "stockbarrel")), "std")
	if model.find_child("barrel_" + bar_key, false, false) == null:
		bar_key = "std"
	var mag_key: String = MAG_KEYS.get(str(atts.get("magazine", "stdmag")), "mag_std")
	if model.find_child(mag_key, false, false) == null:
		mag_key = "mag_ext" if mag_key == "mag_quad" and model.find_child("mag_ext", false, false) != null else "mag_std"
	var stock_key: String = STOCK_KEYS.get(str(atts.get("stock", "stdstock")), "stock_std")
	var muz := str(atts.get("muzzle", "nomuzzle"))
	var slide: Node3D = null
	for c in model.get_children():
		var n := str(c.name)
		var vis := true
		if n.begins_with("barrel_"):
			vis = n == "barrel_" + bar_key
		elif n.begins_with("muzzledev_"):
			vis = n == "muzzledev_" + bar_key and muz == "nomuzzle"
		elif n.begins_with("mag_"):
			vis = n == mag_key
		elif n.begins_with("stock_"):
			vis = stock_key != "" and n == stock_key
		elif n == "irons":
			vis = optic_model == ""
		elif n == "optic_rail":
			vis = optic_model != ""
		elif n == "lod":
			vis = false
		elif n == "slide":
			slide = c as Node3D
		if c is Node3D:
			(c as Node3D).visible = vis
	var mz_dict: Dictionary = gm.get("muzzle_z", {})
	var mz := float(mz_dict.get(bar_key, -0.5))
	var flash_z := mz - float(DEFAULT_DEV_LEN.get(gid, 0.0))
	# attachments
	if optic_model != "":
		var o := _attachment(optic_model)
		if o != null:
			o.position = _vec(gm.get("mount_optic", [0, 0.04, 0]))
			(slide if slide != null else body).add_child(o)
	if muz != "nomuzzle":
		var mname := muz
		if muz == "suppressor" and pistol:
			mname = "suppressor_pistol"
		var md := _attachment(mname)
		if md != null:
			md.position = Vector3(0, 0, mz)
			body.add_child(md)
			flash_z = mz - float(MUZZLE_LEN.get(mname, 0.05))
	var ub := str(atts.get("underbarrel", "nounder"))
	if ub != "nounder" and ub != "":
		var u := _attachment(ub)
		if u != null:
			u.position = _vec(gm.get("mount_laser" if SIDE_MOUNT.has(ub) else "mount_under", [0, -0.03, -0.3]))
			body.add_child(u)
	# finish + no shadows from the viewmodel
	var fm := finish_material(finish)
	var meshes: Array = []
	_walk_meshes(root, meshes)
	for mi: MeshInstance3D in meshes:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mi.mesh == null:
			continue
		for i: int in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(i)
			if mat == null:
				continue
			if mat.resource_name == "finish":
				mi.set_surface_override_material(i, fm)
			elif mat.resource_name == "neon":
				mi.set_surface_override_material(i, neon_material())
			elif SURFACE.has(mat.resource_name):
				mi.set_surface_override_material(i, surface_material(mat.resource_name))
	var muzzle := Node3D.new()
	muzzle.position = Vector3(0, 0, flash_z)
	root.add_child(muzzle)
	var sight_h := float(gm.get("irons_h", 0.06))
	var cheek := 0.34 if pistol else 0.21
	# sight line: two gun-space points the eye looks along (rear -> front)
	var sight_a := Vector3(0, sight_h, 0.05)
	var sight_b := Vector3(0, sight_h, -0.30)
	if gm.has("sight_rear") and gm.has("sight_front"):
		sight_a = _vec(gm["sight_rear"])
		sight_b = _vec(gm["sight_front"])
		cheek = maxf(cheek, sight_a.z + (0.10 if pistol else 0.085))
		if gm.has("eye_d"):
			# aperture sights: eye close behind the rear peep, like a real cheek weld
			cheek = sight_a.z + float(gm["eye_d"])
	if optic_model != "":
		var mo := _vec(gm.get("mount_optic", [0, 0.04, 0]))
		sight_h = mo.y + float(meta().get("optics", {}).get(optic_model, 0.04))
		var rear := mo.z + float(OPTIC_REAR.get(optic_model, 0.03))
		sight_a = Vector3(mo.x, sight_h, rear)
		sight_b = Vector3(mo.x, sight_h, mo.z - 0.06)
		cheek = maxf(0.34 if pistol else 0.21, rear + 0.06)
		if optic_model.begins_with("scope") or optic_model == "acog" or optic_model == "lpvo" or optic_model == "prism":
			cheek = maxf(cheek, rear + 0.075)
	var eyepiece := {}
	if optic_model != "":
		var mo2 := _vec(gm.get("mount_optic", [0, 0.04, 0]))
		if RETICLES.has(optic_model):
			var rd: Array = RETICLES[optic_model]
			var roff := float(rd[1])
			var ret := _reticle(str(rd[0]), rd[2], APERTURE.get(optic_model, []), roff)
			ret.position = Vector3(0, sight_h, mo2.z + roff)
			(slide if slide != null and pistol else body).add_child(ret)
		if EYEPIECE_R.has(optic_model):
			eyepiece = {"pos": Vector3(0, sight_h, mo2.z + float(OPTIC_REAR.get(optic_model, 0.1)) + 0.0025) * BULK,
				"r": float(EYEPIECE_R[optic_model]) * BULK.y, "style": int(SCOPE_STYLE.get(optic_model, 0))}
	if with_arms:
		_add_arms(root, gm, sleeve, pistol)
		var all_m: Array = []
		_walk_meshes(root, all_m)
		for mi2: MeshInstance3D in all_m:
			mi2.layers = 2      # viewmodel layer (hidden from the scope camera)
	var counter: Label3D = null
	if gm.has("display"):
		counter = _ammo_display(gm, optic_model)
		(slide if slide != null and bool(gm.get("display_top", false)) else body).add_child(counter)
		if with_arms:
			counter.layers = 2
	return {"node": root, "sight_h": sight_h * BULK.y, "muzzle": muzzle, "slide": slide, "ads_z": -cheek, "optic": optic_model,
		"eyepiece": eyepiece, "sight_a": sight_a * BULK, "sight_b": sight_b * BULK, "eye_z": cheek, "counter": counter}


## Live holographic magazine counter on the receiver (left side, or the slide top on pistols).
static func _ammo_display(gm: Dictionary, optic_model: String) -> Label3D:
	var l := Label3D.new()
	l.text = "30"
	l.font_size = 48
	l.outline_size = 0
	l.pixel_size = 0.00028
	l.modulate = Color(0.35, 1.0, 1.0)
	l.shaded = false
	l.double_sided = false
	var p := _vec(gm["display"])
	l.position = p
	if bool(gm.get("display_top", false)):
		# readable from behind the slide: lying flat, facing up and slightly back
		l.rotation = Vector3(-PI * 0.5 + 0.35, 0, 0)
		l.pixel_size = 0.00016
		l.position = p + Vector3(0, 0.0006, 0)
		if optic_model != "":
			l.position.z += 0.02
	else:
		l.rotation = Vector3(0, -PI * 0.5, 0)
		l.position.x -= 0.0006
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return l


## Small emissive reticle drawn inside a dot sight; it moves with the gun like a real optic.
static func _reticle(style: String, col: Color, ap: Array = [], roff: float = 0.0) -> MeshInstance3D:
	if not _reticle_tex.has(style):
		var n := 64
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		var c := Vector2(n * 0.5, n * 0.5)
		for y: int in n:
			for x: int in n:
				var p := Vector2(x + 0.5, y + 0.5)
				var d := p.distance_to(c)
				var a := 0.0
				if style == "dot" or style == "holo" or style == "kobra" or style == "circledot" or style == "tri":
					a = maxf(a, clampf((2.6 if style == "tri" else 4.6) - d, 0.0, 1.0))
				if style == "circledot":
					a = maxf(a, clampf(2.0 - absf(d - 14.0), 0.0, 1.0))
				if style == "tri":
					var ty := c.y - p.y
					if ty > -8.0 and ty < 10.0 and absf(absf(p.x - c.x) - (10.0 - ty) * 0.55) < 1.3:
						a = 1.0
					if absf(ty + 8.0) < 1.3 and absf(p.x - c.x) < 10.0:
						a = 1.0
				if style == "holo":
					a = maxf(a, clampf(2.2 - absf(d - 24.0), 0.0, 1.0))
					for k: int in 4:
						var ang := k * PI * 0.5
						var dir := Vector2(cos(ang), sin(ang))
						var along := (p - c).dot(dir)
						if along > 24.0 and along < 30.0 and absf((p - c).dot(Vector2(-dir.y, dir.x))) < 1.3:
							a = 1.0
				if style == "kobra":
					var ax := absf(p.x - c.x)
					var ay := p.y - c.y
					if absf(p.y - c.y) < 2.0 and ax > 8.0 and ax < 24.0:
						a = 1.0
					if ax < 2.0 and ay > 8.0 and ay < 24.0:
						a = 1.0
				if style == "chevron":
					var dx := absf(p.x - c.x)
					var target := c.y + dx * 0.8 - 4.0
					if dx < 12.0 and absf(p.y - target) < 1.6:
						a = 1.0
				if a > 0.0:
					img.set_pixel(x, y, Color(1, 1, 1, a))
		_reticle_tex[style] = ImageTexture.create_from_image(img)
	var q := QuadMesh.new()
	q.size = Vector2(0.011, 0.011)
	if style == "dot":
		q.size = Vector2(0.0085, 0.0085)
	if _reticle_shader == null:
		_reticle_shader = Shader.new()
		_reticle_shader.code = RETICLE_SHADER
	var m := ShaderMaterial.new()
	m.shader = _reticle_shader
	m.render_priority = 30
	m.set_shader_parameter("tex", _reticle_tex[style])
	m.set_shader_parameter("col", col)
	if ap.size() >= 5:
		# window planes relative to the reticle (it sits at mount z + roff)
		m.set_shader_parameter("shape", int(ap[0]))
		m.set_shader_parameter("z_rear", float(ap[1]) - roff)
		m.set_shader_parameter("rear_ext", ap[2])
		m.set_shader_parameter("z_front", float(ap[3]) - roff)
		m.set_shader_parameter("front_ext", ap[4])
	else:
		m.set_shader_parameter("z_rear", 10.0)
		m.set_shader_parameter("rear_ext", Vector2(100, 100))
		m.set_shader_parameter("z_front", -10.0)
		m.set_shader_parameter("front_ext", Vector2(100, 100))
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _limb(parent: Node3D, a: Vector3, b: Vector3, r0: float, r1: float, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	var d := b - a
	cm.height = d.length()
	cm.top_radius = r1
	cm.bottom_radius = r0
	cm.radial_segments = 14
	mi.mesh = cm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var up := Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT
	var bas := Basis.looking_at(d.normalized(), up) * Basis(Vector3.RIGHT, -PI * 0.5)
	mi.transform = Transform3D(bas, (a + b) * 0.5)
	parent.add_child(mi)


static func _fist(parent: Node3D, p: Vector3, m: Material, sc: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = 14
	sm.rings = 8
	mi.mesh = sm
	mi.material_override = m
	mi.scale = sc
	mi.position = p
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


static func _capsule(parent: Node3D, a: Vector3, b: Vector3, r: float, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	var d := b - a
	cm.radius = r
	cm.height = maxf(d.length() + r * 2.0, r * 2.01)
	cm.radial_segments = 10
	cm.rings = 3
	mi.mesh = cm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var dn := d.normalized() if d.length() > 0.0001 else Vector3.UP
	var up := Vector3.UP if absf(dn.y) < 0.95 else Vector3.RIGHT
	mi.transform = Transform3D(Basis.looking_at(dn, up) * Basis(Vector3.RIGHT, -PI * 0.5), (a + b) * 0.5)
	parent.add_child(mi)


static func _box_at(parent: Node3D, xf: Transform3D, sz: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = m
	mi.transform = xf
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


## Tactical glove: padded palm, four curled fingers wrapping the grip, thumb and a knuckle plate.
## side: +1 right hand (fingers wrap toward -x), -1 left hand.
static func _glove(parent: Node3D, p: Vector3, side: float, vertical: bool, gl: Material, pad: Material, sz: float) -> void:
	_fist(parent, p + Vector3(side * 0.012, 0, 0.004), gl, Vector3(0.036, 0.07, 0.056) * sz if vertical else Vector3(0.06, 0.04, 0.075) * sz)
	var fr := 0.0082 * sz
	for k: int in 4:
		if vertical:
			# fingers stacked down the front of a pistol grip, curling around to the far side
			var y := p.y + (0.022 - k * 0.0155) * sz
			var z := p.z - 0.022 * sz
			_capsule(parent, Vector3(p.x + side * 0.018 * sz, y, z + 0.006), Vector3(p.x - side * 0.004 * sz, y - 0.002, z - 0.004), fr, gl)
			_capsule(parent, Vector3(p.x - side * 0.004 * sz, y - 0.002, z - 0.004), Vector3(p.x - side * 0.016 * sz, y - 0.004, z + 0.008), fr * 0.92, gl)
		else:
			# fingers spread along the handguard, wrapping up the far side
			var z2 := p.z + (-0.028 + k * 0.019) * sz
			_capsule(parent, Vector3(p.x + side * 0.02 * sz, p.y - 0.012 * sz, z2), Vector3(p.x - side * 0.016 * sz, p.y - 0.004 * sz, z2 - 0.002), fr, gl)
			_capsule(parent, Vector3(p.x - side * 0.016 * sz, p.y - 0.004 * sz, z2 - 0.002), Vector3(p.x - side * 0.022 * sz, p.y + 0.016 * sz, z2 - 0.004), fr * 0.9, gl)
	# thumb along the near side
	var t0 := p + Vector3(side * 0.024, 0.012, 0.012) * sz
	_capsule(parent, t0, t0 + Vector3(-side * 0.006, 0.01, -0.032) * sz, fr * 1.05, gl)
	# knuckle armour plate and wrist strap
	var kb := Basis(Vector3.UP, 0.0)
	_box_at(parent, Transform3D(kb, p + Vector3(side * 0.03, 0.004, -0.004) * sz), Vector3(0.008, 0.05, 0.04) * sz if vertical else Vector3(0.05, 0.008, 0.05) * sz, pad)
	_box_at(parent, Transform3D(kb, p + Vector3(side * 0.02, -0.01, 0.034) * sz), Vector3(0.05, 0.05, 0.012) * sz, pad)


## Sleeve with an armoured bracer, a cuff and a thin light strip.
static func _arm(parent: Node3D, wrist: Vector3, elbow: Vector3, sleeve: Material, plate: Material, glow: Material) -> void:
	_limb(parent, wrist, elbow, 0.029, 0.04, sleeve)
	var d := (elbow - wrist).normalized()
	var up := Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT
	var b := Basis.looking_at(d, up)
	# cuff at the wrist
	_limb(parent, wrist + d * 0.004, wrist + d * 0.03, 0.033, 0.034, plate)
	# bracer plate on top of the forearm
	var mid := wrist + d * 0.11
	_box_at(parent, Transform3D(b, mid + b.y * 0.028), Vector3(0.042, 0.012, 0.13), plate)
	_box_at(parent, Transform3D(b, mid + b.y * 0.0345), Vector3(0.006, 0.002, 0.11), glow)
	for k: int in 3:
		_box_at(parent, Transform3D(b, wrist + d * (0.06 + k * 0.035) + b.y * 0.022), Vector3(0.048, 0.01, 0.006), plate)


static func _add_arms(root: Node3D, gm: Dictionary, sleeve: Color, pistol: bool) -> void:
	var sm := StandardMaterial3D.new()
	sm.albedo_color = sleeve
	sm.roughness = 0.92
	if Game.textures.has("polymer_n"):
		sm.normal_enabled = true
		sm.normal_texture = Game.textures["polymer_n"]
		sm.normal_scale = 0.7
		sm.uv1_triplanar = true
		sm.uv1_scale = Vector3.ONE * 18.0
	var gl := StandardMaterial3D.new()
	gl.albedo_color = Color(0.1, 0.095, 0.09)
	gl.roughness = 0.8
	if Game.textures.has("polymer_n"):
		gl.normal_enabled = true
		gl.normal_texture = Game.textures["polymer_n"]
		gl.uv1_triplanar = true
		gl.uv1_scale = Vector3.ONE * 30.0
	var pad := StandardMaterial3D.new()
	pad.albedo_color = Color(0.16, 0.17, 0.19)
	pad.metallic = 0.5
	pad.roughness = 0.42
	var glow := neon_material()
	var grip := _vec(gm.get("grip", [0, -0.08, 0.07])) * BULK
	var hand := _vec(gm.get("hand", [0, -0.02, -0.3])) * BULK
	var r_el := Vector3(0.17, -0.25, grip.z + 0.30)
	_glove(root, grip + Vector3(0.004, 0.006, 0.0), 1.0, true, gl, pad, 0.95 if pistol else 1.05)
	_arm(root, grip + Vector3(0.016, -0.03, 0.036), r_el, sm, pad, glow)
	if pistol:
		var l := grip + Vector3(-0.028, -0.014, -0.004)
		_glove(root, l, -1.0, true, gl, pad, 0.9)
		var l_el := Vector3(-0.16, -0.24, l.z + 0.30)
		_arm(root, l + Vector3(-0.016, -0.03, 0.036), l_el, sm, pad, glow)
	else:
		_glove(root, hand + Vector3(-0.004, -0.02, 0.0), -1.0, false, gl, pad, 1.05)
		var l_el := Vector3(-0.17, -0.30, hand.z + 0.26)
		_arm(root, hand + Vector3(-0.014, -0.034, 0.04), l_el, sm, pad, glow)


## Single-surface low detail mesh used for bots' guns.
static func lod_mesh(gid: String) -> Mesh:
	if _lod_cache.has(gid):
		return _lod_cache[gid]
	var mesh: Mesh = null
	var scn: PackedScene = load("res://models/guns/%s.glb" % gid)
	if scn != null:
		var inst := scn.instantiate()
		var n := inst.find_child("lod", true, false)
		if n is MeshInstance3D:
			mesh = (n as MeshInstance3D).mesh
		inst.free()
	if mesh == null:
		var bm := BoxMesh.new()
		bm.size = Vector3(0.06, 0.1, 0.75)
		mesh = bm
	_lod_cache[gid] = mesh
	return mesh


## Soldier meshes for a team: {"upper": Mesh, "leg_l": Mesh, "leg_r": Mesh}
static func soldier_meshes(team_color: Color, gear_color: Color) -> Dictionary:
	if _soldier.is_empty():
		var scn: PackedScene = load("res://models/soldier/soldier.glb")
		if scn != null:
			var inst := scn.instantiate()
			for k: String in ["upper", "leg_l", "leg_r"]:
				var n := inst.find_child(k, true, false)
				if n is MeshInstance3D:
					_soldier[k] = (n as MeshInstance3D).mesh
			inst.free()
	var out := {}
	var um := StandardMaterial3D.new()
	um.albedo_color = team_color
	um.roughness = 0.95
	var gm := StandardMaterial3D.new()
	gm.albedo_color = gear_color
	gm.roughness = 0.38
	gm.metallic = 0.45
	var vm := StandardMaterial3D.new()
	var glow := Color(0.2, 0.85, 1.0) if team_color.b > team_color.r else Color(1.0, 0.2, 0.45)
	vm.albedo_color = glow
	vm.emission_enabled = true
	vm.emission = glow
	vm.emission_energy_multiplier = 3.0
	vm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for k in _soldier.keys():
		var src: Mesh = _soldier[k]
		var dup := src.duplicate() as Mesh
		for i: int in dup.get_surface_count():
			var mat := dup.surface_get_material(i)
			if mat == null:
				continue
			if mat.resource_name == "uniform":
				dup.surface_set_material(i, um)
			elif mat.resource_name == "gear":
				dup.surface_set_material(i, gm)
			elif mat.resource_name == "visor":
				dup.surface_set_material(i, vm)
		out[k] = dup
	return out


static func soldier_hand() -> Vector3:
	return _vec(meta().get("soldier_hand", [0.12, 1.24, -0.30]))
