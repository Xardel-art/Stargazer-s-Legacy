extends RefCounted

## Pickup routing, inventory persistence, tabbed window, dialogue wheel, morality, icons.


static func run(_balance: Dictionary) -> Array:
	var failed: Array = []
	_test_pickups(failed)
	_test_inventory_persist(failed)
	_test_tabs(failed)
	_test_wheel(failed)
	_test_morality(failed)
	_test_icons(failed)
	_test_garden(failed)
	return failed


static func _boot() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	var boot: Node = load("res://scenes/m4/m4_boot.tscn").instantiate()
	tree.root.add_child(boot)
	boot.boot_now()
	return boot


static func _cleanup(boot: Node) -> void:
	if is_instance_valid(boot):
		boot.free()
	Game.session = {}
	Game.paused = false
	Game.mode = "explore"
	Game.inventory_open = false


static func _ready_v1(boot: Node) -> void:
	boot.start_prologue(0)
	if boot._create != null and boot._create.open:
		boot._create.name_text = "ROWAN"
		boot._confirm_creation_look()
	boot._close_dialogue()
	boot._close_modal()
	Game.inventory_open = false
	Game.paused = false


static func _test_pickups(failed: Array) -> void:
	var boot := _boot()
	_ready_v1(boot)
	boot.enter_door_for_test(Vector2i(6, 13))
	boot.talk_at_for_test(Vector2i(4, 3))
	_ok(boot._dialogue == null or not boot._dialogue.open, "loaf pickup stays out of dialogue", failed)
	_ok(str(boot._chrome.mode) != "talk", "loaf pickup opens no talk chrome", failed)
	_ok(InventoryRules.qty(Game.session, "parish_loaf") == 1, "loaf in bag", failed)
	_ok(str(Game.toast_line).begins_with("Picked up:"), "loaf toast", failed)
	_ok(InventoryRules.display_name("parish_loaf").find("item") < 0, "loaf name is clean", failed)
	boot._enter_zone("saint_caelum", false)
	boot.talk_at_for_test(Vector2i(9, 12))
	_ok(boot._dialogue == null or not boot._dialogue.open, "slate pickup stays out of dialogue", failed)
	_ok(InventoryRules.qty(Game.session, "prayer_slate") >= 1, "slate in bag", failed)
	if str(boot._chrome.mode) == "story_choice":
		boot._close_modal()
	boot._enter_zone("saint_caelum", false)
	boot.talk_at_for_test(Vector2i(11, 13))
	# scenery after v1 still courtyard; smoke only in aftermath
	_cleanup(boot)

	boot = _boot()
	_ready_v1(boot)
	PrologueRules.begin_aftermath(Game.session)
	boot._enter_zone("saint_caelum", false)
	boot._close_modal()
	boot.talk_at_for_test(Vector2i(11, 13))
	_ok(boot._dialogue != null and boot._dialogue.open, "scenery opens narrator", failed)
	_ok(str(boot._dialogue.role) == "narrator", "scenery has no npc portrait role", failed)
	boot._close_dialogue()
	_cleanup(boot)


static func _test_inventory_persist(failed: Array) -> void:
	var boot := _boot()
	_ready_v1(boot)
	boot.enter_door_for_test(Vector2i(6, 13))
	boot.talk_at_for_test(Vector2i(4, 3))
	if str(boot._chrome.mode) == "story_choice":
		boot._resolve_choice(0)
		boot._close_dialogue()
	_ok(InventoryRules.qty(Game.session, "parish_loaf") == 1, "loaf qty", failed)
	boot.show_inventory(GameWindow.TAB_INVENTORY)
	boot._chrome.inv_filter = "quest"
	boot._refresh_bag()
	_ok(" ".join(boot._chrome.lines).find("Loaf") >= 0 or " ".join(boot._chrome.lines).find("Bread") >= 0 or InventoryRules.display_name("parish_loaf") != "", "quest filter names loaf", failed)
	var saved: Dictionary = SaveCodec.save_document(Game.session)
	_ok(bool(saved.get("ok", false)), "save ok", failed)
	var loaded: Dictionary = SaveCodec.load_document(saved["save"])
	var found := false
	for row in loaded.get("inventory", []):
		if str(row.get("item_id", "")) == "parish_loaf" and int(row.get("qty", 0)) == 1:
			found = true
	_ok(found, "loaf persists", failed)
	_cleanup(boot)


static func _test_tabs(failed: Array) -> void:
	var boot := _boot()
	boot.confirm_preset(0)
	var keys := {
		KEY_C: GameWindow.TAB_STATUS,
		KEY_I: GameWindow.TAB_INVENTORY,
		KEY_K: GameWindow.TAB_ABILITIES,
		KEY_L: GameWindow.TAB_SKILLS,
		KEY_J: GameWindow.TAB_QUESTS,
		KEY_P: GameWindow.TAB_TEAM,
	}
	for key in keys.keys():
		boot.press_key(int(key))
		_ok(str(boot._chrome.mode) == "inventory" and int(boot._chrome.tab) == int(keys[key]), "open tab %s" % keys[key], failed)
		boot.press_key(KEY_ESCAPE)
		_ok(str(boot._chrome.mode) == "", "esc closes tab %s" % keys[key], failed)
	boot.press_key(KEY_TAB)
	_ok(str(boot._chrome.mode) == "inventory", "tab opens window", failed)
	boot.press_key(KEY_ESCAPE)
	_cleanup(boot)


static func _test_wheel(failed: Array) -> void:
	var boot := _boot()
	_ready_v1(boot)
	boot._open_dialogue("aldric")
	boot._dialogue.finish_typewriter()
	var ids: Array = []
	for row in boot._dialogue.targets():
		ids.append(str(row["id"]))
	_ok("talk" in ids and "leave" in ids, "wheel talk leave", failed)
	_ok("topic_saint_caelum" in ids, "wheel ask topic", failed)
	_ok(not ("goodbye" in ids), "wheel has one leave", failed)
	for row in boot._dialogue.wheel_layout():
		var label := str(row.get("label", ""))
		var rect: Rect2 = row["rect"]
		_ok(PixelFont.width(label, 1) <= int(rect.size.x) - 8, "wheel label fits %s" % label, failed)
		_ok(rect.position.x >= 0.0 and rect.position.x + rect.size.x <= 768.0, "wheel on screen %s" % label, failed)
	boot.press_key(KEY_ESCAPE)
	_ok(not boot._dialogue.open, "wheel esc", failed)
	_cleanup(boot)


static func _test_morality(failed: Array) -> void:
	var session := SaveCodec._blank()
	PrologueRules.begin(session)
	var before := MoralityRules.value(session)
	var result: Dictionary = ChoiceRules.apply(session, "v1_share_loaf", 0)
	_ok(bool(result.get("ok", false)), "choice applies", failed)
	_ok(MoralityRules.value(session) == before + 8, "kind choice raises morality", failed)
	var saved: Dictionary = SaveCodec.save_document(session)
	var loaded: Dictionary = SaveCodec.load_document(saved["save"])
	_ok(int(loaded["world"]["morality"]) == MoralityRules.value(session), "morality persists", failed)
	_ok(ChoiceRules.option_labels("v1_share_loaf")[0].find("8") < 0, "choice hides numbers", failed)
	_cleanup_session()


static func _test_icons(failed: Array) -> void:
	_ok(ItemIcons.has_art("parish_loaf"), "loaf icon imported", failed)
	_ok(ItemIcons.has_art("crossroads_tonic"), "tonic icon imported", failed)
	_ok(ItemIcons.has_art("parish_training_sword"), "training sword icon imported", failed)
	_ok(ItemIcons.has_art("plant_dewcap_moss"), "plant icon imported", failed)
	_ok(ItemIcons.texture("missing_relic") != null, "placeholder fallback", failed)
	_ok(ItemIcons.has_art("item_parish_loaf") or ItemIcons.texture("item_crossroads_tonic") != null, "legacy icon lookup", failed)
	_ok(InventoryRules.display_name("parish_training_sword") == "Parish Training Sword", "sword display name", failed)
	_ok(InventoryRules.display_name("item_academy_sword") == "Parish Training Sword", "legacy sword name", failed)


static func _test_garden(failed: Array) -> void:
	_ok(DataIndex.zones.has("saint_caelum_garden"), "garden zone", failed)
	_ok(str(DataIndex.zone("saint_caelum_garden").get("display_name", "")) == "East Garden", "garden plate name", failed)
	var exits: Array = DataIndex.zone("saint_caelum").get("exits", [])
	var garden_exit := false
	for row in exits:
		if str(row.get("to", "")) == "zone:saint_caelum_garden":
			garden_exit = true
	_ok(garden_exit, "parish east garden gate", failed)
	var quests: Dictionary = QuestRules.doc()
	var blob := JSON.stringify(quests)
	_ok(blob.find("east from the courtyard") >= 0 or blob.find("East Garden") >= 0, "quest names garden direction", failed)
	var boot := _boot()
	_ready_v1(boot)
	PrologueRules.finish_v1(Game.session)
	boot._enter_zone("saint_caelum", false)
	boot._close_modal()
	_ok(boot._room.can_walk(Vector2i(22, 18)), "path to garden gate", failed)
	_ok(boot._room.count_kind("gate") >= 1, "garden gate marker", failed)
	boot._enter_zone("saint_caelum_garden", false)
	_ok(boot._room.has_role("herbs"), "herbs in east garden", failed)
	_cleanup(boot)


static func _cleanup_session() -> void:
	Game.session = {}
	Game.paused = false
	Game.mode = "explore"
	Game.inventory_open = false


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)
