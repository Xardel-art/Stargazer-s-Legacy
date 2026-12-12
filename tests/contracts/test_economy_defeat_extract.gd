extends RefCounted

static func run(balance: Dictionary) -> Array:
	var failed: Array = []
	_ok(WorldRules.item_price("item_crossroads_tonic") == 20, "tonic", failed)
	_ok(WorldRules.item_price("item_purifying_pill") == 15, "purifying", failed)
	_ok(WorldRules.item_price("item_sisyphe_recovery_pill") == 25, "sisyphe", failed)
	_ok(WorldRules.item_price("item_flowing_river_pill") == 40, "river", failed)
	_ok(WorldRules.sell_price("item_herb_verdant_common") == 4, "herb", failed)
	_ok(WorldRules.service_price("academy_rest", 50, balance) == 0, "dorm", failed)
	_ok(WorldRules.service_price("hamlet_inn", 50, balance) == 10, "inn", failed)
	_ok(WorldRules.service_price("church_shrine", 10, balance) == 10, "shrine poor", failed)
	_ok(WorldRules.service_price("church_shrine", 0, balance) == 0, "shrine free", failed)
	_ok(int(balance["economy"]["flowing_river_stock_per_day"]) == 2, "stock", failed)
	_ok(int(balance["economy"]["starting_gold"]) == 50, "gold", failed)
	var mild := _body("mild", true)
	var dorm: Dictionary = WorldRules.rest("dorm", mild, balance)
	_ok(int(dorm["party"][0]["strain"]) == 0 and not bool(dorm["party"][0]["shattered_circuits"]) and str(dorm["party"][0]["rot"]["tier"]) == "none", "dorm clears mild", failed)
	var severe := _body("severe", true)
	var inn: Dictionary = WorldRules.rest("inn", severe, balance)
	_ok(str(inn["party"][0]["rot"]["tier"]) == "severe" and int(inn["gold"]) == 40, "inn keeps severe", failed)
	var shrine: Dictionary = WorldRules.rest("shrine", severe, balance)
	_ok(str(shrine["party"][0]["rot"]["tier"]) == "none" and int(shrine["gold"]) == 25, "shrine cures", failed)
	var broke: Dictionary = WorldRules.rest("shrine", _body("severe", true), balance)
	broke = WorldRules.rest("shrine", _poor(), balance)
	_ok(bool(broke["ok"]) and str(broke["party"][0]["rot"]["tier"]) == "none", "shrine never refuses", failed)
	_ok(WorldRules.defeat_fee(100, balance) == 10, "fee 10", failed)
	_ok(WorldRules.defeat_fee(40, balance) == 5, "fee min", failed)
	_ok(WorldRules.defeat_fee(400, balance) == 25, "fee max", failed)
	_ok(WorldRules.defeat_fee(3, balance) == 3, "fee gold", failed)
	var lost: Dictionary = WorldRules.defeat(_body("severe", true), balance)
	_ok(str(lost["location"]["last_hub"]) == "node_academy" and int(lost["party"][0]["strain"]) == 40 and str(lost["party"][0]["rot"]["tier"]) == "severe", "defeat keeps strain", failed)
	_ok(int(lost["party"][0]["hp"]) > 40, "defeat hp", failed)
	var outer = JSON.parse_string(FileAccess.get_file_as_string("res://data/zones/verdant_5a_outer.json"))
	_ok(WorldRules.gate_open(outer), "gate open", failed)
	var back: Dictionary = WorldRules.retreat_heart(SaveCodec._blank())
	_ok(str(back["location"]["zone_id"]) == "verdant_5a_outer" and str(back["runtime_density"]) == "D1", "retreat d1", failed)
	var adapted: Dictionary = WorldRules.accrue_adaptation(SaveCodec._blank(), "verdant_5a_outer", 60, balance)
	_ok(int(adapted["adaptation"]["verdant"]) == 1 and WorldRules.toast_ok(str(adapted["toast"]), balance), "adapt time", failed)
	var wins := SaveCodec._blank()
	wins["world"]["combat_wins_in_5a"] = 1
	var extracted: Dictionary = WorldRules.extract_adaptation(wins, "to_overworld", balance)
	_ok(int(extracted["adaptation"]["verdant"]) == 1, "adapt extract", failed)
	var twice: Dictionary = WorldRules.accrue_adaptation(adapted, "verdant_5a_outer", 60, balance)
	_ok(int(twice["adaptation"]["verdant"]) == 1, "adapt once", failed)
	return failed


static func _body(tier: String, shattered: bool) -> Dictionary:
	var state := SaveCodec._blank()
	state["gold"] = 50
	state["party"][0]["strain"] = 40
	state["party"][0]["rot"]["tier"] = tier
	state["party"][0]["shattered_circuits"] = shattered
	state["party"][0]["hp"] = 40
	return state


static func _poor() -> Dictionary:
	var state := _body("severe", true)
	state["gold"] = 0
	return state


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)
