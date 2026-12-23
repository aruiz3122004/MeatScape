extends SceneTree
## TEMPORARY headless AI simulation probe (delete after Phase 3 verification).
## Run: Godot --headless --fixed-fps 60 --path <project> --script res://tools/probe_ai_sim.gd

const SCENE_PATH: String = "res://scenes/world/MeatScapeHouse.tscn"
const SIM_SECONDS: float = 130.0
const SAMPLE_FRAMES: int = 60

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene: PackedScene = load(SCENE_PATH) as PackedScene
	if scene == null:
		print("SIM: failed to load scene")
		quit(1)
		return
	var inst: Node = scene.instantiate()
	root.add_child(inst)
	await process_frame
	await physics_frame
	# Remove the player so enemies patrol/hunt spots without catching the idle spawn.
	var player: Node = inst.get_node_or_null("Player")
	if player != null:
		inst.remove_child(player)
		player.queue_free()
	var enemies: Array = get_nodes_in_group("enemies")
	enemies.sort_custom(func(a: Node, b: Node) -> bool: return str(a.name) < str(b.name))
	var gm: Node = root.get_node("GameManager")
	var last_pos: Dictionary = {}
	var still_count: Dictionary = {}
	for e: Node in enemies:
		last_pos[e.name] = (e as Node3D).global_position
		still_count[e.name] = 0
	var total_frames: int = int(SIM_SECONDS * 60.0)
	var frame: int = 0
	while frame < total_frames:
		await physics_frame
		frame += 1
		if frame % SAMPLE_FRAMES != 0:
			continue
		var t_sec: float = float(frame) / 60.0
		var line: String = "SIM t=%5.1f gm_state=%d alert=%d min=%d esc=%s" % [
			t_sec, int(gm.get("current_state")), int(gm.get("alert_level")),
			int(gm.get("minutes_in_day")), str(gm.get("basement_escaped"))]
		print(line)
		for e: Node in enemies:
			var node3d: Node3D = e as Node3D
			var pos: Vector3 = node3d.global_position
			var moved: float = (pos - (last_pos[e.name] as Vector3)).length()
			last_pos[e.name] = pos
			if moved < 0.05:
				still_count[e.name] = int(still_count[e.name]) + 1
			else:
				still_count[e.name] = 0
			var agent: NavigationAgent3D = e.get("nav_agent") as NavigationAgent3D
			var extra: String = ""
			if agent != null:
				extra = " tgt=(%.1f,%.1f,%.1f) nxt=(%.1f,%.1f,%.1f) fin=%s idx=%d/%d reach=%s" % [
					agent.target_position.x, agent.target_position.y, agent.target_position.z,
					agent.get_next_path_position().x, agent.get_next_path_position().y, agent.get_next_path_position().z,
					str(agent.is_navigation_finished()), agent.get_current_navigation_path_index(),
					agent.get_current_navigation_path().size(), str(agent.is_target_reachable())]
			print("   %-10s st=%d pos=(%.2f,%.2f,%.2f) moved=%.2f still=%d wait=%s insp=%s insp_arr=%s spot=%s spot_arr=%s check=%.2f vel=(%.2f,%.2f) aware=%.2f%s" % [
				e.name, int(e.get("state")), pos.x, pos.y, pos.z, moved, int(still_count[e.name]),
				str(e.get("_patrol_waiting")), str(e.get("_inspection_active")), str(e.get("_inspection_arrived")),
				str(e.get("_current_spot").name) if e.get("_current_spot") != null else "-",
				str(e.get("_spot_arrived")), float(e.get("_spot_check_timer")),
				float((e.get("velocity") as Vector3).x), float((e.get("velocity") as Vector3).z),
				float(e.get("_awareness")), extra])
		if int(gm.get("current_state")) == 3 or int(gm.get("current_state")) == 4:
			print("SIM: game ended early at t=", t_sec, " state=", int(gm.get("current_state")))
			break
	quit(0)
