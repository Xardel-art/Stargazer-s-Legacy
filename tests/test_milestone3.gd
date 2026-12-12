extends RefCounted

## Milestone 3: ATB combat, riders, reversal, Strain, Void, Verdant, inventory.


static func run(balance: Dictionary) -> Array:
	var failed: Array = []
	_atb(balance, failed)
	_rps(balance, failed)
	_powers(balance, failed)
	_mage(balance, failed)
	_strain(balance, failed)
	_void(balance, failed)
	_verdant(balance, failed)
	_inventory(balance, failed)
	_hud(balance, failed)
	return failed


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)


static func _near(a: float, b: float) -> bool:
	return absf(a - b) <= 0.001


static func _node(node_name: String) -> Node:
	return Engine.get_main_loop().root.get_node(node_name)


static func _unit(balance: Dictionary, id: String, cell: Vector2i, power: String, side: String, extra: Dictionary = {}) -> Dictionary:
	var stats: Dictionary = extra.get("stats", {"str": 8, "con": 6, "dex": 4, "int": 4, "luk": 3})
	var record := {
		"id": id,
		"display_name": extra.get("name", id),
		"stats": stats,
		"hp": int(extra.get("hp", 0)),
		"strain": int(extra.get("strain", 0)),
		"mana": {
			"level": int(extra.get("level", 4)),
			"stream_pct": int(extra.get("stream", 17)),
			"path": str(extra.get("path", "martialist")),
			"circle": int(extra.get("circle", 0)),
			"crystal_core_ml": int(extra.get("core", 6)),
		},
		"combat": {
			"preferred_power": power,
			"power_tier": str(extra.get("tier", "novice")),
			"can_rps": bool(extra.get("can_rps", true)),
			"ai": str(extra.get("path", "martialist")),
		},
		"traits": extra.get("traits", []),
	}
	if int(record["hp"]) <= 0:
		record.erase("hp")
	var unit := AtbCombat.make_unit(record, cell, side, balance)
	if extra.has("windup"):
		unit["windup"] = int(extra["windup"])
		unit["casting"] = int(extra["windup"]) > 0
	if extra.has("guarding"):
		unit["guarding"] = bool(extra["guarding"])
	return unit


static func _atb(balance: Dictionary, failed: Array) -> void:
	var fast := _unit(balance, "fast", Vector2i(2, 2), "speed", "player", {"stats": {"str": 4, "con": 4, "dex": 12, "int": 3, "luk": 3}})
	var slow := _unit(balance, "slow", Vector2i(4, 2), "strength", "foe", {"stats": {"str": 4, "con": 4, "dex": 2, "int": 3, "luk": 3}})
	var battle := AtbCombat.new_battle([fast, slow], {}, null)
	var ready := AtbCombat.pulse(battle, 0.82, balance)
	_ok(ready == str(fast["id"]), "faster gauge opens the turn", failed)
	_ok(bool(battle["turn_open"]), "turn is open", failed)
	var art := fast.duplicate()
	art["stance"] = 1
	art["stance_eml"] = 6
	art["boosts_attack_speed"] = true
	var plain := fast.duplicate()
	plain["stance"] = 0
	plain["boosts_attack_speed"] = false
	_ok(AtbCombat.fill_rate(art, balance) > AtbCombat.fill_rate(plain, balance), "weapon art swings faster", failed)
	_ok(AtbCombat.move_budget(art, balance) == int(balance["combat"]["base_move_tiles"]), "art does not add steps", failed)
	var speed := plain.duplicate()
	speed["power"] = "speed"
	speed["tier"] = "novice"
	_ok(AtbCombat.move_budget(speed, balance) == 4, "novice speed adds one tile", failed)
	var aura := plain.duplicate()
	aura["stream_pct"] = 75
	aura["stance"] = 0
	_ok(AtbCombat.attack_range(aura, balance) == int(balance["combat"]["aura_sword_range_tiles"]), "aura sword reach", failed)
	_ok(AtbCombat.attack_range(plain, balance) == 1, "melee reach", failed)
	var moved := AtbCombat.try_move(battle, str(fast["id"]), Vector2i(2, 4), balance)
	_ok(bool(moved["ok"]) and fast["cell"] == Vector2i(2, 4), "move spends the budget", failed)


static func _rps(balance: Dictionary, failed: Array) -> void:
	var breaker := _strike(balance, "strength", "defence", {}, failed)
	_ok(int(breaker["shift"]) == 6 and str(breaker["rider"]) == "guard_break", "guard break", failed)
	var weight := _strike(balance, "defence", "speed", {}, failed)
	_ok(int(weight["shift"]) == 6 and str(weight["rider"]) == "virtual_weight_counter", "virtual weight", failed)
	var side := _strike(balance, "speed", "strength", {"windup": 1}, failed)
	_ok(int(side["shift"]) == 6 and str(side["rider"]) == "interrupt_sidestep", "interrupt sidestep", failed)
	_ok(int(side["defender_windup"]) == 0, "heavy windup breaks", failed)
	var art_hit := _strike(balance, "strength", "defence", {"stance": 1}, failed)
	_ok(int(art_hit["shift"]) == 0, "weapon art is neutral", failed)
	var beast := _strike(balance, "strength", "defence", {"defender_path": "beast"}, failed)
	_ok(int(beast["shift"]) == 0, "beasts are neutral", failed)


static func _strike(balance: Dictionary, atk_power: String, def_power: String, extra: Dictionary, _failed: Array) -> Dictionary:
	var atk_extra := {"name": "A"}
	if extra.has("stance"):
		atk_extra["stance_flag"] = true
	var attacker := _unit(balance, "atk", Vector2i(4, 4), atk_power, "player", atk_extra)
	if int(extra.get("stance", 0)) > 0:
		AtbCombat.set_stance(attacker, 1, {"eml_bonus": 6, "min_stream_pct": 0, "boosts_attack_speed": true, "combine_with_powers": {"strain_spike": 30, "hard_cap_eml_bonus": 66}}, false)
	var def_extra := {"windup": int(extra.get("windup", 0)), "guarding": true}
	if str(extra.get("defender_path", "")) == "beast":
		def_extra["path"] = "beast"
		def_extra["can_rps"] = false
		def_extra["core"] = 6
	var defender := _unit(balance, "def", Vector2i(5, 4), def_power, "foe", def_extra)
	var battle := AtbCombat.new_battle([attacker, defender], {}, null)
	AtbCombat.open_turn(battle, str(attacker["id"]), balance)
	return AtbCombat.try_attack(battle, str(attacker["id"]), str(defender["id"]), balance)


static func _powers(balance: Dictionary, failed: Array) -> void:
	var actor := _unit(balance, "hero", Vector2i(1, 1), "strength", "player")
	var foe := _unit(balance, "bandit", Vector2i(3, 1), "defence", "foe")
	var battle := AtbCombat.new_battle([actor, foe], {}, null)
	AtbCombat.open_turn(battle, str(actor["id"]), balance)
	var free: Dictionary = AtbCombat.swap_power(battle, str(actor["id"]), "speed", balance)
	_ok(bool(free["ok"]) and not bool(free["delayed"]) and str(actor["power"]) == "speed", "free swap at turn start", failed)
	battle["combo"] = true
	var late: Dictionary = AtbCombat.swap_power(battle, str(actor["id"]), "defence", balance)
	_ok(bool(late["delayed"]) and _near(float(actor["gauge"]), 90.0), "mid combo delays the gauge", failed)
	var mage := _unit(balance, "mage", Vector2i(1, 1), "strength", "player", {"path": "mage", "circle": 2, "can_rps": false})
	var quiet := AtbCombat.new_battle([mage], {}, null)
	AtbCombat.open_turn(quiet, str(mage["id"]), balance)
	var denied: Dictionary = AtbCombat.swap_power(quiet, str(mage["id"]), "speed", balance)
	_ok(not bool(denied["ok"]), "mages cannot cycle powers", failed)
	_ok(AtbCombat.offensive_eml(mage, balance) == float(Formulas.spell_eml(4, 2, balance)), "spell eml stays off mage level", failed)
	_ok(Formulas.mage_level(4, 2) == 6, "mage level is display only", failed)
	_ok(AtbCombat.defensive_eml(mage, balance) == 0.0, "unwarded def eml is 0", failed)


static func _mage(balance: Dictionary, failed: Array) -> void:
	var cover := {"1,0": true}
	_ok(not AtbCombat.los_clear(Vector2i(0, 0), Vector2i(2, 0), cover), "pillar blocks the line", failed)
	var mage := _unit(balance, "caster", Vector2i(0, 0), "strength", "foe", {"path": "mage", "circle": 2, "can_rps": false, "windup": 2, "stats": {"str": 2, "con": 4, "dex": 5, "int": 8, "luk": 4}})
	var hero := _unit(balance, "hero", Vector2i(0, 1), "speed", "player")
	var battle := AtbCombat.new_battle([hero, mage], {}, null)
	AtbCombat.open_turn(battle, str(hero["id"]), balance)
	var hit: Dictionary = AtbCombat.try_attack(battle, str(hero["id"]), str(mage["id"]), balance)
	_ok(bool(hit.get("reversal", false)), "interrupt triggers reversal", failed)
	_ok(int(hit["defender_windup"]) == 0, "windup clears", failed)
	_ok(int(hit["defender_strain"]) > 0, "reversal adds strain", failed)
	var hot := _unit(balance, "hot", Vector2i(0, 0), "strength", "foe", {"path": "mage", "circle": 2, "can_rps": false, "strain": 96})
	var rev: Dictionary = AtbCombat.mana_reversal(hot, balance)
	_ok(str(rev["state"]) == "rot", "reversal can rot", failed)
	var blocked := _unit(balance, "far", Vector2i(0, 0), "strength", "foe", {"path": "mage", "circle": 1, "can_rps": false})
	var prey := _unit(balance, "prey", Vector2i(2, 0), "defence", "player")
	var screened := AtbCombat.new_battle([blocked, prey], cover, null)
	AtbCombat.open_turn(screened, str(blocked["id"]), balance)
	var cast: Dictionary = AtbCombat.begin_cast(screened, str(blocked["id"]), str(prey["id"]), balance)
	_ok(str(cast.get("reason", "")) == "cover", "cover stops the bolt", failed)
	var open_mage := _unit(balance, "open", Vector2i(0, 0), "strength", "player", {"path": "mage", "circle": 2, "can_rps": false})
	var dummy := _unit(balance, "dummy", Vector2i(2, 0), "defence", "foe")
	var slots := AtbCombat.new_battle([open_mage, dummy], {}, null)
	AtbCombat.open_turn(slots, str(open_mage["id"]), balance)
	_ok(int(open_mage["slots_left"]) == 2, "slots match the circle", failed)
	var warded: Dictionary = AtbCombat.ward(slots, str(open_mage["id"]), balance)
	_ok(bool(warded["ok"]) and int(open_mage["ward_circle"]) == 2 and int(open_mage["slots_left"]) == 1, "ward spends a slot", failed)
	_ok(AtbCombat.defensive_eml(open_mage, balance) == float(Formulas.mage_def_eml(4, 2, balance)), "ward raises def eml", failed)


static func _strain(balance: Dictionary, failed: Array) -> void:
	var pressed: Dictionary = Resistance.gap("D2", 1, balance)
	var attacker := _unit(balance, "over", Vector2i(1, 1), "strength", "player", {"tier": "advanced", "level": 4, "stats": {"str": 4, "con": 4, "dex": 4, "int": 3, "luk": 3}})
	var sack := _unit(balance, "sack", Vector2i(2, 1), "defence", "foe", {"stats": {"str": 1, "con": 40, "dex": 1, "int": 1, "luk": 1}})
	var battle := AtbCombat.new_battle([attacker, sack], {}, pressed)
	for _i in 3:
		AtbCombat.open_turn(battle, str(attacker["id"]), balance)
		AtbCombat.try_attack(battle, str(attacker["id"]), str(sack["id"]), balance)
	_ok(StrainModel.state_for(int(attacker["strain"]), balance) == "overload", "over tier reaches overload", failed)
	AtbCombat.open_turn(battle, str(attacker["id"]), balance)
	AtbCombat.try_attack(battle, str(attacker["id"]), str(sack["id"]), balance)
	_ok(StrainModel.state_for(int(attacker["strain"]), balance) == "rot", "another spike rots", failed)
	_ok(int(attacker["rot_stacks"]) >= 1, "rot latches", failed)


static func _void(balance: Dictionary, failed: Array) -> void:
	var hitter := _unit(balance, "hitter", Vector2i(3, 3), "strength", "player", {"stats": {"str": 10, "con": 6, "dex": 4, "int": 3, "luk": 3}})
	var frail := _unit(balance, "frail", Vector2i(4, 3), "defence", "foe", {"hp": 55, "stats": {"str": 2, "con": 6, "dex": 2, "int": 2, "luk": 2}})
	var battle := AtbCombat.new_battle([hitter, frail], {}, null)
	AtbCombat.open_turn(battle, str(hitter["id"]), balance)
	AtbCombat.try_attack(battle, str(hitter["id"]), str(frail["id"]), balance)
	_ok(bool(frail["void"]["active"]), "low hp enters void", failed)
	_ok(VoidState.eml_bonus(frail["void"], balance) == 6, "void adds eml", failed)
	_ok(bool(VoidState.status(frail["void"])["berserk"]), "void is berserk", failed)
	for _i in 3:
		frail["void"] = VoidState.on_turn_elapsed(frail["void"])
	_ok(bool(frail["void"]["shattered"]) and not bool(frail["void"]["active"]), "three turns shatter", failed)
	var doomed := _unit(balance, "doomed", Vector2i(4, 3), "defence", "foe", {"hp": 8, "stats": {"str": 1, "con": 1, "dex": 1, "int": 1, "luk": 1}})
	var execution := AtbCombat.new_battle([hitter, doomed], {}, null)
	AtbCombat.open_turn(execution, str(hitter["id"]), balance)
	AtbCombat.try_attack(execution, str(hitter["id"]), str(doomed["id"]), balance)
	_ok(not bool(doomed["alive"]), "failed lethal check dies", failed)


static func _verdant(balance: Dictionary, failed: Array) -> void:
	var index: Node = _node("DataIndex")
	var outer: Dictionary = index.zone("verdant_5a_outer")
	var heart: Dictionary = index.zone("verdant_5b_heart")
	_ok(str(outer["density"]) == "D1" and int(outer["size"]["w"]) == 24, "5A is D1", failed)
	_ok(str(heart["density"]) == "D2" and int(heart["size"]["w"]) == 28, "5B is D2", failed)
	var cluster: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/clusters/verdant.json"))
	_ok(str(cluster["monolith"]["state"]) == "active", "monolith is active", failed)
	_ok(cluster["rings"].size() == 2, "two rings only", failed)
	var resist := Resistance.resistance_points(6, 4, false, 0, 0, balance)
	_ok(str(Resistance.gap("D1", resist, balance)["state"]) == "safe", "starter is safe in 5A", failed)
	_ok(str(Resistance.gap("D2", resist, balance)["state"]) == "pressured", "starter is pressured in 5B", failed)
	_ok(str(Resistance.gap("D2", resist + 1, balance)["state"]) == "safe", "tonic or adaptation makes 5B safe", failed)
	var stats := {"con": 6, "int": 3, "luk": 3, "str": 4, "dex": 4}
	var won: Dictionary = Breakthrough.attempt(stats, 9, 0.0, 12, 0, balance)
	var lost: Dictionary = Breakthrough.attempt(stats, 9, 0.95, 12, 0, balance)
	_ok(bool(won["success"]) and not bool(lost["success"]), "trial uses the roll", failed)
	_ok(int(lost["strain"]) > 12 and str(lost["warning"]).find("Rot") >= 0, "failure warns and strains", failed)
	_ok(Breakthrough.grant_levels(9, 5, {}, balance) == 9, "xp cannot pass lv 9", failed)
	_ok(Breakthrough.grant_levels(9, 1, {"9": true}, balance) == 10, "a broken wall can be crossed", failed)
	_ok(Breakthrough.grant_stream(19, 4, {}, balance) == 19, "xp cannot pass a stream wall", failed)
	var ford: Dictionary = index.encounter("enc_ford_bandit_bridge")
	var ley: Dictionary = index.encounter("enc_ley_ruins")
	_ok(ford["units"].size() == 3 and ley["units"].size() == 4, "ford and ley squads", failed)
	var alpha: Dictionary = index.unit("mob_verdant_alpha")
	_ok(int(alpha["mana"]["level"]) == 9 and str(alpha["archetype"]) == "beast", "alpha is a lv 9 beast", failed)


static func _inventory(balance: Dictionary, failed: Array) -> void:
	var stacks: Array = []
	stacks = Inventory.add(stacks, "item_field_herb", 2, 10)
	_ok(Inventory.qty(stacks, "item_field_herb") == 2, "herb stacks", failed)
	var herb: Dictionary = _node("DataIndex").item("item_field_herb")
	var healed: Dictionary = Inventory.apply(herb, {"hp": 20, "max_hp": 100, "pill": 0, "learned": false}, balance)
	_ok(int(healed["hp"]) == 38, "herb restores hp", failed)
	var taken: Dictionary = Inventory.take(stacks, "item_field_herb", 1)
	_ok(bool(taken["ok"]) and Inventory.qty(taken["stacks"], "item_field_herb") == 1, "one herb is used", failed)
	var tonic: Dictionary = _node("DataIndex").item("item_crossroads_tonic")
	var pilled: Dictionary = Inventory.apply(tonic, {"hp": 20, "max_hp": 100, "pill": 0, "learned": false}, balance)
	_ok(int(pilled["pill"]) == 1, "tonic readies resistance", failed)
	var opened: Dictionary = Inventory.on_key(false, "toggle")
	_ok(bool(opened["open"]) and str(opened["op"]) == "open", "inventory opens", failed)
	var closed: Dictionary = Inventory.on_key(true, "cancel")
	_ok(not bool(closed["open"]) and str(closed["op"]) == "close", "esc closes inventory", failed)
	var passed: Dictionary = Inventory.on_key(false, "cancel")
	_ok(str(passed["op"]) == "pass", "esc reaches pause when the pack is shut", failed)
	var game: Node = _node("Game")
	game.give_item("item_method_manual", 1)
	game.bind_quick("item_method_manual")
	_ok(str(game.quick_id) == "item_method_manual" and int(game.quick_qty) == 1, "manual binds to slot 5", failed)
	var before := int(game.hp)
	game.hp = mini(before, int(game.max_hp) - 30)
	var saved := int(game.hp)
	game.give_item("item_field_herb", 1)
	game.bind_quick("item_field_herb")
	_ok(game.use_quick(), "quick slot uses the herb", failed)
	_ok(int(game.hp) == mini(int(game.max_hp), saved + 18), "quick slot heals", failed)


static func _hud(balance: Dictionary, failed: Array) -> void:
	var ui: Dictionary = _node("DataIndex").ui
	var state := {
		"hp": 40, "max_hp": 142, "strain": 74, "rot_stacks": 0, "stream_pct": 55,
		"path": "martialist", "circle": 0, "gold": 48, "density": "D2", "resistance": 1,
		"active_power": "defence", "stance": 0, "period": "DAY", "clock_display": "10:00",
		"quick_id": "item_crossroads_tonic", "quick_qty": 1, "void_state": false,
		"combat_target": {"name": "Bridge Bandit", "hp": 20, "max_hp": 40, "power": "strength", "intent": "defence", "windup": 2, "path": "martialist"},
	}
	var vm := HudViewModel.build(state, ui, balance, SettingsStore.default_bindings())
	var labels: PackedStringArray = HudViewModel.drawn_strings(vm)
	_ok(HudViewModel.contains_forbidden(labels, vm["forbidden_labels"]) == "", "combat hud stays clean", failed)
	_ok(str(vm["hp"]["label"]) == "HP" and str(vm["strain"]["label"]) == "STRAIN" and str(vm["stream"]["label"]) == "STREAM", "label order", failed)
	_ok(str(vm["strain"]["state"]) == "overload", "overload color state", failed)
	_ok(bool(vm["cluster_chip"]["visible"]) and str(vm["cluster_chip"]["gap_state"]) == "pressured", "chip shows the gap", failed)
	_ok(vm["actions"] == ["attack", "power_cycle", "stance_toggle", "guard_or_ward", "item"], "five hotbar slots", failed)
	_ok(str(vm["combat_target"]["power_label"]) == "STR" and str(vm["combat_target"]["windup_label"]) == "Windup", "plate comes from the view model", failed)
	state["density"] = "D0"
	state["strain"] = 100
	state["rot_stacks"] = 1
	var hub := HudViewModel.build(state, ui, balance, SettingsStore.default_bindings())
	_ok(not bool(hub["cluster_chip"]["visible"]), "chip hides in D0", failed)
	_ok(str(hub["strain"]["state"]) == "rot", "rot color state", failed)
	var packed := PackedStringArray()
	for value in ui["world"].values():
		packed.append(str(value))
	_ok(HudViewModel.contains_forbidden(packed, ["MP", "Mana Points", "Steam"]) == "", "inventory copy stays clean", failed)
	var resolved := ArtLibrary.resolve(_node("DataIndex").art, "tilesets/tile_stone", "res://missing.png")
	_ok(resolved.ends_with("tile_stone.png"), "manifest resolves a tile", failed)
	_ok(ArtLibrary.resolve({}, "missing", "res://fallback.png") == "res://fallback.png", "missing art falls back", failed)
