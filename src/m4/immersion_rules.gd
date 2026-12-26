class_name ImmersionRules
extends RefCounted

## Sixteen immersion skills: master unlock, practice XP 1-5, legend quests.

const DOC_PATH := "res://data/immersion_skills.json"
const STAGE_IDS := ["discover", "walk", "trial"]

static var _doc: Dictionary = {}


static func catalog() -> Dictionary:
	if _doc.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(DOC_PATH))
		if typeof(parsed) == TYPE_DICTIONARY:
			_doc = parsed
	return _doc


static func skills() -> Array:
	return catalog().get("skills", [])


static func skill(skill_id: String) -> Dictionary:
	for row in skills():
		if str(row.get("id", "")) == skill_id:
			return row
	return {}


static func skill_ids() -> Array:
	var out: Array = []
	for row in skills():
		out.append(str(row.get("id", "")))
	return out


static func pillars() -> Array:
	return catalog().get("pillars", [])


static func regular_max() -> int:
	return int(catalog().get("regular_max_level", 5))


static func xp_to_reach(level: int) -> int:
	var table: Array = catalog().get("xp_to_reach", [0, 0, 48, 120, 216, 360])
	if level < 0 or level >= table.size():
		return int(table[table.size() - 1])
	return int(table[level])


static func blank_skill() -> Dictionary:
	return {
		"unlocked": false,
		"level": 0,
		"xp": 0,
		"is_legend": false,
		"legend_stage": 0,
		"practice_count": 0,
		"lore_heard": false,
		"visited": [],
		"trial_ready": false,
	}


static func blank_state() -> Dictionary:
	var rows := {}
	for skill_id in skill_ids():
		rows[str(skill_id)] = blank_skill()
	return {"skills": rows, "titles": [], "capabilities": []}


static func ensure_pc(pc: Dictionary) -> void:
	if typeof(pc.get("immersion")) != TYPE_DICTIONARY:
		pc["immersion"] = blank_state()
	var state: Dictionary = pc["immersion"]
	if typeof(state.get("skills")) != TYPE_DICTIONARY:
		state["skills"] = {}
	if typeof(state.get("titles")) != TYPE_ARRAY:
		state["titles"] = []
	if typeof(state.get("capabilities")) != TYPE_ARRAY:
		state["capabilities"] = []
	for skill_id in skill_ids():
		var key := str(skill_id)
		if typeof(state["skills"].get(key)) != TYPE_DICTIONARY:
			state["skills"][key] = blank_skill()
		else:
			_fill_skill(state["skills"][key])
	pc["immersion"] = state


static func ensure_session(session: Dictionary) -> void:
	if session.is_empty():
		return
	var party = session.get("party")
	if typeof(party) != TYPE_ARRAY or party.is_empty() or typeof(party[0]) != TYPE_DICTIONARY:
		return
	ensure_pc(party[0])


static func skill_state(pc: Dictionary, skill_id: String) -> Dictionary:
	ensure_pc(pc)
	return pc["immersion"]["skills"][skill_id]


static func masters_for_npc(npc_id: String) -> Array:
	var out: Array = []
	for row in skills():
		for master in row.get("masters", []):
			if str(master.get("npc_id", "")) == npc_id:
				out.append(str(row["id"]))
				break
	return out


static func is_master(skill_id: String, npc_id: String) -> bool:
	var row := skill(skill_id)
	for master in row.get("masters", []):
		if str(master.get("npc_id", "")) == npc_id:
			return true
	return false


static func starter_master(skill_id: String) -> Dictionary:
	for master in skill(skill_id).get("masters", []):
		if str(master.get("role", "")) == "starter":
			return master
	var masters: Array = skill(skill_id).get("masters", [])
	return masters[0] if not masters.is_empty() else {}


static func unlock(session: Dictionary, skill_id: String, npc_id: String) -> Dictionary:
	ensure_session(session)
	var pc: Dictionary = session["party"][0]
	var row := skill(skill_id)
	if row.is_empty():
		return _fail("unknown_skill")
	if not is_master(skill_id, npc_id):
		return _fail("not_master")
	var state := skill_state(pc, skill_id)
	if bool(state["unlocked"]):
		return {"ok": true, "already": true, "skill_id": skill_id, "level": int(state["level"]), "logs": []}
	state["unlocked"] = true
	state["level"] = 1
	state["xp"] = 0
	var logs: Array = ["UNLOCK %s" % str(row["short_name"])]
	_push_logs(logs)
	return {"ok": true, "already": false, "skill_id": skill_id, "level": 1, "logs": logs}


static func practice(session: Dictionary, skill_id: String, action_id: String = "") -> Dictionary:
	ensure_session(session)
	var pc: Dictionary = session["party"][0]
	var row := skill(skill_id)
	if row.is_empty():
		return _fail("unknown_skill")
	var state := skill_state(pc, skill_id)
	if not bool(state["unlocked"]) or int(state["level"]) < 1:
		return _fail("locked")
	var xp := int(catalog().get("practice_xp", {}).get("guided", 12))
	if action_id != "":
		for action in row.get("practice_actions", []):
			if str(action.get("id", "")) == action_id:
				xp = int(action.get("xp", xp))
				break
	state["practice_count"] = int(state["practice_count"]) + 1
	var before := int(state["level"])
	state["xp"] = int(state["xp"]) + xp
	_apply_level(state)
	var logs: Array = ["+%d %s XP" % [xp, str(row["short_name"])]]
	if int(state["level"]) > before:
		logs.append("%s LV %d" % [str(row["short_name"]), int(state["level"])])
	if int(state["level"]) >= regular_max() and int(state["legend_stage"]) == 0 and not bool(state["is_legend"]):
		state["legend_stage"] = 1
		logs.append("LEGEND QUEST %s" % str(row["short_name"]))
	_push_logs(logs)
	return {
		"ok": true,
		"skill_id": skill_id,
		"xp": int(state["xp"]),
		"level": int(state["level"]),
		"gained": xp,
		"legend_stage": int(state["legend_stage"]),
		"logs": logs,
	}


static func talk_npc(session: Dictionary, npc_id: String) -> Dictionary:
	ensure_session(session)
	note_zone(session, str(session.get("location", {}).get("zone_id", "")))
	var logs: Array = []
	var taught := masters_for_npc(npc_id)
	var pc: Dictionary = session["party"][0]
	for skill_id in taught:
		var state := skill_state(pc, str(skill_id))
		if not bool(state["unlocked"]):
			var opened := unlock(session, str(skill_id), npc_id)
			logs.append_array(opened.get("logs", []))
		elif int(state["legend_stage"]) == 3 and not bool(state["is_legend"]):
			state["trial_ready"] = true
			var trial := advance_legend(session, str(skill_id))
			logs.append_array(trial.get("logs", []))
			if not bool(trial.get("ok", false)):
				var drilled := practice(session, str(skill_id), _guided_action(str(skill_id)))
				logs.append_array(drilled.get("logs", []))
		elif int(state["level"]) < regular_max() or not bool(state["is_legend"]):
			var drilled := practice(session, str(skill_id), _guided_action(str(skill_id)))
			logs.append_array(drilled.get("logs", []))
	for row in skills():
		var skill_id := str(row["id"])
		var state := skill_state(pc, skill_id)
		if int(state.get("legend_stage", 0)) != 1:
			continue
		var lore_id := str(row.get("legend_quest", {}).get("stages", [{}])[0].get("requires", {}).get("lore_npc_id", ""))
		if lore_id == npc_id:
			state["lore_heard"] = true
			var found := advance_legend(session, skill_id)
			logs.append_array(found.get("logs", []))
	return {"ok": true, "npc_id": npc_id, "logs": logs}


static func note_zone(session: Dictionary, zone_id: String) -> void:
	if zone_id == "":
		return
	ensure_session(session)
	var pc: Dictionary = session["party"][0]
	for skill_id in skill_ids():
		var state := skill_state(pc, str(skill_id))
		if not bool(state["unlocked"]):
			continue
		var visited: Array = state["visited"]
		if zone_id not in visited:
			visited.append(zone_id)
		if int(state["legend_stage"]) == 2:
			advance_legend(session, str(skill_id))


static func advance_legend(session: Dictionary, skill_id: String) -> Dictionary:
	ensure_session(session)
	var pc: Dictionary = session["party"][0]
	var row := skill(skill_id)
	if row.is_empty():
		return _fail("unknown_skill")
	var state := skill_state(pc, skill_id)
	if bool(state["is_legend"]):
		return _fail("already_legend")
	if int(state["level"]) < regular_max():
		return _fail("need_level_5")
	if int(state["legend_stage"]) <= 0:
		state["legend_stage"] = 1
	var stage_i := int(state["legend_stage"]) - 1
	if stage_i < 0 or stage_i >= STAGE_IDS.size():
		return _fail("bad_stage")
	var stage: Dictionary = row["legend_quest"]["stages"][stage_i]
	var gate := _stage_ready(session, state, stage)
	if not bool(gate.get("ok", false)):
		return gate
	var logs: Array = []
	if stage_i < 2:
		state["legend_stage"] = stage_i + 2
		logs.append("%s %s" % [str(row["short_name"]), str(STAGE_IDS[stage_i + 1]).to_upper()])
		_push_logs(logs)
		return {"ok": true, "skill_id": skill_id, "legend_stage": int(state["legend_stage"]), "logs": logs}
	return _become_legend(session, skill_id)


static func field_practice(session: Dictionary, skill_id: String) -> Dictionary:
	var row := skill(skill_id)
	var action_id := ""
	for action in row.get("practice_actions", []):
		if str(action.get("kind", "")) == "field":
			action_id = str(action["id"])
			break
	return practice(session, skill_id, action_id)


static func bonuses(pc: Dictionary) -> Dictionary:
	ensure_pc(pc)
	var out := {
		"atk": 0.0,
		"def": 0.0,
		"rune": 0.0,
		"heal": 0.0,
		"rest_hp": 0.0,
		"gold_find": 0.0,
		"gather_qty": 0.0,
		"sell": 0.0,
		"buy": 0.0,
		"track": 0.0,
		"appraise": 0.0,
		"stealth": 0.0,
		"affinity": 0.0,
		"field_heal": 0.0,
		"mana_regen": 0.0,
		"knowledge": 0.0,
		"travel": 0.0,
	}
	for row in skills():
		var skill_id := str(row["id"])
		var state := skill_state(pc, skill_id)
		if not bool(state["unlocked"]):
			continue
		var level := int(state["level"])
		for entry in row.get("levels", []):
			if int(entry.get("level", 0)) == level:
				_add_perk(out, entry.get("perk", {}))
		if bool(state["is_legend"]):
			_add_perk(out, row.get("legend", {}).get("perk", {}))
			if skill_id == "smithing_brasscraft":
				out["def"] = float(out["def"]) + 4.0
			if skill_id == "bartering_guildcraft":
				out["sell"] = float(out["sell"]) + 0.15
	return out


static func buy_price(pc: Dictionary, price: int) -> int:
	var cut := float(bonuses(pc).get("buy", 0.0))
	return maxi(1, int(round(float(price) * (1.0 - cut))))


static func sell_price(pc: Dictionary, price: int) -> int:
	var bonus := float(bonuses(pc).get("sell", 0.0))
	return maxi(0, int(round(float(price) * (1.0 + bonus))))


static func _become_legend(session: Dictionary, skill_id: String) -> Dictionary:
	var pc: Dictionary = session["party"][0]
	var row := skill(skill_id)
	var state := skill_state(pc, skill_id)
	state["is_legend"] = true
	state["legend_stage"] = 4
	state["level"] = regular_max()
	var title := str(row["legend"]["title"])
	var capability := str(row["legend"]["capability"]["id"])
	if title not in pc["immersion"]["titles"]:
		pc["immersion"]["titles"].append(title)
	if capability not in pc["immersion"]["capabilities"]:
		pc["immersion"]["capabilities"].append(capability)
	var boost := float(row["legend"].get("mastery_boost", 8))
	pc["mastery"] = float(pc.get("mastery", 0.0)) + boost
	if str(row["legend"]["perk"].get("stat", "")) == "knowledge":
		pc["knowledge"] = int(pc.get("knowledge", 0)) + int(row["legend"]["perk"].get("amount", 0))
	var logs: Array = [
		"LEGEND %s" % str(row["short_name"]),
		title.to_upper(),
		"+%s MASTERY" % str(snapped(boost, 0.1)),
	]
	_push_logs(logs)
	return {"ok": true, "skill_id": skill_id, "legend_stage": 4, "is_legend": true, "logs": logs}


static func _stage_ready(session: Dictionary, state: Dictionary, stage: Dictionary) -> Dictionary:
	var req: Dictionary = stage.get("requires", {})
	if int(state["level"]) < int(req.get("min_level", 5)):
		return _fail("need_level_5")
	if int(state["practice_count"]) < int(req.get("min_practice", 0)):
		return _fail("need_practice")
	var lore_id := str(req.get("lore_npc_id", ""))
	if lore_id != "" and not bool(state.get("lore_heard", false)):
		return _fail("need_lore")
	var zone_id := str(req.get("visit_zone", ""))
	if zone_id != "" and zone_id not in state.get("visited", []):
		return _fail("need_visit")
	var item_id := str(req.get("item_id", ""))
	if item_id != "" and _item_qty(session, item_id) < int(req.get("item_qty", 1)):
		return _fail("need_item")
	if int(session.get("gold", 0)) < int(req.get("gold_min", 0)):
		return _fail("need_gold")
	var master_id := str(req.get("master_npc_id", ""))
	if master_id != "" and not bool(state.get("trial_ready", false)):
		return _fail("need_trial")
	return {"ok": true}


static func _apply_level(state: Dictionary) -> void:
	var xp := int(state["xp"])
	var level := 1
	for nxt in range(2, regular_max() + 1):
		if xp >= xp_to_reach(nxt):
			level = nxt
	state["level"] = mini(level, regular_max())


static func _guided_action(skill_id: String) -> String:
	for action in skill(skill_id).get("practice_actions", []):
		if str(action.get("kind", "")) == "guided":
			return str(action["id"])
	return ""


static func _item_qty(session: Dictionary, item_id: String) -> int:
	var total := 0
	for row in session.get("inventory", []):
		if str(row.get("item_id", "")) == item_id:
			total += int(row.get("qty", 0))
	return total


static func _add_perk(out: Dictionary, perk: Dictionary) -> void:
	var stat := str(perk.get("stat", ""))
	if stat == "":
		return
	out[stat] = float(out.get(stat, 0.0)) + float(perk.get("amount", 0.0))


static func _fill_skill(state: Dictionary) -> void:
	var blank := blank_skill()
	for key in blank.keys():
		if not state.has(key):
			state[key] = blank[key]
	if typeof(state.get("visited")) != TYPE_ARRAY:
		state["visited"] = []


static func _fail(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason, "logs": []}


static func _push_logs(logs: Array) -> void:
	if logs.is_empty():
		return
	var loop := Engine.get_main_loop()
	if loop == null:
		return
	var game = loop.root.get_node_or_null("Game")
	if game == null or not game.has_method("push_log"):
		return
	for line in logs:
		game.push_log(str(line))
