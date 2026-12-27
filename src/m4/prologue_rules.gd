class_name PrologueRules
extends RefCounted

## Saint-Caelum childhood prologue, aftermath, and Ashes of the Scorched Moon.


static func doc() -> Dictionary:
	return _read("res://data/aquarius/prologue.json")


static func ensure(session: Dictionary) -> void:
	if session.is_empty():
		return
	if typeof(session.get("world")) != TYPE_DICTIONARY:
		session["world"] = {}
	var world: Dictionary = session["world"]
	if not world.has("prologue_stage"):
		world["prologue_stage"] = "none"
	if not world.has("prologue_age"):
		world["prologue_age"] = 18
	if not world.has("prologue_name"):
		world["prologue_name"] = ""
	if not world.has("prologue_look"):
		world["prologue_look"] = ""
	if not world.has("prologue_leaning"):
		world["prologue_leaning"] = ""
	if typeof(world.get("prologue_weapons")) != TYPE_ARRAY:
		world["prologue_weapons"] = []
	if typeof(world.get("prologue_runes")) != TYPE_ARRAY:
		world["prologue_runes"] = []
	if not world.has("prologue_combo"):
		world["prologue_combo"] = false
	if not world.has("parish_ruined"):
		world["parish_ruined"] = false
	if not world.has("firewood_gathered"):
		world["firewood_gathered"] = false
	if not world.has("medallion_found"):
		world["medallion_found"] = false
	if not world.has("ashes_quest"):
		world["ashes_quest"] = "none"
	if not world.has("cinderella_missing"):
		world["cinderella_missing"] = false
	if not world.has("skipped_prologue"):
		world["skipped_prologue"] = false


static func stage(session: Dictionary) -> String:
	ensure(session)
	return str(session["world"].get("prologue_stage", "none"))


static func in_prologue(session: Dictionary) -> bool:
	return stage(session) in ["v1", "v2", "v3", "v4", "woods"]


static func parish_ruined(session: Dictionary) -> bool:
	ensure(session)
	return bool(session["world"].get("parish_ruined", false))


static func begin(session: Dictionary) -> void:
	ensure(session)
	session["world"]["prologue_stage"] = "v1"
	session["world"]["prologue_age"] = 6
	session["world"]["parish_ruined"] = false
	session["world"]["skipped_prologue"] = false
	session["world"]["ashes_quest"] = "none"
	session["calendar"]["total_minutes"] = 600
	session["location"]["zone_id"] = "saint_caelum"
	session["location"]["overworld_node"] = "node_situla"
	session["location"]["last_hub"] = "node_situla"


static func skip_to_situla(session: Dictionary) -> void:
	ensure(session)
	session["world"]["skipped_prologue"] = true
	session["world"]["prologue_stage"] = "situla"
	session["world"]["prologue_age"] = 18
	session["world"]["parish_ruined"] = true
	session["world"]["cinderella_missing"] = true
	session["world"]["medallion_found"] = true
	session["world"]["ashes_quest"] = "started"
	session["world"]["firewood_gathered"] = true
	_grant_medallion(session)
	session["location"]["zone_id"] = "situla"
	session["location"]["overworld_node"] = "node_situla"
	session["location"]["last_hub"] = "node_situla"


static func choose_name(session: Dictionary, chosen: String) -> void:
	ensure(session)
	var name := chosen.strip_edges().to_upper()
	if name == "":
		name = str(doc().get("default_name", "ROWAN"))
	session["world"]["prologue_name"] = name
	if typeof(session.get("party")) == TYPE_ARRAY and not session["party"].is_empty():
		session["party"][0]["display_name"] = name


static func choose_look(session: Dictionary, look: String) -> void:
	ensure(session)
	session["world"]["prologue_look"] = look


static func set_trait(session: Dictionary, trait_id: String) -> void:
	if typeof(session.get("party")) != TYPE_ARRAY or session["party"].is_empty():
		return
	session["party"][0]["traits"] = [trait_id]


static func finish_v1(session: Dictionary) -> void:
	ensure(session)
	if str(session["world"].get("prologue_name", "")) == "":
		choose_name(session, str(doc().get("default_name", "ROWAN")))
	session["world"]["prologue_stage"] = "v2"
	session["world"]["prologue_age"] = 11
	session["calendar"]["total_minutes"] = 780


static func apply_leaning(session: Dictionary, leaning_id: String) -> void:
	ensure(session)
	session["world"]["prologue_leaning"] = leaning_id
	var stat := "con"
	for row in doc().get("leanings", []):
		if str(row.get("id", "")) == leaning_id:
			stat = str(row.get("stat", "con"))
	if typeof(session.get("party")) == TYPE_ARRAY and not session["party"].is_empty():
		var stats: Dictionary = session["party"][0].get("stats", {})
		stats[stat] = int(stats.get(stat, 5)) + 1
		session["party"][0]["stats"] = stats
	session["world"]["prologue_stage"] = "v3"
	session["world"]["prologue_age"] = 15
	session["calendar"]["total_minutes"] = 840


static func weapon_families() -> Array:
	return doc().get("weapons", [])


static func note_weapon(session: Dictionary, weapon_id: String) -> void:
	ensure(session)
	_push_unique(session["world"]["prologue_weapons"], weapon_id)
	if typeof(session.get("party")) == TYPE_ARRAY and not session["party"].is_empty():
		var pc: Dictionary = session["party"][0]
		pc["equipped_weapon"] = weapon_id
		var owned: Array = pc.get("weapons", [])
		_push_unique(owned, weapon_id)
		pc["weapons"] = owned


static func weapons_complete(session: Dictionary) -> bool:
	ensure(session)
	for weapon_id in weapon_families():
		if str(weapon_id) not in session["world"]["prologue_weapons"]:
			return false
	return true


static func learn_rune(session: Dictionary, rune_id: String) -> void:
	ensure(session)
	_push_unique(session["world"]["prologue_runes"], rune_id)
	if typeof(session.get("party")) == TYPE_ARRAY and not session["party"].is_empty():
		var pc: Dictionary = session["party"][0]
		var known: Array = pc.get("runes", [])
		_push_unique(known, rune_id)
		pc["runes"] = known


static func runes_complete(session: Dictionary) -> bool:
	ensure(session)
	for rune_id in doc().get("runes", []):
		if str(rune_id) not in session["world"]["prologue_runes"]:
			return false
	return true


static func combine_runes(session: Dictionary) -> bool:
	ensure(session)
	if not runes_complete(session):
		return false
	session["world"]["prologue_combo"] = true
	if typeof(session.get("party")) == TYPE_ARRAY and not session["party"].is_empty():
		var pc: Dictionary = session["party"][0]
		var combos: Array = pc.get("combinations", [])
		_push_unique(combos, str(doc().get("combo_id", "combo_fire_shape")))
		pc["combinations"] = combos
	return true


static func finish_v3(session: Dictionary) -> bool:
	ensure(session)
	if not weapons_complete(session) or not runes_complete(session) or not bool(session["world"].get("prologue_combo", false)):
		return false
	session["world"]["prologue_stage"] = "v4"
	session["world"]["prologue_age"] = 18
	session["calendar"]["total_minutes"] = 1140
	return true


static func send_for_firewood(session: Dictionary) -> void:
	ensure(session)
	session["world"]["prologue_stage"] = "woods"
	session["calendar"]["total_minutes"] = 1170


static func gather_firewood(session: Dictionary) -> void:
	ensure(session)
	session["world"]["firewood_gathered"] = true


static func begin_aftermath(session: Dictionary) -> void:
	ensure(session)
	session["world"]["parish_ruined"] = true
	session["world"]["cinderella_missing"] = true
	session["world"]["prologue_stage"] = "aftermath"
	session["world"]["prologue_age"] = 18
	session["calendar"]["total_minutes"] = 1140


static func take_medallion(session: Dictionary) -> void:
	ensure(session)
	session["world"]["medallion_found"] = true
	session["world"]["ashes_quest"] = "started"
	session["world"]["prologue_stage"] = "situla"
	_grant_medallion(session)


static func quest_started(session: Dictionary) -> bool:
	ensure(session)
	return str(session["world"].get("ashes_quest", "none")) == "started"


static func has_medallion(session: Dictionary) -> bool:
	for row in session.get("inventory", []):
		if str(row.get("item_id", "")) == str(doc().get("medallion_id", "")):
			return true
	return false


static func parish_people(session: Dictionary) -> Array:
	ensure(session)
	if parish_ruined(session):
		return []
	var age := int(session["world"].get("prologue_age", 18))
	var cinder := "cinderella" if age >= 15 else "cinderella_child"
	return [
		{"x": 12, "y": 10, "role": "aldric"},
		{"x": 17, "y": 15, "role": "garret"},
		{"x": 11, "y": 14, "role": cinder},
		{"x": 10, "y": 15, "role": "milo"},
		{"x": 13, "y": 15, "role": "tessa"},
	]


static func aftermath_marks(session: Dictionary) -> Array:
	if not parish_ruined(session):
		return []
	return [
		{"x": 11, "y": 13, "role": "smoke"},
		{"x": 14, "y": 12, "role": "smoke"},
		{"x": 10, "y": 14, "role": "bench"},
		{"x": 13, "y": 16, "role": "bench"},
		{"x": 12, "y": 10, "role": "shroud"},
		{"x": 17, "y": 15, "role": "shroud"},
		{"x": 10, "y": 15, "role": "shroud"},
		{"x": 13, "y": 15, "role": "shroud"},
	]


static func chapel_marks(session: Dictionary) -> Array:
	if not parish_ruined(session):
		return [{"x": 2, "y": 3, "role": "aldric"}]
	if bool(session["world"].get("medallion_found", false)):
		return [{"x": 3, "y": 4, "role": "shroud"}]
	return [{"x": 3, "y": 4, "role": "aldric_fallen"}, {"x": 3, "y": 3, "role": "medallion"}]


static func npc_lines(role: String, session: Dictionary) -> Array:
	ensure(session)
	var npcs: Dictionary = doc().get("npc", {})
	if role == "shrine_keeper":
		var shrine: Dictionary = npcs.get("shrine_keeper", {})
		var key := "known" if has_medallion(session) else "unknown"
		var lines: Array = [str(shrine.get("name", "Shrine-Keeper"))]
		for line in shrine.get(key, []):
			lines.append(str(line))
		return lines
	if has_medallion(session) and role in ["villager", "cupbearer", "sluicewright", "reedborn", "cisternkin"]:
		var named: Array = ["Villager"]
		for line in npcs.get("villager_motif", []):
			named.append(str(line))
		return named
	var row: Dictionary = npcs.get(role.replace("_child", ""), {})
	if row.is_empty():
		return ["..."]
	var out: Array = [str(row.get("name", role))]
	for line in row.get("idle", ["..."]):
		out.append(str(line))
	return out


static func stage_lines(key: String) -> Array:
	var lines: Array = doc().get("lines", {}).get(key, ["..."])
	var out: Array = []
	for line in lines:
		out.append(str(line))
	return out


static func codex_lines(session: Dictionary) -> Array:
	ensure(session)
	var out: Array = []
	if stage(session) == "none" and not quest_started(session):
		return out
	for line in doc().get("codex", []):
		out.append(str(line))
	if quest_started(session):
		out.append("QUEST: ASHES OF THE SCORCHED MOON")
	return out


static func _grant_medallion(session: Dictionary) -> void:
	var item_id := str(doc().get("medallion_id", "item_scorched_moon_medallion"))
	if typeof(session.get("inventory")) != TYPE_ARRAY:
		session["inventory"] = []
	for row in session["inventory"]:
		if str(row.get("item_id", "")) == item_id:
			return
	session["inventory"].append({"item_id": item_id, "qty": 1})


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
