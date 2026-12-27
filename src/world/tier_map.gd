class_name TierMap
extends Control

## Zoomable M map: local area, then the Aquarius constellation chart.

signal closed
signal travel_requested(area_id: String)
signal kingdom_blocked(kingdom_id: String)

var tier := 1
var hover_id := ""
var note := ""

var _session: Dictionary = {}
var _zone_id := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2.ZERO
	size = Vector2(768, 432)
	set_process(true)


func open_for(session: Dictionary, zone_id: String) -> void:
	_session = session
	_zone_id = zone_id
	tier = 1
	note = ""
	hover_id = ""
	visible = true
	AquariusRules.ensure(_session)
	queue_redraw()


func close_map() -> void:
	visible = false
	closed.emit()


func zoom(delta: int) -> void:
	tier = clampi(tier + delta, 1, 2)
	note = ""
	queue_redraw()


func handle_key(key: Key) -> bool:
	if not visible:
		return false
	if key == KEY_ESCAPE or key == KEY_M:
		close_map()
		return true
	if key == KEY_MINUS or key == KEY_KP_SUBTRACT:
		zoom(1)
		return true
	if key == KEY_EQUAL or key == KEY_PLUS or key == KEY_KP_ADD:
		zoom(-1)
		return true
	return false


func on_wheel(up: bool) -> void:
	if visible:
		zoom(-1 if up else 1)


func set_pointer(point: Vector2) -> void:
	if not visible:
		return
	hover_id = hit_id(point)
	queue_redraw()


func hit_id(point: Vector2) -> String:
	for row in targets():
		var rect: Rect2 = row["rect"]
		if rect.has_point(point):
			return str(row["id"])
	return ""


func click_at(point: Vector2) -> void:
	var id := hit_id(point)
	if id == "close" or id == "":
		if id == "close":
			close_map()
		return
	if id == "zoom_out":
		zoom(1)
		return
	if id == "zoom_in":
		zoom(-1)
		return
	if id.begins_with("area_"):
		_click_area(id.trim_prefix("area_"))
		return
	if id.begins_with("dungeon_"):
		var dungeon := _dungeon(id.trim_prefix("dungeon_"))
		note = str(dungeon.get("lore", "UNCHARTED"))
		if bool(dungeon.get("locked", false)):
			note = "???  " + AquariusRules.road_sealed_note()
		queue_redraw()
		return
	if id.begins_with("biome_"):
		note = str(_biome(id.trim_prefix("biome_")).get("lore", ""))
		queue_redraw()


func targets() -> Array:
	var out: Array = []
	out.append({"id": "close", "rect": Rect2(724, 12, 32, 24)})
	out.append({"id": "zoom_in", "rect": Rect2(16, 392, 32, 24)})
	out.append({"id": "zoom_out", "rect": Rect2(52, 392, 32, 24)})
	if tier == 2:
		for pin in AquariusRules.map_doc().get("kingdom_pins", []):
			var at := _area_pos(str(pin["id"]))
			out.append({"id": "area_%s" % str(pin["id"]), "rect": Rect2(at.x - 12, at.y - 12, 24, 24)})
		for dungeon in AquariusRules.map_doc().get("dungeons", []):
			var dat := _chart(float(dungeon.get("nx", 0.5)), float(dungeon.get("ny", 0.5)))
			out.append({"id": "dungeon_%s" % str(dungeon["id"]), "rect": Rect2(dat.x - 10, dat.y - 10, 20, 20)})
		for biome in AquariusRules.map_doc().get("biomes", []):
			var bat := _chart(float(biome.get("nx", 0.5)), float(biome.get("ny", 0.5)))
			out.append({"id": "biome_%s" % str(biome["id"]), "rect": Rect2(bat.x - 28, bat.y - 8, 56, 16)})
	return out


func _click_area(area_id: String) -> void:
	var row := AquariusRules.area(area_id)
	note = AquariusRules.settlement_lore(area_id)
	if row.is_empty():
		note = AquariusRules.road_sealed_note()
		queue_redraw()
		return
	if not bool(row.get("playable", false)) or str(row.get("zone_id", "")) == "":
		note = "%s  %s" % [AquariusRules.settlement_lore(area_id), AquariusRules.road_sealed_note()]
		queue_redraw()
		return
	if AquariusRules.can_fast_travel(_session, area_id):
		travel_requested.emit(area_id)
	else:
		note = "UNDISCOVERED"
	queue_redraw()


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	if not visible:
		return
	draw_rect(Rect2(0, 0, 768, 432), Color(0.07, 0.06, 0.05, 0.94), true)
	PixelChrome.panel(self, Rect2i(8, 8, 752, 416), DataIndex.art["palette"], false)
	if tier == 1:
		_draw_local()
	else:
		_draw_kingdom()
	_label(20, 16, _title(), _col("brass_hi"))
	_label(20, 396, "+", _col("brass_hi"))
	_label(56, 396, "-", _col("brass_hi"))
	_label(96, 396, "WHEEL OR +/-  M CLOSE", _col("brass"))
	_label(700, 16, "[X]", _col("brass_hi"))
	if note != "":
		_label(20, 372, note.substr(0, 62), _col("brass_hi"))
	_draw_hover()


func _title() -> String:
	if tier == 1:
		return "LOCAL  %s" % _zone_name()
	return "AQUARIUS KINGDOM"


func _zone_name() -> String:
	var zone: Dictionary = DataIndex.zone(_zone_id) if DataIndex.zones.has(_zone_id) else {}
	return str(zone.get("display_name", _zone_id)).to_upper()


func _draw_local() -> void:
	if not DataIndex.zones.has(_zone_id):
		_label(40, 80, "NO LOCAL MAP", _col("brass"))
		return
	var zone: Dictionary = DataIndex.zone(_zone_id)
	var rows: Array = zone.get("rows", [])
	var h := rows.size()
	var w := str(rows[0]).length() if h > 0 else 0
	var origin := Vector2(384, 70)
	var tw := 10.0
	var th := 5.0
	for y in h:
		var row := str(rows[y])
		for x in row.length():
			var ch := row.substr(x, 1)
			var foot := Vector2(origin.x + (x - y) * tw, origin.y + (x + y) * th)
			_diamond(foot, tw, th, _glyph_color(ch, str(zone.get("tiles", {}).get(ch, ""))))
	_label(20, 40, "TIER 1  CURRENT AREA", _col("brass"))
	_draw_local_marks(zone, origin, tw, th)


func _draw_local_marks(zone: Dictionary, origin: Vector2, tw: float, th: float) -> void:
	var rows: Array = zone.get("rows", [])
	for y in rows.size():
		var row := str(rows[y])
		for x in row.length():
			var ch := row.substr(x, 1)
			if ch in ["S", "U", "D", "E", "K", "W", "M", "A"]:
				var foot := Vector2(origin.x + (x - y) * tw, origin.y + (x + y) * th)
				draw_rect(Rect2(foot.x - 2, foot.y - 6, 4, 4), _col("brass_hi"), true)


func _draw_kingdom() -> void:
	_label(20, 40, "STAR CHART  NINE SETTLEMENTS", _col("brass"))
	draw_rect(Rect2(36, 58, 536, 308), Color(0.42, 0.34, 0.22, 1), true)
	draw_rect(Rect2(42, 64, 524, 296), Color(0.55, 0.46, 0.30, 1), true)
	_wash(0.70, 0.44, 78, Color(0.28, 0.40, 0.28, 0.55))
	_wash(0.78, 0.62, 70, Color(0.24, 0.34, 0.30, 0.50))
	_wash(0.18, 0.68, 62, Color(0.46, 0.30, 0.22, 0.50))
	_wash(0.86, 0.56, 58, Color(0.26, 0.38, 0.40, 0.50))
	_draw_streams()
	_draw_edges()
	for dungeon in AquariusRules.map_doc().get("dungeons", []):
		var dat := _chart(float(dungeon.get("nx", 0.5)), float(dungeon.get("ny", 0.5)))
		draw_rect(Rect2(dat.x - 4, dat.y - 4, 8, 8), Color(0.28, 0.16, 0.12, 1), true)
		_label(int(dat.x) + 8, int(dat.y) - 6, "???" if bool(dungeon.get("locked", false)) else "DEN", Color(0.28, 0.16, 0.12, 1))
	for pin in AquariusRules.map_doc().get("kingdom_pins", []):
		var area_id := str(pin["id"])
		var at := _area_pos(area_id)
		var row := AquariusRules.area(area_id)
		var playable := bool(row.get("playable", false))
		var known := playable and AquariusRules.discovered(_session, area_id)
		var star := area_id in AquariusRules.star_settlements()
		draw_circle(at, 7 if star else 5, _col("brass_hi") if known or not playable else Color(0.3, 0.3, 0.3, 1))
		if star:
			draw_circle(at, 3, Color(0.92, 0.82, 0.48, 1))
		var label := str(pin.get("label", area_id))
		var lx := int(at.x) + 10
		var ly := int(at.y) - 8
		if area_id == "sadalmelik":
			lx -= 70
			ly -= 14
		if area_id == "sadachbia":
			lx += 8
			ly -= 14
		if area_id == "situla":
			lx -= 10
			ly -= 16
		if area_id == "saint_caelum":
			lx -= 78
			ly += 16
		if area_id == "hydor":
			lx += 12
			ly -= 12
		if area_id == "ancha":
			lx -= 48
			ly += 14
		if area_id == "bunda":
			ly += 10
		if area_id == "sadalsuud":
			lx -= 68
			ly -= 6
		if area_id == "albali":
			ly += 8
		_label(lx, ly, label, _col("brass_hi") if playable else Color(0.38, 0.30, 0.18, 1))
	PixelChrome.panel(self, Rect2i(572, 64, 176, 312), DataIndex.art["palette"], false)
	_label(584, 76, "AQUARIUS", _col("brass_hi"))
	_label(584, 94, "PARCHMENT CHART", _col("brass"))
	_label(584, 118, "GOLD LINES ARE", _col("brass"))
	_label(584, 134, "ROADS AND LOCKS", _col("brass"))
	_label(584, 158, "PALE CURVES ARE", _col("brass"))
	_label(584, 174, "THE WATER JAR", _col("brass"))
	_label(584, 198, "FAINT STARS ARE", _col("brass"))
	_label(584, 214, "ROAD SEALED", _col("brass"))
	_label(584, 238, "DUNGEON MARKS", _col("brass"))
	_label(584, 254, "ARE DARK CUBES", _col("brass"))
	_label(584, 278, "HOVER FOR LORE", _col("brass"))
	_label(584, 302, "WILLOW WEALD", Color(0.55, 0.62, 0.42, 1))
	_label(584, 318, "CEDAR CROWN", Color(0.50, 0.58, 0.52, 1))
	_label(584, 334, "BRASS VEIN", Color(0.62, 0.46, 0.34, 1))
	_label(584, 350, "REED FLATS", Color(0.46, 0.58, 0.60, 1))


func _draw_edges() -> void:
	for edge in AquariusRules.map_doc().get("constellation_edges", []):
		if typeof(edge) != TYPE_ARRAY or edge.size() < 2:
			continue
		var a := _area_pos(str(edge[0]))
		var b := _area_pos(str(edge[1]))
		draw_line(a, b, Color(0.78, 0.64, 0.32, 0.85), 1.5)


func _draw_streams() -> void:
	for stream in AquariusRules.map_doc().get("water_streams", []):
		if typeof(stream) != TYPE_ARRAY or stream.size() < 2:
			continue
		var pts := PackedVector2Array()
		for area_id in stream:
			pts.append(_area_pos(str(area_id)))
		if pts.size() >= 2:
			draw_polyline(pts, Color(0.42, 0.62, 0.70, 0.7), 2.0)


func _draw_hover() -> void:
	if hover_id == "":
		return
	var text := ""
	if hover_id.begins_with("area_"):
		var area_id := hover_id.trim_prefix("area_")
		text = AquariusRules.settlement_lore(area_id)
		var row := AquariusRules.area(area_id)
		if not bool(row.get("playable", true)):
			text = "%s  %s" % [text, AquariusRules.road_sealed_note()]
	elif hover_id.begins_with("dungeon_"):
		var dungeon := _dungeon(hover_id.trim_prefix("dungeon_"))
		text = str(dungeon.get("name", "")) + "  " + str(dungeon.get("lore", ""))
	elif hover_id.begins_with("biome_"):
		text = str(_biome(hover_id.trim_prefix("biome_")).get("lore", ""))
	if text != "":
		_label(20, 356, text.substr(0, 70), _col("brass"))


func _wash(nx: float, ny: float, radius: float, color: Color) -> void:
	draw_circle(_chart(nx, ny), radius, color)


func _chart(nx: float, ny: float) -> Vector2:
	return Vector2(56.0 + nx * 500.0, 64.0 + ny * 300.0)


func _area_pos(area_id: String) -> Vector2:
	var row := AquariusRules.area(area_id)
	if row.has("nx") and row.has("ny"):
		return _chart(float(row["nx"]), float(row["ny"]))
	return Vector2(float(row.get("kingdom_x", 0)), float(row.get("kingdom_y", 0)))


func _dungeon(dungeon_id: String) -> Dictionary:
	for row in AquariusRules.map_doc().get("dungeons", []):
		if str(row.get("id", "")) == dungeon_id:
			return row
	return {}


func _biome(biome_id: String) -> Dictionary:
	for row in AquariusRules.map_doc().get("biomes", []):
		if str(row.get("id", "")) == biome_id:
			return row
	return {}


func _glyph_color(ch: String, kind: String) -> Color:
	if kind == "water" or ch == "~":
		return Color(0.2, 0.48, 0.58, 1)
	if kind == "planks" or ch == "=":
		return Color(0.55, 0.38, 0.2, 1)
	if kind == "cobble" or ch == ".":
		return Color(0.45, 0.42, 0.38, 1)
	if kind == "wall" or ch == "#":
		return Color(0.28, 0.24, 0.2, 1)
	if kind == "timber" or ch == "T":
		return Color(0.18, 0.38, 0.2, 1)
	return Color(0.32, 0.46, 0.26, 1)


func _diamond(foot: Vector2, tw: float, th: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		foot + Vector2(0, -th),
		foot + Vector2(tw, 0),
		foot + Vector2(0, th),
		foot + Vector2(-tw, 0),
	]), color)


func _label(x: int, y: int, text: String, color: Color) -> void:
	PixelFont.draw(self, Vector2i(x, y), text, color)


func _col(key: String) -> Color:
	return Color(str(DataIndex.art["palette"][key]))
