class_name M4Boot
extends Node

## Playable valley slice. Keys 1-4 confirm presets. 5 opens species customization.

const _Chrome := preload("res://src/ui/m4_chrome.gd")
const _Fight := preload("res://src/m4/atb_fight.gd")
const _Roads := preload("res://src/world/overworld_map.gd")
const _Map := preload("res://src/world/tier_map.gd")
const _QuestLog := preload("res://src/ui/quest_log.gd")
const _Dialogue := preload("res://src/ui/morrowind_dialogue.gd")
const _CharCreate := preload("res://src/ui/char_create.gd")

var _viewport: VirtualViewport
var _room: IsoRoom
var _roads: OverworldMap
var _on_roads := false
var _menu: PauseMenu
var _chrome
var _node := "node_academy"
var _fight
var _board
var _combat_menu
var _ritual: Dictionary = {}
var _ritual_kind := ""
var _hold := 0.0
var _holding := false
var _beat_acc := 0.0
var _force := false
var _custom := false
var _species_i := 0
var _stat_i := 0
var _build := {"str": 1, "con": 1, "dex": 1, "int": 1, "luk": 1}
var _bag_i := 0
var _cluster_acc := 0.0
var _seen_hour := -1
var _pointer_hold := false
var _triggers: Array = []
var _gather_id := ""
var _gather_left := 0.0
var _gather_total := 1.0
var _gather_cell := Vector2i.ZERO
var _map
var _kingdom := "aquarius"
var _choice_kind := ""
var _schedules: NpcScheduleController
var _journal
var _dialogue
var _create
var _pending_use := ""
var _pending_cell := Vector2i(-1, -1)
var _hover_hint := ""
var _pointer := Vector2.ZERO


func _ready() -> void:
	boot_now()


func boot_now() -> void:
	if _chrome != null:
		return
	var problem := DataIndex.validate_or_die()
	if problem != "":
		push_error(problem)
		return
	_viewport = VirtualViewport.new()
	_viewport.name = "VirtualViewport"
	add_child(_viewport)
	_viewport.build()
	_roads = _Roads.new()
	_roads.name = "OverworldMap"
	_viewport.world.add_child(_roads)
	_roads.visible = false
	_roads.set_process(false)
	_roads.arrived.connect(_on_road_arrived)
	_roads.enter_requested.connect(_on_road_enter)
	var hud := HudChrome.new()
	hud.name = "HudChrome"
	_viewport.hud_layer.add_child(hud)
	_combat_menu = CombatMenu.new()
	_combat_menu.name = "CombatMenu"
	_viewport.hud_layer.add_child(_combat_menu)
	_menu = PauseMenu.new()
	_menu.name = "PauseMenu"
	_menu.forfeit_chosen.connect(_forfeit_fight)
	_viewport.hud_layer.add_child(_menu)
	_chrome = _Chrome.new()
	_chrome.name = "M4Chrome"
	_chrome.mode = "creation"
	_viewport.hud_layer.add_child(_chrome)
	_map = _Map.new()
	_map.name = "TierMap"
	_map.visible = false
	_map.travel_requested.connect(_fast_travel)
	_viewport.hud_layer.add_child(_map)
	_journal = _QuestLog.new()
	_journal.name = "QuestLog"
	_viewport.hud_layer.add_child(_journal)
	_dialogue = _Dialogue.new()
	_dialogue.name = "MorrowindDialogue"
	_viewport.hud_layer.add_child(_dialogue)
	_create = _CharCreate.new()
	_create.name = "CharCreate"
	_viewport.hud_layer.add_child(_create)
	_viewport.pointer_moved.connect(hud.set_pointer)
	_viewport.pointer_moved.connect(_menu.set_pointer)
	_viewport.pointer_left.connect(hud.clear_pointer)
	_viewport.pointer_left.connect(_menu.clear_pointer)
	_viewport.pointer_pressed.connect(_menu.on_pointer_down)
	_viewport.clicked.connect(_on_click)
	_viewport.pointer_moved.connect(_on_pointer)
	_viewport.pointer_moved.connect(_on_map_pointer)
	_viewport.pointer_moved.connect(_on_overlay_pointer)
	_viewport.pointer_released.connect(_on_release)
	_viewport.wheel.connect(_on_wheel)
	_viewport.pan_drag.connect(_on_pan_drag)
	_schedules = NpcScheduleController.new()
	_schedules.setup(self)
	add_child(_schedules)
	Game.gold = int(Balance.data["economy"]["starting_gold"])
	Game.paused = true
	_refresh_creation()


func _process(delta: float) -> void:
	if not _ritual.is_empty():
		_ritual_tick(delta)
		return
	if Game.paused or Game.session.is_empty():
		return
	if _fight != null and Game.mode == "combat":
		_fight.tick(delta, Balance.data)
		for event_line in _fight.events:
			Game.push_log(str(event_line))
		_fight.events.clear()
		Game.note_fight_line(str(_fight.log_line))
		_sync_fight_hp()
		_sync_fight_pose()
		if _fight.outcome == "victory":
			_on_victory()
		elif _fight.outcome == "defeat":
			_on_defeat()
		return
	_cluster_tick(delta)
	_watch_restock()
	_gather_tick(delta)


func click_at(virtual_position: Vector2) -> void:
	_on_click(virtual_position)


func pointer_down(virtual_position: Vector2) -> void:
	_on_click(virtual_position)


func pointer_up(_virtual_position: Vector2) -> void:
	_on_release(_virtual_position)


func press_key(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = true
	event.echo = false
	if key >= KEY_A and key <= KEY_Z:
		event.unicode = key
	_input(event)
	if _create != null and _create.open and key != KEY_ESCAPE:
		return
	_unhandled_input(event)


func _on_pointer(virtual_position: Vector2) -> void:
	_pointer = virtual_position
	if _room != null:
		_room.note_pointer(virtual_position)
	if _combat_menu != null and Game.mode == "combat":
		_combat_menu.hover_id = _combat_menu.hit_id(virtual_position)
		if _fight != null and _room != null:
			_fight.hover_at(_room.tile_from_virtual(virtual_position))
			if _board != null:
				_board.hover = _room.tile_from_virtual(virtual_position)
	if _room != null and (_chrome == null or str(_chrome.mode) == ""):
		_update_hover(virtual_position)
	if _chrome == null or str(_chrome.mode) == "":
		return
	_chrome.hover_id = _chrome.hit_id(virtual_position)
	_chrome.hover_point = virtual_position
	if _chrome.has_method("note_hover_item"):
		_chrome.note_hover_item(virtual_position)


func _on_map_pointer(virtual_position: Vector2) -> void:
	if _map != null and _map.visible:
		_map.set_pointer(virtual_position)


func _on_release(_virtual_position: Vector2) -> void:
	if _pointer_hold:
		_holding = false
		_pointer_hold = false


func _on_click(virtual_position: Vector2) -> void:
	if _menu != null and _menu.page() != "":
		return
	if _map != null and _map.visible:
		_map.click_at(virtual_position)
		return
	if _journal != null and _journal.open:
		_journal.click_at(virtual_position)
		return
	if _dialogue != null and _dialogue.open:
		_click_dialogue(virtual_position)
		return
	var chrome_busy := _chrome != null and str(_chrome.mode) != "" and str(_chrome.mode) != "creation"
	if not chrome_busy and _create != null and _create.open:
		if _create.click_at(virtual_position) == "confirm":
			_confirm_creation_look()
		return
	if _chrome != null and str(_chrome.mode) != "":
		var panel := Rect2(_chrome._panel_rect())
		if str(_chrome.mode) == "talk" or str(_chrome.mode) == "notes" or str(_chrome.mode) == "loot":
			if panel.has_point(virtual_position):
				_close_modal()
			return
		if str(_chrome.mode) == "ritual" and _chrome.result_shown and panel.has_point(virtual_position):
			_close_modal()
			return
		_activate(_chrome.hit_id(virtual_position))
		return
	if _on_roads and _roads != null and (_chrome == null or str(_chrome.mode) == ""):
		_roads.on_click(virtual_position)
		return
	if Game.paused or _room == null:
		return
	if Game.mode == "combat" and _fight != null:
		_combat_click(virtual_position)
		return
	if _click_world(virtual_position):
		return
	_room.on_click(virtual_position)


func confirm_preset(index: int) -> void:
	skip_to_situla(index)


func start_prologue(index: int = 0) -> void:
	var offered: Array = CreationCatalog.presets()
	if index < 0 or index >= offered.size():
		return
	_begin_prologue(CreationCatalog.start_state(offered[index], Balance.data))


func skip_to_situla(index: int = 0) -> void:
	var offered: Array = CreationCatalog.presets()
	if index < 0 or index >= offered.size():
		return
	var state: Dictionary = CreationCatalog.start_state(offered[index], Balance.data)
	PrologueRules.skip_to_situla(state)
	_begin(state)


func confirm_custom(species: String, stats: Dictionary) -> bool:
	var built: Dictionary = CreationCatalog.custom_state(species, stats, Balance.data)
	if not bool(built.get("ok", false)):
		return false
	PrologueRules.skip_to_situla(built["save"])
	_begin(built["save"])
	return true


func travel_choices() -> Array:
	var out: Array = []
	if Game.session.is_empty():
		return out
	var graph: Dictionary = DataIndex.overworld
	for edge in graph["edges"]:
		var forward := str(edge["from"]) == _node
		var backward := str(edge["to"]) == _node
		if not forward and not backward:
			continue
		if not WorldRules.travel_open(edge, Game.session["flags"]):
			continue
		var dest := str(edge["to"] if forward else edge["from"])
		if dest == _node:
			continue
		out.append({"dest": dest, "hours": int(edge["hours"]), "label": _node_name(dest)})
	return out


func travel_to(index: int) -> bool:
	var choices := travel_choices()
	if index < 0 or index >= choices.size():
		return false
	var choice: Dictionary = choices[index]
	_node = str(choice["dest"])
	Game.session["calendar"]["total_minutes"] = int(Game.session["calendar"]["total_minutes"]) + int(choice["hours"]) * 60
	_sync_clock()
	_close_modal()
	_enter_zone(_zone_for_node(_node), true)
	return true


func shop_buy(item_id: String) -> bool:
	if Game.session.is_empty():
		return false
	var bought: Dictionary = WorldRules.buy(Game.session, item_id, Balance.data)
	if not bool(bought.get("ok", false)):
		return false
	Game.session = bought
	_refresh_shop()
	return true


func shop_sell(item_id: String) -> bool:
	if Game.session.is_empty():
		return false
	var sold: Dictionary = WorldRules.sell(Game.session, item_id, Balance.data)
	if not bool(sold.get("ok", false)):
		return false
	Game.session = sold
	_refresh_shop()
	return true


func save_slot(slot: int) -> bool:
	return SaveSystem.request_save(slot)


func load_slot(slot: int) -> bool:
	if not SaveSystem.request_load(slot):
		return false
	_rebuild_from_session()
	return true


func handle_esc() -> bool:
	if not _ritual.is_empty():
		var result: Dictionary = ProgressRules.ritual_esc(_ritual)
		if bool(result.get("ignored", false)):
			return true
		_close_ritual()
		return true
	if Game.log_expanded:
		Game.log_expanded = false
		return true
	if _map != null and _map.visible:
		_map.close_map()
		Game.inventory_open = false
		return true
	if _journal != null and _journal.open:
		_journal.close_log()
		return true
	if str(_chrome.mode) == "inventory" or str(_chrome.mode) == "combat_bag":
		_close_modal()
		return true
	if _dialogue != null and _dialogue.open:
		_close_dialogue()
		return true
	if _create != null and _create.open:
		return true
	if _chrome.mode == "creation":
		return true
	if _chrome.mode != "":
		_close_modal()
		return true
	if Game.mode == "combat" and _fight != null and _fight.close_menu():
		return true
	if _on_roads:
		_hide_roads()
		return true
	return false


func arrive(cell: Vector2i) -> void:
	if Game.session.is_empty() or _room == null or Game.mode == "combat":
		return
	_mark("beat_walk")
	if _apply_exit(cell):
		return
	var enc := _encounter_at(cell)
	if enc != "":
		_start_fight(enc)
		return
	if _pending_use != "" and (cell == _pending_cell or _adjacent(cell, _pending_cell)):
		_resolve_pending()


func show_inventory(tab: int) -> void:
	if Game.session.is_empty():
		confirm_preset(0)
	if Game.mode == "combat":
		_chrome.mode = "combat_bag"
		Game.inventory_open = false
	else:
		_chrome.mode = "inventory"
		Game.inventory_open = true
	_chrome.tab = tab
	_refresh_bag()


func show_combat() -> void:
	if Game.session.is_empty():
		confirm_preset(0)
	_node = "node_ford"
	_enter_zone("whispering_ford", true)
	if not bool(Game.session["flags"].get("ford_cleared", false)):
		_start_fight("enc_ford_bandit_bridge")


func show_verdant() -> void:
	if Game.session.is_empty():
		confirm_preset(0)
	_node = "node_verdant"
	Game.session["location"]["overworld_node"] = "node_verdant"
	_enter_zone("verdant_5b_heart", true)
	_chrome.mode = ""
	Game.paused = false


func show_ritual_card() -> void:
	if Game.session.is_empty():
		confirm_preset(0)
	Game.session["flags"]["alpha_cleared"] = true
	Game.session["party"][0]["mana"]["level"] = 9
	Game.session["party"][0]["mana"]["xp"] = ProgressRules.xp_to_next(9)
	Game.session["party"][0]["breakthrough"]["retry_locked"] = false
	_node = "node_verdant"
	_enter_zone("verdant_5b_heart", false)
	_begin_monolith()


func _begin(state: Dictionary) -> void:
	Game.session = state
	_sync_clock()
	Game.paused = false
	Game.mode = "explore"
	_custom = false
	_chrome.custom = false
	_chrome.result_shown = false
	_chrome.mode = ""
	if _create != null and _create.open and PrologueRules.stage(state) != "v1":
		_create.close_panel()
	AquariusRules.ensure(Game.session)
	PrologueRules.ensure(Game.session)
	Game.session["world"]["starting_kingdom"] = _kingdom
	var zone_id := str(Game.session["location"].get("zone_id", "situla"))
	_node = "node_situla"
	_enter_zone(zone_id, true)
	_mark("beat_walk")
	if PrologueRules.stage(Game.session) == "v1" and not bool(Game.session["world"].get("prologue_created", false)):
		_open_char_create()


func _begin_prologue(state: Dictionary) -> void:
	PrologueRules.begin(state)
	if typeof(state.get("party")) == TYPE_ARRAY and not state["party"].is_empty():
		_refill_mana(state["party"][0])
	_begin(state)


func _enter_zone(zone_id: String, autosave: bool) -> void:
	_fight = null
	_gather_id = ""
	_gather_left = 0.0
	_on_roads = false
	if _roads != null:
		_roads.visible = false
		_roads.set_process(false)
	if _room != null:
		_room.queue_free()
		_room = null
	Game.session["location"]["zone_id"] = zone_id
	Game.session["location"]["mode"] = "exploration"
	Game.zone_id = zone_id
	if not Game.session.is_empty():
		Game.session = PlantRules.refresh_map(Game.session, zone_id)
	AquariusRules.visit(Game.session, zone_id)
	ImmersionRules.note_zone(Game.session, zone_id)
	if zone_id == "situla" or zone_id.begins_with("saint_caelum"):
		Game.session["location"]["last_hub"] = "node_situla"
		Game.session["location"]["overworld_node"] = "node_situla"
		_node = "node_situla"
	elif zone_id == "sadalsuud":
		Game.session["location"]["last_hub"] = "node_sadalsuud"
		Game.session["location"]["overworld_node"] = "node_sadalsuud"
		_node = "node_sadalsuud"
	elif zone_id == "reed_flats":
		Game.session["location"]["overworld_node"] = "node_reed_flats"
		_node = "node_reed_flats"
	elif zone_id == "canal_road":
		Game.session["location"]["overworld_node"] = "node_canal_road"
		_node = "node_canal_road"
	elif zone_id == "academy_courtyard":
		Game.session["location"]["last_hub"] = "node_academy"
		Game.session["location"]["overworld_node"] = "node_academy"
		_node = "node_academy"
	elif zone_id == "crossroads":
		Game.session["location"]["last_hub"] = "node_crossroads"
		Game.session["location"]["overworld_node"] = "node_crossroads"
		_node = "node_crossroads"
	if zone_id == "verdant_5b_heart":
		Game.session.erase("runtime_density")
	_room = IsoRoom.new()
	_viewport.world.add_child(_room)
	_room.setup(DataIndex.zone(zone_id))
	_room.stepped.connect(arrive)
	_place_people(zone_id)
	if _schedules != null:
		_schedules.on_zone_entered(zone_id)
	_stamp_live_solids()
	Game.mode = "explore"
	if autosave:
		SaveSystem.request_save()
	if zone_id == "verdant_5a_outer":
		_mark("beat_cluster")
	_after_zone_enter(zone_id)


func _rebuild_from_session() -> void:
	_node = str(Game.session["location"].get("overworld_node", "node_academy"))
	_sync_clock()
	Game.mode = "explore"
	Game.paused = false
	_close_modal()
	_enter_zone(str(Game.session["location"]["zone_id"]), false)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if _create != null and _create.open:
			var result := str(_create.handle_event(event))
			if result == "confirm":
				_confirm_creation_look()
			if result != "" and get_viewport() != null:
				get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event is InputEventKey and event.pressed and _is_section_key(event):
		Game.toggle_log()
		return
	if Game.log_expanded and event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE:
			Game.log_expanded = false
			return
		if event.keycode == KEY_UP or event.keycode == KEY_PAGEUP:
			Game.scroll_log(1)
			return
		if event.keycode == KEY_DOWN or event.keycode == KEY_PAGEDOWN:
			Game.scroll_log(-1)
			return
	if event is InputEventKey and event.keycode == KEY_ESCAPE:
		if event.pressed and handle_esc():
			return
		if _menu != null and _menu.page() == "" and handle_esc():
			return
	if _menu != null and _menu.page() != "" :
		_menu.handle_input(event)
		return
	if _menu != null and _menu.handle_input(event):
		return
	if not (event is InputEventKey) or not event.pressed:
		if event is InputEventKey and not event.pressed and (event.keycode == KEY_ENTER or event.keycode == KEY_SPACE):
			_holding = false
		return
	var key: Key = event.keycode
	if _map != null and _map.visible:
		_map.handle_key(key)
		return
	if _journal != null and _journal.open:
		_journal.handle_key(key)
		return
	if _create != null and _create.open:
		if _create.handle_key(key) == "confirm":
			_confirm_creation_look()
		return
	if key == KEY_J and _can_open_window() and Game.mode != "combat":
		_open_game_tab(GameWindow.TAB_QUESTS)
		return
	if _dialogue != null and _dialogue.open:
		_dialogue.handle_key(key)
		if not _dialogue.open:
			_close_dialogue()
		return
	if _chrome.mode == "creation":
		_creation_key(key)
		return
	if Game.session.is_empty():
		return
	if _is_move_key(key) and Game.mode != "combat" and str(_chrome.mode) == "":
		_pending_use = ""
		_pending_cell = Vector2i(-1, -1)
	if key == KEY_P and _can_open_window():
		_open_game_tab(GameWindow.TAB_TEAM)
		return
	if key == KEY_TAB and _can_open_window():
		_toggle_inventory()
		return
	if key == KEY_K and _can_open_window() and Game.mode != "combat":
		_open_game_tab(GameWindow.TAB_ABILITIES)
		return
	if key == KEY_L and _can_open_window() and Game.mode != "combat":
		_open_game_tab(GameWindow.TAB_SKILLS)
		return
	if key == KEY_I and _can_open_window():
		_open_game_tab(GameWindow.TAB_INVENTORY)
		return
	if key == KEY_C and _can_open_window():
		_open_game_tab(GameWindow.TAB_STATUS)
		return
	if _on_roads and str(_chrome.mode) == "":
		_road_key(key)
		return
	if _chrome.mode == "inventory" or _chrome.mode == "combat_bag":
		_bag_key(key)
		return
	if _chrome.mode == "talk" or _chrome.mode == "loot":
		if key == KEY_ENTER or key == KEY_SPACE or key == KEY_E or key == KEY_ESCAPE:
			_close_modal()
		return
	if _chrome.mode == "choice" or _chrome.mode == "story_choice":
		if key == KEY_1 or key == KEY_2 or key == KEY_3 or key == KEY_4 or key == KEY_5:
			_resolve_choice(key - KEY_1)
		elif key == KEY_UP or key == KEY_DOWN:
			_nudge_list(_chrome.lines.size(), 1 if key == KEY_DOWN else -1)
		elif key == KEY_ENTER:
			_resolve_choice(int(_chrome.tab))
		return
	if _chrome.mode == "notes":
		if key == KEY_ENTER or key == KEY_SPACE or key == KEY_C:
			_close_modal()
		return
	if _chrome.mode == "ritual" and _ritual.is_empty():
		if key == KEY_ENTER or key == KEY_SPACE:
			_close_modal()
		return
	if _chrome.mode == "travel" and key == KEY_ENTER:
		travel_to(_chrome.tab)
		return
	if _chrome.mode == "travel" and (key == KEY_UP or key == KEY_DOWN):
		_nudge_list(travel_choices().size(), 1 if key == KEY_DOWN else -1)
		return
	if _chrome.mode == "shop" and key == KEY_ENTER:
		_buy_selected()
		return
	if _chrome.mode == "shop" and (key == KEY_UP or key == KEY_DOWN):
		_nudge_list(WorldRules.shop_goods().size(), 1 if key == KEY_DOWN else -1)
		return
	if not _ritual.is_empty():
		if key == KEY_F and str(_ritual.get("phase", "")) == "prepare":
			_force = not _force
			_chrome.ritual_note = "FORCE" if _force else "PREPARE"
		elif key == KEY_ENTER or key == KEY_SPACE:
			_holding = true
		return
	if key == KEY_M:
		_open_map()
		return
	if key == KEY_H:
		if not Game.session.is_empty():
			Game.session["world"]["tracker_hidden"] = not bool(Game.session["world"].get("tracker_hidden", false))
		return
	if (key == KEY_E or key == KEY_SPACE or key == KEY_ENTER) and Game.mode != "combat":
		_interact()
		return
	if key == KEY_HOME:
		if _room != null:
			_room.recenter_camera()
		return
	if key == KEY_F:
		if event.shift_pressed:
			_cycle_belt()
		else:
			_use_belt()
		return
	if key == KEY_F8:
		enter_asset_vault()
		return
	if Game.mode != "combat":
		return
	if _fight == null:
		return
	if key == KEY_1:
		_fight.open_menu("attack")
	elif key == KEY_2:
		_fight.open_menu("defence")
	elif key == KEY_3:
		_fight.open_menu("runes")
	elif key == KEY_4:
		_fight.wait_turn()
		_sync_fight_hp()
	elif key == KEY_ENTER or key == KEY_SPACE:
		_holding = true


func _creation_key(key: Key) -> void:
	if key == KEY_6:
		start_prologue(0)
		return
	if key == KEY_7:
		skip_to_situla(0)
		return
	if not _custom and key == KEY_1:
		start_prologue(0)
	elif not _custom and key == KEY_2:
		start_prologue(1)
	elif not _custom and key == KEY_3:
		start_prologue(2)
	elif not _custom and key == KEY_4:
		start_prologue(3)
	elif key == KEY_5:
		_custom = true
		_build = {"str": 1, "con": 1, "dex": 1, "int": 1, "luk": 1}
		_refresh_creation()
	elif _custom and key == KEY_S:
		var species: Array = CreationCatalog.customize()["species"]
		_species_i = (_species_i + 1) % species.size()
		_refresh_creation()
	elif _custom and key == KEY_UP:
		_stat_i = maxi(0, _stat_i - 1)
		_refresh_creation()
	elif _custom and key == KEY_DOWN:
		_stat_i = mini(4, _stat_i + 1)
		_refresh_creation()
	elif _custom and (key == KEY_LEFT or key == KEY_RIGHT):
		_nudge_stat(1 if key == KEY_RIGHT else -1)
	elif _custom and key == KEY_ENTER:
		var species_name := str(CreationCatalog.customize()["species"][_species_i])
		confirm_custom(species_name, _build)


func _nudge_stat(dir: int) -> void:
	var keys := ["str", "con", "dex", "int", "luk"]
	var key := str(keys[_stat_i])
	var nxt := int(_build[key]) + dir
	if nxt < int(Balance.data["creation"]["stat_min"]) or nxt > int(Balance.data["creation"]["stat_max_at_create"]):
		return
	_build[key] = nxt
	_refresh_creation()


func _bag_key(key: Key) -> void:
	var tabs := 2 if _chrome.mode == "combat_bag" else GameWindow.TAB_COUNT
	if key == KEY_RIGHT:
		_chrome.tab = (_chrome.tab + 1) % tabs if _chrome.mode != "combat_bag" else (GameWindow.TAB_STATUS if _chrome.tab == GameWindow.TAB_INVENTORY else GameWindow.TAB_INVENTORY)
	elif key == KEY_LEFT:
		_chrome.tab = (_chrome.tab + GameWindow.TAB_COUNT - 1) % GameWindow.TAB_COUNT if _chrome.mode != "combat_bag" else (GameWindow.TAB_STATUS if _chrome.tab == GameWindow.TAB_INVENTORY else GameWindow.TAB_INVENTORY)
	elif key == KEY_UP:
		_bag_i = maxi(0, _bag_i - 1)
	elif key == KEY_DOWN:
		_bag_i = mini(_bag_limit(), _bag_i + 1)
	elif key == KEY_ENTER or key == KEY_E:
		_use_selected_item()
	elif _chrome.tab == GameWindow.TAB_INVENTORY and key >= KEY_1 and key <= KEY_3:
		_assign_belt(key - KEY_1)
	var direct := GameWindow.tab_for_key(key)
	if direct >= 0 and _chrome.mode == "inventory":
		_chrome.tab = direct
	_refresh_bag()


func _assign_belt(slot: int) -> void:
	var items: Array = Game.session["inventory"]
	if _bag_i < 0 or _bag_i >= items.size():
		return
	Game.session["belt"]["slots"][slot] = str(items[_bag_i]["item_id"])
	Game.session["belt"]["selected"] = slot


func _toggle_inventory() -> void:
	if _chrome.mode == "inventory" or _chrome.mode == "combat_bag":
		_close_modal()
		return
	show_inventory(GameWindow.TAB_INVENTORY)
	_mark("beat_inventory")


func _toggle_status() -> void:
	_open_game_tab(GameWindow.TAB_STATUS)


func _can_open_window() -> bool:
	if Game.session.is_empty():
		return false
	if _create != null and _create.open:
		return false
	if _dialogue != null and _dialogue.open:
		return false
	var mode := str(_chrome.mode)
	return mode == "" or mode == "inventory" or mode == "combat_bag"


func _open_game_tab(tab: int) -> void:
	if Game.session.is_empty() or not _ritual.is_empty():
		return
	if _dialogue != null and _dialogue.open:
		_close_dialogue()
	if _journal != null and _journal.open:
		_journal.close_log()
	var open: bool = (_chrome.mode == "inventory" or _chrome.mode == "combat_bag") and int(_chrome.tab) == tab
	if open:
		_close_modal()
		return
	show_inventory(tab)


func _set_power(power: String) -> void:
	if _powers_blocked():
		return
	Game.session["party"][0]["active_power"] = power
	Game.active_power = power
	if _fight != null:
		_fight.set_power(power)
	_mark("beat_powers")


func _powers_blocked() -> bool:
	var arts: Dictionary = Game.session["party"][0]["weapon_arts"]
	if arts["active_stance"] == null:
		return false
	var opened: Dictionary = CombatRules.enter_stance(int(Game.session["party"][0]["mana"]["stream_pct"]), int(arts["active_stance"]), Balance.data)
	return bool(opened.get("powers_off", false))


func _toggle_stance() -> void:
	if not _primer_known():
		return
	var arts: Dictionary = Game.session["party"][0]["weapon_arts"]
	var stream := int(Game.session["party"][0]["mana"]["stream_pct"])
	if arts["active_stance"] != null:
		arts["active_stance"] = null
		if Game.session["party"][0]["active_power"] == null:
			Game.session["party"][0]["active_power"] = "strength"
		return
	var opened: Dictionary = CombatRules.enter_stance(stream, 0, Balance.data)
	if not bool(opened.get("ok", false)):
		return
	arts["active_stance"] = 0
	arts["equipped_id"] = "wa_forge_god"
	if bool(opened.get("powers_off", false)):
		Game.session["party"][0]["active_power"] = null


func _primer_known() -> bool:
	for row in Game.session["party"][0]["weapon_arts"]["learned"]:
		if str(row.get("weapon_art_id", "")) == "wa_forge_god":
			return true
	return false


func _use_belt() -> void:
	var slots: Array = Game.session["belt"]["slots"]
	var selected := int(Game.session["belt"]["selected"])
	if slots[selected] == null:
		return
	var used: Dictionary = WorldRules.use_item(Game.session, str(slots[selected]), Game.mode == "combat", Balance.data)
	if not bool(used.get("ok", false)):
		return
	Game.session = used
	if not WorldRules._has_item(Game.session, str(slots[selected])):
		Game.session["belt"]["slots"][selected] = null
	if _fight != null:
		_fight.units[0]["atb"] = maxf(0.0, float(_fight.units[0]["atb"]) - float(used.get("atb_cost", 0.0)) * 100.0)
		_fight.units[0]["hp"] = int(Game.session["party"][0]["hp"])
	_mark("beat_belt")


func _cycle_belt() -> void:
	var selected := int(Game.session["belt"]["selected"])
	Game.session["belt"]["selected"] = (selected + 1) % 3


func _interact() -> void:
	if _room == null:
		return
	var origin := _room.cell()
	var spots: Array = [origin]
	for delta in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		spots.append(origin + delta)
	for spot in spots:
		if _apply_building_door(spot):
			return
		if _apply_exit(spot):
			return
		var enc := _encounter_at(spot)
		if enc != "":
			_start_fight(enc)
			return
		if _schedules != null:
			var live := _schedules.npc_at(spot)
			if not live.is_empty() and bool(live.get("visible", false)):
				_talk_scheduled(live)
				return
		var ch := _room.char_at(spot)
		if _schedules != null and _schedules.is_home_glyph(str(Game.session["location"]["zone_id"]), spot):
			continue
		if _search_container_at(spot):
			return
		if ch != "" and ch != "." and ch != "," and _apply_char(ch, spot):
			return
		if _talk_parish_at(spot):
			return
		if _use_parish_prop(spot):
			return
	if Game.session.is_empty():
		return
	var node := PlantRules.nearest(str(Game.session["location"]["zone_id"]), origin)
	if not node.is_empty():
		_try_gather(node)


func _apply_building_door(cell: Vector2i) -> bool:
	if Game.session.is_empty():
		return false
	var zone_id := str(Game.session["location"]["zone_id"])
	if AquariusRules.is_interior(zone_id):
		if _room != null and _room.char_at(cell) == "X":
			_leave_interior()
			return true
		return false
	var building := AquariusRules.building_at_door(zone_id, cell)
	if building.is_empty() or str(building.get("interior_zone", "")) == "":
		return false
	_enter_interior(building)
	return true


func _enter_interior(building: Dictionary) -> void:
	AquariusRules.ensure(Game.session)
	var here := _room.cell() if _room != null else Vector2i(int(building.get("return_x", 1)), int(building.get("return_y", 1)))
	Game.session["world"]["interior_return"] = {
		"zone_id": str(building.get("exterior_zone", "")),
		"building_id": str(building.get("id", "")),
		"x": int(building.get("return_x", here.x)),
		"y": int(building.get("return_y", here.y)),
	}
	_enter_zone(str(building["interior_zone"]), true)


func _leave_interior() -> void:
	AquariusRules.ensure(Game.session)
	var back: Dictionary = Game.session["world"].get("interior_return", {})
	var zone_id := str(back.get("zone_id", "situla"))
	_enter_zone(zone_id, true)
	if _room != null:
		_room.warp_to(Vector2i(int(back.get("x", 12)), int(back.get("y", 12))))
	Game.session["world"]["interior_return"] = {}


func _apply_exit(cell: Vector2i) -> bool:
	var zone: Dictionary = DataIndex.zone(str(Game.session["location"]["zone_id"]))
	for exit_row in zone.get("exits", []):
		if int(exit_row.get("x", -1)) != cell.x or int(exit_row.get("y", -1)) != cell.y:
			continue
		var dest := str(exit_row.get("to", ""))
		if dest == "interior:exit":
			_leave_interior()
			return true
		if dest.begins_with("zone:"):
			var zone_id := dest.trim_prefix("zone:")
			if zone_id == InteractRules.vault_zone_id() and not bool(Game.session["world"].get("debug_vault", false)):
				Game.show_toast(str(InteractRules.doc().get("copy", {}).get("vault_locked", "The vault stays sealed.")))
				return true
			if str(exit_row.get("id", "")) == "retreat_to_outer":
				Game.session = WorldRules.retreat_heart(Game.session)
			if str(Game.session["location"]["zone_id"]) == "saint_caelum" and zone_id == "situla":
				if PrologueRules.in_prologue(Game.session) or (PrologueRules.stage(Game.session) == "aftermath" and not PrologueRules.has_medallion(Game.session)):
					_open_dialogue("aldric")
					if _dialogue != null and _dialogue.open:
						_dialogue.transcript.append({"speaker": "Father Aldric", "text": "Not yet. Stay with the parish until the day's work is done, and we will talk about the south road after."})
						_dialogue.queue_redraw()
					return true
			if zone_id == "saint_caelum" and PrologueRules.stage(Game.session) == "woods" and PrologueRules.firewood_ready(Game.session):
				PrologueRules.begin_aftermath(Game.session)
			_fade_to_zone(zone_id)
			return true
		if dest.begins_with("overworld:"):
			Game.session = WorldRules.extract_adaptation(Game.session, "to_overworld", Balance.data)
			_node = dest.trim_prefix("overworld:")
			Game.session["location"]["overworld_node"] = _node
			_show_roads()
			return true
	return false


func _apply_char(ch: String, cell: Vector2i) -> bool:
	var zone := str(Game.session["location"]["zone_id"])
	if ch == "D" and zone == "academy_courtyard":
		Game.session = WorldRules.rest("dorm", Game.session, Balance.data)
		_sync_clock()
		_snap_schedules()
		SaveSystem.request_save()
		return true
	if ch == "I" and zone == "crossroads":
		Game.session = WorldRules.rest("inn", Game.session, Balance.data)
		_sync_clock()
		_snap_schedules()
		SaveSystem.request_save()
		return true
	if ch == "K" and zone == "crossroads":
		Game.session = WorldRules.give_free_tonic(Game.session, Balance.data)
		_open_shop()
		return true
	if ch == "R" and zone == "crossroads":
		Game.session = WorldRules.rest("shrine", Game.session, Balance.data)
		return true
	if ch == "R" and zone == "ley_ruins":
		_begin_shrine()
		return true
	if ch == "O":
		_show_roads()
		return true
	if ch == "M" and zone == "verdant_5b_heart":
		_begin_monolith()
		return true
	if ch == "A" and zone == "verdant_5b_heart" and not bool(Game.session["flags"].get("alpha_cleared", false)):
		_start_fight("enc_verdant_alpha")
		return true
	if ch == "Y" and zone == "academy_yard":
		_talk(CreationCatalog.yard_npc(zone).get("lines", []))
		return true
	if ch == "C" and zone == "ley_ruins":
		_learn_primer()
		return true
	if ch == "N" and not AquariusRules.is_aquarius_zone(zone):
		_mark("beat_cluster")
		var note := str(DataIndex.zone(zone).get("scout_note", ""))
		_talk(note.split("\n"))
		return true
	if AquariusRules.is_aquarius_zone(zone):
		if _schedules != null and _schedules.is_home_glyph(zone, cell):
			return false
		if zone == "situla" and ch in ["W", "M"]:
			return false
		return _apply_aquarius(ch, zone)
	if zone == "academy_courtyard" and cell == Vector2i(12, 10):
		_talk(CreationCatalog.lore_lines(["ouranos_1", "ouranos_2"]))
		return true
	if zone == "academy_yard" and cell == Vector2i(17, 16):
		_talk(CreationCatalog.yard_npc(zone).get("lines", []))
		return true
	return false


func _learn_primer() -> void:
	var arts: Dictionary = Game.session["party"][0]["weapon_arts"]
	if not _primer_known():
		arts["learned"].append({"weapon_art_id": "wa_forge_god", "highest_stance": 0})
	arts["equipped_id"] = "wa_forge_god"
	WorldRules._add_item(Game.session, "manual_forge_god", 1)


func _start_fight(encounter_id: String) -> void:
	if encounter_id == "":
		return
	if Game.mode == "combat" and _fight != null and str(_fight.outcome) == "":
		return
	M7Loadout.ensure(Game.session["party"][0])
	_fight = _Fight.new()
	if encounter_id == "enc_verdant_alpha":
		_fight.setup_alpha(Game.session["party"][0], Balance.data)
	else:
		_fight.setup_encounter(encounter_id, Game.session["party"][0], Balance.data)
	if _room != null:
		var size: Vector2i = _room.map_size()
		_fight.bind_map(size.x, size.y, Callable(_room, "can_walk"))
		_fight.place_player(_room.cell())
		_clear_board()
		_board = CombatBoard.new()
		_board.name = "CombatBoard"
		_room.add_child(_board)
		_board.setup(_fight, _room)
		_room.clear_kind("foe")
		_room.clear_kind("banner")
	if _combat_menu != null:
		_combat_menu.bind(_fight)
	Game.mode = "combat"
	_chrome.mode = ""
	Game.push_log("FIGHT START")
	if _fight != null and _fight.units.size() > 1:
		Game.push_log(str(_fight.units[1].get("name", "FOE")))
	if encounter_id == "enc_ford_bandit_bridge":
		_mark("beat_ford")


func _combat_click(virtual_position: Vector2) -> void:
	if _combat_menu != null:
		var hit: String = _combat_menu.hit_id(virtual_position)
		if hit == "attack" or hit == "defence" or hit == "runes" or hit == "wait":
			_fight.open_menu(hit)
			_sync_fight_hp()
			return
		if hit.begins_with("entry_"):
			_fight.choose_entry(int(hit.trim_prefix("entry_")))
			_sync_fight_hp()
			return
	if _room == null:
		return
	_fight.click_tile(_room.tile_from_virtual(virtual_position))
	_sync_fight_hp()
	_sync_fight_pose()


func _sync_fight_pose() -> void:
	if _fight == null or _room == null or _fight.units.is_empty():
		return
	var unit: Dictionary = _fight.units[0]
	_room.set_combat_pose(Vector2i(int(unit["x"]), int(unit["y"])), str(unit["facing"]))


func _clear_board() -> void:
	if _board != null and is_instance_valid(_board):
		_board.queue_free()
	_board = null
	if _room != null:
		var grid := _room.get_node_or_null("CombatGroundGrid")
		if grid != null:
			grid.queue_free()
	if _combat_menu != null:
		_combat_menu.bind(null)


func _refill_mana(pc: Dictionary) -> void:
	M7Loadout.ensure(pc)
	pc["mana_reserve_max"] = M7Formulas.mana_max(pc["stats"], pc["cores"], M7Data.rules(), float(pc.get("mastery", 0.0)))
	pc["mana_reserve"] = int(pc["mana_reserve_max"])


func _sync_fight_hp() -> void:
	if _fight == null or _fight.units.is_empty():
		return
	_fight.sync_player(Game.session["party"][0])


func _on_victory() -> void:
	var zone := str(Game.session["location"]["zone_id"])
	if _fight != null:
		_fight.sync_player(Game.session["party"][0])
		var pc: Dictionary = Game.session["party"][0]
		var gained := int(M7Data.rules().get("victory_core_xp", 40))
		pc["cores"] = M7Cores.grant_xp(pc.get("cores", M7Cores.fresh(4)), gained, M7Data.rules())
		Game.push_log("+%d XP" % gained)
		var enemy_pr := 0
		if _fight.units.size() > 1:
			enemy_pr = M7Formulas.power_rating(_fight.units[1].get("cores", {}))
		var mastery_gain := M7Mastery.grant_combat(pc, enemy_pr, M7Data.rules(), zone == "academy_yard")
		if mastery_gain > 0.0:
			Game.push_log("+%s MASTERY" % str(snapped(mastery_gain, 0.1)))
		Game.push_log("VICTORY")
		_refill_mana(pc)
	_clear_board()
	_fight = null
	Game.mode = "explore"
	if zone == "whispering_ford":
		Game.session = WorldRules.clear_ford(Game.session, Balance.data)
	elif zone == "reed_flats":
		AquariusRules.mark_flats_cleared(Game.session)
		Game.session["flags"]["reed_flats_cleared"] = true
	elif zone == "situla":
		Game.session["flags"]["situla_wolf_cleared"] = true
		var cleared: Array = Game.session["world"].get("encounters_cleared", [])
		if "enc_situla_wolf" not in cleared:
			cleared.append("enc_situla_wolf")
		Game.session["world"]["encounters_cleared"] = cleared
	elif zone == "verdant_5b_heart":
		Game.session["flags"]["alpha_cleared"] = true
		Game.session["world"]["combat_wins_in_5a"] = int(Game.session["world"].get("combat_wins_in_5a", 0))
	_mark("beat_strain")
	_refresh_fights()
	_snap_schedules()


func _on_defeat() -> void:
	_clear_board()
	_fight = null
	Game.session = WorldRules.defeat(Game.session, Balance.data)
	if not Game.session.is_empty():
		_refill_mana(Game.session["party"][0])
	Game.mode = "explore"
	_node = str(Game.session["location"]["overworld_node"])
	_enter_zone(str(Game.session["location"]["zone_id"]), true)


func _begin_shrine() -> void:
	var pc: Dictionary = Game.session["party"][0]
	var odds := ProgressRules.shrine_odds(int(pc["stats"]["int"]), int(pc["stats"]["luk"]), Balance.data)
	_ritual_kind = "shrine"
	_force = false
	_hold = 0.0
	_beat_acc = 0.0
	_holding = false
	_ritual = ProgressRules.ritual_new()
	_chrome.mode = "ritual"
	_chrome.odds_line = "ODDS %d" % int(round(odds * 100.0))
	_chrome.ritual_note = "PREPARE"
	Game.paused = true
	_mark("beat_wall")


func _begin_monolith() -> void:
	var pc: Dictionary = Game.session["party"][0]
	if not bool(Game.session["flags"].get("alpha_cleared", false)):
		_talk(["The beast still stands."])
		return
	if not ProgressRules.preconditions(Game.session, true, Balance.data):
		_talk([_ui("wall_holds")])
		return
	SaveSystem.request_save()
	var pity := float(pc["breakthrough"].get("pity_bonus", 0.0))
	var odds := ProgressRules.monolith_odds(int(pc["stats"]["con"]), int(pc["stats"]["int"]), int(pc["stats"]["luk"]), int(pc["strain"]), false, true, Balance.data, _force, pity)
	_ritual_kind = "monolith"
	_hold = 0.0
	_beat_acc = 0.0
	_holding = false
	_ritual = ProgressRules.ritual_new()
	_chrome.mode = "ritual"
	_chrome.odds_line = "ODDS %d" % int(round(odds * 100.0))
	_chrome.ritual_note = "PREPARE"
	Game.paused = true
	_mark("beat_wall")


func _ritual_tick(delta: float) -> void:
	if str(_ritual.get("phase", "")) == "prepare" and _holding:
		_hold += delta
		_ritual = ProgressRules.ritual_hold(_ritual, _hold, Balance.data)
		_chrome.ritual_note = "PREPARE"
	elif str(_ritual.get("phase", "")) == "ritual":
		_beat_acc += delta
		if _beat_acc >= 1.2:
			_beat_acc = 0.0
			_ritual = ProgressRules.ritual_beat(_ritual)
			_chrome.ritual_note = "BEAT %d" % int(_ritual.get("beats", 0))
			if str(_ritual.get("phase", "")) == "payoff":
				_resolve_ritual()


func _resolve_ritual() -> void:
	var pc: Dictionary = Game.session["party"][0]
	if _ritual_kind == "shrine":
		var odds := ProgressRules.shrine_odds(int(pc["stats"]["int"]), int(pc["stats"]["luk"]), Balance.data)
		var success := _roll() <= odds
		Game.session = ProgressRules.shrine_visit(Game.session, success, Balance.data)
		_chrome.ritual_note = _ui("attunement") if bool(Game.session.get("attuned", false)) and success else (_ui("wall_holds") if not success else "AURA")
	else:
		var pity := float(pc["breakthrough"].get("pity_bonus", 0.0))
		var odds := ProgressRules.monolith_odds(int(pc["stats"]["con"]), int(pc["stats"]["int"]), int(pc["stats"]["luk"]), int(pc["strain"]), false, true, Balance.data, _force, pity)
		if _roll() <= odds:
			Game.session = ProgressRules.apply_success(Game.session, Balance.data, [])
			_chrome.ritual_note = "LEVEL 10"
		else:
			Game.session = ProgressRules.apply_failure(Game.session, Balance.data)
			_chrome.ritual_note = _ui("wall_holds")
	_ritual = {}
	_chrome.result_shown = true
	Game.paused = false


func _roll() -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Game.session.get("rng_seed", 1)) + int(Game.session["party"][0]["breakthrough"].get("attempts", 0))
	return rng.randf()


func _close_ritual() -> void:
	_ritual = {}
	_holding = false
	_pointer_hold = false
	_chrome.result_shown = false
	_chrome.mode = ""
	Game.paused = false


func _activate(id: String) -> void:
	if id == "close" or id == "dismiss":
		_close_modal()
		return
	if _chrome.mode == "talk" or _chrome.mode == "notes" or _chrome.mode == "loot":
		_close_modal()
		return
	if _chrome.mode == "creation":
		_activate_creation(id)
	elif _chrome.mode == "travel" and id.begins_with("row_"):
		travel_to(int(id.trim_prefix("row_")))
	elif (_chrome.mode == "choice" or _chrome.mode == "story_choice") and id.begins_with("row_"):
		_resolve_choice(int(id.trim_prefix("row_")))
	elif _chrome.mode == "shop" and id.begins_with("row_"):
		_chrome.tab = int(id.trim_prefix("row_"))
		_buy_selected()
	elif _chrome.mode == "inventory" or _chrome.mode == "combat_bag":
		_activate_bag(id)
	elif _chrome.mode == "ritual":
		if id == "hold" and not _chrome.result_shown:
			_holding = true
			_pointer_hold = true
		elif id == "force":
			_force = not _force


func _activate_creation(id: String) -> void:
	if id.begins_with("kingdom_"):
		_pick_kingdom(id.trim_prefix("kingdom_"))
		return
	if id.begins_with("preset_"):
		start_prologue(int(id.trim_prefix("preset_")))
	elif id == "begin_prologue":
		start_prologue(0 if not _custom else 0)
	elif id == "skip_situla":
		skip_to_situla(0)
	elif id == "customize":
		_custom = true
		_refresh_creation()
	elif id == "species":
		var species: Array = CreationCatalog.customize()["species"]
		_species_i = (_species_i + 1) % species.size()
		_refresh_creation()
	elif id.begins_with("plus_") or id.begins_with("minus_"):
		_stat_i = int(id.get_slice("_", 1))
		_nudge_stat(1 if id.begins_with("plus_") else -1)
	elif id.begins_with("stat_"):
		_stat_i = int(id.trim_prefix("stat_"))
		_refresh_creation()
	elif id == "confirm":
		var species_name := str(CreationCatalog.customize()["species"][_species_i])
		confirm_custom(species_name, _build)


func _activate_bag(id: String) -> void:
	if id.begins_with("tab_"):
		_chrome.tab = int(id.trim_prefix("tab_"))
		_bag_i = 0
		_refresh_bag()
		return
	if id.begins_with("filter_"):
		_chrome.inv_filter = id.trim_prefix("filter_")
		_bag_i = 0
		_refresh_bag()
		return
	if id.begins_with("quest_"):
		_chrome.quest_selected = id.trim_prefix("quest_")
		_refresh_bag()
		return
	if id.begins_with("slot_"):
		var index := int(id.trim_prefix("slot_"))
		if index == _bag_i:
			_use_selected_item()
			return
		_bag_i = index
		_refresh_bag()
		return
	if id.begins_with("method_"):
		M7Methods.set_main(Game.session["party"][0], id.trim_prefix("method_"))
		_refresh_bag()
		return
	if not id.begins_with("item_"):
		return
	var index := int(id.trim_prefix("item_"))
	if index == _bag_i and _chrome.tab == GameWindow.TAB_INVENTORY:
		_use_selected_item()
		return
	_bag_i = index
	_refresh_bag()


func _nudge_list(count: int, step: int) -> void:
	if count <= 0:
		_chrome.tab = 0
		return
	_chrome.tab = clampi(_chrome.tab + step, 0, count - 1)


func _buy_selected() -> void:
	var goods := WorldRules.shop_goods()
	if _chrome.tab < goods.size():
		shop_buy(str(goods[_chrome.tab]))


func _bag_limit() -> int:
	return maxi(0, _chrome.lines.size() - 1)


func _use_selected_item() -> void:
	if Game.session.is_empty() or _chrome.tab != GameWindow.TAB_INVENTORY:
		return
	var items := _satchel_rows()
	if _bag_i < 0 or _bag_i >= items.size():
		return
	var used: Dictionary = WorldRules.use_item(Game.session, str(items[_bag_i]["item_id"]), Game.mode == "combat", Balance.data)
	if bool(used.get("ok", false)):
		used.erase("ok")
		used.erase("atb_cost")
		Game.session = used
	_refresh_bag()


func _hotbar_click(slot: String) -> void:
	if slot == "attack":
		if _fight != null:
			_fight.player_strike(Balance.data)
			_sync_fight_hp()
	elif slot == "power_cycle":
		_cycle_power()
	elif slot == "stance_toggle":
		_toggle_stance()
	elif slot == "item":
		_use_belt()


func _cycle_power() -> void:
	var order := ["strength", "defence", "speed"]
	var pc: Dictionary = Game.session["party"][0]
	var current := str(pc.get("active_power", ""))
	var index := order.find(current)
	_set_power(order[(index + 1) % order.size()])


func _open_map() -> void:
	if _map == null or Game.session.is_empty():
		return
	_close_modal()
	Game.inventory_open = true
	_map.open_for(Game.session, str(Game.session["location"]["zone_id"]))


func _on_wheel(up: bool) -> void:
	if Game.log_expanded:
		Game.scroll_log(1 if up else -1)
		return
	if _map != null and _map.visible:
		_map.on_wheel(up)
		return
	if _dialogue != null and _dialogue.open:
		_dialogue.handle_wheel(up, _pointer)
		return
	if _journal != null and _journal.open:
		_journal.list_scroll = maxi(0, _journal.list_scroll + (-1 if up else 1))


func _is_section_key(event: InputEventKey) -> bool:
	if event.unicode == 0x00A7:
		return true
	if event.keycode == KEY_QUOTELEFT or event.physical_keycode == KEY_QUOTELEFT:
		return true
	if event.keycode == KEY_SECTION or event.physical_keycode == KEY_SECTION:
		return true
	return false


func _fast_travel(area_id: String) -> void:
	var row := AquariusRules.area(area_id)
	if row.is_empty() or not AquariusRules.can_fast_travel(Game.session, area_id):
		return
	if _map != null:
		_map.close_map()
	Game.inventory_open = false
	_enter_zone(str(row["zone_id"]), true)
	if _room != null:
		_room.warp_to(Vector2i(int(row.get("spawn_x", 1)), int(row.get("spawn_y", 1))))


func _pick_kingdom(kingdom_id: String) -> void:
	var row := AquariusRules.kingdom(kingdom_id)
	if row.is_empty():
		return
	if not bool(row.get("playable", false)):
		_chrome.kingdom_note = "%s COMING SOON" % str(row.get("name", kingdom_id)).to_upper()
		return
	_kingdom = kingdom_id
	_chrome.kingdom_id = kingdom_id
	_chrome.kingdom_note = "%s  %s" % [str(row.get("capital", "")), str(row.get("village", ""))]


func _apply_aquarius(ch: String, zone: String) -> bool:
	var role := ""
	match ch:
		"S", "P":
			role = "sluicewright"
		"U":
			role = "cupbearer"
		"D":
			role = "reedborn"
		"E":
			role = "warden" if zone == "sadalsuud" else "cisternkin"
		"K":
			role = "customs"
		"V":
			role = "villager"
		"W", "M":
			role = "cupbearer" if ch == "W" else "sluicewright"
		_:
			return false
	if role == "reedborn":
		AquariusRules.mark(Game.session, "reed_flats")
		AquariusRules.mark(Game.session, "sadalsuud")
	if role in ["sluicewright", "cupbearer"]:
		AquariusRules.start_quest(Game.session)
	if role == "cupbearer":
		var pc: Dictionary = Game.session["party"][0]
		ImmersionRules.ensure_pc(pc)
		var heal := 8 + int(ImmersionRules.bonuses(pc).get("field_heal", 0))
		pc["hp"] = mini(int(pc["hp"]) + heal, int(pc.get("bonus_max_hp", 0)) + 80)
		if bool(ImmersionRules.skill_state(pc, "medicine_triage").get("unlocked", false)):
			ImmersionRules.field_practice(Game.session, "medicine_triage")
	_talk_aquarius_role(role)
	return true


func _open_resolution() -> void:
	_choice_kind = "aquarius_resolution"
	_chrome.lines = [
		AquariusRules.resolution_label("free_sluices"),
		AquariusRules.resolution_label("brass_steam_locks"),
		AquariusRules.resolution_label("seal_high_cisterns"),
	]
	_chrome.tab = 0
	_chrome.mode = "choice"
	Game.inventory_open = true


func _open_story_choice(scene_id: String) -> void:
	if _dialogue != null and _dialogue.open:
		_close_dialogue()
	_choice_kind = "story:%s" % scene_id
	_chrome.mode = "story_choice"
	_chrome.lines = ChoiceRules.option_labels(scene_id)
	var prompt: Array = ChoiceRules.prompt_lines(Game.session, scene_id)
	_chrome.choice_context = " ".join(prompt)
	_chrome.tab = 0
	Game.inventory_open = true


func _resolve_choice(index: int) -> void:
	if _choice_kind.begins_with("story:"):
		var scene_id := _choice_kind.trim_prefix("story:")
		var result: Dictionary = ChoiceRules.apply(Game.session, scene_id, index)
		_choice_kind = ""
		_close_modal()
		if bool(result.get("ok", false)) and str(result.get("reply", "")) != "":
			_narrate(str(result.get("reply", "")))
		return
	if _choice_kind.begins_with("prologue_"):
		_resolve_prologue_choice(index)
		return
	if _choice_kind != "aquarius_resolution":
		_close_modal()
		return
	var flags := ["free_sluices", "brass_steam_locks", "seal_high_cisterns"]
	if index < 0 or index >= flags.size():
		return
	AquariusRules.set_resolution(Game.session, flags[index])
	_choice_kind = ""
	_close_modal()
	_enter_zone(str(Game.session["location"]["zone_id"]), true)
	_talk(["The locks answer.", AquariusRules.resolution_label(flags[index])])


func _open_travel() -> void:
	var choices := travel_choices()
	var lines: Array = []
	for choice in choices:
		lines.append("%s %dh" % [str(choice["label"]), int(choice["hours"])])
	if lines.is_empty():
		lines.append("NO ROAD")
	_chrome.lines = lines
	_chrome.tab = 0
	_chrome.mode = "travel"
	Game.inventory_open = true


func _open_shop() -> void:
	_refresh_shop()
	_chrome.mode = "shop"
	_chrome.tab = 0
	Game.inventory_open = true


func _talk(lines: Array) -> void:
	var role := "villager"
	if lines.size() > 0:
		var head := str(lines[0]).to_lower()
		if head.contains("parish") or head.contains("narrator"):
			_narrate(_join_lines(lines))
			return
		if head.contains("aldric"):
			role = "aldric"
		elif head.contains("garret"):
			role = "garret"
		elif head.contains("cinderella"):
			role = "cinderella"
		elif head.contains("milo"):
			role = "milo"
		elif head.contains("tessa"):
			role = "tessa"
		elif head.contains("shrine") or head.contains("olya"):
			role = "shrine_keeper"
		elif head.contains("bren") or head.contains("sluice"):
			role = "sluicewright"
		elif head.contains("mera") or head.contains("cup"):
			role = "cupbearer"
	_open_dialogue(role, lines)


func _open_dialogue(role: String, extra_lines: Array = []) -> void:
	if _dialogue == null:
		_chrome.lines = extra_lines
		_chrome.mode = "talk"
		Game.inventory_open = true
		return
	_chrome.mode = "talk"
	_dialogue.start(role, extra_lines)
	Game.inventory_open = true


func _close_dialogue() -> void:
	if _dialogue != null and _dialogue.open:
		_dialogue.close_talk()
	if str(_chrome.mode) == "talk":
		_chrome.mode = ""
	Game.inventory_open = false
	if _schedules != null:
		_schedules.end_talk()


func _click_dialogue(point: Vector2) -> void:
	var id := str(_dialogue.click_at(point))
	if id == "close" or id == "leave" or id == "goodbye":
		_close_dialogue()
		return
	if id.begins_with("svc_"):
		_resolve_service(id.trim_prefix("svc_"))


func _toggle_journal() -> void:
	_open_game_tab(GameWindow.TAB_QUESTS)


func _open_char_create() -> void:
	if _create != null:
		_create.open_panel()
		Game.paused = false


func _confirm_creation_look() -> void:
	if _create == null or Game.session.is_empty():
		return
	var chosen_name := str(_create.name_text).strip_edges()
	if chosen_name == "":
		chosen_name = str(PrologueRules.doc().get("default_name", "ROWAN"))
	PrologueRules.apply_creation(Game.session, chosen_name, _create.hair_style, _create.hair_color, _create.skin, _create.tunic)
	_create.close_panel()
	if _room != null:
		_room.warp_to(_room.cell())
	var chosen := str(Game.session["world"].get("prologue_name", "ROWAN"))
	_open_dialogue("aldric")
	if _dialogue != null and _dialogue.open:
		_dialogue.transcript.append({
			"speaker": "Father Aldric",
			"text": "Welcome, %s. The parish book has your name now. Look around the yard, meet the others, and help if you see a kindness that needs doing." % chosen,
		})
		_dialogue.queue_redraw()


func _on_overlay_pointer(virtual_position: Vector2) -> void:
	if _create != null and _create.open:
		_create.set_pointer(virtual_position)
	if _journal != null and _journal.open:
		_journal.set_pointer(virtual_position)
	if _dialogue != null and _dialogue.open:
		_dialogue.set_pointer(virtual_position)


func _resolve_service(service_id: String) -> void:
	if Game.session.is_empty():
		return
	match service_id:
		"kindness_hint":
			_dialogue.append_line("Father Aldric", "If you want to help, gather the prayer-slates on the chapel path, or bring Cinderella the warm loaf from the kitchen bench.")
		"trait_talk":
			_close_dialogue()
			var traits: Array = []
			for row in PrologueRules.doc().get("trait_choices", []):
				traits.append(str(row.get("label", "")))
			_open_choice("prologue_trait", traits)
		"leaning":
			_close_dialogue()
			var leans: Array = []
			for row in PrologueRules.doc().get("leanings", []):
				leans.append(str(row.get("label", "")))
			_open_choice("prologue_leaning", leans)
		"firewood":
			_close_dialogue()
			PrologueRules.send_for_firewood(Game.session)
			_enter_zone("saint_caelum_woods", true)
		"spar", "train":
			_close_dialogue()
			_open_weapon_practice()
		"willow":
			_close_dialogue()
			_enter_zone("saint_caelum_woods", true)
		"show_medallion":
			_dialogue.ask("blackened_medallion")
		"trade":
			_close_dialogue()
			_open_shop()
		_:
			pass


func _open_weapon_practice() -> void:
	var labels: Array = []
	for weapon_id in PrologueRules.weapon_families():
		labels.append(str(weapon_id).to_upper())
	_open_choice("prologue_weapon", labels)


func _close_modal() -> void:
	if _chrome.mode == "creation":
		return
	if _journal != null and _journal.open:
		_journal.close_log()
	var dialogue_open := _dialogue != null and bool(_dialogue.open)
	var was_talk := str(_chrome.mode) == "talk" or dialogue_open
	if _dialogue != null and _dialogue.open:
		_dialogue.close_talk()
	_chrome.mode = ""
	_chrome.result_shown = false
	_chrome.hover_id = ""
	_chrome.sheet = []
	Game.inventory_open = false
	if was_talk and _schedules != null:
		_schedules.end_talk()


func _refresh_creation() -> void:
	_chrome.custom = _custom
	_chrome.cursor = _stat_i
	_chrome.kingdom_id = _kingdom
	var lines: Array = []
	if not _custom:
		_chrome.lines = lines
		return
	var species: Array = CreationCatalog.customize()["species"]
	lines.append(str(species[_species_i]).to_upper())
	var keys := ["str", "con", "dex", "int", "luk"]
	for i in keys.size():
		lines.append("%s %d" % [str(keys[i]).to_upper(), int(_build[keys[i]])])
	_chrome.lines = lines


func _refresh_shop() -> void:
	var lines: Array = []
	for item_id in WorldRules.shop_goods():
		var qty := ""
		if str(item_id) == "flowing_river_pill":
			qty = " x%d" % int(Game.session["world"]["shop_stock"].get(item_id, 0))
		lines.append("%s %dg%s" % [InventoryRules.display_name(str(item_id)), WorldRules.item_price(str(item_id)), qty])
	_chrome.lines = lines


func _refresh_bag() -> void:
	var lines: Array = []
	_chrome.cursor = _bag_i
	if _chrome.tab == GameWindow.TAB_STATUS:
		_chrome.sheet = StatusSheet.build(Game.session, Balance.data)
		_chrome.lines = []
		return
	if _chrome.tab == GameWindow.TAB_SKILLS:
		_chrome.sheet = ImmersionSheet.build(Game.session)
		_chrome.lines = []
		return
	_chrome.sheet = []
	if Game.session.is_empty():
		_chrome.lines = lines
		return
	if _chrome.tab == GameWindow.TAB_INVENTORY or _chrome.mode == "combat_bag":
		for row in InventoryRules.rows_for(Game.session, str(_chrome.inv_filter)):
			lines.append("%s x%d" % [InventoryRules.display_name(str(row["item_id"])), int(row["qty"])])
	elif _chrome.tab == GameWindow.TAB_ABILITIES:
		for row in GameWindow.ability_rows(Game.session):
			lines.append(str(row.get("label", "")))
	elif _chrome.tab == GameWindow.TAB_QUESTS:
		var snap: Dictionary = QuestRules.snapshot(Game.session, str(Game.session["location"]["zone_id"]))
		for quest in snap.get("active", []):
			lines.append(str(quest.get("name", "")))
	elif _chrome.tab == GameWindow.TAB_TEAM:
		for row in GameWindow.team_rows(Game.session):
			lines.append(str(row.get("label", "")))
	_chrome.lines = lines


func _refresh_notes() -> void:
	var lines: Array = []
	for beat in Game.session.get("tutorial_seen", []):
		lines.append(CreationCatalog.beat_text(str(beat)))
	for line in PrologueRules.codex_lines(Game.session):
		lines.append(str(line))
	_chrome.lines = lines


func show_roads() -> void:
	_show_roads()


func _show_roads() -> void:
	if _roads == null or Game.session.is_empty():
		return
	_close_modal()
	_on_roads = true
	if _room != null:
		_room.visible = false
		_room.set_process(false)
	_roads.visible = true
	_roads.set_process(true)
	_roads.setup(DataIndex.overworld, _node)


func _hide_roads() -> void:
	_on_roads = false
	if _roads != null:
		_roads.visible = false
		_roads.set_process(false)
	if _room != null:
		_room.visible = true
		_room.set_process(true)
		_room.focus()


func _road_key(key: Key) -> void:
	if _roads == null:
		return
	if key == KEY_ENTER or key == KEY_E or key == KEY_KP_ENTER:
		_roads.request_enter()
		return
	var step := Vector2i.ZERO
	if key == KEY_RIGHT or key == KEY_D:
		step = IsoMath.screen_step(false, false, false, true)
	elif key == KEY_LEFT or key == KEY_A:
		step = IsoMath.screen_step(false, false, true, false)
	elif key == KEY_UP or key == KEY_W:
		step = IsoMath.screen_step(true, false, false, false)
	elif key == KEY_DOWN or key == KEY_S:
		step = IsoMath.screen_step(false, true, false, false)
	if step != Vector2i.ZERO:
		_roads.try_move(step)


func _on_road_arrived(node_id: String) -> void:
	var hours := ValleyTravel.hours_between(DataIndex.overworld, _roads.travel_from, node_id)
	ImmersionRules.ensure_session(Game.session)
	hours = maxi(1, hours - int(ImmersionRules.bonuses(Game.session["party"][0]).get("travel", 0)))
	if bool(ImmersionRules.skill_state(Game.session["party"][0], "tactics_cartography").get("unlocked", false)):
		ImmersionRules.field_practice(Game.session, "tactics_cartography")
	_node = node_id
	Game.session["location"]["overworld_node"] = node_id
	Game.session["calendar"]["total_minutes"] = int(Game.session["calendar"]["total_minutes"]) + hours * 60
	_sync_clock()


func _on_road_enter(node_id: String) -> void:
	_node = node_id
	_enter_zone(_zone_for_node(node_id), true)


func _forfeit_fight() -> void:
	if Game.session.is_empty():
		_fight = null
		Game.mode = "explore"
		Game.paused = false
		return
	if Game.mode != "combat" and _fight == null:
		return
	var pc: Dictionary = Game.session["party"][0]
	M7Loadout.ensure(pc)
	var max_hp := M7Formulas.hp_max(pc["stats"], pc["cores"], M7Data.rules(), M7Cores.passives(pc["cores"]), float(pc.get("mastery", 0.0))) + int(pc.get("bonus_max_hp", 0))
	pc["hp"] = maxi(1, max_hp)
	_refill_mana(pc)
	_clear_board()
	_fight = null
	_holding = false
	_pointer_hold = false
	Game.mode = "explore"
	Game.paused = false
	Game.inventory_open = false
	if _map != null:
		_map.visible = false
	if _chrome != null and str(_chrome.mode) != "creation":
		_chrome.mode = ""
		_chrome.result_shown = false
		_chrome.hover_id = ""
		_chrome.sheet = []
	if _room != null and not Game.session.is_empty():
		var zone: Dictionary = DataIndex.zone(str(Game.session["location"]["zone_id"]))
		var spawn: Dictionary = zone.get("spawn", {})
		_room.warp_to(Vector2i(int(spawn.get("x", 1)), int(spawn.get("y", 1))))
		_room.clear_kind("banner")
		_refresh_fights()
		_snap_schedules()


func _place_fights(zone_id: String) -> void:
	_triggers = []
	if _room == null or Game.session.is_empty():
		return
	var flags: Dictionary = Game.session.get("flags", {})
	if zone_id == "whispering_ford" and not bool(flags.get("ford_cleared", false)):
		_lay_encounter("enc_ford_bandit_bridge", "ford_cleared", Vector2i(10, 10))
	elif zone_id == "ley_ruins":
		_lay_encounter("enc_ley_watch", "", Vector2i(12, 8))
	elif zone_id == "academy_yard":
		_lay_encounter("enc_yard_spar", "", Vector2i(20, 16))
	elif zone_id == "situla" and not bool(flags.get("situla_wolf_cleared", false)):
		_lay_encounter("enc_situla_wolf", "situla_wolf_cleared", Vector2i(6, 34))
	elif zone_id == "reed_flats" and not AquariusRules.flats_cleared(Game.session):
		_lay_encounter("enc_reed_flats", "reed_flats_cleared", Vector2i(6, 10))
	elif zone_id == "verdant_5b_heart" and not bool(flags.get("alpha_cleared", false)):
		_lay_encounter("enc_verdant_alpha", "alpha_cleared", Vector2i(8, 13))
		for extra in [Vector2i(9, 11), Vector2i(8, 12), Vector2i(9, 12)]:
			_arm(extra, "enc_verdant_alpha", "alpha_cleared")


func _refresh_fights() -> void:
	if _room == null or Game.session.is_empty():
		return
	_room.clear_kind("foe")
	_room.clear_kind("banner")
	_room.clear_kind("trigger")
	_place_fights(str(Game.session["location"]["zone_id"]))


func _lay_encounter(encounter_id: String, flag: String, trigger: Vector2i) -> void:
	var doc := _read_encounter(encounter_id)
	var title := str(doc.get("display_name", encounter_id))
	for row in doc.get("units", []):
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var at := Vector2i(int(row.get("x", 0)), int(row.get("y", 0)))
		var unit_id := str(row.get("unit_id", ""))
		var look := _foe_look(unit_id)
		_room.place_foe(at, look["color"], unit_id, bool(look["wide"]))
		_arm(at, encounter_id, flag)
	_room.place_trigger(trigger)
	_room.place_banner(trigger, _fight_label(title))
	_arm(trigger, encounter_id, flag)


func _arm(at: Vector2i, encounter_id: String, flag: String) -> void:
	_triggers.append({"x": at.x, "y": at.y, "encounter": encounter_id, "flag": flag})


func _encounter_at(cell: Vector2i) -> String:
	if Game.session.is_empty():
		return ""
	var flags: Dictionary = Game.session.get("flags", {})
	for row in _triggers:
		if int(row["x"]) != cell.x or int(row["y"]) != cell.y:
			continue
		var flag := str(row.get("flag", ""))
		if flag != "" and bool(flags.get(flag, false)):
			continue
		return str(row.get("encounter", ""))
	return ""


func _fight_label(title: String) -> String:
	var lines := CreationCatalog.lore_lines(["banner_fight"])
	var word := str(lines[0]) if not lines.is_empty() else "FIGHT"
	return "%s\n%s" % [word, title]


func _foe_look(unit_id: String) -> Dictionary:
	var pal: Dictionary = DataIndex.art["palette"]
	var doc := _read_json("res://data/units/mobs/%s.json" % unit_id)
	var combat: Dictionary = doc.get("combat", {})
	var power = combat.get("preferred_power", "")
	if power == null:
		power = ""
	var key := "power_strength"
	if str(power) == "defence":
		key = "power_defence"
	elif str(power) == "speed":
		key = "power_speed"
	elif str(doc.get("archetype", "")) == "mage":
		key = "strain_rot"
	elif str(doc.get("archetype", "")) == "beast":
		key = "power_speed"
	var foot: Dictionary = doc.get("footprint", {})
	return {"color": Color(str(pal[key])), "wide": int(foot.get("w", 1)) >= 2}


func _read_encounter(encounter_id: String) -> Dictionary:
	return _read_json("res://data/encounters/%s.json" % encounter_id)


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed


func _place_people(zone_id: String) -> void:
	if _room == null:
		return
	_room.clear_kind("npc")
	_room.clear_kind("pickup")
	_room.clear_kind("scenery")
	_room.clear_kind("person")
	_room.clear_kind("gate")
	var zone: Dictionary = DataIndex.zone(zone_id)
	var markers: Array = []
	var rows: Array = zone.get("rows", [])
	for y in rows.size():
		var row := str(rows[y])
		for x in row.length():
			var person := _person_glyph(row.substr(x, 1), zone_id)
			if person.is_empty():
				continue
			if _schedules != null and ScheduleRules.scheduled_zone(zone_id) and _schedules.is_home_glyph(zone_id, Vector2i(x, y)):
				continue
			person["x"] = x
			person["y"] = y
			person["kind"] = "npc"
			markers.append(person)
	if zone_id == "academy_courtyard":
		markers.append({"x": 12, "y": 10, "role": "greeter", "color": Color(0.85, 0.75, 0.45)})
	if zone_id == "academy_yard" and not CreationCatalog.yard_npc(zone_id).is_empty():
		markers.append({"x": 17, "y": 16, "role": "yard", "color": Color(0.45, 0.62, 0.9)})
	if AquariusRules.is_aquarius_zone(zone_id) and not Game.session.is_empty():
		for extra in AquariusRules.extra_wardens(zone_id, Game.session):
			markers.append(extra)
	if not Game.session.is_empty():
		PrologueRules.ensure(Game.session)
		if zone_id == "saint_caelum":
			for person in PrologueRules.parish_people(Game.session):
				markers.append(person)
			for mark in PrologueRules.aftermath_marks(Game.session):
				markers.append(mark)
		elif zone_id == "saint_caelum_chapel":
			for mark in PrologueRules.chapel_marks(Game.session):
				markers.append(mark)
		elif zone_id == "saint_caelum_woods" and PrologueRules.stage(Game.session) == "woods":
			pass
		if zone_id.begins_with("saint_caelum"):
			for mark in PrologueRules.world_markers(Game.session, zone_id):
				markers.append(mark)
		elif zone_id == "sadalsuud":
			markers.append({"x": 20, "y": 12, "role": "shrine_keeper"})
		elif zone_id == "situla" and PrologueRules.has_medallion(Game.session):
			markers.append({"x": 22, "y": 16, "role": "shrine_keeper"})
	_room.place_markers(markers)
	if not AquariusRules.is_interior(zone_id):
		_room.place_gates(_gate_cells(zone))
	_place_fights(zone_id)
	_place_plants(zone_id)


func _person_glyph(ch: String, zone_id: String) -> Dictionary:
	if ch == "Y" and CreationCatalog.yard_npc(zone_id).is_empty():
		return {}
	if AquariusRules.is_aquarius_zone(zone_id):
		# Interior shelves use S; that glyph is a Sluicewright only outdoors.
		if AquariusRules.is_interior(zone_id) and ch == "S":
			return {}
		match ch:
			"S":
				return {"role": "sluicewright", "color": Color(0.55, 0.42, 0.28)}
			"P":
				return {"role": "sluicewright", "color": Color(0.55, 0.42, 0.28)}
			"U":
				return {"role": "cupbearer", "color": Color(0.78, 0.72, 0.55)}
			"D":
				return {"role": "reedborn", "color": Color(0.42, 0.58, 0.32)}
			"E":
				return {"role": "warden" if zone_id == "sadalsuud" else "cisternkin", "color": Color(0.62, 0.68, 0.78)}
			"K":
				return {"role": "customs", "color": Color(0.7, 0.58, 0.32)}
			"V":
				return {"role": "villager", "color": Color(0.7, 0.58, 0.4)}
			_:
				return {}
	match ch:
		"K":
			return {"role": "vendor", "color": Color(0.78, 0.62, 0.28)}
		"I":
			return {"role": "innkeeper", "color": Color(0.72, 0.55, 0.38)}
		"R":
			return {"role": "shrine", "color": Color(0.86, 0.84, 0.72)}
		"Y":
			return {"role": "yard", "color": Color(0.45, 0.62, 0.9)}
		"D":
			return {"role": "dorm", "color": Color(0.62, 0.48, 0.36)}
		_:
			return {}


func _gate_cells(zone: Dictionary) -> Array:
	var cells: Array = []
	var seen := {}
	var labeled := {}
	for exit_row in zone.get("exits", []):
		var key := "%d,%d" % [int(exit_row.get("x", -1)), int(exit_row.get("y", -1))]
		seen[key] = true
		var dest := str(exit_row.get("to", ""))
		var label := dest.trim_prefix("zone:").trim_prefix("overworld:").replace("_", " ").to_upper()
		if dest == "interior:exit":
			label = "OUT"
		elif dest.begins_with("zone:") and DataIndex.zones.has(dest.trim_prefix("zone:")):
			label = str(DataIndex.zone(dest.trim_prefix("zone:")).get("display_name", label)).to_upper()
		var plate := label
		if labeled.has(dest):
			plate = ""
		else:
			labeled[dest] = true
		cells.append({
			"x": int(exit_row.get("x", 0)),
			"y": int(exit_row.get("y", 0)),
			"role": str(exit_row.get("id", "gate")),
			"dest": dest,
			"label": plate,
			"dir": _exit_dir(zone, int(exit_row.get("x", 0)), int(exit_row.get("y", 0))),
		})
	var rows: Array = zone.get("rows", [])
	for y in rows.size():
		var row := str(rows[y])
		var x := row.find("O")
		while x >= 0:
			var key := "%d,%d" % [x, y]
			if not seen.has(key):
				seen[key] = true
				cells.append({"x": x, "y": y, "role": "road"})
			x = row.find("O", x + 1)
	return cells


func _cluster_tick(delta: float) -> void:
	var zone := str(Game.session["location"]["zone_id"])
	if not zone.begins_with("verdant_"):
		_cluster_acc = 0.0
		return
	_cluster_acc += delta
	var step := float(Balance.data["cluster"]["exploration_tick_seconds"])
	if _cluster_acc < step:
		return
	_cluster_acc -= step
	var pc: Dictionary = Game.session["party"][0]
	var here: Dictionary = DataIndex.zone(zone)
	var density := str(Game.session.get("runtime_density", here["density"]))
	var pill := EffectRules.active_pill(pc["active_effects"], Balance.data)
	var resist := Resistance.resistance_points(int(pc["stats"]["con"]), int(pc["mana"]["level"]), false, pill, int(Game.session["adaptation"]["verdant"]), Balance.data)
	var gap: Dictionary = Resistance.gap(density, resist, Balance.data)
	var max_hp := Formulas.max_hp(pc["stats"], int(pc["mana"]["level"]), Balance.data) + int(pc.get("bonus_max_hp", 0))
	var ticked: Dictionary = EffectRules.explore_tick(int(pc["strain"]), gap, int(pc["hp"]), max_hp, Balance.data)
	pc["strain"] = int(ticked["strain"])
	pc["hp"] = int(ticked["hp"])
	if _room != null:
		var bonus := PlantRules.adjacent_strain(zone, _room.cell(), Game.session)
		if bonus > 0:
			var cap := int(Balance.data["cluster"]["exploration_strain_cap"])
			pc["strain"] = mini(cap, int(pc["strain"]) + bonus)
			pc["strain_state"] = StrainModel.state_for(int(pc["strain"]), Balance.data)
	pc["active_effects"] = EffectRules.tick_minutes(pc["active_effects"], int(Balance.data["cluster"]["exploration_tick_in_game_minutes"]))
	Game.session["calendar"]["total_minutes"] = int(Game.session["calendar"]["total_minutes"]) + int(Balance.data["cluster"]["exploration_tick_in_game_minutes"])
	_sync_clock()
	if zone == "verdant_5a_outer":
		Game.session = WorldRules.accrue_adaptation(Game.session, zone, step, Balance.data)
	_mark("beat_strain")


func _watch_restock() -> void:
	var hour := int(TimeSystem.hour)
	if _seen_hour >= 0 and _seen_hour < 7 and hour >= 7:
		WorldRules.restock(Game.session, Balance.data)
	_seen_hour = hour


func _sync_clock() -> void:
	var minutes := int(Game.session["calendar"]["total_minutes"]) % 1440
	TimeSystem.set_clock(int(minutes / 60), minutes % 60)


func _snap_schedules() -> void:
	if _schedules != null:
		_schedules.snap_now()


func set_clock_minutes(total_minutes: int) -> void:
	if Game.session.is_empty():
		return
	Game.session["calendar"]["total_minutes"] = total_minutes
	_sync_clock()
	_snap_schedules()
	if _room != null:
		_room._update_day_night()


func advance_clock_minutes(total_minutes: int) -> void:
	if Game.session.is_empty():
		return
	Game.session["calendar"]["total_minutes"] = total_minutes
	_sync_clock()


func _talk_live_npc_at(cell: Vector2i) -> bool:
	if _schedules == null:
		return false
	var live := _schedules.npc_at(cell)
	if live.is_empty():
		return false
	_talk_scheduled(live)
	return true


func _talk_scheduled(live: Dictionary) -> void:
	var npc_id := str(live.get("npc_id", ""))
	var role := str(live.get("role", "villager"))
	if _schedules != null:
		_schedules.begin_talk(npc_id)
	_talk_aquarius_role(role)
	ImmersionRules.talk_npc(Game.session, npc_id)
	if str(_chrome.mode) == "talk":
		var lines: Array = ScheduleRules.dialogue_for(npc_id, int(Game.session["calendar"]["total_minutes"]), Game.session)
		var state := ScheduleRules.resolve_npc_state(npc_id, int(Game.session["calendar"]["total_minutes"]), Game.session)
		if not lines.is_empty():
			var suffix := ScheduleRules.activity_suffix(str(state.get("activity_tag", "")))
			if suffix != "":
				lines[0] = "%s - %s" % [str(lines[0]).to_upper(), suffix]
		_chrome.lines = lines


func _talk_aquarius_role(role: String) -> void:
	if role == "reedborn":
		AquariusRules.mark(Game.session, "reed_flats")
		AquariusRules.mark(Game.session, "sadalsuud")
	if role in ["sluicewright", "cupbearer"]:
		AquariusRules.start_quest(Game.session)
	if role == "cupbearer":
		var pc: Dictionary = Game.session["party"][0]
		ImmersionRules.ensure_pc(pc)
		var heal := 8 + int(ImmersionRules.bonuses(pc).get("field_heal", 0))
		pc["hp"] = mini(int(pc["hp"]) + heal, int(pc.get("bonus_max_hp", 0)) + 80)
		if bool(ImmersionRules.skill_state(pc, "medicine_triage").get("unlocked", false)):
			ImmersionRules.field_practice(Game.session, "medicine_triage")
	if role == "warden" and AquariusRules.flats_cleared(Game.session) and AquariusRules.resolution(Game.session) == "":
		_open_resolution()
		return
	if PrologueRules.has_medallion(Game.session) and role in ["villager", "cupbearer", "sluicewright", "reedborn", "cisternkin"]:
		_talk(PrologueRules.npc_lines(role, Game.session))
		return
	_talk(AquariusRules.npc_lines(role, Game.session))


func _zone_for_node(node_id: String) -> String:
	for node in DataIndex.overworld["nodes"]:
		if str(node["id"]) == node_id:
			return str(node["zones"][0])
	return "academy_courtyard"


func _node_name(node_id: String) -> String:
	for node in DataIndex.overworld["nodes"]:
		if str(node["id"]) == node_id:
			return str(node["display_name"])
	return node_id


func _mark(beat: String) -> void:
	if Game.session.is_empty():
		return
	var seen: Array = Game.session["tutorial_seen"]
	if seen.find(beat) < 0:
		seen.append(beat)


func _ui(id: String) -> String:
	var lines: Array = CreationCatalog.lore_lines([id])
	if lines.is_empty():
		return ""
	return str(lines[0])


func _satchel_rows() -> Array:
	return InventoryRules.rows_for(Game.session, str(_chrome.inv_filter) if _chrome != null else "all")


func _place_plants(zone_id: String) -> void:
	if _room == null or Game.session.is_empty():
		return
	_room.clear_kind("plant")
	_room.clear_kind("guardian")
	var now := int(Game.session["calendar"]["total_minutes"])
	for row in PlantRules.nodes_on(zone_id):
		var flora := PlantRules.plant(str(row["plant_id"]))
		if flora.is_empty():
			continue
		var ready := PlantRules.is_ready(str(row["id"]), Game.session, now)
		_room.place_plant(Vector2i(int(row["x"]), int(row["y"])), str(row["id"]), str(flora["fallback_color"]), str(flora["sprite"]), ready)
	var flags: Dictionary = Game.session.get("flags", {})
	for guard in PlantRules.guardians_on(zone_id):
		if not bool(guard.get("stub", false)):
			continue
		var flag := str(guard.get("defeated_flag", ""))
		if flag != "" and bool(flags.get(flag, false)):
			continue
		_room.place_guardian(Vector2i(int(guard["x"]), int(guard["y"])), str(guard["id"]))


func _try_gather(node: Dictionary) -> void:
	if _room == null or _room.is_stepping() or Game.mode == "combat":
		return
	var flora := PlantRules.plant(str(node.get("plant_id", "")))
	if flora.is_empty():
		return
	var cell := _room.cell()
	var period := TimeSystem.period()
	var watchers := _watchers()
	var check: Dictionary = PlantRules.begin_check(Game.session, node, cell, period, watchers, _lit(cell), Balance.data)
	if not bool(check.get("ok", false)):
		_plant_note(str(check.get("reason", "")))
		return
	if bool(flora.get("noise", false)):
		var heard := _watcher_hearing(cell, watchers)
		if not heard.is_empty():
			_plant_note("heard")
			_alert_watcher(heard)
			return
	_room.clear_path()
	_gather_id = str(node["id"])
	_gather_total = maxf(0.05, float(flora["gather_time"]))
	_gather_left = _gather_total
	_gather_cell = cell


func _gather_tick(delta: float) -> void:
	if _gather_id == "":
		return
	if Game.paused or Game.inventory_open or Game.mode == "combat" or _room == null:
		_cancel_gather("")
		return
	if _room.is_moving() or _room.cell() != _gather_cell:
		_cancel_gather("")
		return
	var seen := _watcher_seeing(_room.cell(), _watchers())
	if not seen.is_empty():
		_cancel_gather("seen", seen)
		return
	_gather_left -= delta
	var span := _gather_total if _gather_total > 0.0 else 1.0
	_room.set_plant_progress(_gather_id, 1.0 - clampf(_gather_left / span, 0.0, 1.0))
	if _gather_left > 0.0:
		return
	_finish_gather()


func _finish_gather() -> void:
	var node_id := _gather_id
	_gather_id = ""
	var node := PlantRules.node_by_id(node_id)
	if node.is_empty():
		return
	var done: Dictionary = PlantRules.finish(Game.session, node, _plant_roll(node_id), Balance.data)
	if not bool(done.get("ok", false)):
		_plant_note(str(done.get("reason", "picked")))
		if _room != null:
			_room.set_plant_progress(node_id, 0.0)
		return
	Game.session = done["state"]
	Game.show_toast(str(done.get("toast", "")))
	if _room != null:
		_room.set_plant_ready(node_id, false)
	SaveSystem.request_save()


func _cancel_gather(reason: String, watcher: Dictionary = {}) -> void:
	var node_id := _gather_id
	_gather_id = ""
	_gather_left = 0.0
	if _room != null and node_id != "":
		_room.set_plant_progress(node_id, 0.0)
	if reason == "seen":
		_plant_note("seen")
		_alert_watcher(watcher)
	elif reason == "heard":
		_plant_note("heard")
		_alert_watcher(watcher)


func _plant_note(reason: String) -> void:
	var key := ""
	match reason:
		"time":
			key = "plant_time"
		"guarded":
			key = "plant_guarded"
		"cap":
			key = "plant_cap"
		"picked":
			key = "plant_picked"
		"seen":
			key = "plant_seen"
		"heard":
			key = "plant_heard"
		_:
			return
	var text := _ui(key)
	if text != "":
		Game.show_toast(text)


func _plant_roll(node_id: String) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Game.session["rng_seed"]) + int(Game.session["calendar"]["total_minutes"]) + node_id.hash()
	return rng.randi()


func _watchers() -> Array:
	var out: Array = []
	if Game.session.is_empty():
		return out
	var zone := str(Game.session["location"]["zone_id"])
	var flags: Dictionary = Game.session.get("flags", {})
	var fights: Array = [
		{"zone": "whispering_ford", "id": "enc_ford_bandit_bridge", "flag": "ford_cleared", "guardian_id": ""},
		{"zone": "ley_ruins", "id": "enc_ley_watch", "flag": "", "guardian_id": ""},
		{"zone": "academy_yard", "id": "enc_yard_spar", "flag": "", "guardian_id": ""},
		{"zone": "verdant_5b_heart", "id": "enc_verdant_alpha", "flag": "alpha_cleared", "guardian_id": "verdant_thorn_stag"},
		{"zone": "reed_flats", "id": "enc_reed_flats", "flag": "reed_flats_cleared", "guardian_id": ""},
	]
	for row in fights:
		if zone != str(row["zone"]):
			continue
		var flag := str(row["flag"])
		if flag != "" and bool(flags.get(flag, false)):
			continue
		var doc := _read_encounter(str(row["id"]))
		for unit in doc.get("units", []):
			if typeof(unit) != TYPE_DICTIONARY:
				continue
			out.append({
				"x": int(unit.get("x", 0)),
				"y": int(unit.get("y", 0)),
				"facing": str(unit.get("facing", "s")),
				"encounter_id": str(row["id"]),
				"guardian_id": str(row["guardian_id"]),
			})
	for guard in PlantRules.guardians_on(zone):
		if not bool(guard.get("stub", false)):
			continue
		var defeated := str(guard.get("defeated_flag", ""))
		if defeated != "" and bool(flags.get(defeated, false)):
			continue
		out.append({
			"x": int(guard["x"]),
			"y": int(guard["y"]),
			"facing": str(guard.get("facing", "s")),
			"encounter_id": str(guard.get("encounter_id", "")),
			"guardian_id": str(guard["id"]),
		})
	return out


func _watcher_seeing(cell: Vector2i, watchers: Array) -> Dictionary:
	var cluster := _in_cluster()
	var lit := _lit(cell)
	for watcher in watchers:
		if PlantRules.sees(cell, watcher, TimeSystem.period(), lit, cluster, Balance.data):
			return watcher
	return {}


func _watcher_hearing(cell: Vector2i, watchers: Array) -> Dictionary:
	var cluster := _in_cluster()
	var lit := _lit(cell)
	for watcher in watchers:
		if PlantRules.hears(cell, watcher, TimeSystem.period(), lit, cluster, Balance.data):
			return watcher
	return {}


func _alert_watcher(watcher: Dictionary) -> void:
	var enc := str(watcher.get("encounter_id", ""))
	if enc == "":
		return
	_start_fight(enc)


func _lit(cell: Vector2i) -> bool:
	if _room == null:
		return false
	var ch := _room.char_at(cell)
	return ch == "L" or ch == "B"


func _in_cluster() -> bool:
	if Game.session.is_empty():
		return false
	var zone := str(Game.session["location"]["zone_id"])
	return str(DataIndex.zone(zone).get("density", "D0")) != "D0"


func _open_prologue_v1() -> void:
	_open_char_create()


func _open_choice(kind: String, lines: Array) -> void:
	if _dialogue != null and _dialogue.open:
		_close_dialogue()
	_choice_kind = kind
	_chrome.mode = "choice"
	_chrome.lines = lines
	_chrome.tab = 0
	Game.inventory_open = true


func _conclude_v3() -> bool:
	if not PrologueRules.finish_v3(Game.session):
		return false
	_talk(["Brother Garret", "Two runes. One fireball.", "That is enough for today."])
	_enter_zone("saint_caelum", true)
	return true


func _resolve_prologue_choice(index: int) -> void:
	var kind := _choice_kind
	_choice_kind = ""
	_close_modal()
	if kind == "prologue_trait":
		var rows: Array = PrologueRules.doc().get("trait_choices", [])
		if index >= 0 and index < rows.size():
			PrologueRules.set_trait(Game.session, str(rows[index].get("id", "trait_far_sight")))
		_talk(PrologueRules.stage_lines("v1_cinderella"))
		PrologueRules.finish_v1(Game.session)
		_enter_zone("saint_caelum", true)
		return
	if kind == "prologue_leaning":
		var leans: Array = PrologueRules.doc().get("leanings", [])
		if index >= 0 and index < leans.size():
			PrologueRules.apply_leaning(Game.session, str(leans[index].get("id", "garden")))
			_talk(["Cinderella" if str(leans[index].get("id", "")) == "creek" else "Father Aldric", str(leans[index].get("line", ""))])
		_enter_zone("saint_caelum", true)
		return
	if kind == "prologue_weapon":
		var weapons: Array = PrologueRules.weapon_families()
		if index >= 0 and index < weapons.size():
			PrologueRules.note_weapon(Game.session, str(weapons[index]))
			_talk(["Brother Garret", "Stance. Then the strike.", str(weapons[index]).to_upper()])
		if PrologueRules.weapons_complete(Game.session):
			if bool(Game.session["world"].get("prologue_combo", false)):
				_conclude_v3()
			elif PrologueRules.runes_complete(Game.session):
				_close_dialogue()
				_open_choice("prologue_combo", ["FIRE + SHAPE", "WAIT"])
			else:
				_close_dialogue()
				_open_choice("prologue_rune", ["FIRE", "SHAPE", "WARD"])
		return
	if kind == "prologue_rune":
		var runes: Array = PrologueRules.doc().get("runes", [])
		if index >= 0 and index < runes.size():
			PrologueRules.learn_rune(Game.session, str(runes[index]))
			_talk(["Brother Garret", "Hold the rune in the core.", str(runes[index]).to_upper()])
		if PrologueRules.runes_complete(Game.session):
			_close_dialogue()
			_open_choice("prologue_combo", ["FIRE + SHAPE", "WAIT"])
		return
	if kind == "prologue_combo":
		if index == 0:
			PrologueRules.combine_runes(Game.session)
			if not _conclude_v3():
				_talk(["Brother Garret", "The fireball holds. Finish the weapon families, then we are done."])
		return
	if kind == "prologue_leave":
		if index == 0:
			PrologueRules.send_for_firewood(Game.session)
			_enter_zone("saint_caelum_woods", true)
		return


func _talk_parish_at(cell: Vector2i) -> bool:
	if Game.session.is_empty() or _room == null:
		return false
	var mark: Dictionary = _room.marker_at(cell)
	if mark.is_empty() or not bool(mark.get("visible", false)):
		return false
	var role := str(mark.get("role", ""))
	var kind := str(mark.get("kind", MarkerCatalog.kind_for(role)))
	if role == "":
		return false
	if kind == "scenery" or MarkerCatalog.is_scenery(role):
		if role == "dummy" and PrologueRules.stage(Game.session) == "v3":
			_open_dialogue("garret", PrologueRules.stage_lines("v3_garret"))
			return true
		if role in ["well", "trough", "willow_beam", "rune_fire", "rune_shape", "rune_ward"]:
			return _use_parish_prop_role(role)
		_narrate(InteractRules.scenery_line(role))
		return true
	if kind == "pickup" or MarkerCatalog.is_pickup(role):
		if role == "medallion":
			if not PrologueRules.has_medallion(Game.session):
				PrologueRules.take_medallion(Game.session)
				Game.show_toast(InventoryRules.pickup_toast("scorched_moon_medallion"))
				_maybe_choice("medallion")
			else:
				_narrate(InteractRules.scenery_line("aldric_fallen"))
			return true
		return _pickup_role(role)
	if kind != "npc" or not MarkerCatalog.is_living_npc(role):
		return false
	if PrologueRules.stage(Game.session) == "v1":
		PrologueRules.note_met(Game.session, role)
		if role == "cinderella_child" and str(Game.session["world"].get("carrying", "")) == "loaf":
			Game.session["world"]["carrying"] = ""
			InventoryRules.take(Game.session, "parish_loaf", 1)
			Game.session["world"]["kindness_done"] = true
			QuestRules.mark(Game.session, "parish_arrival.kindness", "Cinderella takes the warm loaf.")
			_open_dialogue(role, ["Cinderella", "Still warm. Thank you.", "If they write your name wrong, I will fix it."])
			return true
	if PrologueRules.stage(Game.session) == "v4":
		PrologueRules.note_spoken_v4(Game.session, role)
	if role == "shrine_keeper":
		_open_dialogue("shrine_keeper")
		return true
	_open_dialogue(role if role == "cinderella_child" else role.replace("_fallen", ""))
	return true


func _use_parish_prop(cell: Vector2i) -> bool:
	var role := _marker_role_at(cell)
	if role == "":
		return false
	return _use_parish_prop_role(role)


func _use_parish_prop_role(role: String) -> bool:
	if Game.session.is_empty():
		return false
	var line := PrologueRules.try_interact_prop(Game.session, role)
	if line == "":
		return false
	if role.begins_with("rune_") and PrologueRules.runes_complete(Game.session) and not bool(Game.session["world"].get("prologue_combo", false)):
		if _dialogue != null and _dialogue.open:
			_close_dialogue()
		_open_choice("prologue_combo", ["FIRE + SHAPE", "WAIT"])
		if _room != null:
			_place_people(str(Game.session["location"]["zone_id"]))
		return true
	elif role == "dummy" or (PrologueRules.stage(Game.session) == "v3" and role.begins_with("rune_")):
		pass
	if MarkerCatalog.is_pickup(role):
		return _pickup_role(role)
	if role == "dummy" or (PrologueRules.stage(Game.session) == "v3" and role.begins_with("rune_")):
		_open_dialogue("garret", ["Brother Garret", line])
	else:
		_narrate(line)
	if _room != null:
		_place_people(str(Game.session["location"]["zone_id"]))
	return true


func _pickup_role(role: String) -> bool:
	if Game.session.is_empty():
		return false
	var before := InventoryRules.qty(Game.session, str(InventoryRules.ROLE_ITEMS.get(role, "")))
	var line := PrologueRules.try_interact_prop(Game.session, role)
	if line == "":
		return false
	var item_id := str(InventoryRules.ROLE_ITEMS.get(role, ""))
	if item_id != "":
		Game.show_toast(InventoryRules.pickup_toast(item_id))
	else:
		Game.show_toast(line)
	if _dialogue != null and _dialogue.open:
		_close_dialogue()
	if _room != null:
		_place_people(str(Game.session["location"]["zone_id"]))
	if role == "loaf":
		_maybe_choice("loaf_taken")
	elif role == "slate" and before == 0:
		_maybe_choice("first_slate")
	return true


func _narrate(text: String) -> void:
	_open_dialogue("narrator", ["Narrator", text])


func _maybe_choice(trigger: String) -> void:
	if Game.session.is_empty():
		return
	var scene_id := ChoiceRules.due_scene(Game.session, trigger)
	if scene_id == "":
		return
	_open_story_choice(scene_id)


func _marker_role_at(cell: Vector2i) -> String:
	if _room == null:
		return ""
	var mark: Dictionary = _room.marker_at(cell)
	if mark.is_empty() or not bool(mark.get("visible", false)):
		return ""
	return str(mark.get("role", ""))


func _after_zone_enter(zone_id: String) -> void:
	if Game.session.is_empty():
		return
	PrologueRules.ensure(Game.session)
	if zone_id == "saint_caelum" and PrologueRules.parish_ruined(Game.session) and not PrologueRules.has_medallion(Game.session):
		set_clock_minutes(1140)
		if not bool(Game.session["world"].get("aftermath_intro_seen", false)):
			Game.session["world"]["aftermath_intro_seen"] = true
			_narrate(_join_lines(PrologueRules.stage_lines("aftermath")))
			_maybe_choice("aftermath_intro")
	elif zone_id == "saint_caelum" and PrologueRules.stage(Game.session) == "v2":
		_maybe_choice("v2_start")
	elif zone_id == "saint_caelum_woods" and PrologueRules.stage(Game.session) == "v4":
		PrologueRules.send_for_firewood(Game.session)
		_place_people(zone_id)
	elif zone_id == "saint_caelum_woods" and PrologueRules.stage(Game.session) == "woods":
		pass
	elif zone_id == "situla" and PrologueRules.has_medallion(Game.session):
		QuestRules.mark(Game.session, "ashes_of_the_scorched_moon.situla", "Situla keeps its lamps.")
		if PrologueRules.stage(Game.session) != "situla":
			Game.session["world"]["prologue_stage"] = "situla"
		if not bool(Game.session["world"].get("skipped_prologue", false)):
			_maybe_choice("situla_arrive")


func _on_pan_drag(delta: Vector2) -> void:
	if _room == null or Game.paused:
		return
	if _modal_blocks_camera():
		return
	_room.pan_by(delta)


func _modal_blocks_camera() -> bool:
	if _journal != null and _journal.open:
		return true
	if _dialogue != null and _dialogue.open:
		return true
	if _create != null and _create.open:
		return true
	if _map != null and _map.visible:
		return true
	if _chrome != null and str(_chrome.mode) != "":
		return true
	return false


func _update_hover(virtual_position: Vector2) -> void:
	if _room == null:
		return
	var cell := _room.tile_from_virtual(virtual_position)
	var kind := ""
	var label := ""
	if not AquariusRules.building_at_door(str(Game.zone_id), cell).is_empty():
		kind = "door"
		label = str(InteractRules.doc().get("copy", {}).get("enter", "Enter"))
	elif _marker_role_at(cell) != "":
		kind = MarkerCatalog.kind_for(_marker_role_at(cell))
	elif _schedules != null and not _schedules.npc_at(cell).is_empty():
		kind = "npc"
	elif not InteractRules.container_at(str(Game.zone_id), cell).is_empty():
		kind = "container"
	_room.set_hover(cell, kind, label)
	_hover_hint = kind


func _click_world(virtual_position: Vector2) -> bool:
	if _room == null or Game.session.is_empty():
		return false
	var cell := _room.tile_from_virtual(virtual_position)
	var zone_id := str(Game.session["location"]["zone_id"])
	var door := AquariusRules.building_at_door(zone_id, cell)
	if not door.is_empty() or (AquariusRules.is_interior(zone_id) and _room.char_at(cell) == "X"):
		_pending_use = "door"
		_pending_cell = cell
		if _room.cell() == cell or _adjacent(_room.cell(), cell):
			_resolve_pending()
		else:
			_room.walk_to(cell)
		return true
	var mark := _room.marker_at(cell) if _room.has_method("marker_at") else {}
	var role := str(mark.get("role", _marker_role_at(cell)))
	var live := {}
	if _schedules != null:
		live = _schedules.npc_at(cell)
	if (role != "" and bool(mark.get("visible", role != ""))) or not live.is_empty():
		_pending_use = "talk"
		_pending_cell = cell
		if _adjacent(_room.cell(), cell) or _room.cell() == cell:
			_resolve_pending()
		else:
			_room.walk_to(_stand_near(cell))
		return true
	if not InteractRules.container_at(zone_id, cell).is_empty():
		_pending_use = "container"
		_pending_cell = cell
		if _adjacent(_room.cell(), cell) or _room.cell() == cell:
			_resolve_pending()
		else:
			_room.walk_to(_stand_near(cell))
		return true
	if _exit_at(cell):
		_pending_use = "exit"
		_pending_cell = cell
		if _room.cell() == cell:
			_resolve_pending()
		else:
			_room.walk_to(cell)
		return true
	_pending_use = ""
	return false


func _adjacent(a: Vector2i, b: Vector2i) -> bool:
	return absi(a.x - b.x) <= 1 and absi(a.y - b.y) <= 1


func _is_move_key(key: Key) -> bool:
	return key == KEY_W or key == KEY_A or key == KEY_S or key == KEY_D or key == KEY_UP or key == KEY_DOWN or key == KEY_LEFT or key == KEY_RIGHT


func _stand_near(cell: Vector2i) -> Vector2i:
	if _room == null:
		return cell
	if _room.can_walk(cell):
		return cell
	var best := _room.cell()
	var best_d := 999
	for delta in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN, Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
		var at: Vector2i = cell + delta
		if not _room.can_walk(at):
			continue
		var dist := absi(at.x - _room.cell().x) + absi(at.y - _room.cell().y)
		if dist < best_d:
			best_d = dist
			best = at
	return best


func _resolve_pending() -> void:
	var kind := _pending_use
	var cell := _pending_cell
	_pending_use = ""
	if kind == "door":
		if not _apply_building_door(cell):
			_apply_exit(cell)
	elif kind == "talk":
		if _talk_live_npc_at(cell):
			return
		if _talk_parish_at(cell):
			return
		_use_parish_prop(cell)
	elif kind == "container":
		_search_container_at(cell)
	elif kind == "exit":
		_apply_exit(cell)


func enter_door_for_test(cell: Vector2i) -> void:
	if _room != null:
		_room.warp_to(cell)
	_apply_building_door(cell)


func talk_at_for_test(cell: Vector2i) -> void:
	if _room != null:
		_room.warp_to(cell)
	if _talk_live_npc_at(cell):
		return
	_talk_parish_at(cell)


func prologue_advance_for_test() -> void:
	## Headless helper: walk the four vignettes without UI timing.
	if Game.session.is_empty():
		start_prologue(0)
	PrologueRules.apply_creation(Game.session, "ROWAN", "SHORT", "INK", "WARM", "PARISH LINEN")
	PrologueRules.set_trait(Game.session, "trait_far_sight")
	if _create != null and _create.open:
		_create.close_panel()
	PrologueRules.finish_v1(Game.session)
	PrologueRules.apply_leaning(Game.session, "creek")
	for weapon_id in PrologueRules.weapon_families():
		PrologueRules.note_weapon(Game.session, str(weapon_id))
	for rune_id in PrologueRules.doc().get("runes", []):
		PrologueRules.learn_rune(Game.session, str(rune_id))
	PrologueRules.combine_runes(Game.session)
	PrologueRules.finish_v3(Game.session)
	PrologueRules.send_for_firewood(Game.session)
	PrologueRules.gather_firewood(Game.session)
	PrologueRules.begin_aftermath(Game.session)
	_enter_zone("saint_caelum", false)
	PrologueRules.take_medallion(Game.session)
	_enter_zone("situla", false)
	if _room != null:
		_room.warp_to(Vector2i(18, 37))


func _join_lines(lines: Array) -> String:
	var blob := ""
	for line in lines:
		if blob != "":
			blob += " "
		blob += str(line)
	return blob


func enter_asset_vault() -> void:
	if Game.session.is_empty():
		return
	InteractRules.ensure(Game.session)
	Game.session["world"]["debug_vault"] = true
	_enter_zone(InteractRules.vault_zone_id(), false)


func _fade_to_zone(zone_id: String) -> void:
	_enter_zone(zone_id, true)


func _stamp_live_solids() -> void:
	if _room == null or _schedules == null:
		return
	var cells: Array = []
	for npc_id in _schedules._actors.keys():
		var actor: Dictionary = _schedules._actors[npc_id]
		if bool(actor.get("visible", false)):
			cells.append(actor.get("tile", Vector2i(-1, -1)))
	_room.set_extra_solids(cells)


func _search_container_at(cell: Vector2i) -> bool:
	if Game.session.is_empty():
		return false
	InteractRules.ensure(Game.session)
	var zone_id := str(Game.session["location"]["zone_id"])
	var row := InteractRules.container_at(zone_id, cell)
	if row.is_empty():
		return false
	var owner := str(row.get("owner", ""))
	var witnessed := _witness_near(cell)
	if owner != "":
		var theft := InteractRules.take_owned(Game.session, str(row.get("kind", "crate")), zone_id, witnessed)
		if bool(theft.get("theft", false)):
			Game.show_toast(str(theft.get("line", "")))
	var result := InteractRules.search_container(Game.session, str(row.get("id", "")))
	_open_loot(result)
	return true


func _open_loot(result: Dictionary) -> void:
	_chrome.mode = "loot"
	_chrome.tab = 0
	var lines: Array = ["CONTAINER"]
	var item_id := str(result.get("item_id", ""))
	if item_id != "":
		lines.append(InventoryRules.pickup_toast(item_id))
		Game.show_toast(InventoryRules.pickup_toast(item_id))
	lines.append(str(result.get("line", "Nothing of use.")))
	_chrome.lines = lines
	Game.inventory_open = true


func _witness_near(cell: Vector2i) -> bool:
	if _room == null:
		return false
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			var at := cell + Vector2i(dx, dy)
			var mark: Dictionary = _room.marker_at(at)
			if str(mark.get("kind", "")) == "npc":
				return true
			if _schedules != null and not _schedules.npc_at(at).is_empty():
				return true
	return false


func _exit_at(cell: Vector2i) -> bool:
	if Game.session.is_empty():
		return false
	var zone: Dictionary = DataIndex.zone(str(Game.session["location"]["zone_id"]))
	for exit_row in zone.get("exits", []):
		if int(exit_row.get("x", -1)) == cell.x and int(exit_row.get("y", -1)) == cell.y:
			return true
	return false


func _exit_dir(zone: Dictionary, x: int, y: int) -> String:
	var w := int(zone.get("size", {}).get("w", 1))
	var h := int(zone.get("size", {}).get("h", 1))
	if y <= 0:
		return "north"
	if y >= h - 1:
		return "south"
	if x <= 0:
		return "west"
	if x >= w - 1:
		return "east"
	return "south"

