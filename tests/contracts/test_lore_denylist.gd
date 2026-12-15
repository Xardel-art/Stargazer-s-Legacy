extends RefCounted

static func run(_balance: Dictionary) -> Array:
	var failed: Array = []
	var deny = JSON.parse_string(FileAccess.get_file_as_string("res://data/lore_denylist.json"))
	var names: Array = deny["profile_only_names"]
	var terms: Array = []
	terms.append_array(deny["profile_only_terms"])
	terms.append_array(deny["forbidden_ui_terms"])
	var pattern := RegEx.new()
	pattern.compile(str(deny["spelling"]["lemegeton_pattern"]))
	var allowed: Array = deny["spelling"]["lemegeton_allowed_exact"]
	var phrases: Array = deny.get("allowed_phrases", [])
	for root in ["res://data", "res://src", "res://ui"]:
		_scan(root, names, terms, pattern, allowed, phrases, failed)
	var flags := FileAccess.get_file_as_string("res://data/optional/xardel_flags.json")
	if flags.find("Uri") < 0 or flags.find("Henry Sinal") < 0:
		failed.append("exempt file lost the optional names")
	var src := FileAccess.get_file_as_string("res://src/m4/creation_catalog.gd")
	if _word(src, "Uri") or _word(src, "Henry Sinal") or _word(src, "Sage"):
		failed.append("catalog source embeds a profile name")
	return failed


static func _scan(path: String, names: Array, terms: Array, pattern: RegEx, allowed: Array, phrases: Array, failed: Array) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return
	for sub in dir.get_directories():
		_scan(path.path_join(sub), names, terms, pattern, allowed, phrases, failed)
	for name in dir.get_files():
		if not name.ends_with(".gd") and not name.ends_with(".json"):
			continue
		var full := path.path_join(name)
		var text := FileAccess.get_file_as_string(full)
		var exempt := full.ends_with("data/optional/xardel_flags.json") or full.ends_with("data/lore_denylist.json")
		if name.ends_with(".json") and not exempt:
			var parsed = JSON.parse_string(text)
			_walk(parsed, full, names, terms, pattern, allowed, phrases, failed)
		elif not exempt:
			var masked := _mask(text, phrases)
			for entry in names:
				if _word(masked, str(entry)):
					failed.append("%s name %s" % [full, entry])
			for entry in terms:
				if _word(masked, str(entry)):
					failed.append("%s term %s" % [full, entry])
			for match in pattern.search_all(text):
				var got := match.get_string()
				if allowed.find(got) < 0:
					failed.append("%s spelling %s" % [full, got])


static func _walk(value, path: String, names: Array, terms: Array, pattern: RegEx, allowed: Array, phrases: Array, failed: Array) -> void:
	if typeof(value) == TYPE_DICTIONARY:
		for key in value.keys():
			var name := str(key)
			if name in ["forbiddenTerms", "forbidden_ui_terms", "profile_only_names", "profile_only_terms", "disabledTechniques", "lemegeton_pattern", "lemegeton_allowed_exact", "allowed_phrases"]:
				continue
			if name in ["year", "year_sc", "yearPresent", "start_year"] and typeof(value[key]) == TYPE_FLOAT and int(value[key]) > 1017:
				failed.append("%s year" % path)
			_walk(value[key], path, names, terms, pattern, allowed, phrases, failed)
	elif typeof(value) == TYPE_ARRAY:
		for entry in value:
			_walk(entry, path, names, terms, pattern, allowed, phrases, failed)
	elif typeof(value) == TYPE_STRING:
		var masked := _mask(value, phrases)
		for entry in names:
			if _word(masked, str(entry)):
				failed.append("%s name %s" % [path, entry])
		for entry in terms:
			if _word(masked, str(entry)):
				failed.append("%s term %s" % [path, entry])
		for match in pattern.search_all(value):
			var got := match.get_string()
			if allowed.find(got) < 0:
				failed.append("%s spelling %s" % [path, got])


static func _mask(text: String, phrases: Array) -> String:
	var masked := text
	for phrase in phrases:
		var token := str(phrase)
		if token == "":
			continue
		var blank := ""
		for _i in token.length():
			blank += " "
		masked = masked.replace(token, blank)
	return masked


static func _word(text: String, word: String) -> bool:
	var start := 0
	while true:
		var at := text.find(word, start)
		if at < 0:
			return false
		var before := "" if at == 0 else text.substr(at - 1, 1)
		var after_at := at + word.length()
		var after := "" if after_at >= text.length() else text.substr(after_at, 1)
		if not _is_word(before) and not _is_word(after):
			return true
		start = at + 1
	return false


static func _is_word(ch: String) -> bool:
	if ch == "":
		return false
	return ch == "_" or (ch >= "0" and ch <= "9") or (ch >= "A" and ch <= "Z") or (ch >= "a" and ch <= "z")
