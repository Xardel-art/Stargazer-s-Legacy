class_name WorldRules
extends RefCounted

## Economy, travel, stealth, adaptation, inventory chrome, and the status row.


static func _catalog() -> Dictionary:
	if not FileAccess.file_exists("res://data/items.json"):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/items.json"))
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed


static func _item(item_id: String) -> Dictionary:
	var catalog := _catalog()
	for item in catalog.get("items", []):
		if typeof(item) == TYPE_DICTIONARY and str(item.get("id", "")) == InventoryRules.canonical_id(item_id):
			return item
	return {}


static func _number(value) -> bool:
	return typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT


static func item_price(item_id: String) -> int:
	var price = _item(item_id).get("acquisition", {}).get("price_gold", null)
	if not _number(price):
		return 0
	return int(price)


static func sell_price(item_id: String) -> int:
	var price = _item(item_id).get("acquisition", {}).get("sell_gold", null)
	if not _number(price):
		return 0
	return int(price)


static func service_price(service: String, gold: int, balance: Dictionary) -> int:
	if service == "church_shrine":
		return mini(gold, int(balance["economy"]["services"]["church_shrine"]))
	return int(balance["economy"]["services"][service])


static func defeat_fee(gold: int, balance: Dictionary) -> int:
	var cfg: Dictionary = balance["economy"]["defeat_fee"]
	var raw := Formulas.round_half_away(float(gold) * float(cfg["frac"]))
	var fee := clampi(raw, int(cfg["min"]), int(cfg["max"]))
	if bool(cfg["capped_by_gold"]):
		fee = mini(fee, gold)
	return fee


static func rest(kind: String, state: Dictionary, balance: Dictionary) -> Dictionary:
	var next := ProgressRules._clone(state)
	var gold := int(next["gold"])
	var price := service_price("academy_rest" if kind == "dorm" else ("hamlet_inn" if kind == "inn" else "church_shrine"), gold, balance)
	if kind != "shrine" and gold < price:
		next["ok"] = false
		return next
	next["gold"] = gold - price
	var pc: Dictionary = next["party"][0]
	if kind == "dorm" or kind == "inn":
		pc["strain"] = 0
		pc["strain_state"] = "safe"
		pc["shattered_circuits"] = false
		if str(pc["rot"]["tier"]) == "mild":
			pc["rot"]["tier"] = "none"
		next["calendar"]["total_minutes"] = _at_hour(int(next["calendar"]["total_minutes"]), 7)
		next["calendar"]["tod"] = "day"
		pc["breakthrough"]["retry_locked"] = false
		ImmersionRules.ensure_pc(pc)
		var rest_hp := int(ImmersionRules.bonuses(pc).get("rest_hp", 0))
		if rest_hp > 0:
			pc["hp"] = int(pc["hp"]) + rest_hp
		if ImmersionRules.skill_state(pc, "cooking_campcraft").get("unlocked", false):
			ImmersionRules.field_practice(next, "cooking_campcraft")
		if ImmersionRules.skill_state(pc, "aura_tempering").get("unlocked", false):
			ImmersionRules.field_practice(next, "aura_tempering")
		restock(next, balance)
	elif kind == "shrine":
		pc["rot"]["tier"] = "none"
		pc["shattered_circuits"] = false
	next["ok"] = true
	return next


static func _at_hour(total: int, hour: int) -> int:
	var day := int(total / 1440)
	return day * 1440 + hour * 60


static func buy(state: Dictionary, item_id: String, balance: Dictionary) -> Dictionary:
	var next := ProgressRules._clone(state)
	next["ok"] = false
	var item := _item(item_id)
	if item.is_empty() or int(item.get("phase", 1)) != 1:
		return next
	var acq: Dictionary = item.get("acquisition", {})
	var shops: Array = acq.get("shop_ids", [])
	if shops.find("shop_crossroads_apothecary") < 0:
		return next
	if not _number(acq.get("price_gold", null)):
		return next
	var price := ImmersionRules.buy_price(next["party"][0], int(acq["price_gold"]))
	if price < 0 or int(next["gold"]) < price:
		return next
	var stock: Dictionary = next["world"]["shop_stock"]
	if item_id == "flowing_river_pill":
		if int(stock.get(item_id, 0)) <= 0:
			return next
		stock[item_id] = int(stock[item_id]) - 1
	next["gold"] = int(next["gold"]) - price
	_add_item(next, item_id, 1)
	if bool(ImmersionRules.skill_state(next["party"][0], "bartering_guildcraft").get("unlocked", false)):
		ImmersionRules.field_practice(next, "bartering_guildcraft")
	next["ok"] = true
	return next


static func sell(state: Dictionary, item_id: String, _balance: Dictionary) -> Dictionary:
	var next := ProgressRules._clone(state)
	next["ok"] = false
	var price := ImmersionRules.sell_price(next["party"][0], sell_price(item_id))
	if price <= 0 or not _has_item(next, item_id):
		return next
	_take_item(next, item_id, 1)
	next["gold"] = mini(9999, int(next["gold"]) + price)
	if bool(ImmersionRules.skill_state(next["party"][0], "bartering_guildcraft").get("unlocked", false)):
		ImmersionRules.field_practice(next, "bartering_guildcraft")
	next["ok"] = true
	return next


static func use_item(state: Dictionary, item_id: String, in_combat: bool, balance: Dictionary) -> Dictionary:
	var next := ProgressRules._clone(state)
	next["ok"] = false
	if not _has_item(next, item_id):
		return next
	var item := _item(item_id)
	if item.is_empty():
		return next
	var pc: Dictionary = next["party"][0]
	for effect in item.get("effects", []):
		var kind := str(effect.get("type", ""))
		if kind == "cluster_resistance":
			pc["active_effects"] = EffectRules.use_tonic(pc["active_effects"], balance)
		elif kind == "strain_delta":
			pc["strain"] = clampi(int(pc["strain"]) + int(effect.get("delta", 0)), 0, 100)
			pc["breakthrough"]["retry_locked"] = false
		elif kind == "heal_hp_frac":
			var max_hp := Formulas.max_hp(pc["stats"], int(pc["mana"]["level"]), balance) + int(pc.get("bonus_max_hp", 0))
			pc["hp"] = mini(max_hp, int(pc["hp"]) + Formulas.round_half_away(float(max_hp) * float(effect.get("frac", 0))))
		elif kind == "clear_status" and str(effect.get("status", "")) == "shattered_circuits":
			pc["shattered_circuits"] = false
		elif kind == "clear_status" and str(effect.get("status", "")) in ["rot_mild", "rot_severe"]:
			pc["rot"]["tier"] = "none"
	_take_item(next, item_id, 1)
	next["atb_cost"] = EffectRules.item_atb_cost(in_combat, balance)
	next["ok"] = true
	return next


static func shop_goods() -> Array:
	var out: Array = []
	for item in _catalog().get("items", []):
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var acq: Dictionary = item.get("acquisition", {})
		var shops: Array = acq.get("shop_ids", [])
		if shops.find("shop_crossroads_apothecary") < 0:
			continue
		if not _number(acq.get("price_gold", null)):
			continue
		if int(item.get("phase", 1)) != 1:
			continue
		out.append(str(item["id"]))
	return out


static func restock(state: Dictionary, balance: Dictionary) -> void:
	state["world"]["shop_stock"]["flowing_river_pill"] = int(balance["economy"]["flowing_river_stock_per_day"])


static func give_free_tonic(state: Dictionary, balance: Dictionary) -> Dictionary:
	var next := ProgressRules._clone(state)
	if bool(next["flags"].get("tutorial_free_tonic_given", false)):
		return next
	var item_id := str(balance["economy"]["tutorial_free_item"])
	_add_item(next, item_id, int(balance["economy"]["tutorial_free_qty"]))
	if next["belt"]["slots"][0] == null:
		next["belt"]["slots"][0] = item_id
	next["flags"]["tutorial_free_tonic_given"] = true
	return next


static func _has_item(state: Dictionary, item_id: String) -> bool:
	for row in state["inventory"]:
		if str(row["item_id"]) == item_id and int(row["qty"]) > 0:
			return true
	return false


static func _take_item(state: Dictionary, item_id: String, qty: int) -> void:
	var kept: Array = []
	for row in state["inventory"]:
		if str(row["item_id"]) == item_id:
			var left := int(row["qty"]) - qty
			if left > 0:
				row["qty"] = left
				kept.append(row)
		else:
			kept.append(row)
	state["inventory"] = kept


static func _add_item(state: Dictionary, item_id: String, qty: int) -> void:
	for row in state["inventory"]:
		if str(row["item_id"]) == item_id:
			row["qty"] = int(row["qty"]) + qty
			return
	state["inventory"].append({"item_id": item_id, "qty": qty})


static func defeat(state: Dictionary, balance: Dictionary) -> Dictionary:
	var next := ProgressRules._clone(state)
	var fee := defeat_fee(int(next["gold"]), balance)
	next["gold"] = int(next["gold"]) - fee
	next["location"]["mode"] = "exploration"
	next["location"]["overworld_node"] = str(next["location"]["last_hub"])
	var hub := str(next["location"]["last_hub"])
	if hub == "node_academy":
		next["location"]["zone_id"] = "academy_courtyard"
	elif hub == "node_situla":
		next["location"]["zone_id"] = "situla"
	elif hub == "node_sadalsuud":
		next["location"]["zone_id"] = "sadalsuud"
	else:
		next["location"]["zone_id"] = "crossroads"
	var pc: Dictionary = next["party"][0]
	M7Loadout.ensure(pc)
	pc["hp"] = M7Formulas.hp_max(pc["stats"], pc["cores"], M7Data.rules(), M7Cores.passives(pc["cores"])) + int(pc.get("bonus_max_hp", 0))
	pc["mana_reserve_max"] = M7Formulas.mana_max(pc["stats"], pc["cores"], M7Data.rules())
	pc["mana_reserve"] = int(pc["mana_reserve_max"])
	next["combat"] = null
	next["pending_xp"] = 0
	return next


static func gate_open(zone: Dictionary) -> bool:
	for exit_row in zone.get("exits", []):
		if str(exit_row.get("id", "")) == "to_overworld":
			return bool(exit_row.get("always_open", false))
	return false


static func retreat_heart(state: Dictionary) -> Dictionary:
	var next := ProgressRules._clone(state)
	next["location"]["zone_id"] = "verdant_5a_outer"
	next["location"]["mode"] = "exploration"
	next["runtime_density"] = "D1"
	next["alpha_hp_ratio"] = 1.0
	return next


static func accrue_adaptation(state: Dictionary, zone_id: String, seconds: float, balance: Dictionary) -> Dictionary:
	var next := ProgressRules._clone(state)
	var cfg: Dictionary = balance["cluster"]["adaptation"]["verdant"]
	if zone_id != str(cfg["scope_zone_id"]):
		return next
	var times: Dictionary = next["world"]["cluster_time_s"]
	times[zone_id] = float(times.get(zone_id, 0.0)) + seconds
	if float(times[zone_id]) >= float(cfg["realtime_seconds"]):
		_grant_adapt(next, cfg)
	return next


static func extract_adaptation(state: Dictionary, via: String, balance: Dictionary) -> Dictionary:
	var next := ProgressRules._clone(state)
	var cfg: Dictionary = balance["cluster"]["adaptation"]["verdant"]
	if via == str(cfg["alt_requires_clean_extract_via"]) and int(next["world"].get("combat_wins_in_5a", 0)) >= int(cfg["alt_combat_wins_in_5a"]):
		_grant_adapt(next, cfg)
	return next


static func _grant_adapt(state: Dictionary, cfg: Dictionary) -> void:
	if int(state["adaptation"]["verdant"]) >= int(cfg["max_per_cluster"]):
		return
	state["adaptation"]["verdant"] = 1
	state["toast"] = str(cfg["toast"])


static func toast_ok(text: String, balance: Dictionary) -> bool:
	var lines := text.split("\n")
	if lines.size() > int(balance["hud"]["max_toast_lines"]):
		return false
	for line in lines:
		if line.length() > int(balance["hud"]["max_chars_per_line"]):
			return false
	return true


static func vision_tiles(period: String, lit: bool, in_cluster: bool, balance: Dictionary) -> int:
	var stealth: Dictionary = balance["stealth"]
	var tiles := int(stealth["day_cone_tiles"])
	if period == "night" or period == "NIGHT":
		tiles = int(stealth["night_cone_tiles"])
	if lit and not in_cluster and bool(balance["cluster"]["lit_tile_bonus_in_clusters"]) == false:
		if not in_cluster:
			tiles += int(stealth["lit_tile_bonus_tiles"])
	elif lit and not in_cluster:
		tiles += int(stealth["lit_tile_bonus_tiles"])
	return tiles


static func ambush_atb(balance: Dictionary) -> float:
	return float(balance["stealth"]["ambush_atb_bonus_frac"])


static func travel_open(edge: Dictionary, flags: Dictionary) -> bool:
	if edge.has("unlock_flag") and not bool(flags.get(str(edge["unlock_flag"]), false)):
		return false
	return true


static func ambush_chance(edge: Dictionary, first: bool, balance: Dictionary) -> float:
	var pair: Array = [str(edge["from"]), str(edge["to"])]
	if str(pair[0]) > str(pair[1]):
		var swap := str(pair[0])
		pair[0] = str(pair[1])
		pair[1] = swap
	if pair == ["node_academy", "node_crossroads"] and not first:
		return float(balance["road_events"]["academy_crossroads_after_first_crossing"])
	if edge.has("ambush_chance_later") and not first:
		return float(edge["ambush_chance_later"])
	if first:
		return float(edge.get("ambush_chance_first", balance["road_events"]["first_crossing_chance"]))
	return float(edge.get("ambush_chance_later", balance["road_events"]["later_crossing_chance"]))


static func status_row(active: Array, balance: Dictionary) -> Dictionary:
	var order: Array = balance["hud"]["status_priority"]
	var icons: Array = []
	for entry in order:
		if active.has(entry):
			icons.append(entry)
	var cap := int(balance["hud"]["status_icons_max"])
	var overflow := maxi(0, icons.size() - cap)
	if icons.size() > cap:
		icons = icons.slice(0, cap)
	return {"icons": icons, "overflow": overflow}


static func inventory_chrome(mode: String, balance: Dictionary) -> Dictionary:
	var hud: Dictionary = balance["hud"]
	if mode == "combat":
		var drawer: Dictionary = hud["combat_drawer"]
		return {"w": int(drawer["w"]), "h": int(drawer["h"]), "view_only": true, "pause_clock": false, "badge": "COMBAT — VIEW ONLY"}
	var panel: Dictionary = hud["inventory_panel"]
	return {
		"x": int(panel["x"]),
		"y": int(panel["y"]),
		"w": int(panel["w"]),
		"h": int(panel["h"]),
		"view_only": false,
		"pause_clock": true,
		"tabs": ["STATUS", "INV", "ABIL", "SKILL", "QUEST", "TEAM"],
	}


static func ford_reward() -> Dictionary:
	return {"xp": 40, "gold": 24, "items": ["ford_bandit_blade", "manual_heavy_sword"], "flag": "ford_cleared"}


static func clear_ford(state: Dictionary, balance: Dictionary) -> Dictionary:
	var reward := ford_reward()
	var next := ProgressRules.grant_xp(state, int(reward["xp"]), balance)
	next["gold"] = int(next["gold"]) + int(reward["gold"])
	for item_id in reward["items"]:
		_add_item(next, str(item_id), 1)
	next["flags"]["ford_cleared"] = true
	var cleared: Array = next["world"]["encounters_cleared"]
	if cleared.find("enc_ford_bandit_bridge") < 0:
		cleared.append("enc_ford_bandit_bridge")
	return next
