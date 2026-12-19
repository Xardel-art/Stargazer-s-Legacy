class_name CombatMenu
extends Control

## Four-option combat menu. Visible only while a fight is open.

var fight
var hover_id := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2.ZERO
	size = Vector2(384, 216)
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
	var w := 52
	var gap := 4
	var total := 4 * w + 3 * gap
	var x := int((384 - total) / 2.0)
	for i in 4:
		out.append({"id": ids[i], "rect": Rect2(x + i * (w + gap), 198, w, 14), "label": labels[i]})
	if str(fight.menu) != "":
		var y := 120
		for i in fight.submenu.size():
			var entry: Dictionary = fight.submenu[i]
			var line := "%s  %d  %d  %d  %s" % [str(entry.get("name", "")), int(entry.get("mana", 0)), int(entry.get("cooldown", 0)), int(entry.get("range", 0)), str(entry.get("effect", ""))]
			if not bool(entry.get("ok", false)):
				line = "%s  %s" % [str(entry.get("name", "")), str(entry.get("reason", ""))]
			out.append({"id": "entry_%d" % i, "rect": Rect2(48, y, 288, 10), "label": line, "ok": bool(entry.get("ok", false))})
			y += 10
	return out


func _draw() -> void:
	if fight == null or str(Game.mode) != "combat":
		return
	var pal: Dictionary = DataIndex.art["palette"]
	if not _popup_open():
		_atb(pal)
		_bars(pal)
		if str(fight.hover_text) != "":
			PixelChrome.panel(self, Rect2i(48, 168, 288, 12), pal, false)
			PixelFont.draw(self, Vector2i(52, 170), str(fight.hover_text), Color(str(pal["brass_hi"])))
		if str(fight.toast) != "":
			PixelFont.draw(self, Vector2i(8, 156), str(fight.toast), Color(str(pal["brass"])))
		if str(fight.log_line) != "":
			var log_w := PixelFont.width(str(fight.log_line)) + 8
			PixelChrome.panel(self, Rect2i(8, 52, log_w, 12), pal, false)
			PixelFont.draw(self, Vector2i(12, 54), str(fight.log_line), Color(str(pal["brass_hi"])))
	for row in targets():
		var rect: Rect2 = row["rect"]
		var lit := hover_id == str(row["id"])
		PixelChrome.panel(self, Rect2i(int(rect.position.x), int(rect.position.y), int(rect.size.x), int(rect.size.y)), pal, lit)
		var color := Color(str(pal["brass_hi"]))
		if row.has("ok") and not bool(row["ok"]):
			color = Color(str(pal["brass"]))
		PixelFont.draw(self, Vector2i(int(rect.position.x) + 3, int(rect.position.y) + 3), str(row["label"]), color)


func _popup_open() -> bool:
	if Game.paused:
		return true
	var parent := get_parent()
	if parent == null:
		return false
	var chrome := parent.get_node_or_null("M4Chrome")
	return chrome != null and str(chrome.mode) != ""


func _atb(pal: Dictionary) -> void:
	var x := 8
	for unit in fight.units:
		if not bool(unit["alive"]):
			continue
		var rect := Rect2i(x, 40, 36, 8)
		PixelChrome.panel(self, rect, pal, fight.player_ready() and str(unit["side"]) == "player")
		var name := "YOU" if str(unit["side"]) == "player" else "FOE"
		PixelFont.draw(self, Vector2i(x + 2, 40), name, Color(str(pal["brass_hi"])))
		x += 40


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
	PixelFont.draw(self, Vector2i(300, 42), "HP %d" % int(foe["hp"]), Color(str(pal["hp"])))
