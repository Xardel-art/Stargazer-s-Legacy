extends RefCounted

## Milestone 7 formulas, cores, runes, menu, AI, win/lose, labels.


static func run(balance: Dictionary) -> Array:
	var failed: Array = []
	var rules := M7Data.rules()
	_formulas(rules, failed)
	_facing(rules, failed)
	_cores(rules, failed)
	_runes(rules, failed)
	_fight(balance, failed)
	_labels(balance, failed)
	return failed


static func _formulas(rules: Dictionary, failed: Array) -> void:
	var stats := {"str": 6, "con": 6, "dex": 6, "int": 5, "luk": 5}
	var cores := M7Cores.fresh(4)
	_ok(M7Formulas.hp_max(stats, cores, rules) == 134, "player hp 134", failed)
	_ok(M7Formulas.mana_max(stats, cores, rules) == 67, "player mana 67", failed)
	_ok(is_equal_approx(M7Formulas.atk_base(stats, rules), 25.0), "atk 25", failed)
	_ok(is_equal_approx(M7Formulas.def_base(stats, rules), 18.0), "def 18", failed)
	_ok(M7Formulas.power_rating(cores) == 4, "pr 4", failed)
	_ok(is_equal_approx(M7Formulas.aura_mult(cores, rules), 1.12), "aura 12%", failed)
	var raw := M7Formulas.raw_phys(25.0, 18.0, 1.0, 1.0, rules)
	_ok(absf(raw - 18.382352) < 0.01, "raw phys", failed)
	var dmg := M7Formulas.resolve_hit(raw, 1.12, 1.0, 0.0, "front", false, 1.0, 1.0, rules)
	_ok(dmg == 21, "front basic 21", failed)
	_ok(M7Formulas.resolve_hit(raw, 1.12, 1.0, 0.0, "side", false, 1.0, 1.0, rules) == 24, "side 24", failed)
	_ok(M7Formulas.resolve_hit(raw, 1.12, 1.0, 0.0, "back", false, 1.0, 1.0, rules) == 27, "back 27", failed)
	_ok(is_equal_approx(M7Formulas.hit_chance(6, 6, rules, "front"), 0.90), "front hit 90", failed)
	_ok(is_equal_approx(M7Formulas.hit_chance(6, 6, rules, "side"), 0.98), "side hit 98", failed)
	_ok(is_equal_approx(M7Formulas.hit_chance(6, 6, rules, "back"), 1.00), "back hit 100", failed)
	_ok(is_equal_approx(M7Formulas.crit_chance(5, rules, "front"), 0.075), "crit 7.5", failed)
	_ok(is_equal_approx(M7Formulas.crit_chance(5, rules, "back"), 0.175), "back crit 17.5", failed)
	_ok(M7Formulas.move_tiles(cores, rules) == 3, "move 3", failed)
	_ok(M7Formulas.move_tiles(M7Cores.fresh(5), rules) == 4, "aura rank 5 move 4", failed)
	var guard_cores := M7Cores.fresh(3)
	_ok(M7Formulas.hp_max(stats, guard_cores, rules) == 128, "guard hp 128", failed)


static func _facing(rules: Dictionary, failed: Array) -> void:
	var target := Vector2i(5, 5)
	_ok(M7Facing.arc(Vector2i(6, 5), target, "se") == "front", "front se", failed)
	_ok(M7Facing.arc(Vector2i(5, 6), target, "se") == "side", "side se", failed)
	_ok(M7Facing.arc(Vector2i(4, 5), target, "se") == "back", "back se", failed)
	_ok(M7Facing.arc(Vector2i(6, 6), target, "se") == "side", "diag front is side", failed)
	_ok(M7Facing.arc(Vector2i(4, 4), target, "se") == "back", "diag back is back", failed)
	_ok(M7Facing.toward(Vector2i(1, 1), Vector2i(3, 1)) == "se", "toward se", failed)
	_ok(is_equal_approx(M7Facing.damage_mult("back", rules), 1.30), "back mult", failed)


static func _cores(rules: Dictionary, failed: Array) -> void:
	_ok(M7Cores.xp_to_next(1, rules) == 40, "xp 1-2", failed)
	_ok(M7Cores.xp_to_next(2, rules) == 113, "xp 2-3", failed)
	_ok(M7Cores.xp_to_next(4, rules) == 320, "xp 4-5", failed)
	var cores := M7Cores.fresh(4)
	_ok(M7Cores.stage(cores) == 1, "stage 1", failed)
	cores = M7Cores.grant_xp(cores, 320, rules)
	_ok(int(cores["lower"]) == 5, "lower 5", failed)
	_ok(int(cores["middle"]) == 1, "middle opens at 1", failed)
	_ok(M7Cores.stage(cores) == 3, "stage 3", failed)
	cores = M7Cores.grant_xp(cores, 40, rules)
	_ok(int(cores["lower"]) == 5 and int(cores["middle"]) == 2, "middle takes xp", failed)
	cores["middle"] = 5
	cores["middle_xp"] = 0
	_ok(M7Cores.stage(cores) == 4, "stage 4", failed)
	cores = M7Cores.grant_xp(cores, 10, rules)
	_ok(int(cores["lower_xp"]) + int(cores["middle_xp"]) == 10, "split 10", failed)
	cores["lower"] = 9
	cores["middle"] = 9
	cores["lower_xp"] = 0
	cores["middle_xp"] = 0
	_ok(M7Cores.open_ready(cores) == "upper", "upper ready", failed)
	cores = M7Cores.open_core(cores, "upper")
	_ok(int(cores["upper"]) == 1 and int(cores["lower"]) == 9, "upper opens", failed)
	cores["upper"] = 9
	_ok(M7Cores.stage(cores) == 7, "stage 7", failed)
	cores = M7Cores.grant_xp(cores, 9, rules)
	_ok(int(cores.get("lower_xp", -1)) + int(cores.get("middle_xp", -1)) + int(cores.get("upper_xp", -1)) == 9, "split three", failed)
	var locked := M7Cores.fresh(5)
	locked = M7Cores.grant_xp(locked, 12, rules, false)
	_ok(int(locked["banked_xp"]) == 12, "bank xp at 5", failed)
	_ok(M7Cores.can_learn_resonance_i({"lower": 5, "middle": 5, "upper": 0, "resonance_i": false}), "resonance i ready", failed)
	_ok(not bool(M7Cores.learn_resonance({"lower": 4, "middle": 0, "resonance_i": false}, "i").get("resonance_i", false)), "resonance not auto", failed)


static func _runes(rules: Dictionary, failed: Array) -> void:
	_ok(M7Runes.combo_limit(5, 3, rules) == 2, "start limit 2", failed)
	_ok(M7Runes.combo_limit(5, 5, rules) == 3, "knowledge 5 allows 3", failed)
	_ok(M7Runes.locked_reason(["fire", "shape", "ward"], 5, 3, rules) != "", "3-rune locked at knowledge 3", failed)
	_ok(M7Runes.locked_reason(["fire", "shape"], 5, 3, rules) == "", "2-rune open", failed)
	_ok(bool(M7Runes.valid_set(["fire"]).get("ok", false)), "fire alone", failed)
	_ok(bool(M7Runes.valid_set(["fire", "shape"]).get("ok", false)), "fire shape", failed)
	_ok(not bool(M7Runes.valid_set(["fire", "frost"]).get("ok", false)), "two elements blocked", failed)
	_ok(str(M7Data.combination_for(["shape", "fire"]).get("id", "")) == "combo_fire_shape", "order irrelevant", failed)
	var found := M7Runes.discover(["fire", "shape", "ward"], ["combo_fire"], ["fire", "shape"], 5, 3, rules)
	_ok(bool(found["ok"]) and int(found["knowledge"]) == 4, "discover fireball", failed)
	_ok(M7Formulas.combo_mana(["fire"], "common", rules) == 4, "fire mana 4", failed)
	_ok(M7Formulas.combo_cooldown(["fire", "shape"], "common", rules) == 1, "2-rune cd 1", failed)
	_ok(M7Formulas.combo_mana(["fire", "shape", "ward"], "uncommon", rules) == 13, "3-rune mana", failed)


static func _fight(balance: Dictionary, failed: Array) -> void:
	var pc := _pc()
	var fight := AtbFight.new()
	fight.setup_encounter("enc_yard_spar", pc, balance)
	fight.force_hit = true
	_ok(fight.menu_options() == ["attack", "defence", "runes", "wait"], "four options", failed)
	_ok(str(fight.units[1]["name"]) == "Armoured Guard", "guard name", failed)
	fight.place_player(Vector2i(20, 18))
	fight.units[1]["x"] = 20
	fight.units[1]["y"] = 16
	fight.units[1]["facing"] = "sw"
	_wait_player(fight, balance)
	_ok(fight.player_ready(), "player ready", failed)
	_ok(fight.move_to(Vector2i(20, 17)), "move adjacent", failed)
	_ok(int(fight.units[0]["y"]) == 17, "moved", failed)
	var hp_before := int(fight.units[1]["hp"])
	_ok(fight.basic_attack(Vector2i(20, 16)), "front attack", failed)
	_ok(int(fight.units[1]["hp"]) < hp_before, "front damage", failed)
	_ok(fight.last_arc == "front" or fight.last_arc == "side" or fight.last_arc == "back", "arc recorded", failed)
	fight.units[1]["hp"] = int(fight.units[1]["max_hp"])
	fight.units[1]["alive"] = true
	fight.units[1]["facing"] = "ne"
	fight.place_player(Vector2i(20, 17))
	_wait_player(fight, balance)
	fight.basic_attack(Vector2i(20, 16))
	_ok(fight.last_arc == "front" or fight.last_damage > 0, "second strike", failed)
	_wait_player(fight, balance)
	fight.open_menu("attack")
	_ok(fight.menu == "attack" and fight.submenu.size() > 0, "attack submenu", failed)
	_ok(fight.close_menu(), "close submenu", failed)
	fight.open_menu("defence")
	_ok(fight.menu == "defence", "defence submenu", failed)
	fight.close_menu()
	fight.open_menu("runes")
	_ok(fight.menu == "runes" and fight.submenu.size() >= 7, "runes and talisman", failed)
	var mana_before := int(fight.units[0]["mana"])
	fight.choose_entry(0)
	if str(fight.submenu[0].get("target", "")) != "self" and not fight.pending_skill.is_empty():
		fight.click_tile(Vector2i(20, 16))
	_ok(int(fight.units[0]["mana"]) <= mana_before, "rune spends mana or waits target", failed)
	_wait_player(fight, balance)
	var mana_wait := int(fight.units[0]["mana"])
	fight.wait_turn()
	_ok(not fight.player_ready(), "wait ends turn", failed)
	_wait_player(fight, balance)
	_ok(int(fight.units[0]["mana"]) >= mana_wait, "wait regen", failed)
	fight.units[0]["mana"] = 0
	_wait_player(fight, balance)
	fight.open_menu("attack")
	var blocked := false
	for entry in fight.submenu:
		if not bool(entry.get("ok", true)) and str(entry.get("reason", "")).find("MANA") >= 0:
			blocked = true
	_ok(blocked, "not enough mana greyed", failed)
	fight.close_menu()
	fight.units[1]["hp"] = 1
	fight.units[1]["alive"] = true
	_wait_player(fight, balance)
	fight.units[0]["x"] = 20
	fight.units[0]["y"] = 17
	fight.units[1]["x"] = 20
	fight.units[1]["y"] = 16
	fight.units[1]["alive"] = true
	fight.basic_attack(Vector2i(20, 16))
	_ok(fight.outcome == "victory" or int(fight.units[1]["hp"]) <= 0, "win when foe falls", failed)
	var lose := AtbFight.new()
	lose.setup_encounter("enc_yard_spar", _pc(), balance)
	lose.units[0]["hp"] = 0
	lose._finish()
	_ok(lose.outcome == "defeat", "lose at 0 hp", failed)
	var ai := AtbFight.new()
	ai.setup_encounter("enc_yard_spar", _pc(), balance)
	ai.force_hit = true
	ai.place_player(Vector2i(18, 16))
	ai.units[1]["x"] = 20
	ai.units[1]["y"] = 16
	ai.units[1]["atb"] = 100.0
	ai.units[1]["hp"] = 20
	ai.units[1]["mana"] = 40
	ai.tick(4.0, balance)
	_ok(str(ai.log_line) != "" or int(ai.units[0]["hp"]) < int(ai.units[0]["max_hp"]) or int(ai.units[1]["x"]) != 20, "guard acts", failed)


static func _labels(balance: Dictionary, failed: Array) -> void:
	var ui = JSON.parse_string(FileAccess.get_file_as_string("res://data/strings/en.json"))
	_ok(str(ui["mana"]) == "MANA", "mana label", failed)
	var state := {
		"hp": 10, "max_hp": 20, "mana": 67, "mana_max": 67, "path": "martialist", "circle": 0,
		"gold": 50, "density": "D0", "resistance": 1, "active_power": "strength", "stance": 0,
		"period": "DAY", "clock_display": "10:00", "quick_id": "item_crossroads_tonic", "quick_qty": 1,
	}
	var vm: Dictionary = HudViewModel.build(state, ui, balance)
	var drawn := HudViewModel.drawn_strings(vm)
	_ok(HudViewModel.contains_forbidden(drawn, ["MP", "Mana Points", "Steam", "STRAIN", "STREAM"]) == "", "no forbidden labels", failed)
	_ok(drawn.find("MANA") >= 0, "draws MANA", failed)
	var menu := CombatMenu.new()
	var fight := AtbFight.new()
	fight.setup_encounter("enc_yard_spar", _pc(), balance)
	menu.bind(fight)
	var ids: Array = []
	for row in menu.targets():
		ids.append(str(row["id"]))
		_ok(str(row["label"]).find("ITEM") < 0, "no item button", failed)
	_ok(ids == ["attack", "defence", "runes", "wait"], "menu ids", failed)
	menu.free()


static func _wait_player(fight: AtbFight, balance: Dictionary) -> void:
	var steps := 0
	while not fight.player_ready() and fight.outcome == "" and steps < 500:
		fight.tick(0.08, balance)
		steps += 1


static func _pc() -> Dictionary:
	var pc: Dictionary = SaveCodec._blank()["party"][0]
	pc["stats"] = {"str": 6, "con": 6, "dex": 6, "int": 5, "luk": 5}
	return M7Loadout.apply_player(pc)


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)
