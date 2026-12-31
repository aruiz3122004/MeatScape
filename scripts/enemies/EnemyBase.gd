class_name EnemyBase
extends CharacterBody3D
## Base AI for the MeatScape family members.
## States: PATROL, INVESTIGATE, CHASE, CHECK_HIDING, INSISTENT_SEARCH.
## Perception: vision cone (FOV + line-of-sight raycast) and noise hearing via GameManager.noise_emitted.

enum State { PATROL, INVESTIGATE, CHASE, CHECK_HIDING, INSISTENT_SEARCH, MONITORING_CAMERAS }

const GRAVITY: float = 18.0
const WALK_ACCEL: float = 11.0
const ARRIVE_RADIUS: float = 0.6
const SPOT_CHECK_MEMORY_MS: int = 14000
const SHOUT_COOLDOWN: float = 10.0
const BARK_COOLDOWN: float = 6.5
const MAX_ACTIVE_HUNTERS: int = 2

# Authoritative per-role patrol routes — 1 family member per floor/zone at game start:
# - Madre: ONLY member in the Basement (y = -3.4), starts away from cell, checks cell & secret room.
# - Hijo: ONLY member in Ground Floor interior (y = 0.0, x <= 10.6): kitchen, dining, living, foyer, study.
# - Perro: ONLY in the Patio (y = 0.0, x >= 11.6), watches the entire patio, cannot enter house or basement.
# - Hija: ONLY member on Upper Floor & Attic (y = 3.6 & 7.2), never goes down to ground or basement.
# - Padre: Does NOT appear at game start; arrives after first kill and is the ONLY one who patrols the whole house.
const ROLE_ROUTES: Dictionary = {
	"father": [
		Vector3(4.2, 0.0, -6.0),
		Vector3(0.6, 0.0, -5.6),
		Vector3(1.9, 0.0, 1.6),
		Vector3(5.2, 0.0, 3.6),
		Vector3(-6.4, 0.0, 4.8),
		Vector3(-4.2, 0.0, -4.5),
		Vector3(-7.4, 0.0, -6.2),
		Vector3(4.6, -3.4, 4.0),
		Vector3(-6.2, -3.4, -2.0),
		Vector3(-6.2, -3.4, 4.8),
		Vector3(4.0, 3.6, -2.0),
		Vector3(-2.1, 3.6, 2.2),
		Vector3(0.6, 3.6, 5.8),
		Vector3(0.0, 7.2, 0.5),
	],
	"mother": [
		Vector3(8.2, -3.4, -4.5),
		Vector3(4.2, -3.4, -5.2),
		Vector3(4.6, -3.4, 4.0),
		Vector3(-1.4, -3.4, 1.8),
		Vector3(-6.2, -3.4, -2.0),
		Vector3(-1.4, -3.4, 4.4),
		Vector3(-6.2, -3.4, 4.8),
		Vector3(3.6, -3.4, 0.6),
	],
	"son": [
		Vector3(-4.2, 0.0, -4.5),
		Vector3(-7.4, 0.0, -6.2),
		Vector3(-6.8, 0.0, 4.6),
		Vector3(-1.6, 0.0, -4.4),
		Vector3(0.4, 0.0, 5.6),
		Vector3(4.8, 0.0, 5.2),
		Vector3(4.6, 0.0, -4.6),
		Vector3(8.6, 0.0, -4.6),
		Vector3(1.8, 0.0, -5.8),
	],
	"daughter": [
		Vector3(1.6, 3.6, 5.2),
		Vector3(6.6, 3.6, 5.6),
		Vector3(-5.8, 3.6, -5.2),
		Vector3(-4.2, 3.6, -2.4),
		Vector3(-6.2, 3.6, 4.8),
		Vector3(0.4, 3.6, 5.8),
		Vector3(4.2, 3.6, -3.4),
		Vector3(0.0, 7.2, 0.5),
	],
	"dog": [
		Vector3(15.2, 0.0, -1.6),
		Vector3(18.6, 0.0, 4.2),
		Vector3(13.2, 0.0, 4.8),
		Vector3(12.4, 0.0, -1.2),
		Vector3(13.2, 0.0, -7.2),
		Vector3(18.4, 0.0, -7.0),
		Vector3(18.2, 0.0, -1.6),
	],
	"drose": [
		Vector3(-5.8, 0.0, 5.4),
		Vector3(-4.2, 0.0, 8.2),
		Vector3(-5.1, 0.0, 11.2),
		Vector3(-6.4, 0.0, -4.2),
		Vector3(0.8, 0.0, 5.4),
		Vector3(5.2, 0.0, 3.8),
		Vector3(4.6, -3.4, 4.0),
		Vector3(-5.8, -3.4, -2.0),
		Vector3(1.6, 3.6, 5.2),
		Vector3(-5.8, 3.6, 4.8),
		Vector3(0.0, 7.2, 0.5),
	],
}

const RITUAL_DOOR_OUTSIDE: Vector3 = Vector3(-4.2, 0.0, 8.25)
const RITUAL_DOOR_INSIDE: Vector3 = Vector3(-4.2, 0.0, 9.70)

@export var display_name: String = "Padre"
@export_enum("father", "mother", "son", "daughter", "dog", "zombie", "drose") var enemy_role: String = "father"
@export var zombie_variant: int = 1
@export var patrol_points: PackedVector3Array = PackedVector3Array()
@export var patrol_speed: float = 1.15
@export var investigate_speed: float = 1.85
@export var chase_speed: float = 2.9
@export var search_speed: float = 2.05
@export var turn_speed_deg: float = 320.0
@export var view_distance: float = 13.0
@export var view_fov_deg: float = 96.0
@export var hearing_sensitivity: float = 1.0
@export var check_hiding_spots: bool = false
@export var proactive_spot_checks: bool = false
@export var catch_distance: float = 0.85
@export var awareness_fill_time: float = 0.4
@export var lose_sight_time: float = 4.0
@export var patrol_pause_time: float = 1.6
@export var spot_check_duration: float = 1.5
@export var investigate_look_time: float = 2.4
@export var bark_noise_radius: float = 22.0
@export var is_basement_inspector: bool = false
@export var inspect_interval_game_minutes: float = 30.0
@export var first_inspection_delay_game_minutes: float = 45.0
@export var inspect_point: Vector3 = Vector3(-6.0, -3.4, -1.4)
@export var inspect_radius: float = 11.5
@export var zone_radius: float = 0.0
@export var footstep_volume_db: float = -4.0
@export var max_hp: int = 3
@export var min_patrol_y: float = -10.0
@export var max_patrol_y: float = 20.0
@export var min_patrol_x: float = -100.0
@export var max_patrol_x: float = 100.0

@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var visual: Node3D = $Visual
@onready var vision_cone: MeshInstance3D = $VisionCone

var state: State = State.PATROL

var _nav_ready: bool = false
var _game_active: bool = true
var _caught_player: bool = false
var _player: Node3D = null
var _player_visible: bool = false
var _awareness: float = 0.0
var _time_since_seen: float = 999.0
var _last_known_pos: Vector3 = Vector3.ZERO
var _repath_timer: float = 0.0
var _nav_wait: float = 0.0

var _patrol_index: int = 0
var _patrol_waiting: bool = false
var _patrol_wait_timer: float = 0.0
var _scan_timer: float = 0.0
var _scan_base_yaw: float = 0.0
var _spot_cooldown: float = 0.0

var _investigate_pos: Vector3 = Vector3.ZERO
var _investigate_arrived: bool = false
var _investigate_look_timer: float = 0.0
var _investigate_timeout: float = 0.0

var _current_spot: HidingSpot = null
var _spot_arrived: bool = false
var _spot_check_timer: float = 0.0
var _spot_return_state: State = State.PATROL
var _checked_spots: Dictionary = {}

var _search_target_point: Vector3 = Vector3.ZERO
var _search_have_target: bool = false
var _search_look_timer: float = 0.0
var _search_cycle_index: int = 0
var _search_noise_override: Vector3 = Vector3.ZERO
var _search_noise_override_active: bool = false
var _search_pending_spot: HidingSpot = null

var _inspection_countdown: float = -1.0
var _pending_inspection: bool = false
var _inspection_active: bool = false
var _inspection_arrived: bool = false
var _inspect_timer: float = 0.0
var _inspect_scan_timer: float = 0.0
var _inspect_base_yaw: float = 0.0

var _last_shout_ms: int = -100000
var _last_bark_ms: int = -100000
var _anim_time: float = 0.0
var _cone_material: StandardMaterial3D = null
var _body_height: float = 1.75
var _zone_center: Vector3 = Vector3.ZERO
var _zone_radius: float = 9.0
var _footstep_player: AudioStreamPlayer3D = null
var _footstep_timer: float = 0.0
static var _step_cache: Dictionary = {}

var _step_streams: Array[AudioStreamWAV] = []
var _flinch_timer: float = 0.0
var _flinch_cooldown: float = 0.0
var _spot_react_timer: float = 0.0

# Combat, health, death, delayed Padre spawn & family cohesion
var hp: int = 3
var _is_dead: bool = false
var _is_spawned: bool = true
var _pending_spawn_timer: float = -1.0
var _hit_anim_timer: float = 0.0
var _hit_flash_timer: float = 0.0
var _hit_knockback_vel: Vector3 = Vector3.ZERO
var _hit_knockback_timer: float = 0.0
var _hurt_player: AudioStreamPlayer3D = null
var _hurt_stream: AudioStreamWAV = null
var _death_tween: Tween = null
var _eye_meshes: Array[MeshInstance3D] = []
var _drose_detach_parts: Array[MeshInstance3D] = []
var _drose_body_mat: StandardMaterial3D = null
var _drose_limb_mat: StandardMaterial3D = null
var _drose_head_mat: StandardMaterial3D = null
var _drose_tendril_mat: StandardMaterial3D = null
var _drose_eye_mat: StandardMaterial3D = null
var _drose_crack_mat: StandardMaterial3D = null
var _drose_hips: Node3D = null
var _drose_spine: Node3D = null
var _drose_neck: Node3D = null
var _drose_head: Node3D = null
var _drose_jaw: MeshInstance3D = null
var _drose_leg_l: Node3D = null
var _drose_leg_r: Node3D = null
var _drose_knee_l: Node3D = null
var _drose_knee_r: Node3D = null
var _drose_arm_l: Node3D = null
var _drose_arm_r: Node3D = null
var _drose_elbow_l: Node3D = null
var _drose_elbow_r: Node3D = null
var _drose_tendrils: Array[MeshInstance3D] = []
var _drose_wisps: Array[Node3D] = []
var _drose_crack_meshes: Array[MeshInstance3D] = []
var _drose_smoke_particles: CPUParticles3D = null
var _drose_ember_particles: CPUParticles3D = null
var _drose_anim_tween: Tween = null
var _drose_cinematic_override: bool = false
var _drose_pending_enraged: bool = false
var _drose_weakened_flicker: bool = false
var _cohesion_timer: float = 0.0
var _cohesion_target: Vector3 = Vector3.ZERO
var _cohesion_active: bool = false
var _door_check_timer: float = 0.0
var _door_wait_timer: float = 0.0
var _vision_check_timer: float = 0.0
var _secret_wall_node: Node = null

# Father post-arrival basement sweep -> camera monitoring state
var _father_sweep_points: Array[Vector3] = [
	Vector3(4.6, -3.4, 4.0),
	Vector3(-1.8, -3.4, 4.5),
	Vector3(-5.8, -3.4, 4.8)
]
var _father_sweep_index: int = -1
var _father_sweep_wait: float = 0.0
var _father_has_done_sweep: bool = false

# Father CCTV monitoring state
var _cam_monitor_list: Array[SecurityCamera] = []
var _cam_monitor_index: int = 0
var _cam_monitor_timer: float = 0.0
var _cam_spot_timer: float = 0.0
var _cam_monitor_active: bool = false
var _father_phase: int = 0
const FATHER_CAM_POS: Vector3 = Vector3(-7.6, 3.6, 6.2)
const FATHER_CAM_LOOK: Vector3 = Vector3(-8.2, 3.6, 7.2)
const FATHER_CAM_CYCLE_SEC: float = 5.5
const FATHER_RESPAWN_POINTS: Array[Vector3] = [
	Vector3(4.2, 0.0, -6.0),
	Vector3(-4.2, 0.0, -4.5),
	Vector3(-6.4, 0.0, 4.8),
	Vector3(5.2, 0.0, 3.6),
	Vector3(4.6, -3.4, 4.0),
	Vector3(4.0, 3.6, -2.0),
	Vector3(0.6, 3.6, 5.8),
	Vector3(0.0, 7.2, 0.5),
]
const MASTER_KEY_PICKUP_SCENE: PackedScene = preload("res://scenes/world/props/Prop_KeyItemPickup.tscn")

func _ready() -> void:
	add_to_group("enemies")
	safe_margin = 0.02
	collision_mask = 1
	hp = max_hp
	_apply_role_behavior_rules()
	_compute_zone_perimeter()
	_apply_role_dimensions()
	_build_visual()
	_setup_vision_cone()
	_setup_footstep_audio()
	_apply_collision_shape()
	if is_basement_inspector:
		_inspection_countdown = first_inspection_delay_game_minutes
	GameManager.noise_emitted.connect(_on_noise_emitted)
	GameManager.alert_level_changed.connect(_on_alert_level_changed)
	GameManager.state_changed.connect(_on_game_state_changed)
	GameManager.enemy_killed.connect(_on_family_member_killed)
	if enemy_role == "father":
		GameManager.secret_room_opened.connect(_on_secret_room_opened)

	if enemy_role == "father":
		# Padre does NOT appear at the start of the game; arrives via front door cinematic after first kill
		_is_spawned = false
		visible = false
		if collision_shape != null:
			collision_shape.set_deferred("disabled", true)
	else:
		# Place each member cleanly on their assigned floor/zone at game start
		if patrol_points.size() > 0:
			if enemy_role != "zombie" and not _is_within_zone(global_position, 0.0):
				global_position = patrol_points[0]
			_patrol_index = 0
			_set_nav_target(patrol_points[0])
		else:
			_investigate_pos = global_position
	_update_cone_style()

func _apply_role_behavior_rules() -> void:
	# Always enforce authoritative role routes and floor boundaries
	if enemy_role != "zombie":
		var role_route: PackedVector3Array = _default_route_for_role(enemy_role)
		if not role_route.is_empty():
			patrol_points = role_route
	proactive_spot_checks = false
	match enemy_role:
		"daughter":
			# ONLY member on Upper Floor & Attic
			min_patrol_y = 3.0
			max_patrol_y = 9.0
			min_patrol_x = -100.0
			max_patrol_x = 100.0
			zone_radius = 22.0
		"son":
			# ONLY member on Ground Floor interior (kitchen, living, foyer, study)
			min_patrol_y = -0.35
			max_patrol_y = 2.0
			min_patrol_x = -11.0
			max_patrol_x = 10.6
			zone_radius = 22.0
		"mother":
			# ONLY member in the Basement (besides Padre later)
			min_patrol_y = -4.2
			max_patrol_y = -1.5
			min_patrol_x = -10.5
			max_patrol_x = 10.5
			zone_radius = 22.0
		"dog":
			# Strictly confined to the Patio (cannot enter house or basement)
			min_patrol_y = -0.35
			max_patrol_y = 1.6
			min_patrol_x = 11.6
			max_patrol_x = 19.8
			zone_radius = 10.5
		"father":
			# Boss with 9 lives (3 phases x 3 hits); drops the Master Key on death
			max_hp = 9
			hp = 9
			_father_phase = 0
			_apply_father_phase_stats()
			min_patrol_y = -10.0
			max_patrol_y = 20.0
			min_patrol_x = -100.0
			max_patrol_x = 100.0
			zone_radius = 40.0
			is_basement_inspector = false
		"zombie":
			# Revived missing victims: roam entire house hunting the player
			max_hp = 3
			hp = 3
			patrol_speed = 1.3
			investigate_speed = 2.0
			chase_speed = 3.1
			view_distance = 13.5
			min_patrol_y = -10.0
			max_patrol_y = 20.0
			min_patrol_x = -100.0
			max_patrol_x = 100.0
			zone_radius = 40.0
			is_basement_inspector = false
		"drose":
			# Immortal shadow entity hunting the player everywhere including the Ritual Room
			display_name = "Drosé"
			max_hp = 9999
			hp = 9999
			patrol_speed = 1.65
			investigate_speed = 2.35
			chase_speed = 3.32
			search_speed = 2.45
			view_distance = 15.5
			hearing_sensitivity = 1.45
			min_patrol_y = -10.0
			max_patrol_y = 20.0
			min_patrol_x = -100.0
			max_patrol_x = 100.0
			zone_radius = 45.0
			is_basement_inspector = false
			check_hiding_spots = true

# ---------------------------------------------------------------------------
# Navigation helpers
# ---------------------------------------------------------------------------

func _check_nav_ready() -> void:
	var map_rid: RID = nav_agent.get_navigation_map()
	if not map_rid.is_valid():
		return
	if NavigationServer3D.map_get_iteration_id(map_rid) > 0:
		_nav_ready = true
		var start_target: Vector3 = _target_position()
		_set_nav_target(start_target)

func _is_in_ritual_room(pos: Vector3) -> bool:
	return pos.z > 8.92 and pos.x > -8.2 and pos.x < -2.1 and pos.y > -0.8 and pos.y < 2.6

func _set_nav_target(pos: Vector3) -> void:
	var safe_pos: Vector3 = _clamp_to_zone(pos)
	if enemy_role == "drose" and _is_in_ritual_room(safe_pos) and not _is_in_ritual_room(global_position):
		safe_pos = RITUAL_DOOR_OUTSIDE
	if nav_agent.target_position.distance_to(safe_pos) > 0.05:
		nav_agent.target_position = safe_pos
		_nav_wait = 0.25

func _nav_arrived(target: Vector3, radius: float) -> bool:
	if _reached_point(target, radius):
		return true
	# Guard against transient "finished" while the new path query is pending.
	return _nav_wait <= 0.0 and nav_agent.is_navigation_finished()

func _target_position() -> Vector3:
	match state:
		State.CHASE:
			return _last_known_pos
		State.INVESTIGATE:
			return _investigate_pos
		State.CHECK_HIDING:
			if _current_spot != null:
				return _spot_approach_point(_current_spot)
		State.INSISTENT_SEARCH:
			return _search_target_point if _search_have_target else global_position
	if patrol_points.size() > 0:
		return patrol_points[_patrol_index]
	return global_position

func _move_along_path(delta: float, speed: float) -> void:
	var desired_dir: Vector3 = Vector3.ZERO
	var used_ritual_steer: bool = false
	if enemy_role == "drose" and GameManager.ritual_passage_unlocked:
		var raw_tgt: Vector3 = _target_position()
		var self_in: bool = _is_in_ritual_room(global_position)
		var tgt_in: bool = _is_in_ritual_room(raw_tgt)
		if self_in and tgt_in:
			var d_in: Vector3 = raw_tgt - global_position
			d_in.y = 0.0
			if d_in.length() > 0.08:
				desired_dir = d_in.normalized()
			used_ritual_steer = true
		elif self_in and not tgt_in:
			var d_out: Vector3 = RITUAL_DOOR_OUTSIDE - global_position
			d_out.y = 0.0
			if d_out.length() > 0.08:
				desired_dir = d_out.normalized()
			used_ritual_steer = true
			if global_position.z <= 8.55:
				_set_nav_target(raw_tgt)
		elif not self_in and tgt_in and absf(global_position.y) < 0.75 and _flat_dist(global_position, RITUAL_DOOR_OUTSIDE) < 1.25:
			var d_enter: Vector3 = RITUAL_DOOR_INSIDE - global_position
			d_enter.y = 0.0
			if d_enter.length() > 0.08:
				desired_dir = d_enter.normalized()
			used_ritual_steer = true
	if not used_ritual_steer and not nav_agent.is_navigation_finished():
		var next_pos: Vector3 = nav_agent.get_next_path_position()
		# Hard guard: never step onto a stair/floor or area outside this role's allowed bounds
		if next_pos.y < min_patrol_y or next_pos.y > max_patrol_y or next_pos.x < min_patrol_x - 0.35 or next_pos.x > max_patrol_x + 0.35:
			_cohesion_active = false
			if state != State.PATROL:
				_enter_patrol()
			else:
				_advance_patrol_point()
			_idle_move(delta)
			return
		var to_next: Vector3 = next_pos - global_position
		to_next.y = 0.0
		if to_next.length() > 0.08:
			desired_dir = to_next.normalized()
		elif absf(next_pos.y - global_position.y) > 0.12:
			# Waypoint sits almost straight above/below us (stair or ramp seam).
			# Aim at the following path point so we keep climbing instead of stalling.
			var path: PackedVector3Array = nav_agent.get_current_navigation_path()
			var look_index: int = clampi(nav_agent.get_current_navigation_path_index() + 1, 0, maxi(0, path.size() - 1))
			var look_pos: Vector3 = path[look_index] if path.size() > 0 else _target_position()
			var look_dir: Vector3 = look_pos - global_position
			look_dir.y = 0.0
			if look_dir.length() > 0.08:
				desired_dir = look_dir.normalized()
			else:
				var target_dir: Vector3 = _target_position() - global_position
				target_dir.y = 0.0
				if target_dir.length() > 0.08:
					desired_dir = target_dir.normalized()
	# Move at full speed while there is a heading. Accelerating from rest gets the
	# capsule stuck on stair-ramp seams and door edges where move_and_slide zeroes
	# velocity every physics frame.
	if desired_dir.length_squared() > 0.0001:
		velocity.x = desired_dir.x * speed
		velocity.z = desired_dir.z * speed
		# Waist/knee-height raycast detects kitchen tables (0.78m), chairs (0.45m), counters (0.88m), walls, and doors
		var chest_from: Vector3 = global_position + Vector3(0.0, 0.55, 0.0)
		var step_dist: float = maxf(0.45, speed * delta * 2.5)
		var wall_q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(chest_from, chest_from + desired_dir * step_dist, 1)
		wall_q.collide_with_areas = false
		wall_q.collide_with_bodies = true
		wall_q.exclude = [get_rid()]
		var wall_hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(wall_q)
		if not wall_hit.is_empty():
			var hit_col: Object = wall_hit.get("collider")
			if hit_col is Node and (hit_col as Node).has_method("force_open"):
				var hit_node: Node = hit_col as Node
				if hit_node.has_method("is_open_state") and not bool(hit_node.call("is_open_state")):
					if str(hit_node.get("interaction_type")) == "secret_wall":
						# AI cannot bypass the closed secret room shelf — turn back instead of stalling
						velocity.x = 0.0
						velocity.z = 0.0
						_apply_gravity(delta)
						move_and_slide()
						if enemy_role == "father" and _father_sweep_index >= 0:
							_father_sweep_wait = 0.1
						elif state == State.PATROL:
							_advance_patrol_point()
						else:
							_enter_patrol()
						return
					hit_node.call("force_open")
					_door_wait_timer = 0.42
					velocity.x = 0.0
					velocity.z = 0.0
					_apply_gravity(delta)
					move_and_slide()
					return
			else:
				var hit_normal: Vector3 = wall_hit.get("normal", Vector3.ZERO)
				hit_normal.y = 0.0
				if hit_normal.length_squared() > 0.001:
					var slide_dir: Vector3 = desired_dir.slide(hit_normal.normalized())
					slide_dir.y = 0.0
					if slide_dir.length_squared() > 0.02:
						velocity.x = slide_dir.normalized().x * speed * 0.7
						velocity.z = slide_dir.normalized().z * speed * 0.7
					else:
						velocity.x = 0.0
						velocity.z = 0.0
	else:
		velocity.x = move_toward(velocity.x, 0.0, WALK_ACCEL * 2.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, WALK_ACCEL * 2.0 * delta)
	if desired_dir.length_squared() > 0.01:
		var target_yaw: float = atan2(-desired_dir.x, -desired_dir.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, clampf(turn_speed_deg * delta * PI / 180.0, 0.0, 1.0))
		_door_check_timer -= delta
		if _door_check_timer <= 0.0:
			_door_check_timer = 0.22
			_open_doors_ahead(desired_dir)
	_apply_gravity(delta)
	move_and_slide()
	_try_open_blocking_door()
	# Hard safety clamp: if physics ever slid this enemy into a forbidden floor/zone,
	# pull them back to their nearest valid patrol waypoint immediately.
	if global_position.y < min_patrol_y - 0.2 or global_position.y > max_patrol_y + 0.2 or global_position.x < min_patrol_x - 0.5 or global_position.x > max_patrol_x + 0.5:
		_return_to_nearest_valid_patrol()

func _return_to_nearest_valid_patrol() -> void:
	if patrol_points.is_empty():
		return
	var best_idx: int = 0
	var best_d: float = 99999.0
	for i: int in range(patrol_points.size()):
		var d: float = global_position.distance_to(patrol_points[i])
		if d < best_d:
			best_d = d
			best_idx = i
	global_position = patrol_points[best_idx]
	velocity = Vector3.ZERO
	_patrol_index = best_idx
	_cohesion_active = false
	_enter_patrol()

func _open_doors_ahead(dir: Vector3) -> void:
	# Proactively push doors open before the capsule reaches them. Relying only
	# on slide collisions misses closed room doors and stalls navigation.
	if dir.length_squared() < 0.0001:
		return
	for node: Node in get_tree().get_nodes_in_group("interactable"):
		if not (node is Node3D):
			continue
		var door: Node3D = node as Node3D
		var to_door: Vector3 = door.global_position - global_position
		if absf(to_door.y) > 1.8:
			continue
		var flat: Vector3 = Vector3(to_door.x, 0.0, to_door.z)
		var dist: float = flat.length()
		if dist > 2.1 or dist < 0.001:
			continue
		if flat.normalized().dot(dir) < 0.1:
			continue
		if door.has_method("force_open") and door.has_method("is_open_state"):
			if not bool(door.call("is_open_state")):
				door.call("force_open")
				_door_wait_timer = 0.42
				return

func _idle_move(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, WALK_ACCEL * 2.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, WALK_ACCEL * 2.0 * delta)
	_apply_gravity(delta)
	move_and_slide()

func _apply_gravity(delta: float) -> void:
	if is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= GRAVITY * delta

func _try_open_blocking_door() -> void:
	var count: int = get_slide_collision_count()
	for i: int in range(count):
		var col: KinematicCollision3D = get_slide_collision(i)
		if col == null:
			continue
		var collider: Object = col.get_collider()
		if collider is Node and (collider as Node).has_method("force_open"):
			var body: Node = collider as Node
			if body.has_method("is_open_state") and not bool(body.call("is_open_state")):
				body.call("force_open")

func _face_point(pos: Vector3, delta: float) -> void:
	var look_dir: Vector3 = pos - global_position
	look_dir.y = 0.0
	if look_dir.length() < 0.05:
		return
	var target_yaw: float = atan2(-look_dir.x, -look_dir.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, clampf(turn_speed_deg * delta * PI / 180.0, 0.0, 1.0))

func _face_point_instant(pos: Vector3) -> void:
	var look_dir: Vector3 = pos - global_position
	look_dir.y = 0.0
	if look_dir.length() < 0.05:
		return
	rotation.y = atan2(-look_dir.x, -look_dir.z)

func _scan_look(delta: float) -> void:
	_scan_timer += delta
	rotation.y = _scan_base_yaw + sin(_scan_timer * 1.6) * deg_to_rad(42.0)

func _flat_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

func _reached_point(pos: Vector3, radius: float) -> bool:
	return global_position.distance_to(pos) <= radius

# ---------------------------------------------------------------------------
# Main loop
# ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	if not _game_active or _caught_player or _is_dead:
		return
	if not _is_spawned:
		if _pending_spawn_timer > 0.0:
			_pending_spawn_timer -= delta
			if _pending_spawn_timer <= 0.0:
				_pending_spawn_timer = -1.0
				_spawn_father_into_house()
		return
	if is_basement_inspector and not _inspection_active and not _pending_inspection:
		_inspection_countdown -= delta * GameManager.game_minutes_per_real_second
		if _inspection_countdown <= 0.0:
			_inspection_countdown += maxf(1.0, inspect_interval_game_minutes)
			_pending_inspection = true

func _physics_process(delta: float) -> void:
	if not _game_active or _caught_player or _is_dead or not _is_spawned or GameManager.current_state == GameManager.GameState.CUTSCENE:
		velocity = Vector3.ZERO
		return
	if _spot_cooldown > 0.0:
		_spot_cooldown = maxf(0.0, _spot_cooldown - delta)
	if _nav_wait > 0.0:
		_nav_wait = maxf(0.0, _nav_wait - delta)
	if _repath_timer > 0.0:
		_repath_timer = maxf(0.0, _repath_timer - delta)
	if _door_wait_timer > 0.0:
		_door_wait_timer = maxf(0.0, _door_wait_timer - delta)
		_idle_move(delta)
		return
	if _flinch_cooldown > 0.0:
		_flinch_cooldown = maxf(0.0, _flinch_cooldown - delta)
	if _hit_flash_timer > 0.0:
		_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)
		if _hit_flash_timer <= 0.0:
			_set_hit_flash(false)
	if _drose_cinematic_override:
		velocity = Vector3.ZERO
		return
	if _hit_knockback_timer > 0.0:
		_hit_knockback_timer = maxf(0.0, _hit_knockback_timer - delta)
		velocity.x = _hit_knockback_vel.x
		velocity.z = _hit_knockback_vel.z
		_hit_knockback_vel = _hit_knockback_vel.lerp(Vector3.ZERO, 1.0 - exp(-12.0 * delta))
		_apply_gravity(delta)
		move_and_slide()
		if _hit_anim_timer > 0.0:
			_hit_anim_timer = maxf(0.0, _hit_anim_timer - delta)
			if visual != null and enemy_role != "drose":
				visual.rotation.x = deg_to_rad(-22.0) * clampf(_hit_knockback_timer / 0.22, 0.0, 1.0)
		return
	if _hit_anim_timer > 0.0:
		_hit_anim_timer = maxf(0.0, _hit_anim_timer - delta)
		if visual != null and enemy_role != "drose":
			var max_t: float = 2.0
			var ratio: float = clampf(_hit_anim_timer / max_t, 0.0, 1.0)
			var tremble: float = sin(_hit_anim_timer * 14.0) * 0.12 * ratio
			visual.rotation.x = 0.34 * ratio + tremble
			visual.rotation.z = cos(_hit_anim_timer * 9.0) * 0.24 * ratio
			visual.position.y = -0.06 * ratio
		elif enemy_role == "drose":
			_update_drose_stun_recovery(delta)
		_idle_move(delta)
		if _hit_anim_timer <= 0.0:
			if visual != null:
				visual.rotation = Vector3.ZERO
				visual.position.y = 0.0
			if _drose_pending_enraged:
				_drose_pending_enraged = false
				GameManager.drose_enraged_chase = true
				GameManager.house_shake_intensity = 1.0
				GameManager.drose_enraged_changed.emit(true)
				chase_speed = 3.25
				var p: Node3D = get_tree().get_first_node_in_group("player") as Node3D
				if p != null:
					_last_known_pos = p.global_position
				_awareness = 1.0
				_time_since_seen = 0.0
				_enter_chase(true)
		return
	if _drose_weakened_flicker and enemy_role == "drose":
		_update_drose_weakened_fx(delta)
	if _flinch_timer > 0.0:
		_flinch_timer = maxf(0.0, _flinch_timer - delta)
		if visual != null:
			visual.rotation.x = sin(_flinch_timer * 22.0) * 0.14
			visual.rotation.z = cos(_flinch_timer * 18.0) * 0.10
		_idle_move(delta)
		return
	if not _nav_ready:
		_check_nav_ready()
		if not _nav_ready:
			return
	_update_perception(delta)
	if _caught_player or not _game_active or _is_dead:
		return
	match state:
		State.PATROL:
			_update_patrol(delta)
		State.INVESTIGATE:
			_update_investigate(delta)
		State.CHASE:
			_update_chase(delta)
		State.CHECK_HIDING:
			_update_check_hiding(delta)
		State.INSISTENT_SEARCH:
			_update_insistent_search(delta)
		State.MONITORING_CAMERAS:
			_update_monitoring_cameras(delta)
	_update_visual_animation(delta)
	_update_footstep_audio(delta)

# ---------------------------------------------------------------------------
# Perception
# ---------------------------------------------------------------------------

func _update_perception(delta: float) -> void:
	var player: Node3D = get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	_player = player
	_vision_check_timer -= delta
	var sees_player: bool = _player_visible
	if _vision_check_timer <= 0.0:
		_vision_check_timer = 0.1
		sees_player = _can_see_player(player)
		_player_visible = sees_player
	if sees_player:
		_last_known_pos = player.global_position
		_time_since_seen = 0.0
		# React if the player shines the flashlight straight into the enemy's face
		if _flinch_cooldown <= 0.0 and _is_flashlight_in_face(player):
			_flinch_cooldown = 7.5
			_flinch_timer = 0.72
			_awareness = 1.0
			_enter_chase()
			return
		if state == State.CHASE:
			_awareness = 1.0
			return
		# Brief startled stare when spotting the player from afar
		var dist: float = global_position.distance_to(player.global_position)
		if dist > 6.5 and _awareness < 0.25 and _spot_react_timer <= 0.0:
			_spot_react_timer = 0.65
			_face_point_instant(player.global_position)
			if visual != null:
				visual.rotation.z = deg_to_rad(6.0)
		if _spot_react_timer > 0.0:
			_spot_react_timer = maxf(0.0, _spot_react_timer - delta)
		_awareness = minf(1.0, _awareness + delta / maxf(0.08, awareness_fill_time))
		if _awareness >= 1.0:
			_enter_chase()
		return
	_time_since_seen += delta
	_awareness = maxf(0.0, _awareness - delta * 0.85)
	if _player_is_hiding() and _time_since_seen <= 0.85 and state != State.CHECK_HIDING:
		var seen_spot: HidingSpot = _find_hiding_spot_near(_last_known_pos, 3.5)
		if seen_spot != null and seen_spot.spotted_entering and _is_within_zone(seen_spot.global_position, 2.0):
			_begin_check_hiding(seen_spot, _default_return_state())
			return
	if state == State.CHASE and _time_since_seen > lose_sight_time:
		_on_lost_player()

func saw_player_recently() -> bool:
	return is_alive() and (_player_visible or _time_since_seen <= 0.85)

func is_alive() -> bool:
	return _is_spawned and not _is_dead

func _is_flashlight_in_face(player: Node3D) -> bool:
	var flashlight: SpotLight3D = player.get_node_or_null("Head/Flashlight") as SpotLight3D
	if flashlight == null or not flashlight.visible:
		return false
	var to_enemy: Vector3 = _get_eye_position() - flashlight.global_position
	var dist: float = to_enemy.length()
	if dist > 8.5 or dist < 0.2:
		return false
	var fwd: Vector3 = -flashlight.global_transform.basis.z.normalized()
	return fwd.angle_to(to_enemy / dist) <= deg_to_rad(22.0)

func _player_is_hiding() -> bool:
	return GameManager.current_state == GameManager.GameState.HIDING

func _can_see_player(player: Node3D) -> bool:
	var gs: GameManager.GameState = GameManager.current_state
	if gs == GameManager.GameState.HIDING or gs == GameManager.GameState.CUTSCENE or gs == GameManager.GameState.CAUGHT or gs == GameManager.GameState.ESCAPED:
		return false
	# Do not lock onto or chase the player across forbidden floors/zones
	if not _is_within_zone(player.global_position, 0.5):
		return false
	var eye_pos: Vector3 = _get_eye_position()
	var target: Vector3 = player.global_position + Vector3(0.0, 1.1, 0.0)
	var to_target: Vector3 = target - eye_pos
	var dist: float = to_target.length()
	if dist < 0.05:
		return true
	var max_range: float = _effective_view_distance(player)
	if dist > max_range:
		return false
	var forward: Vector3 = -global_transform.basis.z
	var flat_fwd: Vector3 = Vector3(forward.x, 0.0, forward.z)
	var flat_dir: Vector3 = Vector3(to_target.x, 0.0, to_target.z)
	if flat_fwd.length() > 0.001 and flat_dir.length() > 0.001:
		if flat_fwd.normalized().angle_to(flat_dir.normalized()) > deg_to_rad(view_fov_deg * 0.5):
			return false
	var space_state: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(eye_pos, target, 1)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.exclude = [get_rid()]
	var hit: Dictionary = space_state.intersect_ray(query)
	if hit.is_empty():
		return false
	return hit.get("collider") == player

func _effective_view_distance(player: Node3D) -> float:
	var dist: float = view_distance
	if GameManager.current_state == GameManager.GameState.VIEWING_CAMERAS:
		dist *= 1.1
	var flashlight: Node = player.get_node_or_null("Head/Flashlight")
	if flashlight is SpotLight3D and (flashlight as SpotLight3D).visible:
		dist *= 1.2
	if bool(player.get("_is_crouching")):
		dist *= 0.82
	return dist

func _on_lost_player() -> void:
	var hiding_spot: HidingSpot = _find_hiding_spot_near(_last_known_pos, 2.8)
	if _player_is_hiding() and hiding_spot != null and hiding_spot.spotted_entering and _is_within_zone(hiding_spot.global_position, 2.0):
		_begin_check_hiding(hiding_spot, State.INVESTIGATE)
		return
	_begin_investigate(_last_known_pos)

# ---------------------------------------------------------------------------
# Noise & global events
# ---------------------------------------------------------------------------

func _on_noise_emitted(noise_pos: Vector3, radius: float, source: String) -> void:
	if not _game_active or _caught_player or not _nav_ready or not is_alive():
		return
	if enemy_role == "dog" and source == "dog_bark":
		return
	# Enemies ignore noises and camera sightings outside their own floor/perimeter zone.
	if not _is_within_zone(noise_pos, 1.5):
		return
	var is_camera_source: bool = source.begins_with("camera_")
	var cohesion_hearing: float = 1.0 + 0.22 * float(GameManager.kill_count)
	var effective_radius: float = radius * hearing_sensitivity * cohesion_hearing
	if not is_camera_source and global_position.distance_to(noise_pos) > effective_radius:
		return
	if state == State.PATROL and source != "combat_hit" and _count_active_hunters() >= _effective_max_hunters():
		return
	match state:
		State.PATROL:
			if _inspection_active:
				return
			_begin_investigate(noise_pos)
		State.INVESTIGATE:
			_investigate_pos = _clamp_to_zone(noise_pos)
			_investigate_arrived = false
			_investigate_look_timer = 0.0
			_investigate_timeout = maxf(_investigate_timeout, 12.0)
			_set_nav_target(_investigate_pos)
		State.CHASE:
			if not _player_visible:
				_last_known_pos = _clamp_to_zone(noise_pos)
				_set_nav_target(_last_known_pos)
		State.CHECK_HIDING:
			pass
		State.INSISTENT_SEARCH:
			_search_noise_override = _clamp_to_zone(noise_pos)
			_search_noise_override_active = true
			_search_have_target = false
			_search_look_timer = 0.0
			_search_pending_spot = null
			_set_nav_target(_search_noise_override)

func _on_alert_level_changed(new_level: GameManager.AlertLevel) -> void:
	if not _game_active or _caught_player or not is_alive():
		return
	if new_level == GameManager.AlertLevel.INSISTENT_SEARCH:
		if state == State.CHASE or state == State.CHECK_HIDING:
			return
		if _count_active_hunters() >= _effective_max_hunters():
			return
		_enter_insistent_search()

func _on_game_state_changed(new_state: GameManager.GameState) -> void:
	if new_state == GameManager.GameState.CAUGHT or new_state == GameManager.GameState.ESCAPED:
		_game_active = false
		velocity = Vector3.ZERO
		if vision_cone != null:
			vision_cone.visible = false

# ---------------------------------------------------------------------------
# State: PATROL
# ---------------------------------------------------------------------------

func _update_patrol(delta: float) -> void:
	if _inspection_active:
		_update_inspection(delta)
		return
	if _pending_inspection and is_basement_inspector and not _player_visible:
		_start_inspection()
		return
	# Father's initial basement sweep after arriving: check basement/secret room, then head to CCTV cameras
	if enemy_role == "father" and _father_sweep_index >= 0:
		if _father_sweep_wait > 0.0:
			_father_sweep_wait -= delta
			_scan_look(delta)
			_idle_move(delta)
			if _father_sweep_wait <= 0.0:
				_father_sweep_index += 1
				while _father_sweep_index < _father_sweep_points.size() and _is_blocked_secret_point(_father_sweep_points[_father_sweep_index]):
					_father_sweep_index += 1
				if _father_sweep_index >= _father_sweep_points.size():
					_father_sweep_index = -1
					_father_has_done_sweep = true
					var cin: Node = get_tree().get_first_node_in_group("ingame_cinematics")
					if cin != null and cin.has_method("play_father_to_cameras"):
						cin.call("play_father_to_cameras", self)
					else:
						enter_camera_monitoring()
				else:
					_set_nav_target(_father_sweep_points[_father_sweep_index])
			return
		var sweep_pt: Vector3 = _father_sweep_points[_father_sweep_index]
		if _is_blocked_secret_point(sweep_pt):
			_father_sweep_wait = 0.1
			_idle_move(delta)
			return
		if _nav_arrived(sweep_pt, 1.25):
			_father_sweep_wait = 2.2
			_scan_timer = 0.0
			_scan_base_yaw = rotation.y
			_idle_move(delta)
		else:
			_move_along_path(delta, patrol_speed * 1.15)
		return
	if patrol_points.size() == 0:
		_idle_move(delta)
		return
	_update_family_cohesion(delta)
	if _cohesion_active:
		if _nav_arrived(_cohesion_target, 1.6):
			_cohesion_active = false
			_patrol_waiting = true
			_patrol_wait_timer = patrol_pause_time * 0.7
			_scan_timer = 0.0
			_scan_base_yaw = rotation.y
			_idle_move(delta)
		else:
			var group_speed: float = patrol_speed * (1.0 + 0.08 * float(GameManager.kill_count))
			_move_along_path(delta, group_speed)
		return
	if _patrol_waiting:
		_patrol_wait_timer -= delta
		_scan_look(delta)
		_idle_move(delta)
		if _patrol_wait_timer <= 0.0:
			_patrol_waiting = false
			_advance_patrol_point()
		return
	var target: Vector3 = patrol_points[_patrol_index]
	if _is_blocked_secret_point(target):
		_advance_patrol_point()
		return
	if _nav_arrived(target, ARRIVE_RADIUS):
		_on_reach_patrol_point(target, delta)
		return
	var cur_patrol_speed: float = patrol_speed * (1.0 + 0.06 * float(GameManager.kill_count))
	_move_along_path(delta, cur_patrol_speed)

func _on_reach_patrol_point(target: Vector3, delta: float) -> void:
	if proactive_spot_checks and check_hiding_spots and _spot_cooldown <= 0.0:
		var nearby_spot: HidingSpot = _pick_hiding_spot_near(target, 9.0, true)
		if nearby_spot != null:
			_spot_cooldown = 11.0
			_begin_check_hiding(nearby_spot, State.PATROL)
			return
	_patrol_waiting = true
	_patrol_wait_timer = patrol_pause_time
	_scan_timer = 0.0
	_scan_base_yaw = rotation.y
	_idle_move(delta)

func _advance_patrol_point() -> void:
	if patrol_points.size() == 0:
		return
	for _attempt: int in range(patrol_points.size()):
		_patrol_index = (_patrol_index + 1) % patrol_points.size()
		if not _is_blocked_secret_point(patrol_points[_patrol_index]):
			break
	_set_nav_target(patrol_points[_patrol_index])

func _enter_patrol() -> void:
	_cancel_inspection()
	_close_current_spot_if_empty()
	if enemy_role == "father" and _father_has_done_sweep and is_alive():
		var cin: Node = get_tree().get_first_node_in_group("ingame_cinematics")
		if cin != null and cin.has_method("play_father_to_cameras"):
			cin.call("play_father_to_cameras", self)
		else:
			enter_camera_monitoring()
		return
	state = State.PATROL
	_patrol_waiting = false
	_awareness = 0.0
	_search_have_target = false
	if patrol_points.size() > 0:
		if _is_blocked_secret_point(patrol_points[_patrol_index]):
			_advance_patrol_point()
		else:
			_set_nav_target(patrol_points[_patrol_index])
	_update_cone_style()

func _resume_patrol_after_spot() -> void:
	_cancel_inspection()
	state = State.PATROL
	_patrol_waiting = false
	_awareness = 0.0
	if patrol_points.size() > 0:
		_patrol_index = (_patrol_index + 1) % patrol_points.size()
		_set_nav_target(patrol_points[_patrol_index])
	_update_cone_style()

# ---------------------------------------------------------------------------
# Padre's clock-driven basement inspection
# ---------------------------------------------------------------------------

func _start_inspection() -> void:
	_pending_inspection = false
	if _inspection_active:
		return
	_inspection_active = true
	_inspection_arrived = false
	_inspect_timer = 0.0
	_inspect_scan_timer = 0.0
	_inspection_arrived = false
	_set_nav_target(inspect_point)

func _update_inspection(delta: float) -> void:
	if not _inspection_arrived:
		if _nav_arrived(inspect_point, 1.15):
			_inspection_arrived = true
			_inspect_timer = 2.6
			_inspect_scan_timer = 0.0
			_inspect_base_yaw = rotation.y
			_face_point_instant(inspect_point + Vector3(0.0, 1.2, 0.0))
			_inspect_base_yaw = rotation.y
			_idle_move(delta)
		else:
			_move_along_path(delta, patrol_speed * 1.2)
		return
	_inspect_timer -= delta
	_inspect_scan_timer += delta
	rotation.y = _inspect_base_yaw + sin(_inspect_scan_timer * 1.9) * deg_to_rad(40.0)
	_idle_move(delta)
	if _inspect_timer <= 0.0:
		_finish_inspection()

func _finish_inspection() -> void:
	_inspection_active = false
	_inspection_arrived = false
	if _player_visible:
		_enter_chase()
		return
	var occupied_spot: HidingSpot = _find_occupied_hiding_spot_on_level(inspect_point, inspect_radius, 1.6)
	if occupied_spot != null and occupied_spot.spotted_entering:
		_begin_check_hiding(occupied_spot, State.INSISTENT_SEARCH)
		return
	_trigger_missing_player_alarm()

func _trigger_missing_player_alarm() -> void:
	_cancel_inspection()
	if GameManager.alert_level == GameManager.AlertLevel.INSISTENT_SEARCH:
		_enter_insistent_search()
		return
	GameManager.notify_basement_escape_discovered()
	GameManager.emit_noise(global_position, 25.0, "father_alarm")
	GameManager.show_message("¡" + display_name + " descubrió que el prisionero escapó del sótano!", 4.5)
	_enter_insistent_search()

func _cancel_inspection() -> void:
	_inspection_active = false
	_inspection_arrived = false
	_inspect_timer = 0.0

# ---------------------------------------------------------------------------
# State: INVESTIGATE
# ---------------------------------------------------------------------------

func _begin_investigate(pos: Vector3) -> void:
	_cancel_inspection()
	_close_current_spot_if_empty()
	state = State.INVESTIGATE
	_investigate_pos = pos
	_investigate_arrived = false
	_investigate_look_timer = 0.0
	_investigate_timeout = 18.0
	_awareness = 0.0
	_search_have_target = false
	_set_nav_target(pos)
	_update_cone_style()

func _update_investigate(delta: float) -> void:
	_investigate_timeout -= delta
	if _investigate_timeout <= 0.0:
		_return_to_patrol_from_investigation()
		return
	if not _investigate_arrived:
		if _nav_arrived(_investigate_pos, 1.0):
			_investigate_arrived = true
			_investigate_look_timer = investigate_look_time
			_scan_timer = 0.0
			_scan_base_yaw = rotation.y
			if check_hiding_spots:
				var spot: HidingSpot = _pick_hiding_spot_near(_investigate_pos, 5.5, false)
				if spot != null:
					_begin_check_hiding(spot, State.INVESTIGATE)
					return
			_idle_move(delta)
		else:
			_move_along_path(delta, investigate_speed)
		return
	_investigate_look_timer -= delta
	_scan_look(delta)
	_idle_move(delta)
	if _investigate_look_timer <= 0.0:
		_return_to_patrol_from_investigation()

func _return_to_patrol_from_investigation() -> void:
	if GameManager.alert_level == GameManager.AlertLevel.INSISTENT_SEARCH:
		_enter_insistent_search()
		return
	_enter_patrol()

# ---------------------------------------------------------------------------
# State: CHASE
# ---------------------------------------------------------------------------

func _enter_chase(force_chase: bool = false) -> void:
	if _caught_player or not _game_active or not is_alive():
		return
	if state == State.CHASE:
		return
	if not force_chase and _count_active_hunters() >= _effective_max_hunters():
		return
	_cancel_inspection()
	_close_current_spot_if_empty()
	state = State.CHASE
	_awareness = 1.0
	_time_since_seen = 0.0
	_repath_timer = 0.0
	_patrol_waiting = false
	_search_have_target = false
	if _last_known_pos == Vector3.ZERO and _player != null:
		_last_known_pos = _player.global_position
	_set_nav_target(_clamp_to_zone(_last_known_pos))
	_update_cone_style()
	_announce_chase()

func _announce_chase() -> void:
	var now: int = Time.get_ticks_msec()
	if enemy_role == "dog":
		if now - _last_bark_ms < int(BARK_COOLDOWN * 1000.0):
			return
		_last_bark_ms = now
		GameManager.emit_noise(global_position, minf(bark_noise_radius, 11.0), "dog_bark")
		GameManager.show_message("¡Perro Bravo ladra!", 2.5)
	else:
		if now - _last_shout_ms < int(SHOUT_COOLDOWN * 1000.0):
			return
		_last_shout_ms = now
		var shout_radius: float = 3.5
		if enemy_role == "father":
			shout_radius = 5.0
		elif enemy_role == "mother":
			shout_radius = 4.0
		GameManager.emit_noise(global_position, shout_radius, "family_shout")

func _update_chase(delta: float) -> void:
	if _player == null:
		_enter_patrol()
		return
	if _player_is_hiding():
		_idle_move(delta)
		return
	var dist_to_player: float = global_position.distance_to(_player.global_position)
	if dist_to_player <= catch_distance and _has_clear_line_to_player(_player):
		_begin_catch()
		return
	var target: Vector3 = _last_known_pos
	if _player_visible and _player != null:
		target = _player.global_position
	# Stop chasing if the player escapes past this enemy's perimeter zone.
	if not _is_within_zone(target, 2.0):
		_on_lost_player()
		return
	target = _clamp_to_zone(target)
	var need_repath: bool = _repath_timer <= 0.0
	if not need_repath and _flat_dist(target, nav_agent.target_position) > 0.7:
		need_repath = true
	if need_repath:
		_repath_timer = 0.22
		_set_nav_target(target)
	var speed: float = chase_speed
	if _time_since_seen > 0.6:
		var lost_ratio: float = clampf((_time_since_seen - 0.6) / maxf(0.1, lose_sight_time - 0.6), 0.0, 1.0)
		speed = lerpf(chase_speed, investigate_speed, lost_ratio)
	_move_along_path(delta, speed)
	if _time_since_seen > lose_sight_time:
		_on_lost_player()

# ---------------------------------------------------------------------------
# State: CHECK_HIDING
# ---------------------------------------------------------------------------

func _begin_check_hiding(spot: HidingSpot, return_state: State) -> void:
	if spot == null or _caught_player:
		return
	if _current_spot != null and _current_spot != spot and is_instance_valid(_current_spot):
		if not _current_spot.is_occupied:
			_current_spot.set_doors_open(false)
	_cancel_inspection()
	state = State.CHECK_HIDING
	_current_spot = spot
	_spot_arrived = false
	_spot_check_timer = 0.0
	_spot_return_state = return_state
	_awareness = 0.0
	_search_have_target = false
	_set_nav_target(_spot_approach_point(spot))
	_update_cone_style()

func _update_check_hiding(delta: float) -> void:
	if _current_spot == null or not is_instance_valid(_current_spot):
		_current_spot = null
		_resume_after_spot_check()
		return
	var spot: HidingSpot = _current_spot
	var approach: Vector3 = _spot_approach_point(spot)
	if not _spot_arrived:
		if _nav_arrived(approach, 1.15):
			_spot_arrived = true
			_spot_check_timer = spot_check_duration
			spot.set_doors_open(true)
			_face_point_instant(spot.global_position)
			_idle_move(delta)
		else:
			_move_along_path(delta, investigate_speed)
		return
	_face_point(spot.global_position, delta)
	_idle_move(delta)
	_spot_check_timer -= delta
	if _spot_check_timer <= 0.0:
		if spot.is_occupied and spot.spotted_entering:
			_begin_catch()
			return
		spot.set_doors_open(false)
		if spot.spotted_entering:
			spot.spotted_entering = false
		_checked_spots[spot.get_instance_id()] = Time.get_ticks_msec()
		_current_spot = null
		_resume_after_spot_check()

func _resume_after_spot_check() -> void:
	if _caught_player or not _game_active:
		return
	if GameManager.alert_level == GameManager.AlertLevel.INSISTENT_SEARCH:
		_enter_insistent_search()
		return
	match _spot_return_state:
		State.INVESTIGATE:
			_begin_investigate(_investigate_pos)
		State.INSISTENT_SEARCH:
			if is_basement_inspector:
				_trigger_missing_player_alarm()
			else:
				_enter_insistent_search()
		_:
			_resume_patrol_after_spot()

func _close_current_spot_if_empty() -> void:
	if _current_spot != null and is_instance_valid(_current_spot):
		if not _current_spot.is_occupied:
			_current_spot.set_doors_open(false)
	_current_spot = null

func _spot_approach_point(spot: HidingSpot) -> Vector3:
	return spot.to_global(spot.exit_offset)

func _default_return_state() -> State:
	if GameManager.alert_level == GameManager.AlertLevel.INSISTENT_SEARCH:
		return State.INSISTENT_SEARCH
	return State.PATROL

func _hiding_spots_snapshot() -> Array[HidingSpot]:
	var spots: Array[HidingSpot] = []
	for node: Node in get_tree().get_nodes_in_group("hiding_spots"):
		if node is HidingSpot:
			spots.append(node as HidingSpot)
	return spots

func _find_hiding_spot_near(pos: Vector3, max_dist: float) -> HidingSpot:
	var best: HidingSpot = null
	var best_dist: float = max_dist
	for spot: HidingSpot in _hiding_spots_snapshot():
		var d: float = spot.global_position.distance_to(pos)
		if d <= best_dist:
			best_dist = d
			best = spot
	return best

func _find_occupied_hiding_spot_near(pos: Vector3, max_dist: float) -> HidingSpot:
	var best: HidingSpot = null
	var best_dist: float = max_dist
	for spot: HidingSpot in _hiding_spots_snapshot():
		if not spot.is_occupied:
			continue
		var d: float = spot.global_position.distance_to(pos)
		if d <= best_dist:
			best_dist = d
			best = spot
	return best

func _find_occupied_hiding_spot_on_level(pos: Vector3, max_dist: float, max_height_diff: float) -> HidingSpot:
	var best: HidingSpot = null
	var best_dist: float = max_dist
	for spot: HidingSpot in _hiding_spots_snapshot():
		if not spot.is_occupied:
			continue
		if absf(spot.global_position.y - pos.y) > max_height_diff:
			continue
		var d: float = spot.global_position.distance_to(pos)
		if d <= best_dist:
			best_dist = d
			best = spot
	return best

func _pick_hiding_spot_near(pos: Vector3, max_dist: float, avoid_recent: bool) -> HidingSpot:
	var now: int = Time.get_ticks_msec()
	var best: HidingSpot = null
	var best_score: float = 99999.0
	for spot: HidingSpot in _hiding_spots_snapshot():
		if spot == _current_spot or not spot.spotted_entering:
			continue
		if not _is_within_zone(spot.global_position, 2.0):
			continue
		var d: float = spot.global_position.distance_to(pos)
		if d > max_dist:
			continue
		if avoid_recent and _checked_spots.has(spot.get_instance_id()):
			var last_ms: int = int(_checked_spots[spot.get_instance_id()])
			if now - last_ms < SPOT_CHECK_MEMORY_MS:
				continue
		var score: float = d
		if spot.spotted_entering:
			score -= 100.0
		if score < best_score:
			best_score = score
			best = spot
	return best

func _pick_next_search_spot() -> HidingSpot:
	var now: int = Time.get_ticks_msec()
	var reference: Vector3 = global_position
	if _time_since_seen < 10.0:
		reference = _last_known_pos
	var best: HidingSpot = null
	var best_score: float = 99999.0
	for spot: HidingSpot in _hiding_spots_snapshot():
		if spot == _current_spot or not spot.spotted_entering:
			continue
		if not _is_within_zone(spot.global_position, 2.0):
			continue
		if _checked_spots.has(spot.get_instance_id()):
			var last_ms: int = int(_checked_spots[spot.get_instance_id()])
			if now - last_ms < SPOT_CHECK_MEMORY_MS:
				continue
		var score: float = spot.global_position.distance_to(reference)
		if spot.spotted_entering:
			score -= 500.0
		if score < best_score:
			best_score = score
			best = spot
	return best

# ---------------------------------------------------------------------------
# State: INSISTENT_SEARCH
# ---------------------------------------------------------------------------

func _enter_insistent_search() -> void:
	if _caught_player or not _game_active:
		return
	if state == State.INSISTENT_SEARCH:
		return
	_cancel_inspection()
	_close_current_spot_if_empty()
	state = State.INSISTENT_SEARCH
	_awareness = 0.0
	_patrol_waiting = false
	_search_have_target = false
	_search_look_timer = 0.0
	_search_noise_override_active = false
	_search_pending_spot = null
	_search_cycle_index = _patrol_index
	_update_cone_style()

func _update_insistent_search(delta: float) -> void:
	if _search_look_timer > 0.0:
		_search_look_timer -= delta
		_scan_look(delta)
		_idle_move(delta)
		if _search_look_timer <= 0.0:
			_search_have_target = false
			_search_noise_override_active = false
		return
	if not _search_have_target:
		_pick_next_search_target()
		if not _search_have_target:
			_idle_move(delta)
			return
	if _nav_arrived(_search_target_point, 0.95):
		if _search_pending_spot != null and is_instance_valid(_search_pending_spot):
			var next_spot: HidingSpot = _search_pending_spot
			_search_pending_spot = null
			_search_have_target = false
			_begin_check_hiding(next_spot, State.INSISTENT_SEARCH)
			return
		_search_look_timer = 1.6
		_scan_timer = 0.0
		_scan_base_yaw = rotation.y
		_idle_move(delta)
		return
	_move_along_path(delta, search_speed)

func _pick_next_search_target() -> void:
	if _search_noise_override_active:
		_search_target_point = _search_noise_override
		_search_pending_spot = null
		_search_have_target = true
		_set_nav_target(_search_target_point)
		return
	if check_hiding_spots:
		var spot: HidingSpot = _pick_next_search_spot()
		if spot != null:
			_search_pending_spot = spot
			_search_target_point = _spot_approach_point(spot)
			_search_have_target = true
			_set_nav_target(_search_target_point)
			return
	if patrol_points.size() > 0:
		for _attempt: int in range(patrol_points.size()):
			_search_cycle_index = (_search_cycle_index + 1) % patrol_points.size()
			if not _is_blocked_secret_point(patrol_points[_search_cycle_index]):
				break
		_search_target_point = patrol_points[_search_cycle_index]
	else:
		_search_target_point = _last_known_pos
	if nav_agent.target_position.distance_to(_search_target_point) > 0.05 and _search_have_target:
		pass
	_search_pending_spot = null
	_search_have_target = true
	_set_nav_target(_search_target_point)

# ---------------------------------------------------------------------------
# Catch & jumpscare
# ---------------------------------------------------------------------------

func _begin_catch() -> void:
	if _caught_player or _hit_anim_timer > 0.0 or _is_dead:
		return
	if enemy_role == "drose":
		_caught_player = true
		_cancel_inspection()
		velocity = Vector3.ZERO
		GameManager.caught_by = "Drosé"
		GameManager.set_game_state(GameManager.GameState.CUTSCENE)
		get_tree().call_deferred("change_scene_to_file", "res://scenes/ui/BadEndingCinematic.tscn")
		return
	_caught_player = true
	_cancel_inspection()
	velocity = Vector3.ZERO
	GameManager.caught_by = display_name
	_perform_jumpscare()
	GameManager.set_game_state(GameManager.GameState.CAUGHT)

func _has_clear_line_to_player(player: Node3D) -> bool:
	var eye_pos: Vector3 = _get_eye_position()
	var target: Vector3 = player.global_position + Vector3(0.0, 1.0, 0.0)
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(eye_pos, target, 1)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.exclude = [get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.get("collider") == player

func _perform_jumpscare() -> void:
	if vision_cone != null:
		vision_cone.visible = false
	var player: Node3D = _player
	if player == null:
		player = get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	var head: Node3D = player.get_node_or_null("Head") as Node3D
	var cam: Camera3D = player.get_node_or_null("Head/Camera3D") as Camera3D
	if head == null or cam == null:
		return
	var cam_pos: Vector3 = cam.global_position
	var forward: Vector3 = -cam.global_transform.basis.z
	forward.y = 0.0
	if forward.length() < 0.05:
		forward = Vector3(0.0, 0.0, -1.0)
	forward = forward.normalized()
	var lunge_dist: float = 0.95
	if enemy_role == "dog":
		lunge_dist = 1.45
	elif enemy_role == "son" or enemy_role == "daughter":
		lunge_dist = 0.9
	var target_pos: Vector3 = player.global_position + forward * lunge_dist
	target_pos.y = player.global_position.y
	global_position = target_pos
	velocity = Vector3.ZERO
	_face_point_instant(Vector3(cam_pos.x, target_pos.y, cam_pos.z))
	var to_enemy: Vector3 = target_pos - player.global_position
	to_enemy.y = 0.0
	if to_enemy.length() > 0.01:
		player.rotation.y = atan2(-to_enemy.x, -to_enemy.z)
	var eye_diff: float = _eye_height() - (cam_pos.y - player.global_position.y)
	var pitch_rad: float = atan2(eye_diff, lunge_dist)
	head.rotation.x = clampf(pitch_rad * 0.8, deg_to_rad(-26.0), deg_to_rad(6.0))
	# Ensure the visual faces the camera and add a violent head tilt/shake for an unsettling silhouette
	if _hurt_player != null and _hurt_stream != null:
		_hurt_player.stream = _hurt_stream
		_hurt_player.pitch_scale = randf_range(0.75, 0.92)
		_hurt_player.volume_db = 0.0
		_hurt_player.play()
	if visual != null:
		visual.rotation.z = deg_to_rad(7.0)
		visual.rotation.x = deg_to_rad(-4.0)
		var tw_js: Tween = create_tween()
		for _j: int in range(4):
			tw_js.tween_property(visual, "rotation:z", deg_to_rad(10.0), 0.05)
			tw_js.tween_property(visual, "rotation:z", deg_to_rad(-10.0), 0.05)
		tw_js.tween_property(visual, "rotation:z", deg_to_rad(6.0), 0.06)

# ---------------------------------------------------------------------------
# Visuals
# ---------------------------------------------------------------------------

func _default_route_for_role(role: String) -> PackedVector3Array:
	var result: PackedVector3Array = PackedVector3Array()
	if not ROLE_ROUTES.has(role):
		return result
	var raw: Array = ROLE_ROUTES[role]
	for item: Variant in raw:
		if item is Vector3:
			result.append(item as Vector3)
	return result

func _body_dimensions_for_role() -> Array[float]:
	# [height, shoulder_width, torso_radius]
	match enemy_role:
		"father":
			return [1.86, 0.56, 0.23]
		"mother":
			return [1.72, 0.46, 0.2]
		"son":
			return [1.54, 0.44, 0.185]
		"daughter":
			return [1.5, 0.4, 0.17]
		"dog":
			return [0.92, 0.46, 0.24]
		"drose":
			return [2.02, 0.58, 0.22]
	return [1.75, 0.48, 0.2]

func _apply_role_dimensions() -> void:
	var dims: Array[float] = _body_dimensions_for_role()
	_body_height = dims[0]

func _apply_collision_shape() -> void:
	if collision_shape == null:
		return
	if enemy_role == "dog":
		var dog_shape: CapsuleShape3D = CapsuleShape3D.new()
		dog_shape.radius = 0.3
		dog_shape.height = 1.05
		collision_shape.shape = dog_shape
		collision_shape.position = Vector3(0.0, 0.525, 0.0)
	elif enemy_role == "drose":
		# Slightly slimmer/shorter capsule so Drose glides smoothly through doorways & secret passage
		var drose_shape: CapsuleShape3D = CapsuleShape3D.new()
		drose_shape.radius = 0.26
		drose_shape.height = 1.78
		collision_shape.shape = drose_shape
		collision_shape.position = Vector3(0.0, 0.89, 0.0)
	else:
		var human_shape: CapsuleShape3D = CapsuleShape3D.new()
		human_shape.radius = 0.3
		human_shape.height = _body_height
		collision_shape.shape = human_shape
		collision_shape.position = Vector3(0.0, _body_height * 0.5, 0.0)

func _eye_height() -> float:
	if enemy_role == "dog":
		return 0.86
	return _body_height * 0.9

func _get_eye_position() -> Vector3:
	return global_position + Vector3(0.0, _eye_height(), 0.0)

func _make_mat(color: Color, roughness: float = 0.92, emission: Color = Color(0.0, 0.0, 0.0, 0.0), emission_energy: float = 0.0) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = emission_energy
	return mat

func _add_part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

func _make_capsule(radius: float, height: float) -> CapsuleMesh:
	var mesh: CapsuleMesh = CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	mesh.rings = 4
	return mesh

func _make_box(size: Vector3) -> BoxMesh:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	return mesh

func _make_sphere(radius: float) -> SphereMesh:
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 12
	mesh.rings = 6
	return mesh

func _make_cylinder(top_radius: float, bottom_radius: float, height: float) -> CylinderMesh:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = top_radius
	mesh.bottom_radius = bottom_radius
	mesh.height = height
	mesh.radial_segments = 12
	mesh.rings = 1
	return mesh

func _build_visual() -> void:
	if visual == null:
		return
	for child: Node in visual.get_children():
		visual.remove_child(child)
		child.queue_free()
	_eye_meshes.clear()
	visual.position = Vector3.ZERO
	visual.rotation = Vector3.ZERO
	if enemy_role == "dog":
		_build_dog_visual()
	elif enemy_role == "zombie":
		_build_zombie_corpse_visual()
	elif enemy_role == "drose":
		_build_drose_visual()
	else:
		_build_humanoid_visual()

func _build_drose_visual() -> void:
	_drose_detach_parts.clear()
	_drose_tendrils.clear()
	_drose_wisps.clear()
	_drose_crack_meshes.clear()
	_drose_cinematic_override = false

	_drose_body_mat = _make_mat(Color(0.012, 0.010, 0.016, 1.0), 0.96)
	_drose_limb_mat = _make_mat(Color(0.010, 0.008, 0.014, 1.0), 0.96)
	_drose_head_mat = _make_mat(Color(0.012, 0.010, 0.016, 1.0), 0.94)
	_drose_tendril_mat = StandardMaterial3D.new()
	_drose_tendril_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_drose_tendril_mat.albedo_color = Color(0.015, 0.01, 0.018, 0.78)
	_drose_tendril_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	_drose_eye_mat = StandardMaterial3D.new()
	_drose_eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_drose_eye_mat.albedo_color = Color(1.0, 0.07, 0.04, 1.0)
	_drose_eye_mat.emission_enabled = true
	_drose_eye_mat.emission = Color(1.0, 0.06, 0.04, 1.0)
	_drose_eye_mat.emission_energy_multiplier = 4.2

	_drose_crack_mat = StandardMaterial3D.new()
	_drose_crack_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_drose_crack_mat.albedo_color = Color(1.0, 0.24, 0.08, 1.0)
	_drose_crack_mat.emission_enabled = true
	_drose_crack_mat.emission = Color(1.0, 0.18, 0.04, 1.0)
	_drose_crack_mat.emission_energy_multiplier = 0.0
	_drose_crack_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	# Articulated skeleton hierarchy
	_drose_hips = Node3D.new()
	_drose_hips.name = "DroseHips"
	_drose_hips.position = Vector3(0.0, 0.96, 0.0)
	visual.add_child(_drose_hips)

	# Pelvis mass
	_add_part(_drose_hips, _make_capsule(0.18, 0.26), _drose_body_mat, Vector3(0.0, 0.0, 0.0))

	# Legs with hip & knee pivots
	_drose_leg_l = Node3D.new()
	_drose_leg_l.position = Vector3(-0.13, -0.02, 0.0)
	_drose_hips.add_child(_drose_leg_l)
	_add_part(_drose_leg_l, _make_capsule(0.082, 0.48), _drose_limb_mat, Vector3(0.0, -0.24, 0.0))
	_drose_knee_l = Node3D.new()
	_drose_knee_l.position = Vector3(0.0, -0.46, 0.0)
	_drose_leg_l.add_child(_drose_knee_l)
	_add_part(_drose_knee_l, _make_capsule(0.068, 0.50), _drose_limb_mat, Vector3(0.0, -0.24, 0.0))

	_drose_leg_r = Node3D.new()
	_drose_leg_r.position = Vector3(0.13, -0.02, 0.0)
	_drose_hips.add_child(_drose_leg_r)
	_add_part(_drose_leg_r, _make_capsule(0.082, 0.48), _drose_limb_mat, Vector3(0.0, -0.24, 0.0))
	_drose_knee_r = Node3D.new()
	_drose_knee_r.position = Vector3(0.0, -0.46, 0.0)
	_drose_leg_r.add_child(_drose_knee_r)
	_add_part(_drose_knee_r, _make_capsule(0.068, 0.50), _drose_limb_mat, Vector3(0.0, -0.24, 0.0))

	# Spine & torso
	_drose_spine = Node3D.new()
	_drose_spine.name = "DroseSpine"
	_drose_spine.position = Vector3(0.0, 0.12, 0.0)
	_drose_hips.add_child(_drose_spine)
	_add_part(_drose_spine, _make_capsule(0.22, 0.58), _drose_body_mat, Vector3(0.0, 0.28, 0.0))
	var shoulder_mi: MeshInstance3D = _add_part(_drose_spine, _make_box(Vector3(0.62, 0.22, 0.34)), _drose_body_mat, Vector3(0.0, 0.56, 0.0))
	_drose_detach_parts.append(shoulder_mi)

	# Glowing crimson/orange fractures embedded in torso & shoulders (revealed when weakened/banished)
	var crack_specs: Array[Dictionary] = [
		{ "pos": Vector3(-0.04, 0.38, -0.205), "sz": Vector3(0.022, 0.34, 0.018), "rot": Vector3(0.0, 0.0, 18.0) },
		{ "pos": Vector3(0.07, 0.32, -0.205), "sz": Vector3(0.018, 0.26, 0.018), "rot": Vector3(0.0, 0.0, -24.0) },
		{ "pos": Vector3(0.0, 0.50, -0.195), "sz": Vector3(0.28, 0.018, 0.018), "rot": Vector3(0.0, 0.0, 8.0) },
		{ "pos": Vector3(-0.22, 0.56, -0.165), "sz": Vector3(0.018, 0.18, 0.018), "rot": Vector3(0.0, 0.0, 32.0) },
		{ "pos": Vector3(0.22, 0.54, -0.165), "sz": Vector3(0.018, 0.18, 0.018), "rot": Vector3(0.0, 0.0, -28.0) },
		{ "pos": Vector3(0.0, 0.34, 0.205), "sz": Vector3(0.020, 0.32, 0.018), "rot": Vector3(0.0, 0.0, -14.0) },
	]
	for cs: Dictionary in crack_specs:
		var cmi: MeshInstance3D = _add_part(_drose_spine, _make_box(cs["sz"] as Vector3), _drose_crack_mat, cs["pos"] as Vector3, cs["rot"] as Vector3)
		cmi.visible = false
		_drose_crack_meshes.append(cmi)

	# Arms with shoulder & elbow pivots + 3 curved claws per hand
	_drose_arm_l = Node3D.new()
	_drose_arm_l.position = Vector3(-0.34, 0.54, 0.0)
	_drose_spine.add_child(_drose_arm_l)
	var upper_arm_l: MeshInstance3D = _add_part(_drose_arm_l, _make_capsule(0.060, 0.42), _drose_limb_mat, Vector3(0.0, -0.20, 0.0), Vector3(0.0, 0.0, -5.0))
	_drose_detach_parts.append(upper_arm_l)
	_drose_elbow_l = Node3D.new()
	_drose_elbow_l.position = Vector3(-0.02, -0.38, 0.0)
	_drose_arm_l.add_child(_drose_elbow_l)
	_add_part(_drose_elbow_l, _make_capsule(0.048, 0.42), _drose_limb_mat, Vector3(0.0, -0.20, 0.0))
	for claw: int in range(-1, 2):
		var cl: MeshInstance3D = _add_part(_drose_elbow_l, _make_box(Vector3(0.018, 0.14, 0.018)), _drose_limb_mat, Vector3(float(claw) * 0.028, -0.44, -0.02), Vector3(24.0, 0.0, float(claw) * 8.0))
		_drose_detach_parts.append(cl)

	_drose_arm_r = Node3D.new()
	_drose_arm_r.position = Vector3(0.34, 0.54, 0.0)
	_drose_spine.add_child(_drose_arm_r)
	var upper_arm_r: MeshInstance3D = _add_part(_drose_arm_r, _make_capsule(0.060, 0.42), _drose_limb_mat, Vector3(0.0, -0.20, 0.0), Vector3(0.0, 0.0, 5.0))
	_drose_detach_parts.append(upper_arm_r)
	_drose_elbow_r = Node3D.new()
	_drose_elbow_r.position = Vector3(0.02, -0.38, 0.0)
	_drose_arm_r.add_child(_drose_elbow_r)
	_add_part(_drose_elbow_r, _make_capsule(0.048, 0.42), _drose_limb_mat, Vector3(0.0, -0.20, 0.0))
	for claw: int in range(-1, 2):
		var cr: MeshInstance3D = _add_part(_drose_elbow_r, _make_box(Vector3(0.018, 0.14, 0.018)), _drose_limb_mat, Vector3(float(claw) * 0.028, -0.44, -0.02), Vector3(24.0, 0.0, float(claw) * 8.0))
		_drose_detach_parts.append(cr)

	# Neck, head & jaw
	_drose_neck = Node3D.new()
	_drose_neck.position = Vector3(0.0, 0.66, 0.0)
	_drose_spine.add_child(_drose_neck)
	_add_part(_drose_neck, _make_cylinder(0.060, 0.075, 0.14), _drose_head_mat, Vector3(0.0, 0.06, 0.0))
	_drose_head = Node3D.new()
	_drose_head.position = Vector3(0.0, 0.22, 0.0)
	_drose_neck.add_child(_drose_head)
	_add_part(_drose_head, _make_sphere(0.155), _drose_head_mat, Vector3.ZERO)
	_drose_jaw = _add_part(_drose_head, _make_box(Vector3(0.13, 0.08, 0.12)), _drose_head_mat, Vector3(0.0, -0.10, -0.04))
	var head_crack: MeshInstance3D = _add_part(_drose_head, _make_box(Vector3(0.014, 0.16, 0.014)), _drose_crack_mat, Vector3(0.0, 0.06, -0.148), Vector3(0.0, 0.0, 12.0))
	head_crack.visible = false
	_drose_crack_meshes.append(head_crack)

	# Glowing crimson eyes
	for side: float in [-1.0, 1.0]:
		var eye_mi: MeshInstance3D = _add_part(_drose_head, _make_sphere(0.028), _drose_eye_mat, Vector3(side * 0.060, 0.02, -0.140))
		_eye_meshes.append(eye_mi)

	# Shadow tendrils clinging to shoulders, back and waist (detach and rise when weakened/banished)
	var tendril_coords: Array[Dictionary] = [
		{ "pos": Vector3(-0.28, 0.52, 0.16), "sz": Vector3(0.08, 0.34, 0.05), "rot": Vector3(-16.0, 0.0, 18.0) },
		{ "pos": Vector3(0.28, 0.50, 0.16), "sz": Vector3(0.08, 0.36, 0.05), "rot": Vector3(-14.0, 0.0, -20.0) },
		{ "pos": Vector3(-0.14, 0.34, 0.22), "sz": Vector3(0.07, 0.40, 0.05), "rot": Vector3(-20.0, 0.0, 10.0) },
		{ "pos": Vector3(0.14, 0.30, 0.22), "sz": Vector3(0.07, 0.38, 0.05), "rot": Vector3(-22.0, 0.0, -12.0) },
		{ "pos": Vector3(-0.24, 0.08, 0.12), "sz": Vector3(0.09, 0.46, 0.06), "rot": Vector3(-10.0, 0.0, 14.0) },
		{ "pos": Vector3(0.24, 0.06, 0.12), "sz": Vector3(0.09, 0.44, 0.06), "rot": Vector3(-12.0, 0.0, -14.0) },
	]
	for td: Dictionary in tendril_coords:
		var tmi: MeshInstance3D = _add_part(_drose_spine, _make_box(td["sz"] as Vector3), _drose_tendril_mat, td["pos"] as Vector3, td["rot"] as Vector3)
		_drose_tendrils.append(tmi)

	# 8 orbiting dark smoke wisps
	for i: int in range(8):
		var ang: float = (TAU / 8.0) * float(i)
		var r: float = 0.32 + float(i % 2) * 0.10
		var wisp_mi: MeshInstance3D = _add_part(visual, _make_sphere(0.095 + float(i % 3) * 0.028), _drose_tendril_mat, Vector3(cos(ang) * r, 0.85 + float(i % 4) * 0.28, sin(ang) * r))
		_drose_wisps.append(wisp_mi)

	# Smoke & ember particle emitters (no lights!)
	_drose_smoke_particles = CPUParticles3D.new()
	_drose_smoke_particles.name = "DroseSmoke"
	_drose_smoke_particles.position = Vector3(0.0, 1.0, 0.0)
	_drose_smoke_particles.amount = 28
	_drose_smoke_particles.lifetime = 1.4
	_drose_smoke_particles.emitting = false
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = 0.11
	sm.height = 0.22
	sm.radial_segments = 8
	sm.rings = 4
	sm.material = _drose_tendril_mat
	_drose_smoke_particles.mesh = sm
	_drose_smoke_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_drose_smoke_particles.emission_box_extents = Vector3(0.28, 0.55, 0.24)
	_drose_smoke_particles.direction = Vector3(0.0, 1.0, 0.0)
	_drose_smoke_particles.spread = 32.0
	_drose_smoke_particles.gravity = Vector3(0.0, 0.85, 0.0)
	_drose_smoke_particles.initial_velocity_min = 0.35
	_drose_smoke_particles.initial_velocity_max = 1.15
	visual.add_child(_drose_smoke_particles)

	_drose_ember_particles = CPUParticles3D.new()
	_drose_ember_particles.name = "DroseEmbers"
	_drose_ember_particles.position = Vector3(0.0, 1.05, 0.0)
	_drose_ember_particles.amount = 24
	_drose_ember_particles.lifetime = 1.1
	_drose_ember_particles.emitting = false
	var em: BoxMesh = BoxMesh.new()
	em.size = Vector3(0.032, 0.032, 0.032)
	var emat: StandardMaterial3D = StandardMaterial3D.new()
	emat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	emat.albedo_color = Color(1.0, 0.38, 0.08, 1.0)
	emat.emission_enabled = true
	emat.emission = Color(1.0, 0.30, 0.05, 1.0)
	emat.emission_energy_multiplier = 3.2
	em.material = emat
	_drose_ember_particles.mesh = em
	_drose_ember_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_drose_ember_particles.emission_box_extents = Vector3(0.32, 0.6, 0.28)
	_drose_ember_particles.direction = Vector3(0.0, 1.0, 0.0)
	_drose_ember_particles.spread = 48.0
	_drose_ember_particles.gravity = Vector3(0.0, 1.6, 0.0)
	_drose_ember_particles.initial_velocity_min = 0.5
	_drose_ember_particles.initial_velocity_max = 1.65
	visual.add_child(_drose_ember_particles)

func _reset_drose_pose() -> void:
	if _drose_hips != null:
		_drose_hips.position = Vector3(0.0, 0.96, 0.0)
		_drose_hips.rotation = Vector3.ZERO
		_drose_hips.scale = Vector3.ONE
	if _drose_spine != null:
		_drose_spine.rotation = Vector3.ZERO
	if _drose_neck != null:
		_drose_neck.rotation = Vector3.ZERO
	if _drose_head != null:
		_drose_head.rotation = Vector3.ZERO
	if _drose_jaw != null:
		_drose_jaw.position = Vector3(0.0, -0.10, -0.04)
	for limb_node: Node3D in [_drose_leg_l, _drose_leg_r, _drose_knee_l, _drose_knee_r, _drose_arm_l, _drose_arm_r, _drose_elbow_l, _drose_elbow_r]:
		if limb_node != null:
			limb_node.rotation = Vector3.ZERO
			limb_node.scale = Vector3.ONE

func _spawn_drose_shockwave() -> void:
	var wave: MeshInstance3D = MeshInstance3D.new()
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.35
	torus.outer_radius = 0.52
	torus.rings = 24
	torus.ring_segments = 8
	wave.mesh = torus
	var wmat: StandardMaterial3D = StandardMaterial3D.new()
	wmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wmat.albedo_color = Color(1.0, 0.14, 0.06, 0.85)
	wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wmat.emission_enabled = true
	wmat.emission = Color(1.0, 0.12, 0.04, 1.0)
	wmat.emission_energy_multiplier = 3.5
	wave.material_override = wmat
	wave.position = Vector3(0.0, 0.08, 0.0)
	wave.scale = Vector3(0.5, 0.15, 0.5)
	visual.add_child(wave)
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(wave, "scale", Vector3(6.5, 0.18, 6.5), 0.72).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(wmat, "albedo_color:a", 0.0, 0.72).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(wave.queue_free)

func _set_drose_cracks_visible(show_cracks: bool, energy: float = 0.0) -> void:
	if _drose_crack_mat != null:
		_drose_crack_mat.emission_energy_multiplier = energy
		_drose_crack_mat.albedo_color.a = 1.0 if show_cracks else 0.0
	for cmi: MeshInstance3D in _drose_crack_meshes:
		if is_instance_valid(cmi):
			cmi.visible = show_cracks

func play_weakened_dissolve() -> void:
	if enemy_role != "drose":
		return
	if _drose_anim_tween != null and _drose_anim_tween.is_valid():
		_drose_anim_tween.kill()
	_drose_cinematic_override = true
	_reset_drose_pose()
	_set_drose_cracks_visible(true, 0.6)
	if _drose_body_mat != null:
		_drose_body_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if _drose_limb_mat != null:
		_drose_limb_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if _drose_head_mat != null:
		_drose_head_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if _drose_smoke_particles != null:
		_drose_smoke_particles.amount = 34
		_drose_smoke_particles.emitting = true
	if _drose_ember_particles != null:
		_drose_ember_particles.amount = 26
		_drose_ember_particles.emitting = true
	_spawn_drose_shockwave()

	_drose_anim_tween = create_tween()
	var tw: Tween = _drose_anim_tween

	# Phase 1 (0.0 - 0.85s): Impact shockwave, torso arches back, arms thrown wide, jaw opens in roar
	tw.parallel().tween_property(_drose_spine, "rotation_degrees", Vector3(-24.0, 0.0, 0.0), 0.35).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_drose_neck, "rotation_degrees", Vector3(-30.0, 0.0, 0.0), 0.38).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_drose_jaw, "position:y", -0.155, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_drose_arm_l, "rotation_degrees", Vector3(-18.0, 0.0, 68.0), 0.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_drose_arm_r, "rotation_degrees", Vector3(-18.0, 0.0, -68.0), 0.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_drose_elbow_l, "rotation_degrees", Vector3(24.0, 0.0, 0.0), 0.36)
	tw.parallel().tween_property(_drose_elbow_r, "rotation_degrees", Vector3(24.0, 0.0, 0.0), 0.36)
	tw.parallel().tween_property(_drose_crack_mat, "emission_energy_multiplier", 4.6, 0.45)
	tw.tween_interval(0.32)

	# Phase 2 (0.85 - 2.35s): Collapse to knees, clutch chest, detach tendrils floating upward, ghost transparency
	tw.tween_callback(func() -> void:
		for i: int in range(_drose_tendrils.size()):
			var tendril: MeshInstance3D = _drose_tendrils[i]
			if is_instance_valid(tendril):
				var tw_t: Tween = create_tween().set_parallel(true)
				tw_t.tween_interval(float(i % 3) * 0.14)
				tw_t.tween_property(tendril, "position:y", tendril.position.y + 0.95, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				tw_t.tween_property(tendril, "rotation_degrees:z", tendril.rotation_degrees.z + (42.0 if i % 2 == 0 else -42.0), 1.4)
				tw_t.tween_property(tendril, "scale", Vector3(0.05, 1.6, 0.05), 1.35)
				tw_t.chain().tween_callback(func() -> void:
					if is_instance_valid(tendril):
						tendril.visible = false
				)
	)
	tw.parallel().tween_property(_drose_hips, "position:y", 0.56, 0.58).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_drose_leg_l, "rotation_degrees", Vector3(68.0, 0.0, 0.0), 0.46).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_drose_knee_l, "rotation_degrees", Vector3(-118.0, 0.0, 0.0), 0.46).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_drose_leg_r, "rotation_degrees", Vector3(44.0, 0.0, 0.0), 0.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_drose_knee_r, "rotation_degrees", Vector3(-92.0, 0.0, 0.0), 0.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_drose_spine, "rotation_degrees", Vector3(34.0, 0.0, -4.0), 0.55).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(_drose_neck, "rotation_degrees", Vector3(24.0, 0.0, 8.0), 0.55)
	tw.parallel().tween_property(_drose_jaw, "position:y", -0.105, 0.45)
	# Right arm clutches chest; left arm reaches down to brace floor
	tw.parallel().tween_property(_drose_arm_r, "rotation_degrees", Vector3(58.0, -24.0, 32.0), 0.52)
	tw.parallel().tween_property(_drose_elbow_r, "rotation_degrees", Vector3(88.0, 0.0, 0.0), 0.52)
	tw.parallel().tween_property(_drose_arm_l, "rotation_degrees", Vector3(42.0, 12.0, -14.0), 0.52)
	tw.parallel().tween_property(_drose_elbow_l, "rotation_degrees", Vector3(22.0, 0.0, 0.0), 0.52)
	tw.parallel().tween_property(_drose_body_mat, "albedo_color:a", 0.56, 1.1).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(_drose_limb_mat, "albedo_color:a", 0.50, 1.1).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(_drose_head_mat, "albedo_color:a", 0.62, 1.1).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(_drose_eye_mat, "emission_energy_multiplier", 1.2, 0.75)
	tw.tween_interval(0.75)

	# Phase 3 (2.35 - 3.5s): Slow furious glare upward as eyes reignite crimson
	tw.parallel().tween_property(_drose_neck, "rotation_degrees", Vector3(-16.0, 0.0, 0.0), 0.72).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_drose_spine, "rotation_degrees", Vector3(18.0, 0.0, 0.0), 0.78).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(_drose_eye_mat, "emission_energy_multiplier", 4.8, 0.65)
	tw.parallel().tween_property(_drose_crack_mat, "emission_energy_multiplier", 2.4, 0.65)
	tw.tween_interval(0.35)
	tw.tween_callback(func() -> void:
		_drose_weakened_flicker = true
	)

func play_banishment_death() -> void:
	if enemy_role != "drose":
		return
	if _drose_anim_tween != null and _drose_anim_tween.is_valid():
		_drose_anim_tween.kill()
	_drose_cinematic_override = true
	_drose_weakened_flicker = false
	_reset_drose_pose()
	_set_drose_cracks_visible(true, 1.8)
	if _drose_body_mat != null:
		_drose_body_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_drose_body_mat.albedo_color = Color(0.012, 0.010, 0.016, 1.0)
	if _drose_limb_mat != null:
		_drose_limb_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_drose_limb_mat.albedo_color = Color(0.010, 0.008, 0.014, 1.0)
	if _drose_head_mat != null:
		_drose_head_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_drose_head_mat.albedo_color = Color(0.012, 0.010, 0.016, 1.0)
	if _drose_smoke_particles != null:
		_drose_smoke_particles.amount = 42
		_drose_smoke_particles.emitting = true
	if _drose_ember_particles != null:
		_drose_ember_particles.amount = 36
		_drose_ember_particles.emitting = true
	_spawn_drose_shockwave()

	_drose_anim_tween = create_tween()
	var tw: Tween = _drose_anim_tween

	# Phase A (0.0 - 1.15s): Incandescent agony, clutches head with clawed hands, screams skyward
	tw.parallel().tween_property(_drose_crack_mat, "emission_energy_multiplier", 5.5, 0.55)
	tw.parallel().tween_property(_drose_spine, "rotation_degrees", Vector3(-18.0, 0.0, 0.0), 0.45).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(_drose_neck, "rotation_degrees", Vector3(-28.0, 0.0, 0.0), 0.45)
	tw.parallel().tween_property(_drose_jaw, "position:y", -0.175, 0.35)
	tw.parallel().tween_property(_drose_arm_l, "rotation_degrees", Vector3(118.0, -18.0, 26.0), 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_drose_arm_r, "rotation_degrees", Vector3(118.0, 18.0, -26.0), 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_drose_elbow_l, "rotation_degrees", Vector3(105.0, 0.0, 0.0), 0.42)
	tw.parallel().tween_property(_drose_elbow_r, "rotation_degrees", Vector3(105.0, 0.0, 0.0), 0.42)
	tw.tween_interval(0.55)

	# Tremble burst during peak agony
	for _k: int in range(4):
		tw.tween_property(_drose_spine, "rotation_degrees:z", 7.0, 0.06)
		tw.tween_property(_drose_spine, "rotation_degrees:z", -7.0, 0.06)

	# Phase B (1.15 - 2.35s): Collapse to knees; desperate reach toward camera with left arm
	tw.parallel().tween_property(_drose_hips, "position:y", 0.46, 0.56).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_drose_leg_l, "rotation_degrees", Vector3(76.0, 0.0, 0.0), 0.48)
	tw.parallel().tween_property(_drose_knee_l, "rotation_degrees", Vector3(-124.0, 0.0, 0.0), 0.48)
	tw.parallel().tween_property(_drose_leg_r, "rotation_degrees", Vector3(58.0, 0.0, 0.0), 0.48)
	tw.parallel().tween_property(_drose_knee_r, "rotation_degrees", Vector3(-112.0, 0.0, 0.0), 0.48)
	tw.parallel().tween_property(_drose_spine, "rotation_degrees", Vector3(30.0, -8.0, 0.0), 0.52)
	tw.parallel().tween_property(_drose_neck, "rotation_degrees", Vector3(-14.0, 8.0, 0.0), 0.52)
	tw.parallel().tween_property(_drose_arm_l, "rotation_degrees", Vector3(92.0, 0.0, 6.0), 0.54).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(_drose_elbow_l, "rotation_degrees", Vector3(14.0, 0.0, 0.0), 0.54)
	tw.parallel().tween_property(_drose_arm_r, "rotation_degrees", Vector3(32.0, 0.0, -28.0), 0.54)
	tw.parallel().tween_property(_drose_elbow_r, "rotation_degrees", Vector3(18.0, 0.0, 0.0), 0.54)
	tw.tween_callback(func() -> void:
		for i: int in range(_drose_tendrils.size()):
			var td: MeshInstance3D = _drose_tendrils[i]
			if is_instance_valid(td):
				var tw_td: Tween = create_tween().set_parallel(true)
				tw_td.tween_property(td, "position:y", td.position.y + 1.45, 1.3).set_trans(Tween.TRANS_SINE)
				tw_td.tween_property(td, "scale", Vector3(0.02, 2.2, 0.02), 1.3)
	)
	tw.tween_interval(0.55)

	# Phase C (2.35 - 4.3s): Progressive burn & dissolve limbs -> torso -> head -> lingering eyes blink out
	# Limbs glow orange-red and stretch upward into ash
	tw.tween_callback(func() -> void:
		if _drose_limb_mat != null:
			_drose_limb_mat.emission_enabled = true
			_drose_limb_mat.emission = Color(1.0, 0.25, 0.06, 1.0)
			_drose_limb_mat.emission_energy_multiplier = 2.6
	)
	tw.parallel().tween_property(_drose_limb_mat, "albedo_color:a", 0.0, 0.78).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_drose_arm_l, "scale", Vector3(0.35, 1.55, 0.35), 0.78)
	tw.parallel().tween_property(_drose_arm_r, "scale", Vector3(0.35, 1.55, 0.35), 0.78)
	tw.parallel().tween_property(_drose_leg_l, "scale", Vector3(0.35, 1.3, 0.35), 0.78)
	tw.parallel().tween_property(_drose_leg_r, "scale", Vector3(0.35, 1.3, 0.35), 0.78)
	tw.tween_interval(0.18)

	# Torso & cracks dissolve upward on thermal draft
	tw.tween_callback(func() -> void:
		if _drose_body_mat != null:
			_drose_body_mat.emission_enabled = true
			_drose_body_mat.emission = Color(0.95, 0.20, 0.05, 1.0)
			_drose_body_mat.emission_energy_multiplier = 2.0
	)
	tw.parallel().tween_property(_drose_body_mat, "albedo_color:a", 0.0, 0.76).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_drose_crack_mat, "albedo_color:a", 0.0, 0.65)
	tw.parallel().tween_property(_drose_hips, "position:y", 0.92, 0.95).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(0.12)

	# Head fades away, leaving the two crimson eyes suspended briefly in smoke
	tw.parallel().tween_property(_drose_head_mat, "albedo_color:a", 0.0, 0.55).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(0.18)

	# Eyes blink twice and extinguish
	tw.tween_property(_drose_eye_mat, "emission_energy_multiplier", 0.4, 0.09)
	tw.tween_property(_drose_eye_mat, "emission_energy_multiplier", 4.5, 0.08)
	tw.tween_property(_drose_eye_mat, "emission_energy_multiplier", 0.2, 0.09)
	tw.tween_property(_drose_eye_mat, "emission_energy_multiplier", 3.6, 0.08)
	tw.parallel().tween_property(_drose_eye_mat, "emission_energy_multiplier", 0.0, 0.28)
	for eye_mi: MeshInstance3D in _eye_meshes:
		if is_instance_valid(eye_mi):
			tw.parallel().tween_property(eye_mi, "scale", Vector3.ZERO, 0.28)
	tw.tween_callback(func() -> void:
		if _drose_smoke_particles != null:
			_drose_smoke_particles.emitting = false
		if _drose_ember_particles != null:
			_drose_ember_particles.emitting = false
	)

func apply_weakened_stun(duration: float = 5.0) -> void:
	if enemy_role != "drose":
		return
	_drose_cinematic_override = false
	_drose_weakened_flicker = true
	_hit_anim_timer = duration
	_drose_pending_enraged = true
	_set_drose_cracks_visible(true, 1.8)
	if _drose_smoke_particles != null:
		_drose_smoke_particles.amount = 20
		_drose_smoke_particles.emitting = true
	if _drose_ember_particles != null:
		_drose_ember_particles.amount = 14
		_drose_ember_particles.emitting = true
	velocity = Vector3.ZERO

func _update_drose_stun_recovery(_delta: float) -> void:
	var ratio: float = clampf(_hit_anim_timer / 5.0, 0.0, 1.0)
	var t_now: float = float(Time.get_ticks_msec()) * 0.001
	var tremble: float = sin(t_now * 18.0) * 0.06 * ratio
	if _drose_hips != null:
		_drose_hips.position.y = lerpf(0.96, 0.62, ratio) + sin(t_now * 10.0) * 0.02 * ratio
	if _drose_spine != null:
		_drose_spine.rotation.x = lerpf(0.14, 0.42, ratio) + tremble
		_drose_spine.rotation.z = cos(t_now * 13.0) * 0.14 * ratio
	if _drose_neck != null:
		_drose_neck.rotation.z = sin(t_now * 21.0) * 0.16 * ratio
	if _drose_leg_l != null and _drose_knee_l != null:
		_drose_leg_l.rotation.x = lerpf(0.0, deg_to_rad(52.0), ratio)
		_drose_knee_l.rotation.x = lerpf(0.0, deg_to_rad(-92.0), ratio)
	if _drose_leg_r != null and _drose_knee_r != null:
		_drose_leg_r.rotation.x = lerpf(0.0, deg_to_rad(32.0), ratio)
		_drose_knee_r.rotation.x = lerpf(0.0, deg_to_rad(-72.0), ratio)
	_update_drose_weakened_fx(_delta)

func _update_drose_weakened_fx(_delta: float) -> void:
	var t_now: float = float(Time.get_ticks_msec()) * 0.001
	var fl: float = 0.56 + 0.15 * sin(t_now * 16.0) + 0.06 * sin(t_now * 37.0)
	fl = clampf(fl, 0.42, 0.78)
	if _drose_body_mat != null:
		_drose_body_mat.albedo_color.a = fl
	if _drose_limb_mat != null:
		_drose_limb_mat.albedo_color.a = fl * 0.90
	if _drose_head_mat != null:
		_drose_head_mat.albedo_color.a = clampf(fl + 0.08, 0.45, 0.85)
	if _drose_crack_mat != null:
		_drose_crack_mat.emission_energy_multiplier = 1.3 + 0.9 * sin(t_now * 9.0)
	if _drose_eye_mat != null:
		_drose_eye_mat.emission_energy_multiplier = 2.6 + 1.8 * sin(t_now * 23.0)

func _build_zombie_corpse_visual() -> void:
	# Reuse the EXACT same CorpseBuilder geometry & materials as the hanging/freezer corpses
	var corpse_scene: PackedScene = load("res://scenes/world/props/Prop_Corpse.tscn") as PackedScene
	if corpse_scene == null:
		_build_humanoid_visual()
		return
	var cb: Node3D = corpse_scene.instantiate() as Node3D
	if cb == null:
		_build_humanoid_visual()
		return
	cb.set("pose", "standing")
	cb.set("sway_enabled", false)
	var mat_shirt: Material = load("res://assets/materials/mat_corpse_shirt.tres") as Material
	var mat_shirt_dark: Material = load("res://assets/materials/mat_corpse_shirt_dark.tres") as Material
	var mat_denim: Material = load("res://assets/materials/mat_corpse_denim.tres") as Material
	var mat_denim_light: Material = load("res://assets/materials/mat_corpse_denim_light.tres") as Material
	var mat_frozen: Material = load("res://assets/materials/mat_corpse_frozen.tres") as Material

	match zombie_variant:
		1:
			cb.set("gender", "male")
			cb.set("shirt_material", mat_shirt)
			cb.set("pants_material", mat_denim)
			cb.set("wrapped", false)
			cb.set("body_scale", 1.0)
			cb.set("head_turn_deg", 15.0)
		2:
			cb.set("gender", "female")
			cb.set("shirt_material", mat_shirt_dark)
			cb.set("pants_material", mat_denim_light)
			cb.set("wrapped", false)
			cb.set("body_scale", 0.93)
			cb.set("head_turn_deg", -20.0)
		3:
			cb.set("gender", "male")
			cb.set("shirt_material", mat_shirt_dark)
			cb.set("pants_material", mat_denim)
			cb.set("wrapped", false)
			cb.set("body_scale", 1.04)
			cb.set("head_turn_deg", 35.0)
		4:
			cb.set("gender", "male")
			cb.set("shirt_material", mat_shirt_dark)
			cb.set("pants_material", mat_denim)
			cb.set("skin_material", mat_frozen)
			cb.set("wrapped", true)
			cb.set("body_scale", 0.80)
		_:
			cb.set("gender", "male")
			cb.set("shirt_material", mat_shirt)
			cb.set("pants_material", mat_denim)
			cb.set("body_scale", 1.0)
	visual.add_child(cb)

func _build_humanoid_visual() -> void:
	var dims: Array[float] = _body_dimensions_for_role()
	var h: float = dims[0]
	var s: float = h / 1.75
	var shoulder: float = dims[1]
	var torso_radius: float = dims[2]

	var skin_color: Color = Color(0.74, 0.62, 0.52, 1.0)
	var cloth_color: Color = Color(0.2, 0.18, 0.17, 1.0)
	var pants_color: Color = Color(0.1, 0.1, 0.12, 1.0)
	var hair_color: Color = Color(0.12, 0.1, 0.09, 1.0)
	var apron_color: Color = Color(0.0, 0.0, 0.0, 0.0)
	var has_apron: bool = false
	var has_skirt: bool = false
	var hair_style: String = "short"

	match enemy_role:
		"father":
			skin_color = Color(0.72, 0.58, 0.47, 1.0)
			cloth_color = Color(0.3, 0.12, 0.1, 1.0)
			pants_color = Color(0.12, 0.11, 0.1, 1.0)
			hair_color = Color(0.2, 0.18, 0.16, 1.0)
			apron_color = Color(0.6, 0.54, 0.44, 1.0)
			has_apron = true
			hair_style = "balding"
		"mother":
			skin_color = Color(0.76, 0.64, 0.54, 1.0)
			cloth_color = Color(0.24, 0.27, 0.35, 1.0)
			pants_color = Color(0.16, 0.16, 0.2, 1.0)
			hair_color = Color(0.12, 0.09, 0.08, 1.0)
			apron_color = Color(0.56, 0.53, 0.48, 1.0)
			has_apron = true
			has_skirt = true
			hair_style = "bun"
		"son":
			skin_color = Color(0.77, 0.64, 0.53, 1.0)
			cloth_color = Color(0.2, 0.26, 0.16, 1.0)
			pants_color = Color(0.12, 0.15, 0.2, 1.0)
			hair_color = Color(0.24, 0.17, 0.11, 1.0)
			hair_style = "messy"
		"daughter":
			skin_color = Color(0.8, 0.7, 0.64, 1.0)
			cloth_color = Color(0.62, 0.54, 0.52, 1.0)
			pants_color = Color(0.5, 0.44, 0.44, 1.0)
			hair_color = Color(0.05, 0.045, 0.05, 1.0)
			has_skirt = true
			hair_style = "long"
		"zombie":
			skin_color = Color(0.46, 0.52, 0.44, 1.0)
			cloth_color = Color(0.28, 0.08, 0.07, 1.0)
			pants_color = Color(0.14, 0.14, 0.16, 1.0)
			hair_color = Color(0.07, 0.06, 0.06, 1.0)
			hair_style = "messy"

	var skin_mat: StandardMaterial3D = _make_mat(skin_color, 0.86)
	var cloth_mat: StandardMaterial3D = _make_mat(cloth_color, 0.95)
	var pants_mat: StandardMaterial3D = _make_mat(pants_color, 0.95)
	var hair_mat: StandardMaterial3D = _make_mat(hair_color, 0.9)
	var eye_mat: StandardMaterial3D = _make_mat(Color(0.95, 0.18, 0.12, 1.0), 0.4, Color(0.95, 0.12, 0.06, 1.0), 1.8)

	var leg_radius: float = 0.095 * s
	var leg_mesh: CapsuleMesh = _make_capsule(leg_radius, 0.84 * s)
	for side: float in [-1.0, 1.0]:
		_add_part(visual, leg_mesh, pants_mat, Vector3(side * 0.115 * s, 0.42 * s, 0.0))
		_add_part(visual, _make_box(Vector3(0.15 * s, 0.09 * s, 0.25 * s)), _make_mat(Color(0.07, 0.06, 0.06, 1.0), 0.9), Vector3(side * 0.115 * s, 0.045 * s, -0.04 * s))

	if has_skirt:
		_add_part(visual, _make_cylinder(0.2 * s, 0.33 * s, 0.74 * s), cloth_mat, Vector3(0.0, 0.48 * s, 0.0))

	var torso_mesh: CapsuleMesh = _make_capsule(torso_radius * s, 0.7 * s)
	_add_part(visual, torso_mesh, cloth_mat, Vector3(0.0, 1.14 * s, 0.0))

	var arm_radius: float = 0.068 * s
	var arm_mesh: CapsuleMesh = _make_capsule(arm_radius, 0.64 * s)
	for side: float in [-1.0, 1.0]:
		_add_part(visual, arm_mesh, cloth_mat, Vector3(side * (shoulder * 0.5 + 0.02 * s), 1.12 * s, 0.01), Vector3(0.0, 0.0, side * -7.0))
		_add_part(visual, _make_sphere(0.062 * s), skin_mat, Vector3(side * (shoulder * 0.5 + 0.045 * s), 0.8 * s, 0.01))

	if has_apron:
		var apron_mat: StandardMaterial3D = _make_mat(apron_color, 0.96)
		_add_part(visual, _make_box(Vector3(torso_radius * 1.48 * s, 0.68 * s, 0.03 * s)), apron_mat, Vector3(0.0, 1.05 * s, -(torso_radius * s + 0.028)))
		_add_part(visual, _make_box(Vector3(0.05 * s, 0.34 * s, 0.024 * s)), apron_mat, Vector3(-torso_radius * 0.48 * s, 1.38 * s, -(torso_radius * 0.92 * s)), Vector3(16.0, 0.0, 0.0))
		_add_part(visual, _make_box(Vector3(0.05 * s, 0.34 * s, 0.024 * s)), apron_mat, Vector3(torso_radius * 0.48 * s, 1.38 * s, -(torso_radius * 0.92 * s)), Vector3(16.0, 0.0, 0.0))

	# Neck & head
	_add_part(visual, _make_cylinder(0.055 * s, 0.065 * s, 0.12 * s), skin_mat, Vector3(0.0, 1.48 * s, 0.0))
	var head_mesh: SphereMesh = _make_sphere(0.135 * s)
	_add_part(visual, head_mesh, skin_mat, Vector3(0.0, 1.62 * s, 0.0), Vector3(0.0, 0.0, 0.0))
	# Sunken cheeks / jaw hint
	_add_part(visual, _make_box(Vector3(0.13 * s, 0.1 * s, 0.1 * s)), skin_mat, Vector3(0.0, 1.55 * s, -0.065 * s))

	# Hair variants
	if hair_style == "long":
		_add_part(visual, _make_sphere(0.145 * s), hair_mat, Vector3(0.0, 1.665 * s, 0.025 * s))
		_add_part(visual, _make_box(Vector3(0.25 * s, 0.5 * s, 0.08 * s)), hair_mat, Vector3(0.0, 1.42 * s, 0.115 * s))
		_add_part(visual, _make_box(Vector3(0.075 * s, 0.46 * s, 0.16 * s)), hair_mat, Vector3(-0.125 * s, 1.44 * s, 0.02 * s))
		_add_part(visual, _make_box(Vector3(0.075 * s, 0.46 * s, 0.16 * s)), hair_mat, Vector3(0.125 * s, 1.44 * s, 0.02 * s))
	elif hair_style == "bun":
		_add_part(visual, _make_sphere(0.14 * s), hair_mat, Vector3(0.0, 1.67 * s, 0.03 * s))
		_add_part(visual, _make_sphere(0.07 * s), hair_mat, Vector3(0.0, 1.69 * s, 0.15 * s))
	elif hair_style == "messy":
		_add_part(visual, _make_sphere(0.143 * s), hair_mat, Vector3(0.0, 1.675 * s, 0.02 * s))
		_add_part(visual, _make_box(Vector3(0.2 * s, 0.06 * s, 0.1 * s)), hair_mat, Vector3(0.03 * s, 1.735 * s, -0.05 * s), Vector3(0.0, 0.0, 10.0))
	else:
		_add_part(visual, _make_sphere(0.135 * s), hair_mat, Vector3(0.0, 1.69 * s, 0.035 * s), Vector3(0.3, 0.0, 0.0))

	# Glowing eyes (pure mesh emission, no extra lights)
	var eye_radius: float = 0.023 * s
	for side: float in [-1.0, 1.0]:
		var eye_mi: MeshInstance3D = _add_part(visual, _make_sphere(eye_radius), eye_mat, Vector3(side * 0.052 * s, 1.625 * s, -0.124 * s))
		_eye_meshes.append(eye_mi)
		_add_part(visual, _make_box(Vector3(0.06 * s, 0.014 * s, 0.02 * s)), hair_mat, Vector3(side * 0.052 * s, 1.662 * s, -0.125 * s), Vector3(0.0, 0.0, side * 10.0))

	# Dark mouth slit
	_add_part(visual, _make_box(Vector3(0.07 * s, 0.02 * s, 0.02 * s)), _make_mat(Color(0.08, 0.02, 0.02, 1.0), 0.9), Vector3(0.0, 1.545 * s, -0.128 * s))

func _build_dog_visual() -> void:
	var fur_mat: StandardMaterial3D = _make_mat(Color(0.17, 0.12, 0.085, 1.0), 0.96)
	var dark_fur_mat: StandardMaterial3D = _make_mat(Color(0.09, 0.065, 0.05, 1.0), 0.96)
	var collar_mat: StandardMaterial3D = _make_mat(Color(0.55, 0.13, 0.1, 1.0), 0.8)
	var eye_mat: StandardMaterial3D = _make_mat(Color(1.0, 0.42, 0.08, 1.0), 0.4, Color(1.0, 0.3, 0.05, 1.0), 2.0)

	_add_part(visual, _make_box(Vector3(0.42, 0.4, 0.98)), fur_mat, Vector3(0.0, 0.62, 0.02))
	_add_part(visual, _make_box(Vector3(0.45, 0.45, 0.36)), fur_mat, Vector3(0.0, 0.65, -0.32))
	_add_part(visual, _make_box(Vector3(0.32, 0.3, 0.34)), fur_mat, Vector3(0.0, 0.83, -0.6))
	_add_part(visual, _make_box(Vector3(0.17, 0.14, 0.26)), dark_fur_mat, Vector3(0.0, 0.77, -0.86))
	_add_part(visual, _make_sphere(0.045), dark_fur_mat, Vector3(0.0, 0.805, -0.995))
	_add_part(visual, _make_cylinder(0.185, 0.2, 0.06), collar_mat, Vector3(0.0, 0.75, -0.45), Vector3(90.0, 0.0, 0.0))
	for side: float in [-1.0, 1.0]:
		_add_part(visual, _make_cylinder(0.0, 0.075, 0.17), dark_fur_mat, Vector3(side * 0.115, 1.0, -0.56), Vector3(0.0, 0.0, side * -14.0))
		_add_part(visual, _make_box(Vector3(0.115, 0.48, 0.115)), fur_mat, Vector3(side * 0.155, 0.24, -0.33))
		_add_part(visual, _make_box(Vector3(0.115, 0.48, 0.115)), fur_mat, Vector3(side * 0.155, 0.24, 0.34))
		_add_part(visual, _make_box(Vector3(0.13, 0.07, 0.16)), dark_fur_mat, Vector3(side * 0.155, 0.035, -0.36))
		_add_part(visual, _make_box(Vector3(0.13, 0.07, 0.16)), dark_fur_mat, Vector3(side * 0.155, 0.035, 0.33))
		var dog_eye: MeshInstance3D = _add_part(visual, _make_sphere(0.032), eye_mat, Vector3(side * 0.088, 0.88, -0.775))
		_eye_meshes.append(dog_eye)
	# Tail
	_add_part(visual, _make_box(Vector3(0.075, 0.075, 0.42)), dark_fur_mat, Vector3(0.0, 0.82, 0.62), Vector3(-32.0, 0.0, 0.0))

func _setup_vision_cone() -> void:
	# Vision cones disabled so they do not obstruct the player's view.
	if vision_cone != null:
		vision_cone.visible = false
		vision_cone.mesh = null

func _update_cone_style() -> void:
	pass

func _compute_zone_perimeter() -> void:
	if patrol_points.is_empty():
		_zone_center = global_position
		_zone_radius = zone_radius if zone_radius > 0.0 else 9.0
		return
	var sum: Vector3 = Vector3.ZERO
	for p: Vector3 in patrol_points:
		sum += p
	_zone_center = sum / float(patrol_points.size())
	if zone_radius > 0.0:
		_zone_radius = zone_radius
		return
	var max_d: float = 0.0
	for p: Vector3 in patrol_points:
		var d: float = _flat_dist(p, _zone_center)
		if d > max_d:
			max_d = d
	_zone_radius = maxf(6.5, max_d + 2.5)

func _is_secret_room_open() -> bool:
	if not is_instance_valid(_secret_wall_node):
		var scene: Node = get_tree().current_scene if get_tree() != null else null
		if scene != null:
			_secret_wall_node = scene.get_node_or_null("PropsAndInteractables/SecretWallPivot/SecretWallInteract")
	if _secret_wall_node != null and _secret_wall_node.has_method("is_open_state"):
		return bool(_secret_wall_node.call("is_open_state"))
	return GameManager.secret_room_was_opened

func _is_inside_secret_room(pos: Vector3) -> bool:
	return pos.y < -1.2 and pos.x < -3.0 and pos.z > 2.0

func _is_blocked_secret_point(pos: Vector3) -> bool:
	if enemy_role == "zombie":
		return false
	return _is_inside_secret_room(pos) and not _is_inside_secret_room(global_position) and not _is_secret_room_open()

func _is_within_zone(pos: Vector3, extra_margin: float = 0.0) -> bool:
	if pos.y < min_patrol_y or pos.y > max_patrol_y:
		return false
	if pos.x < min_patrol_x - extra_margin or pos.x > max_patrol_x + extra_margin:
		return false
	if _is_blocked_secret_point(pos):
		return false
	return _flat_dist(pos, _zone_center) <= (_zone_radius + extra_margin)

func _clamp_to_zone(pos: Vector3) -> Vector3:
	var clamped_y: float = clampf(pos.y, min_patrol_y, max_patrol_y)
	var clamped_x: float = clampf(pos.x, min_patrol_x, max_patrol_x)
	var offset: Vector2 = Vector2(clamped_x - _zone_center.x, pos.z - _zone_center.z)
	var d: float = offset.length()
	if d <= _zone_radius or d < 0.001:
		return Vector3(clamped_x, clamped_y, pos.z)
	var clamped: Vector2 = offset / d * _zone_radius
	return Vector3(clampf(_zone_center.x + clamped.x, min_patrol_x, max_patrol_x), clamped_y, _zone_center.z + clamped.y)

func _effective_max_hunters() -> int:
	return MAX_ACTIVE_HUNTERS + GameManager.kill_count

func _count_active_hunters() -> int:
	var count: int = 0
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		if node == self:
			continue
		if node is EnemyBase:
			var other: EnemyBase = node as EnemyBase
			if not other.is_alive():
				continue
			if other.state == State.CHASE or other.state == State.INSISTENT_SEARCH:
				count += 1
	return count

# ---------------------------------------------------------------------------
# Combat: Damage (3 hits), Hit Reaction, Permanent Death, Delayed Padre & Cohesion
# ---------------------------------------------------------------------------

func take_damage(amount: int, attacker_pos: Vector3, knockback_strength: float = 1.0) -> void:
	if not is_alive() or _caught_player or not _game_active:
		return
	var away_dir: Vector3 = global_position - attacker_pos
	away_dir.y = 0.0
	if away_dir.length_squared() < 0.001:
		away_dir = global_transform.basis.z
	away_dir = away_dir.normalized()
	_hit_knockback_vel = away_dir * (3.2 * knockback_strength)
	_hit_knockback_timer = 0.22
	if _hurt_player != null and _hurt_stream != null:
		_hurt_player.stream = _hurt_stream
		_hurt_player.pitch_scale = randf_range(0.92, 1.08)
		_hurt_player.volume_db = -1.5
		_hurt_player.play()
	if enemy_role == "drose":
		_flinch_timer = 0.32
		_face_point_instant(attacker_pos)
		_last_known_pos = attacker_pos
		_awareness = 1.0
		_time_since_seen = 0.0
		if _spot_cooldown <= 0.0:
			_spot_cooldown = 4.0
			GameManager.show_message("¡Drosé es inmortal! Quema el Libro del Ritual en la chimenea.", 3.2)
		_enter_chase(true)
		return
	hp = maxi(0, hp - amount)
	_set_hit_flash(true)
	_hit_flash_timer = 0.22

	if hp <= 0:
		_begin_death(attacker_pos)
		return

	# Father boss mechanic: every 3 hits (hp == 6 and hp == 3), vanish in black smoke,
	# reappear at a random spot in the house faster & more aggressive, and hunt the player first!
	if enemy_role == "father" and (hp == 6 or hp == 3):
		var next_phase: int = 1 if hp == 6 else 2
		if next_phase > _father_phase:
			_father_phase = next_phase
			_apply_father_phase_stats()
			var broke_m: bool = GameManager.break_machete()
			_trigger_father_phase_vanish()
			if broke_m:
				GameManager.show_message("¡Tu machete se rompió! Busca otro colgado al fondo del cuarto secreto.", 5.5)
			return

	# Hit-react stagger animation: 2.0s wounded/stunned (1.25s for tougher Father) — no hit-count text shown
	if enemy_role == "father" and state == State.MONITORING_CAMERAS:
		_exit_camera_monitoring()
	_hit_anim_timer = 1.05 if enemy_role == "father" else 2.0
	_cohesion_active = false
	_cancel_inspection()
	_face_point_instant(attacker_pos)
	_last_known_pos = attacker_pos
	_awareness = 1.0
	_time_since_seen = 0.0
	_enter_chase(true)

func _apply_father_phase_stats() -> void:
	match _father_phase:
		0:
			patrol_speed = 1.45
			investigate_speed = 2.2
			chase_speed = 3.45
			search_speed = 2.35
			view_distance = 15.0
			awareness_fill_time = 0.4
			lose_sight_time = 4.0
		1:
			patrol_speed = 1.80
			investigate_speed = 2.65
			chase_speed = 3.95
			search_speed = 2.80
			view_distance = 17.5
			awareness_fill_time = 0.28
			lose_sight_time = 5.2
		_:
			patrol_speed = 2.15
			investigate_speed = 3.10
			chase_speed = 4.45
			search_speed = 3.25
			view_distance = 20.0
			awareness_fill_time = 0.18
			lose_sight_time = 6.5

func _pick_random_father_respawn() -> Vector3:
	var candidates: Array[Vector3] = []
	for pt: Vector3 in FATHER_RESPAWN_POINTS:
		if pt.distance_to(global_position) > 4.5:
			candidates.append(pt)
	if candidates.is_empty():
		return FATHER_RESPAWN_POINTS[0]
	return candidates[randi() % candidates.size()]

func begin_post_respawn_hunt() -> void:
	_father_has_done_sweep = true
	_father_sweep_index = -1
	_cohesion_active = false
	_cancel_inspection()
	var p: Node3D = get_tree().get_first_node_in_group("player") as Node3D
	if p != null:
		_last_known_pos = p.global_position
		_awareness = 1.0
		_time_since_seen = 0.0
		_enter_chase(true)
	else:
		_enter_patrol()

func _trigger_father_phase_vanish() -> void:
	if state == State.MONITORING_CAMERAS:
		_exit_camera_monitoring()
	_cohesion_active = false
	_cancel_inspection()
	_father_has_done_sweep = true
	_father_sweep_index = -1
	velocity = Vector3.ZERO
	var dest: Vector3 = _pick_random_father_respawn()
	var cin: Node = get_tree().get_first_node_in_group("ingame_cinematics")
	if cin != null and cin.has_method("play_father_vanish_and_reappear"):
		cin.call("play_father_vanish_and_reappear", self, dest)
	else:
		global_position = dest
		begin_post_respawn_hunt()

func _set_hit_flash(active: bool) -> void:
	if visual == null:
		return
	_set_hit_flash_recursive(visual, active)

func _set_hit_flash_recursive(node: Node, active: bool) -> void:
	for child: Node in node.get_children():
		if child is MeshInstance3D:
			var mi: MeshInstance3D = child as MeshInstance3D
			var mat: StandardMaterial3D = mi.material_override as StandardMaterial3D
			if mat != null and not _eye_meshes.has(mi):
				if active:
					mat.emission_enabled = true
					mat.emission = Color(0.85, 0.1, 0.08, 1.0)
					mat.emission_energy_multiplier = 0.75
				else:
					mat.emission_enabled = false
					mat.emission_energy_multiplier = 0.0
		elif child.get_child_count() > 0:
			_set_hit_flash_recursive(child, active)

func _begin_death(attacker_pos: Vector3) -> void:
	if _is_dead:
		return
	_is_dead = true
	if enemy_role == "father":
		_exit_camera_monitoring()
	_cohesion_active = false
	_cancel_inspection()
	_close_current_spot_if_empty()
	velocity = Vector3.ZERO
	if collision_shape != null:
		collision_shape.set_deferred("disabled", true)
	if vision_cone != null:
		vision_cone.visible = false
	if _footstep_player != null:
		_footstep_player.stop()

	# Turn off glowing eyes
	var dead_eye_mat: StandardMaterial3D = _make_mat(Color(0.08, 0.06, 0.06, 1.0), 0.9)
	for eye_mi: MeshInstance3D in _eye_meshes:
		if is_instance_valid(eye_mi):
			eye_mi.material_override = dead_eye_mat

	# Spawn blood pool beneath fallen body
	var pool: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.72
	cyl.bottom_radius = 0.78
	cyl.height = 0.014
	cyl.radial_segments = 14
	pool.mesh = cyl
	pool.material_override = _make_mat(Color(0.24, 0.02, 0.02, 1.0), 0.32)
	pool.position = Vector3(0.0, 0.01, 0.0)
	add_child(pool)

	# Collapse animation onto the floor
	_face_point_instant(attacker_pos)
	if _death_tween != null and _death_tween.is_valid():
		_death_tween.kill()
	if visual != null:
		var fall_roll: float = deg_to_rad(88.0) if (randi() % 2 == 0) else deg_to_rad(-88.0)
		var fall_pitch: float = deg_to_rad(78.0) if enemy_role != "dog" else deg_to_rad(15.0)
		var drop_y: float = 0.16 if enemy_role != "dog" else 0.12
		_death_tween = create_tween()
		_death_tween.tween_property(visual, "rotation:x", deg_to_rad(-18.0), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_death_tween.tween_property(visual, "rotation", Vector3(fall_pitch, 0.0, fall_roll * 0.35), 0.48).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		_death_tween.parallel().tween_property(visual, "position:y", drop_y, 0.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_death_tween.tween_callback(_set_hit_flash.bind(false))

	if enemy_role == "father":
		GameManager.break_machete()
		_drop_master_key()
	GameManager.register_enemy_killed(enemy_role, display_name)

func _drop_master_key() -> void:
	if GameManager.was_item_collected("keys"):
		return
	var house: Node = get_tree().current_scene
	if house == null:
		return
	var key_drop: KeyItemPickup = MASTER_KEY_PICKUP_SCENE.instantiate() as KeyItemPickup
	if key_drop == null:
		return
	key_drop.name = "Pickup_MasterKeyDrop"
	key_drop.item_kind = "keys"
	var items_parent: Node = house.get_node_or_null("Items")
	if items_parent == null:
		items_parent = house
	items_parent.add_child(key_drop)
	key_drop.global_position = global_position + Vector3(0.0, 0.12, 0.0)
	GameManager.show_message("¡El Padre ha caído! Dejó caer la Llave Maestra.", 5.5)

func _on_family_member_killed(killed_role: String, _killed_name: String, total_kills: int) -> void:
	if _is_dead or not _game_active:
		return
	# Padre arrives after 2 family members are killed (matching the 2-kill knife limit)
	if enemy_role == "father" and not _is_spawned and _pending_spawn_timer < 0.0 and total_kills >= 2:
		_pending_spawn_timer = 3.0
		return
	if not is_alive() or killed_role == enemy_role:
		return
	# Surviving family members immediately tighten cohesion and become more alert
	_cohesion_timer = 1.0

func _on_secret_room_opened() -> void:
	if enemy_role != "father" or _is_dead or not _game_active:
		return
	if not _is_spawned and _pending_spawn_timer < 0.0:
		_pending_spawn_timer = 1.5

func enter_camera_monitoring() -> void:
	if enemy_role != "father" or not is_alive():
		return
	_cancel_inspection()
	_close_current_spot_if_empty()
	_cohesion_active = false
	_cam_monitor_active = true
	_cam_monitor_timer = FATHER_CAM_CYCLE_SEC
	_cam_spot_timer = 0.0
	_cam_monitor_index = 0
	global_position = FATHER_CAM_POS
	velocity = Vector3.ZERO
	_face_point_instant(FATHER_CAM_LOOK)
	_refresh_monitor_cameras()
	state = State.MONITORING_CAMERAS
	if not _cam_monitor_list.is_empty():
		var active_cam: SecurityCamera = _cam_monitor_list[_cam_monitor_index]
		GameManager.set_father_camera_feed(active_cam.camera_id, active_cam.room_name, true)

func _exit_camera_monitoring() -> void:
	_cam_monitor_active = false
	_cam_spot_timer = 0.0
	GameManager.set_father_camera_feed("", "", false)

func _refresh_monitor_cameras() -> void:
	_cam_monitor_list.clear()
	for node: Node in get_tree().get_nodes_in_group("security_cameras"):
		if node is SecurityCamera:
			_cam_monitor_list.append(node as SecurityCamera)
	_cam_monitor_list.sort_custom(func(a: SecurityCamera, b: SecurityCamera) -> bool:
		return a.camera_id < b.camera_id
	)

func _update_monitoring_cameras(delta: float) -> void:
	if _cam_monitor_list.is_empty():
		_refresh_monitor_cameras()
		if _cam_monitor_list.is_empty():
			_idle_move(delta)
			return
	_idle_move(delta)
	_face_point(FATHER_CAM_LOOK, delta)

	var active_cam: SecurityCamera = _cam_monitor_list[_cam_monitor_index]
	var player: Node3D = get_tree().get_first_node_in_group("player") as Node3D
	if player != null and active_cam.has_method("is_seeing_player_now") and bool(active_cam.call("is_seeing_player_now", player)):
		_cam_spot_timer += delta
		if _cam_spot_timer >= 0.55:
			_last_known_pos = player.global_position
			_awareness = 1.0
			_time_since_seen = 0.0
			_exit_camera_monitoring()
			_enter_chase(true)
			return
	else:
		_cam_spot_timer = maxf(0.0, _cam_spot_timer - delta * 1.5)

	_cam_monitor_timer -= delta
	if _cam_monitor_timer <= 0.0:
		_cam_monitor_timer = FATHER_CAM_CYCLE_SEC
		_cam_spot_timer = 0.0
		_cam_monitor_index = (_cam_monitor_index + 1) % _cam_monitor_list.size()
		var next_cam: SecurityCamera = _cam_monitor_list[_cam_monitor_index]
		GameManager.set_father_camera_feed(next_cam.camera_id, next_cam.room_name, true)

func _spawn_father_into_house() -> void:
	if _is_spawned or _is_dead or not _game_active:
		return
	global_position = Vector3(0.0, 0.0, 7.2)
	_is_spawned = true
	visible = true
	if collision_shape != null:
		collision_shape.set_deferred("disabled", false)
	_patrol_index = 0
	_father_sweep_index = 0
	_father_sweep_wait = 0.0
	_set_nav_target(_father_sweep_points[0])
	var cin: Node = get_tree().get_first_node_in_group("ingame_cinematics")
	if cin != null and cin.has_method("play_father_arrival"):
		cin.call("play_father_arrival", self)

func _update_family_cohesion(delta: float) -> void:
	var kills: int = GameManager.kill_count
	if kills <= 0:
		_cohesion_active = false
		return
	_cohesion_timer -= delta
	if _cohesion_timer > 0.0:
		return
	_cohesion_timer = maxf(2.5, 6.0 - float(kills) * 1.1)
	var max_spread: float = maxf(3.8, 9.5 - float(kills) * 2.0)

	# Find the nearest alive teammate whose position is allowed inside our floor/zone bounds
	var best_ally: EnemyBase = null
	var best_dist: float = 99999.0
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		if node == self or not (node is EnemyBase):
			continue
		var ally: EnemyBase = node as EnemyBase
		if not ally.is_alive():
			continue
		if not _is_within_zone(ally.global_position, 1.5):
			continue
		var d: float = global_position.distance_to(ally.global_position)
		if d < best_dist:
			best_dist = d
			best_ally = ally

	if best_ally != null and best_dist > max_spread:
		var rally: Vector3 = _clamp_to_zone(best_ally.global_position + Vector3(randf_range(-1.6, 1.6), 0.0, randf_range(-1.6, 1.6)))
		_cohesion_target = rally
		_cohesion_active = true
		_patrol_waiting = false
		_set_nav_target(_cohesion_target)

func _setup_footstep_audio() -> void:
	_footstep_player = AudioStreamPlayer3D.new()
	_footstep_player.name = "FootstepPlayer"
	_footstep_player.position = Vector3(0.0, 0.25, 0.0)
	_footstep_player.max_distance = 14.0 if enemy_role == "dog" else 17.0
	_footstep_player.unit_size = 3.6
	_footstep_player.volume_db = footstep_volume_db
	_footstep_player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	add_child(_footstep_player)

	if _step_cache.has(enemy_role):
		_step_streams.assign(_step_cache[enemy_role])
		return

	# Synthesize 2 subtle muffled step variations (no external audio assets needed)
	for v: int in range(2):
		var sample_rate: int = 22050
		var duration: float = 0.09 if enemy_role == "dog" else 0.14
		var count: int = int(sample_rate * duration)
		var data: PackedByteArray = PackedByteArray()
		data.resize(count * 2)
		var base_freq: float = (180.0 if v == 0 else 155.0) if enemy_role == "dog" else (82.0 if v == 0 else 68.0)
		if enemy_role == "father":
			base_freq *= 0.85
		elif enemy_role == "daughter":
			base_freq *= 1.18
		var lp: float = 0.0
		for i: int in range(count):
			var t: float = float(i) / float(sample_rate)
			var env: float = exp(-t * (38.0 if enemy_role == "dog" else 22.0))
			var thud: float = sin(TAU * base_freq * t * (1.0 - t * 2.2)) * 0.65
			var noise: float = (randf() * 2.0 - 1.0) * 0.35
			lp = lerpf(lp, noise, 0.22)
			var sample_f: float = clampf((thud + lp) * env * 0.85, -1.0, 1.0)
			var sample_i: int = int(sample_f * 32767.0)
			data.encode_s16(i * 2, sample_i)
		var wav: AudioStreamWAV = AudioStreamWAV.new()
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate = sample_rate
		wav.stereo = false
		wav.data = data
		_step_streams.append(wav)
	_step_cache[enemy_role] = _step_streams.duplicate()

	_hurt_player = AudioStreamPlayer3D.new()
	_hurt_player.name = "HurtPlayer"
	_hurt_player.position = Vector3(0.0, _body_height * 0.75, 0.0)
	_hurt_player.max_distance = 16.0
	_hurt_player.unit_size = 4.0
	_hurt_player.volume_db = -1.5
	add_child(_hurt_player)
	_hurt_stream = _synth_hurt_sound(enemy_role)

func _synth_hurt_sound(role: String) -> AudioStreamWAV:
	var sr: int = 22050
	var dur: float = 0.28
	var freq: float = 155.0
	match role:
		"father":
			freq = 115.0
			dur = 0.32
		"mother":
			freq = 250.0
			dur = 0.28
		"daughter":
			freq = 330.0
			dur = 0.26
		"son":
			freq = 190.0
			dur = 0.25
		"dog":
			freq = 440.0
			dur = 0.24
		"zombie":
			freq = 92.0
			dur = 0.36
		"drose":
			freq = 140.0
			dur = 0.34
	var total: int = int(sr * dur)
	var data: PackedByteArray = PackedByteArray()
	data.resize(total * 2)
	var lp: float = 0.0
	for i: int in range(total):
		var t: float = float(i) / float(sr)
		var env: float = sin(PI * clampf(t / dur, 0.0, 1.0)) * exp(-t * 3.8)
		var f_mod: float = freq * (1.0 - t * 0.45 + sin(t * 48.0) * 0.08)
		var noise: float = randf() * 2.0 - 1.0
		lp = lerpf(lp, noise, 0.26 if role != "drose" else 0.14)
		var tone: float = sin(TAU * f_mod * t) * 0.55 + sin(TAU * f_mod * 2.0 * t) * 0.22
		var s: float = clampf((tone + lp * (0.48 if role != "dog" else 0.28)) * env * 0.88, -1.0, 1.0)
		data.encode_s16(i * 2, int(s * 32767.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.stereo = false
	wav.data = data
	return wav

func _update_footstep_audio(delta: float) -> void:
	if _footstep_player == null or _step_streams.is_empty():
		return
	var planar_speed: float = Vector2(velocity.x, velocity.z).length()
	if not is_on_floor() or planar_speed < 0.35:
		_footstep_timer = minf(_footstep_timer, 0.12)
		return
	_footstep_timer -= delta
	if _footstep_timer <= 0.0:
		var base_interval: float = 0.32 if enemy_role == "dog" else 0.56
		var interval: float = clampf(base_interval * (patrol_speed / maxf(0.4, planar_speed)), 0.20, 0.68)
		_footstep_timer = interval
		var idx: int = randi() % _step_streams.size()
		_footstep_player.stream = _step_streams[idx]
		_footstep_player.pitch_scale = randf_range(0.88, 1.12)
		var speed_boost: float = 3.0 if state == State.CHASE else 0.0
		_footstep_player.volume_db = footstep_volume_db + speed_boost
		_footstep_player.play()

func _update_visual_animation(delta: float) -> void:
	if visual == null:
		return
	_anim_time += delta
	var planar_speed: float = Vector2(velocity.x, velocity.z).length()
	var move_frac: float = clampf(planar_speed / maxf(0.1, patrol_speed), 0.0, 2.2)
	if enemy_role == "drose":
		if _drose_cinematic_override:
			return
		var hover_y: float = sin(_anim_time * 2.4) * 0.045
		visual.position.y = hover_y
		for i: int in range(_drose_wisps.size()):
			var w: Node3D = _drose_wisps[i]
			if is_instance_valid(w):
				var ang: float = _anim_time * (1.2 + float(i % 3) * 0.45) + float(i) * (TAU / maxf(1.0, float(_drose_wisps.size())))
				var rad: float = 0.30 + float(i % 2) * 0.10
				w.position = Vector3(cos(ang) * rad, 0.85 + float(i % 4) * 0.28 + sin(_anim_time * 2.1 + float(i)) * 0.08, sin(ang) * rad)
		if _drose_weakened_flicker:
			# Hunched, limping, trembling gait while weakened
			if _drose_spine != null:
				_drose_spine.rotation.x = 0.28 + sin(_anim_time * 7.5) * 0.07
				_drose_spine.rotation.z = sin(_anim_time * 4.2) * 0.10
			if _drose_neck != null:
				_drose_neck.rotation.z = sin(_anim_time * 11.0) * 0.12
			if _drose_leg_l != null and _drose_leg_r != null:
				_drose_leg_l.rotation.x = sin(_anim_time * 5.2) * 0.28 * minf(move_frac, 1.2)
				_drose_leg_r.rotation.x = -sin(_anim_time * 5.2) * 0.14 * minf(move_frac, 1.2)
			if _drose_arm_l != null and _drose_arm_r != null:
				_drose_arm_l.rotation.x = 0.35 + sin(_anim_time * 8.4) * 0.18
				_drose_arm_r.rotation.x = 0.42 + cos(_anim_time * 7.1) * 0.18
		else:
			if _drose_hips != null:
				_drose_hips.position.y = 0.96
			if _drose_spine != null:
				_drose_spine.rotation.x = 0.14 * minf(move_frac, 1.0) if state == State.CHASE else 0.03
				_drose_spine.rotation.z = sin(_anim_time * 2.8) * 0.035
			if _drose_neck != null:
				_drose_neck.rotation = Vector3.ZERO
			if _drose_arm_l != null and _drose_arm_r != null:
				var swing: float = sin(_anim_time * 3.8) * 0.16 * minf(move_frac, 1.2)
				_drose_arm_l.rotation.x = swing + (0.28 if state == State.CHASE else 0.0)
				_drose_arm_r.rotation.x = -swing + (0.28 if state == State.CHASE else 0.0)
			if _drose_leg_l != null and _drose_leg_r != null:
				_drose_leg_l.rotation.x = -sin(_anim_time * 3.8) * 0.12 * minf(move_frac, 1.0)
				_drose_leg_r.rotation.x = sin(_anim_time * 3.8) * 0.12 * minf(move_frac, 1.0)
		return
	var bob_amp: float = 0.022 if enemy_role == "dog" else 0.032
	var bob: float = sin(_anim_time * (7.0 + move_frac * 5.0)) * bob_amp * minf(move_frac, 1.1)
	visual.position.y = bob
	if state != State.CHASE and state != State.CHECK_HIDING:
		visual.rotation.z = sin(_anim_time * 3.6) * 0.025 * minf(move_frac, 1.0)
