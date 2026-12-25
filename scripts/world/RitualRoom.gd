class_name RitualRoom
extends Node3D
## Secret ritual chamber hidden behind the Living Room bookshelf (x = -4.2, z = 8.78).
## Unlocks when Drose awakens: a book falls from the shelf and swings it open.
## Player takes the Ritual Book, extinguishes all 7 candles, and burns it in the
## Living Room fireplace to banish Drose and restore power to the house.

const BOOKSHELF_SCENE: PackedScene = preload("res://scenes/world/props/Prop_Bookshelf.tscn")
const CONCRETE_MAT: Material = preload("res://assets/materials/mat_concrete_raw.tres")
const WOOD_MAT: Material = preload("res://assets/materials/mat_wood_old.tres")

const RITUAL_CENTER: Vector3 = Vector3(-5.1, 0.0, 12.3)
const CIRCLE_RADIUS: float = 1.63

var _bookshelf_pivot: Node3D = null
var _bookshelf_inst: Node3D = null
var _passage_blocker: StaticBody3D = null
var _circle_light: OmniLight3D = null
var _circle_light_base_energy: float = 1.85
var _fireplace_trigger: Interactable = null

var _blackout_active: bool = false
var _orig_light_energies: Dictionary = {}
var _flicker_timer: float = 0.0
var _flicker_on_timer: float = 0.0
var _flicker_light: Light3D = null
var _t: float = 0.0

func _ready() -> void:
	add_to_group("ritual_room")
	_build_secret_bookshelf_and_blocker()
	_build_room_architecture()
	_build_ritual_circle_and_candles()
	_build_ritual_book()
	_build_fireplace_trigger()
	_cache_house_lights()

func _process(delta: float) -> void:
	_t += delta
	if _circle_light != null and _circle_light_base_energy > 0.01:
		var pulse: float = 1.0 + sin(_t * 7.5) * 0.07 + sin(_t * 17.0) * 0.03
		_circle_light.light_energy = _circle_light_base_energy * pulse

	if _blackout_active and is_instance_valid(_flicker_light):
		if _flicker_on_timer > 0.0:
			_flicker_on_timer -= delta
			if _flicker_on_timer <= 0.0:
				_flicker_light.visible = false
				_flicker_timer = randf_range(1.8, 3.5)
		else:
			_flicker_timer -= delta
			if _flicker_timer <= 0.0:
				_flicker_light.visible = true
				_flicker_light.light_energy = randf_range(0.25, 0.55)
				_flicker_on_timer = 0.12

# ---------------------------------------------------------------------------
# Builders
# ---------------------------------------------------------------------------

func _build_secret_bookshelf_and_blocker() -> void:
	# Blocks the wall opening until Drose drops the book and swings the shelf open
	_passage_blocker = StaticBody3D.new()
	_passage_blocker.name = "RitualPassageBlocker"
	_passage_blocker.position = Vector3(-4.2, 1.18, 9.15)
	var bcol: CollisionShape3D = CollisionShape3D.new()
	var bbox: BoxShape3D = BoxShape3D.new()
	bbox.size = Vector3(1.2, 2.36, 0.34)
	bcol.shape = bbox
	_passage_blocker.add_child(bcol)
	var bmesh: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(1.50, 2.36, 0.26)
	bmesh.mesh = bm
	bmesh.material_override = _make_mat(Color(0.05, 0.04, 0.035, 1.0), 0.95)
	_passage_blocker.add_child(bmesh)
	add_child(_passage_blocker)

	# Hinged bookshelf pivot on the east edge (opens cleanly into the Living Room at -Z)
	_bookshelf_pivot = Node3D.new()
	_bookshelf_pivot.name = "SecretBookshelfPivot"
	_bookshelf_pivot.position = Vector3(-3.44, 0.0, 8.78)
	add_child(_bookshelf_pivot)

	_bookshelf_inst = BOOKSHELF_SCENE.instantiate() as Node3D
	if _bookshelf_inst != null:
		_bookshelf_inst.position = Vector3(-0.76, 0.0, 0.0)
		_bookshelf_inst.rotation_degrees = Vector3(0.0, 180.0, 0.0)
		_bookshelf_pivot.add_child(_bookshelf_inst)

func _build_room_architecture() -> void:
	var stone_mat: StandardMaterial3D = _make_mat(Color(0.11, 0.10, 0.11, 1.0), 0.94)
	var src_concrete: StandardMaterial3D = CONCRETE_MAT as StandardMaterial3D
	if src_concrete != null:
		var dup: StandardMaterial3D = src_concrete.duplicate() as StandardMaterial3D
		dup.albedo_color = Color(0.28, 0.25, 0.26, 1.0)
		stone_mat = dup

	# Floor & Ceiling (ceiling stays strictly behind GroundSouthWall at z >= 9.30)
	_add_solid_box("Floor", Vector3(-5.1, -0.14, 12.15), Vector3(5.8, 0.28, 6.3), stone_mat)
	_add_solid_box("Ceiling", Vector3(-5.1, 3.34, 12.30), Vector3(5.8, 0.28, 6.0), stone_mat)
	# Perimeter walls
	_add_solid_box("SouthWall", Vector3(-5.1, 1.6, 15.2), Vector3(5.8, 3.2, 0.3), stone_mat)
	_add_solid_box("WestWall", Vector3(-7.9, 1.6, 12.15), Vector3(0.3, 3.2, 6.2), stone_mat)
	_add_solid_box("EastWall", Vector3(-2.3, 1.6, 12.15), Vector3(0.3, 3.2, 6.2), stone_mat)
	# North wall split around the widened doorway x in [-4.94, -3.46], y in [0.0, 2.35]
	_add_solid_box("NorthWallLeft", Vector3(-6.47, 1.6, 9.32), Vector3(3.06, 3.2, 0.28), stone_mat)
	_add_solid_box("NorthWallRight", Vector3(-2.83, 1.6, 9.32), Vector3(1.26, 3.2, 0.28), stone_mat)
	_add_solid_box("NorthLintel", Vector3(-4.2, 2.775, 9.32), Vector3(1.52, 0.85, 0.28), stone_mat)

func _build_ritual_circle_and_candles() -> void:
	# Blood-red chalk ring on the stone floor
	var ring_mat: StandardMaterial3D = _make_mat(Color(0.42, 0.03, 0.03, 1.0), 0.85, Color(0.55, 0.04, 0.03, 1.0), 0.35)
	var ring: MeshInstance3D = MeshInstance3D.new()
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 1.58
	torus.outer_radius = 1.68
	torus.rings = 28
	torus.ring_segments = 8
	ring.mesh = torus
	ring.material_override = ring_mat
	ring.position = RITUAL_CENTER + Vector3(0.0, 0.012, 0.0)
	ring.scale = Vector3(1.0, 0.22, 1.0)
	add_child(ring)

	# Two thin crossing ritual lines inside the circle
	for rot_y: float in [0.0, 90.0]:
		var bar: MeshInstance3D = MeshInstance3D.new()
		var bm: BoxMesh = BoxMesh.new()
		bm.size = Vector3(3.16, 0.012, 0.045)
		bar.mesh = bm
		bar.material_override = ring_mat
		bar.position = RITUAL_CENTER + Vector3(0.0, 0.008, 0.0)
		bar.rotation_degrees = Vector3(0.0, rot_y, 0.0)
		add_child(bar)

	# Single OmniLight3D inside the circle (strict <= 8 lights per mesh budget)
	_circle_light = OmniLight3D.new()
	_circle_light.name = "RitualCircleLight"
	_circle_light.position = RITUAL_CENTER + Vector3(0.0, 0.95, 0.0)
	_circle_light.light_color = Color(1.0, 0.54, 0.2, 1.0)
	_circle_light.light_energy = _circle_light_base_energy
	_circle_light.omni_range = 6.2
	_circle_light.shadow_enabled = false
	add_child(_circle_light)

	# 7 interactive ritual candles arranged evenly around the circle
	var wax_mat: StandardMaterial3D = _make_mat(Color(0.84, 0.78, 0.66, 1.0), 0.72)
	var flame_mat: StandardMaterial3D = StandardMaterial3D.new()
	flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame_mat.albedo_color = Color(1.0, 0.72, 0.22, 1.0)

	var total: int = GameManager.ritual_candles_total
	for i: int in range(total):
		var angle: float = (TAU / float(total)) * float(i) - PI * 0.5
		var pos: Vector3 = RITUAL_CENTER + Vector3(cos(angle) * CIRCLE_RADIUS, 0.0, sin(angle) * CIRCLE_RADIUS)

		var candle: Interactable = Interactable.new()
		candle.name = "RitualCandle_%d" % (i + 1)
		candle.interaction_type = "ritual_candle"
		candle.collision_layer = 2
		candle.collision_mask = 0
		candle.position = pos

		var col: CollisionShape3D = CollisionShape3D.new()
		var box: BoxShape3D = BoxShape3D.new()
		box.size = Vector3(0.42, 0.55, 0.42)
		col.shape = box
		col.position = Vector3(0.0, 0.275, 0.0)
		candle.add_child(col)

		var body: MeshInstance3D = MeshInstance3D.new()
		var cyl: CylinderMesh = CylinderMesh.new()
		cyl.top_radius = 0.045
		cyl.bottom_radius = 0.05
		cyl.height = 0.26
		cyl.radial_segments = 10
		body.mesh = cyl
		body.material_override = wax_mat
		body.position = Vector3(0.0, 0.13, 0.0)
		candle.add_child(body)

		var flame: MeshInstance3D = MeshInstance3D.new()
		flame.name = "Flame"
		var sm: SphereMesh = SphereMesh.new()
		sm.radius = 0.04
		sm.height = 0.12
		sm.radial_segments = 8
		sm.rings = 4
		flame.mesh = sm
		flame.material_override = flame_mat
		flame.position = Vector3(0.0, 0.31, 0.0)
		candle.add_child(flame)

		add_child(candle)

func _build_ritual_book() -> void:
	# Low pedestal in the center of the circle
	_add_solid_box("RitualPedestal", RITUAL_CENTER + Vector3(0.0, 0.17, 0.0), Vector3(0.56, 0.34, 0.56), WOOD_MAT)

	# Interactive Ritual Book resting atop the pedestal
	var book: Interactable = Interactable.new()
	book.name = "RitualBookInteract"
	book.interaction_type = "ritual_book"
	book.item_id = "ritual_book"
	book.position = RITUAL_CENTER + Vector3(0.0, 0.38, 0.0)

	var col: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(0.45, 0.28, 0.45)
	col.shape = box
	col.position = Vector3(0.0, 0.04, 0.0)
	book.add_child(col)

	var cover_mat: StandardMaterial3D = _make_mat(Color(0.07, 0.05, 0.06, 1.0), 0.78)
	var cover: MeshInstance3D = MeshInstance3D.new()
	var cm: BoxMesh = BoxMesh.new()
	cm.size = Vector3(0.28, 0.06, 0.34)
	cover.mesh = cm
	cover.material_override = cover_mat
	book.add_child(cover)

	var sigil_mat: StandardMaterial3D = _make_mat(Color(0.85, 0.08, 0.06, 1.0), 0.4, Color(0.95, 0.08, 0.05, 1.0), 1.4)
	var sigil: MeshInstance3D = MeshInstance3D.new()
	var sg: BoxMesh = BoxMesh.new()
	sg.size = Vector3(0.11, 0.012, 0.14)
	sigil.mesh = sg
	sigil.material_override = sigil_mat
	sigil.position = Vector3(0.0, 0.032, 0.0)
	book.add_child(sigil)

	add_child(book)

func _build_fireplace_trigger() -> void:
	_fireplace_trigger = Interactable.new()
	_fireplace_trigger.name = "RitualFireplaceTrigger"
	_fireplace_trigger.interaction_type = "ritual_fireplace"
	_fireplace_trigger.position = Vector3(-6.8, 0.62, 8.45)

	var col: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(1.25, 0.95, 0.75)
	col.shape = box
	_fireplace_trigger.add_child(col)
	add_child(_fireplace_trigger)

# ---------------------------------------------------------------------------
# Public API (called by InGameCinematics & Interactable)
# ---------------------------------------------------------------------------

func animate_book_fall_and_open() -> void:
	GameManager.ritual_passage_unlocked = true
	if is_instance_valid(_passage_blocker):
		_passage_blocker.visible = false
		for child: Node in _passage_blocker.get_children():
			if child is CollisionShape3D:
				(child as CollisionShape3D).set_deferred("disabled", true)

	# Hide one book on the shelf and drop a falling copy onto the Living Room floor
	if is_instance_valid(_bookshelf_inst):
		var shelf_book: Node = _bookshelf_inst.get_node_or_null("CSG/Book5")
		if shelf_book is CSGShape3D:
			(shelf_book as CSGShape3D).visible = false

	var falling_book: MeshInstance3D = MeshInstance3D.new()
	falling_book.name = "FallingRitualBook"
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(0.10, 0.26, 0.23)
	falling_book.mesh = bm
	falling_book.material_override = _make_mat(Color(0.32, 0.04, 0.04, 1.0), 0.75)
	falling_book.position = Vector3(-4.55, 1.23, 8.76)
	add_child(falling_book)

	var tw_book: Tween = create_tween()
	tw_book.tween_property(falling_book, "position", Vector3(-4.58, 1.18, 8.42), 0.35).set_trans(Tween.TRANS_SINE)
	tw_book.parallel().tween_property(falling_book, "rotation_degrees", Vector3(38.0, 12.0, 0.0), 0.35)
	tw_book.tween_property(falling_book, "position", Vector3(-4.62, 0.055, 8.16), 0.55).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw_book.parallel().tween_property(falling_book, "rotation_degrees", Vector3(90.0, 22.0, 0.0), 0.55)

	# Swing the bookshelf open into the Living Room after the book falls
	var tw_shelf: Tween = create_tween()
	tw_shelf.tween_interval(0.55)
	tw_shelf.tween_callback(func() -> void:
		if is_instance_valid(_bookshelf_inst):
			var csg: CSGCombiner3D = _bookshelf_inst.get_node_or_null("CSG") as CSGCombiner3D
			if csg != null:
				csg.use_collision = false
	)
	tw_shelf.tween_property(_bookshelf_pivot, "rotation_degrees:y", -92.0, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func on_candle_extinguished(count: int) -> void:
	var remaining: int = maxi(0, GameManager.ritual_candles_total - count)
	_circle_light_base_energy = 1.85 * float(remaining) / float(maxi(1, GameManager.ritual_candles_total))
	if _circle_light != null:
		_circle_light.light_energy = _circle_light_base_energy

func set_blackout(active: bool) -> void:
	_blackout_active = active
	GameManager.drose_blackout_active = active
	if _orig_light_energies.is_empty():
		_cache_house_lights()
	var house: Node = get_tree().current_scene
	if house == null:
		return
	var lights_node: Node = house.get_node_or_null("Lights")
	if lights_node == null:
		return
	for child: Node in lights_node.get_children():
		if child is Light3D:
			var l: Light3D = child as Light3D
			if active:
				l.visible = false
			else:
				l.visible = true
				if _orig_light_energies.has(l.name):
					l.light_energy = float(_orig_light_energies[l.name])
	if active:
		_flicker_timer = 1.2
		_flicker_on_timer = 0.0

func _cache_house_lights() -> void:
	_orig_light_energies.clear()
	var house: Node = get_tree().current_scene
	if house == null:
		return
	var lights_node: Node = house.get_node_or_null("Lights")
	if lights_node == null:
		return
	for child: Node in lights_node.get_children():
		if child is Light3D:
			var l: Light3D = child as Light3D
			_orig_light_energies[l.name] = l.light_energy
			if l.name == "LivingBulb" or (_flicker_light == null and l.name == "FoyerBulb"):
				_flicker_light = l

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

func _add_solid_box(node_name: String, pos: Vector3, sz: Vector3, mat: Material) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = node_name
	body.position = pos
	var col: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = sz
	col.shape = shape
	body.add_child(col)
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	body.add_child(mi)
	add_child(body)
	return body

func _make_mat(color: Color, roughness: float = 0.9, emission: Color = Color(0.0, 0.0, 0.0, 0.0), emission_energy: float = 0.0) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = emission_energy
	return mat
