class_name Elevator
extends AnimatableBody3D
## Skyscraper lift: stand in the car for a moment and it takes you to the next stop (up to the roof, then back
## down). Standing at a landing door calls it to your floor. The car is a moving platform, so you ride it.

const SPEED := 4.5
var stops: Array = []          # world y of the car floor at each landing
var names: Array = []          # label per landing
var at := 0
var target := -1
var dir := 1
var wait := 2.0
var inside_t := 0.0
var half := 1.35
var door_z := 1.7              # landing doors are on the car's +Z side
var label: Label3D
var player: Node3D
var bot_req := -1              # a bot asked for this stop


func bot_call(stop: int) -> void:
	if stop != at or target >= 0:
		bot_req = stop
	if wait > 1.0 and stop != at:
		wait = 1.0


func _ready() -> void:
	sync_to_physics = true


func _physics_process(dt: float) -> void:
	if stops.is_empty():
		return
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as Node3D
	var cp := global_position
	var p := player.global_position if player != null else Vector3(INF, INF, INF)
	var inside := player != null and absf(p.x - cp.x) < half and absf(p.z - cp.z) < half and p.y > cp.y - 0.6 and p.y < cp.y + 2.6
	if target >= 0:
		var ty := float(stops[target])
		var dy := ty - cp.y
		var stp := signf(dy) * minf(absf(dy), SPEED * dt * clampf(absf(dy) * 0.8 + 0.25, 0.25, 1.0))
		global_position = Vector3(cp.x, cp.y + stp, cp.z)
		if absf(dy) < 0.01:
			global_position = Vector3(cp.x, ty, cp.z)
			at = target
			target = -1
			wait = 2.2
			inside_t = 0.0
	else:
		wait -= dt
		inside_t = inside_t + dt if inside else 0.0
		if inside and inside_t > 1.3 and wait <= 0.0:
			if at >= stops.size() - 1:
				dir = -1
			elif at <= 0:
				dir = 1
			target = at + dir
		elif bot_req >= 0 and bot_req != at and wait <= 0.0 and not inside:
			target = bot_req
			dir = 1 if bot_req > at else -1
			bot_req = -1
		elif not inside and player != null and wait <= 0.0:
			for i: int in stops.size():
				if i == at:
					continue
				var sy := float(stops[i])
				if absf(p.y - sy) < 1.8 and Vector2(p.x - cp.x, p.z - (cp.z + door_z + 1.2)).length() < 3.2:
					target = i
					dir = 1 if i > at else -1
					break
	if label != null:
		var arrow := ""
		if target >= 0:
			arrow = "▲ " if target > at else "▼ "
		var nm := str(names[at]) if target < 0 else str(names[target])
		label.text = arrow + nm + ("" if target >= 0 or not inside else "\nhold still to ride")
