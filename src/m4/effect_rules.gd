class_name EffectRules
extends RefCounted

## Active effects, Rot tiers, exploration Strain cap, and pill rules.


static func tonic_effect(balance: Dictionary) -> Dictionary:
	return {
		"effect_id": "cluster_resistance",
		"source_item_id": "item_crossroads_tonic",
		"type": "cluster_resistance",
		"bonus": 1,
		"remaining_turns": 15,
		"remaining_minutes": 180,
	}


static func use_tonic(effects: Array, balance: Dictionary) -> Array:
	var fresh := tonic_effect(balance)
	var next: Array = []
	var replaced := false
	for row in effects:
		if typeof(row) == TYPE_DICTIONARY and str(row.get("type", "")) == "cluster_resistance":
			next.append(fresh)
			replaced = true
		else:
			next.append(row)
	if not replaced:
		next.append(fresh)
	return next


static func tick_turns(effects: Array) -> Array:
	return _tick(effects, true, 1)


static func tick_minutes(effects: Array, minutes: int) -> Array:
	return _tick(effects, false, minutes)


static func _tick(effects: Array, turns: bool, amount: int) -> Array:
	var next: Array = []
	for row in effects:
		var copy: Dictionary = (row as Dictionary).duplicate()
		if turns:
			copy["remaining_turns"] = int(copy["remaining_turns"]) - amount
		else:
			copy["remaining_minutes"] = int(copy["remaining_minutes"]) - amount
		if int(copy["remaining_turns"]) <= 0 or int(copy["remaining_minutes"]) <= 0:
			continue
		next.append(copy)
	return next


static func active_pill(effects: Array, balance: Dictionary) -> int:
	var best := 0
	var seen := 0
	for row in effects:
		if str(row.get("type", "")) != "cluster_resistance":
			continue
		seen += 1
		best = maxi(best, int(row.get("bonus", 0)))
	if seen > 1:
		best = mini(best, 1)
	var span: Array = balance["pills"]["active_pill_resistance_clamp"]
	return clampi(best, int(span[0]), int(span[1]))


static func reject_tolerance(balance: Dictionary) -> Dictionary:
	if not bool(balance["pills"]["tolerance"]["enabled"]):
		return {"ok": false, "reason": "disabled"}
	return {"ok": true}


static func reject_toxicity(balance: Dictionary) -> Dictionary:
	if not bool(balance["pills"]["toxicity"]["enabled"]):
		return {"ok": false, "reason": "disabled"}
	return {"ok": true}


static func item_atb_cost(in_combat: bool, balance: Dictionary) -> float:
	if not in_combat:
		return 0.0
	return float(balance["combat"]["atb_item_use_cost_frac"])


static func trait_con(base_con: int, _trait_id: String) -> int:
	return base_con


static func trait_max_hp(base: int, trait_id: String, balance: Dictionary) -> int:
	if trait_id == "trait_forged_body":
		return base + int(balance["heritage_traits"]["forged_body"]["max_hp_add"])
	return base


static func trait_base_def(base: float, trait_id: String, balance: Dictionary) -> float:
	if trait_id == "trait_forged_body":
		return base + float(balance["heritage_traits"]["forged_body"]["base_def_add"])
	return base


static func on_strain_100(tier: String, balance: Dictionary) -> Dictionary:
	var order: Array = balance["rot"]["tiers"]
	var index := order.find(tier)
	if index < 0:
		index = 0
	var nxt := mini(index + int(balance["rot"]["on_strain_100"]["tier_step"]), order.size() - 1)
	return {"tier": str(order[nxt]), "strain": int(balance["rot"]["on_strain_100"]["strain_after"])}


static func explore_tick(strain: int, gap: Dictionary, hp: int, max_hp: int, balance: Dictionary) -> Dictionary:
	var add := int(gap["strain_per_turn"])
	var next := strain
	if add > 0:
		next = mini(strain + add, int(balance["cluster"]["exploration_strain_cap"]))
	elif bool(gap["decay_applies"]):
		next = clampi(strain + int(balance["strain"]["safe_decay_per_turn"]), 0, 100)
	var next_hp := hp
	if float(gap["chip_frac"]) > 0.0 and hp > 0:
		var loss := Formulas.round_half_away(float(max_hp) * float(gap["chip_frac"]))
		if loss < 1 and max_hp > 0:
			loss = 1
		next_hp = hp - loss
		if next_hp < int(balance["cluster"]["exploration_hp_chip_floor"]):
			next_hp = int(balance["cluster"]["exploration_hp_chip_floor"])
	return {"strain": next, "hp": next_hp}


static func combat_strain(strain: int, add: int, balance: Dictionary) -> int:
	return clampi(strain + add, int(balance["strain"]["min"]), int(balance["strain"]["max"]))
