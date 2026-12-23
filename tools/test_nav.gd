extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene: PackedScene = load("res://scenes/world/MeatScapeHouse.tscn")
	var inst: Node = scene.instantiate()
	root.add_child(inst)
	await process_frame
	await process_frame
	await process_frame
	for mode in [NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS, NavigationMesh.PARSED_GEOMETRY_MESH_INSTANCES, NavigationMesh.PARSED_GEOMETRY_BOTH]:
		var source_geo := NavigationMeshSourceGeometryData3D.new()
		var nav_mesh := NavigationMesh.new()
		nav_mesh.agent_radius = 0.35
		nav_mesh.agent_height = 1.7
		nav_mesh.agent_max_climb = 0.3
		nav_mesh.agent_max_slope = 40.0
		nav_mesh.cell_size = 0.25
		nav_mesh.cell_height = 0.25
		nav_mesh.parsed_geometry_type = mode
		NavigationServer3D.parse_source_geometry_data(nav_mesh, source_geo, inst)
		var verts: PackedFloat32Array = source_geo.get_vertices()
		var inds: PackedInt32Array = source_geo.get_indices()
		print("MODE ", mode, " verts=", verts.size() / 3, " inds=", inds.size())
		if verts.size() > 0:
			NavigationServer3D.bake_from_source_geometry_data(nav_mesh, source_geo)
			print("  baked polygons=", nav_mesh.get_polygon_count(), " verts=", nav_mesh.get_vertices().size())
	quit()
