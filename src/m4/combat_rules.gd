class_name CombatRules
extends RefCounted

## Mage budget, Mana Reversal, stances, crit/parry, and hover numbers.
## Every tunable is read from balance.json or the stance files.


static func capacity_model(balance: Dictionary) -> String:
	return str(balance["circles"]["capacity_model"])


static func _model_row(balance: Dictionary, model: String) -> Dictionary:
	return balance["circles"][model]


static func cast_capacity(circle: int, balance: Dictionary, model: String = "") -> int:
	var use := model if model != "" else capacity_model(balance)
	if use == "linear_rank":
		return circle
	return int(pow(2.0, float(circle - 1)))


static func cast_cost(spell_circle: int, balance: Dictionary, model: String = "") -> int:
	var use := model if model != "" else capacity_model(balance)
	if use == "linear_rank":
		return spell_circle
	return int(pow(2.0, float(spell_circle - 1)))


static func queue_ok(casts: Array, circle: int, balance: Dictionary, model: String = "") -> bool:
	var use := model if model != "" else capacity_model(balance)
	var row: Dictionary = _model_row(balance, use)
	if casts.size() > int(row["max_queued_casts_per_turn"]):
		return false
	var spent := 0
	for entry in casts:
		spent += cast_cost(int(entry), balance, use)
	return spent <= cast_capacity(circle, balance, use)


static func c1_instant(balance: Dictionary) -> bool:
	return bool(balance["circles"]["c1_instant"])


static func spell_burst(circle: int, count: int, balance: Dictionary, mult_enabled = null) -> float:
	var cfg: Dictionary = balance["circles"]["spell_base_mult"]
	var enabled := bool(cfg["enabled"]) if mult_enabled == null else bool(mult_enabled)
	var mult := 1.0
	if enabled:
		mult = pow(float(cfg["base"]), float(circle - 1))
	var delta := pow(2.0, (3.0 * float(circle)) / float(balance["combat"]["K"]))
	return float(count) * mult * delta


static func fresh_reversal() -> Dictionary:
	return {"spent": {}}


static func classify_hit(damage: int, max_hp: int, kind: String) -> String:
	if kind == "dot":
		return "dot"
	if kind in ["explicit_interrupt", "stagger", "knockback", "ward_break"]:
		return kind
	if max_hp > 0 and float(damage) / float(max_hp) >= 0.15:
		return "single_hit_ge_15pct_max_hp"
	return ""


static func mana_reversal(state: Dictionary, circle: int, trigger: String, windup_id: String, hp: int, max_hp: int, strain: int, balance: Dictionary) -> Dictionary:
	var cfg: Dictionary = balance["circles"]["mana_reversal"]
	var result := {"triggered": false, "hp": hp, "strain": strain, "rot": false}
	if not bool(cfg["enabled"]):
		return result
	if trigger in cfg["excludes"] or trigger == "dot" or trigger == "":
		return result
	if circle <= 1 and bool(cfg["c1_immune"]):
		return result
	var triggers: Array = cfg["triggers"]
	if triggers.find(trigger) < 0:
		return result
	var spent: Dictionary = state["spent"]
	if spent.has(windup_id):
		return result
	var table: Dictionary = cfg["by_circle"]
	if not table.has(str(circle)):
		return result
	var row: Dictionary = table[str(circle)]
	var loss := maxi(0, Formulas.round_half_away(float(max_hp) * float(row["max_hp_frac"])))
	var next_hp := maxi(int(cfg["hp_floor"]), hp - loss)
	var next_strain := clampi(strain + int(row["strain"]), 0, 100)
	spent[windup_id] = true
	result["triggered"] = true
	result["hp"] = next_hp
	result["strain"] = next_strain
	return result


static func stance_doc(stance: int) -> Dictionary:
	var path := "res://data/abilities/stances/stance_%d.json" % stance
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed


static func enter_stance(stream_pct: int, stance: int, balance: Dictionary) -> Dictionary:
	if stance < 0 or stance > 3:
		return {"ok": false, "reason": "phase_cap"}
	var doc := stance_doc(stance)
	if doc.is_empty():
		return {"ok": false, "reason": "missing"}
	if stream_pct < int(doc["min_stream_pct"]):
		return {"ok": false, "reason": "stream_gate", "eml": 0}
	var combine: Dictionary = doc["combine_with_powers"]
	var zeroth := stance == 0
	var overdrive := bool(balance["combat"]["stance_combine"]["overdrive_applies_to_zeroth"]) if zeroth else true
	return {
		"ok": true,
		"eml": int(doc["eml_bonus"]),
		"active_power": null if zeroth or not bool(combine.get("allowed_by_default", true)) else "keep",
		"powers_off": zeroth or not bool(combine.get("allowed_by_default", true)),
		"overdrive": overdrive and not zeroth,
		"move_bonus": int(doc["boosts_move_speed"]),
	}


static func attr_mult(attribute: String, weak_to: Array, balance: Dictionary) -> float:
	if weak_to.has(attribute):
		return float(balance["combat"]["attr_mult"]["weak_to"])
	return float(balance["combat"]["attr_mult"]["otherwise"])


static func move_tiles(power: String, tier: String, stance_on: bool, balance: Dictionary) -> int:
	return Formulas.combat_move_tiles(power, tier, stance_on, balance)


static func combo_eml(stance_eml: int, power_eml: int, balance: Dictionary) -> Dictionary:
	var total := stance_eml + power_eml
	var ceiling := int(balance["combat"]["phase1_combo_ceiling_eml"])
	return {"ok": total <= ceiling, "total": total, "ceiling": ceiling}


static func crit_chance(luk: int, stream_pct: int, path: String, balance: Dictionary) -> float:
	var cfg: Dictionary = balance["combat"]["crit"]
	var bonus := 0.0
	if path != "mage":
		bonus = float(balance["combat"]["stream_passives"]["crit_per_10pct_stream"]) * float(int(stream_pct / 10))
	return clampf(float(cfg["base"]) + float(cfg["per_luk"]) * float(luk) + bonus, 0.0, float(cfg["max"]))


static func parry_chance(stream_pct: int, path: String, balance: Dictionary) -> float:
	if path == "mage" or not bool(balance["combat"]["stream_passives"]["mortal_stream_users_only"]):
		if path == "mage":
			return 0.0
	if path == "mage":
		return 0.0
	return float(balance["combat"]["stream_passives"]["parry_per_10pct_stream"]) * float(int(stream_pct / 10))


static func parry_damage(damage: int, balance: Dictionary) -> Dictionary:
	var effect: Dictionary = balance["combat"]["stream_passives"]["parry_effect"]
	return {"damage": maxi(1, Formulas.round_half_away(float(damage) * float(effect["damage_mult"]))), "counter": bool(effect["counter"])}


static func attribute_match(cluster_attr: String, imbued: Array, learned: Array, source_active: bool, exploration: bool) -> bool:
	if imbued.has(cluster_attr):
		return true
	if exploration:
		return false
	if not source_active:
		return false
	for row in learned:
		if typeof(row) == TYPE_DICTIONARY and str(row.get("attribute_id", "")) == cluster_attr:
			return true
		if typeof(row) == TYPE_STRING and str(row) == cluster_attr:
			return true
	return false


static func hover_preview(raw: float, balance: Dictionary, strain: int, strain_delta: int) -> Dictionary:
	var low := Formulas.final_damage(raw, float(balance["combat"]["delta_mult_clamp"][0]), 1.0, 1.0)
	var high := Formulas.final_damage(raw, float(balance["combat"]["delta_mult_clamp"][1]), float(balance["combat"]["crit"]["mult"]), float(balance["combat"]["attr_mult"]["weak_to"]))
	var next := clampi(strain + strain_delta, 0, 100)
	return {"low": low, "high": high, "rps": int(balance["combat"]["rps_shift"]), "strain_delta": strain_delta, "strain_danger": next >= 70}
