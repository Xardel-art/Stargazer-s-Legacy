class_name SpeechPanel
extends Control

## Brass dialogue for hubs. Copy is passed in from zone JSON and string tables.

signal chose(option_id: String, payload: Dictionary)

var open := false
var _title := ""
var _body := ""
var _options: Array = []
var _payload := {}
var _index := 0
var _rects: Array = []
var _pal: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2.ZERO
	size = Vector2(384, 216)
	_pal = DataIndex.art["palette"]
	set_process(true)


func _process(_delta: float) -> void:
	if open:
		queue_redraw()


func present(payload: Dictionary, options: Array) -> void:
	_payload = payload
	_title = str(payload.get("title", ""))
	_body = str(payload.get("body", ""))
	_options = options
	_index = 0
	open = true
	queue_redraw()


func set_body(text: String) -> void:
	_body = text
	queue_redraw()


func close_panel() -> void:
	open = false
	queue_redraw()


func handle_input(event: InputEvent) -> bool:
	if not open or not (event is InputEventKey) or not event.pressed or event.echo:
		return open
	var key := event as InputEventKey
	if key.keycode == KEY_UP or key.keycode == KEY_W:
		_index = posmod(_index - 1, maxi(1, _options.size()))
	elif key.keycode == KEY_DOWN or key.keycode == KEY_S:
		_index = posmod(_index + 1, maxi(1, _options.size()))
	elif key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER or key.keycode == KEY_E or key.keycode == KEY_SPACE:
		_accept()
	return true


func set_pointer(point: Vector2) -> void:
	if not open:
		return
	for i in _rects.size():
		var rect: Rect2i = _rects[i]
		if rect.has_point(Vector2i(point)):
			_index = i


func on_pointer_down(point: Vector2) -> void:
	if not open:
		return
	set_pointer(point)
	for i in _rects.size():
		var rect: Rect2i = _rects[i]
		if rect.has_point(Vector2i(point)):
			_index = i
			_accept()
			return


func _accept() -> void:
	if _options.is_empty():
		close_panel()
		return
	var row: Dictionary = _options[_index]
	chose.emit(str(row["id"]), _payload)


func _draw() -> void:
	if not open:
		return
	var lines := PixelFont.wrap(_body, 200)
	var height := 28 + lines.size() * 9 + _options.size() * 14 + 10
	var rect := Rect2i(80, 52, 224, mini(150, height))
	PixelChrome.panel(self, rect, _pal, true)
	PixelFont.draw(self, rect.position + Vector2i(8, 6), _title, Color(str(_pal["brass_hi"])))
	var y := rect.position.y + 18
	for line in lines:
		if y > rect.position.y + rect.size.y - 16 - _options.size() * 14:
			break
		PixelFont.draw(self, Vector2i(rect.position.x + 8, y), line, Color(str(_pal["brass"])))
		y += 9
	_rects.clear()
	var option_y := rect.position.y + rect.size.y - 8 - _options.size() * 14
	for i in _options.size():
		var row: Dictionary = _options[i]
		var box := Rect2i(rect.position.x + 8, option_y, rect.size.x - 16, 12)
		_rects.append(box)
		var lit := i == _index
		PixelChrome.panel(self, box, _pal, lit)
		PixelFont.draw(self, box.position + Vector2i(4, 2), str(row["label"]), Color(str(_pal["brass_hi"] if lit else _pal["brass"])))
		option_y += 14
