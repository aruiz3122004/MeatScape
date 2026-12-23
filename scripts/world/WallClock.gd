class_name WallClock
extends Node3D

@onready var hour_pivot: Node3D = $HourPivot
@onready var minute_pivot: Node3D = $MinutePivot
@onready var time_label: Label3D = $TimeLabel3D

func _ready() -> void:
	GameManager.time_updated.connect(_on_time_updated)
	_on_time_updated(GameManager.current_hour, GameManager.current_minute, GameManager.is_night)

func _on_time_updated(hour: int, minute: int, _is_night: bool) -> void:
	if time_label != null:
		time_label.text = "%02d:%02d" % [hour, minute]
	if minute_pivot != null:
		minute_pivot.rotation.z = -(float(minute) / 60.0) * TAU
	if hour_pivot != null:
		hour_pivot.rotation.z = -((float(hour % 12) + float(minute) / 60.0) / 12.0) * TAU
