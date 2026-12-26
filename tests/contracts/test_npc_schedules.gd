extends RefCounted

## Situla daily windows, live NPC talk, wolf exclusion, and clock snaps.


static func run(_balance: Dictionary) -> Array:
	var failed: Array = []
	_ok(ScheduleRules.window_for(0) == "night_sleep", "midnight sleep", failed)
	_ok(ScheduleRules.window_for(359) == "night_sleep", "pre dawn sleep", failed)
	_ok(ScheduleRules.window_for(360) == "morning", "morning start", failed)
	_ok(ScheduleRules.window_for(539) == "morning", "morning end", failed)
	_ok(ScheduleRules.window_for(540) == "work", "work start", failed)
	_ok(ScheduleRules.window_for(1019) == "work", "work end", failed)
	_ok(ScheduleRules.window_for(1020) == "evening_social", "evening start", failed)
	_ok(ScheduleRules.window_for(1259) == "evening_social", "evening end", failed)
	_ok(ScheduleRules.window_for(1260) == "night_sleep", "night start", failed)
	_ok(ScheduleRules.window_for(1439) == "night_sleep", "night end", failed)

	var session := {"world": {"aquarius_resolution": "", "drying_locks": "none"}, "flags": {"situla_wolf_cleared": false}}
	var npcs: Array = ScheduleRules.zone_doc("situla").get("npcs", [])
	_ok(npcs.size() >= 13, "thirteen scheduled villagers", failed)
	for npc in npcs:
		if npc.has("spawn_if"):
			continue
		var state := ScheduleRules.resolve_npc_state(str(npc["npc_id"]), 600, session)
		var home: Dictionary = npc.get("home_glyph", {})
		var tile: Array = home.get("tile", [0, 0])
		_ok(str(state.get("zone_id", "")) == str(home.get("zone_id", "")), "%s work zone" % npc["npc_id"], failed)
		_ok(state.get("tile", Vector2i(-1, -1)) == Vector2i(int(tile[0]), int(tile[1])), "%s work tile" % npc["npc_id"], failed)
		_ok(bool(state.get("visible", false)), "%s visible at 10:00" % npc["npc_id"], failed)

	var bren_night := ScheduleRules.resolve_npc_state("npc_situla_bren", 1320, session)
	_ok(str(bren_night.get("zone_id", "")) == "situla_sluicewright_shop", "bren sleeps in the shop", failed)
	_ok(bren_night.get("tile", Vector2i.ZERO) == Vector2i(2, 4), "bren night tile", failed)
	_ok(not bool(bren_night.get("visible", true)) and not bool(bren_night.get("interactable", true)), "bren hidden at night", failed)
	var kale_night := ScheduleRules.resolve_npc_state("npc_situla_kale", 1320, session)
	_ok(str(kale_night.get("zone_id", "")) == "situla" and kale_night.get("tile") == Vector2i(33, 24), "kale sleeps on the dock", failed)
	_ok(bool(kale_night.get("visible", false)), "kale visible sleeper", failed)
	var from_state := {"zone_id": "situla", "tile": Vector2i(24, 11)}
	var plan: Array = ScheduleRules.transition_plan("npc_situla_bren", from_state, bren_night)
	var saw_approach := false
	var saw_door := false
	for leg in plan:
		var walk: Vector2i = leg.get("walk_to", Vector2i(-1, -1))
		if walk == Vector2i(25, 11):
			saw_approach = true
		if walk == Vector2i(25, 10):
			saw_door = true
	_ok(saw_approach, "bren night path uses shop approach", failed)
	_ok(not saw_door, "bren night path never stops on the door", failed)

	var blocked := ScheduleRules.forbidden_tiles("situla", session)
	_ok(blocked.has("6,34") and blocked.has("0,28") and blocked.has("13,34"), "wolf buffer tiles", failed)
	for npc in npcs:
		if npc.has("spawn_if"):
			continue
		for minute in range(0, 1440, 10):
			var state := ScheduleRules.resolve_npc_state(str(npc["npc_id"]), minute, session)
			if str(state.get("zone_id", "")) != "situla":
				continue
			var tile: Vector2i = state.get("tile", Vector2i.ZERO)
			_ok(not blocked.has("%d,%d" % [tile.x, tile.y]), "%s stays out of wolf corner" % npc["npc_id"], failed)

	_ok(ScheduleRules.clock_jumped(1320, 420), "backward rest jump", failed)
	_ok(not ScheduleRules.clock_jumped(600, 601), "one minute is not a jump", failed)
	_ok(ScheduleRules.clock_jumped(1300, 420), "same-day rest jump", failed)
	var morning := ScheduleRules.resolve_npc_state("npc_situla_bren", 420, session)
	_ok(str(morning.get("window_id", "")) == "morning", "rest lands in morning", failed)

	session["world"]["aquarius_resolution"] = "free_sluices"
	var resolved_lines: Array = ScheduleRules.dialogue_for("npc_situla_bren", 1080, session)
	_ok(str(resolved_lines[1]).contains("canal runs free"), "resolution beats schedule", failed)
	session["world"]["aquarius_resolution"] = ""
	session["world"]["drying_locks"] = "started"
	var quest_lines: Array = ScheduleRules.dialogue_for("npc_situla_bren", 1080, session)
	_ok(str(quest_lines[1]).contains("Raiders"), "quest beats schedule", failed)
	session["world"]["drying_locks"] = "none"
	var evening: Array = ScheduleRules.dialogue_for("npc_situla_bren", 1080, session)
	_ok(str(evening[1]).contains("Wheel can rest"), "evening schedule line", failed)
	var idle: Array = ScheduleRules.dialogue_for("npc_situla_bren", 600, session)
	_ok(str(idle[1]).contains("lower locks"), "work idle line", failed)
	var halda: Array = ScheduleRules.dialogue_for("npc_situla_halda", 600, session)
	_ok(str(halda[0]).contains("Halda"), "halda named", failed)
	_ok(str(halda[1]) != "...", "halda has a day line", failed)

	var tree := Engine.get_main_loop() as SceneTree
	var boot: Node = load("res://scenes/m4/m4_boot.tscn").instantiate()
	tree.root.add_child(boot)
	boot.boot_now()
	boot.confirm_preset(0)
	boot.set_clock_minutes(1080)
	boot.arrive(Vector2i(9, 17))
	_ok(str(Game.zone_id) == "situla_tea_hearth", "evening tea house open", failed)
	boot._room.warp_to(Vector2i(4, 5))
	boot._interact()
	_ok(str(boot._chrome.mode) == "talk", "evening bren talk opens", failed)
	_ok(boot._schedules.actor_state("npc_situla_bren") == "PAUSED_TALKING", "talk pauses npc", failed)
	boot.press_key(KEY_ENTER)
	_ok(str(boot._chrome.mode) == "", "talk closes", failed)
	_ok(boot._schedules.actor_state("npc_situla_bren") == "IDLE", "bren resumes idle", failed)
	boot.arrive(Vector2i(3, 6))
	boot._room.warp_to(Vector2i(24, 11))
	boot._interact()
	_ok(str(boot._chrome.mode) != "talk", "old work glyph stays silent", failed)
	boot.free()
	Game.session = {}
	Game.paused = false
	Game.mode = "explore"
	Game.inventory_open = false
	return failed


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)
