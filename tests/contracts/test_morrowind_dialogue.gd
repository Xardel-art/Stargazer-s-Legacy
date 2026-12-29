extends RefCounted

## Morrowind two-pane dialogue, topics, disposition, and medallion service.


static func run(_balance: Dictionary) -> Array:
	var failed: Array = []
	_ok(FileAccess.file_exists("res://data/aquarius/morrowind.json"), "morrowind data", failed)
	_ok(DialogueRules.npc("aldric").get("name", "") == "Father Aldric", "aldric npc", failed)
	_ok(DialogueRules.resolve_topic("Saint-Caelum") == "saint_caelum", "topic resolve", failed)
	var spans: Array = DialogueRules.markup_spans("Ask of {Saint-Caelum} and {Cinderella}.")
	var linked := 0
	for span in spans:
		if str(span.get("topic", "")) != "":
			linked += 1
	_ok(linked >= 2, "inline topics", failed)
	var tree := Engine.get_main_loop() as SceneTree
	var boot: Node = load("res://scenes/m4/m4_boot.tscn").instantiate()
	tree.root.add_child(boot)
	boot.boot_now()
	boot.start_prologue(0)
	boot._confirm_creation_look()
	boot._open_dialogue("aldric")
	_ok(boot._dialogue != null and boot._dialogue.open, "dialogue open", failed)
	boot._dialogue.finish_typewriter()
	_ok(str(boot._chrome.mode) == "talk", "talk mode", failed)
	var ids: Array = []
	for row in boot._dialogue.targets():
		ids.append(str(row["id"]))
	_ok("close" in ids, "close", failed)
	_ok("talk" in ids and "leave" in ids, "wheel talk and leave", failed)
	_ok(not ("goodbye" in ids), "no duplicate leave", failed)
	_ok(DialogueRules.disposition(Game.session, "aldric") >= 0, "disposition", failed)
	var topics: Array = DialogueRules.visible_topics(Game.session, "aldric")
	_ok(topics.size() >= 1, "discovered topics", failed)
	boot._dialogue.ask("saint_caelum")
	boot._dialogue.finish_typewriter()
	_ok(boot._dialogue.transcript.size() >= 3, "topic answer appended", failed)
	var keyword_hit := false
	for row in boot._dialogue.targets():
		if str(row["id"]).begins_with("key_") or str(row["id"]).begins_with("topic_"):
			keyword_hit = true
	_ok(keyword_hit, "clickable topics", failed)
	boot.press_key(KEY_ESCAPE)
	_ok(not boot._dialogue.open, "enter goodbye", failed)
	boot.skip_to_situla(0)
	boot._open_dialogue("shrine_keeper")
	boot._dialogue.finish_typewriter()
	_ok(boot._dialogue.open, "shrine talk", failed)
	var services: Array = DialogueRules.services(Game.session, "shrine_keeper")
	var show := false
	for svc in services:
		if str(svc.get("id", "")) == "show_medallion":
			show = true
	_ok(show, "show medallion service", failed)
	boot._dialogue.ask("blackened_medallion")
	var blob := ""
	for entry in boot._dialogue.transcript:
		blob += str(entry.get("text", ""))
	_ok(blob.contains("Skat") or blob.contains("Sadachbia") or blob.contains("brass"), "medallion lore", failed)
	boot._close_dialogue()
	boot.free()
	Game.session = {}
	Game.paused = false
	Game.mode = "explore"
	Game.inventory_open = false
	return failed


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)
