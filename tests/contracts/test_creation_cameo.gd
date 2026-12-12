extends RefCounted

static func run(balance: Dictionary) -> Array:
	var failed: Array = []
	var doc = JSON.parse_string(FileAccess.get_file_as_string("res://data/optional/xardel_flags.json"))
	_ok(bool(doc["flags"]["preset_uri_enabled"]), "preset flag", failed)
	_ok(bool(doc["flags"]["cameo_henry_sinal_enabled"]), "cameo flag", failed)
	_ok(str(doc["flags"]["imbued_attribute_policy"]) == "auto", "auto policy", failed)
	_ok(doc["preset_uri"]["grants_unique_power"] == false, "no unique power in data", failed)
	var offered: Array = CreationCatalog.presets()
	_ok(offered.size() == 4, "three presets plus optional", failed)
	var extra: Dictionary = offered[3]
	_ok(str(extra["display_name"]) == str(doc["preset_uri"]["display_name"]), "name from data", failed)
	_ok(extra["grants_unique_power"] == false, "stripped", failed)
	_ok(str(extra["heritage_trait"]) == "trait_wanderer", "trait", failed)
	_ok(CreationCatalog.free_points("trait_wanderer", balance) == 17, "wanderer points", failed)
	_ok(CreationCatalog.free_points("trait_far_sight", balance) == 15, "base points", failed)
	var npc: Dictionary = CreationCatalog.yard_npc(str(doc["cameo_henry_sinal"]["zone_id"]))
	_ok(str(npc["display_name"]) == str(doc["cameo_henry_sinal"]["display_name"]), "cameo name", failed)
	_ok(int(npc["lines_max"]) == 2 and npc["grants_unique_power"] == false, "cameo limits", failed)
	_ok(CreationCatalog.yard_npc("crossroads").is_empty(), "cameo stays in its zone", failed)
	var started: Dictionary = CreationCatalog.start_state(extra, balance)
	_ok(int(started["gold"]) == 50, "start gold", failed)
	_ok(int(started["party"][0]["mana"]["stream_pct"]) == int(balance["stream"]["start_pct"]), "start stream", failed)
	_ok(started["party"][0]["crests"].is_empty(), "no crests", failed)
	return failed


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)
