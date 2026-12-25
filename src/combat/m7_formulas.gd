class_name M7Formulas
extends RefCounted

## Milestone 7 combat math. Every tunable is read from data/m7/rules.json.


static func core_sum(cores: Dictionary) -> int:
	return int(cores.get("lower", 0)) + int(cores.get("middle", 0)) + int(cores.get("upper", 0))


static func aura_rank(cores: Dictionary) -> int:
	return maxi(int(cores.get("lower", 0)), maxi(int(cores.get("middle", 0)), int(cores.get("upper", 0))))


static func power_rating(cores: Dictionary) -> int:
	return core_sum(cores)


static func hp_max(stats: Dictionary, cores: Dictionary, rules: Dictionary, passives: Dictionary = {}, mastery: float = 0.0) -> int:
	var row: Dictionary = rules["hp"]
	var value := float(row["add"]) + float(row["con"]) * float(stats["con"]) + float(row["core_sum"]) * float(core_sum(cores))
	value *= M7Mastery.stat_mult(mastery, rules)
	value *= 1.0 + float(passives.get("hp", 0.0))
	return Formulas.round_half_away(value)


static func mana_max(stats: Dictionary, cores: Dictionary, rules: Dictionary, mastery: float = 0.0) -> int:
	var row: Dictionary = rules["mana"]
	var value := float(row["add"]) + float(row["int"]) * float(stats["int"]) + float(row["con"]) * float(stats["con"]) + float(row["core_sum"]) * float(core_sum(cores))
	value *= M7Mastery.stat_mult(mastery, rules)
	return Formulas.round_half_away(value)


static func off_stat(stats: Dictionary, weapon_id: String, rules: Dictionary, method_id: String = "") -> float:
	var weapon: Dictionary = M7Data.equipment()["weapons"].get(weapon_id, {})
	var finesse := bool(weapon.get("finesse", false)) or method_id == "method_swift_sword"
	var strength := float(stats.get("str", 0))
	if not finesse:
		return strength
	var cfg: Dictionary = rules.get("finesse", {})
	return maxf(strength, float(cfg.get("dex", 0.70)) * float(stats.get("dex", 0)) + float(cfg.get("str", 0.30)) * strength)


static func atk_base(stats: Dictionary, rules: Dictionary, mastery: float = 0.0, weapon_id: String = "sword", method_id: String = "") -> float:
	var row: Dictionary = rules["atk"]
	var value := float(row["add"]) + float(row["str"]) * off_stat(stats, weapon_id, rules, method_id)
	return value * M7Mastery.stat_mult(mastery, rules)


static func def_base(stats: Dictionary, rules: Dictionary, passives: Dictionary = {}, mastery: float = 0.0) -> float:
	var row: Dictionary = rules["def"]
	var value := float(row["add"]) + float(row["con"]) * float(stats["con"])
	value *= M7Mastery.stat_mult(mastery, rules)
	return value * (1.0 + float(passives.get("def", 0.0)))


static func mdef_base(stats: Dictionary, rules: Dictionary, mastery: float = 0.0) -> float:
	var row: Dictionary = rules.get("mdef", {"add": 6.0, "int": 1.5, "con": 0.5})
	var value := float(row["add"]) + float(row["int"]) * float(stats["int"]) + float(row["con"]) * float(stats["con"])
	return value * M7Mastery.stat_mult(mastery, rules)


static func spd_base(stats: Dictionary, rules: Dictionary) -> float:
	var row: Dictionary = rules["spd"]
	return float(row["add"]) + float(row["dex"]) * float(stats["dex"])


static func rune_base(stats: Dictionary, rules: Dictionary, mastery: float = 0.0) -> float:
	var row: Dictionary = rules["rune"]
	var value := float(row["add"]) + float(row["int"]) * float(stats["int"])
	return value * M7Mastery.stat_mult(mastery, rules)


static func aura_mult(cores: Dictionary, rules: Dictionary) -> float:
	return 1.0 + float(rules["aura_per_rank"]) * float(aura_rank(cores))


static func passive_mult(cores: Dictionary, rules: Dictionary) -> float:
	return 1.0 + float(rules["aura_per_rank"]) * float(aura_rank(cores)) + M7Cores.skill_bonus(cores, rules)


static func armour_pen(strength: int, rules: Dictionary) -> float:
	var cfg: Dictionary = rules.get("armour_pen", {})
	return clampf(float(cfg.get("per_str", 0.015)) * float(maxi(0, strength - int(cfg.get("str_floor", 5)))), 0.0, float(cfg.get("max", 0.25)))


static func guard_break(strength: int, rules: Dictionary) -> float:
	var cfg: Dictionary = rules.get("guard_break", {})
	return clampf(float(cfg.get("per_str", 0.005)) * float(maxi(0, strength - int(cfg.get("str_floor", 6)))), 0.0, float(cfg.get("max", 0.10)))


static func status_res(con: int, rules: Dictionary) -> float:
	var cfg: Dictionary = rules.get("status_res", {})
	return clampf(float(cfg.get("per_con", 0.02)) * float(con), 0.0, float(cfg.get("max", 0.45)))


static func gear_atb(strength: int, gear_atb_value: float, rules: Dictionary) -> float:
	var cfg: Dictionary = rules.get("gear_atb", {})
	var relief := clampf(float(cfg.get("relief_per_str", 0.04)) * float(maxi(0, strength - int(cfg.get("str_floor", 6)))), 0.0, float(cfg.get("relief_max", 0.75)))
	return minf(0.0, gear_atb_value * (1.0 - relief))


static func atb_rate(stats: Dictionary, mastery: float, gear_atb_value: float, rules: Dictionary, waited: bool = false) -> float:
	var cfg: Dictionary = rules.get("atb", {})
	var factor := M7Mastery.factor(mastery, rules)
	var raw := spd_base(stats, rules) * (1.0 + float(cfg.get("mastery_scale", 0.08)) * factor + gear_atb(int(stats.get("str", 0)), gear_atb_value, rules))
	var rate := clampf(raw, float(cfg.get("min", 65.0)), float(cfg.get("max", 175.0)))
	if waited:
		rate = minf(rate * float(rules.get("wait_atb_mult", 2.0)), float(cfg.get("wait_max", 260.0)))
	return rate


static func weapon_mult(weapon: Dictionary, mastery: float, rules: Dictionary) -> float:
	var factor := M7Mastery.factor(mastery, rules)
	var gear := M7Mastery.gear_mult(mastery, rules)
	var flat := float(rules.get("gear_mastery", {}).get("weapon_flat", 0.05))
	return 1.0 + (float(weapon.get("mult", 1.0)) - 1.0) * gear + flat * factor


static func armour_taken(armour: Dictionary, mastery: float, rules: Dictionary) -> float:
	var taken := float(armour.get("taken", 1.0))
	var gear := M7Mastery.gear_mult(mastery, rules)
	var floor_taken := float(rules.get("gear_mastery", {}).get("taken_min", 0.70))
	return clampf(1.0 - (1.0 - taken) * gear, floor_taken, 1.0)


static func shield_block(shield: Dictionary, mastery: float, rules: Dictionary) -> float:
	var block := float(shield.get("block", 0.0))
	var cap := float(rules.get("gear_mastery", {}).get("block_max", 0.35))
	return clampf(block * M7Mastery.gear_mult(mastery, rules), 0.0, cap)


static func effective_def(defence: float, pen: float, ignore_armour: float, rules: Dictionary) -> float:
	var floor_frac := float(rules.get("armour_pen", {}).get("def_floor", 0.35))
	var reduced := defence * (1.0 - pen) * (1.0 - ignore_armour)
	return maxf(defence * floor_frac, reduced)


static func loot_weight(luk: int, rules: Dictionary) -> float:
	var cfg: Dictionary = rules.get("loot_luk", {})
	return 1.0 + minf(float(cfg.get("max", 0.25)), float(cfg.get("per", 0.01)) * float(luk))


static func void_trigger(luk: int, rules: Dictionary) -> float:
	var cfg: Dictionary = rules.get("void", {})
	return clampf(float(cfg.get("trigger_base", 0.25)) + float(cfg.get("trigger_per_luk", 0.02)) * float(luk), float(cfg.get("trigger_min", 0.25)), float(cfg.get("trigger_max", 0.65)))


static func mana_regen_pct(intel: int, res_regen: float, rules: Dictionary) -> float:
	var cfg: Dictionary = rules.get("mana_regen", {})
	var raw := float(cfg.get("base", 0.08)) + float(cfg.get("per_int", 0.002)) * float(maxi(0, intel - int(cfg.get("int_floor", 5)))) + res_regen
	return clampf(raw, float(cfg.get("min", 0.08)), float(cfg.get("max", 0.20)))


static func move_tiles(cores: Dictionary, rules: Dictionary) -> int:
	var total := int(rules["base_move_tiles"])
	if aura_rank(cores) >= int(rules["aura_move_rank"]):
		total += int(rules["aura_move_bonus"])
	return total


static func retaliation_mult(points: int) -> float:
	if points >= 5:
		return 3.0
	if points >= 4:
		return 1.5
	return 1.0


static func retaliation_cap(locked: bool) -> int:
	return 4 if locked else 5


static func hit_chance(dex_att: int, dex_def: int, rules: Dictionary, arc_name: String = "front", rune: bool = false) -> float:
	if rune:
		return 1.0
	var cfg: Dictionary = rules["hit"]
	var raw := float(cfg["base"]) + float(cfg["per_dex"]) * float(dex_att - dex_def)
	var base := clampf(raw, float(cfg["min"]), float(cfg["max"]))
	var boosted := base + M7Facing.hit_bonus(arc_name, rules)
	var cap := float(cfg["flank_cap"]) if arc_name != "front" else float(cfg["max"])
	return clampf(boosted, 0.0, cap)


static func crit_chance(luk: int, rules: Dictionary, arc_name: String = "front", def_luk: int = 0) -> float:
	var cfg: Dictionary = rules["crit"]
	var raw := float(cfg["base"]) + float(cfg["per_luk"]) * float(luk) - float(cfg.get("def_luk", 0.0)) * float(def_luk)
	var base := clampf(raw, float(cfg["min"]), float(cfg["max"]))
	var boosted := base + M7Facing.crit_bonus(arc_name, rules)
	if arc_name == "back":
		return clampf(boosted, float(cfg.get("back_floor", 0.05)), float(cfg["back_cap"]))
	return clampf(boosted, float(cfg["min"]), float(cfg["max"]))


static func delta_mult(delta: float, rules: Dictionary) -> float:
	var raw := pow(2.0, delta / float(rules["delta_k"]))
	var span: Array = rules["delta_clamp"]
	return clampf(raw, float(span[0]), float(span[1]))


static func raw_phys(atk: float, defence: float, weapon_mult: float, method_mult: float, rules: Dictionary) -> float:
	var k := float(rules["ratio_k"])
	return atk * weapon_mult * method_mult * (k / (k + defence))


static func raw_rune(rune_atk: float, defence: float, combo_mult: float, rules: Dictionary) -> float:
	var k := float(rules["ratio_k"])
	return rune_atk * combo_mult * (k / (k + defence))


static func resolve_hit(raw: float, aura: float, skill_mult: float, delta: float, arc_name: String, crit: bool, rarity_mult: float, block_mult: float, rules: Dictionary) -> int:
	var facing := M7Facing.damage_mult(arc_name, rules)
	var crit_mult := float(rules["crit"]["mult"]) if crit else 1.0
	var value := raw * aura * skill_mult * delta_mult(delta, rules) * facing * crit_mult * rarity_mult * block_mult
	return maxi(1, Formulas.round_half_away(value))


static func preview_basic(attacker: Dictionary, defender: Dictionary, rules: Dictionary, arc_name: String) -> Dictionary:
	var method: Dictionary = M7Data.method(str(attacker.get("method", "method_basic_sword")))
	var weapon: Dictionary = M7Data.equipment()["weapons"].get(str(attacker.get("weapon", "sword")), {"mult": 1.0})
	var atk_mastery := float(attacker.get("mastery", 0.0))
	var def_mastery := float(defender.get("mastery", 0.0))
	var atk := atk_base(attacker["stats"], rules, atk_mastery, str(attacker.get("weapon", "sword")), str(attacker.get("method", ""))) + float(attacker.get("method_bonus", {}).get("atk", 0.0))
	var defence := def_base(defender["stats"], rules, defender.get("passives", {}), def_mastery) + float(defender.get("method_bonus", {}).get("def", 0.0))
	var pen := armour_pen(int(attacker["stats"]["str"]), rules) + float(attacker.get("method_bonus", {}).get("pen", 0.0))
	defence = effective_def(defence, pen, float(method.get("ignore_armour", 0.0)), rules)
	var raw := raw_phys(atk, defence, weapon_mult(weapon, atk_mastery, rules), float(method.get("damage_mult", 1.0)), rules)
	var skill_pr := float(power_rating(attacker["cores"]))
	var def_pr := float(power_rating(defender["cores"])) + float(defender.get("guard_bonus", 0))
	var delta := skill_pr - def_pr
	var aura := passive_mult(attacker["cores"], rules)
	var retal := retaliation_mult(int(attacker.get("retaliation", 0)))
	var low := apply_armour(resolve_hit(raw, aura, retal, delta, arc_name, false, 1.0, 1.0, rules), defender)
	var high := apply_armour(resolve_hit(raw, aura, retal, delta, arc_name, true, 1.0, 1.0, rules), defender)
	return {
		"low": low,
		"high": high,
		"hit": hit_chance(int(attacker["stats"]["dex"]), int(defender["stats"]["dex"]), rules, arc_name, false),
		"crit": crit_chance(int(attacker["stats"]["luk"]), rules, arc_name, int(defender["stats"].get("luk", 0))),
		"arc": arc_name,
	}


static func apply_armour(damage: int, defender: Dictionary) -> int:
	var armour: Dictionary = M7Data.equipment()["armour"].get(str(defender.get("armour", "none")), {"taken": 1.0})
	var taken := armour_taken(armour, float(defender.get("mastery", 0.0)), M7Data.rules())
	return maxi(1, Formulas.round_half_away(float(damage) * taken))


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


static func mana_regen(mana_cap: int, rules: Dictionary, bonus: float, waited: bool, intel: int = 5) -> int:
	var frac := mana_regen_pct(intel, bonus, rules)
	if waited:
		frac *= 2.0
	return maxi(0, Formulas.round_half_away(float(mana_cap) * frac))
