class_name FigureAnim
extends RefCounted

## Placeholder 4-direction facing and walk bob. Sprite sheets drop in later as
## {stem}_{front|back|left|right}.png or {stem}_{view}_{frame}.png.

const CARDINALS := ["front", "back", "left", "right"]


static func card_for(facing: String) -> String:
	match facing:
		"nw", "n", "back":
			return "back"
		"sw", "w", "left":
			return "left"
		"ne", "e", "right":
			return "right"
		_:
			return "front"


static func sheet_path(stem: String, facing: String, frame: int = 0) -> String:
	var card := card_for(facing)
	var framed := "res://assets/art/aquarius/characters/%s_%s_%d.png" % [stem, card, frame]
	if FileAccess.file_exists(framed):
		return framed
	var named := "res://assets/art/aquarius/characters/%s_%s.png" % [stem, card]
	if FileAccess.file_exists(named):
		return named
	return ""


static func bob_offset(stepping: bool, step_t: float) -> Vector2:
	if not stepping:
		return Vector2.ZERO
	var wave := absf(sin(clampf(step_t, 0.0, 1.0) * PI))
	return Vector2(0.0, -roundf(wave * 2.0))


static func walk_frame(stepping: bool, step_t: float) -> int:
	if not stepping:
		return 0
	return clampi(int(floor(clampf(step_t, 0.0, 0.999) * 4.0)), 0, 3)
