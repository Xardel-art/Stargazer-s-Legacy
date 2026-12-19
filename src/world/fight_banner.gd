class_name FightBanner
extends Node2D

## World-space fight sign. Text is supplied by the caller from data.

var text := ""


func _ready() -> void:
	queue_redraw()


func _draw() -> void:
	if text == "":
		return
	var pal: Dictionary = DataIndex.art["palette"]
	var lines := text.split("\n")
	var widest := 0
	for line in lines:
		widest = maxi(widest, PixelFont.width(line))
	var top := -92
	var height := lines.size() * 16 + 8
	var panel := Rect2(-widest / 2 - 3, top, widest + 6, height)
	draw_rect(panel.grow(1), Color(str(pal["outline"])))
	draw_rect(panel, Color(str(pal["slate_mid"])))
	var y := top + 2
	for line in lines:
		var origin := Vector2i(-PixelFont.width(line) / 2, y)
		PixelFont.draw(self, origin, line, Color(str(pal["brass_hi"])))
		y += 16
