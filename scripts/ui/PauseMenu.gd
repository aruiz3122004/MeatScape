class_name PauseMenu
extends CanvasLayer
## Dark obsidian-steel pause menu toggled with [P].

const MAIN_MENU_PATH: String = "res://scenes/ui/MainMenu.tscn"
const CONTROLS_MENU_SCRIPT: GDScript = preload("res://scripts/ui/ControlsMenu.gd")

var _overlay: Control = null
var _controls_panel: PanelContainer = null
var _pause_card: PanelContainer = null
var _btn_fullscreen: Button = null
var _is_paused: bool = false

func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	GameManager.fullscreen_changed.connect(_on_fullscreen_changed)

func _unhandled_input(event: InputEvent) -> void:
	if _controls_panel != null and _controls_panel.visible:
		if bool(_controls_panel.call("is_capturing")):
			return
		if event.is_action_pressed("exit_ui") or event.is_action_pressed("pause_game"):
			_controls_panel.call("close_panel")
			var vp_c: Viewport = get_viewport()
			if vp_c != null:
				vp_c.set_input_as_handled()
		return
	if not event.is_action_pressed("pause_game"):
		return
	var st: GameManager.GameState = GameManager.current_state
	if st == GameManager.GameState.CAUGHT or st == GameManager.GameState.ESCAPED:
		return
	_toggle_pause()
	var vp: Viewport = get_viewport()
	if vp != null:
		vp.set_input_as_handled()

func _toggle_pause() -> void:
	_is_paused = not _is_paused
	get_tree().paused = _is_paused
	if _controls_panel != null and _controls_panel.visible:
		_controls_panel.call("close_panel")
	if _pause_card != null:
		_pause_card.visible = true
	if _overlay != null:
		_overlay.visible = _is_paused
	if _btn_fullscreen != null:
		_btn_fullscreen.text = _get_fullscreen_text()
	if DisplayServer.get_name() != "headless":
		if _is_paused:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			var player: Node = get_parent()
			var inv_open: bool = false
			var notes_open: bool = false
			if player != null:
				var inv: Node = player.get("inventory_overlay")
				var notes: Node = player.get("notes_overlay")
				inv_open = inv is CanvasItem and (inv as CanvasItem).visible
				notes_open = notes is CanvasItem and (notes as CanvasItem).visible
			if inv_open or notes_open:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			else:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _on_resume_pressed() -> void:
	if _is_paused:
		_toggle_pause()

func _on_restart_pressed() -> void:
	_is_paused = false
	get_tree().paused = false
	GameManager.reset_for_new_game()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	get_tree().reload_current_scene()

func _on_menu_pressed() -> void:
	_is_paused = false
	get_tree().paused = false
	GameManager.reset_for_new_game()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(MAIN_MENU_PATH)

func _build_ui() -> void:
	_overlay = Control.new()
	_overlay.name = "PauseOverlay"
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.visible = false
	add_child(_overlay)

	var backdrop: ColorRect = ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.01, 0.012, 0.016, 0.78)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.add_child(backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(360.0, 0.0)
	_pause_card = panel
	var pstyle: StyleBoxFlat = StyleBoxFlat.new()
	pstyle.bg_color = Color(0.035, 0.038, 0.045, 0.97)
	pstyle.border_width_left = 1
	pstyle.border_width_top = 3
	pstyle.border_width_right = 1
	pstyle.border_width_bottom = 1
	pstyle.border_color = Color(0.54, 0.07, 0.07, 0.96)
	pstyle.content_margin_left = 34.0
	pstyle.content_margin_right = 34.0
	pstyle.content_margin_top = 28.0
	pstyle.content_margin_bottom = 28.0
	pstyle.shadow_color = Color(0.0, 0.0, 0.0, 0.82)
	pstyle.shadow_size = 24
	panel.add_theme_stylebox_override("panel", pstyle)
	center.add_child(panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)

	var macabre_font: SystemFont = SystemFont.new()
	macabre_font.font_names = PackedStringArray(["Georgia", "Palatino Linotype", "Book Antiqua", "Times New Roman", "Serif"])
	macabre_font.font_weight = 700

	var title: Label = Label.new()
	title.text = "PAUSA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", macabre_font)
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color(0.9, 0.91, 0.93, 1.0))
	vbox.add_child(title)

	var div: ColorRect = ColorRect.new()
	div.custom_minimum_size = Vector2(0.0, 1.0)
	div.color = Color(0.52, 0.08, 0.08, 0.9)
	vbox.add_child(div)

	var btn_resume: Button = _make_btn("REANUDAR (P)", macabre_font, true)
	btn_resume.pressed.connect(_on_resume_pressed)
	vbox.add_child(btn_resume)

	var btn_controls: Button = _make_btn("CONTROLES / MANDO", macabre_font, false)
	btn_controls.pressed.connect(_on_controls_pressed)
	vbox.add_child(btn_controls)

	_btn_fullscreen = _make_btn(_get_fullscreen_text(), macabre_font, false)
	_btn_fullscreen.pressed.connect(_on_fullscreen_pressed)
	vbox.add_child(_btn_fullscreen)

	var btn_restart: Button = _make_btn("REINICIAR", macabre_font, false)
	btn_restart.pressed.connect(_on_restart_pressed)
	vbox.add_child(btn_restart)

	var btn_menu: Button = _make_btn("MENÚ PRINCIPAL", macabre_font, false)
	btn_menu.pressed.connect(_on_menu_pressed)
	vbox.add_child(btn_menu)

	_controls_panel = CONTROLS_MENU_SCRIPT.new() as PanelContainer
	_controls_panel.name = "ControlsMenu"
	_controls_panel.connect("closed", func() -> void:
		if _pause_card != null:
			_pause_card.visible = true
	)
	_overlay.add_child(_controls_panel)

func _on_controls_pressed() -> void:
	if _pause_card != null:
		_pause_card.visible = false
	if _controls_panel != null:
		_controls_panel.call("open_panel")

func _on_fullscreen_pressed() -> void:
	var full: bool = GameManager.toggle_fullscreen()
	if _btn_fullscreen != null:
		if Engine.has_method("is_embedded_in_editor") and bool(Engine.call("is_embedded_in_editor")):
			_btn_fullscreen.text = "PANTALLA COMPLETA (REINICIA F5)"
		else:
			_btn_fullscreen.text = "PANTALLA COMPLETA: SÍ" if full else "PANTALLA COMPLETA: NO"

func _get_fullscreen_text() -> String:
	return "PANTALLA COMPLETA: SÍ" if GameManager.is_fullscreen() else "PANTALLA COMPLETA: NO"

func _on_fullscreen_changed(_is_full: bool) -> void:
	if _btn_fullscreen != null:
		_btn_fullscreen.text = _get_fullscreen_text()

func _make_btn(txt: String, font_res: Font, primary: bool) -> Button:
	var btn: Button = Button.new()
	btn.text = txt
	btn.custom_minimum_size = Vector2(260.0, 44.0)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.add_theme_font_override("font", font_res)
	btn.add_theme_font_size_override("font_size", 17 if primary else 14)
	btn.add_theme_color_override("font_color", Color(0.93, 0.93, 0.95, 1.0) if primary else Color(0.76, 0.78, 0.82, 1.0))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))
	btn.add_theme_color_override("font_pressed_color", Color(0.86, 0.25, 0.22, 1.0))
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = Color(0.11, 0.018, 0.02, 0.96) if primary else Color(0.04, 0.042, 0.05, 0.92)
	s.border_width_left = 3
	s.border_width_top = 1
	s.border_width_right = 1
	s.border_width_bottom = 1
	s.border_color = Color(0.68, 0.09, 0.09, 1.0) if primary else Color(0.24, 0.26, 0.3, 0.88)
	s.content_margin_left = 20.0
	s.content_margin_right = 20.0
	s.content_margin_top = 8.0
	s.content_margin_bottom = 8.0
	btn.add_theme_stylebox_override("normal", s)
	var h: StyleBoxFlat = s.duplicate() as StyleBoxFlat
	h.bg_color = Color(0.2, 0.03, 0.032, 0.98)
	h.border_color = Color(0.88, 0.14, 0.12, 1.0)
	btn.add_theme_stylebox_override("hover", h)
	var p: StyleBoxFlat = s.duplicate() as StyleBoxFlat
	p.bg_color = Color(0.06, 0.01, 0.012, 0.98)
	p.border_color = Color(0.55, 0.08, 0.08, 1.0)
	btn.add_theme_stylebox_override("pressed", p)
	return btn
