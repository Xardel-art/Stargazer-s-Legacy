class_name MenuLayout
extends RefCounted

const CANVAS := Vector2i(384, 216)


static func pages() -> PackedStringArray:
	return ["pause", "confirm", "forfeit", "settings", "audio", "graphics", "gameplay", "controls"]


static func build(page: String) -> Dictionary:
	var rows: Array = MenuModel.rows_for(page)
	var width := 176
	var row_h := 16
	var gap := 3
	var pad := 8
	if page == "controls":
		width = 200
		row_h = 9
		gap = 1
		pad = 6
	elif page in ["audio", "graphics", "gameplay"]:
		width = 200
		row_h = 15
		gap = 2
	var extra := 12 if page == "confirm" or page == "forfeit" else 0
	var header := 12 + extra
	var body := rows.size() * row_h + maxi(0, rows.size() - 1) * gap
	var height := pad + header + 4 + body + pad
	var x := int((CANVAS.x - width) / 2.0)
	var y := int((CANVAS.y - height) / 2.0)
	# Top HUD occupies y 0–40. Keep every panel below it.
	var min_y := 42
	if y < min_y:
		y = min_y
	var panel := Rect2i(x, y, width, height)
	var placed: Array = []
	var row_y := y + pad + header + 4
	for row in rows:
		placed.append({
			"id": str(row["id"]),
			"kind": str(row["kind"]),
			"rect": Rect2i(x + pad, row_y, width - pad * 2, row_h),
		})
		row_y += row_h + gap
	return {
		"panel": panel,
		"rows": placed,
		"title_y": y + pad,
		"body_y": y + pad + 11,
		"hint_y": panel.position.y + panel.size.y + 3,
	}


static func hit_index(layout: Dictionary, point: Vector2) -> int:
	var pixel := Vector2i(int(floor(point.x)), int(floor(point.y)))
	var rows: Array = layout["rows"]
	for i in rows.size():
		var rect: Rect2i = rows[i]["rect"]
		if rect.has_point(pixel):
			return i
	return -1


static func track_rect(row: Rect2i) -> Rect2i:
	return Rect2i(row.position.x + 78, row.position.y + int(row.size.y / 2.0) - 1, 70, 3)


static func over_track(row: Rect2i, point: Vector2) -> bool:
	var track := track_rect(row)
	return point.x >= float(track.position.x - 2) and point.x <= float(track.position.x + track.size.x + 2)


static func track_ratio(row: Rect2i, point: Vector2) -> float:
	var track := track_rect(row)
	return clampf((point.x - float(track.position.x)) / float(track.size.x), 0.0, 1.0)
