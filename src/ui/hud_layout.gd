class_name HudLayout
extends RefCounted

## Integer rectangles for the 384×216 HUD. Scale 1 is the compact default.


static func build(scale: int) -> Dictionary:
	if scale >= 2:
		return _roomy()
	return _compact()


static func chrome_area(layout: Dictionary) -> int:
	var total := _area(layout["vitals"]) + _area(layout["gold"]) + _area(layout["vial"]) + _area(layout["clock"])
	for rect in layout["portraits"]:
		total += _area(rect)
	for rect in layout["slots"]:
		total += _area(rect)
	return total


static func hit(layout: Dictionary, point: Vector2) -> String:
	var pixel := Vector2i(int(floor(point.x)), int(floor(point.y)))
	for key in ["hp", "strain", "stream", "clock", "vial", "gold"]:
		var rect: Rect2i = layout[key]
		if rect.has_point(pixel):
			return key
	var ids := ["attack", "power_cycle", "stance_toggle", "guard_or_ward", "item"]
	var slots: Array = layout["slots"]
	for i in slots.size():
		var slot: Rect2i = slots[i]
		if slot.has_point(pixel):
			return ids[i]
	return ""


static func anchor(layout: Dictionary, id: String) -> Rect2i:
	if layout.has(id) and layout[id] is Rect2i:
		return layout[id]
	var ids := ["attack", "power_cycle", "stance_toggle", "guard_or_ward", "item"]
	var index := ids.find(id)
	if index >= 0:
		return layout["slots"][index]
	return Rect2i(160, 100, 16, 16)


static func _compact() -> Dictionary:
	return {
		"vitals": Rect2i(2, 2, 116, 38),
		"hp": Rect2i(2, 2, 116, 12),
		"strain": Rect2i(2, 14, 116, 10),
		"stream": Rect2i(2, 24, 116, 14),
		"gold": Rect2i(120, 2, 48, 12),
		"chip": Rect2i(120, 16, 100, 12),
		"portraits": [Rect2i(222, 2, 20, 26), Rect2i(244, 2, 20, 26), Rect2i(266, 2, 20, 26)],
		"vial": Rect2i(288, 2, 22, 26),
		"clock": Rect2i(312, 2, 70, 26),
		"slots": _slots(48, 15, 3, 199),
		"bar_x": 56,
		"bar_w": 56,
		"bar_h": 3,
		"bar_ys": [6, 16, 26],
		"label_x": 18,
		"label_ys": [4, 14, 24],
		"subtitle_y": 31,
		"icon_x": 8,
		"icon_ys": [4, 14, 24],
	}


static func _roomy() -> Dictionary:
	return {
		"vitals": Rect2i(4, 4, 148, 50),
		"hp": Rect2i(4, 4, 148, 14),
		"strain": Rect2i(4, 18, 148, 14),
		"stream": Rect2i(4, 32, 148, 22),
		"gold": Rect2i(4, 56, 56, 14),
		"chip": Rect2i(64, 56, 120, 14),
		"portraits": [Rect2i(168, 4, 26, 34), Rect2i(198, 4, 26, 34), Rect2i(228, 4, 26, 34)],
		"vial": Rect2i(260, 6, 24, 30),
		"clock": Rect2i(288, 4, 92, 40),
		"slots": _slots(40, 24, 4, 188),
		"bar_x": 68,
		"bar_w": 76,
		"bar_h": 4,
		"bar_ys": [8, 22, 36],
		"label_x": 22,
		"label_ys": [7, 21, 35],
		"subtitle_y": 44,
		"icon_x": 10,
		"icon_ys": [6, 20, 34],
	}


static func _slots(slot_w: int, slot_h: int, gap: int, y: int) -> Array:
	var total := 5 * slot_w + 4 * gap
	var x := int((384 - total) / 2.0)
	var slots: Array = []
	for i in 5:
		slots.append(Rect2i(x + i * (slot_w + gap), y, slot_w, slot_h))
	return slots


static func _area(rect: Rect2i) -> int:
	return rect.size.x * rect.size.y
