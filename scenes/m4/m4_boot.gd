class_name M4Boot
extends Node

## Playable valley slice. Creation reads the optional preset from data when its flag is on.

const _Chrome := preload("res://src/ui/m4_chrome.gd")

var _viewport: VirtualViewport
var _room: IsoRoom
var _menu: PauseMenu
var _chrome
var _node := "node_academy"


func _ready() -> void:
	var problem := DataIndex.validate_or_die()
	if problem != "":
		push_error(problem)
		get_tree().quit(1)
		return
	_viewport = VirtualViewport.new()
	_viewport.name = "VirtualViewport"
	add_child(_viewport)
	var hud := HudChrome.new()
	hud.name = "HudChrome"
	_viewport.hud_layer.add_child(hud)
	_menu = PauseMenu.new()
	_menu.name = "PauseMenu"
	_viewport.hud_layer.add_child(_menu)
	_chrome = _Chrome.new()
	_chrome.name = "M4Chrome"
	_chrome.mode = "creation"
	_viewport.hud_layer.add_child(_chrome)
	_viewport.pointer_moved.connect(hud.set_pointer)
	_viewport.pointer_moved.connect(_menu.set_pointer)
	_viewport.pointer_left.connect(hud.clear_pointer)
	_viewport.pointer_left.connect(_menu.clear_pointer)
	_viewport.pointer_pressed.connect(_menu.on_pointer_down)
	_viewport.clicked.connect(_on_click)
	Game.gold = int(Balance.data["economy"]["starting_gold"])
	Game.paused = true
	# TODO(UX): Which eight onboarding beat ids and what copy belong in FIELD NOTES?


func confirm_preset(index: int) -> void:
	var offered: Array = CreationCatalog.presets()
	Game.session = CreationCatalog.start_state(offered[index], Balance.data)
	_sync_clock()
	Game.paused = false
	Game.mode = "explore"
	_chrome.mode = ""
	_node = "node_academy"
	_enter_zone("academy_courtyard")
	_mark("creation")


func _enter_zone(zone_id: String) -> void:
	if _room != null:
		_room.queue_free()
		_room = null
	Game.session["location"]["zone_id"] = zone_id
	Game.zone_id = zone_id
	if zone_id.begins_with("verdant_5b"):
		Game.session.erase("runtime_density")
	elif zone_id == "verdant_5a_outer" and str(Game.session.get("runtime_density", "")) == "D1":
		pass
	_room = IsoRoom.new()
	_viewport.world.add_child(_room)
	_room.setup(DataIndex.zone(zone_id))
	Game.mode = "explore"
	SaveSystem.request_save()
	if zone_id == "whispering_ford" and not bool(Game.session["flags"]["ford_cleared"]):
		Game.mode = "combat"
	if zone_id == "academy_yard" and not CreationCatalog.yard_npc(zone_id).is_empty():
		_mark("yard_spar")


func _on_click(virtual_position: Vector2) -> void:
	if Game.paused or _room == null or _chrome.mode != "":
		return
	_room.on_click(virtual_position)


func _unhandled_input(event: InputEvent) -> void:
	if _menu != null and _menu.handle_input(event):
		return
	if not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey and event.keycode == KEY_I:
		_toggle_inventory()
		return
	if event is InputEventKey and event.keycode == KEY_C:
		_chrome.mode = "" if _chrome.mode == "notes" else "notes"
		Game.inventory_open = _chrome.mode == "notes"
		return
	if _chrome.mode == "creation" and event is InputEventKey and event.keycode == KEY_1:
		confirm_preset(0)
		return
	if _chrome.mode == "creation" and event is InputEventKey and event.keycode == KEY_4:
		confirm_preset(mini(3, CreationCatalog.presets().size() - 1))
		return
	if Game.session.is_empty():
		return
	if event is InputEventKey and event.keycode == KEY_M:
		_travel_next()
		return
	if event is InputEventKey and event.keycode == KEY_E and Game.mode != "combat":
		_interact()
		return
	if Game.mode == "combat":
		if event.keycode == KEY_Q:
			_set_power("strength")
		elif event.keycode == KEY_W:
			_set_power("defence")
		elif event.keycode == KEY_E:
			_set_power("speed")
		elif event.keycode == KEY_R:
			_toggle_stance()
		elif event.keycode == KEY_1:
			_strike()


func _toggle_inventory() -> void:
	if _chrome.mode == "inventory" or _chrome.mode == "combat_bag":
		_chrome.mode = ""
		Game.inventory_open = false
		return
	_chrome.mode = "combat_bag" if Game.mode == "combat" else "inventory"
	Game.inventory_open = Game.mode != "combat"
	_mark("inventory")


func _set_power(power: String) -> void:
	Game.session["party"][0]["active_power"] = power
	Game.active_power = power


func _toggle_stance() -> void:
	var arts: Dictionary = Game.session["party"][0]["weapon_arts"]
	var stream := int(Game.session["party"][0]["mana"]["stream_pct"])
	var next := 0 if arts["active_stance"] == null else int(arts["active_stance"])
	var opened: Dictionary = CombatRules.enter_stance(stream, next, Balance.data)
	if bool(opened["ok"]) and bool(opened["powers_off"]):
		Game.session["party"][0]["active_power"] = null
	arts["active_stance"] = next


func _strike() -> void:
	if str(Game.session["location"]["zone_id"]) != "whispering_ford":
		return
	Game.session = WorldRules.clear_ford(Game.session, Balance.data)
	Game.mode = "explore"
	_mark("ford")


func _interact() -> void:
	var zone := str(Game.session["location"]["zone_id"])
	if zone == "academy_courtyard":
		Game.session = WorldRules.rest("dorm", Game.session, Balance.data)
		_sync_clock()
		SaveSystem.request_save()
	elif zone == "crossroads":
		Game.session = WorldRules.give_free_tonic(Game.session, Balance.data)
		_mark("tonic")
	elif zone == "ley_ruins":
		_open_shrine()
	elif zone == "verdant_5b_heart":
		_open_ritual()


func _open_shrine() -> void:
	Game.session = ProgressRules.shrine_visit(Game.session, true, Balance.data)
	_chrome.mode = "ritual"
	_chrome.odds_line = "SHRINE"
	_chrome.ritual_note = _ui("attunement") if bool(Game.session.get("attuned", false)) else _ui("wall_holds")


func _open_ritual() -> void:
	SaveSystem.request_save()
	var pc: Dictionary = Game.session["party"][0]
	var odds := ProgressRules.monolith_odds(int(pc["stats"]["con"]), int(pc["stats"]["int"]), int(pc["stats"]["luk"]), int(pc["strain"]), false, true, Balance.data)
	_chrome.mode = "ritual"
	_chrome.odds_line = "ODDS %d" % int(round(odds * 100.0))
	_chrome.ritual_note = "PREPARE"
	Game.paused = true


func show_ritual_card() -> void:
	if Game.session.is_empty():
		confirm_preset(0)
	Game.session["flags"]["alpha_cleared"] = true
	Game.session["party"][0]["mana"]["level"] = 9
	Game.session["party"][0]["mana"]["xp"] = ProgressRules.xp_to_next(9)
	_open_ritual()
	Game.paused = true


func show_verdant() -> void:
	if Game.session.is_empty():
		confirm_preset(0)
	_node = "node_verdant"
	Game.session["location"]["overworld_node"] = "node_verdant"
	_enter_zone("verdant_5b_heart")
	_chrome.mode = ""
	Game.paused = false
	Game.inventory_open = false


func show_inventory(tab: int) -> void:
	if Game.session.is_empty():
		confirm_preset(0)
	Game.mode = "explore"
	_chrome.mode = "inventory"
	_chrome.tab = tab
	Game.inventory_open = true


func show_combat() -> void:
	if Game.session.is_empty():
		confirm_preset(0)
	_enter_zone("whispering_ford")
	Game.mode = "combat"
	_chrome.mode = ""
	Game.paused = false


func _travel_next() -> void:
	var graph: Dictionary = DataIndex.overworld
	for edge in graph["edges"]:
		var forward := str(edge["from"]) == _node
		var backward := str(edge["to"]) == _node
		if not forward and not backward:
			continue
		if not WorldRules.travel_open(edge, Game.session["flags"]):
			continue
		var dest := str(edge["to"]) if forward else str(edge["from"])
		if dest == _node:
			continue
		_node = dest
		var hours := int(edge["hours"])
		Game.session["calendar"]["total_minutes"] = int(Game.session["calendar"]["total_minutes"]) + hours * 60
		_sync_clock()
		var zone := str(graph["nodes"][0]["zones"][0])
		for node in graph["nodes"]:
			if str(node["id"]) == dest:
				zone = str(node["zones"][0])
		_enter_zone(zone)
		return


func _sync_clock() -> void:
	var minutes := int(Game.session["calendar"]["total_minutes"]) % 1440
	TimeSystem.set_clock(int(minutes / 60), minutes % 60)


func _mark(beat: String) -> void:
	var seen: Array = Game.session["tutorial_seen"]
	if seen.find(beat) < 0:
		seen.append(beat)


func _ui(id: String) -> String:
	for row in DataIndex.lore.get("uiLines", []):
		if str(row["id"]) == id:
			return str(row["text"])
	return ""
