extends RefCounted

static func run(balance: Dictionary) -> Array:
	var failed: Array = []
	_scale(balance, failed)
	_iso(balance, failed)
	_clock(failed)
	_hud(balance, failed)
	_data(balance, failed)
	return failed


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)


static func _scale(balance: Dictionary, failed: Array) -> void:
	_ok(IsoMath.integer_scale(1536, 864, balance) == 2, "2x village", failed)
	_ok(IsoMath.integer_scale(1280, 720, balance) == 1, "720p letterboxes 1x", failed)
	_ok(IsoMath.integer_scale(1920, 1080, balance) == 2, "1080p is 2x", failed)
	_ok(IsoMath.integer_scale(1919, 1079, balance) == 2, "just under 1080p stays 2x", failed)
	_ok(IsoMath.integer_scale(2304, 1296, balance) == 3, "3x", failed)
	_ok(IsoMath.integer_scale(3840, 2160, balance) == 3, "cap at 3x", failed)
	_ok(IsoMath.integer_scale(768, 432, balance) == 1, "1x", failed)
	_ok(IsoMath.integer_scale(1152, 648, balance) == 1, "under 2x", failed)
	_ok(IsoMath.integer_scale(100, 100, balance) == 1, "minimum allowed scale", failed)
	var box := IsoMath.letterbox(1280, 720, 1, balance)
	_ok(box == Rect2i(256, 144, 768, 432), "720p letterbox rect", failed)
	_ok(IsoMath.integer_scale(1280, 720, balance) != 10, "never 10/3 runtime", failed)


static func _iso(balance: Dictionary, failed: Array) -> void:
	var origin := Vector2.ZERO
	var a := IsoMath.project(1, 0, 0, origin, balance)
	var b := IsoMath.project(0, 1, 0, origin, balance)
	var c := IsoMath.project(1, 1, 1, origin, balance)
	_ok(a == Vector2(32, 16), "project +mx", failed)
	_ok(b == Vector2(-32, 16), "project +my", failed)
	_ok(c == Vector2(0, 0), "elevation lifts one tile", failed)
	_ok(IsoMath.tile_at(Vector2(32, 16), origin, balance) == Vector2i(1, 0), "inverse +mx", failed)
	_ok(IsoMath.tile_at(Vector2(0, 32), origin, balance) == Vector2i(1, 1), "inverse south", failed)
	var step := IsoMath.soft_follow(Vector2(0, 0), Vector2(10, 4))
	_ok(step == Vector2(2, 1), "soft follow steps in whole pixels", failed)
	_ok(IsoMath.soft_follow(Vector2(9, 0), Vector2(10, 0)) == Vector2(10, 0), "soft follow finishes", failed)
	_ok(IsoMath.soft_follow(Vector2(3, 3), Vector2(3, 3)) == Vector2(3, 3), "soft follow holds", failed)
	var clamped := IsoMath.clamp_camera(Vector2(-40, 10), Rect2(0, 0, 800, 400), Vector2(768, 432))
	_ok(clamped.x == roundf(clamped.x) and clamped.y == roundf(clamped.y), "camera stays integral", failed)
	_ok(IsoMath.facing_from_delta(Vector2i(1, 0)) == "se", "facing se", failed)
	_ok(IsoMath.facing_from_delta(Vector2i(0, 1)) == "sw", "facing sw", failed)
	_ok(IsoMath.screen_step(true, false, false, true) == Vector2i(0, -1), "north east step", failed)
	_ok(IsoMath.screen_step(false, true, false, false) == Vector2i(1, 1), "south step", failed)


static func _clock(failed: Array) -> void:
	var periods := [
		{"id": "NIGHT", "start_hour": 0, "end_hour": 5},
		{"id": "DAWN", "start_hour": 5, "end_hour": 8},
		{"id": "DAY", "start_hour": 8, "end_hour": 17},
		{"id": "DUSK", "start_hour": 17, "end_hour": 20},
		{"id": "NIGHT", "start_hour": 20, "end_hour": 24},
	]
	_ok(IsoMath.period_for(0, periods) == "NIGHT", "hour 0", failed)
	_ok(IsoMath.period_for(4, periods) == "NIGHT", "hour 4", failed)
	_ok(IsoMath.period_for(5, periods) == "DAWN", "hour 5", failed)
	_ok(IsoMath.period_for(7, periods) == "DAWN", "hour 7", failed)
	_ok(IsoMath.period_for(8, periods) == "DAY", "hour 8", failed)
	_ok(IsoMath.period_for(16, periods) == "DAY", "hour 16", failed)
	_ok(IsoMath.period_for(17, periods) == "DUSK", "hour 17", failed)
	_ok(IsoMath.period_for(19, periods) == "DUSK", "hour 19", failed)
	_ok(IsoMath.period_for(20, periods) == "NIGHT", "hour 20", failed)
	_ok(IsoMath.period_for(23, periods) == "NIGHT", "hour 23", failed)


static func _hud(balance: Dictionary, failed: Array) -> void:
	var ui := {
		"hp": "HP",
		"mana": "MANA",
		"strain": "RESERVE",
		"stream": "AURA",
		"aura": {"none": "No Aura", "gas": "Gas", "liquid": "Liquid", "aura_sword": "Aura Sword"},
		"gap": {"safe": "Safe", "pressured": "Pressured", "harsh": "Harsh", "lethal": "Lethal"},
		"power_gem": {"strength": "STR", "defence": "DEF", "speed": "SPD"},
	}
	var hub := _state("martialist", "D0", 0, "strength", 0)
	var vm: Dictionary = HudViewModel.build(hub, ui, balance)
	var text := HudViewModel.visible_text(vm)
	_ok(text[0] == "HP" and text[1] == "MANA", "label order", failed)
	_ok(HudViewModel.contains_forbidden(text, vm["forbidden_labels"]) == "", "hub labels clean", failed)
	_ok(not bool(vm["cluster_chip"]["visible"]), "chip hidden in hub", failed)
	_ok(text.find("D1") < 0 and text.find("Safe") < 0, "hub does not draw the chip", failed)
	_ok(vm["companion_slots"][0] == null and vm["companion_slots"][1] == null, "two empty slots", failed)
	var cluster := _state("martialist", "D1", 1, "defence", 0)
	var shown: Dictionary = HudViewModel.build(cluster, ui, balance)
	var shown_text := HudViewModel.visible_text(shown)
	_ok(bool(shown["cluster_chip"]["visible"]), "chip visible in cluster", failed)
	_ok(shown_text.find("D1") >= 0 and shown_text.find("R1") >= 0 and shown_text.find("Safe") >= 0, "chip reads D and R", failed)
	_ok(str(shown["portrait"]["power_gem"]) == "DEF", "defence gem spelling", failed)
	_ok(HudViewModel.contains_forbidden(shown_text, shown["forbidden_labels"]) == "", "cluster labels clean", failed)
	var mage := _state("mage", "D2", 1, "strength", 3)
	mage["stream_pct"] = 100
	var mage_vm: Dictionary = HudViewModel.build(mage, ui, balance)
	var mage_text := HudViewModel.visible_text(mage_vm)
	_ok(str(mage_vm["mana"]["label"]) == "MANA", "mage mana label", failed)
	_ok(mage_text.find("MANA") >= 0, "mage mana slot", failed)
	_ok(str(mage_vm["cluster_chip"]["gap_state"]) == "pressured", "mage chip pressured", failed)
	_ok(HudViewModel.contains_forbidden(mage_text, mage_vm["forbidden_labels"]) == "", "mage labels clean", failed)
	var poisoned := PackedStringArray(["HP", "Steam"])
	_ok(HudViewModel.contains_forbidden(poisoned, ["MP", "Mana Points", "Steam"]) != "", "detector catches Steam", failed)


static func _state(path: String, density: String, resist: int, power: String, circle: int) -> Dictionary:
	return {
		"hp": 96,
		"max_hp": 142,
		"strain": 24,
		"rot_stacks": 0,
		"stream_pct": 17,
		"path": path,
		"circle": circle,
		"gold": 48,
		"density": density,
		"resistance": resist,
		"active_power": power,
		"stance": 0,
		"period": "DAY",
		"clock_display": "10:00",
		"quick_id": "item_crossroads_tonic",
		"quick_qty": 1,
		"void_state": false,
		"portrait_id": "pc",
	}


static func _data(balance: Dictionary, failed: Array) -> void:
	_ok(int(balance["combat"]["K"]) == 6, "K", failed)
	_ok(int(balance["combat"]["rps_shift"]) == 6, "rps", failed)
	_ok(str(balance["combat"]["rps_wins"]["strength"]) == "defence", "defence spelling in data", failed)
	var stance: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/abilities/stances/stance_2.json"))
	_ok(int(stance["eml_bonus"]) == 12 and bool(stance["boosts_move_speed"]) == false, "stance 2", failed)
	var starter: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/units/pc_templates/pc_starter.json"))
	_ok(Formulas.creation_valid(starter["stats"], balance), "starter creation", failed)
	_ok(Resistance.resistance_points(int(starter["stats"]["con"]), int(starter["mana"]["level"]), false, 0, 0, balance) == 1, "starter resistance", failed)
	_ok(str(starter["display_name"]).find("Defense") < 0, "starter spelling", failed)
