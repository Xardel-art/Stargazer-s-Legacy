class_name M7Mastery
extends RefCounted

## Earned Mastery. Combat gains soft-cap; skill gains apply once per id.


static func factor(mastery: float, rules: Dictionary) -> float:
	var cfg: Dictionary = rules.get("mastery", {})
	var k := float(cfg.get("k", 100.0))
	var value := maxf(0.0, mastery)
	return value / (value + k)


static func rank(mastery: float, rules: Dictionary) -> int:
	var step := int(rules.get("mastery", {}).get("rank_step", 25))
	if step <= 0:
		return 0
	return int(mastery / float(step))


static func stat_mult(mastery: float, rules: Dictionary) -> float:
	return 1.0 + float(rules.get("mastery", {}).get("stat_scale", 0.15)) * factor(mastery, rules)


static func gear_mult(mastery: float, rules: Dictionary) -> float:
	return 1.0 + float(rules.get("gear_mastery", {}).get("delta", 0.20)) * factor(mastery, rules)


static func ensure(pc: Dictionary) -> void:
	if not pc.has("mastery"):
		pc["mastery"] = 0.0
	if not pc.has("mastery_combat"):
		pc["mastery_combat"] = 0.0
	if typeof(pc.get("learned_skill_ids")) != TYPE_ARRAY:
		pc["learned_skill_ids"] = []


static func seed_known(pc: Dictionary) -> void:
	ensure(pc)
	for method_row in pc.get("methods", {}).get("learned", []):
		_remember(pc, str(method_row.get("method_id", "")))
	for art_id in pc.get("m7_arts", []):
		_remember(pc, str(art_id))
	for rune_id in pc.get("runes", []):
		_remember(pc, str(rune_id))
	for combo_id in pc.get("combinations", []):
		_remember(pc, str(combo_id))


static func learn_skill(pc: Dictionary, skill_id: String, rarity: String, rules: Dictionary) -> float:
	ensure(pc)
	if skill_id == "" or skill_id in pc["learned_skill_ids"]:
		return 0.0
	pc["learned_skill_ids"].append(skill_id)
	var table: Dictionary = rules.get("mastery", {}).get("skill", {})
	var gain := float(table.get(rarity, table.get("common", 2)))
	pc["mastery"] = float(pc["mastery"]) + gain
	return gain


static func learn_combo(pc: Dictionary, combo_id: String, rules: Dictionary) -> float:
	ensure(pc)
	if combo_id == "" or combo_id in pc["learned_skill_ids"]:
		return 0.0
	pc["learned_skill_ids"].append(combo_id)
	var gain := float(rules.get("mastery", {}).get("combo", 1))
	pc["mastery"] = float(pc["mastery"]) + gain
	return gain


static func combat_gain(player_pr: int, enemy_pr: int, rules: Dictionary) -> float:
	var cfg: Dictionary = rules.get("mastery", {})
	if enemy_pr <= player_pr - 3:
		return 0.0
	if enemy_pr >= player_pr + 3:
		return float(cfg.get("win_elite", 2.0))
	if enemy_pr >= player_pr:
		return float(cfg.get("win_even", 1.0))
	return float(cfg.get("win_low", 0.5))


static func grant_combat(pc: Dictionary, enemy_pr: int, rules: Dictionary, blocked: bool) -> float:
	ensure(pc)
	if blocked:
		return 0.0
	var player_pr := M7Formulas.power_rating(pc.get("cores", {}))
	var gain := combat_gain(player_pr, enemy_pr, rules)
	if gain <= 0.0:
		return 0.0
	var core_sum := maxi(1, M7Formulas.core_sum(pc.get("cores", {})))
	var cap := float(rules.get("mastery", {}).get("combat_cap_per_core", 15)) * float(core_sum)
	var room := maxf(0.0, cap - float(pc["mastery_combat"]))
	var applied := minf(gain, room)
	if applied <= 0.0:
		return 0.0
	pc["mastery_combat"] = float(pc["mastery_combat"]) + applied
	pc["mastery"] = float(pc["mastery"]) + applied
	return applied


static func _remember(pc: Dictionary, skill_id: String) -> void:
	if skill_id == "" or skill_id in pc["learned_skill_ids"]:
		return
	pc["learned_skill_ids"].append(skill_id)
