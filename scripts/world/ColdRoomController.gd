class_name ColdRoomController
extends Node3D

@export var drip_duration_seconds: float = 25.0
@export var drip_cull_distance: float = 12.0

var _drip_elapsed: float = 0.0
var _distance_timer: float = 0.0
var _puddles: Array[Node3D] = []
var _drippers: Array[CPUParticles3D] = []

func _ready() -> void:
	for p_name: String in ["Puddle1", "Puddle2", "Puddle3", "TablePuddle"]:
		var p_node: Node3D = get_node_or_null(p_name) as Node3D
		if p_node != null:
			p_node.scale = Vector3(0.28, 1.0, 0.28)
			_puddles.append(p_node)

	for d_name: String in ["BloodDrip1", "BloodDrip2", "BloodDrip3"]:
		var d_node: CPUParticles3D = get_node_or_null(d_name) as CPUParticles3D
		if d_node != null:
			d_node.emitting = true
			_drippers.append(d_node)

func _process(delta: float) -> void:
	_drip_elapsed += delta
	var t: float = clampf(_drip_elapsed / drip_duration_seconds, 0.0, 1.0)
	var s: float = lerpf(0.28, 1.0, t)
	for p: Node3D in _puddles:
		p.scale = Vector3(s, 1.0, s)

	if _drip_elapsed >= drip_duration_seconds:
		for d: CPUParticles3D in _drippers:
			d.emitting = false
		set_process(false)
		return

	# Only emit drips while the player is nearby (checked twice per second)
	_distance_timer -= delta
	if _distance_timer <= 0.0:
		_distance_timer = 0.5
		var player: Node3D = get_tree().get_first_node_in_group("player") as Node3D
		var near: bool = player == null or player.global_position.distance_to(global_position) < drip_cull_distance
		for d: CPUParticles3D in _drippers:
			d.emitting = near