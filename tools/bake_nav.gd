extends SceneTree
## Offline navmesh bake for MeatScapeHouse.
## Run headless:
##   Godot_v4.4-stable_win64.exe --headless --path <project> --script res://tools/bake_nav.gd
## Instantiates the real house (so runtime-spawned props/furniture are included),
## removes dynamic blockers (room doors, basement/secret doors, VentDuct),
## bakes a NavigationMesh from static colliders, saves it as .tres and verifies
## multi-floor connectivity with map_get_path().

const SCENE_PATH: String = "res://scenes/world/MeatScapeHouse.tscn"
const NAV_DIR: String = "res://scenes/world/navigation"
const OUT_PATH: String = "res://scenes/world/navigation/MeatScapeHouse_NavMesh.tres"

func _init() -> void:
	call_deferred("_run")

func _is_room_door_node(node: Node) -> bool:
	var script_obj: Script = node.get_script() as Script
	if script_obj != null and str(script_obj.resource_path).ends_with("RoomDoor.gd"):
		return true
	return node.name == "Prop_RoomDoor"

const REMOVE_PATHS: Array[String] = [
	"VentDuct",
	"PropsAndInteractables/BasementDoorPivot",
	"PropsAndInteractables/SecretWallPivot",
]

func _collect_removals(root_node: Node, current: Node, out: Array[Node]) -> void:
	for child: Node in current.get_children():
		if _is_room_door_node(child):
			out.append(child)
			continue
		var path_from_root: String = str(root_node.get_path_to(child))
		if REMOVE_PATHS.has(path_from_root):
			out.append(child)
			continue
		_collect_removals(root_node, child, out)

func _run() -> void:
	var scene: PackedScene = load(SCENE_PATH) as PackedScene
	if scene == null:
		push_error("BAKE: no se pudo cargar la escena")
		quit(1)
		return
	var inst: Node = scene.instantiate()
	root.add_child(inst)
	for i: int in range(4):
		await process_frame
	var details: Node = inst.get_node_or_null("HouseDetails")
	print("BAKE: HouseDetails children=", details.get_child_count() if details != null else -1)

	var removals: Array[Node] = []
	_collect_removals(inst, inst, removals)
	for node: Node in removals:
		var p: Node = node.get_parent()
		var label: String = str(inst.get_path_to(node))
		print("BAKE: removing ", label, " (", node.get_class(), ")")
		if p != null:
			p.remove_child(node)
		node.queue_free()
	await process_frame

	var nav_mesh: NavigationMesh = NavigationMesh.new()
	nav_mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	# Door cuts in the architecture are 0.9 m wide: keep the voxel grid fine
	# enough that agent radius + doorway still leaves a navigable corridor.
	nav_mesh.agent_radius = 0.28
	nav_mesh.agent_height = 1.75
	# Keep climb low so ramp polys never link sideways onto floor slabs before
	# reaching the flush end of a staircase (the floors have no real steps).
	nav_mesh.agent_max_climb = 0.12
	nav_mesh.agent_max_slope = 40.0
	nav_mesh.cell_size = 0.1
	nav_mesh.cell_height = 0.1
	nav_mesh.edge_max_length = 12.0
	nav_mesh.edge_max_error = 0.6
	nav_mesh.region_min_size = 4.0
	nav_mesh.region_merge_size = 20.0
	nav_mesh.detail_sample_distance = 6.0
	nav_mesh.detail_sample_max_error = 1.0

	var source: NavigationMeshSourceGeometryData3D = NavigationMeshSourceGeometryData3D.new()
	var t0: int = Time.get_ticks_msec()
	NavigationServer3D.parse_source_geometry_data(nav_mesh, source, inst)
	var verts: PackedFloat32Array = source.get_vertices()
	var inds: PackedInt32Array = source.get_indices()
	print("BAKE: parsed geometry verts=", verts.size() / 3, " indices=", inds.size(), " in ", Time.get_ticks_msec() - t0, " ms")
	if verts.is_empty():
		push_error("BAKE: no source geometry parsed!")
		quit(1)
		return
	var t1: int = Time.get_ticks_msec()
	NavigationServer3D.bake_from_source_geometry_data(nav_mesh, source)
	print("BAKE: baked polygons=", nav_mesh.get_polygon_count(), " vertices=", nav_mesh.get_vertices().size(), " in ", Time.get_ticks_msec() - t1, " ms")
	if nav_mesh.get_polygon_count() == 0:
		push_error("BAKE: navmesh is empty!")
		quit(1)
		return

	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(NAV_DIR))
	var err: Error = ResourceSaver.save(nav_mesh, OUT_PATH)
	print("BAKE: saved ", OUT_PATH, " err=", err)

	# ---- Connectivity verification ----
	var region: NavigationRegion3D = NavigationRegion3D.new()
	region.navigation_mesh = nav_mesh
	root.add_child(region)
	await physics_frame
	await physics_frame
	var map: RID = region.get_navigation_map()
	print("BAKE: regions_before=", NavigationServer3D.map_get_regions(map).size(), " active=", NavigationServer3D.map_is_active(map), " world_map=", root.world_3d.navigation_map == map, " region_enabled=", region.enabled)
	NavigationServer3D.map_set_active(map, true)
	var waited: int = 0
	while NavigationServer3D.map_get_iteration_id(map) == 0 and waited < 120:
		NavigationServer3D.map_force_update(map)
		await physics_frame
		await process_frame
		waited += 1
	print("BAKE: map valid=", map.is_valid(), " iteration=", NavigationServer3D.map_get_iteration_id(map), " regions=", NavigationServer3D.map_get_regions(map).size(), " waited=", waited)
	var spawn: Vector3 = Vector3(-6.0, -3.4, -1.5)
	var probes: Dictionary = {
		"basement_cell_spawn": Vector3(-8.0, -3.4, -4.0),
		"basement_hall_stairs": Vector3(4.5, -3.4, 1.0),
		"basement_workbench": Vector3(1.5, -3.4, 5.8),
		"basement_coldroom": Vector3(-6.0, -3.4, 5.0),
		"ground_kitchen": Vector3(-8.0, 0.0, -4.0),
		"ground_dining": Vector3(-6.5, 0.0, 3.0),
		"ground_foyer": Vector3(0.0, 0.0, 6.2),
		"ground_study": Vector3(5.3, 0.0, 4.0),
		"ground_laundry": Vector3(7.5, 0.0, -6.0),
		"ground_patio": Vector3(15.5, 0.0, 0.0),
		"upper_gallery": Vector3(0.5, 3.6, -5.2),
		"upper_camroom": Vector3(-6.8, 3.6, 5.6),
		"upper_ductroom": Vector3(-6.6, 3.6, -4.8),
		"upper_bathroom": Vector3(6.8, 3.6, 5.0),
		"attic_center": Vector3(-2.5, 7.2, 1.2),
	}
	var ok_count: int = 0
	var fail_list: Array[String] = []
	for probe_name: String in probes.keys():
		var target: Vector3 = probes[probe_name]
		var closest: Vector3 = NavigationServer3D.map_get_closest_point(map, target)
		var d_target: float = closest.distance_to(target)
		var path: PackedVector3Array = NavigationServer3D.map_get_path(map, spawn, closest, true)
		var end_gap: float = 999.0
		if path.size() > 0:
			end_gap = path[path.size() - 1].distance_to(closest)
		var line_len: float = 0.0
		for i: int in range(1, path.size()):
			line_len += path[i - 1].distance_to(path[i])
		var ok: bool = d_target <= 0.8 and path.size() >= 2 and end_gap <= 0.9 and line_len > 0.2
		if ok:
			ok_count += 1
		else:
			fail_list.append(probe_name)
		print("PROBE ", probe_name, " ok=", ok, " target_gap=", snappedf(d_target, 0.01), " path_pts=", path.size(), " end_gap=", snappedf(end_gap, 0.01), " len=", snappedf(line_len, 0.1), " closest=", closest)
	print("BAKE: probes ok=", ok_count, "/", probes.size(), " failed=", fail_list)
	# Navmesh vertical layers overview
	var nav_verts: PackedVector3Array = nav_mesh.get_vertices()
	var layer_count: Dictionary = {}
	for v: Vector3 in nav_verts:
		var key: String = "y=%.2f" % snappedf(v.y, 0.25)
		layer_count[key] = int(layer_count.get(key, 0)) + 1
	print("BAKE: vertex layers=", layer_count)
	quit(0 if ok_count == probes.size() else 2)
