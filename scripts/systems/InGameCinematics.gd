class_name InGameCinematics
extends Node3D
## In-game real-time cinematics inside MeatScapeHouse:
## 1. Father's arrival through the Front Door.
## 2. 8-scene supernatural spirit awakening the 4 missing corpses into Zombies
##    when all 5 family members have been killed, ending with a CRT screen-off
##    transition back to the player's exact position.

const ENEMY_SCENE: PackedScene = preload("res://scenes/world/EnemyBase.tscn")
const PICKUP_SCENE: PackedScene = preload("res://scenes/world/props/Prop_KeyItemPickup.tscn")

var _cin_cam: Camera3D = null
var _ui_layer: CanvasLayer = null
var _top_bar: ColorRect = null
var _bottom_bar: ColorRect = null
var _subtitle_label: Label = null
var _cctv_overlay: Control = null
var _cctv_rec_label: Label = null
var _fade_rect: ColorRect = null
var _glitch_flash: ColorRect = null
var _crt_off_bg: ColorRect = null
var _crt_off_line: ColorRect = null

var _spirit_node: Node3D = null
var _spirit_orbs: Array[Node3D] = []
var _spirit_tendrils: Array[Node3D] = []
var _spirit_eyes: Array[MeshInstance3D] = []
var _spirit_eye_mat: StandardMaterial3D = null
var _spirit_smoke: CPUParticles3D = null
var _audio_player: AudioStreamPlayer = null
var _sfx_door: AudioStreamWAV = null
var _sfx_spirit: AudioStreamWAV = null
var _sfx_snap: AudioStreamWAV = null
var _sfx_crt_off: AudioStreamWAV = null
var _sfx_shatter: AudioStreamWAV = null
var _sfx_zap: AudioStreamWAV = null
var _sfx_rumble: AudioStreamWAV = null

var _is_playing: bool = false
var _prev_state: GameManager.GameState = GameManager.GameState.PLAYING
var _t: float = 0.0
var _corpse_shake_active: bool = false
var _corpse_shake_start_t: float = 0.0
var _cold_room_corpses: Array[Node3D] = []
var _active_seq: Tween = null
var _active_cutscene_id: String = ""
var _skip_context: Dictionary = {}
var _cin_shake_intensity: float = 0.0
var _cin_dutch_deg: float = 0.0
var _cin_base_cam_pos: Vector3 = Vector3.ZERO
var _cin_cam_look_target: Vector3 = Vector3.ZERO
var _cin_temp_nodes: Array[Node] = []

func _unhandled_input(event: InputEvent) -> void:
	if not _is_playing:
		return
	if event.is_action_pressed("exit_ui"):
		_skip_active_cutscene()
		var vp: Viewport = get_viewport()
		if vp != null:
			vp.set_input_as_handled()

func _skip_active_cutscene() -> void:
	if _active_seq != null and _active_seq.is_valid():
		_active_seq.kill()
		_active_seq = null
	_corpse_shake_active = false
	if _cctv_overlay != null:
		_cctv_overlay.visible = false
	if _crt_off_line != null:
		_crt_off_line.visible = false
	if _crt_off_bg != null:
		_crt_off_bg.visible = false
	var cid: String = _active_cutscene_id
	var ctx: Dictionary = _skip_context.duplicate()
	_active_cutscene_id = ""
	_skip_context.clear()
	var house: Node = get_tree().current_scene
	match cid:
		"father_arrival":
			var f_node: Node3D = ctx.get("father") as Node3D
			if is_instance_valid(f_node):
				f_node.global_position = Vector3(0.15, 0.0, 6.2)
			var door_pivot: Node3D = ctx.get("front_door_pivot") as Node3D
			if is_instance_valid(door_pivot) and ctx.has("orig_door_rot"):
				door_pivot.rotation.y = float(ctx["orig_door_rot"])
			_end_cutscene()
		"father_to_cameras":
			var f_cam: Node3D = ctx.get("father") as Node3D
			if is_instance_valid(f_cam) and f_cam.has_method("enter_camera_monitoring"):
				f_cam.call("enter_camera_monitoring")
			_end_cutscene()
		"father_vanish":
			var fv: Node3D = ctx.get("father") as Node3D
			var fdest: Vector3 = ctx.get("dest", Vector3.ZERO) as Vector3
			if is_instance_valid(fv):
				fv.scale = Vector3.ONE
				fv.visible = true
				if fdest != Vector3.ZERO:
					fv.global_position = fdest
				fv.set_physics_process(true)
				if fv.has_method("begin_post_respawn_hunt"):
					fv.call("begin_post_respawn_hunt")
			_end_cutscene()
			GameManager.show_message("¡El Padre reapareció más rápido y agresivo! ¡Viene por ti!", 4.5)
		"zombie_awakening":
			_hide_cold_room_corpses()
			var secret_wall: Node = ctx.get("secret_wall") as Node
			if is_instance_valid(secret_wall):
				if secret_wall.has_method("force_open_secret_wall"):
					secret_wall.call("force_open_secret_wall")
				elif secret_wall.has_method("force_open"):
					secret_wall.call("force_open")
			var freezer: Node = ctx.get("freezer") as Node
			if is_instance_valid(freezer):
				if freezer.has_method("force_open_lid_and_release_corpse"):
					freezer.call("force_open_lid_and_release_corpse")
				if freezer.has_method("hide_freezer_corpse"):
					freezer.call("hide_freezer_corpse")
			var existing_zombies: Array = []
			for n: Node in get_tree().get_nodes_in_group("enemies"):
				if n is EnemyBase and (n as EnemyBase).enemy_role == "zombie":
					existing_zombies.append(n)
			if existing_zombies.is_empty():
				var bz: Array[EnemyBase] = _spawn_basement_zombies()
				for i: int in range(bz.size()):
					bz[i].global_position = Vector3(-1.4 + float(i) * 0.9, -3.4, 4.0 + float(i - 1) * 0.8)
				var pz: EnemyBase = _spawn_patio_zombie()
				if pz != null:
					pz.global_position = Vector3(15.6, 0.0, -4.3)
			_spawn_patio_shovel_with_white_smoke()
			GameManager.zombies_spawned = true
			_end_cutscene()
			GameManager.play_monologue("¿Qué fue eso...? ¡Los cuerpos revivieron! ¡Tengo que escapar ahora!", 5.5)
		"drose_awakening":
			var urn: Node3D = ctx.get("urn") as Node3D
			if is_instance_valid(urn):
				urn.visible = false
			var smoke_arr: Array = ctx.get("smoke_ref", [])
			for s: Variant in smoke_arr:
				if s is Node and is_instance_valid(s):
					(s as Node).queue_free()
			var elec_mesh: CSGBox3D = ctx.get("elec_mesh") as CSGBox3D
			if is_instance_valid(elec_mesh):
				elec_mesh.visible = true
				var burnt_mat: StandardMaterial3D = StandardMaterial3D.new()
				burnt_mat.albedo_color = Color(0.08, 0.06, 0.06, 1.0)
				burnt_mat.roughness = 0.96
				elec_mesh.material = burnt_mat
			GameManager.break_front_door_electrical()
			if house != null and house.get_node_or_null("Pickup_SpareFuse") == null:
				var spare: KeyItemPickup = PICKUP_SCENE.instantiate() as KeyItemPickup
				if spare != null:
					spare.name = "Pickup_SpareFuse"
					spare.item_kind = "spare_fuse"
					spare.position = Vector3(-4.8, 7.98, 3.5)
					house.add_child(spare)
			var ritual_room: Node = ctx.get("ritual_room") as Node
			if is_instance_valid(ritual_room):
				if ritual_room.has_method("set_blackout"):
					ritual_room.call("set_blackout", true)
				if not GameManager.ritual_passage_unlocked and ritual_room.has_method("animate_book_fall_and_open"):
					ritual_room.call("animate_book_fall_and_open")
			var drose_node: EnemyBase = null
			for n: Node in get_tree().get_nodes_in_group("enemies"):
				if n is EnemyBase and (n as EnemyBase).enemy_role == "drose":
					drose_node = n as EnemyBase
					break
			if drose_node == null and house != null:
				var ep: Node = house.get_node_or_null("Enemies")
				if ep == null:
					ep = house
				drose_node = ENEMY_SCENE.instantiate() as EnemyBase
				if drose_node != null:
					drose_node.name = "Drose"
					drose_node.display_name = "Drosé"
					drose_node.enemy_role = "drose"
					ep.add_child(drose_node)
			var player: Node3D = get_tree().get_first_node_in_group("player") as Node3D
			if is_instance_valid(drose_node):
				var spawn_pos: Vector3 = Vector3(-6.2, 0.0, 6.4)
				if player != null and player.global_position.distance_to(spawn_pos) < 7.5:
					spawn_pos = Vector3(1.6, 0.0, 3.2)
					if player.global_position.distance_to(spawn_pos) < 6.5:
						spawn_pos = Vector3(1.2, 3.6, -2.5)
				drose_node.global_position = spawn_pos
				drose_node.set_physics_process(true)
			GameManager.set_alert_level(GameManager.AlertLevel.INSISTENT_SEARCH)
			_end_cutscene()
			GameManager.show_message("DIRÍGETE AL PASADIZO SECRETO, RECOGE EL LIBRO Y APAGA LAS 7 VELAS", 7.5)
		"drose_banishment":
			_cin_shake_intensity = 0.0
			_cleanup_temp_nodes()
			GameManager.drose_enraged_chase = false
			GameManager.house_shake_intensity = 0.0
			for n: Node in get_tree().get_nodes_in_group("enemies"):
				if n is EnemyBase and (n as EnemyBase).enemy_role == "drose":
					n.queue_free()
			var rr: Node = get_tree().get_first_node_in_group("ritual_room")
			if rr != null and rr.has_method("set_blackout"):
				rr.call("set_blackout", false)
			get_tree().change_scene_to_file("res://scenes/ui/EscapeCinematic.tscn")
		"drose_weakened":
			_cin_shake_intensity = 0.0
			for n: Node in get_tree().get_nodes_in_group("enemies"):
				if n is EnemyBase and (n as EnemyBase).enemy_role == "drose":
					var dw: EnemyBase = n as EnemyBase
					dw.set_physics_process(true)
					dw.play_weakened_dissolve()
					dw.apply_weakened_stun(5.0)
			_end_cutscene()
		_:
			_end_cutscene()

func _ready() -> void:
	add_to_group("ingame_cinematics")
	_build_camera_and_ui()
	_build_spirit_visual()
	_setup_audio()
	GameManager.all_family_killed.connect(_on_all_family_killed)
	GameManager.all_zombies_killed.connect(_on_all_zombies_killed)
	GameManager.all_ritual_candles_out.connect(_on_all_ritual_candles_out)

func _process(delta: float) -> void:
	if not _is_playing:
		return
	_t += delta
	# Swirling black supernatural spirit tendrils, eyes & smoke trail
	if _spirit_node != null and _spirit_node.visible:
		if _spirit_smoke != null and not _spirit_smoke.emitting:
			_spirit_smoke.emitting = true
		for i: int in range(_spirit_orbs.size()):
			var orb: Node3D = _spirit_orbs[i]
			var ang: float = _t * (3.6 + float(i) * 0.72) + float(i) * 1.15
			var rad: float = 0.24 + 0.09 * sin(_t * 2.8 + float(i))
			orb.position = Vector3(cos(ang) * rad, sin(ang * 1.65) * 0.28, sin(ang) * rad)
			var sc: float = 0.85 + 0.35 * sin(_t * 5.2 + float(i) * 1.4)
			orb.scale = Vector3(sc, sc * 1.25, sc)
		for ti: int in range(_spirit_tendrils.size()):
			var td: Node3D = _spirit_tendrils[ti]
			var tang: float = _t * (2.6 + float(ti) * 0.55) + float(ti) * (TAU / maxf(1.0, float(_spirit_tendrils.size())))
			td.rotation = Vector3(
				sin(_t * 4.4 + float(ti) * 1.7) * 0.42,
				tang,
				cos(_t * 3.8 + float(ti)) * 0.36
			)
		if _spirit_eye_mat != null:
			var eye_flicker: float = 1.65 + 1.35 * sin(_t * 18.0) + 0.45 * sin(_t * 43.0)
			_spirit_eye_mat.emission_energy_multiplier = maxf(0.45, eye_flicker)
	elif _spirit_smoke != null and _spirit_smoke.emitting:
		_spirit_smoke.emitting = false
	# Scene 5: Escalating irregular macabre convulsions in hanging corpses
	if _corpse_shake_active:
		var elapsed: float = maxf(0.0, _t - _corpse_shake_start_t)
		var ramp: float = clampf(0.35 + elapsed * 0.48, 0.35, 1.45)
		for ci: int in range(_cold_room_corpses.size()):
			var c: Node3D = _cold_room_corpses[ci]
			if is_instance_valid(c):
				var ph: float = float(ci) * 2.13
				var spike: float = 1.0 + 0.75 * maxf(0.0, sin(_t * 9.5 + ph))
				c.rotation.z = (sin(_t * 27.0 + ph) * 0.14 + sin(_t * 53.0 + ph) * 0.08) * ramp * spike
				c.rotation.x = (cos(_t * 21.0 + ph * 1.4) * 0.12 + cos(_t * 41.0 + ph) * 0.07) * ramp * spike
				c.rotation.y = sin(_t * 14.0 + ph * 0.8) * 0.18 * ramp
	if _cctv_overlay != null and _cctv_overlay.visible and _cctv_rec_label != null:
		_cctv_rec_label.visible = fmod(_t, 1.0) < 0.65
	if _cin_cam != null and (_cin_shake_intensity > 0.001 or absf(_cin_dutch_deg) > 0.01):
		var sx: float = sin(_t * 47.0) * _cin_shake_intensity * 0.08
		var sy: float = cos(_t * 53.0) * _cin_shake_intensity * 0.06
		_cin_cam.global_position = _cin_base_cam_pos + Vector3(sx, sy, 0.0)
		_cin_cam.look_at(_cin_cam_look_target, Vector3.UP)
		if absf(_cin_dutch_deg) > 0.01:
			_cin_cam.rotate_object_local(Vector3.FORWARD, deg_to_rad(_cin_dutch_deg))

# ---------------------------------------------------------------------------
# 1. FATHER ARRIVAL CINEMATIC (Entering through the Front Door)
# ---------------------------------------------------------------------------

func play_father_arrival(father_node: Node3D) -> void:
	if _is_playing or father_node == null:
		return
	_begin_cutscene()

	var house: Node = get_tree().current_scene
	var front_door_pivot: Node3D = house.get_node_or_null("PropsAndInteractables/FrontDoorPivot") as Node3D
	var orig_door_rot: float = front_door_pivot.rotation.y if front_door_pivot != null else 0.0
	_active_cutscene_id = "father_arrival"
	_skip_context = { "father": father_node, "front_door_pivot": front_door_pivot, "orig_door_rot": orig_door_rot }

	# Position camera in foyer looking directly at Front Door
	_set_cam_look(Vector3(0.35, 1.52, 4.1), Vector3(0.0, 1.25, 9.0))
	father_node.global_position = Vector3(0.0, 0.0, 9.65)
	father_node.rotation_degrees = Vector3(0.0, 0.0, 0.0)

	_active_seq = create_tween()
	var seq: Tween = _active_seq
	seq.tween_property(_fade_rect, "color:a", 0.0, 0.45)
	seq.tween_callback(func() -> void:
		_play_sfx(_sfx_door, -2.0)
		if front_door_pivot != null:
			var tw_d: Tween = create_tween()
			tw_d.tween_property(front_door_pivot, "rotation:y", orig_door_rot + deg_to_rad(88.0), 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	seq.tween_interval(0.55)
	seq.tween_callback(func() -> void:
		var tw_f: Tween = create_tween()
		tw_f.tween_property(father_node, "global_position", Vector3(0.15, 0.0, 6.2), 2.1).set_trans(Tween.TRANS_SINE)
	)
	seq.tween_interval(2.3)
	seq.tween_callback(func() -> void:
		if front_door_pivot != null:
			var tw_dc: Tween = create_tween()
			tw_dc.tween_property(front_door_pivot, "rotation:y", orig_door_rot, 0.45).set_trans(Tween.TRANS_QUAD)
		_play_sfx(_sfx_door, -4.0)
	)
	seq.tween_interval(0.7)
	seq.tween_property(_fade_rect, "color:a", 1.0, 0.4)
	seq.tween_callback(func() -> void:
		_end_cutscene()
	)

# ---------------------------------------------------------------------------
# 1B. FATHER GOES TO THE 3RD FLOOR CAMERA ROOM (triggered when taking machete)
# ---------------------------------------------------------------------------

func play_father_to_cameras(father_node: Node3D) -> void:
	if father_node == null:
		return
	if _is_playing:
		if father_node.has_method("enter_camera_monitoring"):
			father_node.call("enter_camera_monitoring")
		return
	_begin_cutscene()
	_active_cutscene_id = "father_to_cameras"
	_skip_context = { "father": father_node }
	_set_cam_look(Vector3(-5.2, 5.1, 4.4), Vector3(-8.2, 4.4, 7.2))
	father_node.global_position = Vector3(-4.2, 3.6, 4.4)
	father_node.rotation_degrees = Vector3(0.0, 125.0, 0.0)

	_active_seq = create_tween()
	var seq: Tween = _active_seq
	seq.tween_property(_fade_rect, "color:a", 0.0, 0.45)
	seq.tween_callback(func() -> void:
		var tw_walk: Tween = create_tween()
		tw_walk.tween_property(father_node, "global_position", Vector3(-7.6, 3.6, 6.2), 2.0).set_trans(Tween.TRANS_SINE)
	)
	seq.tween_interval(2.2)
	seq.tween_callback(func() -> void:
		father_node.look_at(Vector3(-8.2, 3.6, 7.2), Vector3.UP)
	)
	seq.tween_interval(0.95)
	seq.tween_property(_fade_rect, "color:a", 1.0, 0.4)
	seq.tween_callback(func() -> void:
		if father_node.has_method("enter_camera_monitoring"):
			father_node.call("enter_camera_monitoring")
		_end_cutscene()
	)

# ---------------------------------------------------------------------------
# 1C. FATHER BLACK VANISH & REAPPEAR (every 3 hits -> random spot -> hunts player)
# ---------------------------------------------------------------------------

func play_father_vanish_and_reappear(father_node: Node3D, dest_pos: Vector3) -> void:
	if father_node == null:
		return
	if _is_playing:
		father_node.global_position = dest_pos
		if father_node.has_method("begin_post_respawn_hunt"):
			father_node.call("begin_post_respawn_hunt")
		return
	_begin_cutscene()
	_active_cutscene_id = "father_vanish"
	_skip_context = { "father": father_node, "dest": dest_pos }

	father_node.set_physics_process(false)
	var origin: Vector3 = father_node.global_position
	var fwd: Vector3 = -father_node.global_transform.basis.z
	if fwd.length_squared() < 0.01:
		fwd = Vector3(0.0, 0.0, -1.0)
	fwd = fwd.normalized()
	_set_cam_look(origin + fwd * 3.1 + Vector3(0.0, 1.45, 0.0), origin + Vector3(0.0, 1.15, 0.0))

	_active_seq = create_tween()
	var seq: Tween = _active_seq
	seq.tween_property(_fade_rect, "color:a", 0.0, 0.25)
	# 1. Black spirit engulfs the Father and he vanishes into darkness
	seq.tween_callback(func() -> void:
		_macabre_cut()
		_play_sfx(_sfx_spirit, -1.5)
		_spirit_node.visible = true
		_spirit_node.global_position = origin + Vector3(0.0, 1.05, 0.0)
		_spirit_node.scale = Vector3(0.45, 0.65, 0.45)
		var tw_sp: Tween = create_tween().set_parallel(true)
		tw_sp.tween_property(_spirit_node, "scale", Vector3(2.2, 2.4, 2.2), 1.05).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw_sp.tween_property(father_node, "scale", Vector3(0.04, 1.85, 0.04), 0.95).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	)
	seq.tween_interval(1.1)
	seq.tween_callback(func() -> void:
		father_node.visible = false
		_spirit_node.visible = false
	)
	seq.tween_property(_fade_rect, "color:a", 1.0, 0.25)
	# 2. Reappear at random location inside the house in a burst of dark smoke, then hunt player first
	seq.tween_callback(func() -> void:
		father_node.global_position = dest_pos
		father_node.scale = Vector3(0.08, 1.8, 0.08)
		father_node.visible = true
		_set_cam_look(dest_pos + Vector3(2.4, 1.55, 2.4), dest_pos + Vector3(0.0, 1.15, 0.0))
		_spirit_node.visible = true
		_spirit_node.global_position = dest_pos + Vector3(0.0, 1.0, 0.0)
		_spirit_node.scale = Vector3(1.8, 2.0, 1.8)
		_play_sfx(_sfx_rumble, -2.0)
		var tw_re: Tween = create_tween().set_parallel(true)
		tw_re.tween_property(father_node, "scale", Vector3.ONE, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw_re.tween_property(_spirit_node, "scale", Vector3(0.05, 0.05, 0.05), 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	)
	seq.tween_property(_fade_rect, "color:a", 0.0, 0.25)
	seq.tween_interval(1.05)
	seq.tween_callback(func() -> void:
		_spirit_node.visible = false
	)
	seq.tween_property(_fade_rect, "color:a", 1.0, 0.25)
	seq.tween_callback(func() -> void:
		father_node.scale = Vector3.ONE
		father_node.visible = true
		father_node.global_position = dest_pos
		father_node.set_physics_process(true)
		if father_node.has_method("begin_post_respawn_hunt"):
			father_node.call("begin_post_respawn_hunt")
		_end_cutscene()
		GameManager.show_message("¡El Padre reapareció más rápido y agresivo! ¡Viene por ti!", 4.5)
	)

# ---------------------------------------------------------------------------
# 2. FATHER KILLED -> 8-SCENE SUPERNATURAL ZOMBIE AWAKENING CINEMATIC
# ---------------------------------------------------------------------------

func _on_all_family_killed() -> void:
	# Small delay after the last family member falls so their death animation is visible
	get_tree().create_timer(1.6).timeout.connect(play_zombie_awakening)

func _on_all_zombies_killed() -> void:
	get_tree().create_timer(1.6).timeout.connect(play_drose_awakening)

func _on_all_ritual_candles_out() -> void:
	get_tree().create_timer(0.35).timeout.connect(play_drose_weakened)

func play_drose_weakened() -> void:
	if _is_playing:
		get_tree().create_timer(0.4).timeout.connect(play_drose_weakened)
		return
	if GameManager.current_state == GameManager.GameState.CAUGHT or GameManager.current_state == GameManager.GameState.ESCAPED or GameManager.drose_banished:
		return
	_begin_cutscene()
	_active_cutscene_id = "drose_weakened"
	_skip_context = {}

	var drose: EnemyBase = null
	for n: Node in get_tree().get_nodes_in_group("enemies"):
		if n is EnemyBase and (n as EnemyBase).enemy_role == "drose":
			drose = n as EnemyBase
			break
	if drose != null:
		drose.set_physics_process(false)
		drose.velocity = Vector3.ZERO
		# Place Drose in the Living Room near the doorway so the camera frames him cleanly
		drose.global_position = Vector3(-4.2, 0.0, 6.2)

	_active_seq = create_tween()
	var seq: Tween = _active_seq
	seq.tween_callback(func() -> void:
		_macabre_cut()
		_play_sfx(_sfx_rumble, -1.0)
		_play_sfx(_sfx_spirit, -1.5)
		_set_cam_look(Vector3(-4.2, 1.50, 3.2), Vector3(-4.2, 1.18, 6.2))
		_set_subtitle("")
		_cin_shake_intensity = 0.65
		if is_instance_valid(drose):
			drose.look_at(Vector3(-4.2, 0.0, 3.2), Vector3.UP)
			drose.play_weakened_dissolve()
		var tw_cam: Tween = create_tween()
		tw_cam.tween_method(func(w: float) -> void:
			_cin_base_cam_pos = Vector3(-4.2, 1.50, 3.2).lerp(Vector3(-4.2, 1.28, 4.15), w)
			_cin_cam_look_target = Vector3(-4.2, 1.18, 6.2).lerp(Vector3(-4.2, 0.96, 6.2), w)
			if _cin_shake_intensity <= 0.001:
				_cin_cam.global_position = _cin_base_cam_pos
				_cin_cam.look_at(_cin_cam_look_target, Vector3.UP)
		, 0.0, 1.0, 3.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		var tw_sh: Tween = create_tween()
		tw_sh.tween_property(self, "_cin_shake_intensity", 0.0, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)
	seq.tween_property(_fade_rect, "color:a", 0.0, 0.35)
	seq.tween_interval(1.15)
	seq.tween_callback(func() -> void:
		_play_sfx(_sfx_shatter, -4.5)
		_cin_shake_intensity = 0.32
		var tw_sh2: Tween = create_tween()
		tw_sh2.tween_property(self, "_cin_shake_intensity", 0.0, 0.55)
	)
	seq.tween_interval(2.55)
	seq.tween_property(_fade_rect, "color:a", 1.0, 0.4)
	seq.tween_callback(func() -> void:
		_cin_shake_intensity = 0.0
		if is_instance_valid(drose):
			drose.set_physics_process(true)
			drose.apply_weakened_stun(5.0)
		_end_cutscene()
	)

func play_zombie_awakening() -> void:
	if _is_playing:
		get_tree().create_timer(0.5).timeout.connect(play_zombie_awakening)
		return
	if GameManager.current_state == GameManager.GameState.CAUGHT or GameManager.current_state == GameManager.GameState.ESCAPED:
		return
	_begin_cutscene()
	_cache_cold_room_corpses()

	var house: Node = get_tree().current_scene
	var secret_wall: Node = house.get_node_or_null("PropsAndInteractables/SecretWallPivot/SecretWallInteract")
	var freezer: Node = get_tree().get_first_node_in_group("mobile_freezer")
	var spawned_zombies: Array[EnemyBase] = []
	_active_cutscene_id = "zombie_awakening"
	_skip_context = { "secret_wall": secret_wall, "freezer": freezer }

	_active_seq = create_tween()
	var seq: Tween = _active_seq

	# === ESCENA 1: Sale un espíritu negro puro del jarrón de la Sala ===
	seq.tween_callback(func() -> void:
		_macabre_cut()
		_dolly_cin_cam(Vector3(-5.2, 1.45, 4.9), Vector3(-6.15, 1.28, 5.95), Vector3(-7.6, 0.65, 7.6), Vector3(-7.6, 1.35, 7.4), 2.8, -2.5)
		_spirit_node.visible = true
		_spirit_node.global_position = Vector3(-7.6, 0.55, 7.6)
		_spirit_node.scale = Vector3(0.22, 0.22, 0.22)
		_spawn_possession_burst(Vector3(-7.6, 0.65, 7.6))
		_play_sfx(_sfx_rumble, -2.5)
		_play_sfx(_sfx_spirit, -1.5)
		_cin_shake_intensity = 0.28
		var tw_sh1: Tween = create_tween()
		tw_sh1.tween_property(self, "_cin_shake_intensity", 0.0, 0.75)
		_set_subtitle("")
		var tw1: Tween = create_tween().set_parallel(true)
		tw1.tween_property(_spirit_node, "global_position", Vector3(-7.6, 1.98, 7.1), 2.35).set_trans(Tween.TRANS_SINE)
		tw1.tween_property(_spirit_node, "scale", Vector3(1.25, 1.38, 1.25), 2.2)
	)
	seq.tween_property(_fade_rect, "color:a", 0.0, 0.50)
	seq.tween_interval(2.7)

	# === ESCENA 2: El espíritu negro se propaga bajando al sótano ===
	seq.tween_callback(func() -> void:
		_macabre_cut()
		_dolly_cin_cam(Vector3(3.0, 2.35, 5.4), Vector3(4.3, 1.45, 4.1), Vector3(2.4, 1.6, 1.2), Vector3(6.6, -2.0, 1.8), 2.6, -4.5)
		_spirit_node.global_position = Vector3(2.2, 1.85, 1.2)
		_spirit_node.scale = Vector3(1.05, 1.15, 1.05)
		_play_sfx(_sfx_spirit, -2.5)
		_set_subtitle("")
		var tw2: Tween = create_tween()
		tw2.tween_property(_spirit_node, "global_position", Vector3(4.5, 0.1, 1.35), 1.1).set_trans(Tween.TRANS_SINE)
		tw2.tween_property(_spirit_node, "global_position", Vector3(6.6, -2.25, 1.8), 1.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	)
	seq.tween_interval(2.8)

	# === ESCENA 3: Entra en los 3 cadáveres colgados POR SEPARADO (1 -> 2 -> 3) ===
	seq.tween_callback(func() -> void:
		_dolly_cin_cam(Vector3(-5.8, -1.55, 2.4), Vector3(-6.2, -1.68, 2.75), Vector3(-8.15, -1.70, 4.8), Vector3(-8.15, -1.65, 4.8), 1.85, 2.5)
		_spirit_node.global_position = Vector3(-9.5, -1.1, 4.3)
		_spirit_node.scale = Vector3(0.92, 0.96, 0.92)
		_play_sfx(_sfx_spirit, -2.0)
		_set_subtitle("")
		_animate_spirit_possess_corpse(0, Vector3(-8.15, -1.65, 4.8))
	)
	seq.tween_interval(1.95)
	seq.tween_callback(func() -> void:
		_dolly_cin_cam(Vector3(-4.8, -1.58, 2.45), Vector3(-5.4, -1.70, 2.75), Vector3(-6.5, -1.72, 4.8), Vector3(-6.5, -1.65, 4.8), 1.85, -2.5)
		_play_sfx(_sfx_spirit, -2.5)
		_animate_spirit_possess_corpse(1, Vector3(-6.5, -1.65, 4.8))
	)
	seq.tween_interval(1.95)
	seq.tween_callback(func() -> void:
		_dolly_cin_cam(Vector3(-3.3, -1.58, 2.5), Vector3(-4.1, -1.70, 2.8), Vector3(-4.85, -1.72, 4.8), Vector3(-4.85, -1.65, 4.8), 1.95, 3.0)
		_play_sfx(_sfx_spirit, -2.5)
		_animate_spirit_possess_corpse(2, Vector3(-4.85, -1.65, 4.8))
	)
	seq.tween_interval(2.05)

	# === ESCENA 4: El espíritu entra por separado al 4to cuerpo dentro de la heladera ===
	seq.tween_callback(func() -> void:
		_macabre_cut()
		_dolly_cin_cam(Vector3(13.5, 1.55, -2.8), Vector3(14.35, 1.32, -3.75), Vector3(15.6, 0.78, -5.4), Vector3(15.6, 0.82, -5.4), 2.45, -2.0)
		_spirit_node.visible = true
		_spirit_node.global_position = Vector3(13.4, 2.25, -4.3)
		_spirit_node.scale = Vector3(1.0, 1.1, 1.0)
		_play_sfx(_sfx_spirit, -2.5)
		_set_subtitle("")
		var tw4: Tween = create_tween()
		tw4.tween_property(_spirit_node, "global_position", Vector3(15.6, 1.52, -5.4), 1.2).set_trans(Tween.TRANS_SINE)
		tw4.tween_property(_spirit_node, "global_position", Vector3(15.6, 0.72, -5.4), 0.78).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw4.parallel().tween_property(_spirit_node, "scale", Vector3(0.22, 1.45, 0.22), 0.78)
		tw4.tween_callback(func() -> void:
			_spirit_node.visible = false
			_macabre_cut()
			_play_sfx(_sfx_rumble, -1.5)
			_play_sfx(_sfx_snap, -4.0)
			_spawn_possession_burst(Vector3(15.6, 1.04, -5.4))
			_cin_shake_intensity = 0.42
			var tw_sh4: Tween = create_tween()
			tw_sh4.tween_property(self, "_cin_shake_intensity", 0.0, 0.55)
		)
	)
	seq.tween_interval(2.65)

	# === ESCENA 5: Los 3 cuerpos colgados empiezan a convulsionar violentamente ===
	seq.tween_callback(func() -> void:
		_dolly_cin_cam(Vector3(-4.0, -1.85, 2.15), Vector3(-5.15, -1.72, 2.95), Vector3(-6.5, -1.75, 4.8), Vector3(-6.5, -1.68, 4.8), 2.55, 2.2)
		_corpse_shake_start_t = _t
		_corpse_shake_active = true
		_play_sfx(_sfx_rumble, -2.5)
		_set_subtitle("")
	)
	seq.tween_interval(2.6)

	# === ESCENA 6: Se sueltan de los amarres y se incorporan lentamente de forma humana ===
	seq.tween_callback(func() -> void:
		_corpse_shake_active = false
		_cin_dutch_deg = 0.0
		_macabre_cut()
		_play_sfx(_sfx_snap, -1.0)
		_play_sfx(_sfx_rumble, -1.5)
		_cin_shake_intensity = 0.55
		var tw_sh6: Tween = create_tween()
		tw_sh6.tween_property(self, "_cin_shake_intensity", 0.0, 0.65)
		_spawn_possession_burst(Vector3(-8.15, -3.2, 4.8))
		_spawn_possession_burst(Vector3(-6.5, -3.2, 4.8))
		_spawn_possession_burst(Vector3(-4.85, -3.2, 4.8))
		_hide_cold_room_corpses()
		var basement_zombies: Array[EnemyBase] = _spawn_basement_zombies()
		for i: int in range(basement_zombies.size()):
			var zb: EnemyBase = basement_zombies[i]
			spawned_zombies.append(zb)
			_animate_human_stand_up(zb, float(i) * 0.45)
		_set_subtitle("")
	)
	seq.tween_interval(3.8)

	# === ESCENA 7: La tapa de la heladera se abre despacio y el 4to cuerpo sale desde adentro ===
	seq.tween_callback(func() -> void:
		_spawn_patio_shovel_with_white_smoke()
		var freezer_3d: Node3D = freezer as Node3D
		if freezer_3d != null:
			_set_cam_look(freezer_3d.to_global(Vector3(1.65, 1.62, 2.35)), freezer_3d.to_global(Vector3(0.0, 0.88, 0.15)))
		else:
			_set_cam_look(Vector3(13.4, 1.38, -2.7), Vector3(15.6, 0.85, -5.2))
		_play_sfx(_sfx_door, -3.5)
		if freezer != null and freezer.has_method("force_open_lid_and_release_corpse"):
			freezer.call("force_open_lid_and_release_corpse")
		_set_subtitle("")
	)
	seq.tween_interval(1.85)
	seq.tween_callback(func() -> void:
		if freezer != null and freezer.has_method("hide_freezer_corpse"):
			freezer.call("hide_freezer_corpse")
		var patio_zombie: EnemyBase = _spawn_patio_zombie()
		if patio_zombie != null:
			spawned_zombies.append(patio_zombie)
			_animate_freezer_exit_slow(patio_zombie, freezer as Node3D)
		GameManager.zombies_spawned = true
		_set_subtitle("")
	)
	seq.tween_interval(4.4)
	# Reveal shot: Shovel materializing in white smoke leaning against the back wall behind the freezer
	seq.tween_callback(func() -> void:
		_set_cam_look(Vector3(15.2, 1.25, -6.4), Vector3(14.6, 0.75, -8.78))
		_play_sfx(_sfx_spirit, -5.0)
	)
	seq.tween_interval(1.8)

	# === ESCENA 8: Dramatización por cámara CCTV — salen lentamente del cuarto secreto ===
	seq.tween_callback(func() -> void:
		_cctv_overlay.visible = true
		_set_cam_look(Vector3(2.2, -1.0, 1.8), Vector3(-3.0, -2.4, 4.5))
		if secret_wall != null and secret_wall.has_method("force_open_secret_wall"):
			secret_wall.call("force_open_secret_wall")
		elif secret_wall != null and secret_wall.has_method("force_open"):
			secret_wall.call("force_open")
		_set_subtitle("")
		for i: int in range(mini(3, spawned_zombies.size())):
			var zb: EnemyBase = spawned_zombies[i]
			var target_out: Vector3 = Vector3(-1.4 + float(i) * 0.9, -3.4, 4.0 + float(i - 1) * 0.8)
			var tw_out: Tween = create_tween()
			tw_out.tween_interval(float(i) * 0.35)
			tw_out.tween_property(zb, "global_position", target_out, 2.8).set_trans(Tween.TRANS_SINE)
	)
	seq.tween_interval(3.6)

	# === ANIMACIÓN DE PANTALLA APAGÁNDOSE (CRT Power-Off) -> Vuelve al juego ===
	seq.tween_callback(func() -> void:
		_set_subtitle("")
		_cctv_overlay.visible = false
		_play_crt_power_off_and_resume()
	)

func _animate_spirit_possess_corpse(corpse_idx: int, target_pos: Vector3) -> void:
	_spirit_node.visible = true
	_spirit_node.scale = Vector3(0.95, 1.05, 0.95)
	var tw: Tween = create_tween()
	tw.tween_property(_spirit_node, "global_position", target_pos + Vector3(-0.55, 0.42, -0.45), 0.42).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_spirit_node, "global_position", target_pos + Vector3(0.45, 0.25, -0.35), 0.42).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_spirit_node, "global_position", target_pos, 0.44).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_spirit_node, "scale", Vector3(0.22, 1.55, 0.22), 0.44)
	tw.tween_callback(func() -> void:
		_spirit_node.visible = false
		_macabre_cut()
		_play_sfx(_sfx_rumble, -1.5)
		_cin_shake_intensity = 0.45
		var tw_sh: Tween = create_tween()
		tw_sh.tween_property(self, "_cin_shake_intensity", 0.0, 0.45)
		_spawn_possession_burst(target_pos)
		if corpse_idx < _cold_room_corpses.size() and is_instance_valid(_cold_room_corpses[corpse_idx]):
			var c: Node3D = _cold_room_corpses[corpse_idx]
			_ignite_corpse_eyes(c)
			var tw_c: Tween = create_tween()
			tw_c.tween_property(c, "rotation", Vector3(deg_to_rad(-24.0), deg_to_rad(14.0), deg_to_rad(19.0)), 0.11).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			tw_c.tween_property(c, "rotation", Vector3(deg_to_rad(16.0), deg_to_rad(-11.0), deg_to_rad(-15.0)), 0.13)
			tw_c.tween_property(c, "rotation", Vector3(deg_to_rad(-9.0), deg_to_rad(6.0), deg_to_rad(8.0)), 0.14)
			tw_c.tween_property(c, "rotation", Vector3.ZERO, 0.22).set_trans(Tween.TRANS_SINE)
	)

func _dolly_cin_cam(from_pos: Vector3, to_pos: Vector3, from_look: Vector3, to_look: Vector3, dur: float, dutch_deg: float = 0.0) -> void:
	_cin_dutch_deg = dutch_deg
	_set_cam_look(from_pos, from_look)
	var tw: Tween = create_tween()
	tw.tween_method(func(w: float) -> void:
		_cin_base_cam_pos = from_pos.lerp(to_pos, w)
		_cin_cam_look_target = from_look.lerp(to_look, w)
		if _cin_shake_intensity <= 0.001 and _cin_cam != null:
			_cin_cam.global_position = _cin_base_cam_pos
			_cin_cam.look_at(_cin_cam_look_target, Vector3.UP)
			if absf(_cin_dutch_deg) > 0.01:
				_cin_cam.rotate_object_local(Vector3.FORWARD, deg_to_rad(_cin_dutch_deg))
	, 0.0, 1.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _spawn_possession_burst(world_pos: Vector3) -> void:
	var burst: CPUParticles3D = CPUParticles3D.new()
	burst.amount = 26
	burst.lifetime = 1.05
	burst.one_shot = true
	burst.explosiveness = 0.80
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = 0.14
	sm.height = 0.28
	sm.radial_segments = 8
	sm.rings = 4
	var smat: StandardMaterial3D = StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_color = Color(0.015, 0.01, 0.018, 0.82)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.material = smat
	burst.mesh = sm
	burst.direction = Vector3(0.0, 1.0, 0.0)
	burst.spread = 88.0
	burst.gravity = Vector3(0.0, 0.9, 0.0)
	burst.initial_velocity_min = 0.5
	burst.initial_velocity_max = 1.75
	add_child(burst)
	burst.global_position = world_pos
	burst.emitting = true
	get_tree().create_timer(2.2).timeout.connect(func() -> void:
		if is_instance_valid(burst):
			burst.queue_free()
	)

	var crimson: CPUParticles3D = CPUParticles3D.new()
	crimson.amount = 12
	crimson.lifetime = 0.65
	crimson.one_shot = true
	crimson.explosiveness = 0.92
	var cm: SphereMesh = SphereMesh.new()
	cm.radius = 0.045
	cm.height = 0.09
	cm.radial_segments = 6
	cm.rings = 3
	var cmat: StandardMaterial3D = StandardMaterial3D.new()
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cmat.albedo_color = Color(0.85, 0.05, 0.04, 0.9)
	cmat.emission_enabled = true
	cmat.emission = Color(1.0, 0.06, 0.04, 1.0)
	cmat.emission_energy_multiplier = 3.2
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cm.material = cmat
	crimson.mesh = cm
	crimson.direction = Vector3(0.0, 0.6, -1.0)
	crimson.spread = 110.0
	crimson.gravity = Vector3(0.0, 0.4, 0.0)
	crimson.initial_velocity_min = 0.7
	crimson.initial_velocity_max = 2.0
	add_child(crimson)
	crimson.global_position = world_pos
	crimson.emitting = true
	get_tree().create_timer(1.8).timeout.connect(func() -> void:
		if is_instance_valid(crimson):
			crimson.queue_free()
	)

func _ignite_corpse_eyes(corpse: Node3D) -> void:
	if corpse == null or not is_instance_valid(corpse):
		return
	var existing: Node3D = corpse.get_node_or_null("PossessedEyes") as Node3D
	if existing != null:
		existing.visible = true
		return
	var holder: Node3D = Node3D.new()
	holder.name = "PossessedEyes"
	holder.position = Vector3(0.0, 1.56, -0.14)
	var emat: StandardMaterial3D = StandardMaterial3D.new()
	emat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	emat.albedo_color = Color(1.0, 0.06, 0.04, 1.0)
	emat.emission_enabled = true
	emat.emission = Color(1.0, 0.06, 0.04, 1.0)
	emat.emission_energy_multiplier = 6.5
	for side: float in [-1.0, 1.0]:
		var eye: MeshInstance3D = MeshInstance3D.new()
		var es: SphereMesh = SphereMesh.new()
		es.radius = 0.024
		es.height = 0.036
		eye.mesh = es
		eye.material_override = emat
		eye.position = Vector3(side * 0.048, 0.0, 0.0)
		holder.add_child(eye)
	corpse.add_child(holder)
	_cin_temp_nodes.append(holder)
	var tw: Tween = create_tween()
	tw.tween_property(emat, "emission_energy_multiplier", 3.4, 0.55).set_trans(Tween.TRANS_SINE)

func _animate_human_stand_up(zombie: EnemyBase, delay_sec: float) -> void:
	var vis: Node3D = zombie.get_node_or_null("Visual") as Node3D
	if vis == null:
		return
	# Start crouched/hunched after dropping from the hook, then slowly push upright
	vis.position.y = -0.58
	vis.rotation_degrees = Vector3(58.0, 0.0, 12.0)
	var tw: Tween = create_tween()
	tw.tween_interval(delay_sec)
	tw.tween_property(vis, "position:y", -0.32, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.35)
	tw.tween_property(vis, "rotation_degrees", Vector3(24.0, 0.0, -4.0), 0.85).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(vis, "position:y", -0.14, 0.85).set_trans(Tween.TRANS_SINE)
	tw.tween_property(vis, "rotation_degrees", Vector3.ZERO, 0.95).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(vis, "position:y", 0.0, 0.95).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _animate_freezer_exit_slow(zombie: EnemyBase, freezer: Node3D) -> void:
	var vis: Node3D = zombie.get_node_or_null("Visual") as Node3D
	# Keep the corpse 100% inside the chest freezer tub (inner tub is 1.70m along local X, 0.80m along local Z, ice bed y=0.59).
	# With body_scale=0.80 (height ~1.48m), placing feet at local X=+0.74 and lying along -X keeps head at local X=-0.74 (inside tub).
	var pos_lying: Vector3 = freezer.to_global(Vector3(0.74, 0.64, 0.0)) if freezer != null else Vector3(16.3, 0.64, -5.4)
	var pos_center_tub: Vector3 = freezer.to_global(Vector3(0.0, 0.56, 0.0)) if freezer != null else Vector3(15.6, 0.56, -5.4)
	var pos_rim: Vector3 = freezer.to_global(Vector3(0.0, 0.52, 0.62)) if freezer != null else Vector3(15.6, 0.52, -4.8)
	var pos_floor: Vector3 = freezer.to_global(Vector3(0.0, 0.0, 1.08)) if freezer != null else Vector3(15.6, 0.0, -4.3)
	var base_yaw: float = freezer.global_rotation.y if freezer != null else 0.0

	# Start completely flat on back inside the freezer tub (face UP, feet at +X, head toward -X)
	zombie.global_position = pos_lying
	zombie.rotation = Vector3(0.0, base_yaw - deg_to_rad(90.0), 0.0)
	if vis != null:
		vis.position = Vector3.ZERO
		vis.rotation_degrees = Vector3(90.0, 0.0, 0.0)

	var tw: Tween = create_tween()
	# 1. Slowly sit/rise up from lying flat inside the tub (stays strictly inside the rim)
	if vis != null:
		tw.tween_property(vis, "rotation_degrees:x", 8.0, 1.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(zombie, "global_position", pos_center_tub, 1.45).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(0.3)
	# 2. Slowly turn inside the tub to face the open front edge (+Z local, away from hinge)
	tw.tween_property(zombie, "rotation:y", base_yaw + PI, 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if vis != null:
		tw.parallel().tween_property(vis, "rotation_degrees:x", 18.0, 0.85).set_trans(Tween.TRANS_SINE)
	# 3. Step over the front rim and climb down slowly onto the patio floor
	tw.tween_property(zombie, "global_position", pos_rim, 0.7).set_trans(Tween.TRANS_SINE)
	tw.tween_property(zombie, "global_position", pos_floor, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if vis != null:
		tw.parallel().tween_property(vis, "rotation_degrees:x", 0.0, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _play_crt_power_off_and_resume() -> void:
	_play_sfx(_sfx_crt_off, -2.0)
	_crt_off_bg.visible = true
	_crt_off_bg.color = Color(0.0, 0.0, 0.0, 0.0)
	_crt_off_line.visible = true
	_crt_off_line.scale = Vector2(1.0, 1.0)
	_crt_off_line.color = Color(0.95, 0.98, 1.0, 0.95)

	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	_crt_off_line.pivot_offset = vp_size * 0.5

	var tw: Tween = create_tween()
	tw.tween_property(_crt_off_bg, "color:a", 1.0, 0.14)
	tw.parallel().tween_property(_crt_off_line, "scale", Vector2(1.0, 0.012), 0.22).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(_crt_off_line, "scale", Vector2(0.0, 0.004), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_interval(0.35)
	tw.tween_callback(func() -> void:
		_crt_off_line.visible = false
		_crt_off_bg.visible = false
		_end_cutscene()
		GameManager.play_monologue("¿Qué fue eso...? ¡Los cuerpos revivieron! ¡Tengo que escapar ahora!", 5.5)
	)

# ---------------------------------------------------------------------------
# Spawning the 4 Revived Zombies (divided across the house)
# ---------------------------------------------------------------------------

func _spawn_basement_zombies() -> Array[EnemyBase]:
	var result: Array[EnemyBase] = []
	var house: Node = get_tree().current_scene
	var enemies_parent: Node = house.get_node_or_null("Enemies")
	if enemies_parent == null:
		enemies_parent = house

	var configs: Array[Dictionary] = [
		{
			"name": "Zombie_1",
			"variant": 1,
			"spawn": Vector3(-8.15, -3.4, 4.8),
			"route": PackedVector3Array([
				Vector3(-1.4, -3.4, 4.4), Vector3(4.6, -3.4, 4.0), Vector3(4.2, 0.0, -5.2),
				Vector3(-6.4, 0.0, -4.2), Vector3(-6.8, 0.0, 4.6), Vector3(0.4, 0.0, 5.6)
			])
		},
		{
			"name": "Zombie_2",
			"variant": 2,
			"spawn": Vector3(-6.5, -3.4, 4.8),
			"route": PackedVector3Array([
				Vector3(-1.2, -3.4, 3.6), Vector3(4.6, -3.4, 4.0), Vector3(0.4, 0.0, 4.2),
				Vector3(1.6, 3.6, 5.2), Vector3(-5.8, 3.6, -5.2), Vector3(-6.2, 3.6, 4.8), Vector3(6.6, 3.6, 5.6)
			])
		},
		{
			"name": "Zombie_3",
			"variant": 3,
			"spawn": Vector3(-4.85, -3.4, 4.8),
			"route": PackedVector3Array([
				Vector3(-1.6, -3.4, 1.2), Vector3(-6.2, -3.4, -2.0), Vector3(4.2, -3.4, -5.0),
				Vector3(4.6, -3.4, 4.0), Vector3(4.8, 0.0, 5.2), Vector3(0.0, 7.2, 0.5)
			])
		},
	]

	for cfg: Dictionary in configs:
		var z: EnemyBase = ENEMY_SCENE.instantiate() as EnemyBase
		if z == null:
			continue
		z.name = str(cfg["name"])
		z.display_name = "Cadáver Revivido"
		z.enemy_role = "zombie"
		z.zombie_variant = int(cfg["variant"])
		z.patrol_points = cfg["route"] as PackedVector3Array
		z.position = cfg["spawn"] as Vector3
		enemies_parent.add_child(z)
		result.append(z)
	return result

func _spawn_patio_shovel_with_white_smoke() -> Node3D:
	var house: Node = get_tree().current_scene
	if house == null:
		return null
	var items_parent: Node = house.get_node_or_null("Items")
	if items_parent == null:
		items_parent = house
	var existing: Node3D = items_parent.get_node_or_null("Pickup_PatioShovel") as Node3D
	if existing == null:
		existing = house.get_node_or_null("Pickup_PatioShovel") as Node3D
	var shovel: Node3D = existing
	if shovel == null:
		var inst: KeyItemPickup = PICKUP_SCENE.instantiate() as KeyItemPickup
		if inst == null:
			return null
		inst.name = "Pickup_PatioShovel"
		inst.item_kind = "shovel"
		items_parent.add_child(inst)
		inst.global_position = Vector3(14.6, 0.0, -8.78)
		inst.rotation_degrees = Vector3(-14.0, 12.0, 0.0)
		shovel = inst
	# White smoke puff revealing the shovel against the PatioNorthWall behind the freezer
	var smoke: CPUParticles3D = CPUParticles3D.new()
	smoke.name = "PatioShovelWhiteSmoke"
	smoke.amount = 22
	smoke.lifetime = 1.8
	smoke.explosiveness = 0.1
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = 0.16
	sm.height = 0.32
	sm.radial_segments = 8
	sm.rings = 4
	var smat: StandardMaterial3D = StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_color = Color(0.95, 0.97, 1.0, 0.78)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.material = smat
	smoke.mesh = sm
	smoke.direction = Vector3(0.0, 1.0, 0.0)
	smoke.spread = 32.0
	smoke.gravity = Vector3(0.0, 0.45, 0.0)
	smoke.initial_velocity_min = 0.3
	smoke.initial_velocity_max = 0.85
	house.add_child(smoke)
	smoke.global_position = Vector3(14.6, 0.65, -8.72)
	smoke.emitting = true
	get_tree().create_timer(9.0).timeout.connect(func() -> void:
		if is_instance_valid(smoke):
			smoke.queue_free()
	)
	return shovel

func _spawn_patio_zombie() -> EnemyBase:
	var house: Node = get_tree().current_scene
	var enemies_parent: Node = house.get_node_or_null("Enemies")
	if enemies_parent == null:
		enemies_parent = house
	var z: EnemyBase = ENEMY_SCENE.instantiate() as EnemyBase
	if z == null:
		return null
	z.name = "Zombie_4"
	z.display_name = "Cadáver Revivido"
	z.enemy_role = "zombie"
	z.zombie_variant = 4
	z.patrol_points = PackedVector3Array([
		Vector3(15.2, 0.0, -3.5), Vector3(12.2, 0.0, -3.5), Vector3(8.4, 0.0, -4.4),
		Vector3(4.6, 0.0, 5.2), Vector3(0.4, 0.0, 5.6), Vector3(-6.4, 0.0, 4.6), Vector3(15.2, 0.0, 2.8)
	])
	z.position = Vector3(15.6, 0.0, -4.4)
	enemies_parent.add_child(z)
	return z

func _cache_cold_room_corpses() -> void:
	_cold_room_corpses.clear()
	var house: Node = get_tree().current_scene
	var cold_room: Node = house.get_node_or_null("PropsAndInteractables/ColdRoomProps")
	if cold_room == null:
		return
	for child: Node in cold_room.get_children():
		if child is Node3D and child.name.begins_with("Corpse"):
			_cold_room_corpses.append(child as Node3D)

func _hide_cold_room_corpses() -> void:
	for c: Node3D in _cold_room_corpses:
		if is_instance_valid(c):
			c.visible = false

# ---------------------------------------------------------------------------
# Cutscene State Management
# ---------------------------------------------------------------------------

func _begin_cutscene() -> void:
	_is_playing = true
	_t = 0.0
	_prev_state = GameManager.current_state
	if _prev_state == GameManager.GameState.VIEWING_CAMERAS:
		var cam_sys: Node = get_tree().get_first_node_in_group("camera_system")
		if cam_sys != null and cam_sys.has_method("close_monitor"):
			cam_sys.call("close_monitor")
		_prev_state = GameManager.GameState.PLAYING
	GameManager.set_game_state(GameManager.GameState.CUTSCENE)
	_cin_cam.make_current()
	_ui_layer.visible = true
	_top_bar.visible = true
	_bottom_bar.visible = true
	_cctv_overlay.visible = false
	_fade_rect.color = Color(0.0, 0.0, 0.0, 1.0)

func _end_cutscene() -> void:
	_is_playing = false
	_cin_shake_intensity = 0.0
	_cin_dutch_deg = 0.0
	_corpse_shake_active = false
	_cleanup_temp_nodes()
	_active_seq = null
	_active_cutscene_id = ""
	_skip_context.clear()
	_spirit_node.visible = false
	if _spirit_smoke != null:
		_spirit_smoke.emitting = false
	_ui_layer.visible = false
	_set_subtitle("")
	var player: Node = get_tree().get_first_node_in_group("player")
	if player != null:
		var pcam: Camera3D = player.get_node_or_null("Head/Camera3D") as Camera3D
		if pcam != null:
			pcam.make_current()
	if _prev_state == GameManager.GameState.HIDING:
		GameManager.set_game_state(GameManager.GameState.HIDING)
	else:
		GameManager.set_game_state(GameManager.GameState.PLAYING)

func _set_cam_look(cam_pos: Vector3, target_pos: Vector3) -> void:
	_cin_dutch_deg = 0.0
	_cin_base_cam_pos = cam_pos
	_cin_cam_look_target = target_pos
	_cin_cam.global_position = cam_pos
	_cin_cam.look_at(target_pos, Vector3.UP)

func _cleanup_temp_nodes() -> void:
	for n: Node in _cin_temp_nodes:
		if is_instance_valid(n):
			n.queue_free()
	_cin_temp_nodes.clear()

func _set_subtitle(txt: String) -> void:
	if _subtitle_label != null:
		_subtitle_label.text = txt
		_subtitle_label.visible = not txt.is_empty()
	if not txt.is_empty():
		GameManager.play_dialogue_sound(0.72, 5)

# ---------------------------------------------------------------------------
# Visuals, UI & Audio Builders
# ---------------------------------------------------------------------------

func _build_camera_and_ui() -> void:
	_cin_cam = Camera3D.new()
	_cin_cam.name = "CinematicCamera"
	_cin_cam.fov = 62.0
	_cin_cam.near = 0.05
	_cin_cam.far = 120.0
	add_child(_cin_cam)

	_ui_layer = CanvasLayer.new()
	_ui_layer.layer = 30
	_ui_layer.visible = false
	add_child(_ui_layer)

	_cctv_overlay = Control.new()
	_cctv_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cctv_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cctv_overlay.visible = false
	var tint: ColorRect = ColorRect.new()
	tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	tint.color = Color(0.08, 0.22, 0.1, 0.22)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cctv_overlay.add_child(tint)
	_cctv_rec_label = Label.new()
	_cctv_rec_label.offset_left = 28.0
	_cctv_rec_label.offset_top = 66.0
	_cctv_rec_label.text = "● REC  —  CAM-01 SÓTANO"
	_cctv_rec_label.add_theme_font_size_override("font_size", 20)
	_cctv_rec_label.add_theme_color_override("font_color", Color(1.0, 0.2, 0.16, 1.0))
	_cctv_overlay.add_child(_cctv_rec_label)
	_ui_layer.add_child(_cctv_overlay)

	_top_bar = ColorRect.new()
	_top_bar.anchor_right = 1.0
	_top_bar.offset_bottom = 52.0
	_top_bar.color = Color(0.0, 0.0, 0.0, 1.0)
	_top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(_top_bar)

	_bottom_bar = ColorRect.new()
	_bottom_bar.anchor_top = 1.0
	_bottom_bar.anchor_right = 1.0
	_bottom_bar.anchor_bottom = 1.0
	_bottom_bar.offset_top = -52.0
	_bottom_bar.color = Color(0.0, 0.0, 0.0, 1.0)
	_bottom_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(_bottom_bar)

	_subtitle_label = Label.new()
	_subtitle_label.anchor_left = 0.5
	_subtitle_label.anchor_right = 0.5
	_subtitle_label.anchor_top = 1.0
	_subtitle_label.anchor_bottom = 1.0
	_subtitle_label.offset_left = -450.0
	_subtitle_label.offset_right = 450.0
	_subtitle_label.offset_top = -114.0
	_subtitle_label.offset_bottom = -56.0
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle_label.add_theme_font_size_override("font_size", 18)
	_subtitle_label.add_theme_color_override("font_color", Color(0.96, 0.91, 0.82, 0.98))
	_subtitle_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.98))
	_subtitle_label.add_theme_constant_override("shadow_offset_x", 2)
	_subtitle_label.add_theme_constant_override("shadow_offset_y", 2)
	_subtitle_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(_subtitle_label)

	_fade_rect = ColorRect.new()
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(_fade_rect)

	_glitch_flash = ColorRect.new()
	_glitch_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_glitch_flash.color = Color(0.28, 0.01, 0.01, 0.0)
	_glitch_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(_glitch_flash)

	_crt_off_bg = ColorRect.new()
	_crt_off_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_crt_off_bg.color = Color(0.0, 0.0, 0.0, 0.0)
	_crt_off_bg.visible = false
	_crt_off_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(_crt_off_bg)

	_crt_off_line = ColorRect.new()
	_crt_off_line.set_anchors_preset(Control.PRESET_FULL_RECT)
	_crt_off_line.color = Color(0.95, 0.98, 1.0, 0.95)
	_crt_off_line.visible = false
	_crt_off_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(_crt_off_line)

func _build_spirit_visual() -> void:
	_spirit_node = Node3D.new()
	_spirit_node.name = "BlackSpirit"
	_spirit_node.visible = false
	add_child(_spirit_node)

	# Elongated pitch-black spectral core
	var core_mat: StandardMaterial3D = StandardMaterial3D.new()
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_mat.albedo_color = Color(0.0, 0.0, 0.0, 1.0)

	var core: MeshInstance3D = MeshInstance3D.new()
	var sm: CapsuleMesh = CapsuleMesh.new()
	sm.radius = 0.22
	sm.height = 0.72
	core.mesh = sm
	core.material_override = core_mat
	_spirit_node.add_child(core)

	# Upper cowl / skull silhouette
	var head: MeshInstance3D = MeshInstance3D.new()
	var hm: SphereMesh = SphereMesh.new()
	hm.radius = 0.17
	hm.height = 0.42
	head.mesh = hm
	head.material_override = core_mat
	head.position = Vector3(0.0, 0.26, 0.0)
	_spirit_node.add_child(head)

	# Faint flickering crimson eyes nestled inside the shadow
	_spirit_eyes.clear()
	_spirit_eye_mat = StandardMaterial3D.new()
	_spirit_eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_spirit_eye_mat.albedo_color = Color(1.0, 0.05, 0.03, 1.0)
	_spirit_eye_mat.emission_enabled = true
	_spirit_eye_mat.emission = Color(1.0, 0.04, 0.02, 1.0)
	_spirit_eye_mat.emission_energy_multiplier = 2.2
	for side: float in [-1.0, 1.0]:
		var eye: MeshInstance3D = MeshInstance3D.new()
		var em: SphereMesh = SphereMesh.new()
		em.radius = 0.022
		em.height = 0.032
		eye.mesh = em
		eye.material_override = _spirit_eye_mat
		eye.position = Vector3(side * 0.062, 0.27, -0.155)
		_spirit_node.add_child(eye)
		_spirit_eyes.append(eye)

	# Trailing dark smoke wisps
	var wisp_mat: StandardMaterial3D = StandardMaterial3D.new()
	wisp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wisp_mat.albedo_color = Color(0.01, 0.008, 0.014, 0.72)
	wisp_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	_spirit_orbs.clear()
	for i: int in range(7):
		var orb: MeshInstance3D = MeshInstance3D.new()
		var os: SphereMesh = SphereMesh.new()
		os.radius = 0.12 + float(i % 3) * 0.045
		os.height = os.radius * 2.2
		orb.mesh = os
		orb.material_override = wisp_mat
		_spirit_node.add_child(orb)
		_spirit_orbs.append(orb)

	# 4 orbiting jagged shadow tendrils
	_spirit_tendrils.clear()
	for ti: int in range(4):
		var pivot: Node3D = Node3D.new()
		var tendril: MeshInstance3D = MeshInstance3D.new()
		var tm: CylinderMesh = CylinderMesh.new()
		tm.top_radius = 0.012
		tm.bottom_radius = 0.075
		tm.height = 0.82
		tm.radial_segments = 6
		tendril.mesh = tm
		tendril.material_override = wisp_mat
		tendril.position = Vector3(0.24, -0.18, 0.0)
		tendril.rotation_degrees = Vector3(14.0, 0.0, -24.0)
		pivot.add_child(tendril)
		_spirit_node.add_child(pivot)
		_spirit_tendrils.append(pivot)

	# Continuous dark smoke trail CPUParticles3D
	_spirit_smoke = CPUParticles3D.new()
	_spirit_smoke.name = "SpiritSmokeTrail"
	_spirit_smoke.amount = 28
	_spirit_smoke.lifetime = 0.95
	_spirit_smoke.local_coords = false
	var pm: SphereMesh = SphereMesh.new()
	pm.radius = 0.13
	pm.height = 0.26
	pm.radial_segments = 6
	pm.rings = 3
	var pmat: StandardMaterial3D = StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.albedo_color = Color(0.015, 0.01, 0.02, 0.65)
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.material = pmat
	_spirit_smoke.mesh = pm
	_spirit_smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_spirit_smoke.emission_sphere_radius = 0.22
	_spirit_smoke.direction = Vector3(0.0, 1.0, 0.0)
	_spirit_smoke.spread = 48.0
	_spirit_smoke.gravity = Vector3(0.0, 0.45, 0.0)
	_spirit_smoke.initial_velocity_min = 0.15
	_spirit_smoke.initial_velocity_max = 0.55
	_spirit_smoke.emitting = false
	_spirit_node.add_child(_spirit_smoke)

func _setup_audio() -> void:
	_audio_player = AudioStreamPlayer.new()
	add_child(_audio_player)
	_sfx_door = _synth_sfx(84.0, 0.55, 7.5, true)
	_sfx_spirit = _synth_sfx(210.0, 1.35, 2.2, true)
	_sfx_snap = _synth_sfx(920.0, 0.18, 22.0, true)
	_sfx_crt_off = _synth_sfx(1850.0, 0.32, 14.0, false)
	_sfx_shatter = _synth_sfx(1480.0, 0.42, 8.5, true)
	_sfx_zap = _synth_sfx(640.0, 0.36, 12.0, true)
	_sfx_rumble = _synth_sfx(52.0, 1.4, 2.0, true)

func _macabre_cut() -> void:
	_play_sfx(_sfx_rumble, -2.5)
	if _glitch_flash != null:
		_glitch_flash.color = Color(0.32, 0.012, 0.012, 0.62)
		var tw: Tween = create_tween()
		tw.tween_property(_glitch_flash, "color:a", 0.0, 0.38).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)

# ---------------------------------------------------------------------------
# 3. ALL REVIVED KILLED -> 5-SCENE DROSE AWAKENING CINEMATIC
# ---------------------------------------------------------------------------

func play_drose_awakening() -> void:
	if _is_playing:
		get_tree().create_timer(0.5).timeout.connect(play_drose_awakening)
		return
	if GameManager.current_state == GameManager.GameState.CAUGHT or GameManager.current_state == GameManager.GameState.ESCAPED:
		return
	_begin_cutscene()

	var house: Node = get_tree().current_scene
	var house_details: Node = house.get_node_or_null("HouseDetails")
	var urn: Node3D = house_details.get_node_or_null("LivingRoomUrn") as Node3D if house_details != null else null
	var ritual_room: Node = get_tree().get_first_node_in_group("ritual_room")
	var front_door_pivot: Node3D = house.get_node_or_null("PropsAndInteractables/FrontDoorPivot") as Node3D
	var elec_mesh: CSGBox3D = front_door_pivot.get_node_or_null("ElectricalLockMesh") as CSGBox3D if front_door_pivot != null else null
	var lights_node: Node = house.get_node_or_null("Lights")
	var enemies_parent: Node = house.get_node_or_null("Enemies")
	if enemies_parent == null:
		enemies_parent = house

	var drose_holder: Array[EnemyBase] = []
	var smoke_ref: Array[CPUParticles3D] = []
	_active_cutscene_id = "drose_awakening"
	_skip_context = { "urn": urn, "ritual_room": ritual_room, "elec_mesh": elec_mesh, "smoke_ref": smoke_ref }

	_active_seq = create_tween()
	var seq: Tween = _active_seq

	# === ESCENA 1: Del jarrón de la sala emerge el espíritu negro con humo ===
	seq.tween_callback(func() -> void:
		_set_cam_look(Vector3(-5.9, 1.32, 5.6), Vector3(-7.6, 0.78, 7.6))
		_spirit_node.visible = true
		_spirit_node.global_position = Vector3(-7.6, 0.72, 7.6)
		_spirit_node.scale = Vector3(0.28, 0.28, 0.28)
		_play_sfx(_sfx_spirit, -1.5)
		_play_sfx(_sfx_rumble, -3.5)
		_set_subtitle("")

		var smoke: CPUParticles3D = CPUParticles3D.new()
		smoke.name = "DroseUrnSmoke"
		smoke.position = Vector3(-7.6, 0.96, 7.6)
		smoke.amount = 24
		smoke.lifetime = 1.6
		smoke.explosiveness = 0.08
		var sm: SphereMesh = SphereMesh.new()
		sm.radius = 0.14
		sm.height = 0.28
		sm.radial_segments = 8
		sm.rings = 4
		var smat: StandardMaterial3D = StandardMaterial3D.new()
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.albedo_color = Color(0.015, 0.01, 0.02, 0.75)
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.material = smat
		smoke.mesh = sm
		smoke.direction = Vector3(0.0, 1.0, 0.0)
		smoke.spread = 28.0
		smoke.gravity = Vector3(0.0, 0.65, 0.0)
		smoke.initial_velocity_min = 0.45
		smoke.initial_velocity_max = 1.25
		house.add_child(smoke)
		smoke.emitting = true
		smoke_ref.append(smoke)

		var tw_sp: Tween = create_tween().set_parallel(true)
		tw_sp.tween_property(_spirit_node, "global_position", Vector3(-7.6, 1.85, 7.25), 2.5).set_trans(Tween.TRANS_SINE)
		tw_sp.tween_property(_spirit_node, "scale", Vector3(1.25, 1.25, 1.25), 2.5)
		if urn != null:
			var orig_x: float = urn.position.x
			var tw_u: Tween = create_tween()
			for _k: int in range(10):
				tw_u.tween_property(urn, "position:x", orig_x + 0.045, 0.09)
				tw_u.tween_property(urn, "position:x", orig_x - 0.045, 0.09)
			tw_u.tween_property(urn, "position:x", orig_x, 0.08)
	)
	seq.tween_property(_fade_rect, "color:a", 0.0, 0.5)
	seq.tween_interval(2.7)

	# === ESCENA 2: Se rompe el jarrón ===
	seq.tween_callback(func() -> void:
		_macabre_cut()
		_play_sfx(_sfx_shatter, -1.0)
		if urn != null:
			urn.visible = false
		_spawn_urn_shards(house, Vector3(-7.6, 0.78, 7.6))
		var tw_grow: Tween = create_tween()
		tw_grow.tween_property(_spirit_node, "scale", Vector3(1.85, 1.85, 1.85), 1.4).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		_set_subtitle("")
	)
	seq.tween_interval(2.4)

	# === ESCENA 3: Se materializa Drosé (ente negro de ojos rojos) ===
	seq.tween_callback(func() -> void:
		_macabre_cut()
		_set_cam_look(Vector3(-4.2, 1.48, 3.8), Vector3(-6.2, 1.45, 6.4))
		_spirit_node.global_position = Vector3(-6.2, 1.1, 6.4)
		_spirit_node.scale = Vector3(1.4, 1.6, 1.4)
		_play_sfx(_sfx_spirit, -1.0)
		_set_subtitle("")

		var drose: EnemyBase = ENEMY_SCENE.instantiate() as EnemyBase
		if drose != null:
			drose.name = "Drose"
			drose.display_name = "Drosé"
			drose.enemy_role = "drose"
			drose.position = Vector3(-6.2, -1.1, 6.4)
			drose.set_physics_process(false)
			enemies_parent.add_child(drose)
			drose.look_at(Vector3(-4.2, 0.0, 3.8), Vector3.UP)
			drose_holder.append(drose)
			var tw_rise: Tween = create_tween()
			tw_rise.tween_property(drose, "position:y", 0.0, 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		var tw_fade_sp: Tween = create_tween()
		tw_fade_sp.tween_property(_spirit_node, "scale", Vector3(0.05, 0.05, 0.05), 1.7)
		tw_fade_sp.tween_callback(func() -> void:
			_spirit_node.visible = false
			if not smoke_ref.is_empty() and is_instance_valid(smoke_ref[0]):
				smoke_ref[0].emitting = false
		)
	)
	seq.tween_interval(3.0)

	# === ESCENA 4: Se va la luz, titila y se rompe el fusible/sistema eléctrico ===
	seq.tween_callback(func() -> void:
		_macabre_cut()
		_set_cam_look(Vector3(0.3, 1.5, 5.8), Vector3(0.0, 1.35, 8.86))
		_play_sfx(_sfx_zap, -1.0)
		GameManager.break_front_door_electrical()
		if elec_mesh != null:
			elec_mesh.visible = true
			var burnt_mat: StandardMaterial3D = StandardMaterial3D.new()
			burnt_mat.albedo_color = Color(0.08, 0.06, 0.06, 1.0)
			burnt_mat.roughness = 0.96
			elec_mesh.material = burnt_mat
		_spawn_electrical_sparks(house, Vector3(-0.58, 1.35, 8.78))
		# Spawn emergency spare fuse in the Attic so an alternate escape stays possible
		var spare: KeyItemPickup = PICKUP_SCENE.instantiate() as KeyItemPickup
		if spare != null:
			spare.name = "Pickup_SpareFuse"
			spare.item_kind = "spare_fuse"
			spare.position = Vector3(-4.8, 7.98, 3.5)
			house.add_child(spare)
		# Frantic house light flicker ending in blackout
		if lights_node != null:
			var tw_fl: Tween = create_tween()
			for _k: int in range(6):
				tw_fl.tween_callback(func() -> void:
					for ch: Node in lights_node.get_children():
						if ch is Light3D:
							(ch as Light3D).visible = not (ch as Light3D).visible
				)
				tw_fl.tween_interval(0.14)
			tw_fl.tween_callback(func() -> void:
				if ritual_room != null and ritual_room.has_method("set_blackout"):
					ritual_room.call("set_blackout", true)
			)
		elif ritual_room != null and ritual_room.has_method("set_blackout"):
			ritual_room.call("set_blackout", true)
		_set_subtitle("")
	)
	seq.tween_interval(3.4)

	# === ESCENA 5: Cae un libro de la estantería de la sala y abre el pasadizo secreto ===
	seq.tween_callback(func() -> void:
		_macabre_cut()
		_set_cam_look(Vector3(-4.4, 1.35, 6.1), Vector3(-4.2, 1.1, 8.78))
		_play_sfx(_sfx_door, -2.5)
		if ritual_room != null and ritual_room.has_method("animate_book_fall_and_open"):
			ritual_room.call("animate_book_fall_and_open")
		_set_subtitle("DIRÍGETE AL PASADIZO SECRETO, RECOGE EL LIBRO Y APAGA LAS 7 VELAS")
	)
	seq.tween_interval(3.4)

	# === Regresar al jugador con Drosé activo ===
	seq.tween_property(_fade_rect, "color:a", 1.0, 0.55)
	seq.tween_callback(func() -> void:
		if not smoke_ref.is_empty() and is_instance_valid(smoke_ref[0]):
			smoke_ref[0].queue_free()
		var player: Node3D = get_tree().get_first_node_in_group("player") as Node3D
		if not drose_holder.is_empty() and is_instance_valid(drose_holder[0]):
			var drose_node: EnemyBase = drose_holder[0]
			var spawn_pos: Vector3 = Vector3(-6.2, 0.0, 6.4)
			if player != null and player.global_position.distance_to(spawn_pos) < 7.5:
				spawn_pos = Vector3(1.6, 0.0, 3.2)
				if player.global_position.distance_to(spawn_pos) < 6.5:
					spawn_pos = Vector3(1.2, 3.6, -2.5)
			drose_node.global_position = spawn_pos
			drose_node.set_physics_process(true)
		GameManager.set_alert_level(GameManager.AlertLevel.INSISTENT_SEARCH)
		_end_cutscene()
		GameManager.show_message("DIRÍGETE AL PASADIZO SECRETO, RECOGE EL LIBRO Y APAGA LAS 7 VELAS", 7.5)
	)

func play_drose_banishment() -> void:
	if _is_playing:
		return
	GameManager.drose_enraged_chase = false
	GameManager.house_shake_intensity = 0.0
	_begin_cutscene()

	var house: Node = get_tree().current_scene
	var ritual_room: Node = get_tree().get_first_node_in_group("ritual_room")
	var drose_nodes: Array[Node] = []
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		if node is EnemyBase and (node as EnemyBase).enemy_role == "drose":
			var dn: EnemyBase = node as EnemyBase
			dn.set_physics_process(false)
			dn.velocity = Vector3.ZERO
			drose_nodes.append(dn)

	var house_details: Node = house.get_node_or_null("HouseDetails")
	var fp: Node = house_details.get_node_or_null("LivingRoomFireplace") if house_details != null else null
	var ember_light: OmniLight3D = fp.get_node_or_null("EmberLight") as OmniLight3D if fp != null else null
	_active_cutscene_id = "drose_banishment"
	_skip_context = {}

	_active_seq = create_tween()
	var seq: Tween = _active_seq

	# Toma 1 (0.0 - 3.1s): El Libro del Ritual cae sobre los leños y arde en la chimenea
	seq.tween_callback(func() -> void:
		_set_cam_look(Vector3(-6.8, 1.12, 5.9), Vector3(-6.8, 0.42, 8.55))
		_play_sfx(_sfx_spirit, -2.0)
		_spawn_burning_ritual_book(house, Vector3(-6.8, 0.28, 8.48))
		if ember_light != null:
			var tw_el: Tween = create_tween()
			tw_el.tween_property(ember_light, "light_energy", 5.0, 0.9).set_trans(Tween.TRANS_SINE)
		var tw_c1: Tween = create_tween()
		tw_c1.tween_method(func(w: float) -> void:
			_cin_base_cam_pos = Vector3(-6.8, 1.12, 5.9).lerp(Vector3(-6.8, 0.92, 6.75), w)
			_cin_cam_look_target = Vector3(-6.8, 0.42, 8.55)
			_cin_cam.global_position = _cin_base_cam_pos
			_cin_cam.look_at(_cin_cam_look_target, Vector3.UP)
		, 0.0, 1.0, 2.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_spawn_electrical_sparks(house, Vector3(-6.8, 0.42, 8.45))
		_set_subtitle("")
	)
	seq.tween_property(_fade_rect, "color:a", 0.0, 0.45)
	seq.tween_interval(2.65)

	# Toma 2 (3.1 - 8.0s): Derrota, agonía y desvanecimiento progresivo de Drosé
	seq.tween_callback(func() -> void:
		_macabre_cut()
		_play_sfx(_sfx_rumble, -1.0)
		_play_sfx(_sfx_spirit, -1.5)
		_set_cam_look(Vector3(-3.6, 1.28, 3.3), Vector3(-5.4, 1.15, 5.8))
		_cin_shake_intensity = 0.42
		if not drose_nodes.is_empty() and is_instance_valid(drose_nodes[0]):
			var d: EnemyBase = drose_nodes[0] as EnemyBase
			d.global_position = Vector3(-5.4, 0.0, 5.8)
			d.look_at(Vector3(-3.6, 0.0, 3.3), Vector3.UP)
			d.play_banishment_death()
		var tw_c2: Tween = create_tween()
		tw_c2.tween_method(func(w: float) -> void:
			_cin_base_cam_pos = Vector3(-3.6, 1.28, 3.3).lerp(Vector3(-4.2, 1.36, 4.1), w)
			_cin_cam_look_target = Vector3(-5.4, 1.15, 5.8).lerp(Vector3(-5.4, 1.08, 5.8), w)
			if _cin_shake_intensity <= 0.001:
				_cin_cam.global_position = _cin_base_cam_pos
				_cin_cam.look_at(_cin_cam_look_target, Vector3.UP)
		, 0.0, 1.0, 4.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_set_subtitle("")
	)
	seq.tween_interval(1.6)
	seq.tween_callback(func() -> void:
		_play_sfx(_sfx_shatter, -4.0)
		_cin_shake_intensity = 0.68
	)
	seq.tween_interval(1.4)
	seq.tween_callback(func() -> void:
		var tw_sh: Tween = create_tween()
		tw_sh.tween_property(self, "_cin_shake_intensity", 0.0, 1.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)
	seq.tween_interval(1.9)

	# Toma 3 (8.0 - 10.4s): Vuelve la luz y escapa a la cinemática normal SIN Drosé en la ventana
	seq.tween_callback(func() -> void:
		_cin_shake_intensity = 0.0
		_cleanup_temp_nodes()
		_set_cam_look(Vector3(-3.2, 1.55, 2.8), Vector3(-5.6, 1.2, 6.0))
		for dn: Node in drose_nodes:
			if is_instance_valid(dn):
				dn.queue_free()
		if ritual_room != null and ritual_room.has_method("set_blackout"):
			ritual_room.call("set_blackout", false)
		if ember_light != null:
			ember_light.light_energy = 0.85
		_set_subtitle("")
	)
	seq.tween_interval(2.0)
	seq.tween_property(_fade_rect, "color:a", 1.0, 0.65)
	seq.tween_callback(func() -> void:
		get_tree().change_scene_to_file("res://scenes/ui/EscapeCinematic.tscn")
	)

func _spawn_burning_ritual_book(parent: Node, origin: Vector3) -> void:
	var root: Node3D = Node3D.new()
	root.name = "BurningRitualBookTemp"
	root.position = origin + Vector3(0.0, 0.85, -0.18)
	parent.add_child(root)
	_cin_temp_nodes.append(root)

	# Book cover & glowing crimson sigil
	var cover: MeshInstance3D = MeshInstance3D.new()
	var cbm: BoxMesh = BoxMesh.new()
	cbm.size = Vector3(0.32, 0.065, 0.38)
	cover.mesh = cbm
	var cmat: StandardMaterial3D = StandardMaterial3D.new()
	cmat.albedo_color = Color(0.08, 0.04, 0.04, 1.0)
	cmat.roughness = 0.85
	cover.material_override = cmat
	root.add_child(cover)

	var sigil: MeshInstance3D = MeshInstance3D.new()
	var sbm: BoxMesh = BoxMesh.new()
	sbm.size = Vector3(0.14, 0.015, 0.18)
	sigil.mesh = sbm
	var smat: StandardMaterial3D = StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_color = Color(1.0, 0.18, 0.06, 1.0)
	smat.emission_enabled = true
	smat.emission = Color(1.0, 0.15, 0.04, 1.0)
	smat.emission_energy_multiplier = 3.5
	sigil.material_override = smat
	sigil.position = Vector3(0.0, 0.036, 0.0)
	root.add_child(sigil)

	# Animated 3D flame cones
	var flame_colors: Array[Color] = [
		Color(1.0, 0.42, 0.08, 0.92),
		Color(1.0, 0.72, 0.18, 0.88),
		Color(0.95, 0.18, 0.06, 0.85)
	]
	for i: int in range(3):
		var fl: MeshInstance3D = MeshInstance3D.new()
		var cm: CylinderMesh = CylinderMesh.new()
		cm.top_radius = 0.02
		cm.bottom_radius = 0.16 - float(i) * 0.03
		cm.height = 0.58 - float(i) * 0.10
		cm.radial_segments = 8
		fl.mesh = cm
		var fmat: StandardMaterial3D = StandardMaterial3D.new()
		fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fmat.albedo_color = flame_colors[i]
		fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fl.material_override = fmat
		fl.position = Vector3(float(i - 1) * 0.08, 0.24, 0.0)
		fl.scale = Vector3(0.2, 0.1, 0.2)
		root.add_child(fl)
		var tw_f: Tween = create_tween()
		tw_f.tween_interval(0.38)
		tw_f.tween_property(fl, "scale", Vector3(1.1, 1.35, 1.1), 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw_f.tween_property(fl, "scale", Vector3(0.88, 1.65, 0.88), 0.45)
		tw_f.tween_property(fl, "scale", Vector3(1.22, 1.25, 1.22), 0.45)

	# Drop book into logs & char it
	var tw_b: Tween = create_tween()
	tw_b.tween_property(root, "position", origin, 0.42).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw_b.parallel().tween_property(root, "rotation_degrees", Vector3(8.0, 22.0, -6.0), 0.42)
	tw_b.tween_property(cmat, "albedo_color", Color(0.02, 0.015, 0.015, 1.0), 1.6)
	tw_b.parallel().tween_property(smat, "emission_energy_multiplier", 6.5, 1.2)

	# Rising fire embers & dark smoke
	var fire_p: CPUParticles3D = CPUParticles3D.new()
	fire_p.position = origin + Vector3(0.0, 0.08, 0.0)
	fire_p.amount = 34
	fire_p.lifetime = 1.2
	var pm: BoxMesh = BoxMesh.new()
	pm.size = Vector3(0.04, 0.04, 0.04)
	var pmat: StandardMaterial3D = StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.albedo_color = Color(1.0, 0.48, 0.12, 1.0)
	pm.material = pmat
	fire_p.mesh = pm
	fire_p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fire_p.emission_box_extents = Vector3(0.28, 0.05, 0.22)
	fire_p.direction = Vector3(0.0, 1.0, 0.0)
	fire_p.spread = 28.0
	fire_p.gravity = Vector3(0.0, 1.8, 0.0)
	fire_p.initial_velocity_min = 0.6
	fire_p.initial_velocity_max = 1.6
	parent.add_child(fire_p)
	fire_p.emitting = true
	_cin_temp_nodes.append(fire_p)

func _spawn_urn_shards(parent: Node, origin: Vector3) -> void:
	var shard_mat: StandardMaterial3D = StandardMaterial3D.new()
	shard_mat.albedo_color = Color(0.11, 0.09, 0.13, 1.0)
	shard_mat.roughness = 0.55
	for i: int in range(12):
		var sh: MeshInstance3D = MeshInstance3D.new()
		var bm: BoxMesh = BoxMesh.new()
		bm.size = Vector3(randf_range(0.06, 0.13), randf_range(0.04, 0.09), randf_range(0.03, 0.08))
		sh.mesh = bm
		sh.material_override = shard_mat
		sh.global_position = origin
		parent.add_child(sh)
		var ang: float = (TAU / 12.0) * float(i) + randf_range(-0.2, 0.2)
		var dist: float = randf_range(0.45, 1.35)
		var dest: Vector3 = Vector3(origin.x + cos(ang) * dist, 0.04, origin.z + sin(ang) * dist)
		var tw: Tween = create_tween().set_parallel(true)
		tw.tween_property(sh, "global_position", dest, randf_range(0.45, 0.78)).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.tween_property(sh, "rotation_degrees", Vector3(randf_range(-180.0, 180.0), randf_range(-180.0, 180.0), randf_range(-180.0, 180.0)), 0.65)

func _spawn_electrical_sparks(parent: Node, origin: Vector3) -> void:
	var sparks: CPUParticles3D = CPUParticles3D.new()
	sparks.position = origin
	sparks.amount = 20
	sparks.lifetime = 0.55
	sparks.one_shot = true
	sparks.explosiveness = 0.85
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(0.035, 0.035, 0.035)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.72, 0.22, 1.0)
	bm.material = mat
	sparks.mesh = bm
	sparks.direction = Vector3(0.0, 0.6, -1.0)
	sparks.spread = 58.0
	sparks.gravity = Vector3(0.0, -7.5, 0.0)
	sparks.initial_velocity_min = 1.6
	sparks.initial_velocity_max = 3.8
	parent.add_child(sparks)
	sparks.emitting = true
	get_tree().create_timer(2.5).timeout.connect(sparks.queue_free)

func _play_sfx(stream: AudioStreamWAV, vol_db: float) -> void:
	if _audio_player == null or stream == null:
		return
	_audio_player.stream = stream
	_audio_player.volume_db = vol_db
	_audio_player.play()

func _synth_sfx(freq: float, dur: float, decay: float, noisy: bool) -> AudioStreamWAV:
	var sr: int = 22050
	var total: int = int(sr * dur)
	var data: PackedByteArray = PackedByteArray()
	data.resize(total * 2)
	var lp: float = 0.0
	for i: int in range(total):
		var t: float = float(i) / float(sr)
		var env: float = exp(-t * decay)
		var tone: float = sin(TAU * freq * t * (1.0 - t * 0.65)) * 0.55
		var n: float = 0.0
		if noisy:
			lp = lerpf(lp, randf() * 2.0 - 1.0, 0.22)
			n = lp * 0.55
		data.encode_s16(i * 2, int(clampf((tone + n) * env, -1.0, 1.0) * 32767.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.stereo = false
	wav.data = data
	return wav
