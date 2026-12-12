extends RefCounted

static func run(_balance: Dictionary) -> Array:
	var failed: Array = []
	var output: Array = []
	var root := ProjectSettings.globalize_path("res://")
	var code := OS.execute("python3", [root.path_join("tools/validate_data.py")], output, true)
	if code != 0:
		failed.append("validate_data exit %s %s" % [code, " ".join(output)])
	var items = JSON.parse_string(FileAccess.get_file_as_string("res://data/items.json"))
	var seen := {}
	for item in items["items"]:
		if seen.has(item["id"]):
			failed.append("duplicate item %s" % item["id"])
		seen[item["id"]] = true
	for shop in items["shops"]:
		for stock_id in shop["stock"]:
			if not seen.has(stock_id):
				failed.append("shop ref %s" % stock_id)
	return failed
