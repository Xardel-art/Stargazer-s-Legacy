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
var inv_filter := "all"
var hover_item := ""
var quest_selected := ""
var choice_context := ""
const HINT := "CLICK OR ENTER. ESC CLOSE"
const SHEET_PITCH := 18


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	position = Vector2.ZERO
	size = Vector2(768, 432)
	set_process(true)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if mode == "" or mode == "talk":
		return
	var panel := _panel_rect()
	_panel(panel)
	for row in targets():
		_paint_target(row)
	_paint_slot_icons()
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
	elif mode == "travel" or mode == "shop" or mode == "talk" or mode == "choice" or mode == "loot" or mode == "story_choice":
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
	if mode == "inventory" or mode == "combat_bag":
		var hud: Dictionary = Balance.data["hud"]["inventory_panel"]
		return Rect2i(int(hud["x"]), int(hud["y"]), int(hud["w"]), int(hud["h"]))
	if mode == "combat_bag":
		return Rect2i(96, 56, 576, 320)
	if mode == "notes":
		return Rect2i(48, 40, 672, 352)
	if mode == "ritual":
		return Rect2i(96, 56, 576, 312)
	if mode == "story_choice":
		return Rect2i(132, 196, 504, 196)
	if mode == "travel" or mode == "shop" or mode == "talk" or mode == "choice" or mode == "loot":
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
	var labels: Array = GameWindow.LABELS.duplicate()
	if combat:
		labels = ["INV", "STATUS"]
	var x := panel.position.x + 16
	for i in labels.size():
		var tab_index := i
		if combat:
			tab_index = GameWindow.TAB_INVENTORY if i == 0 else GameWindow.TAB_STATUS
		var width := PixelFont.width(str(labels[i])) + 10
		out.append({"id": "tab_%d" % tab_index, "rect": Rect2(x, panel.position.y + 8, width, 24), "label": str(labels[i]), "hot": tab_index == tab})
		x += width + 8
	if tab == GameWindow.TAB_STATUS:
		_sheet_targets(out, panel)
		return
	if tab == GameWindow.TAB_SKILLS and not combat:
		_skill_targets(out, panel)
		return
	if tab == GameWindow.TAB_QUESTS and not combat:
		_quest_targets(out, panel)
		return
	if tab == GameWindow.TAB_ABILITIES and not combat:
		_ability_targets(out, panel)
		return
	if tab == GameWindow.TAB_TEAM and not combat:
		_team_targets(out, panel)
		return
	_bag_grid_targets(out, panel, combat)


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
	var title := "WHAT DO YOU DO" if mode == "story_choice" else ("CONTAINER" if mode == "loot" else mode.to_upper())
	out.append({"id": "title", "rect": Rect2(panel.position.x + 16, panel.position.y + 12, panel.size.x - 56, 20), "label": title, "hot": false})
	var y := panel.position.y + 40
	if mode == "story_choice" and choice_context != "":
		var context_wrap := PixelFont.wrap(choice_context.to_upper(), panel.size.x - 40)
		for i in mini(2, context_wrap.size()):
			out.append({"id": "choice_context" if i == 0 else "choice_context_%d" % i, "rect": Rect2(panel.position.x + 16, y, panel.size.x - 40, 16), "label": context_wrap[i], "hot": false})
			y += 16
		y += 6
	for i in lines.size():
		out.append({"id": "row_%d" % i, "rect": Rect2(panel.position.x + 16, y, panel.size.x - 40, 24), "label": str(lines[i]), "hot": i == tab})
		y += 24


func _paint_target(row: Dictionary) -> void:
	var id := str(row["id"])
	if id == "close" or id.begins_with("tab_") or id.begins_with("filter_") or id.begins_with("minus_") or id.begins_with("plus_"):
		var rect: Rect2 = row["rect"]
		var hot: bool = bool(row.get("hot", false)) or hover_id == id
		PixelChrome.panel(self, Rect2i(int(rect.position.x), int(rect.position.y), int(rect.size.x), int(rect.size.y)), DataIndex.art["palette"], hot)
		_text(int(rect.position.x) + 4, int(rect.position.y) + 4, str(row["label"]), _col("brass_hi") if hot else _col("brass"))
		return
	if id == "title" or id == "odds" or id == "note" or id == "badge" or id == "empty" or id == "kingdom_title" or id == "kingdom_note" or id == "quest_header" or id.begins_with("quest_obj") or id == "quest_where" or id == "item_name" or id.begins_with("item_desc") or id.begins_with("choice_context") or id == "abil_empty":
		var quiet: Rect2 = row["rect"]
		_text(int(quiet.position.x), int(quiet.position.y), str(row["label"]), _col("brass_hi"))
		return
	var rect: Rect2 = row["rect"]
	var active: bool = bool(row.get("hot", false)) or hover_id == id
	if active:
		draw_rect(rect, _col("slate_mid"), true)
	if id.begins_with("slot_"):
		PixelChrome.panel(self, Rect2i(int(rect.position.x), int(rect.position.y), int(rect.size.x), int(rect.size.y)), DataIndex.art["palette"], active)
		if str(row.get("label", "")) != "":
			_text(int(rect.position.x) + 16, int(rect.position.y) + 20, str(row.get("label", "")), _col("brass_hi"))
		return
	var rarity := str(row.get("rarity", ""))
	if rarity != "":
		_text(int(rect.position.x) + 2, int(rect.position.y) + 4, str(row["label"]), GameWindow.rarity_color(rarity))
		return
	var marked := id.begins_with("preset_") or id.begins_with("row_") or id.begins_with("item_") or id.begins_with("stat_") or id.begins_with("kingdom_") or id.begins_with("quest_") or id.begins_with("team_") or id == "customize" or id == "species"
	var prefix := ("> " if active else "  ") if marked else ""
	_text(int(rect.position.x) + 2, int(rect.position.y) + 4, prefix + str(row["label"]), _col("brass_hi") if active else _col("brass"))


func _bag_grid_targets(out: Array, panel: Rect2i, combat: bool) -> void:
	var fx := panel.position.x + 16
	for i in GameWindow.FILTER_IDS.size():
		var label := str(GameWindow.FILTER_LABELS[i])
		var width := PixelFont.width(label) + 10
		out.append({
			"id": "filter_%s" % GameWindow.FILTER_IDS[i],
			"rect": Rect2(fx, panel.position.y + 38, width, 18),
			"label": label,
			"hot": str(GameWindow.FILTER_IDS[i]) == inv_filter,
		})
		fx += width + 6
	if combat:
		out.append({"id": "badge", "rect": Rect2(panel.position.x + 16, panel.position.y + 58, 320, 18), "label": _ui("combat_badge"), "hot": false})
	var grid: Dictionary = Balance.data["hud"]["satchel_grid"]
	var cols := int(grid.get("cols", 8))
	var rows := int(grid.get("rows", 4))
	var pitch := int(grid.get("pitch", 40))
	var cell := int(grid.get("cell", 32))
	var origin_x := panel.position.x + 16
	var origin_y := panel.position.y + 64
	var items: Array = InventoryRules.rows_for(Game.session, inv_filter) if not Game.session.is_empty() else []
	for i in cols * rows:
		var col := i % cols
		var row := int(i / cols)
		var rect := Rect2(origin_x + col * pitch, origin_y + row * pitch, cell, cell)
		var item_id := ""
		var qty := 0
		if i < items.size():
			item_id = str(items[i].get("item_id", ""))
			qty = int(items[i].get("qty", 0))
		out.append({
			"id": "slot_%d" % i,
			"rect": rect,
			"label": "" if qty <= 1 else str(qty),
			"item_id": item_id,
			"qty": qty,
			"hot": i == cursor,
		})
	if cursor >= 0 and cursor < items.size():
		var chosen := str(items[cursor].get("item_id", ""))
		out.append({
			"id": "item_name",
			"rect": Rect2(panel.position.x + 360, panel.position.y + 64, 250, 20),
			"label": InventoryRules.display_name(chosen),
			"hot": false,
		})
		var desc := InventoryRules.description(chosen)
		var wrapped := PixelFont.wrap(desc.to_upper(), 250)
		var desc_y := panel.position.y + 88
		for i in mini(5, wrapped.size()):
			out.append({
				"id": "item_desc" if i == 0 else "item_desc_%d" % i,
				"rect": Rect2(panel.position.x + 360, desc_y, 250, 16),
				"label": wrapped[i],
				"hot": false,
			})
			desc_y += 16


func _quest_targets(out: Array, panel: Rect2i) -> void:
	var snap: Dictionary = QuestRules.snapshot(Game.session, str(Game.session.get("location", {}).get("zone_id", Game.zone_id))) if not Game.session.is_empty() else {}
	var y := panel.position.y + 40
	var header := str(snap.get("header", "QUEST LOG"))
	if header.length() > 42:
		header = header.substr(0, 42)
	out.append({"id": "quest_header", "rect": Rect2(panel.position.x + 16, y, 600, 18), "label": header, "hot": false})
	y += 22
	var active: Array = snap.get("active", [])
	for i in mini(6, active.size()):
		var quest: Dictionary = active[i]
		var qname := str(quest.get("name", "")).to_upper()
		var name_wrap := PixelFont.wrap(qname, 210)
		qname = name_wrap[0] if name_wrap.size() > 0 else qname
		out.append({
			"id": "quest_%s" % str(quest.get("id", "")),
			"rect": Rect2(panel.position.x + 16, y, 220, 20),
			"label": qname,
			"hot": quest_selected == str(quest.get("id", "")) or hover_id == "quest_%s" % str(quest.get("id", "")),
		})
		y += 22
	var selected := _selected_quest(snap)
	if not selected.is_empty():
		var objective := str(selected.get("objective", ""))
		var obj_wrap := PixelFont.wrap(objective.to_upper(), 340)
		var obj_y := panel.position.y + 64
		for i in mini(3, obj_wrap.size()):
			out.append({"id": "quest_obj" if i == 0 else "quest_obj_%d" % i, "rect": Rect2(panel.position.x + 250, obj_y, 360, 16), "label": obj_wrap[i], "hot": false})
			obj_y += 16
		out.append({"id": "quest_where", "rect": Rect2(panel.position.x + 250, panel.position.y + 116, 360, 20), "label": str(selected.get("where", "")).to_upper(), "hot": false})


func _ability_targets(out: Array, panel: Rect2i) -> void:
	var rows: Array = GameWindow.ability_rows(Game.session)
	var y := panel.position.y + 40
	if rows.is_empty():
		out.append({"id": "abil_empty", "rect": Rect2(panel.position.x + 16, y, 280, 20), "label": "NO ARTS LEARNED YET", "hot": false})
		return
	for i in mini(10, rows.size()):
		var row: Dictionary = rows[i]
		out.append({
			"id": str(row.get("id", "abil_%d" % i)),
			"rect": Rect2(panel.position.x + 16, y, panel.size.x - 40, 20),
			"label": str(row.get("label", "")),
			"rarity": str(row.get("rarity", "common")),
			"hot": i == cursor,
		})
		y += 22


func _team_targets(out: Array, panel: Rect2i) -> void:
	var rows: Array = GameWindow.team_rows(Game.session)
	var y := panel.position.y + 48
	for row in rows:
		out.append({
			"id": str(row.get("id", "")),
			"rect": Rect2(panel.position.x + 16, y, panel.size.x - 40, 28),
			"label": str(row.get("label", "")),
			"hot": hover_id == str(row.get("id", "")),
		})
		y += 36


func _selected_quest(snap: Dictionary) -> Dictionary:
	var pool: Array = []
	for quest in snap.get("active", []):
		pool.append(quest)
	for quest in snap.get("completed", []):
		pool.append(quest)
	if quest_selected == "" and not pool.is_empty():
		quest_selected = str(pool[0].get("id", ""))
	for quest in pool:
		if str(quest.get("id", "")) == quest_selected:
			return quest
	if not pool.is_empty():
		return pool[0]
	return {}


func _status_tooltip() -> void:
	if mode != "inventory" and mode != "combat_bag":
		return
	var tip := {}
	if tab == GameWindow.TAB_STATUS:
		tip = StatusSheet.tooltip(Game.session, hover_id)
	elif tab == GameWindow.TAB_SKILLS:
		tip = ImmersionSheet.tooltip(Game.session, hover_id)
	elif tab == GameWindow.TAB_INVENTORY and hover_item != "":
		tip = InventoryRules.tooltip(hover_item)
	else:
		return
	if tip.is_empty() or hover_point.x < 0.0:
		return
	var panel := _panel_rect()
	var wrap_w := 240
	if panel.size.x > 0:
		wrap_w = mini(240, panel.size.x - 28)
	var lines: PackedStringArray = [str(tip.get("title", "")).to_upper()]
	for chunk in str(tip.get("body", "")).split("\n"):
		for wrapped in PixelFont.wrap(chunk.to_upper(), wrap_w):
			lines.append(wrapped)
	if str(tip.get("detail", "")) != "":
		lines.append(str(tip.get("detail", "")).to_upper())
	var width := 0
	for line in lines:
		width = maxi(width, PixelFont.width(line))
	width += 12
	var height := 8 + lines.size() * 16
	var x := int(hover_point.x) + 14
	var y := int(hover_point.y) + 16
	if panel.size.x > 0:
		x = clampi(x, panel.position.x + 8, panel.position.x + panel.size.x - width - 8)
		y = clampi(y, panel.position.y + 8, panel.position.y + panel.size.y - height - 8)
	else:
		x = clampi(x, 4, 764 - width)
		y = clampi(y, 4, 428 - height)
	draw_rect(Rect2(x, y, width, height), Color(0.08, 0.07, 0.09, 0.94), true)
	draw_rect(Rect2(x, y, width, height), Color(0.72, 0.58, 0.28, 1), false)
	var text_y := y + 4
	for i in lines.size():
		PixelFont.draw(self, Vector2i(x + 6, text_y), lines[i], Color(0.9, 0.84, 0.68, 1) if i > 0 else Color(0.86, 0.72, 0.38, 1))
		text_y += 16


func _paint_slot_icons() -> void:
	if mode != "inventory" and mode != "combat_bag":
		return
	if tab != GameWindow.TAB_INVENTORY:
		return
	for row in targets():
		if not str(row.get("id", "")).begins_with("slot_"):
			continue
		var item_id := str(row.get("item_id", ""))
		if item_id == "":
			continue
		var rect: Rect2 = row["rect"]
		var tex := ItemIcons.texture(item_id)
		if tex == null:
			continue
		draw_texture_rect(tex, Rect2(rect.position.x + 2, rect.position.y + 2, 28, 28), false)


func note_hover_item(point: Vector2) -> void:
	hover_item = ""
	for row in targets():
		if not str(row.get("id", "")).begins_with("slot_"):
			continue
		var rect: Rect2 = row["rect"]
		if rect.has_point(point):
			hover_item = str(row.get("item_id", ""))
			return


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
