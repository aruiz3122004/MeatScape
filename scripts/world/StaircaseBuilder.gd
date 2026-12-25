class_name StaircaseBuilder
extends Node3D

@export var rise_height: float = 3.6
@export var run_length: float = 6.6
@export var stair_width: float = 2.4
@export var top_landing_depth: float = 1.6
@export var step_count: int = 14

const WOOD_MAT: StandardMaterial3D = preload("res://assets/materials/mat_wood_old.tres")

func _ready() -> void:
	for child: Node in get_children():
		child.queue_free()
	_build_staircase()

func _build_staircase() -> void:
	var z_bot: float = run_length * 0.5
	var z_top: float = -run_length * 0.5
	var hw: float = stair_width * 0.5

	# Solid physics body (single clean tilted BoxShape3D ramp + flush top landing; no side rails to ever snag the player)
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "StairColliderBody"
	body.collision_layer = 1
	body.collision_mask = 0

	var slope_vec: Vector3 = Vector3(0.0, rise_height, -run_length)
	var slope_len: float = slope_vec.length()
	var slope_angle: float = atan2(rise_height, run_length)
	var ramp_thickness: float = 0.24
	var ramp_shape: BoxShape3D = BoxShape3D.new()
	ramp_shape.size = Vector3(stair_width + 0.1, ramp_thickness, slope_len + 0.3)

	var ramp_col: CollisionShape3D = CollisionShape3D.new()
	ramp_col.name = "RampBox"
	ramp_col.shape = ramp_shape
	ramp_col.rotation.x = slope_angle
	# Offset downward perpendicular to the ramp slope so the top walking surface runs flush from (0,0,z_bot) to (0,rise_height,z_top)
	var normal_down: Vector3 = Vector3(0.0, -cos(slope_angle), -sin(slope_angle))
	ramp_col.position = Vector3(0.0, rise_height * 0.5, 0.0) + normal_down * (ramp_thickness * 0.5)
	body.add_child(ramp_col)

	var landing_shape: BoxShape3D = BoxShape3D.new()
	landing_shape.size = Vector3(stair_width + 0.1, 0.28, top_landing_depth)
	var landing_col: CollisionShape3D = CollisionShape3D.new()
	landing_col.name = "TopLandingCol"
	landing_col.shape = landing_shape
	landing_col.position = Vector3(0.0, rise_height - 0.14, z_top - top_landing_depth * 0.5)
	body.add_child(landing_col)

	add_child(body)

	# Visual treads (no per-step colliders so CharacterBody3D never snags)
	var step_depth: float = run_length / float(step_count)
	var step_rise: float = rise_height / float(step_count)
	for i: int in range(step_count):
		var t: float = float(i + 1)
		var tread_mesh: BoxMesh = BoxMesh.new()
		tread_mesh.size = Vector3(stair_width, step_rise, step_depth + 0.04)
		var tread: MeshInstance3D = MeshInstance3D.new()
		tread.mesh = tread_mesh
		tread.material_override = WOOD_MAT
		tread.position = Vector3(
			0.0,
			step_rise * (float(i) + 0.5),
			z_bot - step_depth * (float(i) + 0.5)
		)
		add_child(tread)

	# Visual top landing bridge (only spans the 0.10m gap between top step and upper floor CSG cut to avoid Z-fighting)
	var landing_mesh_res: BoxMesh = BoxMesh.new()
	landing_mesh_res.size = Vector3(stair_width, 0.276, 0.105)
	var landing_mesh: MeshInstance3D = MeshInstance3D.new()
	landing_mesh.mesh = landing_mesh_res
	landing_mesh.material_override = WOOD_MAT
	landing_mesh.position = Vector3(0.0, rise_height - 0.14, z_top - 0.0525)
	add_child(landing_mesh)

	# Visual corner posts and sloped handrails (non-colliding so entry/exit never snags)
	var post_mesh_res: BoxMesh = BoxMesh.new()
	post_mesh_res.size = Vector3(0.09, 1.0, 0.09)
	for x_side: float in [-hw + 0.06, hw - 0.06]:
		var post_b: MeshInstance3D = MeshInstance3D.new()
		post_b.mesh = post_mesh_res
		post_b.material_override = WOOD_MAT
		post_b.position = Vector3(x_side, 0.5, z_bot - 0.12)
		add_child(post_b)

		var post_t: MeshInstance3D = MeshInstance3D.new()
		post_t.mesh = post_mesh_res
		post_t.material_override = WOOD_MAT
		post_t.position = Vector3(x_side, rise_height + 0.5, z_top + 0.08)
		add_child(post_t)

		var p_start: Vector3 = Vector3(x_side, 0.96, z_bot - 0.12)
		var p_end: Vector3 = Vector3(x_side, rise_height + 0.96, z_top + 0.08)
		var diff: Vector3 = p_end - p_start
		var rail_len: float = diff.length()
		var rail_mesh_res: BoxMesh = BoxMesh.new()
		rail_mesh_res.size = Vector3(0.08, 0.08, rail_len)
		var rail: MeshInstance3D = MeshInstance3D.new()
		rail.mesh = rail_mesh_res
		rail.material_override = WOOD_MAT
		rail.position = (p_start + p_end) * 0.5
		rail.look_at_from_position(rail.position, p_end, Vector3.UP)
		add_child(rail)
