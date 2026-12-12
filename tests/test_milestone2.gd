extends RefCounted

## Milestone 2: zones, valley travel, the clock, stealth cones, rest, and the yard dummy.


static func run(balance: Dictionary) -> Array:
	var failed: Array = []
	_zones(failed)
	_travel(balance, failed)
	_clock(failed)
	_stealth(balance, failed)
	_services(balance, failed)
	_dummy(balance, failed)
	_encounter(failed)
	_copy(failed)
	return failed


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)


static func _node(node_name: String) -> Node:
	return Engine.get_main_loop().root.get_node(node_name)


static func _map(id: String) -> ZoneMap:
	var map := ZoneMap.new()
	map.load_zone(_node("DataIndex").zone(id))
	return map


static func _zones(failed: Array) -> void:
	var court := _map("academy_courtyard")
	_ok(court.width == 32 and court.height == 32 and court.rows_match(), "courtyard 32", failed)
	_ok(court.density == "D0" and court.stealth, "courtyard stealth hub", failed)
	_ok(court.has_exit_to("zone:academy_yard"), "courtyard reaches the yard", failed)
	_ok(court.has_exit_to("overworld:node_academy"), "courtyard reaches the road", failed)
	_ok(court.marker_unit("npc_alphere_ouranos"), "director is placed", failed)
	_ok(court.patrols.size() > 0, "courtyard patrol", failed)
	_reachable(court, "courtyard", failed)
	var yard := _map("academy_yard")
	_ok(yard.width == 32 and yard.height == 32 and yard.rows_match(), "yard 32", failed)
	_ok(yard.marker_kind("dummy") and yard.marker_service("rest"), "yard dummy and dorm", failed)
	_ok(not yard.stealth, "yard is a practice hall", failed)
	_reachable(yard, "yard", failed)
	var cross := _map("crossroads")
	_ok(cross.width == 24 and cross.height == 24 and cross.rows_match(), "crossroads 24", failed)
	for service in ["rest", "merchant", "bounty", "shrine", "apothecary"]:
		_ok(cross.marker_service(service), "crossroads %s" % service, failed)
	_reachable(cross, "crossroads", failed)
	var ford := _map("whispering_ford")
	_ok(ford.width == 20 and not ford.stub and ford.rows_match(), "ford arena", failed)
	_ok(ford.has_exit_to("overworld:node_ford"), "ford returns", failed)
	_reachable(ford, "ford", failed)
	var ruins := _map("ley_ruins")
	_ok(ruins.width == 28 and not ruins.stub and ruins.rows_match(), "ruins arena", failed)
	_ok(ruins.has_exit_to("overworld:node_ruins") and ruins.marker_service("stream"), "ruins shrine", failed)
	_reachable(ruins, "ruins", failed)
	var outer := _map("verdant_5a_outer")
	_ok(outer.width == 24 and outer.density == "D1" and outer.marker_kind("note"), "verdant outer", failed)
	_ok(outer.has_exit_to("overworld:node_verdant"), "verdant extract", failed)
	_ok(outer.has_exit_to("zone:verdant_5b_heart"), "outer opens the heart", failed)
	_reachable(outer, "outer", failed)
	var heart := _map("verdant_5b_heart")
	_ok(heart.width == 28 and heart.height == 28 and heart.density == "D2" and heart.rows_match(), "heart playable", failed)
	_ok(heart.marker_kind("fissure") and heart.marker_service("monolith"), "fissure and monolith", failed)
	_ok(not heart.walkable(Vector2i(6, 6)), "fissure tile is sealed", failed)
	_reachable(heart, "heart", failed)


static func _reachable(map: ZoneMap, label: String, failed: Array) -> void:
	var area: Dictionary = map.reachable_from(map.spawn)
	_ok(area.has(map.spawn), "%s spawn" % label, failed)
	for entry in map.exits:
		var row: Dictionary = entry
		_ok(area.has(Vector2i(int(row["x"]), int(row["y"]))), "%s exit %s" % [label, str(row["id"])], failed)
	for entry in map.markers:
		var row: Dictionary = entry
		var cell := Vector2i(int(row["x"]), int(row["y"]))
		if str(row.get("kind", "")) == "dummy":
			_ok(not map.walkable(cell), "%s dummy is solid" % label, failed)
			_ok(_beside(area, cell), "%s dummy can be reached" % label, failed)
		else:
			_ok(area.has(cell), "%s marker %s" % [label, str(row["id"])], failed)
	for entry in map.patrols:
		var row: Dictionary = entry
		for spot in row["path"]:
			var point: Dictionary = spot
			_ok(area.has(Vector2i(int(point["x"]), int(point["y"]))), "%s patrol" % label, failed)


static func _beside(area: Dictionary, cell: Vector2i) -> bool:
	for y in range(cell.y - 1, cell.y + 2):
		for x in range(cell.x - 1, cell.x + 2):
			if Vector2i(x, y) != cell and area.has(Vector2i(x, y)):
				return true
	return false


static func _travel(balance: Dictionary, failed: Array) -> void:
	var graph: Dictionary = _node("DataIndex").overworld
	_ok(not ValleyTravel.can_travel(graph, "node_academy", "node_ford"), "no fast travel", failed)
	_ok(not ValleyTravel.can_travel(graph, "node_academy", "node_verdant"), "verdant is not one hop", failed)
	_ok(ValleyTravel.can_travel(graph, "node_academy", "node_crossroads"), "academy road", failed)
	_ok(ValleyTravel.hours_between(graph, "node_crossroads", "node_academy") == 8, "valley hours are symmetric", failed)
	_ok(ValleyTravel.hours_between(graph, "node_crossroads", "node_ford") == 6, "ford leg", failed)
	_ok(ValleyTravel.neighbours(graph, "node_academy").size() == 1, "academy has one road", failed)
	_ok(ValleyTravel.neighbours(graph, "node_crossroads").size() == 4, "hamlet is the hub", failed)
	_ok(ValleyTravel.zone_for(graph, "node_verdant") == "verdant_5a_outer", "verdant zone", failed)
	var jumped: Dictionary = ValleyTravel.add_hours(10, 0, 8)
	_ok(int(jumped["hour"]) == 18 and int(jumped["minute"]) == 0, "eight hours land at 18:00", failed)
	var periods: Array = graph["clock"]["periods"]
	_ok(IsoMath.period_for(18, periods) == "DUSK", "18:00 is dusk", failed)
	_ok(IsoMath.period_for(0, periods) == "NIGHT", "midnight is night", failed)
	_ok(int(balance["stealth"]["cone_degrees"]) == 90, "cone is 90 degrees", failed)
	_ok(str(balance["stealth"]["earth_cosign"]) == "pending", "stealth counts await Earth", failed)


static func _clock(failed: Array) -> void:
	var clock := _node("TimeSystem")
	var saved_h := int(clock.hour)
	var saved_m := int(clock.minute)
	clock.set_clock(10, 0)
	clock.advance_hours(8)
	_ok(int(clock.hour) == 18 and int(clock.minute) == 0, "travel advances eight hours", failed)
	_ok(str(clock.period()) == "DUSK", "clock flips to dusk", failed)
	clock.advance_hours(6)
	_ok(int(clock.hour) == 0 and str(clock.period()) == "NIGHT", "clock flips to night", failed)
	clock.set_clock(saved_h, saved_m)


static func _stealth(balance: Dictionary, failed: Array) -> void:
	var cfg: Dictionary = balance["stealth"]
	var reach := int(cfg["cone_range_tiles"])
	var rear := int(cfg["rear_radius_tiles"])
	var night := maxi(int(cfg["min_cone_range"]), reach + int(cfg["night_range_delta"]))
	var guard := Vector2i(10, 10)
	var facing := Vector2i(1, 0)
	var inside := Vector2i(10 + reach - 1, 10)
	var edge := Vector2i(10 + reach, 10)
	var beyond := Vector2i(10 + reach + 1, 10)
	_ok(Stealth.sense(guard, facing, inside, "DAY", false, balance) == "alert", "cone sees", failed)
	_ok(Stealth.sense(guard, facing, edge, "DAY", false, balance) == "suspicious", "cone edge is heard", failed)
	_ok(Stealth.sense(guard, facing, beyond, "DAY", false, balance) == "unaware", "past the cone", failed)
	_ok(Stealth.sense(guard, facing, Vector2i(9, 10), "DAY", false, balance) == "suspicious", "rear radius", failed)
	_ok(Stealth.sense(guard, facing, Vector2i(10 - rear - 1, 10), "DAY", false, balance) == "unaware", "past hearing", failed)
	_ok(Stealth.sense(guard, facing, Vector2i(10, 11), "DAY", false, balance) == "suspicious", "side hearing", failed)
	if reach - 1 > night:
		_ok(Stealth.sense(guard, facing, inside, "NIGHT", false, balance) == "unaware", "night shortens the cone", failed)
		_ok(Stealth.sense(guard, facing, inside, "NIGHT", true, balance) == "alert", "lamps extend night vision", failed)
	_ok(GridQuery.occupied({Vector2i(1, 1): true}, [], Vector2i(1, 1)), "wall occupied", failed)
	_ok(GridQuery.occupied({}, [Vector2i(2, 2)], Vector2i(2, 2)), "actor occupied", failed)
	_ok(not GridQuery.occupied({}, [Vector2i(2, 2)], Vector2i(3, 3)), "empty tile", failed)


static func _services(balance: Dictionary, failed: Array) -> void:
	var rested: Dictionary = HubServices.rest(10, 142, 40, 1, true, "hub")
	_ok(int(rested["hp"]) == 142 and int(rested["strain"]) == 0, "dorm refills and clears strain", failed)
	_ok(int(rested["rot_stacks"]) == 0 and not bool(rested["shattered"]), "mild rot and shattered clear", failed)
	var severe: Dictionary = HubServices.rest(10, 142, 40, 2, true, "hub")
	_ok(int(severe["rot_stacks"]) == 2 and int(severe["strain"]) == 0, "stacked rot survives a bed", failed)
	var shrine: Dictionary = HubServices.rest(10, 142, 40, 2, true, "shrine")
	_ok(int(shrine["rot_stacks"]) == 0 and int(shrine["hp"]) == 10, "shrine lifts rot only", failed)
	_ok(int(shrine["strain"]) == 40 and bool(shrine["shattered"]), "shrine leaves strain", failed)
	var bought: Dictionary = HubServices.buy(48, 12, 0, 1, balance)
	_ok(bool(bought["ok"]) and int(bought["gold"]) == 36 and int(bought["pill"]) == 1, "tonic grants +1", failed)
	var poor: Dictionary = HubServices.buy(8, 12, 0, 1, balance)
	_ok(not bool(poor["ok"]) and int(poor["gold"]) == 8, "poor purse", failed)
	var item: Dictionary = _node("DataIndex").item("item_crossroads_tonic")
	_ok(HubServices.tonic_bonus(item) == 1 and HubServices.tonic_minutes(item) == 180, "tonic data", failed)


static func _dummy(balance: Dictionary, failed: Array) -> void:
	var marker := {}
	for entry in _node("DataIndex").zone("academy_yard")["markers"]:
		var row: Dictionary = entry
		if str(row.get("kind", "")) == "dummy":
			marker = row
	var defender := {
		"stats": marker["stats"],
		"mana_level": int(marker["mana_level"]),
		"stream_pct": int(marker["stream_pct"]),
		"power": str(marker["power"]),
		"tier": str(marker["tier"]),
		"can_rps": bool(marker["can_rps"]),
	}
	var labels: Dictionary = _node("DataIndex").ui["world"]
	var attacker := {
		"stats": _node("DataIndex").unit("pc_starter")["stats"],
		"mana_level": 4,
		"stream_pct": 17,
		"power": "strength",
		"tier": "novice",
		"stance": 0,
		"strain": 24,
		"rot_stacks": 0,
	}
	var strength: Dictionary = TrainingStrike.resolve(attacker, defender, {}, balance, labels)
	attacker["power"] = "speed"
	var speed: Dictionary = TrainingStrike.resolve(attacker, defender, {}, balance, labels)
	attacker["power"] = "strength"
	attacker["stance"] = 1
	var art: Dictionary = TrainingStrike.resolve(attacker, defender, _node("DataIndex").ability("stance_1"), balance, labels)
	_ok(int(strength["shift"]) == 6 and int(speed["shift"]) == -6, "powers shift RPS once", failed)
	_ok(int(strength["damage"]) > int(speed["damage"]), "strength beats the dummy defence", failed)
	_ok(int(strength["strain"]) == 9, "a clean hit decays strain", failed)
	_ok(int(art["shift"]) == 0 and bool(art["weapon_art"]), "weapon art is RPS neutral", failed)
	_ok(int(art["strain"]) > 24, "overdrive raises strain", failed)
	_ok(str(art["readout"]).find("Overdrive") >= 0, "readout names the art", failed)
	var melee := int(balance["combat"]["melee_range_tiles"])
	_ok(TrainingStrike.in_reach(Vector2i(8, 9), Vector2i(7, 8), melee), "adjacent strike", failed)
	_ok(not TrainingStrike.in_reach(Vector2i(8, 11), Vector2i(7, 8), melee), "far strike misses", failed)
	_ok(int(balance["combat"]["weapon_art_move_bonus"]) == 0, "art does not add steps", failed)


static func _encounter(failed: Array) -> void:
	_ok(not EncounterStub.should_fire("unaware", "suspicious"), "question mark is not combat", failed)
	_ok(EncounterStub.should_fire("suspicious", "alert"), "alert starts once", failed)
	_ok(not EncounterStub.should_fire("alert", "alert"), "alert does not retrigger", failed)
	var heard: Array = []
	var cb := func(zone_id, encounter_id):
		heard.append("%s:%s" % [str(zone_id), str(encounter_id)])
	var bus := _node("SignalBus")
	bus.combat_started.connect(cb)
	EncounterStub.fire("academy_courtyard", "enc_gate_watch")
	bus.combat_started.disconnect(cb)
	_ok(heard.size() == 1 and str(heard[0]) == "academy_courtyard:enc_gate_watch", "stub callback", failed)


static func _copy(failed: Array) -> void:
	var deny := ["MP", "Mana Points", "Steam"]
	for id in ["academy_courtyard", "academy_yard", "crossroads", "whispering_ford", "ley_ruins", "verdant_5a_outer", "verdant_5b_heart"]:
		for entry in _node("DataIndex").zone(id).get("markers", []):
			var row: Dictionary = entry
			for key in ["title", "body"]:
				var text := str(row.get(key, ""))
				if HudViewModel.contains_forbidden(PackedStringArray([text]), deny) != "":
					failed.append("%s copy is forbidden" % id)
				_glyphs(text, "%s %s" % [id, key], failed)
	for value in _node("DataIndex").ui["world"].values():
		_glyphs(str(value), "world", failed)


static func _glyphs(text: String, path: String, failed: Array) -> void:
	var upper := text.to_upper()
	for i in upper.length():
		var ch := upper.substr(i, 1)
		if not PixelFont.GLYPHS.has(ch):
			failed.append("%s missing glyph %s" % [path, ch])
			return
