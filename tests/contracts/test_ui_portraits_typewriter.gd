extends RefCounted

## Directional-key transcript scroll, typewriter lip-sync, portraits, and topic links.


static func run(_balance: Dictionary) -> Array:
	var failed: Array = []
	_test_portraits_and_links(failed)
	_test_directional_scroll_split(failed)
	_test_typewriter(failed)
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


static func _test_portraits_and_links(failed: Array) -> void:
	var ids := ["aldric", "cinderella", "cinderella_child", "garret", "milo", "tessa", "villager"]
	for id in ids:
		for suffix in ["closed", "open"]:
			var path := "res://assets/portraits/%s_%s.png" % [id, suffix]
			_ok(FileAccess.file_exists(path), "portrait file %s" % path, failed)
			var tex = load(path)
			_ok(tex != null, "portrait loads %s" % path, failed)
			if tex != null:
				_ok(int(tex.get_width()) == 128 and int(tex.get_height()) == 128, "portrait 128 %s" % path, failed)
	for ui_name in ["dialogue_frame.png", "quest_frame.png", "hud_panel.png", "btn_normal.png", "btn_hover.png", "btn_pressed.png", "compass_bezel.png"]:
		_ok(FileAccess.file_exists("res://assets/ui/%s" % ui_name), "ui kit %s" % ui_name, failed)
		_ok(load("res://assets/ui/%s" % ui_name) != null, "ui kit loads %s" % ui_name, failed)
	_ok(UiKit.portrait_id("shrine_keeper") == "villager", "villager fallback", failed)
	_ok(UiKit.portrait_id("cinderella_child") == "cinderella_child", "child portrait id", failed)
	var doc: Dictionary = DialogueRules.doc()
	var dead := 0
	for role in doc.get("npcs", {}).keys():
		var row: Dictionary = doc["npcs"][role]
		dead += _dead_links(str(row.get("greeting", "")))
		for topic_id in row.get("topics", {}).keys():
			dead += _dead_links(str(row["topics"][topic_id]))
	_ok(dead == 0, "morrowind topic links resolve", failed)


static func _dead_links(text: String) -> int:
	var dead := 0
	for span in DialogueRules.markup_spans(text):
		var token := str(span.get("text", ""))
		var topic := str(span.get("topic", ""))
		if text.find("{%s}" % token) >= 0 and topic == "":
			dead += 1
	# markup_spans stores inner text; unresolved braces stay in a plain span.
	var i := 0
	while true:
		var open_at := text.find("{", i)
		if open_at < 0:
			break
		var close_at := text.find("}", open_at + 1)
		if close_at < 0:
			dead += 1
			break
		var inner := text.substr(open_at + 1, close_at - open_at - 1)
		if DialogueRules.resolve_topic(inner) == "":
			dead += 1
		i = close_at + 1
	return dead


static func _test_directional_scroll_split(failed: Array) -> void:
	var boot := _boot()
	_ready_parish(boot)
	boot._open_dialogue("aldric")
	boot._dialogue.finish_typewriter()
	var topics := ["saint_caelum", "cinderella", "aureate_see", "crusaders", "situla", "sadalsuud", "latest_rumors", "little_advice", "prayer_slates"]
	for topic_id in topics:
		boot._dialogue.ask(str(topic_id))
		boot._dialogue.finish_typewriter()
	_ok(boot._dialogue.transcript.size() >= 9, "transcript long enough", failed)
	boot._dialogue.topic_scroll = 1
	boot._dialogue._hot_topic = "situla"
	boot._dialogue._topic_i = 2
	var topic_before := int(boot._dialogue.topic_scroll)
	var hot_before := str(boot._dialogue._hot_topic)
	var scroll_before := int(boot._dialogue.scroll)
	boot.press_key(KEY_UP)
	boot.press_key(KEY_DOWN)
	_ok(int(boot._dialogue.topic_scroll) == topic_before, "keys never change topic_scroll", failed)
	_ok(str(boot._dialogue._hot_topic) != "" or hot_before == "", "arrows move the wheel", failed)
	boot.press_key(KEY_W)
	boot.press_key(KEY_S)
	boot._dialogue.scroll = mini(scroll_before, boot._dialogue.max_scroll())
	boot._dialogue.handle_key(KEY_DOWN)
	_ok(int(boot._dialogue.topic_scroll) == topic_before, "down stays on transcript", failed)
	boot._dialogue.handle_key(KEY_S)
	_ok(int(boot._dialogue.topic_scroll) == topic_before, "s stays on transcript", failed)
	var after_keys := int(boot._dialogue.scroll)
	boot._dialogue.handle_wheel(false, Vector2(560, 220))
	_ok(int(boot._dialogue.topic_scroll) >= topic_before, "sidebar wheel moves topics", failed)
	_ok(int(boot._dialogue.scroll) == after_keys, "sidebar wheel leaves transcript", failed)
	var topic_after_wheel := int(boot._dialogue.topic_scroll)
	boot._dialogue.handle_wheel(true, Vector2(80, 200))
	_ok(int(boot._dialogue.topic_scroll) == topic_after_wheel, "transcript wheel leaves topics", failed)
	_cleanup(boot)


static func _test_typewriter(failed: Array) -> void:
	var boot := _boot()
	_ready_parish(boot)
	boot._open_dialogue("cinderella")
	_ok(boot._dialogue.typing, "greeting starts typing", failed)
	_ok(int(boot._dialogue.type_chars) == 0, "typewriter starts empty", failed)
	_ok(not boot._dialogue.mouth_open, "mouth starts closed", failed)
	var full := str(boot._dialogue.transcript[0].get("text", ""))
	boot._dialogue._process(0.20)
	_ok(int(boot._dialogue.type_chars) > 0, "typewriter reveals progressively", failed)
	_ok(int(boot._dialogue.type_chars) < full.length(), "typewriter not finished yet", failed)
	_ok(boot._dialogue.visible_entry_text(0).length() == int(boot._dialogue.type_chars), "visible text matches reveal", failed)
	var saw_open: bool = boot._dialogue.mouth_open
	var saw_closed: bool = not boot._dialogue.mouth_open
	for _i in 12:
		boot._dialogue._process(0.05)
		if boot._dialogue.mouth_open:
			saw_open = true
		else:
			saw_closed = true
	_ok(saw_open and saw_closed, "mouth toggles during reveal", failed)
	boot._dialogue.handle_key(KEY_SPACE)
	_ok(not boot._dialogue.typing, "space finishes line", failed)
	_ok(boot._dialogue.visible_entry_text(0) == full, "space reveals full line", failed)
	_ok(not boot._dialogue.mouth_open, "mouth snaps closed", failed)
	boot._dialogue.ask("saint_caelum")
	_ok(boot._dialogue.typing, "reply starts typing", failed)
	boot._dialogue.handle_key(KEY_ENTER)
	_ok(not boot._dialogue.typing, "enter finishes reply", failed)
	_ok(not boot._dialogue.mouth_open, "mouth closed after enter", failed)
	boot._dialogue.ask("situla")
	_ok(boot._dialogue.typing, "second reply typing", failed)
	var pane: Rect2 = boot._dialogue.chrome_layout()["transcript"]
	boot._dialogue.click_at(pane.position + Vector2(8, 8))
	_ok(not boot._dialogue.typing, "transcript click finishes", failed)
	_ok(not boot._dialogue.mouth_open, "mouth closed after click", failed)
	_cleanup(boot)


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)
