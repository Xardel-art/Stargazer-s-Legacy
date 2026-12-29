class_name InteractRules
extends RefCounted

## Containers, placed-item ownership, and thievery. Copy lives in data JSON.


static func doc() -> Dictionary:
	return _read("res://data/world_play.json")


static func ensure(session: Dictionary) -> void:
	if session.is_empty():
		return
	if typeof(session.get("world")) != TYPE_DICTIONARY:
		session["world"] = {}
	var world: Dictionary = session["world"]
	if typeof(world.get("looted_containers")) != TYPE_ARRAY:
		world["looted_containers"] = []
	if not world.has("loaf_taken"):
		world["loaf_taken"] = false
	if not world.has("aftermath_intro_seen"):
		world["aftermath_intro_seen"] = false
	if not world.has("debug_vault"):
		world["debug_vault"] = false
	if typeof(world.get("stolen_ids")) != TYPE_ARRAY:
		world["stolen_ids"] = []


static func containers_in(zone_id: String) -> Array:
	var out: Array = []
	for row in _read("res://data/chests.json").get("chests", []):
		if str(row.get("zone_id", "")) == zone_id and row.has("x") and row.has("y"):
			out.append(row)
	for row in doc().get("containers", []):
		if str(row.get("zone_id", "")) == zone_id:
			out.append(row)
	return out


static func container_at(zone_id: String, cell: Vector2i) -> Dictionary:
	for row in containers_in(zone_id):
		if int(row.get("x", -1)) == cell.x and int(row.get("y", -1)) == cell.y:
			return row
	return glyph_container(zone_id, cell)


static func glyph_container(zone_id: String, cell: Vector2i) -> Dictionary:
	if not DataIndex.zones.has(zone_id):
		return {}
	var zone: Dictionary = DataIndex.zone(zone_id)
	var rows: Array = zone.get("rows", [])
	if cell.y < 0 or cell.y >= rows.size():
		return {}
	var row := str(rows[cell.y])
	if cell.x < 0 or cell.x >= row.length():
		return {}
	var glyph := row.substr(cell.x, 1)
	var tiles: Dictionary = zone.get("tiles", {})
	var kind := str(tiles.get(glyph, ""))
	if glyph in ["S", "B", "C", "R"] or kind in ["shelf", "barrels", "crate"]:
		var owner := "parish" if zone_id.begins_with("saint_caelum") else ("shop" if zone_id.begins_with("situla_") else "situla")
		return {
			"id": "glyph_%s_%d_%d" % [zone_id, cell.x, cell.y],
			"zone_id": zone_id,
			"x": cell.x,
			"y": cell.y,
			"kind": kind if kind != "" else "crate",
			"owner": owner,
			"item_id": "",
			"flavor": str(doc().get("copy", {}).get("empty_search", "Dust and a dry crust. Nothing worth taking.")),
			"empty_line": str(doc().get("copy", {}).get("already_looted", "Already searched.")),
		}
	return {}


static func is_looted(session: Dictionary, container_id: String) -> bool:
	ensure(session)
	return container_id in session["world"]["looted_containers"]


static func search_container(session: Dictionary, container_id: String) -> Dictionary:
	ensure(session)
	var row := _container_by_id(container_id)
	if row.is_empty():
		return {"ok": false, "line": str(doc().get("copy", {}).get("empty_search", "Nothing of use."))}
	if is_looted(session, container_id):
		return {"ok": true, "already": true, "line": str(row.get("empty_line", doc().get("copy", {}).get("already_looted", "Already searched.")))}
	session["world"]["looted_containers"].append(container_id)
	var item_id := str(row.get("item_id", ""))
	if item_id != "":
		InventoryRules.grant(session, item_id, 1)
		return {"ok": true, "item_id": item_id, "line": str(row.get("found_line", "You find something useful."))}
	return {"ok": true, "line": str(row.get("flavor", row.get("empty_line", "Dust and a dry crust. Nothing worth taking.")))}


static func owner_of(role: String, zone_id: String) -> String:
	var owners: Dictionary = doc().get("item_owners", {})
	if owners.has(role):
		return str(owners[role])
	if zone_id.begins_with("saint_caelum") and role in ["slate", "loaf", "hymnal", "herbs"]:
		return "parish"
	return ""


static func outline_state(session: Dictionary, role: String, zone_id: String, in_range: bool) -> String:
	if not in_range:
		return "white"
	var owner := owner_of(role, zone_id)
	if owner == "":
		return "green"
	if role in ["slate", "loaf", "firewood", "medallion", "herbs", "hymnal"]:
		return "green"
	return "red"


static func take_owned(session: Dictionary, role: String, zone_id: String, witnessed: bool) -> Dictionary:
	ensure(session)
	var owner := owner_of(role, zone_id)
	var theft := owner != "" and role not in ["slate", "loaf", "firewood", "medallion", "herbs", "hymnal"]
	if theft:
		_push_unique(session["world"]["stolen_ids"], "%s:%s" % [zone_id, role])
		if witnessed:
			var drop := int(doc().get("theft_disposition_drop", 8))
			DialogueRules.ensure(session)
			var key := owner if owner != "parish" else "aldric"
			DialogueRules.bump(session, key, -drop)
		return {
			"ok": true,
			"theft": true,
			"line": str(doc().get("copy", {}).get("theft_witnessed" if witnessed else "theft_unseen", "You take what is not yours.")),
		}
	return {"ok": true, "theft": false, "line": ""}


static func scenery_line(role: String) -> String:
	var lines: Dictionary = doc().get("scenery", {})
	return str(lines.get(role, lines.get("default", "The yard is quiet.")))


static func carrying_label(session: Dictionary) -> String:
	if session.is_empty():
		return ""
	var carrying := str(session.get("world", {}).get("carrying", ""))
	if carrying == "":
		return ""
	var labels: Dictionary = doc().get("carrying_labels", {})
	return str(labels.get(carrying, carrying.to_upper()))


static func vault_zone_id() -> String:
	return str(doc().get("vault_zone", "asset_vault"))


static func _container_by_id(container_id: String) -> Dictionary:
	for row in _read("res://data/chests.json").get("chests", []):
		if str(row.get("id", "")) == container_id:
			return row
	for row in doc().get("containers", []):
		if str(row.get("id", "")) == container_id:
			return row
	return {}


static func _grant(session: Dictionary, item_id: String) -> void:
	if typeof(session.get("inventory")) != TYPE_ARRAY:
		session["inventory"] = []
	for row in session["inventory"]:
		if str(row.get("item_id", "")) == item_id:
			row["qty"] = int(row.get("qty", 1)) + 1
			return
	session["inventory"].append({"item_id": item_id, "qty": 1})


static func _push_unique(list: Array, value: String) -> void:
	if value != "" and value not in list:
		list.append(value)


static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed
