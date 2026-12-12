class_name TrainingStrike
extends RefCounted

## Lightweight yard strike. Uses Formulas and StrainModel. No ATB loop.
## Stance 0 keeps Three Powers and RPS. A higher stance is a Weapon Art:
## RPS-neutral, and the still-selected Power is an Overdrive Strain spike.


static func in_reach(actor: Vector2i, target: Vector2i, reach: int) -> bool:
	var dist := GridQuery.chebyshev(actor - target)
	return dist > 0 and dist <= reach


static func resolve(attacker: Dictionary, defender: Dictionary, stance_row: Dictionary, balance: Dictionary, labels: Dictionary) -> Dictionary:
	var stance_index := int(attacker["stance"])
	var weapon_art := stance_index > 0
	var atk_bonus := 0.0
	var overdrive := false
	if weapon_art:
		var need := int(stance_row.get("min_stream_pct", 0))
		if int(attacker["stream_pct"]) >= need:
			atk_bonus = float(stance_row.get("eml_bonus", 0))
		overdrive = true
	else:
		var tier := str(attacker["tier"])
		atk_bonus = float(Formulas.power_tier_bonus(tier, balance)["bonus"])
	var atk_eml := Formulas.martialist_eml(int(attacker["mana_level"]), float(attacker["stream_pct"]), atk_bonus)
	var def_bonus := float(Formulas.power_tier_bonus(str(defender.get("tier", "novice")), balance)["bonus"])
	var def_eml := Formulas.martialist_eml(int(defender["mana_level"]), float(defender["stream_pct"]), def_bonus)
	var rps: Dictionary = Formulas.rps_result(
		str(attacker["power"]),
		str(defender["power"]),
		bool(defender["can_rps"]),
		weapon_art,
		balance
	)
	var raw := Formulas.raw_damage(
		Formulas.base_atk(attacker["stats"], balance),
		Formulas.base_def(defender["stats"], balance),
		balance
	)
	var exchange: Dictionary = Formulas.resolve_exchange(atk_eml, def_eml, int(rps["shift"]), raw, balance)
	var spike := 0
	if overdrive:
		var combine: Dictionary = stance_row.get("combine_with_powers", {})
		spike = Formulas.clamp_over_tier_spike(int(combine.get("strain_spike", 0)), balance)
	var tick: Dictionary = StrainModel.apply_tick(int(attacker["strain"]), int(attacker["rot_stacks"]), null, spike, balance)
	var tag := str(labels.get("even", "Even"))
	if weapon_art:
		tag = str(labels.get("overdrive", "Overdrive")) if overdrive else str(labels.get("art", "Art"))
	elif str(rps["rider"]) != "":
		tag = str(labels.get(str(rps["rider"]), tag))
	var damage := int(exchange["damage"])
	var strain := int(tick["value"])
	return {
		"damage": damage,
		"shift": int(rps["shift"]),
		"rider": str(rps["rider"]),
		"weapon_art": weapon_art,
		"overdrive": overdrive,
		"strain": strain,
		"rot_stacks": int(tick["rot_stacks"]),
		"state": str(tick["state"]),
		"readout": "%d %s" % [damage, tag],
		"strain_line": "%s %d" % [str(labels.get("strain", "Strain")), strain],
	}
