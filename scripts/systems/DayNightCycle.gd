class_name DayNightCycle
extends Node

@export var sun_moon_light_path: NodePath
@export var world_environment_path: NodePath

var _sun_moon: DirectionalLight3D = null
var _world_env: WorldEnvironment = null

func _ready() -> void:
	if not sun_moon_light_path.is_empty():
		var candidate_light: Node = get_node_or_null(sun_moon_light_path)
		if candidate_light is DirectionalLight3D:
			_sun_moon = candidate_light as DirectionalLight3D
	if not world_environment_path.is_empty():
		var candidate_env: Node = get_node_or_null(world_environment_path)
		if candidate_env is WorldEnvironment:
			_world_env = candidate_env as WorldEnvironment
	_apply_cycle()

func _process(_delta: float) -> void:
	_apply_cycle()

func _apply_cycle() -> void:
	if GameManager.drose_blackout_active:
		if _sun_moon != null:
			_sun_moon.light_energy = 0.03
		if _world_env != null and _world_env.environment != null:
			var dark_env: Environment = _world_env.environment
			dark_env.ambient_light_energy = 0.09
			dark_env.fog_density = 0.022
			dark_env.fog_light_color = Color(0.02, 0.015, 0.02, 1.0)
			dark_env.background_color = Color(0.01, 0.008, 0.012, 1.0)
		return
	var p: float = GameManager.get_day_progress()
	var day_factor: float = clampf(sin((p - 0.25) * TAU) * 1.4 + 0.35, 0.0, 1.0)

	if _sun_moon != null:
		_sun_moon.rotation_degrees.x = lerpf(-22.0, -68.0, day_factor)
		_sun_moon.rotation_degrees.y = p * 360.0 - 90.0
		_sun_moon.light_energy = lerpf(0.16, 0.78, day_factor)
		_sun_moon.light_color = Color(0.55, 0.65, 0.88, 1.0).lerp(Color(0.85, 0.82, 0.76, 1.0), day_factor)

	if _world_env != null and _world_env.environment != null:
		var env: Environment = _world_env.environment
		env.ambient_light_energy = lerpf(0.62, 0.84, day_factor)
		env.fog_density = lerpf(0.013, 0.007, day_factor)
		env.fog_light_color = Color(0.06, 0.068, 0.085, 1.0).lerp(Color(0.20, 0.21, 0.23, 1.0), day_factor)
		env.background_color = Color(0.03, 0.035, 0.045, 1.0).lerp(Color(0.15, 0.16, 0.18, 1.0), day_factor)
