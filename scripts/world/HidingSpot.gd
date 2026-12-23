class_name HidingSpot
extends Area3D

@export var spot_name: String = "Armario"
@export_enum("closet", "under_bed", "corner") var hiding_type: String = "closet"
@export var look_out_yaw_deg: float = 0.0
@export var hide_eye_y: float = 1.35
@export var hide_offset: Vector3 = Vector3(0.0, 0.05, 0.0)
@export var exit_offset: Vector3 = Vector3(0.0, 0.05, 1.25)
@export var trigger_size: Vector3 = Vector3.ZERO
@export var linked_prop: NodePath = NodePath("")

var is_occupied: bool = false
var spotted_entering: bool = false
var _resolved_prop: Node = null

func _ready() -> void:
	add_to_group("interactable")
	add_to_group("hiding_spots")
	if trigger_size.length() > 0.01:
		var col: CollisionShape3D = get_node_or_null("CollisionShape3D") as CollisionShape3D
		if col != null:
			var box: BoxShape3D = BoxShape3D.new()
			box.size = trigger_size
			col.shape = box
			col.position.y = trigger_size.y * 0.5
	call_deferred("_resolve_linked_prop")

func _resolve_linked_prop() -> void:
	if not linked_prop.is_empty():
		_resolved_prop = get_node_or_null(linked_prop)
		if _resolved_prop != null:
			return
	if hiding_type != "closet":
		return
	var best: Node = null
	var best_dist: float = 1.65
	var root: Node = get_tree().current_scene
	if root == null:
		return
	for container_name: String in ["FurnitureProps", "HouseDetails"]:
		var container: Node = root.get_node_or_null(container_name)
		if container == null:
			continue
		for child: Node in container.get_children():
			if child is Node3D and child.has_method("open_doors"):
				var d: float = (child as Node3D).global_position.distance_to(global_position)
				if d < best_dist:
					best_dist = d
					best = child
	_resolved_prop = best

func get_prompt() -> String:
	if is_occupied:
		return "[ESPACIO] Salir de " + spot_name
	return "[ESPACIO] Esconderse en " + spot_name

func _player_busy(player: Node3D) -> bool:
	return player != null and player.has_method("is_in_hiding_transition") and bool(player.call("is_in_hiding_transition"))

func set_doors_open(open: bool) -> void:
	var prop: Node = _resolved_prop
	if prop == null and not linked_prop.is_empty():
		prop = get_node_or_null(linked_prop)
	if prop == null:
		return
	if open and prop.has_method("open_doors"):
		prop.call("open_doors")
	elif not open and prop.has_method("close_doors"):
		prop.call("close_doors")

func interact(player: Node3D) -> void:
	if _player_busy(player):
		return
	if is_occupied:
		exit_hiding(player)
	else:
		enter_hiding(player)

func _was_spotted_by_any_enemy() -> bool:
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		if node.has_method("saw_player_recently") and bool(node.call("saw_player_recently")):
			return true
	return false

func enter_hiding(player: Node3D) -> void:
	if player == null or _player_busy(player):
		return
	spotted_entering = _was_spotted_by_any_enemy()
	is_occupied = true
	var target_hide_pos: Vector3 = to_global(hide_offset)
	# Move closet camera slightly closer to the slatted doors so the player can clearly see outside
	if hiding_type == "closet":
		var yaw_rad: float = deg_to_rad(look_out_yaw_deg)
		var look_forward: Vector3 = Vector3(-sin(yaw_rad), 0.0, -cos(yaw_rad))
		target_hide_pos += look_forward * 0.22
	if player.has_method("enter_hiding_spot"):
		player.call("enter_hiding_spot", self, target_hide_pos, to_global(exit_offset), hiding_type, look_out_yaw_deg, hide_eye_y)
	GameManager.set_game_state(GameManager.GameState.HIDING)

func exit_hiding(player: Node3D) -> void:
	if not is_occupied or _player_busy(player):
		return
	is_occupied = false
	spotted_entering = false
	if player != null and player.has_method("exit_hiding_spot"):
		player.call("exit_hiding_spot")
	else:
		GameManager.set_game_state(GameManager.GameState.PLAYING)