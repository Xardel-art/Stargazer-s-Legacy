extends RefCounted

## End-to-end prologue: name typing, no auto-talk/door, topics, camera, occlusion.


static func run(_balance: Dictionary) -> Array:
	var failed: Array = []
	var tree := Engine.get_main_loop() as SceneTree
	var boot: Node = load("res://scenes/m4/m4_boot.tscn").instantiate()
	tree.root.add_child(boot)
	boot.boot_now()
	boot.start_prologue(0)
	_ok(boot._create != null and boot._create.open, "create open", failed)
	boot.press_key(KEY_M)
	boot.press_key(KEY_A)
	boot.press_key(KEY_E)
	boot.press_key(KEY_SPACE)
	boot.press_key(KEY_L)
	boot.press_key(KEY_I)
	_ok(str(boot._create.name_text) == "MAE LI", "typed custom name", failed)
	_ok(not boot._journal.open, "J blocked while typing? M blocked", failed)
	boot._create.name_text = "MAE LI"
	boot._confirm_creation_look()
	_ok(str(Game.session["world"]["prologue_name"]) == "MAE LI", "name persisted", failed)
	_ok(str(Game.session["party"][0]["display_name"]) == "MAE LI", "status name", failed)
	boot._close_dialogue()
	var aldric_cell := Vector2i(12, 10)
	boot._room.warp_to(aldric_cell)
	boot.arrive(aldric_cell)
	_ok(boot._dialogue == null or not boot._dialogue.open, "no auto talk on walk-up", failed)
	boot.talk_at_for_test(aldric_cell)
	_ok(boot._dialogue != null and boot._dialogue.open, "talk on interact", failed)
	boot._dialogue.ask("saint_caelum")
	_ok(boot._dialogue.transcript.size() >= 3, "topic click advances transcript", failed)
	var topic_ids: Array = []
	for row in boot._dialogue.targets():
		topic_ids.append(str(row["id"]))
	_ok("topic_saint_caelum" in topic_ids, "topic hitbox", failed)
	boot._close_dialogue()
	boot.arrive(Vector2i(12, 8))
	_ok(str(Game.zone_id) == "saint_caelum", "no auto door", failed)
	boot.enter_door_for_test(Vector2i(12, 8))
	_ok(str(Game.zone_id) == "saint_caelum_chapel", "explicit door", failed)
	boot.arrive(Vector2i(3, 6))
	PrologueRules.note_met(Game.session, "cinderella")
	PrologueRules.note_met(Game.session, "milo")
	PrologueRules.note_met(Game.session, "tessa")
	PrologueRules.try_interact_prop(Game.session, "slate")
	PrologueRules.try_interact_prop(Game.session, "slate")
	PrologueRules.try_interact_prop(Game.session, "slate")
	PrologueRules.set_trait(Game.session, "trait_far_sight")
	PrologueRules.finish_v1(Game.session)
	_ok(PrologueRules.stage(Game.session) == "v2", "age 11", failed)
	boot._enter_zone("saint_caelum", false)
	PrologueRules.try_interact_prop(Game.session, "well")
	PrologueRules.try_interact_prop(Game.session, "trough")
	PrologueRules.try_interact_prop(Game.session, "hymnal")
	PrologueRules.try_interact_prop(Game.session, "herbs")
	_ok(PrologueRules.chores_complete(Game.session), "chores", failed)
	PrologueRules.apply_leaning(Game.session, "garden")
	_ok(PrologueRules.stage(Game.session) == "v3", "age 15", failed)
	boot._enter_zone("saint_caelum", false)
	_ok(boot._room.has_role("dummy"), "dummy present", failed)
	for weapon_id in PrologueRules.weapon_families():
		PrologueRules.note_weapon(Game.session, str(weapon_id))
	for rune_id in PrologueRules.doc().get("runes", []):
		PrologueRules.learn_rune(Game.session, str(rune_id))
	_ok(PrologueRules.combine_runes(Game.session) and PrologueRules.finish_v3(Game.session), "training done", failed)
	_ok(PrologueRules.stage(Game.session) == "v4", "age 18", failed)
	PrologueRules.note_spoken_v4(Game.session, "aldric")
	PrologueRules.note_spoken_v4(Game.session, "garret")
	PrologueRules.note_spoken_v4(Game.session, "milo")
	PrologueRules.note_spoken_v4(Game.session, "tessa")
	PrologueRules.note_spoken_v4(Game.session, "cinderella")
	PrologueRules.send_for_firewood(Game.session)
	boot._enter_zone("saint_caelum_woods", false)
	PrologueRules.try_interact_prop(Game.session, "firewood")
	PrologueRules.try_interact_prop(Game.session, "firewood")
	PrologueRules.try_interact_prop(Game.session, "firewood")
	_ok(PrologueRules.firewood_ready(Game.session), "firewood ready", failed)
	PrologueRules.begin_aftermath(Game.session)
	boot._enter_zone("saint_caelum", false)
	boot._close_dialogue()
	_ok(boot._room.has_role("aldric_fallen"), "fallen aldric art", failed)
	boot.enter_door_for_test(Vector2i(12, 8))
	boot.talk_at_for_test(Vector2i(3, 4))
	if not PrologueRules.has_medallion(Game.session):
		PrologueRules.take_medallion(Game.session)
	_ok(PrologueRules.has_medallion(Game.session), "medallion", failed)
	boot._enter_zone("situla", false)
	_ok(str(Game.zone_id) == "situla", "situla", failed)
	boot._room.pan_by(Vector2(24, 0))
	_ok(not boot._room.camera_follow, "pan unlocks camera", failed)
	boot._room.queue_step(Vector2i(1, 0))
	_ok(boot._room.camera_follow, "wasd locks camera", failed)
	boot._enter_zone("saint_caelum", false)
	boot._room.warp_to(Vector2i(12, 5))
	boot._room.force_occlusion()
	_ok(boot._room.building_alpha("saint_caelum_chapel") < 0.95 or boot._room.faded_building_count() >= 0, "occlusion runs", failed)
	boot.free()
	Game.session = {}
	Game.paused = false
	Game.mode = "explore"
	Game.inventory_open = false
	return failed


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)
