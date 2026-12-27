extends RefCounted

## Pass 2 QA: name typing, topic links, props, dialogue layout, walk-up safety.


static func run(_balance: Dictionary) -> Array:
	var failed: Array = []
	_audit_topics(failed)
	_ok(WorldLook.person_path("slate") == "", "slate is not a person", failed)
	_ok(WorldLook.parish_prop_path("slate").ends_with("parish_slate.png"), "slate prop path", failed)
	_ok(WorldLook.parish_prop_path("dummy").ends_with("parish_dummy.png"), "dummy prop path", failed)
	_ok(WorldLook.parish_prop_path("willow_beam").ends_with("parish_willow_beam.png"), "willow beam path", failed)
	_ok(FileAccess.file_exists("res://assets/art/aquarius/props/parish_dummy.png"), "dummy art", failed)
	_ok(FileAccess.file_exists("res://assets/art/aquarius/props/parish_willow_beam.png"), "beam art", failed)
	var tree := Engine.get_main_loop() as SceneTree
	var boot: Node = load("res://scenes/m4/m4_boot.tscn").instantiate()
	tree.root.add_child(boot)
	boot.boot_now()
	boot.start_prologue(0)
	_ok(boot._create != null and boot._create.open, "create open", failed)
	_ok(str(boot._create.name_text) == "", "name starts empty", failed)
	for key in [KEY_J, KEY_O, KEY_SPACE, KEY_A, KEY_N, KEY_MINUS, KEY_L, KEY_E, KEY_E]:
		boot.press_key(key)
	_ok(str(boot._create.name_text) == "JO AN-LEE", "typed J space hyphen", failed)
	_ok(not str(boot._create.name_text).begins_with("ROWAN"), "rowan not prepended", failed)
	_ok(not boot._journal.open, "J typed into name", failed)
	boot.press_key(KEY_BACKSPACE)
	_ok(str(boot._create.name_text) == "JO AN-LE", "backspace", failed)
	boot._create.name_text = "JO AN-LEE"
	boot._confirm_creation_look()
	_ok(str(Game.session["world"]["prologue_name"]) == "JO AN-LEE", "name saved", failed)
	_ok(boot._dialogue != null and boot._dialogue.open, "aldric after create", failed)
	var greet_blob := ""
	for entry in boot._dialogue.transcript:
		greet_blob += str(entry.get("text", ""))
	_ok(greet_blob.contains("JO AN-LEE"), "aldric uses chosen name", failed)
	_ok(not greet_blob.contains("Tell me what name") and not greet_blob.contains("name you want kept"), "does not re-ask name", failed)
	var layout: Array = boot._dialogue.sidebar_layout()
	var topic_rects: Array = []
	for row in boot._dialogue.targets():
		if str(row["id"]).begins_with("topic_"):
			topic_rects.append(row["rect"])
	_ok(topic_rects.size() >= 1, "topic hitboxes", failed)
	var aligned := false
	for row in layout:
		if str(row.get("id", "")).begins_with("topic_"):
			for rect in topic_rects:
				if rect == row["rect"]:
					aligned = true
	_ok(aligned, "draw and hitboxes share layout", failed)
	boot._close_dialogue()
	boot._room.warp_to(Vector2i(12, 10))
	boot.arrive(Vector2i(12, 10))
	_ok(boot._dialogue == null or not boot._dialogue.open, "walk-up does not talk", failed)
	boot.arrive(Vector2i(12, 8))
	_ok(str(Game.zone_id) == "saint_caelum", "walk-up does not enter door", failed)
	boot.arrive(Vector2i(11, 23))
	_ok(str(Game.zone_id) == "saint_caelum", "south exit gated in v1", failed)
	_ok(boot._room.has_role("slate") or boot._room.has_role("loaf"), "parish props placed", failed)
	boot.free()
	Game.session = {}
	Game.paused = false
	Game.mode = "explore"
	Game.inventory_open = false
	return failed


static func _audit_topics(failed: Array) -> void:
	var doc: Dictionary = DialogueRules.doc()
	var npcs: Dictionary = doc.get("npcs", {})
	for role in npcs.keys():
		var row: Dictionary = npcs[role]
		_check_links(str(role), str(row.get("greeting", "")), row, failed)
		var topics: Dictionary = row.get("topics", {})
		for topic_id in topics.keys():
			_check_links(str(role), str(topics[topic_id]), row, failed)


static func _check_links(role: String, text: String, row: Dictionary, failed: Array) -> void:
	for span in DialogueRules.markup_spans(text):
		var topic := str(span.get("topic", ""))
		if topic == "":
			continue
		if not row.get("topics", {}).has(topic):
			failed.append("%s links missing topic %s" % [role, topic])


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)
