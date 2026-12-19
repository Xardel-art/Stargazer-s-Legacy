class_name PixelChrome
extends RefCounted

## Chamfered dark-slate plaques. 1 px outline, brass edge, rivets on larger panels.


static func row_inset(row: int, height: int, chamfer: int) -> int:
	if height <= 1:
		return 0
	var limit := maxi(0, int((height - 1) / 2))
	var cut := mini(chamfer, limit)
	if row < cut:
		return cut - row
	if row >= height - cut:
		return row - (height - cut - 1)
	return 0


static func fill_chamfer(canvas: CanvasItem, rect: Rect2i, color: Color, chamfer: int) -> void:
	var width := rect.size.x
	var height := rect.size.y
	if width <= 0 or height <= 0:
		return
	if width < 4 or height < 4:
		canvas.draw_rect(Rect2(rect), color, true)
		return
	for row in height:
		var inset := row_inset(row, height, chamfer)
		var span := width - inset * 2
		if span <= 0:
			continue
		canvas.draw_rect(Rect2(rect.position.x + inset, rect.position.y + row, span, 1), color, true)


static func panel(canvas: CanvasItem, rect: Rect2i, pal: Dictionary, lit: bool = false) -> void:
	var outline := Color(str(pal["outline"]))
	var brass := Color(str(pal["brass_hi"] if lit else pal["brass"]))
	var dark := Color(str(pal["brass_dark"]))
	var hi := Color(str(pal["brass_hi"]))
	var slate := Color(str(pal["slate_mid"] if lit else pal["slate"]))
	if rect.size.x < 8 or rect.size.y < 8:
		canvas.draw_rect(Rect2(rect), outline, true)
		if rect.size.x > 2 and rect.size.y > 2:
			canvas.draw_rect(Rect2(rect.position.x + 1, rect.position.y + 1, rect.size.x - 2, rect.size.y - 2), brass, true)
		if rect.size.x > 4 and rect.size.y > 4:
			canvas.draw_rect(Rect2(rect.position.x + 2, rect.position.y + 2, rect.size.x - 4, rect.size.y - 4), slate, true)
		return
	fill_chamfer(canvas, rect, outline, 3)
	var brass_rect := Rect2i(rect.position + Vector2i(1, 1), rect.size - Vector2i(2, 2))
	fill_chamfer(canvas, brass_rect, brass, 2)
	var inset := 2
	if rect.size.x >= 28 and rect.size.y >= 18:
		var line := Rect2i(rect.position + Vector2i(2, 2), rect.size - Vector2i(4, 4))
		fill_chamfer(canvas, line, dark, 2)
		inset = 3
	var core := Rect2i(rect.position + Vector2i(inset, inset), rect.size - Vector2i(inset * 2, inset * 2))
	if core.size.x > 0 and core.size.y > 0:
		fill_chamfer(canvas, core, slate, 2)
	if rect.size.x >= 28 and rect.size.y >= 18:
		_rivets(canvas, rect, hi)
	if lit and rect.size.y >= 10:
		canvas.draw_rect(Rect2(rect.position.x + 3, rect.position.y + rect.size.y - 2, rect.size.x - 6, 1), hi, true)


static func divider(canvas: CanvasItem, x: int, y: int, width: int, pal: Dictionary) -> void:
	if width <= 0:
		return
	canvas.draw_rect(Rect2(x, y, width, 1), Color(str(pal["brass_dark"])), true)
	canvas.draw_rect(Rect2(x, y + 1, width, 1), Color(str(pal["brass"])), true)


static func _rivets(canvas: CanvasItem, rect: Rect2i, color: Color) -> void:
	var points := [
		Vector2i(rect.position.x + 3, rect.position.y + 3),
		Vector2i(rect.position.x + rect.size.x - 4, rect.position.y + 3),
		Vector2i(rect.position.x + 3, rect.position.y + rect.size.y - 4),
		Vector2i(rect.position.x + rect.size.x - 4, rect.position.y + rect.size.y - 4),
	]
	for point in points:
		canvas.draw_rect(Rect2(point.x, point.y, 1, 1), color, true)


static func _brackets(canvas: CanvasItem, rect: Rect2i, color: Color) -> void:
	var x := rect.position.x + 2
	var y := rect.position.y + 2
	var w := rect.size.x - 4
	var h := rect.size.y - 4
	var arm := 4 if mini(w, h) < 22 else 6
	_ell(canvas, x, y, 1, 1, arm, color)
	_ell(canvas, x + w - 1, y, -1, 1, arm, color)
	_ell(canvas, x, y + h - 1, 1, -1, arm, color)
	_ell(canvas, x + w - 1, y + h - 1, -1, -1, arm, color)


static func _ell(canvas: CanvasItem, x: int, y: int, sx: int, sy: int, arm: int, color: Color) -> void:
	for i in arm:
		canvas.draw_rect(Rect2(x + i * sx, y, 1, 1), color, true)
		if i > 0:
			canvas.draw_rect(Rect2(x, y + i * sy, 1, 1), color, true)
	canvas.draw_rect(Rect2(x + sx * 2, y + sy * 2, 1, 1), color, true)
