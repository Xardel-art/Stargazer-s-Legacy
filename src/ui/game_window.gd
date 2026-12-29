class_name GameWindow
extends RefCounted

## Unified Hero's Adventure-style tabs for the parish game window.

const TAB_STATUS := 0
const TAB_INVENTORY := 1
const TAB_ABILITIES := 2
const TAB_SKILLS := 3
const TAB_QUESTS := 4
const TAB_TEAM := 5
const TAB_COUNT := 6
const LABELS := ["STATUS", "INV", "ABIL", "SKILL", "QUEST", "TEAM"]
const FILTER_LABELS := ["ALL", "ARMS", "ARMOR", "USE", "MATS", "QUEST"]
const FILTER_IDS := ["all", "weapons", "armor", "consumables", "materials", "quest"]


static func tab_for_key(key: Key) -> int:
	match key:
		KEY_C:
			return TAB_STATUS
		KEY_I:
			return TAB_INVENTORY
		KEY_K:
			return TAB_ABILITIES
		KEY_L:
			return TAB_SKILLS
		KEY_J:
			return TAB_QUESTS
		KEY_P:
			return TAB_TEAM
		_:
			return -1


static func ability_rows(session: Dictionary) -> Array:
	var out: Array = []
	if session.is_empty():
		return out
	var pc: Dictionary = session["party"][0]
	M7Methods.ensure(pc)
	for method_id in M7Methods.known(pc):
		var doc := M7Data.method(str(method_id))
		var rarity := str(doc.get("rarity", "common"))
		var tag := "MAIN" if str(method_id) == M7Methods.main_id(pc) else "KNOWN"
		out.append({
			"id": "method_%s" % method_id,
			"label": "%s  %s" % [tag, str(doc.get("name", method_id)).to_upper()],
			"rarity": rarity,
			"kind": "method",
		})
	for rune_id in ["fire", "shape", "ward"]:
		var rune := M7Data.rune(str(rune_id))
		if rune.is_empty():
			continue
		var learned: Array = session.get("world", {}).get("prologue_runes", [])
		if str(rune_id) in learned or PrologueRules.stage(session) in ["v3", "v4", "woods", "aftermath", "situla", "none"]:
			out.append({
				"id": "rune_%s" % rune_id,
				"label": "RUNE  %s" % str(rune.get("name", rune_id)).to_upper(),
				"rarity": str(rune.get("rarity", "common")),
				"kind": "rune",
			})
	var arts: Array = pc.get("m7_arts", [])
	if arts.is_empty():
		arts = pc.get("weapon_arts", {}).get("learned", [])
	for art_row in arts:
		var art_id := str(art_row) if typeof(art_row) != TYPE_DICTIONARY else str(art_row.get("weapon_art_id", art_row.get("id", "")))
		var art := M7Data.art(art_id)
		if art.is_empty() and art_id == "":
			continue
		out.append({
			"id": "art_%s" % art_id,
			"label": "ART  %s" % str(art.get("name", art_id)).to_upper(),
			"rarity": str(art.get("rarity", "common")),
			"kind": "art",
		})
	var cores: Dictionary = pc.get("cores", {})
	for skill in M7Cores.known_actives(cores):
		var skill_id := str(skill.get("id", skill)) if typeof(skill) == TYPE_DICTIONARY else str(skill)
		out.append({
			"id": "passive_%s" % skill_id,
			"label": "PASSIVE  %s" % skill_id.replace("_", " ").to_upper(),
			"rarity": "uncommon",
			"kind": "passive",
		})
	if MoralityRules.has_hook(session, "kind_heart"):
		out.append({"id": "hook_kind", "label": "PASSIVE  KIND HEART", "rarity": "rare", "kind": "passive"})
	if MoralityRules.has_hook(session, "cold_edge"):
		out.append({"id": "hook_cold", "label": "PASSIVE  COLD EDGE", "rarity": "uncommon", "kind": "passive"})
	return out


static func team_rows(session: Dictionary) -> Array:
	var out: Array = []
	var pc_name := "PROTAGONIST"
	if not session.is_empty() and typeof(session.get("party")) == TYPE_ARRAY and not session["party"].is_empty():
		pc_name = str(session["party"][0].get("display_name", pc_name)).to_upper()
	out.append({"id": "team_pc", "label": "1  %s  ACTIVE" % pc_name})
	out.append({"id": "team_isolde", "label": "2  ISOLDE  (LATER)"})
	out.append({"id": "team_seraphina", "label": "3  SERAPHINA  (LATER)"})
	out.append({"id": "team_nyra", "label": "4  NYRA  (LATER)"})
	return out


static func rarity_color(rarity: String) -> Color:
	return InventoryRules.rarity_color(rarity)
