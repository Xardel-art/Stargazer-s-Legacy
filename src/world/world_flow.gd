class_name WorldFlow
extends Node

## Switches hubs, the parchment, and service talk. Combat stays a stub.

var room: IsoRoom
var roads: OverworldMap
var speech: SpeechPanel

func setup(world: Node2D, hud_layer: CanvasLayer) -> void:
	room = IsoRoom.new()
	room.name = "IsoRoom"
	world.add_child(room)
	roads = OverworldMap.new()
	roads.name = "OverworldMap"
	world.add_child(roads)
	roads.visible = false
	roads.set_process(false)
	speech = SpeechPanel.new()
	speech.name = "SpeechPanel"
	hud_layer.add_child(speech)
	var banner := EventBanner.new()
	banner.name = "EventBanner"
	hud_layer.add_child(banner)
	room.exited.connect(_on_exit)
	room.alerted.connect(_on_alert)
	roads.arrived.connect(_on_arrived)
	roads.enter_requested.connect(_on_enter_node)
	roads.rejected.connect(_on_rejected)
	speech.chose.connect(_on_choice)
	Game.node_id = str(DataIndex.overworld["start_node"])
	enter_zone(Game.zone_id, "spawn")


func blocks_cancel() -> bool:
	return speech != null and speech.open


func close_speech() -> void:
	if speech == null:
		return
	speech.close_panel()
	if room:
		room.suppress = false


func set_pointer(point: Vector2) -> void:
	if speech:
		speech.set_pointer(point)


func clear_pointer() -> void:
	pass


func on_pointer_down(point: Vector2) -> void:
	if speech and speech.open:
		speech.on_pointer_down(point)


func on_click(point: Vector2) -> void:
	if Game.paused:
		return
	if speech and speech.open:
		speech.on_pointer_down(point)
		return
	if Game.on_overworld:
		roads.on_click(point)
	elif room:
		room.on_click(point)


func handle_input(event: InputEvent) -> bool:
	if speech and speech.open:
		return speech.handle_input(event)
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return false
	var key := event as InputEventKey
	if key.keycode != KEY_E and key.keycode != KEY_ENTER and key.keycode != KEY_KP_ENTER:
		if Game.on_overworld and not roads.traveling:
			var step := IsoMath.screen_step(
				event.is_action("move_north"),
				event.is_action("move_south"),
				event.is_action("move_west"),
				event.is_action("move_east")
			)
			if step != Vector2i.ZERO:
				return roads.try_move(step)
		return false
	if Game.on_overworld:
		roads.request_enter()
		return true
	_talk()
	return true


func try_strike() -> bool:
	if Game.on_overworld or room == null or speech.open or Game.paused:
		return false
	var marker := room.dummy_marker()
	if marker.is_empty():
		return false
	var result := TrainingStrike.resolve(_attacker(), _defender(marker), _stance_row(), Balance.data, DataIndex.ui["world"])
	Game.apply_training(result)
	room.apply_hit(int(result["damage"]), str(result["readout"]), str(result["strain_line"]))
	return true


func enter_zone(zone_id: String, entry_name: String) -> void:
	close_speech()
	Game.on_overworld = false
	Game.zone_id = zone_id
	roads.visible = false
	roads.set_process(false)
	room.visible = true
	room.set_process(true)
	room.setup(DataIndex.zone(zone_id), entry_name)
	SignalBus.zone_entered.emit(zone_id)
	_greet()


func enter_overworld(node: String) -> void:
	close_speech()
	Game.on_overworld = true
	Game.node_id = node
	room.visible = false
	room.set_process(false)
	room.suppress = false
	roads.visible = true
	roads.set_process(true)
	roads.setup(DataIndex.overworld, node)
	SignalBus.zone_entered.emit("overworld")


func debug_zone(zone_id: String, entry_name: String = "spawn") -> void:
	enter_zone(zone_id, entry_name)


func debug_overworld() -> void:
	enter_overworld(str(DataIndex.overworld["start_node"]))


func debug_strike() -> void:
	if room == null:
		return
	var cell := room._dummy_cell()
	room.debug_place(Vector2i(cell.x, cell.y + 1))
	try_strike()


func debug_stealth() -> void:
	enter_zone("academy_courtyard", "spawn")
	room.debug_pose_guard(0, Vector2i(18, 18), Vector2i(1, 1))
	room.debug_place(Vector2i(17, 17))
	room._sense()


func _talk() -> void:
	var marker := room.nearest_marker()
	if marker.is_empty():
		return
	if str(marker.get("kind", "")) == "dummy":
		room.reset_dummy()
		Game.clear_training_strain()
		Game.show_banner(str(DataIndex.ui["world"]["reset"]))
		return
	_open_marker(marker)


func _open_marker(marker: Dictionary) -> void:
	var payload := marker.duplicate(true)
	if str(payload.get("unit_id", "")) != "":
		var unit: Dictionary = DataIndex.unit(str(payload["unit_id"]))
		if unit.has("display_name"):
			payload["title"] = str(unit["display_name"])
	speech.present(payload, _options_for(payload))
	room.suppress = true


func _options_for(marker: Dictionary) -> Array:
	var words: Dictionary = DataIndex.ui["world"]
	var service := str(marker.get("service", ""))
	var leave := {"id": "leave", "label": str(words["leave"])}
	match service:
		"rest":
			return [{"id": "rest", "label": str(words["rest"])}, leave]
		"shrine":
			return [{"id": "purify", "label": str(words["purify"])}, leave]
		"merchant":
			return [{"id": "pack", "label": str(words["buy"])}, leave]
		"apothecary":
			return [{"id": "tonic", "label": str(words["buy"])}, leave]
		_:
			return [leave]


func _on_choice(option_id: String, payload: Dictionary) -> void:
	var words: Dictionary = DataIndex.ui["world"]
	match option_id:
		"leave":
			close_speech()
		"rest":
			var before := Game.rot_stacks
			Game.recover(str(payload.get("place", "hub")))
			close_speech()
			var line := str(words["rested"])
			if Game.rot_stacks > 0 and before > 0:
				line = "%s\n%s" % [line, str(words["rot_remains"])]
			Game.show_banner(line)
		"purify":
			var stacks := Game.rot_stacks
			Game.recover("shrine")
			close_speech()
			Game.show_banner(str(words["purified"] if stacks > 0 else words["no_rot"]))
		"pack":
			if not Game.buy_pack(int(payload.get("cost", 0))):
				speech.set_body(str(words["poor"]))
				return
			close_speech()
			Game.show_banner(str(words["pack"]))
		"tonic":
			var item: Dictionary = DataIndex.item(str(payload.get("item_id", "")))
			if not Game.buy_tonic(int(payload.get("cost", 0)), HubServices.tonic_bonus(item), HubServices.tonic_minutes(item)):
				speech.set_body(str(words["poor"]))
				return
			close_speech()
			Game.show_banner(str(words["tonic"]))


func _on_exit(dest: String, entry_name: String) -> void:
	call_deferred("_go", dest, entry_name)


func _go(dest: String, entry_name: String) -> void:
	if dest.begins_with("zone:"):
		var entry := entry_name if entry_name != "" else "spawn"
		enter_zone(dest.substr(5), entry)
	elif dest.begins_with("overworld:"):
		enter_overworld(dest.substr(10))


func _on_alert(encounter_id: String) -> void:
	EncounterStub.fire(Game.zone_id, encounter_id)
	var words: Dictionary = DataIndex.ui["world"]
	Game.show_banner("%s\n%s" % [str(words["alert"]), str(words["held"])])


func _on_arrived(node: String) -> void:
	var hours := ValleyTravel.hours_between(DataIndex.overworld, roads.travel_from, node)
	Game.node_id = node
	TimeSystem.advance_hours(hours)
	Game.show_banner(TimeSystem.period())


func _on_enter_node(node: String) -> void:
	var zone_id := ValleyTravel.zone_for(DataIndex.overworld, node)
	if zone_id == "":
		return
	enter_zone(zone_id, "from_overworld")


func _on_rejected() -> void:
	Game.show_banner(str(DataIndex.ui["world"]["no_road"]))


func _greet() -> void:
	for entry in room.map.markers:
		var row: Dictionary = entry
		if bool(row.get("greet", false)):
			_open_marker(row)
			return


func _attacker() -> Dictionary:
	return {
		"stats": Game.stats,
		"mana_level": Game.mana_level,
		"stream_pct": Game.stream_pct,
		"power": Game.active_power,
		"tier": Game.power_tier,
		"stance": Game.stance,
		"strain": Game.strain,
		"rot_stacks": Game.rot_stacks,
	}


func _defender(marker: Dictionary) -> Dictionary:
	return {
		"stats": marker["stats"],
		"mana_level": int(marker.get("mana_level", 1)),
		"stream_pct": int(marker.get("stream_pct", 0)),
		"power": str(marker.get("power", "defence")),
		"tier": str(marker.get("tier", "novice")),
		"can_rps": bool(marker.get("can_rps", true)),
	}


func _stance_row() -> Dictionary:
	var stances: Array = Balance.data["phase1_caps"]["stances"]
	var index := clampi(Game.stance, 0, stances.size() - 1)
	return DataIndex.ability(str(stances[index]))
