extends CharacterBody3D

const PAUSE_MENU_SCRIPT: GDScript = preload("res://scripts/ui/PauseMenu.gd")

@export var walk_speed: float = 3.2
@export var sprint_speed: float = 5.4
@export var crouch_speed: float = 1.7
@export var gravity: float = 16.0
@export var mouse_sensitivity: float = 0.0022
@export var standing_height: float = 1.75
@export var crouch_height: float = 0.85
@export var standing_eye_y: float = 1.56
@export var crouch_eye_y: float = 0.70
@export var crouch_lerp_speed: float = 10.0

@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var stand_check_ray: RayCast3D = $StandCheckRay
@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var flashlight: SpotLight3D = $Head/Flashlight
@onready var interact_ray: RayCast3D = $Head/InteractRay

@onready var hud: CanvasLayer = $HUD
@onready var crosshair: ColorRect = $HUD/Crosshair
@onready var prompt_label: Label = $HUD/PromptLabel
@onready var clock_label: Label = $HUD/TopLeftPanel/VBox/ClockLabel
@onready var alert_label: Label = $HUD/TopLeftPanel/VBox/AlertLabel
@onready var stance_label: Label = $HUD/BottomLeftPanel/StanceLabel
@onready var message_label: Label = $HUD/MessageLabel

var hints_label: Label = null
var monologue_label: Label = null
var inventory_overlay: PanelContainer = null
var inventory_text: RichTextLabel = null
var notes_overlay: PanelContainer = null
var notes_text: RichTextLabel = null

var _is_crouching: bool = false
var _current_height: float = 1.75
var _current_eye_y: float = 1.56
var _step_noise_timer: float = 0.0
var _bob_time: float = 0.0
var _message_timer: float = 0.0
var _monologue_timer: float = 0.0
var _active_interactable: Node = null
var _current_hiding_spot: Node = null
var _hiding_exit_pos: Vector3 = Vector3.ZERO
var _hiding_base_yaw: float = 0.0
var _hiding_type: String = "closet"
var _hiding_tween: Tween = null
var hiding_peek_overlay: Control = null
var _crate_peek_overlay: Control = null
var _hiding_transition: bool = false
var _peek_yaw: float = 0.0
var _peek_pitch: float = 0.0
var _transition_fade: ColorRect = null
var _hiding_hint_label: Label = null
var _bob_offset: float = 0.0
var _flashlight_base_energy: float = 3.2
var _last_applied_height: float = -1.0
var _last_applied_eye_y: float = -1.0

# Melee weapon viewmodel & attack state
var _weapon_pivot: Node3D = null
var _weapon_mesh_root: Node3D = null
var _equipped_weapon_kind: String = ""
var _attack_cooldown: float = 0.0
var _attack_anim_time: float = -1.0
var _attack_anim_dur: float = 0.36
var _attack_hit_applied: bool = false
var _weapon_hitstop: float = 0.0
var _attack_cam_kick_pitch: float = 0.0
var _attack_cam_kick_roll: float = 0.0
var _attack_cam_kick_z: float = 0.0
var _crosshair_hit_timer: float = 0.0
var _hit_confirm_flash: ColorRect = null
var _weapon_base_pos: Vector3 = Vector3(0.32, -0.26, -0.48)
var _weapon_base_rot: Vector3 = Vector3(-12.0, -18.0, 8.0)
var _attack_audio: AudioStreamPlayer = null
var _slash_stream: AudioStreamWAV = null
var _shovel_swing_stream: AudioStreamWAV = null
var _hit_flesh_stream: AudioStreamWAV = null
var _hit_blunt_stream: AudioStreamWAV = null
var _hit_wall_stream: AudioStreamWAV = null
var _hit_drose_stream: AudioStreamWAV = null
const BLOOD_DECAL_MAT: Material = preload("res://assets/materials/mat_blood_decal.tres")

# Image note viewer overlay (e.g. Attic Drosé sketch)
var _image_note_overlay: PanelContainer = null
var _image_note_title: Label = null
var _image_note_rect: TextureRect = null

# Father CCTV PiP mini-monitor widget
var _father_pip_panel: PanelContainer = null
var _father_pip_viewport: SubViewport = null
var _father_pip_camera: Camera3D = null
var _father_pip_rect: TextureRect = null
var _father_pip_label: Label = null
var _father_pip_target_cam: Node = null

# Hold-to-interact progress bar (e.g. 7s crowbar hold on boarded secret door)
var _hold_bar_bg: Control = null
var _hold_bar_fill: ColorRect = null
var _hold_elapsed: float = 0.0
var _hold_target: Node = null
var _hold_noise_timer: float = 0.0
const GAMEPAD_LOOK_SENSITIVITY: float = 2.4
const GAMEPAD_DEADZONE: float = 0.16

func _ready() -> void:
	add_to_group("player")
	floor_constant_speed = true
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(60.0)
	safe_margin = 0.02
	camera.near = 0.10
	camera.far = 60.0
	interact_ray.collision_mask = 3
	_flashlight_base_energy = flashlight.light_energy
	_current_height = standing_height
	_current_eye_y = standing_eye_y
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	_setup_notepad_overlays()
	_setup_transition_fade()
	_setup_weapon_viewmodel()
	_setup_combat_audio()
	_setup_father_pip_monitor()
	var pause_menu: CanvasLayer = PAUSE_MENU_SCRIPT.new() as CanvasLayer
	pause_menu.name = "PauseMenu"
	add_child(pause_menu)
	var chase_audio: Node = ChaseAudio.new()
	chase_audio.name = "ChaseAudio"
	add_child(chase_audio)
	if OS.is_debug_build():
		var dbg: CanvasLayer = DebugOverlay.new()
		dbg.name = "DebugOverlay"
		add_child(dbg)

	GameManager.time_updated.connect(_on_time_updated)
	GameManager.alert_level_changed.connect(_on_alert_level_changed)
	GameManager.inventory_changed.connect(_on_inventory_changed)
	GameManager.notes_changed.connect(_on_notes_changed)
	GameManager.status_message_requested.connect(_on_status_message_requested)
	GameManager.monologue_requested.connect(_on_monologue_requested)
	GameManager.state_changed.connect(_on_state_changed)
	GameManager.father_camera_changed.connect(_on_father_camera_changed)

	_on_time_updated(GameManager.current_hour, GameManager.current_minute, GameManager.is_night)
	_on_alert_level_changed(GameManager.alert_level)
	_on_inventory_changed(GameManager.inventory)
	_on_notes_changed(GameManager.get_collected_notes())
	_update_stance_label()
	prompt_label.text = ""
	message_label.text = ""
	message_label.visible = false
	# Show sprint hint right after starting gameplay
	get_tree().create_timer(0.85).timeout.connect(func() -> void:
		if GameManager.current_state == GameManager.GameState.PLAYING:
			GameManager.show_message("Pulsa \"Shift\" para correr", 4.5)
	)

func _setup_notepad_overlays() -> void:
	var old_top_left: Node = hud.get_node_or_null("TopLeftPanel")
	if old_top_left is CanvasItem:
		(old_top_left as CanvasItem).visible = false

	var old_bottom_left: Node = hud.get_node_or_null("BottomLeftPanel")
	if old_bottom_left is CanvasItem:
		(old_bottom_left as CanvasItem).visible = false

	var old_inv_panel: Node = hud.get_node_or_null("BottomRightPanel")
	if old_inv_panel is CanvasItem:
		(old_inv_panel as CanvasItem).visible = false

	# Minimal background-free corner hints (top-right, small muted text)
	hints_label = hud.get_node_or_null("HintsLabel") as Label
	if hints_label == null:
		hints_label = Label.new()
		hints_label.name = "HintsLabel"
		hints_label.anchor_left = 1.0
		hints_label.anchor_right = 1.0
		hints_label.anchor_top = 0.0
		hints_label.anchor_bottom = 0.0
		hints_label.offset_left = -290.0
		hints_label.offset_right = -14.0
		hints_label.offset_top = 12.0
		hints_label.offset_bottom = 30.0
		hints_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		hints_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hints_label.add_theme_font_size_override("font_size", 11)
		hints_label.add_theme_color_override("font_color", Color(0.82, 0.80, 0.76, 0.5))
		hints_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.7))
		hints_label.add_theme_constant_override("shadow_offset_x", 1)
		hints_label.add_theme_constant_override("shadow_offset_y", 1)
		hints_label.text = "[P] Pausa   [I] Inventario   [N] Notas"
		hud.add_child(hints_label)

	# Hold-to-interact progress bar (centered below PromptLabel)
	_hold_bar_bg = Control.new()
	_hold_bar_bg.name = "HoldInteractBar"
	_hold_bar_bg.anchor_left = 0.5
	_hold_bar_bg.anchor_right = 0.5
	_hold_bar_bg.anchor_top = 0.5
	_hold_bar_bg.anchor_bottom = 0.5
	_hold_bar_bg.offset_left = -120.0
	_hold_bar_bg.offset_right = 120.0
	_hold_bar_bg.offset_top = 66.0
	_hold_bar_bg.offset_bottom = 78.0
	_hold_bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hold_bar_bg.visible = false
	var hold_bg_rect: ColorRect = ColorRect.new()
	hold_bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	hold_bg_rect.color = Color(0.05, 0.05, 0.06, 0.85)
	hold_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hold_bar_bg.add_child(hold_bg_rect)
	_hold_bar_fill = ColorRect.new()
	_hold_bar_fill.anchor_left = 0.0
	_hold_bar_fill.anchor_top = 0.0
	_hold_bar_fill.anchor_bottom = 1.0
	_hold_bar_fill.anchor_right = 0.0
	_hold_bar_fill.color = Color(0.84, 0.22, 0.16, 0.96)
	_hold_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hold_bar_bg.add_child(_hold_bar_fill)
	hud.add_child(_hold_bar_bg)

	_setup_hiding_peek_overlay()

	# Protagonist inner monologue subtitle (bottom-center, distinct from top status messages)
	monologue_label = hud.get_node_or_null("MonologueLabel") as Label
	if monologue_label == null:
		monologue_label = Label.new()
		monologue_label.name = "MonologueLabel"
		hud.add_child(monologue_label)
		monologue_label.anchor_left = 0.5
		monologue_label.anchor_right = 0.5
		monologue_label.anchor_top = 1.0
		monologue_label.anchor_bottom = 1.0
		monologue_label.offset_left = -380.0
		monologue_label.offset_right = 380.0
		monologue_label.offset_top = -112.0
		monologue_label.offset_bottom = -52.0
		monologue_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
		monologue_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
		monologue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		monologue_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		monologue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		monologue_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		monologue_label.add_theme_font_size_override("font_size", 18)
		monologue_label.add_theme_color_override("font_color", Color(0.95, 0.92, 0.84, 0.98))
		monologue_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.95))
		monologue_label.add_theme_constant_override("shadow_offset_x", 2)
		monologue_label.add_theme_constant_override("shadow_offset_y", 2)
		monologue_label.visible = false

	var panel_style: StyleBoxFlat = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.035, 0.038, 0.045, 0.96)
	panel_style.border_width_left = 1
	panel_style.border_width_top = 3
	panel_style.border_width_right = 1
	panel_style.border_width_bottom = 1
	panel_style.border_color = Color(0.5, 0.07, 0.07, 0.95)
	panel_style.corner_radius_top_left = 0
	panel_style.corner_radius_top_right = 0
	panel_style.corner_radius_bottom_right = 0
	panel_style.corner_radius_bottom_left = 0
	panel_style.content_margin_left = 28.0
	panel_style.content_margin_top = 22.0
	panel_style.content_margin_right = 28.0
	panel_style.content_margin_bottom = 22.0
	panel_style.shadow_color = Color(0.0, 0.0, 0.0, 0.78)
	panel_style.shadow_size = 20

	# Inventory Checklist Canvas
	inventory_overlay = hud.get_node_or_null("InventoryOverlay") as PanelContainer
	if inventory_overlay == null:
		inventory_overlay = PanelContainer.new()
		inventory_overlay.name = "InventoryOverlay"
		inventory_overlay.set_anchors_preset(Control.PRESET_CENTER)
		inventory_overlay.offset_left = -230.0
		inventory_overlay.offset_top = -195.0
		inventory_overlay.offset_right = 230.0
		inventory_overlay.offset_bottom = 195.0
		inventory_overlay.add_theme_stylebox_override("panel", panel_style)
		var inv_vbox: VBoxContainer = VBoxContainer.new()
		inv_vbox.add_theme_constant_override("separation", 12)
		var inv_title: Label = Label.new()
		inv_title.text = "OBJETOS"
		inv_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		inv_title.add_theme_color_override("font_color", Color(0.9, 0.91, 0.93, 1.0))
		inv_title.add_theme_font_size_override("font_size", 19)
		var inv_div: ColorRect = ColorRect.new()
		inv_div.custom_minimum_size = Vector2(0.0, 1.0)
		inv_div.color = Color(0.22, 0.24, 0.28, 1.0)
		inventory_text = RichTextLabel.new()
		inventory_text.bbcode_enabled = true
		inventory_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
		inventory_text.add_theme_font_size_override("normal_font_size", 15)
		var inv_footer: Label = Label.new()
		inv_footer.text = "[I] / [ESC]  CERRAR"
		inv_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		inv_footer.add_theme_color_override("font_color", Color(0.46, 0.49, 0.54, 1.0))
		inv_footer.add_theme_font_size_override("font_size", 12)
		inv_vbox.add_child(inv_title)
		inv_vbox.add_child(inv_div)
		inv_vbox.add_child(inventory_text)
		inv_vbox.add_child(inv_footer)
		inventory_overlay.add_child(inv_vbox)
		hud.add_child(inventory_overlay)
	else:
		inventory_text = inventory_overlay.get_node_or_null("VBox/InventoryText") as RichTextLabel
	inventory_overlay.visible = false

	# Notes Journal Canvas
	notes_overlay = hud.get_node_or_null("NotesOverlay") as PanelContainer
	if notes_overlay == null:
		notes_overlay = PanelContainer.new()
		notes_overlay.name = "NotesOverlay"
		notes_overlay.set_anchors_preset(Control.PRESET_CENTER)
		notes_overlay.offset_left = -300.0
		notes_overlay.offset_top = -220.0
		notes_overlay.offset_right = 300.0
		notes_overlay.offset_bottom = 220.0
		notes_overlay.add_theme_stylebox_override("panel", panel_style)
		var notes_vbox: VBoxContainer = VBoxContainer.new()
		notes_vbox.add_theme_constant_override("separation", 12)
		var notes_title: Label = Label.new()
		notes_title.text = "ARCHIVO DE NOTAS"
		notes_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		notes_title.add_theme_color_override("font_color", Color(0.9, 0.91, 0.93, 1.0))
		notes_title.add_theme_font_size_override("font_size", 19)
		var notes_div: ColorRect = ColorRect.new()
		notes_div.custom_minimum_size = Vector2(0.0, 1.0)
		notes_div.color = Color(0.22, 0.24, 0.28, 1.0)
		var notes_scroll: ScrollContainer = ScrollContainer.new()
		notes_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		notes_text = RichTextLabel.new()
		notes_text.bbcode_enabled = true
		notes_text.fit_content = true
		notes_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		notes_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
		notes_text.add_theme_font_size_override("normal_font_size", 14)
		notes_text.add_theme_font_size_override("bold_font_size", 15)
		notes_scroll.add_child(notes_text)
		var notes_footer: Label = Label.new()
		notes_footer.text = "[N] / [ESC]  CERRAR"
		notes_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		notes_footer.add_theme_color_override("font_color", Color(0.46, 0.49, 0.54, 1.0))
		notes_footer.add_theme_font_size_override("font_size", 12)
		notes_vbox.add_child(notes_title)
		notes_vbox.add_child(notes_div)
		notes_vbox.add_child(notes_scroll)
		notes_vbox.add_child(notes_footer)
		notes_overlay.add_child(notes_vbox)
		hud.add_child(notes_overlay)
	else:
		notes_text = notes_overlay.get_node_or_null("VBox/NotesScroll/NotesText") as RichTextLabel
	notes_overlay.visible = false

	# Image note overlay (full illustration preview)
	_image_note_overlay = PanelContainer.new()
	_image_note_overlay.name = "ImageNoteOverlay"
	_image_note_overlay.set_anchors_preset(Control.PRESET_CENTER)
	_image_note_overlay.offset_left = -260.0
	_image_note_overlay.offset_right = 260.0
	_image_note_overlay.offset_top = -310.0
	_image_note_overlay.offset_bottom = 310.0
	_image_note_overlay.add_theme_stylebox_override("panel", panel_style)
	var img_vbox: VBoxContainer = VBoxContainer.new()
	img_vbox.add_theme_constant_override("separation", 10)
	_image_note_title = Label.new()
	_image_note_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_image_note_title.add_theme_color_override("font_color", Color(0.9, 0.91, 0.93, 1.0))
	_image_note_title.add_theme_font_size_override("font_size", 18)
	_image_note_rect = TextureRect.new()
	_image_note_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_image_note_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_image_note_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image_note_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var img_footer: Label = Label.new()
	img_footer.text = "[ESPACIO] / [ESC]  CERRAR"
	img_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	img_footer.add_theme_color_override("font_color", Color(0.46, 0.49, 0.54, 1.0))
	img_footer.add_theme_font_size_override("font_size", 12)
	img_vbox.add_child(_image_note_title)
	img_vbox.add_child(_image_note_rect)
	img_vbox.add_child(img_footer)
	_image_note_overlay.add_child(img_vbox)
	_image_note_overlay.visible = false
	hud.add_child(_image_note_overlay)

	# Subtle crimson hit-confirmation flash
	_hit_confirm_flash = ColorRect.new()
	_hit_confirm_flash.name = "HitConfirmFlash"
	_hit_confirm_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hit_confirm_flash.color = Color(0.55, 0.03, 0.02, 0.0)
	_hit_confirm_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_hit_confirm_flash)

func show_image_note(tex_path: String, title: String) -> void:
	if _image_note_overlay == null or _image_note_rect == null:
		return
	var tex: Texture2D = load(tex_path) as Texture2D
	if tex != null:
		_image_note_rect.texture = tex
	if _image_note_title != null:
		_image_note_title.text = title.to_upper()
	_image_note_overlay.visible = true
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _unhandled_input(event: InputEvent) -> void:
	var state: GameManager.GameState = GameManager.current_state
	if state == GameManager.GameState.VIEWING_CAMERAS or state == GameManager.GameState.CUTSCENE or state == GameManager.GameState.CAUGHT or state == GameManager.GameState.ESCAPED:
		return

	if _hiding_transition:
		return

	if _image_note_overlay != null and _image_note_overlay.visible:
		if event.is_action_pressed("exit_ui") or event.is_action_pressed("interact"):
			_image_note_overlay.visible = false
			if DisplayServer.get_name() != "headless":
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			var vp_in: Viewport = get_viewport()
			if vp_in != null:
				vp_in.set_input_as_handled()
		return

	if event.is_action_pressed("toggle_inventory"):
		_toggle_inventory()
		return

	if event.is_action_pressed("toggle_notes"):
		_toggle_notes()
		return

	if event.is_action_pressed("exit_ui"):
		if inventory_overlay.visible or notes_overlay.visible:
			inventory_overlay.visible = false
			notes_overlay.visible = false
			if DisplayServer.get_name() != "headless":
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			return
		if GameManager.current_state == GameManager.GameState.HIDING:
			if _current_hiding_spot != null and _current_hiding_spot.has_method("exit_hiding"):
				_current_hiding_spot.call("exit_hiding", self)
			return
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return

	if inventory_overlay.visible or notes_overlay.visible:
		return

	if GameManager.current_state == GameManager.GameState.HIDING:
		if event.is_action_pressed("interact"):
			if _current_hiding_spot != null and _current_hiding_spot.has_method("exit_hiding"):
				_current_hiding_spot.call("exit_hiding", self)
		elif event.is_action_pressed("flashlight"):
			flashlight.light_energy = 1.1
			flashlight.visible = not flashlight.visible
			_update_stance_label()
		elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			var peek_motion: InputEventMouseMotion = event
			var yaw_limit: float = 45.0
			var pitch_min: float = -20.0
			var pitch_max: float = 20.0
			if _hiding_type == "under_bed":
				yaw_limit = 52.0
				pitch_min = -10.0
				pitch_max = 12.0
			elif _hiding_type == "closet":
				yaw_limit = 38.0
				pitch_min = -18.0
				pitch_max = 18.0
			elif _hiding_type == "corner":
				yaw_limit = 22.0
				pitch_min = -10.0
				pitch_max = 10.0
			_peek_yaw = clampf(_peek_yaw - peek_motion.relative.x * mouse_sensitivity * 0.72, -deg_to_rad(yaw_limit), deg_to_rad(yaw_limit))
			_peek_pitch = clampf(_peek_pitch - peek_motion.relative.y * mouse_sensitivity * 0.62, deg_to_rad(pitch_min), deg_to_rad(pitch_max))
		return

	if event is InputEventMouseButton:
		var mouse_btn: InputEventMouseButton = event
		if mouse_btn.pressed and mouse_btn.button_index == MOUSE_BUTTON_LEFT and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if GameManager.current_state == GameManager.GameState.PLAYING:
			var motion: InputEventMouseMotion = event
			rotate_y(-motion.relative.x * mouse_sensitivity)
			var next_pitch: float = clampf(head.rotation.x - motion.relative.y * mouse_sensitivity, deg_to_rad(-82.0), deg_to_rad(82.0))
			head.rotation.x = next_pitch

	if event.is_action_pressed("flashlight"):
		flashlight.visible = not flashlight.visible
		_update_stance_label()

	if event.is_action_pressed("attack") and GameManager.current_state == GameManager.GameState.PLAYING:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or not (event is InputEventMouseButton):
			_try_melee_attack()
			get_viewport().set_input_as_handled()
			return

	if event.is_action_pressed("interact") and _active_interactable != null:
		if _active_interactable.has_method("requires_hold_interact") and bool(_active_interactable.call("requires_hold_interact")):
			# Handled continuously in _physics_process while holding interact
			var vp_h: Viewport = get_viewport()
			if vp_h != null:
				vp_h.set_input_as_handled()
		elif _active_interactable.has_method("interact"):
			_active_interactable.call("interact", self)
			var vp: Viewport = get_viewport()
			if vp != null:
				vp.set_input_as_handled()

func _physics_process(delta: float) -> void:
	if _message_timer > 0.0:
		_message_timer -= delta
		if _message_timer <= 0.0:
			message_label.visible = false
	if _monologue_timer > 0.0:
		_monologue_timer -= delta
		if _monologue_timer <= 0.0 and monologue_label != null:
			monologue_label.visible = false

	if GameManager.current_state != GameManager.GameState.HIDING and not _hiding_transition:
		_update_crouch(delta)

	if GameManager.current_state != GameManager.GameState.PLAYING or _hiding_transition or inventory_overlay.visible or notes_overlay.visible or (_image_note_overlay != null and _image_note_overlay.visible):
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return

	if not is_on_floor():
		velocity.y -= gravity * delta

	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var move_dir: Vector3 = (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	var is_sprinting: bool = Input.is_action_pressed("sprint") and not _is_crouching and move_dir.length() > 0.1

	var target_speed: float = walk_speed
	if _is_crouching:
		target_speed = crouch_speed
	elif is_sprinting:
		target_speed = sprint_speed

	if move_dir.length() > 0.01:
		velocity.x = move_dir.x * target_speed
		velocity.z = move_dir.z * target_speed
		_handle_movement_feedback(delta, is_sprinting)
	else:
		velocity.x = move_toward(velocity.x, 0.0, target_speed * 10.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, target_speed * 10.0 * delta)
		_step_noise_timer = 0.0
		_bob_offset = lerpf(_bob_offset, 0.0, 8.0 * delta)

	move_and_slide()
	_update_interaction_ray()
	_update_hold_interact(delta)

func _update_hold_interact(delta: float) -> void:
	if _active_interactable != null and _active_interactable.has_method("requires_hold_interact") and bool(_active_interactable.call("requires_hold_interact")):
		var hold_dur: float = float(_active_interactable.call("get_hold_duration"))
		if Input.is_action_pressed("interact") and hold_dur > 0.0:
			if _hold_target != _active_interactable:
				_hold_target = _active_interactable
				_hold_elapsed = 0.0
				_hold_noise_timer = 0.0
			_hold_elapsed += delta
			_hold_noise_timer += delta
			if _hold_noise_timer >= 1.6:
				_hold_noise_timer = 0.0
				GameManager.emit_noise(global_position, 5.5, "secret_wall_pry")
			var ratio: float = clampf(_hold_elapsed / hold_dur, 0.0, 1.0)
			if _hold_bar_bg != null and _hold_bar_fill != null:
				_hold_bar_bg.visible = true
				_hold_bar_fill.anchor_right = ratio
			if _hold_elapsed >= hold_dur:
				var finished_target: Node = _hold_target
				_reset_hold_interact()
				if is_instance_valid(finished_target) and finished_target.has_method("complete_hold_interact"):
					finished_target.call("complete_hold_interact", self)
			return
	_reset_hold_interact()

func _reset_hold_interact() -> void:
	_hold_elapsed = 0.0
	_hold_target = null
	_hold_noise_timer = 0.0
	if _hold_bar_bg != null:
		_hold_bar_bg.visible = false
	if _hold_bar_fill != null:
		_hold_bar_fill.anchor_right = 0.0

func _toggle_inventory() -> void:
	if GameManager.current_state == GameManager.GameState.CUTSCENE or GameManager.current_state == GameManager.GameState.VIEWING_CAMERAS or GameManager.current_state == GameManager.GameState.CAUGHT or GameManager.current_state == GameManager.GameState.ESCAPED:
		return
	notes_overlay.visible = false
	inventory_overlay.visible = not inventory_overlay.visible
	_on_inventory_changed(GameManager.inventory)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if inventory_overlay.visible else Input.MOUSE_MODE_CAPTURED

func _toggle_notes() -> void:
	if GameManager.current_state == GameManager.GameState.CUTSCENE or GameManager.current_state == GameManager.GameState.VIEWING_CAMERAS or GameManager.current_state == GameManager.GameState.CAUGHT or GameManager.current_state == GameManager.GameState.ESCAPED:
		return
	inventory_overlay.visible = false
	notes_overlay.visible = not notes_overlay.visible
	_on_notes_changed(GameManager.get_collected_notes())
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if notes_overlay.visible else Input.MOUSE_MODE_CAPTURED

func _update_crouch(delta: float) -> void:
	var wants_crouch: bool = Input.is_action_pressed("crouch")
	if wants_crouch:
		_is_crouching = true
	elif _is_crouching and not stand_check_ray.is_colliding():
		_is_crouching = false

	var target_height: float = crouch_height if _is_crouching else standing_height
	var target_eye_y: float = crouch_eye_y if _is_crouching else standing_eye_y

	_current_height = lerpf(_current_height, target_height, crouch_lerp_speed * delta)
	_current_eye_y = lerpf(_current_eye_y, target_eye_y, crouch_lerp_speed * delta)

	if absf(_current_height - _last_applied_height) > 0.001:
		_last_applied_height = _current_height
		var capsule: CapsuleShape3D = collision_shape.shape as CapsuleShape3D
		if capsule != null:
			capsule.height = maxf(_current_height, 0.62)
		collision_shape.position.y = _current_height * 0.5
	if absf(_current_eye_y - _last_applied_eye_y) > 0.001:
		_last_applied_eye_y = _current_eye_y
		head.position.y = _current_eye_y

func _handle_movement_feedback(delta: float, is_sprinting: bool) -> void:
	var bob_freq: float = 11.5 if is_sprinting else (6.0 if _is_crouching else 8.5)
	var bob_amp: float = 0.045 if is_sprinting else (0.015 if _is_crouching else 0.028)
	_bob_time += delta * bob_freq
	_bob_offset = sin(_bob_time) * bob_amp

	if not is_on_floor() or _is_crouching:
		return

	_step_noise_timer -= delta
	if _step_noise_timer <= 0.0:
		if is_sprinting:
			GameManager.emit_noise(global_position, 10.0, "player_sprint")
			_step_noise_timer = 0.45
		else:
			GameManager.emit_noise(global_position, 3.0, "player_walk")
			_step_noise_timer = 0.75

func _update_interaction_ray() -> void:
	_active_interactable = null
	if interact_ray.is_colliding():
		var collider: Object = interact_ray.get_collider()
		if collider is Node and (collider as Node).is_in_group("interactable"):
			_active_interactable = collider as Node

	if _active_interactable != null:
		crosshair.color = Color(1.0, 0.85, 0.45, 0.95)
		if _active_interactable.has_method("get_prompt"):
			prompt_label.text = str(_active_interactable.call("get_prompt"))
		else:
			prompt_label.text = "[ESPACIO] Interactuar"
	else:
		crosshair.color = Color(0.85, 0.85, 0.85, 0.55)
		prompt_label.text = ""

func _on_time_updated(_hour: int, _minute: int, is_night: bool) -> void:
	var phase: String = "NOCHE" if is_night else "DÍA"
	clock_label.text = GameManager.get_formatted_time() + "  |  " + phase

func _on_alert_level_changed(new_level: GameManager.AlertLevel) -> void:
	alert_label.text = "ALERTA: " + GameManager.get_alert_label()
	match new_level:
		GameManager.AlertLevel.CALM:
			alert_label.modulate = Color(0.75, 0.82, 0.75, 1.0)
		GameManager.AlertLevel.SUSPICIOUS:
			alert_label.modulate = Color(0.95, 0.78, 0.35, 1.0)
		GameManager.AlertLevel.INSISTENT_SEARCH:
			alert_label.modulate = Color(0.95, 0.3, 0.28, 1.0)

func _on_inventory_changed(inv: Dictionary) -> void:
	if inventory_text == null:
		return
	var entries: Array[Dictionary] = [
		{ "id": "flashlight", "name": "Linterna" },
		{ "id": "knife", "name": "Cuchillo de Cocina" },
		{ "id": "machete", "name": "Machete de Carnicero" },
		{ "id": "bolt_cutters", "name": "Cortacandados" },
		{ "id": "keys", "name": "Llave Maestra" },
		{ "id": "fuse", "name": "Fusible Eléctrico" },
		{ "id": "crowbar", "name": "Palanca" }
	]
	if GameManager.zombies_spawned or GameManager.was_item_collected("shovel"):
		entries.append({ "id": "shovel", "name": "Pala (Uso ilimitado)" })
	if GameManager.drose_awakened or GameManager.was_item_collected("ritual_book"):
		entries.append({ "id": "ritual_book", "name": "Libro del Ritual" })
	if GameManager.was_item_collected("spare_fuse"):
		entries.append({ "id": "spare_fuse", "name": "Fusible de Emergencia" })
	var lines: Array[String] = []
	for entry: Dictionary in entries:
		var item_key: String = str(entry["id"])
		var item_name: String = str(entry["name"])
		if item_key == "knife" and GameManager.knife_broken:
			lines.append("[color=#7a1c1c][✕] [s]" + item_name + " (roto)[/s][/color]")
		elif bool(inv.get(item_key, false)) or GameManager.was_item_collected(item_key):
			lines.append("[color=#992828][✓] [s]" + item_name + "[/s][/color]")
		else:
			lines.append("[color=#d4d7dc][ ] " + item_name + "[/color]")
	inventory_text.text = "\n\n".join(lines)
	_refresh_equipped_weapon()

func _on_notes_changed(notes: Array[Dictionary]) -> void:
	if notes_text == null:
		return
	if notes.is_empty():
		notes_text.text = "[color=#6a6f78]Sin notas registradas.\nExplora la casa para recoger pistas y documentos.[/color]"
		return
	var blocks: Array[String] = []
	for note: Dictionary in notes:
		var title: String = str(note.get("title", "Nota"))
		var body: String = str(note.get("body", ""))
		blocks.append("[b][color=#c92a2a]▌ [/color][color=#e8eaee]" + title.to_upper() + "[/color][/b]\n[color=#a8adb5]" + body + "[/color]")
	notes_text.text = "\n\n".join(blocks)

func _on_status_message_requested(message: String, duration: float) -> void:
	message_label.text = message
	message_label.visible = true
	_message_timer = duration

func _on_monologue_requested(line: String, duration: float) -> void:
	if monologue_label == null:
		return
	monologue_label.text = line
	monologue_label.visible = true
	_monologue_timer = duration
	if not line.is_empty():
		GameManager.play_dialogue_sound(0.96, clampi(line.length() / 14, 3, 7))

func _on_state_changed(new_state: GameManager.GameState) -> void:
	_update_stance_label()
	var is_playing: bool = (new_state == GameManager.GameState.PLAYING)
	if crosshair != null:
		crosshair.visible = is_playing
	if not is_playing:
		prompt_label.text = ""
		_active_interactable = null
	if _weapon_pivot != null:
		_weapon_pivot.visible = is_playing and not _equipped_weapon_kind.is_empty()
	if new_state == GameManager.GameState.CUTSCENE:
		# Cutscenes have priority: force-close any open notes/inventory modals
		if notes_overlay != null:
			notes_overlay.visible = false
		if inventory_overlay != null:
			inventory_overlay.visible = false
		if hints_label != null:
			hints_label.visible = false
		if message_label != null:
			message_label.visible = false
		if monologue_label != null:
			monologue_label.visible = false
		if _hiding_hint_label != null:
			_hiding_hint_label.visible = false
		if _crate_peek_overlay != null:
			_crate_peek_overlay.visible = false
		if DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif hints_label != null:
		hints_label.visible = true
	_refresh_father_pip_visibility()
	if new_state == GameManager.GameState.ESCAPED or new_state == GameManager.GameState.CAUGHT:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		prompt_label.text = ""
		if new_state == GameManager.GameState.CAUGHT:
			if hiding_peek_overlay != null:
				hiding_peek_overlay.visible = false
			if _crate_peek_overlay != null:
				_crate_peek_overlay.visible = false
			if _hiding_hint_label != null:
				_hiding_hint_label.visible = false

func _update_stance_label() -> void:
	pass

func _setup_hiding_peek_overlay() -> void:
	hiding_peek_overlay = Control.new()
	hiding_peek_overlay.name = "HidingPeekOverlay"
	hiding_peek_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	hiding_peek_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hiding_peek_overlay.visible = false

	# Subtle radial peripheral vignette so real 3D closet doors/louvers & under-bed frame stay unobstructed
	var grad: Gradient = Gradient.new()
	grad.colors = PackedColorArray([Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0, 0.04), Color(0.01, 0.01, 0.015, 0.42)])
	grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])

	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 1.0)
	tex.width = 256
	tex.height = 256

	var vignette: TextureRect = TextureRect.new()
	vignette.name = "Vignette"
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette.stretch_mode = TextureRect.STRETCH_SCALE
	vignette.texture = tex
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hiding_peek_overlay.add_child(vignette)
	hud.add_child(hiding_peek_overlay)

	# Restricted crate/box peek overlay (for attic corner crate hiding spot):
	# leaves a narrow horizontal front slit (~38% width x 22% height) centered on screen.
	_crate_peek_overlay = Control.new()
	_crate_peek_overlay.name = "CratePeekOverlay"
	_crate_peek_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_crate_peek_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crate_peek_overlay.visible = false
	var crate_col: Color = Color(0.03, 0.02, 0.012, 0.99)
	var edge_col: Color = Color(0.08, 0.055, 0.032, 0.96)
	var parts: Array[Dictionary] = [
		{ "al": 0.0, "ar": 1.0, "at": 0.0, "ab": 0.39 },
		{ "al": 0.0, "ar": 1.0, "at": 0.61, "ab": 1.0 },
		{ "al": 0.0, "ar": 0.31, "at": 0.39, "ab": 0.61 },
		{ "al": 0.69, "ar": 1.0, "at": 0.39, "ab": 0.61 }
	]
	for p: Dictionary in parts:
		var bar: ColorRect = ColorRect.new()
		bar.anchor_left = float(p["al"])
		bar.anchor_right = float(p["ar"])
		bar.anchor_top = float(p["at"])
		bar.anchor_bottom = float(p["ab"])
		bar.color = crate_col
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_crate_peek_overlay.add_child(bar)
	var slit_frame: Panel = Panel.new()
	slit_frame.anchor_left = 0.31
	slit_frame.anchor_right = 0.69
	slit_frame.anchor_top = 0.39
	slit_frame.anchor_bottom = 0.61
	slit_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var slit_sb: StyleBoxFlat = StyleBoxFlat.new()
	slit_sb.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	slit_sb.border_width_left = 6
	slit_sb.border_width_right = 6
	slit_sb.border_width_top = 8
	slit_sb.border_width_bottom = 8
	slit_sb.border_color = edge_col
	slit_frame.add_theme_stylebox_override("panel", slit_sb)
	_crate_peek_overlay.add_child(slit_frame)
	hud.add_child(_crate_peek_overlay)


func is_in_hiding_transition() -> bool:
	return _hiding_transition

func _setup_transition_fade() -> void:
	_transition_fade = ColorRect.new()
	_transition_fade.name = "TransitionFade"
	_transition_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_transition_fade.color = Color(0.0, 0.0, 0.0, 1.0)
	_transition_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_transition_fade)

	_hiding_hint_label = Label.new()
	_hiding_hint_label.name = "HidingHintLabel"
	_hiding_hint_label.anchor_left = 0.5
	_hiding_hint_label.anchor_right = 0.5
	_hiding_hint_label.anchor_top = 1.0
	_hiding_hint_label.anchor_bottom = 1.0
	_hiding_hint_label.offset_left = -220.0
	_hiding_hint_label.offset_right = 220.0
	_hiding_hint_label.offset_top = -38.0
	_hiding_hint_label.offset_bottom = -14.0
	_hiding_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hiding_hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hiding_hint_label.add_theme_font_size_override("font_size", 12)
	_hiding_hint_label.add_theme_color_override("font_color", Color(0.82, 0.8, 0.76, 0.6))
	_hiding_hint_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.8))
	_hiding_hint_label.add_theme_constant_override("shadow_offset_x", 1)
	_hiding_hint_label.add_theme_constant_override("shadow_offset_y", 1)
	_hiding_hint_label.text = "[ESPACIO] Salir   [Clic Der] Linterna"
	_hiding_hint_label.visible = false
	hud.add_child(_hiding_hint_label)

	# Initial fade-in from black hides the procedural house generation
	var intro: Tween = create_tween()
	intro.tween_interval(0.15)
	intro.tween_property(_transition_fade, "color:a", 0.0, 0.6)

func _process(delta: float) -> void:
	# Right-analog stick look for PlayStation / Gamepad controllers
	if GameManager.current_state == GameManager.GameState.PLAYING and not _hiding_transition and not inventory_overlay.visible and not notes_overlay.visible:
		var rx: float = Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
		var ry: float = Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
		if absf(rx) > GAMEPAD_DEADZONE:
			rotate_y(-rx * GAMEPAD_LOOK_SENSITIVITY * delta)
		if absf(ry) > GAMEPAD_DEADZONE:
			head.rotation.x = clampf(head.rotation.x - ry * GAMEPAD_LOOK_SENSITIVITY * delta, deg_to_rad(-82.0), deg_to_rad(82.0))
	elif GameManager.current_state == GameManager.GameState.HIDING and not _hiding_transition:
		var prx: float = Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
		var pry: float = Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
		var yaw_limit: float = 45.0
		var pitch_min: float = -20.0
		var pitch_max: float = 20.0
		if _hiding_type == "under_bed":
			yaw_limit = 52.0
			pitch_min = -10.0
			pitch_max = 12.0
		elif _hiding_type == "closet":
			yaw_limit = 38.0
			pitch_min = -18.0
			pitch_max = 18.0
		elif _hiding_type == "corner":
			yaw_limit = 22.0
			pitch_min = -10.0
			pitch_max = 10.0
		if absf(prx) > GAMEPAD_DEADZONE:
			_peek_yaw = clampf(_peek_yaw - prx * GAMEPAD_LOOK_SENSITIVITY * 0.7 * delta, -deg_to_rad(yaw_limit), deg_to_rad(yaw_limit))
		if absf(pry) > GAMEPAD_DEADZONE:
			_peek_pitch = clampf(_peek_pitch - pry * GAMEPAD_LOOK_SENSITIVITY * 0.6 * delta, deg_to_rad(pitch_min), deg_to_rad(pitch_max))
		var k: float = 1.0 - exp(-14.0 * delta)
		rotation.y = lerp_angle(rotation.y, _hiding_base_yaw + _peek_yaw, k)
		head.rotation.x = lerpf(head.rotation.x, _peek_pitch, k)
	# T10: camera is top_level; follow head rotation un-interpolated (responsive look)
	# and interpolated head origin + head-bob offset for smooth movement.
	var head_xf: Transform3D = head.get_global_transform_interpolated()
	var shake_pos: Vector3 = Vector3.ZERO
	var shake_roll: float = 0.0
	if GameManager.house_shake_intensity > 0.01 and GameManager.current_state == GameManager.GameState.PLAYING:
		var st: float = float(Time.get_ticks_msec()) * 0.001
		var amp: float = 0.042 * GameManager.house_shake_intensity
		shake_pos = Vector3(
			sin(st * 29.0) * amp + sin(st * 13.0) * amp * 0.6,
			cos(st * 24.0) * amp * 0.85,
			sin(st * 19.0) * amp * 0.4
		)
		shake_roll = sin(st * 21.0) * 0.022 * GameManager.house_shake_intensity
	var cam_basis: Basis = head.global_transform.basis
	if absf(_attack_cam_kick_pitch) > 0.0001 or absf(_attack_cam_kick_roll) > 0.0001 or absf(_attack_cam_kick_z) > 0.0001:
		cam_basis = cam_basis.rotated(cam_basis.x, _attack_cam_kick_pitch)
		cam_basis = cam_basis.rotated(cam_basis.z, _attack_cam_kick_roll)
		var kick_decay: float = 1.0 - exp(-18.0 * delta)
		_attack_cam_kick_pitch = lerpf(_attack_cam_kick_pitch, 0.0, kick_decay)
		_attack_cam_kick_roll = lerpf(_attack_cam_kick_roll, 0.0, kick_decay)
		_attack_cam_kick_z = lerpf(_attack_cam_kick_z, 0.0, kick_decay)
	if absf(shake_roll) > 0.0001:
		cam_basis = cam_basis.rotated(cam_basis.z, shake_roll)
	var kick_offset: Vector3 = cam_basis.z * _attack_cam_kick_z
	camera.global_transform = Transform3D(cam_basis, head_xf.origin + Vector3(0.0, _bob_offset, 0.0) + shake_pos + kick_offset)
	if _crosshair_hit_timer > 0.0:
		_crosshair_hit_timer = maxf(0.0, _crosshair_hit_timer - delta)
		if crosshair != null:
			crosshair.color = Color(1.0, 0.16, 0.12, 0.95) if _crosshair_hit_timer > 0.0 else Color(0.85, 0.85, 0.85, 0.55)
			crosshair.scale = Vector2(1.6, 1.6) if _crosshair_hit_timer > 0.0 else Vector2.ONE
	_update_weapon_animation(delta)
	if _father_pip_panel != null and _father_pip_panel.visible and _father_pip_target_cam != null and _father_pip_camera != null:
		if _father_pip_target_cam.has_method("get_view_transform"):
			_father_pip_camera.global_transform = _father_pip_target_cam.call("get_view_transform") as Transform3D

func enter_hiding_spot(spot: Node, hide_pos: Vector3, exit_pos: Vector3, hiding_type: String = "closet", look_out_yaw_deg: float = 0.0, hide_eye_y: float = 1.35) -> void:
	if _hiding_transition:
		return
	_hiding_transition = true
	_current_hiding_spot = spot
	_hiding_exit_pos = exit_pos
	_hiding_type = hiding_type
	_hiding_base_yaw = deg_to_rad(look_out_yaw_deg)
	velocity = Vector3.ZERO
	_set_spot_doors(spot, true)

	if _hiding_tween != null and _hiding_tween.is_valid():
		_hiding_tween.kill()
	_hiding_tween = create_tween()
	_hiding_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_hiding_tween.tween_property(_transition_fade, "color:a", 1.0, 0.16)
	_hiding_tween.tween_callback(_teleport_into_hiding.bind(hide_pos, hide_eye_y, hiding_type, spot))
	_hiding_tween.tween_property(_transition_fade, "color:a", 0.0, 0.24)
	_hiding_tween.tween_callback(func() -> void:
		_hiding_transition = false
	)

func _teleport_into_hiding(hide_pos: Vector3, hide_eye_y: float, hiding_type: String, spot: Node) -> void:
	collision_shape.set_deferred("disabled", true)
	flashlight.visible = false
	flashlight.light_energy = 1.1
	global_position = hide_pos
	rotation.y = _hiding_base_yaw
	head.rotation.x = 0.0
	_peek_yaw = 0.0
	_peek_pitch = 0.0
	_current_eye_y = hide_eye_y
	_last_applied_eye_y = hide_eye_y
	head.position.y = hide_eye_y
	_bob_offset = 0.0
	camera.near = 0.03
	reset_physics_interpolation()
	if hiding_peek_overlay != null:
		hiding_peek_overlay.visible = (hiding_type == "closet" or hiding_type == "under_bed")
	if _crate_peek_overlay != null:
		_crate_peek_overlay.visible = (hiding_type == "corner")
	if _hiding_hint_label != null:
		_hiding_hint_label.visible = true
	_set_spot_doors(spot, false)

func exit_hiding_spot() -> void:
	if _hiding_transition:
		return
	_hiding_transition = true
	var spot: Node = _current_hiding_spot
	_set_spot_doors(spot, true)
	if _hiding_tween != null and _hiding_tween.is_valid():
		_hiding_tween.kill()
	_hiding_tween = create_tween()
	_hiding_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_hiding_tween.tween_property(_transition_fade, "color:a", 1.0, 0.14)
	_hiding_tween.tween_callback(_teleport_out_of_hiding)
	_hiding_tween.tween_property(_transition_fade, "color:a", 0.0, 0.22)
	_hiding_tween.tween_callback(func() -> void:
		_hiding_transition = false
		_set_spot_doors(spot, false)
	)
	_current_hiding_spot = null

func _teleport_out_of_hiding() -> void:
	if hiding_peek_overlay != null:
		hiding_peek_overlay.visible = false
	if _crate_peek_overlay != null:
		_crate_peek_overlay.visible = false
	if _hiding_hint_label != null:
		_hiding_hint_label.visible = false
	global_position = _hiding_exit_pos
	head.rotation.x = 0.0
	_peek_yaw = 0.0
	_peek_pitch = 0.0
	velocity = Vector3.ZERO
	camera.near = 0.10
	flashlight.light_energy = _flashlight_base_energy
	collision_shape.set_deferred("disabled", false)
	stand_check_ray.force_raycast_update()
	if stand_check_ray.is_colliding():
		_is_crouching = true
		_current_height = crouch_height
		_current_eye_y = crouch_eye_y
	else:
		_is_crouching = false
		_current_height = standing_height
		_current_eye_y = standing_eye_y
	_last_applied_height = -1.0
	_last_applied_eye_y = -1.0
	head.position.y = _current_eye_y
	_bob_offset = 0.0
	reset_physics_interpolation()
	GameManager.set_game_state(GameManager.GameState.PLAYING)

func _set_spot_doors(spot: Node, open: bool) -> void:
	if spot != null and spot.has_method("set_doors_open"):
		spot.call("set_doors_open", open)

# ---------------------------------------------------------------------------
# First-person melee weapon (knife / machete) & stealth attack
# ---------------------------------------------------------------------------

func _setup_weapon_viewmodel() -> void:
	_weapon_pivot = Node3D.new()
	_weapon_pivot.name = "WeaponPivot"
	_weapon_pivot.position = _weapon_base_pos
	_weapon_pivot.rotation_degrees = _weapon_base_rot
	_weapon_pivot.visible = false
	camera.add_child(_weapon_pivot)

	_weapon_mesh_root = Node3D.new()
	_weapon_mesh_root.name = "WeaponMeshRoot"
	_weapon_pivot.add_child(_weapon_mesh_root)
	_refresh_equipped_weapon()

func _refresh_equipped_weapon() -> void:
	var kind: String = GameManager.get_equipped_weapon()
	if hints_label != null:
		if kind.is_empty():
			hints_label.text = "[P] Pausa   [I] Inventario   [N] Notas"
			hints_label.offset_left = -290.0
		else:
			hints_label.text = "[Clic Izq] Atacar   [P] Pausa   [I] Inventario   [N] Notas"
			hints_label.offset_left = -420.0
	if kind == _equipped_weapon_kind:
		if _weapon_pivot != null:
			_weapon_pivot.visible = (GameManager.current_state == GameManager.GameState.PLAYING) and not kind.is_empty()
		return
	_equipped_weapon_kind = kind
	if _weapon_mesh_root == null:
		return
	for child: Node in _weapon_mesh_root.get_children():
		_weapon_mesh_root.remove_child(child)
		child.queue_free()
	if kind.is_empty():
		_weapon_pivot.visible = false
		return
	_build_weapon_viewmodel(kind)
	_weapon_pivot.visible = (GameManager.current_state == GameManager.GameState.PLAYING)

func _build_weapon_viewmodel(kind: String) -> void:
	var blade_mat: StandardMaterial3D = StandardMaterial3D.new()
	blade_mat.albedo_color = Color(0.74, 0.77, 0.82, 1.0) if kind == "knife" else Color(0.64, 0.67, 0.72, 1.0)
	blade_mat.metallic = 0.85
	blade_mat.roughness = 0.28
	var handle_mat: StandardMaterial3D = StandardMaterial3D.new()
	handle_mat.albedo_color = Color(0.2, 0.12, 0.08, 1.0)
	handle_mat.roughness = 0.88
	var blood_mat: StandardMaterial3D = StandardMaterial3D.new()
	blood_mat.albedo_color = Color(0.42, 0.04, 0.03, 1.0)
	blood_mat.roughness = 0.45

	if kind == "machete":
		_add_vm_box(Vector3(0.034, 0.14, 0.036), Vector3(0.0, -0.05, 0.0), handle_mat)
		_add_vm_box(Vector3(0.05, 0.018, 0.055), Vector3(0.0, 0.025, 0.0), blade_mat)
		_add_vm_box(Vector3(0.012, 0.42, 0.075), Vector3(0.0, 0.24, -0.01), blade_mat)
		_add_vm_box(Vector3(0.014, 0.15, 0.062), Vector3(0.0, 0.36, -0.014), blood_mat)
	elif kind == "shovel":
		var shaft_mat: StandardMaterial3D = StandardMaterial3D.new()
		shaft_mat.albedo_color = Color(0.36, 0.23, 0.13, 1.0)
		shaft_mat.roughness = 0.88
		_add_vm_box(Vector3(0.034, 0.56, 0.034), Vector3(0.0, 0.10, 0.0), shaft_mat)
		_add_vm_box(Vector3(0.044, 0.09, 0.044), Vector3(0.0, 0.39, 0.0), blade_mat)
		_add_vm_box(Vector3(0.16, 0.21, 0.016), Vector3(0.0, 0.52, -0.008), blade_mat)
		_add_vm_box(Vector3(0.11, 0.05, 0.016), Vector3(0.0, 0.63, -0.008), blade_mat)
	else:
		_add_vm_box(Vector3(0.03, 0.12, 0.032), Vector3(0.0, -0.04, 0.0), handle_mat)
		_add_vm_box(Vector3(0.038, 0.014, 0.044), Vector3(0.0, 0.024, 0.0), blade_mat)
		_add_vm_box(Vector3(0.01, 0.26, 0.048), Vector3(0.0, 0.16, -0.008), blade_mat)

func _add_vm_box(sz: Vector3, pos: Vector3, mat: Material) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_weapon_mesh_root.add_child(mi)

func _setup_combat_audio() -> void:
	_attack_audio = AudioStreamPlayer.new()
	_attack_audio.name = "CombatAudio"
	_attack_audio.volume_db = -2.5
	add_child(_attack_audio)
	_slash_stream = _synth_combat_sound("slash")
	_shovel_swing_stream = _synth_combat_sound("shovel_swing")
	_hit_flesh_stream = _synth_combat_sound("hit_flesh")
	_hit_blunt_stream = _synth_combat_sound("hit_blunt")
	_hit_wall_stream = _synth_combat_sound("hit_wall")
	_hit_drose_stream = _synth_combat_sound("hit_drose")

func _synth_combat_sound(kind: String) -> AudioStreamWAV:
	var sample_rate: int = 22050
	var duration: float = 0.18
	var decay: float = 18.0
	var base_freq: float = 420.0
	var tone_amp: float = 0.25
	var noise_mix: float = 0.6
	var lp_alpha: float = 0.18
	match kind:
		"slash":
			duration = 0.14
			decay = 18.0
			base_freq = 480.0
			tone_amp = 0.24
			noise_mix = 0.55
			lp_alpha = 0.20
		"shovel_swing":
			duration = 0.20
			decay = 12.0
			base_freq = 165.0
			tone_amp = 0.36
			noise_mix = 0.65
			lp_alpha = 0.12
		"hit_flesh":
			duration = 0.18
			decay = 20.0
			base_freq = 128.0
			tone_amp = 0.72
			noise_mix = 0.68
			lp_alpha = 0.42
		"hit_blunt":
			duration = 0.22
			decay = 15.0
			base_freq = 92.0
			tone_amp = 0.80
			noise_mix = 0.52
			lp_alpha = 0.28
		"hit_wall":
			duration = 0.13
			decay = 28.0
			base_freq = 280.0
			tone_amp = 0.45
			noise_mix = 0.72
			lp_alpha = 0.55
		"hit_drose":
			duration = 0.26
			decay = 10.0
			base_freq = 190.0
			tone_amp = 0.62
			noise_mix = 0.48
			lp_alpha = 0.16
	var count: int = int(sample_rate * duration)
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	var lp: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(sample_rate)
		var env: float = exp(-t * decay)
		var noise: float = randf() * 2.0 - 1.0
		lp = lerpf(lp, noise, lp_alpha)
		var pitch_drop: float = 1.0 - t * 3.0
		var tone: float = sin(TAU * base_freq * t * pitch_drop) * tone_amp
		if kind == "hit_blunt":
			tone += sin(TAU * 420.0 * t) * 0.14 * exp(-t * 24.0)
		elif kind == "hit_drose":
			tone += sin(TAU * 88.0 * t) * 0.35
		var s: float = clampf((tone + lp * noise_mix) * env * 0.92, -1.0, 1.0)
		data.encode_s16(i * 2, int(s * 32767.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.data = data
	return wav

func _play_combat_sfx(stream: AudioStreamWAV, pitch_min: float = 0.92, pitch_max: float = 1.08, vol_db: float = -2.5) -> void:
	if _attack_audio == null or stream == null:
		return
	_attack_audio.stream = stream
	_attack_audio.pitch_scale = randf_range(pitch_min, pitch_max)
	_attack_audio.volume_db = vol_db
	_attack_audio.play()

func _try_melee_attack() -> void:
	if _equipped_weapon_kind.is_empty() or _attack_cooldown > 0.0:
		return
	match _equipped_weapon_kind:
		"knife":
			_attack_cooldown = 0.44
			_attack_anim_dur = 0.28
			_play_combat_sfx(_slash_stream, 1.06, 1.18, -3.5)
		"machete":
			_attack_cooldown = 0.56
			_attack_anim_dur = 0.38
			_play_combat_sfx(_slash_stream, 0.86, 0.98, -2.5)
		"shovel":
			_attack_cooldown = 0.62
			_attack_anim_dur = 0.44
			_play_combat_sfx(_shovel_swing_stream, 0.90, 1.04, -2.0)
		_:
			_attack_cooldown = 0.52
			_attack_anim_dur = 0.36
			_play_combat_sfx(_slash_stream, 0.92, 1.08, -3.0)
	_attack_anim_time = 0.0
	_attack_hit_applied = false

func _update_weapon_animation(delta: float) -> void:
	if _attack_cooldown > 0.0:
		_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	if _weapon_pivot == null or not _weapon_pivot.visible:
		return
	if _weapon_hitstop > 0.0:
		_weapon_hitstop = maxf(0.0, _weapon_hitstop - delta)
		return

	if _attack_anim_time >= 0.0:
		_attack_anim_time += delta
		var dur: float = _attack_anim_dur
		var p: float = clampf(_attack_anim_time / dur, 0.0, 1.0)
		var pos_off: Vector3 = Vector3.ZERO
		var rot_off: Vector3 = Vector3.ZERO
		if p < 0.22:
			# Wind-up
			var t: float = p / 0.22
			pos_off = Vector3(0.07 * t, 0.06 * t, 0.06 * t)
			rot_off = Vector3(18.0 * t, 14.0 * t, -20.0 * t)
		elif p < 0.52:
			# Fast diagonal slash/thrust forward
			var t: float = (p - 0.22) / 0.30
			if not _attack_hit_applied and t >= 0.35:
				_attack_hit_applied = true
				_apply_melee_hit()
			pos_off = Vector3(lerpf(0.07, -0.24, t), lerpf(0.06, -0.09, t), lerpf(0.06, -0.26, t))
			rot_off = Vector3(lerpf(18.0, -68.0, t), lerpf(14.0, -48.0, t), lerpf(-20.0, 52.0, t))
		else:
			# Recovery back to guard pose
			var t: float = (p - 0.52) / 0.48
			pos_off = Vector3(lerpf(-0.24, 0.0, t), lerpf(-0.09, 0.0, t), lerpf(-0.26, 0.0, t))
			rot_off = Vector3(lerpf(-68.0, 0.0, t), lerpf(-48.0, 0.0, t), lerpf(52.0, 0.0, t))
		_weapon_pivot.position = _weapon_base_pos + pos_off
		_weapon_pivot.rotation_degrees = _weapon_base_rot + rot_off
		if p >= 1.0:
			_attack_anim_time = -1.0
	else:
		# Subtle idle sway while walking
		var sway_x: float = cos(_bob_time * 0.5) * 0.008
		var sway_y: float = absf(_bob_offset) * 0.45
		_weapon_pivot.position = _weapon_pivot.position.lerp(_weapon_base_pos + Vector3(sway_x, -sway_y, 0.0), clampf(12.0 * delta, 0.0, 1.0))
		_weapon_pivot.rotation_degrees = _weapon_pivot.rotation_degrees.lerp(_weapon_base_rot, clampf(12.0 * delta, 0.0, 1.0))

func _apply_melee_hit() -> void:
	var origin: Vector3 = camera.global_position
	var fwd: Vector3 = -camera.global_transform.basis.z.normalized()
	var reach: float = 3.6 if _equipped_weapon_kind == "shovel" else (3.4 if _equipped_weapon_kind == "machete" else 3.0)
	var space_state: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var target_enemy: Node = null
	var hit_pos: Vector3 = origin + fwd * (reach * 0.65)
	var hit_normal: Vector3 = -fwd
	var world_hit: Dictionary = {}

	# 1. Direct center raycast (mask 3 = world layer 1 + enemies layer 2)
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(origin, origin + fwd * reach, 3)
	ray.collide_with_areas = false
	ray.collide_with_bodies = true
	ray.exclude = [get_rid()]
	var hit: Dictionary = space_state.intersect_ray(ray)
	if not hit.is_empty():
		var col: Object = hit.get("collider")
		if col is Node and (col as Node).is_in_group("enemies"):
			target_enemy = col as Node
			hit_pos = hit.get("position", hit_pos) as Vector3
			hit_normal = hit.get("normal", hit_normal) as Vector3
		else:
			world_hit = hit

	# 2. Forgiving close-range forward cone check for melee feel
	if target_enemy == null:
		var best_dist: float = reach
		for node: Node in get_tree().get_nodes_in_group("enemies"):
			if not (node is Node3D):
				continue
			if node.has_method("is_alive") and not bool(node.call("is_alive")):
				continue
			var enemy_node: Node3D = node as Node3D
			var aim_pt: Vector3 = enemy_node.global_position + Vector3(0.0, 0.95, 0.0)
			var to_enemy: Vector3 = aim_pt - origin
			var d: float = to_enemy.length()
			if d > best_dist or d < 0.05:
				continue
			if fwd.angle_to(to_enemy / d) > deg_to_rad(36.0):
				continue
			# Verify no wall blocks the strike
			var wall_ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(origin, aim_pt, 1)
			wall_ray.collide_with_areas = false
			wall_ray.exclude = [get_rid()]
			if space_state.intersect_ray(wall_ray).is_empty():
				best_dist = d
				target_enemy = enemy_node
				hit_pos = aim_pt
				hit_normal = -fwd

	if target_enemy != null and target_enemy.has_method("take_damage"):
		var role: String = str(target_enemy.get("enemy_role"))
		var kb_strength: float = 1.45 if _equipped_weapon_kind == "shovel" else (1.15 if _equipped_weapon_kind == "machete" else 0.85)
		target_enemy.call("take_damage", 1, global_position, kb_strength)
		_weapon_hitstop = 0.055
		_attack_cam_kick_pitch = deg_to_rad(-3.2 if _equipped_weapon_kind == "shovel" else -2.2)
		_attack_cam_kick_roll = deg_to_rad((3.0 if randf() > 0.5 else -3.0) * (1.2 if _equipped_weapon_kind == "shovel" else 0.9))
		_attack_cam_kick_z = 0.075
		_crosshair_hit_timer = 0.14
		if _hit_confirm_flash != null:
			_hit_confirm_flash.color = Color(0.55, 0.03, 0.02, 0.18)
			var tw_fl: Tween = create_tween()
			tw_fl.tween_property(_hit_confirm_flash, "color:a", 0.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		if role == "drose":
			_play_combat_sfx(_hit_drose_stream, 0.90, 1.05, -1.5)
			_spawn_impact_vfx(hit_pos, hit_normal, "drose")
		else:
			if _equipped_weapon_kind == "shovel":
				_play_combat_sfx(_hit_blunt_stream, 0.88, 1.04, -1.0)
			else:
				_play_combat_sfx(_hit_flesh_stream, 0.88, 1.06, -1.2)
			_spawn_impact_vfx(hit_pos, hit_normal, "blood")
		GameManager.emit_noise(global_position, 8.5, "combat_hit")
		if _equipped_weapon_kind == "knife":
			var target_dead: bool = target_enemy.has_method("is_alive") and not bool(target_enemy.call("is_alive"))
			if target_dead:
				var broke: bool = GameManager.consume_knife_kill()
				if broke:
					_refresh_equipped_weapon()
					GameManager.show_message("El cuchillo se rompió. Consigue el machete en el cuarto secreto.", 4.5)
	elif not world_hit.is_empty():
		var wpos: Vector3 = world_hit.get("position", hit_pos) as Vector3
		var wnorm: Vector3 = world_hit.get("normal", hit_normal) as Vector3
		_attack_cam_kick_pitch = deg_to_rad(-1.4)
		_attack_cam_kick_z = 0.04
		_play_combat_sfx(_hit_wall_stream, 0.88, 1.12, -3.5)
		_spawn_impact_vfx(wpos, wnorm, "wall")

func _spawn_impact_vfx(pos: Vector3, normal: Vector3, kind: String) -> void:
	var scene_root: Node = get_tree().current_scene
	if scene_root == null:
		return
	var p: CPUParticles3D = CPUParticles3D.new()
	p.position = pos + normal * 0.04
	p.one_shot = true
	p.explosiveness = 0.92
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	if kind == "blood":
		p.amount = 22
		p.lifetime = 0.65
		var sm: SphereMesh = SphereMesh.new()
		sm.radius = 0.022
		sm.height = 0.044
		sm.radial_segments = 6
		sm.rings = 3
		mat.albedo_color = Color(0.42, 0.018, 0.016, 1.0)
		mat.roughness = 0.25
		sm.material = mat
		p.mesh = sm
		p.direction = (normal + Vector3(0.0, 0.35, 0.0)).normalized()
		p.spread = 48.0
		p.gravity = Vector3(0.0, -9.5, 0.0)
		p.initial_velocity_min = 1.6
		p.initial_velocity_max = 4.2
		# Small temporary blood splatter decal on floor beneath hit
		var decal: MeshInstance3D = MeshInstance3D.new()
		var qm: QuadMesh = QuadMesh.new()
		qm.orientation = PlaneMesh.FACE_Y
		qm.size = Vector2(randf_range(0.42, 0.68), randf_range(0.36, 0.58))
		decal.mesh = qm
		decal.material_override = BLOOD_DECAL_MAT
		decal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		decal.position = Vector3(pos.x, floorf(pos.y / 3.6 + 0.1) * 3.6 + 0.018 if pos.y > -1.0 else -3.38, pos.z)
		decal.rotation.y = randf() * TAU
		scene_root.add_child(decal)
		get_tree().create_timer(18.0).timeout.connect(func() -> void:
			if is_instance_valid(decal):
				decal.queue_free()
		)
	elif kind == "drose":
		p.amount = 18
		p.lifetime = 0.72
		var dm: SphereMesh = SphereMesh.new()
		dm.radius = 0.065
		dm.height = 0.13
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(0.02, 0.01, 0.025, 0.85)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dm.material = mat
		p.mesh = dm
		p.direction = (normal + Vector3(0.0, 0.45, 0.0)).normalized()
		p.spread = 65.0
		p.gravity = Vector3(0.0, 0.9, 0.0)
		p.initial_velocity_min = 0.8
		p.initial_velocity_max = 2.6
	else:
		p.amount = 6
		p.lifetime = 0.35
		var bm: BoxMesh = BoxMesh.new()
		bm.size = Vector3(0.022, 0.022, 0.022)
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(1.0, 0.76, 0.32, 1.0)
		bm.material = mat
		p.mesh = bm
		p.direction = normal
		p.spread = 52.0
		p.gravity = Vector3(0.0, -8.5, 0.0)
		p.initial_velocity_min = 1.4
		p.initial_velocity_max = 3.2
	scene_root.add_child(p)
	p.emitting = true
	get_tree().create_timer(1.4).timeout.connect(func() -> void:
		if is_instance_valid(p):
			p.queue_free()
	)

# ---------------------------------------------------------------------------
# Father CCTV mini-monitor (PiP)
# ---------------------------------------------------------------------------

func _setup_father_pip_monitor() -> void:
	_father_pip_panel = PanelContainer.new()
	_father_pip_panel.name = "FatherPipMonitor"
	_father_pip_panel.anchor_left = 0.0
	_father_pip_panel.anchor_right = 0.0
	_father_pip_panel.anchor_top = 0.0
	_father_pip_panel.anchor_bottom = 0.0
	_father_pip_panel.offset_left = 16.0
	_father_pip_panel.offset_top = 16.0
	_father_pip_panel.offset_right = 264.0
	_father_pip_panel.offset_bottom = 178.0
	_father_pip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_father_pip_panel.visible = false

	var pstyle: StyleBoxFlat = StyleBoxFlat.new()
	pstyle.bg_color = Color(0.03, 0.033, 0.04, 0.94)
	pstyle.border_width_left = 1
	pstyle.border_width_top = 3
	pstyle.border_width_right = 1
	pstyle.border_width_bottom = 1
	pstyle.border_color = Color(0.54, 0.07, 0.07, 0.95)
	pstyle.content_margin_left = 4.0
	pstyle.content_margin_right = 4.0
	pstyle.content_margin_top = 4.0
	pstyle.content_margin_bottom = 4.0
	_father_pip_panel.add_theme_stylebox_override("panel", pstyle)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 3)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_father_pip_label = Label.new()
	_father_pip_label.text = "● PADRE: CAM-01 — SÓTANO"
	_father_pip_label.add_theme_font_size_override("font_size", 11)
	_father_pip_label.add_theme_color_override("font_color", Color(0.95, 0.28, 0.24, 1.0))
	_father_pip_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_father_pip_label)

	_father_pip_viewport = SubViewport.new()
	_father_pip_viewport.size = Vector2i(256, 144)
	_father_pip_viewport.msaa_3d = Viewport.MSAA_DISABLED
	_father_pip_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_father_pip_camera = Camera3D.new()
	_father_pip_camera.fov = 68.0
	_father_pip_camera.near = 0.08
	_father_pip_camera.far = 120.0
	_father_pip_camera.current = true
	_father_pip_viewport.add_child(_father_pip_camera)
	hud.add_child(_father_pip_viewport)

	_father_pip_rect = TextureRect.new()
	_father_pip_rect.custom_minimum_size = Vector2(240.0, 134.0)
	_father_pip_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_father_pip_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_father_pip_rect.modulate = Color(0.8, 0.92, 0.82, 1.0)
	_father_pip_rect.texture = _father_pip_viewport.get_texture()
	_father_pip_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_father_pip_rect)

	_father_pip_panel.add_child(vbox)
	hud.add_child(_father_pip_panel)

func _on_father_camera_changed(cam_id: String, room_name: String, active: bool) -> void:
	_father_pip_target_cam = null
	if active and not cam_id.is_empty():
		for node: Node in get_tree().get_nodes_in_group("security_cameras"):
			if str(node.get("camera_id")) == cam_id:
				_father_pip_target_cam = node
				break
		if _father_pip_label != null:
			_father_pip_label.text = "● PADRE: " + cam_id + " — " + room_name.to_upper()
		if _father_pip_viewport != null:
			var main_vp: Viewport = get_tree().root.get_viewport()
			if main_vp != null:
				_father_pip_viewport.world_3d = main_vp.world_3d
	_refresh_father_pip_visibility()

func _refresh_father_pip_visibility() -> void:
	if _father_pip_panel == null or _father_pip_viewport == null:
		return
	var st: GameManager.GameState = GameManager.current_state
	var can_show: bool = GameManager.father_monitoring_cameras and (st == GameManager.GameState.PLAYING or st == GameManager.GameState.HIDING)
	_father_pip_panel.visible = can_show
	_father_pip_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if can_show else SubViewport.UPDATE_DISABLED
