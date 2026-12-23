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

	# 1. Entry Collar (Upper floor North wall -> outside shaft at z = -0.95)
	_add_box(body, Vector3(0.0, -t * 0.5, -0.72), Vector3(w + t * 2.0, t, 1.72)) # floor
	_add_box(body, Vector3(0.0, h + t * 0.5, -0.72), Vector3(w + t * 2.0, t, 1.72)) # ceiling
	_add_box(body, Vector3(-w * 0.5 - t * 0.5, h * 0.5, -0.72), Vector3(t, h, 1.72)) # left wall

	# 2. Upper Horizontal Run (x = -0.68 .. 5.5, z = -0.95)
	_add_box(body, Vector3(2.41, -t * 0.5, -0.95), Vector3(6.2, t, w)) # floor
	_add_box(body, Vector3(2.41, h + t * 0.5, -0.95), Vector3(6.2, t, w)) # ceiling
	_add_box(body, Vector3(2.41, h * 0.5, -0.95 - w * 0.5 - t * 0.5), Vector3(6.2, h, t)) # back wall
	_add_box(body, Vector3(3.1, h * 0.5, -0.95 + w * 0.5 + t * 0.5), Vector3(4.8, h, t)) # front wall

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

	# 4. Lower Horizontal Run & Exit Collar (x = 13.5 .. 15.8, y = -3.6 -> exits at world X=8.6, Y=0.0)
	_add_box(body, Vector3(14.65, y1 - t * 0.5, z_mid), Vector3(2.4, t, w)) # floor
	_add_box(body, Vector3(14.65, y1 + h + t * 0.5, z_mid), Vector3(2.4, t, w)) # ceiling
	_add_box(body, Vector3(14.65, y1 + h * 0.5, z_mid - hw - t * 0.5), Vector3(2.4, h, t)) # back wall
	_add_box(body, Vector3(15.85, y1 + h * 0.5, z_mid), Vector3(t, h, w + t * 2.0)) # right endcap

	# Exit Collar South (+Z) into Ground East Hallway (local x = 15.1)
	_add_box(body, Vector3(15.1, y1 - t * 0.5, -0.55), Vector3(w + t * 2.0, t, 1.45)) # exit floor
	_add_box(body, Vector3(15.1, y1 + h + t * 0.5, -0.55), Vector3(w + t * 2.0, t, 1.45)) # exit ceiling

	# Clean wall trim frames (visual only)
	_add_visual_box(Vector3(0.0, h + 0.04, 0.14), Vector3(w + 0.24, 0.1, 0.08))
	_add_visual_box(Vector3(15.1, y1 + h + 0.04, 0.14), Vector3(w + 0.24, 0.1, 0.08))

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
