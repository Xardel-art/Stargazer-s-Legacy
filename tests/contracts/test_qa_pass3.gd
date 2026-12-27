extends RefCounted

## Pass 3 QA: v3 order, remote clicks, interior exit, skip kit, journal guards.


static func run(_balance: Dictionary) -> Array:
	var failed: Array = []
	_test_v3_runes_before_weapons(failed)
	_test_practice_weapons_stay_temporary(failed)
	_test_skip_kit(failed)
	_test_remote_click_and_exit(failed)
	_test_journal_guards(failed)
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


static func _to_v3(boot: Node) -> void:
	boot.start_prologue(0)
	if boot._create != null and boot._create.open:
		boot._create.name_text = "ROWAN"
		boot._confirm_creation_look()
	boot._close_dialogue()
	PrologueRules.set_trait(Game.session, "trait_far_sight")
	PrologueRules.finish_v1(Game.session)
	PrologueRules.apply_leaning(Game.session, "garden")
	boot._enter_zone("saint_caelum", false)


static func _test_v3_runes_before_weapons(failed: Array) -> void:
	var boot := _boot()
	_to_v3(boot)
	_ok(PrologueRules.stage(Game.session) == "v3", "starts v3", failed)
	for rune_id in PrologueRules.doc().get("runes", []):
		PrologueRules.try_interact_prop(Game.session, "rune_%s" % str(rune_id))
	_ok(PrologueRules.runes_complete(Game.session), "runes before weapons", failed)
	boot._use_parish_prop_role("rune_ward")
	_ok(str(boot._chrome.mode) == "choice", "combo choice stays open", failed)
	_ok(boot._dialogue == null or not boot._dialogue.open, "combo choice closes dialogue", failed)
	boot._resolve_choice(0)
	_ok(bool(Game.session["world"].get("prologue_combo", false)), "combo learned first", failed)
	_ok(PrologueRules.stage(Game.session) == "v3", "combo alone does not finish v3", failed)
	_ok(not PrologueRules.finish_v3(Game.session), "finish_v3 waits for weapons", failed)
	boot._open_weapon_practice()
	_ok(str(boot._chrome.mode) == "choice", "weapon choice after combo", failed)
	_ok(boot._dialogue == null or not boot._dialogue.open, "weapon choice closes dialogue", failed)
	var weapons: Array = PrologueRules.weapon_families()
	for i in weapons.size():
		boot._open_weapon_practice()
		boot._resolve_choice(i)
	_ok(PrologueRules.weapons_complete(Game.session), "weapons after combo", failed)
	_ok(PrologueRules.stage(Game.session) == "v4", "runes-first still finishes v3", failed)
	_ok(int(Game.session["world"]["prologue_age"]) == 18, "age 18 after out-of-order v3", failed)
	_cleanup(boot)


static func _test_practice_weapons_stay_temporary(failed: Array) -> void:
	var boot := _boot()
	boot.start_prologue(0)
	var before: Array = Game.session["party"][0].get("weapons", []).duplicate()
	for weapon_id in PrologueRules.weapon_families():
		PrologueRules.note_weapon(Game.session, str(weapon_id))
	var pc: Dictionary = Game.session["party"][0]
	_ok(PrologueRules.weapons_complete(Game.session), "practice checklist complete", failed)
	_ok(str(pc.get("equipped_weapon", "")) == "sword", "practice keeps sword equipped", failed)
	_ok("unarmed" not in pc.get("weapons", []), "unarmed not granted", failed)
	_ok("axe" not in pc.get("weapons", []), "axe not granted", failed)
	_ok("warhammer" not in pc.get("weapons", []), "warhammer not granted", failed)
	_ok("bow" not in pc.get("weapons", []), "bow not granted", failed)
	_ok("staff" not in pc.get("weapons", []), "staff not granted", failed)
	_ok("sword" in pc.get("weapons", []), "starter sword kept", failed)
	for weapon_id in before:
		_ok(str(weapon_id) in pc.get("weapons", []), "kept starter %s" % str(weapon_id), failed)
	_cleanup(boot)


static func _test_skip_kit(failed: Array) -> void:
	var boot := _boot()
	var offered: Array = CreationCatalog.presets()
	var fresh: Dictionary = CreationCatalog.start_state(offered[0], Balance.data)
	var con_before := int(fresh["party"][0]["stats"].get("con", 0))
	boot.skip_to_situla(0)
	var pc: Dictionary = Game.session["party"][0]
	_ok(str(Game.zone_id) == "situla", "skip lands in situla", failed)
	_ok(str(pc.get("equipped_weapon", "")) == "sword", "skip equips sword", failed)
	_ok("sword" in pc.get("weapons", []), "skip grants sword", failed)
	_ok("fire" in pc.get("runes", []) and "shape" in pc.get("runes", []) and "ward" in pc.get("runes", []), "skip grants three runes", failed)
	_ok("combo_fire_shape" in pc.get("combinations", []), "skip grants fireball", failed)
	_ok((pc.get("traits", []) as Array).size() >= 1, "skip grants a trait", failed)
	_ok(int(pc["stats"].get("con", 0)) == con_before + 1, "skip grants +1 leaning stat", failed)
	_ok(PrologueRules.has_medallion(Game.session), "skip still grants medallion", failed)
	_cleanup(boot)


static func _test_remote_click_and_exit(failed: Array) -> void:
	var boot := _boot()
	boot.start_prologue(0)
	if boot._create != null and boot._create.open:
		boot._create.name_text = "ROWAN"
		boot._confirm_creation_look()
	boot._close_dialogue()
	boot._room.warp_to(Vector2i(12, 14))
	var aldric := Vector2i(12, 10)
	_ok(absi(boot._room.cell().x - aldric.x) + absi(boot._room.cell().y - aldric.y) >= 4, "aldric is 4+ tiles away", failed)
	boot.click_at(boot._room.virtual_from_cell(aldric))
	_ok(str(boot._pending_use) == "talk", "remote npc click queues talk", failed)
	_ok(boot._dialogue == null or not boot._dialogue.open, "remote npc click does not talk yet", failed)
	boot.arrive(Vector2i(12, 13))
	_ok(str(boot._pending_use) == "talk", "one step does not resolve talk", failed)
	_ok(boot._dialogue == null or not boot._dialogue.open, "one step does not open dialogue", failed)
	boot.press_key(KEY_W)
	_ok(str(boot._pending_use) == "", "directional key cancels pending talk", failed)
	boot.click_at(boot._room.virtual_from_cell(aldric))
	boot.arrive(Vector2i(12, 11))
	_ok(boot._dialogue != null and boot._dialogue.open, "talk fires on arrival", failed)
	boot._close_dialogue()
	boot._room.warp_to(Vector2i(12, 14))
	var door := Vector2i(12, 8)
	boot.click_at(boot._room.virtual_from_cell(door))
	_ok(str(boot._pending_use) == "door", "remote door click queues entry", failed)
	boot.arrive(Vector2i(12, 13))
	_ok(str(Game.zone_id) == "saint_caelum", "one step does not enter door", failed)
	_ok(str(boot._pending_use) == "door", "door stays pending after one step", failed)
	boot.arrive(Vector2i(12, 9))
	_ok(str(Game.zone_id) == "saint_caelum_chapel", "door fires on arrival", failed)
	boot._room.warp_to(Vector2i(3, 5))
	var rug := Vector2i(3, 6)
	_ok(boot._room.char_at(rug) == "X", "chapel exit rug", failed)
	boot.click_at(boot._room.virtual_from_cell(rug))
	_ok(str(Game.zone_id) == "saint_caelum", "adjacent X click exits chapel", failed)
	_cleanup(boot)


static func _test_journal_guards(failed: Array) -> void:
	var boot := _boot()
	boot.start_prologue(0)
	if boot._create != null and boot._create.open:
		boot._create.name_text = "ROWAN"
		boot._confirm_creation_look()
	boot._close_dialogue()
	boot._open_choice("prologue_trait", ["WATCH THE GATE", "CARRY THE WATER"])
	boot.press_key(KEY_J)
	_ok(boot._journal == null or not boot._journal.open, "J blocked during choice", failed)
	boot._close_modal()
	boot.show_combat()
	_ok(Game.mode == "combat", "combat started", failed)
	boot.press_key(KEY_J)
	_ok(boot._journal == null or not boot._journal.open, "J blocked during combat", failed)
	_cleanup(boot)


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)
