extends Node

var zone_id := "dummy_room"
var hp := 1
var max_hp := 1
var strain := 0
var rot_stacks := 0
var shattered := false
var stream_pct := 1
var path_id := "martialist"
var circle := 0
var gold := 0
var active_power := "strength"
var stance := 0
var quick_id := ""
var quick_qty := 0
var paused := false
var flash_slot := -1
var flash_until := 0
var hint_id := ""
var hint_until := 0
var con := 1
var mana_level := 1
var stats := {}
var power_tier := "novice"
var active_pill := 0
var pill_until := 0
var void_active := false
var on_overworld := false
var node_id := "node_academy"
var banner_text := ""
var banner_until := 0
var inventory: Array = []
var inventory_open := false
var in_combat := false
var combat_plate: Dictionary = {}
var cleared := {}
var flags := {}
var adaptation := 0
var learned_manual := false
var _cluster_acc := 0.0


func _ready() -> void:
	var seed: Dictionary = DataIndex.new_game
	var actor: Dictionary = DataIndex.unit(str(seed["party"][0]))
	var stats: Dictionary = actor["stats"]
	var mana: Dictionary = actor["mana"]
	self.stats = (stats as Dictionary).duplicate()
	con = int(self.stats["con"])
	mana_level = int(mana["level"])
	power_tier = str(actor.get("combat", {}).get("power_tier", "novice"))
	max_hp = Formulas.max_hp(self.stats, mana_level, Balance.data)
	hp = int(actor.get("vitals", {}).get("hp", max_hp))
	strain = int(seed.get("strain", 0))
	rot_stacks = int(seed.get("rot_stacks", 0))
	shattered = bool(seed.get("shattered_circuits", false))
	stream_pct = int(seed.get("stream_pct", mana["stream_pct"]))
	path_id = str(mana["path"])
	circle = int(mana["circle"])
	gold = int(seed["gold"])
	active_power = str(seed.get("active_power", "strength"))
	stance = int(seed.get("weapon_art_stance", 0))
	inventory = seed["inventory"].duplicate(true)
	flags = seed.get("flags", {}).duplicate(true)
	var stack: Dictionary = inventory[0]
	quick_id = str(stack["id"])
	quick_qty = int(stack["qty"])
	zone_id = str(seed["location"]["zone_id"])
	node_id = str(DataIndex.overworld.get("start_node", "node_academy"))
	TimeSystem.set_clock(int(seed["calendar"]["hour"]), int(seed["calendar"]["minute"]))


func resistance_points() -> int:
	_expire_pill()
	return Resistance.resistance_points(con, mana_level, false, active_pill, adaptation, Balance.data)


func view_state() -> Dictionary:
	var density := "D0"
	if not on_overworld and DataIndex.zones.has(zone_id):
		density = str(DataIndex.zone(zone_id)["density"])
	return {
		"hp": hp,
		"max_hp": max_hp,
		"strain": strain,
		"rot_stacks": rot_stacks,
		"stream_pct": stream_pct,
		"path": path_id,
		"circle": circle,
		"gold": gold,
		"density": density,
		"resistance": resistance_points(),
		"active_power": active_power,
		"stance": stance,
		"period": TimeSystem.period(),
		"clock_display": TimeSystem.display(),
		"quick_id": quick_id,
		"quick_qty": quick_qty,
		"void_state": void_active,
		"portrait_id": "pc",
		"combat_target": combat_plate,
	}


func cycle_power() -> void:
	if path_id != "martialist":
		return
	var order: Array = Balance.data["combat"]["rps_order"]
	var index := order.find(active_power)
	if index < 0:
		index = 0
	active_power = str(order[(index + 1) % order.size()])
	SignalBus.power_changed.emit(active_power)


func cycle_stance() -> void:
	var stances: Array = Balance.data["phase1_caps"]["stances"]
	stance = (stance + 1) % stances.size()


func flash(slot: int) -> void:
	flash_slot = slot
	flash_until = Time.get_ticks_msec() + 160


func show_hint(id: String) -> void:
	hint_id = id
	hint_until = Time.get_ticks_msec() + 1800


func show_banner(text: String, ms: int = 1700) -> void:
	banner_text = text
	banner_until = Time.get_ticks_msec() + ms


func recover(place: String) -> void:
	var result := HubServices.rest(hp, max_hp, strain, rot_stacks, shattered, place)
	hp = int(result["hp"])
	strain = int(result["strain"])
	rot_stacks = int(result["rot_stacks"])
	shattered = bool(result["shattered"])
	SignalBus.strain_changed.emit(strain, StrainModel.state_for(strain, Balance.data))


func clear_training_strain() -> void:
	strain = 0
	SignalBus.strain_changed.emit(strain, StrainModel.state_for(0, Balance.data))


func apply_training(result: Dictionary) -> void:
	strain = int(result["strain"])
	rot_stacks = int(result["rot_stacks"])
	SignalBus.strain_changed.emit(strain, str(result["state"]))


func buy_pack(cost: int) -> bool:
	return give_bought(cost, "item_recovery_draught", 1)


func buy_tonic(cost: int, _bonus: int, _minutes: int) -> bool:
	return give_bought(cost, "item_crossroads_tonic", 1)


func give_bought(cost: int, item_id: String, amount: int) -> bool:
	var result := HubServices.buy(gold, cost, active_pill, 0, Balance.data)
	if not bool(result["ok"]):
		return false
	gold = int(result["gold"])
	give_item(item_id, amount)
	return true


func give_item(item_id: String, amount: int) -> void:
	var item: Dictionary = DataIndex.item(item_id)
	var limit := int(item.get("stack", 20))
	inventory = Inventory.add(inventory, item_id, amount, limit)
	if quick_id == item_id or quick_id == "":
		bind_quick(item_id)


func bind_quick(item_id: String) -> void:
	quick_id = item_id
	quick_qty = Inventory.qty(inventory, item_id)


func use_quick() -> bool:
	if quick_id == "" or quick_qty <= 0:
		return false
	return use_item(quick_id)


func use_item(item_id: String) -> bool:
	var item: Dictionary = DataIndex.item(item_id)
	if item.is_empty() or Inventory.qty(inventory, item_id) <= 0:
		return false
	var taken: Dictionary = Inventory.take(inventory, item_id, 1)
	if not bool(taken["ok"]):
		return false
	inventory = taken["stacks"]
	var applied: Dictionary = Inventory.apply(item, {
		"hp": hp,
		"max_hp": max_hp,
		"pill": active_pill,
		"learned": learned_manual,
	}, Balance.data)
	hp = int(applied["hp"])
	if int(applied["pill"]) != active_pill:
		active_pill = int(applied["pill"])
		pill_until = TimeSystem.total_minutes() + int(applied["minutes"])
	learned_manual = bool(applied["learned"])
	if quick_id == item_id:
		quick_qty = Inventory.qty(inventory, item_id)
	show_banner(str(DataIndex.ui["world"]["used"]))
	return true


func apply_cluster_tick() -> void:
	if on_overworld or in_combat or not DataIndex.zones.has(zone_id):
		return
	var density := str(DataIndex.zone(zone_id)["density"])
	if density == "D0" or density == "":
		return
	var gap: Dictionary = Resistance.gap(density, resistance_points(), Balance.data)
	var tick: Dictionary = StrainModel.apply_tick(strain, rot_stacks, gap, 0, Balance.data, void_active)
	strain = int(tick["value"])
	rot_stacks = int(tick["rot_stacks"])
	if float(tick["chip_frac"]) > 0.0 and not void_active:
		var chip := maxi(1, int(round(float(max_hp) * float(tick["chip_frac"]))))
		hp = maxi(1, hp - chip)
	SignalBus.cluster_pressure_changed.emit(density, resistance_points(), str(gap["state"]))


func note_adaptation() -> void:
	adaptation = mini(int(Balance.data["cluster"]["resistance"]["adaptation_max"]), 1)


func raise_stream(steps: int) -> int:
	var before := stream_pct
	stream_pct = Breakthrough.grant_stream(stream_pct, steps, flags, Balance.data)
	return stream_pct - before


func break_stream_wall(roll: float) -> Dictionary:
	if not HardWalls.is_stream_wall(stream_pct, Balance.data):
		return {"ok": false, "reason": "not_a_wall"}
	var result := Breakthrough.attempt(stats, stream_pct, roll, strain, rot_stacks, Balance.data)
	strain = int(result["strain"])
	rot_stacks = int(result["rot_stacks"])
	if bool(result["success"]):
		flags[str(stream_pct)] = true
		stream_pct = Breakthrough.grant_stream(stream_pct, 1, flags, Balance.data)
	return result


func break_level_wall(roll: float) -> Dictionary:
	if mana_level != 9 or bool(flags.get("lv9_wall_broken", false)):
		return {"ok": false, "reason": "not_ready"}
	if not bool(flags.get("verdant_alpha_cleared", false)):
		return {"ok": false, "reason": "alpha"}
	var result := Breakthrough.attempt(stats, 9, roll, strain, rot_stacks, Balance.data)
	strain = int(result["strain"])
	rot_stacks = int(result["rot_stacks"])
	result["ok"] = true
	if bool(result["success"]):
		flags["lv9_wall_broken"] = true
		flags["9"] = true
		mana_level = Breakthrough.grant_levels(mana_level, 1, flags, Balance.data)
		max_hp = Formulas.max_hp(stats, mana_level, Balance.data)
		if hp > max_hp:
			hp = max_hp
		SignalBus.breakthrough_resolved.emit(9, true)
	else:
		SignalBus.breakthrough_resolved.emit(9, false)
	return result


func _expire_pill() -> void:
	if active_pill > 0 and pill_until > 0 and TimeSystem.total_minutes() >= pill_until:
		active_pill = 0
		pill_until = 0
