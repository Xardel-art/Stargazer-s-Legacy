class_name CombatMenu
extends Control

## Four-option combat menu. Visible only while a fight is open.

var fight
var hover_id := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2.ZERO
	size = Vector2(768, 432)
	set_process(true)


func _process(_delta: float) -> void:
	visible = fight != null and str(Game.mode) == "combat"
	queue_redraw()


func bind(active_fight) -> void:
	fight = active_fight


func blocks_point(point: Vector2) -> bool:
	if fight == null or str(Game.mode) != "combat":
		return false
	for row in targets():
		if (row["rect"] as Rect2).has_point(point):
			return true
	return false


func hit_id(point: Vector2) -> String:
	for row in targets():
		if (row["rect"] as Rect2).has_point(point):
			return str(row["id"])
	return ""


func targets() -> Array:
	var out: Array = []
	if fight == null:
		return out
	var labels := ["ATTACK", "DEFENCE", "RUNES", "WAIT"]
	var ids := ["attack", "defence", "runes", "wait"]
	var w := 104
	var gap := 8
	var total := 4 * w + 3 * gap
	var x := int((768 - total) / 2.0)
	for i in 4:
		out.append({"id": ids[i], "rect": Rect2(x + i * (w + gap), 396, w, 28), "label": labels[i]})
	if str(fight.menu) != "":
		var y := 240
		for i in fight.submenu.size():
			var entry: Dictionary = fight.submenu[i]
			var line := "%s  %d  %d  %d  %s" % [str(entry.get("name", "")), int(entry.get("mana", 0)), int(entry.get("cooldown", 0)), int(entry.get("range", 0)), str(entry.get("effect", ""))]
			if not bool(entry.get("ok", false)):
				line = "%s  %s" % [str(entry.get("name", "")), str(entry.get("reason", ""))]
			out.append({"id": "entry_%d" % i, "rect": Rect2(96, y, 576, 20), "label": line, "ok": bool(entry.get("ok", false))})
			y += 20
	return out


func _draw() -> void:
	if fight == null or str(Game.mode) != "combat":
		return
	var pal: Dictionary = DataIndex.art["palette"]
	if not _popup_open():
		_atb(pal)
		_bars(pal)
		if str(fight.hover_text) != "":
			PixelChrome.panel(self, Rect2i(96, 336, 576, 24), pal, false)
			PixelFont.draw(self, Vector2i(104, 340), str(fight.hover_text), Color(str(pal["brass_hi"])))
		if str(fight.toast) != "":
			PixelFont.draw(self, Vector2i(16, 312), str(fight.toast), Color(str(pal["brass"])))
		if str(fight.log_line) != "":
			var log_w := PixelFont.width(str(fight.log_line)) + 16
			PixelChrome.panel(self, Rect2i(16, 104, log_w, 24), pal, false)
			PixelFont.draw(self, Vector2i(24, 108), str(fight.log_line), Color(str(pal["brass_hi"])))
	for row in targets():
		var rect: Rect2 = row["rect"]
		var lit := hover_id == str(row["id"])
		PixelChrome.panel(self, Rect2i(int(rect.position.x), int(rect.position.y), int(rect.size.x), int(rect.size.y)), pal, lit)
		var color := Color(str(pal["brass_hi"]))
		if row.has("ok") and not bool(row["ok"]):
			color = Color(str(pal["brass"]))
		PixelFont.draw(self, Vector2i(int(rect.position.x) + 6, int(rect.position.y) + 6), str(row["label"]), color)


func _popup_open() -> bool:
	if Game.paused:
		return true
	var parent := get_parent()
	if parent == null:
		return false
	var chrome := parent.get_node_or_null("M4Chrome")
	return chrome != null and str(chrome.mode) != ""


func _atb(pal: Dictionary) -> void:
	var x := 16
	for unit in fight.units:
		if not bool(unit["alive"]):
			continue
		var rect := Rect2i(x, 108, 72, 20)
		PixelChrome.panel(self, rect, pal, fight.player_ready() and str(unit["side"]) == "player")
		var name := "YOU" if str(unit["side"]) == "player" else "FOE"
		PixelFont.draw(self, Vector2i(x + 4, 110), name, Color(str(pal["brass_hi"])))
		if str(unit["side"]) == "player":
			_retaliation(unit, pal)
		x += 80


func _retaliation(unit: Dictionary, pal: Dictionary) -> void:
	var points := int(unit.get("retaliation", 0))
	var locked := bool(unit.get("retaliation_5_locked", false))
	var label := "RETAL %d/5" % points
	if locked:
		label += " LOCK"
	var color := Color(str(pal["brass"]))
	if points >= 5:
		color = Color(1.0, 0.82, 0.32, 1)
	elif points >= 4:
		color = Color(str(pal["brass_hi"]))
	PixelFont.draw(self, Vector2i(16, 94), label, color, 1)
	for i in 5:
		var fill := Color(0.28, 0.24, 0.18, 1)
		if i < points:
			fill = Color(0.92, 0.62, 0.22, 1) if points >= 5 else Color(0.78, 0.58, 0.28, 1)
		if locked and i == 4:
			fill = Color(0.42, 0.28, 0.22, 1)
		draw_rect(Rect2(92 + i * 10, 96, 8, 8), fill, true)


func _bars(pal: Dictionary) -> void:
	if fight.units.is_empty():
		return
	var foe: Dictionary = {}
	for unit in fight.units:
		if str(unit["side"]) != "player" and bool(unit["alive"]):
			foe = unit
			break
	if foe.is_empty():
		return
	PixelFont.draw(self, Vector2i(600, 112), "HP %d" % int(foe["hp"]), Color(str(pal["hp"])))
