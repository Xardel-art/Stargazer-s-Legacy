class_name StatusSheet
extends RefCounted

## Character sheet for the STATUS tab. Derived numbers are read from Formulas,
## Balance, and Resistance. Display words are read from data.

const TAB := 0
const COL_W := 312

static var _catalog: Dictionary = {}


static func build(session: Dictionary, balance: Dictionary) -> Array:
	if session.is_empty():
		return []
	var party = session.get("party")
	if typeof(party) != TYPE_ARRAY or party.is_empty() or typeof(party[0]) != TYPE_DICTIONARY:
		return []
	_ensure()
	var pc: Dictionary = party[0]
	M7Mastery.ensure(pc)
	var stats: Dictionary = pc["stats"]
	var out: Array = []
	var rows := [0, 0]
	var called := str(pc.get("display_name", "")).strip_edges()
	if called == "":
		called = _name_of("pc_starter")
	_add(out, rows, 0, "name", "%s %s" % [_ui("status_name"), called])
	_add(out, rows, 1, "species", "%s %s" % [_ui("status_species"), str(pc["species"]).to_upper()])
	for key in ["str", "con", "dex", "int", "luk"]:
		_add(out, rows, 0, key, "%s %d" % [key.to_upper(), int(stats[key])])
	var cores: Dictionary = pc.get("cores", {})
	var rules := M7Data.rules()
	var mastery := float(pc.get("mastery", 0.0))
	var passives := M7Cores.passives(cores)
	_add(out, rows, 0, "knowledge", "KNOWLEDGE %d" % int(pc.get("knowledge", 0)))
	_add(out, rows, 0, "mastery", "MASTERY %s  R%d" % [_whole(mastery), M7Mastery.rank(mastery, rules)])
	_add(out, rows, 0, "core", "CORES L%d M%d U%d" % [int(cores.get("lower", 0)), int(cores.get("middle", 0)), int(cores.get("upper", 0))])
	_add(out, rows, 0, "aura", "AURA %d" % M7Formulas.aura_rank(cores))
	var max_hp := M7Formulas.hp_max(stats, cores, rules, passives, mastery) + int(pc.get("bonus_max_hp", 0))
	var max_mana := M7Formulas.mana_max(stats, cores, rules, mastery)
	var regen := M7Formulas.mana_regen_pct(int(stats["int"]), M7Cores.regen_bonus(cores, rules), rules)
	var weapon_id := str(pc.get("equipped_weapon", "sword"))
	var method_id := M7Methods.main_id(pc)
	var method_bonus := M7Methods.bonuses(pc)
	var life := ImmersionRules.bonuses(pc)
	max_hp += int(life.get("rest_hp", 0))
	_add(out, rows, 1, "hp", "HP %d/%d" % [int(pc["hp"]), max_hp])
	_add(out, rows, 1, "mana", "MANA %d/%d  +%d%%" % [int(pc.get("mana_reserve", 0)), max_mana, int(round((regen + float(life.get("mana_regen", 0.0))) * 100.0))])
	_add(out, rows, 1, "atk", "ATK %s" % _whole(M7Formulas.atk_base(stats, rules, mastery, weapon_id, method_id) + float(method_bonus["atk"]) + float(life.get("atk", 0.0))))
	_add(out, rows, 1, "defence", "DEF %s" % _whole(M7Formulas.def_base(stats, rules, passives, mastery) + float(method_bonus["def"]) + float(life.get("def", 0.0))))
	_add(out, rows, 1, "rune", "RUNE %s" % _whole(M7Formulas.rune_base(stats, rules, mastery) + float(method_bonus["rune"]) + float(life.get("rune", 0.0))))
	_add(out, rows, 1, "mdef", "MDEF %s" % _whole(M7Formulas.mdef_base(stats, rules, mastery) + float(method_bonus["mdef"])))
	_add(out, rows, 1, "atb", "ATB %s" % _whole(M7Formulas.atb_rate(stats, mastery, 0.0, rules) * (1.0 + float(method_bonus["atb"]))))
	_add(out, rows, 1, "hit", "HIT %d%%" % int(round((M7Formulas.hit_chance(int(stats["dex"]), int(stats["dex"]), rules) + float(method_bonus["hit"])) * 100.0)))
	_add(out, rows, 1, "crit", "CRIT %d%%" % int(round((M7Formulas.crit_chance(int(stats["luk"]), rules, "front", int(stats["luk"])) + float(method_bonus["crit"])) * 100.0)))
	_add(out, rows, 1, "pen", "ARMOUR PEN %d%%" % int(round((M7Formulas.armour_pen(int(stats["str"]), rules) + float(method_bonus["pen"])) * 100.0)))
	_add(out, rows, 1, "status_res", "STATUS RES %d%%" % int(round((M7Formulas.status_res(int(stats["con"]), rules) + float(method_bonus["status_res"])) * 100.0)))
	_add(out, rows, 1, "guard_break", "GUARD BREAK %d%%" % int(round((M7Formulas.guard_break(int(stats["str"]), rules) + float(method_bonus["guard_break"])) * 100.0)))
	_add(out, rows, 0, "temper", MoralityRules.indicator(session))
	return out


static func tooltip(session: Dictionary, field_id: String) -> Dictionary:
	if session.is_empty() or field_id == "":
		return {}
	var party = session.get("party")
	if typeof(party) != TYPE_ARRAY or party.is_empty():
		return {}
	var pc: Dictionary = party[0]
	var stats: Dictionary = pc["stats"]
	var cores: Dictionary = pc.get("cores", {})
	var rules := M7Data.rules()
	var mastery := float(pc.get("mastery", 0.0))
	var factor := M7Mastery.factor(mastery, rules)
	var stat_pct := int(round(15.0 * factor))
	var gear_pct := int(round(20.0 * factor))
	var atb_pct := int(round(8.0 * factor))
	var tips := {
		"str": ["STR", "Raises physical attack, armour penetration, and guard break.", "Offence uses STR unless the weapon is finesse."],
		"con": ["CON", "Raises HP, Defence, a little Mana, and status resistance.", "CON %d" % int(stats["con"])],
		"dex": ["DEX", "Raises ATB fill, hit chance, and finesse weapon attack.", "DEX %d" % int(stats["dex"])],
		"int": ["INT", "Raises rune power, Mana, magic defence, and Mana regen.", "INT %d" % int(stats["int"])],
		"luk": ["LUK", "Raises crit chance, loot quality, and Void State odds.", "LUK %d" % int(stats["luk"])],
		"knowledge": ["KNOWLEDGE", "Opens larger rune combinations.", "Knowledge %d" % int(pc.get("knowledge", 0))],
		"mastery": ["MASTERY", "Grows from fair fights and newly learned skills.", "Mastery %s  Rank %d  +%d%% stats  +%d%% gear  +%d%% ATB" % [_whole(mastery), M7Mastery.rank(mastery, rules), stat_pct, gear_pct, atb_pct]],
		"core": ["CORES", "Lower, Middle, and Upper cores set Power Rating and Aura.", "L%d M%d U%d" % [int(cores.get("lower", 0)), int(cores.get("middle", 0)), int(cores.get("upper", 0))]],
		"aura": ["AURA RANK", "Aura and Resonance add into one passive damage bonus.", "Aura rank %d" % M7Formulas.aura_rank(cores)],
		"hp": ["HP", "Health from CON and cores, then Mastery.", "Max %d" % M7Formulas.hp_max(stats, cores, rules, M7Cores.passives(cores), mastery)],
		"mana": ["MANA", "Mana pool and regen from INT, CON, and cores.", "Regen %d%%" % int(round(M7Formulas.mana_regen_pct(int(stats["int"]), M7Cores.regen_bonus(cores, rules), rules) * 100.0))],
		"atk": ["ATK", "Base attack from STR or finesse, then Mastery and Methods.", "ATK %s  +%s from Methods" % [_whole(M7Formulas.atk_base(stats, rules, mastery, str(pc.get("equipped_weapon", "sword")), M7Methods.main_id(pc))), _whole(float(M7Methods.bonuses(pc)["atk"]))]],
		"defence": ["DEF", "Defence from CON, cores, Mastery, and Methods.", "DEF %s  +%s from Methods" % [_whole(M7Formulas.def_base(stats, rules, M7Cores.passives(cores), mastery)), _whole(float(M7Methods.bonuses(pc)["def"]))]],
		"rune": ["RUNE", "Rune attack from INT, Mastery, and Methods.", "RUNE %s  +%s from Methods" % [_whole(M7Formulas.rune_base(stats, rules, mastery)), _whole(float(M7Methods.bonuses(pc)["rune"]))]],
		"mdef": ["MDEF", "Magic defence from INT, CON, and Methods.", "MDEF %s  +%s from Methods" % [_whole(M7Formulas.mdef_base(stats, rules, mastery)), _whole(float(M7Methods.bonuses(pc)["mdef"]))]],
		"atb": ["ATB", "Turn fill from DEX, Mastery, gear, and Methods.", "ATB %s  +%d%% from Methods" % [_whole(M7Formulas.atb_rate(stats, mastery, 0.0, rules)), int(round(float(M7Methods.bonuses(pc)["atb"]) * 100.0))]],
		"hit": ["HIT", "Hit chance from the DEX gap, plus Methods.", "+%d%% from Methods" % int(round(float(M7Methods.bonuses(pc)["hit"]) * 100.0))],
		"crit": ["CRIT", "Crit chance from both sides' LUK, facing, and Methods.", "+%d%% from Methods" % int(round(float(M7Methods.bonuses(pc)["crit"]) * 100.0))],
		"pen": ["ARMOUR PEN", "STR above 5 ignores part of Defence, plus Methods.", "+%d%% from Methods" % int(round(float(M7Methods.bonuses(pc)["pen"]) * 100.0))],
		"status_res": ["STATUS RES", "CON resists wounds and status effects, plus Methods.", "+%d%% from Methods" % int(round(float(M7Methods.bonuses(pc)["status_res"]) * 100.0))],
		"guard_break": ["GUARD BREAK", "STR above 6 lowers enemy shield block, plus Methods.", "+%d%% from Methods" % int(round(float(M7Methods.bonuses(pc)["guard_break"]) * 100.0))],
		"temper": ["TEMPER", MoralityRules.indicator(session), "The surface and the buried kindness both count."],
	}
	if not tips.has(field_id):
		return {}
	var row: Array = tips[field_id]
	return {"title": str(row[0]), "body": str(row[1]), "detail": str(row[2])}


static func _add_spells(out: Array, rows: Array, pc: Dictionary) -> void:
	var known := _known_magic(pc)
	if known.is_empty():
		_add(out, rows, 1, "spells", "%s %s" % [_ui("status_spells"), _ui("status_none")])
		return
	for i in known.size():
		var title := str(known[i])
		var label := title if i > 0 else "%s %s" % [_ui("status_spells"), title]
		_add(out, rows, 1, "spells" if i == 0 else "spell_%d" % i, label)


static func _add_powers(out: Array, rows: Array, pc: Dictionary, balance: Dictionary) -> void:
	var active := ""
	if pc.get("active_power") != null:
		active = str(pc["active_power"])
	var dx := 0
	for power in balance["combat"]["rps_order"]:
		var label := str(DataIndex.ui.get("powers", {}).get(power, power))
		_add(out, rows, 1, "power_%s" % power, label, power == active, dx, false)
		dx += PixelFont.width(label) + 12
	rows[1] += 1


static func _add(out: Array, rows: Array, col: int, id: String, label: String, hot: bool = false, dx: int = 0, advance: bool = true) -> void:
	out.append({
		"id": id,
		"label": _fit(label, COL_W - dx),
		"col": col,
		"row": int(rows[col]),
		"dx": dx,
		"hot": hot,
	})
	if advance:
		rows[col] = int(rows[col]) + 1


static func _heritage_line(pc: Dictionary) -> String:
	var crests: Array = pc.get("crests", [])
	if not crests.is_empty():
		var crest_id := ""
		if typeof(crests[0]) == TYPE_DICTIONARY:
			crest_id = str(crests[0].get("id", ""))
		else:
			crest_id = str(crests[0])
		var crest_name := _crest_name(crest_id)
		return "%s %s" % [_ui("status_crest"), crest_name if crest_name != "" else _ui("status_none")]
	if pc["traits"].is_empty():
		return "%s %s" % [_ui("status_trait"), _ui("status_none")]
	return "%s %s" % [_ui("status_trait"), _name_of(str(pc["traits"][0]))]


static func _method_name(pc: Dictionary) -> String:
	var equipped = pc["methods"].get("equipped_id")
	if equipped == null or str(equipped) == "":
		return _ui("status_none")
	var doc := M7Data.method(str(equipped))
	if not doc.is_empty():
		return str(doc.get("name", equipped))
	return _name_of(str(equipped))


static func _rune_line(pc: Dictionary) -> String:
	var names: Array = []
	for rune_id in pc.get("runes", []):
		var doc := M7Data.rune(str(rune_id))
		names.append(str(doc.get("name", rune_id)).to_upper())
	if names.is_empty():
		return _ui("status_none")
	return " ".join(names)


static func _m7_art_name(pc: Dictionary) -> String:
	var arts: Array = pc.get("m7_arts", [])
	if arts.is_empty():
		return _ui("status_none")
	var doc := M7Data.art(str(arts[0]))
	return str(doc.get("name", arts[0])).to_upper()


static func _art_name(pc: Dictionary) -> String:
	var arts: Dictionary = pc.get("weapon_arts", {})
	var equipped := ""
	if arts.get("equipped_id") != null:
		equipped = str(arts["equipped_id"])
	var best_id := equipped
	var best := -1
	for row in arts.get("learned", []):
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var art_id := str(row.get("weapon_art_id", ""))
		if equipped != "" and art_id != equipped:
			continue
		var stance := int(row.get("highest_stance", 0))
		if stance > best:
			best = stance
			best_id = art_id
	if best_id == "":
		return _ui("status_none")
	if best < 0:
		best = 0
	return "%s %d" % [_name_of(best_id), best]


static func _known_magic(pc: Dictionary) -> Array:
	var mana: Dictionary = pc["mana"]
	if str(mana.get("path", "")) != "mage" or int(mana.get("circle", 0)) <= 0:
		return []
	var circle := int(mana["circle"])
	var found: Array = []
	for id in _catalog.keys():
		var doc: Dictionary = _catalog[id]
		var kind := str(doc.get("kind", ""))
		if kind != "spell" and kind != "ward":
			continue
		if int(doc.get("phase", 1)) != 1:
			continue
		var rank := int(doc.get("circle", 0))
		if rank <= 0 or rank > circle:
			continue
		found.append(doc)
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a["id"]) < str(b["id"]))
	var names: Array = []
	for doc in found:
		names.append(str(doc["display_name"]))
	return names


static func _resistance(session: Dictionary, pc: Dictionary, balance: Dictionary) -> int:
	var mana: Dictionary = pc["mana"]
	var pill := EffectRules.active_pill(pc.get("active_effects", []), balance)
	var adapt := 0
	if typeof(session.get("adaptation")) == TYPE_DICTIONARY:
		adapt = int(session["adaptation"].get("verdant", 0))
	var zone_id := ""
	if typeof(session.get("location")) == TYPE_DICTIONARY:
		zone_id = str(session["location"].get("zone_id", ""))
	var matched := false
	var attr := _zone_attribute(zone_id)
	if attr != "":
		matched = CombatRules.attribute_match(attr, mana.get("imbued", []), mana.get("learned_attributes", []), false, true)
	return Resistance.resistance_points(int(pc["stats"]["con"]), int(mana["level"]), matched, pill, adapt, balance)


static func _zone_attribute(zone_id: String) -> String:
	if zone_id == "" or not DataIndex.zones.has(zone_id):
		return ""
	var cluster_id := str(DataIndex.zone(zone_id).get("cluster_id", ""))
	if cluster_id == "" or not _catalog.has(cluster_id):
		return ""
	return str(_catalog[cluster_id].get("attribute", ""))


static func _imbued_name(mana: Dictionary) -> String:
	var names: Array = []
	for entry in mana.get("imbued", []):
		var text := str(entry).strip_edges()
		if text != "":
			names.append(text.to_upper())
	if names.is_empty():
		return _ui("status_none")
	return " ".join(names)


static func _tier_label(tier: String) -> String:
	var key := "status_tier_%s" % tier
	var text := _ui(key)
	if text == key:
		return tier.to_upper()
	return text


static func _crest_name(id: String) -> String:
	var doc := _read("res://data/crests.json")
	for row in doc.get("crests", []):
		if typeof(row) == TYPE_DICTIONARY and str(row.get("id", "")) == id:
			return str(row.get("display_name", id))
	return _name_of(id)


static func _name_of(id: String) -> String:
	_ensure()
	if not _catalog.has(id):
		return id
	return str(_catalog[id].get("display_name", id))


static func _whole(value: float) -> String:
	var rounded := int(round(value))
	if is_equal_approx(value, float(rounded)):
		return str(rounded)
	return str(snapped(value, 0.1))


static func _fit(text: String, max_px: int) -> String:
	if max_px < 6 or PixelFont.width(text) <= max_px:
		return text
	var lines := PixelFont.wrap(text, max_px)
	if lines.is_empty():
		return text
	return lines[0]


static func _ui(id: String) -> String:
	for row in DataIndex.lore.get("uiLines", []):
		if str(row.get("id", "")) == id:
			return str(row.get("text", ""))
	return id


static func _ensure() -> void:
	if not _catalog.is_empty():
		return
	_index("res://data/traits")
	_index("res://data/abilities")
	_index("res://data/units/pc_templates")
	_index("res://data/clusters")


static func _index(root: String) -> void:
	var dir := DirAccess.open(root)
	if dir == null:
		return
	for sub in dir.get_directories():
		_index(root.path_join(sub))
	for file_name in dir.get_files():
		if not file_name.ends_with(".json"):
			continue
		var doc := _read(root.path_join(file_name))
		if doc.has("id"):
			_catalog[str(doc["id"])] = doc


static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed
