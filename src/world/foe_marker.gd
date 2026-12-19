class_name FoeMarker
extends Node2D

## Readable foe figure. Falls back to the old two-tone block if the sprite is missing.

var fill := Color.WHITE
var wide := false
var role := ""
var _sprite: Sprite2D


func setup(next_role: String, next_fill: Color, next_wide: bool) -> void:
	role = next_role
	fill = next_fill
	wide = next_wide
	_bind_sprite()


func _ready() -> void:
	_bind_sprite()
	queue_redraw()


func _bind_sprite() -> void:
	var path := WorldLook.foe_path(role, wide)
	if not FileAccess.file_exists(path):
		return
	if _sprite == null:
		_sprite = Sprite2D.new()
		_sprite.centered = false
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(_sprite)
	_sprite.texture = load(path)
	var tall := 48 if path.ends_with("alpha.png") else 32
	_sprite.position = Vector2(-tall / 2.0, -tall)
	queue_redraw()


func _draw() -> void:
	if _sprite != null and _sprite.texture != null:
		return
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
