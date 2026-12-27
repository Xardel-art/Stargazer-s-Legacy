class_name CharCreate
extends Control

## Age 6 personalization: name, live L3 preview, hair, skin, tunic.

var open := false
var hover_id := ""
var name_text := ""
var hair_style := "SHORT"
var hair_color := "INK"
var skin := "WARM"
var tunic := "PARISH LINEN"
var typing := true
var name_dirty := false

const PANEL := Rect2i(32, 16, 704, 400)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2.ZERO
	size = Vector2(768, 432)
	visible = false
	set_process(true)


func _process(_delta: float) -> void:
	if open:
		queue_redraw()


func open_panel() -> void:
	open = true
	visible = true
	typing = true
	name_text = ""
	name_dirty = false
	Game.inventory_open = true
	if not Game.session.is_empty():
		var world: Dictionary = Game.session.get("world", {})
		if str(world.get("prologue_name", "")) != "":
			name_text = str(world.get("prologue_name", ""))
			name_dirty = true
		hair_style = str(world.get("prologue_hair_style", hair_style))
		hair_color = str(world.get("prologue_hair_color", hair_color))
		skin = str(world.get("prologue_skin", skin))
		tunic = str(world.get("prologue_tunic", tunic))
	queue_redraw()


func close_panel() -> void:
	open = false
	visible = false
	Game.inventory_open = false


func preview_session() -> Dictionary:
	var session: Dictionary = Game.session.duplicate(true) if not Game.session.is_empty() else {"world": {}}
	if typeof(session.get("world")) != TYPE_DICTIONARY:
		session["world"] = {}
	session["world"]["prologue_hair_style"] = hair_style
	session["world"]["prologue_hair_color"] = hair_color
	session["world"]["prologue_skin"] = skin
	session["world"]["prologue_tunic"] = tunic
	session["world"]["prologue_age"] = 6
	session["world"]["prologue_stage"] = "v1"
	return session


func set_pointer(point: Vector2) -> void:
	if not open:
		return
	hover_id = hit_id(point)
	queue_redraw()


func click_at(point: Vector2) -> String:
	if not open:
		return ""
	var id := hit_id(point)
	if id == "confirm":
		return "confirm"
	if id.begins_with("style_"):
		hair_style = id.trim_prefix("style_")
		queue_redraw()
		return id
	if id.begins_with("hair_"):
		hair_color = id.trim_prefix("hair_")
		queue_redraw()
		return id
	if id.begins_with("skin_"):
		skin = id.trim_prefix("skin_")
		queue_redraw()
		return id
	if id.begins_with("tunic_"):
		tunic = id.trim_prefix("tunic_").replace("_", " ")
		queue_redraw()
		return id
	if id == "name":
		typing = true
		return id
	return "panel" if PANEL.has_point(Vector2i(int(point.x), int(point.y))) else ""


func handle_key(key: Key) -> String:
	if not open:
		return ""
	if key == KEY_ESCAPE:
		return ""
	if key == KEY_ENTER or key == KEY_KP_ENTER:
		return "confirm"
	if key == KEY_BACKSPACE or key == KEY_DELETE:
		name_dirty = true
		if name_text.length() > 0:
			name_text = name_text.substr(0, name_text.length() - 1)
		queue_redraw()
		return "typed"
	if key == KEY_SPACE:
		return _type_char(" ")
	if key == KEY_APOSTROPHE:
		return _type_char("'")
	if key == KEY_MINUS:
		return _type_char("-")
	var ch := _key_char(key)
	if ch != "":
		return _type_char(ch)
	return "held"


func handle_event(event: InputEventKey) -> String:
	if not open or event == null or not event.pressed or event.echo:
		return ""
	if event.keycode == KEY_ESCAPE:
		return ""
	if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
		return "confirm"
	if event.keycode == KEY_BACKSPACE or event.keycode == KEY_DELETE:
		return handle_key(KEY_BACKSPACE)
	var uni := event.unicode
	if uni >= 32:
		var ch := _fold_char(char(uni))
		if ch != "":
			return _type_char(ch)
	return handle_key(event.keycode if event.keycode != KEY_NONE else event.physical_keycode)


func _type_char(ch: String) -> String:
	if not name_dirty:
		name_text = ""
		name_dirty = true
	if name_text.length() < 16:
		name_text += ch
	queue_redraw()
	return "typed"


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
	out.append({"id": "name", "rect": Rect2(PANEL.position.x + 24, PANEL.position.y + 56, 240, 24)})
	var styles: Array = PrologueRules.doc().get("hair_styles", ["SHORT"])
	for i in styles.size():
		out.append({"id": "style_%s" % str(styles[i]), "rect": Rect2(PANEL.position.x + 292, PANEL.position.y + 56 + i * 24, 168, 22)})
	var hairs: Array = PrologueRules.doc().get("hair_colors", ["INK"])
	for i in hairs.size():
		out.append({"id": "hair_%s" % str(hairs[i]), "rect": Rect2(PANEL.position.x + 476, PANEL.position.y + 56 + i * 24, 188, 22)})
	var skins: Array = PrologueRules.doc().get("skin_tones", ["WARM"])
	for i in skins.size():
		out.append({"id": "skin_%s" % str(skins[i]), "rect": Rect2(PANEL.position.x + 292, PANEL.position.y + 196 + i * 24, 168, 22)})
	var tunics: Array = PrologueRules.doc().get("tunic_palettes", ["PARISH LINEN"])
	for i in tunics.size():
		out.append({"id": "tunic_%s" % str(tunics[i]).replace(" ", "_"), "rect": Rect2(PANEL.position.x + 476, PANEL.position.y + 196 + i * 24, 188, 22)})
	out.append({"id": "confirm", "rect": Rect2(PANEL.position.x + 292, PANEL.position.y + 340, 240, 28)})
	return out


func _draw() -> void:
	if not open:
		return
	draw_rect(Rect2(0, 0, 768, 432), Color(0.05, 0.04, 0.05, 0.55), true)
	PixelChrome.panel(self, PANEL, DataIndex.art["palette"], false)
	_label(PANEL.position.x + 24, PANEL.position.y + 16, "PARISH BOOK  AGE 6", _col("brass_hi"))
	_label(PANEL.position.x + 24, PANEL.position.y + 36, "NAME", _col("brass"))
	draw_rect(Rect2(PANEL.position.x + 24, PANEL.position.y + 56, 240, 24), Color(0.12, 0.11, 0.10, 1), true)
	draw_rect(Rect2(PANEL.position.x + 24, PANEL.position.y + 56, 240, 24), _col("brass_hi") if typing else _col("brass"), false)
	var shown := name_text if name_text != "" else "ENTER NAME..."
	_label(PANEL.position.x + 32, PANEL.position.y + 61, shown + ("_" if typing else ""), _col("brass_hi") if name_text != "" else _col("brass"))
	_draw_preview()
	_label(PANEL.position.x + 292, PANEL.position.y + 36, "HAIRCUT", _col("brass"))
	_draw_choices(PrologueRules.doc().get("hair_styles", []), hair_style, "style_", PANEL.position.x + 292, PANEL.position.y + 56, false, 168)
	_label(PANEL.position.x + 476, PANEL.position.y + 36, "HAIR COLOR", _col("brass"))
	_draw_choices(PrologueRules.doc().get("hair_colors", []), hair_color, "hair_", PANEL.position.x + 476, PANEL.position.y + 56, false, 188)
	_label(PANEL.position.x + 292, PANEL.position.y + 176, "SKIN", _col("brass"))
	_draw_choices(PrologueRules.doc().get("skin_tones", []), skin, "skin_", PANEL.position.x + 292, PANEL.position.y + 196, false, 168)
	_label(PANEL.position.x + 476, PANEL.position.y + 176, "TUNIC", _col("brass"))
	_draw_choices(PrologueRules.doc().get("tunic_palettes", []), tunic, "tunic_", PANEL.position.x + 476, PANEL.position.y + 196, true, 188)
	_button(Rect2(PANEL.position.x + 292, PANEL.position.y + 340, 240, 28), "WRITE THE NAME", hover_id == "confirm")
	_label(PANEL.position.x + 24, PANEL.position.y + 368, "TYPE A NAME. ENTER CONFIRMS.", _col("brass"))


func _draw_preview() -> void:
	var box := Rect2i(PANEL.position.x + 24, PANEL.position.y + 96, 240, 250)
	PixelChrome.panel(self, box, DataIndex.art["palette"], false)
	_label(box.position.x + 12, box.position.y + 10, "L3 PREVIEW", _col("brass"))
	var tex := PlayerLook.preview(preview_session())
	if tex != null:
		var scale := 2 if tex.get_width() >= 96 else 3
		var w := tex.get_width() * scale
		var h := tex.get_height() * scale
		var at := Vector2(box.position.x + int((box.size.x - w) / 2.0), box.position.y + 40)
		draw_texture_rect(tex, Rect2(at, Vector2(w, h)), false)
	_label(box.position.x + 12, box.position.y + box.size.y - 24, tunic, _col("brass_hi"))


func _draw_choices(values: Array, current: String, prefix: String, x: int, y: int, spaces: bool = false, width: int = 168) -> void:
	for i in values.size():
		var value := str(values[i])
		var id := prefix + (value.replace(" ", "_") if spaces else value)
		var hot := current == value or hover_id == id
		if hot:
			draw_rect(Rect2(x, y + i * 24, width, 22), Color(0.18, 0.16, 0.14, 1), true)
		_label(x + 8, y + 4 + i * 24, value, _col("brass_hi") if hot else _col("brass"))


func _button(rect: Rect2, label: String, hot: bool) -> void:
	PixelChrome.panel(self, Rect2i(int(rect.position.x), int(rect.position.y), int(rect.size.x), int(rect.size.y)), DataIndex.art["palette"], hot)
	_label(int(rect.position.x) + 12, int(rect.position.y) + 7, label, _col("brass_hi") if hot else _col("brass"))


func _key_char(key: Key) -> String:
	if key >= KEY_A and key <= KEY_Z:
		return char(key)
	return ""


func _fold_char(raw: String) -> String:
	var ch := raw.to_upper()
	var folded := {
		"Á": "A", "À": "A", "Â": "A", "Ä": "A",
		"É": "E", "È": "E", "Ê": "E", "Ë": "E",
		"Í": "I", "Ì": "I", "Î": "I", "Ï": "I",
		"Ó": "O", "Ò": "O", "Ô": "O", "Ö": "O",
		"Ú": "U", "Ù": "U", "Û": "U", "Ü": "U",
		"Ñ": "N", "Ç": "C",
	}
	if folded.has(ch):
		ch = str(folded[ch])
	if ch == " " or ch == "'" or ch == "-" or (ch >= "A" and ch <= "Z"):
		return ch
	return ""


func _label(x: int, y: int, text: String, color: Color) -> void:
	PixelFont.draw(self, Vector2i(x, y), text, color)


func _col(key: String) -> Color:
	return Color(str(DataIndex.art["palette"][key]))
