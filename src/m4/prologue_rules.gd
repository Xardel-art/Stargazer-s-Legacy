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
	if not world.has("prologue_created"):
		world["prologue_created"] = false
	if not world.has("prologue_hair_style"):
		world["prologue_hair_style"] = "SHORT"
	if not world.has("prologue_hair_color"):
		world["prologue_hair_color"] = "INK"
	if not world.has("prologue_skin"):
		world["prologue_skin"] = "WARM"
	if not world.has("prologue_tunic"):
		world["prologue_tunic"] = "PARISH LINEN"
	if typeof(world.get("journal_steps")) != TYPE_ARRAY:
		world["journal_steps"] = []
	if typeof(world.get("journal_entries")) != TYPE_ARRAY:
		world["journal_entries"] = []
	if typeof(world.get("dialogue_topics")) != TYPE_ARRAY:
		world["dialogue_topics"] = []
	if typeof(world.get("disposition")) != TYPE_DICTIONARY:
		world["disposition"] = {}
	if not world.has("carrying"):
		world["carrying"] = ""
	if not world.has("firewood_count"):
		world["firewood_count"] = 0
	if typeof(world.get("v1_met")) != TYPE_ARRAY:
		world["v1_met"] = []
	if typeof(world.get("v4_spoken")) != TYPE_ARRAY:
		world["v4_spoken"] = []
	if not world.has("chore_water"):
		world["chore_water"] = false
	if not world.has("chore_chapel"):
		world["chore_chapel"] = false
	if not world.has("chore_herbs"):
		world["chore_herbs"] = false
	if not world.has("willow_secret"):
		world["willow_secret"] = false
	if not world.has("kindness_done"):
		world["kindness_done"] = false
	if not world.has("slates_held"):
		world["slates_held"] = 0
	if not world.has("tracker_hidden"):
		world["tracker_hidden"] = false
	if not world.has("loaf_taken"):
		world["loaf_taken"] = false
	MoralityRules.ensure(session)
	InventoryRules.ensure(session)
	if not world.has("aftermath_intro_seen"):
		world["aftermath_intro_seen"] = false
	if typeof(world.get("looted_containers")) != TYPE_ARRAY:
		world["looted_containers"] = []
	if not world.has("debug_vault"):
		world["debug_vault"] = false
	if typeof(world.get("stolen_ids")) != TYPE_ARRAY:
		world["stolen_ids"] = []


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
	session["world"]["prologue_created"] = false
	session["world"]["kindness_done"] = false
	session["world"]["carrying"] = ""
	session["world"]["loaf_taken"] = false
	session["world"]["aftermath_intro_seen"] = false
	session["world"]["firewood_count"] = 0
	session["world"]["v1_met"] = []
	session["world"]["v4_spoken"] = []
	session["world"]["chore_water"] = false
	session["world"]["chore_chapel"] = false
	session["world"]["chore_herbs"] = false
	session["world"]["willow_secret"] = false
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
	session["world"]["firewood_count"] = int(doc().get("firewood_needed", 3))
	session["world"]["prologue_created"] = true
	_grant_medallion(session)
	_grant_skip_kit(session)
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
	session["world"]["prologue_tunic"] = look


static func apply_creation(session: Dictionary, name: String, hair_style: String, hair_color: String, skin: String, tunic: String) -> void:
	choose_name(session, name)
	choose_look(session, tunic)
	ensure(session)
	session["world"]["prologue_hair_style"] = hair_style
	session["world"]["prologue_hair_color"] = hair_color
	session["world"]["prologue_skin"] = skin
	session["world"]["prologue_tunic"] = tunic
	session["world"]["prologue_created"] = true
	QuestRules.mark(session, "parish_arrival.create", "The parish book has a name.")


static func note_met(session: Dictionary, role: String) -> void:
	ensure(session)
	_push_unique(session["world"]["v1_met"], role.replace("_child", ""))


static func note_spoken_v4(session: Dictionary, role: String) -> void:
	ensure(session)
	_push_unique(session["world"]["v4_spoken"], role.replace("_child", ""))


static func chores_complete(session: Dictionary) -> bool:
	ensure(session)
	return bool(session["world"].get("chore_water", false)) and bool(session["world"].get("chore_chapel", false)) and bool(session["world"].get("chore_herbs", false))


static func firewood_ready(session: Dictionary) -> bool:
	ensure(session)
	return int(session["world"].get("firewood_count", 0)) >= int(doc().get("firewood_needed", 3))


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
	_keep_starter_weapon(session)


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
	var cap := int(doc().get("firewood_max", 4))
	session["world"]["firewood_count"] = mini(cap, int(session["world"].get("firewood_count", 0)) + 1)
	session["world"]["firewood_gathered"] = firewood_ready(session)
	session["world"]["carrying"] = "firewood"
	InventoryRules.grant_role(session, "firewood")


static func begin_aftermath(session: Dictionary) -> void:
	ensure(session)
	session["world"]["parish_ruined"] = true
	session["world"]["cinderella_missing"] = true
	session["world"]["prologue_stage"] = "aftermath"
	session["world"]["prologue_age"] = 18
	session["world"]["carrying"] = ""
	session["calendar"]["total_minutes"] = 1140
	QuestRules.mark(session, "firewood_errand.return", "The yard is wrong. Smoke, and no voices.")


static func take_medallion(session: Dictionary) -> void:
	ensure(session)
	session["world"]["medallion_found"] = true
	session["world"]["ashes_quest"] = "started"
	session["world"]["prologue_stage"] = "aftermath"
	_grant_medallion(session)
	QuestRules.mark(session, "ashes_of_the_scorched_moon.medallion", "The blackened-brass medallion is in your pack.")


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
	var now := stage(session)
	if now in ["aftermath", "situla", "none"]:
		return []
	var age := int(session["world"].get("prologue_age", 18))
	var adult := now in ["v3", "v4", "woods"] or age >= 15
	var cinder := "cinderella" if adult else "cinderella_child"
	if now in ["v1", "v2"]:
		cinder = "cinderella_child"
	return [
		{"x": 12, "y": 10, "role": "aldric", "kind": "npc"},
		{"x": 17, "y": 15, "role": "garret", "kind": "npc"},
		{"x": 11, "y": 14, "role": cinder, "kind": "npc"},
		{"x": 10, "y": 15, "role": "milo", "kind": "npc"},
		{"x": 13, "y": 15, "role": "tessa", "kind": "npc"},
	]


static func world_markers(session: Dictionary, zone_id: String) -> Array:
	ensure(session)
	var out: Array = []
	var stage := stage(session)
	if zone_id == "saint_caelum" and stage == "v1":
		if int(session["world"].get("slates_held", 0)) < 1:
			out.append({"x": 9, "y": 12, "role": "slate", "kind": "pickup"})
		if int(session["world"].get("slates_held", 0)) < 2:
			out.append({"x": 14, "y": 11, "role": "slate", "kind": "pickup"})
		if int(session["world"].get("slates_held", 0)) < 3:
			out.append({"x": 8, "y": 16, "role": "slate", "kind": "pickup"})
	if zone_id == "saint_caelum_dormitory" and stage == "v1":
		out.append({"x": 2, "y": 3, "role": "kitchen_bench", "kind": "scenery"})
		if str(session["world"].get("carrying", "")) != "loaf" and not bool(session["world"].get("loaf_taken", false)):
			out.append({"x": 4, "y": 3, "role": "loaf", "kind": "pickup"})
	if zone_id == "saint_caelum" and stage == "v2":
		out.append({"x": 9, "y": 10, "role": "well", "kind": "scenery"})
		out.append({"x": 8, "y": 14, "role": "trough", "kind": "scenery"})
		out.append({"x": 22, "y": 18, "role": "quest_marker", "kind": "scenery"})
		out.append({"x": 22, "y": 19, "role": "garden_gate", "kind": "scenery"})
	if zone_id == "saint_caelum_garden" and stage == "v2":
		if not bool(session["world"].get("chore_herbs", false)):
			out.append({"x": 12, "y": 6, "role": "herbs", "kind": "pickup"})
			out.append({"x": 11, "y": 6, "role": "quest_marker", "kind": "scenery"})
	if zone_id == "saint_caelum_chapel" and stage == "v2" and not bool(session["world"].get("chore_chapel", false)):
		out.append({"x": 2, "y": 4, "role": "hymnal", "kind": "pickup"})
		out.append({"x": 4, "y": 4, "role": "hymnal", "kind": "pickup"})
	if zone_id == "saint_caelum" and stage == "v3":
		out.append({"x": 18, "y": 16, "role": "dummy", "kind": "scenery"})
		out.append({"x": 16, "y": 17, "role": "rune_fire", "kind": "scenery"})
		out.append({"x": 19, "y": 17, "role": "rune_shape", "kind": "scenery"})
		out.append({"x": 17, "y": 18, "role": "rune_ward", "kind": "scenery"})
	if zone_id == "saint_caelum_woods" and stage == "woods":
		var taken := int(session["world"].get("firewood_count", 0))
		var spots := [Vector2i(8, 8), Vector2i(12, 9), Vector2i(10, 13), Vector2i(14, 12)]
		for i in spots.size():
			if i >= taken:
				out.append({"x": spots[i].x, "y": spots[i].y, "role": "firewood", "kind": "pickup"})
	if zone_id == "saint_caelum_woods" and stage == "v2" and not bool(session["world"].get("willow_secret", false)):
		out.append({"x": 11, "y": 11, "role": "willow_beam", "kind": "scenery"})
	return out


static func try_interact_prop(session: Dictionary, role: String) -> String:
	ensure(session)
	var world: Dictionary = session["world"]
	if role == "slate" and stage(session) == "v1":
		world["slates_held"] = int(world.get("slates_held", 0)) + 1
		InventoryRules.grant_role(session, "slate")
		if int(world["slates_held"]) >= 3:
			world["kindness_done"] = true
			QuestRules.mark(session, "parish_arrival.kindness", "The prayer-slates are stacked by the chapel step.")
			return "The last slate clicks into the stack. The chapel step is tidy."
		return "You pick up a prayer-slate. %d of 3." % int(world["slates_held"])
	if role == "loaf" and stage(session) == "v1":
		world["carrying"] = "loaf"
		world["loaf_taken"] = true
		InventoryRules.grant_role(session, "loaf")
		return "The loaf is still warm. Cinderella will want it."
	if role == "well" and stage(session) == "v2":
		world["carrying"] = "bucket"
		InventoryRules.grant_role(session, "bucket")
		return "The bucket fills. Carry it to the kitchen trough."
	if role == "trough" and stage(session) == "v2":
		if str(world.get("carrying", "")) != "bucket":
			return "The trough is low. Draw water at the well first."
		world["carrying"] = ""
		InventoryRules.take(session, "well_bucket", 1)
		world["chore_water"] = true
		QuestRules.mark(session, "parish_chores.water", "Well water fills the kitchen trough.")
		return "You empty the bucket into the trough. The herbs will drink tonight."
	if role == "hymnal" and stage(session) == "v2":
		world["chore_chapel"] = true
		InventoryRules.grant_role(session, "hymnal")
		QuestRules.mark(session, "parish_chores.chapel", "Pews dusted. Hymnals stacked.")
		return "You dust the pews and stack the hymnals square."
	if role == "herbs" and stage(session) == "v2":
		world["chore_herbs"] = true
		InventoryRules.grant_role(session, "herbs")
		QuestRules.mark(session, "parish_chores.herbs", "Mint and damp soil. The beds are clean.")
		return "You weed the beds and tie a small harvest."
	if role == "willow_beam" and stage(session) == "v2":
		world["willow_secret"] = true
		QuestRules.mark(session, "willow_secret.willow", "Initials on the bell-beam. A stone skipped twice.")
		return "Cinderella grins. You skip a stone, then carve two initials in the old beam."
	if role.begins_with("rune_") and stage(session) == "v3":
		var rune_id := role.trim_prefix("rune_")
		learn_rune(session, rune_id)
		return "You hold %s in the core. Brother Garret nods once." % rune_id.to_upper()
	if role == "firewood" and stage(session) == "woods":
		gather_firewood(session)
		var have := int(world.get("firewood_count", 0))
		var need := int(doc().get("firewood_needed", 3))
		if have >= need:
			return "Bundle %d. That is enough for the kitchen. Walk home before the lamps." % have
		return "You bind a dry bundle. %d gathered." % have
	return ""


static func aftermath_marks(session: Dictionary) -> Array:
	if not parish_ruined(session):
		return []
	return [
		{"x": 11, "y": 13, "role": "smoke", "kind": "scenery"},
		{"x": 14, "y": 12, "role": "smoke", "kind": "scenery"},
		{"x": 10, "y": 14, "role": "bench", "kind": "scenery"},
		{"x": 13, "y": 16, "role": "bench", "kind": "scenery"},
		{"x": 12, "y": 10, "role": "aldric_fallen", "kind": "scenery"},
		{"x": 17, "y": 15, "role": "garret_fallen", "kind": "scenery"},
		{"x": 10, "y": 15, "role": "milo_fallen", "kind": "scenery"},
		{"x": 13, "y": 15, "role": "tessa_fallen", "kind": "scenery"},
	]


static func chapel_marks(session: Dictionary) -> Array:
	if not parish_ruined(session):
		return [{"x": 2, "y": 3, "role": "aldric", "kind": "npc"}]
	if bool(session["world"].get("medallion_found", false)):
		return [{"x": 3, "y": 4, "role": "aldric_fallen", "kind": "scenery"}]
	return [{"x": 3, "y": 4, "role": "aldric_fallen", "kind": "scenery"}, {"x": 3, "y": 3, "role": "medallion", "kind": "pickup"}]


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


static func _grant_skip_kit(session: Dictionary) -> void:
	if typeof(session.get("party")) != TYPE_ARRAY or session["party"].is_empty():
		return
	var pc: Dictionary = session["party"][0]
	_keep_starter_weapon(session)
	for rune_id in doc().get("runes", ["fire", "shape", "ward"]):
		learn_rune(session, str(rune_id))
	combine_runes(session)
	var traits: Array = pc.get("traits", [])
	if traits.is_empty():
		pc["traits"] = ["trait_forged_body"]
	if str(session["world"].get("prologue_leaning", "")) == "":
		var stats: Dictionary = pc.get("stats", {})
		stats["con"] = int(stats.get("con", 5)) + 1
		pc["stats"] = stats
		session["world"]["prologue_leaning"] = "garden"


static func _keep_starter_weapon(session: Dictionary) -> void:
	if typeof(session.get("party")) != TYPE_ARRAY or session["party"].is_empty():
		return
	var pc: Dictionary = session["party"][0]
	var owned: Array = pc.get("weapons", [])
	var practiced: Array = weapon_families()
	var starter_kit: Array = ["sword", "dagger", "spear"]
	var kept: Array = []
	for weapon_id in owned:
		var id := str(weapon_id)
		if id in practiced and id not in starter_kit:
			continue
		_push_unique(kept, id)
	if kept.is_empty() or "sword" not in kept:
		_push_unique(kept, "sword")
	pc["weapons"] = kept
	var equipped := str(pc.get("equipped_weapon", "sword"))
	if equipped == "" or equipped == "unarmed" or (equipped in practiced and equipped not in kept):
		equipped = "sword"
	pc["equipped_weapon"] = equipped


static func _grant_medallion(session: Dictionary) -> void:
	var item_id := str(doc().get("medallion_id", "scorched_moon_medallion"))
	InventoryRules.grant(session, item_id, 1)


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
