class_name Formulas
extends RefCounted

## Pure combat math. Every tunable is read from balance.json.
## Dragon delta is uncapped so the mortal clamp is explicit. No Dragon content ships in Phase 1.


static func base_atk(stats: Dictionary, balance: Dictionary) -> float:
	var row: Dictionary = balance["derived"]["base_atk"]
	return float(row["add"]) + float(row["str"]) * float(stats["str"])


static func base_def(stats: Dictionary, balance: Dictionary) -> float:
	var row: Dictionary = balance["derived"]["base_def"]
	return float(row["add"]) + float(row["con"]) * float(stats["con"])


static func max_hp(stats: Dictionary, mana_level: int, balance: Dictionary) -> int:
	var row: Dictionary = balance["derived"]["max_hp"]
	var value := float(row["add"]) + float(row["con"]) * float(stats["con"]) + float(row["mana_level"]) * float(mana_level)
	return int(round_half_away(value))


static func base_spd(stats: Dictionary, balance: Dictionary) -> float:
	var row: Dictionary = balance["derived"]["base_spd"]
	return float(row["add"]) + float(row["dex"]) * float(stats["dex"])


static func base_spell_atk(stats: Dictionary, balance: Dictionary) -> float:
	var row: Dictionary = balance["derived"]["base_spell"]
	return float(row["add"]) + float(row["int"]) * float(stats["int"])


static func derived(stats: Dictionary, mana_level: int, balance: Dictionary) -> Dictionary:
	return {
		"base_atk": base_atk(stats, balance),
		"base_def": base_def(stats, balance),
		"max_hp": max_hp(stats, mana_level, balance),
		"base_spd": base_spd(stats, balance),
		"base_spell_atk": base_spell_atk(stats, balance),
	}


static func round_half_away(value: float) -> int:
	if value >= 0.0:
		return int(floor(value + 0.5))
	return int(ceil(value - 0.5))


static func raw_damage(attack: float, defence: float, balance: Dictionary) -> float:
	var ratio_k := float(balance["combat"]["ratio_defense_k"])
	return attack * (ratio_k / (ratio_k + defence))


static func delta_multiplier(delta_eff: float, balance: Dictionary, uncapped: bool = false) -> float:
	var k := float(balance["combat"]["K"])
	var raw := pow(2.0, delta_eff / k)
	if uncapped:
		return raw
	var span: Array = balance["combat"]["delta_mult_clamp"]
	return clampf(raw, float(span[0]), float(span[1]))


static func final_damage(raw: float, delta_mult: float, crit_mult: float, attr_mult: float) -> int:
	return maxi(1, round_half_away(raw * delta_mult * crit_mult * attr_mult))


static func resolve_exchange(atk_eml: float, def_eml: float, rps_shift: int, raw: float, balance: Dictionary, crit_mult: float = 1.0, attr_mult: float = 1.0, uncapped: bool = false) -> Dictionary:
	# The shift is added once. It is never applied again on the defender side.
	var delta_eff := atk_eml - def_eml + float(rps_shift)
	var mult := delta_multiplier(delta_eff, balance, uncapped)
	return {
		"delta_eff": delta_eff,
		"delta_mult": mult,
		"damage": final_damage(raw, mult, crit_mult, attr_mult),
	}


static func atb_fill_rate(base_speed: float, speed_el_diff: float, balance: Dictionary, buff_multiplier: float = 1.0) -> float:
	var coeff := float(balance["combat"]["atb_speed_coeff"])
	var span: Array = balance["combat"]["atb_fill_clamp"]
	var factor := clampf(1.0 + coeff * speed_el_diff, float(span[0]), float(span[1]))
	var rate := base_speed * factor * buff_multiplier
	var hard := float(balance["combat"]["atb_hard_cap_vs_baseline"]) * base_speed
	return minf(rate, hard)


static func rps_result(atk_power: String, def_power: String, defender_can_rps: bool, weapon_art_exchange: bool, balance: Dictionary) -> Dictionary:
	if not defender_can_rps or weapon_art_exchange:
		return {"shift": 0, "rider": "", "winner": "none"}
	var wins: Dictionary = balance["combat"]["rps_wins"]
	var mag := int(balance["combat"]["rps_shift"])
	if str(wins.get(atk_power, "")) == def_power:
		return {"shift": mag, "rider": _rider(atk_power, def_power), "winner": "attacker"}
	if str(wins.get(def_power, "")) == atk_power:
		return {"shift": -mag, "rider": _rider(def_power, atk_power), "winner": "defender"}
	return {"shift": 0, "rider": "", "winner": "none"}


static func _rider(winner_power: String, loser_power: String) -> String:
	if winner_power == "strength" and loser_power == "defence":
		return "guard_break"
	if winner_power == "defence" and loser_power == "speed":
		return "virtual_weight_counter"
	if winner_power == "speed" and loser_power == "strength":
		return "interrupt_sidestep"
	return ""


static func power_tier_bonus(tier: String, balance: Dictionary) -> Dictionary:
	var table: Dictionary = balance["combat"]["power_tier_eml"]
	if not table.has(tier):
		return {"ok": false, "bonus": 0, "reason": "phase1_cap"}
	return {"ok": true, "bonus": int(table[tier]), "reason": ""}


static func martialist_eml(mana_level: int, stream_pct: float, active_bonus: float) -> float:
	return float(mana_level) * (stream_pct / 100.0) + active_bonus


static func spell_eml(mana_level: int, circle: int, balance: Dictionary) -> int:
	return mana_level + int(balance["combat"]["spell_eml_per_circle"]) * circle


static func mage_level(mana_level: int, circle: int) -> int:
	return mana_level + circle


static func mage_def_eml(mana_level: int, ward_circle: int, balance: Dictionary) -> int:
	if ward_circle <= 0:
		return 0
	return mana_level + int(balance["combat"]["spell_eml_per_circle"]) * ward_circle


static func beast_eml(crystal_core_ml: int) -> int:
	return crystal_core_ml


static func dragon_eml(mana_level: int) -> int:
	# Phase 2+ identity. Used only to prove the mortal clamp is a separate branch.
	return mana_level


static func aura_state(stream_pct: int, balance: Dictionary) -> String:
	var cap := int(balance["phase1_caps"]["stream_pct"])
	var pct := mini(stream_pct, cap)
	for band in balance["combat"]["aura_bands"]:
		if pct <= int(band["max_inclusive"]):
			return str(band["state"])
	return "aura_sword"


static func combat_move_tiles(active_power: String, tier: String, weapon_art: bool, balance: Dictionary) -> int:
	var total := int(balance["combat"]["base_move_tiles"])
	if active_power == "speed":
		var extra: Dictionary = balance["combat"]["speed_power_extra_move_tiles"]
		total += int(extra[tier])
	if weapon_art:
		total += int(balance["combat"]["weapon_art_move_bonus"])
	return total


static func exploration_tiles_per_second(balance: Dictionary) -> float:
	# Powers are not an overworld speed buff. Lightness is disabled and has no parameter.
	return float(balance["combat"]["exploration_tiles_per_second"])


static func creation_valid(stats: Dictionary, balance: Dictionary) -> bool:
	var cfg: Dictionary = balance["creation"]
	var keys := ["str", "con", "dex", "int", "luk"]
	var total := 0
	for key in keys:
		if not stats.has(key):
			return false
		var value := int(stats[key])
		if value < int(cfg["stat_min"]) or value > int(cfg["stat_max_at_create"]):
			return false
		total += value
	var expected := keys.size() * int(cfg["stat_min"]) + int(cfg["free_points"])
	return total == expected


static func clamp_over_tier_spike(amount: int, balance: Dictionary) -> int:
	if amount <= 0:
		return 0
	var span: Array = balance["strain"]["over_tier_per_turn"]
	return clampi(amount, int(span[0]), int(span[1]))
