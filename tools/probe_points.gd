extends SceneTree
## Dev probe: validates EnemyBase patrol routes and candidate pickup spots against the baked navmesh.

const NAV_PATH: String = "res://scenes/world/navigation/MeatScapeHouse_NavMesh.tres"
const SPAWN: Vector3 = Vector3(-6.0, -3.4, -1.5)

const ROUTES: Dictionary = {
	"father": [
		Vector3(4.2, 0.0, -6.0), Vector3(0.6, 0.0, -5.6), Vector3(1.9, 0.0, 1.6), Vector3(6.2, 0.0, 3.6),
		Vector3(6.4, 0.0, -3.4), Vector3(6.6, -3.4, 4.2), Vector3(4.0, -3.4, 1.5), Vector3(-6.0, -3.4, -1.4),
		Vector3(-1.8, -3.4, -0.2), Vector3(6.4, -3.4, 3.8), Vector3(4.0, 0.0, -4.6), Vector3(-6.6, 0.0, 4.6),
		Vector3(-6.4, 0.0, -3.2), Vector3(-1.8, 0.0, -4.5),
	],
	"mother": [
		Vector3(-6.6, 0.0, 4.6), Vector3(-6.4, 0.0, -3.4), Vector3(-6.2, 0.0, -6.4), Vector3(-1.6, 0.0, -4.4),
		Vector3(2.0, 0.0, -4.6), Vector3(0.4, 0.0, 5.4), Vector3(-1.6, 3.6, -5.4), Vector3(-2.1, 3.6, -1.0),
		Vector3(-2.1, 3.6, 2.2), Vector3(0.6, 3.6, 5.8), Vector3(4.0, 3.6, -2.0), Vector3(3.8, 3.6, -6.4),
		Vector3(0.2, 0.0, -5.8),
	],
	"son": [
		Vector3(0.6, 0.0, 5.6), Vector3(4.6, 0.0, -0.6), Vector3(2.0, 0.0, -5.8), Vector3(0.6, 3.6, -5.8),
		Vector3(0.4, 3.6, 5.6), Vector3(-2.1, 3.6, 2.0), Vector3(-2.1, 3.6, -2.2), Vector3(3.6, 3.6, -5.2),
		Vector3(4.4, 3.6, -0.8),
	],
	"daughter": [
		Vector3(1.6, 3.6, 5.2), Vector3(6.6, 3.6, 5.6), Vector3(-5.8, 3.6, -5.2), Vector3(-4.2, 3.6, -2.4),
		Vector3(0.4, 3.6, 5.8), Vector3(7.4, 3.6, -3.4), Vector3(7.4, 7.2, 3.6), Vector3(0.0, 7.2, 0.5),
	],
	"dog": [
		Vector3(15.2, 0.0, -1.6), Vector3(18.2, 0.0, 3.8), Vector3(13.4, 0.0, 4.6), Vector3(18.0, 0.0, -4.6),
		Vector3(12.6, 0.0, -3.5), Vector3(8.6, 0.0, -4.4), Vector3(6.2, 0.0, -1.4), Vector3(4.2, 0.0, 3.4),
		Vector3(2.2, 0.0, 6.4), Vector3(4.6, 0.0, -5.6),
	],
}

const CANDIDATES: Dictionary = {
	"patrol_fix": [
		Vector3(5.2, 0.0, 3.6), Vector3(5.6, 0.0, 3.6),
		Vector3(8.4, -3.4, 2.0), Vector3(5.2, -3.4, 2.6), Vector3(4.6, -3.4, 4.0), Vector3(6.4, -3.4, 2.0),
		Vector3(5.2, -3.4, 2.2), Vector3(4.0, -3.4, 1.5), Vector3(2.6, -3.4, 5.8),
		Vector3(-7.1, 0.0, 3.9), Vector3(-8.6, 0.0, 1.8), Vector3(-7.0, 0.0, 0.6), Vector3(-7.6, 0.0, 6.4),
		Vector3(-6.4, 0.0, -2.6), Vector3(-7.4, 0.0, -2.4), Vector3(-6.2, 0.0, -6.4),
		Vector3(6.4, 3.6, -3.4), Vector3(6.8, 3.6, -3.4),
	],
	"keys": [
		Vector3(5.6, 0.0, 4.2), Vector3(7.6, 0.0, 3.4), Vector3(8.8, 0.0, 3.6), Vector3(6.4, 0.0, 7.2),
		Vector3(5.6, 0.0, 2.4), Vector3(4.4, 0.0, 1.8), Vector3(6.8, 0.0, 2.6),
	],
	"fuse": [
		Vector3(6.4, 3.6, 4.6), Vector3(7.8, 3.6, 6.2), Vector3(6.8, 3.6, 6.2), Vector3(5.6, 3.6, 5.8),
		Vector3(8.6, 3.6, 7.4), Vector3(6.0, 3.6, 6.0), Vector3(8.8, 3.6, 5.2),
	],
	"crowbar": [
		Vector3(3.2, 7.2, -1.0), Vector3(4.0, 7.2, 3.0), Vector3(-4.8, 7.2, 2.2), Vector3(-4.6, 7.2, 4.4),
		Vector3(-2.6, 7.2, 2.4), Vector3(2.4, 7.2, -2.6),
	],
	"bolt_cutters": [
		Vector3(2.6, -3.4, 5.8), Vector3(3.4, -3.4, 4.2), Vector3(0.4, -3.4, 3.6), Vector3(-0.8, -3.4, 4.2),
	],
}

func _init() -> void:
	call_deferred("_run")

func _make_map() -> Dictionary:
	var nav_mesh: NavigationMesh = load(NAV_PATH) as NavigationMesh
	var region: NavigationRegion3D = NavigationRegion3D.new()
	region.navigation_mesh = nav_mesh
	root.add_child(region)
	var map: RID = region.get_navigation_map()
	NavigationServer3D.map_set_active(map, true)
	return {"map": map, "region": region}

func _run() -> void:
	var ctx: Dictionary = _make_map()
	var map: RID = ctx["map"]
	var frames: int = 0
	while NavigationServer3D.map_get_iteration_id(map) == 0 and frames < 300:
		NavigationServer3D.map_force_update(map)
		await physics_frame
		frames += 1
	print("PROBE nav iteration=", NavigationServer3D.map_get_iteration_id(map), " frames=", frames, " polys=", (load(NAV_PATH) as NavigationMesh).get_polygon_count())

	var pause: float = 0.001
	print("=== PATROL ROUTES ===")
	for role: String in ROUTES.keys():
		var pts: Array = ROUTES[role]
		print("ROLE ", role)
		for i: int in range(pts.size()):
			var p: Vector3 = pts[i]
			var c: Vector3 = NavigationServer3D.map_get_closest_point(map, p)
			var gap: float = c.distance_to(p)
			var path: PackedVector3Array = NavigationServer3D.map_get_path(map, SPAWN, c, true)
			var end_gap: float = 99.0
			if path.size() > 0:
				end_gap = path[path.size() - 1].distance_to(c)
			var nxt: Vector3 = pts[(i + 1) % pts.size()]
			var cn: Vector3 = NavigationServer3D.map_get_closest_point(map, nxt)
			var ppath: PackedVector3Array = NavigationServer3D.map_get_path(map, c, cn, true)
			var p_end_gap: float = 99.0
			if ppath.size() > 0:
				p_end_gap = ppath[ppath.size() - 1].distance_to(cn)
			var flat_ok: String = "OK" if gap <= 0.45 and end_gap <= 0.6 else "BAD"
			print("  [%d] p=(%.2f,%.2f,%.2f) closest=(%.2f,%.2f,%.2f) gap=%.2f path_pts=%d end_gap=%.2f next_path_pts=%d next_end_gap=%.2f %s" % [
				i, p.x, p.y, p.z, c.x, c.y, c.z, gap, path.size(), end_gap, ppath.size(), p_end_gap, flat_ok])

	print("=== PICKUP CANDIDATES ===")
	for kind: String in CANDIDATES.keys():
		print("KIND ", kind)
		for p: Vector3 in CANDIDATES[kind]:
			var c: Vector3 = NavigationServer3D.map_get_closest_point(map, p)
			var gap: float = c.distance_to(p)
			var y_ok: bool = absf(c.y - p.y) <= 0.25
			var path: PackedVector3Array = NavigationServer3D.map_get_path(map, SPAWN, c, true)
			var end_gap: float = 99.0
			if path.size() > 0:
				end_gap = path[path.size() - 1].distance_to(c)
			print("  p=(%.2f,%.2f,%.2f) closest=(%.2f,%.2f,%.2f) gap=%.2f y_ok=%s path_pts=%d end_gap=%.2f" % [
				p.x, p.y, p.z, c.x, c.y, c.z, gap, str(y_ok), path.size(), end_gap])
	quit(0)
