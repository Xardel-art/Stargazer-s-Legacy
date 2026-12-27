extends RefCounted

## Four-vignette Saint-Caelum prologue, medallion quest, and Aquarius chart.


static func run(_balance: Dictionary) -> Array:
	var failed: Array = []
	_ok(DataIndex.zones.has("saint_caelum"), "parish zone", failed)
	_ok(DataIndex.zones.has("saint_caelum_chapel") and DataIndex.zones.has("saint_caelum_dormitory"), "parish interiors", failed)
	_ok(int(DataIndex.zone("saint_caelum_chapel")["size"]["w"]) == 7, "chapel 7x7", failed)
	_ok(int(DataIndex.zone("saint_caelum_dormitory")["size"]["h"]) == 7, "dorm 7x7", failed)
	_ok(FileAccess.file_exists("res://assets/art/aquarius/characters/aldric_front.png"), "aldric sprite", failed)
	_ok(FileAccess.file_exists("res://assets/art/aquarius/characters/garret_front.png"), "garret sprite", failed)
	_ok(FileAccess.file_exists("res://assets/art/aquarius/characters/cinderella_front.png"), "cinderella sprite", failed)
	_ok(FileAccess.file_exists("res://assets/art/aquarius/characters/milo_front.png"), "milo sprite", failed)
	_ok(FileAccess.file_exists("res://assets/art/aquarius/characters/tessa_front.png"), "tessa sprite", failed)
	_ok(FileAccess.file_exists("res://assets/art/aquarius/buildings/saint_caelum_chapel_large.png"), "chapel art", failed)
	_ok(PrologueRules.weapon_families().size() == 9, "nine weapon families", failed)
	_ok(PrologueRules.doc()["runes"].size() == 3, "three runes", failed)
	_ok(str(PrologueRules.doc()["combo_id"]) == "combo_fire_shape", "rune combination", failed)
	_ok(AquariusRules.star_settlements().size() == 9, "nine stars", failed)
	for star_id in ["sadalsuud", "situla", "sadalmelik", "skat", "sadachbia", "albali", "ancha", "bunda", "hydor"]:
		_ok(not AquariusRules.area(star_id).is_empty(), "star %s" % star_id, failed)
		_ok(AquariusRules.settlement_lore(star_id) != "", "lore %s" % star_id, failed)
	_ok(AquariusRules.map_doc()["biomes"].size() == 4, "four biomes", failed)
	_ok(AquariusRules.map_doc()["dungeons"].size() == 4, "four dungeons", failed)
	var tree := Engine.get_main_loop() as SceneTree
	var boot: Node = load("res://scenes/m4/m4_boot.tscn").instantiate()
	tree.root.add_child(boot)
	boot.boot_now()
	_ok(boot._chrome != null, "boot", failed)
	if boot._chrome == null:
		boot.free()
		return failed
	var ids: Array = []
	for row in boot._chrome.targets():
		ids.append(str(row["id"]))
	_ok("begin_prologue" in ids and "skip_situla" in ids, "new game options", failed)
	boot.start_prologue(0)
	_ok(str(Game.zone_id) == "saint_caelum", "prologue starts at parish", failed)
	_ok(PrologueRules.stage(Game.session) == "v1", "vignette 1", failed)
	_ok(int(Game.session["world"]["prologue_age"]) == 6, "age 6", failed)
	_ok(boot._room.has_role("aldric") and boot._room.has_role("cinderella_child"), "age 6 cast", failed)
	_ok(boot._room.has_role("milo") and boot._room.has_role("tessa") and boot._room.has_role("garret"), "orphans and garret", failed)
	_ok(boot._room.get_node_or_null("Floors/AquariusTerrain") != null, "parish layered terrain", failed)
	boot.arrive(Vector2i(12, 8))
	_ok(str(Game.zone_id) == "saint_caelum", "walking onto a door does not enter", failed)
	boot.enter_door_for_test(Vector2i(12, 8))
	_ok(str(Game.zone_id) == "saint_caelum_chapel", "chapel door", failed)
	boot.arrive(Vector2i(3, 6))
	_ok(str(Game.zone_id) == "saint_caelum", "chapel exit", failed)
	boot.enter_door_for_test(Vector2i(6, 13))
	_ok(str(Game.zone_id) == "saint_caelum_dormitory", "dorm door", failed)
	boot.arrive(Vector2i(3, 6))
	_ok(str(Game.zone_id) == "saint_caelum", "dorm exit", failed)
	PrologueRules.choose_name(Game.session, "ROWAN")
	PrologueRules.choose_look(Game.session, "PARISH LINEN")
	PrologueRules.set_trait(Game.session, "trait_far_sight")
	PrologueRules.finish_v1(Game.session)
	_ok(PrologueRules.stage(Game.session) == "v2" and int(Game.session["world"]["prologue_age"]) == 11, "vignette 2", failed)
	PrologueRules.apply_leaning(Game.session, "creek")
	_ok(PrologueRules.stage(Game.session) == "v3" and int(Game.session["world"]["prologue_age"]) == 15, "vignette 3", failed)
	_ok(str(Game.session["world"]["prologue_leaning"]) == "creek", "creek leaning", failed)
	boot._enter_zone("saint_caelum", false)
	_ok(boot._room.has_role("dummy"), "sparring dummy", failed)
	for weapon_id in PrologueRules.weapon_families():
		PrologueRules.note_weapon(Game.session, str(weapon_id))
	_ok(PrologueRules.weapons_complete(Game.session), "all weapon families", failed)
	for rune_id in PrologueRules.doc()["runes"]:
		PrologueRules.learn_rune(Game.session, str(rune_id))
	_ok(PrologueRules.runes_complete(Game.session), "three runes learned", failed)
	_ok(PrologueRules.combine_runes(Game.session), "rune combination", failed)
	_ok("combo_fire_shape" in Game.session["party"][0].get("combinations", []), "fireball known", failed)
	_ok(PrologueRules.finish_v3(Game.session), "vignette 3 done", failed)
	_ok(PrologueRules.stage(Game.session) == "v4" and int(Game.session["world"]["prologue_age"]) == 18, "vignette 4", failed)
	PrologueRules.send_for_firewood(Game.session)
	boot._enter_zone("saint_caelum_woods", false)
	_ok(str(Game.zone_id) == "saint_caelum_woods", "firewood woods", failed)
	_ok(boot._room.has_role("firewood"), "firewood bundle", failed)
	PrologueRules.gather_firewood(Game.session)
	PrologueRules.begin_aftermath(Game.session)
	boot._enter_zone("saint_caelum", false)
	_ok(PrologueRules.parish_ruined(Game.session), "parish ruined", failed)
	_ok(not boot._room.has_role("cinderella"), "cinderella gone", failed)
	_ok(boot._room.has_role("smoke") and boot._room.has_role("aldric_fallen"), "aftermath marks", failed)
	_ok(FileAccess.file_exists("res://assets/art/aquarius/characters/aldric_fallen.png"), "fallen aldric art", failed)
	boot.enter_door_for_test(Vector2i(12, 8))
	_ok(str(Game.zone_id) == "saint_caelum_chapel", "ruined chapel", failed)
	_ok(boot._room.has_role("medallion") or boot._room.has_role("aldric_fallen"), "medallion scene", failed)
	PrologueRules.take_medallion(Game.session)
	_ok(PrologueRules.has_medallion(Game.session), "medallion inventory", failed)
	_ok(PrologueRules.quest_started(Game.session), "ashes quest", failed)
	boot._enter_zone("situla", false)
	boot.set_clock_minutes(600)
	_ok(str(Game.zone_id) == "situla", "situla transition", failed)
	_ok(boot._room.has_role("sluicewright") and boot._room.has_role("cupbearer"), "situla still populated", failed)
	_ok(boot._room.has_role("shrine_keeper"), "situla shrine keeper", failed)
	var villager_lines: Array = PrologueRules.npc_lines("villager", Game.session)
	_ok(str(villager_lines[1]).contains("stamp") or str(villager_lines[1]).contains("brass"), "villager unknown motif", failed)
	var shrine_lines: Array = PrologueRules.npc_lines("shrine_keeper", Game.session)
	var shrine_blob := " ".join(shrine_lines)
	_ok(shrine_blob.contains("Skat") and shrine_blob.contains("Sadachbia"), "shrine keeper lore", failed)
	boot.press_key(KEY_M)
	boot._map.zoom(1)
	_ok(int(boot._map.tier) == 2, "kingdom chart", failed)
	boot._map.click_at(boot._map._area_pos("sadalmelik"))
	_ok(str(boot._map.note).contains("COMING NEXT") or str(boot._map.note).contains("ROAD SEALED"), "sealed road", failed)
	boot._map.close_map()
	boot.skip_to_situla(0)
	_ok(str(Game.zone_id) == "situla", "skip to situla", failed)
	_ok(PrologueRules.has_medallion(Game.session) and PrologueRules.quest_started(Game.session), "skip keeps quest", failed)
	boot.free()
	Game.session = {}
	Game.paused = false
	Game.mode = "explore"
	Game.inventory_open = false
	return failed


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)
