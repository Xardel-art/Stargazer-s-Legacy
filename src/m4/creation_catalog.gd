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
		"lines": lore_lines(["spar_1", "spar_2"]),
		"grants_unique_power": false,
	}


static func start_state(preset: Dictionary, balance: Dictionary) -> Dictionary:
	var save := SaveCodec._blank()
	var pc: Dictionary = save["party"][0]
	save["gold"] = int(balance["economy"]["starting_gold"])
	save["rng_seed"] = 1017
	pc["species"] = str(preset.get("species", "human"))
	pc["display_name"] = _chosen_name(preset)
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
	M7Loadout.apply_player(pc)
	if str(preset["heritage_trait"]) == "trait_forged_body":
		pc["bonus_max_hp"] = int(balance["heritage_traits"]["forged_body"]["max_hp_add"])
		pc["hp"] = int(pc["hp"]) + int(pc["bonus_max_hp"])
	save["location"]["zone_id"] = "situla"
	save["location"]["overworld_node"] = "node_situla"
	save["location"]["last_hub"] = "node_situla"
	save["location"]["cell"] = [12, 12]
	AquariusRules.ensure(save)
	ImmersionRules.ensure_session(save)
	save["world"]["starting_kingdom"] = AquariusRules.default_kingdom()
	AquariusRules.visit(save, "situla")
	WorldRules.restock(save, balance)
	return save


static func custom_state(species: String, stats: Dictionary, balance: Dictionary) -> Dictionary:
	var options: Array = customize().get("species", [])
	if options.find(species) < 0:
		return {"ok": false}
	var heritage := "trait_forged_body"
	if species != "human":
		heritage = "trait_wanderer"
	var points := free_points(heritage, balance)
	var total := 0
	for key in ["str", "con", "dex", "int", "luk"]:
		var value := int(stats.get(key, 0))
		if value < int(balance["creation"]["stat_min"]) or value > int(balance["creation"]["stat_max_at_create"]):
			return {"ok": false}
		total += value
	if total != 5 + points:
		return {"ok": false}
	var preset := {
		"species": species,
		"path": "martialist",
		"stats": stats,
		"heritage_trait": heritage,
		"method": "method_basic_sword",
		"weapon": "parish_training_sword",
		"grants_unique_power": false,
	}
	return {"ok": true, "save": start_state(preset, balance)}


static func lore_lines(ids: Array) -> Array:
	if not FileAccess.file_exists("res://data/constants/lore_strings.json"):
		return []
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/constants/lore_strings.json"))
	if typeof(parsed) != TYPE_DICTIONARY:
		return []
	var out: Array = []
	for id in ids:
		for row in parsed.get("uiLines", []):
			if str(row.get("id", "")) == str(id):
				out.append(str(row.get("text", "")))
	return out


static func beat_text(beat_id: String) -> String:
	var lines := lore_lines([beat_id])
	if lines.is_empty():
		return beat_id
	return str(lines[0])


static func _chosen_name(preset: Dictionary) -> String:
	var called := str(preset.get("display_name", "")).strip_edges()
	if called != "":
		return called
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/units/pc_templates/pc_starter.json"))
	if typeof(parsed) == TYPE_DICTIONARY:
		return str(parsed.get("display_name", ""))
	return ""


static func _start_level() -> int:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/units/pc_templates/pc_starter.json"))
	if typeof(parsed) == TYPE_DICTIONARY:
		return int(parsed["mana"]["level"])
	return 1
