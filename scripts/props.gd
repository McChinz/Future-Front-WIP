class_name PropKit
extends RefCounted
## Loads the city prop models (models/props/props.glb) and draws them in spatially chunked
## MultiMeshes, so thousands of detailed props cost a handful of draw calls and far chunks
## are culled by distance. Also batches plain boxes (trim, curbs, crosswalks) the same way.

const CHUNK := 100.0
# distance at which each prop type stops drawing (metres)
const RANGE := {"bench": 85.0, "bin": 70.0, "bollard": 70.0, "hydrant": 70.0, "kiosk": 110.0, "vending": 110.0,
	"planter": 110.0, "barrier": 140.0, "car_sedan": 190.0, "car_coupe": 190.0, "car_van": 190.0, "lamp": 260.0,
	"signal": 220.0, "signal_mast": 260.0, "litter": 55.0, "trash_bag": 80.0, "cardboard": 70.0, "tire": 70.0,
	"rubble_s": 90.0, "rubble_l": 160.0, "cone": 90.0, "pallet": 80.0, "tree_pit": 70.0, "newsbox": 90.0, "dumpster": 120.0, "ac_unit": 150.0, "water_tank": 260.0, "antenna": 300.0, "dish": 220.0, "vent": 160.0}

static var _meshes: Dictionary = {}
var _items: Dictionary = {}     # key "name|cx|cz" -> [mesh, Array[Transform3D], Array[Color], range]
var _boxes: Dictionary = {}     # key "matid|cx|cz" -> [material, Array[Transform3D], range]
var _unit_box: BoxMesh
var body: StaticBody3D


static func load_meshes() -> void:
	if not _meshes.is_empty():
		return
	var scn: PackedScene = load("res://models/props/props.glb")
	if scn == null:
		return
	var inst := scn.instantiate()
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.albedo_color = Color.WHITE
	paint.metallic = 0.55
	paint.roughness = 0.32
	for n in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var msh := mi.mesh.duplicate() as Mesh
		for i: int in msh.get_surface_count():
			var mat := msh.surface_get_material(i)
			if mat == null:
				continue
			if mat.resource_name == "paint":
				msh.surface_set_material(i, paint)
			elif mat is StandardMaterial3D and (mat as StandardMaterial3D).emission_enabled:
				var em := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
				em.emission_energy_multiplier = 2.6
				em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				msh.surface_set_material(i, em)
		_meshes[str(mi.name)] = msh
	inst.free()


static func mesh(pname: String) -> Mesh:
	load_meshes()
	return _meshes.get(pname, null)


var xform := Transform3D.IDENTITY   # applied to everything added (placing pieces built in local space)


func _init(parent: Node3D) -> void:
	load_meshes()
	_unit_box = BoxMesh.new()
	_unit_box.size = Vector3.ONE
	body = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	parent.add_child(body)


func _ck(p: Vector3) -> String:
	return "%d|%d" % [floori(p.x / CHUNK), floori(p.z / CHUNK)]


## Place a prop. `xf` is the full transform; `col` tints 'paint' surfaces (cars).
func add(pname: String, xf: Transform3D, col: Color = Color.WHITE) -> void:
	if not _meshes.has(pname):
		return
	xf = xform * xf
	var key := pname + "|" + _ck(xf.origin)
	if not _items.has(key):
		_items[key] = [_meshes[pname], [], [], float(RANGE.get(pname, 150.0))]
	var e: Array = _items[key]
	(e[1] as Array).append(xf)
	(e[2] as Array).append(col)


## Batched plain box (unit cube scaled by the basis) with a shared material.
func add_box(mat: Material, xf: Transform3D, vis_range: float = 0.0) -> void:
	xf = xform * xf
	var key := "%d|%s" % [mat.get_instance_id(), _ck(xf.origin)]
	if not _boxes.has(key):
		_boxes[key] = [mat, [], vis_range]
	((_boxes[key] as Array)[1] as Array).append(xf)


## Invisible box collider (for props and batched geometry).
func collider(xf: Transform3D, size: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.transform = xform * xf
	body.add_child(cs)


func finish(root: Node3D) -> void:
	for key: String in _items.keys():
		var e: Array = _items[key]
		var xfs: Array = e[1]
		var cols: Array = e[2]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = e[0]
		mm.instance_count = xfs.size()
		for i: int in xfs.size():
			mm.set_instance_transform(i, xfs[i])
			mm.set_instance_color(i, cols[i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.visibility_range_end = float(e[3])
		mi.visibility_range_end_margin = 8.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	for key2: String in _boxes.keys():
		var b: Array = _boxes[key2]
		var bx: Array = b[1]
		var mm2 := MultiMesh.new()
		mm2.transform_format = MultiMesh.TRANSFORM_3D
		mm2.mesh = _unit_box
		mm2.instance_count = bx.size()
		for i: int in bx.size():
			mm2.set_instance_transform(i, bx[i])
		var mi2 := MultiMeshInstance3D.new()
		mi2.multimesh = mm2
		mi2.material_override = b[0]
		if float(b[2]) > 0.0:
			mi2.visibility_range_end = float(b[2])
			mi2.visibility_range_end_margin = 8.0
		mi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi2)
	_items.clear()
	_boxes.clear()


static func box_xf(pos: Vector3, size: Vector3, rot_y: float = 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, rot_y) * Basis.from_scale(size), pos)
