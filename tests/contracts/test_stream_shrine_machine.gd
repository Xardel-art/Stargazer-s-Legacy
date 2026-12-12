extends RefCounted

static func run(balance: Dictionary) -> Array:
	var failed: Array = []
	var at_wall := _at(49)
	var opened: Dictionary = ProgressRules.shrine_visit(at_wall, true, balance)
	_ok(int(opened["party"][0]["mana"]["stream_pct"]) == 50, "49 to 50", failed)
	_ok((opened["events"] as Array).has("stream_gas_reveal"), "gas reveal", failed)
	var failed_roll: Dictionary = ProgressRules.shrine_visit(_at(49), false, balance)
	_ok(int(failed_roll["party"][0]["strain"]) == 35 and int(failed_roll["party"][0]["mana"]["stream_pct"]) == 49, "fail strain", failed)
	var below: Dictionary = ProgressRules.shrine_visit(_at(5), true, balance)
	_ok(bool(below["attuned"]) and bool(below["flags"]["stream_shrine_attuned"]), "attune once", failed)
	_ok(int(below["party"][0]["mana"]["stream_pct"]) == 50, "attune to 49 then ritual", failed)
	_ok((below["events"] as Array).has("stream_gas_reveal"), "attune reveals gas", failed)
	var again: Dictionary = ProgressRules.shrine_visit(below, true, balance)
	_ok(not bool(again["offered"]) and int(again["party"][0]["mana"]["stream_pct"]) == 50, "no second attune", failed)
	var at_nine: Dictionary = ProgressRules.shrine_visit(_at(9), true, balance)
	_ok(int(at_nine["party"][0]["mana"]["stream_pct"]) == 10 and not bool(at_nine["flags"]["stream_shrine_attuned"]), "wall 9 is a ritual", failed)
	var retry: Dictionary = ProgressRules.shrine_visit(_at(9), false, balance)
	_ok(bool(retry["offered"]) == false or int(retry["party"][0]["mana"]["stream_pct"]) == 9, "failed wall stays", failed)
	_ok(not bool(ProgressRules.shrine_visit(_at(59), true, balance)["offered"]), "no 59 shrine", failed)
	_ok(not bool(ProgressRules.shrine_visit(_at(69), true, balance)["offered"]), "no 69 shrine", failed)
	_ok(not bool(ProgressRules.shrine_visit(_at(79), true, balance)["offered"]), "no 79 shrine", failed)
	_ok(ProgressRules.scripted_stream_ceiling(balance) < 50, "scripted stream", failed)
	return failed


static func _at(pct: int) -> Dictionary:
	var state := SaveCodec._blank()
	state["party"][0]["mana"]["stream_pct"] = pct
	state["party"][0]["strain"] = 0
	return state


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)
