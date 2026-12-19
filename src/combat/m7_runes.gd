class_name M7Runes
extends RefCounted

## Combination rules, INT / Knowledge limits, and discovery.


static func combo_limit(intel: int, knowledge: int, rules: Dictionary) -> int:
	var best := 0
	for row in rules.get("combo_limits", []):
		if intel >= int(row["int"]) and knowledge >= int(row["knowledge"]):
			best = maxi(best, int(row["runes"]))
	return best


static func requirement(rune_count: int, rules: Dictionary) -> Dictionary:
	for row in rules.get("combo_limits", []):
		if int(row["runes"]) == rune_count:
			return {"int": int(row["int"]), "knowledge": int(row["knowledge"])}
	return {"int": 99, "knowledge": 99}


static func valid_set(rune_ids: Array) -> Dictionary:
	if rune_ids.is_empty() or rune_ids.size() > 5:
		return {"ok": false, "reason": "count"}
	var cores := 0
	var seen := {}
	for entry in rune_ids:
		var doc := M7Data.rune(str(entry))
		if doc.is_empty():
			return {"ok": false, "reason": "unknown"}
		var role := str(doc.get("role", ""))
		var key := str(entry)
		if seen.has(key) and role != "modifier":
			return {"ok": false, "reason": "duplicate"}
		seen[key] = int(seen.get(key, 0)) + 1
		if role == "element" or role == "effect":
			cores += 1
	if rune_ids.size() == 1:
		return {"ok": true, "reason": ""}
	if cores == 1:
		return {"ok": true, "reason": ""}
	if cores == 2:
		return {"ok": false, "reason": "hybrid_locked", "hybrid": true}
	return {"ok": false, "reason": "core"}


static func locked_reason(rune_ids: Array, intel: int, knowledge: int, rules: Dictionary) -> String:
	var need := requirement(rune_ids.size(), rules)
	if intel < int(need["int"]) or knowledge < int(need["knowledge"]):
		return "INT %d Knowledge %d" % [int(need["int"]), int(need["knowledge"])]
	return ""


static func discover(known_runes: Array, known_combos: Array, pick: Array, intel: int, knowledge: int, rules: Dictionary) -> Dictionary:
	for rune_id in pick:
		if known_runes.find(str(rune_id)) < 0:
			return {"ok": false, "reason": "unknown_rune", "knowledge": knowledge, "combos": known_combos}
	var check := valid_set(pick)
	if not bool(check.get("ok", false)):
		return {"ok": false, "reason": str(check.get("reason", "invalid")), "knowledge": knowledge, "combos": known_combos}
	if locked_reason(pick, intel, knowledge, rules) != "":
		return {"ok": false, "reason": "limit", "knowledge": knowledge, "combos": known_combos}
	var recipe := M7Data.combination_for(pick)
	if recipe.is_empty():
		return {"ok": false, "reason": "no_recipe", "knowledge": knowledge, "combos": known_combos}
	var combo_id := str(recipe["id"])
	var next: Array = known_combos.duplicate()
	var gained := 0
	if next.find(combo_id) < 0:
		next.append(combo_id)
		gained = int(rules["knowledge"]["per_combo"])
	return {"ok": true, "reason": "", "knowledge": knowledge + gained, "combos": next, "combo_id": combo_id}


static func learn_rune(known_runes: Array, rune_id: String, knowledge: int, rules: Dictionary) -> Dictionary:
	var next: Array = known_runes.duplicate()
	var gained := 0
	if next.find(rune_id) < 0 and not M7Data.rune(rune_id).is_empty():
		next.append(rune_id)
		gained = int(rules["knowledge"]["per_rune"])
	return {"runes": next, "knowledge": knowledge + gained}
