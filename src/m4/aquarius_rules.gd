class_name AquariusRules
extends RefCounted

## Aquarius world-state, map discovery, and Skyrim-style fast travel.


static func kingdoms() -> Array:
	return _read("res://data/aquarius/kingdoms.json").get("kingdoms", [])


static func kingdom(kingdom_id: String) -> Dictionary:
	for row in kingdoms():
		if str(row.get("id", "")) == kingdom_id:
			return row
	return {}


static func default_kingdom() -> String:
	return str(_read("res://data/aquarius/kingdoms.json").get("default_kingdom", "aquarius"))


static func map_doc() -> Dictionary:
	return _read("res://data/aquarius/map.json")


static func dialogue() -> Dictionary:
	return _read("res://data/aquarius/dialogue.json")


static func areas() -> Array:
	return map_doc().get("areas", [])


static func area(area_id: String) -> Dictionary:
	for row in areas():
		if str(row.get("id", "")) == area_id:
			return row
	return {}


static func area_for_zone(zone_id: String) -> Dictionary:
	for row in areas():
		if str(row.get("zone_id", "")) == zone_id:
			return row
	if zone_id.begins_with("saint_caelum"):
		return area("saint_caelum")
	return {}


static func is_aquarius_zone(zone_id: String) -> bool:
	return zone_id in ["situla", "sadalsuud", "reed_flats", "canal_road", "saint_caelum", "saint_caelum_woods", "saint_caelum_garden"] or is_interior(zone_id)


static func is_interior(zone_id: String) -> bool:
	if zone_id.ends_with("_interior"):
		return true
	return zone_id in [
		"situla_elder_cottage",
		"situla_sluicewright_shop",
		"situla_tea_hearth",
		"situla_herbalist_hut",
		"situla_reedborn_shed",
		"saint_caelum_chapel",
		"saint_caelum_dormitory",
	]


static func buildings() -> Array:
	return _read("res://data/aquarius/buildings.json").get("buildings", [])


static func buildings_on(zone_id: String) -> Array:
	var out: Array = []
	for row in buildings():
		if str(row.get("exterior_zone", "")) == zone_id:
			out.append(row)
	return out


static func building_at_door(zone_id: String, cell: Vector2i) -> Dictionary:
	for row in buildings_on(zone_id):
		if int(row.get("door_x", -1)) == cell.x and int(row.get("door_y", -1)) == cell.y:
			return row
	return {}


static func building_for_interior(zone_id: String) -> Dictionary:
	for row in buildings():
		if str(row.get("interior_zone", "")) == zone_id:
			return row
	return {}


static func ensure(session: Dictionary) -> void:
	if session.is_empty():
		return
	if typeof(session.get("world")) != TYPE_DICTIONARY:
		session["world"] = {}
	var world: Dictionary = session["world"]
	if not world.has("starting_kingdom"):
		world["starting_kingdom"] = default_kingdom()
	if not world.has("aquarius_resolution"):
		world["aquarius_resolution"] = ""
	if not world.has("drying_locks"):
		world["drying_locks"] = "none"
	if typeof(world.get("discovered_areas")) != TYPE_ARRAY:
		world["discovered_areas"] = []
	if typeof(world.get("marked_areas")) != TYPE_ARRAY:
		world["marked_areas"] = []
	if typeof(world.get("interior_return")) != TYPE_DICTIONARY:
		world["interior_return"] = {}
	if reveal_all():
		for row in areas():
			_push_unique(world["marked_areas"], str(row["id"]))
			_push_unique(world["discovered_areas"], str(row["id"]))


static func reveal_all() -> bool:
	if is_instance_valid(Game):
		return bool(Game.dev_auto_mark_all_areas) or bool(Game.dev_reveal_all_map_locations)
	return bool(map_doc().get("dev_auto_mark_all_areas", true))


static func visit(session: Dictionary, zone_id: String) -> void:
	ensure(session)
	var row := area_for_zone(zone_id)
	if row.is_empty():
		return
	_push_unique(session["world"]["discovered_areas"], str(row["id"]))


static func mark(session: Dictionary, area_id: String) -> void:
	ensure(session)
	_push_unique(session["world"]["marked_areas"], area_id)


static func discovered(session: Dictionary, area_id: String) -> bool:
	ensure(session)
	if reveal_all():
		return true
	var world: Dictionary = session["world"]
	return area_id in world["discovered_areas"] or area_id in world["marked_areas"]


static func can_fast_travel(session: Dictionary, area_id: String) -> bool:
	var row := area(area_id)
	if row.is_empty() or not bool(row.get("playable", false)):
		return false
	if str(row.get("zone_id", "")) == "":
		return false
	return discovered(session, area_id)


static func star_settlements() -> Array:
	return map_doc().get("star_settlements", [])


static func settlement_lore(area_id: String) -> String:
	return str(map_doc().get("settlement_lore", {}).get(area_id, ""))


static func road_sealed_note() -> String:
	return "ROAD SEALED / COMING NEXT"


static func resolution(session: Dictionary) -> String:
	ensure(session)
	return str(session["world"].get("aquarius_resolution", ""))


static func set_resolution(session: Dictionary, flag: String) -> bool:
	if flag not in ["free_sluices", "brass_steam_locks", "seal_high_cisterns"]:
		return false
	ensure(session)
	session["world"]["aquarius_resolution"] = flag
	session["world"]["drying_locks"] = "resolved"
	return true


static func start_quest(session: Dictionary) -> void:
	ensure(session)
	if str(session["world"].get("drying_locks", "none")) == "none":
		session["world"]["drying_locks"] = "started"


static func mark_flats_cleared(session: Dictionary) -> void:
	ensure(session)
	if str(session["world"].get("drying_locks", "none")) in ["none", "started"]:
		session["world"]["drying_locks"] = "flats_cleared"
	var cleared: Array = session["world"].get("encounters_cleared", [])
	if "enc_reed_flats" not in cleared:
		cleared.append("enc_reed_flats")
	session["world"]["encounters_cleared"] = cleared


static func flats_cleared(session: Dictionary) -> bool:
	ensure(session)
	if "enc_reed_flats" in session["world"].get("encounters_cleared", []):
		return true
	return str(session["world"].get("drying_locks", "")) in ["flats_cleared", "resolved"]


static func npc_lines(role: String, session: Dictionary) -> Array:
	var npcs: Dictionary = dialogue().get("npcs", {})
	var doc: Dictionary = npcs.get(role, {})
	if doc.is_empty():
		return ["..."]
	var key := "idle"
	var resolved := resolution(session)
	if resolved != "":
		key = resolved
	elif str(session.get("world", {}).get("drying_locks", "none")) != "none":
		key = "quest"
	var lines: Array = doc.get(key, doc.get("idle", ["..."]))
	var named: Array = [str(doc.get("name", role))]
	for line in lines:
		named.append(str(line))
	return named


static func resolution_label(flag: String) -> String:
	return str(dialogue().get("resolutions", {}).get(flag, flag))


static func water_tint(session: Dictionary) -> Color:
	match resolution(session):
		"free_sluices":
			return Color(0.72, 1.0, 1.0, 1)
		"brass_steam_locks":
			return Color(0.82, 0.94, 1.0, 1)
		"seal_high_cisterns":
			return Color(0.55, 0.62, 0.58, 1)
		_:
			return Color(0.78, 0.86, 0.9, 1)


static func extra_lamps(zone_id: String, session: Dictionary) -> Array[Vector2i]:
	if resolution(session) != "brass_steam_locks":
		return []
	if zone_id == "situla":
		return [Vector2i(28, 18), Vector2i(34, 18)]
	if zone_id == "sadalsuud":
		return [Vector2i(10, 18), Vector2i(20, 18), Vector2i(16, 11)]
	return []


static func extra_props(zone_id: String, session: Dictionary) -> Array:
	if zone_id != "situla":
		return []
	match resolution(session):
		"free_sluices":
			return [{"x": 18, "y": 23, "kind": "crate"}]
		"brass_steam_locks":
			return [{"x": 30, "y": 18, "kind": "crate"}, {"x": 33, "y": 18, "kind": "crate"}]
		"seal_high_cisterns":
			return [{"x": 16, "y": 15, "kind": "crate"}]
		_:
			return []


static func extra_wardens(zone_id: String, session: Dictionary) -> Array:
	if resolution(session) != "seal_high_cisterns":
		return []
	if zone_id == "situla":
		return []
	if zone_id == "sadalsuud":
		return [{"x": 14, "y": 24, "role": "warden"}, {"x": 18, "y": 20, "role": "warden"}]
	return []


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
