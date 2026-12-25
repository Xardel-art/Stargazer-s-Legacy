class_name L3Look
extends RefCounted

## Locked L3 round-eyed front/side/back figures. Facing picks the view and mirror.

const ROOT := "res://assets/art/aquarius/characters"


static func view_for(facing: String) -> String:
	match facing:
		"ne", "nw":
			return "back"
		"se", "sw":
			return "side"
		_:
			return "front"


static func flip_for(facing: String) -> bool:
	return facing == "sw" or facing == "nw"


static func path(stem: String, facing: String) -> String:
	return "%s/%s_%s.png" % [ROOT, stem, view_for(facing)]


static func apply(sprite: Sprite2D, stem: String, facing: String) -> void:
	if sprite == null:
		return
	var tex_path := path(stem, facing)
	if not FileAccess.file_exists(tex_path):
		tex_path = path(stem, "s")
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
			return "npc_sluicewright"
		"cupbearer":
			return "npc_cupbearer"
		"reedborn":
			return "npc_reedborn"
		"cisternkin", "warden":
			return "npc_cisternkin"
		"customs":
			return "npc_sluicewright"
		_:
			return ""
