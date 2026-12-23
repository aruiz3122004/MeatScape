extends SceneTree
## TEMPORARY diagnostic probe (Phase 3 verification). Delete after use.

const SCENE_PATH: String = "res://scenes/world/MeatScapeHouse.tscn"

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("GameManager autoload node: ", root.get_node_or_null("GameManager"))
	var scene: PackedScene = load(SCENE_PATH) as PackedScene
	var inst: Node = scene.instantiate()
	root.add_child(inst)
	for i: int in range(8):
		await physics_frame
		await process_frame
	var enemies: Array = get_nodes_in_group("enemies")
	print("enemies=", enemies.size())
	for e: Node in enemies:
		var agent: NavigationAgent3D = e.get("nav_agent") as NavigationAgent3D
		print("  ", e.name, " pos=", e.global_position, " state=", e.get("state"), " nav_ready=", e.get("_nav_ready"))
		if agent != null:
			print("     target=", agent.target_position, " next=", agent.get_next_path_position(), " finished=", agent.is_navigation_finished(), " path_idx=", agent.get_current_navigation_path_index(), " path_size=", agent.get_current_navigation_path().size())
			_ray_from(e, agent.get_next_path_position())
	var details: Node = inst.get_node_or_null("HouseDetails")
	if details != null:
		for n: Node in details.get_children():
			if n is RoomDoor:
				print("ROOMDOOR ", n.name, " pos=", (n as Node3D).global_position, " rot=", (n as Node3D).rotation_degrees)
	# Advance physics for 3 seconds and report enemy displacement
	var start_pos: Dictionary = {}
	for e: Node in enemies:
		start_pos[e.name] = (e as Node3D).global_position
	var frames: int = 0
	while frames < 180:
		await physics_frame
		frames += 1
	print("--- after ", frames, " physics frames ---")
	for e: Node in enemies:
		var p0: Vector3 = start_pos[e.name]
		var p1: Vector3 = (e as Node3D).global_position
		var agent: NavigationAgent3D = e.get("nav_agent") as NavigationAgent3D
		print("  ", e.name, " pos=", p1, " moved=", snappedf(p0.distance_to(p1), 0.01), " state=", e.get("state"), " vel=", e.get("velocity"), " target=", agent.target_position if agent != null else Vector3.ZERO, " next=", agent.get_next_path_position() if agent != null else Vector3.ZERO)
	quit(0)

func _ray_from(e: Node, toward: Vector3) -> void:
	var body: CharacterBody3D = e as CharacterBody3D
	if body == null:
		return
	var from: Vector3 = body.global_position + Vector3(0.0, 0.9, 0.0)
	var dir: Vector3 = toward - body.global_position
	dir.y = 0.0
	if dir.length() < 0.01:
		print("     ray: zero dir")
		return
	dir = dir.normalized()
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + dir * 1.2, 1)
	q.exclude = [body.get_rid()]
	var hit: Dictionary = body.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		print("     ray: clear")
	else:
		var c: Object = hit.get("collider")
		var cname: String = str(body.get_path_to(c as Node)) if c is Node else str(c)
		print("     ray: HIT ", cname, " (", c.get_class() if c != null else "null", ") at dist=", snappedf(from.distance_to(hit.get("position")), 0.01))
