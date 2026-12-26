class_name ImmersionSheet
extends RefCounted

## Life-skills panel: four pillars, lock state, Level 1-5, Legend badge, tooltips.

const TAB := 4
const COL_W := 154
const ROW_H := 18
const PILLAR_SHORT := {
	"crafting_artisan": "CRAFT",
	"gathering_wilderness": "WILD",
	"social_streetwise": "STREET",
	"scholarly_arcane": "ARCANE",
}


static func build(session: Dictionary) -> Array:
	if session.is_empty():
		return []
	var party = session.get("party")
	if typeof(party) != TYPE_ARRAY or party.is_empty() or typeof(party[0]) != TYPE_DICTIONARY:
		return []
	var pc: Dictionary = party[0]
	ImmersionRules.ensure_pc(pc)
	var out: Array = []
	var pillars: Array = ImmersionRules.pillars()
	for col in pillars.size():
		var pillar: Dictionary = pillars[col]
		out.append({
			"id": "pillar_%s" % str(pillar.get("id", col)),
			"col": col,
			"row": 0,
			"label": str(PILLAR_SHORT.get(str(pillar.get("id", "")), pillar.get("name", ""))),
			"hot": false,
		})
		var skill_ids: Array = pillar.get("skill_ids", [])
		for i in skill_ids.size():
			var skill_id := str(skill_ids[i])
			out.append({
				"id": skill_id,
				"col": col,
				"row": i + 1,
				"label": _skill_label(pc, skill_id),
				"hot": false,
			})
	return out


static func tooltip(session: Dictionary, skill_id: String) -> Dictionary:
	if session.is_empty() or skill_id == "" or skill_id.begins_with("pillar_"):
		return {}
	var row := ImmersionRules.skill(skill_id)
	if row.is_empty():
		return {}
	var pc: Dictionary = session["party"][0]
	var state := ImmersionRules.skill_state(pc, skill_id)
	var master := ImmersionRules.starter_master(skill_id)
	var lines: PackedStringArray = [str(row.get("summary", ""))]
	if not bool(state["unlocked"]):
		lines.append("LOCKED  Seek %s in %s" % [str(master.get("name", "a master")), str(master.get("settlement", "Situla")).capitalize()])
	else:
		var level := int(state["level"])
		if bool(state["is_legend"]):
			lines.append("LEGEND  %s" % str(row["legend"]["title"]))
			lines.append(str(row["legend"]["perk"]["label"]))
			lines.append(str(row["legend"]["capability"]["label"]))
		else:
			var nxt := ImmersionRules.xp_to_reach(mini(level + 1, ImmersionRules.regular_max()))
			lines.append("LEVEL %d/5  XP %d/%d  %s" % [level, int(state["xp"]), nxt if level < 5 else int(state["xp"]), _bar(int(state["xp"]), nxt if level < 5 else maxi(1, int(state["xp"])))])
			lines.append(_level_perk(row, level))
			if level < ImmersionRules.regular_max():
				lines.append("NEXT  %s" % _level_perk(row, level + 1))
			else:
				lines.append(_quest_line(row, state))
				lines.append(str(row["legend_quest"]["legend_name"]))
				lines.append("REWARD  %s" % str(row["legend"]["title"]))
				lines.append(str(row["legend"]["perk"]["label"]))
				lines.append(str(row["legend"]["capability"]["label"]))
	lines.append("MASTER  %s  %s" % [str(master.get("name", "")), str(master.get("settlement", "")).to_upper()])
	return {
		"title": str(row.get("name", skill_id)).to_upper(),
		"body": "\n".join(lines),
		"detail": str(row.get("legend_quest", {}).get("title", "")),
	}


static func _skill_label(pc: Dictionary, skill_id: String) -> String:
	var row := ImmersionRules.skill(skill_id)
	var state := ImmersionRules.skill_state(pc, skill_id)
	var name := str(row.get("short_name", skill_id))
	var short := _short(skill_id, name)
	if not bool(state["unlocked"]):
		return "%s LOCK" % short
	if bool(state["is_legend"]):
		return "%s LEGEND" % short
	var level := int(state["level"])
	var quest := ""
	if int(state["legend_stage"]) > 0 and int(state["legend_stage"]) < 4:
		quest = " Q%d" % int(state["legend_stage"])
	return "%s L%d%s" % [short, level, quest]


static func _level_perk(row: Dictionary, level: int) -> String:
	for entry in row.get("levels", []):
		if int(entry.get("level", 0)) == level:
			return str(entry.get("perk", {}).get("label", ""))
	return ""


static func _quest_line(row: Dictionary, state: Dictionary) -> String:
	var stage := int(state.get("legend_stage", 0))
	var quest: Dictionary = row.get("legend_quest", {})
	if stage <= 0:
		return "LEGEND QUEST locked until Level 5"
	if stage >= 4:
		return "LEGEND QUEST complete"
	var stages: Array = quest.get("stages", [])
	var current: Dictionary = stages[stage - 1] if stage - 1 < stages.size() else {}
	return "QUEST %d/3  %s" % [stage, str(current.get("name", ""))]


static func _short(skill_id: String, fallback: String) -> String:
	var table := {
		"smithing_brasscraft": "SMITH",
		"alchemy_pillcraft": "ALCH",
		"cooking_campcraft": "COOK",
		"runecraft_inscription": "RUNE",
		"mining_prospecting": "MINE",
		"herbalism_foraging": "HERB",
		"logging_fishing": "FISH",
		"beast_taming_tracking": "TRACK",
		"bartering_guildcraft": "BARTER",
		"appraisal_relic_lore": "APPRA",
		"stealth_larceny": "STEAL",
		"etiquette_performance": "ETIQ",
		"medicine_triage": "MEDIC",
		"aura_tempering": "AURA",
		"history_ancient_script": "HIST",
		"tactics_cartography": "TACT",
	}
	return str(table.get(skill_id, fallback))


static func _bar(xp: int, cap: int) -> String:
	if cap <= 0:
		return "[#####]"
	var fill := clampi(int(round(5.0 * float(xp) / float(cap))), 0, 5)
	var text := "["
	for i in 5:
		text += "#" if i < fill else "-"
	return text + "]"
