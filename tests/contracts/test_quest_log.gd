extends RefCounted

## J Quest Log, tracker, and prologue objective updates.


static func run(_balance: Dictionary) -> Array:
	var failed: Array = []
	_ok(FileAccess.file_exists("res://data/aquarius/quests.json"), "quest data", failed)
	_ok(QuestRules.doc().get("quests", []).size() >= 5, "quest count", failed)
	var tree := Engine.get_main_loop() as SceneTree
	var boot: Node = load("res://scenes/m4/m4_boot.tscn").instantiate()
	tree.root.add_child(boot)
	boot.boot_now()
	boot.start_prologue(0)
	_ok(boot._create != null and boot._create.open, "age 6 create open", failed)
	boot._create.name_text = "LENA"
	boot._create.hair_style = "TIED"
	boot._create.hair_color = "AUBURN"
	boot._create.skin = "OLIVE"
	boot._create.tunic = "REED CLOAK"
	boot._confirm_creation_look()
	_ok(str(Game.session["world"]["prologue_name"]) == "LENA", "custom name", failed)
	_ok(str(Game.session["world"]["prologue_tunic"]) == "REED CLOAK", "tunic saved", failed)
	_ok(not boot._create.open, "create closed", failed)
	boot._close_dialogue()
	boot.press_key(KEY_J)
	_ok(str(boot._chrome.mode) == "inventory" and int(boot._chrome.tab) == GameWindow.TAB_QUESTS, "j opens log", failed)
	var snap: Dictionary = QuestRules.snapshot(Game.session, "saint_caelum")
	_ok(str(snap.get("header", "")).contains("Saint-Caelum") or str(snap.get("header", "")).contains("Parish"), "header place", failed)
	_ok(str(snap.get("header", "")).contains("Age 6"), "header age", failed)
	_ok((snap.get("active", []) as Array).size() >= 1, "active quests", failed)
	_ok(str(snap.get("tracker", [""])[0]) != "", "tracker line", failed)
	boot.press_key(KEY_ESCAPE)
	_ok(str(boot._chrome.mode) == "", "esc closes log", failed)
	boot.press_key(KEY_J)
	boot.click_at(boot._chrome.target_center("close"))
	_ok(str(boot._chrome.mode) == "", "x closes log", failed)
	PrologueRules.try_interact_prop(Game.session, "slate")
	PrologueRules.try_interact_prop(Game.session, "slate")
	PrologueRules.try_interact_prop(Game.session, "slate")
	_ok(bool(Game.session["world"]["kindness_done"]), "slates kindness", failed)
	PrologueRules.finish_v1(Game.session)
	PrologueRules.try_interact_prop(Game.session, "well")
	_ok(str(Game.session["world"]["carrying"]) == "bucket", "drew water", failed)
	PrologueRules.try_interact_prop(Game.session, "trough")
	PrologueRules.try_interact_prop(Game.session, "hymnal")
	PrologueRules.try_interact_prop(Game.session, "herbs")
	_ok(PrologueRules.chores_complete(Game.session), "three chores", failed)
	var chores: Dictionary = QuestRules.snapshot(Game.session, "saint_caelum")
	_ok(str(chores.get("header", "")).contains("Age 11"), "age 11 header", failed)
	boot.free()
	Game.session = {}
	Game.paused = false
	Game.mode = "explore"
	Game.inventory_open = false
	return failed


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)
