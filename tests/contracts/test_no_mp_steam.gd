extends RefCounted

static func run(balance: Dictionary) -> Array:
	var failed: Array = []
	var files: Array = []
	_collect("res://data", files)
	for path in files:
		var text := FileAccess.get_file_as_string(path)
		var parsed = JSON.parse_string(text)
		_keys(parsed, path, failed)
	var hud := FileAccess.get_file_as_string("res://src/ui/hud.gd")
	for banned in ["\"MP\"", "\"Mana Points\"", "\"Steam\"", "\"STRAIN\"", "\"STREAM\""]:
		if hud.find(banned) >= 0:
			failed.append("hud draws %s" % banned)
	if hud.find("MANA") < 0 and FileAccess.get_file_as_string("res://data/strings/en.json").find("\"MANA\"") < 0:
		failed.append("MANA label missing")
	var ui = JSON.parse_string(FileAccess.get_file_as_string("res://data/strings/en.json"))
	var state := {
		"hp": 10, "max_hp": 20, "strain": 0, "stream_pct": 5, "path": "martialist", "circle": 0,
		"gold": 50, "density": "D0", "resistance": 1, "active_power": "strength", "stance": 0,
		"period": "DAY", "clock_display": "10:00", "quick_id": "item_crossroads_tonic", "quick_qty": 1,
	}
	var vm: Dictionary = HudViewModel.build(state, ui, balance)
	var hit := HudViewModel.contains_forbidden(HudViewModel.drawn_strings(vm), vm["forbidden_labels"])
	if hit != "":
		failed.append(hit)
	return failed


static func _collect(path: String, out: Array) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return
	for sub in dir.get_directories():
		_collect(path.path_join(sub), out)
	for name in dir.get_files():
		if name.ends_with(".json"):
			out.append(path.path_join(name))


static func _keys(value, path: String, failed: Array) -> void:
	if typeof(value) == TYPE_DICTIONARY:
		for key in value.keys():
			var name := str(key).to_lower()
			if name == "mp" or name == "steam" or name == "mana_points":
				failed.append("%s key %s" % [path, key])
			_keys(value[key], path, failed)
	elif typeof(value) == TYPE_ARRAY:
		for entry in value:
			_keys(entry, path, failed)
