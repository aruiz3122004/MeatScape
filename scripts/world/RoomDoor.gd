class_name RoomDoor
extends Node3D

@export var door_width: float = 1.6
@export var door_height: float = 2.38
@export var open_angle_deg: float = 95.0

const WOOD_MAT: StandardMaterial3D = preload("res://assets/materials/mat_wood_old.tres")
const BRASS_MAT: StandardMaterial3D = preload("res://assets/materials/mat_brass.tres")

func _ready() -> void:
	_build_door()

func _build_door() -> void:
	var pivot: Node3D = Node3D.new()
	pivot.name = "Pivot"
	pivot.position = Vector3(-door_width * 0.5, 0.0, 0.0)
	add_child(pivot)

	var leaf_mat: StandardMaterial3D = WOOD_MAT.duplicate() as StandardMaterial3D
	leaf_mat.uv1_world_triplanar = false
	leaf_mat.uv1_triplanar = true
	leaf_mat.albedo_color = Color(0.76, 0.72, 0.68, 1.0)

	var panel_mat: StandardMaterial3D = WOOD_MAT.duplicate() as StandardMaterial3D
	panel_mat.uv1_world_triplanar = false
	panel_mat.uv1_triplanar = true
	panel_mat.albedo_color = Color(0.56, 0.52, 0.48, 1.0)
	panel_mat.roughness = 0.88

	var leaf_mesh: BoxMesh = BoxMesh.new()
	leaf_mesh.size = Vector3(door_width - 0.008, door_height - 0.008, 0.075)
	var leaf: MeshInstance3D = MeshInstance3D.new()
	leaf.mesh = leaf_mesh
	leaf.material_override = leaf_mat
	leaf.position = Vector3(door_width * 0.5, door_height * 0.5, 0.0)
	pivot.add_child(leaf)

	# Upper & lower decorative recessed trim panels
	for y_panel: float in [door_height * 0.72, door_height * 0.3]:
		var trim_mesh: BoxMesh = BoxMesh.new()
		trim_mesh.size = Vector3(door_width * 0.68, door_height * 0.32, 0.09)
		var trim: MeshInstance3D = MeshInstance3D.new()
		trim.mesh = trim_mesh
		trim.material_override = panel_mat
		trim.position = Vector3(door_width * 0.5, y_panel, 0.0)
		pivot.add_child(trim)

	# Brass doorknobs on both sides
	var knob_mesh: SphereMesh = SphereMesh.new()
	knob_mesh.radius = 0.042
	knob_mesh.height = 0.084
	for side_z: float in [-0.075, 0.075]:
		var knob: MeshInstance3D = MeshInstance3D.new()
		knob.mesh = knob_mesh
		knob.material_override = BRASS_MAT
		knob.position = Vector3(door_width - 0.18, 1.05, side_z)
		pivot.add_child(knob)

	var interact_body: Interactable = Interactable.new()
	interact_body.name = "DoorInteract"
	interact_body.interaction_type = "door"
	interact_body.open_angle_deg = open_angle_deg
	interact_body.position = Vector3(door_width * 0.5, door_height * 0.5, 0.0)

	var col: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(door_width - 0.008, door_height - 0.008, 0.075)
	col.shape = box
	interact_body.add_child(col)
	pivot.add_child(interact_body)
