class_name SettingsStore
extends RefCounted

## Player options for user://settings.cfg. Balance numbers stay in balance.json.
## Walk pace multiplies the exploration rate. It is not a second combat table.

const WALK_ORDER := ["slow", "normal", "fast"]
const WALK_PACE := {"slow": 0.7, "normal": 1.0, "fast": 1.4}
const BIND_ACTIONS := [
	"move_north", "move_south", "move_west", "move_east",
	"hotbar_attack", "hotbar_power", "hotbar_stance", "hotbar_guard", "hotbar_item",
	"power_cycle",
]
const FIXED_ARROWS := {
	"move_north": KEY_UP,
	"move_south": KEY_DOWN,
	"move_west": KEY_LEFT,
	"move_east": KEY_RIGHT,
}
const FIXED_PAD := {
	"move_north": JOY_BUTTON_DPAD_UP,
	"move_south": JOY_BUTTON_DPAD_DOWN,
	"move_west": JOY_BUTTON_DPAD_LEFT,
	"move_east": JOY_BUTTON_DPAD_RIGHT,
}


static func defaults() -> Dictionary:
	return {
		"audio": {"master": 80, "music": 70, "sfx": 80},
		"graphics": {"scale": 4, "fullscreen": false, "vsync": true},
		"gameplay": {"walk": "normal", "tooltips": true, "hud_scale": 1, "reduce_flash": false},
		"controls": default_bindings(),
	}


static func default_bindings() -> Dictionary:
	return {
		"move_north": KEY_W,
		"move_south": KEY_S,
		"move_west": KEY_A,
		"move_east": KEY_D,
		"hotbar_attack": KEY_1,
		"hotbar_power": KEY_2,
		"hotbar_stance": KEY_3,
		"hotbar_guard": KEY_4,
		"hotbar_item": KEY_5,
		"power_cycle": KEY_Q,
	}


static func pace(walk: String) -> float:
	if WALK_PACE.has(walk):
		return float(WALK_PACE[walk])
	return 1.0


static func volume_db(percent: int) -> float:
	var clamped := clampi(percent, 0, 100)
	if clamped <= 0:
		return -80.0
	return linear_to_db(float(clamped) / 100.0)


static func effective_scale(chosen: int, fit: int) -> int:
	return clampi(mini(chosen, fit), 2, 6)


static func write_to(cfg: ConfigFile, data: Dictionary) -> void:
	for section in ["audio", "graphics", "gameplay", "controls"]:
		var block: Dictionary = data[section]
		for key in block.keys():
			cfg.set_value(section, str(key), block[key])


static func read_from(cfg: ConfigFile) -> Dictionary:
	var data := defaults()
	for section in ["audio", "graphics", "gameplay", "controls"]:
		if not cfg.has_section(section):
			continue
		for key in data[section].keys():
			if cfg.has_section_key(section, str(key)):
				data[section][key] = cfg.get_value(section, str(key))
	sanitize(data)
	return data


static func sanitize(data: Dictionary) -> void:
	for key in ["master", "music", "sfx"]:
		data["audio"][key] = clampi(int(data["audio"][key]), 0, 100)
	data["graphics"]["scale"] = clampi(int(data["graphics"]["scale"]), 2, 6)
	data["graphics"]["fullscreen"] = bool(data["graphics"]["fullscreen"])
	data["graphics"]["vsync"] = bool(data["graphics"]["vsync"])
	var walk := str(data["gameplay"]["walk"])
	if not WALK_ORDER.has(walk):
		walk = "normal"
	data["gameplay"]["walk"] = walk
	data["gameplay"]["tooltips"] = bool(data["gameplay"]["tooltips"])
	data["gameplay"]["hud_scale"] = clampi(int(data["gameplay"]["hud_scale"]), 1, 2)
	data["gameplay"]["reduce_flash"] = bool(data["gameplay"].get("reduce_flash", false))
	var base := default_bindings()
	var clean := {}
	var incoming: Dictionary = data["controls"]
	for key in base.keys():
		clean[key] = int(incoming[key]) if incoming.has(key) else int(base[key])
	data["controls"] = clean


static func nudge(data: Dictionary, page: String, id: String, direction: int) -> void:
	var step := 1 if direction >= 0 else -1
	match page:
		"audio":
			if data["audio"].has(id):
				data["audio"][id] = clampi(int(data["audio"][id]) + step * 5, 0, 100)
		"graphics":
			if id == "scale":
				data["graphics"]["scale"] = clampi(int(data["graphics"]["scale"]) + step, 2, 6)
			elif id == "fullscreen":
				data["graphics"]["fullscreen"] = not bool(data["graphics"]["fullscreen"])
			elif id == "vsync":
				data["graphics"]["vsync"] = not bool(data["graphics"]["vsync"])
		"gameplay":
			if id == "walk":
				var index := WALK_ORDER.find(str(data["gameplay"]["walk"]))
				if index < 0:
					index = 1
				data["gameplay"]["walk"] = WALK_ORDER[posmod(index + step, WALK_ORDER.size())]
			elif id == "tooltips":
				data["gameplay"]["tooltips"] = not bool(data["gameplay"]["tooltips"])
			elif id == "hud_scale":
				data["gameplay"]["hud_scale"] = clampi(int(data["gameplay"]["hud_scale"]) + step, 1, 2)
			elif id == "reduce_flash":
				data["gameplay"]["reduce_flash"] = not bool(data["gameplay"]["reduce_flash"])
	sanitize(data)


static func set_audio_percent(data: Dictionary, id: String, percent: int) -> void:
	if not data["audio"].has(id):
		return
	var snapped := int(round(float(percent) / 5.0)) * 5
	data["audio"][id] = clampi(snapped, 0, 100)


static func assign_binding(data: Dictionary, action: String, code: int) -> void:
	var controls: Dictionary = data["controls"]
	if not controls.has(action) or code == 0:
		return
	var previous := int(controls[action])
	for key in controls.keys():
		if str(key) == action:
			continue
		if int(controls[key]) == code:
			controls[key] = previous
	controls[action] = code


static func key_name(code: int) -> String:
	if code == 0:
		return "--"
	match code:
		KEY_ESCAPE:
			return "ESC"
		KEY_SPACE:
			return "SPC"
		KEY_ENTER, KEY_KP_ENTER:
			return "ENT"
		KEY_TAB:
			return "TAB"
		KEY_UP:
			return "UP"
		KEY_DOWN:
			return "DN"
		KEY_LEFT:
			return "LT"
		KEY_RIGHT:
			return "RT"
		KEY_BACKSPACE:
			return "BS"
	var raw := OS.get_keycode_string(code).to_upper()
	var clean := ""
	for i in raw.length():
		var ch := raw.substr(i, 1)
		if PixelFont.GLYPHS.has(ch):
			clean += ch
	if clean.is_empty():
		return "KEY"
	if clean.length() > 4:
		return clean.substr(0, 4)
	return clean


static func install_bindings(bindings: Dictionary) -> void:
	for action in BIND_ACTIONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		InputMap.action_erase_events(action)
		var code := int(bindings.get(action, 0))
		if code != 0:
			var event := InputEventKey.new()
			event.keycode = code as Key
			InputMap.action_add_event(action, event)
		if FIXED_ARROWS.has(action):
			var arrow := int(FIXED_ARROWS[action])
			if arrow != code:
				var extra := InputEventKey.new()
				extra.keycode = arrow as Key
				InputMap.action_add_event(action, extra)
		if FIXED_PAD.has(action):
			var pad := InputEventJoypadButton.new()
			pad.button_index = int(FIXED_PAD[action]) as JoyButton
			InputMap.action_add_event(action, pad)
