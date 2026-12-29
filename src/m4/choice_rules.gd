class_name ChoiceRules
extends RefCounted

## Story choices. Deltas stay in data; the UI never prints the numbers.


static func doc() -> Dictionary:
	return _read("res://data/aquarius/choices.json")


static func scene(scene_id: String) -> Dictionary:
	for row in doc().get("scenes", []):
		if str(row.get("id", "")) == scene_id:
			return row
	return {}


static func already_chosen(session: Dictionary, scene_id: String) -> bool:
	MoralityRules.ensure(session)
	for row in session["world"]["choice_log"]:
		if str(row.get("scene", "")) == scene_id:
			return true
	return false


static func prompt_lines(session: Dictionary, scene_id: String) -> Array:
	var row := scene(scene_id)
	if row.is_empty():
		return []
	var lines: Array = [str(row.get("speaker", "You"))]
	var prompt := str(row.get("prompt", ""))
	var flavor := MoralityRules.line_for(session, str(row.get("flavor_key", "")))
	if flavor != "":
		lines.append(flavor)
	if prompt != "":
		lines.append(prompt)
	return lines


static func option_labels(scene_id: String) -> Array:
	var out: Array = []
	for option in scene(scene_id).get("options", []):
		out.append(str(option.get("label", "")))
	return out


static func apply(session: Dictionary, scene_id: String, index: int) -> Dictionary:
	MoralityRules.ensure(session)
	var row := scene(scene_id)
	var options: Array = row.get("options", [])
	if index < 0 or index >= options.size():
		return {"ok": false}
	if already_chosen(session, scene_id):
		return {"ok": false, "reason": "done"}
	var option: Dictionary = options[index]
	var delta := int(option.get("morality", 0))
	MoralityRules.shift(session, delta)
	session["world"]["choice_log"].append({
		"scene": scene_id,
		"option": str(option.get("id", index)),
		"morality": MoralityRules.value(session),
	})
	MoralityRules.apply_example_effects(session)
	var reply := str(option.get("reply", ""))
	var band_reply := str(option.get("reply_%s" % MoralityRules.band(session), ""))
	if band_reply != "":
		reply = band_reply
	return {
		"ok": true,
		"reply": reply,
		"speaker": str(row.get("speaker", "You")),
		"band": MoralityRules.band(session),
	}


static func due_scene(session: Dictionary, trigger: String) -> String:
	for row in doc().get("scenes", []):
		if str(row.get("trigger", "")) != trigger:
			continue
		var scene_id := str(row.get("id", ""))
		if already_chosen(session, scene_id):
			continue
		if not _stage_ok(session, row):
			continue
		return scene_id
	return ""


static func _stage_ok(session: Dictionary, row: Dictionary) -> bool:
	var need := str(row.get("stage", ""))
	if need == "":
		return true
	if bool(session.get("world", {}).get("skipped_prologue", false)) and need == "situla":
		return false
	return PrologueRules.stage(session) == need


static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed
