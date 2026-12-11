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
var active_pill := 0
var void_active := false


func _ready() -> void:
	var seed: Dictionary = DataIndex.new_game
	var actor: Dictionary = DataIndex.unit(str(seed["party"][0]))
	var stats: Dictionary = actor["stats"]
	var mana: Dictionary = actor["mana"]
	con = int(stats["con"])
	mana_level = int(mana["level"])
	max_hp = Formulas.max_hp(stats, mana_level, Balance.data)
	hp = int(actor.get("vitals", {}).get("hp", max_hp))
	strain = int(seed.get("strain", 0))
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
	TimeSystem.set_clock(int(seed["calendar"]["hour"]), int(seed["calendar"]["minute"]))


func resistance_points() -> int:
	return Resistance.resistance_points(con, mana_level, false, active_pill, 0, Balance.data)


func view_state() -> Dictionary:
	var here: Dictionary = DataIndex.zone(zone_id)
	return {
		"hp": hp,
		"max_hp": max_hp,
		"strain": strain,
		"rot_stacks": rot_stacks,
		"stream_pct": stream_pct,
		"path": path_id,
		"circle": circle,
		"gold": gold,
		"density": str(here["density"]),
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
