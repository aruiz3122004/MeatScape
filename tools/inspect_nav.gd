extends SceneTree
## Debug: connected components (islands) of the baked navmesh and reachability.

const NAV_PATH: String = "res://scenes/world/navigation/MeatScapeHouse_NavMesh.tres"

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var nav: NavigationMesh = load(NAV_PATH) as NavigationMesh
	if nav == null:
		print("INSPECT: cannot load navmesh")
		quit(1)
		return
	var pcount: int = nav.get_polygon_count()
	var verts: PackedVector3Array = nav.get_vertices()
	print("INSPECT: polygons=", pcount, " vertices=", verts.size())
	var edge_map: Dictionary = {}
	for pi: int in range(pcount):
		var poly: PackedInt32Array = nav.get_polygon(pi)
		for ei: int in range(poly.size()):
			var a: int = poly[ei]
			var b: int = poly[(ei + 1) % poly.size()]
			var key: String = "%d_%d" % [mini(a, b), maxi(a, b)]
			if not edge_map.has(key):
				edge_map[key] = []
			(edge_map[key] as Array).append(pi)
	var adj: Dictionary = {}
	for pi: int in range(pcount):
		adj[pi] = []
	for key: String in edge_map.keys():
		var list: Array = edge_map[key]
		for i: int in range(list.size()):
			for j: int in range(i + 1, list.size()):
				(adj[list[i]] as Array).append(list[j])
				(adj[list[j]] as Array).append(list[i])
	var visited: Dictionary = {}
	var islands: Array = []
	var poly_island: Dictionary = {}
	for start: int in range(pcount):
		if visited.has(start):
			continue
		var queue: Array[int] = [start]
		visited[start] = true
		var members: Array[int] = []
		while not queue.is_empty():
			var cur: int = queue.pop_front()
			members.append(cur)
			poly_island[cur] = islands.size()
			for nb: int in adj[cur]:
				if not visited.has(nb):
					visited[nb] = true
					queue.append(nb)
		islands.append(members)
	var order: Array = []
	for ii: int in range(islands.size()):
		var members: Array = islands[ii]
		var mn: Vector3 = Vector3(1e9, 1e9, 1e9)
		var mx: Vector3 = Vector3(-1e9, -1e9, -1e9)
		var area: float = 0.0
		for pi: int in members:
			var poly: PackedInt32Array = nav.get_polygon(pi)
			for vi: int in poly:
				var v: Vector3 = verts[vi]
				mn = mn.min(v)
				mx = mx.max(v)
			area += _poly_area(verts, poly)
		order.append({"i": ii, "n": members.size(), "area": area, "mn": mn, "mx": mx})
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["n"]) > int(b["n"]))
	print("INSPECT: islands=", islands.size())
	for o: Dictionary in order:
		print("ISLAND ", o["i"], " polys=", o["n"], " area=", snappedf(float(o["area"]), 0.1), " min=", o["mn"], " max=", o["mx"])
	# Print polygons near a horizontal line (doorway scan) within a y band.
	_print_region(nav, verts, poly_island, "cell_door", Vector3(-4.8, -3.22, -0.5), Vector3(-1.2, -3.22, 0.5), 4.2)
	_print_region(nav, verts, poly_island, "secret_door", Vector3(-4.8, -3.22, 4.0), Vector3(-1.2, -3.22, 5.0), 4.2)
	# Path test through NavigationServer3D using a live region.
	root.add_child(_make_nav_holder(nav))
	quit(0)

func _make_nav_holder(nav: NavigationMesh) -> Node:
	var holder: Node = Node.new()
	holder.set_script(null)
	return holder

func _print_region(nav: NavigationMesh, verts: PackedVector3Array, poly_island: Dictionary, label: String, mn: Vector3, mx: Vector3, max_dist: float) -> void:
	var mid: Vector3 = (mn + mx) * 0.5
	print("REGION ", label, " mid=", mid)
	for pi: int in range(nav.get_polygon_count()):
		var poly: PackedInt32Array = nav.get_polygon(pi)
		var c: Vector3 = _poly_center(verts, poly)
		if absf(c.y - mid.y) < 0.6 and c.x >= mn.x - 0.3 and c.x <= mx.x + 0.3 and c.z >= mn.z - 0.3 and c.z <= mx.z + 0.3:
			var vtxt: String = ""
			for vi: int in poly:
				var v: Vector3 = verts[vi]
				vtxt += "(%.2f,%.2f,%.2f) " % [v.x, v.y, v.z]
			if c.distance_to(mid) < max_dist:
				print("  poly ", pi, " island=", poly_island[pi], " c=", c, " verts=", vtxt)

func _poly_area(vs: PackedVector3Array, poly: PackedInt32Array) -> float:
	var total: Vector3 = Vector3.ZERO
	for i: int in range(poly.size()):
		var a: Vector3 = vs[poly[i]]
		var b: Vector3 = vs[poly[(i + 1) % poly.size()]]
		total += a.cross(b)
	return absf(total.dot(Vector3.UP)) * 0.5

func _poly_center(vs: PackedVector3Array, poly: PackedInt32Array) -> Vector3:
	var c: Vector3 = Vector3.ZERO
	for vi: int in poly:
		c += vs[vi]
	return c / float(poly.size())
