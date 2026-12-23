class_name SecurityCamera
extends Node3D

@export var camera_id: String = "CAM-01"
@export var room_name: String = "Sótano"
@export var detection_range: float = 11.0
@export var detection_fov_deg: float = 55.0
@export var detection_time_required: float = 2.5
@export var pan_enabled: bool = true
@export var pan_angle_deg: float = 18.0
@export var pan_speed: float = 0.45
@export var use_look_target: bool = false
@export var look_target: Vector3 = Vector3.ZERO

@onready var pivot: Node3D = $Pivot
@onready var cam_view: Camera3D = $Pivot/Camera3D

var _base_yaw: float = 0.0
var _pan_time: float = 0.0
var _spot_timer: float = 0.0
var _alert_cooldown: float = 0.0
var _warned: bool = false

func _ready() -> void:
	add_to_group("security_cameras")
	if use_look_target:
		pivot.look_at(look_target, Vector3.UP)
	_base_yaw = pivot.rotation.y
	pan_angle_deg = clampf(pan_angle_deg, 0.0, 18.0)

func _physics_process(delta: float) -> void:
	if _alert_cooldown > 0.0:
		_alert_cooldown = maxf(0.0, _alert_cooldown - delta)

	if pan_enabled:
		_pan_time += delta
		pivot.rotation.y = _base_yaw + sin(_pan_time * pan_speed) * deg_to_rad(pan_angle_deg)

	var player: Node3D = get_tree().get_first_node_in_group("player") as Node3D
	if player == null or GameManager.current_state != GameManager.GameState.PLAYING:
		_spot_timer = maxf(0.0, _spot_timer - delta * 1.5)
		return

	if _can_see_player(player):
		_spot_timer += delta
		if _spot_timer >= detection_time_required and _alert_cooldown <= 0.0:
			_alert_cooldown = 10.0
			# Silent alert: enemies only learn the player's location if a camera in their zone sees them.
			# Never show a HUD warning telling the player they are being watched.
			GameManager.emit_noise(player.global_position, 14.0, "camera_" + camera_id)
	else:
		_spot_timer = maxf(0.0, _spot_timer - delta * 1.2)
		if _spot_timer <= 0.1:
			_warned = false

func _can_see_player(player: Node3D) -> bool:
	var origin: Vector3 = cam_view.global_position
	var target: Vector3 = player.global_position + Vector3(0.0, 1.1, 0.0)
	var to_target: Vector3 = target - origin
	var dist: float = to_target.length()
	if dist > detection_range or dist < 0.05:
		return false

	var forward: Vector3 = -cam_view.global_transform.basis.z.normalized()
	var dir: Vector3 = to_target / dist
	var angle: float = forward.angle_to(dir)
	if angle > deg_to_rad(detection_fov_deg * 0.5):
		return false

	var space_state: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(origin, target)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var result: Dictionary = space_state.intersect_ray(query)
	if result.is_empty():
		return false
	return result.get("collider") == player

func is_seeing_player_now(player: Node3D) -> bool:
	if player == null or GameManager.current_state != GameManager.GameState.PLAYING:
		return false
	return _can_see_player(player)

func get_view_transform() -> Transform3D:
	return cam_view.global_transform
