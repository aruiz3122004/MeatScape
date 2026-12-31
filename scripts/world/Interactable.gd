class_name Interactable
extends StaticBody3D

@export var prompt_text: String = "[ESPACIO] Interactuar"
@export var interaction_type: String = "info"
@export var info_message: String = ""
@export var item_id: String = ""
@export var note_id: String = ""
@export var note_title: String = ""
@export var note_body: String = ""
@export var image_path: String = ""
@export var door_pivot_path: NodePath
@export var open_angle_deg: float = 95.0
@export var slide_offset: Vector3 = Vector3(0.0, 0.0, -1.8)

var _is_open: bool = false
var _is_unlatched: bool = false
var _tv_on: bool = false
var _closed_rot_y: float = 0.0
var _closed_pos: Vector3 = Vector3.ZERO
var _target_node: Node3D = null
var _secret_boards: Node3D = null
var _secret_boards_removed: bool = false
var silent_pickup: bool = false

const SECRET_WALL_HOLD_SECONDS: float = 7.0

func _ready() -> void:
	add_to_group("interactable")
	if not door_pivot_path.is_empty():
		var candidate: Node = get_node_or_null(door_pivot_path)
		if candidate is Node3D:
			_target_node = candidate
	if _target_node == null and get_parent() is Node3D:
		_target_node = get_parent() as Node3D
	if _target_node != null:
		_closed_rot_y = _target_node.rotation.y
		_closed_pos = _target_node.position
	if interaction_type == "secret_wall":
		call_deferred("_build_secret_wall_boards")

func _build_secret_wall_boards() -> void:
	if _target_node == null or _target_node.get_node_or_null("SecretWallBoards") != null:
		return
	_secret_boards = Node3D.new()
	_secret_boards.name = "SecretWallBoards"
	_target_node.add_child(_secret_boards)

	var plank_mat: StandardMaterial3D = StandardMaterial3D.new()
	plank_mat.albedo_color = Color(0.32, 0.21, 0.12, 1.0)
	plank_mat.roughness = 0.94

	var plank_alt_mat: StandardMaterial3D = StandardMaterial3D.new()
	plank_alt_mat.albedo_color = Color(0.26, 0.17, 0.10, 1.0)
	plank_alt_mat.roughness = 0.96

	var nail_mat: StandardMaterial3D = StandardMaterial3D.new()
	nail_mat.albedo_color = Color(0.16, 0.14, 0.13, 1.0)
	nail_mat.metallic = 0.78
	nail_mat.roughness = 0.55

	# Nailed wooden planks across both faces so it clearly reads as boarded shut
	var plank_specs: Array[Dictionary] = [
		{ "y": 1.82, "z": 0.0, "len": 1.98, "tilt": 4.5, "alt": false },
		{ "y": 1.24, "z": 0.0, "len": 2.02, "tilt": -6.0, "alt": true },
		{ "y": 0.68, "z": 0.0, "len": 1.96, "tilt": 3.0, "alt": false },
		{ "y": 1.26, "z": 0.0, "len": 2.18, "tilt": 36.0, "alt": true },
	]
	for face_sign: float in [1.0, -1.0]:
		var fx: float = face_sign * 0.175
		for spec: Dictionary in plank_specs:
			var board: MeshInstance3D = MeshInstance3D.new()
			var bm: BoxMesh = BoxMesh.new()
			bm.size = Vector3(0.055, 0.165, float(spec["len"]))
			board.mesh = bm
			board.material_override = plank_alt_mat if bool(spec["alt"]) else plank_mat
			board.position = Vector3(fx, float(spec["y"]), float(spec["z"]))
			board.rotation_degrees = Vector3(float(spec["tilt"]), 0.0, 0.0)
			_secret_boards.add_child(board)

			# Rusty nail heads at both ends of each plank
			for nz: float in [-0.78, 0.78]:
				var nail: MeshInstance3D = MeshInstance3D.new()
				var nm: CylinderMesh = CylinderMesh.new()
				nm.top_radius = 0.018
				nm.bottom_radius = 0.018
				nm.height = 0.025
				nail.mesh = nm
				nail.material_override = nail_mat
				nail.position = Vector3(face_sign * 0.032, 0.0, nz)
				nail.rotation_degrees = Vector3(0.0, 0.0, 90.0)
				board.add_child(nail)

func _remove_secret_boards() -> void:
	_secret_boards_removed = true
	if _secret_boards != null and is_instance_valid(_secret_boards):
		_secret_boards.visible = false

func get_hold_duration() -> float:
	if interaction_type == "secret_wall" and not _is_open and not _secret_boards_removed and GameManager.has_item("crowbar"):
		return SECRET_WALL_HOLD_SECONDS
	return 0.0

func requires_hold_interact() -> bool:
	return get_hold_duration() > 0.0

func complete_hold_interact(_player: Node3D) -> void:
	if interaction_type == "secret_wall":
		_remove_secret_boards()
		_handle_secret_wall()

func is_open_state() -> bool:
	return _is_open

func force_open() -> void:
	# Used by family AI to push doors open while navigating the house.
	# Never allow AI to bypass the crowbar requirement on the secret wall!
	if _is_open:
		return
	match interaction_type:
		"door":
			_toggle_hinge(true)
		"basement_door":
			_is_unlatched = true
			_toggle_hinge(true)

func force_open_secret_wall() -> void:
	if _is_open or interaction_type != "secret_wall":
		return
	_remove_secret_boards()
	_is_open = true
	if _target_node != null:
		var target_pos: Vector3 = _closed_pos + slide_offset
		var tween: Tween = create_tween()
		tween.tween_property(_target_node, "position", target_pos, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func get_prompt() -> String:
	match interaction_type:
		"basement_door":
			if not _is_unlatched:
				return "[ESPACIO] Quitar seguro y abrir puerta del sótano"
			return "[ESPACIO] Cerrar puerta del sótano" if _is_open else "[ESPACIO] Abrir puerta del sótano"
		"door":
			return "[ESPACIO] Cerrar puerta" if _is_open else "[ESPACIO] Abrir puerta"
		"front_door":
			if GameManager.is_front_door_unlocked():
				return "[ESPACIO] Escapar por la Puerta Principal"
			return "[ESPACIO] Puerta Principal (" + GameManager.get_remaining_locks_text() + ")"
		"tv_news":
			return "[ESPACIO] Apagar televisor" if _tv_on else "[ESPACIO] Encender televisor (Noticias)"
		"camera_monitor":
			return "[ESPACIO] Revisar monitor de cámaras"
		"attic_pc":
			return "[ESPACIO] Encender PC antiguo (Cámaras)"
		"secret_wall":
			if _is_open:
				return "[ESPACIO] Cerrar pasadizo secreto"
			if _secret_boards_removed:
				return "[ESPACIO] Abrir pasadizo secreto"
			if GameManager.has_item("crowbar"):
				return "[Mantén ESPACIO] Quitar las tablas con la palanca (7s)"
			return "[ESPACIO] Asegurado con tablas (Necesitas una palanca)"
		"pickup":
			return prompt_text
		"ritual_candle":
			return "[ESPACIO] Apagar vela del ritual"
		"ritual_book":
			return "[ESPACIO] Tomar el Libro del Ritual"
		"ritual_fireplace":
			if not GameManager.drose_awakened:
				return "[ESPACIO] Chimenea encendida"
			if not GameManager.has_item("ritual_book"):
				return "[ESPACIO] Chimenea (Necesitas el Libro del Ritual)"
			if GameManager.ritual_candles_extinguished < GameManager.ritual_candles_total:
				var left: int = GameManager.ritual_candles_total - GameManager.ritual_candles_extinguished
				return "[ESPACIO] Chimenea (Faltan apagar %d velas)" % left
			return "[ESPACIO] Quemar el Libro del Ritual en la Chimenea"
		_:
			return prompt_text

func interact(_player: Node3D) -> void:
	match interaction_type:
		"basement_door":
			_handle_basement_door()
		"door":
			_handle_door()
		"front_door":
			_handle_front_door()
		"tv_news":
			_handle_tv_news()
		"camera_monitor":
			GameManager.emit_noise(global_position, 2.0, "camera_monitor")
			var cam_sys: Node = get_tree().get_first_node_in_group("camera_system")
			if cam_sys != null and cam_sys.has_method("open_monitor"):
				cam_sys.call("open_monitor", "CUARTO DE CÁMARAS")
			else:
				GameManager.show_message("Monitor CCTV sin conexión.", 3.0)
		"attic_pc":
			GameManager.emit_noise(global_position, 3.0, "attic_pc")
			var pc_cam_sys: Node = get_tree().get_first_node_in_group("camera_system")
			if pc_cam_sys != null and pc_cam_sys.has_method("open_monitor"):
				pc_cam_sys.call("open_monitor", "PC DEL ÁTICO")
			else:
				GameManager.show_message("PC antiguo sin señal de cámaras.", 3.0)
		"secret_wall":
			_handle_secret_wall()
		"pickup":
			_handle_pickup()
		"ritual_candle":
			_handle_ritual_candle()
		"ritual_book":
			_handle_ritual_book()
		"ritual_fireplace":
			_handle_ritual_fireplace()
		"note":
			_handle_note()
		"image_note":
			_handle_image_note(_player)
		_:
			if not info_message.is_empty():
				GameManager.show_message(info_message, 4.0)

func _handle_basement_door() -> void:
	if not _is_unlatched:
		_is_unlatched = true
		GameManager.basement_escaped = true
		_toggle_hinge(true)
		GameManager.emit_noise(global_position, 6.0, "basement_door")
		GameManager.show_message("Quitaste el seguro de la puerta del sótano. Busca una salida sin hacer ruido.", 4.5)
	else:
		_toggle_hinge(not _is_open)
		GameManager.emit_noise(global_position, 4.0, "basement_door")

func _handle_door() -> void:
	_toggle_hinge(not _is_open)
	GameManager.emit_noise(global_position, 4.0, "door")

func _handle_front_door() -> void:
	var unlocked_any: bool = false
	var host: Node = get_parent()

	if bool(GameManager.front_door_locks.get("padlock", false)) and GameManager.has_item("bolt_cutters"):
		GameManager.consume_item("bolt_cutters")
		GameManager.unlock_front_door_lock("padlock")
		_hide_child_node(host, "PadlockMesh")
		unlocked_any = true
		GameManager.emit_noise(global_position, 8.0, "front_door_padlock")
		GameManager.show_message("Cortaste el candado de la Puerta Principal.", 3.5)
	elif bool(GameManager.front_door_locks.get("key_lock", false)) and GameManager.has_item("keys"):
		GameManager.consume_item("keys")
		GameManager.unlock_front_door_lock("key_lock")
		_hide_child_node(host, "KeyLockMesh")
		unlocked_any = true
		GameManager.emit_noise(global_position, 5.0, "front_door_key")
		GameManager.show_message("Abriste la cerradura con la Llave Maestra.", 3.5)
	elif bool(GameManager.front_door_locks.get("electrical_panel", false)) and GameManager.drose_electrical_destroyed and GameManager.has_item("spare_fuse"):
		GameManager.consume_item("spare_fuse")
		GameManager.drose_electrical_destroyed = false
		GameManager.unlock_front_door_lock("electrical_panel")
		_hide_child_node(host, "ElectricalLockMesh")
		unlocked_any = true
		GameManager.emit_noise(global_position, 6.0, "front_door_fuse")
		GameManager.show_message("Puenteaste el panel quemado con el Fusible de Emergencia.", 3.5)
	elif bool(GameManager.front_door_locks.get("electrical_panel", false)) and not GameManager.drose_electrical_destroyed and GameManager.has_item("fuse"):
		GameManager.consume_item("fuse")
		GameManager.unlock_front_door_lock("electrical_panel")
		_hide_child_node(host, "ElectricalLockMesh")
		unlocked_any = true
		GameManager.emit_noise(global_position, 6.0, "front_door_fuse")
		GameManager.show_message("Instalaste el fusible y desactivaste el cierre eléctrico.", 3.5)

	if GameManager.is_front_door_unlocked():
		_toggle_hinge(true)
		GameManager.set_game_state(GameManager.GameState.CUTSCENE)
		get_tree().call_deferred("change_scene_to_file", "res://scenes/ui/EscapeCinematic.tscn")
	elif not unlocked_any:
		if GameManager.drose_electrical_destroyed and not GameManager.has_item("spare_fuse"):
			GameManager.show_message("¡El sistema eléctrico fue destruido por Drosé! Dirígete al pasadizo secreto de la sala.", 4.5)
		else:
			GameManager.show_message("Bloqueada. Falta: " + GameManager.get_remaining_locks_text(), 4.5)

func _handle_tv_news() -> void:
	var host: Node = get_parent()
	if host != null and host.has_method("toggle_tv"):
		_tv_on = bool(host.call("toggle_tv"))
	else:
		_tv_on = not _tv_on
		if host != null:
			var screen_light: Node = host.get_node_or_null("ScreenLight")
			if screen_light is Light3D:
				(screen_light as Light3D).visible = _tv_on
	if _tv_on:
		GameManager.emit_noise(global_position, 7.0, "tv_news")
		GameManager.add_note(
			"tv_missing_news",
			"Noticias: 4 Desaparecidos",
			"Telediario local: 4 vecinos desaparecieron cerca de la carnicería del barrio. La policía sospecha secuestro y pide extremar precauciones."
		)
		GameManager.show_message("TV NOTICIAS: 'WANTED — 4 personas desaparecidas cerca de la carnicería...'", 5.0)
	else:
		GameManager.show_message("Apagaste el televisor.", 2.0)

func _handle_secret_wall() -> void:
	if not _is_open and not GameManager.has_item("crowbar") and not _secret_boards_removed:
		GameManager.show_message("Está asegurado con tablas. Ve a buscar una palanca.", 3.5)
		return
	if not _is_open and not _secret_boards_removed:
		_remove_secret_boards()
	_is_open = not _is_open
	if _target_node != null:
		var target_pos: Vector3 = _closed_pos + (slide_offset if _is_open else Vector3.ZERO)
		var tween: Tween = create_tween()
		tween.tween_property(_target_node, "position", target_pos, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	GameManager.emit_noise(global_position, 6.5, "secret_wall")
	if _is_open:
		GameManager.notify_secret_room_opened()
		GameManager.show_message("¡Arrancaste las tablas! Detrás hay una cámara fría oculta...", 4.5)

func _handle_pickup() -> void:
	if item_id == "machete" and GameManager.has_item("machete"):
		GameManager.show_message("Ya llevas un machete equipado.", 2.5)
		return
	if not item_id.is_empty():
		GameManager.add_item(item_id)
		if not silent_pickup:
			var display_msg: String = info_message if not info_message.is_empty() else ("Recogiste: " + item_id)
			GameManager.show_message(display_msg, 3.0)
	queue_free()

func _handle_note() -> void:
	var added: bool = GameManager.add_note(note_id, note_title, note_body)
	if not added:
		GameManager.show_message("Ya guardaste esta nota. Pulsa [N] para abrir el cuaderno.", 3.0)

func _handle_image_note(player: Node3D) -> void:
	GameManager.add_note(note_id, note_title, note_body)
	if player != null and player.has_method("show_image_note"):
		player.call("show_image_note", image_path, note_title)

func _handle_ritual_candle() -> void:
	remove_from_group("interactable")
	for child: Node in get_children():
		if child is CollisionShape3D:
			(child as CollisionShape3D).set_deferred("disabled", true)
	var flame: Node = get_node_or_null("Flame")
	if flame is CanvasItem:
		(flame as CanvasItem).visible = false
	elif flame is Node3D:
		(flame as Node3D).visible = false
	GameManager.emit_noise(global_position, 2.5, "ritual_candle")
	var count: int = GameManager.extinguish_ritual_candle()
	var ritual_room: Node = get_tree().get_first_node_in_group("ritual_room")
	if ritual_room != null and ritual_room.has_method("on_candle_extinguished"):
		ritual_room.call("on_candle_extinguished", count)
	if count >= GameManager.ritual_candles_total:
		if GameManager.has_item("ritual_book"):
			GameManager.show_message("¡Todas las velas apagadas! ¡Quema el Libro del Ritual en la chimenea de la sala!", 5.0)
		else:
			GameManager.show_message("¡Todas las velas apagadas! Toma el Libro del Ritual y quémalo en la chimenea.", 5.0)
	else:
		GameManager.show_message("Vela apagada (" + str(count) + "/" + str(GameManager.ritual_candles_total) + ").", 2.5)

func _handle_ritual_book() -> void:
	GameManager.add_item("ritual_book")
	GameManager.emit_noise(global_position, 5.5, "ritual_book")
	if GameManager.ritual_candles_extinguished >= GameManager.ritual_candles_total:
		GameManager.show_message("Tomaste el Libro del Ritual. ¡Quémalo ahora en la chimenea de la sala!", 5.0)
	else:
		GameManager.show_message("Tomaste el Libro del Ritual. ¡Apaga las 7 velas y quémalo en la chimenea de la sala!", 5.5)
	queue_free()

func _handle_ritual_fireplace() -> void:
	if not GameManager.drose_awakened:
		GameManager.show_message("Las brasas arden débilmente en la chimenea.", 2.5)
		return
	if not GameManager.has_item("ritual_book"):
		GameManager.show_message("Necesitas traer el Libro del Ritual desde el pasadizo secreto.", 3.5)
		return
	if GameManager.ritual_candles_extinguished < GameManager.ritual_candles_total:
		GameManager.show_message("¡Las llamas rechazan el libro! Apaga primero todas las velas del ritual (%d/%d)." % [GameManager.ritual_candles_extinguished, GameManager.ritual_candles_total], 4.0)
		return
	GameManager.consume_item("ritual_book")
	GameManager.ritual_book_burned = true
	GameManager.drose_banished = true
	remove_from_group("interactable")
	var cin: Node = get_tree().get_first_node_in_group("ingame_cinematics")
	if cin != null and cin.has_method("play_drose_banishment"):
		cin.call("play_drose_banishment")
	else:
		get_tree().call_deferred("change_scene_to_file", "res://scenes/ui/EscapeCinematic.tscn")

func _toggle_hinge(open_state: bool) -> void:
	_is_open = open_state
	# An open room-door leaf swings into the room and would block the capsule
	# where the baked navmesh has no door obstacle. Make opened room doors
	# non-blocking; closed doors keep their solid leaf.
	if interaction_type == "door":
		_set_door_collision(not _is_open)
	if _target_node == null:
		return
	var target_rot: float = _closed_rot_y + (deg_to_rad(open_angle_deg) if _is_open else 0.0)
	var tween: Tween = create_tween()
	tween.tween_property(_target_node, "rotation:y", target_rot, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _set_door_collision(enabled: bool) -> void:
	for child: Node in get_children():
		if child is CollisionShape3D:
			(child as CollisionShape3D).set_deferred("disabled", not enabled)

func _hide_child_node(parent_node: Node, child_name: String) -> void:
	if parent_node == null:
		return
	var mesh_node: Node = parent_node.get_node_or_null(child_name)
	if mesh_node is Node3D:
		(mesh_node as Node3D).visible = false
