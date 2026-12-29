class_name QuestRules
extends RefCounted

## Quest Log state derived from prologue flags and journal steps.


static func doc() -> Dictionary:
	return _read("res://data/aquarius/quests.json")


static func ensure(session: Dictionary) -> void:
	if session.is_empty():
		return
	if typeof(session.get("world")) != TYPE_DICTIONARY:
		session["world"] = {}
	var world: Dictionary = session["world"]
	if typeof(world.get("journal_steps")) != TYPE_ARRAY:
		world["journal_steps"] = []
	if typeof(world.get("journal_entries")) != TYPE_ARRAY:
		world["journal_entries"] = []
	if not world.has("tracker_hidden"):
		world["tracker_hidden"] = false


static func mark(session: Dictionary, step_id: String, entry: String = "") -> void:
	ensure(session)
	_push_unique(session["world"]["journal_steps"], step_id)
	if entry != "":
		_push_unique(session["world"]["journal_entries"], entry)


static func has_step(session: Dictionary, step_id: String) -> bool:
	ensure(session)
	return step_id in session["world"]["journal_steps"]


static func header(session: Dictionary, zone_id: String) -> String:
	PrologueRules.ensure(session)
	var place := _place_name(zone_id)
	var stage := PrologueRules.stage(session)
	var age := int(session.get("world", {}).get("prologue_age", 18))
	if stage in ["v1", "v2", "v3", "v4", "woods"]:
		var chapter := "Parish Chores"
		match stage:
			"v1":
				chapter = "A Name for the Parish Book"
			"v2":
				chapter = "Parish Chores"
			"v3":
				chapter = "Brother Garret's Yard"
			"v4", "woods":
				chapter = "The Firewood Errand"
		return "%s — Age %d: %s" % [place, age, chapter]
	if PrologueRules.parish_ruined(session) and not PrologueRules.quest_started(session):
		return "%s — Aftermath" % place
	if PrologueRules.quest_started(session):
		return "%s — Act I" % place
	return place


static func snapshot(session: Dictionary, zone_id: String) -> Dictionary:
	ensure(session)
	PrologueRules.ensure(session)
	_sync_from_world(session)
	var active: Array = []
	var completed: Array = []
	for row in doc().get("quests", []):
		var quest := _quest_view(session, row)
		if str(quest.get("status", "")) == "hidden":
			continue
		if str(quest.get("status", "")) == "complete":
			completed.append(quest)
		else:
			active.append(quest)
	active.sort_custom(func(a, b): return str(a.get("kind", "")) == "main" and str(b.get("kind", "")) != "main")
	var selected := {}
	if not active.is_empty():
		selected = active[0]
	elif not completed.is_empty():
		selected = completed[0]
	return {
		"header": header(session, zone_id),
		"active": active,
		"completed": completed,
		"selected": selected,
		"tracker": tracker_lines(session),
	}


static func tracker_lines(session: Dictionary) -> Array:
	var snap_active: Array = []
	PrologueRules.ensure(session)
	_sync_from_world(session)
	for row in doc().get("quests", []):
		var quest := _quest_view(session, row)
		if str(quest.get("status", "")) == "active":
			snap_active.append(quest)
	if snap_active.is_empty():
		return []
	var main: Dictionary = snap_active[0]
	for quest in snap_active:
		if str(quest.get("kind", "")) == "main":
			main = quest
			break
	var objective := str(main.get("objective", ""))
	var where := str(main.get("where", ""))
	var lines: Array = [objective]
	if where != "":
		lines.append(where)
	return lines


static func _quest_view(session: Dictionary, row: Dictionary) -> Dictionary:
	var quest_id := str(row.get("id", ""))
	var status := _status(session, quest_id)
	var steps_out: Array = []
	var current := {}
	for step in row.get("steps", []):
		var step_id := "%s.%s" % [quest_id, str(step.get("id", ""))]
		var done := has_step(session, step_id) or _step_done(session, quest_id, str(step.get("id", "")))
		var view := {
			"id": str(step.get("id", "")),
			"objective": str(step.get("objective", "")),
			"who": str(step.get("who", "")),
			"where": str(step.get("where", "")),
			"journal": str(step.get("journal", "")),
			"done": done,
		}
		steps_out.append(view)
		if not done and current.is_empty():
			current = view
	if current.is_empty() and not steps_out.is_empty():
		current = steps_out[steps_out.size() - 1]
	return {
		"id": quest_id,
		"name": str(row.get("name", quest_id)),
		"kind": str(row.get("kind", "side")),
		"summary": str(row.get("summary", "")),
		"status": status,
		"steps": steps_out,
		"objective": str(current.get("objective", "")),
		"who": str(current.get("who", "")),
		"where": str(current.get("where", "")),
	}


static func _status(session: Dictionary, quest_id: String) -> String:
	var stage := PrologueRules.stage(session)
	match quest_id:
		"parish_arrival":
			if stage == "none" and not PrologueRules.quest_started(session):
				return "hidden"
			if stage == "v1":
				return "active"
			return "complete"
		"parish_chores":
			if stage in ["none", "v1"] and not bool(session["world"].get("skipped_prologue", false)):
				return "hidden" if stage != "v2" else "active"
			if stage == "v2":
				return "active"
			if stage in ["v3", "v4", "woods", "aftermath", "situla"] or PrologueRules.quest_started(session):
				return "complete"
			return "hidden"
		"willow_secret":
			if bool(session["world"].get("willow_secret", false)):
				return "complete"
			if stage == "v2":
				return "active"
			return "hidden"
		"garret_yard":
			if stage == "v3":
				return "active"
			if stage in ["v4", "woods", "aftermath", "situla"] or PrologueRules.quest_started(session):
				return "complete"
			return "hidden"
		"firewood_errand":
			if stage in ["v4", "woods"]:
				return "active"
			if PrologueRules.parish_ruined(session) or PrologueRules.quest_started(session):
				return "complete"
			return "hidden"
		"ashes_of_the_scorched_moon":
			if PrologueRules.quest_started(session) and has_step(session, "ashes_of_the_scorched_moon.shrine"):
				return "complete"
			if PrologueRules.parish_ruined(session) or PrologueRules.quest_started(session):
				return "active"
			return "hidden"
		_:
			return "hidden"


static func _step_done(session: Dictionary, quest_id: String, step_id: String) -> bool:
	var world: Dictionary = session.get("world", {})
	match "%s.%s" % [quest_id, step_id]:
		"parish_arrival.create":
			return bool(world.get("prologue_created", false)) or str(world.get("prologue_name", "")) != ""
		"parish_arrival.meet_yard":
			var met: Array = world.get("v1_met", [])
			return "cinderella" in met and "milo" in met and "tessa" in met
		"parish_arrival.kindness":
			return bool(world.get("kindness_done", false))
		"parish_arrival.trait":
			return PrologueRules.stage(session) != "v1" and PrologueRules.stage(session) != "none"
		"parish_chores.water":
			return bool(world.get("chore_water", false))
		"parish_chores.chapel":
			return bool(world.get("chore_chapel", false))
		"parish_chores.herbs":
			return bool(world.get("chore_herbs", false))
		"parish_chores.leaning":
			return str(world.get("prologue_leaning", "")) != ""
		"willow_secret.willow":
			return bool(world.get("willow_secret", false))
		"garret_yard.weapons":
			return PrologueRules.weapons_complete(session)
		"garret_yard.runes":
			return PrologueRules.runes_complete(session)
		"garret_yard.combo":
			return bool(world.get("prologue_combo", false))
		"firewood_errand.farewells":
			var spoken: Array = world.get("v4_spoken", [])
			return spoken.size() >= 5
		"firewood_errand.gather":
			return int(world.get("firewood_count", 0)) >= int(PrologueRules.doc().get("firewood_needed", 3))
		"firewood_errand.return":
			return PrologueRules.parish_ruined(session)
		"ashes_of_the_scorched_moon.search":
			return PrologueRules.has_medallion(session) or bool(world.get("medallion_found", false))
		"ashes_of_the_scorched_moon.medallion":
			return PrologueRules.has_medallion(session)
		"ashes_of_the_scorched_moon.situla":
			return str(session.get("location", {}).get("zone_id", "")) == "situla" or has_step(session, "ashes_of_the_scorched_moon.situla")
		"ashes_of_the_scorched_moon.shrine":
			return has_step(session, "ashes_of_the_scorched_moon.shrine")
		_:
			return false


static func _sync_from_world(session: Dictionary) -> void:
	ensure(session)
	for row in doc().get("quests", []):
		var quest_id := str(row.get("id", ""))
		for step in row.get("steps", []):
			var sid := str(step.get("id", ""))
			if _step_done(session, quest_id, sid):
				mark(session, "%s.%s" % [quest_id, sid], str(step.get("journal", "")))


static func _place_name(zone_id: String) -> String:
	if zone_id.begins_with("saint_caelum"):
		if zone_id == "saint_caelum_chapel":
			return "Saint-Caelum Chapel"
		if zone_id == "saint_caelum_dormitory":
			return "Saint-Caelum Dormitory"
		if zone_id == "saint_caelum_woods":
			return "Willow-Weald Edge"
		if zone_id == "saint_caelum_garden":
			return "East Garden"
		return "Parish of Saint-Caelum"
	if zone_id.begins_with("situla"):
		return "Situla Village"
	if zone_id.begins_with("sadalsuud"):
		return "Sadalsuud"
	return zone_id.replace("_", " ").to_upper()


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
