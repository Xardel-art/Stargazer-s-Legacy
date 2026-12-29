class_name SaveCodec
extends RefCounted

## Save v2. Derived values are omitted. Version 3 and mid-fight writes fail.


static func migrate_save(doc: Dictionary) -> Dictionary:
	var version := int(doc.get("version", 0))
	if version > 2:
		return {"ok": false, "error": "unsupported_save_version"}
	if version == 2:
		return accept_loaded(doc)
	return {"ok": true, "save": _from_v1(doc)}


static func save_document(state: Dictionary) -> Dictionary:
	var mode := str(state.get("location", {}).get("mode", "exploration"))
	if mode == "combat" or str(state.get("runtime_mode", "")) == "combat":
		return {"ok": false, "error": "no_midfight_save"}
	var doc := _project(state)
	doc["combat"] = null
	doc["version"] = 2
	return {"ok": true, "save": doc}


static func accept_loaded(doc: Dictionary) -> Dictionary:
	if int(doc.get("version", 0)) != 2:
		return {"ok": false, "error": "version"}
	var party = doc.get("party")
	if typeof(party) != TYPE_ARRAY or party.is_empty() or typeof(party[0]) != TYPE_DICTIONARY:
		return {"ok": false, "error": "party"}
	var pc: Dictionary = party[0]
	if typeof(pc.get("mana")) != TYPE_DICTIONARY or typeof(pc.get("stats")) != TYPE_DICTIONARY:
		return {"ok": false, "error": "pc"}
	var coerced = _coerce(doc)
	var save := _blank()
	_overlay(save, coerced)
	var merged_pc := _blank_pc()
	_overlay(merged_pc, coerced["party"][0])
	merged_pc["crests"] = []
	if typeof(coerced["party"][0].get("immersion")) == TYPE_DICTIONARY:
		merged_pc["immersion"] = _plain(coerced["party"][0]["immersion"])
	ImmersionRules.ensure_pc(merged_pc)
	save["party"] = [merged_pc]
	save["version"] = 2
	save["combat"] = null
	if typeof(coerced.get("world")) == TYPE_DICTIONARY:
		var incoming: Dictionary = coerced["world"]
		if typeof(incoming.get("plants")) == TYPE_DICTIONARY:
			save["world"]["plants"] = _plants_from(incoming["plants"])
	_migrate_item_ids(save)
	return {"ok": true, "save": save}


static func canonical_item_id(item_id: String) -> String:
	return InventoryRules.canonical_id(item_id)


static func _migrate_item_ids(save: Dictionary) -> void:
	if typeof(save.get("inventory")) == TYPE_ARRAY:
		for row in save["inventory"]:
			if typeof(row) == TYPE_DICTIONARY and row.has("item_id"):
				row["item_id"] = canonical_item_id(str(row["item_id"]))
			elif typeof(row) == TYPE_DICTIONARY and row.has("id"):
				row["id"] = canonical_item_id(str(row["id"]))
	if typeof(save.get("belt")) == TYPE_DICTIONARY:
		var slots: Array = save["belt"].get("slots", [])
		for i in slots.size():
			if slots[i] != null:
				slots[i] = canonical_item_id(str(slots[i]))
		save["belt"]["slots"] = slots
	if typeof(save.get("world")) == TYPE_DICTIONARY and typeof(save["world"].get("shop_stock")) == TYPE_DICTIONARY:
		var stock: Dictionary = save["world"]["shop_stock"]
		var next := {}
		for key in stock.keys():
			next[canonical_item_id(str(key))] = stock[key]
		save["world"]["shop_stock"] = next
	if typeof(save.get("party")) == TYPE_ARRAY and not save["party"].is_empty():
		var pc: Dictionary = save["party"][0]
		if typeof(pc.get("loadout")) == TYPE_DICTIONARY and pc["loadout"].get("weapon") != null:
			pc["loadout"]["weapon"] = canonical_item_id(str(pc["loadout"]["weapon"]))
		if typeof(pc.get("active_effects")) == TYPE_ARRAY:
			for effect in pc["active_effects"]:
				if typeof(effect) == TYPE_DICTIONARY and effect.has("source_item_id"):
					effect["source_item_id"] = canonical_item_id(str(effect["source_item_id"]))
		if typeof(pc.get("hotbar")) == TYPE_ARRAY:
			var bar: Array = pc["hotbar"]
			for i in bar.size():
				var token := str(bar[i])
				if token.begins_with("item_") or token == "academy_sword" or token == "item_academy_sword":
					bar[i] = canonical_item_id(token)
			pc["hotbar"] = bar


static func _overlay(base: Dictionary, incoming: Dictionary) -> void:
	for key in base.keys():
		if not incoming.has(key):
			continue
		var left = base[key]
		var right = incoming[key]
		if typeof(left) == TYPE_DICTIONARY and typeof(right) == TYPE_DICTIONARY:
			_overlay(left, right)
		elif right == null or left == null or typeof(left) == typeof(right):
			base[key] = right


static func load_document(doc: Dictionary) -> Dictionary:
	var parsed = JSON.parse_string(JSON.stringify(doc))
	var coerced: Dictionary = _coerce(parsed)
	_migrate_item_ids(coerced)
	return coerced


static func roundtrip(state: Dictionary) -> Dictionary:
	var saved := save_document(state)
	if not bool(saved["ok"]):
		return saved
	return {"ok": true, "save": load_document(saved["save"])}


static func _from_v1(doc: Dictionary) -> Dictionary:
	var save := _blank()
	save["migrated_from"] = 1
	save["gold"] = int(doc.get("gold", save["gold"]))
	save["rng_seed"] = int(doc.get("rng_seed", save["rng_seed"]))
	if typeof(doc.get("calendar")) == TYPE_DICTIONARY:
		var calendar: Dictionary = doc["calendar"]
		if calendar.has("total_minutes"):
			save["calendar"]["total_minutes"] = int(calendar["total_minutes"])
		elif calendar.has("hour"):
			save["calendar"]["total_minutes"] = int(calendar["hour"]) * 60 + int(calendar.get("minute", 0))
		var tod := str(calendar.get("tod", "day")).to_lower()
		if tod in ["dawn", "day", "dusk", "night"]:
			save["calendar"]["tod"] = tod
	var flags: Dictionary = doc.get("flags", {})
	save["flags"]["lv9_wall_broken"] = bool(flags.get("lv9_wall_broken", false))
	save["flags"]["alpha_cleared"] = bool(flags.get("alpha_cleared", flags.get("verdant_monolith_cleared", false)))
	save["flags"]["void_seen"] = bool(flags.get("void_seen", false))
	save["flags"]["rot_seen"] = bool(flags.get("rot_seen", false))
	save["flags"]["ford_cleared"] = bool(flags.get("ford_cleared", false))
	var party = doc.get("party", [])
	if typeof(party) == TYPE_ARRAY and not party.is_empty() and typeof(party[0]) == TYPE_DICTIONARY:
		var old: Dictionary = party[0]
		var pc: Dictionary = save["party"][0]
		if typeof(old.get("stats")) == TYPE_DICTIONARY:
			pc["stats"] = old["stats"].duplicate()
		if typeof(old.get("mana")) == TYPE_DICTIONARY:
			for key in old["mana"].keys():
				if pc["mana"].has(key):
					pc["mana"][key] = old["mana"][key]
		if old.has("hp"):
			pc["hp"] = int(old["hp"])
		if old.has("strain"):
			pc["strain"] = int(old["strain"])
		var strain_state := str(old.get("strain_state", "safe"))
		pc["strain_state"] = strain_state if strain_state in ["safe", "overload", "rot"] else "safe"
		pc["rot"]["tier"] = "mild" if pc["strain_state"] == "rot" else "none"
		var mapped := _map_trait(old.get("traits", []))
		if mapped != "":
			pc["traits"] = [mapped]
		var path := str(pc["mana"].get("path", "martialist"))
		if not old.get("mana", {}).has("circle"):
			pc["mana"]["circle"] = 1 if path == "mage" else 0
		pc["methods"]["equipped_id"] = "method_basic_sword"
	elif typeof(party) == TYPE_ARRAY and not party.is_empty():
		save["party"][0]["instance_id"] = str(party[0])
	ImmersionRules.ensure_pc(save["party"][0])
	return save


static func _map_trait(traits) -> String:
	var table := {
		"trait_gungnir_minor": "trait_far_sight",
		"trait_hephaistos_minor": "trait_forged_body",
		"trait_far_sight": "trait_far_sight",
		"trait_forged_body": "trait_forged_body",
		"trait_mana_reader": "trait_mana_reader",
		"trait_wanderer": "trait_wanderer",
	}
	if typeof(traits) != TYPE_ARRAY:
		return ""
	for entry in traits:
		var key := str(entry)
		if table.has(key):
			return str(table[key])
	return ""


static func _project(state: Dictionary) -> Dictionary:
	var save := _blank()
	save["slot"] = int(state.get("slot", 0))
	save["rng_seed"] = int(state.get("rng_seed", save["rng_seed"]))
	save["gold"] = int(state.get("gold", 0))
	save["explore_tick_accum_s"] = float(state.get("explore_tick_accum_s", 0))
	save["tutorial_seen"] = (state.get("tutorial_seen", []) as Array).duplicate()
	if typeof(state.get("calendar")) == TYPE_DICTIONARY:
		save["calendar"] = state["calendar"].duplicate()
	if typeof(state.get("location")) == TYPE_DICTIONARY:
		save["location"] = state["location"].duplicate()
		save["location"]["mode"] = "exploration" if str(save["location"]["mode"]) == "combat" else save["location"]["mode"]
	if typeof(state.get("flags")) == TYPE_DICTIONARY:
		for key in save["flags"].keys():
			if state["flags"].has(key):
				save["flags"][key] = state["flags"][key]
	if typeof(state.get("adaptation")) == TYPE_DICTIONARY:
		save["adaptation"]["verdant"] = int(state["adaptation"].get("verdant", 0))
	if typeof(state.get("world")) == TYPE_DICTIONARY:
		for key in save["world"].keys():
			if state["world"].has(key):
				save["world"][key] = _plain(state["world"][key])
	if typeof(state.get("inventory")) == TYPE_ARRAY:
		save["inventory"] = _plain(state["inventory"])
	if typeof(state.get("belt")) == TYPE_DICTIONARY:
		save["belt"] = _plain(state["belt"])
	if typeof(state.get("party")) == TYPE_ARRAY and not state["party"].is_empty():
		save["party"] = [_project_pc(state["party"][0])]
	save["combat"] = null
	return save


static func _project_pc(pc: Dictionary) -> Dictionary:
	var out: Dictionary = _blank()["party"][0]
	for key in out.keys():
		if pc.has(key):
			out[key] = _plain(pc[key])
	out["crests"] = []
	return out


static func _plants_from(raw: Dictionary) -> Dictionary:
	var picked := {}
	var daily := {}
	if typeof(raw.get("picked")) == TYPE_DICTIONARY:
		for key in raw["picked"].keys():
			picked[str(key)] = int(raw["picked"][key])
	if typeof(raw.get("daily")) == TYPE_DICTIONARY:
		for key in raw["daily"].keys():
			var row = raw["daily"][key]
			if typeof(row) != TYPE_DICTIONARY:
				continue
			daily[str(key)] = {"day": int(row.get("day", 0)), "count": int(row.get("count", 0))}
	return {"picked": picked, "daily": daily}


static func _plain(value):
	if typeof(value) == TYPE_DICTIONARY:
		var out := {}
		for key in value.keys():
			out[key] = _plain(value[key])
		return out
	if typeof(value) == TYPE_ARRAY:
		var out: Array = []
		for entry in value:
			out.append(_plain(entry))
		return out
	return value


static func _coerce(value):
	if typeof(value) == TYPE_FLOAT:
		if is_equal_approx(value, floor(value)):
			return int(value)
		return value
	if typeof(value) == TYPE_DICTIONARY:
		var out := {}
		for key in value.keys():
			out[key] = _coerce(value[key])
		return out
	if typeof(value) == TYPE_ARRAY:
		var out: Array = []
		for entry in value:
			out.append(_coerce(entry))
		return out
	return value


static func _blank() -> Dictionary:
	return {
		"version": 2,
		"migrated_from": null,
		"slot": 0,
		"rng_seed": 1017,
		"calendar": {"year": 1017, "total_minutes": 600, "tod": "day"},
		"location": {
			"mode": "exploration",
			"overworld_node": "node_academy",
			"zone_id": "academy_courtyard",
			"cell": [4, 4],
			"facing": "se",
			"last_hub": "node_academy",
		},
		"explore_tick_accum_s": 0,
		"party": [_blank_pc()],
		"gold": 50,
		"inventory": [],
		"belt": {"slots": [null, null, null], "selected": 0},
		"flags": {
			"taught_rps": false,
			"lv9_wall_broken": false,
			"alpha_cleared": false,
			"void_seen": false,
			"rot_seen": false,
			"ford_cleared": false,
			"reed_flats_cleared": false,
			"situla_wolf_cleared": false,
			"stream_shrine_attuned": false,
			"tutorial_free_tonic_given": false,
			"rumors": [],
		},
		"adaptation": {"verdant": 0},
		"world": {
			"encounters_cleared": [],
			"respawn_at_total_minutes": {},
			"shop_stock": {},
			"cluster_time_s": {},
			"combat_wins_in_5a": 0,
			"plants": {"picked": {}, "daily": {}},
			"starting_kingdom": "aquarius",
			"aquarius_resolution": "",
			"drying_locks": "none",
			"discovered_areas": [],
			"marked_areas": [],
			"interior_return": {},
			"prologue_stage": "none",
			"prologue_age": 18,
			"prologue_name": "",
			"prologue_look": "",
			"prologue_leaning": "",
			"prologue_weapons": [],
			"prologue_runes": [],
			"prologue_combo": false,
			"parish_ruined": false,
			"firewood_gathered": false,
			"medallion_found": false,
			"ashes_quest": "none",
			"cinderella_missing": false,
			"skipped_prologue": false,
			"prologue_created": false,
			"prologue_hair_style": "SHORT",
			"prologue_hair_color": "INK",
			"prologue_skin": "WARM",
			"prologue_tunic": "PARISH LINEN",
			"journal_steps": [],
			"journal_entries": [],
			"dialogue_topics": [],
			"disposition": {},
			"carrying": "",
			"firewood_count": 0,
			"v1_met": [],
			"v4_spoken": [],
			"chore_water": false,
			"chore_chapel": false,
			"chore_herbs": false,
			"willow_secret": false,
			"kindness_done": false,
			"slates_held": 0,
			"tracker_hidden": false,
			"loaf_taken": false,
			"aftermath_intro_seen": false,
			"debug_vault": false,
			"looted_containers": [],
			"stolen_ids": [],
			"morality": 8,
			"choice_log": [],
			"morality_flags": [],
		},
		"tutorial_seen": [],
		"cultivation": null,
		"combat": null,
	}


static func _blank_pc() -> Dictionary:
	return {
		"instance_id": "pc_1",
		"display_name": "",
		"species": "human",
		"stats": {"str": 7, "con": 6, "dex": 6, "int": 4, "luk": 5},
		"mana": {
			"level": 4,
			"xp": 0,
			"stream_pct": 5,
			"stream_xp": 125,
			"path": "martialist",
			"circle": 0,
			"lower_core_open": false,
			"imbued": [],
			"learned_attributes": [],
		},
		"hp": 100,
		"strain": 0,
		"strain_state": "safe",
		"rot": {"tier": "none"},
		"void": {"seen": false, "active": false, "turns_left": 0, "available": false},
		"shattered_circuits": false,
		"traits": ["trait_forged_body"],
		"crests": [],
		"methods": {"equipped_id": "method_basic_sword", "learned": [{"method_id": "method_basic_sword", "uses": 0, "pips": 0}]},
		"weapon_arts": {"equipped_id": null, "active_stance": null, "learned": []},
		"active_power": "strength",
		"active_effects": [],
		"cooldowns": {},
		"pill_state": {"toxicity": null, "tolerance": {}},
		"breakthrough": {
			"lv9_wall_broken": false,
			"attempts": 0,
			"pity_bonus": 0,
			"stream_shrine_attempts": 0,
			"stream_walls_broken_pct": [],
			"unspent_attribute_points": 0,
			"unlocked_power_tier": "novice",
		},
		"loadout": {"weapon": null},
		"hotbar": ["method_basic_sword", "power_cycle", "stance_0", "tech_guard", "belt"],
		"bonus_max_hp": 0,
		"knowledge": 0,
		"cores": {"lower": 0, "middle": 0, "upper": 0, "lower_xp": 0, "middle_xp": 0, "upper_xp": 0, "banked_xp": 0, "resonance_i": false, "resonance_ii": false},
		"mana_reserve": 0,
		"mana_reserve_max": 0,
		"weapons": [],
		"equipped_weapon": "sword",
		"armour": "medium_light",
		"shield": "none",
		"runes": [],
		"combinations": [],
		"talismans": [],
		"m7_arts": [],
		"m7_ready": false,
		"mastery": 0.0,
		"mastery_combat": 0.0,
		"learned_skill_ids": [],
		"known_methods": ["method_basic_sword"],
		"main_method_id": "method_basic_sword",
		"immersion": {},
	}
