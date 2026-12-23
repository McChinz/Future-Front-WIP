class_name GunModel
extends RefCounted
## Builds realistic gun models (imported .glb) with the selected attachments, plus first-person arms.

const BARREL_KEYS := {"stockbarrel": "std", "longbarrel": "long", "shortbarrel": "short", "heavybarrel": "heavy",
	"fluted": "fluted", "matchbarrel": "match", "intsup": "std", "intsup_cqb": "short", "intsup_dmr": "long",
	"polygonal": "fluted", "railbarrel": "heavy"}
# integral suppressor barrels: [length behind the muzzle, length past it, radius]
const INTEGRAL := {"intsup": [0.17, 0.06, 0.021], "intsup_cqb": [0.1, 0.075, 0.025], "intsup_dmr": [0.25, 0.085, 0.0195],
	"intsup_box": [0.16, 0.07, 0.023]}
# procedural suppressor shapes: [length, half-width, half-height, sides (0 = box)]
const SHAPED_CANS := {"boxsup": [0.17, 0.021, 0.021, 0], "slabsup": [0.13, 0.026, 0.0135, 0], "hexsup": [0.16, 0.02, 0.02, 6], "bladesup": [0.2, 0.0105, 0.027, 0]}
const MAG_KEYS := {"stdmag": "mag_std", "lightmag": "mag_std", "tapemag": "mag_std", "stipplemag": "mag_std", "pulltab": "mag_std", "extmag": "mag_ext", "fastmag": "mag_fast", "drum": "mag_drum", "quad": "mag_quad",
	"hpmag": "mag_std", "slimext": "mag_ext", "smartmag": "mag_ext"}
const STOCK_KEYS := {"stdstock": "stock_std", "lightstock": "stock_light", "heavystock": "stock_heavy", "precision": "stock_heavy",
	"tactical": "stock_std", "nostock": "", "foldstock": "stock_light", "mmstock": "stock_heavy", "buffertube": ""}
# newer parts reuse a base model shape (plus procedural extras added in build)
const MODEL_ALIAS := {"tripleport": "comp", "monocore": "suppressor", "plasmabrake": "tacbrake", "booster": "linear",
	"spreader": "duckbill", "cobragrip": "stubby", "halfangle": "agrip", "barricade": "handstop", "dualbeam": "laser", "plaser": "plight"}
const MUZZLE_LEN := {"comp": 0.052, "suppressor": 0.185, "suppressor_pistol": 0.13, "brake": 0.066, "choke": 0.045,
	"flashhider": 0.05, "linear": 0.06, "duckbill": 0.07, "tacbrake": 0.07, "osprey": 0.17, "heavysup": 0.24}
const SIDE_MOUNT := ["laser", "light", "dualbeam"]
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
	"kobra": ["kobra", -0.012, Color(0.5, 1.0, 0.2)], "glassdot": ["circledot", -0.0085, Color(1.0, 0.15, 0.25)],
	"holopane": ["holo", -0.0205, Color(0.3, 1.0, 0.85)], "projector": ["circledot", -0.014, Color(1.0, 0.3, 0.9)],
	"dataglass": ["chevron", -0.0225, Color(1.0, 0.7, 0.2)]}
const SCOPE_STYLE := {"acog": 1, "lpvo": 2, "scope4": 0, "scope8": 3, "scope12": 4, "prism": 5}
const EYEPIECE_R := {"acog": 0.0115, "prism": 0.0118, "lpvo": 0.0160, "scope4": 0.0160, "scope8": 0.0160, "scope12": 0.0160}
const DEFAULT_DEV_LEN := {"m4": 0.055, "scarh": 0.055, "m14": 0.055, "ak74": 0.085, "rpk": 0.085, "l115": 0.075, "mp5": 0.025}
const OPTIC_REAR := {"reddot": 0.022, "holo": 0.05, "acog": 0.078, "scope4": 0.137, "scope8": 0.164, "rmr": 0.02,
	"kobra": 0.04, "mro": 0.024, "prism": 0.042, "lpvo": 0.122, "scope12": 0.19,
	"glassdot": 0.02, "holopane": 0.046, "projector": 0.034, "dataglass": 0.042}

# viewmodel/world guns are built a little chunkier than real life so they read well on a handheld
# screen (depth kept the same so length and ADS eye relief don't change)
const BULK := Vector3(1.2, 1.16, 1.0)
# clear window of each dot sight relative to its mount: [shape (0 round, 1 rect), rear z, rear size, front z, front size]
const APERTURE := {"reddot": [0, 0.022, Vector2(0.0104, 0.0104), -0.030, Vector2(0.0114, 0.0114)],
	"mro": [0, 0.024, Vector2(0.0146, 0.0146), -0.034, Vector2(0.0168, 0.0168)],
	"holo": [1, 0.010, Vector2(0.0128, 0.0142), -0.034, Vector2(0.0128, 0.0142)],
	"rmr": [1, -0.004, Vector2(0.0092, 0.0082), -0.016, Vector2(0.0092, 0.0082)],
	"kobra": [1, -0.006, Vector2(0.0132, 0.0165), -0.018, Vector2(0.0132, 0.0165)],
	"glassdot": [1, -0.007, Vector2(0.0118, 0.0102), -0.009, Vector2(0.0118, 0.0102)],
	"holopane": [1, -0.020, Vector2(0.0168, 0.0158), -0.023, Vector2(0.0168, 0.0158)],
	"projector": [1, -0.010, Vector2(0.0118, 0.0165), -0.018, Vector2(0.0118, 0.0165)],
	"dataglass": [1, -0.022, Vector2(0.0198, 0.0138), -0.025, Vector2(0.0198, 0.0138)]}
const RETICLE_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_test_disabled, cull_disabled;
EMPFN
uniform float glitch = 0.0;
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
	// EMP: the reticle jitters, tears and blinks out
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float g = max(glitch, emp_amt(wp));
	float tt = floor(TIME * 20.0);
	vec2 juv = UV + vec2(emp_hash(tt) - 0.5, emp_hash(tt + 1.7) - 0.5) * 0.35 * g;
	vec4 t = texture(tex, juv);
	ALBEDO = col.rgb * t.rgb * 2.2;
	ALPHA = t.a * col.a * vis * emp_flicker(g, vec3(0.0), TIME);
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
	aname = str(MODEL_ALIAS.get(aname, aname))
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
		m.normal_scale = 0.32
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
	m.normal_scale = 0.3
	return m


static var _neon: ShaderMaterial = null
const NEON_PULSE := """
shader_type spatial;
render_mode unshaded, cull_back;
EMPFN
uniform vec4 col : source_color = vec4(0.3, 0.95, 1.0, 1.0);
uniform float glitch = 0.0;
void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float p = 0.72 + 0.38 * sin(TIME * 3.2 - (wp.x + wp.z) * 35.0);
	float a = max(glitch, emp_amt(wp));
	ALBEDO = col.rgb * p * 1.9 * emp_flicker(a, wp, TIME);
}
"""


## Pulsing energy-line material for the guns' neon accents.
static func neon_material() -> ShaderMaterial:
	if _neon == null:
		var sh := Shader.new()
		sh.code = NEON_PULSE.replace("EMPFN", Game.EMP_GLSL)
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
	var bar_id := str(atts.get("barrel", "stockbarrel"))
	var integral: Array = INTEGRAL.get(bar_id, [])
	var muz := str(atts.get("muzzle", "nomuzzle")) if integral.is_empty() else "nomuzzle"
	var slide: Node3D = null
	var bolt_n: Node3D = null
	var pump_n: Node3D = null
	for c in model.get_children():
		var n := str(c.name)
		var vis := true
		if n.begins_with("barrel_"):
			vis = n == "barrel_" + bar_key
		elif n.begins_with("muzzledev_"):
			vis = n == "muzzledev_" + bar_key and muz == "nomuzzle" and integral.is_empty()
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
		elif n == "bolt":
			bolt_n = c as Node3D
		elif n == "pump":
			pump_n = c as Node3D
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
			o.set_meta("slot", "optic")
			(slide if slide != null else body).add_child(o)
	if muz != "nomuzzle":
		var mname := muz
		if muz == "suppressor" and pistol:
			mname = "suppressor_pistol"
		var md := _attachment(mname) if not SHAPED_CANS.has(muz) else _shaped_can(muz, pistol)
		if md != null:
			md.position = Vector3(0, 0, mz)
			md.set_meta("slot", "muzzle")
			body.add_child(md)
			flash_z = mz - float(MUZZLE_LEN.get(str(MODEL_ALIAS.get(mname, mname)), 0.05))
			if SHAPED_CANS.has(muz):
				flash_z = mz - float((SHAPED_CANS[muz] as Array)[0])
			if muz == "plasmabrake" or muz == "monocore" or muz == "tripleport":
				var gc := {"plasmabrake": Color(1.0, 0.45, 0.1), "monocore": Color(0.3, 0.9, 1.0), "tripleport": Color(1.0, 0.2, 0.6)}
				var ring := MeshInstance3D.new()
				var tm := TorusMesh.new()
				tm.inner_radius = 0.0125
				tm.outer_radius = 0.0145
				ring.mesh = tm
				ring.material_override = Game.glow_mat(gc[muz], 2.4)
				ring.rotation = Vector3(PI * 0.5, 0, 0)
				ring.position = Vector3(0, 0, -float(MUZZLE_LEN.get(str(MODEL_ALIAS.get(mname, mname)), 0.05)) * 0.55)
				md.add_child(ring)
	if not integral.is_empty():
		var shroud := _integral_shroud(bar_id, integral)
		shroud.position = Vector3(0, 0, mz)
		body.add_child(shroud)
		flash_z = mz - float(integral[1])
	elif bar_id == "railbarrel":
		var coils := Node3D.new()
		coils.name = "barrel_coils"
		for k: int in 4:
			var cr := MeshInstance3D.new()
			var ct := TorusMesh.new()
			ct.inner_radius = 0.0105
			ct.outer_radius = 0.0145
			ct.rings = 20
			cr.mesh = ct
			cr.material_override = Game.glow_mat(Color(0.4, 0.6, 1.0), 2.0)
			cr.rotation = Vector3(PI * 0.5, 0, 0)
			cr.position = Vector3(0, 0, mz + 0.035 + k * 0.03)
			coils.add_child(cr)
		body.add_child(coils)
	var ub := str(atts.get("underbarrel", "nounder"))
	if ub != "nounder" and ub != "":
		var u := _attachment(ub)
		if u != null:
			u.position = _vec(gm.get("mount_laser" if SIDE_MOUNT.has(ub) else "mount_under", [0, -0.03, -0.3]))
			u.set_meta("slot", "underbarrel")
			body.add_child(u)
	# side rail, stock accessory and trigger (built procedurally)
	var side := str(atts.get("siderail", "noside"))
	if side != "noside" and side != "" and not pistol:
		var ml := _vec(gm.get("mount_laser", [0.025, 0.004, -0.33]))
		var sm := _side_module(side)
		# clear the factory fore-end and any handguard panels fitted over it
		var hgm: Array = gm.get("hg", [])
		var outer := absf(ml.x)
		if hgm.size() >= 5:
			outer = maxf(outer, float(hgm[4]))
		var hgk := str(atts.get("handguard", "stdhand"))
		if hgk != "stdhand" and hgk != "":
			outer += 0.012 if hgk in ["heatsink", "quadrail", "coolant"] else 0.005
		sm.position = Vector3(-outer - 0.004, ml.y, ml.z + 0.035)
		body.add_child(sm)
	if str(atts.get("stock", "")) == "buffertube":
		var sst := model.find_child("stock_std", false, false)
		if sst != null:
			var tb := _node_aabb(sst as Node3D, model)
			var tl := maxf(tb.size.z * 0.85, 0.08)
			var tube := _cyl_mi(0.0125, tl, surface_material("steel"), Vector3(0, tb.end.y - 0.016, tb.position.z + tl * 0.5), Vector3(PI * 0.5, 0, 0), 18)
			tube.name = "stock_tube"
			body.add_child(tube)
			body.add_child(_cyl_mi(0.014, 0.006, surface_material("rubber"), Vector3(0, tb.end.y - 0.016, tb.position.z + tl), Vector3(PI * 0.5, 0, 0), 18))
	var smod := str(atts.get("stockmod", "nostockmod"))
	if smod != "nostockmod" and smod != "" and stock_key != "":
		var sn := model.find_child(stock_key, false, false)
		if sn != null:
			var bb := _node_aabb(sn as Node3D, model)
			if bb.size.length() > 0.01:
				body.add_child(_stock_mod(smod, bb))
	var hg := str(atts.get("handguard", "stdhand"))
	if hg != "stdhand" and hg != "" and not pistol:
		body.add_child(_handguard_mod(hg, gm))
	var pg := str(atts.get("grip", "stdgrip"))
	if pg != "stdgrip" and pg != "":
		body.add_child(_grip_mod(pg, _vec(gm.get("grip", [0, -0.08, 0.07])), pistol))
	var ch := str(atts.get("charging", "stdcharge"))
	if ch != "stdcharge" and ch != "" and not pistol:
		body.add_child(_charging_mod(ch, gm))
	var trig := str(atts.get("trigger", "stdtrigger"))
	if trig != "stdtrigger" and trig != "":
		body.add_child(_trigger_mod(trig, _vec(gm.get("grip", [0, -0.08, 0.07])), pistol))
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
	var cap := 30
	if Game.weapons.has(gid):
		cap = int(Game.compute_stats(gid, atts.values()).get("mag", 30))
	var mag_rounds := _mag_rounds(model, mag_key, gm, cap)
	_mag_dress(model, mag_key, gm, str(atts.get("magazine", "stdmag")))
	var eject := Node3D.new()           # where spent cases leave the gun
	eject.name = "eject_port"
	eject.position = _vec(gm.get("eject", [0.013, 0.01, -0.03]))
	(slide if slide != null and pistol else body).add_child(eject)
	var readouts := _readouts(optic_model, gm, body, slide if pistol else null)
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
	var reticle_node: MeshInstance3D = null
	if optic_model != "":
		var mo2 := _vec(gm.get("mount_optic", [0, 0.04, 0]))
		if RETICLES.has(optic_model):
			var rd: Array = RETICLES[optic_model]
			var roff := float(rd[1])
			var ret := _reticle(str(rd[0]), rd[2], APERTURE.get(optic_model, []), roff)
			reticle_node = ret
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
	var counter: Node3D = null
	if gm.has("display") and with_arms:
		counter = _ammo_holo(gm, Vector3(0, sight_h, cheek) * BULK, pistol, sight_a * BULK)
		if pistol and slide != null:
			# rides the slide so it moves with it
			var to_root := Transform3D.IDENTITY
			var nd: Node = slide
			while nd != null and nd != root:
				to_root = (nd as Node3D).transform * to_root
				nd = nd.get_parent()
			counter.transform = to_root.affine_inverse() * counter.transform
		if pistol and slide != null:
			(slide as Node3D).add_child(counter)
		else:
			root.add_child(counter)
		var hm: Array = []
		_walk_meshes(counter, hm)
		for h: GeometryInstance3D in hm:
			h.layers = 2
		for l3: Label3D in counter.find_children("*", "Label3D", true, false):
			l3.layers = 2
	return {"node": root, "sight_h": sight_h * BULK.y, "muzzle": muzzle, "slide": slide, "ads_z": -cheek, "optic": optic_model,
		"eyepiece": eyepiece, "sight_a": sight_a * BULK, "sight_b": sight_b * BULK, "eye_z": cheek, "counter": counter, "reticle": reticle_node,
		"mag_rounds": mag_rounds, "bolt": bolt_n, "bolt_rest": bolt_n.position if bolt_n != null else Vector3.ZERO,
		"pump": pump_n, "pump_rest": pump_n.position if pump_n != null else Vector3.ZERO, "eject": eject,
		"eject_dir": _vec(gm.get("eject_dir", [1.0, 0.55, 0.3])), "shell": str(gm.get("shell", "rifle")),
		"action": str(gm.get("action", "auto")), "bolt_travel": float(BOLT_TRAVEL.get(gid, 0.045)), "readouts": readouts}


const BOLT_TRAVEL := {"ak74": 0.075, "rpk": 0.075, "svd": 0.07, "scarh": 0.06, "m14": 0.06, "m4": 0.035, "mcx": 0.035, "l115": 0.075}

# glass readouts projected on sights: [kind, x, y below/above the sight line, z relative to the mount, font size]
const READOUTS := {
	"reddot": [["ammo", 0.0, -0.0068, -0.012, 26]],
	"holo": [["ammo", -0.0085, -0.0095, -0.028, 30], ["cap", 0.0085, -0.0095, -0.028, 22], ["state", 0.0, 0.0105, -0.028, 18]],
	"kobra": [["ammo", 0.0085, -0.011, -0.012, 26]],
	"glassdot": [["ammo", 0.0, -0.0075, -0.0085, 24]],
	"holopane": [["ammo", -0.011, -0.0115, -0.0212, 32], ["cap", 0.0105, -0.0115, -0.0212, 22], ["state", 0.0, 0.0125, -0.0212, 18], ["bar", 0.0, -0.0145, -0.0212, 14]],
	"projector": [["ammo", 0.0, 0.0115, -0.014, 30], ["bar", 0.0, -0.0115, -0.014, 14]],
	"dataglass": [["ammo", -0.0145, -0.0095, -0.0228, 34], ["cap", -0.0145, -0.0123, -0.0228, 18], ["state", 0.0135, 0.0098, -0.0228, 18],
		["bar", 0.0, -0.0118, -0.0228, 14], ["zoom", 0.0135, -0.0098, -0.0228, 18]],
}


static func _readouts(optic: String, gm: Dictionary, body: Node3D, slide) -> Array:
	if not READOUTS.has(optic):
		return []
	var mo := _vec(gm.get("mount_optic", [0, 0.04, 0]))
	var sh := mo.y + float(meta().get("optics", {}).get(optic, 0.04))
	var out: Array = []
	for r: Array in READOUTS[optic]:
		var l := Label3D.new()
		l.text = "30"
		l.font_size = int(r[4])
		l.pixel_size = 0.00014
		l.outline_size = 0
		l.shaded = false
		l.double_sided = true
		l.render_priority = 31
		l.modulate = Color(0.45, 1.0, 1.0, 0.92)
		l.position = Vector3(mo.x + float(r[1]), sh + float(r[2]), mo.z + float(r[3]) + 0.0012)
		l.set_meta("kind", str(r[0]))
		(slide if slide != null else body).add_child(l)
		out.append(l)
	return out


## Live text on sight glass: rounds, capacity, status and a little bar.
static func update_readouts(ls: Array, n: int, mag: int, reloading: bool, glitch: float) -> void:
	if ls.is_empty():
		return
	var frac := float(n) / float(maxi(mag, 1))
	var low := frac <= 0.25
	var col := Color(1.0, 0.35, 0.4, 0.95) if low else Color(0.45, 1.0, 1.0, 0.92)
	var flick := 1.0 if glitch < 0.05 or randf() > glitch * 0.6 else 0.0
	for l: Label3D in ls:
		if not is_instance_valid(l):
			continue
		var k := str(l.get_meta("kind"))
		var t := ""
		match k:
			"ammo":
				t = "--" if reloading else "%02d" % n
			"cap":
				t = "/%d" % mag
			"state":
				t = "RELOAD" if reloading else ("LOW" if low else "SYNC")
			"bar":
				var segs := 10
				var on := int(ceil(frac * segs))
				t = "|".repeat(on) + ".".repeat(segs - on)
			"zoom":
				t = "2.0x"
		if l.text != t:
			l.text = t
		l.modulate = Color(col.r, col.g, col.b, col.a * flick)


static var _patterns: Dictionary = {}


## Tactile surface: a generated normal map (stipple dots, honeycomb, diamond checkering, cloth tape), triplanar.
static func pattern_mat(kind: String, col: Color) -> StandardMaterial3D:
	var key := kind + col.to_html()
	if _patterns.has(key):
		return _patterns[key]
	var tk := "tex_" + kind
	if not _patterns.has(tk):
		var n := 96
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var hts := PackedFloat32Array()
		hts.resize(n * n)
		match kind:
			"stipple":
				for k: int in 260:
					var c := Vector2(rng.randf() * n, rng.randf() * n)
					var r := rng.randf_range(1.5, 3.2)
					for y: int in range(int(c.y - r - 1), int(c.y + r + 2)):
						for x: int in range(int(c.x - r - 1), int(c.x + r + 2)):
							var d := Vector2(x, y).distance_to(c)
							if d < r:
								var idx := posmod(y, n) * n + posmod(x, n)
								hts[idx] = maxf(hts[idx], 1.0 - d / r)
			"honeycomb":
				for y: int in n:
					for x: int in n:
						var p := Vector2(x, y) / 12.0
						var q := Vector2(p.x * 1.1547, p.y + p.x * 0.57735)
						var f := Vector2(fposmod(q.x, 1.0), fposmod(q.y, 1.0)) - Vector2(0.5, 0.5)
						hts[y * n + x] = clampf(1.0 - (absf(f.x) + absf(f.y)) * 1.6, 0.0, 1.0)
			"checker":
				for y: int in n:
					for x: int in n:
						var u := fposmod((x + y) / 12.0, 1.0) - 0.5
						var v := fposmod((x - y) / 12.0, 1.0) - 0.5
						hts[y * n + x] = 1.0 - maxf(absf(u), absf(v)) * 2.0
			_:   # tape / cloth weave
				for y: int in n:
					for x: int in n:
						hts[y * n + x] = 0.5 + 0.25 * sin(x * 1.1) * sin(y * 0.35) + 0.25 * sin(y * 1.1 + 1.3) * sin(x * 0.35) + rng.randf() * 0.15
		for y: int in n:
			for x: int in n:
				var h := hts[y * n + x]
				img.set_pixel(x, y, Color(h, h, h))
		img.bump_map_to_normal_map(5.0 if kind != "tape" else 2.0)
		img.generate_mipmaps()
		_patterns[tk] = ImageTexture.create_from_image(img)
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.9
	m.normal_enabled = true
	m.normal_texture = _patterns[tk]
	m.normal_scale = 1.2
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * (55.0 if kind != "tape" else 90.0)
	_patterns[key] = m
	return m


## Tape wraps, stippling and pull tabs on the fitted magazine.
static func _mag_dress(model: Node3D, mag_key: String, gm: Dictionary, att: String) -> void:
	if att != "tapemag" and att != "stipplemag" and att != "pulltab":
		return
	var mag := model.find_child(mag_key, false, false) as MeshInstance3D
	if mag == null:
		return
	var prof: Array = (gm.get("mag_prof", {}) as Dictionary).get(mag_key, [])
	if att == "stipplemag":
		var sm := pattern_mat("stipple", Color(0.12, 0.12, 0.125))
		if mag.mesh != null:
			for i: int in mag.mesh.get_surface_count():
				var mt := mag.mesh.surface_get_material(i)
				if mt != null and (mt.resource_name == "polymer" or mt.resource_name == "plum" or mt.resource_name == "steel"):
					mag.set_surface_override_material(i, sm)
		return
	if prof.size() < 3:
		return
	var inv := mag.transform.affine_inverse()
	if att == "tapemag":
		var tape := pattern_mat("tape", Color(0.35, 0.33, 0.22))
		for idx: int in [1, prof.size() - 3]:
			var r: Array = prof[idx]
			var zc := (float(r[1]) + float(r[2])) * 0.5
			var band := _bx_mi(Vector3(float(r[3]) * 2.0 + 0.0056, 0.016, float(r[2]) - float(r[1]) + 0.0034), tape, inv * Vector3(0, float(r[0]), zc))
			mag.add_child(band)
		var last: Array = prof[prof.size() - 1]
		mag.add_child(_bx_mi(Vector3(0.006, 0.022, 0.003), tape, inv * Vector3(0, float(last[0]) - 0.012, float(last[1]) - 0.002), Vector3(0.3, 0, 0)))   # pull loop
	else:   # pull tab
		var lastp: Array = prof[prof.size() - 1]
		var red := Game.flat_mat(Color(0.75, 0.12, 0.1), 0.8)
		mag.add_child(_bx_mi(Vector3(0.014, 0.003, 0.026), red, inv * Vector3(0, float(lastp[0]) - 0.011, (float(lastp[1]) + float(lastp[2])) * 0.5)))
		mag.add_child(_bx_mi(Vector3(0.012, 0.016, 0.004), red, inv * Vector3(0, float(lastp[0]) - 0.019, float(lastp[2]) + 0.006), Vector3(-0.4, 0, 0)))


## Non-round suppressors: a big box can, a flat slab and a hexagonal core.
static func _shaped_can(kind: String, pistol: bool) -> Node3D:
	var d: Array = SHAPED_CANS[kind]
	var ln := float(d[0]) * (0.75 if pistol else 1.0)
	var hw := float(d[1])
	var hh := float(d[2])
	var n := Node3D.new()
	n.name = "can_" + kind
	var steel := surface_material("steel")
	var dark := Game.flat_mat(Color(0.03, 0.03, 0.035))
	if int(d[3]) == 6:
		n.add_child(_cyl_mi(hw, ln, steel, Vector3(0, 0, -ln * 0.5), Vector3(PI * 0.5, 0, 0), 6))
		n.add_child(_cyl_mi(hw * 1.06, 0.012, surface_material("polymer"), Vector3(0, 0, -0.006), Vector3(PI * 0.5, 0, 0), 6))
		for k: int in 4:
			n.add_child(_cyl_mi(hw * 1.012, 0.003, Game.glow_mat(Color(1.0, 0.55, 0.15), 1.6), Vector3(0, 0, -0.025 - k * (ln - 0.04) / 4.0), Vector3(PI * 0.5, 0, 0), 6))
	else:
		n.add_child(_bx_mi(Vector3(hw * 2.0, hh * 2.0, ln), steel, Vector3(0, 0, -ln * 0.5)))
		n.add_child(_bx_mi(Vector3(hw * 2.08, hh * 2.08, 0.012), surface_material("polymer"), Vector3(0, 0, -0.006)))
		for k2: int in 7:
			for sd: float in [-1.0, 1.0]:
				n.add_child(_bx_mi(Vector3(0.0008, hh * 1.3, 0.007), dark, Vector3(sd * hw * 1.004, 0, -0.022 - k2 * (ln - 0.035) / 7.0)))
		for sd2: float in [-1.0, 1.0]:
			n.add_child(_bx_mi(Vector3(0.0018, 0.0012, ln * 0.82), Game.glow_mat(Color(0.3, 0.95, 1.0), 1.5), Vector3(sd2 * hw * 0.62, hh * 1.004, -ln * 0.5)))
		n.add_child(_bx_mi(Vector3(hw * 1.2, 0.0009, ln * 0.7), Game.flat_mat(Color(0.03, 0.03, 0.035)), Vector3(0, hh * 1.003, -ln * 0.5)))
	n.add_child(_cyl_mi(minf(hw, hh) * 0.35, 0.002, dark, Vector3(0, 0, -ln - 0.0005), Vector3(PI * 0.5, 0, 0), 12))
	return n


## The magazine's real round count, double-stacked along the mag's curved centre line (full cartridges inside the
## mag body - the narrow window shows a slice of them). Rounds feed from the top; see update_mag_rounds().
static func _mag_rounds(model: Node3D, mag_key: String, gm: Dictionary, cap: int) -> Dictionary:
	var col = (gm.get("mag_win", {}) as Dictionary).get(mag_key, null)
	var mag := model.find_child(mag_key, false, false) as Node3D
	if not (col is Dictionary) or mag == null or cap <= 0:
		return {}
	var pts: Array = (col as Dictionary).get("pts", [])
	if pts.size() < 2:
		return {}
	var hw := float(col["hw"])
	var cl := float(col["len"])
	# arc length along the centre line
	var acc: Array = [0.0]
	for i: int in range(1, pts.size()):
		var p0: Array = pts[i - 1]
		var p1: Array = pts[i]
		acc.append(float(acc[i - 1]) + Vector2(float(p1[0]) - float(p0[0]), float(p1[1]) - float(p0[1])).length())
	var total := float(acc[acc.size() - 1])
	var pitch := (total - 0.006) / float(cap)
	var r := minf(0.0048, (4.0 * hw * hw + pitch * pitch) / (8.0 * hw) * 0.97)
	var dx := 0.0
	if pitch < 2.0 * r:
		dx = minf(sqrt(maxf(4.0 * r * r - pitch * pitch, 0.0)) * 0.5, hw - r)
	var mesh := _cartridge_mesh(r, cl)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = cap
	var inv := mag.transform.affine_inverse()
	var slots: Array = []
	for i: int in cap + 1:
		var sa := r + float(i) * pitch
		var j := 1
		while j < acc.size() - 1 and float(acc[j]) < sa:
			j += 1
		var q0: Array = pts[j - 1]
		var q1: Array = pts[j]
		var t := clampf((sa - float(acc[j - 1])) / maxf(float(acc[j]) - float(acc[j - 1]), 1e-6), 0.0, 1.0)
		var y := lerpf(float(q0[0]), float(q1[0]), t)
		var z := lerpf(float(q0[1]), float(q1[1]), t)
		var tilt := lerpf(float(q0[2]), float(q1[2]), t)
		var x := dx * (1.0 if i % 2 == 0 else -1.0)
		var tr := inv * Transform3D(Basis(Vector3.RIGHT, tilt), Vector3(x, y, z))
		slots.append(tr)
		if i < cap:
			mm.set_instance_transform(i, tr)
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "rounds"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mag.add_child(mmi)
	var fol := MeshInstance3D.new()            # follower: sits right under the last round, rides up as you fire
	fol.name = "follower"
	var fb := BoxMesh.new()
	fb.size = Vector3(hw * 1.9, 0.003, cl * 0.92)
	fol.mesh = fb
	fol.material_override = Game.glow_mat(Color(1.0, 0.45, 0.1), 0.5)
	fol.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mag.add_child(fol)
	return {"mm": mm, "slots": slots, "follower": fol, "cap": cap, "r": r, "pitch": pitch, "shown": -1}


## One full cartridge along local z: case head (rim) at +z, straight case, shoulder, neck, copper bullet at -z.
static var _cart_cache: Dictionary = {}
static func _cartridge_mesh(r: float, cl: float) -> ArrayMesh:
	var key := "%.5f_%.5f" % [r, cl]
	if _cart_cache.has(key):
		return _cart_cache[key]
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.86, 0.66, 0.3)
	brass.metallic = 0.95
	brass.roughness = 0.25
	var head := StandardMaterial3D.new()
	head.albedo_color = Color(0.5, 0.36, 0.18)
	head.metallic = 0.9
	head.roughness = 0.4
	var copper := StandardMaterial3D.new()
	copper.albedo_color = Color(0.78, 0.42, 0.24)
	copper.metallic = 0.9
	copper.roughness = 0.3
	var zr := cl * 0.5
	var case_l := cl * 0.6
	# [material, rear radius, front radius, length, centre z]
	var parts := [
		[head, r * 1.0, r * 1.0, cl * 0.035, zr - cl * 0.0175],
		[head, r * 0.82, r * 0.82, cl * 0.03, zr - cl * 0.05],                   # extractor groove
		[brass, r * 0.98, r * 0.93, case_l, zr - cl * 0.065 - case_l * 0.5],
		[brass, r * 0.93, r * 0.58, cl * 0.07, zr - cl * 0.065 - case_l - cl * 0.035],
		[brass, r * 0.58, r * 0.58, cl * 0.08, zr - cl * 0.065 - case_l - cl * 0.07 - cl * 0.04],
	]
	var z_tip0 := zr - cl * 0.065 - case_l - cl * 0.15
	var nose_l := z_tip0 + zr          # what is left down to the tip at -cl/2
	var am := ArrayMesh.new()
	var by_mat := {brass: [], head: [], copper: []}
	for pt: Array in parts:
		(by_mat[pt[0]] as Array).append(pt)
	# copper ogive in three steps so it reads as a pointed bullet
	var steps := [[0.56, 0.5, 0.4], [0.5, 0.36, 0.33], [0.36, 0.12, 0.27]]
	var zc := z_tip0
	for st: Array in steps:
		var ln := nose_l * float(st[2])
		(by_mat[copper] as Array).append([copper, r * float(st[0]), r * float(st[1]), ln, zc - ln * 0.5])
		zc -= ln
	for m: StandardMaterial3D in [brass, head, copper]:
		var stool := SurfaceTool.new()
		stool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for pt2: Array in by_mat[m]:
			var cm := CylinderMesh.new()
			cm.top_radius = float(pt2[1])
			cm.bottom_radius = float(pt2[2])
			cm.height = float(pt2[3])
			cm.radial_segments = 10
			cm.rings = 1
			stool.append_from(cm, 0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, float(pt2[4]))))
		stool.set_material(m)
		stool.commit(am)
	_cart_cache[key] = am
	return am


## frac = rounds left / capacity. Exactly that many rounds stay in the stack (top-fed), the follower sits under them.
static func update_mag_rounds(d: Dictionary, frac: float) -> void:
	if d.is_empty():
		return
	var cap := int(d["cap"])
	var show := clampi(int(round(clampf(frac, 0.0, 1.0) * cap)), 0, cap)
	if show == int(d["shown"]):
		return
	d["shown"] = show
	(d["mm"] as MultiMesh).visible_instance_count = show
	# the spring keeps the stack pressed to the feed lips: remaining rounds hold the top slots, follower right under
	var slots: Array = d["slots"]
	var fol: MeshInstance3D = d["follower"]
	var ft: Transform3D = slots[show]
	var rise := (float(d["pitch"]) - float(d["r"]) - 0.0016) if show > 0 else 0.0
	ft = ft.translated_local(Vector3(0, rise, 0))
	ft.origin.x = 0.0
	fol.transform = ft


const HOLO_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
uniform float frac = 1.0;
uniform float segs = 30.0;
uniform vec4 col : source_color = vec4(0.3, 1.0, 1.0, 1.0);
uniform float alpha = 1.0;
uniform float glitch = 0.0;
float h1(float x) { return fract(sin(x * 91.17) * 43758.55); }
void fragment() {
	vec2 uv = UV;
	float t = floor(TIME * 24.0);
	// EMP glitch: torn rows, jitter and drop-outs
	float row = floor(uv.y * 14.0);
	uv.x += (h1(row + t) - 0.5) * 0.25 * glitch * step(0.6, h1(row * 3.1 + t));
	float drop = step(1.0 - glitch * 0.7, h1(t + 7.0));
	float a = 0.0;
	vec3 c = col.rgb;
	// faint panel with scanlines
	float scan = 0.55 + 0.45 * sin(uv.y * 160.0 - TIME * 6.0);
	a += 0.06 * scan;
	// frame corners
	vec2 e = min(uv, 1.0 - uv);
	float frame = step(min(e.x * 2.2, e.y), 0.035) * step(max(e.x * 2.2, e.y), 0.22);
	a += frame * 0.8;
	// segmented magazine bar along the bottom
	if (uv.y > 0.70 && uv.y < 0.88 && uv.x > 0.06 && uv.x < 0.94) {
		float bx = (uv.x - 0.06) / 0.88;
		float n = clamp(segs, 1.0, 60.0);
		float cell = fract(bx * n);
		float idx = floor(bx * n);
		float on = step(idx + 0.5, frac * n);
		float gap = step(0.18, cell) * step(cell, 0.88);
		float low = 1.0 - smoothstep(0.15, 0.35, frac);
		c = mix(col.rgb, vec3(1.0, 0.22, 0.32), low);
		a += gap * (on * 0.95 + (1.0 - on) * 0.12);
	}
	// edge glow underline
	a += smoothstep(0.03, 0.0, abs(uv.y - 0.94)) * 0.35;
	// tinted dark glass behind everything so the readout holds up against neon and bloom
	float f = clamp(a, 0.0, 1.0);
	ALBEDO = mix(vec3(0.0, 0.035, 0.05), c * 1.05, smoothstep(0.05, 0.5, f));
	ALPHA = max(f, 0.42) * alpha * (1.0 - drop) * (0.88 + 0.12 * sin(TIME * 37.0));
}
"""
static var _holo_shader: Shader = null


## Floating holographic ammo readout that projects out from the side of the receiver:
## a big round count, the magazine size, and a segmented bar that drains with each shot.
static func _ammo_holo(gm: Dictionary, eye: Vector3, pistol: bool, rear: Vector3 = Vector3.INF) -> Node3D:
	if _holo_shader == null:
		_holo_shader = Shader.new()
		_holo_shader.code = HOLO_SHADER
	var emit := _vec(gm["display"]) * BULK
	var root := Node3D.new()
	root.name = "ammo_holo"
	var w := 0.05
	var h := 0.026
	var p: Vector3
	if pistol and rear != Vector3.INF:
		# pistols: a small screen projected flat against the back of the slide, under the rear sight,
		# so it sits in plain view below the sight picture instead of floating over it
		w = 0.032
		h = 0.0165
		p = rear + Vector3(0, -0.0105 - h * 0.5, 0.007)
		emit = p + Vector3(0, h * 0.5 + 0.003, -0.006)
	else:
		# rifles: down and to the left of the sight line, close enough to stay fully on screen in ADS
		# (about 17 degrees left, 9 degrees down from the eye)
		p = eye + Vector3(-0.054, -0.029, -0.17)
	var to_eye := eye - p
	var b := Basis.looking_at(-to_eye.normalized(), Vector3.UP)
	root.transform = Transform3D(b, p)
	root.set_meta("w", w)
	var ls := w / 0.058          # label scale
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	var pm := ShaderMaterial.new()
	pm.shader = _holo_shader
	pm.render_priority = 20
	var panel := MeshInstance3D.new()
	panel.name = "panel"
	panel.mesh = q
	panel.material_override = pm
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(panel)
	var num := Label3D.new()
	num.name = "num"
	num.text = "30"
	num.font_size = 64
	num.pixel_size = 0.00021 * ls
	num.outline_size = 10
	num.outline_modulate = Color(0.0, 0.05, 0.08, 0.85)
	num.modulate = Color(0.45, 1.0, 1.0)
	num.shaded = false
	num.double_sided = true
	num.no_depth_test = true
	num.render_priority = 22
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	num.position = Vector3(-w * 0.42, h * 0.12, 0.0005)
	root.add_child(num)
	var cap := Label3D.new()
	cap.name = "cap"
	cap.text = "/30"
	cap.font_size = 32
	cap.pixel_size = 0.00021 * ls
	cap.outline_size = 8
	cap.outline_modulate = Color(0.0, 0.05, 0.08, 0.85)
	cap.modulate = Color(0.45, 1.0, 1.0, 0.6)
	cap.shaded = false
	cap.double_sided = true
	cap.no_depth_test = true
	cap.render_priority = 22
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cap.position = Vector3(w * 0.42, h * 0.06, 0.0005)
	root.add_child(cap)
	var res := cap.duplicate() as Label3D
	res.name = "res"
	res.text = "+90"
	res.font_size = 22
	res.position = Vector3(w * 0.42, h * 0.31, 0.0005)
	root.add_child(res)
	# projector beam from the emitter on the receiver to the panel edges
	var local_emit := root.transform.affine_inverse() * emit
	var corners := [Vector3(-w * 0.5, -h * 0.5, 0), Vector3(w * 0.5, -h * 0.5, 0), Vector3(w * 0.5, h * 0.5, 0), Vector3(-w * 0.5, h * 0.5, 0)]
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	for k: int in 4:
		verts.append_array(PackedVector3Array([local_emit, corners[k], corners[(k + 1) % 4]]))
		cols.append_array(PackedColorArray([Color(0.4, 1, 1, 0.5), Color(0.4, 1, 1, 0.0), Color(0.4, 1, 1, 0.0)]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_COLOR] = cols
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.vertex_color_use_as_albedo = true
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bm.no_depth_test = true
	bm.render_priority = 19
	var beam := MeshInstance3D.new()
	beam.name = "beam"
	beam.mesh = am
	beam.material_override = bm
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(beam)
	# emitter lens on the receiver
	var lens := MeshInstance3D.new()
	var lm := SphereMesh.new()
	lm.radius = 0.0028
	lm.height = 0.0056
	lens.mesh = lm
	lens.material_override = neon_material()
	lens.position = local_emit
	root.add_child(lens)
	return root


## Updates a holo counter: rounds, magazine size, reloading, EMP glitch (0..1) and fade (0..1).
static func update_holo(holo: Node3D, n: int, mag: int, reloading: bool, glitch: float, fade: float, reserve: int = -1) -> void:
	if holo == null:
		return
	var res := holo.get_node_or_null("res") as Label3D
	var num: Label3D = holo.get_node("num")
	var cap: Label3D = holo.get_node("cap")
	var panel: MeshInstance3D = holo.get_node("panel")
	var beam: MeshInstance3D = holo.get_node("beam")
	var frac := clampf(float(n) / float(maxi(mag, 1)), 0.0, 1.0)
	var low := n <= mag / 4
	var col := Color(1.0, 0.3, 0.4) if low else Color(0.45, 1.0, 1.0)
	var t := ("%02d" % n) if not reloading else "--"
	if n == 0 and not reloading:
		t = "00"
	if num.text != t:
		num.text = t
	var ct := "/%d" % mag if not reloading else "RELOAD"
	if cap.text != ct:
		cap.text = ct
	var vis := 1.0 - glitch * (1.0 if randf() < glitch * 0.6 else 0.3)
	num.modulate = Color(col.r, col.g, col.b, vis * fade)
	cap.modulate = Color(col.r, col.g, col.b, 0.6 * vis * fade)
	if res != null:
		res.visible = reserve >= 0
		var rt := "+%d" % reserve
		if res.text != rt:
			res.text = rt
		res.modulate = Color(col.r, col.g, col.b, 0.45 * vis * fade) if reserve > 0 else Color(1.0, 0.3, 0.4, 0.7 * vis * fade)
	var hw2: float = float(holo.get_meta("w", 0.058))
	num.position.x = -hw2 * 0.42 + (randf() - 0.5) * 0.1 * hw2 * glitch
	var pm := panel.material_override as ShaderMaterial
	pm.set_shader_parameter("frac", frac if not reloading else 0.0)
	pm.set_shader_parameter("segs", float(mini(mag, 40)))
	pm.set_shader_parameter("col", col)
	pm.set_shader_parameter("glitch", glitch)
	pm.set_shader_parameter("alpha", fade)
	beam.visible = glitch < 0.5 or randf() < 0.3


## Combined local AABB of a node's meshes, in the space of `space`.
static func _node_aabb(n: Node3D, space: Node3D) -> AABB:
	var out := AABB()
	var first := true
	var ms: Array = []
	_walk_meshes(n, ms)
	for mi: MeshInstance3D in ms:
		if mi.mesh == null:
			continue
		var xf := space.global_transform.affine_inverse() * mi.global_transform if mi.is_inside_tree() else _rel_xf(mi, space)
		var bb := xf * mi.get_aabb()
		out = bb if first else out.merge(bb)
		first = false
	return out


static func _rel_xf(n: Node3D, space: Node3D) -> Transform3D:
	var xf := n.transform
	var p := n.get_parent()
	while p != null and p != space and p is Node3D:
		xf = (p as Node3D).transform * xf
		p = p.get_parent()
	return xf


static var _bevel_cache: Dictionary = {}


## Box with chamfered edges and corners (so procedural parts catch highlights like machined parts). Cached by size.
static func bevel_box(sz: Vector3) -> Mesh:
	var b := minf(0.0011, minf(sz.x, minf(sz.y, sz.z)) * 0.22)
	if b < 0.00015:
		var bm := BoxMesh.new()
		bm.size = sz
		return bm
	var key := "%.5f_%.5f_%.5f" % [sz.x, sz.y, sz.z]
	if _bevel_cache.has(key):
		return _bevel_cache[key]
	var h := sz * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces: Array = []
	var P := func(axis: int, sx: float, sy: float, sz2: float) -> Vector3:
		var v := Vector3(sx * (h.x - b), sy * (h.y - b), sz2 * (h.z - b))
		if axis == 0:
			v.x = sx * h.x
		elif axis == 1:
			v.y = sy * h.y
		else:
			v.z = sz2 * h.z
		return v
	for s1: float in [-1.0, 1.0]:
		faces.append([P.call(0, s1, -1, -1), P.call(0, s1, 1, -1), P.call(0, s1, 1, 1), P.call(0, s1, -1, 1)])
		faces.append([P.call(1, -1, s1, -1), P.call(1, 1, s1, -1), P.call(1, 1, s1, 1), P.call(1, -1, s1, 1)])
		faces.append([P.call(2, -1, -1, s1), P.call(2, 1, -1, s1), P.call(2, 1, 1, s1), P.call(2, -1, 1, s1)])
		for s2: float in [-1.0, 1.0]:
			faces.append([P.call(0, s1, s2, -1), P.call(0, s1, s2, 1), P.call(1, s1, s2, 1), P.call(1, s1, s2, -1)])
			faces.append([P.call(1, -1, s1, s2), P.call(1, 1, s1, s2), P.call(2, 1, s1, s2), P.call(2, -1, s1, s2)])
			faces.append([P.call(0, s1, -1, s2), P.call(0, s1, 1, s2), P.call(2, s1, 1, s2), P.call(2, s1, -1, s2)])
			for s3: float in [-1.0, 1.0]:
				faces.append([P.call(0, s1, s2, s3), P.call(1, s1, s2, s3), P.call(2, s1, s2, s3)])
	for f: Array in faces:
		var c := Vector3.ZERO
		for v: Vector3 in f:
			c += v
		c /= float(f.size())
		var n := ((f[1] as Vector3) - (f[0] as Vector3)).cross((f[2] as Vector3) - (f[0] as Vector3)).normalized()
		if n.dot(c) < 0.0:
			f.reverse()
			n = -n
		for k: int in range(1, f.size() - 1):
			for v2: Vector3 in [f[0], f[k + 1], f[k]]:
				st.set_normal(n)
				st.set_uv(Vector2(v2.x + v2.z, v2.y) * 40.0)
				st.add_vertex(v2)
	var mesh := st.commit()
	_bevel_cache[key] = mesh
	return mesh


static func _bx_mi(sz: Vector3, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = bevel_box(sz)
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _cyl_mi(r: float, h: float, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO, segs: int = 16) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = segs
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Integral suppressor shroud around the end of the barrel (origin at the bare muzzle, -Z forward).
static func _integral_shroud(kind: String, dims: Array) -> Node3D:
	var n := Node3D.new()
	n.name = "barrel_integral"
	var back := float(dims[0])
	var fwd := float(dims[1])
	var r := float(dims[2])
	var ln := back + fwd
	var zc := (back - fwd) * 0.5
	var Z := Vector3(PI * 0.5, 0, 0)
	if kind == "intsup_box":
		n.add_child(_bx_mi(Vector3(r * 2.0, r * 1.7, ln), surface_material("steel"), Vector3(0, 0, zc)))
		for k: int in 6:
			for sd: float in [-1.0, 1.0]:
				n.add_child(_bx_mi(Vector3(0.0008, r * 1.2, 0.008), Game.flat_mat(Color(0.03, 0.03, 0.035)), Vector3(sd * r * 1.005, 0, back - 0.03 - k * (ln - 0.05) / 6.0)))
		n.add_child(_bx_mi(Vector3(r * 2.05, r * 1.75, 0.006), surface_material("polymer"), Vector3(0, 0, back - 0.004)))
		for sd3: float in [-1.0, 1.0]:
			n.add_child(_bx_mi(Vector3(0.0018, 0.0012, ln * 0.8), Game.glow_mat(Color(0.3, 0.95, 1.0), 1.6), Vector3(sd3 * r * 0.6, r * 0.853, zc)))
		return n
	n.add_child(_cyl_mi(r, ln, surface_material("steel"), Vector3(0, 0, zc), Z, 22))
	n.add_child(_cyl_mi(r * 1.08, 0.012, surface_material("rubber"), Vector3(0, 0, back - 0.006), Z, 22))     # rear collar
	n.add_child(_cyl_mi(r * 1.04, 0.008, surface_material("steel"), Vector3(0, 0, -fwd + 0.004), Z, 22))     # end cap
	n.add_child(_cyl_mi(r * 0.35, 0.002, Game.flat_mat(Color(0.02, 0.02, 0.02), 0.0, 1.0), Vector3(0, 0, -fwd - 0.0005), Z, 12))
	# vent slots / glow lines so each can reads differently
	var glow := Game.glow_mat(Color(0.3, 0.95, 1.0) if kind != "intsup_cqb" else Color(1.0, 0.35, 0.7), 1.8)
	var lines := 3 if kind == "intsup_cqb" else (5 if kind == "intsup_dmr" else 4)
	for k: int in lines:
		var z := back - 0.025 - k * (ln - 0.04) / float(lines)
		n.add_child(_cyl_mi(r * 1.015, 0.0025, glow, Vector3(0, 0, z), Z, 22))
	for s: float in [-1.0, 1.0]:
		n.add_child(_bx_mi(Vector3(0.0015, r * 0.6, ln * 0.55), surface_material("polymer"), Vector3(s * r * 0.98, 0, zc)))
	return n


## Left-side rail modules (built at the mount, pointing down -Z).
static func _side_module(kind: String) -> Node3D:
	var n := Node3D.new()
	n.name = "side_" + kind
	var body_m := surface_material("polymer")
	var metal := surface_material("steel")
	var X := Vector3(0, 0, PI * 0.5)
	var Z := Vector3(PI * 0.5, 0, 0)
	n.add_child(_bx_mi(Vector3(0.006, 0.014, 0.03), metal, Vector3(0.0, 0, 0)))            # rail clamp
	match kind:
		"peq":
			n.add_child(_bx_mi(Vector3(0.026, 0.03, 0.068), body_m, Vector3(-0.016, 0.002, -0.005)))
			n.add_child(_bx_mi(Vector3(0.022, 0.006, 0.05), metal, Vector3(-0.016, 0.019, -0.005)))
			for k: int in 2:
				var lens := _cyl_mi(0.0055, 0.004, Game.glow_mat(Color(0.2, 1.0, 0.3) if k == 0 else Color(1.0, 0.2, 0.2), 2.4), Vector3(-0.016 + (k - 0.5) * 0.012, 0.004, -0.04), Z, 12)
				n.add_child(lens)
			n.add_child(_bx_mi(Vector3(0.002, 0.004, 0.03), neon_material(), Vector3(-0.0295, 0.008, -0.004)))
		"sidelight":
			n.add_child(_cyl_mi(0.011, 0.11, body_m, Vector3(-0.016, 0.0, -0.01), Z, 18))
			n.add_child(_cyl_mi(0.0135, 0.028, metal, Vector3(-0.016, 0.0, -0.07), Z, 18))
			n.add_child(_cyl_mi(0.0115, 0.002, Game.glow_mat(Color(1.0, 0.97, 0.85), 3.0), Vector3(-0.016, 0.0, -0.085), Z, 18))
			n.add_child(_bx_mi(Vector3(0.008, 0.01, 0.014), surface_material("rubber"), Vector3(-0.016, 0.0, 0.05)))
		"rangefinder":
			n.add_child(_bx_mi(Vector3(0.024, 0.034, 0.06), body_m, Vector3(-0.015, 0.004, 0.0)))
			n.add_child(_cyl_mi(0.008, 0.01, metal, Vector3(-0.015, 0.012, -0.034), Z, 14))
			n.add_child(_cyl_mi(0.0065, 0.002, Game.glow_mat(Color(1.0, 0.3, 0.2), 2.0), Vector3(-0.015, 0.012, -0.04), Z, 14))
			n.add_child(_bx_mi(Vector3(0.0015, 0.016, 0.03), Game.glow_mat(Color(1.0, 0.55, 0.15), 1.6), Vector3(-0.0275, 0.004, 0.006)))
		"holomarker":
			n.add_child(_bx_mi(Vector3(0.02, 0.026, 0.05), body_m, Vector3(-0.013, 0.0, 0.0)))
			n.add_child(_cyl_mi(0.009, 0.003, Game.glow_mat(Color(1.0, 0.3, 0.8), 2.6), Vector3(-0.013, 0.0, -0.027), Z, 18))
			var ring := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.0085
			tm.outer_radius = 0.0105
			ring.mesh = tm
			ring.material_override = Game.glow_mat(Color(1.0, 0.3, 0.8), 2.2)
			ring.position = Vector3(-0.013, 0.0, -0.033)
			ring.rotation = Z
			n.add_child(ring)
		"smartlink":
			n.add_child(_bx_mi(Vector3(0.022, 0.03, 0.075), metal, Vector3(-0.014, 0.003, -0.002)))
			for k2: int in 4:
				n.add_child(_bx_mi(Vector3(0.0015, 0.022, 0.003), neon_material(), Vector3(-0.0255, 0.003, -0.026 + k2 * 0.016)))
			n.add_child(_cyl_mi(0.003, 0.03, surface_material("rubber"), Vector3(-0.014, -0.009, 0.05), Vector3(PI * 0.5, 0, 0), 10))   # data cable
			n.add_child(_bx_mi(Vector3(0.012, 0.012, 0.012), Game.glow_mat(Color(0.3, 0.9, 1.0), 2.0), Vector3(-0.014, 0.02, -0.025)))
		"strobe":
			n.add_child(_cyl_mi(0.012, 0.07, body_m, Vector3(-0.017, 0.0, -0.005), Z, 6))      # hex body
			n.add_child(_cyl_mi(0.0135, 0.012, metal, Vector3(-0.017, 0.0, -0.045), Z, 6))
			n.add_child(_cyl_mi(0.012, 0.002, Game.glow_mat(Color(0.85, 0.9, 1.0), 4.0), Vector3(-0.017, 0.0, -0.052), Z, 6))
			n.add_child(_bx_mi(Vector3(0.006, 0.006, 0.006), Game.glow_mat(Color(1.0, 0.2, 0.2), 2.0), Vector3(-0.017, 0.013, 0.02)))
		"thermalpip":
			n.add_child(_bx_mi(Vector3(0.03, 0.036, 0.07), body_m, Vector3(-0.019, 0.006, 0.0)))
			n.add_child(_cyl_mi(0.012, 0.016, metal, Vector3(-0.019, 0.006, -0.042), Z, 18))
			n.add_child(_cyl_mi(0.0105, 0.002, Game.glow_mat(Color(1.0, 0.5, 0.1), 1.6), Vector3(-0.019, 0.006, -0.0505), Z, 18))
			n.add_child(_bx_mi(Vector3(0.0015, 0.02, 0.04), Game.glow_mat(Color(1.0, 0.75, 0.2), 1.4), Vector3(-0.0345, 0.006, 0.004)))
		"recoilfield":
			n.add_child(_bx_mi(Vector3(0.018, 0.022, 0.05), metal, Vector3(-0.012, 0.0, 0.0)))
			for k3: int in 3:
				var rr := MeshInstance3D.new()
				var rt := TorusMesh.new()
				rt.inner_radius = 0.006 + k3 * 0.004
				rt.outer_radius = 0.0075 + k3 * 0.004
				rr.mesh = rt
				rr.material_override = Game.glow_mat(Color(0.6, 0.4, 1.0), 2.2 - k3 * 0.5)
				rr.position = Vector3(-0.023 - k3 * 0.004, 0.0, -0.01 + k3 * 0.012)
				rr.rotation = Vector3(0, 0, PI * 0.5)
				n.add_child(rr)
	return n


## Stock accessory fitted to the stock's bounding box (z+ is the butt end).
static func _stock_mod(kind: String, bb: AABB) -> Node3D:
	var n := Node3D.new()
	n.name = "stockmod_" + kind
	var c := bb.get_center()
	var rear := bb.end.z
	var top := bb.end.y
	var hw := bb.size.x * 0.5
	match kind:
		"recoilpad":
			n.add_child(_bx_mi(Vector3(bb.size.x * 1.08, bb.size.y * 0.92, 0.022), surface_material("rubber"), Vector3(c.x, c.y, rear + 0.01)))
			for k: int in 4:
				n.add_child(_bx_mi(Vector3(bb.size.x * 1.1, 0.002, 0.016), surface_material("polymer"), Vector3(c.x, c.y - bb.size.y * 0.3 + k * bb.size.y * 0.2, rear + 0.012)))
		"cheekriser":
			n.add_child(_bx_mi(Vector3(maxf(hw * 1.6, 0.026), 0.016, 0.085), surface_material("polymer"), Vector3(c.x, top + 0.007, rear - 0.075)))
			n.add_child(_bx_mi(Vector3(0.002, 0.012, 0.07), neon_material(), Vector3(c.x - maxf(hw * 0.8, 0.013) - 0.001, top + 0.006, rear - 0.075)))
		"shellcuff":
			var cm := _bx_mi(Vector3(0.006, bb.size.y * 0.7, 0.07), surface_material("rubber"), Vector3(bb.position.x - 0.003, c.y, rear - 0.08))
			n.add_child(cm)
			for k2: int in 5:
				n.add_child(_cyl_mi(0.0045, 0.024, Game.flat_mat(Color(0.75, 0.55, 0.2), 0.35, 0.8), Vector3(bb.position.x - 0.008, c.y, rear - 0.105 + k2 * 0.0125), Vector3.ZERO, 10))
		"counterweight":
			n.add_child(_bx_mi(Vector3(maxf(bb.size.x, 0.024), 0.022, 0.06), surface_material("steel"), Vector3(c.x, bb.position.y - 0.012, rear - 0.05)))
			for k3: int in 4:
				n.add_child(_bx_mi(Vector3(0.004, 0.006, 0.008), Game.glow_mat(Color(0.3, 1.0, 0.4) if k3 < 3 else Color(0.2, 0.25, 0.2), 2.0), Vector3(bb.position.x - 0.0005, bb.position.y - 0.012, rear - 0.07 + k3 * 0.012)))
		"gyro":
			var gp := Vector3(bb.position.x - 0.012, c.y, rear - 0.07)
			n.add_child(_cyl_mi(0.022, 0.012, surface_material("steel"), gp, Vector3(0, 0, PI * 0.5), 24))
			var ring := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.017
			tm.outer_radius = 0.02
			tm.rings = 24
			ring.mesh = tm
			ring.material_override = neon_material()
			ring.position = gp + Vector3(-0.007, 0, 0)
			ring.rotation = Vector3(0, 0, PI * 0.5)
			n.add_child(ring)
		"slingswivel":
			var sp := Vector3(bb.position.x - 0.004, bb.position.y + 0.01, rear - 0.03)
			n.add_child(_bx_mi(Vector3(0.006, 0.012, 0.016), surface_material("steel"), sp))
			var loop := MeshInstance3D.new()
			var lt := TorusMesh.new()
			lt.inner_radius = 0.007
			lt.outer_radius = 0.009
			loop.mesh = lt
			loop.material_override = surface_material("steel")
			loop.position = sp + Vector3(-0.006, -0.008, 0)
			loop.rotation = Vector3(0, 0, PI * 0.5)
			n.add_child(loop)
			n.add_child(_bx_mi(Vector3(0.003, 0.05, 0.012), Game.flat_mat(Color(0.25, 0.27, 0.2), 0.0, 0.95), sp + Vector3(-0.007, -0.035, 0.004), Vector3(0.3, 0, 0)))
		"buttpack":
			n.add_child(_bx_mi(Vector3(maxf(bb.size.x * 1.25, 0.03), bb.size.y * 0.55, 0.05), surface_material("polymer"), Vector3(c.x, c.y - bb.size.y * 0.1, rear - 0.07)))
			for k4: int in 5:
				n.add_child(_bx_mi(Vector3(0.004, 0.004, 0.006), Game.glow_mat(Color(0.3, 1.0, 0.5) if k4 < 4 else Color(1.0, 0.4, 0.2), 2.0), Vector3(c.x - maxf(bb.size.x * 0.625, 0.015) - 0.001, c.y - bb.size.y * 0.1, rear - 0.088 + k4 * 0.009)))
		"monopod":
			var mp := Vector3(c.x, bb.position.y - 0.005, rear - 0.03)
			n.add_child(_bx_mi(Vector3(0.016, 0.012, 0.022), surface_material("steel"), mp))
			n.add_child(_cyl_mi(0.0055, 0.08, surface_material("steel"), mp + Vector3(0, -0.045, 0), Vector3.ZERO, 12))
			n.add_child(_cyl_mi(0.0085, 0.012, surface_material("rubber"), mp + Vector3(0, -0.088, 0), Vector3.ZERO, 12))
	return n


## Handguard upgrades: panels / shrouds fitted along the handguard (between the receiver and the muzzle end).
static func _handguard_mod(kind: String, gm: Dictionary) -> Node3D:
	var n := Node3D.new()
	n.name = "handguard_" + kind
	var mo := _vec(gm.get("mount_optic", [0, 0.04, -0.03]))
	var mu := _vec(gm.get("mount_under", [0, -0.021, -0.33]))
	var hand := _vec(gm.get("hand", [0, -0.02, -0.3]))
	var z0 := mo.z - 0.07
	var z1 := minf(mu.z - 0.07, hand.z - 0.11)
	var yc := (mo.y + mu.y) * 0.5 - 0.004
	var hh := maxf((mo.y - mu.y) * 0.5, 0.018)
	var hw := 0.0245
	var hg: Array = gm.get("hg", [])
	if hg.size() >= 5:
		# wrap the gun's real fore-end (measured from the model) so the panels sit on it, not through it
		z0 = minf(float(hg[1]) - 0.004, mo.z - 0.07)
		z1 = float(hg[0]) + 0.006
		yc = (float(hg[2]) + float(hg[3])) * 0.5
		hh = maxf((float(hg[3]) - float(hg[2])) * 0.5, 0.014)
		hw = float(hg[4]) + 0.0025
	var ln := absf(z0 - z1)
	var zc := (z0 + z1) * 0.5
	match kind:
		"mlok":
			for s: float in [-1.0, 1.0]:
				n.add_child(_bx_mi(Vector3(0.003, hh * 1.6, ln), surface_material("polymer"), Vector3(s * hw, yc, zc)))
				for k: int in int(ln / 0.03):
					n.add_child(_bx_mi(Vector3(0.0035, hh * 0.5, 0.014), surface_material("rubber"), Vector3(s * (hw + 0.0003), yc, z0 - 0.02 - k * 0.03)))
		"quadrail":
			for s2: float in [-1.0, 1.0]:
				n.add_child(_bx_mi(Vector3(0.008, 0.014, ln), surface_material("steel"), Vector3(s2 * (hw + 0.003), yc, zc)))
				for k2: int in int(ln / 0.01):
					n.add_child(_bx_mi(Vector3(0.011, 0.0035, 0.005), surface_material("steel"), Vector3(s2 * (hw + 0.003), yc + 0.008, z0 - 0.005 - k2 * 0.01)))
		"carbonguard":
			var cf := Game.flat_mat(Color(0.08, 0.08, 0.09), 0.3, 0.35)
			for s3: float in [-1.0, 1.0]:
				n.add_child(_bx_mi(Vector3(0.004, hh * 1.8, ln), cf, Vector3(s3 * hw, yc, zc)))
				n.add_child(_bx_mi(Vector3(0.0045, 0.002, ln * 0.9), Game.glow_mat(Color(0.8, 0.85, 0.9), 0.6), Vector3(s3 * hw, yc + hh * 0.7, zc)))
		"heatsink":
			var fin := surface_material("steel")
			var hot := Game.glow_mat(Color(1.0, 0.45, 0.12), 2.2)
			for s4: float in [-1.0, 1.0]:
				for k4: int in int(ln / 0.012):
					var z := z0 - 0.006 - k4 * 0.012
					n.add_child(_bx_mi(Vector3(0.01, hh * 1.7, 0.003), fin, Vector3(s4 * (hw + 0.003), yc, z)))
					n.add_child(_bx_mi(Vector3(0.002, hh * 1.3, 0.006), hot, Vector3(s4 * (hw - 0.0005), yc, z - 0.006)))
		"magguard":
			for k5: int in 3:
				var z5 := z0 - ln * (0.2 + k5 * 0.3)
				var ring := MeshInstance3D.new()
				var tm := TorusMesh.new()
				tm.inner_radius = hh * 1.15
				tm.outer_radius = hh * 1.15 + 0.006
				tm.rings = 24
				ring.mesh = tm
				ring.material_override = neon_material()
				ring.position = Vector3(0, yc, z5)
				ring.rotation = Vector3(PI * 0.5, 0, 0)
				n.add_child(ring)
				n.add_child(_bx_mi(Vector3(0.006, 0.01, 0.02), surface_material("steel"), Vector3(-hw - 0.003, yc + hh * 0.8, z5)))
		"shortguard":
			var ln2 := ln * 0.55
			var zc2 := z0 - ln2 * 0.5
			for s6: float in [-1.0, 1.0]:
				n.add_child(_bx_mi(Vector3(0.004, hh * 1.7, ln2), surface_material("polymer"), Vector3(s6 * hw, yc, zc2)))
			n.add_child(_bx_mi(Vector3(hw * 2.3, hh * 1.9, 0.008), surface_material("steel"), Vector3(0, yc, z0 - ln2)))      # end cap
		"extguard":
			var ext := 0.06
			for s7: float in [-1.0, 1.0]:
				n.add_child(_bx_mi(Vector3(0.0035, hh * 1.7, ln + ext), surface_material("steel"), Vector3(s7 * hw, yc, zc - ext * 0.5)))
				for k7: int in int((ln + ext) / 0.04):
					n.add_child(_bx_mi(Vector3(0.004, hh * 0.9, 0.018), Game.flat_mat(Color(0.03, 0.03, 0.035), 0.0, 1.0), Vector3(s7 * (hw + 0.0004), yc, z0 - 0.02 - k7 * 0.04)))
			n.add_child(_bx_mi(Vector3(0.012, 0.004, ln + ext), surface_material("steel"), Vector3(0, yc + hh * 0.95, zc - ext * 0.5)))
		"coolant":
			var tube := Game.glow_mat(Color(0.2, 1.0, 0.75), 1.4)
			for s8: float in [-1.0, 1.0]:
				n.add_child(_bx_mi(Vector3(0.005, hh * 1.8, ln), surface_material("steel"), Vector3(s8 * hw, yc, zc)))
				n.add_child(_cyl_mi(0.0045, ln * 0.95, tube, Vector3(s8 * (hw + 0.004), yc - hh * 0.4, zc), Vector3(PI * 0.5, 0, 0), 10))
			n.add_child(_cyl_mi(0.009, 0.03, surface_material("polymer"), Vector3(-hw - 0.01, yc + hh * 0.3, z0 - 0.02), Vector3(PI * 0.5, 0, 0), 14))   # pump
	return n


## Pistol grip replacements (a sleeve around the factory grip, raked like the original).
static func _grip_mod(kind: String, grip: Vector3, pistol: bool) -> Node3D:
	var n := Node3D.new()
	n.name = "grip_" + kind
	var rake := Vector3(-0.28 if not pistol else -0.2, 0, 0)
	var g := grip + Vector3(0, -0.006, 0.004)
	var sz := Vector3(0.031, 0.072, 0.04) if not pistol else Vector3(0.033, 0.07, 0.046)
	match kind:
		"rubbergrip":
			n.add_child(_bx_mi(sz, surface_material("rubber"), g, rake))
		"ergogrip":
			n.add_child(_bx_mi(sz, surface_material("polymer"), g, rake))
			n.add_child(_bx_mi(Vector3(sz.x * 1.08, sz.y * 0.5, sz.z * 0.55), surface_material("rubber"), g + Vector3(0, -0.006, 0.012), rake))   # palm swell
			for k: int in 3:
				n.add_child(_bx_mi(Vector3(sz.x * 1.05, 0.004, 0.006), surface_material("rubber"), g + Vector3(0, 0.016 - k * 0.017, -sz.z * 0.5), rake))
		"skelgrip":
			for s: float in [-1.0, 1.0]:
				n.add_child(_bx_mi(Vector3(0.004, sz.y, sz.z), surface_material("steel"), g + Vector3(s * sz.x * 0.5, 0, 0), rake))
			n.add_child(_bx_mi(Vector3(sz.x, 0.006, sz.z), surface_material("steel"), g + Vector3(0, -sz.y * 0.5, 0), rake))
		"stipplegrip":
			n.add_child(_bx_mi(sz, pattern_mat("stipple", Color(0.28, 0.26, 0.2)), g, rake))
			n.add_child(_bx_mi(Vector3(sz.x * 1.04, 0.004, sz.z * 1.04), surface_material("rubber"), g + Vector3(0, -sz.y * 0.47, 0), rake))
		"biogrip":
			n.add_child(_bx_mi(sz, surface_material("polymer"), g, rake))
			for s2: float in [-1.0, 1.0]:
				n.add_child(_bx_mi(Vector3(0.0015, sz.y * 0.7, 0.004), neon_material(), g + Vector3(s2 * (sz.x * 0.5 + 0.0005), 0, 0.008), rake))
			n.add_child(_bx_mi(Vector3(0.008, 0.008, 0.002), Game.glow_mat(Color(1.0, 0.25, 0.4), 2.5), g + Vector3(-sz.x * 0.5 - 0.001, 0.02, 0.0), rake))
		"tapegrip":
			n.add_child(_bx_mi(sz, surface_material("polymer"), g, rake))
			n.add_child(_bx_mi(Vector3(sz.x * 1.05, sz.y * 0.62, sz.z * 1.04), pattern_mat("tape", Color(0.09, 0.09, 0.1)), g + Vector3(0, 0.006, 0), rake))
		"checkgrip":
			n.add_child(_bx_mi(sz, pattern_mat("checker", Color(0.15, 0.13, 0.11)), g, rake))
			n.add_child(_bx_mi(Vector3(sz.x * 1.04, 0.004, sz.z * 1.04), surface_material("polymer"), g + Vector3(0, -sz.y * 0.47, 0), rake))
		"honeycomb":
			n.add_child(_bx_mi(sz, pattern_mat("honeycomb", Color(0.12, 0.13, 0.12)), g, rake))
			n.add_child(_bx_mi(Vector3(0.0012, sz.y * 0.6, 0.0035), neon_material(), g + Vector3(-sz.x * 0.5 - 0.0004, 0, sz.z * 0.42), rake))
		"vertgrip":
			n.add_child(_bx_mi(sz * Vector3(1.0, 1.05, 0.95), surface_material("polymer"), g + Vector3(0, -0.002, 0.004), Vector3(-0.06, 0, 0)))
			n.add_child(_bx_mi(Vector3(sz.x * 1.04, 0.006, sz.z), surface_material("rubber"), g + Vector3(0, -sz.y * 0.52, 0.004), Vector3(-0.06, 0, 0)))
		"palmshelf":
			n.add_child(_bx_mi(sz, surface_material("polymer"), g, rake))
			n.add_child(_bx_mi(Vector3(sz.x * 1.6, 0.008, sz.z * 1.3), surface_material("polymer"), g + Vector3(0, -sz.y * 0.5, 0.006), rake))
		"servogrip":
			n.add_child(_bx_mi(sz * Vector3(1.1, 1.0, 1.05), surface_material("steel"), g, rake))
			for k3: int in 3:
				n.add_child(_cyl_mi(0.005, sz.x * 1.25, surface_material("rubber"), g + Vector3(0, 0.018 - k3 * 0.018, -sz.z * 0.45), Vector3(0, 0, PI * 0.5), 10))
			n.add_child(_bx_mi(Vector3(0.0015, sz.y * 0.8, 0.003), Game.glow_mat(Color(1.0, 0.6, 0.1), 2.2), g + Vector3(-sz.x * 0.56, 0, 0.0), rake))
	return n


## Charging handle upgrades: a latch at the rear top of the receiver, reaching out to the left.
static func _charging_mod(kind: String, gm: Dictionary) -> Node3D:
	var n := Node3D.new()
	n.name = "charging_" + kind
	var mo := _vec(gm.get("mount_optic", [0, 0.04, -0.03]))
	var rear := _vec(gm.get("sight_rear", [0, mo.y + 0.02, mo.z + 0.09]))
	var p := Vector3(0, mo.y - 0.012, maxf(rear.z, mo.z + 0.08) + 0.02)
	var steel := surface_material("steel")
	match kind:
		"extcharge":
			n.add_child(_bx_mi(Vector3(0.03, 0.006, 0.012), steel, p + Vector3(-0.022, 0, 0)))
		"ambicharge":
			for s: float in [-1.0, 1.0]:
				n.add_child(_bx_mi(Vector3(0.024, 0.006, 0.012), steel, p + Vector3(s * 0.02, 0, 0)))
		"raptor":
			for s2: float in [-1.0, 1.0]:
				n.add_child(_bx_mi(Vector3(0.03, 0.008, 0.018), steel, p + Vector3(s2 * 0.024, 0, 0.002), Vector3(0, s2 * 0.25, 0)))
		"gascharge":
			n.add_child(_bx_mi(Vector3(0.03, 0.006, 0.012), steel, p + Vector3(-0.022, 0, 0)))
			n.add_child(_cyl_mi(0.005, 0.05, surface_material("steel"), p + Vector3(-0.02, -0.012, -0.03), Vector3(PI * 0.5, 0, 0), 12))
			n.add_child(_bx_mi(Vector3(0.0015, 0.004, 0.04), Game.glow_mat(Color(1.0, 0.7, 0.2), 2.0), p + Vector3(-0.0255, -0.012, -0.03)))
		"autocharge":
			n.add_child(_bx_mi(Vector3(0.026, 0.016, 0.03), surface_material("polymer"), p + Vector3(-0.026, -0.006, -0.004)))
			n.add_child(_cyl_mi(0.006, 0.012, steel, p + Vector3(-0.04, -0.006, -0.004), Vector3(0, 0, PI * 0.5), 14))
			for k: int in 3:
				n.add_child(_bx_mi(Vector3(0.002, 0.003, 0.004), neon_material(), p + Vector3(-0.0395, 0.004, -0.014 + k * 0.009)))
		"lightbolt":
			n.add_child(_bx_mi(Vector3(0.026, 0.005, 0.01), Game.flat_mat(Color(0.75, 0.55, 0.25), 0.9, 0.3), p + Vector3(-0.02, 0, 0)))
			n.add_child(_bx_mi(Vector3(0.002, 0.007, 0.05), Game.flat_mat(Color(0.75, 0.55, 0.25), 0.9, 0.3), p + Vector3(-0.026, -0.014, -0.04)))
		"heavybolt":
			n.add_child(_bx_mi(Vector3(0.03, 0.009, 0.016), steel, p + Vector3(-0.02, 0, 0)))
			n.add_child(_cyl_mi(0.007, 0.03, steel, p + Vector3(0, 0.0, 0.03), Vector3(PI * 0.5, 0, 0), 14))      # buffer cap
		"quickcharge":
			n.add_child(_bx_mi(Vector3(0.04, 0.006, 0.01), steel, p + Vector3(-0.03, 0, 0)))
			n.add_child(_cyl_mi(0.006, 0.012, Game.glow_mat(Color(1.0, 0.3, 0.3), 1.8), p + Vector3(-0.05, 0, 0), Vector3(0, 0, PI * 0.5), 12))
	return n


## Trigger upgrades: a coloured trigger shoe, plus a glowing chip for the smart trigger.
static func _trigger_mod(kind: String, grip: Vector3, pistol: bool) -> Node3D:
	var n := Node3D.new()
	n.name = "trigger_" + kind
	var tcol := {"lighttrigger": Color(0.3, 0.7, 1.0), "flattrigger": Color(0.85, 0.85, 0.9), "hairtrigger": Color(1.0, 0.25, 0.3),
		"binary": Color(1.0, 0.8, 0.2), "smarttrigger": Color(0.3, 1.0, 0.9), "matchtrigger": Color(0.75, 0.55, 0.25),
		"governor": Color(0.4, 1.0, 0.4), "overclock": Color(1.0, 0.1, 0.1)}
	var c: Color = tcol.get(kind, Color.WHITE)
	var tp := grip + (Vector3(0, 0.024, -0.072) if not pistol else Vector3(0, 0.03, -0.05))
	var shoe := _bx_mi(Vector3(0.0062, 0.016 if kind != "flattrigger" else 0.018, 0.005), Game.glow_mat(c, 1.2), tp, Vector3(0.25 if kind != "flattrigger" else 0.0, 0, 0))   # blade bottom leans forward
	n.add_child(shoe)
	if kind == "smarttrigger" or kind == "binary" or kind == "overclock" or kind == "governor":
		for s: float in [-1.0, 1.0]:
			n.add_child(_bx_mi(Vector3(0.0012, 0.008, 0.014), Game.glow_mat(c, 2.4), tp + Vector3(s * 0.012, 0.016, -0.006)))
	return n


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
		_reticle_shader.code = RETICLE_SHADER.replace("EMPFN", Game.EMP_GLSL)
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
static func _arm(parent: Node3D, wrist: Vector3, elbow: Vector3, sleeve: Material, plate: Material, glow: Material, device: bool = false) -> void:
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
	if device:
		_wrist_device(parent, Transform3D(b, wrist + d * 0.09 + b.y * 0.036))


## The health readout on the support-arm bracer: a dark glass screen with a bar and the number.
## The player drives it through update_wrist().
static func _wrist_device(parent: Node3D, xf: Transform3D) -> void:
	var dev := Node3D.new()
	dev.name = "wrist_hp"
	dev.transform = xf
	parent.add_child(dev)
	var casing := StandardMaterial3D.new()
	casing.albedo_color = Color(0.08, 0.085, 0.1)
	casing.metallic = 0.6
	casing.roughness = 0.35
	_box_at(dev, Transform3D(Basis(), Vector3(0, -0.002, 0)), Vector3(0.05, 0.008, 0.088), casing)
	var scr := StandardMaterial3D.new()
	scr.albedo_color = Color(0.01, 0.03, 0.04)
	scr.roughness = 0.08
	scr.metallic = 0.3
	_box_at(dev, Transform3D(Basis(), Vector3(0, 0.0025, 0)), Vector3(0.042, 0.002, 0.078), scr)
	var bar := MeshInstance3D.new()
	bar.name = "bar"
	var bm := BoxMesh.new()
	bm.size = Vector3(0.009, 0.0012, 0.064)
	bar.mesh = bm
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.albedo_color = Color(0.4, 1.0, 0.85)
	bar.material_override = bmat
	bar.position = Vector3(-0.012, 0.0042, 0)
	bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dev.add_child(bar)
	var back := MeshInstance3D.new()
	var bk := BoxMesh.new()
	bk.size = Vector3(0.0105, 0.0008, 0.066)
	back.mesh = bk
	var kmat := StandardMaterial3D.new()
	kmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	kmat.albedo_color = Color(0.05, 0.16, 0.16)
	back.material_override = kmat
	back.position = Vector3(-0.012, 0.0036, 0)
	dev.add_child(back)
	var num := Label3D.new()
	num.name = "num"
	num.text = "100"
	num.font_size = 64
	num.pixel_size = 0.00022
	num.outline_size = 0
	num.modulate = Color(0.4, 1.0, 0.85)
	num.no_depth_test = false
	num.render_priority = 30
	num.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5) * Basis(Vector3.FORWARD, -PI * 0.5), Vector3(0.008, 0.0045, 0.004))
	dev.add_child(num)
	var tag := Label3D.new()
	tag.text = "VITALS"
	tag.font_size = 32
	tag.pixel_size = 0.00016
	tag.modulate = Color(0.3, 0.7, 0.75, 0.8)
	tag.render_priority = 30
	tag.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5) * Basis(Vector3.FORWARD, -PI * 0.5), Vector3(0.016, 0.0045, 0.022))
	dev.add_child(tag)


## hp fraction 0..1; low health pulses red.
static func update_wrist(model: Node3D, hp: float, max_hp: float, regen: bool) -> void:
	var dev := model.find_child("wrist_hp", true, false) as Node3D
	if dev == null:
		return
	var f := clampf(hp / maxf(max_hp, 1.0), 0.0, 1.0)
	var bar := dev.get_node("bar") as MeshInstance3D
	bar.scale = Vector3(1, 1, maxf(f, 0.001))
	bar.position.z = 0.032 * (1.0 - f)
	var col := Color(0.4, 1.0, 0.85)
	if f < 0.35:
		var pl := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012)
		col = Color(1.0, 0.25 + 0.2 * pl, 0.2)
	elif f < 0.7:
		col = Color(1.0, 0.8, 0.3)
	if regen and f < 1.0:
		col = col.lerp(Color(0.7, 1.0, 1.0), 0.35 + 0.35 * sin(Time.get_ticks_msec() * 0.008))
	(bar.material_override as StandardMaterial3D).albedo_color = col
	var num := dev.get_node("num") as Label3D
	num.text = "%d" % ceili(hp)
	num.modulate = col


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
		_arm(root, l + Vector3(-0.016, -0.03, 0.036), l_el, sm, pad, glow, true)
	else:
		_glove(root, hand + Vector3(-0.004, -0.02, 0.0), -1.0, false, gl, pad, 1.05)
		var l_el := Vector3(-0.17, -0.30, hand.z + 0.26)
		_arm(root, hand + Vector3(-0.014, -0.034, 0.04), l_el, sm, pad, glow, true)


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


# ------------------------------------------------------------------ exploded view (customize screen)
# the barrel drops out below the handguard so its full length shows; muzzle devices ride along in front of it
const EXPLODE := {"optic": Vector3(0, 0.085, 0), "muzzle": Vector3(0, -0.065, -0.2), "barrel": Vector3(0, -0.065, -0.1),
	"handguard": Vector3(0, 0.05, -0.03), "underbarrel": Vector3(0, -0.16, -0.03), "siderail": Vector3(-0.07, 0.045, 0.0),
	"magazine": Vector3(0, -0.11, 0.015), "grip": Vector3(0, -0.07, 0.05), "stock": Vector3(0, 0.0, 0.13),
	"stockmod": Vector3(0, 0.05, 0.16), "charging": Vector3(0, 0.06, 0.06), "trigger": Vector3(-0.05, -0.04, 0.0),
	"rail": Vector3(0, 0.035, 0.0)}


static func _part_slot(n: Node) -> String:
	if n.has_meta("slot"):
		return str(n.get_meta("slot"))
	var nm := str(n.name)
	for pre: String in ["side_", "stockmod_", "handguard_", "grip_", "charging_", "trigger_"]:
		if nm.begins_with(pre):
			return {"side_": "siderail", "stockmod_": "stockmod", "handguard_": "handguard", "grip_": "grip",
				"charging_": "charging", "trigger_": "trigger"}[pre]
	if nm.begins_with("barrel_"):
		return "barrel"
	if nm.begins_with("muzzledev_"):
		return "muzzle"
	if nm.begins_with("mag_"):
		return "magazine"
	if nm.begins_with("stock_"):
		return "stock"
	if nm == "irons":
		return "optic"
	if nm == "optic_rail":
		return "rail"
	return ""


## Parts that fly apart in the exploded view: [{node, slot, rest, vec}].
static func explode_parts(gun: Node3D) -> Array:
	var out: Array = []
	var body := gun.get_node_or_null("body")
	if body == null:
		return out
	var lists: Array = [body.get_children()]
	if body.get_child_count() > 0 and body.get_child(0) is Node3D:
		lists.append(body.get_child(0).get_children())   # the gun model's own parts
	for lst: Array in lists:
		for n in lst:
			if not (n is Node3D) or not (n as Node3D).visible:
				continue
			var sl := _part_slot(n)
			if sl == "" or not EXPLODE.has(sl):
				continue
			var v: Vector3 = EXPLODE[sl]
			var part := {"node": n, "slot": sl, "rest": (n as Node3D).position, "vec": v}
			if sl == "barrel" and str(n.name).begins_with("barrel_") and n.get_parent() != body:
				part["core"] = _barrel_core(n as Node3D, n.get_parent() as Node3D)
			out.append(part)
	return out


## The hidden part of the barrel (inside the receiver/handguard) back to the chamber, shown only while exploded.
static func _barrel_core(bar: Node3D, model: Node3D) -> Node3D:
	var bb := _node_aabb(bar, model)
	var chamber := bb.end.z
	for c in model.get_children():
		if c is Node3D and (c as Node3D).visible and str(c.name).begins_with("mag_"):
			chamber = maxf(chamber, _node_aabb(c as Node3D, model).position.z)
	var rear := bb.end.z
	if chamber - rear < 0.02:
		chamber = rear + 0.02
	var r := clampf(minf(bb.size.x, bb.size.y) * 0.5, 0.0075, 0.013)
	var core := Node3D.new()
	core.name = "core"
	core.visible = false
	var inv := bar.transform.affine_inverse()
	var ln := chamber - rear + 0.01
	var steel := surface_material("steel")
	var Z := Vector3(PI * 0.5, 0, 0)
	core.add_child(_cyl_mi(r, ln, steel, inv * Vector3(0, 0, rear + ln * 0.5 - 0.01), Z, 20))
	core.add_child(_cyl_mi(r * 1.45, 0.022, steel, inv * Vector3(0, 0, chamber - 0.011), Z, 20))          # barrel extension / chamber
	for k: int in 6:                                                                                       # locking lugs
		var a := k * PI / 3.0
		core.add_child(_bx_mi(Vector3(0.004, 0.004, 0.008), steel, inv * Vector3(cos(a) * r * 1.45, sin(a) * r * 1.45, chamber + 0.002)))
	core.add_child(_cyl_mi(r * 1.3, 0.004, Game.glow_mat(Color(0.3, 0.95, 1.0), 1.6), inv * Vector3(0, 0, rear + 0.03), Z, 20))
	bar.add_child(core)
	return core


## amt 0 = assembled, 1 = fully exploded. Parts also tilt a little as they separate.
static func set_explode(parts: Array, amt: float) -> void:
	var e := amt * amt * (3.0 - 2.0 * amt)
	for p: Dictionary in parts:
		var n: Node3D = p["node"]
		n.position = (p["rest"] as Vector3) + (p["vec"] as Vector3) * e
		if p.has("core") and is_instance_valid(p["core"]):
			(p["core"] as Node3D).visible = e > 0.04
		n.rotation.z = 0.12 * e * signf((p["vec"] as Vector3).x + 0.001)
