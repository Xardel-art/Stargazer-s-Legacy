class_name Cast96
extends RefCounted

## Native 96×96 Aquarius cast. Nearest-neighbour, 4-direction idle and 4-frame walks.

const ROOT := "res://assets/art/characters_96px"
const IDS := [
	"player", "cinderella_adult", "cinderella_child", "aldric", "garret", "milo", "tessa",
	"npc_sluicewright", "npc_cupbearer", "npc_guard", "npc_blacksmith", "npc_innkeeper_f",
	"npc_merchant_f", "npc_herbalist_f", "npc_villager_m1", "npc_villager_m2", "npc_villager_f1",
]

static var _cache := {}


static func has_id(cast_id: String) -> bool:
	return cast_id in IDS and FileAccess.file_exists("%s/%s/idle_front.png" % [ROOT, cast_id])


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
			return "npc_villager_m1"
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
		"npc_situla_marta":
			return "npc_innkeeper_f"
		"npc_situla_orlo":
			return "npc_merchant_f"
		"npc_situla_sela":
			return "npc_herbalist_f"
		"npc_situla_kale", "npc_situla_tovin":
			return "npc_villager_m1"
		"npc_situla_thal":
			return "npc_villager_m2"
		"npc_situla_halda":
			return "npc_villager_f1"
		"npc_situla_oren":
			return "npc_herbalist_f"
		"npc_situla_pip":
			return "npc_villager_m1"
		_:
			return id_for_role(role)


static func frame_path(cast_id: String, facing: String, walking: bool, step_t: float) -> String:
	var card := FigureAnim.card_for(facing)
	if walking:
		var frame := FigureAnim.walk_frame(true, step_t)
		return "%s/%s/walk_%s_%d.png" % [ROOT, cast_id, card, frame]
	return "%s/%s/idle_%s.png" % [ROOT, cast_id, card]


static func texture(cast_id: String, facing: String, walking: bool = false, step_t: float = 0.0) -> Texture2D:
	var path := frame_path(cast_id, facing, walking, step_t)
	if _cache.has(path):
		return _cache[path]
	if not FileAccess.file_exists(path):
		path = "%s/%s/idle_front.png" % [ROOT, cast_id]
	if not FileAccess.file_exists(path):
		return null
	var tex := load(path) as Texture2D
	_cache[path] = tex
	return tex


static func apply(sprite: Sprite2D, cast_id: String, facing: String, walking: bool = false, step_t: float = 0.0) -> bool:
	if sprite == null or not has_id(cast_id):
		return false
	var tex := texture(cast_id, facing, walking, step_t)
	if tex == null:
		return false
	sprite.texture = tex
	sprite.hframes = 1
	sprite.vframes = 1
	sprite.frame = 0
	sprite.flip_h = false
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = Vector2(-tex.get_width() / 2.0, -tex.get_height())
	sprite.offset = Vector2.ZERO
	return true


static func adult_child_differ() -> bool:
	var adult := texture("cinderella_adult", "se", false, 0.0)
	var child := texture("cinderella_child", "se", false, 0.0)
	if adult == null or child == null:
		return false
	var a := adult.get_image()
	var b := child.get_image()
	if a == null or b == null:
		return adult != child
	return a.get_data() != b.get_data()
