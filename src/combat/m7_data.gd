class_name M7Data
extends RefCounted

## Loads Milestone 7 catalogs. Tunables stay in JSON.


static func rules() -> Dictionary:
	return _read("res://data/m7/rules.json")


static func cores() -> Dictionary:
	return _read("res://data/m7/cores.json")


static func runes() -> Dictionary:
	return _read("res://data/m7/runes.json")


static func combinations() -> Dictionary:
	return _read("res://data/m7/combinations.json")


static func methods() -> Dictionary:
	return _read("res://data/m7/methods.json")


static func arts() -> Dictionary:
	return _read("res://data/m7/weapon_arts.json")


static func equipment() -> Dictionary:
	return _read("res://data/m7/equipment.json")


static func loadout() -> Dictionary:
	return _read("res://data/m7/loadout.json")


static func method(method_id: String) -> Dictionary:
	for row in methods().get("methods", []):
		if str(row.get("id", "")) == method_id:
			return row
	return {}


static func art(art_id: String) -> Dictionary:
	for row in arts().get("arts", []):
		if str(row.get("id", "")) == art_id:
			return row
	return {}


static func rune(rune_id: String) -> Dictionary:
	for row in runes().get("runes", []):
		if str(row.get("id", "")) == rune_id:
			return row
	return {}


static func combination(combo_id: String) -> Dictionary:
	for row in combinations().get("combinations", []):
		if str(row.get("id", "")) == combo_id:
			return row
	return {}


static func combination_for(rune_ids: Array) -> Dictionary:
	var key := _sorted_key(rune_ids)
	for row in combinations().get("combinations", []):
		if _sorted_key(row.get("runes", [])) == key:
			return row
	return {}


static func core_skill(skill_id: String) -> Dictionary:
	for row in cores().get("skills", []):
		if str(row.get("id", "")) == skill_id:
			return row
	return {}


static func _sorted_key(rune_ids: Array) -> String:
	var copy: Array = []
	for entry in rune_ids:
		copy.append(str(entry))
	copy.sort()
	return ",".join(copy)


static func _read(path: String) -> Dictionary:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed
