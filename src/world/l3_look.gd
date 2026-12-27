class_name L3Look
extends RefCounted

## Painterly L3 figures. Missing side/back views fall back to the front sprite.

const ROOT := "res://assets/art/aquarius/characters"


static func view_for(facing: String) -> String:
	match FigureAnim.card_for(facing):
		"back":
			return "back"
		"left", "right":
			return "side"
		_:
			return "front"


static func flip_for(facing: String) -> bool:
	return FigureAnim.card_for(facing) == "left" or facing == "sw" or facing == "nw"


static func path(stem: String, facing: String) -> String:
	var cast_id := Cast96.id_for_role(stem)
	if cast_id == "" and Cast96.has_id(stem):
		cast_id = stem
	if cast_id != "":
		return Cast96.frame_path(cast_id, facing, false, 0.0)
	var sheet := FigureAnim.sheet_path(stem, facing)
	if sheet != "":
		return sheet
	var view := view_for(facing)
	var candidate := "%s/%s_%s.png" % [ROOT, stem, view]
	if FileAccess.file_exists(candidate):
		return candidate
	var plain := "%s/%s.png" % [ROOT, stem]
	if FileAccess.file_exists(plain):
		return plain
	return "%s/%s_front.png" % [ROOT, stem]


static func apply(sprite: Sprite2D, stem: String, facing: String, walking: bool = false, step_t: float = 0.0) -> void:
	if sprite == null:
		return
	var cast_id := Cast96.id_for_role(stem)
	if cast_id == "" and Cast96.has_id(stem):
		cast_id = stem
	if cast_id != "" and Cast96.apply(sprite, cast_id, facing, walking, step_t):
		return
	var tex_path := path(stem, facing)
	if FileAccess.file_exists(tex_path):
		sprite.texture = load(tex_path)
	sprite.hframes = 1
	sprite.vframes = 1
	sprite.frame = 0
	sprite.flip_h = flip_for(facing)
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if sprite.texture != null:
		sprite.position = Vector2(-sprite.texture.get_width() / 2.0, -sprite.texture.get_height())


static func npc_stem(role: String) -> String:
	match role:
		"sluicewright":
			return "sluicewright"
		"cupbearer":
			return "cupbearer"
		"reedborn":
			return "reedborn"
		"cisternkin", "warden":
			return "cistern_kin"
		"customs", "guard":
			return "guard"
		"villager":
			return "villager"
		"aldric":
			return "aldric"
		"aldric_fallen":
			return "aldric_fallen"
		"garret":
			return "garret"
		"garret_fallen":
			return "garret_fallen"
		"milo_fallen":
			return "milo_fallen"
		"tessa_fallen":
			return "tessa_fallen"
		"cinderella":
			return "cinderella"
		"cinderella_child":
			return "cinderella_child"
		"milo":
			return "milo"
		"tessa":
			return "tessa"
		"shrine_keeper":
			return "shrine_keeper"
		_:
			return ""
