extends RefCounted

static func run(balance: Dictionary) -> Array:
	var failed: Array = []
	for state in [_fresh(), _mid(), _mage(), _after(balance), _severe()]:
		var saved: Dictionary = SaveCodec.save_document(state)
		_ok(bool(saved["ok"]) and saved["save"]["combat"] == null, "combat null", failed)
		var loaded: Dictionary = SaveCodec.load_document(saved["save"])
		if not _same(saved["save"], loaded):
			failed.append("roundtrip")
		if _derived(loaded):
			failed.append("derived key")
	var v1 := {
		"version": 1,
		"gold": 12,
		"flags": {"verdant_monolith_cleared": true, "lv9_wall_broken": false},
		"party": [{
			"traits": ["trait_gungnir_minor"],
			"strain_state": "rot",
			"strain": 100,
			"mana": {"level": 4, "path": "martialist", "stream_pct": 5},
		}],
	}
	var once: Dictionary = SaveCodec.migrate_save(v1)
	var twice: Dictionary = SaveCodec.migrate_save(once["save"])
	_ok(bool(once["ok"]) and once["save"]["party"][0]["traits"][0] == "trait_far_sight", "gungnir maps", failed)
	_ok(str(once["save"]["party"][0]["rot"]["tier"]) == "mild", "rot tier", failed)
	_ok(bool(once["save"]["flags"]["alpha_cleared"]) and int(once["save"]["migrated_from"]) == 1, "alpha flag", failed)
	_ok(_same(once["save"], twice["save"]), "idempotent", failed)
	var future: Dictionary = SaveCodec.migrate_save({"version": 3})
	_ok(not bool(future["ok"]), "version 3", failed)
	var fighting := _fresh()
	fighting["location"]["mode"] = "combat"
	_ok(not bool(SaveCodec.save_document(fighting)["ok"]), "no mid fight", failed)
	var mid: Dictionary = SaveCodec.load_document(SaveCodec.save_document(_mid())["save"])
	_ok(int(mid["party"][0]["strain"]) == 45, "strain kept", failed)
	_ok(int(mid["party"][0]["active_effects"][0]["remaining_turns"]) == 9, "turns kept", failed)
	_ok(int(mid["calendar"]["total_minutes"]) == 900, "clock kept", failed)
	_ok(str(mid["belt"]["slots"][0]) == "item_crossroads_tonic", "belt kept", failed)
	_ok(mid["tutorial_seen"][0] == "scout_note" and int(mid["adaptation"]["verdant"]) == 1, "flags kept", failed)
	return failed


static func _fresh() -> Dictionary:
	return SaveCodec._blank()


static func _mid() -> Dictionary:
	var state := SaveCodec._blank()
	state["party"][0]["strain"] = 45
	state["party"][0]["active_effects"] = [{"effect_id": "cluster_resistance", "source_item_id": "item_crossroads_tonic", "type": "cluster_resistance", "bonus": 1, "remaining_turns": 9, "remaining_minutes": 120}]
	state["calendar"]["total_minutes"] = 900
	state["belt"]["slots"] = ["item_crossroads_tonic", null, null]
	state["tutorial_seen"] = ["scout_note"]
	state["adaptation"]["verdant"] = 1
	state["explore_tick_accum_s"] = 2.5
	state["rng_seed"] = 99
	state["world"]["cluster_time_s"] = {"verdant_5a_outer": 12.5}
	return state


static func _mage() -> Dictionary:
	var state := SaveCodec._blank()
	state["party"][0]["mana"]["path"] = "mage"
	state["party"][0]["mana"]["circle"] = 3
	state["party"][0]["active_power"] = null
	return state


static func _after(balance: Dictionary) -> Dictionary:
	var state := SaveCodec._blank()
	state["flags"]["alpha_cleared"] = true
	state["party"][0]["mana"]["level"] = 9
	state["party"][0]["mana"]["xp"] = ProgressRules.xp_to_next(9)
	return ProgressRules.apply_success(state, balance, [])


static func _severe() -> Dictionary:
	var state := SaveCodec._blank()
	state["party"][0]["rot"]["tier"] = "severe"
	state["party"][0]["strain"] = 70
	state["party"][0]["strain_state"] = "overload"
	return state


static func _derived(value) -> bool:
	if typeof(value) == TYPE_DICTIONARY:
		for key in value.keys():
			if str(key) in ["resistance", "eml", "mage_level", "spell_eml", "capacity", "base_atk"]:
				return true
			if _derived(value[key]):
				return true
	elif typeof(value) == TYPE_ARRAY:
		for entry in value:
			if _derived(entry):
				return true
	return false


static func _same(a, b) -> bool:
	if typeof(a) != typeof(b):
		if (typeof(a) == TYPE_FLOAT or typeof(a) == TYPE_INT) and (typeof(b) == TYPE_FLOAT or typeof(b) == TYPE_INT):
			return is_equal_approx(float(a), float(b))
		return false
	if typeof(a) == TYPE_DICTIONARY:
		if a.size() != b.size():
			return false
		for key in a.keys():
			if not b.has(key) or not _same(a[key], b[key]):
				return false
		return true
	if typeof(a) == TYPE_ARRAY:
		if a.size() != b.size():
			return false
		for i in a.size():
			if not _same(a[i], b[i]):
				return false
		return true
	if typeof(a) == TYPE_FLOAT:
		return is_equal_approx(float(a), float(b))
	return a == b


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)
