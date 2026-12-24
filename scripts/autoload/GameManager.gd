extends Node

enum GameState { PLAYING, HIDING, VIEWING_CAMERAS, CUTSCENE, CAUGHT, ESCAPED }
enum AlertLevel { CALM, SUSPICIOUS, INSISTENT_SEARCH }

const FAMILY_ROLES: Array[String] = ["mother", "son", "daughter", "dog", "father"]
const TOTAL_ZOMBIES: int = 4

signal state_changed(new_state: GameState)
signal alert_level_changed(new_level: AlertLevel)
signal time_updated(hour: int, minute: int, is_night: bool)
signal basement_escape_discovered()
signal noise_emitted(position: Vector3, radius: float, source: String)
signal inventory_changed(inventory: Dictionary)
signal notes_changed(notes: Array[Dictionary])
signal status_message_requested(message: String, duration: float)
signal monologue_requested(line: String, duration: float)
signal front_door_lock_changed(lock_name: String, unlocked: bool)
signal enemy_killed(role: String, display_name: String, total_kills: int)
signal all_family_killed()
signal all_zombies_killed()
signal all_ritual_candles_out()
signal drose_enraged_changed(enraged: bool)
signal ritual_updated()
signal fullscreen_changed(is_full: bool)
signal machete_picked_up()
signal father_camera_changed(cam_id: String, room_name: String, active: bool)
signal secret_room_opened()
signal controls_changed()

const CONTROLS_CONFIG_PATH: String = "user://controls.cfg"
const REMAPPABLE_ACTIONS: Array[Dictionary] = [
	{ "action": "move_forward", "label": "Avanzar" },
	{ "action": "move_back", "label": "Retroceder" },
	{ "action": "move_left", "label": "Izquierda" },
	{ "action": "move_right", "label": "Derecha" },
	{ "action": "sprint", "label": "Correr" },
	{ "action": "crouch", "label": "Agacharse" },
	{ "action": "interact", "label": "Interactuar / Abrir" },
	{ "action": "attack", "label": "Atacar" },
	{ "action": "flashlight", "label": "Linterna" },
	{ "action": "toggle_inventory", "label": "Inventario" },
	{ "action": "toggle_notes", "label": "Notas" },
	{ "action": "pause_game", "label": "Pausa" },
	{ "action": "camera_prev", "label": "Cámara anterior" },
	{ "action": "camera_next", "label": "Cámara siguiente" },
]

@export var game_minutes_per_real_second: float = 1.0

var current_state: GameState = GameState.PLAYING
var alert_level: AlertLevel = AlertLevel.CALM
var basement_escaped: bool = false
var caught_by: String = ""
var killed_enemies: Array[String] = []
var kill_count: int = 0
var zombies_awakened: bool = false
var zombies_spawned: bool = false
var zombies_killed_count: int = 0
var all_revived_killed: bool = false
var drose_awakened: bool = false
var drose_weakened: bool = false
var drose_enraged_chase: bool = false
var drose_banished: bool = false
var house_shake_intensity: float = 0.0
var drose_blackout_active: bool = false
var drose_electrical_destroyed: bool = false
var ritual_passage_unlocked: bool = false
var ritual_candles_total: int = 7
var ritual_candles_extinguished: int = 0
var ritual_book_burned: bool = false
var knife_kills_left: int = 2
var _windowed_size: Vector2i = Vector2i(1280, 720)
var _windowed_pos: Vector2i = Vector2i(100, 60)
var _has_saved_window_rect: bool = false
var knife_broken: bool = false
var collected_ever: Dictionary = {}
var father_monitoring_cameras: bool = false
var father_active_camera_id: String = ""
var father_active_camera_room: String = ""
var secret_room_was_opened: bool = false

var _dialogue_player: AudioStreamPlayer = null
var _dialogue_stream: AudioStreamWAV = null
var _dialogue_tween: Tween = null

var minutes_in_day: float = 1320.0 # 22:00
var current_hour: int = 22
var current_minute: int = 0
var is_night: bool = true

var inventory: Dictionary = {
	"flashlight": true,
	"keys": false,
	"bolt_cutters": false,
	"fuse": false,
	"spare_fuse": false,
	"crowbar": false,
	"knife": false,
	"machete": false,
	"shovel": false,
	"ritual_book": false
}

var collected_notes: Array[Dictionary] = []

var front_door_locks: Dictionary = {
	"padlock": true,
	"key_lock": true,
	"electrical_panel": true
}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_input_map()
	_setup_dialogue_audio()
	_sync_clock_fields()
	time_updated.emit(current_hour, current_minute, is_night)
	alert_level_changed.emit(alert_level)
	inventory_changed.emit(inventory)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fullscreen"):
		toggle_fullscreen()
		var vp: Viewport = get_viewport()
		if vp != null:
			vp.set_input_as_handled()
		return
	if event is InputEventKey:
		var k: InputEventKey = event as InputEventKey
		if k.pressed and not k.echo and k.alt_pressed and (k.keycode == KEY_ENTER or k.physical_keycode == KEY_ENTER):
			toggle_fullscreen()
			var vp2: Viewport = get_viewport()
			if vp2 != null:
				vp2.set_input_as_handled()

func is_fullscreen() -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	var win: Window = get_window()
	if win != null and (win.mode == Window.MODE_FULLSCREEN or win.mode == Window.MODE_EXCLUSIVE_FULLSCREEN):
		return true
	var mode: int = DisplayServer.window_get_mode()
	return mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN

func toggle_fullscreen() -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	if Engine.has_method("is_embedded_in_editor") and bool(Engine.call("is_embedded_in_editor")):
		show_message("Ventana incrustada en Godot: reinicia con F5 para usar Pantalla Completa.", 4.5)
		return false
	var win: Window = get_window()
	var next_full: bool = not is_fullscreen()
	if next_full:
		if win != null:
			_windowed_size = win.size
			_windowed_pos = win.position
			_has_saved_window_rect = true
			win.mode = Window.MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		if win != null:
			win.mode = Window.MODE_WINDOWED
			win.borderless = false
			if _has_saved_window_rect and _windowed_size.x >= 640 and _windowed_size.y >= 360:
				win.size = _windowed_size
				win.position = _windowed_pos
			else:
				win.size = Vector2i(1280, 720)
	fullscreen_changed.emit(next_full)
	return next_full

func _process(delta: float) -> void:
	if get_tree().paused or current_state == GameState.CAUGHT or current_state == GameState.ESCAPED or current_state == GameState.CUTSCENE:
		return

	var prev_minute: int = current_minute
	minutes_in_day += delta * game_minutes_per_real_second
	if minutes_in_day >= 1440.0:
		minutes_in_day -= 1440.0

	_sync_clock_fields()
	if current_minute != prev_minute:
		time_updated.emit(current_hour, current_minute, is_night)

func _sync_clock_fields() -> void:
	var total_minutes: int = int(floor(minutes_in_day)) % 1440
	current_hour = total_minutes / 60
	current_minute = total_minutes % 60
	is_night = current_hour >= 20 or current_hour < 6

func set_game_state(new_state: GameState) -> void:
	if current_state == new_state:
		return
	current_state = new_state
	state_changed.emit(current_state)

func reset_for_new_game() -> void:
	current_state = GameState.PLAYING
	alert_level = AlertLevel.CALM
	basement_escaped = false
	caught_by = ""
	killed_enemies.clear()
	kill_count = 0
	zombies_awakened = false
	zombies_spawned = false
	zombies_killed_count = 0
	all_revived_killed = false
	drose_awakened = false
	drose_weakened = false
	drose_enraged_chase = false
	drose_banished = false
	house_shake_intensity = 0.0
	drose_blackout_active = false
	drose_electrical_destroyed = false
	ritual_passage_unlocked = false
	ritual_candles_total = 7
	ritual_candles_extinguished = 0
	ritual_book_burned = false
	knife_kills_left = 2
	knife_broken = false
	collected_ever.clear()
	father_monitoring_cameras = false
	father_active_camera_id = ""
	father_active_camera_room = ""
	secret_room_was_opened = false
	father_camera_changed.emit("", "", false)
	minutes_in_day = 1320.0
	_sync_clock_fields()
	inventory = {
		"flashlight": true,
		"keys": false,
		"bolt_cutters": false,
		"fuse": false,
		"spare_fuse": false,
		"crowbar": false,
		"knife": false,
		"machete": false,
		"shovel": false,
		"ritual_book": false
	}
	collected_notes.clear()
	front_door_locks = {
		"padlock": true,
		"key_lock": true,
		"electrical_panel": true
	}
	time_updated.emit(current_hour, current_minute, is_night)
	alert_level_changed.emit(alert_level)
	inventory_changed.emit(inventory)
	notes_changed.emit(collected_notes)
	for lock_name: String in front_door_locks.keys():
		front_door_lock_changed.emit(lock_name, false)
	state_changed.emit(current_state)

func set_alert_level(new_level: AlertLevel) -> void:
	if alert_level == new_level:
		return
	alert_level = new_level
	alert_level_changed.emit(alert_level)

func get_alert_label() -> String:
	match alert_level:
		AlertLevel.CALM:
			return "CALMA"
		AlertLevel.SUSPICIOUS:
			return "SOSPECHA"
		AlertLevel.INSISTENT_SEARCH:
			return "BUSQUEDA INSISTENTE"
	return "CALMA"

func get_formatted_time() -> String:
	return "%02d:%02d" % [current_hour, current_minute]

func get_day_progress() -> float:
	return clampf(minutes_in_day / 1440.0, 0.0, 1.0)

func emit_noise(pos: Vector3, radius: float, source: String) -> void:
	noise_emitted.emit(pos, radius, source)

func notify_basement_escape_discovered() -> void:
	basement_escaped = true
	set_alert_level(AlertLevel.INSISTENT_SEARCH)
	basement_escape_discovered.emit()
	show_message("¡La familia descubrió que escapaste del sótano!", 4.5)

func add_item(item_id: String) -> void:
	if not inventory.has(item_id):
		return
	inventory[item_id] = true
	collected_ever[item_id] = true
	inventory_changed.emit(inventory)
	if item_id == "machete":
		machete_picked_up.emit()

func was_item_collected(item_id: String) -> bool:
	return bool(inventory.get(item_id, false)) or bool(collected_ever.get(item_id, false))

func consume_knife_kill() -> bool:
	# Returns true if the knife broke after reaching its 2-kill limit
	if not has_item("knife") or knife_broken:
		return false
	knife_kills_left = maxi(0, knife_kills_left - 1)
	if knife_kills_left <= 0:
		knife_broken = true
		inventory["knife"] = false
		inventory_changed.emit(inventory)
		return true
	return false

func set_father_camera_feed(cam_id: String, room_name: String, active: bool) -> void:
	father_monitoring_cameras = active
	father_active_camera_id = cam_id if active else ""
	father_active_camera_room = room_name if active else ""
	father_camera_changed.emit(father_active_camera_id, father_active_camera_room, active)

func notify_secret_room_opened() -> void:
	if secret_room_was_opened:
		return
	secret_room_was_opened = true
	secret_room_opened.emit()

func has_item(item_id: String) -> bool:
	return bool(inventory.get(item_id, false))

func consume_item(item_id: String) -> bool:
	if not has_item(item_id):
		return false
	inventory[item_id] = false
	inventory_changed.emit(inventory)
	return true

func add_note(note_id: String, title: String, body: String) -> bool:
	if note_id.is_empty():
		return false
	for existing: Dictionary in collected_notes:
		if str(existing.get("id", "")) == note_id:
			return false
	collected_notes.append({
		"id": note_id,
		"title": title,
		"body": body
	})
	notes_changed.emit(collected_notes)
	show_message("Nota guardada: " + title + " (Pulsa [N] para leer)", 4.0)
	return true

func get_collected_notes() -> Array[Dictionary]:
	return collected_notes

func unlock_front_door_lock(lock_name: String) -> bool:
	if not front_door_locks.has(lock_name):
		return false
	if not bool(front_door_locks[lock_name]):
		return false
	front_door_locks[lock_name] = false
	front_door_lock_changed.emit(lock_name, true)
	return true

func is_front_door_unlocked() -> bool:
	for lock_key: Variant in front_door_locks.keys():
		if bool(front_door_locks[lock_key]):
			return false
	return true

func get_remaining_locks_text() -> String:
	var missing: Array[String] = []
	if bool(front_door_locks.get("padlock", false)):
		missing.append("Candado (Cortacadenas)")
	if bool(front_door_locks.get("key_lock", false)):
		missing.append("Cerradura (Llave Maestra — la tiene el Padre)" if not killed_enemies.has("father") and not has_item("keys") else "Cerradura (Llave Maestra)")
	if bool(front_door_locks.get("electrical_panel", false)):
		if drose_electrical_destroyed:
			if has_item("spare_fuse"):
				missing.append("Panel quemado (Usar Fusible de Emergencia)")
			else:
				missing.append("Sistema eléctrico destruido por Drosé (Pasadizo secreto)")
		else:
			missing.append("Panel eléctrico (Fusible)")
	if missing.is_empty():
		return "Desbloqueada"
	return ", ".join(missing)

func break_front_door_electrical() -> void:
	drose_electrical_destroyed = true
	front_door_locks["electrical_panel"] = true
	if bool(inventory.get("fuse", false)):
		inventory["fuse"] = false
		inventory_changed.emit(inventory)
	front_door_lock_changed.emit("electrical_panel", false)

func extinguish_ritual_candle() -> int:
	ritual_candles_extinguished = mini(ritual_candles_total, ritual_candles_extinguished + 1)
	ritual_updated.emit()
	if ritual_candles_extinguished >= ritual_candles_total and not drose_weakened:
		drose_weakened = true
		all_ritual_candles_out.emit()
	return ritual_candles_extinguished

func show_message(message: String, duration: float = 3.5) -> void:
	status_message_requested.emit(message, duration)

func play_monologue(line: String, duration: float = 5.0) -> void:
	monologue_requested.emit(line, duration)

func _setup_dialogue_audio() -> void:
	_dialogue_player = AudioStreamPlayer.new()
	_dialogue_player.name = "DialogueAudio"
	_dialogue_player.volume_db = -8.0
	add_child(_dialogue_player)
	var sr: int = 22050
	var dur: float = 0.065
	var total: int = int(sr * dur)
	var data: PackedByteArray = PackedByteArray()
	data.resize(total * 2)
	for i: int in range(total):
		var t: float = float(i) / float(sr)
		var env: float = sin(PI * clampf(t / dur, 0.0, 1.0))
		var base_f: float = 165.0 + sin(TAU * 18.0 * t) * 22.0
		var s: float = (sin(TAU * base_f * t) * 0.65 + sin(TAU * base_f * 2.0 * t) * 0.25) * env * 0.72
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 32767.0))
	_dialogue_stream = AudioStreamWAV.new()
	_dialogue_stream.format = AudioStreamWAV.FORMAT_16_BITS
	_dialogue_stream.mix_rate = sr
	_dialogue_stream.stereo = false
	_dialogue_stream.data = data

func play_dialogue_sound(pitch_scale: float = 1.0, syllables: int = 5) -> void:
	if _dialogue_player == null or _dialogue_stream == null:
		return
	if _dialogue_tween != null and _dialogue_tween.is_valid():
		_dialogue_tween.kill()
	var count: int = clampi(syllables, 2, 10)
	_dialogue_tween = create_tween()
	for _i: int in range(count):
		_dialogue_tween.tween_callback(func() -> void:
			_dialogue_player.stream = _dialogue_stream
			_dialogue_player.pitch_scale = pitch_scale * randf_range(0.86, 1.16)
			_dialogue_player.play()
		)
		_dialogue_tween.tween_interval(0.075)

func break_machete() -> bool:
	if not has_item("machete"):
		return false
	inventory["machete"] = false
	inventory_changed.emit(inventory)
	return true

func has_melee_weapon() -> bool:
	return has_item("shovel") or has_item("machete") or has_item("knife")

func get_equipped_weapon() -> String:
	if has_item("shovel"):
		return "shovel"
	if has_item("machete"):
		return "machete"
	if has_item("knife"):
		return "knife"
	return ""

func register_enemy_killed(role: String, enemy_display_name: String) -> void:
	if role.is_empty():
		return
	if role == "zombie":
		zombies_killed_count += 1
		enemy_killed.emit(role, enemy_display_name, kill_count + zombies_killed_count)
		_check_drose_awakening_condition()
		return
	if not FAMILY_ROLES.has(role):
		return
	if not killed_enemies.has(role):
		killed_enemies.append(role)
		kill_count = killed_enemies.size()
		enemy_killed.emit(role, enemy_display_name, kill_count)
	if role == "father" and not zombies_awakened:
		zombies_awakened = true
		all_family_killed.emit()
		return
	_check_drose_awakening_condition()

func _check_drose_awakening_condition() -> void:
	if drose_awakened or not zombies_awakened:
		return
	if not are_all_family_killed():
		return
	if zombies_killed_count < TOTAL_ZOMBIES:
		if not zombies_spawned or _has_any_living_mortal_enemy():
			return
	elif _has_any_living_mortal_enemy():
		return
	all_revived_killed = true
	drose_awakened = true
	all_zombies_killed.emit()

func _has_any_living_mortal_enemy() -> bool:
	if get_tree() == null:
		return false
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		if node == null or not is_instance_valid(node):
			continue
		var r: String = str(node.get("enemy_role"))
		if r == "drose" or r.is_empty():
			continue
		if node.has_method("is_alive") and bool(node.call("is_alive")):
			return true
	return false

func are_all_family_killed() -> bool:
	for r: String in FAMILY_ROLES:
		if not killed_enemies.has(r):
			return false
	return true

func is_enemy_killed(role: String) -> bool:
	return killed_enemies.has(role)

func _ensure_input_map() -> void:
	_apply_default_input_map()
	load_saved_controls()

func _apply_default_input_map() -> void:
	var key_bindings: Dictionary = {
		"move_forward": [KEY_W],
		"move_back": [KEY_S],
		"move_left": [KEY_A],
		"move_right": [KEY_D],
		"sprint": [KEY_SHIFT],
		"crouch": [KEY_CTRL, KEY_C],
		"interact": [KEY_SPACE],
		"attack": [KEY_F],
		"camera_next": [KEY_RIGHT, KEY_D],
		"camera_prev": [KEY_LEFT, KEY_A],
		"exit_ui": [KEY_ESCAPE, KEY_TAB],
		"toggle_inventory": [KEY_I],
		"toggle_notes": [KEY_N],
		"pause_game": [KEY_P],
		"toggle_debug": [KEY_F3],
		"toggle_fullscreen": [KEY_F11]
	}

	var joy_buttons: Dictionary = {
		"sprint": [JOY_BUTTON_LEFT_STICK],
		"crouch": [JOY_BUTTON_B],
		"interact": [JOY_BUTTON_A],
		"attack": [JOY_BUTTON_X],
		"flashlight": [JOY_BUTTON_Y],
		"toggle_inventory": [JOY_BUTTON_DPAD_UP],
		"toggle_notes": [JOY_BUTTON_DPAD_DOWN],
		"pause_game": [JOY_BUTTON_START],
		"exit_ui": [JOY_BUTTON_BACK],
		"camera_next": [JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_DPAD_RIGHT],
		"camera_prev": [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_DPAD_LEFT],
	}

	var joy_axes: Dictionary = {
		"move_forward": [JOY_AXIS_LEFT_Y, -1.0],
		"move_back": [JOY_AXIS_LEFT_Y, 1.0],
		"move_left": [JOY_AXIS_LEFT_X, -1.0],
		"move_right": [JOY_AXIS_LEFT_X, 1.0],
		"attack": [JOY_AXIS_TRIGGER_RIGHT, 1.0],
	}

	for action_name: String in key_bindings.keys():
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name, 0.25)
		InputMap.action_erase_events(action_name)
		var key_codes: Array = key_bindings[action_name]
		for key_code: Variant in key_codes:
			var event: InputEventKey = InputEventKey.new()
			event.physical_keycode = int(key_code) as Key
			InputMap.action_add_event(action_name, event)

	if not InputMap.has_action("flashlight"):
		InputMap.add_action("flashlight", 0.25)
	InputMap.action_erase_events("flashlight")
	var rmb_event: InputEventMouseButton = InputEventMouseButton.new()
	rmb_event.button_index = MOUSE_BUTTON_RIGHT
	InputMap.action_add_event("flashlight", rmb_event)

	var lmb_event: InputEventMouseButton = InputEventMouseButton.new()
	lmb_event.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("attack", lmb_event)

	for action_name: String in joy_buttons.keys():
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name, 0.25)
		var btns: Array = joy_buttons[action_name]
		for b: Variant in btns:
			var jbtn: InputEventJoypadButton = InputEventJoypadButton.new()
			jbtn.button_index = int(b) as JoyButton
			InputMap.action_add_event(action_name, jbtn)

	for action_name: String in joy_axes.keys():
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name, 0.25)
		var ax_pair: Array = joy_axes[action_name]
		var jmot: InputEventJoypadMotion = InputEventJoypadMotion.new()
		jmot.axis = int(ax_pair[0]) as JoyAxis
		jmot.axis_value = float(ax_pair[1])
		InputMap.action_add_event(action_name, jmot)

func get_remappable_actions() -> Array[Dictionary]:
	return REMAPPABLE_ACTIONS

func is_joypad_event(ev: InputEvent) -> bool:
	return ev is InputEventJoypadButton or ev is InputEventJoypadMotion

func format_input_event(ev: InputEvent) -> String:
	if ev is InputEventKey:
		var k: InputEventKey = ev as InputEventKey
		var code: Key = k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode
		if code == KEY_SPACE:
			return "ESPACIO"
		if code == KEY_SHIFT:
			return "SHIFT"
		if code == KEY_CTRL:
			return "CTRL"
		if code == KEY_ESCAPE:
			return "ESC"
		if code == KEY_TAB:
			return "TAB"
		if code == KEY_LEFT:
			return "←"
		if code == KEY_RIGHT:
			return "→"
		if code == KEY_UP:
			return "↑"
		if code == KEY_DOWN:
			return "↓"
		return OS.get_keycode_string(code).to_upper()
	if ev is InputEventMouseButton:
		var mb: InputEventMouseButton = ev as InputEventMouseButton
		match mb.button_index:
			MOUSE_BUTTON_LEFT:
				return "Clic Izq"
			MOUSE_BUTTON_RIGHT:
				return "Clic Der"
			MOUSE_BUTTON_MIDDLE:
				return "Clic Rueda"
			_:
				return "Ratón " + str(mb.button_index)
	if ev is InputEventJoypadButton:
		var jb: InputEventJoypadButton = ev as InputEventJoypadButton
		match jb.button_index:
			JOY_BUTTON_A:
				return "✕ (X)"
			JOY_BUTTON_B:
				return "○ (Círculo)"
			JOY_BUTTON_X:
				return "□ (Cuadrado)"
			JOY_BUTTON_Y:
				return "△ (Triángulo)"
			JOY_BUTTON_LEFT_SHOULDER:
				return "L1"
			JOY_BUTTON_RIGHT_SHOULDER:
				return "R1"
			JOY_BUTTON_LEFT_STICK:
				return "L3"
			JOY_BUTTON_RIGHT_STICK:
				return "R3"
			JOY_BUTTON_START:
				return "Options"
			JOY_BUTTON_BACK:
				return "Share"
			JOY_BUTTON_DPAD_UP:
				return "D-Pad ↑"
			JOY_BUTTON_DPAD_DOWN:
				return "D-Pad ↓"
			JOY_BUTTON_DPAD_LEFT:
				return "D-Pad ←"
			JOY_BUTTON_DPAD_RIGHT:
				return "D-Pad →"
			_:
				return "Btn " + str(jb.button_index)
	if ev is InputEventJoypadMotion:
		var jm: InputEventJoypadMotion = ev as InputEventJoypadMotion
		var sign_str: String = "+" if jm.axis_value >= 0.0 else "-"
		match jm.axis:
			JOY_AXIS_LEFT_Y:
				return "Stick Izq ↑" if jm.axis_value < 0.0 else "Stick Izq ↓"
			JOY_AXIS_LEFT_X:
				return "Stick Izq ←" if jm.axis_value < 0.0 else "Stick Izq →"
			JOY_AXIS_RIGHT_Y:
				return "Stick Der ↑" if jm.axis_value < 0.0 else "Stick Der ↓"
			JOY_AXIS_RIGHT_X:
				return "Stick Der ←" if jm.axis_value < 0.0 else "Stick Der →"
			JOY_AXIS_TRIGGER_LEFT:
				return "L2"
			JOY_AXIS_TRIGGER_RIGHT:
				return "R2"
			_:
				return "Eje " + str(jm.axis) + sign_str
	return "?"

func get_action_binding_text(action_name: String, for_joypad: bool) -> String:
	if not InputMap.has_action(action_name):
		return "—"
	var parts: Array[String] = []
	for ev: InputEvent in InputMap.action_get_events(action_name):
		if is_joypad_event(ev) == for_joypad:
			var label: String = format_input_event(ev)
			if not parts.has(label):
				parts.append(label)
	if parts.is_empty():
		return "—"
	return " / ".join(parts)

func rebind_action(action_name: String, new_event: InputEvent, slot_is_joypad: bool) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name, 0.25)
	var kept: Array[InputEvent] = []
	for existing: InputEvent in InputMap.action_get_events(action_name):
		if is_joypad_event(existing) != slot_is_joypad:
			kept.append(existing)
	InputMap.action_erase_events(action_name)
	for ev: InputEvent in kept:
		InputMap.action_add_event(action_name, ev)
	InputMap.action_add_event(action_name, new_event)
	save_controls()
	controls_changed.emit()

func reset_controls_to_default() -> void:
	_apply_default_input_map()
	if FileAccess.file_exists(CONTROLS_CONFIG_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CONTROLS_CONFIG_PATH))
	controls_changed.emit()

func save_controls() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	for entry: Dictionary in REMAPPABLE_ACTIONS:
		var act: String = str(entry["action"])
		var serialized: Array = []
		if InputMap.has_action(act):
			for ev: InputEvent in InputMap.action_get_events(act):
				if ev is InputEventKey:
					var k: InputEventKey = ev as InputEventKey
					serialized.append({ "t": "key", "c": int(k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode) })
				elif ev is InputEventMouseButton:
					var mb: InputEventMouseButton = ev as InputEventMouseButton
					serialized.append({ "t": "mb", "b": int(mb.button_index) })
				elif ev is InputEventJoypadButton:
					var jb: InputEventJoypadButton = ev as InputEventJoypadButton
					serialized.append({ "t": "jb", "b": int(jb.button_index) })
				elif ev is InputEventJoypadMotion:
					var jm: InputEventJoypadMotion = ev as InputEventJoypadMotion
					serialized.append({ "t": "jm", "a": int(jm.axis), "v": 1.0 if jm.axis_value >= 0.0 else -1.0 })
		cfg.set_value("bindings", act, serialized)
	cfg.save(CONTROLS_CONFIG_PATH)

func load_saved_controls() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(CONTROLS_CONFIG_PATH) != OK:
		return
	for entry: Dictionary in REMAPPABLE_ACTIONS:
		var act: String = str(entry["action"])
		if not cfg.has_section_key("bindings", act):
			continue
		var raw: Variant = cfg.get_value("bindings", act, [])
		if not (raw is Array) or (raw as Array).is_empty():
			continue
		if not InputMap.has_action(act):
			InputMap.add_action(act, 0.25)
		InputMap.action_erase_events(act)
		for item: Variant in raw as Array:
			if not (item is Dictionary):
				continue
			var d: Dictionary = item as Dictionary
			var t: String = str(d.get("t", ""))
			if t == "key":
				var k: InputEventKey = InputEventKey.new()
				k.physical_keycode = int(d.get("c", 0)) as Key
				InputMap.action_add_event(act, k)
			elif t == "mb":
				var mb: InputEventMouseButton = InputEventMouseButton.new()
				mb.button_index = int(d.get("b", 1)) as MouseButton
				InputMap.action_add_event(act, mb)
			elif t == "jb":
				var jb: InputEventJoypadButton = InputEventJoypadButton.new()
				jb.button_index = int(d.get("b", 0)) as JoyButton
				InputMap.action_add_event(act, jb)
			elif t == "jm":
				var jm: InputEventJoypadMotion = InputEventJoypadMotion.new()
				jm.axis = int(d.get("a", 0)) as JoyAxis
				jm.axis_value = float(d.get("v", 1.0))
				InputMap.action_add_event(act, jm)
