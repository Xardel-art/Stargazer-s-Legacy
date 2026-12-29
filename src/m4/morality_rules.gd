class_name MoralityRules
extends RefCounted

## Hidden good/evil disposition. Numbers stay off choice buttons.


static func doc() -> Dictionary:
	return _read("res://data/aquarius/morality.json")


static func ensure(session: Dictionary) -> void:
	if session.is_empty():
		return
	if typeof(session.get("world")) != TYPE_DICTIONARY:
		session["world"] = {}
	var world: Dictionary = session["world"]
	if not world.has("morality"):
		world["morality"] = int(doc().get("start", 0))
	if typeof(world.get("choice_log")) != TYPE_ARRAY:
		world["choice_log"] = []
	if typeof(world.get("morality_flags")) != TYPE_ARRAY:
		world["morality_flags"] = []


static func value(session: Dictionary) -> int:
	ensure(session)
	var bounds: Dictionary = doc().get("bounds", {"min": -100, "max": 100})
	return clampi(int(session["world"].get("morality", 0)), int(bounds.get("min", -100)), int(bounds.get("max", 100)))


static func band(session: Dictionary) -> String:
	var n := value(session)
	var bands: Dictionary = doc().get("bands", {})
	if n >= int(bands.get("good_min", 25)):
		return "good"
	if n <= int(bands.get("evil_max", -25)):
		return "evil"
	return "mixed"


static func shift(session: Dictionary, delta: int) -> int:
	ensure(session)
	var bounds: Dictionary = doc().get("bounds", {"min": -100, "max": 100})
	session["world"]["morality"] = clampi(value(session) + delta, int(bounds.get("min", -100)), int(bounds.get("max", 100)))
	_refresh_hooks(session)
	return value(session)


static func indicator(session: Dictionary) -> String:
	match band(session):
		"good":
			return "A quiet warmth still sits under the temper."
		"evil":
			return "The mouth stays hard. Kindness is buried deep."
		_:
			return "Bitter on the surface. Something kinder waits underneath."


static func line_for(session: Dictionary, key: String) -> String:
	var table: Dictionary = doc().get("lines", {})
	var row: Dictionary = table.get(key, {})
	var chosen := str(row.get(band(session), row.get("mixed", "")))
	return chosen


static func has_hook(session: Dictionary, hook_id: String) -> bool:
	ensure(session)
	return hook_id in session["world"]["morality_flags"]


static func apply_example_effects(session: Dictionary) -> void:
	ensure(session)
	_refresh_hooks(session)
	if typeof(session.get("party")) != TYPE_ARRAY or session["party"].is_empty():
		return
	var pc: Dictionary = session["party"][0]
	if has_hook(session, "kind_heart") and not has_hook(session, "kind_heart_applied"):
		pc["bonus_max_hp"] = int(pc.get("bonus_max_hp", 0)) + 4
		_push_unique(session["world"]["morality_flags"], "kind_heart_applied")
	if has_hook(session, "cold_edge") and not has_hook(session, "cold_edge_applied"):
		var stats: Dictionary = pc.get("stats", {})
		stats["str"] = int(stats.get("str", 5)) + 1
		pc["stats"] = stats
		_push_unique(session["world"]["morality_flags"], "cold_edge_applied")


static func _refresh_hooks(session: Dictionary) -> void:
	ensure(session)
	var flags: Array = session["world"]["morality_flags"]
	var current := band(session)
	if current == "good":
		_push_unique(flags, "kind_heart")
	elif current == "evil":
		_push_unique(flags, "cold_edge")
	else:
		_push_unique(flags, "held_middle")
	session["world"]["morality_flags"] = flags


static func _push_unique(list: Array, value: String) -> void:
	if value != "" and value not in list:
		list.append(value)


static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed
