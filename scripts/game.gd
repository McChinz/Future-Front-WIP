extends Node
## Global game state: weapon data, save/progression, data pack loading, input map, audio helpers.

const GameData = preload("res://scripts/game_data.gd")
const SAVE_PATH := "user://save.json"
const PACK_DIR_NAME := "FutureFront"
const MAX_PLAYER_LEVEL := 30
const MAX_GUN_LEVEL := 70
const START_CREDITS := 1500
const SLOT_ORDER := ["optic", "muzzle", "barrel", "handguard", "underbarrel", "siderail", "magazine", "grip", "stock", "stockmod", "charging", "trigger", "ammo"]
const SLOT_NAMES := {"optic": "Optic", "muzzle": "Muzzle", "barrel": "Barrel", "underbarrel": "Underbarrel",
	"siderail": "Side Rail", "magazine": "Magazine", "handguard": "Handguard", "grip": "Pistol Grip", "charging": "Charging Hdl", "stock": "Stock", "stockmod": "Stock Mod", "trigger": "Trigger",
	"ammo": "Ammo", "finish": "Finish"}
const DIFF_NAMES := ["Recruit", "Regular", "Hardened", "Veteran"]
const RANK_TITLES := ["Private", "Private First Class", "Specialist", "Corporal", "Sergeant",
	"Staff Sergeant", "Sergeant First Class", "Master Sergeant", "First Sergeant", "Sergeant Major",
	"Warrant Officer", "Second Lieutenant", "First Lieutenant", "Captain", "Major",
	"Lieutenant Colonel", "Colonel", "Brigadier General", "Major General", "Commander"]

var weapons: Dictionary = {}
var weapon_order: Array = []
var attachments: Dictionary = {}
var slot_options: Dictionary = {}
var bot_names: Array = []
var challenges: Array = []
var save: Dictionary = {}
var pack_path: String = ""
var pack_info: String = ""
var textures: Dictionary = {}
var sounds: Dictionary = {}
var autotest: bool = false
var shots: bool = false

var _mat_cache: Dictionary = {}
var _sfx_pool: Array = []
var _sfx_idx: int = 0
var _sfx3d_pool: Array = []
var _sfx3d_idx: int = 0
var _ambience: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if "--autotest" in OS.get_cmdline_user_args():
		autotest = true
	if "--screenshots" in OS.get_cmdline_user_args():
		shots = true
	# EMP zones shared by every hologram / neon / light shader (xyz centre, w radius; strengths in emp_str)
	for gname: String in ["emp_zone_a", "emp_zone_b"]:
		RenderingServer.global_shader_parameter_add(gname, RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4(0, -9999, 0, 0))
	RenderingServer.global_shader_parameter_add("emp_str", RenderingServer.GLOBAL_VAR_TYPE_VEC2, Vector2.ZERO)
	load_save()
	setup_input()
	for i in 12:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sfx_pool.append(p)
	_ambience = AudioStreamPlayer.new()
	add_child(_ambience)
	reload_pack()
	apply_settings()
	if OS.get_name() == "Android" and pack_path == "" and not autotest:
		request_file_access()


# ------------------------------------------------------------------ data
func _apply_data(d: Dictionary) -> void:
	weapons.clear()
	weapon_order.clear()
	attachments.clear()
	slot_options.clear()
	for w in d["weapons"]:
		weapons[str(w["id"])] = w
		weapon_order.append(str(w["id"]))
	for a in d["attachments"]:
		var aid := str(a["id"])
		attachments[aid] = a
		var slot := str(a["slot"])
		if not slot_options.has(slot):
			slot_options[slot] = []
		slot_options[slot].append(aid)
	bot_names = d.get("bot_names", ["Bot"])
	# challenge goals come from the build, so an older data pack can't keep the easy targets
	challenges = GameData.DATA.get("challenges", d.get("challenges", []))


func weapons_for_slot(slot: String) -> Array:
	var out: Array = []
	for id in weapon_order:
		if str(weapons[id]["slot"]) == slot:
			out.append(id)
	return out


# ------------------------------------------------------------------ data pack
func pack_candidates() -> Array:
	var c: Array = []
	for nm: String in [PACK_DIR_NAME, "ConcreteFront"]:
		c.append_array(_candidates_for(nm))
	return c


func _candidates_for(dir_name: String) -> Array:
	var c: Array = []
	if OS.get_name() == "Android":
		c.append("/storage/emulated/0/" + dir_name)
		c.append("/sdcard/" + dir_name)
		c.append("/storage/emulated/0/Download/" + dir_name)
		c.append("/storage/emulated/0/Documents/" + dir_name)
		for base: String in ["/storage/emulated/0/", "/storage/emulated/0/Download/"]:
			for zipname: String in ["FutureFront_DataPack", "ConcreteFront_DataPack"]:
				c.append(base + zipname + "/" + dir_name)
				c.append(base + zipname)
		var vols := DirAccess.get_directories_at("/storage")
		for v: String in vols:
			if v != "emulated" and v != "self":
				c.append("/storage/" + v + "/" + dir_name)
	c.append(OS.get_user_data_dir() + "/" + dir_name)
	c.append(OS.get_executable_path().get_base_dir() + "/" + dir_name)
	c.append(ProjectSettings.globalize_path("res://").path_join("..").path_join(dir_name))
	return c


func request_file_access() -> void:
	if OS.get_name() == "Android":
		OS.request_permissions()


## World textures that ship inside the APK. They replace the data pack's older versions, so the
## world looks the same whatever pack is installed.
const BUILTIN_TEX := ["asphalt", "asphalt_n", "ground_dirt", "ground_dirt_n", "ground_grass", "ground_grass_n", "ground_paving", "ground_paving_n",
	"facade_1", "facade_2", "facade_3", "facade_4", "facade_5", "facade_6", "facade_7", "facade_8"]


func reload_pack() -> void:
	_reload_pack()
	for key: String in BUILTIN_TEX:
		_builtin_tex(key)
		if key.begins_with("facade_"):
			_builtin_tex(key + "_n")
			_builtin_tex(key + "_e")


func _builtin_tex(key: String) -> void:
	var path := "res://textures/%s.png" % key
	if ResourceLoader.exists(path):
		var t := load(path) as Texture2D
		if t != null:
			textures[key] = t


func _reload_pack() -> void:
	textures.clear()
	sounds.clear()
	_mat_cache.clear()
	var defaults: Dictionary = GameData.DATA.duplicate(true)
	_apply_data(defaults)
	pack_path = ""
	for p in pack_candidates():
		if FileAccess.file_exists(str(p) + "/datapack.json"):
			pack_path = str(p)
			break
	if pack_path == "":
		pack_info = "No data pack found. Using basic graphics with no sound."
		return
	var jtxt := FileAccess.get_file_as_string(pack_path + "/data/game_data.json")
	if jtxt != "":
		var parsed = JSON.parse_string(jtxt)
		# an older pack (fewer guns, old unlocks) never overrides newer data built into the game
		if parsed is Dictionary and parsed.has("weapons") and parsed.has("attachments") \
				and int(parsed.get("version", 0)) >= int(GameData.DATA.get("version", 0)):
			_apply_data(parsed)
	var tdir := pack_path + "/textures"
	for f: String in DirAccess.get_files_at(tdir):
		var ext := f.get_extension().to_lower()
		if ext == "png" or ext == "jpg" or ext == "jpeg" or ext == "webp":
			var img := Image.load_from_file(tdir + "/" + f)
			if img != null and not img.is_empty():
				img.generate_mipmaps()
				textures[f.get_basename()] = ImageTexture.create_from_image(img)
	var sdir := pack_path + "/sounds"
	for f: String in DirAccess.get_files_at(sdir):
		var ext := f.get_extension().to_lower()
		if ext == "wav":
			var s := _load_wav(sdir + "/" + f)
			if s != null:
				sounds[f.get_basename()] = s
		elif ext == "ogg":
			var o := AudioStreamOggVorbis.load_from_file(sdir + "/" + f)
			if o != null:
				sounds[f.get_basename()] = o
	for lname: String in ["ambience", "rain_loop", "wind_loop"]:
		if sounds.has(lname) and sounds[lname] is AudioStreamWAV:
			var amb: AudioStreamWAV = sounds[lname]
			amb.loop_mode = AudioStreamWAV.LOOP_FORWARD
			amb.loop_begin = 0
			amb.loop_end = amb.data.size() / (4 if amb.stereo else 2)
	pack_info = "Data pack loaded: %d textures, %d sounds\n%s" % [textures.size(), sounds.size(), pack_path]


func _load_wav(path: String) -> AudioStreamWAV:
	var b := FileAccess.get_file_as_bytes(path)
	if b.size() < 44 or b.slice(0, 4).get_string_from_ascii() != "RIFF":
		return null
	var pos := 12
	var channels := 1
	var rate := 22050
	var bits := 16
	var data := PackedByteArray()
	while pos + 8 <= b.size():
		var cid := b.slice(pos, pos + 4).get_string_from_ascii()
		var clen := b.decode_u32(pos + 4)
		var body := pos + 8
		if cid == "fmt ":
			channels = b.decode_u16(body + 2)
			rate = b.decode_u32(body + 4)
			bits = b.decode_u16(body + 14)
		elif cid == "data":
			data = b.slice(body, mini(body + clen, b.size()))
		pos = body + clen + (clen & 1)
	if data.is_empty() or bits != 16:
		return null
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = rate
	s.stereo = channels == 2
	s.data = data
	return s


## Material using a data pack texture (world-space triplanar tiling) with a colour fallback.
## Set by the match before the map is built: daylight visuals instead of night.
## GLSL helpers pasted into shaders that react to EMP blasts.
const EMP_GLSL := """
global uniform vec4 emp_zone_a;
global uniform vec4 emp_zone_b;
global uniform vec2 emp_str;
float emp_hash(float x) { return fract(sin(x * 78.233) * 43758.5453); }
float emp_amt(vec3 wp) {
	float a = 0.0;
	if (emp_zone_a.w > 0.0) { a = max(a, emp_str.x * (1.0 - smoothstep(emp_zone_a.w * 0.7, emp_zone_a.w, distance(wp, emp_zone_a.xyz)))); }
	if (emp_zone_b.w > 0.0) { a = max(a, emp_str.y * (1.0 - smoothstep(emp_zone_b.w * 0.7, emp_zone_b.w, distance(wp, emp_zone_b.xyz)))); }
	return a;
}
// brightness multiplier: knocked out, with stuttering flickers back on
float emp_flicker(float a, vec3 wp, float time) {
	float t = floor(time * 16.0 + dot(wp, vec3(0.13, 0.07, 0.11)));
	float on = step(0.8, emp_hash(t)) * (0.5 + 0.5 * emp_hash(t + 3.1));
	return mix(1.0, on, clamp(a * 1.4, 0.0, 1.0));
}
// frozen / stuttering clock for animated holograms
float emp_time(float a, float time) {
	return a > 0.35 ? floor(time * 1.3) / 1.3 : time;
}
"""
# ---- classes and armour
const CLASSES := {
	"assault": {"name": "Assault", "limit": 10, "tactical": "emp", "tac_count": 1,
		"desc": "Front-line rifleman. Can fit up to 10 attachments on a gun (others: 7). Carries an EMP grenade."},
	"support": {"name": "Support", "limit": 7, "tactical": "ammo", "tac_count": 3,
		"desc": "Throws ammo packs for the team and revives downed friendlies within 10 s. Reviving takes 3 s and leaves you exposed."},
	"recon": {"name": "Recon", "limit": 7, "tactical": "radar", "tac_count": 2,
		"desc": "Deploys radar beacons that sweep a 45 m radius and ping hostiles on the minimap."},
}
const CLASS_ORDER := ["assault", "support", "recon"]
const ARMORS := {
	"light": {"name": "Light", "hp": 80.0, "speed": 1.12, "sprint": 1.62, "wallrun": 3.6, "wall_sink": 0.15, "jet": true,
		"desc": "80 HP. Fastest sprint. Long, flat wall runs that barely lose height."},
	"medium": {"name": "Medium", "hp": 110.0, "speed": 1.0, "sprint": 1.45, "wallrun": 1.6, "wall_sink": 3.2, "jet": true,
		"desc": "110 HP. Wall runs drop faster. Jetpack boost jumps."},
	"heavy": {"name": "Heavy", "hp": 170.0, "speed": 0.82, "sprint": 1.28, "wallrun": 0.0, "wall_sink": 0.0, "jet": false,
		"desc": "170 HP. Slowest. No wall running and no jetpack boost."},
}
const ARMOR_ORDER := ["light", "medium", "heavy"]

const WEATHER_NAMES := ["Dynamic", "Clear", "Overcast", "Rain", "Snow", "Windy", "Storm"]
var is_day: bool = false
const MAP_NAMES := ["Neon District", "Summit Vault", "Random"]
const MODE_NAMES := ["War  (one life)", "Domination  (5 flags, respawns)"]
const TIME_NAMES := ["Night", "Day", "Random"]


func mat(key: String, color: Color, tile: float = 4.0, rough: float = 0.9, tint: Color = Color.WHITE) -> StandardMaterial3D:
	var ck := "%s|%s|%s|%s|%s" % [key, color, tile, tint, is_day]
	if _mat_cache.has(ck):
		return _mat_cache[ck]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	if textures.has(key):
		m.albedo_texture = textures[key]
		m.albedo_color = tint
		if is_day:
			m.albedo_color = Color(minf(tint.r * 1.5, 1.0), minf(tint.g * 1.5, 1.0), minf(tint.b * 1.5, 1.0))
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE / tile
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if textures.has(key + "_n"):
			m.normal_enabled = true
			m.normal_texture = textures[key + "_n"]
			m.normal_scale = 0.8
		if textures.has(key + "_e"):
			m.emission_enabled = true
			m.emission = Color.BLACK
			m.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
			m.emission_texture = textures[key + "_e"]
			m.emission_energy_multiplier = 0.12 if is_day else 1.6
	_mat_cache[ck] = m
	return m


func flat_mat(color: Color, rough: float = 0.7, metal: float = 0.0) -> StandardMaterial3D:
	var ck := "flat|%s|%s|%s" % [color, rough, metal]
	if _mat_cache.has(ck):
		return _mat_cache[ck]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	_mat_cache[ck] = m
	return m


func glow_mat(color: Color, energy: float = 2.0) -> StandardMaterial3D:
	var ck := "glow|%s|%s|%s" % [color, energy, is_day]
	if _mat_cache.has(ck):
		return _mat_cache[ck]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy * (0.55 if is_day else 1.0)
	_mat_cache[ck] = m
	return m


# ------------------------------------------------------------------ audio
func sfx(sname: String, vol_db: float = 0.0, pitch: float = 1.0) -> void:
	if not sounds.has(sname) or _sfx_pool.is_empty():
		return
	var p: AudioStreamPlayer = _sfx_pool[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % _sfx_pool.size()
	p.stream = sounds[sname]
	p.volume_db = vol_db
	p.pitch_scale = pitch
	p.play()


func make_3d_pool(parent: Node3D, count: int) -> void:
	_sfx3d_pool.clear()
	for i in count:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 14.0
		p.max_distance = 300.0
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.max_db = 3.0
		parent.add_child(p)
		_sfx3d_pool.append(p)


func clear_3d_pool() -> void:
	_sfx3d_pool.clear()


func sfx3d(sname: String, pos: Vector3, vol_db: float = 0.0, pitch: float = 1.0) -> void:
	if not sounds.has(sname) or _sfx3d_pool.is_empty():
		return
	var p: AudioStreamPlayer3D = _sfx3d_pool[_sfx3d_idx]
	_sfx3d_idx = (_sfx3d_idx + 1) % _sfx3d_pool.size()
	if not is_instance_valid(p):
		return
	p.stream = sounds[sname]
	p.global_position = pos
	p.volume_db = vol_db
	p.pitch_scale = pitch
	p.play()


func play_ambience(on: bool) -> void:
	if on and sounds.has("ambience"):
		_ambience.stream = sounds["ambience"]
		_ambience.volume_db = -10.0
		_ambience.play()
	else:
		_ambience.stop()


# ------------------------------------------------------------------ save
func default_save() -> Dictionary:
	return {
		"version": 1,
		"player_xp": 0,
		"gun_xp": {},
		"credits": START_CREDITS,
		"owned": {},
		"chal": {},
		"loadout": {"primary": "m4", "secondary": "m1911", "att": {}},
		"loadouts": [{"primary": "m4", "secondary": "m1911"}, {"primary": "vector", "secondary": "m1911"},
			{"primary": "m870", "secondary": "m1911"}, {"primary": "m4", "secondary": "m1911"}],
		"active_loadout": 0,
		"settings": {"sens": 1.0, "invert_y": false, "aim_assist": true, "difficulty": 1, "fov": 80.0,
			"render_scale": 1.0, "volume": 0.8, "shadows": true, "bumper_fire": false, "assist_strength": 0.6,
			"map": 0, "time": 2, "weather": 0, "mode": 0},
		"stats": {"matches": 0, "wins": 0, "kills": 0, "deaths": 0, "headshots": 0, "best_kills": 0},
	}


func load_save() -> void:
	save = default_save()
	if FileAccess.file_exists(SAVE_PATH):
		var p = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
		if p is Dictionary:
			_merge(save, p)


func _merge(base: Dictionary, over: Dictionary) -> void:
	for k in over.keys():
		if base.has(k) and base[k] is Dictionary and over[k] is Dictionary and k != "gun_xp" and k != "att" and k != "owned" and k != "chal":
			_merge(base[k], over[k])
		else:
			base[k] = over[k]


func save_game() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(save, "\t"))


func setting(key: String):
	return save["settings"].get(key, default_save()["settings"][key])


func set_setting(key: String, value) -> void:
	save["settings"][key] = value
	apply_settings()


func apply_settings() -> void:
	var vol: float = float(setting("volume"))
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(vol, 0.001)))
	var rs: float = float(setting("render_scale"))
	var vp := get_viewport()
	if vp != null:
		vp.scaling_3d_scale = rs
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if rs < 0.99 else Viewport.SCALING_3D_MODE_BILINEAR
	setup_input()


# ------------------------------------------------------------------ progression
func player_xp_needed(lv: int) -> int:
	return 1500 + 420 * (lv - 1)


func gun_xp_needed(lv: int) -> int:
	return 500 + 125 * (lv - 1)


## Returns [level, xp_into_level, xp_needed_for_next]
func level_info(total_xp: int, gun: bool) -> Array:
	var lv := 1
	var rem := total_xp
	var maxlv := MAX_GUN_LEVEL if gun else MAX_PLAYER_LEVEL
	while lv < maxlv:
		var need := gun_xp_needed(lv) if gun else player_xp_needed(lv)
		if rem < need:
			return [lv, rem, need]
		rem -= need
		lv += 1
	return [maxlv, 0, 0]


func player_level() -> int:
	return int(level_info(int(save["player_xp"]), false)[0])


func rank_title(lv: int) -> String:
	var idx := clampi((lv - 1) * RANK_TITLES.size() / MAX_PLAYER_LEVEL, 0, RANK_TITLES.size() - 1)
	return RANK_TITLES[idx]


func gun_total_xp(id: String) -> int:
	return int(save["gun_xp"].get(id, 0))


func gun_level(id: String) -> int:
	return int(level_info(gun_total_xp(id), true)[0])


func max_emps() -> int:
	return 2 if player_level() >= 20 else 1


func max_grenades() -> int:
	return 2 if player_level() >= 12 else 1


func is_weapon_unlocked(id: String) -> bool:
	return weapons.has(id) and player_level() >= int(weapons[id]["unlock"])


func att_allowed(gun_id: String, att_id: String) -> bool:
	var w: Dictionary = weapons[gun_id]
	var a: Dictionary = attachments[att_id]
	var slots: Array = w["slots"]
	if str(a["slot"]) == "finish":
		return true
	if not slots.has(str(a["slot"])):
		return false
	if a.has("guns"):          # gun-specific part: only fits the guns it was made for
		return (a["guns"] as Array).has(gun_id)
	var cl: Array = a["classes"]
	return cl.has("all") or cl.has(str(w["cls"]))


func is_att_unlocked(gun_id: String, att_id: String) -> bool:
	var a: Dictionary = attachments[att_id]
	var ch := str(a.get("challenge", ""))
	if ch == "all":
		return challenges_done(gun_id) >= challenges.size()
	if ch != "":
		return challenge_complete(gun_id, ch)
	return gun_level(gun_id) >= int(a["unlock"])


# ------------------------------------------------------------------ weapon challenges
func challenge_def(cid: String) -> Dictionary:
	for c in challenges:
		if str(c["id"]) == cid:
			return c
	return {}


func challenge_progress(gun_id: String, cid: String) -> int:
	var all_c: Dictionary = save["chal"]
	if all_c.has(gun_id) and all_c[gun_id] is Dictionary:
		return int(all_c[gun_id].get(cid, 0))
	return 0


func challenge_complete(gun_id: String, cid: String) -> bool:
	var c := challenge_def(cid)
	return not c.is_empty() and challenge_progress(gun_id, cid) >= int(c["goal"])


func challenge_active(gun_id: String, cid: String) -> bool:
	var c := challenge_def(cid)
	return not c.is_empty() and gun_level(gun_id) >= int(c["level"]) and not challenge_complete(gun_id, cid)


func challenges_done(gun_id: String) -> int:
	var n := 0
	for c in challenges:
		if challenge_complete(gun_id, str(c["id"])):
			n += 1
	return n


func finish_name_for(cid: String) -> String:
	var c := challenge_def(cid)
	if c.is_empty() or not attachments.has(str(c["finish"])):
		return ""
	return str(attachments[str(c["finish"])]["name"])


func options_for(gun_id: String, slot: String) -> Array:
	var out: Array = []
	for aid in slot_options.get(slot, []):
		if att_allowed(gun_id, str(aid)):
			out.append(str(aid))
	return out


func default_att(gun_id: String, slot: String) -> String:
	var opts := options_for(gun_id, slot)
	return str(opts[0]) if opts.size() > 0 else ""


func credits() -> int:
	return int(save.get("credits", 0))


func att_price(aid: String) -> int:
	if not attachments.has(aid):
		return 0
	var base := int(attachments[aid].get("price", 0))
	if base <= 0 or str(attachments[aid].get("slot", "")) == "finish":
		return base
	return int(round(float(base) * 2.5 / 50.0)) * 50       # attachments cost 2.5x what they used to


## Guns cost credits once you reach the rank that unlocks them (the starting guns are free).
func gun_price(id: String) -> int:
	if not weapons.has(id):
		return 0
	var ul := int(weapons[id]["unlock"])
	if ul <= 1:
		return 0
	var f := 1.0
	match str(weapons[id]["cls"]):
		"sniper", "lmg":
			f = 1.2
		"pistol":
			f = 0.6
	return int(round((1500.0 + ul * 220.0) * f / 100.0)) * 100      # rank 80 guns stay around 19k


func is_gun_owned(id: String) -> bool:
	if gun_price(id) <= 0:
		return true
	if (save.get("guns_owned", {}) as Dictionary).has(id):
		return true
	# guns already used before guns had prices stay owned
	return int((save.get("gun_xp", {}) as Dictionary).get(id, 0)) > 0


func is_weapon_usable(id: String) -> bool:
	return is_weapon_unlocked(id) and is_gun_owned(id)


## Buys a rank-unlocked gun. Returns true on success (or if already owned).
func buy_gun(id: String) -> bool:
	if is_gun_owned(id):
		return true
	if not is_weapon_unlocked(id):
		return false
	var price := gun_price(id)
	if credits() < price:
		return false
	save["credits"] = credits() - price
	if not save.has("guns_owned") or not (save["guns_owned"] is Dictionary):
		save["guns_owned"] = {}
	(save["guns_owned"] as Dictionary)[id] = true
	save_game()
	return true


func is_owned(gun_id: String, aid: String) -> bool:
	if att_price(aid) <= 0:
		return true
	var owned: Dictionary = save["owned"]
	return owned.has(gun_id) and owned[gun_id] is Dictionary and bool(owned[gun_id].get(aid, false))


## Buys an unlocked attachment for one gun. Returns true on success.
func buy_att(gun_id: String, aid: String) -> bool:
	if is_owned(gun_id, aid) or not is_att_unlocked(gun_id, aid) or not att_allowed(gun_id, aid):
		return false
	var price := att_price(aid)
	if credits() < price:
		return false
	save["credits"] = credits() - price
	var owned: Dictionary = save["owned"]
	if not owned.has(gun_id) or not (owned[gun_id] is Dictionary):
		owned[gun_id] = {}
	owned[gun_id][aid] = true
	save_game()
	return true


## The equipped attachment list with one slot swapped (for stat previews).
func atts_with(gun_id: String, slot: String, aid: String) -> Array:
	var out: Array = []
	for s in gun_slots(gun_id):
		out.append(aid if str(s) == slot else get_att(gun_id, str(s)))
	out.append(aid if slot == "finish" else get_finish(gun_id))
	return out


func get_att(gun_id: String, slot: String) -> String:
	var all_att: Dictionary = save["loadout"]["att"]
	if all_att.has(gun_id) and all_att[gun_id] is Dictionary and all_att[gun_id].has(slot):
		var aid := str(all_att[gun_id][slot])
		if attachments.has(aid) and att_allowed(gun_id, aid) and is_att_unlocked(gun_id, aid) and is_owned(gun_id, aid):
			return aid
	return default_att(gun_id, slot)


func set_att(gun_id: String, slot: String, att_id: String) -> void:
	var all_att: Dictionary = save["loadout"]["att"]
	if not all_att.has(gun_id) or not (all_att[gun_id] is Dictionary):
		all_att[gun_id] = {}
	all_att[gun_id][slot] = att_id


func gun_slots(gun_id: String) -> Array:
	var out: Array = []
	var slots: Array = weapons[gun_id]["slots"]
	for s in SLOT_ORDER:
		if slots.has(s):
			out.append(s)
	return out


func equipped_atts(gun_id: String) -> Array:
	var out: Array = []
	var used := 0
	var cap := att_limit()
	for s in gun_slots(gun_id):
		var a := get_att(gun_id, s)
		if slot_blocked(gun_id, s):
			a = default_att(gun_id, s)
		if a != "" and a != default_att(gun_id, s):
			if used >= cap:
				a = default_att(gun_id, s)     # over the class cap: extra mods don't fit
			else:
				used += 1
		if a != "":
			out.append(a)
	var fin := get_finish(gun_id)
	if fin != "":
		out.append(fin)
	return out


## Number of non-factory attachments fitted to a gun.
func att_count(gun_id: String) -> int:
	var n := 0
	for s in gun_slots(gun_id):
		var a := get_att(gun_id, s)
		if a != "" and a != default_att(gun_id, s) and not slot_blocked(gun_id, s):
			n += 1
	return n


## A bot's own build for a gun: random attachments it has "unlocked" at its level, up to its class cap.
func random_build(gun_id: String, level: int, limit: int, r: RandomNumberGenerator) -> Array:
	var out: Array = []
	var slots := gun_slots(gun_id)
	var order := slots.duplicate()
	order.shuffle()
	var picks := {}
	var used := 0
	var want := clampi(int(round(float(limit) * clampf(0.25 + float(level) / 75.0, 0.25, 1.0))), 0, limit)
	for s in order:
		if used >= want:
			break
		var opts: Array = []
		for aid in options_for(gun_id, str(s)):
			var a: Dictionary = attachments[aid]
			if int(a["unlock"]) > 1 and int(a["unlock"]) <= level and str(a.get("challenge", "")) == "":
				opts.append(aid)
		if opts.is_empty() or r.randf() < 0.15:
			continue
		picks[s] = opts[r.randi() % opts.size()]
		used += 1
	if picks.has("barrel") and picks.has("muzzle") and blocks_muzzle(str(picks["barrel"])):
		picks.erase("muzzle")
	for s2 in slots:
		out.append(str(picks.get(s2, default_att(gun_id, str(s2)))))
	var fins: Array = []
	for f in finish_options():
		var fa: Dictionary = attachments[f]
		if int(fa.get("unlock", 1)) <= level and str(fa.get("challenge", "")) != "all":
			fins.append(f)
	if not fins.is_empty():
		out.append(fins[r.randi() % fins.size()])
	return out


func player_class() -> String:
	var c := str(active_loadout().get("class", "assault"))
	return c if CLASSES.has(c) else "assault"


func player_armor() -> String:
	var a := str(active_loadout().get("armor", "medium"))
	return a if ARMORS.has(a) else "medium"


func set_class(c: String) -> void:
	active_loadout()["class"] = c
	save_game()


func set_armor(a: String) -> void:
	active_loadout()["armor"] = a
	save_game()


func att_limit(cls: String = "") -> int:
	return int(CLASSES[cls if cls != "" else player_class()]["limit"])


## Finishes are cosmetic: kept outside the attachment slots and the attachment cap.
func get_finish(gun_id: String) -> String:
	var all_att: Dictionary = save["loadout"]["att"]
	if all_att.has(gun_id) and all_att[gun_id] is Dictionary and all_att[gun_id].has("finish"):
		var aid := str(all_att[gun_id]["finish"])
		if attachments.has(aid) and is_att_unlocked(gun_id, aid):
			return aid
	return "fin_black" if attachments.has("fin_black") else ""


func finish_options() -> Array:
	return slot_options.get("finish", [])


func active_loadout() -> Dictionary:
	var ls: Array = save["loadouts"]
	var i := clampi(int(save.get("active_loadout", 0)), 0, ls.size() - 1)
	return ls[i]


## "" means the slot was removed by the player.
func loadout_gun(slot: String) -> String:
	var lo := active_loadout()
	if lo.has(slot) and str(lo[slot]) == "":
		return ""
	var id := str(lo.get(slot, ""))
	if weapons.has(id) and is_weapon_usable(id) and str(weapons[id]["slot"]) == slot:
		return id
	return str(weapons_for_slot(slot)[0])


func set_loadout_gun(slot: String, gid: String) -> void:
	active_loadout()[slot] = gid
	save_game()


func category_name(cls: String) -> String:
	var names := {"ar": "Assault Rifles", "smg": "SMGs", "lmg": "LMGs", "shotgun": "Shotguns", "dmr": "Marksman Rifles",
		"sniper": "Sniper Rifles", "pistol": "Pistols"}
	return str(names.get(cls, cls))


## Base sprint-to-fire and weapon swap times (seconds) per weapon class.
const SPRINT_FIRE := {"pistol": 0.12, "smg": 0.15, "ar": 0.21, "shotgun": 0.22, "dmr": 0.26, "lmg": 0.32, "sniper": 0.36}
const SWAP_TIME := {"pistol": 0.32, "smg": 0.4, "ar": 0.45, "shotgun": 0.48, "dmr": 0.52, "lmg": 0.62, "sniper": 0.6}


## True when this barrel has an integral suppressor that takes over the muzzle slot.
func blocks_muzzle(barrel_id: String) -> bool:
	if not attachments.has(barrel_id):
		return false
	return str((attachments[barrel_id] as Dictionary).get("mods", {}).get("blocks", "")) == "muzzle"


## The slot is fitted but locked out by another part (integral suppressor barrel blocks the muzzle).
func slot_blocked(gun_id: String, slot: String) -> bool:
	return slot == "muzzle" and blocks_muzzle(get_att(gun_id, "barrel"))


## Final weapon stats after attachments. Pass att_ids=null to use the saved loadout.
func compute_stats(gun_id: String, att_ids = null) -> Dictionary:
	var w: Dictionary = weapons[gun_id]
	var s := {}
	for k in ["damage", "min_damage", "range", "max_range", "rpm", "mag", "reserve", "reload", "hip_spread",
			"ads_spread", "recoil", "ads_time", "move", "zoom", "pellets", "headshot"]:
		s[k] = float(w.get(k, 0.0))
	s["recoil_v"] = float(w.get("recoil_v", s["recoil"]))
	s["recoil_h"] = float(w.get("recoil_h", s["recoil"] * 0.4))
	var h_ratio := float(s["recoil_h"]) / maxf(float(s["recoil_v"]), 0.001)
	s["auto"] = bool(w.get("auto", true))
	s["sprint_fire"] = float(SPRINT_FIRE.get(str(w["cls"]), 0.22))
	s["swap"] = float(SWAP_TIME.get(str(w["cls"]), 0.45))
	s["reserve_mult"] = 1.0
	s["suppressed"] = bool(w.get("suppressed", false))     # VSS / AS Val: integral can from the factory
	s["integral"] = bool(w.get("suppressed", false))
	s["hyper"] = float(w.get("hyper", 0))                     # AN-94: rounds per pull fired at hyper rate
	s["hyper_rpm"] = float(w.get("hyper_rpm", 1800))
	s["assist"] = 1.0
	s["rangefinder"] = false
	s["cls"] = str(w["cls"])
	s["name"] = str(w["name"])
	s["sound"] = str(w.get("sound", "ar_shot"))
	s["id"] = gun_id
	s["finish"] = Color(0.14, 0.14, 0.15)
	s["atts"] = {}
	var list: Array = equipped_atts(gun_id) if att_ids == null else att_ids
	var blocked := false
	for aid0 in list:
		if blocks_muzzle(str(aid0)):
			blocked = true
	var add_pel := 0
	var set_pel := 0
	for aid in list:
		if not attachments.has(aid):
			continue
		var a: Dictionary = attachments[aid]
		if blocked and str(a["slot"]) == "muzzle":
			continue        # an integral suppressor barrel leaves no room for a muzzle device
		s["atts"][str(a["slot"])] = str(aid)
		var mods: Dictionary = a.get("mods", {})
		for k in mods.keys():
			var v = mods[k]
			if k == "zoom":
				s["zoom"] = float(v)
			elif k == "mag_mult":
				s["mag"] = roundf(float(s["mag"]) * float(v))
			elif k == "suppressed":
				s["suppressed"] = bool(v)
			elif k == "unsuppress":
				s["suppressed"] = false
				s["integral"] = false
			elif k == "hyper":
				s["hyper"] = float(v)
			elif k == "rangefinder":
				s["rangefinder"] = bool(v)
			elif k == "set_pellets":
				set_pel = int(v)
			elif k == "add_pellets":
				add_pel += int(v)
			elif k == "blocks":
				s["integral"] = true
			elif k == "reserve":
				s["reserve_mult"] = float(s["reserve_mult"]) * float(v)
			elif k == "color":
				s["finish"] = Color(str(v))
			elif k == "recoil":         # overall recoil scales both axes
				s["recoil_v"] = float(s["recoil_v"]) * float(v)
				s["recoil_h"] = float(s["recoil_h"]) * float(v)
			elif s.has(k):
				s[k] = float(s[k]) * float(v)
	if set_pel > 0:
		s["pellets"] = float(set_pel)
	elif add_pel > 0:
		s["pellets"] = float(s["pellets"]) + float(add_pel)
	s["mag"] = maxi(1, int(s["mag"]))
	s["reserve"] = maxi(1, int(roundf(float(s["reserve"]) * float(s["reserve_mult"]))))
	s["pellets"] = maxi(1, int(s["pellets"]))
	s["ads_time"] = maxf(0.06, float(s["ads_time"]))
	# combined figure for summaries: vertical counts most, horizontal measured against this gun's own sway
	s["recoil"] = float(s["recoil_v"]) * 0.6 + float(s["recoil_h"]) / maxf(h_ratio, 0.05) * 0.4
	return s


## Applies the end-of-match rewards, saves, and returns a summary for the results screen.
func apply_match_results(r: Dictionary) -> Dictionary:
	var lines: Array = []
	var kills := int(r.get("kills", 0))
	var heads := int(r.get("headshots", 0))
	var assists := int(r.get("assists", 0))
	var survived := float(r.get("survived", 0.0))
	var outcome := str(r.get("outcome", "loss"))
	lines.append(["Kills x%d" % kills, kills * 100])
	if heads > 0:
		lines.append(["Headshots x%d" % heads, heads * 25])
	if assists > 0:
		lines.append(["Assists x%d" % assists, assists * 40])
	var revs := int(r.get("revives", 0))
	if revs > 0:
		lines.append(["Revives x%d" % revs, revs * 150])
	var caps := int(r.get("captures", 0))
	if caps > 0:
		lines.append(["Flags captured x%d" % caps, caps * 150])
	lines.append(["Time survived %ds" % int(survived), int(survived * 2.0)])
	if bool(r.get("alive_end", false)) and str(r.get("mode", "war")) == "war":
		lines.append(["Survived the match", 300])
	if outcome == "win":
		lines.append(["Victory", 600])
	elif outcome == "draw":
		lines.append(["Draw", 250])
	else:
		lines.append(["Participation", 100])
	if bool(r.get("mvp", false)):
		lines.append(["Team MVP", 200])
	var diff := int(setting("difficulty"))
	var mults: Array = [0.8, 1.0, 1.25, 1.5]
	var mult: float = float(mults[clampi(diff, 0, 3)])
	var xp := 0
	for l in lines:
		xp += int(l[1])
	var bonus := int(xp * mult) - xp
	if bonus != 0:
		lines.append(["Difficulty (%s)" % DIFF_NAMES[diff], bonus])
		xp += bonus

	var old_info := level_info(int(save["player_xp"]), false)
	save["player_xp"] = int(save["player_xp"]) + xp
	var new_info := level_info(int(save["player_xp"]), false)
	var unlocks: Array = []
	for lv in range(int(old_info[0]) + 1, int(new_info[0]) + 1):
		for id in weapon_order:
			if int(weapons[id]["unlock"]) == lv:
				unlocks.append("Rank %d: %s unlocked" % [lv, weapons[id]["name"]])
		if lv == 12:
			unlocks.append("Rank 12: Second frag grenade")

	var guns: Array = []
	var gun_levelups := 0
	var gk: Dictionary = r.get("gun_kills", {})
	var gh: Dictionary = r.get("gun_heads", {})
	var gd: Dictionary = r.get("gun_damage", {})
	var used: Array = r.get("guns_used", [])
	for gid in used:
		var id := str(gid)
		if not weapons.has(id):
			continue
		var gxp := int(gk.get(id, 0)) * 100 + int(gh.get(id, 0)) * 50 + int(float(gd.get(id, 0.0)) * 0.25)
		if outcome == "win":
			gxp += 100
		var g_old := level_info(gun_total_xp(id), true)
		save["gun_xp"][id] = gun_total_xp(id) + gxp
		var g_new := level_info(gun_total_xp(id), true)
		var g_unlocks: Array = []
		gun_levelups += int(g_new[0]) - int(g_old[0])
		for lv in range(int(g_old[0]) + 1, int(g_new[0]) + 1):
			for aid in attachments.keys():
				if int(attachments[aid]["unlock"]) == lv and att_allowed(id, str(aid)):
					g_unlocks.append(str(attachments[aid]["name"]))
		guns.append({"id": id, "name": weapons[id]["name"], "xp": gxp, "old": g_old, "new": g_new, "unlocks": g_unlocks})

	var chal_lines: Array = []
	var chal_in: Dictionary = r.get("chal", {})
	for gid in chal_in.keys():
		var id := str(gid)
		if not weapons.has(id):
			continue
		var all_before := challenges_done(id) >= challenges.size()
		var gl := gun_level(id)
		var per: Dictionary = chal_in[gid]
		for cid in per.keys():
			var c := challenge_def(str(cid))
			if c.is_empty() or gl < int(c["level"]) or challenge_complete(id, str(cid)):
				continue
			if not save["chal"].has(id) or not (save["chal"][id] is Dictionary):
				save["chal"][id] = {}
			var before := challenge_progress(id, str(cid))
			var after := mini(int(c["goal"]), before + int(per[cid]))
			save["chal"][id][str(cid)] = after
			var line := "%s  %s  %d/%d" % [weapons[id]["name"], c["name"], after, int(c["goal"])]
			if after >= int(c["goal"]):
				line = "CHALLENGE COMPLETE  %s  %s  ->  %s finish" % [weapons[id]["name"], c["name"], finish_name_for(str(cid))]
				unlocks.append("%s: %s finish (challenge %s)" % [weapons[id]["name"], finish_name_for(str(cid)), c["name"]])
			chal_lines.append(line)
		if not all_before and challenges_done(id) >= challenges.size():
			unlocks.append("%s: GOLD MASTERY unlocked!" % weapons[id]["name"])
	var stt: Dictionary = save["stats"]
	stt["matches"] = int(stt["matches"]) + 1
	if outcome == "win":
		stt["wins"] = int(stt["wins"]) + 1
	stt["kills"] = int(stt["kills"]) + kills
	stt["headshots"] = int(stt["headshots"]) + heads
	if not bool(r.get("alive_end", false)):
		stt["deaths"] = int(stt["deaths"]) + 1
	stt["best_kills"] = maxi(int(stt["best_kills"]), kills)
	var cr := int(xp * 0.6) + gun_levelups * 150 + (int(new_info[0]) - int(old_info[0])) * 500
	save["credits"] = credits() + cr
	save_game()
	return {"result": r, "lines": lines, "total": xp, "old": old_info, "new": new_info, "unlocks": unlocks, "guns": guns,
		"credits": cr, "gun_levelups": gun_levelups, "chal_lines": chal_lines}


# ------------------------------------------------------------------ input
func _key(k: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = k
	return e


func _jb(b: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	return e


func _ja(axis: JoyAxis, v: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = v
	return e


func _mb(b: MouseButton) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = b
	return e


func _set_action(aname: String, events: Array, deadzone: float = 0.3) -> void:
	if InputMap.has_action(aname):
		InputMap.action_erase_events(aname)
	else:
		InputMap.add_action(aname, deadzone)
	InputMap.action_set_deadzone(aname, deadzone)
	for e in events:
		InputMap.action_add_event(aname, e)


# ------------------------------------------------------------------ analog triggers
var trigger_bumpers := false
var _trig_on: Array = [false, false]          # [left, right]
var _trig_rest: Array = [0.0, 0.0]            # learned resting value per trigger
var _trig_last: Array = [0.0, 0.0]
var _trig_still: Array = [0.0, 0.0]           # seconds the value has stayed the same
var _trig_frame := -1


func _update_triggers() -> void:
	var fr := Engine.get_process_frames()
	if fr == _trig_frame:
		return
	var dt := 1.0 / maxf(Engine.get_frames_per_second(), 20.0) if _trig_frame >= 0 else 0.0
	dt *= float(fr - _trig_frame) if _trig_frame >= 0 else 0.0
	_trig_frame = fr
	var pads := Input.get_connected_joypads()
	for side: int in 2:
		var axis := JOY_AXIS_TRIGGER_LEFT if side == 0 else JOY_AXIS_TRIGGER_RIGHT
		var v := 0.0
		var best := -1.0
		for dev: int in pads:
			var a := Input.get_joy_axis(dev, axis)
			if absf(a - float(_trig_rest[side])) > best:
				best = absf(a - float(_trig_rest[side]))
				v = a
		# a value that sits perfectly still below "fully pulled" is the trigger at rest (0 on most pads,
		# 0.5 on the Android handhelds with the bug); a lower value always means a lower rest
		if absf(v - float(_trig_last[side])) < 0.002:
			_trig_still[side] = float(_trig_still[side]) + dt
		else:
			_trig_still[side] = 0.0
		_trig_last[side] = v
		if v < float(_trig_rest[side]):
			_trig_rest[side] = v
		elif float(_trig_still[side]) > 0.25 and v > float(_trig_rest[side]) + 0.05 and v > 0.4 and v < 0.6:
			_trig_rest[side] = v
		var rest: float = _trig_rest[side]
		var th := maxf(0.2, (1.0 - rest) * 0.45)
		var dev2 := v - rest
		if bool(_trig_on[side]):
			_trig_on[side] = dev2 > th * 0.55       # hysteresis: let go a little before it counts as released
		else:
			_trig_on[side] = dev2 > th


## Raw analog trigger state (0 = left/L2, 1 = right/R2), with the Android rest-value fix.
func trigger_down(side: int) -> bool:
	_update_triggers()
	return bool(_trig_on[side])


## Held state of a combat action, including whichever analog trigger it is on in the current layout.
func held(action: String) -> bool:
	if Input.is_action_pressed(action):
		return true
	match action:
		"fire":
			return not trigger_bumpers and trigger_down(1)
		"ads":
			return not trigger_bumpers and trigger_down(0)
		"grenade":
			return trigger_bumpers and trigger_down(1)
		"tactical":
			return trigger_bumpers and trigger_down(0)
	return false


func setup_input() -> void:
	var bumpers: bool = bool(setting("bumper_fire"))
	_set_action("move_forward", [_key(KEY_W), _ja(JOY_AXIS_LEFT_Y, -1.0)], 0.18)
	_set_action("move_back", [_key(KEY_S), _ja(JOY_AXIS_LEFT_Y, 1.0)], 0.18)
	_set_action("move_left", [_key(KEY_A), _ja(JOY_AXIS_LEFT_X, -1.0)], 0.18)
	_set_action("move_right", [_key(KEY_D), _ja(JOY_AXIS_LEFT_X, 1.0)], 0.18)
	_set_action("look_left", [_key(KEY_LEFT), _ja(JOY_AXIS_RIGHT_X, -1.0)], 0.12)
	_set_action("look_right", [_key(KEY_RIGHT), _ja(JOY_AXIS_RIGHT_X, 1.0)], 0.12)
	_set_action("look_up", [_key(KEY_UP), _ja(JOY_AXIS_RIGHT_Y, -1.0)], 0.12)
	_set_action("look_down", [_key(KEY_DOWN), _ja(JOY_AXIS_RIGHT_Y, 1.0)], 0.12)
	# The analog triggers are NOT bound as actions: on Android handhelds (Retroid, Odin...) Godot often
	# reports a released trigger as 0.5 instead of 0, so an axis action stays "pressed" forever after the
	# first pull. trigger_held() reads them itself and learns each trigger's real resting value.
	trigger_bumpers = bumpers
	if bumpers:
		_set_action("fire", [_mb(MOUSE_BUTTON_LEFT), _jb(JOY_BUTTON_RIGHT_SHOULDER)], 0.4)
		_set_action("ads", [_mb(MOUSE_BUTTON_RIGHT), _jb(JOY_BUTTON_LEFT_SHOULDER)], 0.4)
		_set_action("grenade", [_key(KEY_G)], 0.4)
		_set_action("tactical", [_key(KEY_T)], 0.4)
	else:
		_set_action("fire", [_mb(MOUSE_BUTTON_LEFT)], 0.4)
		_set_action("ads", [_mb(MOUSE_BUTTON_RIGHT)], 0.4)
		_set_action("grenade", [_key(KEY_G), _jb(JOY_BUTTON_RIGHT_SHOULDER)], 0.4)
		_set_action("tactical", [_key(KEY_T), _jb(JOY_BUTTON_LEFT_SHOULDER)], 0.4)
	_set_action("spec_prev", [_key(KEY_Q), _jb(JOY_BUTTON_LEFT_SHOULDER)])
	_set_action("spec_next", [_key(KEY_E), _jb(JOY_BUTTON_RIGHT_SHOULDER)])
	_set_action("jump", [_key(KEY_SPACE), _jb(JOY_BUTTON_A)])
	_set_action("crouch", [_key(KEY_C), _key(KEY_CTRL), _jb(JOY_BUTTON_B)])
	_set_action("reload", [_key(KEY_R), _jb(JOY_BUTTON_X)])
	_set_action("switch_weapon", [_key(KEY_1), _key(KEY_2), _jb(JOY_BUTTON_Y)])
	_set_action("sprint", [_key(KEY_SHIFT), _jb(JOY_BUTTON_LEFT_STICK)])
	_set_action("pause", [_key(KEY_ESCAPE), _key(KEY_P), _jb(JOY_BUTTON_START)])
	_set_action("scoreboard", [_key(KEY_TAB), _jb(JOY_BUTTON_BACK)])
	_set_action("fast_forward", [_key(KEY_F), _jb(JOY_BUTTON_Y)])
	_set_action("ui_modify", [_key(KEY_X), _jb(JOY_BUTTON_X)])
	_set_action("firing_range", [_key(KEY_TAB), _jb(JOY_BUTTON_BACK)])
	# Make sure menus work with the controller.
	_add_events("ui_accept", [_jb(JOY_BUTTON_A)])
	_add_events("ui_cancel", [_jb(JOY_BUTTON_B)])
	_add_events("ui_up", [_jb(JOY_BUTTON_DPAD_UP), _ja(JOY_AXIS_LEFT_Y, -1.0)])
	_add_events("ui_down", [_jb(JOY_BUTTON_DPAD_DOWN), _ja(JOY_AXIS_LEFT_Y, 1.0)])
	_add_events("ui_left", [_jb(JOY_BUTTON_DPAD_LEFT), _ja(JOY_AXIS_LEFT_X, -1.0)])
	_add_events("ui_right", [_jb(JOY_BUTTON_DPAD_RIGHT), _ja(JOY_AXIS_LEFT_X, 1.0)])


func _add_events(aname: String, events: Array) -> void:
	if not InputMap.has_action(aname):
		InputMap.add_action(aname, 0.5)
	for e in events:
		if not InputMap.action_has_event(aname, e):
			InputMap.action_add_event(aname, e)
