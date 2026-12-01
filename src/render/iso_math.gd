class_name IsoMath
extends RefCounted

## 2:1 isometric projection and the integer-scale letterbox. Positions stay on whole pixels.


static func project(mx: float, my: float, elevation: int, origin: Vector2, balance: Dictionary) -> Vector2:
	var tw := float(balance["camera"]["tile_width"])
	var th := float(balance["camera"]["tile_height"])
	var sx := origin.x + (mx - my) * (tw * 0.5)
	var sy := origin.y + (mx + my) * (th * 0.5) - float(elevation) * th
	return Vector2(sx, sy)


static func tile_at(screen: Vector2, origin: Vector2, balance: Dictionary) -> Vector2i:
	var tw := float(balance["camera"]["tile_width"])
	var th := float(balance["camera"]["tile_height"])
	var lx := (screen.x - origin.x) / (tw * 0.5)
	var ly := (screen.y - origin.y) / (th * 0.5)
	var mx := (lx + ly) / 2.0
	var my := (ly - lx) / 2.0
	return Vector2i(int(round(mx)), int(round(my)))


static func integer_scale(window_w: int, window_h: int, balance: Dictionary) -> int:
	var vw := int(balance["camera"]["virtual_width"])
	var vh := int(balance["camera"]["virtual_height"])
	var fit := mini(int(window_w / float(vw)), int(window_h / float(vh)))
	var best := 0
	for entry in balance["camera"]["allowed_integer_scales"]:
		var scale := int(entry)
		if scale <= fit and scale > best:
			best = scale
	if best == 0:
		return int(balance["camera"]["allowed_integer_scales"][0])
	return best


static func letterbox(window_w: int, window_h: int, scale: int, balance: Dictionary) -> Rect2i:
	var vw := int(balance["camera"]["virtual_width"])
	var vh := int(balance["camera"]["virtual_height"])
	var w := vw * scale
	var h := vh * scale
	return Rect2i(int((window_w - w) / 2), int((window_h - h) / 2), w, h)


static func soft_follow(current: Vector2, target: Vector2) -> Vector2:
	var dx := target.x - current.x
	var dy := target.y - current.y
	var sx := 0.0
	var sy := 0.0
	if absf(dx) >= 1.0:
		sx = dx * 0.2
		if absf(sx) < 1.0:
			sx = 1.0 if dx > 0.0 else -1.0
	if absf(dy) >= 1.0:
		sy = dy * 0.2
		if absf(sy) < 1.0:
			sy = 1.0 if dy > 0.0 else -1.0
	return Vector2(roundf(current.x + sx), roundf(current.y + sy))


static func clamp_camera(center: Vector2, bounds: Rect2, view: Vector2) -> Vector2:
	var half := view * 0.5
	var x := center.x
	var y := center.y
	var min_x := bounds.position.x + half.x
	var max_x := bounds.end.x - half.x
	var min_y := bounds.position.y + half.y
	var max_y := bounds.end.y - half.y
	if min_x > max_x:
		x = bounds.position.x + bounds.size.x * 0.5
	else:
		x = clampf(x, min_x, max_x)
	if min_y > max_y:
		y = bounds.position.y + bounds.size.y * 0.5
	else:
		y = clampf(y, min_y, max_y)
	return Vector2(roundf(x), roundf(y))


static func facing_from_delta(delta: Vector2i) -> String:
	if delta == Vector2i(1, 0) or delta == Vector2i(1, 1):
		return "se"
	if delta == Vector2i(0, 1) or delta == Vector2i(-1, 1):
		return "sw"
	if delta == Vector2i(-1, 0) or delta == Vector2i(-1, -1):
		return "nw"
	if delta == Vector2i(0, -1) or delta == Vector2i(1, -1):
		return "ne"
	return "se"


static func screen_step(north: bool, south: bool, west: bool, east: bool) -> Vector2i:
	if north and south:
		north = false
		south = false
	if west and east:
		west = false
		east = false
	if north and east:
		return Vector2i(0, -1)
	if north and west:
		return Vector2i(-1, 0)
	if south and east:
		return Vector2i(1, 0)
	if south and west:
		return Vector2i(0, 1)
	if north:
		return Vector2i(-1, -1)
	if south:
		return Vector2i(1, 1)
	if west:
		return Vector2i(-1, 1)
	if east:
		return Vector2i(1, -1)
	return Vector2i.ZERO


static func period_for(hour: int, periods: Array) -> String:
	var h := posmod(hour, 24)
	for entry in periods:
		var start := int(entry["start_hour"])
		var finish := int(entry["end_hour"])
		if start < finish and h >= start and h < finish:
			return str(entry["id"])
		if start > finish and (h >= start or h < finish):
			return str(entry["id"])
	return "DAY"
