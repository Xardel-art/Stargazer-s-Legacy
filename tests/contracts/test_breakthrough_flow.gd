extends RefCounted

static func run(balance: Dictionary) -> Array:
	var failed: Array = []
	var odds := ProgressRules.monolith_odds(6, 4, 5, 0, false, true, balance)
	_ok(absf(odds - 0.9375) < 0.001, "odds cleared", failed)
	var forced := ProgressRules.monolith_odds(6, 4, 5, 10, false, true, balance, true)
	_ok(absf(forced - 0.46875) < 0.001, "odds forced", failed)
	var unforced := ProgressRules.monolith_odds(6, 4, 5, 10, false, true, balance, false)
	_ok(absf(unforced - 0.9375) < 0.001, "strain without force", failed)
	var state := _ready(balance)
	_ok(ProgressRules.preconditions(state, true, balance), "preconditions", failed)
	_ok(not ProgressRules.preconditions(state, false, balance), "needs plinth", failed)
	var ritual := ProgressRules.ritual_new()
	var early: Dictionary = ProgressRules.ritual_esc(ritual)
	_ok(not bool(early["ignored"]), "esc before confirm", failed)
	var held: Dictionary = ProgressRules.ritual_hold(ritual, 0.8, balance)
	var locked: Dictionary = ProgressRules.ritual_esc(held)
	_ok(bool(locked["ignored"]), "esc after confirm", failed)
	var success: Dictionary = ProgressRules.apply_success(state, balance, ["wood", "fire", "water"])
	var pc: Dictionary = success["party"][0]
	_ok(int(pc["mana"]["level"]) == 10, "level 10", failed)
	_ok(str(pc["breakthrough"]["unlocked_power_tier"]) == "adept", "adept", failed)
	_ok(int(pc["breakthrough"]["unspent_attribute_points"]) == 3, "points", failed)
	_ok(int(pc["bonus_max_hp"]) == 15, "hp", failed)
	_ok(int(pc["strain"]) == 0 and bool(pc["mana"]["lower_core_open"]), "strain and core", failed)
	_ok(bool(success["flags"]["lv9_wall_broken"]), "flag", failed)
	var flags = JSON.parse_string(FileAccess.get_file_as_string("res://data/optional/xardel_flags.json"))
	_ok(str(flags["flags"]["imbued_attribute_policy"]) == "auto", "policy auto", failed)
	var cluster = JSON.parse_string(FileAccess.get_file_as_string("res://data/clusters/verdant.json"))
	_ok(pc["mana"]["imbued"] == [str(cluster["attribute"])], "auto biome", failed)
	_ok((success["events"] as Array).has("imbue_pick") and (success["events"] as Array).has("tier_up_adept"), "events", failed)
	var fail: Dictionary = ProgressRules.apply_failure(_ready(balance), balance)
	_ok(int(fail["party"][0]["strain"]) == 50 and bool(fail["party"][0]["shattered_circuits"]), "fail strain", failed)
	_ok(str(fail["party"][0]["rot"]["tier"]) == "none" and not bool(fail["flags"]["lv9_wall_broken"]), "no rot", failed)
	var high := _ready(balance)
	high["party"][0]["strain"] = 60
	var rotted: Dictionary = ProgressRules.apply_failure(high, balance)
	_ok(str(rotted["party"][0]["rot"]["tier"]) == "mild" and int(rotted["party"][0]["strain"]) == 70, "rot at 100", failed)
	var capped: Dictionary = ProgressRules.grant_xp(_ready(balance), 1000, balance)
	_ok(int(capped["party"][0]["mana"]["level"]) == 9 and int(capped["party"][0]["mana"]["xp"]) == ProgressRules.xp_to_next(9), "xp cap", failed)
	success["flags"]["lv9_wall_broken"] = true
	var stuck: Dictionary = ProgressRules.apply_failure(success, balance)
	_ok(bool(stuck["flags"]["lv9_wall_broken"]), "monotonic", failed)
	return failed


static func _ready(balance: Dictionary) -> Dictionary:
	var state := SaveCodec._blank()
	state["flags"]["alpha_cleared"] = true
	state["party"][0]["mana"]["level"] = 9
	state["party"][0]["mana"]["xp"] = ProgressRules.xp_to_next(9)
	state["party"][0]["stats"]["con"] = 6
	state["party"][0]["stats"]["int"] = 4
	state["party"][0]["stats"]["luk"] = 5
	return state


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)
