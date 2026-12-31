class_name BadEndingCinematic
extends Node3D
## Bad Ending cinematic (5 scenes) triggered when immortal Drose catches the player:
## 1. Drose rushes into the player's body. (no narrator subtitle)
## 2. Player's eyes ignite crimson red. (no narrator subtitle)
##    --- FLASHBACK ---
## 3. Father seated from behind inside the candle circle with the ritual book,
##    making the pact with Drose (spoken dialogue).
## 4. Drose emerges from the book and possesses every family member one by one
##    with body recoil, smoke burst, and glowing crimson eyes (no narrator subtitle).
## 5. Drose floats beside the black urn in the living room, speaks his line,
##    stretches into dark smoke and dives inside the urn, shaking it.

const MAIN_MENU_PATH: String = "res://scenes/ui/MainMenu.tscn"
const GAME_SCENE_PATH: String = "res://scenes/world/MeatScapeHouse.tscn"
const CONCRETE_MAT: Material = preload("res://assets/materials/mat_concrete_raw.tres")
const WOOD_MAT: Material = preload("res://assets/materials/mat_wood_old.tres")

var _camera: Camera3D = null
var _stage_possess: Node3D = null
var _stage_eyes: Node3D = null
var _stage_flashback: Node3D = null
var _stage_urn: Node3D = null

var _drose_lunge: Node3D = null
var _player_head_rig: Node3D = null
var _player_eyes: Array[MeshInstance3D] = []
var _flashback_drose: Node3D = null
var _family_rigs: Array[Node3D] = []
var _family_eye_groups: Array[Array] = []
var _family_chest_targets: Array[Vector3] = [
	Vector3(0.0, 0.92, 0.0),      # 0: Father
	Vector3(-1.95, 1.18, -0.45),  # 1: Mother
	Vector3(1.95, 1.14, -0.45),   # 2: Son
	Vector3(-1.25, 1.08, -1.70),  # 3: Daughter
	Vector3(1.25, 0.50, -1.70),   # 4: Dog
]
var _urn_node: Node3D = null
var _urn_drose: Node3D = null

var _fade_rect: ColorRect = null
var _crimson_flash: ColorRect = null
var _subtitle_label: Label = null
var _title_card: Label = null
var _end_panel: PanelContainer = null
var _drone_player: AudioStreamPlayer = null
var _sfx_player: AudioStreamPlayer = null
var _sfx_rumble: AudioStreamWAV = null
var _sfx_spirit: AudioStreamWAV = null

var _seq_tween: Tween = null
var _panel_shown: bool = false
var _t: float = 0.0

func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_setup_env_and_cam()
	_build_stage_possess()
	_build_stage_eyes()
	_build_stage_flashback()
	_build_stage_urn()
	_build_ui()
	_setup_audio()
	_activate_stage(0)
	_start_sequence()

func _unhandled_input(event: InputEvent) -> void:
	if _panel_shown:
		return
	if event.is_action_pressed("exit_ui") or event.is_action_pressed("interact"):
		if _seq_tween != null and _seq_tween.is_valid():
			_seq_tween.kill()
		_subtitle_label.text = ""
		_title_card.visible = false
		_fade_rect.color.a = 1.0
		_show_bad_ending_panel()
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	_t += delta
	if _flashback_drose != null and _flashback_drose.visible:
		_flashback_drose.position.y = _flashback_drose.position.y + sin(_t * 3.8) * 0.0012
	if _urn_drose != null and _urn_drose.visible:
		_urn_drose.rotation.y += sin(_t * 1.4) * delta * 0.35

func _activate_stage(idx: int) -> void:
	_stage_possess.visible = (idx == 0)
	_stage_eyes.visible = (idx == 1)
	_stage_flashback.visible = (idx == 2)
	_stage_urn.visible = (idx == 3)

func _start_sequence() -> void:
	_fade_rect.color.a = 1.0
	_seq_tween = create_tween()
	var seq: Tween = _seq_tween

	# === ESCENA 1: El ente maligno entra a nuestro cuerpo ===
	seq.tween_callback(func() -> void:
		_activate_stage(0)
		_camera.fov = 62.0
		_camera.position = Vector3(0.0, 1.52, 2.2)
		_camera.look_at(Vector3(0.0, 1.45, -1.6), Vector3.UP)
		_play_sfx(_sfx_spirit, -2.0)
		_set_subtitle("")
	)
	seq.tween_property(_fade_rect, "color:a", 0.0, 0.55)
	seq.tween_callback(func() -> void:
		var tw: Tween = create_tween().set_parallel(true)
		tw.tween_property(_drose_lunge, "position", Vector3(0.0, 0.0, 1.85), 1.9).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		tw.tween_property(_drose_lunge, "scale", Vector3(1.5, 1.35, 1.5), 1.9)
	)
	seq.tween_interval(1.9)
	seq.tween_callback(func() -> void:
		_pulse_crimson()
		_play_sfx(_sfx_rumble, -1.5)
	)
	seq.tween_property(_fade_rect, "color:a", 1.0, 0.35)

	# === ESCENA 2: Nuestros ojos cambian de color a rojo ===
	seq.tween_callback(func() -> void:
		_activate_stage(1)
		_camera.fov = 46.0
		_camera.position = Vector3(0.0, 1.66, 1.15)
		_camera.look_at(Vector3(0.0, 1.62, 0.0), Vector3.UP)
		_player_head_rig.rotation_degrees = Vector3(24.0, 0.0, 0.0)
		_set_subtitle("")
	)
	seq.tween_property(_fade_rect, "color:a", 0.0, 0.6)
	seq.tween_callback(func() -> void:
		var tw_h: Tween = create_tween()
		tw_h.tween_property(_player_head_rig, "rotation_degrees:x", 0.0, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw_h.tween_callback(func() -> void:
			_ignite_eyes(_player_eyes, 4.2)
			_pulse_crimson()
			_play_sfx(_sfx_rumble, -2.0)
		)
	)
	seq.tween_interval(3.0)
	seq.tween_property(_fade_rect, "color:a", 1.0, 0.7)

	# === SALTO DE ESCENA: FLASHBACK ===
	seq.tween_callback(func() -> void:
		_set_subtitle("")
		_title_card.text = "TIEMPO ATRÁS  —  EL PACTO DEL PADRE"
		_title_card.visible = true
		_title_card.modulate.a = 0.0
		var tw_t: Tween = create_tween()
		tw_t.tween_property(_title_card, "modulate:a", 1.0, 0.55)
	)
	seq.tween_interval(2.4)
	seq.tween_callback(func() -> void:
		_title_card.visible = false
	)

	# === ESCENA 3: El Jefe/Padre de espaldas en el círculo de velas ===
	seq.tween_callback(func() -> void:
		_activate_stage(2)
		_camera.fov = 56.0
		_camera.position = Vector3(0.42, 1.48, 1.95)
		_camera.look_at(Vector3(0.0, 1.0, -0.45), Vector3.UP)
		_set_subtitle("Ronald: «Me ha estado yendo muy mal, no he podido vender nada estos últimos meses... estoy atrasado con los estudios de mis hijos...»", 0.80)
	)
	seq.tween_property(_fade_rect, "color:a", 0.0, 0.85)
	seq.tween_interval(4.4)
	seq.tween_callback(func() -> void:
		_set_subtitle("Ronald: «No tengo otra solución, necesito tu ayuda, ¡oh! Drosé.»", 0.78)
		_play_sfx(_sfx_rumble, -3.5)
	)
	seq.tween_interval(3.4)

	# === ESCENA 4: Drosé emerge del libro y entra en el cuerpo de cada familiar ===
	seq.tween_callback(func() -> void:
		_set_subtitle("")
		_pulse_crimson()
		_play_sfx(_sfx_spirit, -1.5)
		_camera.fov = 64.0
		_camera.position = Vector3(2.9, 2.25, 4.15)
		_camera.look_at(Vector3(0.0, 1.15, -0.35), Vector3.UP)
		_flashback_drose.visible = true
		_flashback_drose.position = Vector3(0.0, 0.25, -0.35)
		_flashback_drose.scale = Vector3(0.18, 0.18, 0.18)
		var tw_rise: Tween = create_tween().set_parallel(true)
		tw_rise.tween_property(_flashback_drose, "position", Vector3(0.0, 1.85, -0.35), 1.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw_rise.tween_property(_flashback_drose, "scale", Vector3(1.05, 1.05, 1.05), 1.35)
	)
	seq.tween_interval(1.5)
	seq.tween_callback(func() -> void:
		for i: int in range(_family_chest_targets.size()):
			var idx: int = i
			get_tree().create_timer(float(idx) * 0.55).timeout.connect(func() -> void:
				_launch_drose_into_member(idx)
			)
	)
	seq.tween_interval(4.4)
	seq.tween_property(_fade_rect, "color:a", 1.0, 0.65)

	# === ESCENA 5: Drosé entra al jarrón negro de la sala ===
	seq.tween_callback(func() -> void:
		_activate_stage(3)
		_camera.fov = 52.0
		_camera.position = Vector3(1.35, 1.42, 2.15)
		_camera.look_at(Vector3(-0.18, 0.96, 0.0), Vector3.UP)
		_urn_drose.visible = true
		_urn_drose.position = Vector3(-0.62, 0.35, 0.15)
		_urn_drose.rotation_degrees = Vector3(0.0, 52.0, 0.0)
		_urn_drose.scale = Vector3(0.72, 0.72, 0.72)
		_play_sfx(_sfx_spirit, -2.5)
		_set_subtitle("Drosé: «Una parte de mí yacerá en este jarrón, para cuando tenga que despertar...»", 0.50)
	)
	seq.tween_property(_fade_rect, "color:a", 0.0, 0.65)
	seq.tween_interval(3.0)
	seq.tween_callback(func() -> void:
		_animate_drose_enter_urn()
	)
	seq.tween_interval(2.6)
	seq.tween_property(_fade_rect, "color:a", 1.0, 0.9)
	seq.tween_callback(_show_bad_ending_panel)

func _launch_drose_into_member(idx: int) -> void:
	if not is_inside_tree() or idx < 0 or idx >= _family_chest_targets.size():
		return
	var origin: Vector3 = Vector3(0.0, 2.35, -0.35)
	var dest: Vector3 = _family_chest_targets[idx]

	var specter: Node3D = Node3D.new()
	specter.position = origin
	var core_mat: StandardMaterial3D = StandardMaterial3D.new()
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_mat.albedo_color = Color(0.008, 0.008, 0.012, 0.98)
	var wisp_mat: StandardMaterial3D = StandardMaterial3D.new()
	wisp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wisp_mat.albedo_color = Color(0.02, 0.012, 0.022, 0.68)
	wisp_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_add_sphere(specter, 0.18, core_mat, Vector3.ZERO)
	_add_sphere(specter, 0.13, wisp_mat, Vector3(0.0, 0.19, 0.0))
	_add_sphere(specter, 0.11, wisp_mat, Vector3(0.0, -0.17, 0.0))
	for side: float in [-1.0, 1.0]:
		var td: MeshInstance3D = MeshInstance3D.new()
		var cm: CylinderMesh = CylinderMesh.new()
		cm.top_radius = 0.012
		cm.bottom_radius = 0.065
		cm.height = 0.52
		cm.radial_segments = 6
		td.mesh = cm
		td.material_override = wisp_mat
		td.position = Vector3(side * 0.16, 0.0, 0.05)
		td.rotation_degrees = Vector3(18.0, 0.0, side * 26.0)
		specter.add_child(td)
	var trail: CPUParticles3D = CPUParticles3D.new()
	trail.amount = 18
	trail.lifetime = 0.55
	trail.local_coords = false
	var tmesh: SphereMesh = SphereMesh.new()
	tmesh.radius = 0.09
	tmesh.height = 0.18
	tmesh.radial_segments = 6
	tmesh.rings = 3
	tmesh.material = wisp_mat
	trail.mesh = tmesh
	trail.direction = Vector3(0.0, 1.0, 0.0)
	trail.spread = 45.0
	trail.gravity = Vector3(0.0, 0.35, 0.0)
	trail.initial_velocity_min = 0.15
	trail.initial_velocity_max = 0.45
	specter.add_child(trail)
	_stage_flashback.add_child(specter)
	trail.emitting = true

	var mid: Vector3 = (origin + dest) * 0.5 + Vector3(0.0, 0.62, 0.0)
	var tw: Tween = create_tween()
	tw.tween_property(specter, "position", mid, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(specter, "rotation_degrees:z", 180.0, 0.28)
	tw.tween_property(specter, "position", dest, 0.32).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(specter, "scale", Vector3(0.24, 1.75, 0.24), 0.32)
	tw.tween_callback(func() -> void:
		if is_instance_valid(specter):
			specter.queue_free()
		_pulse_crimson()
		_play_sfx(_sfx_rumble, -1.5)
		_spawn_smoke_burst(_stage_flashback, dest, 22)
		_ignite_member_eyes(idx)
		if _camera != null and is_instance_valid(_camera):
			var base_cam: Vector3 = _camera.position
			var tw_cam: Tween = create_tween()
			tw_cam.tween_property(_camera, "position", base_cam + Vector3(0.06, -0.04, -0.10), 0.06)
			tw_cam.tween_property(_camera, "position", base_cam + Vector3(-0.05, 0.03, 0.0), 0.07)
			tw_cam.tween_property(_camera, "position", base_cam, 0.14).set_trans(Tween.TRANS_SINE)
		if idx < _family_rigs.size() and is_instance_valid(_family_rigs[idx]):
			var rig: Node3D = _family_rigs[idx]
			var tw_r: Tween = create_tween()
			tw_r.tween_property(rig, "rotation_degrees", Vector3(-28.0, 8.0, 9.0), 0.11).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			tw_r.tween_property(rig, "rotation_degrees", Vector3(12.0, -6.0, -7.0), 0.12)
			tw_r.tween_property(rig, "rotation_degrees", Vector3.ZERO, 0.26).set_trans(Tween.TRANS_SINE)
	)

func _animate_drose_enter_urn() -> void:
	if _urn_drose == null or not is_instance_valid(_urn_drose):
		return
	_play_sfx(_sfx_spirit, -2.0)
	_spawn_smoke_burst(_stage_urn, Vector3(0.0, 1.06, 0.0), 18)
	var tw: Tween = create_tween()
	tw.tween_property(_urn_drose, "position", Vector3(0.0, 1.48, 0.0), 0.72).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(_urn_drose, "rotation_degrees", Vector3(78.0, 0.0, 0.0), 0.72)
	tw.parallel().tween_property(_urn_drose, "scale", Vector3(0.32, 1.45, 0.32), 0.72)
	tw.tween_property(_urn_drose, "position", Vector3(0.0, 0.80, 0.0), 0.78).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_urn_drose, "scale", Vector3(0.06, 0.22, 0.06), 0.78)
	tw.tween_callback(func() -> void:
		_urn_drose.visible = false
		_play_sfx(_sfx_rumble, -2.0)
		_spawn_smoke_burst(_stage_urn, Vector3(0.0, 1.04, 0.0), 12)
		if _urn_node != null:
			var tw_sh: Tween = create_tween()
			for _k: int in range(5):
				tw_sh.tween_property(_urn_node, "position:x", 0.045, 0.06)
				tw_sh.tween_property(_urn_node, "position:x", -0.045, 0.06)
			tw_sh.tween_property(_urn_node, "position:x", 0.0, 0.08)
	)

func _spawn_smoke_burst(parent: Node3D, origin: Vector3, amount: int) -> void:
	var smoke: CPUParticles3D = CPUParticles3D.new()
	smoke.position = origin
	smoke.amount = amount
	smoke.lifetime = 0.85
	smoke.one_shot = true
	smoke.explosiveness = 0.72
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = 0.11
	sm.height = 0.22
	sm.radial_segments = 8
	sm.rings = 4
	var smat: StandardMaterial3D = StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_color = Color(0.015, 0.01, 0.02, 0.75)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.material = smat
	smoke.mesh = sm
	smoke.direction = Vector3(0.0, 1.0, 0.0)
	smoke.spread = 80.0
	smoke.gravity = Vector3(0.0, 0.55, 0.0)
	smoke.initial_velocity_min = 0.35
	smoke.initial_velocity_max = 1.1
	parent.add_child(smoke)
	smoke.emitting = true
	get_tree().create_timer(2.0).timeout.connect(smoke.queue_free)

func _ignite_member_eyes(idx: int) -> void:
	if idx < 0 or idx >= _family_eye_groups.size():
		return
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.06, 0.04, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.06, 0.04, 1.0)
	mat.emission_energy_multiplier = 4.0
	var group: Array = _family_eye_groups[idx]
	for item: Variant in group:
		if item is MeshInstance3D and is_instance_valid(item):
			(item as MeshInstance3D).material_override = mat

func _ignite_eyes(eyes: Array[MeshInstance3D], energy: float) -> void:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.06, 0.04, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.06, 0.04, 1.0)
	mat.emission_energy_multiplier = energy
	for mi: MeshInstance3D in eyes:
		if is_instance_valid(mi):
			mi.material_override = mat

func _pulse_crimson() -> void:
	if _crimson_flash == null:
		return
	_crimson_flash.color = Color(0.42, 0.015, 0.015, 0.65)
	var tw: Tween = create_tween()
	tw.tween_property(_crimson_flash, "color:a", 0.0, 0.45).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)

func _show_bad_ending_panel() -> void:
	_panel_shown = true
	_set_subtitle("")
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _end_panel != null:
		_end_panel.visible = true
		_end_panel.modulate.a = 0.0
		var tw: Tween = create_tween()
		tw.tween_property(_end_panel, "modulate:a", 1.0, 0.6)

# ---------------------------------------------------------------------------
# 3D Stages (<= 2 lights per stage)
# ---------------------------------------------------------------------------

func _setup_env_and_cam() -> void:
	var env_node: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.012, 0.008, 0.012, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.08, 0.055, 0.06, 1.0)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.48
	env.fog_enabled = true
	env.fog_light_color = Color(0.02, 0.012, 0.018, 1.0)
	env.fog_density = 0.05
	env_node.environment = env
	add_child(env_node)

	_camera = Camera3D.new()
	_camera.fov = 62.0
	_camera.current = true
	add_child(_camera)

func _build_stage_possess() -> void:
	_stage_possess = Node3D.new()
	add_child(_stage_possess)
	_add_box(_stage_possess, Vector3(12.0, 0.2, 12.0), Vector3(0.0, -0.1, 0.0), WOOD_MAT)
	_add_box(_stage_possess, Vector3(12.0, 3.6, 0.3), Vector3(0.0, 1.8, -3.2), CONCRETE_MAT)
	var red_rim: OmniLight3D = OmniLight3D.new()
	red_rim.position = Vector3(0.0, 2.2, -1.8)
	red_rim.light_color = Color(0.95, 0.14, 0.1, 1.0)
	red_rim.light_energy = 2.4
	red_rim.omni_range = 10.0
	_stage_possess.add_child(red_rim)
	_drose_lunge = _build_drose_figure(Vector3(0.0, 0.0, -1.6))
	_stage_possess.add_child(_drose_lunge)

func _build_stage_eyes() -> void:
	_stage_eyes = Node3D.new()
	add_child(_stage_eyes)
	var rim: OmniLight3D = OmniLight3D.new()
	rim.position = Vector3(0.5, 2.0, 1.2)
	rim.light_color = Color(0.85, 0.65, 0.55, 1.0)
	rim.light_energy = 1.6
	rim.omni_range = 6.0
	_stage_eyes.add_child(rim)

	var skin: StandardMaterial3D = _make_mat(Color(0.68, 0.54, 0.44, 1.0), 0.85)
	var shirt: StandardMaterial3D = _make_mat(Color(0.14, 0.15, 0.18, 1.0), 0.92)
	var dark_eye: StandardMaterial3D = _make_mat(Color(0.08, 0.05, 0.04, 1.0), 0.3)
	_add_box(_stage_eyes, Vector3(0.46, 0.6, 0.24), Vector3(0.0, 1.2, 0.0), shirt)

	_player_head_rig = Node3D.new()
	_player_head_rig.position = Vector3(0.0, 1.56, 0.0)
	_stage_eyes.add_child(_player_head_rig)
	_add_sphere(_player_head_rig, 0.15, skin, Vector3(0.0, 0.08, 0.0))
	for side: float in [-1.0, 1.0]:
		var eye: MeshInstance3D = _add_sphere(_player_head_rig, 0.025, dark_eye, Vector3(side * 0.055, 0.09, 0.132))
		_player_eyes.append(eye)

func _build_stage_flashback() -> void:
	_stage_flashback = Node3D.new()
	add_child(_stage_flashback)
	_family_rigs.clear()
	_family_eye_groups.clear()
	var stone: StandardMaterial3D = _make_mat(Color(0.11, 0.1, 0.11, 1.0), 0.94)
	_add_box(_stage_flashback, Vector3(12.0, 0.2, 12.0), Vector3(0.0, -0.1, 0.0), stone)
	_add_box(_stage_flashback, Vector3(12.0, 3.6, 0.3), Vector3(0.0, 1.8, -4.0), stone)

	# Ritual ring + 7 lit candles
	var ring_mat: StandardMaterial3D = _make_mat(Color(0.45, 0.04, 0.03, 1.0), 0.85, Color(0.55, 0.04, 0.03, 1.0), 0.35)
	var ring: MeshInstance3D = MeshInstance3D.new()
	var tm: TorusMesh = TorusMesh.new()
	tm.inner_radius = 1.55
	tm.outer_radius = 1.65
	ring.mesh = tm
	ring.material_override = ring_mat
	ring.position = Vector3(0.0, 0.012, 0.0)
	ring.scale = Vector3(1.0, 0.2, 1.0)
	_stage_flashback.add_child(ring)

	var wax: StandardMaterial3D = _make_mat(Color(0.86, 0.8, 0.68, 1.0), 0.72)
	var flame: StandardMaterial3D = StandardMaterial3D.new()
	flame.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame.albedo_color = Color(1.0, 0.72, 0.22, 1.0)
	for i: int in range(7):
		var a: float = (TAU / 7.0) * float(i)
		var cx: float = cos(a) * 1.6
		var cz: float = sin(a) * 1.6
		_add_cyl(_stage_flashback, 0.045, 0.26, wax, Vector3(cx, 0.13, cz))
		_add_sphere(_stage_flashback, 0.04, flame, Vector3(cx, 0.31, cz))

	var candle_light: OmniLight3D = OmniLight3D.new()
	candle_light.position = Vector3(0.0, 1.1, 0.0)
	candle_light.light_color = Color(1.0, 0.56, 0.22, 1.0)
	candle_light.light_energy = 2.4
	candle_light.omni_range = 9.0
	_stage_flashback.add_child(candle_light)

	# 0: Father seated facing -Z (away from camera so Scene 3 is strictly from behind!)
	var father: Node3D = _build_detailed_person(Color(0.32, 0.12, 0.1, 1.0), Color(0.72, 0.58, 0.47, 1.0), Color(0.18, 0.16, 0.14, 1.0), true, true, false, "balding")
	father.position = Vector3(0.0, 0.0, 0.0)
	_stage_flashback.add_child(father)
	_family_rigs.append(father)
	# Open ritual book in front of Father
	_add_box(_stage_flashback, Vector3(0.34, 0.05, 0.26), Vector3(0.0, 0.78, -0.35), _make_mat(Color(0.08, 0.05, 0.05, 1.0), 0.75))

	# 1: Mother
	var mother: Node3D = _build_detailed_person(Color(0.24, 0.27, 0.35, 1.0), Color(0.76, 0.64, 0.54, 1.0), Color(0.12, 0.09, 0.08, 1.0), false, false, true, "bun")
	mother.position = Vector3(-1.95, 0.0, -0.45)
	_stage_flashback.add_child(mother)
	mother.look_at(Vector3(0.0, 0.0, 0.0), Vector3.UP)
	_family_rigs.append(mother)

	# 2: Son
	var son: Node3D = _build_detailed_person(Color(0.2, 0.26, 0.16, 1.0), Color(0.77, 0.64, 0.53, 1.0), Color(0.24, 0.17, 0.11, 1.0), false, false, false, "short")
	son.position = Vector3(1.95, 0.0, -0.45)
	son.scale = Vector3(0.88, 0.88, 0.88)
	_stage_flashback.add_child(son)
	son.look_at(Vector3(0.0, 0.0, 0.0), Vector3.UP)
	_family_rigs.append(son)

	# 3: Daughter
	var daughter: Node3D = _build_detailed_person(Color(0.58, 0.5, 0.48, 1.0), Color(0.8, 0.7, 0.64, 1.0), Color(0.05, 0.045, 0.05, 1.0), false, false, true, "long")
	daughter.position = Vector3(-1.25, 0.0, -1.70)
	daughter.scale = Vector3(0.85, 0.85, 0.85)
	_stage_flashback.add_child(daughter)
	daughter.look_at(Vector3(0.0, 0.0, 0.0), Vector3.UP)
	_family_rigs.append(daughter)

	# 4: Dog
	var dog: Node3D = Node3D.new()
	dog.position = Vector3(1.25, 0.0, -1.70)
	var fur: StandardMaterial3D = _make_mat(Color(0.18, 0.13, 0.1, 1.0), 0.94)
	_add_box(dog, Vector3(0.32, 0.28, 0.68), Vector3(0.0, 0.42, 0.0), fur)
	for lx: float in [-0.11, 0.11]:
		for lz: float in [-0.22, 0.22]:
			_add_cyl(dog, 0.045, 0.30, fur, Vector3(lx, 0.15, lz))
	_add_box(dog, Vector3(0.24, 0.22, 0.28), Vector3(0.0, 0.56, 0.36), fur)
	var dark_eye: StandardMaterial3D = _make_mat(Color(0.08, 0.06, 0.06, 1.0), 0.5)
	var dog_eyes: Array = []
	for side: float in [-1.0, 1.0]:
		dog_eyes.append(_add_sphere(dog, 0.024, dark_eye, Vector3(side * 0.06, 0.59, 0.49)))
	_stage_flashback.add_child(dog)
	dog.look_at(Vector3(0.0, 0.0, 0.0), Vector3.UP)
	_family_rigs.append(dog)
	_family_eye_groups.append(dog_eyes)

	# Emerging full Drose figure above the ritual book
	_flashback_drose = _build_drose_figure(Vector3(0.0, 0.25, -0.35))
	_flashback_drose.visible = false
	_stage_flashback.add_child(_flashback_drose)

func _build_stage_urn() -> void:
	_stage_urn = Node3D.new()
	add_child(_stage_urn)
	_add_box(_stage_urn, Vector3(10.0, 0.2, 10.0), Vector3(0.0, -0.1, 0.0), WOOD_MAT)
	_add_box(_stage_urn, Vector3(10.0, 3.6, 0.3), Vector3(0.0, 1.8, -1.8), _make_mat(Color(0.18, 0.15, 0.13, 1.0), 0.94))
	_add_box(_stage_urn, Vector3(0.3, 3.6, 8.0), Vector3(-2.4, 1.8, 0.0), _make_mat(Color(0.16, 0.13, 0.12, 1.0), 0.94))
	# Edge of fireplace in background
	_add_box(_stage_urn, Vector3(1.6, 1.35, 0.65), Vector3(1.6, 0.675, -1.35), CONCRETE_MAT)
	_add_box(_stage_urn, Vector3(0.7, 0.1, 0.35), Vector3(1.6, 0.15, -1.2), _make_mat(Color(0.95, 0.4, 0.12, 1.0), 0.4, Color(1.0, 0.42, 0.12, 1.0), 1.6))

	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.position = Vector3(1.1, 2.2, 1.5)
	lamp.light_color = Color(0.95, 0.78, 0.55, 1.0)
	lamp.light_energy = 1.9
	lamp.omni_range = 8.5
	_stage_urn.add_child(lamp)

	_urn_node = Node3D.new()
	_add_box(_urn_node, Vector3(0.46, 0.52, 0.46), Vector3(0.0, 0.26, 0.0), WOOD_MAT)
	_add_sphere(_urn_node, 0.19, _make_mat(Color(0.11, 0.09, 0.13, 1.0), 0.42), Vector3(0.0, 0.72, 0.0))
	_add_cyl(_urn_node, 0.1, 0.16, _make_mat(Color(0.3, 0.22, 0.15, 1.0), 0.4), Vector3(0.0, 0.96, 0.0))
	_stage_urn.add_child(_urn_node)

	_urn_drose = _build_drose_figure(Vector3(-0.62, 0.35, 0.15))
	_urn_drose.visible = false
	_stage_urn.add_child(_urn_drose)

func _build_drose_figure(pos: Vector3) -> Node3D:
	var root: Node3D = Node3D.new()
	root.position = pos
	var black: StandardMaterial3D = _make_mat(Color(0.01, 0.01, 0.015, 1.0), 0.98)
	var wisp: StandardMaterial3D = StandardMaterial3D.new()
	wisp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wisp.albedo_color = Color(0.015, 0.01, 0.02, 0.68)
	wisp.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var red_eye: StandardMaterial3D = StandardMaterial3D.new()
	red_eye.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red_eye.albedo_color = Color(1.0, 0.06, 0.04, 1.0)
	red_eye.emission_enabled = true
	red_eye.emission = Color(1.0, 0.06, 0.04, 1.0)
	red_eye.emission_energy_multiplier = 4.5
	# Torso & shoulders
	_add_box(root, Vector3(0.46, 0.95, 0.26), Vector3(0.0, 1.18, 0.0), black)
	_add_box(root, Vector3(0.58, 0.22, 0.30), Vector3(0.0, 1.56, 0.0), black)
	# Wispy lower shadow body
	_add_cyl(root, 0.18, 0.85, black, Vector3(0.0, 0.48, 0.0))
	# Arms
	for side: float in [-1.0, 1.0]:
		_add_cyl(root, 0.06, 0.78, black, Vector3(side * 0.34, 1.16, 0.02))
	# Head + glowing crimson eyes
	_add_sphere(root, 0.16, black, Vector3(0.0, 1.84, 0.0))
	for side: float in [-1.0, 1.0]:
		_add_sphere(root, 0.03, red_eye, Vector3(side * 0.06, 1.86, 0.145))
	# Clinging smoke orbs
	for i: int in range(4):
		var a: float = (TAU / 4.0) * float(i)
		_add_sphere(root, 0.13, wisp, Vector3(cos(a) * 0.28, 0.95 + float(i % 2) * 0.38, sin(a) * 0.24))
	return root

func _build_detailed_person(cloth: Color, skin: Color, hair: Color, seated: bool, has_apron: bool, has_skirt: bool, hair_style: String) -> Node3D:
	var p: Node3D = Node3D.new()
	var cmat: StandardMaterial3D = _make_mat(cloth, 0.92)
	var smat: StandardMaterial3D = _make_mat(skin, 0.86)
	var hmat: StandardMaterial3D = _make_mat(hair, 0.92)
	var pmat: StandardMaterial3D = _make_mat(Color(0.12, 0.12, 0.15, 1.0), 0.94)
	var emat: StandardMaterial3D = _make_mat(Color(0.08, 0.06, 0.06, 1.0), 0.5)
	var base_y: float = 0.0 if seated else 0.42
	if not seated:
		for side: float in [-1.0, 1.0]:
			_add_cyl(p, 0.075, 0.68, pmat, Vector3(side * 0.11, 0.34, 0.0))
	if has_skirt:
		_add_cyl(p, 0.22, 0.52, cmat, Vector3(0.0, base_y + 0.22, 0.0))
	_add_box(p, Vector3(0.42, 0.66, 0.24), Vector3(0.0, base_y + 0.72, 0.0), cmat)
	for side: float in [-1.0, 1.0]:
		_add_cyl(p, 0.058, 0.56, cmat, Vector3(side * 0.26, base_y + 0.72, 0.0))
	if has_apron:
		_add_box(p, Vector3(0.36, 0.60, 0.03), Vector3(0.0, base_y + 0.66, -0.148), _make_mat(Color(0.58, 0.52, 0.44, 1.0), 0.95))
	_add_sphere(p, 0.135, smat, Vector3(0.0, base_y + 1.24, 0.0))
	if hair_style == "long":
		_add_sphere(p, 0.145, hmat, Vector3(0.0, base_y + 1.28, 0.02))
		_add_box(p, Vector3(0.24, 0.42, 0.08), Vector3(0.0, base_y + 1.08, 0.11), hmat)
	elif hair_style == "bun":
		_add_sphere(p, 0.14, hmat, Vector3(0.0, base_y + 1.29, 0.03))
		_add_sphere(p, 0.065, hmat, Vector3(0.0, base_y + 1.32, 0.14))
	else:
		_add_sphere(p, 0.135, hmat, Vector3(0.0, base_y + 1.31, 0.03))
	var eyes: Array = []
	for side: float in [-1.0, 1.0]:
		eyes.append(_add_sphere(p, 0.024, emat, Vector3(side * 0.052, base_y + 1.25, -0.125)))
	_family_eye_groups.append(eyes)
	return p

# ---------------------------------------------------------------------------
# UI & Audio
# ---------------------------------------------------------------------------

func _build_ui() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 10
	add_child(layer)

	var macabre_font: SystemFont = SystemFont.new()
	macabre_font.font_names = PackedStringArray(["Georgia", "Palatino Linotype", "Book Antiqua", "Times New Roman", "Serif"])
	macabre_font.font_weight = 700

	_subtitle_label = Label.new()
	_subtitle_label.anchor_left = 0.5
	_subtitle_label.anchor_right = 0.5
	_subtitle_label.anchor_top = 1.0
	_subtitle_label.anchor_bottom = 1.0
	_subtitle_label.offset_left = -460.0
	_subtitle_label.offset_right = 460.0
	_subtitle_label.offset_top = -118.0
	_subtitle_label.offset_bottom = -42.0
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle_label.add_theme_font_size_override("font_size", 18)
	_subtitle_label.add_theme_color_override("font_color", Color(0.95, 0.9, 0.82, 0.98))
	_subtitle_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.98))
	_subtitle_label.add_theme_constant_override("shadow_offset_x", 2)
	_subtitle_label.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(_subtitle_label)

	_crimson_flash = ColorRect.new()
	_crimson_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_crimson_flash.color = Color(0.42, 0.015, 0.015, 0.0)
	_crimson_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_crimson_flash)

	_fade_rect = ColorRect.new()
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.0, 0.0, 0.0, 1.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade_rect)

	_title_card = Label.new()
	_title_card.set_anchors_preset(Control.PRESET_CENTER)
	_title_card.offset_left = -420.0
	_title_card.offset_right = 420.0
	_title_card.offset_top = -38.0
	_title_card.offset_bottom = 38.0
	_title_card.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_card.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_card.add_theme_font_override("font", macabre_font)
	_title_card.add_theme_font_size_override("font_size", 32)
	_title_card.add_theme_color_override("font_color", Color(0.86, 0.14, 0.12, 1.0))
	_title_card.visible = false
	layer.add_child(_title_card)

	_end_panel = PanelContainer.new()
	_end_panel.set_anchors_preset(Control.PRESET_CENTER)
	_end_panel.offset_left = -300.0
	_end_panel.offset_right = 300.0
	_end_panel.offset_top = -155.0
	_end_panel.offset_bottom = 155.0
	_end_panel.visible = false
	var ps: StyleBoxFlat = StyleBoxFlat.new()
	ps.bg_color = Color(0.03, 0.025, 0.032, 0.97)
	ps.border_width_left = 1
	ps.border_width_top = 3
	ps.border_width_right = 1
	ps.border_width_bottom = 1
	ps.border_color = Color(0.62, 0.06, 0.06, 1.0)
	ps.content_margin_left = 34.0
	ps.content_margin_right = 34.0
	ps.content_margin_top = 28.0
	ps.content_margin_bottom = 28.0
	_end_panel.add_theme_stylebox_override("panel", ps)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	var title: Label = Label.new()
	title.text = "FINAL MALO  —  POSEÍDO"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", macabre_font)
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color(0.92, 0.12, 0.1, 1.0))
	vbox.add_child(title)

	var sub: Label = Label.new()
	sub.text = "Mataste a toda la familia y a los revividos, pero Drosé reclamó tu cuerpo."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_override("font", macabre_font)
	sub.add_theme_font_size_override("font_size", 17)
	sub.add_theme_color_override("font_color", Color(0.86, 0.85, 0.88, 1.0))
	vbox.add_child(sub)

	var btn_retry: Button = _make_btn("REINTENTAR", macabre_font, true)
	btn_retry.pressed.connect(func() -> void:
		GameManager.reset_for_new_game()
		get_tree().change_scene_to_file(GAME_SCENE_PATH)
	)
	vbox.add_child(btn_retry)

	var btn_menu: Button = _make_btn("MENÚ PRINCIPAL", macabre_font, false)
	btn_menu.pressed.connect(func() -> void:
		GameManager.reset_for_new_game()
		get_tree().change_scene_to_file(MAIN_MENU_PATH)
	)
	vbox.add_child(btn_menu)

	_end_panel.add_child(vbox)
	layer.add_child(_end_panel)

func _make_btn(txt: String, font_res: Font, primary: bool) -> Button:
	var btn: Button = Button.new()
	btn.text = txt
	btn.custom_minimum_size = Vector2(260.0, 44.0)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.add_theme_font_override("font", font_res)
	btn.add_theme_font_size_override("font_size", 17 if primary else 14)
	btn.add_theme_color_override("font_color", Color(0.92, 0.92, 0.94, 1.0))
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = Color(0.11, 0.018, 0.02, 0.96) if primary else Color(0.04, 0.042, 0.05, 0.92)
	s.border_width_left = 3
	s.border_width_top = 1
	s.border_width_right = 1
	s.border_width_bottom = 1
	s.border_color = Color(0.68, 0.09, 0.09, 1.0) if primary else Color(0.26, 0.28, 0.32, 0.9)
	s.content_margin_left = 20.0
	s.content_margin_right = 20.0
	s.content_margin_top = 8.0
	s.content_margin_bottom = 8.0
	btn.add_theme_stylebox_override("normal", s)
	var h: StyleBoxFlat = s.duplicate() as StyleBoxFlat
	h.bg_color = Color(0.2, 0.03, 0.032, 0.98)
	h.border_color = Color(0.9, 0.14, 0.12, 1.0)
	btn.add_theme_stylebox_override("hover", h)
	return btn

func _set_subtitle(txt: String, voice_pitch: float = 0.76) -> void:
	if _subtitle_label != null:
		_subtitle_label.text = txt
		_subtitle_label.visible = not txt.is_empty()
	if not txt.is_empty():
		GameManager.play_dialogue_sound(voice_pitch, 7 if voice_pitch < 0.6 else 5)

func _setup_audio() -> void:
	_drone_player = AudioStreamPlayer.new()
	_drone_player.volume_db = -14.0
	_drone_player.stream = _synth_drone()
	add_child(_drone_player)
	_drone_player.play()
	_sfx_player = AudioStreamPlayer.new()
	add_child(_sfx_player)
	_sfx_rumble = _synth_sfx(52.0, 1.4, 2.0)
	_sfx_spirit = _synth_sfx(190.0, 1.35, 2.2)

func _play_sfx(stream: AudioStreamWAV, vol_db: float) -> void:
	if _sfx_player == null or stream == null:
		return
	_sfx_player.stream = stream
	_sfx_player.volume_db = vol_db
	_sfx_player.play()

func _synth_drone() -> AudioStreamWAV:
	var sr: int = 22050
	var dur: float = 3.0
	var total: int = int(sr * dur)
	var data: PackedByteArray = PackedByteArray()
	data.resize(total * 2)
	for i: int in range(total):
		var t: float = float(i) / float(sr)
		var env: float = 0.6 + 0.4 * sin(TAU * t / dur)
		var s: float = (sin(TAU * 46.0 * t) * 0.42 + sin(TAU * 49.0 * t) * 0.25) * env
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 32767.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = total
	wav.data = data
	return wav

func _synth_sfx(freq: float, dur: float, decay: float) -> AudioStreamWAV:
	var sr: int = 22050
	var total: int = int(sr * dur)
	var data: PackedByteArray = PackedByteArray()
	data.resize(total * 2)
	var lp: float = 0.0
	for i: int in range(total):
		var t: float = float(i) / float(sr)
		var env: float = exp(-t * decay)
		lp = lerpf(lp, randf() * 2.0 - 1.0, 0.22)
		var s: float = (sin(TAU * freq * t * (1.0 - t * 0.4)) * 0.52 + lp * 0.48) * env
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 32767.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.stereo = false
	wav.data = data
	return wav

func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

func _add_sphere(parent: Node3D, r: float, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	mi.mesh = sm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

func _add_cyl(parent: Node3D, r: float, h: float, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

func _make_mat(color: Color, roughness: float = 0.9, emission: Color = Color(0.0, 0.0, 0.0, 0.0), emission_energy: float = 0.0) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = emission_energy
	return mat
