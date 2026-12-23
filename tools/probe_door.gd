extends SceneTree
## Probe physics collision along basement doorway lines and inspect navmesh polys.

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene: PackedScene = load("res://scenes/world/MeatScapeHouse.tscn") as PackedScene
	var inst: Node = scene.instantiate()
	root.add_child(inst)
	for i: int in range(6):
		await process_frame
	await physics_frame
	var space: PhysicsDirectSpaceState3D = root.get_world_3d().direct_space_state
	for label: String in ["cell_door", "secret_door"]:
		var z: float = 0.0 if label == "cell_door" else 4.5
		var from: Vector3 = Vector3(-6.0, -2.2, z)
		var to: Vector3 = Vector3(-1.0, -2.2, z)
		var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to, 0xFFFFFFFF)
		q.collide_with_areas = true
		q.hit_from_inside = true
		var hit: Dictionary = space.intersect_ray(q)
		if hit.is_empty():
			print("RAY ", label, ": no hit")
		else:
			var col: Object = hit.get("collider")
			print("RAY ", label, ": hit at ", hit.get("position"), " collider=", (col as Node).get_path() if col is Node else str(col), " shape=", hit.get("shape"))
	# vertical ray down at doorway thresholds to check floor
	for label: String in ["cell_door", "secret_door"]:
		var z: float = 0.0 if label == "cell_door" else 4.5
		var from: Vector3 = Vector3(-3.0, -2.0, z)
		var to: Vector3 = Vector3(-3.0, -4.0, z)
		var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to, 0xFFFFFFFF)
		var hit: Dictionary = space.intersect_ray(q)
		if hit.is_empty():
			print("FLOOR ", label, ": no hit")
		else:
			print("FLOOR ", label, ": hit at ", hit.get("position"), " collider=", (hit.get("collider") as Node).get_path() if hit.get("collider") is Node else "?")
	# List collision shapes named similar to walls in basement collision
	var csg: Node = inst.get_node_or_null("Architecture/BasementCSG")
	if csg != null:
		print("BASEMENT CSG children=", csg.get_child_count())
		for c: Node in csg.get_children():
			if c is CollisionShape3D:
				print("  CSG child collision shape: ", c.name)
		# CSG root internal body
		for c: Node in csg.get_children():
			if c is StaticBody3D:
				print("  CSG static body: ", c.name, " shapes=", c.get_child_count())
	quit(0)
