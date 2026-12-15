class_name FoeMarker
extends Node2D

## Placeholder foe. One-pixel outline, two flat tones, drawn on the tile grid.

var fill := Color.WHITE
var wide := false


func _ready() -> void:
	queue_redraw()


func _draw() -> void:
	var outline := Color(str(DataIndex.art["palette"]["outline"]))
	var tone := fill.lightened(0.25)
	var body_w := 18 if wide else 10
	var body_h := 16 if wide else 12
	var x := -body_w / 2
	var y := -body_h - 6
	draw_rect(Rect2(x - 1, y - 1, body_w + 2, body_h + 2), outline)
	draw_rect(Rect2(x, y, body_w, body_h), fill)
	draw_rect(Rect2(x + 2, y + 3, body_w - 4, 3), tone)
	var head := 6 if wide else 4
	draw_rect(Rect2(-head / 2 - 1, y - head - 1, head + 2, head + 2), outline)
	draw_rect(Rect2(-head / 2, y - head, head, head), tone)
