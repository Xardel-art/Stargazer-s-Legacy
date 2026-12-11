class_name GridQuery
extends RefCounted

## Tile occupancy and facing. Eight neighbours, one-tile footprints.
## TODO(earth_cosign): melee reach stays on balance.json combat.melee_range_tiles.


static func chebyshev(delta: Vector2i) -> int:
	return maxi(absi(delta.x), absi(delta.y))


static func sign_delta(delta: Vector2i) -> Vector2i:
	var x := clampi(delta.x, -1, 1)
	var y := clampi(delta.y, -1, 1)
	if x == 0 and y == 0:
		return Vector2i(1, 0)
	return Vector2i(x, y)


static func angle_degrees(facing: Vector2i, offset: Vector2i) -> float:
	if facing == Vector2i.ZERO or offset == Vector2i.ZERO:
		return 0.0
	var dot := float(facing.x * offset.x + facing.y * offset.y)
	var mag_f := sqrt(float(facing.x * facing.x + facing.y * facing.y))
	var mag_t := sqrt(float(offset.x * offset.x + offset.y * offset.y))
	var cosine := clampf(dot / (mag_f * mag_t), -1.0, 1.0)
	return rad_to_deg(acos(cosine))


static func occupied(walls: Dictionary, actors: Array, cell: Vector2i) -> bool:
	if walls.has(cell):
		return true
	for actor in actors:
		if actor == cell:
			return true
	return false
