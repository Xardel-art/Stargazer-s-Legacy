class_name Stealth
extends RefCounted

## Phase 1 vision. 90 degree facing cone, short rear hearing, three states.
## TODO(earth_cosign): tile counts live only in balance.json stealth.
## Night shortens the cone. A lit tile lengthens it. Formulas do not change.


static func cone_range(period: String, target_lit: bool, balance: Dictionary) -> int:
	var cfg: Dictionary = balance["stealth"]
	var reach := int(cfg["cone_range_tiles"])
	if period == "NIGHT":
		reach += int(cfg["night_range_delta"])
	if target_lit:
		reach += int(cfg["lit_range_bonus"])
	return maxi(int(cfg["min_cone_range"]), reach)


static func sense(guard: Vector2i, facing: Vector2i, target: Vector2i, period: String, target_lit: bool, balance: Dictionary) -> String:
	var offset := target - guard
	if offset == Vector2i.ZERO:
		return "alert"
	var dist := GridQuery.chebyshev(offset)
	var angle := GridQuery.angle_degrees(facing, offset)
	var half := float(balance["stealth"]["cone_degrees"]) * 0.5
	var reach := cone_range(period, target_lit, balance)
	var rear := int(balance["stealth"]["rear_radius_tiles"])
	var in_cone := angle <= half + 0.01
	if in_cone and dist < reach:
		return "alert"
	if in_cone and dist == reach:
		return "suspicious"
	if not in_cone and dist <= rear:
		return "suspicious"
	return "unaware"
