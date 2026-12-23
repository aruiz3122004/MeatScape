class_name IntroCinematic
extends Node3D
## Sinister 8-scene first-person lore cinematic for MeatScape:
## 1. Working at the butcher shop
## 2. Boss arrives & invites you to dinner with his family
## 3. Player hesitates, then accepts
##    --- TIME SKIP ---
## 4. Dinner with the ENTIRE family (Father, Mother, Son, Daughter, Dog)
## 5. Drinking the wine
## 6. Drugged dizziness — everyone turns and stares with glowing eyes
## 7. Dragged handcuffed into the basement
##    --- TIME SKIP ---
## 8. Waking up on the basement cot & breaking free from the handcuffs
## Skippable at any time with [ESPACIO] or [ESC].

const GAME_SCENE_PATH: String = "res://scenes/world/MeatScapeHouse.tscn"

const WOOD_MAT: Material = preload("res://assets/materials/mat_wood_old.tres")
const WALL_MAT: Material = preload("res://assets/materials/mat_wallpaper_dirty.tres")
const CONCRETE_MAT: Material = preload("res://assets/materials/mat_concrete_raw.tres")
const TILE_MAT: Material = preload("res://assets/materials/mat_tile_dirty.tres")
const METAL_MAT: Material = preload("res://assets/materials/mat_metal_rusted.tres")

var _camera: Camera3D = null
var _stage_butcher: Node3D = null
var _stage_dining: Node3D = null
var _stage_basement: Node3D = null

# Stage 1-3: Butcher shop
var _butcher_knife: Node3D = null
var _butcher_boss: Node3D = null
var _butcher_chopping: bool = true

# Stage 4-6: Family dinner
var _dining_lamp: SpotLight3D = null
var _dining_candle: OmniLight3D = null
var _dining_red: OmniLight3D = null
var _player_glass: Node3D = null
var _family_heads: Array[Node3D] = []
var _family_eyes: Array[MeshInstance3D] = []
var _family_staring: bool = false

# Stage 7-8: Handcuffed drag & basement escape
var _cuffs_overlay_3d: Node3D = null
var _cuff_left: Node3D = null
var _cuff_right: Node3D = null
var _cuff_chain: MeshInstance3D = null
var _basement_light: OmniLight3D = null
var _drag_active: bool = false
var _struggle_active: bool = false

# UI & post-FX
var _subtitle_label: Label = null
var _title_card_label: Label = null
var _fade_rect: ColorRect = null
var _eyelid_top: ColorRect = null
var _eyelid_bottom: ColorRect = null
var _drug_shader_mat: ShaderMaterial = null

# Audio
var _drone_player: AudioStreamPlayer = null
var _tinnitus_player: AudioStreamPlayer = null
var _sfx_player: AudioStreamPlayer = null
var _sfx_chop: AudioStreamWAV = null
var _sfx_clink: AudioStreamWAV = null
var _sfx_thud: AudioStreamWAV = null
var _sfx_cuff_snap: AudioStreamWAV = null
var _sfx_door_slam: AudioStreamWAV = null

var _t: float = 0.0
var _drug_intensity: float = 0.0
var _eyelid_close: float = 0.0
var _base_cam_pos: Vector3 = Vector3(0.0, 1.46, 0.95)
var _base_cam_rot: Vector3 = Vector3(-0.22, 0.0, 0.0)
var _finishing: bool = false
var _seq_tween: Tween = null
var _waiting_for_scene: bool = false
var _loading_label: Label = null
var _audio_warm_task: int = -1

func _ready() -> void:
	if ResourceLoader.load_threaded_get_status(GAME_SCENE_PATH) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		ResourceLoader.load_threaded_request(GAME_SCENE_PATH, "", true)
	_audio_warm_task = WorkerThreadPool.add_task(ChaseAudio.warm_cache)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_setup_environment_and_camera()
	_build_stage_butcher()
	_build_stage_dining()
	_build_stage_basement()
	_build_handcuffs_viewmodel()
	_build_cinematic_ui()
	_setup_audio()
	_activate_stage(0)
	_start_sequence()

func _exit_tree() -> void:
	if _audio_warm_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_audio_warm_task)
		_audio_warm_task = -1

func _unhandled_input(event: InputEvent) -> void:
	if _finishing:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("exit_ui"):
		_finish_to_game()
		get_viewport().set_input_as_handled()

func _activate_stage(idx: int) -> void:
	if _stage_butcher != null:
		_stage_butcher.visible = (idx == 0)
	if _stage_dining != null:
		_stage_dining.visible = (idx == 1)
	if _stage_basement != null:
		_stage_basement.visible = (idx == 2)

func _process(delta: float) -> void:
	if _waiting_for_scene:
		var st: int = ResourceLoader.load_threaded_get_status(GAME_SCENE_PATH)
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			_waiting_for_scene = false
			if _audio_warm_task >= 0:
				WorkerThreadPool.wait_for_task_completion(_audio_warm_task)
				_audio_warm_task = -1
			var ps: PackedScene = ResourceLoader.load_threaded_get(GAME_SCENE_PATH) as PackedScene
			if ps != null:
				get_tree().change_scene_to_packed(ps)
			else:
				get_tree().change_scene_to_file(GAME_SCENE_PATH)
		elif st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_waiting_for_scene = false
			get_tree().change_scene_to_file(GAME_SCENE_PATH)
		return
	_t += delta

	# Scene 1: Chopping meat on butcher counter
	if _butcher_chopping and _butcher_knife != null and _stage_butcher.visible:
		var chop_wave: float = absf(sin(_t * 5.2))
		_butcher_knife.position.y = 0.97 + chop_wave * 0.14
		_butcher_knife.rotation_degrees.x = -12.0 + chop_wave * 24.0

	# Scene 4-6: Candle & sinister flickering lamp + family turning heads to stare
	if _stage_dining != null and _stage_dining.visible:
		if _dining_candle != null:
			_dining_candle.light_energy = 1.2 + sin(_t * 14.0) * 0.14
		if _dining_lamp != null:
			var flick: float = 1.0
			var w: float = sin(_t * 16.0) * sin(_t * 7.2)
			if _drug_intensity > 0.25 and w > 0.55:
				flick = 0.24
			elif w > 0.88:
				flick = 0.6
			_dining_lamp.light_energy = 2.6 * flick
			_dining_lamp.light_color = Color(1.0, 0.78, 0.52, 1.0).lerp(Color(0.95, 0.18, 0.12, 1.0), _drug_intensity * 0.72)
		if _dining_red != null:
			_dining_red.light_energy = 0.2 + _drug_intensity * 1.65
		if _family_staring and _camera != null:
			for head_node: Node3D in _family_heads:
				if is_instance_valid(head_node):
					var to_cam: Vector3 = _camera.global_position - head_node.global_position
					var target_yaw: float = atan2(to_cam.x, to_cam.z)
					head_node.global_rotation.y = lerp_angle(head_node.global_rotation.y, target_yaw, clampf(delta * 2.2, 0.0, 1.0))

	# Scene 7: Dragged stumbling into the basement
	if _drag_active:
		_base_cam_pos.z -= delta * 0.95
		_base_cam_rot.z = sin(_t * 4.6) * 0.22
		_base_cam_rot.x = -0.18 + sin(_t * 9.2) * 0.06

	# Scene 8: Struggling with handcuffs on the bed
	if _struggle_active and _cuffs_overlay_3d != null:
		_cuffs_overlay_3d.position.x = sin(_t * 24.0) * 0.035
		_cuffs_overlay_3d.position.y = -0.18 + cos(_t * 19.0) * 0.025
		_cuffs_overlay_3d.rotation_degrees.z = sin(_t * 22.0) * 9.0

	# Camera breathing + dizzy drug sway
	if _camera != null:
		var breath_y: float = sin(_t * 1.7) * 0.01
		var sway_x: float = sin(_t * 2.1) * 0.065 * _drug_intensity
		var sway_y: float = cos(_t * 2.7) * 0.045 * _drug_intensity
		var roll: float = sin(_t * 1.9) * 0.22 * _drug_intensity
		var pitch: float = cos(_t * 2.4) * 0.08 * _drug_intensity
		_camera.position = _base_cam_pos + Vector3(sway_x, breath_y + sway_y, 0.0)
		_camera.rotation = _base_cam_rot + Vector3(pitch, sin(_t * 1.4) * 0.05 * _drug_intensity, roll)
		_camera.fov = 58.0 + sin(_t * 2.8) * 9.0 * _drug_intensity + _drug_intensity * 7.0

	# Update distortion shader & eyelids
	if _drug_shader_mat != null:
		_drug_shader_mat.set_shader_parameter("intensity", _drug_intensity)
		_drug_shader_mat.set_shader_parameter("time_sec", _t)
	if _eyelid_top != null and _eyelid_bottom != null:
		var h: float = get_viewport().get_visible_rect().size.y
		var lid_h: float = lerpf(52.0, h * 0.52, _eyelid_close)
		_eyelid_top.offset_bottom = lid_h
		_eyelid_bottom.offset_top = -lid_h

# ---------------------------------------------------------------------------
# 8-Scene Choreographed Timeline
# ---------------------------------------------------------------------------

func _start_sequence() -> void:
	_fade_rect.color.a = 1.0
	_seq_tween = create_tween()
	var seq: Tween = _seq_tween

	# === ESCENA 1: Trabajando en la carnicería ===
	seq.tween_property(_fade_rect, "color:a", 0.0, 1.2)
	seq.tween_callback(func() -> void:
		_set_subtitle("Tú: «Otra noche larga en la carnicería... solo me falta terminar estos cortes y cerrar.»")
		_play_sfx(_sfx_chop, -6.0)
	)
	seq.tween_interval(3.4)

	# === ESCENA 2: Llega el Jefe y nos invita a cenar con su familia ===
	seq.tween_callback(func() -> void:
		_butcher_chopping = false
		_set_subtitle("El Jefe: «Buen trabajo hoy. Mi esposa preparó una cena especial... ven a cenar con mi familia esta noche.»")
		var tw_b: Tween = create_tween().set_parallel(true)
		tw_b.tween_property(_butcher_boss, "position", Vector3(0.0, 0.0, -1.35), 1.5).set_trans(Tween.TRANS_SINE)
		tw_b.tween_property(self, "_base_cam_rot", Vector3(0.02, 0.0, 0.0), 1.0).set_trans(Tween.TRANS_SINE)
	)
	seq.tween_interval(4.2)

	# === ESCENA 3: El personaje duda, pero finalmente acepta ===
	seq.tween_callback(func() -> void:
		_set_subtitle("Tú (pensando): «Algo en su mirada me incomoda... pero es mi jefe, siempre ha sido bueno conmigo.»")
		var tw_look: Tween = create_tween()
		tw_look.tween_property(self, "_base_cam_rot", Vector3(-0.24, 0.16, 0.0), 1.2).set_trans(Tween.TRANS_SINE)
		tw_look.tween_interval(1.2)
		tw_look.tween_property(self, "_base_cam_rot", Vector3(0.02, 0.0, 0.0), 0.9).set_trans(Tween.TRANS_SINE)
	)
	seq.tween_interval(3.2)
	seq.tween_callback(func() -> void:
		_set_subtitle("Tú: «Está bien, jefe... ahí estaré.»   —   El Jefe: «Excelente. Te estaremos esperando.»")
	)
	seq.tween_interval(2.8)

	# === SALTO EN EL TIEMPO #1 ===
	seq.tween_callback(func() -> void:
		_set_subtitle("")
	)
	seq.tween_property(_fade_rect, "color:a", 1.0, 0.8)
	seq.tween_callback(func() -> void:
		_show_title_card("HORAS MÁS TARDE  —  CASA DEL JEFE")
		_activate_stage(1)
		_base_cam_pos = Vector3(0.0, 1.38, 1.35)
		_base_cam_rot = Vector3(-0.07, 0.0, 0.0)
	)
	seq.tween_interval(2.2)
	seq.tween_callback(func() -> void:
		_hide_title_card()
	)

	# === ESCENA 4: Cenando con TODA la familia ===
	seq.tween_property(_fade_rect, "color:a", 0.0, 1.1)
	seq.tween_callback(func() -> void:
		_set_subtitle("Madre: «Qué alegría tener visita... hace tanto tiempo que nadie viene a cenar con nosotros.»")
		var tw_pan: Tween = create_tween()
		tw_pan.tween_property(self, "_base_cam_rot", Vector3(-0.06, 0.32, 0.0), 1.4).set_trans(Tween.TRANS_SINE)
	)
	seq.tween_interval(3.4)
	seq.tween_callback(func() -> void:
		_set_subtitle("Hija (susurrando): «Tiene buena pinta, papá...»   —   Hijo: «No hagas caso, bebe tu vino.»")
		var tw_pan2: Tween = create_tween()
		tw_pan2.tween_property(self, "_base_cam_rot", Vector3(-0.06, -0.34, 0.0), 1.4).set_trans(Tween.TRANS_SINE)
		tw_pan2.tween_interval(1.2)
		tw_pan2.tween_property(self, "_base_cam_rot", Vector3(-0.08, 0.0, 0.0), 1.0).set_trans(Tween.TRANS_SINE)
	)
	seq.tween_interval(3.8)

	# === ESCENA 5: Pasa un tiempo y tomamos nuestra bebida ===
	seq.tween_callback(func() -> void:
		_set_subtitle("El Jefe: «Brindemos. Bebe... es un vino especial que guardé solo para ti.»")
		_animate_player_drink()
	)
	seq.tween_interval(3.5)

	# === ESCENA 6: La bebida marea cada vez más; TODOS nos miran ===
	seq.tween_callback(func() -> void:
		_family_staring = true
		_set_family_eyes_glow(true)
		_set_subtitle("")
		if _tinnitus_player != null:
			_tinnitus_player.play()
			var tw_t: Tween = create_tween()
			tw_t.tween_property(_tinnitus_player, "volume_db", -11.0, 2.8)
	)
	seq.tween_property(self, "_drug_intensity", 0.78, 2.6).set_trans(Tween.TRANS_SINE)
	seq.tween_callback(func() -> void:
		_set_subtitle("El Jefe: «Tranquilo... ya casi duermes. Llévenlo abajo.»")
	)
	seq.tween_property(self, "_eyelid_close", 0.72, 0.5)
	seq.tween_property(self, "_eyelid_close", 0.25, 0.4)
	seq.tween_property(self, "_drug_intensity", 1.0, 1.4)
	seq.tween_property(_fade_rect, "color:a", 1.0, 0.7)

	# === ESCENA 7: Nos llevan esposado al sótano ===
	seq.tween_callback(func() -> void:
		_activate_stage(2)
		_base_cam_pos = Vector3(0.0, 1.32, 3.8)
		_base_cam_rot = Vector3(-0.18, 0.0, 0.0)
		_eyelid_close = 0.22
		_drug_intensity = 0.75
		_drag_active = true
		if _cuffs_overlay_3d != null:
			_cuffs_overlay_3d.visible = true
		_set_subtitle("")
	)
	seq.tween_property(_fade_rect, "color:a", 0.0, 0.7)
	seq.tween_interval(3.2)
	seq.tween_callback(func() -> void:
		_drag_active = false
		_play_sfx(_sfx_door_slam, -1.0)
		_set_subtitle("")
		if _tinnitus_player != null:
			_tinnitus_player.stop()
	)
	seq.tween_property(_fade_rect, "color:a", 1.0, 0.5)

	# === SALTO EN EL TIEMPO #2 ===
	seq.tween_callback(func() -> void:
		_show_title_card("22:00  —  EL SÓTANO")
		_drug_intensity = 0.15
		_eyelid_close = 0.75
		_base_cam_pos = Vector3(-1.4, 0.85, -1.6)
		_base_cam_rot = Vector3(-0.28, 0.35, 0.08)
	)
	seq.tween_interval(2.0)
	seq.tween_callback(func() -> void:
		_hide_title_card()
	)

	# === ESCENA 8: Despertamos en la cama y nos sacamos las esposas ===
	seq.tween_property(_fade_rect, "color:a", 0.0, 0.9)
	seq.tween_property(self, "_eyelid_close", 0.0, 1.1)
	seq.tween_property(self, "_drug_intensity", 0.0, 1.2)
	seq.tween_callback(func() -> void:
		_struggle_active = true
		_set_subtitle("")
	)
	seq.tween_interval(2.4)
	seq.tween_callback(func() -> void:
		_struggle_active = false
		_play_sfx(_sfx_cuff_snap, -2.0)
		_animate_cuffs_break()
		_set_subtitle("Tú: «¡Están locos... tengo que escapar de aquí!»")
	)
	seq.tween_interval(2.5)
	seq.tween_callback(_finish_to_game)

func _animate_player_drink() -> void:
	if _player_glass == null:
		return
	var orig: Vector3 = _player_glass.position
	var tw: Tween = create_tween()
	tw.tween_property(_player_glass, "position", Vector3(0.06, 1.24, 1.05), 1.0).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(_player_glass, "rotation_degrees:x", 42.0, 1.0)
	tw.tween_interval(0.75)
	tw.tween_property(_player_glass, "position", orig, 0.85)
	tw.parallel().tween_property(_player_glass, "rotation_degrees:x", 0.0, 0.85)
	tw.tween_callback(func() -> void:
		_play_sfx(_sfx_clink, -5.0)
	)

func _animate_cuffs_break() -> void:
	if _cuff_chain != null:
		_cuff_chain.visible = false
	if _cuff_left != null and _cuff_right != null:
		var tw: Tween = create_tween().set_parallel(true)
		tw.tween_property(_cuff_left, "position", Vector3(-0.32, -0.35, -0.35), 0.45).set_trans(Tween.TRANS_BACK)
		tw.tween_property(_cuff_right, "position", Vector3(0.32, -0.35, -0.35), 0.45).set_trans(Tween.TRANS_BACK)

func _set_family_eyes_glow(glow: bool) -> void:
	var mat: StandardMaterial3D = _make_mat(
		Color(0.98, 0.16, 0.08, 1.0) if glow else Color(0.12, 0.08, 0.07, 1.0),
		0.0,
		0.35,
		Color(0.98, 0.12, 0.05, 1.0),
		2.6 if glow else 0.0
	)
	for eye_mi: MeshInstance3D in _family_eyes:
		if is_instance_valid(eye_mi):
			eye_mi.material_override = mat

func _finish_to_game() -> void:
	if _finishing:
		return
	_finishing = true
	if _seq_tween != null and _seq_tween.is_valid():
		_seq_tween.kill()
	if _subtitle_label != null:
		_subtitle_label.text = ""
	if _title_card_label != null:
		_title_card_label.visible = false
	GameManager.reset_for_new_game()
	var tw: Tween = create_tween()
	tw.tween_property(_fade_rect, "color:a", 1.0, 0.45)
	tw.tween_callback(_begin_scene_swap)

func _begin_scene_swap() -> void:
	if _loading_label == null and _fade_rect != null and _fade_rect.get_parent() != null:
		_loading_label = Label.new()
		_loading_label.name = "LoadingLabel"
		_loading_label.text = "Cargando..."
		_loading_label.anchor_left = 1.0
		_loading_label.anchor_right = 1.0
		_loading_label.anchor_top = 1.0
		_loading_label.anchor_bottom = 1.0
		_loading_label.offset_left = -220.0
		_loading_label.offset_right = -30.0
		_loading_label.offset_top = -60.0
		_loading_label.offset_bottom = -24.0
		_loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_loading_label.add_theme_font_size_override("font_size", 18)
		_loading_label.add_theme_color_override("font_color", Color(0.8, 0.78, 0.74, 0.85))
		_fade_rect.get_parent().add_child(_loading_label)
	_waiting_for_scene = true

# ---------------------------------------------------------------------------
# Environment & 3D Stages (<= 3 active lights per stage, bloom + Filmic)
# ---------------------------------------------------------------------------

func _setup_environment_and_camera() -> void:
	var env_node: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.012, 0.01, 0.012, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.09, 0.07, 0.065, 1.0)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.16
	env.glow_hdr_threshold = 1.05
	env.fog_enabled = true
	env.fog_light_color = Color(0.03, 0.02, 0.02, 1.0)
	env.fog_density = 0.095
	env_node.environment = env
	add_child(env_node)

	_camera = Camera3D.new()
	_camera.position = _base_cam_pos
	_camera.rotation = _base_cam_rot
	_camera.fov = 58.0
	_camera.current = true
	add_child(_camera)

func _build_stage_butcher() -> void:
	_stage_butcher = Node3D.new()
	_stage_butcher.name = "StageButcher"
	add_child(_stage_butcher)

	# Tiled butcher shop room
	_add_box(_stage_butcher, Vector3(7.0, 0.2, 7.0), Vector3(0.0, -0.1, 0.0), TILE_MAT)
	_add_box(_stage_butcher, Vector3(7.0, 0.2, 7.0), Vector3(0.0, 3.2, 0.0), CONCRETE_MAT)
	_add_box(_stage_butcher, Vector3(7.0, 3.3, 0.2), Vector3(0.0, 1.55, -3.2), TILE_MAT)
	_add_box(_stage_butcher, Vector3(0.2, 3.3, 7.0), Vector3(-3.4, 1.55, 0.0), TILE_MAT)
	_add_box(_stage_butcher, Vector3(0.2, 3.3, 7.0), Vector3(3.4, 1.55, 0.0), TILE_MAT)

	# Butcher counter, cutting board, raw meat & chopping knife
	_add_box(_stage_butcher, Vector3(2.8, 0.92, 0.9), Vector3(0.0, 0.46, 0.15), WOOD_MAT)
	_add_box(_stage_butcher, Vector3(0.55, 0.04, 0.38), Vector3(0.0, 0.94, 0.22), _make_mat(Color(0.56, 0.44, 0.3, 1.0), 0.0, 0.85))
	var meat_mat: StandardMaterial3D = _make_mat(Color(0.42, 0.08, 0.07, 1.0), 0.06, 0.38)
	_add_box(_stage_butcher, Vector3(0.24, 0.07, 0.16), Vector3(-0.04, 0.99, 0.22), meat_mat)
	_add_box(_stage_butcher, Vector3(0.14, 0.06, 0.14), Vector3(0.15, 0.985, 0.24), meat_mat)

	# First-person chopping knife
	_butcher_knife = Node3D.new()
	_butcher_knife.position = Vector3(0.06, 1.02, 0.26)
	_stage_butcher.add_child(_butcher_knife)
	_add_box(_butcher_knife, Vector3(0.012, 0.075, 0.26), Vector3(0.0, 0.0, -0.06), _make_mat(Color(0.76, 0.78, 0.82, 1.0), 0.88, 0.22))
	_add_box(_butcher_knife, Vector3(0.028, 0.036, 0.13), Vector3(0.0, 0.01, 0.13), _make_mat(Color(0.18, 0.11, 0.07, 1.0), 0.05, 0.88))

	# Boss arriving from the back of the butcher shop
	_butcher_boss = _make_family_member("father", Vector3(0.0, 0.0, -2.85), 0.0, false)
	_stage_butcher.add_child(_butcher_boss)

	var shop_light: SpotLight3D = SpotLight3D.new()
	shop_light.position = Vector3(0.0, 2.85, 0.0)
	shop_light.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	shop_light.light_color = Color(0.92, 0.95, 0.86, 1.0)
	shop_light.light_energy = 2.8
	shop_light.spot_range = 9.0
	shop_light.spot_angle = 68.0
	_stage_butcher.add_child(shop_light)

func _build_stage_dining() -> void:
	_stage_dining = Node3D.new()
	_stage_dining.name = "StageDining"
	add_child(_stage_dining)

	# Dark dining room
	_add_box(_stage_dining, Vector3(8.4, 0.2, 8.4), Vector3(0.0, -0.1, 0.0), WOOD_MAT)
	_add_box(_stage_dining, Vector3(8.4, 0.2, 8.4), Vector3(0.0, 3.3, 0.0), WOOD_MAT)
	_add_box(_stage_dining, Vector3(8.4, 3.4, 0.2), Vector3(0.0, 1.6, -3.5), WALL_MAT)
	_add_box(_stage_dining, Vector3(8.4, 3.4, 0.2), Vector3(0.0, 1.6, 3.5), WALL_MAT)
	_add_box(_stage_dining, Vector3(0.2, 3.4, 8.4), Vector3(-3.8, 1.6, 0.0), WALL_MAT)
	_add_box(_stage_dining, Vector3(0.2, 3.4, 8.4), Vector3(3.8, 1.6, 0.0), WALL_MAT)

	# Long dining table for the ENTIRE family
	_add_box(_stage_dining, Vector3(1.55, 0.09, 2.55), Vector3(0.0, 0.82, 0.0), WOOD_MAT)
	for lx: float in [-0.66, 0.66]:
		for lz: float in [-1.1, 1.1]:
			_add_box(_stage_dining, Vector3(0.09, 0.82, 0.09), Vector3(lx, 0.41, lz), WOOD_MAT)

	# Candle, wine bottle, plates & player's wine glass
	var plate_mat: StandardMaterial3D = _make_mat(Color(0.76, 0.72, 0.65, 1.0), 0.05, 0.4)
	var meat_mat: StandardMaterial3D = _make_mat(Color(0.32, 0.06, 0.05, 1.0), 0.08, 0.42)
	var wine_mat: StandardMaterial3D = _make_mat(Color(0.38, 0.015, 0.025, 1.0), 0.1, 0.15)
	var glass_mat: StandardMaterial3D = _make_mat(Color(0.78, 0.82, 0.84, 1.0), 0.2, 0.12)
	var flame_mat: StandardMaterial3D = _make_mat(Color(1.0, 0.78, 0.25, 1.0), 0.0, 0.2, Color(1.0, 0.62, 0.15, 1.0), 4.0)

	_add_cyl(_stage_dining, 0.032, 0.16, Vector3(0.0, 0.945, -0.05), _make_mat(Color(0.86, 0.8, 0.66, 1.0), 0.0, 0.8))
	_add_sphere(_stage_dining, 0.025, Vector3(0.0, 1.045, -0.05), flame_mat)
	_add_cyl(_stage_dining, 0.052, 0.26, Vector3(-0.24, 0.99, -0.15), _make_mat(Color(0.05, 0.12, 0.05, 1.0), 0.25, 0.18))
	for ppos: Vector3 in [Vector3(0.0, 0.875, 0.82), Vector3(0.0, 0.875, -0.85), Vector3(-0.48, 0.875, -0.2), Vector3(0.48, 0.875, -0.2), Vector3(0.48, 0.875, 0.38)]:
		_add_cyl(_stage_dining, 0.15, 0.018, ppos, plate_mat)
		_add_box(_stage_dining, Vector3(0.12, 0.028, 0.1), ppos + Vector3(0.0, 0.02, 0.0), meat_mat)

	_player_glass = Node3D.new()
	_player_glass.position = Vector3(0.24, 0.865, 0.78)
	_stage_dining.add_child(_player_glass)
	_add_cyl(_player_glass, 0.04, 0.01, Vector3(0.0, 0.005, 0.0), glass_mat)
	_add_cyl(_player_glass, 0.009, 0.09, Vector3(0.0, 0.055, 0.0), glass_mat)
	_add_cyl(_player_glass, 0.042, 0.09, Vector3(0.0, 0.14, 0.0), wine_mat)

	# ENTIRE FAMILY around the table: Father (head), Mother (left), Son (right back), Daughter (right front), Dog (floor left)
	_stage_dining.add_child(_make_family_member("father", Vector3(0.0, -0.18, -1.52), 0.0, true))
	_stage_dining.add_child(_make_family_member("mother", Vector3(-1.12, -0.16, -0.22), 90.0, true))
	_stage_dining.add_child(_make_family_member("son", Vector3(1.12, -0.22, -0.32), -90.0, true))
	_stage_dining.add_child(_make_family_member("daughter", Vector3(1.12, -0.24, 0.36), -110.0, true))
	_stage_dining.add_child(_make_dog_prop(Vector3(-1.45, 0.0, 0.68), 45.0))

	# 3 lights
	_dining_lamp = SpotLight3D.new()
	_dining_lamp.position = Vector3(0.0, 2.65, 0.0)
	_dining_lamp.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_dining_lamp.light_color = Color(1.0, 0.78, 0.52, 1.0)
	_dining_lamp.light_energy = 2.6
	_dining_lamp.spot_range = 9.0
	_dining_lamp.spot_angle = 65.0
	_stage_dining.add_child(_dining_lamp)

	_dining_candle = OmniLight3D.new()
	_dining_candle.position = Vector3(0.0, 1.15, -0.05)
	_dining_candle.light_color = Color(1.0, 0.62, 0.24, 1.0)
	_dining_candle.light_energy = 1.2
	_dining_candle.omni_range = 4.6
	_stage_dining.add_child(_dining_candle)

	_dining_red = OmniLight3D.new()
	_dining_red.position = Vector3(0.0, 1.85, -2.4)
	_dining_red.light_color = Color(0.95, 0.1, 0.06, 1.0)
	_dining_red.light_energy = 0.2
	_dining_red.omni_range = 6.5
	_stage_dining.add_child(_dining_red)

func _build_stage_basement() -> void:
	_stage_basement = Node3D.new()
	_stage_basement.name = "StageBasement"
	add_child(_stage_basement)

	# Concrete basement hall & cell with prison cot
	_add_box(_stage_basement, Vector3(6.5, 0.2, 12.0), Vector3(0.0, -0.1, 0.0), CONCRETE_MAT)
	_add_box(_stage_basement, Vector3(6.5, 0.2, 12.0), Vector3(0.0, 3.2, 0.0), CONCRETE_MAT)
	_add_box(_stage_basement, Vector3(0.2, 3.3, 12.0), Vector3(-2.8, 1.55, 0.0), CONCRETE_MAT)
	_add_box(_stage_basement, Vector3(0.2, 3.3, 12.0), Vector3(2.8, 1.55, 0.0), CONCRETE_MAT)
	_add_box(_stage_basement, Vector3(6.5, 3.3, 0.2), Vector3(0.0, 1.55, -3.2), CONCRETE_MAT)

	# Rusty prison cot in the cell corner
	var cot: Node3D = Node3D.new()
	cot.position = Vector3(-1.85, 0.0, -2.05)
	_stage_basement.add_child(cot)
	_add_box(cot, Vector3(0.95, 0.14, 1.95), Vector3(0.0, 0.46, 0.0), _make_mat(Color(0.32, 0.28, 0.24, 1.0), 0.0, 0.96))
	_add_box(cot, Vector3(1.0, 0.06, 2.0), Vector3(0.0, 0.36, 0.0), METAL_MAT)
	_add_box(cot, Vector3(1.0, 0.72, 0.06), Vector3(0.0, 0.56, -0.98), METAL_MAT)

	_basement_light = OmniLight3D.new()
	_basement_light.position = Vector3(0.0, 2.6, -1.2)
	_basement_light.light_color = Color(0.96, 0.82, 0.55, 1.0)
	_basement_light.light_energy = 1.65
	_basement_light.omni_range = 9.0
	_stage_basement.add_child(_basement_light)

func _build_handcuffs_viewmodel() -> void:
	_cuffs_overlay_3d = Node3D.new()
	_cuffs_overlay_3d.position = Vector3(0.0, -0.18, -0.45)
	_cuffs_overlay_3d.visible = false
	_camera.add_child(_cuffs_overlay_3d)

	var skin_mat: StandardMaterial3D = _make_mat(Color(0.72, 0.58, 0.48, 1.0), 0.0, 0.88)
	var cuff_mat: StandardMaterial3D = _make_mat(Color(0.62, 0.64, 0.68, 1.0), 0.85, 0.32)

	_cuff_left = Node3D.new()
	_cuff_left.position = Vector3(-0.11, 0.0, 0.0)
	_cuffs_overlay_3d.add_child(_cuff_left)
	_add_box(_cuff_left, Vector3(0.075, 0.065, 0.24), Vector3(0.0, -0.02, 0.12), skin_mat)
	_add_cyl(_cuff_left, 0.048, 0.032, Vector3(0.0, -0.01, 0.0), cuff_mat, Vector3(90.0, 0.0, 0.0))

	_cuff_right = Node3D.new()
	_cuff_right.position = Vector3(0.11, 0.0, 0.0)
	_cuffs_overlay_3d.add_child(_cuff_right)
	_add_box(_cuff_right, Vector3(0.075, 0.065, 0.24), Vector3(0.0, -0.02, 0.12), skin_mat)
	_add_cyl(_cuff_right, 0.048, 0.032, Vector3(0.0, -0.01, 0.0), cuff_mat, Vector3(90.0, 0.0, 0.0))

	_cuff_chain = _add_box(_cuffs_overlay_3d, Vector3(0.18, 0.018, 0.018), Vector3(0.0, -0.01, 0.0), cuff_mat)

func _make_family_member(role: String, pos: Vector3, yaw_deg: float, register_stare: bool) -> Node3D:
	var root: Node3D = Node3D.new()
	root.position = pos
	root.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)

	var skin_col: Color = Color(0.7, 0.56, 0.46, 1.0)
	var cloth_col: Color = Color(0.28, 0.1, 0.09, 1.0)
	var hair_col: Color = Color(0.14, 0.11, 0.1, 1.0)
	var scale_h: float = 1.0
	match role:
		"mother":
			cloth_col = Color(0.24, 0.27, 0.36, 1.0)
			scale_h = 0.96
		"son":
			cloth_col = Color(0.2, 0.27, 0.16, 1.0)
			scale_h = 0.9
		"daughter":
			skin_col = Color(0.8, 0.7, 0.64, 1.0)
			cloth_col = Color(0.62, 0.54, 0.52, 1.0)
			hair_col = Color(0.05, 0.045, 0.05, 1.0)
			scale_h = 0.86

	var skin_mat: StandardMaterial3D = _make_mat(skin_col, 0.0, 0.88)
	var cloth_mat: StandardMaterial3D = _make_mat(cloth_col, 0.0, 0.95)
	var hair_mat: StandardMaterial3D = _make_mat(hair_col, 0.0, 0.92)
	var eye_mat: StandardMaterial3D = _make_mat(Color(0.12, 0.08, 0.07, 1.0), 0.0, 0.35)

	_add_box(root, Vector3(0.46 * scale_h, 0.74 * scale_h, 0.26), Vector3(0.0, 1.06 * scale_h, 0.0), cloth_mat)
	_add_box(root, Vector3(0.4 * scale_h, 0.72 * scale_h, 0.24), Vector3(0.0, 0.36 * scale_h, 0.0), _make_mat(Color(0.1, 0.1, 0.12, 1.0), 0.0, 0.95))

	var head_pivot: Node3D = Node3D.new()
	head_pivot.position = Vector3(0.0, 1.56 * scale_h, 0.0)
	root.add_child(head_pivot)
	_add_sphere(head_pivot, 0.135 * scale_h, Vector3.ZERO, skin_mat)
	_add_sphere(head_pivot, 0.14 * scale_h, Vector3(0.0, 0.04 * scale_h, -0.02), hair_mat)
	if role == "daughter":
		_add_box(head_pivot, Vector3(0.24, 0.42, 0.08), Vector3(0.0, -0.18, -0.1), hair_mat)

	for ex: float in [-0.048, 0.048]:
		var eye: MeshInstance3D = _add_sphere(head_pivot, 0.02 * scale_h, Vector3(ex * scale_h, 0.015, 0.125 * scale_h), eye_mat)
		if register_stare:
			_family_eyes.append(eye)
	if register_stare:
		_family_heads.append(head_pivot)
	return root

func _make_dog_prop(pos: Vector3, yaw_deg: float) -> Node3D:
	var root: Node3D = Node3D.new()
	root.position = pos
	root.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	var fur: StandardMaterial3D = _make_mat(Color(0.16, 0.11, 0.08, 1.0), 0.0, 0.96)
	var eye: StandardMaterial3D = _make_mat(Color(0.98, 0.32, 0.06, 1.0), 0.0, 0.35, Color(0.98, 0.28, 0.04, 1.0), 1.8)
	_add_box(root, Vector3(0.38, 0.36, 0.82), Vector3(0.0, 0.45, 0.0), fur)
	_add_box(root, Vector3(0.28, 0.26, 0.3), Vector3(0.0, 0.68, 0.42), fur)
	for ex: float in [-0.075, 0.075]:
		_add_sphere(root, 0.024, Vector3(ex, 0.72, 0.56), eye)
	return root

# ---------------------------------------------------------------------------
# UI, Drug Shader & Audio
# ---------------------------------------------------------------------------

func _build_cinematic_ui() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 10
	add_child(layer)

	var shader: Shader = Shader.new()
	shader.code = """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float time_sec = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 centered = uv - vec2(0.5);
	float dist = length(centered);
	float wx = sin(uv.y * 14.0 + time_sec * 3.8) * 0.018 * intensity;
	float wy = cos(uv.x * 11.0 + time_sec * 3.1) * 0.014 * intensity;
	vec2 warped = uv + vec2(wx, wy);
	float chroma = 0.014 * intensity * (0.4 + dist);
	float r = texture(screen_tex, warped + vec2(chroma, 0.0)).r;
	float g = texture(screen_tex, warped).g;
	float b = texture(screen_tex, warped - vec2(chroma, 0.0)).b;
	vec3 col = vec3(r, g, b);
	float vig = smoothstep(0.28, 0.92, dist) * (0.36 + 0.55 * intensity);
	col = mix(col, vec3(0.08, 0.008, 0.008), vig);
	COLOR = vec4(col, 1.0);
}
"""
	_drug_shader_mat = ShaderMaterial.new()
	_drug_shader_mat.shader = shader
	var fx_rect: ColorRect = ColorRect.new()
	fx_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fx_rect.material = _drug_shader_mat
	fx_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(fx_rect)

	_eyelid_top = ColorRect.new()
	_eyelid_top.anchor_right = 1.0
	_eyelid_top.offset_bottom = 52.0
	_eyelid_top.color = Color(0.0, 0.0, 0.0, 1.0)
	_eyelid_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_eyelid_top)

	_eyelid_bottom = ColorRect.new()
	_eyelid_bottom.anchor_top = 1.0
	_eyelid_bottom.anchor_right = 1.0
	_eyelid_bottom.anchor_bottom = 1.0
	_eyelid_bottom.offset_top = -52.0
	_eyelid_bottom.color = Color(0.0, 0.0, 0.0, 1.0)
	_eyelid_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_eyelid_bottom)

	_subtitle_label = Label.new()
	_subtitle_label.anchor_left = 0.5
	_subtitle_label.anchor_right = 0.5
	_subtitle_label.anchor_top = 1.0
	_subtitle_label.anchor_bottom = 1.0
	_subtitle_label.offset_left = -460.0
	_subtitle_label.offset_right = 460.0
	_subtitle_label.offset_top = -120.0
	_subtitle_label.offset_bottom = -58.0
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle_label.add_theme_font_size_override("font_size", 18)
	_subtitle_label.add_theme_color_override("font_color", Color(0.96, 0.91, 0.82, 0.98))
	_subtitle_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.98))
	_subtitle_label.add_theme_constant_override("shadow_offset_x", 2)
	_subtitle_label.add_theme_constant_override("shadow_offset_y", 2)
	_subtitle_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_subtitle_label)

	var skip_label: Label = Label.new()
	skip_label.anchor_left = 1.0
	skip_label.anchor_right = 1.0
	skip_label.offset_left = -260.0
	skip_label.offset_right = -18.0
	skip_label.offset_top = 14.0
	skip_label.offset_bottom = 38.0
	skip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	skip_label.text = "[ESPACIO / ESC] Saltar"
	skip_label.add_theme_font_size_override("font_size", 13)
	skip_label.add_theme_color_override("font_color", Color(0.76, 0.72, 0.66, 0.7))
	skip_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(skip_label)

	_fade_rect = ColorRect.new()
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.0, 0.0, 0.0, 1.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade_rect)

	_title_card_label = Label.new()
	_title_card_label.set_anchors_preset(Control.PRESET_CENTER)
	_title_card_label.offset_left = -380.0
	_title_card_label.offset_right = 380.0
	_title_card_label.offset_top = -36.0
	_title_card_label.offset_bottom = 36.0
	_title_card_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_card_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_card_label.add_theme_font_size_override("font_size", 30)
	_title_card_label.add_theme_color_override("font_color", Color(0.88, 0.22, 0.16, 1.0))
	_title_card_label.visible = false
	_title_card_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_title_card_label)

func _set_subtitle(text_line: String) -> void:
	if _subtitle_label != null:
		_subtitle_label.text = text_line
		_subtitle_label.visible = not text_line.is_empty()
	if not text_line.is_empty():
		var pitch: float = 1.0
		if text_line.begins_with("El Jefe"):
			pitch = 0.76
		elif text_line.begins_with("Madre") or text_line.begins_with("Hija"):
			pitch = 1.22
		GameManager.play_dialogue_sound(pitch, clampi(text_line.length() / 12, 3, 9))

func _show_title_card(text_line: String) -> void:
	if _title_card_label == null:
		return
	_title_card_label.text = text_line
	_title_card_label.visible = true
	_title_card_label.modulate.a = 0.0
	var tw: Tween = create_tween()
	tw.tween_property(_title_card_label, "modulate:a", 1.0, 0.55)

func _hide_title_card() -> void:
	if _title_card_label != null:
		_title_card_label.visible = false

func _setup_audio() -> void:
	_drone_player = AudioStreamPlayer.new()
	_drone_player.volume_db = -9.0
	_drone_player.stream = _synth_loop(46.0, 49.2, 4.0)
	add_child(_drone_player)
	_drone_player.play()

	_tinnitus_player = AudioStreamPlayer.new()
	_tinnitus_player.volume_db = -40.0
	_tinnitus_player.stream = _synth_loop(2850.0, 2862.0, 2.0, 0.14)
	add_child(_tinnitus_player)

	_sfx_player = AudioStreamPlayer.new()
	add_child(_sfx_player)
	_sfx_chop = _synth_sfx(120.0, 0.12, 26.0, true)
	_sfx_clink = _synth_sfx(1480.0, 0.16, 22.0, false)
	_sfx_thud = _synth_sfx(64.0, 0.35, 11.0, true)
	_sfx_cuff_snap = _synth_sfx(980.0, 0.14, 28.0, true)
	_sfx_door_slam = _synth_sfx(88.0, 0.55, 7.5, true)

func _play_sfx(stream: AudioStreamWAV, vol_db: float) -> void:
	if _sfx_player == null or stream == null:
		return
	_sfx_player.stream = stream
	_sfx_player.volume_db = vol_db
	_sfx_player.play()

func _synth_loop(f1: float, f2: float, dur: float, gain: float = 0.32) -> AudioStreamWAV:
	var sr: int = 22050
	var total: int = int(sr * dur)
	var data: PackedByteArray = PackedByteArray()
	data.resize(total * 2)
	for i: int in range(total):
		var t: float = float(i) / float(sr)
		var pulse: float = 0.65 + 0.35 * sin(TAU * t * 0.5)
		var s: float = (sin(TAU * f1 * t) + sin(TAU * f2 * t) * 0.7) * gain * pulse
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

func _synth_sfx(freq: float, dur: float, decay: float, noisy: bool) -> AudioStreamWAV:
	var sr: int = 22050
	var total: int = int(sr * dur)
	var data: PackedByteArray = PackedByteArray()
	data.resize(total * 2)
	var lp: float = 0.0
	for i: int in range(total):
		var t: float = float(i) / float(sr)
		var env: float = exp(-t * decay)
		var tone: float = sin(TAU * freq * t * (1.0 - t * 0.8)) * 0.6
		var n: float = 0.0
		if noisy:
			lp = lerpf(lp, randf() * 2.0 - 1.0, 0.25)
			n = lp * 0.5
		data.encode_s16(i * 2, int(clampf((tone + n) * env, -1.0, 1.0) * 32767.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.stereo = false
	wav.data = data
	return wav

func _make_mat(color: Color, metallic: float, roughness: float, emission: Color = Color(0.0, 0.0, 0.0, 0.0), emission_energy: float = 0.0) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metallic
	mat.roughness = roughness
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = emission_energy
	return mat

func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

func _add_cyl(parent: Node3D, radius: float, height: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = 12
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

func _add_sphere(parent: Node3D, radius: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 12
	sm.rings = 6
	mi.mesh = sm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi
