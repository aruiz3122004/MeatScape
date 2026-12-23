extends SceneTree

const NAV_PATH: String = "res://scenes/world/navigation/MeatScapeHouse_NavMesh.tres"

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var nav: NavigationMesh = load(NAV_PATH) as NavigationMesh
	var pcount: int = nav.get_polygon_count()
	var verts: PackedVector3Array = nav.get_vertices()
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
	var poly_island: Dictionary = {}
	var island_sizes: Array[int] = []
	for start: int in range(pcount):
		if visited.has(start):
			continue
		var queue: Array[int] = [start]
		visited[start] = true
		var n: int = 0
		while not queue.is_empty():
			var cur: int = queue.pop_front()
			poly_island[cur] = island_sizes.size()
			n += 1
			for nb: int in adj[cur]:
				if not visited.has(nb):
					visited[nb] = true
					queue.append(nb)
		island_sizes.append(n)
	for pi: int in range(pcount):
		var poly: PackedInt32Array = nav.get_polygon(pi)
		var c: Vector3 = Vector3.ZERO
		for vi: int in poly:
			c += verts[vi]
		c /= float(poly.size())
		if c.y < 1.0 and c.x >= 9.0 and c.x <= 13.0 and c.z >= -6.0 and c.z <= -1.0:
			var vtxt: String = ""
			for vi: int in poly:
				var v: Vector3 = verts[vi]
				vtxt += "(%.2f,%.2f,%.2f) " % [v.x, v.y, v.z]
			print("POLY ", pi, " island=", poly_island[pi], "(size=", island_sizes[poly_island[pi]], ") c=", c, " verts=", vtxt)
	# Also scan along line z=-3.5 for navmesh presence by nearest polygon centroid distance.
	print("SCAN along z=-3.5 from x=9 to 13:")
	for xi: int in range(36):
		var x: float = 9.0 + float(xi) * 0.125
		var best: float = 999.0
		var best_pi: int = -1
		for pi: int in range(pcount):
			var poly: PackedInt32Array = nav.get_polygon(pi)
			var c: Vector3 = Vector3.ZERO
			for vi: int in poly:
				c += verts[vi]
			c /= float(poly.size())
			if absf(c.y) < 1.0:
				var d: float = Vector2(c.x - x, c.z + 3.5).length()
				if d < best:
					best = d
					best_pi = pi
		var flag: String = "x=%.3f nearest=%.2f poly=%d" % [x, best, best_pi]
		if best <= 0.5:
			var pc: Vector3 = Vector3.ZERO
			var poly2: PackedInt32Array = nav.get_polygon(best_pi)
			for vi: int in poly2:
				pc += verts[vi]
			pc /= float(poly2.size())
			flag += " center=%s island=%d" % [str(pc), poly_island[best_pi]]
		print("  ", flag)
	quit(0)
