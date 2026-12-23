class_name CameraSystem
extends CanvasLayer

@onready var sub_viewport: SubViewport = $SubViewport
@onready var feed_camera: Camera3D = $SubViewport/FeedCamera
@onready var panel_root: Control = $PanelRoot
@onready var feed_rect: TextureRect = $PanelRoot/FeedRect
@onready var static_rect: ColorRect = $PanelRoot/StaticRect
@onready var rec_label: Label = $PanelRoot/TopBar/RecLabel
@onready var cam_title_label: Label = $PanelRoot/TopBar/CamTitleLabel
@onready var timestamp_label: Label = $PanelRoot/TopBar/TimestampLabel
@onready var controls_label: Label = $PanelRoot/BottomBar/ControlsLabel

var _cameras: Array[SecurityCamera] = []
var _current_index: int = 0
var _is_open: bool = false
var _opened_frame: int = -1
var _blink_time: float = 0.0
var _source_name: String = "MONITOR CCTV"

func _ready() -> void:
	add_to_group("camera_system")
	panel_root.visible = false
	sub_viewport.msaa_3d = Viewport.MSAA_DISABLED
	sub_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	feed_rect.texture = sub_viewport.get_texture()
	call_deferred("_refresh_cameras")

func _refresh_cameras() -> void:
	_cameras.clear()
	var nodes: Array[Node] = get_tree().get_nodes_in_group("security_cameras")
	for node: Node in nodes:
		if node is SecurityCamera:
			_cameras.append(node as SecurityCamera)
	_cameras.sort_custom(func(a: SecurityCamera, b: SecurityCamera) -> bool:
		return a.camera_id < b.camera_id
	)
	if _current_index >= _cameras.size():
		_current_index = 0

func get_camera_count() -> int:
	if _cameras.is_empty():
		_refresh_cameras()
	return _cameras.size()

func is_monitor_open() -> bool:
	return _is_open

func open_monitor(source_name: String = "MONITOR CCTV") -> void:
	if _cameras.is_empty():
		_refresh_cameras()
	if _cameras.is_empty():
		GameManager.show_message("Sin señal de cámaras conectadas.", 3.0)
		return

	_source_name = source_name
	_is_open = true
	_opened_frame = Engine.get_process_frames()
	panel_root.visible = true
	var main_vp: Viewport = get_tree().root.get_viewport()
	if main_vp != null:
		sub_viewport.world_3d = main_vp.world_3d
	feed_camera.make_current()
	feed_rect.texture = sub_viewport.get_texture()
	sub_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	GameManager.set_game_state(GameManager.GameState.VIEWING_CAMERAS)
	_select_camera(_current_index)
	controls_label.text = _source_name + "   |   [A / ←] Anterior   |   [D / →] Siguiente   |   [ESPACIO / ESC] Salir"

func close_monitor() -> void:
	if not _is_open:
		return
	_is_open = false
	panel_root.visible = false
	sub_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if GameManager.current_state == GameManager.GameState.VIEWING_CAMERAS:
		GameManager.set_game_state(GameManager.GameState.PLAYING)

func next_camera() -> void:
	if _cameras.is_empty():
		return
	_current_index = (_current_index + 1) % _cameras.size()
	_select_camera(_current_index)

func prev_camera() -> void:
	if _cameras.is_empty():
		return
	_current_index = (_current_index - 1 + _cameras.size()) % _cameras.size()
	_select_camera(_current_index)

func _select_camera(index: int) -> void:
	if index < 0 or index >= _cameras.size():
		return
	var cam: SecurityCamera = _cameras[index]
	feed_camera.global_transform = cam.get_view_transform()
	cam_title_label.text = cam.camera_id + "  —  " + cam.room_name.to_upper()

func _process(delta: float) -> void:
	if not _is_open or _cameras.is_empty():
		return

	feed_camera.global_transform = _cameras[_current_index].get_view_transform()
	var phase: String = "NOCHE" if GameManager.is_night else "DÍA"
	timestamp_label.text = GameManager.get_formatted_time() + "  [" + phase + "]"

	_blink_time += delta
	rec_label.visible = fmod(_blink_time, 1.2) < 0.75
	static_rect.color.a = 0.06 + absf(sin(_blink_time * 19.0)) * 0.07

func _unhandled_input(event: InputEvent) -> void:
	if not _is_open:
		return
	# Ignore the same-frame Spacebar press that opened the monitor
	if Engine.get_process_frames() <= _opened_frame:
		return

	if event.is_action_pressed("camera_next"):
		next_camera()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("camera_prev"):
		prev_camera()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("exit_ui") or event.is_action_pressed("interact"):
		close_monitor()
		get_viewport().set_input_as_handled()
