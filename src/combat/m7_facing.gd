class_name M7Facing
extends RefCounted

## Four grid facings and front / side / back arcs.


const DIRS := {
	"se": Vector2i(1, 0),
	"sw": Vector2i(0, 1),
	"nw": Vector2i(-1, 0),
	"ne": Vector2i(0, -1),
}


static func vector(facing: String) -> Vector2i:
	return DIRS.get(facing, Vector2i(1, 0))


static func perp(facing: String) -> Vector2i:
	var face := vector(facing)
	return Vector2i(-face.y, face.x)


static func from_step(delta: Vector2i) -> String:
	if delta == Vector2i(1, 0):
		return "se"
	if delta == Vector2i(0, 1):
		return "sw"
	if delta == Vector2i(-1, 0):
		return "nw"
	if delta == Vector2i(0, -1):
		return "ne"
	return IsoMath.facing_from_delta(delta)


static func toward(from: Vector2i, to: Vector2i) -> String:
	var delta := to - from
	if delta == Vector2i.ZERO:
		return "se"
	if absi(delta.x) >= absi(delta.y):
		return "se" if delta.x > 0 else "nw"
	return "sw" if delta.y > 0 else "ne"


static func steps(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)


static func arc(attacker: Vector2i, target: Vector2i, target_facing: String) -> String:
	var offset := attacker - target
	if offset == Vector2i.ZERO:
		return "front"
	var face := vector(target_facing)
	var side := perp(target_facing)
	var along := offset.x * face.x + offset.y * face.y
	var across := offset.x * side.x + offset.y * side.y
	var abs_along := absi(along)
	var abs_across := absi(across)
	if along > 0 and along > abs_across:
		return "front"
	if along < 0 and abs_along > abs_across:
		return "back"
	if abs_across > abs_along:
		return "side"
	if along > 0:
		return "side"
	if along < 0:
		return "back"
	return "side"


static func damage_mult(arc_name: String, rules: Dictionary) -> float:
	var facing: Dictionary = rules["facing"]
	if arc_name == "side":
		return float(facing["side_dmg"])
	if arc_name == "back":
		return float(facing["back_dmg"])
	return float(facing["front_dmg"])


static func hit_bonus(arc_name: String, rules: Dictionary) -> float:
	var facing: Dictionary = rules["facing"]
	if arc_name == "side":
		return float(facing["side_hit"])
	if arc_name == "back":
		return float(facing["back_hit"])
	return 0.0


static func crit_bonus(arc_name: String, rules: Dictionary) -> float:
	if arc_name == "back":
		return float(rules["facing"]["back_crit"])
	return 0.0
