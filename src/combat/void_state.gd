class_name VoidState
extends RefCounted

## Void State is automatic under 15% HP. Phase 1 has no manual Master trigger.
## Lethal survive-at-1 is a caller-supplied LUK/Will/CON check.
## TODO(earth_cosign): the check's odds are not in balance.json, so this module does not invent them.
## TODO(earth_cosign): regen amount is unnamed; the flag is returned without a rate.


static func fresh() -> Dictionary:
	return {"active": false, "turns_left": 0, "shattered": false, "used": false, "entered": false, "hp": -1, "result": ""}


static func ratio_triggers(hp: int, max_hp: int, balance: Dictionary) -> bool:
	if max_hp <= 0:
		return false
	return (float(hp) / float(max_hp)) < float(balance["void_state"]["hp_trigger"])


static func try_manual(balance: Dictionary) -> Dictionary:
	if not bool(balance["void_state"]["phase1_manual"]):
		return {"ok": false, "reason": "phase1_manual_disabled"}
	return {"ok": false, "reason": "not_in_phase1"}


static func on_hp(state: Dictionary, hp: int, max_hp: int, balance: Dictionary) -> Dictionary:
	var next := state.duplicate()
	next["entered"] = false
	next["result"] = ""
	if bool(next["active"]) or bool(next["used"]):
		return next
	if ratio_triggers(hp, max_hp, balance):
		return _enter(next, balance)
	return next


static func on_lethal(state: Dictionary, survive_check: bool, balance: Dictionary) -> Dictionary:
	var next := state.duplicate()
	next["entered"] = false
	if survive_check and not bool(next["used"]) and not bool(next["active"]):
		next = _enter(next, balance)
		next["hp"] = 1
		next["result"] = "void_at_1"
		return next
	next["hp"] = 0
	next["result"] = "dead"
	return next


static func on_turn_elapsed(state: Dictionary) -> Dictionary:
	var next := state.duplicate()
	next["entered"] = false
	if not bool(next["active"]):
		return next
	next["turns_left"] = int(next["turns_left"]) - 1
	if int(next["turns_left"]) <= 0:
		next["active"] = false
		next["turns_left"] = 0
		next["shattered"] = true
	return next


static func eml_bonus(state: Dictionary, balance: Dictionary) -> int:
	if bool(state["active"]):
		return int(balance["void_state"]["eml_bonus"])
	return 0


static func status(state: Dictionary) -> Dictionary:
	var active := bool(state["active"])
	return {
		"active": active,
		"regen": active,
		"stagger_immune": active,
		"strain_immune": active,
		"pain_immune": active,
		"berserk": active,
		"shattered": bool(state["shattered"]),
		"turns_left": int(state["turns_left"]),
	}


static func _enter(state: Dictionary, balance: Dictionary) -> Dictionary:
	var next := state.duplicate()
	next["active"] = true
	next["used"] = true
	next["entered"] = true
	next["turns_left"] = int(balance["void_state"]["turns"])
	next["result"] = "void"
	return next
