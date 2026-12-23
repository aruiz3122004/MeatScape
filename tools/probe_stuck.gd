extends SceneTree
## TEMPORARY diagnostic probe (Phase 3 verification). Delete after use.

const SCENE_PATH: String = "res://scenes/world/MeatScapeHouse.tscn"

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
	for f: int in range(int(70.0 * 60.0)):
		await physics_frame
	for e: Node in enemies:
		var body: CharacterBody3D = e as CharacterBody3D
		var agent: NavigationAgent3D = e.get("nav_agent") as NavigationAgent3D
		print("=== ", e.name, " st=", int(e.get("state")), " pos=", body.global_position, " vel=", body.velocity, " nav_ready=", e.get("_nav_ready"), " wait=", e.get("_nav_wait"), " floor=", body.is_on_floor(), " wall=", body.is_on_wall())
		print("    agent: target=", agent.target_position, " next=", agent.get_next_path_position(), " fin=", agent.is_navigation_finished(), " idx=", agent.get_current_navigation_path_index(), "/", agent.get_current_navigation_path().size(), " reach=", agent.is_target_reachable(), " wait=", e.get("_nav_wait"), " arrived_test=", body.call("_nav_arrived", body.call("_target_position"), 0.6))
		var direct: Vector3 = agent.get_next_path_position() - body.global_position
		direct.y = 0.0
		print("    flat_dist_to_next=", snappedf(direct.length(), 0.001), " desired=", direct.normalized() if direct.length() > 0.001 else Vector3.ZERO)
		var n_slides: int = body.get_slide_collision_count()
		print("    slides before manual call: ", n_slides)
		for i: int in range(n_slides):
			var col: KinematicCollision3D = body.get_slide_collision(i)
			_print_collider(body, col)
		# Manually step movement and inspect blocking collisions.
		for step: int in range(30):
			body.call("_move_along_path", 1.0 / 60.0, 2.0)
			if step < 3 or step == 29:
				var sc: int = body.get_slide_collision_count()
				print("    step ", step, " pos=", body.global_position, " vel=", body.velocity, " slides=", sc)
				for i: int in range(sc):
					_print_collider(body, body.get_slide_collision(i))
		var q: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
		var shape: CapsuleShape3D = CapsuleShape3D.new()
		shape.radius = 0.3
		shape.height = 1.75
		q.shape = shape
		q.transform = body.global_transform.translated(Vector3(0.0, 0.875, 0.0))
		q.collision_mask = 1
		q.exclude = [body.get_rid()]
		q.margin = 0.05
		var hits: Array = body.get_world_3d().direct_space_state.intersect_shape(q, 16)
		print("    overlapping bodies (", hits.size(), "):")
		for h: Dictionary in hits:
			var c: Object = h.get("collider")
			var cname: String = str(body.get_path_to(c as Node)) if c is Node else str(c)
			print("       ", cname, " [", c.get_class() if c != null else "null", "]")
	quit(0)

func _print_collider(body: CharacterBody3D, col: KinematicCollision3D) -> void:
	var c: Object = col.get_collider()
	var cname: String = str(body.get_path_to(c as Node)) if c is Node else str(c)
	print("       HIT ", cname, " [", c.get_class() if c != null else "null", "] at local ", col.get_position() - body.global_position, " normal ", col.get_normal(), " depth ", snappedf(col.get_depth(), 0.001))
