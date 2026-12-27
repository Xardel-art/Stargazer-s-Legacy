class_name QuestLog
extends Control

## Two-column journal. J toggles, Esc or [X] closes.

var open := false
var hover_id := ""
var selected_id := ""
var list_scroll := 0
var detail_scroll := 0

const PANEL := Rect2i(24, 88, 720, 332)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2.ZERO
	size = Vector2(768, 432)
	visible = false
	set_process(true)


func _process(_delta: float) -> void:
	if open:
		queue_redraw()


func toggle() -> void:
	if open:
		close_log()
	else:
		open_log()


func open_log() -> void:
	open = true
	visible = true
	Game.inventory_open = true
	queue_redraw()


func close_log() -> void:
	open = false
	visible = false
	hover_id = ""
	Game.inventory_open = false


func set_pointer(point: Vector2) -> void:
	if not open:
		return
	hover_id = hit_id(point)
	queue_redraw()


func click_at(point: Vector2) -> bool:
	if not open:
		return false
	var id := hit_id(point)
	if id == "close":
		close_log()
		return true
	if id.begins_with("quest_"):
		selected_id = id.trim_prefix("quest_")
		detail_scroll = 0
		queue_redraw()
		return true
	if id == "scroll_up":
		list_scroll = maxi(0, list_scroll - 1)
		return true
	if id == "scroll_down":
		list_scroll += 1
		return true
	return PANEL.has_point(Vector2i(int(point.x), int(point.y)))


func handle_key(key: Key) -> bool:
	if not open:
		return false
	if key == KEY_ESCAPE or key == KEY_J:
		close_log()
		return true
	if key == KEY_UP:
		list_scroll = maxi(0, list_scroll - 1)
		return true
	if key == KEY_DOWN:
		list_scroll += 1
		return true
	return true


func hit_id(point: Vector2) -> String:
	for row in targets():
		var rect: Rect2 = row["rect"]
		if rect.has_point(point):
			return str(row["id"])
	return ""


func targets() -> Array:
	var out: Array = []
	if not open:
		return out
	for row in list_layout():
		if str(row.get("id", "")) != "":
			out.append(row)
	return out


func list_layout() -> Array:
	var out: Array = []
	out.append({"id": "close", "rect": Rect2(PANEL.position.x + PANEL.size.x - 40, PANEL.position.y + 8, 28, 22)})
	var snap := _snap()
	var y := PANEL.position.y + 48
	out.append({"id": "", "kind": "header", "label": "ACTIVE", "rect": Rect2(PANEL.position.x + 16, y, 200, 16)})
	y += 18
	var shown := 0
	var active: Array = snap.get("active", [])
	for i in active.size():
		if i < list_scroll:
			continue
		if shown >= 6:
			break
		var quest: Dictionary = active[i]
		out.append({"id": "quest_%s" % str(quest.get("id", "")), "kind": "quest", "quest": quest, "active": true, "rect": Rect2(PANEL.position.x + 16, y, 228, 22)})
		y += 24
		shown += 1
	out.append({"id": "", "kind": "header", "label": "COMPLETED", "rect": Rect2(PANEL.position.x + 16, y + 4, 200, 16)})
	y += 24
	for quest in snap.get("completed", []):
		if shown >= 11:
			break
		out.append({"id": "quest_%s" % str(quest.get("id", "")), "kind": "quest", "quest": quest, "active": false, "rect": Rect2(PANEL.position.x + 16, y, 228, 22)})
		y += 24
		shown += 1
	if active.size() + (snap.get("completed", []) as Array).size() > 8:
		out.append({"id": "scroll_up", "kind": "scroll", "label": "-", "rect": Rect2(PANEL.position.x + 220, PANEL.position.y + 40, 20, 18)})
		out.append({"id": "scroll_down", "kind": "scroll", "label": "+", "rect": Rect2(PANEL.position.x + 220, PANEL.position.y + PANEL.size.y - 36, 20, 18)})
	return out


func _draw() -> void:
	if not open:
		return
	draw_rect(Rect2(0, 0, 768, 432), Color(0.05, 0.04, 0.05, 0.55), true)
	UiKit.draw_quest_frame(self, Rect2(PANEL))
	draw_rect(Rect2(PANEL.position.x + 18, PANEL.position.y + 46, PANEL.size.x - 36, PANEL.size.y - 64), Color(0.07, 0.06, 0.07, 0.84), true)
	var snap := _snap()
	_label(PANEL.position.x + 20, PANEL.position.y + 16, "QUEST LOG", _col("brass_hi"))
	var header := str(snap.get("header", "")).to_upper()
	var header_lines := PixelFont.wrap(header, 640)
	if header_lines.size() > 0:
		_small(PANEL.position.x + 20, PANEL.position.y + 32, header_lines[0], _col("brass"))
	var close_rect := Rect2(PANEL.position.x + PANEL.size.x - 44, PANEL.position.y + 10, 28, 22)
	UiKit.draw_button(self, close_rect, "hover" if hover_id == "close" else "normal")
	_label(PANEL.position.x + PANEL.size.x - 38, PANEL.position.y + 14, "[X]", _col("brass_hi"))
	draw_rect(Rect2(PANEL.position.x + 252, PANEL.position.y + 52, 1, PANEL.size.y - 68), _col("brass"), true)
	for row in list_layout():
		var rect: Rect2 = row["rect"]
		var kind := str(row.get("kind", ""))
		if kind == "header":
			_label(int(rect.position.x), int(rect.position.y), str(row.get("label", "")), _col("brass_hi"))
		elif kind == "quest":
			_quest_row(int(rect.position.x), int(rect.position.y), row.get("quest", {}), bool(row.get("active", false)))
		elif kind == "scroll":
			_label(int(rect.position.x), int(rect.position.y), str(row.get("label", "")), _col("brass_hi"))
	_draw_detail(snap)
	_label(PANEL.position.x + 16, PANEL.position.y + PANEL.size.y - 22, "J OR ESC CLOSE", _col("brass"))


func _quest_row(x: int, y: int, quest: Dictionary, active: bool) -> void:
	var id := str(quest.get("id", ""))
	var hot := selected_id == id or hover_id == "quest_%s" % id
	if hot:
		UiKit.draw_button(self, Rect2(x, y, 228, 22), "hover" if hover_id == "quest_%s" % id else "pressed")
	var prefix := "> " if hot else "  "
	var mark := "" if active else " +"
	var title := prefix + str(quest.get("name", "")).to_upper() + mark
	if title.length() > 34:
		title = title.substr(0, 34)
	_small(x + 4, y + 6, title, _col("brass_hi") if hot else _col("brass"))


func _draw_detail(snap: Dictionary) -> void:
	var quest: Dictionary = _selected(snap)
	var x := PANEL.position.x + 268
	var y := PANEL.position.y + 52
	var width := 432
	if quest.is_empty():
		_label(x, y, "NO QUESTS YET", _col("brass"))
		return
	_label(x, y, str(quest.get("name", "")).to_upper(), _col("brass_hi"))
	y += 20
	for line in PixelFont.wrap(str(quest.get("summary", "")), width - 24):
		_small(x, y, line, _col("brass"))
		y += 12
	y += 8
	draw_rect(Rect2(x, y, width - 20, 52), Color(0.16, 0.13, 0.10, 1), true)
	draw_rect(Rect2(x, y, width - 20, 52), _col("brass_hi"), false)
	_small(x + 8, y + 6, "CURRENT OBJECTIVE", _col("brass_hi"))
	var obj := str(quest.get("objective", ""))
	var wrapped := PixelFont.wrap(obj, width - 36)
	var oy := y + 20
	for i in mini(2, wrapped.size()):
		_small(x + 8, oy, wrapped[i], _col("brass_hi"))
		oy += 12
	y += 64
	_label(x, y, "JOURNAL", _col("brass_hi"))
	y += 18
	for step in quest.get("steps", []):
		var done := bool(step.get("done", false))
		var mark := "[x] " if done else "[ ] "
		var text := mark + str(step.get("journal", step.get("objective", "")))
		for line in PixelFont.wrap(text, width - 16):
			if y > PANEL.position.y + PANEL.size.y - 36:
				return
			_small(x, y, line, _col("brass_hi") if done else _col("brass"))
			y += 12
		y += 4


func _selected(snap: Dictionary) -> Dictionary:
	var pool: Array = []
	for quest in snap.get("active", []):
		pool.append(quest)
	for quest in snap.get("completed", []):
		pool.append(quest)
	if selected_id == "" and not pool.is_empty():
		selected_id = str(pool[0].get("id", ""))
	for quest in pool:
		if str(quest.get("id", "")) == selected_id:
			return quest
	if not pool.is_empty():
		return pool[0]
	return {}


func _snap() -> Dictionary:
	if Game.session.is_empty():
		return {"header": "", "active": [], "completed": [], "tracker": []}
	return QuestRules.snapshot(Game.session, str(Game.session.get("location", {}).get("zone_id", Game.zone_id)))


func _label(x: int, y: int, text: String, color: Color) -> void:
	PixelFont.draw(self, Vector2i(x, y), text, color)


func _small(x: int, y: int, text: String, color: Color) -> void:
	PixelFont.draw(self, Vector2i(x, y), text, color, 1)


func _col(key: String) -> Color:
	return Color(str(DataIndex.art["palette"][key]))
