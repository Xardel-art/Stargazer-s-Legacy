class_name CreationCatalog
extends RefCounted

## Presets, the optional quick-start, and the Academy Yard sparring cameo.
## Display names are read from data. Phase 1 never grants a unique power.


static func flags() -> Dictionary:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/optional/xardel_flags.json"))
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed


static func presets() -> Array:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/creation_presets.json"))
	var list: Array = []
	for row in parsed["presets"]:
		var copy: Dictionary = row.duplicate(true)
		copy["grants_unique_power"] = false
		list.append(copy)
	var doc := flags()
	if bool(doc.get("flags", {}).get("preset_uri_enabled", false)):
		var extra: Dictionary = doc["preset_uri"].duplicate(true)
		extra["id"] = "preset_optional"
		extra["grants_unique_power"] = false
		list.append(extra)
	return list


static func customize() -> Dictionary:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/creation_presets.json"))
	return parsed["customize"]


static func free_points(trait_id: String, balance: Dictionary) -> int:
	var points := int(balance["creation"]["free_points"])
	if trait_id == "trait_wanderer":
		points += int(balance["heritage_traits"]["wanderer"]["free_points"])
	return points


static func yard_npc(zone_id: String) -> Dictionary:
	var doc := flags()
	if not bool(doc.get("flags", {}).get("cameo_henry_sinal_enabled", false)):
		return {}
	var cameo: Dictionary = doc["cameo_henry_sinal"]
	if zone_id != str(cameo.get("zone_id", "")):
		return {}
	return {
		"display_name": str(cameo.get("display_name", "")),
		"role": str(cameo.get("role", "")),
		"lines_max": int(cameo.get("lines_max", 2)),
		"lines": [],
		"grants_unique_power": false,
	}


static func start_state(preset: Dictionary, balance: Dictionary) -> Dictionary:
	var save := SaveCodec._blank()
	var pc: Dictionary = save["party"][0]
	save["gold"] = int(balance["economy"]["starting_gold"])
	save["rng_seed"] = 1017
	pc["species"] = str(preset.get("species", "human"))
	pc["stats"] = preset["stats"].duplicate()
	pc["traits"] = [str(preset["heritage_trait"])]
	pc["mana"]["path"] = str(preset["path"])
	pc["mana"]["level"] = _start_level()
	pc["mana"]["stream_pct"] = int(balance["stream"]["start_pct"])
	pc["mana"]["stream_xp"] = int(balance["stream"]["start_pct"]) * int(balance["stream"]["stream_xp_per_pct"])
	pc["mana"]["circle"] = int(preset.get("circle", 1 if str(preset["path"]) == "mage" else 0))
	if str(preset["path"]) == "mage":
		pc["active_power"] = null
		pc["methods"]["equipped_id"] = null
	else:
		pc["active_power"] = "strength"
		pc["methods"]["equipped_id"] = preset.get("method", "method_basic_sword")
		pc["methods"]["learned"] = [{"method_id": str(pc["methods"]["equipped_id"]), "uses": 0, "pips": 0}]
	var weapon = preset.get("weapon", null)
	pc["loadout"]["weapon"] = weapon
	save["inventory"] = []
	if weapon != null:
		save["inventory"].append({"item_id": str(weapon), "qty": 1})
	pc["hp"] = Formulas.max_hp(pc["stats"], int(pc["mana"]["level"]), balance)
	if str(preset["heritage_trait"]) == "trait_forged_body":
		pc["hp"] += int(balance["heritage_traits"]["forged_body"]["max_hp_add"])
		pc["bonus_max_hp"] = int(balance["heritage_traits"]["forged_body"]["max_hp_add"])
	save["location"]["zone_id"] = "academy_courtyard"
	save["location"]["overworld_node"] = "node_academy"
	return save


static func _start_level() -> int:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/units/pc_templates/pc_starter.json"))
	if typeof(parsed) == TYPE_DICTIONARY:
		return int(parsed["mana"]["level"])
	return 1
