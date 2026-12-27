class_name HudChrome
extends Control

## Native 768×432 chamfered slate HUD. Every drawn string comes from the ViewModel.

var _pal: Dictionary = {}
var _pointer := Vector2(-1, -1)
var _pointer_ok := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2.ZERO
	size = Vector2(768, 432)
	_pal = DataIndex.art["palette"]
	set_process(true)


func _process(_delta: float) -> void:
	queue_redraw()


func set_pointer(point: Vector2) -> void:
	_pointer = point
	_pointer_ok = true


func clear_pointer() -> void:
	_pointer_ok = false


static func blocks_point(point: Vector2) -> bool:
	var layout := HudLayout.build(_layout_scale())
	var pixel := Vector2i(int(floor(point.x)), int(floor(point.y)))
	for key in ["gold", "clock"]:
		var rect: Rect2i = layout[key]
		if rect.has_point(pixel):
			return true
	if Game.mode == "combat":
		var vitals: Rect2i = layout["vitals"]
		if vitals.has_point(pixel):
			return true
		return false
	for rect in layout["slots"]:
		if (rect as Rect2i).has_point(pixel):
			return true
	var chip: Rect2i = layout["chip"]
	if chip.has_point(pixel) and str(DataIndex.zone(Game.zone_id)["density"]) != "D0":
		return true
	return false


func _draw() -> void:
	var layout := HudLayout.build(_layout_scale())
	var vm := HudViewModel.build(Game.view_state(), DataIndex.ui, Balance.data, GameSettings.data["controls"])
	var hover := ""
	if _pointer_ok and not Game.paused:
		hover = HudLayout.hit(layout, _pointer)
	if Game.mode == "combat":
		_kit_panel(layout["vitals"])
		_vitals(vm, layout)
	var gold_rect: Rect2i = layout["gold"]
	if Game.mode == "combat":
		gold_rect = Rect2i(int(layout["vitals"].end.x) + 8, int(layout["vitals"].position.y), 96, 24)
	_panel(gold_rect)
	_gold(gold_rect, int(vm["gold"]))
	var chip: Dictionary = vm["cluster_chip"]
	if bool(chip["visible"]):
		_panel(layout["chip"])
		var chip_text := "%s vs R%d %s" % [str(chip["density"]), int(chip["resistance"]), str(chip["gap_label"])]
		PixelFont.draw(self, Vector2i(int(layout["chip"].position.x) + 8, int(layout["chip"].position.y) + 6), chip_text, _gap_color(str(chip["gap_state"])))
	_clock(layout["clock"], vm)
	_carrying(str(vm.get("carrying", "")))
	_status_row(layout)
	if not Game.paused and Game.mode != "combat":
		_tooltip(vm, layout, hover)
	elif not Game.paused and Game.mode == "combat":
		_tooltip(vm, layout, hover)
	_toast(str(vm.get("toast", "")))
	_era(vm)
	_event_log()
	_objective_tracker()


func _toast(text: String) -> void:
	if text == "":
		return
	var width := PixelFont.width(text)
	var x := int((768 - width) / 2.0)
	var y := 372
	draw_rect(Rect2(x - 8, y - 4, width + 16, 22), _c("slate"), true)
	PixelFont.draw(self, Vector2i(x, y), text, _c("brass_hi"))


func _vitals(vm: Dictionary, layout: Dictionary) -> void:
	var icon_x := int(layout["icon_x"])
	var label_x := int(layout["label_x"])
	var icon_ys: Array = layout["icon_ys"]
	var label_ys: Array = layout["label_ys"]
	var bar_ys: Array = layout["bar_ys"]
	_icon_heart(Vector2i(icon_x, int(icon_ys[0])))
	_icon_swirl(Vector2i(icon_x, int(icon_ys[1])))
	var hp: Dictionary = vm["hp"]
	var mana: Dictionary = vm["mana"]
	var hp_label := str(hp["label"])
	var mana_label := str(mana["label"])
	PixelFont.draw(self, Vector2i(label_x, int(label_ys[0])), hp_label, _c("brass_hi"))
	PixelFont.draw(self, Vector2i(label_x, int(label_ys[1])), mana_label, _c("brass_hi"))
	var hp_value_x := label_x + PixelFont.width(hp_label) + 8
	var mana_value_x := label_x + PixelFont.width(mana_label) + 8
	var hp_text := "%d/%d" % [int(hp["current"]), int(hp["max"])]
	var mana_text := "%d/%d" % [int(mana["current"]), int(mana["max"])]
	PixelFont.draw(self, Vector2i(hp_value_x, int(label_ys[0]) + 2), hp_text, _c("brass"), 1)
	PixelFont.draw(self, Vector2i(mana_value_x, int(label_ys[1]) + 2), mana_text, _c("brass"), 1)
	var text_end := maxi(hp_value_x + PixelFont.width(hp_text, 1), mana_value_x + PixelFont.width(mana_text, 1))
	var bar_x := maxi(int(layout["bar_x"]), text_end + 8)
	var bar := Rect2(bar_x, int(bar_ys[0]), int(layout["bar_w"]), int(layout["bar_h"]))
	var hp_frac := 0.0 if int(hp["max"]) <= 0 else float(hp["current"]) / float(hp["max"])
	_bar(bar, hp_frac, _c("hp"), _c("hp_dark"), [])
	var mana_frac := 0.0 if int(mana["max"]) <= 0 else float(mana["current"]) / float(mana["max"])
	_bar(Rect2(bar_x, int(bar_ys[1]), int(layout["bar_w"]), int(layout["bar_h"])), mana_frac, _c("cyan"), _c("slate_mid"), [])
	_retaliation_pips(layout)


func _era(_vm: Dictionary) -> void:
	return


func _carrying(text: String) -> void:
	if text == "" or Game.mode == "combat" or Game.paused:
		return
	var label := InteractRules.carrying_label(Game.session)
	if label == "":
		label = text.to_upper()
	var width := PixelFont.width(label)
	var x := 12
	var y := 40
	draw_rect(Rect2(x, y, width + 16, 18), Color(0.08, 0.07, 0.09, 0.88), true)
	draw_rect(Rect2(x, y, width + 16, 18), Color(0.72, 0.58, 0.28, 1), false)
	PixelFont.draw(self, Vector2i(x + 8, y + 4), label, _c("brass_hi"))


func _gold(rect: Rect2i, amount: int) -> void:
	_coin(Vector2i(rect.position.x + 8, rect.position.y + 6))
	PixelFont.draw(self, Vector2i(rect.position.x + 28, rect.position.y + 6), str(amount), _c("gold"))


func _portraits(vm: Dictionary, layout: Dictionary) -> void:
	var frames: Array = layout["portraits"]
	for i in frames.size():
		var rect: Rect2i = frames[i]
		_panel(rect)
		if i == 0:
			var at := Vector2i(rect.position.x + 4, rect.position.y + 4)
			if rect.size.x >= 52:
				at = Vector2i(rect.position.x + 10, rect.position.y + 6)
			_draw_portrait(at, vm)
			var hp: Dictionary = vm["hp"]
			var frac := 0.0 if int(hp["max"]) <= 0 else float(hp["current"]) / float(hp["max"])
			var bar_w := rect.size.x - 16
			var bar_y := rect.position.y + rect.size.y - 10
			draw_rect(Rect2(rect.position.x + 8, bar_y, bar_w, 4), _c("slate_mid"), true)
			draw_rect(Rect2(rect.position.x + 8, bar_y, maxf(1.0, float(bar_w) * frac), 4), _c("hp"), true)
			draw_rect(Rect2(rect.position.x + rect.size.x - 14, rect.position.y + 6, 6, 6), _c("cyan"), true)
			draw_rect(Rect2(rect.position.x + 8, rect.position.y + 6, 6, 6), _c("cyan"), true)
		else:
			draw_rect(Rect2(rect.position.x + 6, rect.position.y + 6, rect.size.x - 12, rect.size.y - 12), Color(0.12, 0.12, 0.14, 1), true)


func _draw_portrait(at: Vector2i, vm: Dictionary) -> void:
	var outline := _c("outline")
	var hood := _c("hood")
	var hood_l := _c("hood_light")
	var skin := _c("skin")
	draw_rect(Rect2(at.x + 6, at.y, 20, 12), outline, true)
	draw_rect(Rect2(at.x + 8, at.y + 2, 16, 8), hood, true)
	draw_rect(Rect2(at.x + 16, at.y + 2, 6, 4), hood_l, true)
	draw_rect(Rect2(at.x + 18, at.y + 6, 6, 4), skin, true)
	if bool(vm["portrait"]["void_state"]):
		draw_rect(Rect2(at.x + 20, at.y + 6, 4, 2), _c("strain_rot"), true)
	else:
		draw_rect(Rect2(at.x + 20, at.y + 6, 2, 2), outline, true)
	draw_rect(Rect2(at.x + 4, at.y + 12, 24, 16), outline, true)
	draw_rect(Rect2(at.x + 6, at.y + 14, 20, 12), hood, true)
	draw_rect(Rect2(at.x, at.y + 14, 6, 10), _c("brass_dark"), true)
	draw_rect(Rect2(at.x + 2, at.y + 16, 2, 4), _c("cyan"), true)


func _clock(rect: Rect2i, vm: Dictionary) -> void:
	_panel(rect)
	var period := str(vm["clock"]["period"])
	var clock := str(vm["clock"]["display"])
	var line := "%s  %s" % [period, clock]
	var width := PixelFont.width(line)
	var text_x := rect.position.x + int((rect.size.x - width) / 2.0)
	PixelFont.draw(self, Vector2i(text_x, rect.position.y + 6), line, _c("brass_hi"))


func _gear(center: Vector2i, radius: int) -> void:
	for i in 8:
		var ang := float(i) * TAU / 8.0
		var px := center.x + int(round(cos(ang) * float(radius)))
		var py := center.y + int(round(sin(ang) * float(radius)))
		draw_rect(Rect2(px, py, 1, 1), _c("brass"), true)
	for y in range(-radius + 2, radius - 1):
		for x in range(-radius + 2, radius - 1):
			if x * x + y * y <= (radius - 2) * (radius - 2):
				draw_rect(Rect2(center.x + x, center.y + y, 1, 1), _c("slate"), true)
	var period_dot := _c("gold")
	draw_rect(Rect2(center.x - 1, center.y - 1, 2, 2), period_dot, true)


func _vial(rect: Rect2i, qty: int, key: String) -> void:
	_panel(rect)
	PixelFont.draw(self, Vector2i(rect.position.x + 3, rect.position.y + 3), key, _c("brass_hi"))
	var x := rect.position.x + rect.size.x - 12
	var y := rect.position.y + 4
	draw_rect(Rect2(x + 3, y, 4, 2), _c("brass"), true)
	draw_rect(Rect2(x + 2, y + 2, 6, 2), _c("brass"), true)
	draw_rect(Rect2(x + 1, y + 4, 8, 12), _c("brass"), true)
	draw_rect(Rect2(x + 2, y + 5, 6, 10), _c("cyan_dark"), true)
	if qty > 0:
		draw_rect(Rect2(x + 2, y + 9, 6, 6), _c("cyan"), true)
	PixelFont.draw(self, Vector2i(rect.position.x + 3, rect.position.y + 14), str(qty), _c("brass"))


func _hotbar(vm: Dictionary, layout: Dictionary, hover: String) -> void:
	var slots: Array = vm["hints"]["slots"]
	var frames: Array = layout["slots"]
	for i in slots.size():
		var slot: Dictionary = slots[i]
		var rect: Rect2i = frames[i]
		var lit := hover == str(slot["id"]) or (i == Game.flash_slot and Time.get_ticks_msec() < Game.flash_until)
		_panel(rect, lit)
		var label := str(slot["label"])
		var key := str(slot["key"])
		if rect.size.y >= 20:
			PixelFont.draw(self, Vector2i(rect.position.x + 3, rect.position.y + 2), key, _c("brass"))
			_icon_for(str(slot["id"]), Vector2i(rect.position.x + int((rect.size.x - 12) / 2.0), rect.position.y + 3), vm)
			var label_w := PixelFont.width(label)
			PixelFont.draw(self, Vector2i(rect.position.x + int((rect.size.x - label_w) / 2.0), rect.position.y + rect.size.y - 9), label, _c("brass_hi"))
		else:
			PixelFont.draw(self, Vector2i(rect.position.x + 3, rect.position.y + 4), key, _c("brass"))
			_icon_for(str(slot["id"]), Vector2i(rect.position.x + 11, rect.position.y + 3), vm)
			PixelFont.draw(self, Vector2i(rect.position.x + 25, rect.position.y + 4), label, _c("brass_hi"))
		if i == 1 and Game.mode == "combat" and _stance_active():
			draw_rect(Rect2(rect.position.x + 2, rect.position.y + 1, rect.size.x - 4, 1), _c("brass"), true)


func _icon_for(action: String, at: Vector2i, vm: Dictionary) -> void:
	match action:
		"attack":
			_icon_sword(at)
		"power_cycle":
			_power_shape(at, str(vm["active_power"]))
		"stance_toggle":
			_icon_cog(at)
		"guard_or_ward":
			_icon_shield(at)
		"item":
			_icon_flask(at)


func _tooltip(vm: Dictionary, layout: Dictionary, hover: String) -> void:
	if not GameSettings.tooltips_enabled():
		return
	var id := hover
	if id == "" and Time.get_ticks_msec() < Game.hint_until:
		id = Game.hint_id
	if id == "":
		return
	var lines_map: Dictionary = vm["hints"]["lines"]
	if not lines_map.has(id):
		return
	var text := str(lines_map[id])
	if text == "":
		return
	var wrapped := PixelFont.wrap(text, 220)
	var max_w := 0
	for line in wrapped:
		max_w = maxi(max_w, PixelFont.width(line))
	var width := max_w + 8
	var height := wrapped.size() * 8 + 4
	var anchor := HudLayout.anchor(layout, id)
	var x := anchor.position.x
	var y := anchor.position.y - height - 2
	if y < 2:
		y = anchor.position.y + anchor.size.y + 2
	if x + width > 764:
		x = 764 - width
	if x < 4:
		x = 4
	if y + height > 428:
		y = 428 - height
	_panel(Rect2i(x, y, width, height))
	var text_y := y + 3
	for line in wrapped:
		PixelFont.draw(self, Vector2i(x + 4, text_y), line, _c("brass_hi"))
		text_y += 8


func _stream_bar(rect: Rect2, pct: int, cap: int) -> void:
	draw_rect(rect, _c("slate_mid"), true)
	var ticks: Array = Balance.data.get("stream", {}).get("hud_ticks_pct", [50, 60, 70])
	for tick in ticks:
		var tx := int(rect.position.x + rect.size.x * (float(tick) / 100.0))
		draw_rect(Rect2(tx, rect.position.y - 1, 1, rect.size.y + 2), _c("brass"), true)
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
		if absf(float(marker) - 0.75) < 0.02:
			draw_rect(Rect2(mx, rect.position.y, 1, 1), _c("brass_hi"), true)
			draw_rect(Rect2(mx + 1, rect.position.y + 2, 1, 1), _c("brass_hi"), true)
		else:
			draw_rect(Rect2(mx, rect.position.y - 1, 1, rect.size.y + 2), _c("brass_hi"), true)


func _panel(rect: Rect2i, lit: bool = false) -> void:
	PixelChrome.panel(self, rect, _pal, lit)


func _kit_panel(rect: Rect2i) -> void:
	UiKit.draw_hud_panel(self, Rect2(rect))
	draw_rect(Rect2(rect.position.x + 8, rect.position.y + 8, rect.size.x - 16, rect.size.y - 16), Color(0.07, 0.06, 0.07, 1), true)


func _retaliation_pips(layout: Dictionary) -> void:
	var vitals: Rect2i = layout["vitals"]
	var state := _retaliation_state()
	var points := int(state.get("points", 0))
	var locked := bool(state.get("locked", false))
	var y := int(layout["label_ys"][2])
	PixelFont.draw(self, Vector2i(vitals.position.x + 12, y), "RETAL", _c("brass"))
	for i in 5:
		var fill := Color(0.16, 0.14, 0.12, 1)
		if i < points:
			fill = Color(0.92, 0.62, 0.22, 1) if points >= 5 else Color(0.78, 0.58, 0.28, 1)
		if locked and i == 4:
			fill = Color(0.42, 0.28, 0.22, 1)
		var pip := Rect2(vitals.position.x + 64 + i * 12, y + 2, 8, 8)
		draw_rect(pip, _c("brass"), false)
		draw_rect(Rect2(pip.position.x + 1, pip.position.y + 1, 6, 6), fill, true)


func _retaliation_state() -> Dictionary:
	var node: Node = self
	while node != null:
		var fight = node.get("_fight")
		if fight != null:
			if fight.units.size() > 0:
				var unit: Dictionary = fight.units[0]
				return {
					"points": int(unit.get("retaliation", 0)),
					"locked": bool(unit.get("retaliation_5_locked", false)),
				}
		node = node.get_parent()
	return {"points": 0, "locked": false}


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


func _stance_active() -> bool:
	if Game.session.is_empty():
		return false
	return Game.session["party"][0]["weapon_arts"]["active_stance"] != null


func _circle_pips(at: Vector2i, filled: int) -> void:
	for i in 4:
		var color := _c("stream") if i < filled else _c("stream_locked")
		draw_rect(Rect2(at.x + i * 8, at.y, 6, 6), color, true)


func _power_shape(at: Vector2i, power: String) -> void:
	var color := _power_color(power)
	if power == "defence":
		draw_rect(Rect2(at.x + 2, at.y + 2, 8, 8), color, true)
	elif power == "speed":
		for y in 5:
			var span := 1 + y * 2 if y < 3 else 1 + (4 - y) * 2
			draw_rect(Rect2(at.x + 6 - int(span / 2.0), at.y + 1 + y * 2, span, 2), color, true)
	else:
		draw_rect(Rect2(at.x + 5, at.y, 2, 2), color, true)
		draw_rect(Rect2(at.x + 3, at.y + 2, 6, 2), color, true)
		draw_rect(Rect2(at.x + 1, at.y + 4, 10, 2), color, true)
		draw_rect(Rect2(at.x, at.y + 6, 12, 2), color, true)


func _status_row(layout: Dictionary) -> void:
	if Game.session.is_empty():
		return
	var pc: Dictionary = Game.session["party"][0]
	var active: Array = []
	if str(pc["rot"]["tier"]) != "none":
		active.append("rot")
	if bool(pc["void"]["active"]):
		active.append("void")
	if int(pc["strain"]) >= 70 and int(pc["strain"]) < 100:
		active.append("overload")
	if bool(pc["shattered_circuits"]):
		active.append("shattered_circuits")
	if not pc["active_effects"].is_empty():
		active.append("pill_timer")
	if int(Game.session["adaptation"]["verdant"]) == 1:
		active.append("adaptation")
	var row: Dictionary = WorldRules.status_row(active, Balance.data)
	var x := 4
	var y := 72
	for entry in row["icons"]:
		draw_rect(Rect2(x, y, 10, 10), _c("slate"), true)
		draw_rect(Rect2(x + 2, y + 2, 6, 6), _c("strain_rot") if str(entry) == "rot" else _c("brass"), true)
		x += 12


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


static func _layout_scale() -> int:
	# The menu is fitted around the compact shell. Resume restores the chosen scale.
	if Game.paused:
		return 1
	return GameSettings.hud_scale()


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


func _event_log() -> void:
	var lines: Array = Game.event_log
	var expanded := bool(Game.log_expanded)
	var visible := 12 if expanded else 6
	var width := 268 if expanded else 220
	var scale := 1
	var line_h := 10
	var height := 18 + visible * line_h
	var x := 12
	var y := 432 - height - 12
	draw_rect(Rect2(x, y, width, height), Color(0.08, 0.07, 0.09, 0.88), true)
	draw_rect(Rect2(x, y, width, height), Color(0.72, 0.58, 0.28, 1), false)
	draw_rect(Rect2(x + width - 8, y + 16, 4, height - 22), Color(0.28, 0.24, 0.18, 1), true)
	var thumb_h := maxi(10, int((height - 22) * float(visible) / float(maxi(visible, lines.size()))))
	var thumb_y := y + 16
	if lines.size() > visible:
		var max_scroll := lines.size() - visible
		thumb_y += int((height - 22 - thumb_h) * float(Game.log_scroll) / float(maxi(1, max_scroll)))
	draw_rect(Rect2(x + width - 8, thumb_y, 4, thumb_h), Color(0.86, 0.72, 0.38, 1), true)
	PixelFont.draw(self, Vector2i(x + 8, y + 4), "LOG" if not expanded else "LOG  ESC CLOSE", Color(0.86, 0.72, 0.38, 1), scale)
	if lines.is_empty():
		PixelFont.draw(self, Vector2i(x + 8, y + 16), "NO EVENTS YET", Color(0.62, 0.54, 0.36, 1), scale)
		return
	var end := lines.size() - int(Game.log_scroll)
	var start := maxi(0, end - visible)
	var row_y := y + 16
	var max_chars := maxi(8, int((width - 12) / PixelFont.ADVANCE))
	for i in range(start, end):
		var text := str(lines[i])
		if text.length() > max_chars:
			text = text.substr(0, max_chars)
		PixelFont.draw(self, Vector2i(x + 8, row_y), text, Color(0.9, 0.84, 0.68, 1), scale)
		row_y += line_h


func _objective_tracker() -> void:
	if Game.session.is_empty() or Game.paused or Game.inventory_open or Game.mode == "combat":
		return
	if bool(Game.session.get("world", {}).get("tracker_hidden", false)):
		return
	var lines: Array = QuestRules.tracker_lines(Game.session)
	if lines.is_empty():
		return
	var width := 280
	var wrapped: PackedStringArray = []
	for i in mini(2, lines.size()):
		var text := str(lines[i])
		var max_chars := maxi(8, int((width - 16) / PixelFont.ADVANCE))
		var current := ""
		for word in text.split(" ", false):
			var trial := str(word) if current == "" else "%s %s" % [current, word]
			if trial.length() <= max_chars:
				current = trial
			else:
				if current != "":
					wrapped.append(current)
				current = str(word)
		if current != "":
			wrapped.append(current)
	if wrapped.size() > 3:
		wrapped = wrapped.slice(0, 3)
	var height := 10 + wrapped.size() * 12
	var x := 476
	var y := 100
	draw_rect(Rect2(x, y, width, height), Color(0.08, 0.07, 0.09, 0.82), true)
	draw_rect(Rect2(x, y, width, height), Color(0.72, 0.58, 0.28, 1), false)
	var row_y := y + 4
	for i in wrapped.size():
		PixelFont.draw(self, Vector2i(x + 8, row_y), wrapped[i], Color(0.9, 0.84, 0.68, 1) if i == 0 else Color(0.72, 0.62, 0.40, 1), 1)
		row_y += 12


func _bits(at: Vector2i, rows: Array, color: Color) -> void:
	for y in rows.size():
		var bits: String = rows[y]
		for x in bits.length():
			if bits.substr(x, 1) == "1":
				draw_rect(Rect2(at.x + x * 2, at.y + y * 2, 2, 2), color, true)
