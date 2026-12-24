class_name ControlsMenu
extends PanelContainer
## Reusable obsidian-steel controls & button remapping panel.
## Supports both Keyboard/Mouse and PlayStation/Gamepad bindings, saved via GameManager.

signal closed()

var _rows_vbox: VBoxContainer = null
var _status_label: Label = null
var _waiting_action: String = ""
var _waiting_joypad: bool = false
var _waiting_button: Button = null
var _binding_buttons: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	GameManager.controls_changed.connect(_refresh_all_buttons)

func open_panel() -> void:
	_cancel_capture()
	_refresh_all_buttons()
	visible = true

func close_panel() -> void:
	_cancel_capture()
	visible = false
	closed.emit()

func is_capturing() -> bool:
	return not _waiting_action.is_empty()

func _input(event: InputEvent) -> void:
	if not visible or _waiting_action.is_empty():
		return
	if event is InputEventMouseMotion:
		return
	if event is InputEventKey:
		var k: InputEventKey = event as InputEventKey
		if not k.pressed or k.echo:
			return
		var code: Key = k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode
		if code == KEY_ESCAPE:
			_cancel_capture()
			get_viewport().set_input_as_handled()
			return
		if _waiting_joypad:
			return
		var new_k: InputEventKey = InputEventKey.new()
		new_k.physical_keycode = code
		_commit_binding(new_k)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if not mb.pressed:
			return
		if _waiting_joypad:
			return
		var new_mb: InputEventMouseButton = InputEventMouseButton.new()
		new_mb.button_index = mb.button_index
		_commit_binding(new_mb)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadButton:
		var jb: InputEventJoypadButton = event as InputEventJoypadButton
		if not jb.pressed:
			return
		if not _waiting_joypad:
			return
		var new_jb: InputEventJoypadButton = InputEventJoypadButton.new()
		new_jb.button_index = jb.button_index
		_commit_binding(new_jb)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadMotion:
		var jm: InputEventJoypadMotion = event as InputEventJoypadMotion
		if absf(jm.axis_value) < 0.7:
			return
		if not _waiting_joypad:
			return
		var new_jm: InputEventJoypadMotion = InputEventJoypadMotion.new()
		new_jm.axis = jm.axis
		new_jm.axis_value = 1.0 if jm.axis_value >= 0.0 else -1.0
		_commit_binding(new_jm)
		get_viewport().set_input_as_handled()
		return

func _commit_binding(ev: InputEvent) -> void:
	var act: String = _waiting_action
	var is_joy: bool = _waiting_joypad
	_waiting_action = ""
	_waiting_button = null
	GameManager.rebind_action(act, ev, is_joy)
	if _status_label != null:
		_status_label.text = "Asignado: " + GameManager.format_input_event(ev)
	_refresh_all_buttons()

func _cancel_capture() -> void:
	_waiting_action = ""
	_waiting_button = null
	if _status_label != null:
		_status_label.text = "Pulsa cualquier botón para reasignar. Mando PS: Stick Der = cámara."
	_refresh_all_buttons()

func _start_capture(action_name: String, is_joypad: bool, btn: Button) -> void:
	_cancel_capture()
	_waiting_action = action_name
	_waiting_joypad = is_joypad
	_waiting_button = btn
	btn.text = "Pulsa..."
	if _status_label != null:
		_status_label.text = "Esperando entrada de %s (Esc cancela)..." % ("Mando PS / Gamepad" if is_joypad else "Teclado / Ratón")

func _refresh_all_buttons() -> void:
	for key: Variant in _binding_buttons.keys():
		var info: Dictionary = _binding_buttons[key] as Dictionary
		var btn: Button = info["btn"] as Button
		var act: String = str(info["action"])
		var is_joy: bool = bool(info["joy"])
		if is_instance_valid(btn):
			btn.text = GameManager.get_action_binding_text(act, is_joy)

func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -330.0
	offset_top = -270.0
	offset_right = 330.0
	offset_bottom = 270.0
	visible = false

	var pstyle: StyleBoxFlat = StyleBoxFlat.new()
	pstyle.bg_color = Color(0.035, 0.038, 0.045, 0.98)
	pstyle.border_width_left = 1
	pstyle.border_width_top = 3
	pstyle.border_width_right = 1
	pstyle.border_width_bottom = 1
	pstyle.border_color = Color(0.54, 0.07, 0.07, 0.96)
	pstyle.content_margin_left = 26.0
	pstyle.content_margin_right = 26.0
	pstyle.content_margin_top = 20.0
	pstyle.content_margin_bottom = 18.0
	pstyle.shadow_color = Color(0.0, 0.0, 0.0, 0.85)
	pstyle.shadow_size = 24
	add_theme_stylebox_override("panel", pstyle)

	var main_vbox: VBoxContainer = VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 10)
	add_child(main_vbox)

	var title_bar: HBoxContainer = HBoxContainer.new()
	title_bar.add_theme_constant_override("separation", 8)

	var title_spacer: Control = Control.new()
	title_spacer.custom_minimum_size = Vector2(32.0, 32.0)
	title_bar.add_child(title_spacer)

	var title: Label = Label.new()
	title.text = "CONTROLES Y REMAPEO"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(0.92, 0.92, 0.95, 1.0))
	title_bar.add_child(title)

	var close_x_btn: Button = Button.new()
	close_x_btn.text = "✕"
	close_x_btn.custom_minimum_size = Vector2(32.0, 32.0)
	close_x_btn.focus_mode = Control.FOCUS_NONE
	close_x_btn.add_theme_font_size_override("font_size", 18)
	close_x_btn.add_theme_color_override("font_color", Color(0.86, 0.86, 0.9, 1.0))
	close_x_btn.add_theme_color_override("font_hover_color", Color(1.0, 0.28, 0.24, 1.0))
	var x_norm: StyleBoxFlat = StyleBoxFlat.new()
	x_norm.bg_color = Color(0.08, 0.02, 0.02, 0.92)
	x_norm.border_width_left = 1
	x_norm.border_width_top = 1
	x_norm.border_width_right = 1
	x_norm.border_width_bottom = 1
	x_norm.border_color = Color(0.58, 0.1, 0.1, 0.92)
	close_x_btn.add_theme_stylebox_override("normal", x_norm)
	var x_hover: StyleBoxFlat = x_norm.duplicate() as StyleBoxFlat
	x_hover.bg_color = Color(0.24, 0.035, 0.035, 0.98)
	x_hover.border_color = Color(0.92, 0.16, 0.14, 1.0)
	close_x_btn.add_theme_stylebox_override("hover", x_hover)
	close_x_btn.add_theme_stylebox_override("pressed", x_hover)
	close_x_btn.pressed.connect(close_panel)
	title_bar.add_child(close_x_btn)

	main_vbox.add_child(title_bar)

	var div: ColorRect = ColorRect.new()
	div.custom_minimum_size = Vector2(0.0, 1.0)
	div.color = Color(0.52, 0.08, 0.08, 0.9)
	main_vbox.add_child(div)

	# Column headers
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	header.add_child(_make_col_header("ACCIÓN", 200.0, HORIZONTAL_ALIGNMENT_LEFT))
	header.add_child(_make_col_header("TECLADO / RATÓN", 180.0, HORIZONTAL_ALIGNMENT_CENTER))
	header.add_child(_make_col_header("MANDO (PS / GAMEPAD)", 190.0, HORIZONTAL_ALIGNMENT_CENTER))
	main_vbox.add_child(header)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main_vbox.add_child(scroll)

	_rows_vbox = VBoxContainer.new()
	_rows_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows_vbox.add_theme_constant_override("separation", 6)
	scroll.add_child(_rows_vbox)

	for entry: Dictionary in GameManager.get_remappable_actions():
		var act: String = str(entry["action"])
		var label_txt: String = str(entry["label"])
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)

		var lbl: Label = Label.new()
		lbl.text = label_txt
		lbl.custom_minimum_size = Vector2(200.0, 30.0)
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", Color(0.84, 0.85, 0.88, 1.0))
		row.add_child(lbl)

		var kb_btn: Button = _make_bind_btn(180.0)
		kb_btn.pressed.connect(_start_capture.bind(act, false, kb_btn))
		row.add_child(kb_btn)
		_binding_buttons[act + "_kb"] = { "btn": kb_btn, "action": act, "joy": false }

		var joy_btn: Button = _make_bind_btn(190.0)
		joy_btn.pressed.connect(_start_capture.bind(act, true, joy_btn))
		row.add_child(joy_btn)
		_binding_buttons[act + "_joy"] = { "btn": joy_btn, "action": act, "joy": true }

		_rows_vbox.add_child(row)

	_status_label = Label.new()
	_status_label.text = "Pulsa cualquier botón para reasignar. Mando PS: Stick Der = cámara."
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_size_override("font_size", 12)
	_status_label.add_theme_color_override("font_color", Color(0.72, 0.66, 0.56, 0.95))
	main_vbox.add_child(_status_label)

	var footer: HBoxContainer = HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 14)

	var reset_btn: Button = _make_footer_btn("RESTAURAR POR DEFECTO", false)
	reset_btn.custom_minimum_size = Vector2(220.0, 36.0)
	reset_btn.pressed.connect(func() -> void:
		_cancel_capture()
		GameManager.reset_controls_to_default()
		if _status_label != null:
			_status_label.text = "Controles restaurados por defecto."
	)
	footer.add_child(reset_btn)

	main_vbox.add_child(footer)
	_refresh_all_buttons()

func _make_col_header(txt: String, min_w: float, align: HorizontalAlignment) -> Label:
	var l: Label = Label.new()
	l.text = txt
	l.custom_minimum_size = Vector2(min_w, 22.0)
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", Color(0.68, 0.34, 0.32, 0.95))
	return l

func _make_bind_btn(min_w: float) -> Button:
	var b: Button = Button.new()
	b.custom_minimum_size = Vector2(min_w, 30.0)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_color_override("font_color", Color(0.92, 0.93, 0.95, 1.0))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.9, 0.85, 1.0))
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = Color(0.06, 0.065, 0.078, 0.95)
	s.border_width_left = 1
	s.border_width_top = 1
	s.border_width_right = 1
	s.border_width_bottom = 1
	s.border_color = Color(0.28, 0.3, 0.36, 0.95)
	s.content_margin_left = 8.0
	s.content_margin_right = 8.0
	b.add_theme_stylebox_override("normal", s)
	var h: StyleBoxFlat = s.duplicate() as StyleBoxFlat
	h.bg_color = Color(0.18, 0.03, 0.032, 0.98)
	h.border_color = Color(0.84, 0.16, 0.14, 1.0)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", h)
	return b

func _make_footer_btn(txt: String, primary: bool) -> Button:
	var b: Button = Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(180.0, 36.0)
	b.add_theme_font_size_override("font_size", 13)
	b.add_theme_color_override("font_color", Color(0.94, 0.94, 0.96, 1.0))
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = Color(0.11, 0.018, 0.02, 0.96) if primary else Color(0.05, 0.052, 0.062, 0.94)
	s.border_width_left = 3
	s.border_width_top = 1
	s.border_width_right = 1
	s.border_width_bottom = 1
	s.border_color = Color(0.68, 0.09, 0.09, 1.0) if primary else Color(0.28, 0.3, 0.36, 0.9)
	b.add_theme_stylebox_override("normal", s)
	var h: StyleBoxFlat = s.duplicate() as StyleBoxFlat
	h.bg_color = Color(0.2, 0.03, 0.032, 0.98)
	h.border_color = Color(0.88, 0.14, 0.12, 1.0)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", h)
	return b
