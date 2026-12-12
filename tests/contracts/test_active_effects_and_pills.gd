extends RefCounted

static func run(balance: Dictionary) -> Array:
	var failed: Array = []
	var effects: Array = EffectRules.use_tonic([], balance)
	effects = EffectRules.use_tonic(effects, balance)
	_ok(effects.size() == 1 and EffectRules.active_pill(effects, balance) == 1, "two tonics stay +1", failed)
	var turns: Array = EffectRules.tick_turns(effects)
	_ok(int(turns[0]["remaining_turns"]) == 14 and int(turns[0]["remaining_minutes"]) == 180, "turns only", failed)
	var minutes: Array = EffectRules.tick_minutes(effects, 3)
	_ok(int(minutes[0]["remaining_turns"]) == 15 and int(minutes[0]["remaining_minutes"]) == 177, "minutes only", failed)
	var ending: Array = [{"effect_id": "cluster_resistance", "source_item_id": "item_crossroads_tonic", "type": "cluster_resistance", "bonus": 1, "remaining_turns": 1, "remaining_minutes": 20}]
	_ok(EffectRules.tick_turns(ending).is_empty(), "either end", failed)
	_ok(not bool(EffectRules.reject_tolerance(balance)["ok"]), "tolerance rejected", failed)
	_ok(not bool(EffectRules.reject_toxicity(balance)["ok"]), "toxicity rejected", failed)
	_ok(is_equal_approx(EffectRules.item_atb_cost(true, balance), 0.5), "atb cost", failed)
	var state := SaveCodec._blank()
	state["party"][0]["active_effects"] = [{"effect_id": "cluster_resistance", "source_item_id": "item_crossroads_tonic", "type": "cluster_resistance", "bonus": 1, "remaining_turns": 9, "remaining_minutes": 120}]
	var saved: Dictionary = SaveCodec.save_document(state)
	var loaded: Dictionary = SaveCodec.load_document(saved["save"])
	var effect: Dictionary = loaded["party"][0]["active_effects"][0]
	_ok(int(effect["remaining_turns"]) == 9 and int(effect["remaining_minutes"]) == 120, "save timers", failed)
	return failed


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)
