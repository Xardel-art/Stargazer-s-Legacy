class_name M7Cores
extends RefCounted

## Three-core progression gates, XP split, and learned resonance.


static func fresh(lower: int = 4) -> Dictionary:
	return {
		"lower": lower,
		"middle": 0,
		"upper": 0,
		"lower_xp": 0,
		"middle_xp": 0,
		"upper_xp": 0,
		"banked_xp": 0,
		"resonance_i": false,
		"resonance_ii": false,
	}


static func xp_to_next(level: int, rules: Dictionary) -> int:
	if level <= 0 or level >= 10:
		return 0
	var cfg: Dictionary = rules["core_xp"]
	return Formulas.round_half_away(float(cfg["base"]) * pow(float(level), float(cfg["power"])))


static func stage(cores: Dictionary) -> int:
	var lower := int(cores.get("lower", 0))
	var middle := int(cores.get("middle", 0))
	var upper := int(cores.get("upper", 0))
	if lower <= 0:
		return 0
	if lower < 5:
		return 1
	if middle <= 0:
		return 2
	if middle < 5:
		return 3
	if lower < 9 or middle < 9:
		return 4
	if upper <= 0:
		return 5
	if upper < 9:
		return 6
	return 7


static func open_ready(cores: Dictionary) -> String:
	var current := stage(cores)
	if current == 2:
		return "middle"
	if current == 5:
		return "upper"
	return ""


static func open_core(cores: Dictionary, which: String) -> Dictionary:
	var next := cores.duplicate(true)
	if which == "middle" and stage(next) == 2:
		next["middle"] = 1
		next["middle_xp"] = 0
		if int(next.get("banked_xp", 0)) > 0:
			next = grant_xp(next, int(next["banked_xp"]), M7Data.rules(), false)
			next["banked_xp"] = 0
	elif which == "upper" and stage(next) == 5:
		next["upper"] = 1
		next["upper_xp"] = 0
	return next


static func grant_xp(cores: Dictionary, amount: int, rules: Dictionary, auto_open: bool = true) -> Dictionary:
	var next := cores.duplicate(true)
	if amount <= 0:
		return next
	if auto_open:
		var ready := open_ready(next)
		if ready != "":
			next = open_core(next, ready)
	var current := stage(next)
	if current == 1:
		next = _feed(next, "lower", amount, 5, rules)
	elif current == 2:
		next["banked_xp"] = int(next.get("banked_xp", 0)) + amount
	elif current == 3:
		next = _feed(next, "middle", amount, 5, rules)
	elif current == 4:
		next = _split(next, ["lower", "middle"], amount, 9, rules)
	elif current == 6:
		next = _feed(next, "upper", amount, 9, rules)
	elif current == 7:
		next = _split(next, ["lower", "middle", "upper"], amount, 10, rules)
	if auto_open:
		var again := open_ready(next)
		if again != "":
			next = open_core(next, again)
	return next


static func can_learn_resonance_i(cores: Dictionary) -> bool:
	return int(cores.get("lower", 0)) >= 5 and int(cores.get("middle", 0)) >= 5 and not bool(cores.get("resonance_i", false))


static func can_learn_resonance_ii(cores: Dictionary) -> bool:
	return int(cores.get("upper", 0)) >= 9 and int(cores.get("lower", 0)) >= 9 and int(cores.get("middle", 0)) >= 9 and not bool(cores.get("resonance_ii", false))


static func learn_resonance(cores: Dictionary, which: String) -> Dictionary:
	var next := cores.duplicate(true)
	if which == "i" and can_learn_resonance_i(next):
		next["resonance_i"] = true
	elif which == "ii" and can_learn_resonance_ii(next):
		next["resonance_ii"] = true
	return next


static func skill_bonus(cores: Dictionary, rules: Dictionary) -> float:
	var bonus := 0.0
	if bool(cores.get("resonance_i", false)):
		bonus += float(rules["resonance_i"]["skill"])
	if bool(cores.get("resonance_ii", false)):
		bonus += float(rules["resonance_ii"]["skill"])
	return bonus


static func regen_bonus(cores: Dictionary, rules: Dictionary) -> float:
	var bonus := 0.0
	if int(cores.get("lower", 0)) >= 1:
		bonus += 0.05
	if bool(cores.get("resonance_i", false)):
		bonus += float(rules["resonance_i"]["mana_regen"])
	if bool(cores.get("resonance_ii", false)):
		bonus += float(rules["resonance_ii"]["mana_regen"])
	return bonus


static func passives(cores: Dictionary) -> Dictionary:
	var out := {"hp": 0.0, "def": 0.0, "mana_cost": 0.0, "inspect": false, "still_mind": false, "void_half": false}
	if int(cores.get("lower", 0)) >= 2:
		out["def"] = 0.05
	if int(cores.get("lower", 0)) >= 3:
		out["hp"] = 0.05
	if int(cores.get("middle", 0)) >= 1:
		out["mana_cost"] = 0.05
	if int(cores.get("middle", 0)) >= 3:
		out["inspect"] = true
	if int(cores.get("upper", 0)) >= 1:
		out["still_mind"] = true
	if int(cores.get("upper", 0)) >= 5:
		out["void_half"] = true
	return out


static func known_actives(cores: Dictionary) -> Array:
	var out: Array = []
	for row in M7Data.cores().get("skills", []):
		if str(row.get("type", "")) != "active":
			continue
		var core := str(row.get("core", ""))
		if int(cores.get(core, 0)) >= int(row.get("level", 99)):
			out.append(row)
	return out


static func _feed(cores: Dictionary, key: String, amount: int, cap: int, rules: Dictionary) -> Dictionary:
	var next := cores.duplicate(true)
	var xp_key := "%s_xp" % key
	next[xp_key] = int(next.get(xp_key, 0)) + amount
	while int(next[key]) < cap:
		var need := xp_to_next(int(next[key]), rules)
		if need <= 0 or int(next[xp_key]) < need:
			break
		next[xp_key] = int(next[xp_key]) - need
		next[key] = int(next[key]) + 1
	if int(next[key]) >= cap:
		var leftover := int(next[xp_key])
		next[xp_key] = 0
		if leftover > 0 and key == "lower" and cap == 5:
			next["banked_xp"] = int(next.get("banked_xp", 0)) + leftover
	return next


static func _split(cores: Dictionary, keys: Array, amount: int, cap: int, rules: Dictionary) -> Dictionary:
	var next := cores.duplicate(true)
	var share := int(amount / keys.size())
	var remain := amount - share * keys.size()
	var order: Array = keys.duplicate()
	order.sort_custom(func(a, b): return int(next[str(a)]) < int(next[str(b)]))
	for i in order.size():
		var key := str(order[i])
		var give := share + (1 if i < remain else 0)
		next = _feed(next, key, give, cap, rules)
	return next
