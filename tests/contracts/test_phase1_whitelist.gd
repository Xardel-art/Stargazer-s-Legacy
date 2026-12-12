extends RefCounted

static func run(_balance: Dictionary) -> Array:
	var failed: Array = []
	var white = JSON.parse_string(FileAccess.get_file_as_string("res://data/phase1_whitelist.json"))
	var inn: Array = white["IN"]["items"]
	var items = JSON.parse_string(FileAccess.get_file_as_string("res://data/items.json"))
	for shop in items["shops"]:
		for stock_id in shop["stock"]:
			if inn.find(stock_id) < 0:
				failed.append("shop %s" % stock_id)
	for item in items["items"]:
		for effect in item.get("effects", []):
			if str(effect.get("type", "")) == "force_void_state":
				failed.append("void effect")
		if str(item["id"]) == "item_void_pill" and int(item.get("phase", 1)) == 1:
			failed.append("void pill in phase 1")
	var blob := FileAccess.get_file_as_string("res://data/items.json")
	blob += FileAccess.get_file_as_string("res://data/creation_presets.json")
	blob += FileAccess.get_file_as_string("res://data/encounters/enc_ford_bandit_bridge.json")
	if blob.find("item_void_pill") >= 0:
		failed.append("void pill reachable")
	var files: Array = []
	_collect("res://data/units", files)
	for path in files:
		var doc = JSON.parse_string(FileAccess.get_file_as_string(path))
		var mana: Dictionary = doc.get("mana", {})
		if int(mana.get("circle", 0)) > 3:
			failed.append("%s circle" % doc["id"])
		if int(mana.get("stream_pct", 0)) > 79:
			failed.append("%s stream" % doc["id"])
		var tier := str(doc.get("combat", {}).get("power_tier", ""))
		if tier == "expert" or tier == "master":
			failed.append("%s tier" % doc["id"])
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
