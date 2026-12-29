class_name DialogueRules
extends RefCounted

## Morrowind-style topics, disposition, and transcript helpers.


static func doc() -> Dictionary:
	return _read("res://data/aquarius/morrowind.json")


static func ensure(session: Dictionary) -> void:
	if session.is_empty():
		return
	if typeof(session.get("world")) != TYPE_DICTIONARY:
		session["world"] = {}
	var world: Dictionary = session["world"]
	if typeof(world.get("dialogue_topics")) != TYPE_ARRAY:
		world["dialogue_topics"] = []
	if typeof(world.get("disposition")) != TYPE_DICTIONARY:
		world["disposition"] = {}


static func npc(role: String) -> Dictionary:
	var key := role.replace("_child", "_child")
	var npcs: Dictionary = doc().get("npcs", {})
	if npcs.has(role):
		return npcs[role]
	if role == "cinderella_child" and npcs.has("cinderella_child"):
		return npcs["cinderella_child"]
	if npcs.has(role.replace("_child", "")):
		return npcs[role.replace("_child", "")]
	return {}


static func disposition(session: Dictionary, role: String) -> int:
	ensure(session)
	var stored: Dictionary = session["world"]["disposition"]
	if stored.has(role):
		return clampi(int(stored[role]), 0, 100)
	return clampi(int(npc(role).get("disposition", 50)), 0, 100)


static func bump(session: Dictionary, role: String, delta: int) -> void:
	ensure(session)
	session["world"]["disposition"][role] = clampi(disposition(session, role) + delta, 0, 100)


static func greeting(session: Dictionary, role: String) -> String:
	ensure(session)
	var row := npc(role)
	var text := str(row.get("greeting", "Well met."))
	if role == "aldric":
		var flavored := MoralityRules.line_for(session, "aldric_greet")
		if flavored != "":
			text = flavored
	if role == "garret":
		var yard := MoralityRules.line_for(session, "garret_yard")
		if yard != "":
			text = yard
	if PrologueRules.has_medallion(session) and role in ["villager", "cupbearer", "sluicewright", "reedborn", "cisternkin", "shrine_keeper"]:
		text = "%s Wait—that's blackened brass you're carrying. Show me the {blackened medallion} if you want to ask about it." % text
	discover_from_text(session, role, text)
	return text


static func topic_label(topic_id: String) -> String:
	var topics: Dictionary = doc().get("topics", {})
	if topics.has(topic_id):
		return str(topics[topic_id].get("label", topic_id))
	return topic_id.replace("_", " ")


static func resolve_topic(token: String) -> String:
	var needle := token.strip_edges().to_lower()
	var topics: Dictionary = doc().get("topics", {})
	for topic_id in topics.keys():
		var row: Dictionary = topics[topic_id]
		if str(row.get("label", "")).to_lower() == needle or str(topic_id).to_lower() == needle:
			return str(topic_id)
		for key in row.get("keys", []):
			if str(key).to_lower() == needle:
				return str(topic_id)
	return ""


static func npc_knows(role: String, topic_id: String) -> bool:
	var topics: Dictionary = npc(role).get("topics", {})
	return topics.has(topic_id)


static func answer(session: Dictionary, role: String, topic_id: String) -> String:
	ensure(session)
	var topics: Dictionary = npc(role).get("topics", {})
	var text := str(topics.get(topic_id, "I have nothing to say on that."))
	if topic_id == "blackened_medallion" and PrologueRules.has_medallion(session):
		if role == "shrine_keeper":
			text = "That mark is not {Aureate See} work. It shows a crescent over a cracked sun. The See keeps vaults in {Skat}, and the archives in {Sadachbia} may know the stamp."
			QuestRules.mark(session, "ashes_of_the_scorched_moon.shrine", "Shrine-Keeper Olya named Skat and Sadachbia.")
		elif role in ["villager", "cupbearer", "sluicewright", "reedborn", "cisternkin"]:
			text = str(topics.get(topic_id, text))
	discover_from_text(session, role, text)
	_push_unique(session["world"]["dialogue_topics"], topic_id)
	return text


static func discover_from_text(session: Dictionary, role: String, text: String) -> void:
	ensure(session)
	for token in _tokens(text):
		var topic_id := resolve_topic(token)
		if topic_id != "" and npc_knows(role, topic_id):
			_push_unique(session["world"]["dialogue_topics"], topic_id)
	# Always surface a few greeting topics the NPC knows.
	for topic_id in npc(role).get("topics", {}).keys():
		if str(topic_id) in ["saint_caelum", "situla", "latest_rumors", "little_advice", "sadalsuud", "cinderella", "father_aldric", "firewood", "prayer_slates", "warm_loaf"]:
			_push_unique(session["world"]["dialogue_topics"], str(topic_id))


static func visible_topics(session: Dictionary, role: String) -> Array:
	ensure(session)
	var out: Array = []
	for topic_id in session["world"]["dialogue_topics"]:
		if npc_knows(role, str(topic_id)):
			out.append({"id": str(topic_id), "label": topic_label(str(topic_id))})
	if PrologueRules.has_medallion(session) and npc_knows(role, "blackened_medallion"):
		var found := false
		for row in out:
			if str(row.get("id", "")) == "blackened_medallion":
				found = true
		if not found:
			out.append({"id": "blackened_medallion", "label": topic_label("blackened_medallion")})
	return out


static func wheel_options(session: Dictionary, role: String) -> Array:
	ensure(session)
	var out: Array = []
	if role == "narrator":
		out.append({"id": "leave", "label": "Leave"})
		return out
	out.append({"id": "talk", "label": "Talk"})
	var topics: Array = _key_topics(session, role)
	for topic in topics:
		out.append({"id": "topic_%s" % str(topic.get("id", "")), "label": "Ask about %s" % str(topic.get("label", "")), "topic": str(topic.get("id", ""))})
	for svc in services(session, role):
		if out.size() >= 5:
			break
		var sid := str(svc.get("id", ""))
		var kind := "quest" if sid in ["kindness_hint", "trait_talk", "leaning", "firewood", "spar", "train", "willow", "show_medallion"] else "trade"
		var prefix := "Quest: " if kind == "quest" else "Trade: "
		out.append({"id": "svc_%s" % sid, "label": "%s%s" % [prefix, str(svc.get("label", sid))], "kind": kind})
	out.append({"id": "leave", "label": "Leave"})
	return out


static func _key_topics(session: Dictionary, role: String) -> Array:
	var preferred: Array = []
	var stage := PrologueRules.stage(session)
	if role in ["aldric", "cinderella", "cinderella_child"]:
		preferred = ["saint_caelum", "warm_loaf"] if stage == "v1" else ["herb_garden", "situla"]
	elif role == "garret":
		preferred = ["runes", "little_advice"]
	elif role == "shrine_keeper":
		preferred = ["blackened_medallion", "situla"] if PrologueRules.has_medallion(session) else ["situla", "little_advice"]
	elif role in ["sluicewright", "cupbearer"]:
		preferred = ["situla", "blackened_medallion"] if PrologueRules.has_medallion(session) else ["situla", "little_advice"]
	else:
		preferred = ["latest_rumors", "little_advice"]
	var out: Array = []
	for topic_id in preferred:
		if npc_knows(role, str(topic_id)):
			out.append({"id": str(topic_id), "label": topic_label(str(topic_id))})
		if out.size() >= 2:
			break
	if out.size() < 2:
		for topic_id in npc(role).get("topics", {}).keys():
			if out.size() >= 2:
				break
			var already := false
			for row in out:
				if str(row.get("id", "")) == str(topic_id):
					already = true
			if not already:
				out.append({"id": str(topic_id), "label": topic_label(str(topic_id))})
	return out


static func services(session: Dictionary, role: String) -> Array:
	var out: Array = []
	var stage := PrologueRules.stage(session)
	if role in ["aldric"] and stage == "v1":
		if bool(session["world"].get("kindness_done", false)):
			out.append({"id": "trait_talk", "label": "Talk about yourself"})
		else:
			out.append({"id": "kindness_hint", "label": "Ask how to help"})
	if role == "aldric" and stage == "v2" and PrologueRules.chores_complete(session):
		out.append({"id": "leaning", "label": "Choose afternoon"})
	if role == "aldric" and stage == "v4":
		out.append({"id": "firewood", "label": "Go gather firewood"})
	if role == "garret" and stage == "v3":
		out.append({"id": "spar", "label": "Spar / Practice"})
		out.append({"id": "train", "label": "Train skill"})
	if role == "cinderella" and stage == "v2":
		out.append({"id": "willow", "label": "Walk to Willow Creek"})
	if PrologueRules.has_medallion(session) and role in ["shrine_keeper", "villager", "cupbearer", "sluicewright", "reedborn", "cisternkin"]:
		out.append({"id": "show_medallion", "label": "Show Medallion"})
	if role in ["sluicewright", "cupbearer"]:
		out.append({"id": "trade", "label": "Trade / Barter"})
	return out


static func markup_spans(text: String) -> Array:
	var spans: Array = []
	var i := 0
	while i < text.length():
		var open_at := text.find("{", i)
		if open_at < 0:
			spans.append({"text": text.substr(i), "topic": ""})
			break
		if open_at > i:
			spans.append({"text": text.substr(i, open_at - i), "topic": ""})
		var close_at := text.find("}", open_at + 1)
		if close_at < 0:
			spans.append({"text": text.substr(open_at), "topic": ""})
			break
		var inner := text.substr(open_at + 1, close_at - open_at - 1)
		spans.append({"text": inner, "topic": resolve_topic(inner)})
		i = close_at + 1
	return spans


static func plain(text: String) -> String:
	return text.replace("{", "").replace("}", "")


static func _tokens(text: String) -> Array:
	var out: Array = []
	for span in markup_spans(text):
		if str(span.get("topic", "")) != "":
			out.append(str(span.get("text", "")))
	return out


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
