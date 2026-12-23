class_name CorpseBuilder
extends Node3D

## Builds a low-poly but volumetric human corpse from primitives (no sprites, no per-pixel work).
## Origin = hook attachment point when pose == "hanging"; = center of the back plane when "lying".

@export_enum("hanging", "lying", "standing") var pose: String = "hanging"
@export_enum("male", "female") var gender: String = "male"
@export var shirt_material: Material = null
@export var pants_material: Material = null
@export var skin_material: Material = null
@export var hair_material: Material = null
@export var wrapped: bool = false
@export var body_scale: float = 1.0
@export var head_turn_deg: float = 0.0
@export var face_texture: Texture2D = null
@export var sway_enabled: bool = true
@export var sway_phase: float = 0.0

var _sway: Node3D = null
var _time: float = 0.0
var _mat_rope: Material = null
var _mat_metal: Material = null

func _ready() -> void:
	if skin_material == null:
		skin_material = load("res://assets/materials/mat_corpse_skin.tres") as Material
	if shirt_material == null:
		shirt_material = load("res://assets/materials/mat_corpse_shirt.tres") as Material
	if pants_material == null:
		pants_material = load("res://assets/materials/mat_corpse_denim.tres") as Material
	if hair_material == null:
		hair_material = load("res://assets/materials/mat_corpse_hair.tres") as Material
	_mat_rope = load("res://assets/materials/mat_rope_dark.tres") as Material
	_mat_metal = load("res://assets/materials/mat_metal_rusted.tres") as Material
	_build()

	if pose == "hanging" and sway_enabled:
		var notifier: VisibleOnScreenNotifier3D = VisibleOnScreenNotifier3D.new()
		notifier.aabb = AABB(Vector3(-0.7, -2.6, -0.7), Vector3(1.4, 2.9, 1.4))
		add_child(notifier)
		notifier.screen_exited.connect(func() -> void: set_process(false))
		notifier.screen_entered.connect(func() -> void: set_process(true))
	else:
		set_process(false)

func _process(delta: float) -> void:
	_time += delta
	if _sway == null:
		return
	var t: float = _time + sway_phase
	_sway.rotation = Vector3(
		sin(t * 0.41) * deg_to_rad(1.2),
		sin(t * 0.23) * deg_to_rad(4.0),
		sin(t * 0.55) * deg_to_rad(1.8)
	)

func _build() -> void:
	_sway = Node3D.new()
	_sway.name = "SwayPivot"
	_sway.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_sway)

	var body: Node3D = Node3D.new()
	body.name = "Body"
	body.scale = Vector3.ONE * body_scale
	_sway.add_child(body)

	var hanging: bool = (pose == "hanging")
	var standing: bool = (pose == "standing")
	if hanging:
		body.rotation = Vector3(PI, 0.0, 0.0)
		body.position = Vector3(0.0, -0.30, 0.0)
	elif standing:
		# EnemyBase forward is -Z; CorpseBuilder builds face toward +Z
		body.rotation = Vector3(0.0, PI, 0.0)
		body.position = Vector3.ZERO
	else:
		body.rotation_degrees = Vector3(-90.0, 90.0, 0.0)
		# Feet are at body local y=0 and top of head is at y~1.85m; center inside freezer tub
		body.position = Vector3(0.926 * body_scale, 0.11 * body_scale, 0.0)

	var is_female: bool = (gender == "female")
	var shoulder_x: float = 0.16 if is_female else 0.19
	var pelvis_scale_x: float = 1.42 if is_female else 1.25
	var torso_radius: float = 0.135 if is_female else 0.155
	var foot_size: Vector3 = Vector3(0.085, 0.06, 0.22) if is_female else Vector3(0.1, 0.07, 0.26)
	var hand_size: Vector3 = Vector3(0.058, 0.13, 0.03) if is_female else Vector3(0.07, 0.15, 0.035)

	# --- Legs (standing coordinates, feet at y = 0, face toward +Z)
	for side: float in [-1.0, 1.0]:
		var knee_z: float = 0.0 if hanging else 0.045
		_box(body, foot_size, pants_material, Vector3(side * 0.085, 0.045, 0.045))
		_limb(body, Vector3(side * 0.085, 0.09, 0.0), Vector3(side * 0.09, 0.49, knee_z), 0.048 if is_female else 0.052, pants_material)
		_limb(body, Vector3(side * 0.09, 0.49, knee_z), Vector3(side * 0.10, 0.93, 0.0), 0.070 if is_female else 0.072, pants_material)

	# --- Pelvis + torso + neck
	_ellipsoid(body, 0.15, Vector3(pelvis_scale_x, 0.8, 0.85), pants_material, Vector3(0.0, 0.97, 0.0))
	var torso: MeshInstance3D = _capsule(body, torso_radius, 0.64, shirt_material, Vector3(0.0, 1.29, 0.0))
	torso.scale = Vector3(0.95 if is_female else 1.0, 1.0, 0.60 if is_female else 0.62)
	if is_female:
		for side: float in [-1.0, 1.0]:
			_ellipsoid(body, 0.078, Vector3(1.0, 0.95, 0.88), shirt_material, Vector3(side * 0.068, 1.38, 0.082))
	_limb(body, Vector3(0.0, 1.56, 0.0), Vector3(0.0, 1.66, 0.0), 0.04 if is_female else 0.045, skin_material)

	# --- Arms
	for side: float in [-1.0, 1.0]:
		var shoulder: Vector3 = Vector3(side * shoulder_x, 1.5, 0.0)
		var elbow: Vector3
		var wrist: Vector3
		var hand: Vector3
		if hanging:
			# Inverted body: arms point "up" in body space so they hang toward the floor
			elbow = Vector3(side * (shoulder_x + 0.11), 1.74, 0.03)
			wrist = Vector3(side * (shoulder_x + 0.16), 1.98, 0.06)
			hand = Vector3(side * (shoulder_x + 0.175), 2.07, 0.06)
		else:
			elbow = Vector3(side * (shoulder_x + 0.04), 1.22, 0.0)
			wrist = Vector3(side * (shoulder_x + 0.05), 0.97, 0.03)
			hand = Vector3(side * (shoulder_x + 0.055), 0.9, 0.03)
		_limb(body, shoulder, elbow, 0.04 if is_female else 0.045, shirt_material)
		_limb(body, elbow, wrist, 0.031 if is_female else 0.034, skin_material)
		_box(body, hand_size, skin_material, hand)

	# --- Head
	var head: Node3D = Node3D.new()
	head.name = "Head"
	head.position = Vector3(0.0, 1.73, 0.0)
	head.rotation.y = deg_to_rad(head_turn_deg)
	body.add_child(head)
	var skull: MeshInstance3D = _ellipsoid(head, 0.105 if is_female else 0.11, Vector3(0.90 if is_female else 0.92, 1.12, 1.0), skin_material, Vector3.ZERO)
	skull.name = "Skull"
	_ellipsoid(head, 0.112 if is_female else 0.116, Vector3(0.92, 1.0, 0.95), hair_material, Vector3(0.0, 0.028, -0.026))
	if is_female:
		if hanging:
			# Long hair hanging downward toward the floor (+Y in inverted body space)
			for i: int in range(-2, 3):
				var ox: float = float(i) * 0.042
				var oz: float = -0.035 - absf(float(i)) * 0.01
				var len_y: float = 0.34 - absf(float(i)) * 0.03
				_limb(head, Vector3(ox, 0.04, oz), Vector3(ox * 1.15, 0.04 + len_y, oz + 0.02), 0.026, hair_material)
			_ellipsoid(head, 0.11, Vector3(0.98, 1.6, 0.72), hair_material, Vector3(0.0, 0.16, -0.038))
		else:
			_ellipsoid(head, 0.115, Vector3(1.05, 1.65, 0.55), hair_material, Vector3(0.0, -0.10, -0.055))
	if face_texture != null:
		var quad: QuadMesh = QuadMesh.new()
		quad.size = Vector2(0.168, 0.25)
		var face_mat: StandardMaterial3D = StandardMaterial3D.new()
		face_mat.albedo_texture = face_texture
		face_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		face_mat.roughness = 0.8
		face_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var face: MeshInstance3D = MeshInstance3D.new()
		face.mesh = quad
		face.material_override = face_mat
		face.position = Vector3(0.0, -0.012, 0.114)
		head.add_child(face)
	else:
		var socket_mat: StandardMaterial3D = StandardMaterial3D.new()
		socket_mat.albedo_color = Color(0.05, 0.03, 0.03, 1.0)
		socket_mat.roughness = 1.0
		for side: float in [-1.0, 1.0]:
			var eye: MeshInstance3D = _ellipsoid(head, 0.02, Vector3(1.3, 0.9, 0.5), socket_mat, Vector3(side * 0.04, 0.025, 0.099))
			eye.name = "EyeSocket"
		_box(head, Vector3(0.026, 0.045, 0.03), skin_material, Vector3(0.0, -0.012, 0.106))
		_box(head, Vector3(0.05, 0.009, 0.012), socket_mat, Vector3(0.0, -0.058, 0.098))

	# --- Wrap / ropes
	if wrapped:
		var wrap: MeshInstance3D = _capsule(body, 0.2, 1.46, load("res://assets/materials/mat_plastic_wrap.tres") as Material, Vector3(0.0, 0.8, 0.0))
		wrap.scale = Vector3(1.0, 1.0, 0.72)
	if hanging:
		var ring: CylinderMesh = CylinderMesh.new()
		ring.top_radius = 0.16
		ring.bottom_radius = 0.16
		ring.height = 0.06
		ring.radial_segments = 12
		var ring_mi: MeshInstance3D = MeshInstance3D.new()
		ring_mi.mesh = ring
		ring_mi.material_override = _mat_rope
		ring_mi.position = Vector3(0.0, 0.12, 0.0)
		body.add_child(ring_mi)
		var ankle_y: float = -0.30 - 0.12 * body_scale
		for side: float in [-1.0, 1.0]:
			_cyl(_sway, Vector3(side * 0.07 * body_scale, ankle_y, 0.0), Vector3(0.0, -0.06, 0.0), 0.011, _mat_rope)
		_build_hook()

func _build_hook() -> void:
	_cyl(_sway, Vector3(0.0, 0.0, 0.0), Vector3(0.0, 0.07, 0.0), 0.012, _mat_metal)
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.026
	torus.outer_radius = 0.045
	torus.rings = 12
	torus.ring_segments = 6
	var hook: MeshInstance3D = MeshInstance3D.new()
	hook.mesh = torus
	hook.material_override = _mat_metal
	hook.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	hook.position = Vector3(0.0, -0.045, 0.0)
	_sway.add_child(hook)

# ------------------------------------------------------------------ helpers
func _basis_from_up(dir: Vector3) -> Basis:
	if dir.dot(Vector3.UP) > 0.9999:
		return Basis.IDENTITY
	if dir.dot(Vector3.UP) < -0.9999:
		return Basis(Vector3.RIGHT, PI)
	return Basis(Quaternion(Vector3.UP, dir))

func _limb(parent: Node3D, a: Vector3, b: Vector3, radius: float, mat: Material) -> MeshInstance3D:
	var cap: CapsuleMesh = CapsuleMesh.new()
	cap.radius = radius
	cap.height = a.distance_to(b) + 2.0 * radius
	cap.radial_segments = 10
	cap.rings = 3
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = cap
	mi.material_override = mat
	mi.position = (a + b) * 0.5
	mi.basis = _basis_from_up((b - a).normalized())
	parent.add_child(mi)
	return mi

func _cyl(parent: Node3D, a: Vector3, b: Vector3, radius: float, mat: Material) -> MeshInstance3D:
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = a.distance_to(b)
	cyl.radial_segments = 6
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = cyl
	mi.material_override = mat
	mi.position = (a + b) * 0.5
	mi.basis = _basis_from_up((b - a).normalized())
	parent.add_child(mi)
	return mi

func _capsule(parent: Node3D, radius: float, height: float, mat: Material, pos: Vector3) -> MeshInstance3D:
	var cap: CapsuleMesh = CapsuleMesh.new()
	cap.radius = radius
	cap.height = height
	cap.radial_segments = 12
	cap.rings = 4
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = cap
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

func _ellipsoid(parent: Node3D, radius: float, scl: Vector3, mat: Material, pos: Vector3) -> MeshInstance3D:
	var sph: SphereMesh = SphereMesh.new()
	sph.radius = radius
	sph.height = radius * 2.0
	sph.radial_segments = 14
	sph.rings = 8
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = sph
	mi.material_override = mat
	mi.position = pos
	mi.scale = scl
	parent.add_child(mi)
	return mi

func _box(parent: Node3D, size: Vector3, mat: Material, pos: Vector3) -> MeshInstance3D:
	var bm: BoxMesh = BoxMesh.new()
	bm.size = size
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi