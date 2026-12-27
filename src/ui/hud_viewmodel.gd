class_name HudViewModel
extends RefCounted

## The only dictionary the HUD is allowed to paint from.


static func build(state: Dictionary, ui: Dictionary, balance: Dictionary, bindings: Dictionary = {}) -> Dictionary:
	var path := str(state.get("path", "martialist"))
	var density := str(state.get("density", "D0"))
	var resist := int(state.get("resistance", 0))
	var gap_state := "safe"
	var rank := 0
	if density != "" and density != "D0":
		rank = Resistance.density_rank(density, balance)
		gap_state = str(Resistance.gap(density, resist, balance)["state"])
	var power := str(state.get("active_power", "strength"))
	var gem := str(ui.get("power_gem", {}).get(power, ""))
	var gap_label := str(ui.get("gap", {}).get(gap_state, gap_state))
	if bindings.is_empty():
		bindings = SettingsStore.default_bindings()
	var mana_now := int(state.get("mana", state.get("mana_reserve", 0)))
	var mana_cap := int(state.get("mana_max", state.get("mana_reserve_max", mana_now)))
	var hints := HudHints.compose(state, ui, {
		"current": int(state.get("hp", 0)),
		"max": int(state.get("max_hp", 0)),
		"mana": mana_now,
		"mana_max": mana_cap,
		"qty": int(state.get("quick_qty", 0)),
		"period": str(state.get("period", "")),
		"clock": str(state.get("clock_display", "")),
		"gold": int(state.get("gold", 0)),
		"path": path,
		"circle": int(state.get("circle", 0)),
		"power": str(ui.get("powers", {}).get(power, power)),
		"power_id": power,
		"stance": int(state.get("stance", 0)),
	}, bindings)
	return {
		"hp": {"current": int(state.get("hp", 0)), "max": int(state.get("max_hp", 0)), "label": str(ui.get("hp", "HP"))},
		"mana": {
			"current": mana_now,
			"max": mana_cap,
			"label": str(ui.get("mana", "MANA")),
		},
		"gold": int(state.get("gold", 0)),
		"portrait": {
			"id": str(state.get("portrait_id", "pc")),
			"void_state": bool(state.get("void_state", false)),
			"mana_rot": false,
			"power": power,
			"power_gem": gem,
		},
		"companion_slots": [null, null],
		"clock": {"period": str(state.get("period", "")), "display": str(state.get("clock_display", ""))},
		"quick_item": {"id": str(state.get("quick_id", "")), "qty": int(state.get("quick_qty", 0))},
		"cluster_chip": {
			"visible": density != "D0" and density != "",
			"density": density,
			"density_rank": rank,
			"resistance": resist,
			"gap_state": gap_state,
			"gap_label": gap_label,
		},
		"active_power": power,
		"weapon_art_stance": int(state.get("stance", 0)),
		"path": path,
		"actions": ["attack", "defence", "runes", "wait"],
		"hints": hints,
		"forbidden_labels": forbidden_label_list(),
		"toast": str(state.get("toast", "")),
		"era": "",
		"combat": bool(state.get("combat", false)),
		"carrying": str(state.get("carrying", "")),
	}


static func visible_text(vm: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	out.append(str(vm["hp"]["label"]))
	out.append(str(vm["mana"]["label"]))
	out.append(str(vm["gold"]))
	out.append(str(vm["clock"]["period"]))
	out.append(str(vm["clock"]["display"]))
	out.append(str(vm["portrait"]["power_gem"]))
	out.append(str(vm["quick_item"]["qty"]))
	var chip: Dictionary = vm["cluster_chip"]
	if bool(chip["visible"]):
		out.append(str(chip["density"]))
		out.append("R%d" % int(chip["resistance"]))
		out.append(str(chip["gap_label"]))
	if str(vm.get("toast", "")) != "":
		out.append(str(vm["toast"]))
	if str(vm.get("carrying", "")) != "":
		out.append(str(vm["carrying"]))
	return out


static func drawn_strings(vm: Dictionary) -> PackedStringArray:
	var out := visible_text(vm)
	var hints: Dictionary = vm.get("hints", {})
	var lines: Dictionary = hints.get("lines", {})
	for key in lines.keys():
		var text := str(lines[key])
		if text != "":
			out.append(text)
	for slot in hints.get("slots", []):
		out.append(str(slot.get("label", "")))
		out.append(str(slot.get("key", "")))
	if str(hints.get("vial_key", "")) != "":
		out.append(str(hints["vial_key"]))
	return out


static func forbidden_label_list() -> Array:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/lore_denylist.json"))
	if typeof(parsed) != TYPE_DICTIONARY:
		return []
	return parsed.get("forbidden_ui_terms", [])


static func contains_forbidden(text: PackedStringArray, labels: Array) -> String:
	for drawn in text:
		var token := str(drawn)
		for banned in labels:
			if token.find(str(banned)) >= 0:
				return "drawn '%s' contains '%s'" % [token, str(banned)]
		var folded := token.to_lower()
		if folded == "mp" or folded == "steam" or folded == "mana points":
			return "drawn token '%s'" % token
	return ""
