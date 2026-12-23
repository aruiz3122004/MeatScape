extends SceneTree
## TEMPORARY navmesh sync check (delete after use).

const SCENE_PATH: String = "res://scenes/world/MeatScapeHouse.tscn"

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene: PackedScene = load(SCENE_PATH) as PackedScene
	var inst: Node = scene.instantiate()
	root.add_child(inst)
	for i: int in range(90):
		await physics_frame
	print("NAVCHECK: done, enemies=", get_nodes_in_group("enemies").size())
	quit(0)
