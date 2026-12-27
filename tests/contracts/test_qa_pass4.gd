extends RefCounted

## Dialogue autoscroll, free camera pan, and the Saint-Caelum forest path.


static func run(_balance: Dictionary) -> Array:
	var failed: Array = []
	_test_dialogue_autoscroll(failed)
	_test_camera_pan(failed)
	_test_forest_path(failed)
	return failed


static func _boot() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	var boot: Node = load("res://scenes/m4/m4_boot.tscn").instantiate()
	tree.root.add_child(boot)
	boot.boot_now()
	return boot


static func _cleanup(boot: Node) -> void:
	boot.free()
	Game.session = {}
	Game.paused = false
	Game.mode = "explore"
	Game.inventory_open = false


static func _ready_parish(boot: Node) -> void:
	boot.start_prologue(0)
	if boot._create != null and boot._create.open:
		boot._create.name_text = "ROWAN"
		boot._confirm_creation_look()
	boot._close_dialogue()
	Game.inventory_open = false
	Game.paused = false


static func _test_dialogue_autoscroll(failed: Array) -> void:
	var boot := _boot()
	_ready_parish(boot)
	boot._open_dialogue("aldric")
	_ok(boot._dialogue != null and boot._dialogue.open, "dialogue open", failed)
	boot._dialogue.finish_typewriter()
	_ok(int(boot._dialogue.scroll) == 0, "greeting starts at top", failed)
	var topics := ["saint_caelum", "cinderella", "aureate_see", "crusaders", "situla", "sadalsuud", "latest_rumors", "little_advice"]
	for topic_id in topics:
		boot._dialogue.ask(str(topic_id))
		boot._dialogue.finish_typewriter()
	_ok(boot._dialogue.transcript.size() >= 9, "transcript overflowed", failed)
	_ok(int(boot._dialogue.scroll) > 0, "scroll advanced to latest", failed)
	_ok(boot._dialogue.latest_visible(), "latest response visible", failed)
	boot._dialogue.handle_wheel(true, Vector2(80, 200))
	_ok(int(boot._dialogue.scroll) >= 0, "transcript wheel stays clamped", failed)
	var topic_before := int(boot._dialogue.topic_scroll)
	boot._dialogue.handle_wheel(false, Vector2(560, 200))
	_ok(int(boot._dialogue.topic_scroll) >= topic_before, "sidebar wheel stays on topics", failed)
	_cleanup(boot)


static func _test_camera_pan(failed: Array) -> void:
	var boot := _boot()
	_ready_parish(boot)
	_ok(boot._room != null, "room ready", failed)
	_ok(not boot._room.camera_follow, "camera starts unlocked", failed)
	var before: Vector2 = boot._room.camera_center()
	boot._room.pan_by(Vector2(36, -20))
	var after_drag: Vector2 = boot._room.camera_center()
	_ok(after_drag != before, "drag pan moves camera", failed)
	_ok(not boot._room.camera_follow, "drag keeps camera unlocked", failed)
	boot._room.note_pointer(Vector2(4, 200))
	boot._room.apply_edge_pan(0.25)
	var after_edge: Vector2 = boot._room.camera_center()
	_ok(after_edge != after_drag, "edge pan moves camera", failed)
	_ok(not boot._room.camera_follow, "edge pan keeps camera unlocked", failed)
	boot._room.queue_step(Vector2i(1, 0))
	_ok(boot._room.camera_follow, "directional key locks follow", failed)
	boot._room.recenter_camera()
	_cleanup(boot)


static func _test_forest_path(failed: Array) -> void:
	var boot := _boot()
	_ready_parish(boot)
	_ok(boot._room.can_walk(Vector2i(16, 11)), "parish east path open", failed)
	_ok(boot._room.can_walk(Vector2i(20, 11)), "parish path reaches woods gate", failed)
	_ok(boot._room.can_walk(Vector2i(11, 20)), "parish south path open", failed)
	boot._enter_zone("saint_caelum_woods", false)
	_ok(str(Game.zone_id) == "saint_caelum_woods", "entered woods", failed)
	_ok(boot._room.can_walk(Vector2i(2, 10)), "woods spawn walkable", failed)
	_ok(boot._room.can_walk(Vector2i(8, 8)), "firewood spot walkable", failed)
	_ok(boot._room.can_walk(Vector2i(11, 11)), "willow beam walkable", failed)
	_ok(boot._room.can_walk(Vector2i(14, 12)), "east firewood walkable", failed)
	_ok(not boot._room.can_walk(Vector2i(0, 0)), "woods border stays framed", failed)
	var interior_trees := 0
	for y in range(1, 19):
		for x in range(1, 19):
			var ch := str(boot._room.char_at(Vector2i(x, y)))
			if ch == "T" or ch == "I":
				interior_trees += 1
	_ok(interior_trees == 0, "woods interior has no blocking trees", failed)
	_cleanup(boot)


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)
