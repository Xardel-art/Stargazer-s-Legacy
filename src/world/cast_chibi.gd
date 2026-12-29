class_name CastChibi
extends RefCounted

## Compact 48×64 Hero's Adventure chibi cast. Front frames only; nearest-neighbour 1:1.

const ROOT := "res://assets/art/characters_chibi"
const ANCHOR := Vector2(24, 62)
const IDS := [
	"player", "cinderella_adult", "cinderella_child", "aldric", "garret", "milo", "tessa",
	"npc_sluicewright", "npc_cupbearer", "npc_guard", "npc_blacksmith", "npc_innkeeper_f",
	"npc_merchant_f", "npc_herbalist_f", "npc_villager_m",
]

static var _cache := {}


static func has_id(cast_id: String) -> bool:
	return cast_id in IDS and FileAccess.file_exists("%s/%s.png" % [ROOT, cast_id])


static func id_for_role(role: String) -> String:
	match role:
		"cinderella":
			return "cinderella_adult"
		"cinderella_child":
			return "cinderella_child"
		"aldric", "garret", "milo", "tessa", "player":
			return role
		"sluicewright":
			return "npc_sluicewright"
		"cupbearer":
			return "npc_cupbearer"
		"guard", "customs", "warden", "cisternkin":
			return "npc_guard"
		"shrine_keeper":
			return "npc_herbalist_f"
		"villager":
			return "npc_villager_m"
		_:
			return ""


static func id_for_npc(npc_id: String, role: String) -> String:
	match npc_id:
		"npc_situla_bren":
			return "npc_sluicewright"
		"npc_situla_mera":
			return "npc_cupbearer"
		"npc_situla_veyra", "npc_situla_cistern_warden":
			return "npc_guard"
		"npc_situla_doran":
			return "npc_blacksmith"
		"npc_situla_marta", "npc_situla_halda":
			return "npc_innkeeper_f"
		"npc_situla_orlo":
			return "npc_merchant_f"
		"npc_situla_sela", "npc_situla_oren":
			return "npc_herbalist_f"
		"npc_situla_kale", "npc_situla_tovin", "npc_situla_thal", "npc_situla_pip":
			return "npc_villager_m"
		_:
			return id_for_role(role)


static func path_for(cast_id: String) -> String:
	return "%s/%s.png" % [ROOT, cast_id]


static func texture(cast_id: String) -> Texture2D:
	var path := path_for(cast_id)
	if _cache.has(path):
		return _cache[path]
	if not FileAccess.file_exists(path):
		return null
	var tex := load(path) as Texture2D
	_cache[path] = tex
	return tex


static func apply(sprite: Sprite2D, cast_id: String, facing: String, walking: bool = false, step_t: float = 0.0) -> bool:
	if sprite == null or not has_id(cast_id):
		return false
	var tex := texture(cast_id)
	if tex == null:
		return false
	sprite.texture = tex
	sprite.hframes = 1
	sprite.vframes = 1
	sprite.frame = 0
	sprite.flip_h = FigureAnim.card_for(facing) == "left"
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = Vector2(-ANCHOR.x, -ANCHOR.y)
	sprite.scale = Vector2.ONE
	sprite.offset = FigureAnim.bob_offset(walking, step_t)
	if FigureAnim.card_for(facing) == "back":
		sprite.modulate = Color(0.82, 0.84, 0.90, 1)
	else:
		sprite.modulate = Color.WHITE
	return true


static func adult_child_differ() -> bool:
	var adult := texture("cinderella_adult")
	var child := texture("cinderella_child")
	if adult == null or child == null:
		return false
	var a := adult.get_image()
	var b := child.get_image()
	if a == null or b == null:
		return adult != child
	return a.get_data() != b.get_data()
