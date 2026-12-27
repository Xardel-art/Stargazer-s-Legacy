extends RefCounted

## Pause menu, settings persistence, compact HUD, and tooltip copy.


static func run(balance: Dictionary) -> Array:
	var failed: Array = []
	_chrome(failed)
	_menu(failed)
	_settings(failed)
	_copy(balance, failed)
	_input(failed)
	return failed


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)


static func _chrome(failed: Array) -> void:
	_ok(PixelChrome.row_inset(0, 20, 3) == 3, "chamfer row 0", failed)
	_ok(PixelChrome.row_inset(1, 20, 3) == 2, "chamfer row 1", failed)
	_ok(PixelChrome.row_inset(2, 20, 3) == 1, "chamfer row 2", failed)
	_ok(PixelChrome.row_inset(3, 20, 3) == 0, "chamfer flat", failed)
	_ok(PixelChrome.row_inset(19, 20, 3) == 3, "chamfer last", failed)
	_ok(PixelChrome.row_inset(18, 20, 3) == 2, "chamfer near end", failed)
	var compact := HudLayout.build(1)
	var roomy := HudLayout.build(2)
	# Previous always-on plaques, scaled with the 768×432 canvas so the share stays the same.
	var previous := 4 * (150 * 58 + 54 * 16 + 30 * 40 * 3 + 14 * 20 + 60 * 50 + 154 * 26)
	_ok(HudLayout.chrome_area(compact) * 100 < previous * 75, "compact hud is smaller", failed)
	_ok(HudLayout.chrome_area(roomy) > HudLayout.chrome_area(compact), "hud scale 2 is larger", failed)
	_ok(HudLayout.chrome_area(roomy) < previous, "roomy hud still under the old shell", failed)
	var vitals: Rect2i = compact["vitals"]
	_ok(vitals.size.y <= 96, "compact vitals are short", failed)
	_ok(vitals.position.y + vitals.size.y <= 100, "compact top band", failed)
	var slots: Array = compact["slots"]
	_ok(slots.size() == 5, "five hotbar slots", failed)
	_ok((slots[0] as Rect2i).size.y <= 32, "compact slots are short", failed)
	_ok((slots[0] as Rect2i).position.y >= 360, "hotbar stays at the bottom", failed)
	_ok((roomy["vitals"] as Rect2i).size.y > vitals.size.y, "roomy vitals grow", failed)
	_placed(compact, "compact", failed)
	_placed(roomy, "roomy", failed)
	var hud: GDScript = load("res://src/ui/hud.gd")
	_ok(bool(hud.call("blocks_point", Vector2(8, 8))), "gold block the cursor", failed)
	_ok(not bool(hud.call("blocks_point", Vector2(384, 240))), "yard center stays walkable", failed)
	var slot: Rect2i = slots[0]
	_ok(bool(hud.call("blocks_point", Vector2(slot.position.x + 2, slot.position.y + 2))), "hotbar blocks the cursor", failed)
	_ok(HudLayout.hit(compact, Vector2(slot.position.x + 2, slot.position.y + 2)) == "attack", "slot 1 is attack", failed)
	_ok(HudLayout.hit(compact, Vector2(10, 6)) == "gold", "gold row hit", failed)
	_ok((compact["clock"] as Rect2i).position.y >= 330, "clock sits at the bottom", failed)
	_ok((compact["portraits"] as Array).is_empty(), "party frames removed", failed)


static func _placed(layout: Dictionary, tag: String, failed: Array) -> void:
	var rects: Array = []
	for key in ["gold", "clock", "chip"]:
		rects.append(layout[key])
	for rect in layout["portraits"]:
		rects.append(rect)
	for rect in layout["slots"]:
		rects.append(rect)
	for i in rects.size():
		var a: Rect2i = rects[i]
		_ok(a.position.x >= 0 and a.position.y >= 0 and a.end.x <= 768 and a.end.y <= 432, "%s inside the canvas" % tag, failed)
		for j in range(i + 1, rects.size()):
			var b: Rect2i = rects[j]
			if _overlaps(a, b):
				failed.append("%s overlap %s and %s" % [tag, a, b])


static func _overlaps(a: Rect2i, b: Rect2i) -> bool:
	return a.position.x < b.end.x and b.position.x < a.end.x and a.position.y < b.end.y and b.position.y < a.end.y


static func _menu(failed: Array) -> void:
	for page in MenuLayout.pages():
		var layout: Dictionary = MenuLayout.build(page)
		var panel: Rect2i = layout["panel"]
		_ok(panel.position.x >= 2 and panel.end.x <= 766 and panel.end.y <= 430, "%s panel fits" % page, failed)
		_ok(panel.position.y >= 84, "%s clears the top hud" % page, failed)
		_ok(int(layout["hint_y"]) >= panel.end.y and int(layout["hint_y"]) + 14 <= 432, "%s hint fits" % page, failed)
		var rows: Array = layout["rows"]
		_ok(rows.size() == MenuModel.rows_for(page).size(), "%s row count" % page, failed)
		var previous_y := panel.position.y
		for i in rows.size():
			var rect: Rect2i = rows[i]["rect"]
			_ok(rect.position.x >= panel.position.x and rect.end.x <= panel.end.x, "%s row x %d" % [page, i], failed)
			_ok(rect.position.y >= previous_y and rect.end.y <= panel.end.y, "%s row y %d" % [page, i], failed)
			previous_y = rect.end.y
			_ok(MenuLayout.hit_index(layout, Vector2(rect.position.x + 3, rect.position.y + 2)) == i, "%s hit %d" % [page, i], failed)
	var menu := MenuModel.new()
	_ok(menu.esc()["op"] == "open" and menu.page() == "pause", "esc opens pause", failed)
	menu.move(1)
	menu.move(1)
	_ok(menu.index == 2, "cursor wraps onto exit", failed)
	_ok(menu.accept()["op"] == "push" and menu.page() == "confirm", "exit asks first", failed)
	_ok(menu.esc()["op"] == "back" and menu.page() == "pause", "esc backs out of confirm", failed)
	_ok(menu.index == 2, "back restores the exit row", failed)
	menu.index = 0
	_ok(menu.accept()["op"] == "resume" and menu.page() == "", "resume closes", failed)
	menu.esc()
	menu.index = 1
	menu.accept()
	_ok(menu.page() == "settings", "settings page", failed)
	menu.accept()
	_ok(menu.page() == "audio", "audio page", failed)
	menu.esc()
	_ok(menu.page() == "settings", "esc returns to settings", failed)
	menu.index = 3
	menu.accept()
	_ok(menu.page() == "controls", "controls page", failed)
	menu.index = 1
	_ok(menu.accept()["op"] == "capture", "rebind waits for a key", failed)
	_ok(menu.esc()["op"] == "cancel_capture" and menu.page() == "controls", "esc cancels rebind", failed)
	menu.close()
	_ok(menu.page() == "", "closed", failed)


static func _settings(failed: Array) -> void:
	_ok(SettingsStore.effective_scale(2, 3) == 2, "chosen scale wins when it fits", failed)
	_ok(SettingsStore.effective_scale(3, 2) == 2, "scale drops to the fit", failed)
	_ok(SettingsStore.effective_scale(2, 2) == 2, "minimum scale", failed)
	_ok(SettingsStore.volume_db(0) == -80.0, "silent bus", failed)
	_ok(absf(SettingsStore.volume_db(100)) < 0.001, "full bus", failed)
	_ok(absf(SettingsStore.volume_db(50) - linear_to_db(0.5)) < 0.001, "half bus", failed)
	_ok(SettingsStore.pace("slow") == 0.7 and SettingsStore.pace("normal") == 1.0 and SettingsStore.pace("fast") == 1.4, "walk pace", failed)
	_ok(SettingsStore.pace("other") == 1.0, "unknown pace", failed)
	var data := SettingsStore.defaults()
	for _i in 30:
		SettingsStore.nudge(data, "audio", "master", 1)
	_ok(int(data["audio"]["master"]) == 100, "master caps at 100", failed)
	for _i in 40:
		SettingsStore.nudge(data, "audio", "master", -1)
	_ok(int(data["audio"]["master"]) == 0, "master floors at 0", failed)
	data = SettingsStore.defaults()
	SettingsStore.nudge(data, "graphics", "scale", 1)
	SettingsStore.nudge(data, "graphics", "scale", 1)
	SettingsStore.nudge(data, "graphics", "scale", 1)
	_ok(int(data["graphics"]["scale"]) == 3, "scale caps at 3", failed)
	SettingsStore.nudge(data, "gameplay", "hud_scale", 1)
	_ok(int(data["gameplay"]["hud_scale"]) == 2, "hud scale 2", failed)
	SettingsStore.nudge(data, "gameplay", "hud_scale", 1)
	_ok(int(data["gameplay"]["hud_scale"]) == 2, "hud scale stays at 2", failed)
	SettingsStore.nudge(data, "gameplay", "walk", 1)
	_ok(str(data["gameplay"]["walk"]) == "fast", "walk fast", failed)
	SettingsStore.nudge(data, "gameplay", "walk", 1)
	_ok(str(data["gameplay"]["walk"]) == "slow", "walk wraps", failed)
	SettingsStore.nudge(data, "graphics", "fullscreen", 1)
	_ok(bool(data["graphics"]["fullscreen"]), "fullscreen toggles", failed)
	SettingsStore.nudge(data, "gameplay", "tooltips", -1)
	_ok(not bool(data["gameplay"]["tooltips"]), "tooltips toggle", failed)
	SettingsStore.set_audio_percent(data, "sfx", 43)
	_ok(int(data["audio"]["sfx"]) == 45, "sfx snaps to 5", failed)
	data["graphics"]["scale"] = 9
	data["gameplay"]["walk"] = "dash"
	SettingsStore.sanitize(data)
	_ok(int(data["graphics"]["scale"]) == 3 and str(data["gameplay"]["walk"]) == "normal", "sanitize", failed)
	SettingsStore.assign_binding(data, "move_north", KEY_S)
	_ok(int(data["controls"]["move_north"]) == KEY_S, "north rebound", failed)
	_ok(int(data["controls"]["move_south"]) == KEY_W, "south swapped", failed)
	_ok(SettingsStore.key_name(0) == "--", "unbound label", failed)
	_ok(SettingsStore.key_name(KEY_ESCAPE) == "ESC", "esc label", failed)
	_ok(SettingsStore.key_name(KEY_W) == "W", "letter label", failed)
	var cfg := ConfigFile.new()
	var saved := SettingsStore.defaults()
	saved["audio"]["music"] = 15
	SettingsStore.write_to(cfg, saved)
	var loaded := SettingsStore.read_from(cfg)
	_ok(int(loaded["audio"]["music"]) == 15, "music roundtrip", failed)
	_ok(int(loaded["audio"]["master"]) == 80, "master default survives", failed)
	var partial := ConfigFile.new()
	partial.set_value("audio", "master", 10)
	var filled := SettingsStore.read_from(partial)
	_ok(int(filled["audio"]["master"]) == 10 and int(filled["audio"]["sfx"]) == 80, "missing keys stay default", failed)
	var path := "user://settings_roundtrip.cfg"
	var disk := ConfigFile.new()
	SettingsStore.write_to(disk, SettingsStore.defaults())
	_ok(disk.save(path) == OK, "settings file saves", failed)
	var read_back := ConfigFile.new()
	_ok(read_back.load(path) == OK, "settings file loads", failed)
	_ok(int(SettingsStore.read_from(read_back)["graphics"]["scale"]) == 2, "saved scale", failed)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var changed := SettingsStore.default_bindings()
	changed["move_north"] = KEY_K
	SettingsStore.install_bindings(changed)
	_ok(_has_key("move_north", KEY_K) and _has_key("move_north", KEY_UP), "rebinding keeps arrows", failed)
	SettingsStore.install_bindings(SettingsStore.default_bindings())
	_ok(_has_key("hotbar_attack", KEY_1) and _has_key("power_cycle", KEY_Q), "default hotbar keys", failed)


static func _copy(balance: Dictionary, failed: Array) -> void:
	var ui: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/strings/en.json"))
	for key in ["hp", "mana", "strain", "stream", "aura", "gap", "power_gem", "powers", "slots", "binds", "menu"]:
		_walk_copy(ui[key], "en.%s" % key, failed)
	var state := {
		"hp": 96, "max_hp": 142, "mana": 67, "mana_max": 67, "strain": 24, "rot_stacks": 0, "stream_pct": 17,
		"path": "martialist", "circle": 0, "gold": 48, "density": "D0", "resistance": 1,
		"active_power": "strength", "stance": 0, "period": "DAY", "clock_display": "10:00",
		"quick_id": "item_crossroads_tonic", "quick_qty": 1, "void_state": false, "portrait_id": "pc",
	}
	var vm: Dictionary = HudViewModel.build(state, ui, balance)
	var drawn := HudViewModel.drawn_strings(vm)
	_ok(HudViewModel.contains_forbidden(drawn, vm["forbidden_labels"]) == "", "hints stay legal", failed)
	var joined := " ".join(drawn).to_upper()
	_ok(joined.find("ATTACK") >= 0 and joined.find("DEFENCE") >= 0 and joined.find("RUNES") >= 0, "slot labels", failed)
	_ok(joined.find("96") >= 0 and joined.find("142") >= 0, "hp tooltip has the numbers", failed)
	_ok(joined.find("DEFENCE") >= 0 and joined.find("DEFENSE") < 0, "defence spelling", failed)
	_ok(joined.find("MANA") >= 0 and joined.find("{") < 0, "mana tooltip filled", failed)
	var slots: Array = vm["hints"]["slots"]
	_ok(slots.size() == 4 and str(slots[0]["key"]) == "1" and str(slots[1]["key"]) == "2", "default key hints", failed)
	_ok(str(vm["hints"]["lines"]["mana"]).find("MANA") >= 0, "mana key is mentioned", failed)
	for line in PixelFont.wrap(str(vm["hints"]["lines"]["mana"]), 220):
		_ok(PixelFont.width(line) <= 220, "tooltip wraps", failed)
		_glyphs(line, "tooltip", failed)
	var custom := SettingsStore.default_bindings()
	custom["hotbar_attack"] = KEY_K
	var rebound: Dictionary = HudViewModel.build(state, ui, balance, custom)
	_ok(str(rebound["hints"]["slots"][0]["key"]) == "K", "attack hint follows the bind", failed)


static func _walk_copy(value, path: String, failed: Array) -> void:
	if typeof(value) == TYPE_DICTIONARY:
		for key in value.keys():
			_walk_copy(value[key], "%s.%s" % [path, str(key)], failed)
	elif typeof(value) == TYPE_ARRAY:
		for i in value.size():
			_walk_copy(value[i], path, failed)
	elif typeof(value) == TYPE_STRING:
		var text := str(value)
		if HudViewModel.contains_forbidden(PackedStringArray([text]), ["MP", "Mana Points", "Steam"]) != "":
			failed.append("%s has a forbidden label" % path)
		_glyphs(text, path, failed)


static func _glyphs(text: String, path: String, failed: Array) -> void:
	var upper := text.to_upper()
	for i in upper.length():
		var ch := upper.substr(i, 1)
		if not PixelFont.GLYPHS.has(ch):
			failed.append("%s missing glyph '%s'" % [path, ch])
			return


static func _input(failed: Array) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var game := tree.root.get_node("Game")
	var menu_script: GDScript = load("res://src/ui/pause_menu.gd")
	var menu: Node = menu_script.new()
	tree.root.add_child(menu)
	menu.handle_input(_key(KEY_ESCAPE))
	_ok(menu.page() == "pause" and bool(game.get("paused")), "esc pauses into the menu", failed)
	menu.handle_input(_key(KEY_ESCAPE))
	_ok(menu.page() == "" and not bool(game.get("paused")), "esc resumes from the root", failed)
	menu.queue_free()
	game.set("paused", false)


static func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	event.echo = false
	return event


static func _has_key(action: String, code: int) -> bool:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey and int(event.keycode) == code:
			return true
	return false
