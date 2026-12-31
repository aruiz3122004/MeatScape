class_name GameEndScreen
extends CanvasLayer
## End-of-game overlay: jumpscare flash + Game Over panel when caught,
## and Victory panel when the player escapes through the Front Door.

const ROLE_FLAVOR: Dictionary = {
	"Padre": "Ronald te encontró antes de que pudieras salir de su casa.",
	"Madre": "Madre te acorraló entre las paredes de la carnicería.",
	"Hijo": "Hijo te atrapó mientras registrabas los pasillos.",
	"Hija": "Hija te descubrió antes de que llegaras a la puerta.",
	"Perro Bravo": "Te mató el perro, jaja...",
	"Cadáver Revivido": "Uno de los desaparecidos te arrastró a la oscuridad.",
}

var _overlay: Control = null
var _backdrop: ColorRect = null
var _flash: ColorRect = null
var _panel: PanelContainer = null
var _title_label: Label = null
var _subtitle_label: Label = null
var _detail_label: Label = null
var _stats_label: Label = null
var _action_button: Button = null
var _menu_button: Button = null
var _tween: Tween = null
var _ending_kind: String = ""

func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	GameManager.state_changed.connect(_on_state_changed)
	_on_state_changed(GameManager.current_state)

func _exit_tree() -> void:
	_kill_tween()

func _build_ui() -> void:
	_overlay = Control.new()
	_overlay.name = "Overlay"
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.visible = false
	add_child(_overlay)

	_backdrop = ColorRect.new()
	_backdrop.name = "Backdrop"
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.012, 0.008, 0.008, 0.88)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.add_child(_backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.name = "Center"
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(center)

	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.custom_minimum_size = Vector2(600.0, 0.0)
	_panel.add_theme_stylebox_override("panel", _make_panel_style())
	center.add_child(_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.name = "VBox"
	vbox.add_theme_constant_override("separation", 14)
	_panel.add_child(vbox)

	var macabre_font: SystemFont = SystemFont.new()
	macabre_font.font_names = PackedStringArray(["Georgia", "Palatino Linotype", "Book Antiqua", "Times New Roman", "Serif"])
	macabre_font.font_weight = 700

	_title_label = Label.new()
	_title_label.name = "TitleLabel"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_override("font", macabre_font)
	_title_label.add_theme_font_size_override("font_size", 46)
	_title_label.add_theme_color_override("font_color", Color(0.96, 0.3, 0.24, 1.0))
	_title_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	_title_label.add_theme_constant_override("outline_size", 6)
	vbox.add_child(_title_label)

	_subtitle_label = Label.new()
	_subtitle_label.name = "SubtitleLabel"
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle_label.custom_minimum_size = Vector2(520.0, 0.0)
	_subtitle_label.add_theme_font_size_override("font_size", 21)
	_subtitle_label.add_theme_color_override("font_color", Color(0.94, 0.9, 0.82, 1.0))
	vbox.add_child(_subtitle_label)

	_detail_label = Label.new()
	_detail_label.name = "DetailLabel"
	_detail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_label.custom_minimum_size = Vector2(520.0, 0.0)
	_detail_label.add_theme_font_size_override("font_size", 17)
	_detail_label.add_theme_color_override("font_color", Color(0.74, 0.68, 0.6, 1.0))
	vbox.add_child(_detail_label)

	_stats_label = Label.new()
	_stats_label.name = "StatsLabel"
	_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats_label.add_theme_font_size_override("font_size", 15)
	_stats_label.add_theme_color_override("font_color", Color(0.62, 0.58, 0.52, 1.0))
	vbox.add_child(_stats_label)

	var spacer: Control = Control.new()
	spacer.custom_minimum_size = Vector2(0.0, 8.0)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(spacer)

	_action_button = Button.new()
	_action_button.name = "ActionButton"
	_action_button.text = "REINTENTAR"
	_action_button.custom_minimum_size = Vector2(260.0, 50.0)
	_action_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_action_button.add_theme_font_override("font", macabre_font)
	_action_button.add_theme_font_size_override("font_size", 19)
	_action_button.add_theme_color_override("font_color", Color(0.97, 0.92, 0.82, 1.0))
	_action_button.add_theme_color_override("font_hover_color", Color(1.0, 0.97, 0.9, 1.0))
	_action_button.add_theme_color_override("font_pressed_color", Color(1.0, 0.85, 0.7, 1.0))
	_action_button.add_theme_color_override("font_focus_color", Color(1.0, 0.97, 0.9, 1.0))
	_action_button.add_theme_stylebox_override("normal", _make_button_style(Color(0.2, 0.07, 0.06, 0.95), Color(0.55, 0.24, 0.2, 0.95)))
	_action_button.add_theme_stylebox_override("normal", _make_button_style(Color(0.11, 0.018, 0.02, 0.96), Color(0.68, 0.09, 0.09, 1.0)))
	_action_button.add_theme_stylebox_override("hover", _make_button_style(Color(0.2, 0.03, 0.032, 0.98), Color(0.88, 0.14, 0.12, 1.0)))
	_action_button.add_theme_stylebox_override("pressed", _make_button_style(Color(0.06, 0.01, 0.012, 0.98), Color(0.54, 0.08, 0.08, 1.0)))
	_action_button.add_theme_stylebox_override("focus", _make_button_style(Color(0.18, 0.025, 0.028, 0.98), Color(0.85, 0.15, 0.14, 1.0)))
	_action_button.pressed.connect(_on_action_pressed)
	vbox.add_child(_action_button)

	_menu_button = Button.new()
	_menu_button.name = "MenuButton"
	_menu_button.text = "MENÚ PRINCIPAL"
	_menu_button.custom_minimum_size = Vector2(260.0, 40.0)
	_menu_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_menu_button.add_theme_font_override("font", macabre_font)
	_menu_button.add_theme_font_size_override("font_size", 14)
	_menu_button.add_theme_color_override("font_color", Color(0.76, 0.78, 0.82, 1.0))
	_menu_button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))
	_menu_button.add_theme_stylebox_override("normal", _make_button_style(Color(0.04, 0.042, 0.05, 0.92), Color(0.24, 0.26, 0.3, 0.85)))
	_menu_button.add_theme_stylebox_override("hover", _make_button_style(Color(0.1, 0.04, 0.045, 0.96), Color(0.58, 0.12, 0.12, 0.95)))
	_menu_button.add_theme_stylebox_override("pressed", _make_button_style(Color(0.03, 0.032, 0.038, 0.98), Color(0.4, 0.1, 0.1, 0.95)))
	_menu_button.pressed.connect(_on_menu_pressed)
	vbox.add_child(_menu_button)

	var quit_button: Button = Button.new()
	quit_button.name = "QuitButton"
	quit_button.text = "SALIR"
	quit_button.custom_minimum_size = Vector2(260.0, 40.0)
	quit_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	quit_button.add_theme_font_override("font", macabre_font)
	quit_button.add_theme_font_size_override("font_size", 14)
	quit_button.add_theme_color_override("font_color", Color(0.76, 0.78, 0.82, 1.0))
	quit_button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))
	quit_button.add_theme_stylebox_override("normal", _make_button_style(Color(0.04, 0.042, 0.05, 0.92), Color(0.24, 0.26, 0.3, 0.85)))
	quit_button.add_theme_stylebox_override("hover", _make_button_style(Color(0.1, 0.04, 0.045, 0.96), Color(0.58, 0.12, 0.12, 0.95)))
	quit_button.add_theme_stylebox_override("pressed", _make_button_style(Color(0.03, 0.032, 0.038, 0.98), Color(0.4, 0.1, 0.1, 0.95)))
	quit_button.pressed.connect(func() -> void:
		get_tree().quit()
	)
	vbox.add_child(quit_button)

	_flash = ColorRect.new()
	_flash.name = "JumpscareFlash"
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.color = Color(0.6, 0.03, 0.02, 0.0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.visible = false
	_overlay.add_child(_flash)

	_panel.visible = false
	_backdrop.visible = false

func _make_panel_style() -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.033, 0.04, 0.97)
	style.border_width_left = 1
	style.border_width_top = 3
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = Color(0.54, 0.07, 0.07, 0.95)
	style.corner_radius_top_left = 0
	style.corner_radius_top_right = 0
	style.corner_radius_bottom_left = 0
	style.corner_radius_bottom_right = 0
	style.content_margin_left = 38.0
	style.content_margin_right = 38.0
	style.content_margin_top = 32.0
	style.content_margin_bottom = 32.0
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.78)
	style.shadow_size = 24
	return style

func _make_button_style(bg: Color, border: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = bg
	style.border_width_left = 3
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = border
	style.corner_radius_top_left = 0
	style.corner_radius_top_right = 0
	style.corner_radius_bottom_left = 0
	style.corner_radius_bottom_right = 0
	style.content_margin_left = 20.0
	style.content_margin_right = 20.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 10.0
	return style

func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null

func _on_state_changed(new_state: GameManager.GameState) -> void:
	match new_state:
		GameManager.GameState.CAUGHT:
			_play_caught()
		GameManager.GameState.ESCAPED:
			_play_victory()
		_:
			_hide_all()

func _hide_all() -> void:
	_kill_tween()
	_ending_kind = ""
	if _overlay != null:
		_overlay.visible = false
		_panel.visible = false
		_backdrop.visible = false
		_flash.visible = false

func _play_caught() -> void:
	_kill_tween()
	_ending_kind = "caught"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var caught_name: String = GameManager.caught_by
	if caught_name.is_empty():
		caught_name = "La familia"
	_title_label.text = "¡TE ATRAPARON!"
	_title_label.add_theme_color_override("font_color", Color(0.96, 0.3, 0.24, 1.0))
	_subtitle_label.text = caught_name + " te atrapó antes de que pudieras escapar."
	_detail_label.text = str(ROLE_FLAVOR.get(caught_name, "La familia de la carnicería te encontró."))
	_detail_label.visible = true
	_stats_label.visible = false
	_action_button.text = "REINTENTAR"
	_overlay.visible = true
	_backdrop.visible = false
	_panel.visible = false
	_panel.modulate.a = 0.0
	_flash.visible = true
	_flash.color = Color(0.62, 0.04, 0.02, 0.94)
	_tween = create_tween()
	_tween.tween_property(_flash, "color:a", 0.0, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_callback(_reveal_caught_panel)

func _reveal_caught_panel() -> void:
	_flash.visible = false
	_backdrop.visible = true
	_backdrop.color = Color(0.02, 0.004, 0.004, 0.0)
	_panel.visible = true
	_tween = create_tween()
	_tween.tween_property(_backdrop, "color:a", 0.88, 0.35)
	_tween.parallel().tween_property(_panel, "modulate:a", 1.0, 0.35)
	_tween.tween_callback(_focus_action_button)

func _play_victory() -> void:
	_kill_tween()
	_ending_kind = "victory"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var elapsed: float = fposmod(GameManager.minutes_in_day - 1320.0, 1440.0)
	var elapsed_minutes: int = int(elapsed)
	_title_label.text = "Continuará..."
	_title_label.add_theme_color_override("font_color", Color(0.88, 0.16, 0.14, 1.0))
	_subtitle_label.text = "La historia de la familia y el libro aún no ha terminado..."
	_detail_label.visible = false
	_stats_label.visible = false
	_action_button.text = "VOLVER A JUGAR"
	_overlay.visible = true
	_flash.visible = false
	_backdrop.visible = true
	_backdrop.color = Color(0.015, 0.02, 0.026, 0.0)
	_panel.visible = true
	_panel.modulate.a = 0.0
	_tween = create_tween()
	_tween.tween_property(_backdrop, "color:a", 0.84, 0.5)
	_tween.parallel().tween_property(_panel, "modulate:a", 1.0, 0.45).set_delay(0.15)
	_tween.tween_callback(_focus_action_button)

func _focus_action_button() -> void:
	if _action_button != null and _action_button.visible:
		_action_button.grab_focus()

func _on_action_pressed() -> void:
	if _ending_kind.is_empty():
		return
	_ending_kind = ""
	_kill_tween()
	GameManager.reset_for_new_game()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var err: Error = get_tree().reload_current_scene()
	if err != OK:
		push_warning("GameEndScreen: no se pudo recargar la escena actual (%d)" % err)

func _on_menu_pressed() -> void:
	if _ending_kind.is_empty():
		return
	_ending_kind = ""
	_kill_tween()
	GameManager.reset_for_new_game()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://scenes/ui/MainMenu.tscn")
