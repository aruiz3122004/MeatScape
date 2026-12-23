extends SceneTree
## TEMPORARY diagnostic probe (Phase 3 verification). Delete after use.

const SCENE_PATH: String = "res://scenes/world/MeatScapeHouse.tscn"
const HIJOS_STUCK: Vector3 = Vector3(0.656864, 0.000696, 3.725206)

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene: PackedScene = load(SCENE_PATH) as PackedScene
	var inst: Node = scene.instantiate()
	root.add_child(inst)
	await process_frame
	await physics_frame
	var player: Node = inst.get_node_or_null("Player")
	if player != null:
		inst.remove_child(player)
		player.queue_free()
	for f: int in range(int(5.0 * 60.0)):
		await physics_frame
	# Door states after 5s
	print("--- doors after 5s ---")
	_dump_doors(inst)
	var enemies: Array = get_nodes_in_group("enemies")
	for e: Node in enemies:
		if str(e.name) == "Hijo":
			await _test_variants(e as CharacterBody3D)
	quit(0)

func _dump_doors(inst: Node) -> void:
	for n: Node in inst.find_children("*", "StaticBody3D", true, false):
		if n.has_method("force_open"):
			var typ: String = str(n.get("interaction_type"))
			var opened: bool = bool(n.call("is_open_state")) if n.has_method("is_open_state") else false
			var p: Vector3 = (n as Node3D).global_position
			print("  door ", inst.get_path_to(n), " type=", typ, " open=", opened, " pos=", p)

func _test_variants(body: CharacterBody3D) -> void:
	for f: int in range(10):
		await physics_frame
	print("--- Hijo variants (start pos=", body.global_position, ") ---")
	body.set_physics_process(false)
	var agent: NavigationAgent3D = body.get_node("NavigationAgent3D") as NavigationAgent3D
	var next_pos: Vector3 = agent.get_next_path_position()
	var desired: Vector3 = next_pos - body.global_position
	desired.y = 0.0
	desired = desired.normalized()
	print("  next_pos=", next_pos, " desired=", desired, " speed investigate=", body.get("investigate_speed"))
	var variants: Array = [
		["default via _move", {}, true],
		["floor_block_on_wall=false", {"floor_block_on_wall": false}, true],
		["floor_stop_on_slope=false", {"floor_stop_on_slope": false}, true],
		["floor_constant_speed=false", {"floor_constant_speed": false}, true],
		["floor_snap_length=0", {"floor_snap_length": 0.0}, true],
		["all relaxed", {"floor_block_on_wall": false, "floor_stop_on_slope": false, "floor_constant_speed": false, "floor_snap_length": 0.0}, true],
		["raw velocity (no gravity)", {"floor_block_on_wall": true, "floor_stop_on_slope": true, "floor_constant_speed": true, "floor_snap_length": 0.4}, false],
	]
	for v: Array in variants:
		body.global_position = HIJOS_STUCK
		body.velocity = Vector3.ZERO
		var props: Dictionary = v[1]
		for k: String in props.keys():
			body.set(k, props[k])
		var use_method: bool = bool(v[2])
		var floor_frames: int = 0
		for step: int in range(60):
			if use_method:
				body.call("_move_along_path", 1.0 / 60.0, 2.0)
			else:
				body.velocity = Vector3(desired.x * 2.0, -0.5, desired.z * 2.0)
				body.move_and_slide()
			if body.is_on_floor():
				floor_frames += 1
		print("  [", v[0], "] -> pos=", body.global_position, " moved=", snappedf(HIJOS_STUCK.distance_to(body.global_position), 0.001), " vel=", body.velocity, " floor=", body.is_on_floor(), " on_floor_frames=", floor_frames, " slides=", body.get_slide_collision_count())
