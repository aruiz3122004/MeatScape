extends SceneTree

func _init() -> void:
	print("NAV_TEST: init")
	call_deferred("_run")

func _run() -> void:
	print("NAV_TEST: deferred start")
	var t0: int = Time.get_ticks_msec()
	var scene: PackedScene = load("res://scenes/world/MeatScapeHouse.tscn")
	print("NAV_TEST: loaded scene resource in ", Time.get_ticks_msec() - t0, "ms -> ", scene)
	await process_frame
	print("NAV_TEST: frame 1 done, autoload GameManager=", root.get_node_or_null("GameManager"))
	var inst: Node = scene.instantiate()
	print("NAV_TEST: instantiated in ", Time.get_ticks_msec() - t0, "ms")
	root.add_child(inst)
	print("NAV_TEST: added to tree in ", Time.get_ticks_msec() - t0, "ms")
	await process_frame
	print("NAV_TEST: frame 2 done", Time.get_ticks_msec() - t0, "ms")
	await process_frame
	print("NAV_TEST: frame 3 done", Time.get_ticks_msec() - t0, "ms")
	var details: Node = inst.get_node_or_null("HouseDetails")
	print("NAV_TEST: HouseDetails children=", details.get_child_count() if details != null else -1)
	print("NAV_TEST: quitting")
	quit()
