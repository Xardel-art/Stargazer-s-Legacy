class_name HudViewModel
extends RefCounted

## The only dictionary the HUD is allowed to paint from.


static func build(state: Dictionary, ui: Dictionary, balance: Dictionary, bindings: Dictionary = {}) -> Dictionary:
	var strain_value := int(state["strain"])
	var rot_stacks := int(state.get("rot_stacks", 0))
	var strain_state := StrainModel.state_for(strain_value, balance)
	if rot_stacks > 0:
		strain_state = "rot"
	var path := str(state["path"])
	var stream_pct := int(state["stream_pct"])
	var aura := Formulas.aura_state(stream_pct, balance)
	var show_bar := path != "mage"
	var circle := int(state.get("circle", 0))
	var density := str(state["density"])
	var resist := int(state.get("resistance", 0))
	var gap_state := "safe"
	var rank := 0
	if density != "" and density != "D0":
		rank = Resistance.density_rank(density, balance)
		gap_state = str(Resistance.gap(density, resist, balance)["state"])
	var power := str(state["active_power"])
	var gem := str(ui["power_gem"][power]) if ui["power_gem"].has(power) else ""
	var subtitle := str(ui["aura"][aura])
	var gap_label := str(ui["gap"][gap_state]) if ui["gap"].has(gap_state) else gap_state
	if bindings.is_empty():
		bindings = SettingsStore.default_bindings()
	var power_name := str(ui.get("powers", {}).get(power, power))
	var hints := HudHints.compose(state, ui, {
		"current": int(state["hp"]),
		"max": int(state["max_hp"]),
		"value": strain_value,
		"pct": mini(stream_pct, int(balance["phase1_caps"]["stream_pct"])),
		"subtitle": subtitle,
		"cap": int(balance["phase1_caps"]["stream_pct"]),
		"power": power_name,
		"power_id": power,
		"stance": int(state.get("stance", 0)),
		"qty": int(state["quick_qty"]),
		"period": str(state["period"]),
		"clock": str(state["clock_display"]),
		"gold": int(state["gold"]),
		"path": path,
		"circle": circle,
	}, bindings)
	return {
		"hp": {"current": int(state["hp"]), "max": int(state["max_hp"]), "label": str(ui["hp"])},
		"strain": {
			"value": strain_value,
			"state": strain_state,
			"label": str(ui["strain"]),
			"markers": _strain_markers(balance),
		},
		"stream": {
			"pct": mini(stream_pct, int(balance["phase1_caps"]["stream_pct"])),
			"cap": int(balance["phase1_caps"]["stream_pct"]),
			"aura_state": aura,
			"label": str(ui["stream"]),
			"subtitle": subtitle,
			"show_bar": show_bar,
			"circle_label": "C%d" % circle,
		},
		"gold": int(state["gold"]),
		"portrait": {
			"id": str(state.get("portrait_id", "pc")),
			"void_state": bool(state.get("void_state", false)),
			"mana_rot": strain_state == "rot",
			"power": power,
			"power_gem": gem,
		},
		"companion_slots": [null, null],
		"clock": {"period": str(state["period"]), "display": str(state["clock_display"])},
		"quick_item": {"id": str(state["quick_id"]), "qty": int(state["quick_qty"])},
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
		"actions": ["attack", "power_cycle", "stance_toggle", "guard_or_ward", "item"],
		"hints": hints,
		"forbidden_labels": forbidden_label_list(),
		"toast": str(state.get("toast", "")),
	}


static func visible_text(vm: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	out.append(str(vm["hp"]["label"]))
	out.append(str(vm["strain"]["label"]))
	var stream: Dictionary = vm["stream"]
	if bool(stream["show_bar"]):
		out.append(str(stream["label"]))
		out.append(str(stream["subtitle"]))
	else:
		out.append(str(stream["circle_label"]))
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


static func _strain_markers(balance: Dictionary) -> Array:
	var markers: Array = StrainModel.marker_fractions(balance)
	var cap := float(balance["cluster"].get("exploration_strain_cap", 75))
	markers.append(cap / float(balance["strain"]["max"]))
	return markers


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
