class_name InventoryPanel
extends Control

## I-key pack. Same chamfered slate and brass as the pause shell, native 384x216.

var open := false
var index := 0
var _pal: Dictionary = {}
var _pointer := Vector2(-1, -1)
var _rows: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2.ZERO
	size = Vector2(384, 216)
	_pal = DataIndex.art["palette"]
	set_process(true)


func _process(_delta: float) -> void:
	if open:
		queue_redraw()


func toggle() -> void:
	var step: Dictionary = Inventory.on_key(open, "toggle")
	open = bool(step["open"])
	Game.inventory_open = open
	index = 0
	queue_redraw()


func force_close() -> void:
	open = false
	Game.inventory_open = false
	queue_redraw()


func handle_input(event: InputEvent) -> bool:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return false
	var key := event as InputEventKey
	if key.keycode == KEY_ESCAPE or event.is_action_pressed("ui_cancel"):
		var step: Dictionary = Inventory.on_key(open, "cancel")
		if str(step["op"]) == "close":
			force_close()
			return true
		return false
	if event.is_action_pressed("inventory"):
		toggle()
		return true
	if not open:
		return false
	if event.is_action_pressed("ui_up") or event.is_action_pressed("move_north"):
		index = maxi(0, index - 1)
		return true
	if event.is_action_pressed("ui_down") or event.is_action_pressed("move_south"):
		index = mini(maxi(0, _rows.size() - 1), index + 1)
		return true
	if event.is_action_pressed("ui_accept") or key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER:
		_use()
		return true
	if key.keycode == KEY_R:
		_ready_slot()
		return true
	return true


func set_pointer(point: Vector2) -> void:
	_pointer = point


func on_pointer_down(point: Vector2) -> void:
	if not open:
		return
	var hit := _hit(point)
	if hit < 0:
		return
	index = hit
	if point.x >= 250:
		_ready_slot()
	else:
		_use()


func _use() -> void:
	if index < 0 or index >= _rows.size():
		return
	Game.use_item(str(_rows[index]))


func _ready_slot() -> void:
	if index < 0 or index >= _rows.size():
		return
	Game.bind_quick(str(_rows[index]))
	Game.show_banner(str(DataIndex.ui["world"]["readied"]))


func _hit(point: Vector2) -> int:
	var y := 58
	for i in _rows.size():
		var rect := Rect2(56, y, 180, 12)
		if rect.has_point(point):
			return i
		y += 13
	return -1


func _draw() -> void:
	if not open or _pal.is_empty():
		return
	draw_rect(Rect2(0, 0, 384, 216), Color(0.02, 0.015, 0.03, 0.55), true)
	var panel := Rect2i(40, 36, 304, 168)
	PixelChrome.panel(self, panel, _pal, false)
	var words: Dictionary = DataIndex.ui["world"]
	PixelFont.draw(self, Vector2i(52, 44), str(words["inventory"]), _c("brass_hi"))
	PixelFont.draw(self, Vector2i(220, 44), "%s %d" % [str(words["gold_word"]), Game.gold], _c("gold"))
	_rows = []
	for entry in Game.inventory:
		var row: Dictionary = entry
		if int(row["qty"]) > 0:
			_rows.append(str(row["id"]))
	var y := 58
	if _rows.is_empty():
		PixelFont.draw(self, Vector2i(56, y), str(words["empty"]), _c("brass"))
	for i in _rows.size():
		var item_id := str(_rows[i])
		var item: Dictionary = DataIndex.item(item_id)
		var name := str(item.get("label", item.get("display_name", item_id)))
		var qty := Inventory.qty(Game.inventory, item_id)
		var color := _c("brass_hi") if i == index else _c("brass")
		if i == index:
			draw_rect(Rect2(52, y - 1, 176, 11), _c("slate_mid"), true)
		PixelFont.draw(self, Vector2i(56, y), "%s x%d" % [name, qty], color)
		y += 13
		if y > 150:
			break
	var body := str(words["inv_hint"])
	if index >= 0 and index < _rows.size():
		body = _blurb(str(_rows[index]))
	var line_y := 64
	for line in PixelFont.wrap(body, 150):
		PixelFont.draw(self, Vector2i(236, line_y), line, _c("brass"))
		line_y += 10
		if line_y > 120:
			break
	PixelFont.draw(self, Vector2i(236, 132), str(words["use"]), _c("brass_hi"))
	PixelFont.draw(self, Vector2i(236, 146), str(words["ready_slot"]), _c("brass_hi"))
	PixelFont.draw(self, Vector2i(52, 184), str(words["inv_hint"]), _c("brass"))


func _blurb(item_id: String) -> String:
	var item: Dictionary = DataIndex.item(item_id)
	var words: Dictionary = DataIndex.ui["world"]
	for effect in item.get("effects", []):
		var row: Dictionary = effect
		var kind := str(row.get("type", ""))
		if kind == "heal":
			return str(words["blurb_heal"]) % int(row.get("amount", 0))
		if kind == "cluster_resistance":
			return str(words["blurb_tonic"])
		if kind == "learn_method":
			return str(words["blurb_manual"])
	return str(item.get("display_name", item_id))


func _c(key: String) -> Color:
	return Color(str(_pal[key]))
