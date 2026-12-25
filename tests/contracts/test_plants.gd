extends RefCounted

## Plant roster, gather rules, save, and a valley smoke that keeps the fights.


static func run(balance: Dictionary) -> Array:
	var failed: Array = []
	_roster(balance, failed)
	_rules(balance, failed)
	_save(balance, failed)
	_scene(balance, failed)
	_clock(failed)
	return failed


static func _roster(balance: Dictionary, failed: Array) -> void:
	var doc = JSON.parse_string(FileAccess.get_file_as_string("res://data/plants.json"))
	var rows: Array = doc["plants"]
	_ok(rows.size() == 12, "twelve plants", failed)
	var ids := {}
	var expect := {
		"common": {"time": 1.0, "yield": [1, 2], "days": 1},
		"uncommon": {"time": 1.0, "yield": [1], "days": 2},
		"rare": {"time": 2.0, "yield": [1], "days": 3},
	}
	for row in rows:
		var plant_id := str(row["id"])
		_ok(not ids.has(plant_id), "unique %s" % plant_id, failed)
		ids[plant_id] = true
		var band: Dictionary = expect[str(row["rarity"])]
		_ok(is_equal_approx(float(row["gather_time"]), float(band["time"])), "time %s" % plant_id, failed)
		_ok(_same_yield(row["yield"], band["yield"]), "yield %s" % plant_id, failed)
		_ok(int(row["respawn_days"]) == int(band["days"]), "respawn %s" % plant_id, failed)
		_ok(int(row["value"]) >= 0 and WorldRules.toast_ok("+1 %s" % str(row["name"]), balance), "flat toast %s" % plant_id, failed)
		_ok(str(row["maps"][0]) != "", "map %s" % plant_id, failed)
	_ok(str(PlantRules.plant("riverglass_lily")["time_of_day"]) == "[dusk, night]" or _window_is_night("riverglass_lily"), "lily hours", failed)
	_ok(int(PlantRules.plant("runevine")["strain_on_gather"]) == 10, "runevine strain", failed)
	_ok(bool(PlantRules.plant("lantern_fungus")["noise"]) and not bool(PlantRules.plant("hearthroot")["noise"]), "fungus is loud", failed)
	_ok(str(PlantRules.plant("mantis_thorn_orchid")["guardian_id"]) == "razor_mantis", "orchid guard", failed)
	_ok(str(PlantRules.plant("heartbloom")["guardian_id"]) == "verdant_thorn_stag", "heartbloom guard", failed)
	_ok(int(PlantRules.plant("clotshade_mushroom")["strain_per_adjacent_tick"]) == 5, "clotshade tick", failed)
	_ok(int(PlantRules.plant("scholars_sage")["daily_cap"]) == 3, "garden cap", failed)
	var counts := {"academy_courtyard": 0, "crossroads": 0, "whispering_ford": 0, "ley_ruins": 0, "verdant_5a_outer": 0, "verdant_5b_heart": 0}
	for node in PlantRules.nodes():
		var map_id := str(node["map"])
		var flora := PlantRules.plant(str(node["plant_id"]))
		_ok(not flora.is_empty() and (flora["maps"] as Array).has(map_id), "node map %s" % node["id"], failed)
		if counts.has(map_id):
			counts[map_id] = int(counts[map_id]) + 1
		var reserved := _reserved(map_id)
		var key := "%d,%d" % [int(node["x"]), int(node["y"])]
		_ok(not reserved.has(key), "plant blocks %s %s" % [node["id"], key], failed)
		_ok(_walkable(map_id, int(node["x"]), int(node["y"])), "plant tile %s" % node["id"], failed)
	_ok(counts["academy_courtyard"] == 7 and counts["crossroads"] == 7, "hub nodes", failed)
	_ok(counts["whispering_ford"] == 6 and counts["ley_ruins"] == 4, "road nodes", failed)
	_ok(counts["verdant_5a_outer"] == 5 and counts["verdant_5b_heart"] == 3, "cluster nodes", failed)
	for guard in PlantRules.guardians():
		if not bool(guard.get("stub", false)):
			continue
		var key := "%d,%d" % [int(guard["x"]), int(guard["y"])]
		_ok(not _reserved(str(guard["map"])).has(key), "guardian blocks %s" % guard["id"], failed)


static func _same_yield(got: Array, want: Array) -> bool:
	if got.size() != want.size():
		return false
	for i in want.size():
		if int(got[i]) != int(want[i]):
			return false
	return true


static func _window_is_night(plant_id: String) -> bool:
	var window: Array = PlantRules.plant(plant_id)["time_of_day"]
	return window.has("dusk") and window.has("night") and window.size() == 2


static func _rules(balance: Dictionary, failed: Array) -> void:
	var state := SaveCodec._blank()
	var lily := PlantRules.node_by_id("plant_node_lily_1")
	var closed: Dictionary = PlantRules.begin_check(state, lily, Vector2i(5, 15), "DAY", [], false, balance)
	_ok(not bool(closed["ok"]) and str(closed["reason"]) == "time", "lily waits for dusk", failed)
	var open: Dictionary = PlantRules.begin_check(state, lily, Vector2i(5, 15), "DUSK", [], false, balance)
	_ok(bool(open["ok"]), "lily opens at dusk", failed)
	_ok(bool(PlantRules.begin_check(state, lily, Vector2i(5, 15), "night", [], false, balance)["ok"]), "lily opens at night", failed)
	var vine := PlantRules.node_by_id("plant_node_runevine_1")
	var picked: Dictionary = PlantRules.finish(state, vine, 0, balance)
	_ok(bool(picked["ok"]) and str(picked["toast"]) == "+1 Runevine", "runevine toast", failed)
	_ok(int(picked["state"]["party"][0]["strain"]) == 10, "runevine adds strain", failed)
	_ok(PlantRules.adjacent_strain("verdant_5b_heart", Vector2i(24, 6), state) == 5, "clotshade nearby", failed)
	_ok(PlantRules.adjacent_strain("verdant_5b_heart", Vector2i(2, 2), state) == 0, "clotshade far", failed)
	var watcher := {"x": 0, "y": 0, "facing": "n"}
	_ok(PlantRules.hears(Vector2i(5, 0), watcher, "day", false, false, balance), "noise in range", failed)
	_ok(not PlantRules.hears(Vector2i(6, 0), watcher, "day", false, false, balance), "noise out of range", failed)
	var alpha := {"x": 8, "y": 11, "facing": "sw", "guardian_id": "verdant_thorn_stag"}
	_ok(PlantRules.sees(Vector2i(7, 12), alpha, "DAY", false, true, balance), "alpha cone", failed)
	_ok(PlantRules.sees(Vector2i(9, 10), alpha, "DAY", false, true, balance), "alpha rear", failed)
	_ok(not PlantRules.sees(Vector2i(13, 7), alpha, "DAY", false, true, balance), "heartbloom is unseen", failed)
	var orchid := PlantRules.node_by_id("plant_node_orchid_1")
	var mantis: Array = [{"x": 20, "y": 12, "facing": "n", "guardian_id": "razor_mantis"}]
	var guarded: Dictionary = PlantRules.begin_check(state, orchid, Vector2i(20, 10), "DAY", mantis, false, balance)
	_ok(str(guarded["reason"]) == "guarded", "mantis sees the gather", failed)
	var hidden: Dictionary = PlantRules.begin_check(state, orchid, Vector2i(20, 15), "DAY", mantis, false, balance)
	_ok(bool(hidden["ok"]), "mantis misses the south side", failed)
	var heart := PlantRules.node_by_id("plant_node_heart_1")
	var stag: Array = [alpha]
	var locked: Dictionary = PlantRules.begin_check(state, heart, Vector2i(7, 12), "DAY", stag, false, balance)
	_ok(str(locked["reason"]) == "guarded", "stag locks heartbloom", failed)
	state["flags"]["alpha_cleared"] = true
	var freed: Dictionary = PlantRules.begin_check(state, heart, Vector2i(7, 12), "DAY", stag, false, balance)
	_ok(bool(freed["ok"]), "cleared stag unlocks heartbloom", failed)
	state["flags"]["alpha_cleared"] = false
	var moss := PlantRules.plant("dewcap_moss")
	_ok(PlantRules.roll_yield(moss, 0) == 1 and PlantRules.roll_yield(moss, 1) == 2, "common yield band", failed)
	var garden := SaveCodec._blank()
	for node_id in ["plant_node_sage_1", "plant_node_sage_2", "plant_node_sage_3"]:
		var step: Dictionary = PlantRules.finish(garden, PlantRules.node_by_id(node_id), 0, balance)
		_ok(bool(step["ok"]), "sage gather %s" % node_id, failed)
		garden = step["state"]
	var extra := {"id": "plant_node_sage_extra", "plant_id": "scholars_sage", "map": "academy_courtyard", "x": 3, "y": 3}
	var capped: Dictionary = PlantRules.begin_check(garden, extra, Vector2i(3, 4), "DAY", [], false, balance)
	_ok(str(capped["reason"]) == "cap", "garden cap holds", failed)
	var dew := PlantRules.node_by_id("plant_node_dewcap_1")
	var grew: Dictionary = PlantRules.finish(SaveCodec._blank(), dew, 0, balance)
	var now := int(grew["state"]["calendar"]["total_minutes"])
	_ok(not PlantRules.is_ready("plant_node_dewcap_1", grew["state"], now), "picked stays down", failed)
	grew["state"]["calendar"]["total_minutes"] = now + 1440
	var back: Dictionary = PlantRules.refresh_map(grew["state"], "academy_courtyard")
	_ok(PlantRules.is_ready("plant_node_dewcap_1", back, int(back["calendar"]["total_minutes"])), "respawn on map load", failed)


static func _save(balance: Dictionary, failed: Array) -> void:
	var done: Dictionary = PlantRules.finish(SaveCodec._blank(), PlantRules.node_by_id("plant_node_hearth_1"), 1, balance)
	var saved: Dictionary = SaveCodec.save_document(done["state"])
	var migrated: Dictionary = SaveCodec.migrate_save(saved["save"])
	_ok(bool(migrated["ok"]), "plant save loads", failed)
	var picked: Dictionary = migrated["save"]["world"]["plants"]["picked"]
	_ok(picked.has("plant_node_hearth_1") and int(picked["plant_node_hearth_1"]) > 0, "picked minute kept", failed)
	_ok(PlantRules.is_plant_item("plant_hearthroot"), "herb item id", failed)
	var bare: Dictionary = SaveCodec.save_document(SaveCodec._blank())
	bare["save"]["world"].erase("plants")
	var old: Dictionary = SaveCodec.migrate_save(bare["save"])
	_ok(typeof(old["save"]["world"]["plants"]) == TYPE_DICTIONARY, "old save grows an empty bed", failed)


static func _scene(balance: Dictionary, failed: Array) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var boot: Node = load("res://scenes/m4/m4_boot.tscn").instantiate()
	tree.root.add_child(boot)
	boot.boot_now()
	boot.confirm_preset(0)
	boot._enter_zone("academy_courtyard", false)
	_ok(boot._room.count_kind("plant") >= 7, "academy plants", failed)
	_ok(boot._room.count_kind("gate") >= 1 and boot._room.has_role("greeter"), "academy gate and greeter", failed)
	boot._room.warp_to(Vector2i(3, 2))
	var before := _qty("plant_dewcap_moss")
	boot.press_key(KEY_E)
	_ok(str(boot._gather_id) == "plant_node_dewcap_1", "gather starts", failed)
	boot._process(0.4)
	_ok(_qty("plant_dewcap_moss") == before, "gather is not instant", failed)
	boot._room.queue_step(Vector2i(1, 0))
	boot._process(0.1)
	_ok(str(boot._gather_id) == "" and _qty("plant_dewcap_moss") == before, "moving cancels", failed)
	boot._room.warp_to(Vector2i(3, 2))
	boot.press_key(KEY_E)
	boot._process(1.1)
	var gained := _qty("plant_dewcap_moss")
	_ok(gained >= 1 and gained <= 2, "dewcap yield", failed)
	_ok(str(Game.toast_line).begins_with("+") and str(Game.toast_line).find("Dewcap Moss") >= 0, "gather toast", failed)
	boot.show_inventory(4)
	_ok(int(boot._chrome.tab) == 4, "herbs tab", failed)
	var herb_line := " ".join(boot._chrome.lines)
	_ok(herb_line.find("Dewcap Moss") >= 0, "herbs lists the moss", failed)
	boot.show_inventory(0)
	boot.click_at(boot._chrome.target_center("tab_4"))
	_ok(int(boot._chrome.tab) == 4, "herbs click", failed)
	boot.show_inventory(0)
	_ok(" ".join(boot._chrome.lines).find("Dewcap") < 0, "satchel leaves herbs to their tab", failed)
	boot.handle_esc()
	boot._enter_zone("whispering_ford", false)
	_ok(boot._room.count_kind("foe") >= 3 and boot._room.count_kind("banner") >= 1, "ford fight still shows", failed)
	_ok(boot._room.count_kind("trigger") >= 1 and boot._room.count_kind("gate") >= 1, "ford trigger and gate", failed)
	_ok(boot._room.count_kind("plant") >= 4, "ford plants", failed)
	boot.arrive(Vector2i(10, 10))
	_ok(str(Game.mode) == "combat", "ford trigger still fights", failed)
	_forfeit(boot, failed)
	_ok(str(Game.mode) == "explore" and str(Game.zone_id) == "whispering_ford", "forfeit stays in the ford", failed)
	boot._enter_zone("ley_ruins", false)
	_ok(boot._room.count_kind("foe") >= 2 and boot._room.count_kind("gate") >= 1, "ley fight and gate", failed)
	_ok(boot._room.count_kind("plant") >= 4, "ley plants", failed)
	boot._enter_zone("verdant_5b_heart", false)
	_ok(boot._room.has_role("mob_verdant_alpha") and boot._room._walkable(Vector2i(8, 11)), "alpha still stands", failed)
	_ok(boot._room.count_kind("plant") >= 3, "heart plants", failed)
	boot._enter_zone("verdant_5a_outer", false)
	_ok(boot._room.count_kind("plant") >= 5 and boot._room.count_kind("guardian") >= 1, "outer plants and mantis", failed)
	boot._enter_zone("academy_yard", false)
	_ok(boot._room.has_role("yard") and boot._room.count_kind("foe") >= 1, "yard partner and dummy", failed)
	_ok(boot._room.count_kind("plant") == 0, "yard spar stays clear", failed)
	boot.press_key(KEY_P)
	_ok(int(boot._chrome.tab) == StatusSheet.TAB, "status tab unchanged", failed)
	_reset(boot)


static func _clock(failed: Array) -> void:
	var state := SaveCodec._blank()
	state["location"]["zone_id"] = "academy_courtyard"
	var before := int(state["calendar"]["total_minutes"])
	Game.session = state
	TimeSystem._acc = 0.0
	TimeSystem._process(1.0)
	_ok(int(Game.session["calendar"]["total_minutes"]) == before + 1, "clock writes the day counter", failed)
	Game.session = {}
	Game.toast_line = ""
	Game.paused = false
	Game.inventory_open = false
	Game.mode = "explore"


static func _forfeit(boot: Node, failed: Array) -> void:
	boot.press_key(KEY_ESCAPE)
	_ok(str(boot._menu.page()) == "pause", "esc opens combat menu", failed)
	boot.press_key(KEY_DOWN)
	boot.press_key(KEY_ENTER)
	_ok(str(boot._menu.page()) == "forfeit", "forfeit asks first", failed)
	boot.press_key(KEY_ENTER)
	_ok(str(boot._menu.page()) == "" and str(Game.mode) == "explore", "forfeit leaves the fight", failed)


static func _qty(item_id: String) -> int:
	for row in Game.session.get("inventory", []):
		if str(row.get("item_id", "")) == item_id:
			return int(row.get("qty", 0))
	return 0


static func _reserved(map_id: String) -> Dictionary:
	var zone = JSON.parse_string(FileAccess.get_file_as_string("res://data/zones/%s.json" % map_id))
	var chars := {}
	for entry in zone.get("blocked", []):
		chars[str(entry)] = true
	for ch in ["D", "K", "I", "R", "Y", "O", "M", "C", "N", "!"]:
		chars[ch] = true
	var out := {}
	var rows: Array = zone.get("rows", [])
	for y in rows.size():
		var row := str(rows[y])
		for x in row.length():
			if chars.has(row.substr(x, 1)):
				out["%d,%d" % [x, y]] = true
	for exit_row in zone.get("exits", []):
		out["%d,%d" % [int(exit_row.get("x", -1)), int(exit_row.get("y", -1))]] = true
	if map_id == "academy_courtyard":
		out["12,10"] = true
	if map_id == "academy_yard":
		out["17,16"] = true
	var fights := {
		"whispering_ford": ["enc_ford_bandit_bridge"],
		"ley_ruins": ["enc_ley_watch"],
		"academy_yard": ["enc_yard_spar"],
		"verdant_5b_heart": ["enc_verdant_alpha"],
	}
	for enc_id in fights.get(map_id, []):
		var doc = JSON.parse_string(FileAccess.get_file_as_string("res://data/encounters/%s.json" % enc_id))
		for unit in doc.get("units", []):
			out["%d,%d" % [int(unit["x"]), int(unit["y"])]] = true
	var triggers := {
		"whispering_ford": [Vector2i(10, 10)],
		"ley_ruins": [Vector2i(12, 8)],
		"academy_yard": [Vector2i(20, 16)],
		"verdant_5b_heart": [Vector2i(8, 13), Vector2i(9, 11), Vector2i(8, 12), Vector2i(9, 12)],
	}
	for cell in triggers.get(map_id, []):
		var at: Vector2i = cell
		out["%d,%d" % [at.x, at.y]] = true
	return out


static func _walkable(map_id: String, x: int, y: int) -> bool:
	var zone = JSON.parse_string(FileAccess.get_file_as_string("res://data/zones/%s.json" % map_id))
	var rows: Array = zone["rows"]
	if y < 0 or y >= rows.size():
		return false
	var row := str(rows[y])
	if x < 0 or x >= row.length():
		return false
	var blocked := {}
	for entry in zone["blocked"]:
		blocked[str(entry)] = true
	return not blocked.has(row.substr(x, 1))


static func _reset(boot: Node) -> void:
	if is_instance_valid(boot):
		boot.free()
	Game.session = {}
	Game.paused = false
	Game.mode = "explore"
	Game.inventory_open = false
	Game.toast_line = ""


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)
