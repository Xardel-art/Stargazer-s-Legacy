extends RefCounted

static func run(balance: Dictionary) -> Array:
	var failed: Array = []
	var graph = JSON.parse_string(FileAccess.get_file_as_string("res://data/overworld/graph.json"))
	var found := false
	for edge in graph["edges"]:
		if str(edge["from"]) == "node_ford" and str(edge["to"]) == "node_ruins":
			found = true
			_ok(int(edge["hours"]) == 4, "four hours", failed)
			_ok(not WorldRules.travel_open(edge, {"ford_cleared": false}), "locked", failed)
			_ok(WorldRules.travel_open(edge, {"ford_cleared": true}), "unlocked", failed)
			_ok(int(edge["max_ambush_per_traversal"]) == 1, "one ambush", failed)
	_ok(found, "edge exists", failed)
	for edge in graph["edges"]:
		if str(edge["from"]) == "node_academy" and str(edge["to"]) == "node_crossroads":
			_ok(is_equal_approx(WorldRules.ambush_chance(edge, false, balance), 0.0), "later academy", failed)
	var stealth: Dictionary = balance["stealth"]
	_ok(int(stealth["day_cone_tiles"]) == 5 and int(stealth["night_cone_tiles"]) == 3, "cones", failed)
	_ok(int(stealth["lit_tile_bonus_tiles"]) == 2 and int(stealth["rear_radius_tiles"]) == 1, "lit rear", failed)
	_ok(is_equal_approx(float(stealth["suspicious_grace_s"]), 1.5), "grace", failed)
	_ok(is_equal_approx(WorldRules.ambush_atb(balance), 0.25), "ambush atb", failed)
	_ok(WorldRules.vision_tiles("day", true, false, balance) == 7, "lit day", failed)
	_ok(WorldRules.vision_tiles("night", true, true, balance) == 3, "cluster night", failed)
	var art = JSON.parse_string(FileAccess.get_file_as_string("res://data/art_manifest.json"))
	var palette: Dictionary = art["rules"]["power_palette"]
	_ok(str(palette["strength"]["hex"]) == "#B5332A" and str(palette["strength"]["shape"]) == "triangle", "str", failed)
	_ok(str(palette["defence"]["hex"]) == "#D4A64A" and str(palette["defence"]["shape"]) == "square", "def", failed)
	_ok(str(palette["speed"]["hex"]) == "#3E8E41" and str(palette["speed"]["shape"]) == "diamond", "spd", failed)
	_ok(int(balance["hud"]["max_chars_per_line"]) == 26, "line cap", failed)
	var items = JSON.parse_string(FileAccess.get_file_as_string("res://data/items.json"))
	for item in items["items"]:
		_ok(str(item["display_name"]).length() <= 24, "name %s" % item["id"], failed)
		if item.has("short_name"):
			_ok(str(item["short_name"]).length() <= 16, "short %s" % item["id"], failed)
	var row: Dictionary = WorldRules.status_row(["adaptation", "rot", "pill_timer", "void", "overload", "shattered_circuits"], balance)
	_ok((row["icons"] as Array).size() == 4 and str(row["icons"][0]) == "rot" and str(row["icons"][1]) == "void", "status order", failed)
	var ui = JSON.parse_string(FileAccess.get_file_as_string("res://data/strings/en.json"))
	var hub: Dictionary = HudViewModel.build(_state("D0"), ui, balance)
	var cluster: Dictionary = HudViewModel.build(_state("D2"), ui, balance)
	_ok(not bool(hub["cluster_chip"]["visible"]) and bool(cluster["cluster_chip"]["visible"]), "chip", failed)
	var bag: Dictionary = WorldRules.inventory_chrome("exploration", balance)
	var fight: Dictionary = WorldRules.inventory_chrome("combat", balance)
	_ok(bool(bag["pause_clock"]) and int(bag["w"]) == 336 and int(bag["h"]) == 176, "inventory", failed)
	_ok(bool(fight["view_only"]) and not bool(fight["pause_clock"]) and int(fight["w"]) == 176, "combat drawer", failed)
	var heart = JSON.parse_string(FileAccess.get_file_as_string("res://data/zones/verdant_5b_heart.json"))
	_ok(heart.get("engineered_lamps") == false, "no lamps", failed)
	var sealed := false
	for anomaly in heart["anomalies"]:
		if str(anomaly["id"]) == "sealed_d3_fissure":
			sealed = anomaly["enterable"] == false
	_ok(sealed, "sealed fissure", failed)
	var combat_dir := DirAccess.open("res://src/combat")
	for name in combat_dir.get_files():
		if not name.ends_with(".gd"):
			continue
		var text := FileAccess.get_file_as_string("res://src/combat".path_join(name))
		if name.begins_with("m7_"):
			continue
		if text.find("hit_chance") >= 0 or _word(text, "miss"):
			failed.append("hit roll %s" % name)
	return failed


static func _state(density: String) -> Dictionary:
	return {
		"hp": 40, "max_hp": 80, "strain": 10, "stream_pct": 5, "path": "martialist", "circle": 0,
		"gold": 50, "density": density, "resistance": 1, "active_power": "strength", "stance": 0,
		"period": "DAY", "clock_display": "10:00", "quick_id": "item_crossroads_tonic", "quick_qty": 1,
	}


static func _word(text: String, word: String) -> bool:
	var start := 0
	while true:
		var at := text.find(word, start)
		if at < 0:
			return false
		var before := "" if at == 0 else text.substr(at - 1, 1)
		var after_at := at + word.length()
		var after := "" if after_at >= text.length() else text.substr(after_at, 1)
		var wordy := func(ch: String) -> bool:
			return ch != "" and (ch == "_" or (ch >= "a" and ch <= "z") or (ch >= "A" and ch <= "Z"))
		if not wordy.call(before) and not wordy.call(after):
			return true
		start = at + 1
	return false


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)
