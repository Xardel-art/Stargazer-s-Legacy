class_name PlantMarker
extends Node2D

## Greybox flora. A soft natural glow while the node is ready, a cut stem after.

var fill := Color.WHITE
var available := true
var progress := 0.0
var _tex: Texture2D


func setup(color_hex: String, sprite_path: String, is_ready: bool) -> void:
	fill = Color.html(color_hex)
	available = is_ready
	var path := sprite_path
	if path != "" and not path.begins_with("res://"):
		path = "res://%s" % path
	if path != "" and FileAccess.file_exists(path):
		_tex = load(path)
	set_process(true)


func _process(_delta: float) -> void:
	if available or progress > 0.0:
		queue_redraw()


func _draw() -> void:
	if available:
		_glow()
	if _tex != null:
		var tint := fill if available else Color(0.45, 0.42, 0.4)
		draw_texture(_tex, Vector2(-16, -32), tint)
	elif available:
		_sprout()
	else:
		_stub()
	if progress > 0.0 and progress < 1.0:
		_bar()


func _glow() -> void:
	var pulse := 0.28 + 0.16 * sin(float(Time.get_ticks_msec()) / 220.0)
	var glow := Color(fill.r, fill.g, fill.b, pulse)
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, -14), Vector2(11, -2), Vector2(0, 5), Vector2(-11, -2),
	]), glow)


func _sprout() -> void:
	var outline := _outline()
	var tone := fill.lightened(0.28)
	_box(Rect2(-1, -16, 3, 10), outline)
	_box(Rect2(0, -15, 1, 8), fill)
	_box(Rect2(-5, -20, 11, 6), outline)
	_box(Rect2(-4, -19, 9, 4), tone)
	_box(Rect2(-2, -18, 3, 2), fill)


func _stub() -> void:
	var outline := _outline()
	_box(Rect2(-3, -7, 7, 4), outline)
	_box(Rect2(-2, -6, 5, 2), fill.darkened(0.35))


func _bar() -> void:
	_box(Rect2(-8, -26, 16, 3), _outline())
	draw_rect(Rect2(-7, -25, 14.0 * progress, 1), fill, true)


func _box(rect: Rect2, color: Color) -> void:
	draw_rect(rect, color, true)


func _outline() -> Color:
	return Color.html(str(DataIndex.art["palette"]["outline"]))
