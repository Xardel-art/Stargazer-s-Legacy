class_name MorrowindDialogue
extends Control

## Compact dialogue wheel with top-right portrait, typewriter, and voice blips.

var open := false
var role := ""
var hover_id := ""
var pressed_id := ""
var transcript: Array = []
var scroll := 0
var topic_scroll := 0
var _hot_topic := ""
var _topic_i := 0
var _wheel_i := 0
var narrator := false
var typing := false
var type_index := -1
var type_chars := 0
var mouth_open := false
var _type_accum := 0.0
var _mouth_accum := 0.0
var _letter_count := 0
var _blip: AudioStreamPlayer
var _blip_stream: AudioStreamWAV
var _audio_ok := false

const PANEL := Rect2i(28, 292, 712, 124)
const TYPE_CPS := 40.0
const MOUTH_HZ := 11.0
const BLIP_BASE_HZ := 260.0
const PORTRAIT_SIZE := 104
const TOPIC_ROW_H := 22
const WHEEL_CENTER := Vector2(310, 128)
const WHEEL_SCALE := 1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2.ZERO
	size = Vector2(768, 432)
	visible = false
	_setup_blip()
	set_process(true)


func _process(delta: float) -> void:
	if open:
		_tick_typewriter(delta)
		queue_redraw()


func start(npc_role: String, extra_lines: Array = []) -> void:
	role = npc_role
	narrator = npc_role == "narrator"
	open = true
	visible = true
	scroll = 0
	topic_scroll = 0
	pressed_id = ""
	_wheel_i = 0
	transcript.clear()
	Game.inventory_open = true
	if Game.session.is_empty():
		transcript.append({"speaker": "NPC", "text": "..."})
		_begin_typewriter()
		return
	DialogueRules.ensure(Game.session)
	if narrator:
		var blob := _plain_join(extra_lines) if extra_lines.size() > 1 else (str(extra_lines[0]) if not extra_lines.is_empty() else "...")
		if extra_lines.size() > 1 and str(extra_lines[0]).to_upper() in ["PARISH", "NARRATOR"]:
			blob = _plain_join(extra_lines)
		transcript.append({"speaker": "Narrator", "text": blob})
		_begin_typewriter()
		queue_redraw()
		return
	var row := DialogueRules.npc(role)
	var greet := DialogueRules.greeting(Game.session, role)
	if greet == "Well met." and not extra_lines.is_empty():
		greet = _plain_join(extra_lines)
	elif not extra_lines.is_empty() and extra_lines.size() > 1:
		greet = _plain_join(extra_lines)
	transcript.append({"speaker": str(row.get("name", role)), "text": greet})
	var options: Array = DialogueRules.wheel_options(Game.session, role)
	if not options.is_empty():
		_hot_topic = str(options[0].get("id", ""))
		_wheel_i = 0
	_begin_typewriter()
	queue_redraw()


func close_talk() -> void:
	open = false
	visible = false
	hover_id = ""
	pressed_id = ""
	role = ""
	transcript.clear()
	_stop_typewriter()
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
	pressed_id = id
	if typing and (id == "" or id == "panel" or id == "transcript" or id.begins_with("key_")):
		if chrome_layout()["transcript"].has_point(point):
			finish_typewriter()
			return "transcript"
	if id == "close" or id == "goodbye" or id == "leave" or id == "wheel_leave":
		close_talk()
		return "close"
	if id == "talk" or id == "wheel_talk":
		finish_typewriter()
		return id
	if id.begins_with("topic_"):
		ask(id.trim_prefix("topic_"))
		return id
	if id.begins_with("key_"):
		ask(id.trim_prefix("key_"))
		return id
	if id.begins_with("wheel_"):
		_activate_wheel(id.trim_prefix("wheel_"))
		return id
	if id == "topic_up":
		topic_scroll = maxi(0, topic_scroll - 1)
		return id
	if id == "topic_down":
		topic_scroll = mini(topic_scroll + 1, max_topic_scroll())
		return id
	if id.begins_with("svc_"):
		return id
	if id == "scroll_up":
		scroll = clampi(scroll - 1, 0, max_scroll())
		return id
	if id == "scroll_down":
		scroll = clampi(scroll + 1, 0, max_scroll())
		return id
	return "panel" if PANEL.has_point(Vector2i(int(point.x), int(point.y))) else ""


func handle_key(key: Key) -> String:
	if not open:
		return ""
	if key == KEY_ESCAPE:
		close_talk()
		return "close"
	if key == KEY_W:
		scroll = clampi(scroll - 1, 0, max_scroll())
		return "scroll"
	if key == KEY_S:
		scroll = clampi(scroll + 1, 0, max_scroll())
		return "scroll"
	if key == KEY_TAB or key == KEY_RIGHT or key == KEY_DOWN:
		_cycle_wheel(1)
		return "wheel"
	if key == KEY_LEFT or key == KEY_UP:
		_cycle_wheel(-1)
		return "wheel"
	if key >= KEY_1 and key <= KEY_6:
		_pick_wheel(key - KEY_1)
		return "wheel"
	if key == KEY_ENTER or key == KEY_SPACE or key == KEY_E:
		if typing:
			finish_typewriter()
			return "reveal"
		_activate_selected()
		return "wheel"
	return "held"


func ask(topic_id: String) -> void:
	if topic_id == "" or Game.session.is_empty():
		return
	finish_typewriter()
	var text := DialogueRules.answer(Game.session, role, topic_id)
	transcript.append({"speaker": "YOU", "text": DialogueRules.topic_label(topic_id)})
	transcript.append({"speaker": str(DialogueRules.npc(role).get("name", role)), "text": text})
	scroll_to_latest()
	_begin_typewriter()
	queue_redraw()


func append_line(speaker: String, text: String) -> void:
	finish_typewriter()
	transcript.append({"speaker": speaker, "text": text})
	scroll_to_latest()
	if speaker.to_upper() != "YOU":
		_begin_typewriter()
	queue_redraw()


func finish_typewriter() -> void:
	if not typing:
		mouth_open = false
		return
	type_chars = _plain_len(str(transcript[type_index].get("text", ""))) if type_index >= 0 and type_index < transcript.size() else 0
	typing = false
	mouth_open = false
	_type_accum = 0.0
	scroll_to_latest()
	queue_redraw()


func skip_typewriter() -> void:
	finish_typewriter()


func scroll_to_latest() -> void:
	scroll = 0
	var guard := 0
	while scroll < transcript.size() - 1 and not _latest_visible() and guard < 64:
		scroll += 1
		guard += 1
	scroll = clampi(scroll, 0, max_scroll())


func max_scroll() -> int:
	if transcript.is_empty():
		return 0
	var saved := scroll
	var best := 0
	for i in transcript.size():
		scroll = i
		if _latest_visible():
			best = i
			break
		best = i
	scroll = saved
	return best


func max_topic_scroll() -> int:
	var topics: Array = DialogueRules.visible_topics(Game.session, role) if not Game.session.is_empty() else []
	return maxi(0, topics.size() - topic_page())


func topic_page() -> int:
	var layout := chrome_layout()
	var y := int(layout["topics_y"])
	var max_y := PANEL.position.y + PANEL.size.y - 44
	return maxi(1, int((max_y - y) / TOPIC_ROW_H))


func handle_wheel(up: bool, point: Vector2) -> void:
	if not open:
		return
	var layout := chrome_layout()
	if layout["sidebar"].has_point(point) or point.x >= float(_split_x()):
		topic_scroll = clampi(topic_scroll + (-1 if up else 1), 0, maxi(1, max_topic_scroll()))
		_cycle_wheel(-1 if up else 1)
	else:
		scroll = clampi(scroll + (-1 if up else 1), 0, max_scroll())
	queue_redraw()


func latest_visible() -> bool:
	return _latest_visible()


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
	if chrome_layout()["transcript"].has_point(point):
		return "transcript"
	return ""


func targets() -> Array:
	var out: Array = []
	if not open:
		return out
	var layout := chrome_layout()
	out.append({"id": "close", "rect": layout["close"]})
	for row in wheel_layout():
		out.append(row)
	_keyword_targets(out)
	return out


func chrome_layout() -> Dictionary:
	var close := Rect2(PANEL.position.x + PANEL.size.x - 36, PANEL.position.y + 8, 28, 22)
	var portrait := Rect2(648, 16, PORTRAIT_SIZE, PORTRAIT_SIZE)
	var transcript_rect := Rect2(
		PANEL.position.x + 16,
		PANEL.position.y + 46,
		PANEL.size.x - 32,
		PANEL.size.y - 58
	)
	return {
		"split": PANEL.position.x + PANEL.size.x,
		"close": close,
		"goodbye": close,
		"portrait": portrait,
		"transcript": transcript_rect,
		"sidebar": Rect2(),
		"topics_y": int(transcript_rect.position.y),
	}


func wheel_layout() -> Array:
	var out: Array = []
	if Game.session.is_empty() and not narrator:
		return out
	var options: Array = DialogueRules.wheel_options(Game.session, role) if not Game.session.is_empty() else [{"id": "leave", "label": "Leave"}]
	if narrator:
		options = [{"id": "leave", "label": "Leave"}]
	var count := options.size()
	for i in count:
		var opt: Dictionary = options[i]
		var oid := str(opt.get("id", "leave"))
		var label := str(opt.get("label", oid)).to_upper()
		var text_w := PixelFont.width(label, WHEEL_SCALE)
		var btn_w := maxi(72, text_w + 16)
		var btn_h := 22
		var angle := -PI * 0.5 + (TAU * float(i) / float(maxi(1, count)))
		var radius_x := 168.0 if count >= 5 else 148.0
		var radius_y := 86.0
		var cx := WHEEL_CENTER.x + cos(angle) * radius_x
		var cy := WHEEL_CENTER.y + sin(angle) * radius_y
		var rect := Rect2(cx - btn_w * 0.5, cy - btn_h * 0.5, btn_w, btn_h)
		rect.position.x = clampf(rect.position.x, 8.0, 760.0 - rect.size.x)
		rect.position.y = clampf(rect.position.y, 8.0, float(PANEL.position.y) - rect.size.y - 8.0)
		out.append({
			"id": oid if oid.begins_with("topic_") or oid.begins_with("svc_") or oid in ["talk", "leave"] else "wheel_%s" % oid,
			"kind": "wheel",
			"label": label,
			"rect": rect,
			"hot": i == _wheel_i,
		})
	return out


func sidebar_layout() -> Array:
	var out: Array = []
	var layout := chrome_layout()
	var split := int(layout["split"])
	var width := PANEL.position.x + PANEL.size.x - split - 24
	var services: Array = DialogueRules.services(Game.session, role) if not Game.session.is_empty() else []
	var y := int(layout["portrait"].position.y + layout["portrait"].size.y + 10)
	if not services.is_empty():
		out.append({"id": "", "kind": "header", "label": "SERVICES", "rect": Rect2(split + 12, y, width, 16)})
		y += 18
		for svc in services:
			out.append({
				"id": "svc_%s" % str(svc.get("id", "")),
				"kind": "service",
				"label": str(svc.get("label", "")).to_upper(),
				"rect": Rect2(split + 12, y, width, 22),
			})
			y += 24
		y += 8
	out.append({"id": "", "kind": "header", "label": "TOPICS", "rect": Rect2(split + 12, y, width, 16)})
	y += 20
	var topics: Array = DialogueRules.visible_topics(Game.session, role) if not Game.session.is_empty() else []
	var page := topic_page()
	var shown := 0
	for i in topics.size():
		if i < topic_scroll:
			continue
		if shown >= page:
			break
		out.append({
			"id": "topic_%s" % str(topics[i].get("id", "")),
			"kind": "topic",
			"label": str(topics[i].get("label", "")).to_upper(),
			"rect": Rect2(split + 12, y, width, 20),
		})
		y += TOPIC_ROW_H
		shown += 1
	if topics.size() > page:
		out.append({"id": "topic_up", "kind": "scroll", "label": "-", "rect": Rect2(split + width - 8, int(layout["portrait"].position.y + layout["portrait"].size.y + 8), 18, 16)})
		out.append({"id": "topic_down", "kind": "scroll", "label": "+", "rect": Rect2(split + width - 8, PANEL.position.y + PANEL.size.y - 56, 18, 16)})
	return out


func visible_entry_text(index: int) -> String:
	if index < 0 or index >= transcript.size():
		return ""
	var text := str(transcript[index].get("text", ""))
	if typing and index == type_index:
		return text.substr(0, clampi(type_chars, 0, text.length()))
	return text


func _draw() -> void:
	if not open:
		return
	draw_rect(Rect2(0, 0, 768, 432), Color(0.05, 0.04, 0.05, 0.18), true)
	var layout := chrome_layout()
	UiKit.draw_dialogue_frame(self, Rect2(PANEL))
	draw_rect(Rect2(PANEL.position.x + 14, PANEL.position.y + 42, PANEL.size.x - 28, PANEL.size.y - 52), Color(0.07, 0.06, 0.07, 0.88), true)
	var row := DialogueRules.npc(role)
	var name := "NARRATOR" if narrator else str(row.get("name", role)).to_upper()
	var title := "" if narrator else str(row.get("role", "")).to_upper()
	draw_rect(Rect2(PANEL.position.x + 12, PANEL.position.y + 8, 250, 32), Color(0.07, 0.06, 0.07, 0.92), true)
	_label(PANEL.position.x + 16, PANEL.position.y + 10, name, _col("brass_hi"))
	_label(PANEL.position.x + 16, PANEL.position.y + 26, title, _col("brass"))
	if not narrator:
		var disp := DialogueRules.disposition(Game.session, role) if not Game.session.is_empty() else 50
		var regard_x := PANEL.position.x + PANEL.size.x - 196
		draw_rect(Rect2(regard_x - 8, PANEL.position.y + 8, 150, 32), Color(0.07, 0.06, 0.07, 0.92), true)
		_label(regard_x, PANEL.position.y + 10, "REGARD %d" % disp, _col("brass"))
		draw_rect(Rect2(regard_x, PANEL.position.y + 28, 120, 8), Color(0.12, 0.11, 0.10, 1), true)
		draw_rect(Rect2(regard_x, PANEL.position.y + 28, int(120.0 * float(disp) / 100.0), 8), _col("brass_hi"), true)
		UiKit.draw_portrait(self, layout["portrait"], role, mouth_open)
	_label(int(layout["close"].position.x) + 4, int(layout["close"].position.y) + 4, "[X]", _col("brass_hi"))
	_draw_wheel()
	_draw_transcript()


func _draw_transcript() -> void:
	var layout := chrome_layout()
	var x := int(layout["transcript"].position.x)
	var y := int(layout["transcript"].position.y)
	var width := int(layout["transcript"].size.x)
	var max_y := int(layout["transcript"].position.y + layout["transcript"].size.y)
	var index := 0
	for entry in transcript:
		if index < scroll:
			index += 1
			continue
		if y > max_y - 16:
			break
		if y < int(layout["transcript"].position.y):
			index += 1
			continue
		if y >= int(layout["transcript"].position.y):
			_label(x, y, str(entry.get("speaker", "")).to_upper(), _col("brass_hi"))
		y += 16
		y = _draw_marked(x, y, visible_entry_text(index), width, max_y)
		y += 10
		index += 1


func _draw_marked(x: int, y: int, text: String, width: int, max_y: int) -> int:
	var cursor_x := x
	var line_h := 16
	var spans: Array = DialogueRules.markup_spans(text)
	for si in spans.size():
		var span: Dictionary = spans[si]
		var topic := str(span.get("topic", ""))
		var chunk := str(span.get("text", ""))
		var words: PackedStringArray = chunk.split(" ", false) if topic == "" else PackedStringArray([chunk])
		for wi in words.size():
			var draw := str(words[wi])
			var w := PixelFont.width(draw)
			if cursor_x + w > x + width:
				cursor_x = x
				y += line_h
			if y > max_y:
				return y
			if y < int(chrome_layout()["transcript"].position.y):
				cursor_x += w
				continue
			var hot := topic != "" and hover_id == "key_%s" % topic
			var color := Color(0.98, 0.86, 0.42, 1) if topic != "" else _col("brass")
			if topic != "":
				draw_rect(Rect2(cursor_x - 1, y - 1, w + 2, 16), Color(0.28, 0.22, 0.10, 1) if hot else Color(0.18, 0.14, 0.08, 1), true)
			_label(cursor_x, y, draw, color)
			if topic != "":
				draw_rect(Rect2(cursor_x, y + 13, w, 1), color, true)
			cursor_x += w
			if _needs_space_after(spans, si, wi, words.size()):
				cursor_x += PixelFont.width(" ")
	return y + line_h


func _draw_sidebar(split: int) -> void:
	for row in sidebar_layout():
		var rect: Rect2 = row["rect"]
		var kind := str(row.get("kind", ""))
		var id := str(row.get("id", ""))
		if kind == "header":
			_label(int(rect.position.x), int(rect.position.y), str(row.get("label", "")), _col("brass_hi"))
		elif kind == "service":
			_button(rect, str(row.get("label", "")), hover_id == id, pressed_id == id)
		elif kind == "scroll":
			_label(int(rect.position.x), int(rect.position.y), str(row.get("label", "")), _col("brass_hi"))
		else:
			var hot := hover_id == id or _hot_topic == id.trim_prefix("topic_")
			if hot:
				draw_rect(rect, Color(0.18, 0.16, 0.14, 1), true)
			_label(int(rect.position.x) + 4, int(rect.position.y) + 3, str(row.get("label", "")), _col("brass_hi") if hot else _col("brass"))


func _keyword_targets(out: Array) -> void:
	var layout := chrome_layout()
	var x := int(layout["transcript"].position.x)
	var y := int(layout["transcript"].position.y)
	var width := int(layout["transcript"].size.x)
	var max_y := int(layout["transcript"].position.y + layout["transcript"].size.y)
	var index := 0
	for entry in transcript:
		if index < scroll:
			index += 1
			continue
		if y > max_y - 16:
			break
		y += 16
		var cursor_x := x
		var spans: Array = DialogueRules.markup_spans(visible_entry_text(index))
		for si in spans.size():
			var span: Dictionary = spans[si]
			var topic := str(span.get("topic", ""))
			var chunk := str(span.get("text", ""))
			var words: PackedStringArray = chunk.split(" ", false) if topic == "" else PackedStringArray([chunk])
			for wi in words.size():
				var w := PixelFont.width(str(words[wi]))
				if cursor_x + w > x + width:
					cursor_x = x
					y += 16
				if topic != "":
					out.append({"id": "key_%s" % topic, "rect": Rect2(cursor_x, y, w, 16)})
				cursor_x += w
				if _needs_space_after(spans, si, wi, words.size()):
					cursor_x += PixelFont.width(" ")
		y += 26
		index += 1


func _latest_visible() -> bool:
	if transcript.is_empty():
		return true
	var layout := chrome_layout()
	var y := int(layout["transcript"].position.y)
	var max_y := int(layout["transcript"].position.y + layout["transcript"].size.y)
	var width := int(layout["transcript"].size.x)
	var index := 0
	for entry in transcript:
		if index < scroll:
			index += 1
			continue
		if y > max_y - 16:
			return false
		y += 16
		y = _measure_marked(y, visible_entry_text(index), width, max_y)
		y += 10
		if index == transcript.size() - 1:
			return y - 10 <= max_y
		index += 1
	return false


func _measure_marked(y: int, text: String, width: int, max_y: int) -> int:
	var cursor_x := 0
	var line_h := 16
	var spans: Array = DialogueRules.markup_spans(text)
	for si in spans.size():
		var span: Dictionary = spans[si]
		var topic := str(span.get("topic", ""))
		var chunk := str(span.get("text", ""))
		var words: PackedStringArray = chunk.split(" ", false) if topic == "" else PackedStringArray([chunk])
		for wi in words.size():
			var w := PixelFont.width(str(words[wi]))
			if cursor_x + w > width:
				cursor_x = 0
				y += line_h
			if y > max_y:
				return y
			cursor_x += w
			if _needs_space_after(spans, si, wi, words.size()):
				cursor_x += PixelFont.width(" ")
	return y + line_h


func _needs_space_after(spans: Array, span_i: int, word_i: int, word_count: int) -> bool:
	if word_i < word_count - 1:
		return true
	if span_i >= spans.size() - 1:
		return false
	var nxt := str(spans[span_i + 1].get("text", "")).strip_edges()
	if nxt == "":
		return false
	return nxt.substr(0, 1) not in [",", ".", "!", "?", ";", ":"]


func _draw_wheel() -> void:
	for row in wheel_layout():
		var rect: Rect2 = row["rect"]
		var hot: bool = bool(row.get("hot", false)) or hover_id == str(row.get("id", ""))
		UiKit.draw_button(self, rect, "hover" if hot else "normal")
		var shown := str(row.get("label", ""))
		var text_w := PixelFont.width(shown, WHEEL_SCALE)
		var tx := int(rect.position.x + (rect.size.x - text_w) * 0.5)
		PixelFont.draw(self, Vector2i(tx, int(rect.position.y) + 7), shown, _col("brass_hi"), WHEEL_SCALE)


func _cycle_wheel(delta: int) -> void:
	var options: Array = wheel_layout()
	if options.is_empty():
		return
	_wheel_i = posmod(_wheel_i + delta, options.size())
	_hot_topic = str(options[_wheel_i].get("id", ""))
	queue_redraw()


func _pick_wheel(index: int) -> void:
	var options: Array = wheel_layout()
	if index < 0 or index >= options.size():
		return
	_wheel_i = index
	_activate_selected()


func _activate_selected() -> void:
	var options: Array = wheel_layout()
	if options.is_empty():
		close_talk()
		return
	var id := str(options[clampi(_wheel_i, 0, options.size() - 1)].get("id", "leave"))
	_activate_wheel(id)


func _activate_wheel(id: String) -> void:
	if id in ["leave", "goodbye", "close", "wheel_leave"]:
		close_talk()
		return
	if id in ["talk", "wheel_talk"]:
		finish_typewriter()
		return
	if id.begins_with("topic_"):
		ask(id.trim_prefix("topic_"))
		return
	if id.begins_with("svc_"):
		pressed_id = id
		return


func _cycle_topic(delta: int) -> void:
	var topics: Array = DialogueRules.visible_topics(Game.session, role) if not Game.session.is_empty() else []
	if topics.is_empty():
		return
	_topic_i = posmod(_topic_i + delta, topics.size())
	_hot_topic = str(topics[_topic_i].get("id", ""))
	queue_redraw()


func _split_x() -> int:
	return PANEL.position.x + int(PANEL.size.x * 0.65)


func _plain_join(lines: Array) -> String:
	var bits: Array = []
	for i in lines.size():
		if i == 0 and lines.size() > 1:
			continue
		bits.append(str(lines[i]))
	return " ".join(bits)


func _button(rect: Rect2, label: String, hot: bool, pressed: bool) -> void:
	var state := "pressed" if pressed else ("hover" if hot else "normal")
	UiKit.draw_button(self, rect, state)
	var shown := label
	if PixelFont.width(shown) > int(rect.size.x) - 16:
		shown = shown.substr(0, maxi(4, int((rect.size.x - 16) / PixelFont.ADVANCE)))
	PixelFont.draw(self, Vector2i(int(rect.position.x) + 8, int(rect.position.y) + 6), shown, _col("brass_hi"), 1)


func _label(x: int, y: int, text: String, color: Color) -> void:
	PixelFont.draw(self, Vector2i(x, y), text, color)


func _col(key: String) -> Color:
	return Color(str(DataIndex.art["palette"][key]))


func _begin_typewriter() -> void:
	type_index = transcript.size() - 1
	type_chars = 0
	_type_accum = 0.0
	_mouth_accum = 0.0
	_letter_count = 0
	mouth_open = false
	typing = type_index >= 0 and str(transcript[type_index].get("speaker", "")).to_upper() != "YOU"
	if not typing:
		type_chars = _plain_len(str(transcript[type_index].get("text", ""))) if type_index >= 0 else 0
	scroll_to_latest()


func _stop_typewriter() -> void:
	typing = false
	type_index = -1
	type_chars = 0
	mouth_open = false
	_type_accum = 0.0
	_mouth_accum = 0.0


func _tick_typewriter(delta: float) -> void:
	if not typing or type_index < 0 or type_index >= transcript.size():
		mouth_open = false
		return
	var text := str(transcript[type_index].get("text", ""))
	_type_accum += delta * TYPE_CPS
	while typing and _type_accum >= 1.0 and type_chars < text.length():
		_type_accum -= 1.0
		type_chars += 1
		var glyph := text.substr(type_chars - 1, 1)
		_on_revealed_char(glyph)
		scroll_to_latest()
	if type_chars >= text.length():
		finish_typewriter()
		return
	_mouth_accum += delta
	if mouth_open and _mouth_accum >= 1.0 / MOUTH_HZ:
		_mouth_accum = 0.0
		mouth_open = not mouth_open


func _on_revealed_char(glyph: String) -> void:
	if _is_pause_glyph(glyph):
		mouth_open = false
		_mouth_accum = 0.0
		return
	if _is_voice_letter(glyph):
		mouth_open = true
		_letter_count += 1
		if _letter_count % 2 == 0:
			_play_blip()


func _is_pause_glyph(glyph: String) -> bool:
	return glyph in [" ", ",", ".", "!", "?", "—", "-", ";", ":", "'", "\""]


func _is_voice_letter(glyph: String) -> bool:
	if glyph.strip_edges() == "":
		return false
	return not _is_pause_glyph(glyph) and glyph not in ["{", "}"]


func _plain_len(text: String) -> int:
	return text.length()


func _setup_blip() -> void:
	_audio_ok = _audio_available()
	_blip_stream = _make_blip()
	_blip = AudioStreamPlayer.new()
	_blip.name = "VoiceBlip"
	_blip.bus = "SFX"
	_blip.stream = _blip_stream
	add_child(_blip)


func _audio_available() -> bool:
	if OS.has_feature("headless"):
		return false
	if DisplayServer.get_name() == "headless":
		return false
	var driver := str(AudioServer.get_driver_name()).to_lower()
	if driver == "" or driver.contains("dummy"):
		return false
	return true


func _play_blip() -> void:
	if not _audio_ok or _blip == null or _blip_stream == null:
		return
	_blip.pitch_scale = UiKit.pitch_hz(role) / BLIP_BASE_HZ
	_blip.play()


func _make_blip() -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * 0.038)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in count:
		var t := float(i) / float(rate)
		var env := 1.0 - (float(i) / float(maxi(1, count - 1)))
		env *= env
		var phase := fmod(t * BLIP_BASE_HZ, 1.0)
		var tri := 4.0 * absf(phase - 0.5) - 1.0
		var sq := 1.0 if phase < 0.5 else -1.0
		var sample := (tri * 0.62 + sq * 0.38) * 0.28 * env
		bytes.encode_s16(i * 2, int(clampf(sample, -1.0, 1.0) * 32767.0))
	wav.data = bytes
	return wav
