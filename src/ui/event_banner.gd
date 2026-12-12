class_name EventBanner
extends Control

## Short readout under the clock. Text is supplied by the caller.


var _pal: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2.ZERO
	size = Vector2(384, 216)
	_pal = DataIndex.art["palette"]
	set_process(true)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if Game.banner_text == "" or Time.get_ticks_msec() >= Game.banner_until:
		return
	var lines := PackedStringArray(Game.banner_text.split("\n", false))
	var width := 8
	for line in lines:
		width = maxi(width, PixelFont.width(line) + 12)
	var rect := Rect2i(int((384 - width) / 2.0), 46, width, 8 + lines.size() * 9)
	PixelChrome.panel(self, rect, _pal, true)
	var y := rect.position.y + 4
	for line in lines:
		PixelFont.draw(self, Vector2i(rect.position.x + 6, y), line, Color(str(_pal["brass_hi"])))
		y += 9
