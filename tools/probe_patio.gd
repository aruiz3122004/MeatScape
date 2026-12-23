extends SceneTree
## Probe patio doorway collision & navmesh gap after removing dynamic doors.

func _init() -> void:
	call_deferred("_run")

func _is_door(n: Node) -> bool:
	var s: Script = n.get_script() as Script
	if s != null and str(s.resource_path).ends_with("RoomDoor.gd"):
		return true
	return false

func _strip(n: Node) -> void:
	for c: Node in n.get_children():
		if _is_door(c):
			n.remove_child(c)
			c.queue_free()
		else:
			_strip(c)

func _ray(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3, label: String) -> void:
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(a, b, 0xFFFFFFFF)
	q.hit_from_inside = true
	var hit: Dictionary = space.intersect_ray(q)
	if hit.is_empty():
		print("RAY ", label, " ", a, "->", b, ": clear")
	else:
		var col: Object = hit.get("collider")
		var cname: String = str(col.get_path()) if col is Node else str(col)
		print("RAY ", label, " ", a, "->", b, ": HIT ", hit.get("position"), " by ", cname)

func _run() -> void:
	var scene: PackedScene = load("res://scenes/world/MeatScapeHouse.tscn") as PackedScene
	var inst: Node = scene.instantiate()
	root.add_child(inst)
	for i: int in range(4):
		await process_frame
	_strip(inst)
	await physics_frame
	await physics_frame
	var space: PhysicsDirectSpaceState3D = root.get_world_3d().direct_space_state
	_ray(space, Vector3(10.0, 1.2, -3.5), Vector3(12.0, 1.2, -3.5), "patio_door_mid")
	_ray(space, Vector3(10.0, 1.2, -4.0), Vector3(12.0, 1.2, -4.0), "patio_door_north")
	_ray(space, Vector3(10.0, 0.6, -3.5), Vector3(12.0, 0.6, -3.5), "patio_door_low")
	_ray(space, Vector3(10.0, 2.2, -3.5), Vector3(12.0, 2.2, -3.5), "patio_door_high")
	_ray(space, Vector3(10.5, 1.2, -2.0), Vector3(10.5, 1.2, -5.0), "patio_door_span_z")
	_ray(space, Vector3(11.0, -1.0, -3.5), Vector3(11.0, 0.5, -3.5), "patio_floor_under_door")
	_ray(space, Vector3(11.5, -1.0, -3.5), Vector3(11.5, 0.5, -3.5), "patio_floor_outside")
	_ray(space, Vector3(10.8, -1.0, -3.5), Vector3(10.8, 0.5, -3.5), "patio_floor_inside")
	# HouseDetails children classes
	var details: Node = inst.get_node_or_null("HouseDetails")
	if details != null:
		for c: Node in details.get_children():
			var s: Script = c.get_script() as Script
			if s != null and (str(s.resource_path).ends_with("RoomDoor.gd")):
				print("LEFTOVER DOOR ", c.name, " at ", (c as Node3D).position)
	# CSG collisions debug
	var csg: Node = inst.get_node_or_null("Architecture/GroundCSG")
	if csg != null:
		print("GroundCSG class=", csg.get_class())
		for c: Node in csg.get_children():
			if c is CollisionObject3D or c is CollisionShape3D:
				print("  child col ", c.name, " ", c.get_class())
	quit(0)
