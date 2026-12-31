class_name EscapeCinematic
extends Node3D
## Ending escape cinematic (both endings — whether Drose was banished or not):
## 1. Running away from the house into the night.
## 2. Inside Ronald's house where he was killed: James (from behind, long black
##    coat & black hat) finds Ronald's supine corpse in a pool of blood:
##    "Ronald, hermano..."
## 3. "Hace 1 Año..." — Dark, sinister enclosed chamber with ritual circle &
##    candles: Caelum (connected anatomy) holds 2 ritual books and hands one to
##    James: "Hijo mío, te otorgo un ejemplar del libro, guárdalo y úsalo sabiamente..."
## 4. Back inside Ronald's house: James raises his copy of the book over Ronald.
##    Rapid macabre crimson transition: dark smoke burst, Ronald's body twitches,
##    and BOTH James's and Ronald's eyes ignite red SIMULTANEOUSLY.
## 5. --- AL AMANECER — HORAS DESPUÉS ---
##    Ambulance with red/blue lights carries the bodies out in white body bags,
##    eerie zoom to Drose in the 2nd floor window, and subtle subliminal blink
##    of caelum_ojo_cristal.png.
## 6. "Continuará..." overlay with VOLVER A JUGAR, MENÚ PRINCIPAL, and SALIR.

const MAIN_MENU_PATH: String = "res://scenes/ui/MainMenu.tscn"
const INTRO_PATH: String = "res://scenes/ui/IntroCinematic.tscn"
const CONCRETE_MAT: Material = preload("res://assets/materials/mat_concrete_raw.tres")
const WOOD_MAT: Material = preload("res://assets/materials/mat_wood_old.tres")
const WALLPAPER_MAT: Material = preload("res://assets/materials/mat_wallpaper_dirty.tres")
const BLOOD_MAT: Material = preload("res://assets/materials/mat_blood_puddle.tres")
const JAMES_SCENE: PackedScene = preload("res://personajes/james.tscn")
const RONALD_SCENE: PackedScene = preload("res://personajes/ronald.tscn")
const CAELUM_EYE_TEX: Texture2D = preload("res://personajes/caelum_ojo_cristal.png")

var _camera: Camera3D = null
var _stage_run: Node3D = null
var _stage_james_present: Node3D = null
var _stage_flashback_caelum: Node3D = null
var _stage_police: Node3D = null

var _james_present: Node3D = null
var _james_eyes: Array[MeshInstance3D] = []
var _james_book: Node3D = null
var _ronald_corpse: Node3D = null
var _ronald_eyes: Array[MeshInstance3D] = []

var _caelum_book_hand: Node3D = null
var _siren_red: OmniLight3D = null
var _siren_blue: OmniLight3D = null
var _stretcher_1: Node3D = null
var _stretcher_2: Node3D = null

var _fade_rect: ColorRect = null
var _crimson_flash: ColorRect = null
var _caelum_eye_flash: TextureRect = null
var _title_card: Label = null
var _subtitle_label: Label = null
var _victory_panel: PanelContainer = null
var _victory_sub_label: Label = null
var _siren_audio: AudioStreamPlayer = null
var _sfx_player: AudioStreamPlayer = null
var _sfx_rumble: AudioStreamWAV = null
var _sfx_sting: AudioStreamWAV = null

var _t: float = 0.0
var _police_active: bool = false
var _running_active: bool = false
var _show_drose_in_window: bool = true
var _shake_intensity: float = 0.0
var _base_cam_pos: Vector3 = Vector3.ZERO
var _cam_look_target: Vector3 = Vector3.ZERO
var _seq_tween: Tween = null
var _panel_shown: bool = false

func _ready() -> void:
	# Always show Drose in the window and "Continuará..." for both endings
	_show_drose_in_window = true
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_setup_env_and_cam()
	_build_stage_run()
	_build_stage_james_present()
	_build_stage_flashback_caelum()
	_build_stage_police()
	_build_ui()
	_setup_audio()
	_start_sequence()

func _unhandled_input(event: InputEvent) -> void:
	if _panel_shown:
		return
	if event.is_action_pressed("exit_ui"):
		if _seq_tween != null and _seq_tween.is_valid():
			_seq_tween.kill()
		_running_active = false
		_police_active = false
		_shake_intensity = 0.0
		if _siren_audio != null:
			_siren_audio.stop()
		if _title_card != null:
			_title_card.visible = false
		if _caelum_eye_flash != null:
			_caelum_eye_flash.visible = false
			_caelum_eye_flash.modulate.a = 0.0
		_set_subtitle("")
		if _fade_rect != null:
			_fade_rect.color.a = 1.0
		_show_victory_panel()
		var vp: Viewport = get_viewport()
		if vp != null:
			vp.set_input_as_handled()

func _process(delta: float) -> void:
	_t += delta
	if _running_active and _camera != null:
		_camera.position.z += delta * 2.2
		_camera.position.y = 1.52 + absf(sin(_t * 9.5)) * 0.08
		_camera.rotation.z = sin(_t * 4.8) * 0.045
	if _police_active:
		var pulse: float = sin(_t * 10.5)
		if _siren_red != null:
			_siren_red.light_energy = 5.5 if pulse > 0.0 else 0.15
		if _siren_blue != null:
			_siren_blue.light_energy = 5.5 if pulse <= 0.0 else 0.15
	if _camera != null and _shake_intensity > 0.001:
		var sx: float = sin(_t * 58.0) * _shake_intensity * 0.045
		var sy: float = cos(_t * 67.0) * _shake_intensity * 0.035
		_camera.position = _base_cam_pos + Vector3(sx, sy, 0.0)
		_camera.look_at(_cam_look_target, Vector3.UP)

func _activate_stage(idx: int) -> void:
	_stage_run.visible = (idx == 0)
	_stage_james_present.visible = (idx == 1)
	_stage_flashback_caelum.visible = (idx == 2)
	_stage_police.visible = (idx == 3)

func _set_cam_look(pos: Vector3, target: Vector3, fov_val: float = 54.0) -> void:
	_shake_intensity = 0.0
	_base_cam_pos = pos
	_cam_look_target = target
	_camera.fov = fov_val
	_camera.position = pos
	_camera.look_at(target, Vector3.UP)
	_camera.rotation.z = 0.0

func _start_sequence() -> void:
	_activate_stage(0)
	_running_active = true
	_fade_rect.color.a = 1.0
	_set_subtitle("")

	_seq_tween = create_tween()
	var seq: Tween = _seq_tween

	# === ESCENA 1: Escapando de la casa hacia la noche ===
	seq.tween_property(_fade_rect, "color:a", 0.0, 0.85)
	seq.tween_interval(2.8)
	seq.tween_property(_fade_rect, "color:a", 1.0, 0.65)

	# === ESCENA 2: Casa de Ronald — James (de espalda) encuentra el cadáver ===
	seq.tween_callback(func() -> void:
		_running_active = false
		_activate_stage(1)
		_james_present.position = Vector3(-0.18, 0.0, 2.25)
		_james_present.rotation_degrees = Vector3(0.0, 0.0, 0.0) # Facing -Z toward Ronald
		_james_book.visible = false
		_set_cam_look(Vector3(0.45, 1.52, 3.85), Vector3(0.0, 0.92, -0.45), 54.0)
		var tw_walk: Tween = create_tween()
		tw_walk.tween_property(_james_present, "position", Vector3(-0.18, 0.0, 0.62), 2.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		var tw_cam: Tween = create_tween()
		tw_cam.tween_method(func(w: float) -> void:
			var cp: Vector3 = Vector3(0.45, 1.52, 3.85).lerp(Vector3(0.55, 1.42, 2.55), w)
			var lk: Vector3 = Vector3(0.0, 0.92, -0.45).lerp(Vector3(0.0, 0.72, -0.42), w)
			_base_cam_pos = cp
			_cam_look_target = lk
			_camera.position = cp
			_camera.look_at(lk, Vector3.UP)
		, 0.0, 1.0, 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_set_subtitle("")
	)
	seq.tween_property(_fade_rect, "color:a", 0.0, 0.65)
	seq.tween_interval(2.1)
	seq.tween_callback(func() -> void:
		_set_subtitle("James: «Ronald, hermano...»", 0.68)
	)
	seq.tween_interval(2.8)
	seq.tween_callback(func() -> void:
		_set_subtitle("")
	)
	seq.tween_property(_fade_rect, "color:a", 1.0, 0.55)

	# === ESCENA 3: "Hace 1 Año..." — Cámara oscura/siniestra de Caelum con 2 libros ===
	seq.tween_callback(func() -> void:
		_show_title_card("Hace 1 Año...")
	)
	seq.tween_interval(1.55)
	seq.tween_callback(func() -> void:
		_title_card.visible = false
		_activate_stage(2)
		_caelum_book_hand.position = Vector3(0.28, 1.14, 0.12)
		_set_cam_look(Vector3(1.55, 1.52, 1.25), Vector3(0.0, 1.32, 0.08), 46.0)
		_set_subtitle("Caelum: «Hijo mío, te otorgo un ejemplar del libro, guárdalo y úsalo sabiamente...»", 0.58)
		var tw_give: Tween = create_tween()
		tw_give.tween_interval(0.9)
		tw_give.tween_property(_caelum_book_hand, "position", Vector3(0.10, 1.12, 0.82), 2.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	)
	seq.tween_property(_fade_rect, "color:a", 0.0, 0.65)
	seq.tween_interval(4.2)
	seq.tween_callback(func() -> void:
		_set_subtitle("")
	)
	seq.tween_property(_fade_rect, "color:a", 1.0, 0.55)

	# === ESCENA 4: Vuelta a la casa de Ronald — libro y ojos rojos SIMULTÁNEOS ===
	seq.tween_callback(func() -> void:
		_activate_stage(1)
		_james_present.position = Vector3(-0.32, 0.0, 0.42)
		_james_present.rotation_degrees = Vector3(0.0, 152.0, 0.0) # Facing camera & Ronald
		_james_book.visible = true
		_set_cam_look(Vector3(0.62, 1.32, 1.62), Vector3(-0.12, 0.92, -0.10), 50.0)
		var tw_b: Tween = create_tween()
		tw_b.tween_property(_camera, "fov", 45.0, 1.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	)
	seq.tween_property(_fade_rect, "color:a", 0.0, 0.45)
	seq.tween_interval(1.85)

	# Transición rápida y tenebrosa: AMBOS pares de ojos cambian a rojo AL MISMO TIEMPO
	seq.tween_callback(func() -> void:
		_pulse_crimson()
		_play_sfx(_sfx_rumble, -1.2)
		_play_sfx(_sfx_sting, -2.0)
		_ignite_eyes(_james_eyes, 6.8)
		_ignite_eyes(_ronald_eyes, 6.8)
		_spawn_revive_smoke(_stage_james_present, Vector3(0.0, 0.34, -0.35))
		_shake_intensity = 0.68
		var tw_sh: Tween = create_tween()
		tw_sh.tween_property(self, "_shake_intensity", 0.0, 0.65)
		# Ronald's corpse jolts/twitches upward as he revives from James's book
		var tw_rev: Tween = create_tween()
		tw_rev.tween_property(_ronald_corpse, "rotation_degrees", Vector3(84.0, 0.0, 5.0), 0.14).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw_rev.tween_property(_ronald_corpse, "rotation_degrees", Vector3(88.0, 0.0, -3.0), 0.18)
		tw_rev.tween_property(_ronald_corpse, "rotation_degrees", Vector3(88.0, 0.0, 0.0), 0.25).set_trans(Tween.TRANS_SINE)
		# Slight push-in framing both glowing red eye pairs together
		var tw_push: Tween = create_tween()
		tw_push.tween_property(_camera, "fov", 40.0, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	)
	seq.tween_interval(2.0)
	seq.tween_property(_fade_rect, "color:a", 1.0, 0.45)

	# === ESCENA 5: Al amanecer — Ambulancia, Drosé y parpadeo sutil de Caelum ===
	seq.tween_callback(func() -> void:
		_show_title_card("AL AMANECER  —  HORAS DESPUÉS")
	)
	seq.tween_interval(2.0)

	seq.tween_callback(func() -> void:
		_title_card.visible = false
		_activate_stage(3)
		_police_active = true
		_set_cam_look(Vector3(7.4, 3.3, 14.5), Vector3(-0.6, 3.8, -0.5), 60.0)
		if _siren_audio != null:
			_siren_audio.play()
		var tw1: Tween = create_tween()
		tw1.tween_property(_stretcher_1, "position", Vector3(-0.6, 0.0, 6.2), 3.6).set_trans(Tween.TRANS_SINE)
		var tw2: Tween = create_tween()
		tw2.tween_interval(1.2)
		tw2.tween_property(_stretcher_2, "position", Vector3(0.9, 0.0, 5.4), 3.6).set_trans(Tween.TRANS_SINE)
	)
	seq.tween_property(_fade_rect, "color:a", 0.0, 0.85)
	seq.tween_interval(1.85)
	# Very subtle subliminal blink #1 of caelum_ojo_cristal.png during ambulance shot
	seq.tween_callback(func() -> void:
		_blink_caelum_eye(0.26, 0.05)
	)
	seq.tween_interval(1.95)
	# Slow eerie zoom toward the 2nd floor window where Drose is watching
	seq.tween_callback(func() -> void:
		var tw_z: Tween = create_tween().set_parallel(true)
		tw_z.tween_property(_camera, "fov", 34.0, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw_z.tween_method(func(weight: float) -> void:
			var look_pt: Vector3 = Vector3(-0.6, 3.8, -0.5).lerp(Vector3(3.5, 5.55, -1.25), weight)
			_camera.look_at(look_pt, Vector3.UP)
		, 0.0, 1.0, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	)
	seq.tween_interval(1.1)
	# Very subtle subliminal blink #2 mid-zoom toward Drose
	seq.tween_callback(func() -> void:
		_blink_caelum_eye(0.34, 0.06)
	)
	seq.tween_interval(1.3)
	seq.tween_callback(func() -> void:
		if _siren_audio != null:
			var tw_a: Tween = create_tween()
			tw_a.tween_property(_siren_audio, "volume_db", -38.0, 1.0)
	)
	seq.tween_property(_fade_rect, "color:a", 1.0, 1.0)
	seq.tween_callback(func() -> void:
		_police_active = false
		_show_victory_panel()
	)

func _show_victory_panel() -> void:
	_panel_shown = true
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _victory_panel != null:
		_victory_panel.visible = true
		_victory_panel.modulate.a = 0.0
		var tw: Tween = create_tween()
		tw.tween_property(_victory_panel, "modulate:a", 1.0, 0.6)

# ---------------------------------------------------------------------------
# 3D Stages
# ---------------------------------------------------------------------------

func _setup_env_and_cam() -> void:
	var env_node: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.015, 0.016, 0.022, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.14, 0.14, 0.16, 1.0)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.fog_enabled = true
	env.fog_light_color = Color(0.025, 0.028, 0.038, 1.0)
	env.fog_density = 0.045
	env_node.environment = env
	add_child(env_node)

	_camera = Camera3D.new()
	_camera.position = Vector3(0.0, 1.52, 0.5)
	_camera.rotation_degrees = Vector3(-4.0, 180.0, 0.0)
	_camera.fov = 62.0
	_camera.current = true
	add_child(_camera)

func _build_stage_run() -> void:
	_stage_run = Node3D.new()
	add_child(_stage_run)
	_add_box(_stage_run, Vector3(34.0, 0.2, 32.0), Vector3(0.0, -0.1, 6.0), CONCRETE_MAT)
	_build_three_story_house(_stage_run)
	var moon: DirectionalLight3D = DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-40.0, 30.0, 0.0)
	moon.light_color = Color(0.65, 0.74, 0.95, 1.0)
	moon.light_energy = 0.55
	_stage_run.add_child(moon)

func _build_stage_james_present() -> void:
	_stage_james_present = Node3D.new()
	_stage_james_present.visible = false
	add_child(_stage_james_present)

	# Interior of Ronald's house where he was killed (wallpaper, wood floor, ceiling, baseboards, door, table, blood puddle)
	_add_box(_stage_james_present, Vector3(9.6, 0.2, 9.6), Vector3(0.0, -0.1, 0.0), WOOD_MAT)
	_add_box(_stage_james_present, Vector3(9.6, 0.2, 9.6), Vector3(0.0, 3.6, 0.0), WOOD_MAT)
	_add_box(_stage_james_present, Vector3(9.6, 3.8, 0.25), Vector3(0.0, 1.8, -3.4), WALLPAPER_MAT)
	_add_box(_stage_james_present, Vector3(9.6, 3.8, 0.25), Vector3(0.0, 1.8, 4.8), WALLPAPER_MAT)
	_add_box(_stage_james_present, Vector3(0.25, 3.8, 9.6), Vector3(-4.2, 1.8, 0.6), WALLPAPER_MAT)
	_add_box(_stage_james_present, Vector3(0.25, 3.8, 9.6), Vector3(4.2, 1.8, 0.6), WALLPAPER_MAT)

	# Dark wood baseboards & interior door frame on back wall
	var trim_mat: StandardMaterial3D = _make_mat(Color(0.11, 0.08, 0.06, 1.0), 0.0, 0.92)
	_add_box(_stage_james_present, Vector3(8.6, 0.16, 0.32), Vector3(0.0, 0.08, -3.32), trim_mat)
	_add_box(_stage_james_present, Vector3(1.15, 2.25, 0.08), Vector3(-2.1, 1.12, -3.26), trim_mat)
	_add_box(_stage_james_present, Vector3(1.32, 0.12, 0.14), Vector3(-2.1, 2.28, -3.24), trim_mat)
	# Small side table in Ronald's house
	_add_box(_stage_james_present, Vector3(1.2, 0.78, 0.62), Vector3(2.2, 0.39, -2.65), trim_mat)

	# Blood puddle beneath Ronald's corpse
	var puddle: MeshInstance3D = MeshInstance3D.new()
	var pm: QuadMesh = QuadMesh.new()
	pm.size = Vector2(2.15, 2.55)
	pm.orientation = PlaneMesh.FACE_Y
	puddle.mesh = pm
	puddle.material_override = BLOOD_MAT
	puddle.position = Vector3(0.0, 0.008, -0.82)
	_stage_james_present.add_child(puddle)

	# Warm domestic overhead bulb light (contrasts starkly with Caelum's dark chamber)
	var bulb: OmniLight3D = OmniLight3D.new()
	bulb.position = Vector3(0.25, 2.95, 0.85)
	bulb.light_color = Color(0.95, 0.78, 0.54, 1.0)
	bulb.light_energy = 2.4
	bulb.omni_range = 10.5
	_stage_james_present.add_child(bulb)

	var fill: OmniLight3D = OmniLight3D.new()
	fill.position = Vector3(1.2, 1.65, 2.0)
	fill.light_color = Color(0.76, 0.68, 0.58, 1.0)
	fill.light_energy = 1.05
	fill.omni_range = 7.0
	_stage_james_present.add_child(fill)

	# Ronald's corpse lying SUPINE (face UP toward camera/James!)
	# Rotating +90° around X maps local +Y (feet->head) to world +Z and local -Z (face) to world +Y (UP)
	_ronald_corpse = RONALD_SCENE.instantiate() as Node3D
	_ronald_corpse.position = Vector3(0.0, 0.16, -2.05)
	_ronald_corpse.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_stage_james_present.add_child(_ronald_corpse)

	_ronald_eyes.clear()
	var dark_eye_mat: StandardMaterial3D = _make_mat(Color(0.09, 0.08, 0.08, 1.0), 0.0, 0.45)
	for child: Node in _ronald_corpse.get_children():
		if child is MeshInstance3D:
			var mi: MeshInstance3D = child as MeshInstance3D
			var m_pos: Vector3 = mi.position
			if m_pos.y > 1.71 and m_pos.y < 1.74 and absf(m_pos.x) > 0.04 and m_pos.z < -0.12:
				mi.material_override = dark_eye_mat
				_ronald_eyes.append(mi)

	# James (instantiated from res://personajes/james.tscn)
	_james_present = JAMES_SCENE.instantiate() as Node3D
	_james_present.position = Vector3(-0.18, 0.0, 2.25)
	_stage_james_present.add_child(_james_present)
	_james_eyes.clear()
	var eye_l: MeshInstance3D = _james_present.get_node_or_null("EyeL") as MeshInstance3D
	var eye_r: MeshInstance3D = _james_present.get_node_or_null("EyeR") as MeshInstance3D
	if eye_l != null:
		_james_eyes.append(eye_l)
	if eye_r != null:
		_james_eyes.append(eye_r)

	# Ritual book held up by James after the flashback
	_james_book = _make_ritual_book()
	_james_book.position = Vector3(0.32, 1.14, -0.32)
	_james_book.rotation_degrees = Vector3(-16.0, 14.0, -8.0)
	_james_book.visible = false
	_james_present.add_child(_james_book)

func _build_stage_flashback_caelum() -> void:
	_stage_flashback_caelum = Node3D.new()
	_stage_flashback_caelum.visible = false
	add_child(_stage_flashback_caelum)

	# Dark, sinister enclosed stone chamber (completely distinct from Ronald's house)
	var stone_dark: StandardMaterial3D = _make_mat(Color(0.035, 0.032, 0.04, 1.0), 0.0, 0.96)
	_add_box(_stage_flashback_caelum, Vector3(9.0, 0.2, 9.0), Vector3(0.0, -0.1, 0.0), CONCRETE_MAT)
	_add_box(_stage_flashback_caelum, Vector3(9.0, 0.2, 9.0), Vector3(0.0, 3.8, 0.0), stone_dark)
	_add_box(_stage_flashback_caelum, Vector3(9.0, 4.0, 0.25), Vector3(0.0, 1.9, -2.6), stone_dark)
	_add_box(_stage_flashback_caelum, Vector3(9.0, 4.0, 0.25), Vector3(0.0, 1.9, 3.6), stone_dark)
	_add_box(_stage_flashback_caelum, Vector3(0.25, 4.0, 9.0), Vector3(-3.4, 1.9, 0.5), stone_dark)
	_add_box(_stage_flashback_caelum, Vector3(0.25, 4.0, 9.0), Vector3(3.4, 1.9, 0.5), stone_dark)

	# Subtle ritual circle ring + 6 candles on the dark stone floor
	var ring_mat: StandardMaterial3D = _make_mat(Color(0.42, 0.03, 0.03, 1.0), 0.0, 0.6, Color(0.65, 0.04, 0.04, 1.0), 1.4)
	var ring: MeshInstance3D = MeshInstance3D.new()
	var tm: TorusMesh = TorusMesh.new()
	tm.inner_radius = 1.42
	tm.outer_radius = 1.48
	ring.mesh = tm
	ring.material_override = ring_mat
	ring.position = Vector3(0.0, 0.015, 0.25)
	_stage_flashback_caelum.add_child(ring)

	var wax_mat: StandardMaterial3D = _make_mat(Color(0.76, 0.68, 0.54, 1.0), 0.0, 0.85)
	var flame_mat: StandardMaterial3D = _make_mat(Color(1.0, 0.68, 0.22, 1.0), 0.0, 0.2, Color(1.0, 0.58, 0.16, 1.0), 4.2)
	for ci: int in range(6):
		var ang: float = (TAU / 6.0) * float(ci) + 0.3
		var cx: float = cos(ang) * 1.46
		var cz: float = 0.25 + sin(ang) * 1.46
		_add_cylinder(_stage_flashback_caelum, 0.045, 0.048, 0.24, wax_mat, Vector3(cx, 0.12, cz))
		_add_sphere(_stage_flashback_caelum, 0.032, flame_mat, Vector3(cx, 0.275, cz))

	# Minimal sinister red-amber low light + faint cold rim silhouette light
	var warm: OmniLight3D = OmniLight3D.new()
	warm.position = Vector3(0.2, 1.65, 0.75)
	warm.light_color = Color(0.85, 0.36, 0.18, 1.0)
	warm.light_energy = 1.35
	warm.omni_range = 8.5
	_stage_flashback_caelum.add_child(warm)

	var cold_rim: OmniLight3D = OmniLight3D.new()
	cold_rim.position = Vector3(-1.3, 2.2, -1.6)
	cold_rim.light_color = Color(0.32, 0.44, 0.68, 1.0)
	cold_rim.light_energy = 0.45
	cold_rim.omni_range = 7.5
	_stage_flashback_caelum.add_child(cold_rim)

	# Caelum (fully connected anatomy matching Ronald/James proportions)
	var caelum: Node3D = _make_caelum_rig()
	caelum.position = Vector3(0.0, 0.0, -0.35)
	caelum.rotation_degrees = Vector3(0.0, 180.0, 0.0) # Facing +Z toward James
	_stage_flashback_caelum.add_child(caelum)

	# Two ritual books positioned precisely in Caelum's hands
	var book_1: Node3D = _make_ritual_book()
	book_1.position = Vector3(-0.30, 1.12, -0.02)
	book_1.rotation_degrees = Vector3(-22.0, -18.0, 8.0)
	_stage_flashback_caelum.add_child(book_1)

	_caelum_book_hand = _make_ritual_book()
	_caelum_book_hand.position = Vector3(0.28, 1.14, 0.12)
	_caelum_book_hand.rotation_degrees = Vector3(-18.0, 10.0, -6.0)
	_stage_flashback_caelum.add_child(_caelum_book_hand)

	# James standing opposite Caelum
	var james_fb: Node3D = JAMES_SCENE.instantiate() as Node3D
	james_fb.position = Vector3(0.0, 0.0, 1.18)
	james_fb.rotation_degrees = Vector3(0.0, 0.0, 0.0) # Facing -Z toward Caelum
	_stage_flashback_caelum.add_child(james_fb)

func _build_stage_police() -> void:
	_stage_police = Node3D.new()
	_stage_police.visible = false
	add_child(_stage_police)

	# Dawn road & imposing 3-story house facade with open doorway
	_add_box(_stage_police, Vector3(34.0, 0.2, 32.0), Vector3(0.0, -0.1, 4.0), CONCRETE_MAT)
	_build_three_story_house(_stage_police)

	# White Ambulance parked outside with red stripe & red cross
	var amb_white: StandardMaterial3D = _make_mat(Color(0.92, 0.93, 0.94, 1.0), 0.08, 0.48)
	var amb_red: StandardMaterial3D = _make_mat(Color(0.82, 0.08, 0.08, 1.0), 0.05, 0.45)
	_add_box(_stage_police, Vector3(2.35, 1.9, 5.4), Vector3(-4.2, 1.12, 5.2), amb_white)
	_add_box(_stage_police, Vector3(2.40, 0.22, 5.36), Vector3(-4.2, 0.92, 5.2), amb_red)
	# Red cross on right side (facing camera)
	_add_box(_stage_police, Vector3(0.04, 0.56, 0.16), Vector3(-3.01, 1.44, 5.2), amb_red)
	_add_box(_stage_police, Vector3(0.04, 0.16, 0.56), Vector3(-3.01, 1.44, 5.2), amb_red)
	# Lightbar red & blue
	_add_box(_stage_police, Vector3(0.45, 0.16, 0.26), Vector3(-4.6, 2.16, 3.9), _make_mat(Color(1.0, 0.12, 0.1, 1.0), 0.0, 0.2, Color(1.0, 0.1, 0.08, 1.0), 4.0))
	_add_box(_stage_police, Vector3(0.45, 0.16, 0.26), Vector3(-3.8, 2.16, 3.9), _make_mat(Color(0.12, 0.35, 1.0, 1.0), 0.0, 0.2, Color(0.1, 0.35, 1.0, 1.0), 4.0))

	_siren_red = OmniLight3D.new()
	_siren_red.position = Vector3(-4.8, 2.45, 4.2)
	_siren_red.light_color = Color(1.0, 0.1, 0.08, 1.0)
	_siren_red.light_energy = 5.0
	_siren_red.omni_range = 16.0
	_stage_police.add_child(_siren_red)

	_siren_blue = OmniLight3D.new()
	_siren_blue.position = Vector3(-3.5, 2.45, 4.2)
	_siren_blue.light_color = Color(0.12, 0.38, 1.0, 1.0)
	_siren_blue.light_energy = 0.2
	_siren_blue.omni_range = 16.0
	_stage_police.add_child(_siren_blue)

	# Stretchers carrying white body bags out of the house
	_stretcher_1 = _make_body_bag_stretcher(Vector3(-0.3, 0.0, 0.2))
	_stretcher_2 = _make_body_bag_stretcher(Vector3(0.6, 0.0, -0.8))
	_stage_police.add_child(_stretcher_1)
	_stage_police.add_child(_stretcher_2)

func _build_three_story_house(parent: Node3D) -> void:
	var trim_mat: StandardMaterial3D = _make_mat(Color(0.11, 0.1, 0.1, 1.0), 0.05, 0.88)
	var dark_win_mat: StandardMaterial3D = _make_mat(Color(0.03, 0.035, 0.048, 1.0), 0.15, 0.35)
	var lit_win_mat: StandardMaterial3D = _make_mat(Color(0.68, 0.58, 0.28, 1.0), 0.05, 0.4, Color(0.75, 0.62, 0.24, 1.0), 1.4)
	var door_mat: StandardMaterial3D = _make_mat(Color(0.03, 0.03, 0.04, 1.0), 0.0, 0.95)
	var roof_mat: StandardMaterial3D = _make_mat(Color(0.06, 0.055, 0.06, 1.0), 0.1, 0.85)

	# Concrete porch foundation & steps
	_add_box(parent, Vector3(18.6, 0.35, 1.8), Vector3(0.0, 0.175, -0.5), CONCRETE_MAT)
	_add_box(parent, Vector3(3.6, 0.18, 0.8), Vector3(0.0, 0.09, 0.65), CONCRETE_MAT)

	# Floor 1 (y = 0.0..3.6), front facade at z = -1.4
	_add_box(parent, Vector3(18.0, 3.6, 10.0), Vector3(0.0, 1.8, -6.4), WOOD_MAT)
	_add_box(parent, Vector3(1.9, 2.5, 0.46), Vector3(0.0, 1.25, -1.35), door_mat)
	for px: float in [-2.2, 2.2]:
		_add_box(parent, Vector3(0.28, 3.25, 0.28), Vector3(px, 1.97, 0.18), trim_mat)
	_add_box(parent, Vector3(5.2, 0.24, 1.9), Vector3(0.0, 3.55, -0.55), roof_mat)
	for wx: float in [-6.8, -4.0, 4.0, 6.8]:
		_add_box(parent, Vector3(1.5, 1.85, 0.18), Vector3(wx, 1.95, -1.36), trim_mat)
		_add_box(parent, Vector3(1.22, 1.56, 0.2), Vector3(wx, 1.95, -1.34), dark_win_mat)

	# Floor 2 (y = 3.6..7.2)
	_add_box(parent, Vector3(18.4, 0.22, 10.4), Vector3(0.0, 3.6, -6.4), trim_mat)
	_add_box(parent, Vector3(18.0, 3.6, 10.0), Vector3(0.0, 5.4, -6.4), WOOD_MAT)
	for wx: float in [-6.8, -3.5, 0.0, 3.5, 6.8]:
		var win_mat: StandardMaterial3D = lit_win_mat if wx == 3.5 else dark_win_mat
		_add_box(parent, Vector3(1.5, 1.85, 0.18), Vector3(wx, 5.55, -1.36), trim_mat)
		_add_box(parent, Vector3(1.22, 1.56, 0.2), Vector3(wx, 5.55, -1.34), win_mat)
		if _show_drose_in_window and wx == 3.5:
			var sil_mat: StandardMaterial3D = StandardMaterial3D.new()
			sil_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			sil_mat.albedo_color = Color(0.01, 0.01, 0.015, 1.0)
			var red_eye_mat: StandardMaterial3D = StandardMaterial3D.new()
			red_eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			red_eye_mat.albedo_color = Color(1.0, 0.06, 0.04, 1.0)
			red_eye_mat.emission_enabled = true
			red_eye_mat.emission = Color(1.0, 0.06, 0.04, 1.0)
			red_eye_mat.emission_energy_multiplier = 4.5
			_add_box(parent, Vector3(0.46, 0.72, 0.04), Vector3(wx, 5.26, -1.23), sil_mat)
			_add_box(parent, Vector3(0.24, 0.28, 0.04), Vector3(wx, 5.78, -1.23), sil_mat)
			for side: float in [-1.0, 1.0]:
				_add_box(parent, Vector3(0.055, 0.038, 0.04), Vector3(wx + side * 0.055, 5.80, -1.21), red_eye_mat)

	# Floor 3 / Attic (y = 7.2..10.8)
	_add_box(parent, Vector3(18.4, 0.22, 10.4), Vector3(0.0, 7.2, -6.4), trim_mat)
	_add_box(parent, Vector3(17.2, 3.4, 9.4), Vector3(0.0, 8.9, -6.4), WOOD_MAT)
	for wx: float in [-4.8, 0.0, 4.8]:
		_add_box(parent, Vector3(1.35, 1.55, 0.18), Vector3(wx, 8.95, -1.66), trim_mat)
		_add_box(parent, Vector3(1.08, 1.28, 0.2), Vector3(wx, 8.95, -1.64), dark_win_mat)

	# Dark roof cornice & central pitched gable cap
	_add_box(parent, Vector3(18.8, 0.55, 10.6), Vector3(0.0, 10.85, -6.4), roof_mat)
	var gable: MeshInstance3D = _add_box(parent, Vector3(8.5, 2.2, 8.8), Vector3(0.0, 11.7, -6.4), roof_mat)
	gable.scale = Vector3(1.0, 0.85, 1.0)

func _make_ritual_book() -> Node3D:
	var b: Node3D = Node3D.new()
	var cover_mat: StandardMaterial3D = _make_mat(Color(0.09, 0.045, 0.045, 1.0), 0.1, 0.86)
	var page_mat: StandardMaterial3D = _make_mat(Color(0.84, 0.78, 0.64, 1.0), 0.0, 0.94)
	var sigil_mat: StandardMaterial3D = _make_mat(Color(0.9, 0.14, 0.08, 1.0), 0.0, 0.4, Color(0.95, 0.12, 0.06, 1.0), 1.8)
	_add_box(b, Vector3(0.24, 0.055, 0.30), Vector3.ZERO, cover_mat)
	_add_box(b, Vector3(0.215, 0.042, 0.275), Vector3(0.012, 0.0, 0.0), page_mat)
	_add_box(b, Vector3(0.09, 0.01, 0.12), Vector3(0.0, 0.03, 0.0), sigil_mat)
	return b

func _make_caelum_rig() -> Node3D:
	var c: Node3D = Node3D.new()
	var robe_mat: StandardMaterial3D = _make_mat(Color(0.085, 0.075, 0.095, 1.0), 0.0, 0.92)
	var skin_mat: StandardMaterial3D = _make_mat(Color(0.76, 0.64, 0.54, 1.0), 0.0, 0.86)
	var silver_mat: StandardMaterial3D = _make_mat(Color(0.62, 0.62, 0.64, 1.0), 0.0, 0.9)
	var crystal_eye: StandardMaterial3D = _make_mat(Color(0.62, 0.78, 0.92, 1.0), 0.1, 0.25, Color(0.55, 0.75, 0.95, 1.0), 1.4)

	# Connected lower robe, torso, high collar, and shoulders (no floating head or hands)
	_add_cylinder(c, 0.25, 0.31, 0.92, robe_mat, Vector3(0.0, 0.46, 0.0))
	var torso: MeshInstance3D = MeshInstance3D.new()
	var tcap: CapsuleMesh = CapsuleMesh.new()
	tcap.radius = 0.245
	tcap.height = 0.78
	torso.mesh = tcap
	torso.material_override = robe_mat
	torso.position = Vector3(0.0, 1.18, 0.0)
	c.add_child(torso)
	_add_cylinder(c, 0.13, 0.19, 0.16, robe_mat, Vector3(0.0, 1.52, 0.0))

	# Connected arms angling forward toward both ritual books
	for side: float in [-1.0, 1.0]:
		var arm: MeshInstance3D = MeshInstance3D.new()
		var acap: CapsuleMesh = CapsuleMesh.new()
		acap.radius = 0.076
		acap.height = 0.58
		arm.mesh = acap
		arm.material_override = robe_mat
		arm.position = Vector3(side * 0.295, 1.24, -0.18)
		arm.rotation_degrees = Vector3(52.0, 0.0, -side * 10.0)
		c.add_child(arm)
		_add_sphere(c, 0.068, skin_mat, Vector3(side * 0.30, 1.10, -0.40))

	# Connected neck, head, jaw, hair, beard, brows, and crystal-blue eyes
	_add_cylinder(c, 0.06, 0.072, 0.16, skin_mat, Vector3(0.0, 1.58, 0.0))
	_add_sphere(c, 0.145, skin_mat, Vector3(0.0, 1.72, 0.0))
	_add_box(c, Vector3(0.138, 0.106, 0.106), Vector3(0.0, 1.648, -0.069), skin_mat)
	_add_sphere(c, 0.148, silver_mat, Vector3(0.0, 1.79, 0.032))
	_add_box(c, Vector3(0.156, 0.098, 0.116), Vector3(0.0, 1.615, -0.088), silver_mat)
	_add_box(c, Vector3(0.096, 0.028, 0.035), Vector3(0.0, 1.662, -0.132), silver_mat)
	for side: float in [-1.0, 1.0]:
		_add_sphere(c, 0.023, crystal_eye, Vector3(side * 0.052, 1.725, -0.132))
		_add_box(c, Vector3(0.06, 0.016, 0.02), Vector3(side * 0.052, 1.762, -0.132), silver_mat)
	return c

func _make_body_bag_stretcher(pos: Vector3) -> Node3D:
	var root: Node3D = Node3D.new()
	root.position = pos
	var bag_mat: StandardMaterial3D = _make_mat(Color(0.92, 0.93, 0.94, 1.0), 0.05, 0.65)
	var metal_mat: StandardMaterial3D = _make_mat(Color(0.45, 0.48, 0.52, 1.0), 0.75, 0.35)
	var officer_mat: StandardMaterial3D = _make_mat(Color(0.08, 0.12, 0.22, 1.0), 0.05, 0.9)
	_add_box(root, Vector3(0.75, 0.06, 2.0), Vector3(0.0, 0.76, 0.0), metal_mat)
	_add_box(root, Vector3(0.56, 0.32, 1.78), Vector3(0.0, 0.94, 0.0), bag_mat)
	for oz: float in [-1.22, 1.22]:
		_add_box(root, Vector3(0.42, 1.2, 0.26), Vector3(0.0, 0.85, oz), officer_mat)
		_add_box(root, Vector3(0.24, 0.24, 0.24), Vector3(0.0, 1.62, oz), _make_mat(Color(0.72, 0.58, 0.48, 1.0), 0.0, 0.85))
	return root

func _ignite_eyes(eyes: Array[MeshInstance3D], energy: float) -> void:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.05, 0.03, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.05, 0.03, 1.0)
	mat.emission_energy_multiplier = energy
	for mi: MeshInstance3D in eyes:
		if is_instance_valid(mi):
			mi.material_override = mat

func _spawn_revive_smoke(parent: Node3D, origin: Vector3) -> void:
	var burst: CPUParticles3D = CPUParticles3D.new()
	burst.position = origin
	burst.amount = 24
	burst.lifetime = 1.15
	burst.one_shot = true
	burst.explosiveness = 0.78
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = 0.11
	sm.height = 0.22
	sm.radial_segments = 8
	sm.rings = 4
	var smat: StandardMaterial3D = StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_color = Color(0.18, 0.015, 0.02, 0.75)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.material = smat
	burst.mesh = sm
	burst.direction = Vector3(0.0, 1.0, 0.0)
	burst.spread = 70.0
	burst.gravity = Vector3(0.0, 0.8, 0.0)
	burst.initial_velocity_min = 0.4
	burst.initial_velocity_max = 1.35
	parent.add_child(burst)
	burst.emitting = true
	get_tree().create_timer(2.4).timeout.connect(func() -> void:
		if is_instance_valid(burst):
			burst.queue_free()
	)

func _blink_caelum_eye(peak_alpha: float = 0.28, hold_sec: float = 0.055) -> void:
	if _caelum_eye_flash == null:
		return
	_caelum_eye_flash.visible = true
	_caelum_eye_flash.modulate = Color(1.0, 1.0, 1.0, 0.0)
	var tw: Tween = create_tween()
	tw.tween_property(_caelum_eye_flash, "modulate:a", peak_alpha, 0.025)
	tw.tween_interval(hold_sec)
	tw.tween_property(_caelum_eye_flash, "modulate:a", 0.0, 0.09)
	tw.tween_callback(func() -> void:
		if _caelum_eye_flash != null:
			_caelum_eye_flash.visible = false
	)

func _pulse_crimson() -> void:
	if _crimson_flash == null:
		return
	_crimson_flash.color = Color(0.48, 0.015, 0.015, 0.72)
	var tw: Tween = create_tween()
	tw.tween_property(_crimson_flash, "color:a", 0.0, 0.42).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)

# ---------------------------------------------------------------------------
# UI (macabre serif typography, NO time/notes/hour stats)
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
	_subtitle_label.offset_top = -104.0
	_subtitle_label.offset_bottom = -42.0
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle_label.add_theme_font_override("font", macabre_font)
	_subtitle_label.add_theme_font_size_override("font_size", 21)
	_subtitle_label.add_theme_color_override("font_color", Color(0.95, 0.91, 0.84, 0.98))
	_subtitle_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.98))
	_subtitle_label.add_theme_constant_override("shadow_offset_x", 2)
	_subtitle_label.add_theme_constant_override("shadow_offset_y", 2)
	_subtitle_label.visible = false
	_subtitle_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_subtitle_label)

	_crimson_flash = ColorRect.new()
	_crimson_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_crimson_flash.color = Color(0.48, 0.015, 0.015, 0.0)
	_crimson_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_crimson_flash)

	_caelum_eye_flash = TextureRect.new()
	_caelum_eye_flash.name = "CaelumEyeFlash"
	_caelum_eye_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_caelum_eye_flash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_caelum_eye_flash.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_caelum_eye_flash.texture = CAELUM_EYE_TEX
	_caelum_eye_flash.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_caelum_eye_flash.visible = false
	_caelum_eye_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_caelum_eye_flash)

	_fade_rect = ColorRect.new()
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.0, 0.0, 0.0, 1.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade_rect)

	_title_card = Label.new()
	_title_card.set_anchors_preset(Control.PRESET_CENTER)
	_title_card.offset_left = -380.0
	_title_card.offset_right = 380.0
	_title_card.offset_top = -36.0
	_title_card.offset_bottom = 36.0
	_title_card.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_card.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_card.add_theme_font_override("font", macabre_font)
	_title_card.add_theme_font_size_override("font_size", 32)
	_title_card.add_theme_color_override("font_color", Color(0.84, 0.14, 0.12, 1.0))
	_title_card.visible = false
	layer.add_child(_title_card)

	# Final "Continuará..." panel (both endings)
	_victory_panel = PanelContainer.new()
	_victory_panel.set_anchors_preset(Control.PRESET_CENTER)
	_victory_panel.offset_left = -280.0
	_victory_panel.offset_right = 280.0
	_victory_panel.offset_top = -182.0
	_victory_panel.offset_bottom = 182.0
	_victory_panel.visible = false
	var pstyle: StyleBoxFlat = StyleBoxFlat.new()
	pstyle.bg_color = Color(0.03, 0.033, 0.04, 0.97)
	pstyle.border_width_left = 1
	pstyle.border_width_top = 3
	pstyle.border_width_right = 1
	pstyle.border_width_bottom = 1
	pstyle.border_color = Color(0.56, 0.07, 0.07, 1.0)
	pstyle.content_margin_left = 36.0
	pstyle.content_margin_right = 36.0
	pstyle.content_margin_top = 30.0
	pstyle.content_margin_bottom = 30.0
	_victory_panel.add_theme_stylebox_override("panel", pstyle)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	var title: Label = Label.new()
	title.name = "EndingTitle"
	title.text = "Continuará..."
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", macabre_font)
	title.add_theme_font_size_override("font_size", 46)
	title.add_theme_color_override("font_color", Color(0.88, 0.16, 0.14, 1.0))
	vbox.add_child(title)

	_victory_sub_label = Label.new()
	_victory_sub_label.text = "La historia de la familia y el libro aún no ha terminado..."
	_victory_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_sub_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_victory_sub_label.add_theme_font_override("font", macabre_font)
	_victory_sub_label.add_theme_font_size_override("font_size", 18)
	_victory_sub_label.add_theme_color_override("font_color", Color(0.86, 0.87, 0.89, 1.0))
	vbox.add_child(_victory_sub_label)

	var btn_again: Button = _make_btn("VOLVER A JUGAR", macabre_font, true)
	btn_again.pressed.connect(func() -> void:
		GameManager.reset_for_new_game()
		get_tree().change_scene_to_file(INTRO_PATH)
	)
	vbox.add_child(btn_again)

	var btn_menu: Button = _make_btn("MENÚ PRINCIPAL", macabre_font, false)
	btn_menu.pressed.connect(func() -> void:
		GameManager.reset_for_new_game()
		get_tree().change_scene_to_file(MAIN_MENU_PATH)
	)
	vbox.add_child(btn_menu)

	var btn_quit: Button = _make_btn("SALIR", macabre_font, false)
	btn_quit.pressed.connect(func() -> void:
		get_tree().quit()
	)
	vbox.add_child(btn_quit)

	_victory_panel.add_child(vbox)
	layer.add_child(_victory_panel)

func _make_btn(txt: String, font_res: Font, primary: bool) -> Button:
	var btn: Button = Button.new()
	btn.text = txt
	btn.custom_minimum_size = Vector2(260.0, 42.0)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.add_theme_font_override("font", font_res)
	btn.add_theme_font_size_override("font_size", 17 if primary else 14)
	btn.add_theme_color_override("font_color", Color(0.92, 0.92, 0.94, 1.0))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))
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

func _show_title_card(txt: String) -> void:
	_title_card.text = txt
	_title_card.visible = true
	_title_card.modulate.a = 0.0
	var tw: Tween = create_tween()
	tw.tween_property(_title_card, "modulate:a", 1.0, 0.55)

func _set_subtitle(txt: String, voice_pitch: float = 0.68) -> void:
	if _subtitle_label != null:
		_subtitle_label.text = txt
		_subtitle_label.visible = not txt.is_empty()
	if not txt.is_empty():
		GameManager.play_dialogue_sound(voice_pitch, 5)

func _setup_audio() -> void:
	_siren_audio = AudioStreamPlayer.new()
	_siren_audio.volume_db = -14.0
	var sr: int = 22050
	var dur: float = 1.6
	var total: int = int(sr * dur)
	var data: PackedByteArray = PackedByteArray()
	data.resize(total * 2)
	for i: int in range(total):
		var t: float = float(i) / float(sr)
		var f: float = 680.0 + sin(TAU * t / dur) * 260.0
		var s: float = sin(TAU * f * t) * 0.28
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 32767.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = total
	wav.data = data
	_siren_audio.stream = wav
	add_child(_siren_audio)

	_sfx_player = AudioStreamPlayer.new()
	add_child(_sfx_player)
	_sfx_rumble = _synth_sfx(52.0, 1.2, 2.2)
	_sfx_sting = _synth_sfx(290.0, 0.65, 5.2)

func _play_sfx(stream: AudioStreamWAV, vol_db: float) -> void:
	if _sfx_player == null or stream == null:
		return
	_sfx_player.stream = stream
	_sfx_player.volume_db = vol_db
	_sfx_player.play()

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
		var s: float = (sin(TAU * freq * t * (1.0 - t * 0.35)) * 0.52 + lp * 0.48) * env
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 32767.0))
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

func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

func _add_sphere(parent: Node3D, radius: float, mat: Material, pos: Vector3) -> MeshInstance3D:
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

func _add_cylinder(parent: Node3D, top_r: float, bot_r: float, height: float, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = height
	cm.radial_segments = 12
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi
