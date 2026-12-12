class_name CombatFlow
extends Node

## In-place ATB on the current zone. The room keeps its tiles; this node runs the turn loop.

var active := false
var battle: Dictionary = {}
var encounter_id := ""
var _player_id := ""
var _wait := 0.0


func start(encounter: Dictionary, origin: Vector2i, zone_map: ZoneMap) -> void:
	if active:
		return
	var units: Array = []
	var player := _player_unit(origin)
	_player_id = str(player["id"])
	units.append(player)
	for entry in encounter.get("units", []):
		var row: Dictionary = entry
		var record: Dictionary = DataIndex.unit(str(row["unit_id"]))
		var cell := Vector2i(int(row["x"]), int(row["y"]))
		if cell == origin:
			cell += Vector2i(1, 0)
		var foe := AtbCombat.make_unit(record, cell, "foe", Balance.data)
		foe["intent"] = str(foe["power"])
		units.append(foe)
	var gap = null
	if str(zone_map.density) != "D0":
		gap = Resistance.gap(zone_map.density, Game.resistance_points(), Balance.data)
	battle = AtbCombat.new_battle(units, _cover(zone_map), gap)
	encounter_id = str(encounter["id"])
	active = true
	Game.in_combat = true
	AtbCombat.open_turn(battle, _player_id, Balance.data)
	_sync()


func stop(result: String) -> void:
	active = false
	Game.in_combat = false
	Game.combat_plate = {}
	battle = {}
	if result == "victory":
		Game.cleared[encounter_id] = true
	SignalBus.combat_ended.emit(result)


func command(action: String) -> void:
	if not active or str(battle.get("phase", "")) != "fight":
		return
	if not bool(battle.get("turn_open", false)):
		return
	if AtbCombat.wants_berserk(AtbCombat.find(battle, _player_id)):
		return
	match action:
		"attack":
			var foe := _foe()
			if foe.is_empty():
				return
			var hit: Dictionary = AtbCombat.try_attack(battle, _player_id, str(foe["id"]), Balance.data)
			if bool(hit.get("ok", false)):
				_float(hit)
			else:
				Game.show_banner("Out of range")
		"power":
			var order: Array = Balance.data["combat"]["rps_order"]
			var unit := AtbCombat.find(battle, _player_id)
			var index := order.find(str(unit["power"]))
			var nxt := str(order[(index + 1) % order.size()])
			var swapped: Dictionary = AtbCombat.swap_power(battle, _player_id, nxt, Balance.data)
			if bool(swapped.get("delayed", false)):
				Game.show_banner("Power delay")
			elif not bool(swapped.get("ok", false)):
				Game.show_banner("Powers stay off")
		"stance":
			_cycle_stance()
		"guard":
			var unit := AtbCombat.find(battle, _player_id)
			if str(unit["path"]) == "mage":
				AtbCombat.ward(battle, _player_id, Balance.data)
			else:
				AtbCombat.guard(battle, _player_id, Balance.data)
		"item":
			if Game.use_quick():
				var unit := AtbCombat.find(battle, _player_id)
				unit["hp"] = Game.hp
				unit["strain"] = Game.strain
			AtbCombat._finish_turn(battle, AtbCombat.find(battle, _player_id), Balance.data)
		"retreat":
			if bool(DataIndex.encounter(encounter_id).get("retreat", true)):
				stop("retreat")
				Game.show_banner(str(DataIndex.ui["world"]["retreat"]))
				return
	_after_action()


func click(cell: Vector2i) -> void:
	if not active or not bool(battle.get("turn_open", false)):
		return
	var unit := AtbCombat.find(battle, _player_id)
	if AtbCombat.wants_berserk(unit):
		return
	for entry in battle["units"]:
		var other: Dictionary = entry
		if str(other["side"]) == "foe" and bool(other["alive"]) and other["cell"] == cell:
			var hit: Dictionary = AtbCombat.try_attack(battle, _player_id, str(other["id"]), Balance.data)
			if bool(hit.get("ok", false)):
				_float(hit)
			else:
				Game.show_banner("Out of range")
			_after_action()
			return
	var moved: Dictionary = AtbCombat.try_move(battle, _player_id, cell, Balance.data)
	if not bool(moved.get("ok", false)):
		Game.show_banner("Too far")
	_after_action()


func advance(delta: float) -> bool:
	if not active:
		return false
	if str(battle.get("phase", "")) != "fight":
		return false
	if bool(battle.get("turn_open", false)):
		var actor := AtbCombat.find(battle, str(battle["active_id"]))
		if not actor.is_empty() and str(actor["side"]) == "foe":
			_wait += delta
			if _wait < 0.35:
				return true
			_wait = 0.0
			AtbCombat.ai_act(battle, str(actor["id"]), Balance.data)
			_after_action()
			return true
		if not actor.is_empty() and AtbCombat.wants_berserk(actor):
			AtbCombat.ai_act(battle, str(actor["id"]), Balance.data)
			_after_action()
		return true
	AtbCombat.pulse(battle, delta, Balance.data)
	if bool(battle.get("turn_open", false)):
		var actor := AtbCombat.find(battle, str(battle["active_id"]))
		if not actor.is_empty() and str(actor["side"]) == "foe":
			_wait = 0.0
		elif not actor.is_empty() and AtbCombat.wants_berserk(actor):
			AtbCombat.ai_act(battle, str(actor["id"]), Balance.data)
			_after_action()
	return true


func tokens() -> Array:
	var out: Array = []
	if not active:
		return out
	for entry in battle.get("units", []):
		var unit: Dictionary = entry
		out.append({
			"id": str(unit["id"]),
			"cell": unit["cell"],
			"side": str(unit["side"]),
			"power": str(unit["power"]),
			"windup": int(unit["windup"]),
			"alive": bool(unit["alive"]),
			"name": str(unit["name"]),
		})
	return out


func focus_cell() -> Vector2i:
	if not active:
		return Vector2i.ZERO
	var actor := AtbCombat.find(battle, str(battle.get("active_id", "")))
	if actor.is_empty():
		actor = AtbCombat.find(battle, _player_id)
	if actor.is_empty():
		return Vector2i.ZERO
	return actor["cell"]


func pose_windup() -> void:
	if not active:
		return
	for entry in battle["units"]:
		var unit: Dictionary = entry
		if str(unit["path"]) == "mage" and bool(unit["alive"]):
			unit["windup"] = maxi(1, int(unit["circle"]))
			unit["casting"] = true
			return


func _after_action() -> void:
	_sync()
	var phase := AtbCombat.outcome(battle)
	if phase == "victory":
		var rewards: Dictionary = DataIndex.encounter(encounter_id).get("rewards", {})
		Game.gold += int(rewards.get("gold", 0))
		for entry in rewards.get("items", []):
			var row: Dictionary = entry
			Game.give_item(str(row["id"]), int(row.get("qty", 1)))
		if encounter_id == "enc_verdant_alpha":
			Game.flags["verdant_alpha_cleared"] = true
		stop("victory")
		Game.show_banner(str(DataIndex.ui["world"]["victory"]))
	elif phase == "defeat":
		Game.hp = maxi(1, Game.hp)
		stop("defeat")
		Game.show_banner(str(DataIndex.ui["world"]["defeat"]))


func _sync() -> void:
	if battle.is_empty():
		Game.combat_plate = {}
		return
	var unit := AtbCombat.find(battle, _player_id)
	if unit.is_empty():
		return
	Game.hp = int(unit["hp"])
	Game.strain = int(unit["strain"])
	Game.rot_stacks = int(unit["rot_stacks"])
	Game.shattered = bool(unit["shattered"]) or bool(unit["void"]["shattered"])
	Game.void_active = bool(unit["void"]["active"])
	Game.active_power = str(unit["power"])
	Game.stance = int(unit["stance"])
	Game.combat_plate = AtbCombat.plate(battle, _player_id)


func _float(hit: Dictionary) -> void:
	var words: Dictionary = DataIndex.ui["world"]
	var tag := str(words.get("even", "Even"))
	if bool(hit.get("reversal", false)):
		tag = str(words["reversal"])
	elif str(hit.get("rider", "")) != "":
		tag = str(words.get(str(hit["rider"]), tag))
	Game.show_banner("%d %s" % [int(hit["damage"]), tag])


func _foe() -> Dictionary:
	var unit := AtbCombat.find(battle, _player_id)
	return AtbCombat._nearest_foe(battle, unit)


func _cycle_stance() -> void:
	var unit := AtbCombat.find(battle, _player_id)
	var stances: Array = Balance.data["phase1_caps"]["stances"]
	var index := (int(unit["stance"]) + 1) % stances.size()
	var row: Dictionary = DataIndex.ability(str(stances[index]))
	var overdrive := index > 0 and str(unit["power"]) != ""
	AtbCombat.set_stance(unit, index, row, overdrive)
	if index > 0 and bool(unit["overdrive"]):
		Game.show_banner(str(DataIndex.ui["world"]["overdrive"]))
	_sync()


func _player_unit(cell: Vector2i) -> Dictionary:
	var seed: Dictionary = DataIndex.new_game
	var actor: Dictionary = DataIndex.unit(str(seed["party"][0])).duplicate(true)
	actor["hp"] = Game.hp
	actor["strain"] = Game.strain
	actor["rot_stacks"] = Game.rot_stacks
	actor["shattered"] = Game.shattered
	actor["stance"] = Game.stance
	actor["gauge"] = AtbCombat.READY
	actor["display_name"] = str(actor.get("display_name", "Acolyte"))
	var mana: Dictionary = actor["mana"]
	mana["level"] = Game.mana_level
	mana["stream_pct"] = Game.stream_pct
	mana["path"] = Game.path_id
	mana["circle"] = Game.circle
	actor["stats"] = Game.stats.duplicate()
	var combat: Dictionary = actor.get("combat", {})
	combat["preferred_power"] = Game.active_power
	combat["power_tier"] = Game.power_tier
	combat["ai"] = "player"
	actor["combat"] = combat
	var stances: Array = Balance.data["phase1_caps"]["stances"]
	var row: Dictionary = DataIndex.ability(str(stances[clampi(Game.stance, 0, stances.size() - 1)]))
	var made := AtbCombat.make_unit(actor, cell, "player", Balance.data)
	AtbCombat.set_stance(made, Game.stance, row, Game.stance > 0)
	made["hp"] = Game.hp
	made["max_hp"] = Game.max_hp
	made["void"] = VoidState.fresh()
	if Game.void_active:
		made["void"]["active"] = true
		made["void"]["turns_left"] = int(Balance.data["void_state"]["turns"])
	made["gauge"] = AtbCombat.READY
	return made


func _cover(zone_map: ZoneMap) -> Dictionary:
	var cover := {}
	for y in zone_map.height:
		for x in zone_map.width:
			var cell := Vector2i(x, y)
			if not zone_map.walkable(cell):
				cover[AtbCombat.cell_key(cell)] = true
	return cover
