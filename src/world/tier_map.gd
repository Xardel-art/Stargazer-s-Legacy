class_name TierMap
extends Control

## Three-tier M map: local area, Aquarius kingdom, human continent.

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
	visible = true
	AquariusRules.ensure(_session)
	queue_redraw()


func close_map() -> void:
	visible = false
	closed.emit()


func zoom(delta: int) -> void:
	tier = clampi(tier + delta, 1, 3)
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
		var area_id := id.trim_prefix("area_")
		if AquariusRules.can_fast_travel(_session, area_id):
			travel_requested.emit(area_id)
		else:
			note = "UNDISCOVERED"
		queue_redraw()
		return
	if id.begins_with("kingdom_"):
		var kingdom_id := id.trim_prefix("kingdom_")
		var row := AquariusRules.kingdom(kingdom_id)
		if bool(row.get("playable", false)):
			tier = 2
			note = ""
		else:
			note = "%s COMING SOON" % str(row.get("name", kingdom_id)).to_upper()
			kingdom_blocked.emit(kingdom_id)
		queue_redraw()


func targets() -> Array:
	var out: Array = []
	out.append({"id": "close", "rect": Rect2(724, 12, 32, 24)})
	out.append({"id": "zoom_in", "rect": Rect2(16, 392, 32, 24)})
	out.append({"id": "zoom_out", "rect": Rect2(52, 392, 32, 24)})
	if tier == 2:
		for pin in AquariusRules.map_doc().get("kingdom_pins", []):
			var area := AquariusRules.area(str(pin["id"]))
			out.append({"id": "area_%s" % str(pin["id"]), "rect": Rect2(float(area.get("kingdom_x", 0)) - 10, float(area.get("kingdom_y", 0)) - 10, 20, 20)})
	elif tier == 3:
		for pin in AquariusRules.map_doc().get("continent_pins", []):
			out.append({"id": "kingdom_%s" % str(pin["id"]), "rect": Rect2(float(pin["x"]) - 10, float(pin["y"]) - 10, 20, 20)})
	return out


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	if not visible:
		return
	draw_rect(Rect2(0, 0, 768, 432), Color(0.07, 0.06, 0.05, 0.94), true)
	PixelChrome.panel(self, Rect2i(8, 8, 752, 416), DataIndex.art["palette"], false)
	match tier:
		1:
			_draw_local()
		2:
			_draw_kingdom()
		_:
			_draw_continent()
	_label(20, 16, _title(), _col("brass_hi"))
	_label(20, 396, "+", _col("brass_hi"))
	_label(56, 396, "-", _col("brass_hi"))
	_label(96, 396, "WHEEL OR +/-  M CLOSE", _col("brass"))
	_label(700, 16, "[X]", _col("brass_hi"))
	if note != "":
		_label(280, 396, note, _col("brass_hi"))


func _title() -> String:
	match tier:
		1:
			return "LOCAL  %s" % _zone_name()
		2:
			return "AQUARIUS KINGDOM"
		_:
			return "HUMAN CONTINENT"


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
	_label(20, 40, "TIER 2  SITULA TO SADALSUUD", _col("brass"))
	draw_rect(Rect2(80, 70, 420, 280), Color(0.16, 0.22, 0.2, 1), true)
	draw_rect(Rect2(120, 250, 220, 36), Color(0.18, 0.42, 0.5, 1), true)
	draw_line(Vector2(180, 292), Vector2(248, 96), _col("brass"), 2.0)
	draw_line(Vector2(180, 292), Vector2(312, 268), _col("brass"), 2.0)
	for pin in AquariusRules.map_doc().get("kingdom_pins", []):
		var area := AquariusRules.area(str(pin["id"]))
		var at := Vector2(float(area.get("kingdom_x", 0)), float(area.get("kingdom_y", 0)))
		var known := AquariusRules.discovered(_session, str(pin["id"]))
		draw_circle(at, 6, _col("brass_hi") if known else Color(0.3, 0.3, 0.3, 1))
		_label(int(at.x) + 10, int(at.y) - 8, str(pin.get("label", pin["id"])), _col("brass_hi") if known else _col("brass"))
	_label(520, 80, "CLICK A PIN TO TRAVEL", _col("brass"))
	_label(520, 104, "VISITED OR MARKED", _col("brass"))


func _draw_continent() -> void:
	_label(20, 40, "TIER 3  TWELVE KINGDOMS", _col("brass"))
	var land := PackedVector2Array([
		Vector2(360, 36), Vector2(470, 48), Vector2(560, 90), Vector2(620, 150),
		Vector2(640, 230), Vector2(600, 300), Vector2(520, 350), Vector2(400, 390),
		Vector2(280, 372), Vector2(180, 340), Vector2(120, 270), Vector2(110, 190),
		Vector2(150, 120), Vector2(230, 70), Vector2(310, 44),
	])
	draw_colored_polygon(land, Color(0.28, 0.4, 0.28, 1))
	draw_polyline(land + PackedVector2Array([land[0]]), Color(0.78, 0.7, 0.42, 1), 2.0)
	for pin in AquariusRules.map_doc().get("continent_pins", []):
		var kingdom := AquariusRules.kingdom(str(pin["id"]))
		var at := Vector2(float(pin["x"]), float(pin["y"]))
		var playable := bool(kingdom.get("playable", false))
		draw_circle(at, 5, _col("brass_hi") if playable else Color(0.55, 0.5, 0.4, 1))
		_label(int(at.x) + 8, int(at.y) - 6, str(kingdom.get("name", pin["id"])).to_upper(), _col("brass_hi") if playable else _col("brass"))
	_label(20, 372, "AQUARIUS OPEN   OTHERS COMING SOON", _col("brass"))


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
