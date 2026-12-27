class_name M4Chrome
extends Control

## Pop-up chrome. Hit targets are the same rectangles that are drawn.

var mode := ""
var tab := 0
var ritual_note := ""
var odds_line := ""
var lines: Array = []
var custom := false
var hover_id := ""
var hover_point := Vector2(-1, -1)
var result_shown := false
var cursor := 0
var sheet: Array = []
var kingdom_id := "aquarius"
var kingdom_note := ""
const HINT := "CLICK OR ENTER. ESC CLOSE"
const SHEET_PITCH := 18


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2.ZERO
	size = Vector2(768, 432)
	set_process(true)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if mode == "":
		return
	var panel := _panel_rect()
	_panel(panel)
	for row in targets():
		_paint_target(row)
	_status_tooltip()
	if panel.size.x > 0:
		if mode == "inventory" or mode == "combat_bag":
			PixelChrome.divider(self, panel.position.x + 12, panel.position.y + 34, panel.size.x - 24, DataIndex.art["palette"])
		_text(panel.position.x + 16, panel.position.y + panel.size.y - 24, HINT, _col("brass"))


func targets() -> Array:
	var out: Array = []
	var panel := _panel_rect()
	if panel.size.x <= 0:
		return out
	if _dismissible():
		out.append({"id": "close", "rect": Rect2(panel.position.x + panel.size.x - 44, panel.position.y + 8, 32, 24), "label": "[X]"})
	if mode == "creation":
		_creation_targets(out)
	elif mode == "inventory" or mode == "combat_bag":
		_inventory_targets(out, mode == "combat_bag")
	elif mode == "ritual":
		_ritual_targets(out, panel)
	elif mode == "notes":
		_note_targets(out, panel)
	elif mode == "travel" or mode == "shop" or mode == "talk" or mode == "choice":
		_list_targets(out, panel)
	return out


func hit_id(point: Vector2) -> String:
	var found := ""
	for row in targets():
		var rect: Rect2 = row["rect"]
		if rect.has_point(point):
			found = str(row["id"])
	return found


func target_center(id: String) -> Vector2:
	for row in targets():
		if str(row["id"]) == id:
			var rect: Rect2 = row["rect"]
			return rect.position + rect.size * 0.5
	return Vector2(-1, -1)


func _dismissible() -> bool:
	if mode == "creation":
		return false
	if mode == "ritual" and not result_shown:
		return false
	return mode != ""


func _panel_rect() -> Rect2i:
	if mode == "creation":
		return Rect2i(32, 16, 704, 400)
	if mode == "inventory" or (mode == "combat_bag" and tab == StatusSheet.TAB):
		var hud: Dictionary = Balance.data["hud"]["inventory_panel"]
		return Rect2i(int(hud["x"]), int(hud["y"]), int(hud["w"]), int(hud["h"]))
	if mode == "combat_bag":
		return Rect2i(96, 56, 576, 320)
	if mode == "notes":
		return Rect2i(48, 40, 672, 352)
	if mode == "ritual":
		return Rect2i(96, 56, 576, 312)
	if mode == "travel" or mode == "shop" or mode == "talk" or mode == "choice":
		return Rect2i(96, 56, 576, 320)
	return Rect2i()


func _creation_targets(out: Array) -> void:
	out.append({"id": "kingdom_title", "rect": Rect2(48, 36, 300, 20), "label": "STARTING KINGDOM", "hot": false})
	var kingdoms: Array = AquariusRules.kingdoms()
	for i in kingdoms.size():
		var row: Dictionary = kingdoms[i]
		var playable := bool(row.get("playable", false))
		var label := str(row.get("name", "")).to_upper()
		if playable:
			label += " %s" % str(row.get("village", "")).to_upper()
		else:
			label += " SOON"
		out.append({
			"id": "kingdom_%s" % str(row.get("id", "")),
			"rect": Rect2(48, 56 + i * 22, 300, 20),
			"label": label,
			"hot": str(row.get("id", "")) == kingdom_id,
		})
	if kingdom_note != "":
		out.append({"id": "kingdom_note", "rect": Rect2(360, 320, 340, 18), "label": kingdom_note, "hot": false})
	var y := 56
	var presets: Array = CreationCatalog.presets()
	for i in presets.size():
		out.append({"id": "preset_%d" % i, "rect": Rect2(360, y, 340, 24), "label": "%d %s" % [i + 1, str(presets[i]["display_name"])], "hot": i == tab and not custom})
		y += 24
	out.append({"id": "customize", "rect": Rect2(360, y + 8, 300, 24), "label": "5 %s" % _ui("customize"), "hot": custom})
	out.append({"id": "begin_prologue", "rect": Rect2(360, y + 40, 340, 24), "label": "BEGIN AT SAINT-CAELUM  AGE 6", "hot": true})
	out.append({"id": "skip_situla", "rect": Rect2(360, y + 68, 340, 24), "label": "SKIP TO SITULA  POST-PROLOGUE", "hot": false})
	if not custom:
		return
	var species_name := ""
	if lines.size() > 0:
		species_name = str(lines[0])
	out.append({"id": "species", "rect": Rect2(360, y + 40, 300, 24), "label": species_name, "hot": hover_id == "species"})
	var stat_y := y + 72
	for i in range(1, mini(lines.size(), 6)):
		out.append({"id": "stat_%d" % (i - 1), "rect": Rect2(360, stat_y, 180, 24), "label": str(lines[i]), "hot": (i - 1) == cursor})
		out.append({"id": "minus_%d" % (i - 1), "rect": Rect2(548, stat_y, 32, 24), "label": "-", "hot": false})
		out.append({"id": "plus_%d" % (i - 1), "rect": Rect2(584, stat_y, 32, 24), "label": "+", "hot": false})
		stat_y += 24
	out.append({"id": "confirm", "rect": Rect2(360, stat_y + 4, 180, 24), "label": "[CONFIRM]", "hot": false})
	out.append({"id": "begin_prologue", "rect": Rect2(360, stat_y + 32, 340, 24), "label": "BEGIN AT SAINT-CAELUM  AGE 6", "hot": true})
	out.append({"id": "skip_situla", "rect": Rect2(360, stat_y + 56, 340, 24), "label": "SKIP TO SITULA  POST-PROLOGUE", "hot": false})


func _inventory_targets(out: Array, combat: bool) -> void:
	var panel := _panel_rect()
	var labels: Array = [_ui("tab_satchel"), _ui("tab_arms"), _ui("tab_path"), _ui("tab_status")]
	if not combat:
		labels.append(_ui("tab_skills"))
		labels.append(_ui("tab_herbs"))
	var x := panel.position.x + 16
	for i in labels.size():
		var width := PixelFont.width(str(labels[i])) + 12
		out.append({"id": "tab_%d" % i, "rect": Rect2(x, panel.position.y + 8, width, 24), "label": str(labels[i]), "hot": i == tab})
		x += width + 12
	if tab == StatusSheet.TAB:
		_sheet_targets(out, panel)
		return
	if tab == ImmersionSheet.TAB and not combat:
		_skill_targets(out, panel)
		return
	if combat:
		out.append({"id": "badge", "rect": Rect2(panel.position.x + 16, panel.position.y + 36, 320, 24), "label": _ui("combat_badge"), "hot": false})
	var text_y := panel.position.y + 64
	for i in lines.size():
		out.append({"id": "item_%d" % i, "rect": Rect2(panel.position.x + 16, text_y, panel.size.x - 40, 20), "label": str(lines[i]), "hot": i == cursor})
		text_y += 20


func _skill_targets(out: Array, panel: Rect2i) -> void:
	var top := panel.position.y + 36
	for entry in sheet:
		var field: Dictionary = entry
		var x := panel.position.x + 12 + int(field.get("col", 0)) * ImmersionSheet.COL_W
		var y := top + int(field.get("row", 0)) * ImmersionSheet.ROW_H
		out.append({
			"id": str(field.get("id", "")),
			"rect": Rect2(x, y, ImmersionSheet.COL_W - 6, ImmersionSheet.ROW_H),
			"label": str(field.get("label", "")),
			"hot": hover_id == str(field.get("id", "")),
		})


func _sheet_targets(out: Array, panel: Rect2i) -> void:
	var col_x := [panel.position.x + 16, panel.position.x + 336]
	var top := panel.position.y + 36
	for entry in sheet:
		var field: Dictionary = entry
		var label := str(field.get("label", ""))
		var dx := int(field.get("dx", 0))
		var x := int(col_x[int(field.get("col", 0))]) + dx
		var y := top + int(field.get("row", 0)) * SHEET_PITCH
		out.append({
			"id": str(field.get("id", "")),
			"rect": Rect2(x, y, 280, SHEET_PITCH),
			"label": label,
			"hot": bool(field.get("hot", false)) or hover_id == str(field.get("id", "")),
		})


func _ritual_targets(out: Array, panel: Rect2i) -> void:
	out.append({"id": "title", "rect": Rect2(panel.position.x + 16, panel.position.y + 32, 240, 24), "label": "RITUAL", "hot": false})
	out.append({"id": "odds", "rect": Rect2(panel.position.x + 16, panel.position.y + 64, 400, 24), "label": odds_line, "hot": false})
	if result_shown:
		out.append({"id": "dismiss", "rect": Rect2(panel.position.x + 16, panel.position.y + 104, panel.size.x - 32, 80), "label": ritual_note, "hot": true})
		return
	out.append({"id": "hold", "rect": Rect2(panel.position.x + 16, panel.position.y + 104, 300, 28), "label": "[HOLD TO CONFIRM]", "hot": hover_id == "hold"})
	out.append({"id": "force", "rect": Rect2(panel.position.x + 328, panel.position.y + 104, 140, 28), "label": "[FORCE]", "hot": false})
	out.append({"id": "note", "rect": Rect2(panel.position.x + 16, panel.position.y + 144, 400, 24), "label": ritual_note, "hot": false})


func _note_targets(out: Array, panel: Rect2i) -> void:
	out.append({"id": "title", "rect": Rect2(panel.position.x + 16, panel.position.y + 16, 280, 24), "label": _ui("tab_notes"), "hot": false})
	var y := panel.position.y + 56
	if lines.is_empty():
		out.append({"id": "empty", "rect": Rect2(panel.position.x + 16, y, 240, 24), "label": "NONE YET", "hot": false})
		return
	for i in lines.size():
		out.append({"id": "note_%d" % i, "rect": Rect2(panel.position.x + 16, y, panel.size.x - 40, 24), "label": str(lines[i]), "hot": false})
		y += 24


func _list_targets(out: Array, panel: Rect2i) -> void:
	out.append({"id": "title", "rect": Rect2(panel.position.x + 16, panel.position.y + 16, 320, 24), "label": mode.to_upper(), "hot": false})
	var y := panel.position.y + 56
	for i in lines.size():
		out.append({"id": "row_%d" % i, "rect": Rect2(panel.position.x + 16, y, panel.size.x - 40, 24), "label": str(lines[i]), "hot": i == tab})
		y += 24


func _paint_target(row: Dictionary) -> void:
	var id := str(row["id"])
	if id == "close" or id.begins_with("tab_") or id.begins_with("minus_") or id.begins_with("plus_"):
		var rect: Rect2 = row["rect"]
		var hot: bool = bool(row.get("hot", false)) or hover_id == id
		PixelChrome.panel(self, Rect2i(int(rect.position.x), int(rect.position.y), int(rect.size.x), int(rect.size.y)), DataIndex.art["palette"], hot)
		_text(int(rect.position.x) + 4, int(rect.position.y) + 4, str(row["label"]), _col("brass_hi") if hot else _col("brass"))
		return
	if id == "title" or id == "odds" or id == "note" or id == "badge" or id == "empty" or id == "kingdom_title" or id == "kingdom_note":
		var quiet: Rect2 = row["rect"]
		_text(int(quiet.position.x), int(quiet.position.y), str(row["label"]), _col("brass_hi"))
		return
	var rect: Rect2 = row["rect"]
	var active: bool = bool(row.get("hot", false)) or hover_id == id
	if active:
		draw_rect(rect, _col("slate_mid"), true)
	var marked := id.begins_with("preset_") or id.begins_with("row_") or id.begins_with("item_") or id.begins_with("stat_") or id.begins_with("kingdom_") or id == "customize" or id == "species"
	var prefix := ("> " if active else "  ") if marked else ""
	_text(int(rect.position.x) + 2, int(rect.position.y) + 4, prefix + str(row["label"]), _col("brass_hi") if active else _col("brass"))


func _status_tooltip() -> void:
	if mode != "inventory" and mode != "combat_bag":
		return
	var tip := {}
	if tab == StatusSheet.TAB:
		tip = StatusSheet.tooltip(Game.session, hover_id)
	elif tab == ImmersionSheet.TAB:
		tip = ImmersionSheet.tooltip(Game.session, hover_id)
	else:
		return
	if tip.is_empty() or hover_point.x < 0.0:
		return
	var lines: PackedStringArray = [str(tip.get("title", ""))]
	for chunk in str(tip.get("body", "")).split("\n"):
		for wrapped in PixelFont.wrap(chunk, 280):
			lines.append(wrapped)
	if str(tip.get("detail", "")) != "":
		lines.append(str(tip.get("detail", "")))
	var width := 0
	for line in lines:
		width = maxi(width, PixelFont.width(line, 1))
	width += 12
	var height := 8 + lines.size() * 10
	var x := int(hover_point.x) + 14
	var y := int(hover_point.y) + 16
	if tab == ImmersionSheet.TAB:
		var panel := _panel_rect()
		x = panel.position.x + panel.size.x - width - 12
		y = panel.position.y + panel.size.y - height - 28
	if x + width > 764:
		x = 764 - width
	if y + height > 428:
		y = 428 - height
	x = maxi(4, x)
	y = maxi(4, y)
	draw_rect(Rect2(x, y, width, height), Color(0.08, 0.07, 0.09, 0.94), true)
	draw_rect(Rect2(x, y, width, height), Color(0.72, 0.58, 0.28, 1), false)
	var text_y := y + 4
	for i in lines.size():
		PixelFont.draw(self, Vector2i(x + 6, text_y), lines[i], Color(0.9, 0.84, 0.68, 1) if i > 0 else Color(0.86, 0.72, 0.38, 1), 1)
		text_y += 10


func _panel(rect: Rect2i) -> void:
	if rect.size.x <= 0:
		return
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
