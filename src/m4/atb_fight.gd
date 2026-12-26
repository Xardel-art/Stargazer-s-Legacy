class_name AtbFight
extends RefCounted

## Milestone 7 ATB grid fight. Movement, facing, mana, and the four-option menu.


const STEP := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

var units: Array = []
var outcome := ""
var log_line := ""
var menu := ""
var submenu: Array = []
var hover_cell := Vector2i(-1, -1)
var hover_text := ""
var moved := false
var acted := false
var pending_skill: Dictionary = {}
var channel: Dictionary = {}
var walkable: Callable = Callable()
var width := 24
var height := 24
var force_hit := false
var force_crit := false
var rng := RandomNumberGenerator.new()
var rules: Dictionary = {}
var last_arc := ""
var last_damage := 0
var last_blocked := false
var toast := ""
var events: Array = []


func setup_encounter(encounter_id: String, player: Dictionary, balance: Dictionary) -> void:
	_boot(player, balance)
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/encounters/%s.json" % encounter_id))
	if typeof(parsed) != TYPE_DICTIONARY:
		_spawn_guard(Vector2i(int(units[0]["x"]) + 2, int(units[0]["y"])))
		_face_start()
		return
	var spots: Array = parsed.get("units", [])
	if encounter_id == "enc_yard_spar":
		_spawn_dummy(spots)
	else:
		for row in spots:
			if str(row.get("unit_id", "")) == "mob_timber_wolf":
				_spawn_wolf(Vector2i(int(row.get("x", 0)), int(row.get("y", 0))))
			else:
				_spawn_guard(Vector2i(int(row.get("x", 0)), int(row.get("y", 0))))
	if units.size() < 2:
		_spawn_guard(Vector2i(int(units[0]["x"]) + 2, int(units[0]["y"])))
	_face_start()


func setup_alpha(player: Dictionary, balance: Dictionary) -> void:
	_boot(player, balance)
	_spawn_guard(Vector2i(8, 11))
	units[1]["name"] = "Armoured Guard"
	_face_start()


func bind_map(map_w: int, map_h: int, can_walk: Callable) -> void:
	width = map_w
	height = map_h
	walkable = can_walk
	_separate()
	_face_start()


func tick(delta: float, _balance: Dictionary) -> void:
	if outcome != "":
		return
	_resolve_channel()
	# The player's open turn freezes every gauge. Enemies wait until that turn ends.
	if player_ready():
		return
	if not units.is_empty() and bool(units[0]["alive"]) and float(units[0]["atb"]) >= 100.0 and not bool(units[0].get("turn_open", false)):
		_begin_turn(units[0])
		return
	# A foe already at full gauge acts before this tick fills anyone else.
	for i in units.size():
		var ready_foe: Dictionary = units[i]
		if str(ready_foe["side"]) == "player" or not bool(ready_foe["alive"]):
			continue
		if float(ready_foe["atb"]) >= 100.0 and not bool(ready_foe.get("turn_open", false)):
			_begin_turn(ready_foe)
			_enemy_act(ready_foe)
			_end_turn(ready_foe)
			_finish()
			if outcome != "" or player_ready():
				return
	for i in units.size():
		var unit: Dictionary = units[i]
		if not bool(unit["alive"]):
			continue
		if float(unit["atb"]) >= 100.0:
			continue
		var rate := M7Formulas.atb_rate(unit["stats"], float(unit.get("mastery", 0.0)), float(unit.get("atb_mod", 0.0)), rules, bool(unit.get("wait_boost", false))) * (1.0 + float(unit.get("method_bonus", {}).get("atb", 0.0))) * delta * 0.35
		unit["atb"] = float(unit["atb"]) + rate
		if float(unit["atb"]) >= 100.0:
			if str(unit["side"]) == "player":
				_begin_turn(unit)
				return
			_begin_turn(unit)
			_enemy_act(unit)
			_end_turn(unit)
			_finish()
			if outcome != "":
				return
	_finish()


func player_ready() -> bool:
	return outcome == "" and not units.is_empty() and bool(units[0]["alive"]) and float(units[0]["atb"]) >= 100.0 and bool(units[0].get("turn_open", false)) and not acted


func force_player_ready() -> void:
	if units.is_empty():
		return
	if float(units[0]["atb"]) < 100.0:
		units[0]["atb"] = 100.0
		_begin_turn(units[0])
	elif not bool(units[0].get("turn_open", false)):
		_begin_turn(units[0])


func player_strike(_balance: Dictionary) -> void:
	if not player_ready():
		return
	var target := _living_enemy()
	if target.is_empty():
		return
	basic_attack(Vector2i(int(target["x"]), int(target["y"])))


func set_power(_power: String) -> void:
	pass


func open_menu(which: String) -> void:
	if not player_ready() or acted:
		return
	if which == "wait":
		wait_turn()
		return
	menu = which
	submenu = _entries(which)
	pending_skill = {}


func close_menu() -> bool:
	if menu == "":
		return false
	menu = ""
	submenu = []
	pending_skill = {}
	return true


func choose_entry(index: int) -> void:
	if index < 0 or index >= submenu.size():
		return
	var entry: Dictionary = submenu[index]
	if not bool(entry.get("ok", false)):
		toast = str(entry.get("reason", ""))
		return
	pending_skill = entry
	if str(entry.get("target", "enemy")) == "self" or int(entry.get("range", 0)) <= 0:
		_cast_pending(_player_cell())
		return
	toast = "CHOOSE A TARGET"


func swap_weapon(weapon: String) -> bool:
	if not player_ready() or acted:
		return false
	var unit: Dictionary = units[0]
	if unit["weapons"].find(weapon) < 0:
		return false
	unit["weapon"] = weapon
	unit["method"] = "method_twin_fang" if weapon == "dagger" else ("method_long_spear" if weapon == "spear" else "method_basic_sword")
	acted = true
	close_menu()
	_end_turn(unit)
	return true


func wait_turn() -> void:
	if not player_ready() or acted:
		return
	var unit: Dictionary = units[0]
	unit["wait_boost"] = true
	unit["waited"] = true
	acted = true
	close_menu()
	_end_turn(unit)
	_finish()


func move_to(cell: Vector2i) -> bool:
	if not player_ready() or moved or acted:
		return false
	var reach := reachable(units[0])
	if not _has_cell(reach, cell):
		return false
	_step_unit(units[0], cell)
	moved = true
	return true


func basic_attack(cell: Vector2i) -> bool:
	if not player_ready() or acted:
		return false
	var target := _unit_at(cell)
	if target.is_empty() or str(target["side"]) == "player":
		toast = "OUT OF RANGE"
		return false
	var reach := _attack_range(units[0])
	if M7Facing.steps(_player_cell(), cell) > reach:
		toast = "OUT OF RANGE"
		return false
	_strike(units[0], target, {"kind": "basic", "skill_mult": 1.0, "skill_bonus": 0, "rune": false})
	acted = true
	close_menu()
	_end_turn(units[0])
	_finish()
	return true


func click_tile(cell: Vector2i) -> void:
	if not player_ready():
		return
	if not pending_skill.is_empty():
		_cast_pending(cell)
		return
	var target := _unit_at(cell)
	if not target.is_empty() and str(target["side"]) != "player":
		basic_attack(cell)
		return
	if not moved:
		move_to(cell)


func hover_at(cell: Vector2i) -> void:
	hover_cell = cell
	hover_text = ""
	if units.is_empty():
		return
	var target := _unit_at(cell)
	if target.is_empty() or str(target["side"]) == "player":
		if not moved and _has_cell(reachable(units[0]), cell):
			var after := _preview_arc_after_move(cell)
			if after != "":
				hover_text = after
		return
	var from := _player_cell()
	var arc := M7Facing.arc(from, cell, str(target["facing"]))
	var preview := M7Formulas.preview_basic(units[0], target, rules, arc)
	hover_text = "%s HIT %d CRIT %d DMG %d-%d" % [arc.to_upper(), int(round(float(preview["hit"]) * 100.0)), int(round(float(preview["crit"]) * 100.0)), int(preview["low"]), int(preview["high"])]


func reachable(unit: Dictionary) -> Array:
	var start := Vector2i(int(unit["x"]), int(unit["y"]))
	var limit := M7Formulas.move_tiles(unit["cores"], rules)
	var seen := { _key(start): 0 }
	var queue: Array = [start]
	var head := 0
	var out: Array = []
	while head < queue.size():
		var current: Vector2i = queue[head]
		head += 1
		var dist := int(seen[_key(current)])
		if dist >= limit:
			continue
		for step in STEP:
			var nxt: Vector2i = current + step
			if seen.has(_key(nxt)):
				continue
			if not _can_stand(nxt, unit):
				continue
			seen[_key(nxt)] = dist + 1
			queue.append(nxt)
			out.append(nxt)
	return out


func attack_tiles(unit: Dictionary) -> Array:
	var out: Array = []
	var reach := _attack_range(unit)
	var origin := Vector2i(int(unit["x"]), int(unit["y"]))
	for other in units:
		if str(other["side"]) == str(unit["side"]) or not bool(other["alive"]):
			continue
		var cell := Vector2i(int(other["x"]), int(other["y"]))
		if M7Facing.steps(origin, cell) <= reach:
			out.append(cell)
	return out


func menu_options() -> Array:
	return ["attack", "defence", "runes", "wait"]


func _boot(player: Dictionary, _balance: Dictionary) -> void:
	rules = M7Data.rules()
	rng.randomize()
	var pc: Dictionary = M7Loadout.ensure(player.duplicate(true))
	M7Mastery.ensure(pc)
	units = [_make_player(pc)]
	outcome = ""
	log_line = ""
	menu = ""
	submenu = []
	moved = false
	acted = false
	pending_skill = {}
	channel = {}
	toast = ""
	events = []
	force_hit = false
	force_crit = false


func _life_method_bonus(pc: Dictionary) -> Dictionary:
	var bonus: Dictionary = M7Methods.bonuses(pc)
	var life := ImmersionRules.bonuses(pc)
	bonus["atk"] = float(bonus.get("atk", 0.0)) + float(life.get("atk", 0.0))
	bonus["def"] = float(bonus.get("def", 0.0)) + float(life.get("def", 0.0))
	bonus["rune"] = float(bonus.get("rune", 0.0)) + float(life.get("rune", 0.0))
	return bonus


func _make_player(pc: Dictionary) -> Dictionary:
	var cores: Dictionary = pc.get("cores", M7Cores.fresh(4))
	var passives := M7Cores.passives(cores)
	var mastery := float(pc.get("mastery", 0.0))
	var life := ImmersionRules.bonuses(pc)
	var max_hp := M7Formulas.hp_max(pc["stats"], cores, rules, passives, mastery) + int(life.get("rest_hp", 0))
	var max_mana := M7Formulas.mana_max(pc["stats"], cores, rules, mastery)
	return {
		"side": "player",
		"name": "YOU",
		"stats": pc["stats"].duplicate(),
		"cores": cores.duplicate(true),
		"mastery": mastery,
		"knowledge": int(pc.get("knowledge", 3)),
		"hp": int(pc.get("hp", max_hp)),
		"max_hp": max_hp,
		"mana": int(pc.get("mana_reserve", max_mana)),
		"mana_max": max_mana,
		"atb": 0.0,
		"alive": true,
		"x": 4,
		"y": 4,
		"facing": "se",
		"weapon": str(pc.get("equipped_weapon", "sword")),
		"weapons": pc.get("weapons", ["sword"]).duplicate(),
		"method": M7Methods.main_id(pc),
		"known_methods": M7Methods.known(pc).duplicate(),
		"main_method_id": M7Methods.main_id(pc),
		"method_bonus": _life_method_bonus(pc),
		"retaliation": 0,
		"retaliation_5_locked": false,
		"attacked_turn": false,
		"arts": pc.get("m7_arts", []).duplicate(),
		"runes": pc.get("runes", []).duplicate(),
		"combinations": pc.get("combinations", []).duplicate(),
		"talismans": pc.get("talismans", []).duplicate(true),
		"armour": str(pc.get("armour", "medium_light")),
		"shield": str(pc.get("shield", "none")),
		"cooldowns": {},
		"guard": {},
		"ward": 0,
		"wait_boost": false,
		"waited": false,
		"passives": passives,
		"guard_bonus": int(M7Data.equipment()["shields"].get(str(pc.get("shield", "none")), {}).get("guard_bonus", 0)),
		"atb_mod": float(M7Data.equipment()["armour"].get(str(pc.get("armour", "medium_light")), {}).get("atb", 0.0)) + float(M7Data.equipment()["shields"].get(str(pc.get("shield", "none")), {}).get("atb", 0.0)),
		"void": {"active": false, "used": false, "turns_left": 0},
		"hit_since": false,
		"next_skill": 1.0,
		"turn_open": false,
		"ai": "player",
	}


func _spawn_wolf(at: Vector2i) -> void:
	_spawn_guard(at)
	var wolf: Dictionary = units[units.size() - 1]
	wolf["name"] = "Timber Wolf"
	wolf["unit_id"] = "mob_timber_wolf"
	wolf["stats"] = {"str": 5, "con": 4, "dex": 6, "int": 2, "luk": 3}
	wolf["weapon"] = "none"
	wolf["shield"] = "none"
	var cores: Dictionary = wolf["cores"]
	var passives := M7Cores.passives(cores)
	wolf["mastery"] = 0.0
	var wolf_doc = JSON.parse_string(FileAccess.get_file_as_string("res://data/units/mobs/mob_timber_wolf.json"))
	if typeof(wolf_doc) == TYPE_DICTIONARY:
		wolf["mastery"] = float(wolf_doc.get("mastery", 0.0))
	wolf["max_hp"] = M7Formulas.hp_max(wolf["stats"], cores, rules, passives, float(wolf["mastery"]))
	wolf["hp"] = int(wolf["max_hp"])
	wolf["mana_max"] = M7Formulas.mana_max(wolf["stats"], cores, rules, float(wolf["mastery"]))
	wolf["mana"] = int(wolf["mana_max"])


func _spawn_guard(at: Vector2i) -> void:
	var kit: Dictionary = M7Data.loadout().get("guard", {})
	var cores := M7Cores.fresh(int(kit.get("cores", {}).get("lower", 3)))
	var stats: Dictionary = kit.get("stats", {"str": 6, "con": 6, "dex": 5, "int": 3, "luk": 3})
	var passives := M7Cores.passives(cores)
	var max_hp := M7Formulas.hp_max(stats, cores, rules, passives)
	var max_mana := M7Formulas.mana_max(stats, cores, rules)
	units.append({
		"side": "enemy",
		"name": str(kit.get("name", "Armoured Guard")),
		"stats": stats.duplicate(),
		"cores": cores,
		"knowledge": 0,
		"mastery": 0.0,
		"hp": max_hp,
		"max_hp": max_hp,
		"mana": max_mana,
		"mana_max": max_mana,
		"atb": 0.0,
		"alive": true,
		"x": at.x,
		"y": at.y,
		"facing": "sw",
		"weapon": "sword",
		"weapons": ["sword"],
		"method": str(kit.get("method", "method_shield_wall")),
		"arts": kit.get("weapon_arts", []).duplicate(),
		"runes": [],
		"combinations": [],
		"talismans": [],
		"armour": str(kit.get("armour", "medium")),
		"shield": str(kit.get("shield", "shield")),
		"cooldowns": {},
		"guard": {},
		"ward": 0,
		"wait_boost": false,
		"waited": false,
		"passives": passives,
		"guard_bonus": int(M7Data.equipment()["shields"]["shield"]["guard_bonus"]),
		"atb_mod": float(M7Data.equipment()["armour"]["medium"]["atb"]),
		"void": {"active": false, "used": false, "turns_left": 0},
		"hit_since": false,
		"next_skill": 1.0,
		"turn_open": false,
		"ai": "guard",
		"retaliation": 0,
		"retaliation_5_locked": false,
		"attacked_turn": false,
		"method_bonus": {},
	})


func _spawn_dummy(spots: Array) -> void:
	var at := Vector2i(20, 16)
	if not spots.is_empty():
		at = Vector2i(int(spots[0].get("x", 20)), int(spots[0].get("y", 16)))
	_spawn_guard(at)
	units[units.size() - 1]["name"] = "Armoured Guard"
	units[units.size() - 1]["ai"] = "guard"


func place_player(cell: Vector2i) -> void:
	if units.is_empty():
		return
	units[0]["x"] = cell.x
	units[0]["y"] = cell.y
	_separate()
	_face_start()


func _separate() -> void:
	if units.is_empty():
		return
	var taken := {}
	taken[_key(Vector2i(int(units[0]["x"]), int(units[0]["y"])))] = true
	for i in range(1, units.size()):
		var cell := Vector2i(int(units[i]["x"]), int(units[i]["y"]))
		if taken.has(_key(cell)) or not _tile_ok(cell):
			cell = _nearest_open(cell, taken)
			units[i]["x"] = cell.x
			units[i]["y"] = cell.y
		taken[_key(cell)] = true


func _nearest_open(from: Vector2i, taken: Dictionary) -> Vector2i:
	var queue: Array = [from]
	var seen := {_key(from): true}
	var head := 0
	while head < queue.size():
		var current: Vector2i = queue[head]
		head += 1
		if not taken.has(_key(current)) and _tile_ok(current):
			return current
		for step in STEP:
			var nxt: Vector2i = current + step
			if seen.has(_key(nxt)):
				continue
			seen[_key(nxt)] = true
			queue.append(nxt)
	return from + Vector2i(1, 0)


func _face_start() -> void:
	for unit in units:
		var best := {}
		var best_steps := 999
		var best_index := 999
		for i in units.size():
			var other: Dictionary = units[i]
			if str(other["side"]) == str(unit["side"]) or not bool(other["alive"]):
				continue
			var dist := M7Facing.steps(Vector2i(int(unit["x"]), int(unit["y"])), Vector2i(int(other["x"]), int(other["y"])))
			if dist < best_steps or (dist == best_steps and i < best_index):
				best = other
				best_steps = dist
				best_index = i
		if best.is_empty():
			unit["facing"] = "se"
		else:
			unit["facing"] = M7Facing.toward(Vector2i(int(unit["x"]), int(unit["y"])), Vector2i(int(best["x"]), int(best["y"])))


func _begin_turn(unit: Dictionary) -> void:
	unit["turn_open"] = true
	unit["wait_boost"] = false
	unit["guard"] = {}
	unit["attacked_turn"] = false
	_tick_cooldowns(unit)
	var bonus := M7Cores.regen_bonus(unit["cores"], rules)
	var regen := M7Formulas.mana_regen(int(unit["mana_max"]), rules, bonus, bool(unit.get("waited", false)), int(unit["stats"].get("int", 5)))
	unit["mana"] = mini(int(unit["mana_max"]), int(unit["mana"]) + regen)
	unit["waited"] = false
	if str(unit["side"]) == "player":
		moved = false
		acted = false
		menu = ""
		submenu = []
		pending_skill = {}
	if bool(unit["void"]["active"]):
		var heal := M7Formulas.mana_regen(int(unit["max_hp"]), rules, 0.0, false)
		unit["hp"] = mini(int(unit["max_hp"]), int(unit["hp"]) + heal)
		unit["void"]["turns_left"] = int(unit["void"]["turns_left"]) - 1
		if int(unit["void"]["turns_left"]) <= 0:
			unit["void"]["active"] = false


func _end_turn(unit: Dictionary) -> void:
	var method: Dictionary = M7Data.method(str(unit.get("method", "")))
	var after := minf(float(method.get("atb_after", 0.0)), float(rules.get("atb", {}).get("after_cap", 0.15)))
	unit["atb"] = maxf(0.0, 100.0 * after) if after > 0.0 else 0.0
	unit["turn_open"] = false
	unit["hit_since"] = false
	_decay_retaliation(unit)


func _tick_cooldowns(unit: Dictionary) -> void:
	var next := {}
	var cut := 1 if bool(unit.get("passives", {}).get("still_mind", false)) else 0
	for key in unit["cooldowns"].keys():
		var left := int(unit["cooldowns"][key]) - 1
		if cut > 0 and left >= 2:
			left -= cut
		if left > 0:
			next[key] = left
	unit["cooldowns"] = next


func _enemy_act(unit: Dictionary) -> void:
	var player: Dictionary = units[0]
	if not bool(player["alive"]):
		return
	_guard_move(unit, player)
	var hp_frac := float(unit["hp"]) / float(maxi(1, int(unit["max_hp"])))
	if hp_frac < float(rules["guard_parry_hp_frac"]) and _can_use(unit, "wa_iron_parry"):
		_use_art(unit, player, "wa_iron_parry")
		return
	var dist := M7Facing.steps(Vector2i(int(unit["x"]), int(unit["y"])), Vector2i(int(player["x"]), int(player["y"])))
	if dist <= _attack_range(unit) and _can_use(unit, "wa_cross_cut"):
		_use_art(unit, player, "wa_cross_cut")
		return
	if dist <= _attack_range(unit):
		_strike(unit, player, {"kind": "basic", "skill_mult": 1.0, "skill_bonus": 0, "rune": false})
		return
	if not _any_action(unit):
		unit["wait_boost"] = true
		unit["waited"] = true


func _guard_move(unit: Dictionary, player: Dictionary) -> void:
	var options := reachable(unit)
	options.append(Vector2i(int(unit["x"]), int(unit["y"])))
	var best := Vector2i(int(unit["x"]), int(unit["y"]))
	var best_score := -1.0
	var current_score := _tile_score(unit, player, best)
	for cell in options:
		if not _can_attack_from(unit, player, cell) and cell != Vector2i(int(unit["x"]), int(unit["y"])):
			continue
		var score := _tile_score(unit, player, cell)
		if score > best_score + 0.001:
			best_score = score
			best = cell
		elif is_equal_approx(score, best_score):
			if M7Facing.steps(cell, Vector2i(int(unit["x"]), int(unit["y"]))) < M7Facing.steps(best, Vector2i(int(unit["x"]), int(unit["y"]))):
				best = cell
	var gain_needed := float(rules["ai_flank_gain"])
	if best != Vector2i(int(unit["x"]), int(unit["y"])):
		if current_score <= 0.0 or best_score >= current_score * (1.0 + gain_needed) or not _can_attack_from(unit, player, Vector2i(int(unit["x"]), int(unit["y"]))):
			_step_unit(unit, best)
			return
	if not _can_attack_from(unit, player, Vector2i(int(unit["x"]), int(unit["y"]))):
		_step_toward_flank(unit, player)


func _tile_score(unit: Dictionary, player: Dictionary, cell: Vector2i) -> float:
	if not _can_attack_from(unit, player, cell):
		return 0.0
	var arc := M7Facing.arc(cell, Vector2i(int(player["x"]), int(player["y"])), str(player["facing"]))
	var preview := M7Formulas.preview_basic(unit, player, rules, arc)
	var avg := (float(preview["low"]) + float(preview["high"])) * 0.5
	return avg * float(preview["hit"])


func _can_attack_from(unit: Dictionary, player: Dictionary, cell: Vector2i) -> bool:
	return M7Facing.steps(cell, Vector2i(int(player["x"]), int(player["y"]))) <= _attack_range(unit)


func _step_toward_flank(unit: Dictionary, player: Dictionary) -> void:
	var options := reachable(unit)
	var best := Vector2i(int(unit["x"]), int(unit["y"]))
	var best_rank := 9
	var best_dist := 999
	for cell in options:
		var arc := M7Facing.arc(cell, Vector2i(int(player["x"]), int(player["y"])), str(player["facing"]))
		var rank := 2
		if arc == "back":
			rank = 0
		elif arc == "side":
			rank = 1
		var dist := M7Facing.steps(cell, Vector2i(int(player["x"]), int(player["y"])))
		if rank < best_rank or (rank == best_rank and dist < best_dist):
			best_rank = rank
			best_dist = dist
			best = cell
	if best != Vector2i(int(unit["x"]), int(unit["y"])):
		_step_unit(unit, best)


func _any_action(unit: Dictionary) -> bool:
	return int(unit["mana"]) > 0 or true


func _can_use(unit: Dictionary, art_id: String) -> bool:
	if unit["arts"].find(art_id) < 0:
		return false
	var art := M7Data.art(art_id)
	if art.is_empty():
		return false
	if int(unit["cooldowns"].get(art_id, 0)) > 0:
		return false
	var cost := M7Formulas.skill_mana(int(art["mana"]), str(art["rarity"]), rules, float(unit.get("passives", {}).get("mana_cost", 0.0)))
	return int(unit["mana"]) >= cost


func _use_art(unit: Dictionary, target: Dictionary, art_id: String) -> void:
	var art := M7Data.art(art_id)
	var cost := M7Formulas.skill_mana(int(art["mana"]), str(art["rarity"]), rules, float(unit.get("passives", {}).get("mana_cost", 0.0)))
	unit["mana"] = int(unit["mana"]) - cost
	_set_cooldown(unit, art_id, M7Formulas.skill_cooldown(int(art["cooldown"]), str(art["rarity"]), rules))
	if bool(art.get("guard", false)):
		unit["guard"] = art.duplicate(true)
		unit["facing"] = str(unit["facing"])
		log_line = "%s %s" % [str(unit["name"]), str(art["name"])]
		return
	_strike(unit, target, {"kind": "art", "skill_mult": float(art["skill_mult"]), "skill_bonus": int(art["skill_bonus"]), "rune": false, "rarity": str(art["rarity"])})
	if int(art.get("push", 0)) > 0:
		_push(target, unit)


func _strike(attacker: Dictionary, defender: Dictionary, skill: Dictionary) -> void:
	var from := Vector2i(int(attacker["x"]), int(attacker["y"]))
	var to := Vector2i(int(defender["x"]), int(defender["y"]))
	var arc := M7Facing.arc(from, to, str(defender["facing"]))
	last_arc = arc
	var rune := bool(skill.get("rune", false))
	var method: Dictionary = M7Data.method(str(attacker.get("method", "method_basic_sword")))
	var weapon: Dictionary = M7Data.equipment()["weapons"].get(str(attacker.get("weapon", "sword")), {"mult": 1.0})
	var raw := 0.0
	var atk_mastery := float(attacker.get("mastery", 0.0))
	var def_mastery := float(defender.get("mastery", 0.0))
	if rune:
		var mdef := M7Formulas.mdef_base(defender["stats"], rules, def_mastery) + float(defender.get("method_bonus", {}).get("mdef", 0.0))
		raw = M7Formulas.raw_rune(M7Formulas.rune_base(attacker["stats"], rules, atk_mastery) + float(attacker.get("method_bonus", {}).get("rune", 0.0)), mdef, float(skill.get("combo_mult", 1.0)), rules)
	else:
		var method_mult := float(method.get("damage_mult", 1.0))
		if str(skill.get("kind", "")) != "basic":
			method_mult = 1.0
		var defence := M7Formulas.def_base(defender["stats"], rules, defender.get("passives", {}), def_mastery) + float(defender.get("method_bonus", {}).get("def", 0.0))
		var pen := M7Formulas.armour_pen(int(attacker["stats"]["str"]), rules) + float(attacker.get("method_bonus", {}).get("pen", 0.0))
		defence = M7Formulas.effective_def(defence, pen, float(method.get("ignore_armour", 0.0)), rules)
		var atk := M7Formulas.atk_base(attacker["stats"], rules, atk_mastery, str(attacker.get("weapon", "sword")), str(attacker.get("method", ""))) + float(attacker.get("method_bonus", {}).get("atk", 0.0))
		raw = M7Formulas.raw_phys(atk, defence, M7Formulas.weapon_mult(weapon, atk_mastery, rules), method_mult, rules)
	var skill_pr := float(M7Formulas.power_rating(attacker["cores"])) + float(skill.get("skill_bonus", 0))
	if bool(attacker["void"]["active"]):
		skill_pr += float(rules["void"]["pr_bonus"])
	var def_pr := float(M7Formulas.power_rating(defender["cores"])) + float(defender.get("guard_bonus", 0))
	var hit_need := M7Formulas.hit_chance(int(attacker["stats"]["dex"]), int(defender["stats"]["dex"]), rules, arc, rune) + float(attacker.get("method_bonus", {}).get("hit", 0.0))
	hit_need = clampf(hit_need, 0.0, 1.0)
	attacker["attacked_turn"] = true
	var retal_mult := _spend_retaliation(attacker)
	var hit := force_hit or rng.randf() <= hit_need
	if not hit:
		log_line = "%s MISS" % str(attacker["name"])
		last_damage = 0
		attacker["facing"] = M7Facing.toward(from, to)
		return
	var crit_need := M7Formulas.crit_chance(int(attacker["stats"]["luk"]), rules, arc, int(defender["stats"].get("luk", 0))) + float(attacker.get("method_bonus", {}).get("crit", 0.0))
	if str(attacker.get("side", "")) != "player" and float(attacker.get("mastery", 0.0)) <= 0.0:
		crit_need = minf(crit_need, float(rules.get("crit", {}).get("mob_cap", 0.05)))
	var crit := force_crit or rng.randf() <= crit_need
	var skill_mult := float(skill.get("skill_mult", 1.0)) * float(attacker.get("next_skill", 1.0))
	attacker["next_skill"] = 1.0
	var rarity := M7Formulas.rarity_mult(str(skill.get("rarity", "common")), rules)
	var block := 1.0
	last_blocked = false
	if not rune and arc == "front":
		var shield: Dictionary = M7Data.equipment()["shields"].get(str(defender.get("shield", "none")), {})
		var def_method: Dictionary = M7Data.method(str(defender.get("method", "")))
		var chance := M7Formulas.shield_block(shield, float(defender.get("mastery", 0.0)), rules) + float(def_method.get("block_bonus", 0.0))
		chance = maxf(0.0, chance - M7Formulas.guard_break(int(attacker["stats"]["str"]), rules) - float(attacker.get("method_bonus", {}).get("guard_break", 0.0)))
		if chance > 0.0 and rng.randf() <= chance:
			block = 0.5
			last_blocked = true
	var damage := M7Formulas.resolve_hit(raw, M7Formulas.passive_mult(attacker["cores"], rules), skill_mult * retal_mult, skill_pr - def_pr, arc, crit, rarity, block, rules)
	damage = M7Formulas.apply_armour(damage, defender)
	if not defender.get("guard", {}).is_empty():
		var g: Dictionary = defender["guard"]
		if g.has("guard_mult"):
			damage = maxi(1, Formulas.round_half_away(float(damage) * float(g["guard_mult"])))
		if g.has("atb_hit"):
			attacker["atb"] = maxf(0.0, float(attacker["atb"]) - 100.0 * float(g["atb_hit"]))
	if int(defender.get("ward", 0)) > 0:
		var absorbed := mini(int(defender["ward"]), damage)
		defender["ward"] = int(defender["ward"]) - absorbed
		damage -= absorbed
	if damage > 0:
		defender["hp"] = int(defender["hp"]) - damage
		_gain_retaliation(defender)
	defender["hit_since"] = true
	last_damage = damage
	attacker["facing"] = M7Facing.toward(from, to)
	log_line = "%s %d %s" % [str(attacker["name"]), damage, arc.to_upper()]
	_try_void(defender)
	if int(defender["hp"]) <= 0:
		defender["hp"] = 0
		defender["alive"] = false
	if not bool(skill.get("no_counter", false)) and float(defender.get("guard", {}).get("counter", 0.0)) > 0.0:
		if bool(defender["alive"]) and bool(attacker["alive"]) and M7Facing.steps(Vector2i(int(defender["x"]), int(defender["y"])), from) <= _attack_range(defender):
			var counter := float(defender["guard"].get("counter", 0.8))
			_strike(defender, attacker, {"kind": "art", "skill_mult": counter, "skill_bonus": 2, "rune": false, "no_counter": true})


func _try_void(unit: Dictionary) -> void:
	if bool(unit["void"]["used"]) or bool(unit["void"]["active"]):
		return
	if int(unit["hp"]) <= 0:
		return
	if float(unit["hp"]) / float(maxi(1, int(unit["max_hp"]))) < M7Formulas.void_trigger(int(unit["stats"].get("luk", 0)), rules):
		unit["void"]["active"] = true
		unit["void"]["used"] = true
		unit["void"]["turns_left"] = int(rules["void"]["turns"])


func _push(target: Dictionary, attacker: Dictionary) -> void:
	var delta := Vector2i(int(target["x"]) - int(attacker["x"]), int(target["y"]) - int(attacker["y"]))
	var step := Vector2i(sign(delta.x), 0) if absi(delta.x) >= absi(delta.y) else Vector2i(0, sign(delta.y))
	var dest := Vector2i(int(target["x"]), int(target["y"])) + step
	if _can_stand(dest, target):
		target["x"] = dest.x
		target["y"] = dest.y


func _step_unit(unit: Dictionary, dest: Vector2i) -> void:
	var path := _path(Vector2i(int(unit["x"]), int(unit["y"])), dest, unit)
	if path.is_empty():
		return
	var last := Vector2i(int(unit["x"]), int(unit["y"]))
	for cell in path:
		last = Vector2i(int(unit["x"]), int(unit["y"]))
		unit["x"] = cell.x
		unit["y"] = cell.y
	var step: Vector2i = dest - last if path.size() == 1 else path[path.size() - 1] - path[path.size() - 2]
	if path.size() == 1:
		step = dest - last
	unit["facing"] = M7Facing.from_step(step)


func _path(start: Vector2i, goal: Vector2i, unit: Dictionary) -> Array:
	if start == goal:
		return []
	var came := {}
	var queue: Array = [start]
	var head := 0
	came[_key(start)] = start
	while head < queue.size():
		var current: Vector2i = queue[head]
		head += 1
		if current == goal:
			break
		for step in STEP:
			var nxt: Vector2i = current + step
			if came.has(_key(nxt)):
				continue
			if nxt != goal and not _can_stand(nxt, unit):
				continue
			if nxt == goal and not _can_stand(nxt, unit):
				continue
			came[_key(nxt)] = current
			queue.append(nxt)
	if not came.has(_key(goal)):
		return []
	var out: Array = []
	var cursor := goal
	while cursor != start:
		out.append(cursor)
		cursor = came[_key(cursor)]
	out.reverse()
	return out


func _entries(which: String) -> Array:
	var unit: Dictionary = units[0]
	var out: Array = []
	if which == "attack" or which == "defence":
		for skill in M7Cores.known_actives(unit["cores"]):
			if str(skill.get("menu", "")) == which:
				out.append(_skill_entry(unit, skill, "core"))
		for art_id in unit["arts"]:
			var art := M7Data.art(str(art_id))
			if art.is_empty() or str(art.get("menu", "")) != which:
				continue
			if not _weapon_ok(unit, str(art.get("weapon", ""))):
				var blocked := _skill_entry(unit, art, "art")
				blocked["ok"] = false
				blocked["reason"] = "WRONG WEAPON"
				out.append(blocked)
				continue
			if not _tier_ok(unit, int(art.get("tier", 1))):
				var gated := _skill_entry(unit, art, "art")
				gated["ok"] = false
				gated["reason"] = "CORE GATE"
				out.append(gated)
				continue
			out.append(_skill_entry(unit, art, "art"))
	elif which == "runes":
		for combo_id in unit["combinations"]:
			var combo := M7Data.combination(str(combo_id))
			if combo.is_empty():
				continue
			out.append(_combo_entry(unit, combo, false))
		for row in unit.get("talismans", []):
			if int(row.get("qty", 0)) <= 0:
				continue
			var combo := M7Data.combination(str(row.get("combo_id", "")))
			if combo.is_empty():
				continue
			var entry := _combo_entry(unit, combo, true)
			entry["talisman_id"] = str(row.get("id", ""))
			entry["name"] = "TALISMAN %s" % str(combo.get("name", ""))
			out.append(entry)
	return out


func _skill_entry(unit: Dictionary, skill: Dictionary, kind: String) -> Dictionary:
	var rarity := str(skill.get("rarity", "common"))
	var cost := M7Formulas.skill_mana(int(skill.get("mana", 0)), rarity, rules, float(unit.get("passives", {}).get("mana_cost", 0.0)))
	var cool := int(unit["cooldowns"].get(str(skill.get("id", "")), 0))
	var reasons: Array = []
	if int(unit["mana"]) < cost:
		reasons.append("NOT ENOUGH MANA")
	if cool > 0:
		reasons.append("COOLDOWN %d" % cool)
	var skill_range := int(skill.get("range", 1))
	var self_target := skill_range <= 0 or bool(skill.get("guard", false)) or str(skill.get("menu", "")) == "defence"
	if not self_target and not _enemy_in_range(unit, skill_range):
		reasons.append("OUT OF RANGE")
	return {
		"id": str(skill.get("id", "")),
		"name": str(skill.get("name", "")),
		"mana": cost,
		"cooldown": cool,
		"range": skill_range,
		"effect": str(skill.get("effect_line", "")),
		"ok": reasons.is_empty(),
		"reason": " ".join(reasons),
		"kind": kind,
		"target": "self" if self_target else "enemy",
		"skill": skill,
	}


func _combo_entry(unit: Dictionary, combo: Dictionary, talisman: bool) -> Dictionary:
	var runes: Array = combo.get("runes", [])
	var rarity := str(combo.get("rarity", "common"))
	var cost := 0 if talisman else M7Formulas.combo_mana(runes, rarity, rules)
	if not talisman:
		cost = M7Formulas.skill_mana(cost, "common", rules, float(unit.get("passives", {}).get("mana_cost", 0.0)))
	var cool := 0 if talisman else int(unit["cooldowns"].get(str(combo.get("id", "")), 0))
	var reasons: Array = []
	if not talisman:
		if not _starter_combo(str(combo.get("id", ""))):
			var lock := M7Runes.locked_reason(runes, int(unit["stats"]["int"]), int(unit["knowledge"]), rules)
			if lock != "":
				reasons.append(lock)
		if int(unit["mana"]) < cost:
			reasons.append("NOT ENOUGH MANA")
		if cool > 0:
			reasons.append("COOLDOWN %d" % cool)
	var target := "self" if str(combo.get("kind", "")) == "ward" else "enemy"
	if target != "self" and not _enemy_in_range(unit, int(combo.get("range", 1))):
		reasons.append("OUT OF RANGE")
	return {
		"id": str(combo.get("id", "")),
		"name": str(combo.get("name", "")),
		"mana": cost,
		"cooldown": cool,
		"range": int(combo.get("range", 1)),
		"effect": str(combo.get("effect_line", "")),
		"ok": reasons.is_empty(),
		"reason": " ".join(reasons),
		"kind": "talisman" if talisman else "rune",
		"target": target,
		"combo": combo,
	}


func _cast_pending(cell: Vector2i) -> void:
	var entry := pending_skill
	pending_skill = {}
	var unit: Dictionary = units[0]
	var kind := str(entry.get("kind", ""))
	if kind == "core":
		_cast_core(unit, entry, cell)
	elif kind == "art":
		var target := unit if str(entry.get("target", "")) == "self" else _unit_at(cell)
		if target.is_empty():
			toast = "OUT OF RANGE"
			pending_skill = entry
			return
		if str(entry.get("target", "")) != "self" and M7Facing.steps(_player_cell(), cell) > int(entry.get("range", 1)):
			toast = "OUT OF RANGE"
			pending_skill = entry
			return
		_use_art(unit, target, str(entry["id"]))
	elif kind == "rune" or kind == "talisman":
		_cast_combo(unit, entry, cell)
		return
	else:
		return
	acted = true
	close_menu()
	_end_turn(unit)
	_finish()


func _cast_core(unit: Dictionary, entry: Dictionary, cell: Vector2i) -> void:
	var skill: Dictionary = entry.get("skill", {})
	if str(skill.get("id", "")) == "flowing_strike":
		var preview := _unit_at(cell)
		if preview.is_empty() or str(preview.get("side", "")) == "player" or M7Facing.steps(_player_cell(), cell) > int(skill.get("range", 1)):
			toast = "OUT OF RANGE"
			pending_skill = entry
			return
	_pay(unit, entry)
	if str(skill.get("id", "")) == "flowing_strike":
		var target := _unit_at(cell)
		_strike(unit, target, {"kind": "art", "skill_mult": float(skill.get("skill_mult", 1.2)), "skill_bonus": 0, "rune": false})
	elif str(skill.get("id", "")) == "rooted_guard":
		unit["guard"] = {"guard_mult": float(skill.get("guard_mult", 0.75))}
	elif str(skill.get("id", "")) == "surge":
		unit["next_skill"] = float(skill.get("next_skill", 1.15))

func _cast_combo(unit: Dictionary, entry: Dictionary, cell: Vector2i) -> void:
	var combo: Dictionary = entry.get("combo", {})
	if str(combo.get("kind", "")) != "ward" and str(combo.get("shape", "single")) == "single":
		var aim := _unit_at(cell)
		if aim.is_empty() or str(aim.get("side", "")) == "player" or M7Facing.steps(_player_cell(), cell) > int(combo.get("range", 1)):
			toast = "OUT OF RANGE"
			pending_skill = entry
			return
	if str(entry.get("kind", "")) == "talisman":
		_spend_talisman(unit, str(entry.get("talisman_id", "")))
	else:
		_pay(unit, entry)
		_set_cooldown(unit, str(combo.get("id", "")), M7Formulas.combo_cooldown(combo.get("runes", []), str(combo.get("rarity", "common")), rules))
	var kind := str(combo.get("kind", "damage"))
	if kind == "ward" or kind == "hybrid":
		unit["ward"] = int(unit.get("ward", 0)) + int(combo.get("ward", 0))
	if kind == "damage" or kind == "hybrid":
		var targets := _rune_targets(unit, combo, cell)
		if targets.is_empty() and str(combo.get("shape", "single")) == "single":
			toast = "OUT OF RANGE"
			pending_skill = entry
			return
		var combo_mult := M7Formulas.combo_mult(combo.get("runes", []), rules) * float(combo.get("skill_mult", 1.0))
		for target in targets:
			_strike(unit, target, {"kind": "rune", "skill_mult": 1.0, "skill_bonus": 0, "rune": true, "combo_mult": combo_mult, "rarity": str(combo.get("rarity", "common"))})
	acted = true
	close_menu()
	_end_turn(unit)
	_finish()


func _rune_targets(unit: Dictionary, combo: Dictionary, cell: Vector2i) -> Array:
	var out: Array = []
	var shape := str(combo.get("shape", "single"))
	if shape == "self":
		return out
	if shape == "cone" or shape == "burst":
		var origin := _player_cell()
		for other in units:
			if str(other["side"]) == "player" or not bool(other["alive"]):
				continue
			if M7Facing.steps(origin, Vector2i(int(other["x"]), int(other["y"]))) <= int(combo.get("range", 2)):
				out.append(other)
		return out
	var target := _unit_at(cell)
	if target.is_empty() or str(target.get("side", "")) == "player":
		return out
	if M7Facing.steps(_player_cell(), cell) > int(combo.get("range", 1)):
		return out
	out.append(target)
	return out


func _pay(unit: Dictionary, entry: Dictionary) -> void:
	unit["mana"] = maxi(0, int(unit["mana"]) - int(entry.get("mana", 0)))
	var skill_id := str(entry.get("id", ""))
	if skill_id != "":
		var skill: Dictionary = entry.get("skill", entry.get("combo", {}))
		_set_cooldown(unit, skill_id, M7Formulas.skill_cooldown(int(skill.get("cooldown", 0)), str(skill.get("rarity", "common")), rules))


func _spend_talisman(unit: Dictionary, talisman_id: String) -> void:
	for row in unit.get("talismans", []):
		if str(row.get("id", "")) == talisman_id:
			row["qty"] = int(row.get("qty", 1)) - 1


func _set_cooldown(unit: Dictionary, skill_id: String, turns: int) -> void:
	if skill_id == "" or turns <= 0:
		return
	# Spec: used on turn N with cooldown C is ready on turn N+C+1.
	unit["cooldowns"][skill_id] = turns + 1


func _enemy_in_range(unit: Dictionary, reach: int) -> bool:
	var origin := Vector2i(int(unit["x"]), int(unit["y"]))
	for other in units:
		if str(other["side"]) == str(unit["side"]) or not bool(other["alive"]):
			continue
		if M7Facing.steps(origin, Vector2i(int(other["x"]), int(other["y"]))) <= reach:
			return true
	return false


func _starter_combo(combo_id: String) -> bool:
	var starter: Array = M7Data.loadout().get("player", {}).get("combinations", [])
	return starter.find(combo_id) >= 0


func _weapon_ok(unit: Dictionary, need: String) -> bool:
	var weapon := str(unit.get("weapon", "sword"))
	if need == "sword":
		return weapon == "sword"
	if need == "sword_shield":
		return weapon == "sword" and str(unit.get("shield", "none")) != "none"
	return weapon == need


func _tier_ok(unit: Dictionary, tier: int) -> bool:
	for row in M7Data.arts().get("tier_gates", []):
		if int(row["tier"]) != tier:
			continue
		return int(unit["cores"].get("lower", 0)) >= int(row["lower"]) and int(unit["cores"].get("middle", 0)) >= int(row["middle"]) and int(unit["cores"].get("upper", 0)) >= int(row["upper"])
	return false


func _attack_range(unit: Dictionary) -> int:
	var method: Dictionary = M7Data.method(str(unit.get("method", "")))
	var reach := int(method.get("range", rules["melee_range"]))
	if M7Formulas.aura_rank(unit["cores"]) >= int(rules["aura_reach_rank"]):
		reach += 1
	return reach


func _resolve_channel() -> void:
	pass


func _finish() -> void:
	if units.is_empty():
		return
	if int(units[0]["hp"]) <= 0:
		units[0]["alive"] = false
		units[0]["hp"] = 0
		outcome = "defeat"
		return
	for unit in units:
		if str(unit["side"]) != "player" and bool(unit["alive"]):
			return
	outcome = "victory"


func _living_enemy() -> Dictionary:
	for unit in units:
		if str(unit["side"]) != "player" and bool(unit["alive"]):
			return unit
	return {}


func _unit_at(cell: Vector2i) -> Dictionary:
	for unit in units:
		if bool(unit["alive"]) and int(unit["x"]) == cell.x and int(unit["y"]) == cell.y:
			return unit
	return {}


func _player_cell() -> Vector2i:
	return Vector2i(int(units[0]["x"]), int(units[0]["y"]))


func _can_stand(cell: Vector2i, unit: Dictionary) -> bool:
	if not _tile_ok(cell):
		return false
	for other in units:
		if other == unit or not bool(other["alive"]):
			continue
		if int(other["x"]) == cell.x and int(other["y"]) == cell.y:
			return false
	return true


func _tile_ok(cell: Vector2i) -> bool:
	if cell.x < 0 or cell.y < 0 or cell.x >= width or cell.y >= height:
		return false
	if walkable.is_valid():
		return bool(walkable.call(cell))
	return true


func _has_cell(cells: Array, cell: Vector2i) -> bool:
	for entry in cells:
		if entry == cell:
			return true
	return false


func _key(cell: Vector2i) -> String:
	return "%d:%d" % [cell.x, cell.y]


func _preview_arc_after_move(cell: Vector2i) -> String:
	var enemy := _living_enemy()
	if enemy.is_empty():
		return ""
	var arc := M7Facing.arc(cell, Vector2i(int(enemy["x"]), int(enemy["y"])), str(enemy["facing"]))
	return "MOVE %s" % arc.to_upper()


func _gain_retaliation(unit: Dictionary) -> void:
	var cap := M7Formulas.retaliation_cap(bool(unit.get("retaliation_5_locked", false)))
	var before := int(unit.get("retaliation", 0))
	unit["retaliation"] = mini(cap, before + 1)
	var now := int(unit["retaliation"])
	if now == before:
		return
	if now == 4:
		_note_retal("%s RETAL 4/5 (+50%% READY)" % str(unit["name"]))
	elif now == 5:
		_note_retal("%s RETAL 5/5 (+200%% READY)" % str(unit["name"]))


func _spend_retaliation(unit: Dictionary) -> float:
	var points := int(unit.get("retaliation", 0))
	var mult := M7Formulas.retaliation_mult(points)
	if points < 4:
		return 1.0
	unit["retaliation"] = 0
	unit["retaliation_5_locked"] = false
	if points >= 5:
		_note_retal("%s RETAL +200%%" % str(unit["name"]))
	else:
		_note_retal("%s RETAL +50%%" % str(unit["name"]))
	return mult


func _decay_retaliation(unit: Dictionary) -> void:
	if int(unit.get("retaliation", 0)) != 5 or bool(unit.get("attacked_turn", false)):
		return
	unit["retaliation"] = 4
	unit["retaliation_5_locked"] = true
	_note_retal("%s RETAL DECAY 5->4 (MAX LOCKED)" % str(unit["name"]))


func _note_retal(text: String) -> void:
	events.append(text)
	log_line = text


func sync_player(pc: Dictionary) -> void:
	if units.is_empty():
		return
	pc["hp"] = maxi(1, int(units[0]["hp"])) if outcome != "defeat" else 1
	pc["mana_reserve"] = int(units[0]["mana"])
	pc["cores"] = units[0]["cores"]
	pc["knowledge"] = int(units[0]["knowledge"])
	pc["mastery"] = float(units[0].get("mastery", pc.get("mastery", 0.0)))
	pc["talismans"] = units[0]["talismans"]
	if bool(units[0]["void"]["used"]):
		pc["void"]["seen"] = true
