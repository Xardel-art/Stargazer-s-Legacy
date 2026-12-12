extends Node

var zones := {}
var units := {}
var ui := {}
var lore := {}
var art := {}
var overworld := {}
var new_game := {}
var abilities := {}
var items := {}
var encounters := {}


func _init() -> void:
	new_game = _read("res://data/constants/new_game.json")
	ui = _read("res://data/strings/en.json")
	lore = _read("res://data/constants/lore_strings.json")
	art = _read("res://data/art_manifest.json")
	overworld = _read("res://data/overworld/graph.json")
	_scan("res://data/zones", zones)
	_scan("res://data/units", units)
	_scan("res://data/abilities", abilities)
	_scan("res://data/items", items)
	_scan("res://data/encounters", encounters)


func zone(id: String) -> Dictionary:
	return zones[id]


func unit(id: String) -> Dictionary:
	return units[id]


func ability(id: String) -> Dictionary:
	return abilities.get(id, {})


func item(id: String) -> Dictionary:
	return items.get(id, {})


func encounter(id: String) -> Dictionary:
	return encounters.get(id, {})


func validate_or_die() -> String:
	var errors: Array = []
	var cam: Dictionary = Balance.data["camera"]
	if int(cam["virtual_width"]) != 384 or int(cam["virtual_height"]) != 216:
		errors.append("virtual canvas")
	if int(cam["tile_width"]) != 32 or int(cam["tile_height"]) != 16:
		errors.append("tile size")
	var scales: Array = []
	for entry in cam["allowed_integer_scales"]:
		scales.append(int(entry))
	if scales != [2, 3, 4, 5, 6]:
		errors.append("scales")
	if not zones.has("dummy_room"):
		errors.append("dummy room")
	var files: Array = []
	_collect("res://data", files)
	for path in files:
		ForbiddenScan.walk_keys(_read(path), path, errors)
	if errors.is_empty():
		return ""
	return ", ".join(errors)


func _read(path: String) -> Dictionary:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("JSON missing: %s" % path)
		return {}
	return parsed


func _scan(root: String, into: Dictionary) -> void:
	var files: Array = []
	_collect(root, files)
	for path in files:
		var data := _read(path)
		if data.has("id"):
			into[str(data["id"])] = data


func _collect(path: String, out: Array) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return
	for sub in dir.get_directories():
		_collect(path.path_join(sub), out)
	for file_name in dir.get_files():
		if file_name.ends_with(".json"):
			out.append(path.path_join(file_name))
