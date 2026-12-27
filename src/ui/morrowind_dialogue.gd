class_name MorrowindDialogue
extends Control

## Two-pane Morrowind dialogue: transcript with clickable topics, sidebar services.

var open := false
var role := ""
var hover_id := ""
var transcript: Array = []
var scroll := 0
var topic_scroll := 0

const PANEL := Rect2i(20, 18, 728, 396)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2.ZERO
	size = Vector2(768, 432)
	visible = false
	set_process(true)


func _process(_delta: float) -> void:
	if open:
		queue_redraw()


func start(npc_role: String, extra_lines: Array = []) -> void:
	role = npc_role
	open = true
	visible = true
	scroll = 0
	topic_scroll = 0
	# Keep the greeting and its inline topics on screen.
	transcript.clear()
	Game.inventory_open = true
	if Game.session.is_empty():
		transcript.append({"speaker": "NPC", "text": "..."})
		return
	DialogueRules.ensure(Game.session)
	var row := DialogueRules.npc(role)
	var greet := DialogueRules.greeting(Game.session, role)
	if greet == "Well met." and not extra_lines.is_empty():
		greet = _plain_join(extra_lines)
	transcript.append({"speaker": str(row.get("name", role)), "text": greet})
	for line in extra_lines:
		var text := str(line)
		if text != "" and text != str(row.get("name", "")) and text != greet:
			transcript.append({"speaker": str(row.get("name", role)), "text": text})
			DialogueRules.discover_from_text(Game.session, role, text)
	queue_redraw()


func close_talk() -> void:
	open = false
	visible = false
	hover_id = ""
	role = ""
	transcript.clear()
	Game.inventory_open = false


func set_pointer(point: Vector2) -> void:
	if not open:
		return
	hover_id = hit_id(point)
	queue_redraw()


func click_at(point: Vector2) -> String:
	if not open:
		return ""
	var id := hit_id(point)
	if id == "close" or id == "goodbye":
		close_talk()
		return "close"
	if id.begins_with("topic_"):
		ask(id.trim_prefix("topic_"))
		return id
	if id.begins_with("key_"):
		ask(id.trim_prefix("key_"))
		return id
	if id.begins_with("svc_"):
		return id
	if id == "scroll_up":
		scroll = maxi(0, scroll - 1)
		return id
	if id == "scroll_down":
		scroll += 1
		return id
	return "panel" if PANEL.has_point(Vector2i(int(point.x), int(point.y))) else ""


func handle_key(key: Key) -> String:
	if not open:
		return ""
	if key == KEY_ESCAPE or key == KEY_ENTER or key == KEY_SPACE:
		close_talk()
		return "close"
	if key == KEY_UP:
		scroll = maxi(0, scroll - 1)
		return "scroll"
	if key == KEY_DOWN:
		scroll += 1
		return "scroll"
	return "held"


func ask(topic_id: String) -> void:
	if topic_id == "" or Game.session.is_empty():
		return
	var text := DialogueRules.answer(Game.session, role, topic_id)
	transcript.append({"speaker": "YOU", "text": DialogueRules.topic_label(topic_id)})
	transcript.append({"speaker": str(DialogueRules.npc(role).get("name", role)), "text": text})
	scroll = maxi(0, transcript.size() - 6)
	queue_redraw()


func target_center(id: String) -> Vector2:
	for row in targets():
		if str(row["id"]) == id:
			var rect: Rect2 = row["rect"]
			return rect.position + rect.size * 0.5
	return Vector2(-1, -1)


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
	out.append({"id": "close", "rect": Rect2(PANEL.position.x + PANEL.size.x - 40, PANEL.position.y + 8, 28, 22)})
	out.append({"id": "goodbye", "rect": Rect2(PANEL.position.x + PANEL.size.x - 132, PANEL.position.y + PANEL.size.y - 36, 112, 24)})
	var split := _split_x()
	var services: Array = DialogueRules.services(Game.session, role) if not Game.session.is_empty() else []
	var y := PANEL.position.y + 52
	for svc in services:
		out.append({"id": "svc_%s" % str(svc.get("id", "")), "rect": Rect2(split + 12, y, 220, 22)})
		y += 24
	y += 8
	var topics: Array = DialogueRules.visible_topics(Game.session, role) if not Game.session.is_empty() else []
	var shown := 0
	for i in topics.size():
		if i < topic_scroll:
			continue
		if shown >= 9:
			break
		out.append({"id": "topic_%s" % str(topics[i].get("id", "")), "rect": Rect2(split + 12, y, 220, 20)})
		y += 22
		shown += 1
	_keyword_targets(out)
	return out


func _draw() -> void:
	if not open:
		return
	draw_rect(Rect2(0, 0, 768, 432), Color(0.05, 0.04, 0.05, 0.50), true)
	PixelChrome.panel(self, PANEL, DataIndex.art["palette"], false)
	var row := DialogueRules.npc(role)
	var name := str(row.get("name", role)).to_upper()
	var title := str(row.get("role", "")).to_upper()
	var disp := DialogueRules.disposition(Game.session, role) if not Game.session.is_empty() else 50
	_label(PANEL.position.x + 16, PANEL.position.y + 10, name, _col("brass_hi"))
	_label(PANEL.position.x + 16, PANEL.position.y + 26, title, _col("brass"))
	_label(PANEL.position.x + 280, PANEL.position.y + 12, "DISPOSITION %d" % disp, _col("brass"))
	draw_rect(Rect2(PANEL.position.x + 280, PANEL.position.y + 28, 160, 8), Color(0.12, 0.11, 0.10, 1), true)
	draw_rect(Rect2(PANEL.position.x + 280, PANEL.position.y + 28, int(160.0 * float(disp) / 100.0), 8), _col("brass_hi"), true)
	_label(PANEL.position.x + PANEL.size.x - 36, PANEL.position.y + 12, "[X]", _col("brass_hi"))
	var split := _split_x()
	draw_rect(Rect2(split, PANEL.position.y + 46, 1, PANEL.size.y - 58), _col("brass"), true)
	_draw_transcript()
	_draw_sidebar(split)
	_button(Rect2(PANEL.position.x + PANEL.size.x - 132, PANEL.position.y + PANEL.size.y - 36, 112, 24), "GOODBYE", hover_id == "goodbye")


func _draw_transcript() -> void:
	var x := PANEL.position.x + 16
	var y := PANEL.position.y + 52
	var width := _split_x() - PANEL.position.x - 28
	var max_y := PANEL.position.y + PANEL.size.y - 28
	var index := 0
	for entry in transcript:
		if index < scroll:
			index += 1
			continue
		if y > max_y - 16:
			break
		_label(x, y, str(entry.get("speaker", "")).to_upper(), _col("brass_hi"))
		y += 16
		y = _draw_marked(x, y, str(entry.get("text", "")), width, max_y)
		y += 10
		index += 1


func _draw_marked(x: int, y: int, text: String, width: int, max_y: int) -> int:
	var cursor_x := x
	var line_h := 16
	for span in DialogueRules.markup_spans(text):
		var topic := str(span.get("topic", ""))
		var chunk := str(span.get("text", ""))
		var words: PackedStringArray = chunk.split(" ", false) if topic == "" else PackedStringArray([chunk])
		for word in words:
			var draw := str(word)
			var w := PixelFont.width(draw)
			if cursor_x + w > x + width:
				cursor_x = x
				y += line_h
			if y > max_y:
				return y
			var hot := topic != "" and hover_id == "key_%s" % topic
			var color := Color(0.98, 0.86, 0.42, 1) if topic != "" else _col("brass")
			if topic != "":
				draw_rect(Rect2(cursor_x - 1, y - 1, w + 2, 16), Color(0.28, 0.22, 0.10, 1) if hot else Color(0.18, 0.14, 0.08, 1), true)
			_label(cursor_x, y, draw, color)
			if topic != "":
				draw_rect(Rect2(cursor_x, y + 13, w, 1), color, true)
			cursor_x += w + PixelFont.width(" ")
		if topic == "":
			pass
	return y + line_h


func _draw_sidebar(split: int) -> void:
	_label(split + 12, PANEL.position.y + 48, "TOPICS", _col("brass_hi"))
	var services: Array = DialogueRules.services(Game.session, role) if not Game.session.is_empty() else []
	var y := PANEL.position.y + 52
	if not services.is_empty():
		_label(split + 12, y, "SERVICES", _col("brass_hi"))
		y += 18
		for svc in services:
			var id := "svc_%s" % str(svc.get("id", ""))
			_button(Rect2(split + 12, y, 220, 22), str(svc.get("label", "")).to_upper(), hover_id == id)
			y += 24
		y += 6
		_label(split + 12, y, "TOPICS", _col("brass_hi"))
		y += 18
	var topics: Array = DialogueRules.visible_topics(Game.session, role) if not Game.session.is_empty() else []
	var shown := 0
	for i in topics.size():
		if i < topic_scroll:
			continue
		if shown >= 9:
			break
		var id := "topic_%s" % str(topics[i].get("id", ""))
		var hot := hover_id == id
		if hot:
			draw_rect(Rect2(split + 12, y, 220, 20), Color(0.18, 0.16, 0.14, 1), true)
		_label(split + 16, y + 3, str(topics[i].get("label", "")).to_upper(), _col("brass_hi") if hot else _col("brass"))
		y += 22
		shown += 1


func _keyword_targets(out: Array) -> void:
	var x := PANEL.position.x + 16
	var y := PANEL.position.y + 52
	var width := _split_x() - PANEL.position.x - 28
	var max_y := PANEL.position.y + PANEL.size.y - 28
	var index := 0
	for entry in transcript:
		if index < scroll:
			index += 1
			continue
		if y > max_y - 16:
			break
		y += 16
		var cursor_x := x
		for span in DialogueRules.markup_spans(str(entry.get("text", ""))):
			var topic := str(span.get("topic", ""))
			var chunk := str(span.get("text", ""))
			var words: PackedStringArray = chunk.split(" ", false) if topic == "" else PackedStringArray([chunk])
			for word in words:
				var w := PixelFont.width(str(word))
				if cursor_x + w > x + width:
					cursor_x = x
					y += 16
				if topic != "":
					out.append({"id": "key_%s" % topic, "rect": Rect2(cursor_x, y, w, 16)})
				cursor_x += w + PixelFont.width(" ")
		y += 26
		index += 1


func _split_x() -> int:
	return PANEL.position.x + int(PANEL.size.x * 0.65)


func _plain_join(lines: Array) -> String:
	var bits: Array = []
	for i in lines.size():
		if i == 0 and lines.size() > 1:
			continue
		bits.append(str(lines[i]))
	return " ".join(bits)


func _button(rect: Rect2, label: String, hot: bool) -> void:
	PixelChrome.panel(self, Rect2i(int(rect.position.x), int(rect.position.y), int(rect.size.x), int(rect.size.y)), DataIndex.art["palette"], hot)
	_label(int(rect.position.x) + 8, int(rect.position.y) + 5, label, _col("brass_hi") if hot else _col("brass"))


func _label(x: int, y: int, text: String, color: Color) -> void:
	PixelFont.draw(self, Vector2i(x, y), text, color)


func _col(key: String) -> Color:
	return Color(str(DataIndex.art["palette"][key]))
