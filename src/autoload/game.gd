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
	var stack: Dictionary = seed["inventory"][0]
	quick_id = str(stack["id"])
	quick_qty = int(stack["qty"])
	zone_id = str(seed["location"]["zone_id"])
	node_id = str(DataIndex.overworld.get("start_node", "node_academy"))
	TimeSystem.set_clock(int(seed["calendar"]["hour"]), int(seed["calendar"]["minute"]))


func resistance_points() -> int:
	_expire_pill()
	return Resistance.resistance_points(con, mana_level, false, active_pill, 0, Balance.data)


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
	var result := HubServices.buy(gold, cost, active_pill, 0, Balance.data)
	if not bool(result["ok"]):
		return false
	gold = int(result["gold"])
	return true


func buy_tonic(cost: int, bonus: int, minutes: int) -> bool:
	var result := HubServices.buy(gold, cost, active_pill, bonus, Balance.data)
	if not bool(result["ok"]):
		return false
	gold = int(result["gold"])
	active_pill = int(result["pill"])
	pill_until = TimeSystem.total_minutes() + minutes
	return true


func _expire_pill() -> void:
	if active_pill > 0 and pill_until > 0 and TimeSystem.total_minutes() >= pill_until:
		active_pill = 0
		pill_until = 0
