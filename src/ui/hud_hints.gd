class_name HudHints
extends RefCounted

## Strings the HUD is allowed to paint for slots, keys, and hover lines.


static func compose(state: Dictionary, ui: Dictionary, facts: Dictionary, bindings: Dictionary) -> Dictionary:
	var tips: Dictionary = ui.get("tooltips", {})
	var slots_ui: Dictionary = ui.get("slots", {})
	var power := str(facts.get("power_id", "strength"))
	var path := str(facts.get("path", "martialist"))
	var circle := int(facts.get("circle", 0))
	var gems: Dictionary = ui.get("power_gem", {})
	var power_label := str(gems.get(power, "PWR"))
	if path != "martialist":
		power_label = "C%d" % circle
	var labels := {
		"attack": "ATTACK",
		"defence": "DEFENCE",
		"runes": "RUNES",
		"wait": "WAIT",
	}
	var actions := ["attack", "defence", "runes", "wait"]
	var action_keys := {
		"attack": "hotbar_attack",
		"defence": "hotbar_power",
		"runes": "hotbar_stance",
		"wait": "hotbar_guard",
	}
	var slots: Array = []
	var lines := {}
	var cycle_key := _key(bindings, "power_cycle")
	for action in actions:
		var key := _key(bindings, str(action_keys[action]))
		var tip_id := "circle" if str(action) == "power_cycle" and path != "martialist" else str(action)
		var filled := _fill(str(tips.get(tip_id, "")), facts, key, cycle_key)
		slots.append({"id": action, "key": key, "label": str(labels[action]), "tip": filled})
		lines[action] = filled
	lines["hp"] = _fill(str(tips.get("hp", "")), facts, "", cycle_key)
	lines["mana"] = _fill(str(tips.get("mana", "MANA {mana}/{mana_max}. Skills spend it.")), facts, "", cycle_key)
	lines["clock"] = _fill(str(tips.get("clock", "")), facts, "", cycle_key)
	lines["gold"] = _fill(str(tips.get("coin", "")), facts, "", cycle_key)
	var vial_key := _key(bindings, "hotbar_item")
	lines["vial"] = _fill(str(tips.get("vial", "")), facts, vial_key, cycle_key)
	return {"lines": lines, "slots": slots, "vial_key": vial_key}


static func _key(bindings: Dictionary, action: String) -> String:
	return SettingsStore.key_name(int(bindings.get(action, 0)))


static func _fill(template: String, facts: Dictionary, key: String, cycle_key: String) -> String:
	var text := template
	text = text.replace("{key}", key)
	text = text.replace("{cycle}", cycle_key)
	for fact_key in facts.keys():
		text = text.replace("{%s}" % str(fact_key), str(facts[fact_key]))
	return text
