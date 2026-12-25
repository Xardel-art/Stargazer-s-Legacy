class_name M7Methods
extends RefCounted

## Known Methods grant passive stats. The Main Method adds main stats and its combat effect.


static func ensure(pc: Dictionary) -> void:
	var known: Array = []
	if typeof(pc.get("known_methods")) == TYPE_ARRAY:
		for method_id in pc["known_methods"]:
			var id := str(method_id)
			if id != "" and id not in known:
				known.append(id)
	for row in pc.get("methods", {}).get("learned", []):
		var id := str(row.get("method_id", ""))
		if id != "" and id not in known:
			known.append(id)
	if known.is_empty():
		known = ["method_basic_sword", "method_twin_fang"]
	pc["known_methods"] = known
	var main_id := str(pc.get("main_method_id", pc.get("methods", {}).get("equipped_id", "")))
	if main_id == "" or main_id not in known:
		main_id = str(known[0])
	pc["main_method_id"] = main_id
	if typeof(pc.get("methods")) != TYPE_DICTIONARY:
		pc["methods"] = {"equipped_id": main_id, "learned": []}
	pc["methods"]["equipped_id"] = main_id


static func known(pc: Dictionary) -> Array:
	ensure(pc)
	return pc["known_methods"]


static func main_id(pc: Dictionary) -> String:
	ensure(pc)
	return str(pc["main_method_id"])


static func set_main(pc: Dictionary, method_id: String) -> bool:
	ensure(pc)
	if method_id not in pc["known_methods"]:
		return false
	pc["main_method_id"] = method_id
	pc["methods"]["equipped_id"] = method_id
	return true


static func bonuses(pc: Dictionary) -> Dictionary:
	ensure(pc)
	var total := _blank()
	var main_id := str(pc["main_method_id"])
	for method_id in pc["known_methods"]:
		_add(total, M7Data.method(str(method_id)).get("passive_stats", {}))
	_add(total, M7Data.method(main_id).get("main_stats", {}))
	return total


static func bonus_line(stats: Dictionary) -> String:
	var parts: Array = []
	for key in ["atk", "def", "rune", "mdef", "hit", "crit", "atb", "pen", "status_res", "guard_break"]:
		if not stats.has(key):
			continue
		var value := float(stats[key])
		if is_equal_approx(value, 0.0):
			continue
		if key in ["hit", "crit", "atb", "pen", "status_res", "guard_break"]:
			parts.append("%s+%d%%" % [key.to_upper(), int(round(value * 100.0))])
		else:
			parts.append("%s+%s" % [key.to_upper(), str(snapped(value, 0.1))])
	if parts.is_empty():
		return "NONE"
	return " ".join(parts)


static func effect_line(method_id: String) -> String:
	var doc := M7Data.method(method_id)
	if doc.is_empty():
		return ""
	return "DMG %d%%  HITSx%d  RNG%d" % [int(round(float(doc.get("damage_mult", 1.0)) * 100.0)), int(doc.get("hits", 1)), int(doc.get("range", 1))]


static func _blank() -> Dictionary:
	return {"atk": 0.0, "def": 0.0, "rune": 0.0, "mdef": 0.0, "hit": 0.0, "crit": 0.0, "atb": 0.0, "pen": 0.0, "status_res": 0.0, "guard_break": 0.0}


static func _add(total: Dictionary, stats: Dictionary) -> void:
	for key in stats.keys():
		total[str(key)] = float(total.get(str(key), 0.0)) + float(stats[key])
