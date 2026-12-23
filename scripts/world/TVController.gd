class_name TVController
extends Node3D

const SLIDE_1: Texture2D = preload("res://assets/textures/tv_wanted_1.jpg")
const SLIDE_2: Texture2D = preload("res://assets/textures/tv_wanted_2.jpg")
const SLIDE_3: Texture2D = preload("res://assets/textures/tv_wanted_3.jpg")
const SLIDE_4: Texture2D = preload("res://assets/textures/tv_wanted_4.jpg")

@onready var screen_on_mesh: MeshInstance3D = $TVScreenOn
@onready var screen_off_mesh: MeshInstance3D = $TVScreenOff
@onready var screen_light: OmniLight3D = $ScreenLight

var _slides: Array[Texture2D] = []
var _screen_mat: StandardMaterial3D = null
var _is_on: bool = false
var _slide_index: int = 0
var _slide_timer: float = 0.0
var _tween: Tween = null

func _ready() -> void:
	_slides = [SLIDE_1, SLIDE_2, SLIDE_3, SLIDE_4]
	_screen_mat = StandardMaterial3D.new()
	_screen_mat.roughness = 0.2
	_screen_mat.emission_enabled = true
	_screen_mat.emission_energy_multiplier = 0.95
	screen_on_mesh.material_override = _screen_mat

	# Force TV genuinely OFF at startup
	_is_on = false
	screen_on_mesh.visible = false
	screen_on_mesh.scale = Vector3(0.02, 0.02, 1.0)
	screen_off_mesh.visible = true
	screen_light.visible = false

func toggle_tv() -> bool:
	if _tween != null and _tween.is_valid():
		_tween.kill()

	_is_on = not _is_on
	if _is_on:
		_slide_index = 0
		_slide_timer = 0.0
		_apply_slide(0)
		screen_on_mesh.visible = true
		screen_on_mesh.scale = Vector3(0.04, 0.015, 1.0)
		_screen_mat.emission_energy_multiplier = 2.8
		screen_light.visible = true

		# CRT electron-beam turn-on animation
		_tween = create_tween()
		_tween.tween_property(screen_on_mesh, "scale:x", 1.0, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_tween.parallel().tween_property(_screen_mat, "emission_energy_multiplier", 1.8, 0.14)
		_tween.tween_property(screen_on_mesh, "scale:y", 1.0, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_tween.parallel().tween_property(_screen_mat, "emission_energy_multiplier", 0.95, 0.24)
	else:
		screen_light.visible = false
		_tween = create_tween()
		_tween.tween_property(screen_on_mesh, "scale:y", 0.02, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_tween.tween_property(screen_on_mesh, "scale:x", 0.02, 0.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_tween.tween_callback(func() -> void:
			if not _is_on:
				screen_on_mesh.visible = false
		)
	return _is_on

func is_tv_on() -> bool:
	return _is_on

func _process(delta: float) -> void:
	if not _is_on or _slides.is_empty():
		return
	_slide_timer += delta
	if _slide_timer >= 2.6:
		_slide_timer = 0.0
		_slide_index = (_slide_index + 1) % _slides.size()
		_apply_slide(_slide_index)
		_screen_mat.emission_energy_multiplier = 1.6
		var flash: Tween = create_tween()
		flash.tween_property(_screen_mat, "emission_energy_multiplier", 0.95, 0.22)

func _apply_slide(idx: int) -> void:
	if idx < 0 or idx >= _slides.size():
		return
	var tex: Texture2D = _slides[idx]
	_screen_mat.albedo_texture = tex
	_screen_mat.emission_texture = tex
