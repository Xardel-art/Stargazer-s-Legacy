class_name AtbFight
extends RefCounted

## ATB exchange using Formulas. The Ford and the Alpha both run through this.


var units: Array = []
var outcome := ""
var log_line := ""


func setup_encounter(encounter_id: String, player: Dictionary, balance: Dictionary) -> void:
	units = [_player(player, balance)]
	outcome = ""
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/encounters/%s.json" % encounter_id))
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	for row in parsed.get("units", []):
		units.append(_mob(str(row["unit_id"]), balance))


func setup_alpha(player: Dictionary, balance: Dictionary) -> void:
	units = [_player(player, balance), _mob("mob_verdant_alpha", balance)]
	outcome = ""


func tick(delta: float, balance: Dictionary) -> void:
	if outcome != "":
		return
	for unit in units:
		if not bool(unit["alive"]):
			continue
		if str(unit["side"]) == "player" and float(unit["atb"]) >= 100.0:
			continue
		unit["atb"] = float(unit["atb"]) + Formulas.base_spd(unit["stats"], balance) * delta * 0.35
		if float(unit["atb"]) >= 100.0 and str(unit["side"]) != "player":
			_strike(unit, units[0], balance)
			unit["atb"] = 0.0
	_finish()


func player_ready() -> bool:
	return outcome == "" and not units.is_empty() and bool(units[0]["alive"]) and float(units[0]["atb"]) >= 100.0


func player_strike(balance: Dictionary) -> void:
	if not player_ready():
		return
	var target := _living_enemy()
	if target.is_empty():
		return
	_strike(units[0], target, balance)
	units[0]["atb"] = 0.0
	_finish()


func set_power(power: String) -> void:
	if units.is_empty():
		return
	units[0]["power"] = power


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


func _strike(attacker: Dictionary, defender: Dictionary, balance: Dictionary) -> void:
	var atk := Formulas.base_atk(attacker["stats"], balance)
	var defence := Formulas.base_def(defender["stats"], balance)
	var raw := Formulas.raw_damage(atk, defence, balance)
	var shift := 0
	if bool(defender.get("can_rps", false)) and str(attacker["power"]) != "" and str(defender["power"]) != "":
		var rps: Dictionary = Formulas.rps_result(str(attacker["power"]), str(defender["power"]), true, false, balance)
		shift = int(rps["shift"])
	var resolved: Dictionary = Formulas.resolve_exchange(float(attacker["eml"]), float(defender["eml"]), shift, raw, balance)
	defender["hp"] = int(defender["hp"]) - int(resolved["damage"])
	if int(defender["hp"]) <= 0:
		defender["hp"] = 0
		defender["alive"] = false
	log_line = "%s %d" % [str(attacker["name"]), int(resolved["damage"])]


func _player(pc: Dictionary, balance: Dictionary) -> Dictionary:
	var mana: Dictionary = pc["mana"]
	var power = pc.get("active_power", "strength")
	var max_hp := Formulas.max_hp(pc["stats"], int(mana["level"]), balance) + int(pc.get("bonus_max_hp", 0))
	return {
		"side": "player",
		"name": "YOU",
		"stats": pc["stats"],
		"power": "" if power == null else str(power),
		"can_rps": str(mana["path"]) == "martialist",
		"eml": int(mana["level"]),
		"hp": int(pc.get("hp", max_hp)),
		"max_hp": max_hp,
		"atb": 0.0,
		"alive": true,
	}


func _mob(unit_id: String, balance: Dictionary) -> Dictionary:
	var doc = JSON.parse_string(FileAccess.get_file_as_string("res://data/units/mobs/%s.json" % unit_id))
	if typeof(doc) != TYPE_DICTIONARY:
		doc = {}
	var stats: Dictionary = doc.get("stats", {"str": 1, "con": 1, "dex": 1, "int": 1, "luk": 1})
	var mana: Dictionary = doc.get("mana", {"level": 1})
	var combat: Dictionary = doc.get("combat", {})
	var power = combat.get("preferred_power", "")
	var max_hp := Formulas.max_hp(stats, int(mana.get("level", 1)), balance)
	return {
		"side": "enemy",
		"name": str(doc.get("display_name", unit_id)),
		"stats": stats,
		"power": "" if power == null else str(power),
		"can_rps": bool(combat.get("can_rps", false)),
		"eml": int(mana.get("crystal_core_ml", mana.get("level", 1))),
		"hp": max_hp,
		"max_hp": max_hp,
		"atb": 0.0,
		"alive": true,
	}
