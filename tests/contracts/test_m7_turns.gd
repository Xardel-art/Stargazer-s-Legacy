extends RefCounted

## Real ATB ticks. No forced player readiness.


static func run(balance: Dictionary) -> Array:
	var failed: Array = []
	_five_turns(balance, "enc_yard_spar", failed)
	_five_turns(balance, "enc_ford_bandit_bridge", failed)
	_five_turns(balance, "enc_ley_watch", failed)
	_five_turns(balance, "enc_verdant_alpha", failed)
	_guard_lasts(balance, failed)
	_cooldown_rule(balance, failed)
	_ranges(balance, failed)
	_shield_wall(balance, failed)
	_preview_armour(balance, failed)
	_starter_burst(balance, failed)
	_clock_pauses_on_player_turn(balance, failed)
	return failed


static func _five_turns(balance: Dictionary, encounter_id: String, failed: Array) -> void:
	var fight := AtbFight.new()
	var pc: Dictionary = SaveCodec._blank()["party"][0]
	fight.setup_encounter(encounter_id, pc, balance)
	fight.force_hit = true
	var turns := 0
	var guard := 0
	while turns < 5 and fight.outcome == "" and guard < 800:
		guard += 1
		fight.tick(0.08, balance)
		if not fight.player_ready():
			continue
		turns += 1
		if turns == 1:
			var moved := false
			for cell in fight.reachable(fight.units[0]):
				if fight.move_to(cell):
					moved = true
					break
			_ok(moved or fight.reachable(fight.units[0]).is_empty(), "%s move" % encounter_id, failed)
			fight.wait_turn()
		elif turns == 2:
			fight.open_menu("defence")
			_ok(fight.menu == "defence", "%s defence menu" % encounter_id, failed)
			if fight.submenu.size() > 0 and bool(fight.submenu[0].get("ok", false)):
				fight.choose_entry(0)
			else:
				fight.close_menu()
				fight.wait_turn()
		elif turns == 3:
			fight.open_menu("attack")
			_ok(fight.menu == "attack", "%s attack menu" % encounter_id, failed)
			fight.close_menu()
			_strike_nearest(fight)
		elif turns == 4:
			fight.open_menu("runes")
			_ok(fight.menu == "runes", "%s runes menu" % encounter_id, failed)
			var used := false
			for i in fight.submenu.size():
				if bool(fight.submenu[i].get("ok", false)):
					fight.choose_entry(i)
					if not fight.pending_skill.is_empty():
						_strike_nearest(fight)
					used = true
					break
			if not used:
				fight.close_menu()
				fight.wait_turn()
		else:
			fight.wait_turn()
		_ok(not fight.player_ready(), "%s turn %d ended" % [encounter_id, turns], failed)
	_ok(turns >= 5, "%s reached 5 player turns" % encounter_id, failed)


static func _guard_lasts(balance: Dictionary, failed: Array) -> void:
	var fight := _ready_fight(balance)
	fight.units[0]["x"] = 20
	fight.units[0]["y"] = 17
	fight.units[1]["x"] = 20
	fight.units[1]["y"] = 16
	fight.open_menu("defence")
	var picked := -1
	for i in fight.submenu.size():
		if str(fight.submenu[i].get("id", "")) == "wa_guarded_riposte" and bool(fight.submenu[i].get("ok", false)):
			picked = i
	_ok(picked >= 0, "riposte ready", failed)
	if picked >= 0:
		fight.choose_entry(picked)
	_ok(not fight.units[0].get("guard", {}).is_empty(), "guard stays after the turn ends", failed)
	var hp := int(fight.units[0]["hp"])
	var steps := 0
	while fight.units[0].get("guard", {}).is_empty() == false and steps < 400 and fight.outcome == "":
		fight.tick(0.08, balance)
		steps += 1
		if fight.player_ready():
			break
	_ok(int(fight.units[0]["hp"]) <= hp, "enemy could strike the guard", failed)
	_ok(fight.player_ready() or fight.outcome != "", "guard turn returns", failed)


static func _cooldown_rule(balance: Dictionary, failed: Array) -> void:
	var fight := _ready_fight(balance)
	fight.units[0]["x"] = 20
	fight.units[0]["y"] = 17
	fight.units[1]["x"] = 20
	fight.units[1]["y"] = 16
	fight.units[1]["hp"] = 400
	fight.units[1]["max_hp"] = 400
	fight.open_menu("attack")
	var picked := -1
	for i in fight.submenu.size():
		if str(fight.submenu[i].get("id", "")) == "wa_cross_cut":
			picked = i
	_ok(picked >= 0, "cross cut listed", failed)
	if picked >= 0:
		fight.choose_entry(picked)
		fight.click_tile(Vector2i(20, 16))
	_ok(int(fight.units[0]["cooldowns"].get("wa_cross_cut", 0)) > 0, "cross cut cooling", failed)
	_wait_player(fight, balance)
	fight.open_menu("attack")
	var blocked := false
	for entry in fight.submenu:
		if str(entry.get("id", "")) == "wa_cross_cut" and not bool(entry.get("ok", true)):
			blocked = true
	_ok(blocked, "cooldown 1 still blocked on turn N+1", failed)
	fight.close_menu()
	fight.wait_turn()
	_wait_player(fight, balance)
	fight.open_menu("attack")
	var ready := false
	for entry in fight.submenu:
		if str(entry.get("id", "")) == "wa_cross_cut" and bool(entry.get("ok", false)):
			ready = true
	_ok(ready, "cooldown 1 ready on turn N+2", failed)


static func _ranges(balance: Dictionary, failed: Array) -> void:
	var fight := _ready_fight(balance)
	fight.units[0]["x"] = 4
	fight.units[0]["y"] = 4
	fight.units[1]["x"] = 14
	fight.units[1]["y"] = 4
	fight.open_menu("runes")
	var fireball := -1
	for i in fight.submenu.size():
		if str(fight.submenu[i].get("id", "")) == "combo_fire_shape":
			fireball = i
			_ok(not bool(fight.submenu[i].get("ok", true)), "fireball greyed out of range", failed)
	fight.close_menu()
	fight.open_menu("attack")
	for entry in fight.submenu:
		if str(entry.get("id", "")) == "flowing_strike":
			_ok(not bool(entry.get("ok", true)), "flowing strike greyed out of range", failed)
	fight.close_menu()
	var hp := int(fight.units[1]["hp"])
	fight.open_menu("runes")
	if fireball >= 0:
		fight.choose_entry(fireball)
		fight.click_tile(Vector2i(14, 4))
	_ok(int(fight.units[1]["hp"]) == hp, "fireball does not hit from 10 tiles", failed)


static func _shield_wall(balance: Dictionary, failed: Array) -> void:
	var fight := _ready_fight(balance)
	_ok(str(fight.units[1]["method"]) == "method_shield_wall", "guard uses shield wall", failed)
	_ok(str(fight.units[0]["method"]) != "method_shield_wall", "player is not shield wall", failed)
	var method: Dictionary = M7Data.method("method_shield_wall")
	_ok(is_equal_approx(float(method.get("block_bonus", 0.0)), 0.10), "shield wall bonus data", failed)
	fight.units[1]["facing"] = "sw"
	fight.units[0]["x"] = 20
	fight.units[0]["y"] = 17
	fight.units[1]["x"] = 20
	fight.units[1]["y"] = 16
	var blocked := 0
	for _i in 40:
		fight.force_hit = true
		fight.units[1]["hp"] = int(fight.units[1]["max_hp"])
		fight.units[1]["alive"] = true
		fight.units[1]["facing"] = "sw"
		fight._strike(fight.units[0], fight.units[1], {"kind": "basic", "skill_mult": 1.0, "skill_bonus": 0, "rune": false})
		if fight.last_blocked:
			blocked += 1
	_ok(blocked > 0, "shield wall can block", failed)


static func _preview_armour(balance: Dictionary, failed: Array) -> void:
	var fight := _ready_fight(balance)
	var preview := M7Formulas.preview_basic(fight.units[0], fight.units[1], fight.rules, "front")
	fight.force_hit = true
	fight.force_crit = false
	fight.units[1]["facing"] = "sw"
	fight._strike(fight.units[0], fight.units[1], {"kind": "basic", "skill_mult": 1.0, "skill_bonus": 0, "rune": false})
	if not fight.last_blocked:
		_ok(fight.last_damage == int(preview["low"]) or fight.last_damage == int(preview["high"]), "preview matches armoured hit", failed)
	_ok(int(preview["low"]) < 21, "preview includes armour", failed)


static func _starter_burst(balance: Dictionary, failed: Array) -> void:
	var fight := _ready_fight(balance)
	fight.open_menu("runes")
	var found := false
	for entry in fight.submenu:
		if str(entry.get("id", "")) == "combo_fire_shape_ward":
			found = true
			_ok(str(entry.get("reason", "")).find("Knowledge") < 0, "starter burst not knowledge locked", failed)
	_ok(found, "bursting flame shield listed", failed)


static func _ready_fight(balance: Dictionary) -> AtbFight:
	var fight := AtbFight.new()
	var pc: Dictionary = SaveCodec._blank()["party"][0]
	fight.setup_encounter("enc_yard_spar", pc, balance)
	fight.force_hit = true
	fight.bind_map(32, 32, Callable())
	fight.place_player(Vector2i(20, 18))
	fight.units[1]["x"] = 20
	fight.units[1]["y"] = 16
	_wait_player(fight, balance)
	return fight


static func _clock_pauses_on_player_turn(balance: Dictionary, failed: Array) -> void:
	var fight := AtbFight.new()
	var pc: Dictionary = SaveCodec._blank()["party"][0]
	fight.setup_encounter("enc_yard_spar", pc, balance)
	fight.force_hit = true
	_wait_player(fight, balance)
	_ok(fight.player_ready(), "clock pause turn opens", failed)
	var foe_atb := float(fight.units[1]["atb"])
	var foe_hp := int(fight.units[1]["hp"])
	var foe_x := int(fight.units[1]["x"])
	var foe_y := int(fight.units[1]["y"])
	var player_hp := int(fight.units[0]["hp"])
	var player_atb := float(fight.units[0]["atb"])
	for _step in 40:
		fight.tick(0.08, balance)
	_ok(fight.player_ready(), "turn stays open while waiting", failed)
	_ok(is_equal_approx(float(fight.units[1]["atb"]), foe_atb), "enemy atb frozen on player turn", failed)
	_ok(is_equal_approx(float(fight.units[0]["atb"]), player_atb), "player atb frozen on player turn", failed)
	_ok(int(fight.units[0]["hp"]) == player_hp, "enemy does not act on player turn", failed)
	_ok(int(fight.units[1]["hp"]) == foe_hp and int(fight.units[1]["x"]) == foe_x and int(fight.units[1]["y"]) == foe_y, "enemy stays put on player turn", failed)
	var moved := false
	for cell in fight.reachable(fight.units[0]):
		if fight.move_to(cell):
			moved = true
			break
	_ok(moved or fight.reachable(fight.units[0]).is_empty(), "move during paused turn", failed)
	_ok(fight.player_ready(), "move does not end the turn", failed)
	foe_atb = float(fight.units[1]["atb"])
	player_hp = int(fight.units[0]["hp"])
	for _step in 20:
		fight.tick(0.08, balance)
	_ok(fight.player_ready(), "clock stays paused after move", failed)
	_ok(is_equal_approx(float(fight.units[1]["atb"]), foe_atb), "enemy atb frozen after move", failed)
	_ok(int(fight.units[0]["hp"]) == player_hp, "enemy does not act after move", failed)
	fight.wait_turn()
	_ok(not fight.player_ready(), "wait ends the paused turn", failed)
	var resumed := false
	var before := float(fight.units[1]["atb"])
	for _step in 30:
		fight.tick(0.08, balance)
		if float(fight.units[1]["atb"]) > before or float(fight.units[1]["atb"]) < before:
			resumed = true
			break
		if fight.player_ready():
			break
	_ok(resumed, "clock resumes after the player acts", failed)
	_wait_player(fight, balance)
	_ok(fight.player_ready(), "next player turn opens", failed)
	before = float(fight.units[1]["atb"])
	player_hp = int(fight.units[0]["hp"])
	fight.units[1]["atb"] = 100.0
	for _step in 12:
		fight.tick(0.08, balance)
	_ok(fight.player_ready(), "ready foe waits for the open turn", failed)
	_ok(is_equal_approx(float(fight.units[1]["atb"]), 100.0), "ready foe atb stays full", failed)
	_ok(int(fight.units[0]["hp"]) == player_hp, "ready foe does not act during player turn", failed)
	fight.wait_turn()
	fight.tick(0.08, balance)
	_ok(float(fight.units[1]["atb"]) < 100.0 or int(fight.units[0]["hp"]) < player_hp or int(fight.units[1]["x"]) != foe_x, "foe acts after the turn ends", failed)


static func _wait_player(fight: AtbFight, balance: Dictionary) -> void:
	var steps := 0
	while not fight.player_ready() and fight.outcome == "" and steps < 500:
		fight.tick(0.08, balance)
		steps += 1


static func _strike_nearest(fight: AtbFight) -> void:
	var foe := Vector2i(int(fight.units[1]["x"]), int(fight.units[1]["y"]))
	if M7Facing.steps(Vector2i(int(fight.units[0]["x"]), int(fight.units[0]["y"])), foe) <= 2:
		fight.basic_attack(foe)
	else:
		fight.wait_turn()


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)
