class_name EscapeCinematic
extends Node3D
## Ending escape cinematic:
## 1. Running away from the house into the night.
## 2. --- SALTO EN EL TIEMPO ---
## 3. Police arrive with flashing red/blue lights and carry the bodies out in white body bags.
## 4. Clean victory overlay (NO time/notes/hour stats) with macabre typography buttons.

const MAIN_MENU_PATH: String = "res://scenes/ui/MainMenu.tscn"
const INTRO_PATH: String = "res://scenes/ui/IntroCinematic.tscn"
const CONCRETE_MAT: Material = preload("res://assets/materials/mat_concrete_raw.tres")
const WOOD_MAT: Material = preload("res://assets/materials/mat_wood_old.tres")

var _camera: Camera3D = null
var _stage_run: Node3D = null
var _stage_police: Node3D = null
var _siren_red: OmniLight3D = null
var _siren_blue: OmniLight3D = null
var _stretcher_1: Node3D = null
var _stretcher_2: Node3D = null

var _fade_rect: ColorRect = null
var _title_card: Label = null
var _victory_panel: PanelContainer = null
var _siren_audio: AudioStreamPlayer = null

var _t: float = 0.0
var _police_active: bool = false
var _running_active: bool = false
var _show_drose_in_window: bool = false
var _victory_sub_label: Label = null
var _seq_tween: Tween = null
var _panel_shown: bool = false

func _ready() -> void:
	_show_drose_in_window = not GameManager.drose_banished
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_setup_env_and_cam()
	_build_stage_run()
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
		if _siren_audio != null:
			_siren_audio.stop()
		if _title_card != null:
			_title_card.visible = false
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

func _start_sequence() -> void:
	_stage_run.visible = true
	_stage_police.visible = false
	_running_active = true
	_fade_rect.color.a = 1.0

	_seq_tween = create_tween()
	var seq: Tween = _seq_tween
	# Part 1: Escaping out the Front Door into the dark street
	seq.tween_property(_fade_rect, "color:a", 0.0, 0.85)
	seq.tween_interval(3.0)
	seq.tween_property(_fade_rect, "color:a", 1.0, 0.7)
	seq.tween_callback(func() -> void:
		_running_active = false
		_show_title_card("AL AMANECER  —  HORAS DESPUÉS")
	)
	seq.tween_interval(2.2)

	# Part 2: Police arrive and carry the bodies out in white body bags
	seq.tween_callback(func() -> void:
		_title_card.visible = false
		_stage_run.visible = false
		_stage_police.visible = true
		_police_active = true
		_camera.fov = 60.0
		_camera.position = Vector3(7.4, 3.3, 14.5)
		_camera.look_at(Vector3(-0.6, 3.8, -0.5), Vector3.UP)
		_camera.rotation.z = 0.0
		if _siren_audio != null:
			_siren_audio.play()
		var tw1: Tween = create_tween()
		tw1.tween_property(_stretcher_1, "position", Vector3(-0.6, 0.0, 6.2), 3.6).set_trans(Tween.TRANS_SINE)
		var tw2: Tween = create_tween()
		tw2.tween_interval(1.2)
		tw2.tween_property(_stretcher_2, "position", Vector3(0.9, 0.0, 5.4), 3.6).set_trans(Tween.TRANS_SINE)
	)
	seq.tween_property(_fade_rect, "color:a", 0.0, 0.9)
	seq.tween_interval(4.0)
	if _show_drose_in_window:
		# Slow eerie zoom toward the 2nd floor window where Drose is watching
		seq.tween_callback(func() -> void:
			var tw_z: Tween = create_tween().set_parallel(true)
			tw_z.tween_property(_camera, "fov", 34.0, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			tw_z.tween_method(func(weight: float) -> void:
				var look_pt: Vector3 = Vector3(-0.6, 3.8, -0.5).lerp(Vector3(3.5, 5.55, -1.25), weight)
				_camera.look_at(look_pt, Vector3.UP)
			, 0.0, 1.0, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		)
		seq.tween_interval(2.4)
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
	env.background_color = Color(0.025, 0.032, 0.048, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.18, 0.2, 0.26, 1.0)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.fog_enabled = true
	env.fog_light_color = Color(0.04, 0.05, 0.075, 1.0)
	env.fog_density = 0.06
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

func _build_stage_police() -> void:
	_stage_police = Node3D.new()
	add_child(_stage_police)

	# Dawn road & imposing 3-story house facade with open doorway
	_add_box(_stage_police, Vector3(34.0, 0.2, 32.0), Vector3(0.0, -0.1, 4.0), CONCRETE_MAT)
	_build_three_story_house(_stage_police)

	# Police van / cruiser parked outside
	var van_mat: StandardMaterial3D = _make_mat(Color(0.08, 0.1, 0.14, 1.0), 0.4, 0.42)
	var white_mat: StandardMaterial3D = _make_mat(Color(0.86, 0.88, 0.9, 1.0), 0.05, 0.55)
	_add_box(_stage_police, Vector3(2.3, 1.8, 5.2), Vector3(-4.2, 1.1, 5.2), van_mat)
	_add_box(_stage_police, Vector3(2.34, 0.26, 4.8), Vector3(-4.2, 1.05, 5.2), white_mat)
	# Lightbar red & blue
	_add_box(_stage_police, Vector3(0.45, 0.16, 0.26), Vector3(-4.6, 2.08, 3.9), _make_mat(Color(1.0, 0.12, 0.1, 1.0), 0.0, 0.2, Color(1.0, 0.1, 0.08, 1.0), 4.0))
	_add_box(_stage_police, Vector3(0.45, 0.16, 0.26), Vector3(-3.8, 2.08, 3.9), _make_mat(Color(0.12, 0.35, 1.0, 1.0), 0.0, 0.2, Color(0.1, 0.35, 1.0, 1.0), 4.0))

	_siren_red = OmniLight3D.new()
	_siren_red.position = Vector3(-4.8, 2.4, 4.2)
	_siren_red.light_color = Color(1.0, 0.1, 0.08, 1.0)
	_siren_red.light_energy = 5.0
	_siren_red.omni_range = 16.0
	_stage_police.add_child(_siren_red)

	_siren_blue = OmniLight3D.new()
	_siren_blue.position = Vector3(-3.5, 2.4, 4.2)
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

func _make_body_bag_stretcher(pos: Vector3) -> Node3D:
	var root: Node3D = Node3D.new()
	root.position = pos
	var bag_mat: StandardMaterial3D = _make_mat(Color(0.92, 0.93, 0.94, 1.0), 0.05, 0.65)
	var metal_mat: StandardMaterial3D = _make_mat(Color(0.45, 0.48, 0.52, 1.0), 0.75, 0.35)
	var officer_mat: StandardMaterial3D = _make_mat(Color(0.08, 0.12, 0.22, 1.0), 0.05, 0.9)
	# Stretcher frame
	_add_box(root, Vector3(0.75, 0.06, 2.0), Vector3(0.0, 0.76, 0.0), metal_mat)
	# White zipped body bag
	_add_box(root, Vector3(0.56, 0.32, 1.78), Vector3(0.0, 0.94, 0.0), bag_mat)
	# Two officers carrying front & back
	for oz: float in [-1.22, 1.22]:
		_add_box(root, Vector3(0.42, 1.2, 0.26), Vector3(0.0, 0.85, oz), officer_mat)
		_add_box(root, Vector3(0.24, 0.24, 0.24), Vector3(0.0, 1.62, oz), _make_mat(Color(0.72, 0.58, 0.48, 1.0), 0.0, 0.85))
	return root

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

	# Victory panel — NO time/notes/hour stats
	_victory_panel = PanelContainer.new()
	_victory_panel.set_anchors_preset(Control.PRESET_CENTER)
	_victory_panel.offset_left = -280.0
	_victory_panel.offset_right = 280.0
	_victory_panel.offset_top = -155.0
	_victory_panel.offset_bottom = 155.0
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
	vbox.add_theme_constant_override("separation", 16)
	var title: Label = Label.new()
	title.text = "¡ESCAPASTE!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", macabre_font)
	title.add_theme_font_size_override("font_size", 46)
	title.add_theme_color_override("font_color", Color(0.88, 0.16, 0.14, 1.0))
	vbox.add_child(title)

	_victory_sub_label = Label.new()
	_victory_sub_label.text = (
		"Cruzaste la Puerta Principal con vida... pero una sombra de ojos rojos sigue observando desde la ventana."
		if _show_drose_in_window
		else "Quemaste el Libro del Ritual, Drosé se desvaneció y dejaste atrás la carnicería para siempre."
	)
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

	_victory_panel.add_child(vbox)
	layer.add_child(_victory_panel)

func _make_btn(txt: String, font_res: Font, primary: bool) -> Button:
	var btn: Button = Button.new()
	btn.text = txt
	btn.custom_minimum_size = Vector2(260.0, 44.0)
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
	tw.tween_property(_title_card, "modulate:a", 1.0, 0.6)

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
