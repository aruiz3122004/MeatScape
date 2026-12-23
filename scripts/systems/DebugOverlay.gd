class_name DebugOverlay
extends CanvasLayer

var _label: Label = null
var _update_timer: float = 0.0

func _ready() -> void:
	layer = 100
	visible = false
	_label = Label.new()
	_label.name = "StatsLabel"
	_label.offset_left = 14.0
	_label.offset_top = 14.0
	_label.offset_right = 340.0
	_label.offset_bottom = 160.0
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override("font_size", 13)
	_label.add_theme_color_override("font_color", Color(0.85, 1.0, 0.72, 0.95))
	_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.95))
	_label.add_theme_constant_override("shadow_offset_x", 1)
	_label.add_theme_constant_override("shadow_offset_y", 1)
	add_child(_label)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_debug"):
		visible = not visible
		if visible:
			_refresh_stats()

func _process(delta: float) -> void:
	if not visible:
		return
	_update_timer -= delta
	if _update_timer <= 0.0:
		_update_timer = 0.25
		_refresh_stats()

func _refresh_stats() -> void:
	var fps: int = int(Engine.get_frames_per_second())
	var draws: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var objs: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	var mem_mb: float = Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	var vram_mb: float = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
	_label.text = "FPS: %d\nDraw Calls: %d\nObjects: %d\nStatic RAM: %.1f MB\nVRAM: %.1f MB" % [fps, draws, objs, mem_mb, vram_mb]
