class_name M4Chrome
extends Control

## Creation, inventory, travel, shop, and the Breakthrough ritual.

var mode := ""
var tab := 0
var ritual_note := ""
var odds_line := ""
var lines: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2.ZERO
	size = Vector2(384, 216)
	set_process(true)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if mode == "creation":
		_creation()
	elif mode == "inventory":
		_inventory(false)
	elif mode == "combat_bag":
		_inventory(true)
	elif mode == "ritual":
		_ritual()
	elif mode == "notes":
		_notes()
	elif mode == "travel" or mode == "shop" or mode == "talk":
		_list_panel(mode.to_upper())


func _creation() -> void:
	_panel(Rect2i(16, 16, 352, 184))
	_text(24, 24, str(DataIndex.lore["title"]), _col("brass_hi"))
	var y := 40
	var index := 1
	for preset in CreationCatalog.presets():
		_text(24, y, "%d %s" % [index, str(preset["display_name"])], _col("brass"))
		y += 12
		index += 1
	_text(24, y + 4, "5 %s" % _ui("customize"), _col("stream"))
	var species: Array = CreationCatalog.customize()["species"]
	_text(24, y + 16, " ".join(species).to_upper(), _col("brass"))
	var extra_y := y + 32
	for line in lines:
		_text(24, extra_y, str(line), _col("brass_hi"))
		extra_y += 12


func _inventory(combat: bool) -> void:
	var chrome: Dictionary = WorldRules.inventory_chrome("combat" if combat else "exploration", Balance.data)
	var rect := Rect2i(204, 30, int(chrome["w"]), int(chrome["h"])) if combat else Rect2i(int(chrome["x"]), int(chrome["y"]), int(chrome["w"]), int(chrome["h"]))
	_panel(rect)
	var labels: Array = [_ui("tab_satchel"), _ui("tab_arms"), _ui("tab_path")]
	var x := rect.position.x + 8
	for i in labels.size():
		var color := _col("brass_hi") if i == tab else _col("brass")
		_text(x, rect.position.y + 6, str(labels[i]), color)
		x += PixelFont.width(str(labels[i])) + 8
	if combat:
		_text(rect.position.x + 8, rect.position.y + 20, _ui("combat_badge"), _col("strain"))
	var text_y := rect.position.y + (32 if combat else 22)
	if not combat and tab == 0:
		_grid(rect.position.x + 8, rect.position.y + 22)
		text_y = rect.position.y + 96
	for line in lines:
		_text(rect.position.x + 8, text_y, str(line), _col("brass"))
		text_y += 10


func _grid(x: int, y: int) -> void:
	var grid: Dictionary = Balance.data["hud"]["satchel_grid"]
	var pitch := int(grid["pitch"])
	var cell := int(grid["cell"])
	for row in int(grid["rows"]):
		for col in int(grid["cols"]):
			draw_rect(Rect2(x + col * pitch, y + row * pitch, cell, cell), _col("slate_mid"), false)


func _ritual() -> void:
	_panel(Rect2i(48, 36, 288, 140))
	_text(56, 44, "RITUAL", _col("brass_hi"))
	_text(56, 60, odds_line, _col("brass"))
	_text(56, 76, "HOLD", _col("stream"))
	_text(56, 92, ritual_note, _col("brass"))
	if bool(GameSettings.data["gameplay"].get("reduce_flash", false)):
		_text(56, 112, "FLASH LOW", _col("brass"))


func _notes() -> void:
	_panel(Rect2i(24, 20, 336, 176))
	_text(32, 28, _ui("tab_notes"), _col("brass_hi"))
	var y := 44
	if lines.is_empty():
		_text(32, y, "NONE YET", _col("brass"))
	for entry in lines:
		_text(32, y, str(entry), _col("brass"))
		y += 12


func _list_panel(title: String) -> void:
	_panel(Rect2i(48, 36, 288, 150))
	_text(56, 44, title, _col("brass_hi"))
	var y := 60
	for i in lines.size():
		var color := _col("brass_hi") if i == tab else _col("brass")
		_text(56, y, str(lines[i]), color)
		y += 12


func _panel(rect: Rect2i) -> void:
	PixelChrome.panel(self, rect, DataIndex.art["palette"], false)


func _text(x: int, y: int, text: String, color: Color) -> void:
	PixelFont.draw(self, Vector2i(x, y), text, color)


func _col(key: String) -> Color:
	return Color(str(DataIndex.art["palette"][key]))


func _ui(id: String) -> String:
	for row in DataIndex.lore.get("uiLines", []):
		if str(row["id"]) == id:
			return str(row["text"])
	return id
