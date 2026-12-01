class_name HudChrome
extends Control

## Native 384×216 riveted brass / dark-slate shell. Text comes only from the HUD ViewModel.

const VITALS := Rect2(4, 4, 150, 58)
const GOLD := Rect2(4, 64, 54, 16)
const CHIP := Rect2(60, 64, 94, 16)
const PORTRAIT_AT := Vector2(164, 4)
const PORTRAIT := Vector2(30, 40)
const PORTRAIT_STEP := 34
const VIAL := Rect2(302, 8, 14, 20)
const CLOCK := Rect2(320, 4, 60, 50)
const HOTBAR := Rect2(115, 186, 154, 26)
const SLOT := 26
const SLOT_GAP := 6

var _pal: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2.ZERO
	size = Vector2(384, 216)
	_pal = DataIndex.art["palette"]
	set_process(true)


func _process(_delta: float) -> void:
	queue_redraw()


static func blocks_point(point: Vector2) -> bool:
	for rect in [VITALS, GOLD, CLOCK, HOTBAR, Rect2(PORTRAIT_AT, Vector2(98, 40)), VIAL]:
		if rect.has_point(point):
			return true
	if CHIP.has_point(point) and str(DataIndex.zone(Game.zone_id)["density"]) != "D0":
		return true
	return false


func _draw() -> void:
	var vm := HudViewModel.build(Game.view_state(), DataIndex.ui, Balance.data)
	_plaque(VITALS)
	_vitals(vm)
	_plaque(GOLD)
	_coin(Vector2i(8, 68))
	PixelFont.draw(self, Vector2i(18, 68), str(vm["gold"]), _c("gold"))
	var chip: Dictionary = vm["cluster_chip"]
	if bool(chip["visible"]):
		_plaque(CHIP)
		var chip_text := "%s R%d %s" % [str(chip["density"]), int(chip["resistance"]), str(chip["gap_label"])]
		PixelFont.draw(self, Vector2i(66, 68), chip_text, _gap_color(str(chip["gap_state"])))
	_portraits(vm)
	_vial(int(vm["quick_item"]["qty"]))
	_clock(vm)
	_hotbar(vm)
	if Game.paused:
		draw_rect(Rect2(0, 0, 384, 216), Color(0, 0, 0, 0.45), true)
		var label := "PAUSED"
		var tw := PixelFont.width(label)
		_plaque(Rect2(192 - tw * 0.5 - 8, 96, tw + 16, 20))
		PixelFont.draw(self, Vector2i(int(192 - tw * 0.5), 102), label, _c("brass_hi"))


func _vitals(vm: Dictionary) -> void:
	_icon_heart(Vector2i(8, 8))
	_icon_circuit(Vector2i(8, 20))
	_icon_swirl(Vector2i(8, 32))
	PixelFont.draw(self, Vector2i(18, 8), str(vm["hp"]["label"]), _c("brass_hi"))
	PixelFont.draw(self, Vector2i(18, 20), str(vm["strain"]["label"]), _c("brass_hi"))
	var hp: Dictionary = vm["hp"]
	var hp_frac := 0.0 if int(hp["max"]) <= 0 else float(hp["current"]) / float(hp["max"])
	_bar(Rect2(62, 9, 84, 5), hp_frac, _c("hp"), _c("hp_dark"), [])
	var strain: Dictionary = vm["strain"]
	var strain_frac := float(strain["value"]) / 100.0
	var strain_color := _c("strain")
	if str(strain["state"]) == "overload":
		var pulse := 0.55 + 0.45 * absf(sin(Time.get_ticks_msec() / 160.0))
		strain_color = _c("strain_overload").lerp(_c("brass_hi"), pulse)
	elif str(strain["state"]) == "rot":
		strain_color = _c("strain_rot")
	_bar(Rect2(62, 21, 84, 5), strain_frac, strain_color, _c("slate_mid"), strain["markers"])
	var stream: Dictionary = vm["stream"]
	if bool(stream["show_bar"]):
		PixelFont.draw(self, Vector2i(18, 32), str(stream["label"]), _c("brass_hi"))
		_stream_bar(Rect2(62, 33, 84, 5), int(stream["pct"]), int(stream["cap"]))
		PixelFont.draw(self, Vector2i(18, 44), str(stream["subtitle"]), _c("stream"))
	else:
		PixelFont.draw(self, Vector2i(18, 32), str(stream["circle_label"]), _c("stream"))


func _portraits(vm: Dictionary) -> void:
	for i in 3:
		var at := Vector2(PORTRAIT_AT.x + i * PORTRAIT_STEP, PORTRAIT_AT.y)
		_plaque(Rect2(at, PORTRAIT))
		if i == 0:
			_draw_portrait(Vector2i(int(at.x + 7), int(at.y + 6)), vm)
			var portrait: Dictionary = vm["portrait"]
			var hp: Dictionary = vm["hp"]
			var frac := 0.0 if int(hp["max"]) <= 0 else float(hp["current"]) / float(hp["max"])
			draw_rect(Rect2(at.x + 4, at.y + 30, 22, 2), _c("slate_mid"), true)
			draw_rect(Rect2(at.x + 4, at.y + 30, maxf(1.0, 22.0 * frac), 2), _c("hp"), true)
			var pip := _c("strain")
			if str(vm["strain"]["state"]) == "overload":
				pip = _c("strain_overload")
			elif str(vm["strain"]["state"]) == "rot":
				pip = _c("strain_rot")
			draw_rect(Rect2(at.x + 4, at.y + 33, 4, 3), pip, true)
			draw_rect(Rect2(at.x + 22, at.y + 32, 4, 4), _power_color(str(portrait["power"])), true)
			draw_rect(Rect2(at.x + 4, at.y + 37, 22, 1), _c("slate_mid"), true)
		else:
			draw_rect(Rect2(at.x + 3, at.y + 3, 24, 34), Color(0.12, 0.12, 0.14, 1), true)
			draw_rect(Rect2(at.x + 10, at.y + 8, 10, 8), Color(0.28, 0.28, 0.32, 1), true)
			draw_rect(Rect2(at.x + 8, at.y + 16, 14, 12), Color(0.22, 0.22, 0.26, 1), true)


func _draw_portrait(at: Vector2i, vm: Dictionary) -> void:
	var outline := _c("outline")
	var hood := _c("hood")
	var hood_l := _c("hood_light")
	var skin := _c("skin")
	draw_rect(Rect2(at.x + 3, at.y, 10, 8), outline, true)
	draw_rect(Rect2(at.x + 4, at.y + 1, 8, 6), hood, true)
	draw_rect(Rect2(at.x + 8, at.y + 2, 3, 3), hood_l, true)
	draw_rect(Rect2(at.x + 9, at.y + 4, 3, 3), skin, true)
	if bool(vm["portrait"]["void_state"]):
		draw_rect(Rect2(at.x + 10, at.y + 5, 2, 1), _c("strain_rot"), true)
	else:
		draw_rect(Rect2(at.x + 10, at.y + 5, 1, 1), outline, true)
	draw_rect(Rect2(at.x + 2, at.y + 8, 12, 10), outline, true)
	draw_rect(Rect2(at.x + 3, at.y + 9, 10, 8), hood, true)
	draw_rect(Rect2(at.x, at.y + 9, 3, 6), _c("brass_dark"), true)
	draw_rect(Rect2(at.x + 1, at.y + 10, 1, 3), _c("cyan"), true)


func _clock(vm: Dictionary) -> void:
	_plaque(CLOCK)
	var center := Vector2i(350, 18)
	for i in 8:
		var ang := float(i) * TAU / 8.0
		var px := center.x + int(round(cos(ang) * 9.0))
		var py := center.y + int(round(sin(ang) * 9.0))
		draw_rect(Rect2(px - 1, py - 1, 2, 2), _c("brass"), true)
	for y in range(-5, 6):
		for x in range(-5, 6):
			if x * x + y * y <= 22:
				draw_rect(Rect2(center.x + x, center.y + y, 1, 1), _c("slate"), true)
	var period := str(vm["clock"]["period"])
	if period == "DAY" or period == "DAWN" or period == "DUSK":
		draw_rect(Rect2(center.x - 2, center.y - 2, 4, 4), _c("gold"), true)
	else:
		draw_rect(Rect2(center.x - 2, center.y - 2, 4, 4), _c("stream"), true)
		draw_rect(Rect2(center.x, center.y - 2, 2, 4), _c("slate"), true)
	var period_w := PixelFont.width(period)
	PixelFont.draw(self, Vector2i(350 - int(period_w / 2.0), 32), period, _c("brass_hi"))
	var clock := str(vm["clock"]["display"])
	var clock_w := PixelFont.width(clock)
	PixelFont.draw(self, Vector2i(350 - int(clock_w / 2.0), 42), clock, _c("brass"))


func _vial(qty: int) -> void:
	var x := int(VIAL.position.x)
	var y := int(VIAL.position.y)
	var glass := _c("cyan")
	var dark := _c("cyan_dark")
	var edge := _c("brass")
	draw_rect(Rect2(x + 5, y, 4, 2), edge, true)
	draw_rect(Rect2(x + 3, y + 2, 8, 2), edge, true)
	draw_rect(Rect2(x + 2, y + 4, 10, 14), edge, true)
	draw_rect(Rect2(x + 3, y + 5, 8, 12), dark, true)
	var fill_h := 8 if qty > 0 else 0
	if fill_h > 0:
		draw_rect(Rect2(x + 3, y + 9, 8, fill_h), glass, true)
	PixelFont.draw(self, Vector2i(x - 8, y + 6), str(qty), _c("brass_hi"))


func _hotbar(vm: Dictionary) -> void:
	var actions: Array = vm["actions"]
	for i in actions.size():
		var at := Vector2(HOTBAR.position.x + i * (SLOT + SLOT_GAP), HOTBAR.position.y)
		_plaque(Rect2(at, Vector2(SLOT, SLOT)))
		if i == Game.flash_slot and Time.get_ticks_msec() < Game.flash_until:
			draw_rect(Rect2(at.x + 2, at.y + 2, SLOT - 4, SLOT - 4), _c("brass_hi"), false, 1.0)
		var icon_at := Vector2i(int(at.x + 7), int(at.y + 7))
		match str(actions[i]):
			"attack":
				_icon_sword(icon_at)
			"power_cycle":
				_icon_flame(icon_at, _power_color(str(vm["active_power"])))
			"stance_toggle":
				_icon_cog(icon_at)
			"guard_or_ward":
				_icon_shield(icon_at)
			"item":
				_icon_flask(icon_at)


func _stream_bar(rect: Rect2, pct: int, cap: int) -> void:
	draw_rect(rect, _c("slate_mid"), true)
	var lock_x := rect.position.x + rect.size.x * (float(cap) / 100.0)
	var fill_w := rect.size.x * (float(pct) / 100.0)
	if fill_w > 0.0:
		draw_rect(Rect2(rect.position.x, rect.position.y, fill_w, rect.size.y), _c("stream"), true)
	var x := int(lock_x)
	while x < int(rect.position.x + rect.size.x):
		draw_rect(Rect2(x, rect.position.y, 1, rect.size.y), _c("stream_locked"), true)
		x += 2


func _bar(rect: Rect2, frac: float, fill: Color, track: Color, markers: Array) -> void:
	draw_rect(rect, track, true)
	var clamped := clampf(frac, 0.0, 1.0)
	if clamped > 0.0:
		draw_rect(Rect2(rect.position.x, rect.position.y, maxf(1.0, rect.size.x * clamped), rect.size.y), fill, true)
	for marker in markers:
		var mx := int(rect.position.x + rect.size.x * float(marker))
		if float(marker) >= 0.999:
			mx = int(rect.position.x + rect.size.x) - 1
		draw_rect(Rect2(mx, rect.position.y - 2, 1, rect.size.y + 3), _c("brass_hi"), true)


func _plaque(rect: Rect2) -> void:
	draw_rect(rect, _c("brass_dark"), true)
	draw_rect(Rect2(rect.position.x + 1, rect.position.y + 1, rect.size.x - 2, rect.size.y - 2), _c("brass"), true)
	draw_rect(Rect2(rect.position.x + 2, rect.position.y + 2, rect.size.x - 4, rect.size.y - 4), _c("slate"), true)
	for corner in [Vector2(2, 2), Vector2(rect.size.x - 4, 2), Vector2(2, rect.size.y - 4), Vector2(rect.size.x - 4, rect.size.y - 4)]:
		draw_rect(Rect2(rect.position + corner, Vector2(2, 2)), _c("brass_hi"), true)


func _gap_color(state: String) -> Color:
	match state:
		"pressured":
			return _c("strain_overload")
		"harsh":
			return _c("hp")
		"lethal":
			return _c("strain_rot")
		_:
			return _c("stream")


func _power_color(power: String) -> Color:
	match power:
		"strength":
			return _c("power_strength")
		"defence":
			return _c("power_defence")
		"speed":
			return _c("power_speed")
		_:
			return _c("brass")


func _c(key: String) -> Color:
	return Color(str(_pal[key]))


func _icon_heart(at: Vector2i) -> void:
	_bits(at, ["01100110", "11111111", "11111111", "11111111", "01111110", "00111100", "00011000", "00000000"], _c("hp"))


func _icon_circuit(at: Vector2i) -> void:
	_bits(at, ["01111110", "11000011", "10011001", "10010001", "10100101", "11000011", "01111110", "00000000"], _c("strain"))


func _icon_swirl(at: Vector2i) -> void:
	_bits(at, ["00111100", "01100110", "11001100", "00110000", "00001100", "01100110", "00111100", "00000000"], _c("stream"))


func _coin(at: Vector2i) -> void:
	_bits(at, ["00111100", "01111110", "01101110", "01101110", "01101110", "01111110", "00111100", "00000000"], _c("gold"))


func _icon_sword(at: Vector2i) -> void:
	_bits(at, ["000000011000", "000000111000", "000001110000", "000011100000", "000111000000", "001110000000", "011100000000", "111000000000", "011110000000", "001000000000", "000000000000", "000000000000"], _c("brass_hi"))


func _icon_flame(at: Vector2i, color: Color) -> void:
	_bits(at, ["000001000000", "000011100000", "000111110000", "001101111000", "001111111000", "011111111100", "011111111100", "001111111000", "000111110000", "000011100000", "000000000000", "000000000000"], color)


func _icon_cog(at: Vector2i) -> void:
	_bits(at, ["00100100", "01111110", "11111111", "11011011", "11111111", "01111110", "00100100", "00000000", "00000000", "00000000", "00000000", "00000000"], _c("brass"))


func _icon_shield(at: Vector2i) -> void:
	_bits(at, ["011111111110", "111111111111", "111001111111", "111001111111", "111111111111", "011111111110", "001111111100", "000111111000", "000011110000", "000001100000", "000000000000", "000000000000"], _c("power_defence"))


func _icon_flask(at: Vector2i) -> void:
	_bits(at, ["00111100", "00100100", "00011000", "01111110", "01100110", "01111110", "00111100", "00000000", "00000000", "00000000", "00000000", "00000000"], _c("cyan"))


func _bits(at: Vector2i, rows: Array, color: Color) -> void:
	for y in rows.size():
		var bits: String = rows[y]
		for x in bits.length():
			if bits.substr(x, 1) == "1":
				draw_rect(Rect2(at.x + x, at.y + y, 1, 1), color, true)
