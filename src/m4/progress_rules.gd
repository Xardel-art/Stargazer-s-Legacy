class_name ProgressRules
extends RefCounted

## Breakthrough ritual, Stream shrine, and Stream XP.


static func xp_to_next(level: int) -> int:
	return Formulas.round_half_away(12.0 * pow(float(level), 1.5))


static func monolith_odds(con: int, iq: int, luk: int, strain: int, pill: bool, cleared_monolith: bool, balance: Dictionary, force: bool = false, pity: float = 0.0) -> float:
	var odds: Dictionary = balance["breakthrough_lv9"]["odds"]
	var mult := 1.0
	var table: Dictionary = balance["breakthrough_lv9"]["monolith_mult"]
	if cleared_monolith:
		mult *= float(table["cleared_5b_active"])
	if force and strain > 0:
		mult *= float(table["forced_with_strain_gt_0"])
	var bonus := float(balance["breakthrough_lv9"]["refined_blooming_bonus"]) if pill else 0.0
	var raw := (float(odds["base"]) + float(odds["per_con_int_luk"]) * float(con + iq + luk)) * mult + bonus + pity
	return clampf(raw, float(odds["min"]), float(odds["max"]))


static func preconditions(state: Dictionary, on_plinth: bool, balance: Dictionary) -> bool:
	var pc: Dictionary = state["party"][0]
	var mana: Dictionary = pc["mana"]
	var flags: Dictionary = state["flags"]
	if not bool(flags.get("alpha_cleared", false)) or not on_plinth:
		return false
	if bool(pc.get("breakthrough", {}).get("retry_locked", false)):
		return false
	if int(mana["level"]) != 9:
		return false
	return int(mana["xp"]) >= xp_to_next(9) and not bool(flags.get("lv9_wall_broken", false))


static func ritual_new() -> Dictionary:
	return {"phase": "prepare", "esc_locked": false, "beats": 0, "events": []}


static func ritual_hold(ritual: Dictionary, seconds: float, balance: Dictionary) -> Dictionary:
	var next := ritual.duplicate()
	next["events"] = (ritual["events"] as Array).duplicate()
	if str(next["phase"]) != "prepare":
		return next
	if seconds + 0.0001 < float(balance["breakthrough_lv9"]["hold_to_confirm_s"]):
		return next
	next["phase"] = "ritual"
	next["esc_locked"] = true
	next["beats"] = 0
	next["events"].append("wall_prepare")
	return next


static func ritual_esc(ritual: Dictionary) -> Dictionary:
	if bool(ritual.get("esc_locked", false)):
		return {"ignored": true, "ritual": ritual}
	var next := ritual.duplicate()
	next["phase"] = "cancelled"
	return {"ignored": false, "ritual": next}


static func ritual_beat(ritual: Dictionary) -> Dictionary:
	var next := ritual.duplicate()
	next["events"] = (ritual["events"] as Array).duplicate()
	if str(next["phase"]) != "ritual":
		return next
	next["beats"] = int(next["beats"]) + 1
	if int(next["beats"]) <= 3:
		next["events"].append("wall_pulse_%d" % int(next["beats"]))
	if int(next["beats"]) >= 3:
		next["events"].append("wall_silence")
		next["phase"] = "payoff"
	return next


static func _cluster_attribute() -> String:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/clusters/verdant.json"))
	if typeof(parsed) == TYPE_DICTIONARY:
		return str(parsed.get("attribute", ""))
	return ""


static func _policy() -> String:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/optional/xardel_flags.json"))
	if typeof(parsed) != TYPE_DICTIONARY:
		return "pick"
	return str(parsed["flags"]["imbued_attribute_policy"])


static func apply_success(state: Dictionary, balance: Dictionary, options: Array) -> Dictionary:
	var next := _clone(state)
	var pc: Dictionary = next["party"][0]
	var mana: Dictionary = pc["mana"]
	var spec: Dictionary = balance["breakthrough_lv9"]["success"]
	mana["level"] = int(spec["mana_level_to"])
	mana["xp"] = 0
	mana["lower_core_open"] = true
	pc["strain"] = int(spec["strain_set"])
	pc["strain_state"] = "safe"
	pc["bonus_max_hp"] = int(pc.get("bonus_max_hp", 0)) + int(spec["max_hp_add"])
	pc["hp"] = mini(int(pc.get("hp", 1)) + int(spec["max_hp_add"]), Formulas.max_hp(pc["stats"], int(mana["level"]), balance) + int(pc["bonus_max_hp"]))
	var bt: Dictionary = pc["breakthrough"]
	bt["lv9_wall_broken"] = true
	bt["unspent_attribute_points"] = int(bt.get("unspent_attribute_points", 0)) + int(spec["free_attribute_points"])
	bt["unlocked_power_tier"] = str(spec["unlock_power_tier"])
	bt["pity_bonus"] = 0
	bt["retry_locked"] = false
	next["flags"]["lv9_wall_broken"] = true
	var policy := _policy()
	var fallback := str(spec["imbued_pick"]["auto_fallback_attribute"])
	var biome := _cluster_attribute()
	if biome == "":
		biome = fallback
	if policy == "auto" or options.size() <= 1:
		var granted := biome if policy == "auto" or options.is_empty() else str(options[0])
		if policy != "auto" and options.size() == 1:
			granted = str(options[0])
		if policy == "auto":
			granted = biome
		if options.size() <= 1 and policy != "auto":
			granted = fallback if options.is_empty() else str(options[0])
		mana["imbued"] = [granted]
		next["pending_imbue"] = []
	else:
		mana["imbued"] = []
		next["pending_imbue"] = options.slice(0, int(spec["imbued_pick"]["cards_max"]))
	next["events"] = ["wall_prepare", "wall_pulse_1", "wall_pulse_2", "wall_pulse_3", "wall_silence", "wall_crack", "tier_up_adept", "imbue_pick"]
	return next


static func apply_failure(state: Dictionary, balance: Dictionary) -> Dictionary:
	var next := _clone(state)
	var pc: Dictionary = next["party"][0]
	var fail: Dictionary = balance["breakthrough_lv9"]["failure"]
	var strain := int(pc["strain"]) + int(fail["strain_add"])
	var tier := str(pc["rot"]["tier"])
	if strain >= 100:
		var rot := EffectRules.on_strain_100(tier, balance)
		tier = str(rot["tier"])
		strain = int(rot["strain"])
	else:
		strain = mini(strain, 100)
	pc["strain"] = strain
	pc["strain_state"] = "rot" if tier != "none" else ("overload" if strain >= 70 else "safe")
	pc["rot"]["tier"] = tier
	pc["shattered_circuits"] = true
	pc["breakthrough"]["attempts"] = int(pc["breakthrough"]["attempts"]) + 1
	pc["breakthrough"]["pity_bonus"] = float(pc["breakthrough"].get("pity_bonus", 0)) + float(balance["breakthrough_lv9"]["pity_per_fail"])
	pc["breakthrough"]["retry_locked"] = true
	next["flags"]["lv9_wall_broken"] = bool(next["flags"]["lv9_wall_broken"])
	next["events"] = ["wall_prepare", "wall_pulse_1", "wall_pulse_2", "wall_pulse_3", "wall_silence", "wall_hold"]
	return next


static func grant_xp(state: Dictionary, amount: int, balance: Dictionary) -> Dictionary:
	var next := _clone(state)
	var pc: Dictionary = next["party"][0]
	var mana: Dictionary = pc["mana"]
	var level := int(mana["level"])
	var blocked := level >= 9 and not bool(next["flags"]["lv9_wall_broken"])
	if blocked:
		mana["xp"] = mini(int(mana["xp"]) + amount, xp_to_next(9))
	else:
		mana["xp"] = int(mana["xp"]) + amount
		while level < int(balance["phase1_caps"]["mana_level_max_implemented"]):
			var need := xp_to_next(level)
			if int(mana["xp"]) < need:
				break
			if level == 9 and not bool(next["flags"]["lv9_wall_broken"]):
				mana["xp"] = need
				break
			mana["xp"] = int(mana["xp"]) - need
			level += 1
			mana["level"] = level
	if str(mana["path"]) == "martialist":
		_add_stream_xp(mana, amount, balance)
	return next


static func _add_stream_xp(mana: Dictionary, combat_xp: int, balance: Dictionary) -> void:
	var gain := Formulas.round_half_away(float(combat_xp) * float(balance["stream"]["stream_xp_ratio_of_combat_xp"]))
	mana["stream_xp"] = int(mana["stream_xp"]) + gain
	var per := int(balance["stream"]["stream_xp_per_pct"])
	var cap := int(balance["stream"]["legit_cap_pct_v01"])
	var walls: Array = balance["stream"]["walls_pct"]
	while int(mana["stream_xp"]) >= per and int(mana["stream_pct"]) < cap:
		var pct := int(mana["stream_pct"])
		if _has_int(walls, pct):
			break
		mana["stream_xp"] = int(mana["stream_xp"]) - per
		mana["stream_pct"] = pct + 1


static func shrine_odds(iq: int, luk: int, balance: Dictionary) -> float:
	var odds: Dictionary = balance["stream"]["shrine"]["odds"]
	var raw := float(odds["base"]) + float(odds["per_int_plus_luk"]) * float(iq + luk)
	return clampf(raw, float(odds["min"]), float(odds["max"]))


static func shrine_visit(state: Dictionary, success: bool, balance: Dictionary) -> Dictionary:
	var next := _clone(state)
	var pc: Dictionary = next["party"][0]
	var mana: Dictionary = pc["mana"]
	var pct := int(mana["stream_pct"])
	var shrine_walls: Array = balance["stream"]["shrine_walls_pct"]
	next["events"] = []
	next["offered"] = true
	if pct >= 50 and not _has_int(shrine_walls, pct):
		next["offered"] = false
		return next
	var broken: Array = pc["breakthrough"]["stream_walls_broken_pct"]
	if _has_int(shrine_walls, pct):
		if _has_int(broken, pct):
			next["offered"] = false
			return next
		next["attuned"] = false
	else:
		if bool(next["flags"].get("stream_shrine_attuned", false)) or pct >= 49:
			next["offered"] = false
			next["attuned"] = false
			return next
		var target := 49
		mana["stream_pct"] = target
		mana["stream_xp"] = target * int(balance["stream"]["stream_xp_per_pct"])
		next["flags"]["stream_shrine_attuned"] = true
		next["attuned"] = true
		pct = target
	if not success:
		pc["strain"] = mini(100, int(pc["strain"]) + int(balance["stream"]["shrine"]["failure_strain"]))
		next["events"] = ["wall_prepare", "wall_hold"]
		return next
	var wall := pct
	mana["stream_pct"] = wall + 1
	mana["stream_xp"] = int(mana["stream_pct"]) * int(balance["stream"]["stream_xp_per_pct"])
	if not _has_int(broken, wall):
		broken.append(wall)
	next["events"] = ["wall_prepare", "wall_crack"]
	if wall == 49:
		next["events"].append("stream_gas_reveal")
	return next


static func _has_int(values: Array, wanted: int) -> bool:
	for value in values:
		if int(value) == wanted:
			return true
	return false


static func _next_wall(pct: int, walls: Array) -> int:
	for wall in walls:
		if int(wall) > pct:
			return int(wall)
	return 99


static func scripted_stream_ceiling(balance: Dictionary) -> int:
	var combat_xp := 40 + int(balance["xp"]["training_yard"]["spars_per_day"]) * int(balance["xp"]["training_yard"]["xp_each"])
	var stream_xp := int(balance["stream"]["start_pct"]) * int(balance["stream"]["stream_xp_per_pct"])
	stream_xp += Formulas.round_half_away(float(combat_xp) * float(balance["stream"]["stream_xp_ratio_of_combat_xp"]))
	return int(stream_xp / int(balance["stream"]["stream_xp_per_pct"]))


static func _clone(state: Dictionary) -> Dictionary:
	return _copy(state)


static func _copy(value):
	if typeof(value) == TYPE_DICTIONARY:
		var out := {}
		for key in value.keys():
			out[key] = _copy(value[key])
		return out
	if typeof(value) == TYPE_ARRAY:
		var out: Array = []
		for entry in value:
			out.append(_copy(entry))
		return out
	return value
