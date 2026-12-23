class_name WardrobeDoors
extends Node3D

@export var open_angle_deg: float = 72.0
@export var ajar_left_deg: float = 16.0
@export var ajar_right_deg: float = 18.0

var _tween: Tween = null

@onready var _hinge_l: Node3D = $DoorHingeL
@onready var _hinge_r: Node3D = $DoorHingeR

func _ready() -> void:
	_hinge_l.rotation.y = -deg_to_rad(ajar_left_deg)
	_hinge_r.rotation.y = deg_to_rad(ajar_right_deg)

func open_doors() -> void:
	_animate(-deg_to_rad(open_angle_deg), deg_to_rad(open_angle_deg), 0.25)

func close_doors() -> void:
	_animate(-deg_to_rad(ajar_left_deg), deg_to_rad(ajar_right_deg), 0.25)

func _animate(target_l: float, target_r: float, duration: float) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(_hinge_l, "rotation:y", target_l, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_hinge_r, "rotation:y", target_r, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)