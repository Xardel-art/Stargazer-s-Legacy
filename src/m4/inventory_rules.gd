class_name InventoryRules
extends RefCounted

## Real player bag: pickups, container loot, quest items, categories, and copy.


const ROLE_ITEMS := {
	"loaf": "parish_loaf",
	"slate": "prayer_slate",
	"herbs": "parish_herbs",
	"hymnal": "parish_hymnal",
	"firewood": "firewood_bundle",
	"medallion": "scorched_moon_medallion",
	"bucket": "well_bucket",
}

const FILTERS := ["all", "weapons", "armor", "consumables", "materials", "quest"]


static func copy_doc() -> Dictionary:
	return _read("res://data/item_copy.json")


static func canonical_id(item_id: String) -> String:
	var id := item_id.strip_edges()
	if id.begins_with("item_"):
		id = id.trim_prefix("item_")
	if id == "academy_sword":
		return "parish_training_sword"
	return id


static func catalog_item(item_id: String) -> Dictionary:
	item_id = canonical_id(item_id)
	var catalog := _read("res://data/items.json")
	for item in catalog.get("items", []):
		if typeof(item) == TYPE_DICTIONARY and str(item.get("id", "")) == item_id:
			return item
	if PlantRules.is_plant_item(item_id):
		var flora := PlantRules.plant(item_id.trim_prefix("plant_"))
		return {
			"id": item_id,
			"display_name": str(flora.get("name", item_id)),
			"short_name": str(flora.get("name", item_id)).substr(0, 16),
			"slot": "material",
			"grade": "common",
			"stack": 99,
			"effects": [],
			"tags": ["material", "plant"],
		}
	return {}


static func display_name(item_id: String) -> String:
	var row := catalog_item(item_id)
	if not row.is_empty():
		var named := str(row.get("display_name", "")).strip_edges()
		if named != "" and named.find("item") < 0:
			return named
	if PlantRules.is_plant_item(canonical_id(item_id)):
		return str(PlantRules.plant(canonical_id(item_id).trim_prefix("plant_")).get("name", "Gathered Herb"))
	return "Unnamed Relic"


static func description(item_id: String) -> String:
	var copy: Dictionary = copy_doc().get("items", {})
	if copy.has(item_id):
		return str(copy[item_id].get("description", ""))
	var row := catalog_item(item_id)
	var tags: Array = row.get("tags", [])
	if "quest" in tags:
		return "A parish keepsake. It belongs in the quest pouch."
	if str(row.get("slot", "")) == "consumable":
		return "A prepared draught. Use it from the bag or the belt."
	if str(row.get("slot", "")) == "weapon":
		return "A weapon kept for the road."
	return "A useful piece of kit."


static func rarity(item_id: String) -> String:
	var row := catalog_item(item_id)
	var grade := str(row.get("grade", ""))
	if grade != "":
		return grade
	var tags: Array = row.get("tags", [])
	if "quest" in tags:
		return "quest"
	if "rare" in tags:
		return "rare"
	return "common"


static func rarity_color(rarity_id: String) -> Color:
	match rarity_id:
		"uncommon":
			return Color(0.45, 0.78, 0.42, 1)
		"rare":
			return Color(0.42, 0.62, 0.92, 1)
		"clan_exclusive":
			return Color(0.78, 0.52, 0.92, 1)
		"quest":
			return Color(0.92, 0.78, 0.32, 1)
		_:
			return Color(0.86, 0.82, 0.72, 1)


static func category_of(item_id: String) -> String:
	var row := catalog_item(item_id)
	var tags: Array = row.get("tags", [])
	if "quest" in tags or item_id.begins_with("parish") or item_id in ["prayer_slate", "firewood_bundle", "well_bucket", "scorched_moon_medallion"]:
		return "quest"
	var slot := str(row.get("slot", ""))
	if slot in ["weapon", "main_hand", "off_hand"]:
		return "weapons"
	if slot in ["armor", "armour", "body", "head"]:
		return "armor"
	if slot == "consumable":
		return "consumables"
	return "materials"


static func stats_line(item_id: String) -> String:
	var row := catalog_item(item_id)
	var bits: Array = []
	for effect in row.get("effects", []):
		if typeof(effect) != TYPE_DICTIONARY:
			continue
		var kind := str(effect.get("type", ""))
		if kind == "heal_hp_frac":
			bits.append("Heal %d%% HP" % int(round(float(effect.get("frac", 0)) * 100.0)))
		elif kind == "strain_delta":
			bits.append("Calms the circuits")
		elif kind == "cluster_resistance":
			bits.append("Cluster resist +%d" % int(effect.get("bonus", 0)))
		elif kind == "clear_status":
			bits.append("Clears a lingering harm")
	if bits.is_empty():
		return str(row.get("slot", "material")).to_upper()
	return ", ".join(bits)


static func ensure(session: Dictionary) -> void:
	if session.is_empty():
		return
	if typeof(session.get("inventory")) != TYPE_ARRAY:
		session["inventory"] = []


static func qty(session: Dictionary, item_id: String) -> int:
	ensure(session)
	var total := 0
	for row in session["inventory"]:
		if str(row.get("item_id", "")) == item_id:
			total += int(row.get("qty", 0))
	return total


static func grant(session: Dictionary, item_id: String, amount: int = 1) -> void:
	if item_id == "" or amount <= 0:
		return
	ensure(session)
	for row in session["inventory"]:
		if str(row.get("item_id", "")) == item_id:
			row["qty"] = int(row.get("qty", 0)) + amount
			return
	session["inventory"].append({"item_id": item_id, "qty": amount})


static func take(session: Dictionary, item_id: String, amount: int = 1) -> bool:
	ensure(session)
	if qty(session, item_id) < amount:
		return false
	var left := amount
	var kept: Array = []
	for row in session["inventory"]:
		if str(row.get("item_id", "")) != item_id:
			kept.append(row)
			continue
		var have := int(row.get("qty", 0))
		if have > left:
			row["qty"] = have - left
			kept.append(row)
			left = 0
		else:
			left -= have
	session["inventory"] = kept
	return true


static func grant_role(session: Dictionary, role: String, amount: int = 1) -> String:
	var item_id := str(ROLE_ITEMS.get(role, ""))
	if item_id == "":
		return ""
	grant(session, item_id, amount)
	return item_id


static func pickup_toast(item_id: String) -> String:
	return "Picked up: %s" % display_name(item_id)


static func rows_for(session: Dictionary, filter_id: String) -> Array:
	ensure(session)
	var out: Array = []
	for row in session["inventory"]:
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var item_id := str(row.get("item_id", ""))
		if int(row.get("qty", 0)) <= 0:
			continue
		if filter_id != "" and filter_id != "all" and category_of(item_id) != filter_id:
			continue
		out.append(row)
	return out


static func tooltip(item_id: String) -> Dictionary:
	return {
		"title": display_name(item_id),
		"rarity": rarity(item_id),
		"body": description(item_id),
		"detail": stats_line(item_id),
		"color": rarity_color(rarity(item_id)),
	}


static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed
