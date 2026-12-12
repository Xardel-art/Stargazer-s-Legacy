class_name AtbCombat
extends RefCounted

## Phase 1 ATB grid. Every tunable is read from balance.json or the unit's ability row.
## TODO(earth_cosign): docs/lore/tiamara_magic_circles_profile.md is not in this repo.
## Mana Reversal therefore uses the existing over-tier Strain floor and unwarded Def_EML.
## TODO(earth_cosign): Weapon Art swing speed has no coefficient. When the stance
## row sets boosts_attack_speed, the fill buff is 1 + eml_bonus / 60 from that row.


const READY := 100.0


static func make_unit(record: Dictionary, cell: Vector2i, side: String, balance: Dictionary) -> Dictionary:
	var stats: Dictionary = record["stats"]
	var mana: Dictionary = record.get("mana", {})
	var combat: Dictionary = record.get("combat", {})
	var level := int(mana.get("level", 1))
	var max_hp := Formulas.max_hp(stats, level, balance)
	var hp := int(record.get("hp", record.get("vitals", {}).get("hp", max_hp)))
	var path := str(mana.get("path", record.get("archetype", "martialist")))
	var circle := int(mana.get("circle", 0))
	var power := ""
	if path == "martialist":
		power = "strength"
		if combat.get("preferred_power") != null and str(combat.get("preferred_power")) != "":
			power = str(combat["preferred_power"])
	var tier := "novice"
	if combat.get("power_tier") != null and str(combat.get("power_tier")) != "":
		tier = str(combat["power_tier"])
	return {
		"id": "%s_%s_%d_%d" % [str(record.get("id", side)), side, cell.x, cell.y],
		"unit_id": str(record.get("id", side)),
		"name": str(record.get("display_name", side)),
		"side": side,
		"path": path,
		"cell": cell,
		"hp": hp,
		"max_hp": max_hp,
		"strain": int(record.get("strain", 0)),
		"rot_stacks": int(record.get("rot_stacks", 0)),
		"shattered": bool(record.get("shattered", false)),
		"stats": stats.duplicate(),
		"mana_level": level,
		"stream_pct": int(mana.get("stream_pct", record.get("stream_pct", 0))),
		"circle": circle,
		"power": power,
		"tier": tier,
		"stance": int(record.get("stance", 0)),
		"stance_eml": int(record.get("stance_eml", 0)),
		"stance_min_stream": int(record.get("stance_min_stream", 0)),
		"stance_cap": int(record.get("stance_cap", 66)),
		"overdrive_spike": int(record.get("overdrive_spike", 0)),
		"boosts_attack_speed": bool(record.get("boosts_attack_speed", false)),
		"overdrive": bool(record.get("overdrive", false)),
		"can_rps": bool(combat.get("can_rps", path == "martialist")),
		"crystal_core_ml": int(mana.get("crystal_core_ml", level)),
		"gauge": float(record.get("gauge", 0.0)),
		"windup": int(record.get("windup", 0)),
		"casting": bool(record.get("casting", false)),
		"cast_target": str(record.get("cast_target", "")),
		"ward_circle": int(record.get("ward_circle", 0)),
		"guarding": bool(record.get("guarding", false)),
		"slots_left": circle if path == "mage" else 0,
		"void": record.get("void", VoidState.fresh()).duplicate(),
		"alive": hp > 0,
		"ai": str(combat.get("ai", "player" if side == "player" else path)),
		"intent": power if path == "martialist" else "",
		"traits": record.get("traits", []),
	}


static func new_battle(units: Array, cover: Dictionary, cluster_gap: Variant) -> Dictionary:
	return {
		"units": units,
		"cover": cover,
		"cluster_gap": cluster_gap,
		"phase": "fight",
		"active_id": "",
		"turn_open": false,
		"combo": false,
		"log": [],
	}


static func find(battle: Dictionary, id: String) -> Dictionary:
	for entry in battle["units"]:
		var unit: Dictionary = entry
		if str(unit["id"]) == id:
			return unit
	return {}


static func living(battle: Dictionary, side: String) -> Array:
	var out: Array = []
	for entry in battle["units"]:
		var unit: Dictionary = entry
		if bool(unit["alive"]) and (side == "" or str(unit["side"]) == side):
			out.append(unit)
	return out


static func tier_allowed(level: int) -> String:
	if level >= 16:
		return "advanced"
	if level >= 10:
		return "adept"
	return "novice"


static func over_tier(unit: Dictionary) -> bool:
	var order := ["novice", "adept", "advanced"]
	return order.find(str(unit["tier"])) > order.find(tier_allowed(int(unit["mana_level"])))


static func powers_allowed(unit: Dictionary) -> bool:
	if str(unit["path"]) != "martialist":
		return false
	if int(unit["stance"]) > 0 and not bool(unit["overdrive"]):
		return false
	return true


static func active_bonus(unit: Dictionary, balance: Dictionary) -> float:
	var power_bonus := 0.0
	if powers_allowed(unit):
		var row: Dictionary = Formulas.power_tier_bonus(str(unit["tier"]), balance)
		if bool(row["ok"]):
			power_bonus = float(row["bonus"])
	var stance_bonus := 0.0
	if int(unit["stance"]) > 0 and int(unit["stream_pct"]) >= int(unit["stance_min_stream"]):
		stance_bonus = float(unit["stance_eml"])
	if int(unit["stance"]) > 0 and bool(unit["overdrive"]):
		return minf(power_bonus + stance_bonus, float(unit["stance_cap"]))
	if int(unit["stance"]) > 0:
		return stance_bonus
	return power_bonus


static func offensive_eml(unit: Dictionary, balance: Dictionary) -> float:
	var extra := float(VoidState.eml_bonus(unit["void"], balance))
	var path := str(unit["path"])
	if path == "mage":
		return float(Formulas.spell_eml(int(unit["mana_level"]), maxi(1, int(unit["circle"])), balance)) + extra
	if path == "beast":
		return float(Formulas.beast_eml(int(unit["crystal_core_ml"]))) + extra
	var mult := StrainModel.stream_multiplier(int(unit["strain"]), int(unit["rot_stacks"]), balance)
	var stream := float(unit["stream_pct"]) * mult
	return Formulas.martialist_eml(int(unit["mana_level"]), stream, active_bonus(unit, balance)) + extra


static func defensive_eml(unit: Dictionary, balance: Dictionary, ignore_guard: bool = false) -> float:
	var extra := float(VoidState.eml_bonus(unit["void"], balance))
	var path := str(unit["path"])
	if path == "mage":
		var ward := 0 if ignore_guard else int(unit["ward_circle"])
		return float(Formulas.mage_def_eml(int(unit["mana_level"]), ward, balance)) + extra
	if path == "beast":
		return float(Formulas.beast_eml(int(unit["crystal_core_ml"]))) + extra
	var copy := unit.duplicate()
	if ignore_guard:
		copy["guarding"] = false
	var mult := StrainModel.stream_multiplier(int(unit["strain"]), int(unit["rot_stacks"]), balance)
	var stream := float(unit["stream_pct"]) * mult
	return Formulas.martialist_eml(int(unit["mana_level"]), stream, active_bonus(copy, balance)) + extra


static func attack_range(unit: Dictionary, balance: Dictionary) -> int:
	var combat: Dictionary = balance["combat"]
	if str(unit["path"]) == "mage":
		return _spell_range(int(unit["circle"]), balance)
	if str(unit["path"]) == "beast" or int(unit["stance"]) > 0:
		return int(combat["melee_range_tiles"])
	if Formulas.aura_state(int(unit["stream_pct"]), balance) == "aura_sword":
		return int(combat["aura_sword_range_tiles"])
	return int(combat["melee_range_tiles"])


static func _spell_range(circle: int, balance: Dictionary) -> int:
	var ranges: Dictionary = balance["combat"]["spell_ranges"]
	if circle >= 3:
		return int(ranges["c3_nuke"])
	if circle == 2:
		return int(ranges["c2_range"])
	return int(ranges["c1_bolt"])


static func move_budget(unit: Dictionary, balance: Dictionary) -> int:
	var power := ""
	if powers_allowed(unit) and str(unit["power"]) == "speed":
		power = "speed"
	return Formulas.combat_move_tiles(power, str(unit["tier"]), int(unit["stance"]) > 0, balance)


static func fill_rate(unit: Dictionary, balance: Dictionary) -> float:
	var base := Formulas.base_spd(unit["stats"], balance)
	var buff := 1.0
	if int(unit["stance"]) > 0 and bool(unit["boosts_attack_speed"]):
		buff = 1.0 + float(unit["stance_eml"]) / 60.0
	return Formulas.atb_fill_rate(base, 0.0, balance, buff)


static func cell_key(cell: Vector2i) -> String:
	return "%d,%d" % [cell.x, cell.y]


static func line_cells(a: Vector2i, b: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var x0 := a.x
	var y0 := a.y
	var dx := absi(b.x - x0)
	var dy := absi(b.y - y0)
	var sx := 1 if x0 < b.x else -1
	var sy := 1 if y0 < b.y else -1
	var err := dx - dy
	while true:
		cells.append(Vector2i(x0, y0))
		if x0 == b.x and y0 == b.y:
			break
		var doubled := err * 2
		if doubled > -dy:
			err -= dy
			x0 += sx
		if doubled < dx:
			err += dx
			y0 += sy
	return cells


static func los_clear(a: Vector2i, b: Vector2i, cover: Dictionary) -> bool:
	var cells := line_cells(a, b)
	for i in range(1, cells.size() - 1):
		if cover.has(cell_key(cells[i])):
			return false
	return true


static func occupied(battle: Dictionary, cell: Vector2i, ignore_id: String = "") -> bool:
	var cover: Dictionary = battle["cover"]
	if cover.has(cell_key(cell)):
		return true
	for entry in battle["units"]:
		var unit: Dictionary = entry
		if not bool(unit["alive"]) or str(unit["id"]) == ignore_id:
			continue
		var at: Vector2i = unit["cell"]
		if at == cell:
			return true
	return false


static func can_peek(watcher: Dictionary, target: Dictionary) -> bool:
	for entry in watcher.get("traits", []):
		var row: Dictionary = entry
		if str(row.get("effect", "")) == "intent_peek" or str(row.get("id", "")) == "trait_gungnir":
			return true
	return int(watcher["stats"]["dex"]) > int(target["stats"]["dex"])


static func pulse(battle: Dictionary, dt: float, balance: Dictionary) -> String:
	if str(battle["phase"]) != "fight" or bool(battle["turn_open"]):
		return ""
	var ready := ""
	var best := -1.0
	for entry in battle["units"]:
		var unit: Dictionary = entry
		if not bool(unit["alive"]):
			continue
		unit["gauge"] = minf(READY, float(unit["gauge"]) + fill_rate(unit, balance) * dt)
		if float(unit["gauge"]) >= READY and float(unit["gauge"]) > best:
			best = float(unit["gauge"])
			ready = str(unit["id"])
	if ready != "":
		open_turn(battle, ready, balance)
	return ready


static func open_turn(battle: Dictionary, id: String, balance: Dictionary) -> void:
	var unit := find(battle, id)
	if unit.is_empty() or not bool(unit["alive"]):
		return
	battle["active_id"] = id
	battle["combo"] = false
	unit["guarding"] = false
	if bool(unit["void"]["active"]):
		unit["void"] = VoidState.on_turn_elapsed(unit["void"])
		if bool(unit["void"]["shattered"]):
			unit["shattered"] = true
	if str(unit["path"]) == "mage" and int(unit["windup"]) > 0:
		unit["windup"] = int(unit["windup"]) - 1
		if int(unit["windup"]) <= 0:
			_release_spell(battle, unit, balance)
		_finish_turn(battle, unit, balance)
		return
	if str(unit["path"]) == "mage" and int(unit["slots_left"]) <= 0:
		unit["slots_left"] = int(unit["circle"])
	battle["turn_open"] = true


static func wants_berserk(unit: Dictionary) -> bool:
	return bool(unit["void"]["active"]) and bool(VoidState.status(unit["void"])["berserk"])


static func swap_power(battle: Dictionary, id: String, power: String, balance: Dictionary) -> Dictionary:
	var unit := find(battle, id)
	if unit.is_empty():
		return {"ok": false, "reason": "missing"}
	if not powers_allowed(unit):
		return {"ok": false, "reason": "powers_disabled"}
	if not bool(battle["turn_open"]) or str(battle["active_id"]) != id:
		return {"ok": false, "reason": "not_your_turn"}
	var order: Array = balance["combat"]["rps_order"]
	if order.find(power) < 0:
		return {"ok": false, "reason": "unknown_power"}
	unit["power"] = power
	unit["intent"] = power
	if bool(battle["combo"]):
		var delay := float(balance["combat"]["mid_combo_power_swap_atb_delay"])
		unit["gauge"] = READY * (1.0 - delay)
		battle["turn_open"] = false
		battle["combo"] = false
		return {"ok": true, "delayed": true}
	return {"ok": true, "delayed": false}


static func set_stance(unit: Dictionary, index: int, row: Dictionary, overdrive: bool) -> void:
	unit["stance"] = index
	unit["stance_eml"] = int(row.get("eml_bonus", 0))
	unit["stance_min_stream"] = int(row.get("min_stream_pct", 0))
	var combine: Dictionary = row.get("combine_with_powers", {})
	unit["stance_cap"] = int(combine.get("hard_cap_eml_bonus", 66))
	unit["overdrive_spike"] = int(combine.get("strain_spike", 0))
	unit["boosts_attack_speed"] = bool(row.get("boosts_attack_speed", false))
	unit["overdrive"] = overdrive and index > 0
	if index > 0 and not bool(unit["overdrive"]):
		unit["power"] = "strength"


static func try_move(battle: Dictionary, id: String, dest: Vector2i, balance: Dictionary) -> Dictionary:
	var unit := find(battle, id)
	if not _can_act(battle, unit, id):
		return {"ok": false, "reason": "not_your_turn"}
	var dist := GridQuery.chebyshev(dest - unit["cell"])
	if dist <= 0 or dist > move_budget(unit, balance):
		return {"ok": false, "reason": "move_budget"}
	if occupied(battle, dest, id):
		return {"ok": false, "reason": "blocked"}
	unit["cell"] = dest
	_finish_turn(battle, unit, balance)
	return {"ok": true, "cell": dest}


static func try_attack(battle: Dictionary, attacker_id: String, defender_id: String, balance: Dictionary) -> Dictionary:
	var attacker := find(battle, attacker_id)
	var defender := find(battle, defender_id)
	if not _can_act(battle, attacker, attacker_id) or defender.is_empty() or not bool(defender["alive"]):
		return {"ok": false, "reason": "not_your_turn"}
	var dist := GridQuery.chebyshev((defender["cell"] as Vector2i) - (attacker["cell"] as Vector2i))
	var reach := attack_range(attacker, balance)
	if dist <= 0 or dist > reach:
		return {"ok": false, "reason": "range"}
	if reach > 1 and not los_clear(attacker["cell"], defender["cell"], battle["cover"]):
		return {"ok": false, "reason": "cover"}
	battle["combo"] = true
	var result := _exchange(battle, attacker, defender, false, balance)
	_finish_turn(battle, attacker, balance)
	result["ok"] = true
	return result


static func begin_cast(battle: Dictionary, id: String, target_id: String, balance: Dictionary) -> Dictionary:
	var unit := find(battle, id)
	var target := find(battle, target_id)
	if not _can_act(battle, unit, id):
		return {"ok": false, "reason": "not_your_turn"}
	if str(unit["path"]) != "mage":
		return {"ok": false, "reason": "not_mage"}
	if int(unit["slots_left"]) <= 0:
		return {"ok": false, "reason": "no_slots"}
	if target.is_empty() or not bool(target["alive"]):
		return {"ok": false, "reason": "missing"}
	var dist := GridQuery.chebyshev((target["cell"] as Vector2i) - (unit["cell"] as Vector2i))
	if dist > _spell_range(int(unit["circle"]), balance):
		return {"ok": false, "reason": "range"}
	if not los_clear(unit["cell"], target["cell"], battle["cover"]):
		return {"ok": false, "reason": "cover"}
	unit["slots_left"] = int(unit["slots_left"]) - 1
	unit["windup"] = maxi(1, int(unit["circle"]))
	unit["casting"] = true
	unit["cast_target"] = target_id
	_finish_turn(battle, unit, balance)
	return {"ok": true, "windup": int(unit["windup"]), "slots_left": int(unit["slots_left"])}


static func ward(battle: Dictionary, id: String, balance: Dictionary) -> Dictionary:
	var unit := find(battle, id)
	if not _can_act(battle, unit, id):
		return {"ok": false, "reason": "not_your_turn"}
	if str(unit["path"]) != "mage":
		return {"ok": false, "reason": "not_mage"}
	if int(unit["slots_left"]) <= 0:
		return {"ok": false, "reason": "no_slots"}
	unit["slots_left"] = int(unit["slots_left"]) - 1
	unit["ward_circle"] = maxi(1, mini(int(unit["circle"]), 3))
	_finish_turn(battle, unit, balance)
	return {"ok": true, "ward_circle": int(unit["ward_circle"]), "slots_left": int(unit["slots_left"])}


static func guard(battle: Dictionary, id: String, balance: Dictionary) -> Dictionary:
	var unit := find(battle, id)
	if not _can_act(battle, unit, id):
		return {"ok": false, "reason": "not_your_turn"}
	if str(unit["path"]) == "mage":
		return ward(battle, id, balance)
	unit["guarding"] = true
	if powers_allowed(unit):
		unit["power"] = "defence"
		unit["intent"] = "defence"
	_finish_turn(battle, unit, balance)
	return {"ok": true}


static func mana_reversal(unit: Dictionary, balance: Dictionary) -> Dictionary:
	# Profile doc is absent. Damage is a self-hit at unwarded Def_EML.
	# Strain uses the low end of the existing over-tier band, not a second table.
	var raw := Formulas.raw_damage(
		Formulas.base_spell_atk(unit["stats"], balance),
		Formulas.base_def(unit["stats"], balance),
		balance
	)
	var atk := float(Formulas.spell_eml(int(unit["mana_level"]), maxi(1, int(unit["circle"])), balance))
	var exchange: Dictionary = Formulas.resolve_exchange(atk, 0.0, 0, raw, balance)
	var spike := int(balance["strain"]["over_tier_per_turn"][0])
	var immune := bool(unit["void"]["active"])
	var tick: Dictionary = StrainModel.apply_tick(int(unit["strain"]), int(unit["rot_stacks"]), null, spike, balance, immune)
	unit["strain"] = int(tick["value"])
	unit["rot_stacks"] = int(tick["rot_stacks"])
	unit["windup"] = 0
	unit["casting"] = false
	unit["ward_circle"] = 0
	if not immune:
		_hurt(unit, int(exchange["damage"]), balance)
	return {
		"damage": int(exchange["damage"]),
		"strain": int(unit["strain"]),
		"state": str(tick["state"]),
		"rot_stacks": int(unit["rot_stacks"]),
	}


static func ai_act(battle: Dictionary, id: String, balance: Dictionary) -> Dictionary:
	var unit := find(battle, id)
	var foe := _nearest_foe(battle, unit)
	if foe.is_empty():
		_finish_turn(battle, unit, balance)
		return {"ok": true, "op": "wait"}
	var dist := GridQuery.chebyshev((foe["cell"] as Vector2i) - (unit["cell"] as Vector2i))
	if str(unit["path"]) == "mage" and int(unit["windup"]) <= 0:
		if int(unit["slots_left"]) > 0 and dist <= _spell_range(int(unit["circle"]), balance) and los_clear(unit["cell"], foe["cell"], battle["cover"]):
			return begin_cast(battle, id, str(foe["id"]), balance)
		if dist <= 1 and int(unit["slots_left"]) > 0:
			return ward(battle, id, balance)
	elif dist > 0 and dist <= attack_range(unit, balance) and (attack_range(unit, balance) <= 1 or los_clear(unit["cell"], foe["cell"], battle["cover"])):
		return try_attack(battle, id, str(foe["id"]), balance)
	var step := _step_toward(battle, unit, foe["cell"], balance)
	if step != unit["cell"]:
		return try_move(battle, id, step, balance)
	_finish_turn(battle, unit, balance)
	return {"ok": true, "op": "wait"}


static func outcome(battle: Dictionary) -> String:
	if living(battle, "player").is_empty():
		battle["phase"] = "defeat"
	elif living(battle, "foe").is_empty():
		battle["phase"] = "victory"
	return str(battle["phase"])


static func plate(battle: Dictionary, watcher_id: String) -> Dictionary:
	var watcher := find(battle, watcher_id)
	var foe := {}
	if not watcher.is_empty():
		foe = _nearest_foe(battle, watcher)
	if foe.is_empty():
		return {}
	var peek := false if watcher.is_empty() else can_peek(watcher, foe)
	return {
		"name": str(foe["name"]),
		"hp": int(foe["hp"]),
		"max_hp": int(foe["max_hp"]),
		"power": str(foe["power"]),
		"intent": str(foe["intent"]) if peek else "",
		"windup": int(foe["windup"]),
		"path": str(foe["path"]),
	}


static func _can_act(battle: Dictionary, unit: Dictionary, id: String) -> bool:
	return not unit.is_empty() and bool(unit["alive"]) and bool(battle["turn_open"]) and str(battle["active_id"]) == id and str(battle["phase"]) == "fight"


static func _exchange(battle: Dictionary, attacker: Dictionary, defender: Dictionary, spell: bool, balance: Dictionary) -> Dictionary:
	var weapon_art := int(attacker["stance"]) > 0 and not spell
	var rps_on := bool(attacker["can_rps"]) and bool(defender["can_rps"]) and not weapon_art and not spell
	var rps: Dictionary = Formulas.rps_result(str(attacker["power"]), str(defender["power"]), rps_on, weapon_art, balance)
	var rider := str(rps["rider"])
	var broke := rider == "guard_break"
	if broke:
		defender["guarding"] = false
	var reversal := {}
	if int(defender["windup"]) > 0 or bool(defender["casting"]):
		if str(defender["path"]) == "mage":
			reversal = mana_reversal(defender, balance)
		else:
			defender["windup"] = 0
			defender["casting"] = false
	var atk_stat := Formulas.base_spell_atk(attacker["stats"], balance) if spell or str(attacker["path"]) == "mage" else Formulas.base_atk(attacker["stats"], balance)
	var raw := Formulas.raw_damage(atk_stat, Formulas.base_def(defender["stats"], balance), balance)
	var atk_eml := offensive_eml(attacker, balance)
	var def_eml := defensive_eml(defender, balance, broke)
	var exchange: Dictionary = Formulas.resolve_exchange(atk_eml, def_eml, int(rps["shift"]), raw, balance)
	if bool(defender["alive"]):
		_hurt(defender, int(exchange["damage"]), balance)
	if rider == "virtual_weight_counter":
		_shove(battle, attacker, defender["cell"])
	elif rider == "interrupt_sidestep":
		_shove(battle, attacker, defender["cell"])
	battle["log"].append(rider if rider != "" else "hit")
	return {
		"damage": int(exchange["damage"]),
		"shift": int(rps["shift"]),
		"rider": rider,
		"reversal": not reversal.is_empty(),
		"reversal_damage": int(reversal.get("damage", 0)),
		"defender_hp": int(defender["hp"]),
		"defender_windup": int(defender["windup"]),
		"defender_strain": int(defender["strain"]),
		"defender_state": StrainModel.state_for(int(defender["strain"]), balance),
	}


static func _release_spell(battle: Dictionary, caster: Dictionary, balance: Dictionary) -> void:
	caster["casting"] = false
	caster["windup"] = 0
	var target := find(battle, str(caster["cast_target"]))
	if target.is_empty() or not bool(target["alive"]):
		return
	var dist := GridQuery.chebyshev((target["cell"] as Vector2i) - (caster["cell"] as Vector2i))
	if dist > _spell_range(int(caster["circle"]), balance):
		return
	if not los_clear(caster["cell"], target["cell"], battle["cover"]):
		return
	_exchange(battle, caster, target, true, balance)


static func _hurt(unit: Dictionary, amount: int, balance: Dictionary) -> void:
	if not bool(unit["alive"]) or amount <= 0:
		return
	if bool(unit["void"]["active"]):
		unit["hp"] = maxi(1, int(unit["hp"]) - amount)
		return
	var next := int(unit["hp"]) - amount
	if next <= 0:
		var total := int(unit["stats"]["luk"]) + int(unit["stats"]["con"])
		var save := total >= 8
		# TODO(earth_cosign): lethal-save odds are not in balance.json.
		unit["void"] = VoidState.on_lethal(unit["void"], save and not bool(unit["void"]["used"]), balance)
		if str(unit["void"]["result"]) == "void_at_1":
			unit["hp"] = 1
			unit["alive"] = true
		else:
			unit["hp"] = 0
			unit["alive"] = false
		return
	unit["hp"] = next
	unit["void"] = VoidState.on_hp(unit["void"], next, int(unit["max_hp"]), balance)


static func _shove(battle: Dictionary, unit: Dictionary, away_from: Vector2i) -> void:
	var step := GridQuery.sign_delta((unit["cell"] as Vector2i) - away_from)
	var dest: Vector2i = unit["cell"] + step
	if step == Vector2i.ZERO or occupied(battle, dest, str(unit["id"])):
		return
	unit["cell"] = dest


static func _finish_turn(battle: Dictionary, unit: Dictionary, balance: Dictionary) -> void:
	_tick_strain(unit, battle, balance)
	unit["gauge"] = 0.0
	battle["turn_open"] = false
	battle["combo"] = false
	outcome(battle)


static func _tick_strain(unit: Dictionary, battle: Dictionary, balance: Dictionary) -> void:
	var spike := 0
	if bool(unit["overdrive"]):
		spike = Formulas.clamp_over_tier_spike(int(unit["overdrive_spike"]), balance)
	elif over_tier(unit) and str(unit["path"]) == "martialist" and int(unit["stance"]) <= 0:
		spike = int(balance["strain"]["over_tier_per_turn"][0])
	var gap = battle.get("cluster_gap", null)
	var tick: Dictionary = StrainModel.apply_tick(int(unit["strain"]), int(unit["rot_stacks"]), gap, spike, balance, bool(unit["void"]["active"]))
	unit["strain"] = int(tick["value"])
	unit["rot_stacks"] = int(tick["rot_stacks"])
	if float(tick["chip_frac"]) > 0.0 and bool(unit["alive"]) and not bool(unit["void"]["active"]):
		var chip := maxi(1, int(round(float(unit["max_hp"]) * float(tick["chip_frac"]))))
		_hurt(unit, chip, balance)


static func _nearest_foe(battle: Dictionary, unit: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	var best_d := 999
	for entry in battle["units"]:
		var other: Dictionary = entry
		if not bool(other["alive"]) or str(other["side"]) == str(unit["side"]):
			continue
		var dist := GridQuery.chebyshev((other["cell"] as Vector2i) - (unit["cell"] as Vector2i))
		if dist < best_d:
			best = other
			best_d = dist
	return best


static func _step_toward(battle: Dictionary, unit: Dictionary, goal: Vector2i, balance: Dictionary) -> Vector2i:
	var budget := move_budget(unit, balance)
	var cursor: Vector2i = unit["cell"]
	for step_index in budget:
		var best := cursor
		var best_d := GridQuery.chebyshev(goal - cursor)
		for delta in _neighbours():
			var nxt: Vector2i = cursor + delta
			if occupied(battle, nxt, str(unit["id"])):
				continue
			var dist := GridQuery.chebyshev(goal - nxt)
			if dist < best_d:
				best = nxt
				best_d = dist
		if best == cursor:
			break
		cursor = best
	return cursor


static func _neighbours() -> Array[Vector2i]:
	return [
		Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1),
		Vector2i(-1, 0), Vector2i(1, 0),
		Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1),
	]
