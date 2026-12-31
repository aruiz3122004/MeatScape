class_name KeyItemPickup
extends Interactable
## Interactive spawn for the key items needed to escape through the Front Door.
## Visuals are simple low-poly primitives (no runtime pixel processing, no lights).

@export_enum("bolt_cutters", "keys", "fuse", "spare_fuse", "crowbar", "knife", "machete", "shovel") var item_kind: String = "bolt_cutters"

const METAL_MAT: Material = preload("res://assets/materials/mat_metal_rusted.tres")
const BRASS_MAT: Material = preload("res://assets/materials/mat_brass.tres")
const WOOD_MAT: Material = preload("res://assets/materials/mat_wood_old.tres")

@onready var _visual: Node3D = $Visual

func _ready() -> void:
	interaction_type = "pickup"
	item_id = item_kind
	match item_kind:
		"bolt_cutters":
			prompt_text = "[ESPACIO] Recoger Cortacandados"
			info_message = "Cortacandados oxidados. Sirven para romper el candado de la Puerta Principal."
		"keys":
			prompt_text = "[ESPACIO] Recoger Llave Maestra"
			info_message = "Llave Maestra de Ronald. Abre la cerradura de la Puerta Principal."
		"fuse":
			prompt_text = "[ESPACIO] Recoger Fusible Eléctrico"
			info_message = "Fusible de cerámica. Repara el panel eléctrico de la Puerta Principal."
		"spare_fuse":
			prompt_text = "[ESPACIO] Recoger Fusible de Emergencia"
			info_message = "Fusible industrial de emergencia. Podría puentear el panel quemado de la Puerta Principal."
		"crowbar":
			prompt_text = "[ESPACIO] Recoger Palanca"
			info_message = "Palanca de hierro. Sirve para forzar lo que esté atascado... y hace ruido."
		"knife":
			prompt_text = "[ESPACIO] Tomar Cuchillo de Cocina"
			info_message = ""
			silent_pickup = true
		"machete":
			prompt_text = "[ESPACIO] Tomar Machete de Carnicero"
			info_message = ""
			silent_pickup = true
		"shovel":
			prompt_text = "[ESPACIO] Tomar Pala"
			info_message = "Pala resistente. Arma cuerpo a cuerpo sin límite de uso."
	super._ready()
	_build_visual()

func _make_mat(color: Color, metallic: float, roughness: float, emission: Color = Color(0.0, 0.0, 0.0, 0.0), emission_energy: float = 0.0) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metallic
	mat.roughness = roughness
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = emission_energy
	return mat

func _add_box(size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	_visual.add_child(mi)
	return mi

func _add_cylinder(radius: float, height: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	mesh.rings = 1
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	_visual.add_child(mi)
	return mi

func _add_torus(inner_radius: float, outer_radius: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh: TorusMesh = TorusMesh.new()
	mesh.inner_radius = inner_radius
	mesh.outer_radius = outer_radius
	mesh.rings = 12
	mesh.ring_segments = 6
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	_visual.add_child(mi)
	return mi

func _build_visual() -> void:
	if _visual == null:
		return
	for child: Node in _visual.get_children():
		_visual.remove_child(child)
		child.queue_free()
	match item_kind:
		"bolt_cutters":
			_build_bolt_cutters()
		"keys":
			_build_keys()
		"fuse", "spare_fuse":
			_build_fuse()
		"crowbar":
			_build_crowbar()
		"knife":
			_build_knife()
		"machete":
			_build_machete()
		"shovel":
			_build_shovel()

func _build_bolt_cutters() -> void:
	var grip_mat: StandardMaterial3D = _make_mat(Color(0.38, 0.09, 0.06, 1.0), 0.05, 0.85)
	var jaw_mat: StandardMaterial3D = _make_mat(Color(0.46, 0.45, 0.43, 1.0), 0.75, 0.4, Color(0.75, 0.8, 0.85, 1.0), 0.18)
	for side: float in [-1.0, 1.0]:
		_add_box(Vector3(0.05, 0.035, 0.42), Vector3(side * 0.085, 0.032, 0.1), grip_mat, Vector3(0.0, side * -11.0, 0.0))
		_add_box(Vector3(0.048, 0.02, 0.06), Vector3(side * 0.125, 0.032, 0.29), grip_mat, Vector3(0.0, side * -11.0, 0.0))
		_add_box(Vector3(0.058, 0.03, 0.21), Vector3(side * 0.048, 0.03, -0.2), jaw_mat, Vector3(0.0, side * -7.0, 0.0))
		_add_box(Vector3(0.02, 0.032, 0.11), Vector3(side * 0.022, 0.03, -0.33), jaw_mat, Vector3(0.0, side * 4.0, 0.0))
	_add_cylinder(0.045, 0.06, Vector3(0.0, 0.035, -0.09), METAL_MAT, Vector3(90.0, 0.0, 0.0))
	_add_cylinder(0.05, 0.03, Vector3(0.0, 0.06, -0.09), jaw_mat, Vector3(90.0, 0.0, 0.0))

func _build_keys() -> void:
	var gold_mat: StandardMaterial3D = _make_mat(Color(0.78, 0.62, 0.26, 1.0), 0.85, 0.32, Color(0.85, 0.66, 0.3, 1.0), 0.25)
	var tag_mat: StandardMaterial3D = _make_mat(Color(0.32, 0.07, 0.06, 1.0), 0.0, 0.95)
	_add_torus(0.05, 0.082, Vector3(0.0, 0.018, 0.08), gold_mat, Vector3(90.0, 0.0, 0.0))
	_add_box(Vector3(0.03, 0.022, 0.24), Vector3(0.0, 0.02, -0.07), gold_mat)
	_add_box(Vector3(0.07, 0.022, 0.035), Vector3(0.036, 0.02, -0.11), gold_mat)
	_add_box(Vector3(0.055, 0.022, 0.035), Vector3(0.028, 0.02, -0.165), gold_mat)
	# Small red owner tag tied to the ring
	_add_box(Vector3(0.1, 0.012, 0.15), Vector3(-0.075, 0.012, -0.09), tag_mat, Vector3(0.0, 28.0, 0.0))
	_add_box(Vector3(0.012, 0.012, 0.08), Vector3(-0.03, 0.014, 0.0), WOOD_MAT, Vector3(0.0, 30.0, 0.0))

func _build_fuse() -> void:
	var ceramic_mat: StandardMaterial3D = _make_mat(Color(0.82, 0.79, 0.7, 1.0), 0.0, 0.45, Color(0.8, 0.76, 0.65, 1.0), 0.12)
	var cap_mat: StandardMaterial3D = _make_mat(Color(0.62, 0.6, 0.56, 1.0), 0.8, 0.3, Color(0.8, 0.78, 0.72, 1.0), 0.2)
	_add_cylinder(0.036, 0.115, Vector3(0.0, 0.04, 0.0), ceramic_mat, Vector3(90.0, 0.0, 0.0))
	for side: float in [-1.0, 1.0]:
		_add_cylinder(0.041, 0.032, Vector3(0.0, 0.04, side * 0.062), cap_mat, Vector3(90.0, 0.0, 0.0))
	# Paper label strip
	_add_box(Vector3(0.05, 0.076, 0.045), Vector3(0.0, 0.04, 0.0), _make_mat(Color(0.86, 0.82, 0.68, 1.0), 0.0, 0.9), Vector3(0.0, 0.0, 0.0))

func _build_crowbar() -> void:
	var bar_mat: StandardMaterial3D = _make_mat(Color(0.34, 0.2, 0.16, 1.0), 0.7, 0.55, Color(0.6, 0.32, 0.22, 1.0), 0.16)
	var grip_mat: StandardMaterial3D = _make_mat(Color(0.36, 0.08, 0.06, 1.0), 0.05, 0.85)
	_add_box(Vector3(0.04, 0.04, 0.68), Vector3(0.0, 0.03, 0.0), bar_mat)
	_add_box(Vector3(0.055, 0.055, 0.19), Vector3(0.0, 0.03, 0.25), grip_mat)
	_add_box(Vector3(0.04, 0.04, 0.17), Vector3(0.0, 0.075, -0.39), bar_mat, Vector3(-42.0, 0.0, 0.0))
	_add_box(Vector3(0.075, 0.022, 0.1), Vector3(0.0, 0.135, -0.475), bar_mat, Vector3(-42.0, 0.0, 0.0))
	_add_box(Vector3(0.085, 0.022, 0.07), Vector3(0.0, 0.028, 0.385), bar_mat, Vector3(18.0, 0.0, 0.0))

func _build_knife() -> void:
	var blade_mat: StandardMaterial3D = _make_mat(Color(0.76, 0.78, 0.82, 1.0), 0.88, 0.25, Color(0.82, 0.86, 0.9, 1.0), 0.16)
	var handle_mat: StandardMaterial3D = _make_mat(Color(0.18, 0.11, 0.08, 1.0), 0.05, 0.85)
	# Handle
	_add_box(Vector3(0.036, 0.026, 0.15), Vector3(0.0, 0.022, 0.13), handle_mat)
	# Bolster
	_add_box(Vector3(0.044, 0.03, 0.02), Vector3(0.0, 0.022, 0.045), METAL_MAT)
	# Blade
	_add_box(Vector3(0.052, 0.01, 0.24), Vector3(0.0, 0.022, -0.08), blade_mat)
	# Tip
	_add_box(Vector3(0.034, 0.01, 0.06), Vector3(-0.008, 0.022, -0.22), blade_mat, Vector3(0.0, 18.0, 0.0))

func _build_machete() -> void:
	var blade_mat: StandardMaterial3D = _make_mat(Color(0.66, 0.68, 0.72, 1.0), 0.82, 0.32, Color(0.75, 0.78, 0.82, 1.0), 0.14)
	var blood_mat: StandardMaterial3D = _make_mat(Color(0.38, 0.04, 0.03, 1.0), 0.1, 0.45)
	var handle_mat: StandardMaterial3D = _make_mat(Color(0.24, 0.14, 0.08, 1.0), 0.05, 0.88)
	# Wrapped handle
	_add_box(Vector3(0.042, 0.032, 0.18), Vector3(0.0, 0.024, 0.21), handle_mat)
	# Heavy butcher machete blade
	_add_box(Vector3(0.085, 0.012, 0.44), Vector3(0.0, 0.024, -0.09), blade_mat)
	# Dried blood streak near tip
	_add_box(Vector3(0.068, 0.014, 0.16), Vector3(0.006, 0.025, -0.22), blood_mat)
	# Curved cleaver nose
	_add_box(Vector3(0.072, 0.012, 0.08), Vector3(-0.008, 0.024, -0.34), blade_mat, Vector3(0.0, 14.0, 0.0))

func _build_shovel() -> void:
	var metal_mat: StandardMaterial3D = _make_mat(Color(0.58, 0.60, 0.64, 1.0), 0.78, 0.36, Color(0.78, 0.82, 0.88, 1.0), 0.14)
	var wood_mat: StandardMaterial3D = _make_mat(Color(0.36, 0.23, 0.13, 1.0), 0.05, 0.88)
	var grip_mat: StandardMaterial3D = _make_mat(Color(0.20, 0.13, 0.08, 1.0), 0.1, 0.82)
	# Upright spade resting at y = 0.0 (~1.25m tall) so it leans naturally against a wall
	# Blade (flat spade head at bottom)
	_add_box(Vector3(0.22, 0.26, 0.018), Vector3(0.0, 0.14, 0.0), metal_mat)
	# Tapered spade tip
	_add_box(Vector3(0.15, 0.06, 0.018), Vector3(0.0, 0.02, 0.0), metal_mat)
	# Socket collar connecting blade to shaft
	_add_cylinder(0.024, 0.14, Vector3(0.0, 0.32, 0.0), metal_mat)
	# Wooden shaft
	_add_cylinder(0.019, 0.84, Vector3(0.0, 0.78, 0.0), wood_mat)
	# Metal/wood D-handle at the top
	_add_box(Vector3(0.14, 0.024, 0.028), Vector3(0.0, 1.19, 0.0), grip_mat)
	for side: float in [-1.0, 1.0]:
		_add_box(Vector3(0.022, 0.09, 0.026), Vector3(side * 0.06, 1.23, 0.0), grip_mat)
	_add_box(Vector3(0.14, 0.026, 0.03), Vector3(0.0, 1.27, 0.0), grip_mat)
