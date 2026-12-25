class_name VentDuctBuilder
extends Node3D

const METAL_MAT: StandardMaterial3D = preload("res://assets/materials/mat_metal_rusted.tres")

func _ready() -> void:
	_build_duct()

func _build_duct() -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "DuctCollider"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)

	var h: float = 1.28
	var w: float = 1.36
	var t: float = 0.12

	# 1. Entry Collar (floor flush to +0.15; ceiling/walls recessed 2cm to +0.13 to avoid Z-fighting with UpperNorthWall)
	_add_box(body, Vector3(0.0, -t * 0.5, -0.06), Vector3(w + t * 2.0, t, 0.42)) # floor
	_add_box(body, Vector3(0.0, h + t * 0.5, -0.07), Vector3(w + t * 2.0, t, 0.40)) # ceiling
	_add_box(body, Vector3(-w * 0.5 - t * 0.5, h * 0.5, -0.75), Vector3(t, h, 1.76)) # left endcap wall (-1.63 .. +0.13)
	_add_box(body, Vector3(w * 0.5 + t * 0.5, h * 0.5, -0.07), Vector3(t, h, 0.40)) # right collar cheek wall

	# 2. Upper Horizontal Run (x in [-0.68, 5.50], z in [-1.63, -0.27], zero overlap with Entry Collar)
	_add_box(body, Vector3(2.41, -t * 0.5, -0.95), Vector3(6.18, t, w)) # floor
	_add_box(body, Vector3(2.41, h + t * 0.5, -0.95), Vector3(6.18, t, w)) # ceiling
	_add_box(body, Vector3(2.41, h * 0.5, -0.95 - w * 0.5 - t * 0.5), Vector3(6.18, h, t)) # back wall
	_add_box(body, Vector3(3.09, h * 0.5, -0.95 + w * 0.5 + t * 0.5), Vector3(4.82, h, t)) # front wall

	# 3. Exact Smooth Sloped Chute (x = 5.5, y = 0.0) -> (x = 13.5, y = -3.6)
	var x0: float = 5.5
	var x1: float = 13.5
	var y0: float = 0.0
	var y1: float = -3.6
	var z_mid: float = -0.95
	var hw: float = w * 0.5

	# Sloped floor wedge (ConvexPolygonShape3D for zero seam snag)
	var floor_wedge: ConvexPolygonShape3D = ConvexPolygonShape3D.new()
	floor_wedge.points = PackedVector3Array([
		Vector3(x0, y0, z_mid - hw), Vector3(x0, y0, z_mid + hw),
		Vector3(x1, y1, z_mid - hw), Vector3(x1, y1, z_mid + hw),
		Vector3(x0, y0 - t, z_mid - hw), Vector3(x0, y0 - t, z_mid + hw),
		Vector3(x1, y1 - t, z_mid - hw), Vector3(x1, y1 - t, z_mid + hw)
	])
	var fcol: CollisionShape3D = CollisionShape3D.new()
	fcol.shape = floor_wedge
	body.add_child(fcol)

	# Visual chute floor, ceiling, front & back walls
	var chute_len: float = Vector2(x1 - x0, y1 - y0).length()
	var chute_angle: float = atan2(y1 - y0, x1 - x0)
	_add_rot_box(body, Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5 - t * 0.5, z_mid), Vector3(chute_len, t, w), chute_angle, false)
	_add_rot_box(body, Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5 + h + t * 0.5, z_mid), Vector3(chute_len, t, w), chute_angle, true)
	_add_rot_box(body, Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5 + h * 0.5, z_mid - hw - t * 0.5), Vector3(chute_len, h + 0.3, t), chute_angle, true)
	_add_rot_box(body, Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5 + h * 0.5, z_mid + hw + t * 0.5), Vector3(chute_len, h + 0.3, t), chute_angle, true)

	# 4. Lower Horizontal Run (x in [13.50, 15.78], z in [-1.63, -0.27], y = -3.6 -> exits at world X=8.6, Y=0.0)
	_add_box(body, Vector3(14.64, y1 - t * 0.5, -0.95), Vector3(2.28, t, w)) # floor
	_add_box(body, Vector3(14.64, y1 + h + t * 0.5, -0.95), Vector3(2.28, t, w)) # ceiling
	_add_box(body, Vector3(14.64, y1 + h * 0.5, -0.95 - w * 0.5 - t * 0.5), Vector3(2.28, h, t)) # back wall
	_add_box(body, Vector3(13.96, y1 + h * 0.5, -0.95 + w * 0.5 + t * 0.5), Vector3(0.92, h, t)) # front wall left of exit
	_add_box(body, Vector3(15.84, y1 + h * 0.5, -0.75), Vector3(t, h, 1.76)) # right endcap wall (-1.63 .. +0.13)

	# Exit Collar South (+Z) into Ground East Hallway (floor flush to +0.15; ceiling/walls recessed to +0.13)
	_add_box(body, Vector3(15.1, y1 - t * 0.5, -0.06), Vector3(w, t, 0.42)) # exit floor
	_add_box(body, Vector3(15.1, y1 + h + t * 0.5, -0.07), Vector3(w + t * 2.0, t, 0.40)) # exit ceiling
	_add_box(body, Vector3(15.1 - w * 0.5 - t * 0.5, y1 + h * 0.5, -0.07), Vector3(t, h, 0.40)) # left collar cheek wall

	# Clean 3-sided metal wall trim frames (lintel + left/right jambs proud of wall face at z = +0.16)
	for mouth: Vector2 in [Vector2(0.0, 0.0), Vector2(15.1, y1)]:
		var cx: float = mouth.x
		var cy: float = mouth.y
		_add_visual_box(Vector3(cx, cy + h + 0.04, 0.16), Vector3(w + 0.22, 0.10, 0.05))
		for s: float in [-1.0, 1.0]:
			_add_visual_box(Vector3(cx + s * (w * 0.5 + 0.055), cy + (h - 0.01) * 0.5, 0.16), Vector3(0.11, h - 0.01, 0.05))

func _add_box(body: StaticBody3D, pos: Vector3, sz: Vector3) -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = sz
	col.shape = box
	col.position = pos
	body.add_child(col)
	_add_visual_box(pos, sz)

func _add_rot_box(body: StaticBody3D, pos: Vector3, sz: Vector3, rot_z: float, with_col: bool) -> void:
	if with_col:
		var col: CollisionShape3D = CollisionShape3D.new()
		var box: BoxShape3D = BoxShape3D.new()
		box.size = sz
		col.shape = box
		col.position = pos
		col.rotation.z = rot_z
		body.add_child(col)
	var mesh_res: BoxMesh = BoxMesh.new()
	mesh_res.size = sz
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh_res
	mi.material_override = METAL_MAT
	mi.position = pos
	mi.rotation.z = rot_z
	add_child(mi)

func _add_visual_box(pos: Vector3, sz: Vector3) -> void:
	var mesh_res: BoxMesh = BoxMesh.new()
	mesh_res.size = sz
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh_res
	mi.material_override = METAL_MAT
	mi.position = pos
	add_child(mi)
