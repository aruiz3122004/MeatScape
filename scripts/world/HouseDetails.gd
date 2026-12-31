class_name HouseDetails
extends Node3D

const BOOKSHELF_SCENE: PackedScene = preload("res://scenes/world/props/Prop_Bookshelf.tscn")
const RUG_SCENE: PackedScene = preload("res://scenes/world/props/Prop_Rug.tscn")
const FRAME_SCENE: PackedScene = preload("res://scenes/world/props/Prop_PictureFrame.tscn")
const TOILET_SCENE: PackedScene = preload("res://scenes/world/props/Prop_BathroomToilet.tscn")
const CLUTTER_SCENE: PackedScene = preload("res://scenes/world/props/Prop_BasementClutter.tscn")
const PATIO_SCENE: PackedScene = preload("res://scenes/world/props/Prop_PatioProps.tscn")
const FIREPLACE_SCENE: PackedScene = preload("res://scenes/world/props/Prop_Fireplace.tscn")
const COT_SCENE: PackedScene = preload("res://scenes/world/props/Prop_PrisonCot.tscn")
const WORKBENCH_SCENE: PackedScene = preload("res://scenes/world/props/Prop_ButcherWorkbench.tscn")
const EVIDENCE_SCENE: PackedScene = preload("res://scenes/world/props/Prop_EvidenceBoard.tscn")
const DRESSER_SCENE: PackedScene = preload("res://scenes/world/props/Prop_BedroomDresser.tscn")
const SOFA_SCENE: PackedScene = preload("res://scenes/world/props/Prop_Sofa.tscn")
const CLOCK_SCENE: PackedScene = preload("res://scenes/world/props/Prop_WallClock.tscn")
const ROOM_DOOR_SCENE: PackedScene = preload("res://scenes/world/props/Prop_RoomDoor.tscn")
const MOBILE_FREEZER_SCENE: PackedScene = preload("res://scenes/world/props/Prop_MobileFreezer.tscn")
const PICKUP_SCENE: PackedScene = preload("res://scenes/world/props/Prop_KeyItemPickup.tscn")
const WARDROBE_SCENE: PackedScene = preload("res://scenes/world/props/Prop_Wardrobe.tscn")
const HIDING_SPOT_SCENE: PackedScene = preload("res://scenes/world/HidingSpot.tscn")
const INGAME_CINEMATICS_SCRIPT: GDScript = preload("res://scripts/systems/InGameCinematics.gd")
const RITUAL_ROOM_SCRIPT: GDScript = preload("res://scripts/world/RitualRoom.gd")

const PAPER_MAT: StandardMaterial3D = preload("res://assets/materials/mat_porcelain_dirty.tres")
const WOOD_MAT: StandardMaterial3D = preload("res://assets/materials/mat_wood_old.tres")
const METAL_MAT: StandardMaterial3D = preload("res://assets/materials/mat_metal_rusted.tres")
const WALLPAPER_MAT: Material = preload("res://assets/materials/mat_wallpaper_dirty.tres")
const CONCRETE_MAT: Material = preload("res://assets/materials/mat_concrete_raw.tres")

func _ready() -> void:
	_apply_render_polish_and_perf()
	# Architectural doorframes + interactive paneled wooden doors on ALL 7 doorways
	_spawn_doorway(Vector3(-2.5, 0.0, 5.0), 1.8, 2.4, true)
	_spawn_doorway(Vector3(-2.5, 0.0, -4.5), 1.8, 2.4, true)
	_spawn_doorway(Vector3(-5.5, 0.0, 0.5), 1.8, 2.4, false)
	_spawn_doorway(Vector3(11.15, 0.0, -3.5), 1.65, 2.4, true)
	_spawn_doorway(Vector3(-3.0, 3.6, 4.2), 1.6, 2.4, true)
	_spawn_doorway(Vector3(-3.0, 3.6, -4.0), 1.6, 2.4, true)
	_spawn_doorway(Vector3(2.5, 3.6, 5.2), 1.6, 2.4, true)
	# Threshold slab bridging the floor gap under the patio doorway (GroundCSG
	# slab ends at x=11.0, PatioFloor starts at x=11.3) cleanly without overlapping either floor.
	_spawn_threshold(Vector3(11.15, 0.0, -3.5), Vector3(0.30, 0.28, 1.66))

	# 5 Extra Live Wall Clocks (plus Living Room clock in scene = 6 live clocks)
	_spawn(CLOCK_SCENE, Vector3(-6.5, 2.35, -8.96), Vector3(0.0, 180.0, 0.0))
	_spawn(CLOCK_SCENE, Vector3(6.5, 2.35, 8.96), Vector3(0.0, 0.0, 0.0))
	_spawn(CLOCK_SCENE, Vector3(3.5, -1.05, -7.66), Vector3(0.0, 180.0, 0.0))
	_spawn(CLOCK_SCENE, Vector3(-8.2, 5.95, 8.96), Vector3(0.0, 0.0, 0.0))
	_spawn(CLOCK_SCENE, Vector3(3.0, 5.95, -8.96), Vector3(0.0, 180.0, 0.0))

	# Basement Cell & Hallway
	_spawn(COT_SCENE, Vector3(-8.8, -3.4, -5.8), Vector3(0.0, 0.0, 0.0))
	_spawn_crate(Vector3(-4.2, -3.4, -6.8), Vector3(0.95, 0.85, 0.95))
	_spawn_crate(Vector3(-4.2, -3.4, -5.6), Vector3(0.85, 0.72, 0.85))
	_spawn(CLUTTER_SCENE, Vector3(0.2, -3.4, -7.0), Vector3(0.0, 0.0, 0.0))
	_spawn(WORKBENCH_SCENE, Vector3(1.5, -3.4, 7.15), Vector3(0.0, 180.0, 0.0))
	_spawn_freezer(Vector3(4.5, -3.4, 6.95))
	_spawn_freezer(Vector3(7.2, -3.4, 6.95))
	_spawn_crate(Vector3(9.0, -3.4, -5.8), Vector3(1.1, 0.95, 1.1))

	# Living Room details + Fireplace + Antique Urn (source of black spirit)
	_spawn(RUG_SCENE, Vector3(-7.0, 0.014, 5.0), Vector3(0.0, 90.0, 0.0))
	_spawn_spirit_urn(Vector3(-7.6, 0.0, 7.6))
	var fireplace_inst: Node3D = FIREPLACE_SCENE.instantiate() as Node3D
	if fireplace_inst != null:
		fireplace_inst.name = "LivingRoomFireplace"
		fireplace_inst.position = Vector3(-6.8, 0.0, 8.65)
		add_child(fireplace_inst)
	var ritual_room: Node3D = RITUAL_ROOM_SCRIPT.new() as Node3D
	ritual_room.name = "RitualRoom"
	add_child(ritual_room)
	_spawn(BOOKSHELF_SCENE, Vector3(-9.5, 0.0, 0.85), Vector3(0.0, 0.0, 0.0))
	_spawn(FRAME_SCENE, Vector3(-10.98, 1.9, 2.8), Vector3(0.0, 90.0, 0.0))
	_spawn(FRAME_SCENE, Vector3(-10.98, 1.9, 7.2), Vector3(0.0, 90.0, 0.0))

	# Kitchen & Pantry + Prep Counter (clear of KitchenDoor swing arc at -2.5, -4.5)
	_spawn(BOOKSHELF_SCENE, Vector3(-10.6, 0.0, -2.2), Vector3(0.0, 90.0, 0.0))
	_spawn_counter_island(Vector3(-10.35, 0.0, -4.8), Vector3(0.92, 0.88, 2.2))
	_spawn(DRESSER_SCENE, Vector3(-4.2, 0.0, -8.45), Vector3(0.0, 0.0, 0.0))
	# Melee weapons: Knife in Kitchen; 3 hanging Machetes on back wall of Secret Cold Room
	_spawn_weapon_pickup("knife", Vector3(-10.22, 0.94, -4.45), Vector3(0.0, 32.0, 0.0))
	_spawn_secret_machete_rack()

	# Grand Foyer
	_spawn(RUG_SCENE, Vector3(0.0, 0.014, 6.2), Vector3(0.0, 0.0, 0.0))
	_spawn(DRESSER_SCENE, Vector3(2.4, 0.0, 8.45), Vector3(0.0, 180.0, 0.0))
	_spawn(FRAME_SCENE, Vector3(-2.35, 1.95, 2.2), Vector3(0.0, 90.0, 0.0))
	_spawn(FRAME_SCENE, Vector3(10.98, 1.95, 4.0), Vector3(0.0, -90.0, 0.0))

	# Ground Floor East South — Estudio del Jefe
	_spawn(RUG_SCENE, Vector3(6.8, 0.014, 5.6), Vector3(0.0, 0.0, 0.0))
	_spawn(BOOKSHELF_SCENE, Vector3(9.4, 0.0, 8.75), Vector3(0.0, 180.0, 0.0))
	_spawn(BOOKSHELF_SCENE, Vector3(4.2, 0.0, 8.75), Vector3(0.0, 180.0, 0.0))
	_spawn(SOFA_SCENE, Vector3(8.6, 0.0, 5.2), Vector3(0.0, 180.0, 0.0))
	_spawn_desk(Vector3(4.6, 0.0, 5.6), Vector3(0.0, 90.0, 0.0))

	# Ground Floor East North — Lavandería & Almacén (vent exit at 8.6,-9.15 kept clear!)
	_spawn_appliance(Vector3(4.2, 0.0, -8.35))
	_spawn_appliance(Vector3(5.3, 0.0, -8.35))
	_spawn(CLUTTER_SCENE, Vector3(2.8, 0.0, -6.5), Vector3(0.0, 90.0, 0.0))
	_spawn_crate(Vector3(9.6, 0.0, -7.2), Vector3(1.0, 0.9, 1.0))

	# Upper Gallery (AtticStairs at X=7.8 kept clear!)
	_spawn(RUG_SCENE, Vector3(1.2, 3.614, -5.8), Vector3(0.0, 90.0, 0.0))
	_spawn(BOOKSHELF_SCENE, Vector3(-2.6, 3.6, -7.8), Vector3(0.0, 90.0, 0.0))
	_spawn(BOOKSHELF_SCENE, Vector3(4.8, 3.6, -8.75), Vector3(0.0, 0.0, 0.0))
	_spawn(DRESSER_SCENE, Vector3(1.2, 3.6, -8.5), Vector3(0.0, 180.0, 0.0))
	_spawn(FRAME_SCENE, Vector3(10.98, 5.5, -4.0), Vector3(0.0, -90.0, 0.0))

	# Camera Room (Upper Floor)
	_spawn(RUG_SCENE, Vector3(-6.8, 3.614, 4.8), Vector3(0.0, 0.0, 0.0))
	_spawn(EVIDENCE_SCENE, Vector3(-5.2, 3.6, 8.75), Vector3(0.0, 0.0, 0.0))
	_spawn(COT_SCENE, Vector3(-9.6, 3.6, 4.8), Vector3(0.0, 90.0, 0.0))
	_spawn(BOOKSHELF_SCENE, Vector3(-6.5, 3.6, 1.38), Vector3(0.0, 0.0, 0.0))

	# Bedroom 2 (Upper Floor — vent entry at -6.5,-9.15 kept clear!)
	_spawn(RUG_SCENE, Vector3(-6.6, 3.614, -4.8), Vector3(0.0, 0.0, 0.0))
	_spawn(DRESSER_SCENE, Vector3(-6.2, 3.6, -1.55), Vector3(0.0, 0.0, 0.0))
	_spawn(BOOKSHELF_SCENE, Vector3(-10.5, 3.6, -7.6), Vector3(0.0, 90.0, 0.0))

	# Bathroom (rug lifted above BathFloorTile to avoid Z-fighting)
	_spawn(TOILET_SCENE, Vector3(7.4, 3.6, 8.55), Vector3(0.0, 180.0, 0.0))
	_spawn(RUG_SCENE, Vector3(6.8, 3.635, 5.2), Vector3(0.0, 0.0, 0.0))
	_spawn(BOOKSHELF_SCENE, Vector3(3.1, 3.6, 8.55), Vector3(0.0, 180.0, 0.0))

	# Attic clutter
	_spawn(RUG_SCENE, Vector3(-2.5, 7.214, 0.8), Vector3(0.0, 0.0, 0.0))
	_spawn(BOOKSHELF_SCENE, Vector3(-8.4, 7.2, -3.5), Vector3(0.0, 90.0, 0.0))
	_spawn(DRESSER_SCENE, Vector3(5.2, 7.2, -6.2), Vector3(0.0, 180.0, 0.0))
	_spawn(CLUTTER_SCENE, Vector3(-8.2, 7.2, 4.5), Vector3(0.0, 90.0, 0.0))
	_spawn_crate(Vector3(1.5, 7.2, 4.5), Vector3(1.2, 1.0, 1.2))
	_spawn_crate(Vector3(1.5, 8.2, 4.5), Vector3(0.85, 0.78, 0.85))
	_spawn_crate(Vector3(-2.5, 7.2, -4.8), Vector3(1.1, 0.9, 1.1))
	_spawn_attic_paintings()
	_spawn_attic_drose_note()

	# Patio doghouse, barrels, pallet & wheeled mobile freezer (4th WANTED victim)
	_spawn(PATIO_SCENE, Vector3(14.5, 0.0, 2.8), Vector3(0.0, 180.0, 0.0))
	_spawn(MOBILE_FREEZER_SCENE, Vector3(15.6, 0.0, -5.4), Vector3(0.0, 18.0, 0.0))

	# Collectible lore notes
	_spawn_lore_note(
		"dinner_invite",
		"Invitación a Cenar",
		"\"Ven a cenar esta noche a casa. Tengo un vino especial guardado para mi mejor empleado.\" — Ronald.",
		Vector3(-6.0, 0.85, -3.7),
		"[ESPACIO] Leer invitación a cenar"
	)
	_spawn_lore_note(
		"cctv_schedule",
		"Horarios de Vigilancia",
		"Todas las cámaras transmiten al monitor del 2do piso y al PC del ático. Si te enfoca una cámara más de 2 segundos, la familia entera revisará la casa.",
		Vector3(-8.7, 4.42, 7.2),
		"[ESPACIO] Leer nota de vigilancia"
	)
	call_deferred("_relocate_key_items")
	call_deferred("_replace_attic_crate_with_hollow_box")
	_spawn_extra_hiding_spots()
	var cinematics: Node3D = INGAME_CINEMATICS_SCRIPT.new() as Node3D
	cinematics.name = "InGameCinematics"
	add_child(cinematics)

func _apply_render_polish_and_perf() -> void:
	var house: Node = get_parent()
	if house == null:
		return
	# 1. Cinematic horror color grading & subtle bloom on WorldEnvironment
	var world_env: WorldEnvironment = house.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world_env != null and world_env.environment != null:
		var env: Environment = world_env.environment
		env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		env.tonemap_exposure = 1.08
		env.glow_enabled = true
		env.glow_intensity = 0.42
		env.glow_strength = 0.85
		env.glow_bloom = 0.14
		env.glow_hdr_threshold = 1.05
		env.adjustment_enabled = true
		env.adjustment_brightness = 0.98
		env.adjustment_contrast = 1.14
		env.adjustment_saturation = 0.84
	# 2. Disable shadows on all static lights under Lights (both OmniLight3D and SpotLight3D)
	#    and add distance fade; real-time shadows stay enabled on the player's Flashlight.
	var moon: DirectionalLight3D = house.get_node_or_null("MoonLight") as DirectionalLight3D
	if moon != null:
		moon.shadow_enabled = false
	var lights_node: Node = house.get_node_or_null("Lights")
	if lights_node != null:
		for child: Node in lights_node.get_children():
			if child is Light3D:
				var light: Light3D = child as Light3D
				light.shadow_enabled = false
				light.distance_fade_enabled = true
				light.distance_fade_begin = 18.0
				light.distance_fade_length = 4.0
	# 3. Assign matching materials to untextured CSG subtraction cutouts and sink coplanar floor tiles slightly to eliminate Z-fighting.
	var arch_node: Node = house.get_node_or_null("Architecture")
	if arch_node != null:
		for tile_path: String in ["GroundCSG/GroundKitchenTile", "BasementCSG/SecretFloorTile", "UpperCSG/BathFloorTile"]:
			var tile_node: CSGBox3D = arch_node.get_node_or_null(tile_path) as CSGBox3D
			if tile_node != null:
				tile_node.position.y -= 0.008
				tile_node.size.y += 0.016
		for csg_group: Node in arch_node.get_children():
			var in_basement: bool = (csg_group.name == "BasementCSG")
			_assign_csg_subtraction_materials(csg_group, in_basement)

func _assign_csg_subtraction_materials(node: Node, in_basement: bool) -> void:
	for child: Node in node.get_children():
		if child is CSGBox3D:
			var box: CSGBox3D = child as CSGBox3D
			if box.operation == CSGShape3D.OPERATION_SUBTRACTION and box.material == null:
				var cut_name: String = box.name
				if in_basement or cut_name.contains("Patio"):
					box.material = CONCRETE_MAT
				elif cut_name.contains("Stair") or cut_name.contains("BasementCut"):
					box.material = WOOD_MAT
				else:
					box.material = WALLPAPER_MAT
		if child.get_child_count() > 0:
			_assign_csg_subtraction_materials(child, in_basement)

func _spawn(scene: PackedScene, pos: Vector3, rot_deg: Vector3) -> void:
	var inst: Node3D = scene.instantiate() as Node3D
	if inst == null:
		return
	inst.position = pos
	inst.rotation_degrees = rot_deg
	add_child(inst)

func _spawn_weapon_pickup(kind: String, pos: Vector3, rot_deg: Vector3) -> void:
	var inst: KeyItemPickup = PICKUP_SCENE.instantiate() as KeyItemPickup
	if inst == null:
		return
	inst.item_kind = kind
	inst.position = pos
	inst.rotation_degrees = rot_deg
	add_child(inst)

func _spawn_secret_machete_rack() -> void:
	# Wooden rack mounted on the back (west) wall of the Secret Cold Room
	var rack_root: Node3D = Node3D.new()
	rack_root.name = "SecretMacheteRack"
	add_child(rack_root)

	var board: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(0.06, 0.16, 2.45)
	board.mesh = bm
	board.material_override = WOOD_MAT
	board.position = Vector3(-9.95, -1.75, 4.8)
	rack_root.add_child(board)

	var hook_zs: Array[float] = [3.9, 4.8, 5.7]
	for i: int in range(hook_zs.size()):
		var hz: float = hook_zs[i]
		# Rusty metal peg/hook sticking out along +X
		var peg: MeshInstance3D = MeshInstance3D.new()
		var pm: CylinderMesh = CylinderMesh.new()
		pm.top_radius = 0.014
		pm.bottom_radius = 0.014
		pm.height = 0.16
		peg.mesh = pm
		peg.material_override = METAL_MAT
		peg.position = Vector3(-9.88, -1.75, hz)
		peg.rotation_degrees = Vector3(0.0, 0.0, 90.0)
		rack_root.add_child(peg)

		var hook_tip: MeshInstance3D = MeshInstance3D.new()
		var hm: BoxMesh = BoxMesh.new()
		hm.size = Vector3(0.022, 0.07, 0.022)
		hook_tip.mesh = hm
		hook_tip.material_override = METAL_MAT
		hook_tip.position = Vector3(-9.81, -1.72, hz)
		rack_root.add_child(hook_tip)

		# Hanging machete pickup (blade pointing downward, facing +X into the room)
		var machete: KeyItemPickup = PICKUP_SCENE.instantiate() as KeyItemPickup
		if machete != null:
			machete.name = "Pickup_Machete_%d" % (i + 1)
			machete.item_kind = "machete"
			machete.position = Vector3(-9.84, -2.02, hz)
			machete.rotation_degrees = Vector3(90.0, 90.0, 0.0)
			add_child(machete)

func _spawn_doorway(pos: Vector3, width: float, height: float, along_z: bool) -> void:
	var root: Node3D = Node3D.new()
	root.position = pos
	var inset: float = 0.025
	var thickness: float = 0.12
	var depth: float = 0.36 if absf(pos.x) > 10.0 else 0.32
	var hw: float = width * 0.5
	var jamb_height: float = height - inset
	var lintel_width: float = width + (thickness - inset) * 2.0

	var frame_mat: StandardMaterial3D = WOOD_MAT.duplicate() as StandardMaterial3D
	frame_mat.albedo_color = Color(0.70, 0.66, 0.62, 1.0)

	var jamb_mesh: BoxMesh = BoxMesh.new()
	jamb_mesh.size = Vector3(depth, jamb_height, thickness) if along_z else Vector3(thickness, jamb_height, depth)
	var lintel_mesh: BoxMesh = BoxMesh.new()
	lintel_mesh.size = Vector3(depth, thickness, lintel_width) if along_z else Vector3(lintel_width, thickness, depth)

	for s: float in [-1.0, 1.0]:
		var jamb: MeshInstance3D = MeshInstance3D.new()
		jamb.mesh = jamb_mesh
		jamb.material_override = frame_mat
		jamb.position = Vector3(0.0, jamb_height * 0.5, s * (hw + thickness * 0.5 - inset)) if along_z else Vector3(s * (hw + thickness * 0.5 - inset), jamb_height * 0.5, 0.0)
		root.add_child(jamb)

	var lintel: MeshInstance3D = MeshInstance3D.new()
	lintel.mesh = lintel_mesh
	lintel.material_override = frame_mat
	lintel.position = Vector3(0.0, height + thickness * 0.5 - inset, 0.0)
	root.add_child(lintel)
	add_child(root)

	# Interactive solid paneled wooden door leaf inside the frame
	var door_inst: RoomDoor = ROOM_DOOR_SCENE.instantiate() as RoomDoor
	if door_inst != null:
		door_inst.door_width = width - inset * 2.0 - 0.015
		door_inst.door_height = height - inset - 0.01
		door_inst.position = pos
		door_inst.rotation_degrees.y = 90.0 if along_z else 0.0
		add_child(door_inst)

func _spawn_threshold(top_center: Vector3, sz: Vector3) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "PatioDoorThreshold"
	body.position = top_center + Vector3(0.0, -sz.y * 0.5, 0.0)
	var col: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = sz
	col.shape = box
	body.add_child(col)
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = CONCRETE_MAT
	body.add_child(mi)
	var trim: MeshInstance3D = MeshInstance3D.new()
	var tm: BoxMesh = BoxMesh.new()
	tm.size = Vector3(0.28, 0.014, 1.60)
	trim.mesh = tm
	trim.material_override = WOOD_MAT
	trim.position = Vector3(0.0, sz.y * 0.5 + 0.007, 0.0)
	body.add_child(trim)
	add_child(body)

func _spawn_crate(pos: Vector3, sz: Vector3) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.position = pos + Vector3(0.0, sz.y * 0.5, 0.0)
	var col: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = sz
	col.shape = box
	body.add_child(col)
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = WOOD_MAT
	body.add_child(mi)
	add_child(body)

func _spawn_freezer(pos: Vector3) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.position = pos + Vector3(0.0, 0.48, 0.0)
	var col: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(1.85, 0.96, 0.85)
	col.shape = box
	body.add_child(col)
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(1.85, 0.96, 0.85)
	mi.mesh = bm
	mi.material_override = PAPER_MAT
	body.add_child(mi)
	add_child(body)

func _spawn_appliance(pos: Vector3) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.position = pos + Vector3(0.0, 0.48, 0.0)
	var col: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(0.82, 0.96, 0.82)
	col.shape = box
	body.add_child(col)
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(0.82, 0.96, 0.82)
	mi.mesh = bm
	mi.material_override = PAPER_MAT
	body.add_child(mi)
	var drum: MeshInstance3D = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = 0.24
	cm.bottom_radius = 0.24
	cm.height = 0.05
	drum.mesh = cm
	drum.material_override = METAL_MAT
	drum.rotation_degrees.x = 90.0
	drum.position = Vector3(0.0, 0.0, 0.41)
	body.add_child(drum)
	add_child(body)

func _spawn_counter_island(pos: Vector3, sz: Vector3) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.position = pos + Vector3(0.0, sz.y * 0.5, 0.0)
	var col: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = sz
	col.shape = box
	body.add_child(col)
	var base: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = sz
	base.mesh = bm
	base.material_override = WOOD_MAT
	body.add_child(base)
	var top: MeshInstance3D = MeshInstance3D.new()
	var tm: BoxMesh = BoxMesh.new()
	tm.size = Vector3(sz.x + 0.1, 0.06, sz.z + 0.1)
	top.mesh = tm
	top.material_override = PAPER_MAT
	top.position = Vector3(0.0, sz.y * 0.5 + 0.03, 0.0)
	body.add_child(top)
	add_child(body)

func _spawn_desk(pos: Vector3, rot_deg: Vector3) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.position = pos + Vector3(0.0, 0.42, 0.0)
	body.rotation_degrees = rot_deg
	var col: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(1.8, 0.84, 0.9)
	col.shape = box
	body.add_child(col)
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(1.8, 0.08, 0.9)
	mi.mesh = bm
	mi.material_override = WOOD_MAT
	mi.position = Vector3(0.0, 0.38, 0.0)
	body.add_child(mi)
	for x_side: float in [-0.72, 0.72]:
		var ped: MeshInstance3D = MeshInstance3D.new()
		var pm: BoxMesh = BoxMesh.new()
		pm.size = Vector3(0.32, 0.76, 0.78)
		ped.mesh = pm
		ped.material_override = WOOD_MAT
		ped.position = Vector3(x_side, -0.04, 0.0)
		body.add_child(ped)
	add_child(body)

func _spawn_attic_paintings() -> void:
	# Painting 1: Caelum's crystal eye on the right wall (AtticEastWall interior face at x = 9.95)
	var p1: Node3D = Node3D.new()
	p1.name = "AtticPaintingCaelum"
	p1.position = Vector3(9.92, 8.85, 2.35)
	p1.rotation_degrees = Vector3(0.0, -90.0, 0.0)
	var frame1: MeshInstance3D = MeshInstance3D.new()
	var fm1: BoxMesh = BoxMesh.new()
	fm1.size = Vector3(1.68, 1.02, 0.06)
	frame1.mesh = fm1
	frame1.material_override = WOOD_MAT
	p1.add_child(frame1)
	var canvas1: MeshInstance3D = MeshInstance3D.new()
	var qm1: QuadMesh = QuadMesh.new()
	qm1.size = Vector2(1.52, 0.86)
	canvas1.mesh = qm1
	var mat1: StandardMaterial3D = StandardMaterial3D.new()
	var tex1: Texture2D = load("res://personajes/caelum_ojo_cristal.png") as Texture2D
	if tex1 != null:
		mat1.albedo_texture = tex1
	mat1.roughness = 0.72
	mat1.uv1_triplanar = false
	canvas1.material_override = mat1
	canvas1.position = Vector3(0.0, 0.0, 0.032)
	p1.add_child(canvas1)
	add_child(p1)

	# Painting 2: Pure black canvas beside it with Drose's glowing crimson eyes centered
	var p2: Node3D = Node3D.new()
	p2.name = "AtticPaintingDrose"
	p2.position = Vector3(9.92, 8.85, 4.25)
	p2.rotation_degrees = Vector3(0.0, -90.0, 0.0)
	var frame2: MeshInstance3D = MeshInstance3D.new()
	var fm2: BoxMesh = BoxMesh.new()
	fm2.size = Vector3(1.48, 1.02, 0.06)
	frame2.mesh = fm2
	frame2.material_override = WOOD_MAT
	p2.add_child(frame2)
	var canvas2: MeshInstance3D = MeshInstance3D.new()
	var bm2: BoxMesh = BoxMesh.new()
	bm2.size = Vector3(1.32, 0.86, 0.015)
	canvas2.mesh = bm2
	var black_mat: StandardMaterial3D = StandardMaterial3D.new()
	black_mat.albedo_color = Color(0.01, 0.01, 0.014, 1.0)
	black_mat.roughness = 0.96
	canvas2.material_override = black_mat
	canvas2.position = Vector3(0.0, 0.0, 0.028)
	p2.add_child(canvas2)

	var eye_mat: StandardMaterial3D = StandardMaterial3D.new()
	eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	eye_mat.albedo_color = Color(1.0, 0.07, 0.04, 1.0)
	eye_mat.emission_enabled = true
	eye_mat.emission = Color(1.0, 0.06, 0.04, 1.0)
	eye_mat.emission_energy_multiplier = 4.2

	var halo_mat: StandardMaterial3D = StandardMaterial3D.new()
	halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_mat.albedo_color = Color(0.85, 0.04, 0.02, 0.38)
	halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	for side: float in [-1.0, 1.0]:
		var halo: MeshInstance3D = MeshInstance3D.new()
		var hs: SphereMesh = SphereMesh.new()
		hs.radius = 0.085
		hs.height = 0.17
		halo.mesh = hs
		halo.material_override = halo_mat
		halo.position = Vector3(side * 0.16, 0.0, 0.036)
		halo.scale = Vector3(1.35, 0.82, 0.18)
		p2.add_child(halo)

		var eye: MeshInstance3D = MeshInstance3D.new()
		var es: SphereMesh = SphereMesh.new()
		es.radius = 0.052
		es.height = 0.104
		eye.mesh = es
		eye.material_override = eye_mat
		eye.position = Vector3(side * 0.16, 0.0, 0.038)
		eye.scale = Vector3(1.25, 0.72, 0.25)
		p2.add_child(eye)
	add_child(p2)

func _spawn_attic_drose_note() -> void:
	var note_node: Interactable = Interactable.new()
	note_node.name = "AtticDroseNote"
	note_node.position = Vector3(1.2, 7.206, 0.8)
	note_node.rotation_degrees = Vector3(0.0, -18.0, 0.0)
	note_node.interaction_type = "image_note"
	note_node.prompt_text = "[ESPACIO] Examinar nota de Drosé"
	note_node.note_id = "drose_receptionist_note"
	note_node.note_title = "Nota de Drosé"
	note_node.note_body = "Un boceto manchado de sangre encontrado en el piso del ático: una entidad negra de ojos rojos titulada 'DROSÉ'."
	note_node.image_path = "res://personajes/nota_recepcionista_drose.png"

	var col: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(0.55, 0.20, 0.65)
	col.shape = box
	note_node.add_child(col)

	var sheet: MeshInstance3D = MeshInstance3D.new()
	var qm: QuadMesh = QuadMesh.new()
	qm.orientation = PlaneMesh.FACE_Y
	qm.size = Vector2(0.42, 0.56)
	sheet.mesh = qm
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	var tex: Texture2D = load("res://personajes/nota_recepcionista_drose.png") as Texture2D
	if tex != null:
		mat.albedo_texture = tex
	mat.roughness = 0.85
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	sheet.material_override = mat
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	note_node.add_child(sheet)
	add_child(note_node)

func _spawn_lore_note(note_id: String, title: String, body: String, pos: Vector3, prompt: String) -> void:
	var body_node: Interactable = Interactable.new()
	body_node.position = pos
	body_node.interaction_type = "note"
	body_node.prompt_text = prompt
	body_node.note_id = note_id
	body_node.note_title = title
	body_node.note_body = body

	var col: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(0.6, 0.35, 0.6)
	col.shape = box
	body_node.add_child(col)

	var paper: CSGBox3D = CSGBox3D.new()
	paper.size = Vector3(0.28, 0.02, 0.36)
	paper.material = PAPER_MAT
	body_node.add_child(paper)

	add_child(body_node)

func _spawn_spirit_urn(pos: Vector3) -> void:
	var root: Node3D = Node3D.new()
	root.name = "LivingRoomUrn"
	root.position = pos
	var urn_mat: StandardMaterial3D = StandardMaterial3D.new()
	urn_mat.albedo_color = Color(0.12, 0.09, 0.14, 1.0)
	urn_mat.roughness = 0.42
	urn_mat.metallic = 0.25
	var rim_mat: StandardMaterial3D = StandardMaterial3D.new()
	rim_mat.albedo_color = Color(0.32, 0.24, 0.16, 1.0)
	rim_mat.metallic = 0.55
	rim_mat.roughness = 0.4
	var ped: MeshInstance3D = MeshInstance3D.new()
	var pm: BoxMesh = BoxMesh.new()
	pm.size = Vector3(0.46, 0.52, 0.46)
	ped.mesh = pm
	ped.material_override = WOOD_MAT
	ped.position = Vector3(0.0, 0.26, 0.0)
	root.add_child(ped)
	var body: MeshInstance3D = MeshInstance3D.new()
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = 0.19
	sm.height = 0.44
	body.mesh = sm
	body.material_override = urn_mat
	body.position = Vector3(0.0, 0.72, 0.0)
	root.add_child(body)
	var neck: MeshInstance3D = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = 0.11
	cm.bottom_radius = 0.08
	cm.height = 0.16
	neck.mesh = cm
	neck.material_override = rim_mat
	neck.position = Vector3(0.0, 0.96, 0.0)
	root.add_child(neck)
	add_child(root)

func _relocate_key_items() -> void:
	var house: Node = get_parent()
	if house == null:
		return
	# Llave Maestra is now held exclusively by the Father — remove world pickup
	var keys_node: Node3D = house.get_node_or_null("Items/Pickup_Keys") as Node3D
	if keys_node != null:
		keys_node.queue_free()
	# Fusible Eléctrico -> behind the doghouse in the Patio
	var fuse_node: Node3D = house.get_node_or_null("Items/Pickup_Fuse") as Node3D
	if fuse_node != null:
		fuse_node.global_position = Vector3(14.5, 0.0, 4.95)

func _replace_attic_crate_with_hollow_box() -> void:
	var house: Node = get_parent()
	if house == null:
		return
	var old_crate: Node = house.get_node_or_null("FurnitureProps/AtticCrate1")
	if old_crate is CSGShape3D:
		(old_crate as CSGShape3D).visible = false
		(old_crate as CSGShape3D).use_collision = false
	var combiner: CSGCombiner3D = CSGCombiner3D.new()
	combiner.name = "AtticHollowCrate"
	combiner.use_collision = true
	combiner.position = Vector3(3.5, 7.2, 4.5)
	var outer: CSGBox3D = CSGBox3D.new()
	outer.size = Vector3(1.4, 1.25, 1.4)
	outer.position = Vector3(0.0, 0.625, 0.0)
	outer.material = WOOD_MAT
	combiner.add_child(outer)
	var inner: CSGBox3D = CSGBox3D.new()
	inner.operation = CSGShape3D.OPERATION_SUBTRACTION
	inner.size = Vector3(1.24, 1.12, 1.24)
	inner.position = Vector3(0.0, 0.60, 0.0)
	inner.material = WOOD_MAT
	combiner.add_child(inner)
	var peek_slit: CSGBox3D = CSGBox3D.new()
	peek_slit.operation = CSGShape3D.OPERATION_SUBTRACTION
	peek_slit.size = Vector3(0.62, 0.16, 0.3)
	peek_slit.position = Vector3(0.20, 0.95, -0.68)
	peek_slit.material = WOOD_MAT
	combiner.add_child(peek_slit)
	add_child(combiner)

func _spawn_extra_hiding_spots() -> void:
	# Ensure every camera zone (CAM-01..CAM-09) has a wardrobe hiding spot
	var spots: Array[Dictionary] = [
		{ "name": "Armario de la Cocina", "pos": Vector3(-10.45, 0.0, -7.2), "rot_y": 90.0, "look_yaw": -90.0, "hide": Vector3(-0.62, 0.02, 0.0), "exit": Vector3(1.05, 0.05, 0.0) },
		{ "name": "Armario de la Sala", "pos": Vector3(-3.05, 0.0, 2.2), "rot_y": -90.0, "look_yaw": 90.0, "hide": Vector3(0.62, 0.02, 0.0), "exit": Vector3(-1.05, 0.05, 0.0) },
		{ "name": "Armario del Vestíbulo", "pos": Vector3(10.45, 0.0, 1.5), "rot_y": -90.0, "look_yaw": 90.0, "hide": Vector3(0.62, 0.02, 0.0), "exit": Vector3(-1.05, 0.05, 0.0) },
		{ "name": "Armario del Patio", "pos": Vector3(19.45, 0.0, 4.4), "rot_y": -90.0, "look_yaw": 90.0, "hide": Vector3(0.62, 0.02, 0.0), "exit": Vector3(-1.05, 0.05, 0.0) },
		{ "name": "Armario del Pasillo Alto", "pos": Vector3(10.45, 3.6, -7.2), "rot_y": -90.0, "look_yaw": 90.0, "hide": Vector3(0.62, 0.02, 0.0), "exit": Vector3(-1.05, 0.05, 0.0) },
	]
	for cfg: Dictionary in spots:
		var ward: Node3D = WARDROBE_SCENE.instantiate() as Node3D
		if ward != null:
			ward.position = cfg["pos"] as Vector3
			ward.rotation_degrees = Vector3(0.0, float(cfg["rot_y"]), 0.0)
			add_child(ward)
		var spot: Area3D = HIDING_SPOT_SCENE.instantiate() as Area3D
		if spot != null:
			spot.position = (cfg["pos"] as Vector3) + (cfg["hide"] as Vector3) * -0.5
			spot.set("spot_name", str(cfg["name"]))
			spot.set("hiding_type", "closet")
			spot.set("look_out_yaw_deg", float(cfg["look_yaw"]))
			spot.set("hide_eye_y", 1.38)
			spot.set("hide_offset", cfg["hide"] as Vector3)
			spot.set("exit_offset", cfg["exit"] as Vector3)
			add_child(spot)
