class_name MobileFreezer
extends StaticBody3D

const MONOLOGUE_LINE: String = "\"Cielos... me parece haberlo visto antes...\""

@onready var lid_pivot: Node3D = $LidPivot

var _is_open: bool = false
var _discovered: bool = false
var _lid_tween: Tween = null

func _ready() -> void:
	add_to_group("interactable")
	add_to_group("mobile_freezer")

func force_open_lid_and_release_corpse() -> void:
	_is_open = true
	if _lid_tween != null and _lid_tween.is_valid():
		_lid_tween.kill()
	# Slow eerie lid tremble, crack open, then lift steadily
	_lid_tween = create_tween()
	_lid_tween.tween_property(lid_pivot, "rotation:x", deg_to_rad(-8.0), 0.25).set_trans(Tween.TRANS_SINE)
	_lid_tween.tween_property(lid_pivot, "rotation:x", deg_to_rad(-2.0), 0.18).set_trans(Tween.TRANS_SINE)
	_lid_tween.tween_property(lid_pivot, "rotation:x", deg_to_rad(-18.0), 0.45).set_trans(Tween.TRANS_SINE)
	_lid_tween.tween_property(lid_pivot, "rotation:x", deg_to_rad(-106.0), 1.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_spawn_cold_vapor()

func hide_freezer_corpse() -> void:
	for child: Node in get_children():
		if child is Node3D and (child.name.contains("Corpse") or child.name.contains("Victim")):
			(child as Node3D).visible = false

func get_prompt() -> String:
	return "[ESPACIO] Cerrar congelador móvil" if _is_open else "[ESPACIO] Abrir congelador móvil"

func interact(_player: Node3D) -> void:
	_is_open = not _is_open
	if _lid_tween != null and _lid_tween.is_valid():
		_lid_tween.kill()
	var target_rot_x: float = deg_to_rad(-102.0) if _is_open else 0.0
	_lid_tween = create_tween()
	_lid_tween.tween_property(lid_pivot, "rotation:x", target_rot_x, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	GameManager.emit_noise(global_position, 5.0, "patio_freezer")

	if _is_open and not _discovered:
		_discovered = true
		_spawn_cold_vapor()
		GameManager.play_monologue(MONOLOGUE_LINE, 6.5)
		GameManager.add_note(
			"patio_freezer_corpse",
			"El 4to Desaparecido (Patio)",
			"Dentro de un congelador móvil en el patio encontré el cuerpo del cuarto joven del cartel 'WANTED' del televisor. Los 4 desaparecidos están aquí..."
		)

func _spawn_cold_vapor() -> void:
	var grad: Gradient = Gradient.new()
	grad.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 0.28), Color(1.0, 1.0, 1.0, 0.0)])
	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.55, 0.55)
	quad.material = mat
	var vapor: CPUParticles3D = CPUParticles3D.new()
	vapor.mesh = quad
	vapor.amount = 10
	vapor.lifetime = 2.5
	vapor.one_shot = true
	vapor.explosiveness = 0.7
	vapor.direction = Vector3(0.0, 1.0, 0.2)
	vapor.spread = 35.0
	vapor.gravity = Vector3(0.0, -0.05, 0.0)
	vapor.initial_velocity_min = 0.12
	vapor.initial_velocity_max = 0.3
	vapor.scale_amount_min = 0.7
	vapor.scale_amount_max = 1.5
	vapor.position = Vector3(0.0, 0.75, 0.0)
	add_child(vapor)
	vapor.emitting = true
	get_tree().create_timer(4.0).timeout.connect(vapor.queue_free)