extends Node

var zone_id := "dummy_room"
var mode := "explore"
var inventory_open := false
var session: Dictionary = {}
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
var toast_line := ""
var toast_until := 0
var dev_auto_mark_all_areas := true
var dev_reveal_all_map_locations := true
var event_log: Array = []
var log_expanded := false
var log_scroll := 0
var _last_fight_line := ""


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


func _process(_delta: float) -> void:
	if toast_line != "" and Time.get_ticks_msec() >= toast_until:
		toast_line = ""


func push_log(text: String) -> void:
	var line := text.strip_edges()
	if line == "":
		return
	if not event_log.is_empty() and str(event_log[event_log.size() - 1]) == line:
		return
	event_log.append(line)
	if event_log.size() > 80:
		event_log.pop_front()
	if not log_expanded:
		log_scroll = 0


func note_fight_line(text: String) -> void:
	if text == "" or text == _last_fight_line:
		return
	_last_fight_line = text
	push_log(text)


func toggle_log() -> void:
	log_expanded = not log_expanded
	log_scroll = 0


func scroll_log(step: int) -> void:
	if not log_expanded:
		return
	var max_scroll := maxi(0, event_log.size() - 12)
	log_scroll = clampi(log_scroll + step, 0, max_scroll)


func show_toast(text: String) -> void:
	toast_line = text
	toast_until = Time.get_ticks_msec() + 2200


func resistance_points() -> int:
	return Resistance.resistance_points(con, mana_level, false, active_pill, 0, Balance.data)


func view_state() -> Dictionary:
	if not session.is_empty():
		return _session_view()
	var here: Dictionary = DataIndex.zone(zone_id)
	return {
		"hp": hp,
		"max_hp": max_hp,
		"mana": 67,
		"mana_max": 67,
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
		"toast": toast_line,
		"carrying": "",
		"combat": mode == "combat",
	}


func _session_view() -> Dictionary:
	var pc: Dictionary = session["party"][0]
	var mana: Dictionary = pc["mana"]
	var zone_name := str(session["location"]["zone_id"])
	var here: Dictionary = DataIndex.zone(zone_name)
	var density := str(session.get("runtime_density", here["density"]))
	var pill := EffectRules.active_pill(pc["active_effects"], Balance.data)
	var matched := CombatRules.attribute_match(str(DataIndex.zone(zone_name).get("density", "")), mana["imbued"], mana["learned_attributes"], false, true)
	var resist := Resistance.resistance_points(int(pc["stats"]["con"]), int(mana["level"]), matched, pill, int(session["adaptation"]["verdant"]), Balance.data)
	var power = pc["active_power"]
	var power_name := "strength" if power == null else str(power)
	return {
		"hp": int(pc["hp"]),
		"max_hp": _pc_max_hp(pc),
		"mana": int(pc.get("mana_reserve", 0)),
		"mana_max": int(pc.get("mana_reserve_max", pc.get("mana_reserve", 0))),
		"strain": int(pc["strain"]),
		"rot_stacks": 0 if str(pc["rot"]["tier"]) == "none" else 1,
		"stream_pct": int(mana["stream_pct"]),
		"combat": mode == "combat",
		"path": str(mana["path"]),
		"circle": int(mana["circle"]),
		"gold": int(session["gold"]),
		"density": density,
		"resistance": resist,
		"active_power": power_name,
		"stance": int(pc["weapon_arts"]["active_stance"]) if pc["weapon_arts"]["active_stance"] != null else 0,
		"period": TimeSystem.period(),
		"clock_display": TimeSystem.display(),
		"quick_id": str(session["belt"]["slots"][int(session["belt"]["selected"])]) if session["belt"]["slots"][int(session["belt"]["selected"])] != null else "",
		"quick_qty": _belt_qty(str(session["belt"]["slots"][int(session["belt"]["selected"])])),
		"void_state": bool(pc["void"]["active"]),
		"portrait_id": "pc",
		"toast": toast_line,
		"carrying": str(session.get("world", {}).get("carrying", "")),
	}


func _pc_max_hp(pc: Dictionary) -> int:
	if typeof(pc.get("cores")) == TYPE_DICTIONARY:
		return M7Formulas.hp_max(pc["stats"], pc["cores"], M7Data.rules(), M7Cores.passives(pc["cores"]))
	return Formulas.max_hp(pc["stats"], int(pc["mana"]["level"]), Balance.data) + int(pc.get("bonus_max_hp", 0))


func _belt_qty(item_id: String) -> int:
	if item_id == "":
		return 0
	for row in session.get("inventory", []):
		if str(row.get("item_id", "")) == item_id:
			return int(row.get("qty", 0))
	return 0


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
