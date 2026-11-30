extends RefCounted

static func run(balance: Dictionary) -> Array:
	var failed: Array = []
	_strain(balance, failed)
	_void(balance, failed)
	_walls(balance, failed)
	return failed


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)


static func _near(a: float, b: float) -> bool:
	return absf(a - b) <= 0.000001


static func _strain(balance: Dictionary, failed: Array) -> void:
	_ok(StrainModel.state_for(0, balance) == "safe", "strain 0", failed)
	_ok(StrainModel.state_for(69, balance) == "safe", "strain 69", failed)
	_ok(StrainModel.state_for(70, balance) == "overload", "strain 70", failed)
	_ok(StrainModel.state_for(99, balance) == "overload", "strain 99", failed)
	_ok(StrainModel.state_for(100, balance) == "rot", "strain 100", failed)
	var markers: Array = StrainModel.marker_fractions(balance)
	_ok(_near(float(markers[0]), 0.7) and _near(float(markers[1]), 1.0), "markers 70 and 100", failed)
	var outside: Dictionary = StrainModel.apply_tick(20, 0, null, 0, balance)
	_ok(int(outside["value"]) == 5 and int(outside["rot_stacks"]) == 0, "outside decay", failed)
	_ok(int(StrainModel.apply_tick(10, 0, null, 0, balance)["value"]) == 0, "decay floors at 0", failed)
	_ok(int(StrainModel.apply_tick(0, 0, null, 0, balance)["value"]) == 0, "decay stays 0", failed)
	_ok(int(StrainModel.apply_tick(80, 0, null, 0, balance)["value"]) == 65, "overload can decay outside", failed)
	var pressed: Dictionary = Resistance.gap("D2", 1, balance)
	var net: Dictionary = StrainModel.apply_tick(90, 0, null, 20, balance)
	_ok(int(net["value"]) == 95 and int(net["rot_stacks"]) == 0, "outside spike nets with decay", failed)
	var hit: Dictionary = StrainModel.apply_tick(90, 0, pressed, 20, balance)
	_ok(int(hit["value"]) == 100 and int(hit["rot_stacks"]) == 1 and str(hit["state"]) == "rot", "pressure spike latches rot", failed)
	var cooled: Dictionary = StrainModel.apply_tick(int(hit["value"]), int(hit["rot_stacks"]), null, 0, balance)
	_ok(int(cooled["value"]) == 85 and int(cooled["rot_stacks"]) == 1, "rot latch survives decay", failed)
	_ok(_near(float(cooled["stream_multiplier"]), 0.5), "latched rot halves stream", failed)
	var press_tick: Dictionary = StrainModel.apply_tick(40, 0, pressed, 0, balance)
	_ok(int(press_tick["value"]) == 48 and str(press_tick["state"]) == "safe", "pressured adds 8", failed)
	var both: Dictionary = StrainModel.apply_tick(40, 0, pressed, 20, balance)
	_ok(int(both["value"]) == 68, "cluster plus combat spike", failed)
	var harsh: Dictionary = Resistance.gap("D2", 0, balance)
	var harsh_tick: Dictionary = StrainModel.apply_tick(10, 0, harsh, 0, balance)
	_ok(int(harsh_tick["value"]) == 30 and _near(float(harsh_tick["chip_frac"]), 0.01), "harsh chip", failed)
	var lethal: Dictionary = Resistance.gap("D3", 0, balance)
	var lethal_tick: Dictionary = StrainModel.apply_tick(0, 0, lethal, 20, balance)
	_ok(int(lethal_tick["value"]) == 55 and bool(lethal_tick["rapid_rot"]), "lethal is additive", failed)
	var snapped: Dictionary = StrainModel.apply_tick(95, 0, pressed, 0, balance)
	_ok(int(snapped["value"]) == 100 and int(snapped["rot_stacks"]) == 1, "95 plus 8 rots", failed)
	var edge: Dictionary = StrainModel.apply_tick(69, 0, null, 1, balance)
	_ok(int(edge["value"]) == 55, "69 plus 1 still decays outside", failed)
	var to_overload: Dictionary = StrainModel.apply_tick(69, 0, pressed, 0, balance)
	_ok(int(to_overload["value"]) == 77 and str(to_overload["state"]) == "overload", "crosses 70", failed)
	var to_rot: Dictionary = StrainModel.apply_tick(99, 0, null, 16, balance)
	_ok(int(to_rot["value"]) == 100 and int(to_rot["rot_stacks"]) == 1, "99 plus 16 rots", failed)
	var stacked: Dictionary = StrainModel.apply_tick(100, 1, null, 20, balance)
	_ok(int(stacked["value"]) == 100 and int(stacked["rot_stacks"]) == 2, "second clot stacks", failed)
	var immune: Dictionary = StrainModel.apply_tick(40, 0, pressed, 20, balance, true)
	_ok(int(immune["value"]) == 40 and bool(immune["immune"]), "void blocks strain", failed)
	_ok(_near(StrainModel.stream_multiplier(50, 0, balance), 1.0), "safe stream", failed)
	_ok(_near(StrainModel.stream_multiplier(69, 0, balance), 1.0), "69 stream", failed)
	_ok(_near(StrainModel.stream_multiplier(70, 0, balance), 0.9), "overload stream", failed)
	_ok(_near(StrainModel.stream_multiplier(100, 0, balance), 0.5), "meter rot stream", failed)
	_ok(_near(StrainModel.stream_multiplier(50, 1, balance), 0.5), "latched stream", failed)
	var mild: Dictionary = StrainModel.apply_rest(40, 1, true, "hub")
	_ok(int(mild["value"]) == 0 and int(mild["rot_stacks"]) == 0 and not bool(mild["shattered"]), "hub clears mild", failed)
	var severe: Dictionary = StrainModel.apply_rest(40, 2, true, "hub")
	_ok(int(severe["value"]) == 0 and int(severe["rot_stacks"]) == 2 and not bool(severe["shattered"]), "hub keeps severe rot", failed)
	var shrine: Dictionary = StrainModel.apply_rest(40, 2, true, "shrine")
	_ok(int(shrine["rot_stacks"]) == 0 and int(shrine["value"]) == 40 and bool(shrine["shattered"]), "shrine clears rot only", failed)
	var elixir: Dictionary = StrainModel.apply_rest(40, 2, true, "elixir")
	_ok(int(elixir["rot_stacks"]) == 0 and int(elixir["value"]) == 40, "elixir clears rot", failed)
	var bed: Dictionary = StrainModel.apply_rest(40, 2, true, "bed")
	_ok(int(bed["value"]) == 40 and int(bed["rot_stacks"]) == 2 and bool(bed["shattered"]), "bed clears nothing", failed)


static func _void(balance: Dictionary, failed: Array) -> void:
	_ok(not VoidState.ratio_triggers(30, 200, balance), "exactly 15 percent stays out", failed)
	_ok(VoidState.ratio_triggers(29, 200, balance), "just under 15 percent", failed)
	_ok(not VoidState.ratio_triggers(15, 100, balance), "15 of 100 stays out", failed)
	_ok(VoidState.ratio_triggers(14, 100, balance), "14 of 100 enters", failed)
	_ok(VoidState.ratio_triggers(0, 100, balance), "zero hp is under the line", failed)
	_ok(not bool(VoidState.try_manual(balance)["ok"]), "no manual trigger", failed)
	var entered: Dictionary = VoidState.on_hp(VoidState.fresh(), 29, 200, balance)
	_ok(bool(entered["active"]) and int(entered["turns_left"]) == 3 and bool(entered["entered"]), "auto enter", failed)
	_ok(VoidState.eml_bonus(entered, balance) == 6, "void eml +6", failed)
	var flags: Dictionary = VoidState.status(entered)
	_ok(bool(flags["regen"]) and bool(flags["stagger_immune"]) and bool(flags["strain_immune"]) and bool(flags["pain_immune"]), "void immunities", failed)
	var again: Dictionary = VoidState.on_hp(entered, 1, 200, balance)
	_ok(not bool(again["entered"]), "once per battle", failed)
	var step := entered
	step = VoidState.on_turn_elapsed(step)
	step = VoidState.on_turn_elapsed(step)
	_ok(bool(step["active"]) and int(step["turns_left"]) == 1, "two turns remain one", failed)
	step = VoidState.on_turn_elapsed(step)
	_ok(not bool(step["active"]) and bool(step["shattered"]) and VoidState.eml_bonus(step, balance) == 0, "third turn shatters", failed)
	var lived: Dictionary = VoidState.on_lethal(VoidState.fresh(), true, balance)
	_ok(str(lived["result"]) == "void_at_1" and int(lived["hp"]) == 1 and bool(lived["active"]), "lethal survive", failed)
	var died: Dictionary = VoidState.on_lethal(VoidState.fresh(), false, balance)
	_ok(str(died["result"]) == "dead" and int(died["hp"]) == 0 and not bool(died["active"]), "lethal fail", failed)
	var spent: Dictionary = VoidState.on_lethal(lived, true, balance)
	_ok(str(spent["result"]) == "dead", "clutch is once", failed)
	var idle: Dictionary = VoidState.on_hp(VoidState.fresh(), 100, 100, balance)
	_ok(not bool(idle["active"]), "full hp stays out", failed)


static func _walls(balance: Dictionary, failed: Array) -> void:
	for wall in [9, 19, 29]:
		_ok(HardWalls.is_mana_wall(wall, balance), "mana wall %d" % wall, failed)
	_ok(not HardWalls.is_mana_wall(8, balance) and not HardWalls.is_mana_wall(10, balance), "non walls", failed)
	_ok(HardWalls.can_raise_mana_level(8, {}, balance), "8 can reach 9", failed)
	_ok(not HardWalls.can_raise_mana_level(9, {}, balance), "9 is blocked", failed)
	_ok(HardWalls.can_raise_mana_level(9, {9: true}, balance), "9 breakthrough", failed)
	_ok(HardWalls.can_raise_mana_level(18, {}, balance), "18 can reach 19", failed)
	_ok(not HardWalls.can_raise_mana_level(19, {}, balance), "19 blocked", failed)
	_ok(not HardWalls.can_raise_mana_level(19, {19: true}, balance), "phase1 cap holds at 19", failed)
	_ok(not HardWalls.can_raise_mana_level(29, {29: true}, balance), "29 is not phase1", failed)
	for pct in [9, 19, 29, 39, 49, 59, 69, 79, 89, 99]:
		_ok(HardWalls.is_stream_wall(pct, balance), "stream wall %d" % pct, failed)
	for pct in [0, 8, 10, 18, 20, 50, 70, 80]:
		_ok(not HardWalls.is_stream_wall(pct, balance), "stream open %d" % pct, failed)
	_ok(HardWalls.can_raise_stream(8, {}, balance), "stream 8", failed)
	_ok(not HardWalls.can_raise_stream(9, {}, balance), "stream 9 blocked", failed)
	_ok(HardWalls.can_raise_stream(9, {"9": true}, balance), "stream 9 string flag", failed)
	_ok(not HardWalls.can_raise_stream(49, {}, balance), "stream 49 blocked", failed)
	_ok(HardWalls.can_raise_stream(78, {}, balance), "stream 78", failed)
	_ok(not HardWalls.can_raise_stream(79, {79: true}, balance), "stream cap 79", failed)
	_ok(not HardWalls.can_raise_stream(80, {}, balance), "stream 80 blocked", failed)
	_ok(int(balance["phase1_caps"]["mana_level_playable_slice"]) == 9, "slice wall is 9", failed)
	_ok(int(balance["phase1_caps"]["stream_pct"]) == 79, "stream cap data", failed)
