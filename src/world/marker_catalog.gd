class_name MarkerCatalog
extends RefCounted

## Strict marker kinds. Hidden stage leftovers must never stay interactable.

const NPC_ROLES := [
	"aldric", "garret", "cinderella", "cinderella_child", "milo", "tessa",
	"shrine_keeper", "sluicewright", "cupbearer", "reedborn", "cisternkin",
	"warden", "customs", "villager", "guard", "greeter", "yard", "dorm",
	"vendor", "innkeeper", "shrine",
]
const PICKUP_ROLES := [
	"slate", "loaf", "firewood", "medallion", "herbs", "hymnal", "bucket",
]
const SCENERY_ROLES := [
	"smoke", "bench", "shroud", "aldric_fallen", "garret_fallen", "milo_fallen",
	"tessa_fallen", "well", "trough", "dummy", "willow_beam", "kitchen_bench",
	"rune_fire", "rune_shape", "rune_ward", "quest_marker", "garden_gate",
]


static func kind_for(role: String) -> String:
	if role in NPC_ROLES:
		return "npc"
	if role in PICKUP_ROLES:
		return "pickup"
	if role in SCENERY_ROLES or role.begins_with("rune_"):
		return "scenery"
	if role.ends_with("_fallen"):
		return "scenery"
	return "scenery"


static func is_living_npc(role: String) -> bool:
	return kind_for(role) == "npc"


static func is_pickup(role: String) -> bool:
	return kind_for(role) == "pickup"


static func is_scenery(role: String) -> bool:
	return kind_for(role) == "scenery"
