class_name HudLayout
extends RefCounted

## Integer rectangles for the 768×432 HUD. Pixel sizes are doubled from the
## compact 384×216 chrome so each block keeps the same share of the screen.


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
	for key in ["gold", "clock", "hp", "strain", "stream", "vial"]:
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
	return Rect2i(320, 200, 32, 32)


static func _compact() -> Dictionary:
	return {
		"vitals": Rect2i(4, 4, 248, 88),
		"hp": Rect2i(4, 4, 232, 24),
		"strain": Rect2i(4, 28, 232, 20),
		"stream": Rect2i(4, 48, 232, 28),
		"gold": Rect2i(4, 4, 96, 24),
		"chip": Rect2i(108, 4, 220, 24),
		"portraits": [],
		"vial": Rect2i(0, 0, 0, 0),
		"clock": Rect2i(314, 348, 140, 22),
		"slots": _slots(96, 30, 6, 398),
		"bar_x": 112,
		"bar_w": 112,
		"bar_h": 6,
		"bar_ys": [14, 40, 66],
		"label_x": 36,
		"label_ys": [10, 36, 62],
		"subtitle_y": 62,
		"icon_x": 16,
		"icon_ys": [8, 28, 48],
	}


static func _roomy() -> Dictionary:
	return {
		"vitals": Rect2i(12, 12, 300, 112),
		"hp": Rect2i(12, 12, 292, 28),
		"strain": Rect2i(12, 40, 292, 28),
		"stream": Rect2i(12, 68, 292, 44),
		"gold": Rect2i(12, 12, 112, 28),
		"chip": Rect2i(132, 12, 240, 28),
		"portraits": [],
		"vial": Rect2i(0, 0, 0, 0),
		"clock": Rect2i(304, 344, 160, 24),
		"slots": _slots(80, 48, 8, 376),
		"bar_x": 136,
		"bar_w": 152,
		"bar_h": 8,
		"bar_ys": [18, 48, 78],
		"label_x": 44,
		"label_ys": [14, 44, 74],
		"subtitle_y": 88,
		"icon_x": 20,
		"icon_ys": [12, 40, 68],
	}


static func _slots(slot_w: int, slot_h: int, gap: int, y: int) -> Array:
	var total := 5 * slot_w + 4 * gap
	var x := int((768 - total) / 2.0)
	var slots: Array = []
	for i in 5:
		slots.append(Rect2i(x + i * (slot_w + gap), y, slot_w, slot_h))
	return slots


static func _area(rect: Rect2i) -> int:
	return rect.size.x * rect.size.y
