class_name M7Formulas
extends RefCounted

## Milestone 7 combat math. Every tunable is read from data/m7/rules.json.


static func core_sum(cores: Dictionary) -> int:
	return int(cores.get("lower", 0)) + int(cores.get("middle", 0)) + int(cores.get("upper", 0))


static func aura_rank(cores: Dictionary) -> int:
	return maxi(int(cores.get("lower", 0)), maxi(int(cores.get("middle", 0)), int(cores.get("upper", 0))))


static func power_rating(cores: Dictionary) -> int:
	return core_sum(cores)


static func hp_max(stats: Dictionary, cores: Dictionary, rules: Dictionary, passives: Dictionary = {}) -> int:
	var row: Dictionary = rules["hp"]
	var value := float(row["add"]) + float(row["con"]) * float(stats["con"]) + float(row["core_sum"]) * float(core_sum(cores))
	value *= 1.0 + float(passives.get("hp", 0.0))
	return Formulas.round_half_away(value)


static func mana_max(stats: Dictionary, cores: Dictionary, rules: Dictionary) -> int:
	var row: Dictionary = rules["mana"]
	var value := float(row["add"]) + float(row["int"]) * float(stats["int"]) + float(row["con"]) * float(stats["con"]) + float(row["core_sum"]) * float(core_sum(cores))
	return Formulas.round_half_away(value)


static func atk_base(stats: Dictionary, rules: Dictionary) -> float:
	var row: Dictionary = rules["atk"]
	return float(row["add"]) + float(row["str"]) * float(stats["str"])


static func def_base(stats: Dictionary, rules: Dictionary, passives: Dictionary = {}) -> float:
	var row: Dictionary = rules["def"]
	var value := float(row["add"]) + float(row["con"]) * float(stats["con"])
	return value * (1.0 + float(passives.get("def", 0.0)))


static func spd_base(stats: Dictionary, rules: Dictionary) -> float:
	var row: Dictionary = rules["spd"]
	return float(row["add"]) + float(row["dex"]) * float(stats["dex"])


static func rune_base(stats: Dictionary, rules: Dictionary) -> float:
	var row: Dictionary = rules["rune"]
	return float(row["add"]) + float(row["int"]) * float(stats["int"])


static func aura_mult(cores: Dictionary, rules: Dictionary) -> float:
	return 1.0 + float(rules["aura_per_rank"]) * float(aura_rank(cores))


static func move_tiles(cores: Dictionary, rules: Dictionary) -> int:
	var total := int(rules["base_move_tiles"])
	if aura_rank(cores) >= int(rules["aura_move_rank"]):
		total += int(rules["aura_move_bonus"])
	return total


static func hit_chance(dex_att: int, dex_def: int, rules: Dictionary, arc_name: String = "front", rune: bool = false) -> float:
	if rune:
		return 1.0
	var cfg: Dictionary = rules["hit"]
	var raw := float(cfg["base"]) + float(cfg["per_dex"]) * float(dex_att - dex_def)
	var base := clampf(raw, float(cfg["min"]), float(cfg["max"]))
	var boosted := base + M7Facing.hit_bonus(arc_name, rules)
	var cap := float(cfg["flank_cap"]) if arc_name != "front" else float(cfg["max"])
	return clampf(boosted, 0.0, cap)


static func crit_chance(luk: int, rules: Dictionary, arc_name: String = "front") -> float:
	var cfg: Dictionary = rules["crit"]
	var raw := float(cfg["base"]) + float(cfg["per_luk"]) * float(luk)
	var base := clampf(raw, float(cfg["min"]), float(cfg["max"]))
	var boosted := base + M7Facing.crit_bonus(arc_name, rules)
	var cap := float(cfg["back_cap"]) if arc_name == "back" else float(cfg["max"])
	return clampf(boosted, 0.0, cap)


static func delta_mult(delta: float, rules: Dictionary) -> float:
	var raw := pow(2.0, delta / float(rules["delta_k"]))
	var span: Array = rules["delta_clamp"]
	return clampf(raw, float(span[0]), float(span[1]))


static func raw_phys(atk: float, defence: float, weapon_mult: float, method_mult: float, rules: Dictionary) -> float:
	var k := float(rules["ratio_k"])
	return atk * weapon_mult * method_mult * (k / (k + defence))


static func raw_rune(rune_atk: float, defence: float, combo_mult: float, rules: Dictionary) -> float:
	var k := float(rules["ratio_k"])
	var resist := defence * float(rules["rune_resist_factor"])
	return rune_atk * combo_mult * (k / (k + resist))


static func resolve_hit(raw: float, aura: float, skill_mult: float, delta: float, arc_name: String, crit: bool, rarity_mult: float, block_mult: float, rules: Dictionary) -> int:
	var facing := M7Facing.damage_mult(arc_name, rules)
	var crit_mult := float(rules["crit"]["mult"]) if crit else 1.0
	var value := raw * aura * skill_mult * delta_mult(delta, rules) * facing * crit_mult * rarity_mult * block_mult
	return maxi(1, Formulas.round_half_away(value))


static func preview_basic(attacker: Dictionary, defender: Dictionary, rules: Dictionary, arc_name: String) -> Dictionary:
	var method: Dictionary = M7Data.method(str(attacker.get("method", "method_basic_sword")))
	var weapon: Dictionary = M7Data.equipment()["weapons"].get(str(attacker.get("weapon", "sword")), {"mult": 1.0})
	var raw := raw_phys(atk_base(attacker["stats"], rules), def_base(defender["stats"], rules, defender.get("passives", {})), float(weapon.get("mult", 1.0)), float(method.get("damage_mult", 1.0)), rules)
	var skill_pr := float(power_rating(attacker["cores"]))
	var def_pr := float(power_rating(defender["cores"])) + float(defender.get("guard_bonus", 0))
	var delta := skill_pr - def_pr
	var aura := aura_mult(attacker["cores"], rules)
	var low := apply_armour(resolve_hit(raw, aura, 1.0, delta, arc_name, false, 1.0, 1.0, rules), defender)
	var high := apply_armour(resolve_hit(raw, aura, 1.0, delta, arc_name, true, 1.0, 1.0, rules), defender)
	return {
		"low": low,
		"high": high,
		"hit": hit_chance(int(attacker["stats"]["dex"]), int(defender["stats"]["dex"]), rules, arc_name, false),
		"crit": crit_chance(int(attacker["stats"]["luk"]), rules, arc_name),
		"arc": arc_name,
	}


static func apply_armour(damage: int, defender: Dictionary) -> int:
	var armour: Dictionary = M7Data.equipment()["armour"].get(str(defender.get("armour", "none")), {"taken": 1.0})
	return maxi(1, Formulas.round_half_away(float(damage) * float(armour.get("taken", 1.0))))


static func combo_power(rune_ids: Array, rules: Dictionary) -> int:
	var total := 0
	var table: Dictionary = rules["rune_power"]
	for rune_id in rune_ids:
		var doc := M7Data.rune(str(rune_id))
		total += int(table.get(str(doc.get("rarity", "common")), 4))
	return total


static func combo_mult(rune_ids: Array, rules: Dictionary) -> float:
	var cfg: Dictionary = rules["combo"]
	var power := float(combo_power(rune_ids, rules))
	return 1.0 + float(cfg["power_scale"]) * (power / 4.0) + float(cfg["count_scale"]) * float(rune_ids.size() - 1)


static func combo_mana(rune_ids: Array, rarity: String, rules: Dictionary) -> int:
	var cfg: Dictionary = rules["combo"]
	var rarity_row: Dictionary = rules["rarity"].get(rarity, rules["rarity"]["common"])
	var base := int(cfg["mana_per_rune"]) * rune_ids.size()
	return maxi(0, Formulas.round_half_away(float(base) * float(rarity_row["mana"])))


static func combo_cooldown(rune_ids: Array, rarity: String, rules: Dictionary) -> int:
	var rarity_row: Dictionary = rules["rarity"].get(rarity, rules["rarity"]["common"])
	return maxi(0, rune_ids.size() - 1) + int(rarity_row["cooldown"])


static func skill_mana(base: int, rarity: String, rules: Dictionary, cost_cut: float = 0.0) -> int:
	var rarity_row: Dictionary = rules["rarity"].get(rarity, rules["rarity"]["common"])
	var value := float(base) * float(rarity_row["mana"]) * (1.0 - cost_cut)
	return maxi(0, Formulas.round_half_away(value))


static func skill_cooldown(base: int, rarity: String, rules: Dictionary) -> int:
	var rarity_row: Dictionary = rules["rarity"].get(rarity, rules["rarity"]["common"])
	return maxi(0, base + int(rarity_row["cooldown"]))


static func rarity_mult(rarity: String, rules: Dictionary) -> float:
	var rarity_row: Dictionary = rules["rarity"].get(rarity, rules["rarity"]["common"])
	return float(rarity_row["power"])


static func mana_regen(mana_cap: int, rules: Dictionary, bonus: float, waited: bool) -> int:
	var frac := float(rules["mana"]["regen_frac"]) * (1.0 + bonus)
	if waited:
		frac *= 2.0
	return maxi(0, Formulas.round_half_away(float(mana_cap) * frac))
