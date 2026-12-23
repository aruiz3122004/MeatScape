extends SceneTree
## TEMPORARY diagnostic probe (Phase 3 verification). Delete after use.
## Runs the AI sim until enemies stall, then dumps collisions and path data.

const SCENE_PATH: String = "res://scenes/world/MeatScapeHouse.tscn"
const SIM_SECONDS: float = 135.0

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
	var enemies: Array = get_nodes_in_group("enemies")
	enemies.sort_custom(func(a: Node, b: Node) -> bool: return str(a.name) < str(b.name))
	var last_pos: Dictionary = {}
	var still: Dictionary = {}
	var dumped: Dictionary = {}
	for e: Node in enemies:
		last_pos[e.name] = (e as Node3D).global_position
		still[e.name] = 0
		dumped[e.name] = false
	var frames: int = int(SIM_SECONDS * 60.0)
	for frame: int in range(frames):
		await physics_frame
		if frame % 10 != 0:
			continue
		for e: Node in enemies:
			var body: CharacterBody3D = e as CharacterBody3D
			var pos: Vector3 = body.global_position
			var moved: float = pos.distance_to(last_pos[e.name] as Vector3)
			last_pos[e.name] = pos
			if moved < 0.02:
				still[e.name] = int(still[e.name]) + 1
			else:
				still[e.name] = 0
			# 20 checks = ~3.3 s still (frame increments of 10 = 1/6 s -> 20 = 3.3 s)
			if int(still[e.name]) >= 20 and not bool(dumped[e.name]):
				dumped[e.name] = true
				print("=== STALL ", e.name, " at t=", snappedf(float(frame) / 60.0, 0.1), " st=", int(e.get("state")), " pos=", pos)
				_dump(e as CharacterBody3D)
	# end
	print("=== END")
	for e: Node in enemies:
		var body: CharacterBody3D = e as CharacterBody3D
		print("   ", e.name, " st=", int(e.get("state")), " pos=", body.global_position, " dumped=", dumped[e.name])
	quit(0)

func _dump(body: CharacterBody3D) -> void:
	var agent: NavigationAgent3D = body.get("nav_agent") as NavigationAgent3D
	var path: PackedVector3Array = agent.get_current_navigation_path()
	print("    vel=", body.velocity, " floor=", body.is_on_floor(), " wall=", body.is_on_wall(), " nav_ready=", body.get("_nav_ready"))
	print("    target=", body.call("_target_position"), " nav_target=", agent.target_position)
	print("    next=", agent.get_next_path_position(), " fin=", agent.is_navigation_finished(), " idx=", agent.get_current_navigation_path_index(), "/", path.size(), " reach=", agent.is_target_reachable())
	if path.size() > 0:
		var i0: int = maxi(0, agent.get_current_navigation_path_index() - 1)
		var i1: int = mini(path.size() - 1, agent.get_current_navigation_path_index() + 3)
		var s: String = "    path[%d..%d]:" % [i0, i1]
		for i: int in range(i0, i1 + 1):
			s += " %s" % str(path[i])
		print(s)
	# Try moving with a few directions to see blocking normals.
	var space: PhysicsDirectSpaceState3D = body.get_world_3d().direct_space_state
	for label: String in ["to_next", "to_target"]:
		var dest: Vector3 = agent.get_next_path_position() if label == "to_next" else body.call("_target_position")
		var dir: Vector3 = dest - body.global_position
		dir.y = 0.0
		if dir.length() < 0.01:
			continue
		dir = dir.normalized()
		for step: int in range(12):
			body.velocity = Vector3(dir.x * 2.0, -0.5, dir.z * 2.0)
			body.move_and_slide()
			if step == 0 or step == 11:
				print("    [", label, "] step=", step, " pos=", body.global_position, " vel=", body.velocity)
				for i: int in range(body.get_slide_collision_count()):
					var col: KinematicCollision3D = body.get_slide_collision(i)
					var c: Object = col.get_collider()
					var cname: String = str(body.get_path_to(c as Node)) if c is Node else str(c)
					print("       HIT ", cname, " [", c.get_class() if c != null else "null", "] at ", col.get_position() - body.global_position, " normal ", col.get_normal(), " depth ", snappedf(col.get_depth(), 0.001))
	# Shape overlap check
	var q: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	var shape: CapsuleShape3D = CapsuleShape3D.new()
	shape.radius = 0.3
	shape.height = 1.75
	q.shape = shape
	q.transform = body.global_transform.translated(Vector3(0.0, 0.875, 0.0))
	q.collision_mask = 1
	q.exclude = [body.get_rid()]
	q.margin = 0.08
	var hits: Array = space.intersect_shape(q, 32)
	print("    overlapping bodies (", hits.size(), "):")
	for h: Dictionary in hits:
		var c: Object = h.get("collider")
		var cname: String = str(body.get_path_to(c as Node)) if c is Node else str(c)
		print("       ", cname, " [", c.get_class() if c != null else "null", "]")
	var dir_to_next: Vector3 = agent.get_next_path_position() - body.global_position
	dir_to_next.y = 0.0
	dir_to_next = dir_to_next.normalized() if dir_to_next.length() > 0.01 else Vector3.ZERO
	print("    interactables:")
	for n: Node in body.get_tree().get_nodes_in_group("interactable"):
		if not (n is Node3D):
			continue
		var d: Node3D = n as Node3D
		var to_d: Vector3 = d.global_position - body.global_position
		var flat: Vector3 = Vector3(to_d.x, 0.0, to_d.z)
		if flat.length() > 4.0 or absf(to_d.y) > 2.5:
			continue
		var is_open: bool = bool(d.call("is_open_state")) if d.has_method("is_open_state") else false
		var dot: float = flat.normalized().dot(dir_to_next) if flat.length() > 0.01 else 0.0
		print("       ", body.get_path_to(d), " type=", str(d.get("interaction_type")), " pos=", d.global_position, " open=", is_open, " flat_dist=", snappedf(flat.length(), 0.01), " dot=", snappedf(dot, 0.01), " parent=", str(body.get_path_to(d.get_parent())))
