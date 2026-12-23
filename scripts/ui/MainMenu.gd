class_name MainMenu
extends Node3D
## Sinister 3D live main menu for MeatScape.
## Flow: MainMenu -> IntroCinematic -> MeatScapeHouse.

const INTRO_SCENE_PATH: String = "res://scenes/ui/IntroCinematic.tscn"
const GAME_SCENE_PATH: String = "res://scenes/world/MeatScapeHouse.tscn"

const CONCRETE_MAT: Material = preload("res://assets/materials/mat_concrete_raw.tres")
const WOOD_MAT: Material = preload("res://assets/materials/mat_wood_old.tres")
const METAL_MAT: Material = preload("res://assets/materials/mat_metal_rusted.tres")

var _camera: Camera3D = null
var _lamp_pivot: Node3D = null
var _lamp_light: SpotLight3D = null
var _boss_silhouette: Node3D = null
var _fade_rect: ColorRect = null
var _controls_panel: PanelContainer = null
var _fs_toggle: CheckButton = null
var _syncing_fs_toggle: bool = false
var _drone_player: AudioStreamPlayer = null
var _time: float = 0.0
var _transitioning: bool = false

func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build_3d_backdrop()
	_build_ui()
	_setup_ambient_audio()
	if _fade_rect != null:
		_fade_rect.color.a = 1.0
		var tw: Tween = create_tween()
		tw.tween_property(_fade_rect, "color:a", 0.0, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if ResourceLoader.load_threaded_get_status(GAME_SCENE_PATH) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		ResourceLoader.load_threaded_request(GAME_SCENE_PATH, "", true)
	GameManager.fullscreen_changed.connect(_on_fullscreen_changed)

func _process(delta: float) -> void:
	_time += delta
	if _camera != null:
		_camera.position.x = sin(_time * 0.35) * 0.08
		_camera.position.y = 1.48 + sin(_time * 0.7) * 0.025
		_camera.rotation.z = sin(_time * 0.28) * 0.012
	if _lamp_pivot != null:
		_lamp_pivot.rotation.z = sin(_time * 1.15) * 0.07
		_lamp_pivot.rotation.x = cos(_time * 0.85) * 0.03
	if _lamp_light != null:
		var flicker: float = 1.0
		var pulse: float = sin(_time * 19.0) * sin(_time * 7.3)
		if pulse > 0.82:
			flicker = 0.28
		elif pulse > 0.65:
			flicker = 0.72
		_lamp_light.light_energy = 3.2 * flicker
	if _boss_silhouette != null:
		_boss_silhouette.position.y = sin(_time * 1.6) * 0.015

# ---------------------------------------------------------------------------
# Sinister 3D Butcher Basement Backdrop (<= 2 lights for gl_compatibility)
# ---------------------------------------------------------------------------

func _build_3d_backdrop() -> void:
	var env_node: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.012, 0.01, 0.012, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.07, 0.04, 0.04, 1.0)
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.03, 0.018, 0.018, 1.0)
	env.fog_density = 0.14
	env_node.environment = env
	add_child(env_node)

	_camera = Camera3D.new()
	_camera.position = Vector3(0.0, 1.48, 3.2)
	_camera.rotation_degrees = Vector3(-6.0, 0.0, 0.0)
	_camera.fov = 58.0
	_camera.current = true
	add_child(_camera)

	# Room shell
	_add_box(self, Vector3(9.0, 0.2, 10.0), Vector3(0.0, -0.1, -1.5), CONCRETE_MAT)
	_add_box(self, Vector3(9.0, 0.2, 10.0), Vector3(0.0, 3.5, -1.5), CONCRETE_MAT)
	_add_box(self, Vector3(9.0, 3.6, 0.2), Vector3(0.0, 1.7, -5.8), CONCRETE_MAT)
	_add_box(self, Vector3(0.2, 3.6, 10.0), Vector3(-4.2, 1.7, -1.5), CONCRETE_MAT)
	_add_box(self, Vector3(0.2, 3.6, 10.0), Vector3(4.2, 1.7, -1.5), CONCRETE_MAT)

	# Butcher table in foreground right
	var table: Node3D = Node3D.new()
	table.position = Vector3(0.95, 0.0, 0.35)
	table.rotation_degrees = Vector3(0.0, -18.0, 0.0)
	add_child(table)
	_add_box(table, Vector3(1.9, 0.1, 0.95), Vector3(0.0, 0.88, 0.0), WOOD_MAT)
	for lx: float in [-0.82, 0.82]:
		for lz: float in [-0.38, 0.38]:
			_add_box(table, Vector3(0.09, 0.88, 0.09), Vector3(lx, 0.44, lz), WOOD_MAT)

	# Blood stain + cleaver stuck into the butcher table
	var blood_mat: StandardMaterial3D = _make_mat(Color(0.26, 0.02, 0.02, 1.0), 0.1, 0.32)
	_add_box(table, Vector3(0.75, 0.008, 0.46), Vector3(-0.18, 0.935, 0.05), blood_mat)
	var blade_mat: StandardMaterial3D = _make_mat(Color(0.72, 0.74, 0.78, 1.0), 0.85, 0.26)
	var handle_mat: StandardMaterial3D = _make_mat(Color(0.18, 0.1, 0.07, 1.0), 0.05, 0.85)
	var cleaver: Node3D = Node3D.new()
	cleaver.position = Vector3(-0.22, 0.96, 0.04)
	cleaver.rotation_degrees = Vector3(-16.0, 24.0, 22.0)
	table.add_child(cleaver)
	_add_box(cleaver, Vector3(0.012, 0.24, 0.11), Vector3(0.0, 0.08, 0.0), blade_mat)
	_add_box(cleaver, Vector3(0.032, 0.15, 0.036), Vector3(0.0, 0.26, -0.02), handle_mat)

	# Hanging meat rail & rusty hooks
	_add_cyl(self, 0.022, 5.4, Vector3(0.0, 2.85, -2.4), METAL_MAT, Vector3(0.0, 0.0, 90.0))
	for hx: float in [-1.5, -0.35, 0.85, 1.9]:
		_add_cyl(self, 0.009, 0.75, Vector3(hx, 2.46, -2.4), METAL_MAT)
		_add_box(self, Vector3(0.09, 0.022, 0.022), Vector3(hx + 0.04, 2.08, -2.4), METAL_MAT, Vector3(0.0, 0.0, -32.0))

	# Ominous silhouette of the Boss standing in the fog behind the rail
	_boss_silhouette = Node3D.new()
	_boss_silhouette.position = Vector3(1.15, 0.0, -3.55)
	_boss_silhouette.rotation_degrees = Vector3(0.0, -18.0, 0.0)
	add_child(_boss_silhouette)
	var dark_mat: StandardMaterial3D = _make_mat(Color(0.05, 0.04, 0.04, 1.0), 0.0, 0.96)
	var apron_mat: StandardMaterial3D = _make_mat(Color(0.24, 0.19, 0.16, 1.0), 0.0, 0.96)
	var eye_mat: StandardMaterial3D = _make_mat(Color(0.95, 0.14, 0.08, 1.0), 0.0, 0.4, Color(0.95, 0.12, 0.06, 1.0), 2.4)
	_add_box(_boss_silhouette, Vector3(0.56, 0.86, 0.28), Vector3(0.0, 1.15, 0.0), dark_mat)
	_add_box(_boss_silhouette, Vector3(0.42, 0.78, 0.04), Vector3(0.0, 1.08, 0.15), apron_mat)
	_add_box(_boss_silhouette, Vector3(0.42, 0.84, 0.24), Vector3(0.0, 0.42, 0.0), dark_mat)
	var head: MeshInstance3D = MeshInstance3D.new()
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = 0.145
	sm.height = 0.29
	head.mesh = sm
	head.material_override = dark_mat
	head.position = Vector3(0.0, 1.72, 0.0)
	_boss_silhouette.add_child(head)
	for ex: float in [-0.052, 0.052]:
		var eye: MeshInstance3D = MeshInstance3D.new()
		var esm: SphereMesh = SphereMesh.new()
		esm.radius = 0.02
		esm.height = 0.04
		eye.mesh = esm
		eye.material_override = eye_mat
		eye.position = Vector3(ex, 1.73, 0.132)
		_boss_silhouette.add_child(eye)

	# Swinging overhead lamp (Light #1)
	_lamp_pivot = Node3D.new()
	_lamp_pivot.position = Vector3(0.7, 3.4, 0.15)
	add_child(_lamp_pivot)
	_add_cyl(_lamp_pivot, 0.01, 0.9, Vector3(0.0, -0.45, 0.0), METAL_MAT)
	var shade: MeshInstance3D = MeshInstance3D.new()
	var cone: CylinderMesh = CylinderMesh.new()
	cone.top_radius = 0.08
	cone.bottom_radius = 0.28
	cone.height = 0.2
	shade.mesh = cone
	shade.material_override = METAL_MAT
	shade.position = Vector3(0.0, -0.95, 0.0)
	_lamp_pivot.add_child(shade)
	var bulb: MeshInstance3D = MeshInstance3D.new()
	var bsm: SphereMesh = SphereMesh.new()
	bsm.radius = 0.055
	bsm.height = 0.11
	bulb.mesh = bsm
	bulb.material_override = _make_mat(Color(1.0, 0.82, 0.52, 1.0), 0.0, 0.3, Color(1.0, 0.72, 0.36, 1.0), 3.0)
	bulb.position = Vector3(0.0, -1.03, 0.0)
	_lamp_pivot.add_child(bulb)

	_lamp_light = SpotLight3D.new()
	_lamp_light.position = Vector3(0.0, -1.05, 0.0)
	_lamp_light.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_lamp_light.light_color = Color(1.0, 0.76, 0.48, 1.0)
	_lamp_light.light_energy = 3.2
	_lamp_light.spot_range = 10.5
	_lamp_light.spot_angle = 58.0
	_lamp_light.shadow_enabled = true
	_lamp_pivot.add_child(_lamp_light)

	# Faint red rim light from the back cold room (Light #2)
	var rim_light: OmniLight3D = OmniLight3D.new()
	rim_light.position = Vector3(1.2, 2.1, -4.6)
	rim_light.light_color = Color(0.85, 0.12, 0.08, 1.0)
	rim_light.light_energy = 0.85
	rim_light.omni_range = 6.5
	add_child(rim_light)

# ---------------------------------------------------------------------------
# UI Overlay
# ---------------------------------------------------------------------------

func _build_ui() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 10
	add_child(layer)

	# Dark atmospheric left-side gradient vignette
	var vig: TextureRect = TextureRect.new()
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vig.stretch_mode = TextureRect.STRETCH_SCALE
	var grad: Gradient = Gradient.new()
	grad.colors = PackedColorArray([Color(0.01, 0.006, 0.006, 0.92), Color(0.01, 0.006, 0.006, 0.55), Color(0.0, 0.0, 0.0, 0.15)])
	grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	var gtex: GradientTexture2D = GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill = GradientTexture2D.FILL_LINEAR
	gtex.fill_from = Vector2(0.0, 0.5)
	gtex.fill_to = Vector2(1.0, 0.5)
	vig.texture = gtex
	layer.add_child(vig)

	# Left-aligned title & buttons
	var menu_box: VBoxContainer = VBoxContainer.new()
	menu_box.anchor_left = 0.0
	menu_box.anchor_top = 0.5
	menu_box.anchor_bottom = 0.5
	menu_box.offset_left = 72.0
	menu_box.offset_top = -190.0
	menu_box.offset_right = 470.0
	menu_box.offset_bottom = 210.0
	menu_box.add_theme_constant_override("separation", 14)
	layer.add_child(menu_box)

	var title: Label = Label.new()
	title.text = "MEATSCAPE"
	title.add_theme_font_override("font", _make_macabre_font())
	title.add_theme_font_size_override("font_size", 62)
	title.add_theme_color_override("font_color", Color(0.84, 0.14, 0.1, 1.0))
	title.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.95))
	title.add_theme_constant_override("outline_size", 8)
	menu_box.add_child(title)

	var subtitle: Label = Label.new()
	subtitle.text = "Nadie sale de la carnicería."
	subtitle.add_theme_font_size_override("font_size", 16)
	subtitle.add_theme_color_override("font_color", Color(0.58, 0.6, 0.64, 0.9))
	menu_box.add_child(subtitle)

	var divider: ColorRect = ColorRect.new()
	divider.custom_minimum_size = Vector2(220.0, 1.0)
	divider.color = Color(0.55, 0.08, 0.08, 0.8)
	menu_box.add_child(divider)

	var spacer: Control = Control.new()
	spacer.custom_minimum_size = Vector2(0.0, 18.0)
	menu_box.add_child(spacer)

	var btn_play: Button = _make_menu_button("JUGAR", true)
	btn_play.pressed.connect(_on_play_pressed)
	menu_box.add_child(btn_play)

	var btn_controls: Button = _make_menu_button("CONTROLES", false)
	btn_controls.pressed.connect(_on_controls_pressed)
	menu_box.add_child(btn_controls)

	var btn_quit: Button = _make_menu_button("SALIR", false)
	btn_quit.pressed.connect(_on_quit_pressed)
	menu_box.add_child(btn_quit)

	# Top-right fullscreen slider checkbox (CheckButton toggle switch)
	var fs_box: PanelContainer = PanelContainer.new()
	fs_box.anchor_left = 1.0
	fs_box.anchor_right = 1.0
	fs_box.anchor_top = 0.0
	fs_box.anchor_bottom = 0.0
	fs_box.offset_left = -246.0
	fs_box.offset_right = -24.0
	fs_box.offset_top = 20.0
	fs_box.offset_bottom = 58.0
	var fs_style: StyleBoxFlat = StyleBoxFlat.new()
	fs_style.bg_color = Color(0.035, 0.038, 0.045, 0.78)
	fs_style.border_width_left = 2
	fs_style.border_width_top = 1
	fs_style.border_width_right = 1
	fs_style.border_width_bottom = 1
	fs_style.border_color = Color(0.36, 0.14, 0.14, 0.85)
	fs_style.content_margin_left = 12.0
	fs_style.content_margin_right = 10.0
	fs_style.content_margin_top = 4.0
	fs_style.content_margin_bottom = 4.0
	fs_box.add_theme_stylebox_override("panel", fs_style)

	_fs_toggle = CheckButton.new()
	_fs_toggle.text = "Pantalla completa"
	_fs_toggle.focus_mode = Control.FOCUS_NONE
	_fs_toggle.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_fs_toggle.add_theme_font_override("font", _make_macabre_font())
	_fs_toggle.add_theme_font_size_override("font_size", 14)
	_fs_toggle.add_theme_color_override("font_color", Color(0.86, 0.86, 0.89, 1.0))
	_fs_toggle.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))
	_fs_toggle.add_theme_color_override("font_pressed_color", Color(1.0, 0.9, 0.88, 1.0))
	_fs_toggle.button_pressed = GameManager.is_fullscreen()
	_fs_toggle.toggled.connect(_on_fullscreen_toggled)
	fs_box.add_child(_fs_toggle)
	layer.add_child(fs_box)

	# Controls modal panel (sharp obsidian steel + dried-blood top rule)
	_controls_panel = PanelContainer.new()
	_controls_panel.set_anchors_preset(Control.PRESET_CENTER)
	_controls_panel.offset_left = -260.0
	_controls_panel.offset_top = -205.0
	_controls_panel.offset_right = 260.0
	_controls_panel.offset_bottom = 205.0
	_controls_panel.visible = false
	var pstyle: StyleBoxFlat = StyleBoxFlat.new()
	pstyle.bg_color = Color(0.035, 0.038, 0.045, 0.97)
	pstyle.border_width_left = 1
	pstyle.border_width_top = 3
	pstyle.border_width_right = 1
	pstyle.border_width_bottom = 1
	pstyle.border_color = Color(0.52, 0.07, 0.07, 0.95)
	pstyle.corner_radius_top_left = 0
	pstyle.corner_radius_top_right = 0
	pstyle.corner_radius_bottom_left = 0
	pstyle.corner_radius_bottom_right = 0
	pstyle.content_margin_left = 30.0
	pstyle.content_margin_right = 30.0
	pstyle.content_margin_top = 24.0
	pstyle.content_margin_bottom = 24.0
	pstyle.shadow_color = Color(0.0, 0.0, 0.0, 0.78)
	pstyle.shadow_size = 20
	_controls_panel.add_theme_stylebox_override("panel", pstyle)

	var cvbox: VBoxContainer = VBoxContainer.new()
	cvbox.add_theme_constant_override("separation", 12)
	var ctitle: Label = Label.new()
	ctitle.text = "CONTROLES"
	ctitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ctitle.add_theme_font_size_override("font_size", 20)
	ctitle.add_theme_color_override("font_color", Color(0.88, 0.89, 0.91, 1.0))
	cvbox.add_child(ctitle)

	var cdiv: ColorRect = ColorRect.new()
	cdiv.custom_minimum_size = Vector2(0.0, 1.0)
	cdiv.color = Color(0.22, 0.24, 0.28, 1.0)
	cvbox.add_child(cdiv)

	var ctext: Label = Label.new()
	ctext.text = "W / A / S / D  —  Moverse\nShift  —  Correr (genera ruido)\nCtrl / C  —  Agacharse (ducto de ventilación)\nESPACIO  —  Interactuar / Esconderse / Cámaras\nClic Izquierdo / F  —  Atacar con cuchillo o machete\nClic Derecho  —  Linterna\nI  —  Lista de objetos   |   N  —  Notas\nP  —  Pausa   |   F11 / Alt+Enter  —  Pantalla completa\nEsc / Tab  —  Cerrar interfaz"
	ctext.add_theme_font_size_override("font_size", 14)
	ctext.add_theme_color_override("font_color", Color(0.76, 0.78, 0.81, 1.0))
	cvbox.add_child(ctext)

	var cclose: Button = _make_menu_button("CERRAR", false)
	cclose.custom_minimum_size = Vector2(180.0, 40.0)
	cclose.alignment = HORIZONTAL_ALIGNMENT_CENTER
	cclose.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cclose.pressed.connect(func() -> void:
		_controls_panel.visible = false
	)
	cvbox.add_child(cclose)
	_controls_panel.add_child(cvbox)
	layer.add_child(_controls_panel)

	# Fade overlay
	_fade_rect = ColorRect.new()
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade_rect)

func _make_macabre_font() -> SystemFont:
	var f: SystemFont = SystemFont.new()
	f.font_names = PackedStringArray(["Georgia", "Palatino Linotype", "Book Antiqua", "Times New Roman", "Serif"])
	f.font_weight = 700
	return f

func _make_menu_button(label_text: String, primary: bool) -> Button:
	var btn: Button = Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(276.0, 44.0)
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.add_theme_font_override("font", _make_macabre_font())
	btn.add_theme_font_size_override("font_size", 18 if primary else 15)
	btn.add_theme_color_override("font_color", Color(0.92, 0.92, 0.94, 1.0) if primary else Color(0.76, 0.78, 0.82, 1.0))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))
	btn.add_theme_color_override("font_pressed_color", Color(0.85, 0.25, 0.22, 1.0))
	var bg: Color = Color(0.08, 0.015, 0.018, 0.92) if primary else Color(0.035, 0.038, 0.045, 0.82)
	var border: Color = Color(0.68, 0.09, 0.09, 1.0) if primary else Color(0.24, 0.26, 0.3, 0.85)
	btn.add_theme_stylebox_override("normal", _make_btn_style(bg, border, 4 if primary else 2))
	btn.add_theme_stylebox_override("hover", _make_btn_style(Color(0.18, 0.025, 0.028, 0.96), Color(0.88, 0.14, 0.12, 1.0), 4))
	btn.add_theme_stylebox_override("pressed", _make_btn_style(Color(0.05, 0.01, 0.01, 0.98), Color(0.55, 0.08, 0.08, 1.0), 4))
	btn.add_theme_stylebox_override("focus", _make_btn_style(Color(0.14, 0.02, 0.024, 0.95), Color(0.82, 0.14, 0.12, 1.0), 4))
	return btn

func _make_btn_style(bg: Color, border: Color, left_w: int = 3) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_width_left = left_w
	s.border_width_top = 1
	s.border_width_right = 1
	s.border_width_bottom = 1
	s.border_color = border
	s.corner_radius_top_left = 0
	s.corner_radius_top_right = 0
	s.corner_radius_bottom_left = 0
	s.corner_radius_bottom_right = 0
	s.content_margin_left = 20.0
	s.content_margin_right = 18.0
	s.content_margin_top = 8.0
	s.content_margin_bottom = 8.0
	return s

func _on_play_pressed() -> void:
	_transition_to(INTRO_SCENE_PATH)

func _on_controls_pressed() -> void:
	if _controls_panel != null:
		_controls_panel.visible = not _controls_panel.visible

func _on_fullscreen_toggled(toggled_on: bool) -> void:
	if _syncing_fs_toggle:
		return
	if GameManager.is_fullscreen() != toggled_on:
		var now_full: bool = GameManager.toggle_fullscreen()
		if _fs_toggle != null and _fs_toggle.button_pressed != now_full:
			_syncing_fs_toggle = true
			_fs_toggle.button_pressed = now_full
			_syncing_fs_toggle = false

func _on_fullscreen_changed(is_full: bool) -> void:
	if _fs_toggle != null and _fs_toggle.button_pressed != is_full:
		_syncing_fs_toggle = true
		_fs_toggle.button_pressed = is_full
		_syncing_fs_toggle = false

func _on_quit_pressed() -> void:
	get_tree().quit()

func _transition_to(scene_path: String) -> void:
	if _transitioning:
		return
	_transitioning = true
	var tw: Tween = create_tween()
	tw.tween_property(_fade_rect, "color:a", 1.0, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if _drone_player != null:
		tw.parallel().tween_property(_drone_player, "volume_db", -38.0, 0.65)
	tw.tween_callback(func() -> void:
		get_tree().change_scene_to_file(scene_path)
	)

# ---------------------------------------------------------------------------
# Procedural Sinister Ambient Drone
# ---------------------------------------------------------------------------

func _setup_ambient_audio() -> void:
	_drone_player = AudioStreamPlayer.new()
	_drone_player.volume_db = -10.0
	var sr: int = 22050
	var duration: float = 4.0
	var total: int = int(sr * duration)
	var data: PackedByteArray = PackedByteArray()
	data.resize(total * 2)
	for i: int in range(total):
		var t: float = float(i) / float(sr)
		var swell: float = 0.65 + 0.35 * sin(TAU * t / duration)
		var sub: float = sin(TAU * 42.0 * t) * 0.38
		var dissonant: float = sin(TAU * 45.5 * t) * 0.24
		var hum: float = sin(TAU * 120.0 * t) * 0.06
		var s: float = clampf((sub + dissonant + hum) * swell, -1.0, 1.0)
		data.encode_s16(i * 2, int(s * 32767.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = total
	wav.data = data
	_drone_player.stream = wav
	add_child(_drone_player)
	_drone_player.play()

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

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
	cm.radial_segments = 10
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi
