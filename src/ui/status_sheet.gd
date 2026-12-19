class_name StatusSheet
extends RefCounted

## Character sheet for the STATUS tab. Derived numbers are read from Formulas,
## Balance, and Resistance. Display words are read from data.

const TAB := 3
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
	var stats: Dictionary = pc["stats"]
	var mana: Dictionary = pc["mana"]
	var level := int(mana["level"])
	var circle := int(mana["circle"])
	var out: Array = []
	var rows := [0, 0]
	var called := str(pc.get("display_name", "")).strip_edges()
	if called == "":
		called = _name_of("pc_starter")
	out.append({
		"id": "era",
		"label": str(DataIndex.ui.get("era", "")),
		"col": 0,
		"row": 0,
		"dx": 0,
		"hot": false,
	})
	rows[0] = 1
	rows[1] = 1
	_add(out, rows, 0, "name", "%s %s" % [_ui("status_name"), called])
	_add(out, rows, 0, "species", "%s %s" % [_ui("status_species"), str(pc["species"]).to_upper()])
	_add(out, rows, 0, "heritage", _heritage_line(pc))
	for key in ["str", "con", "dex", "int", "luk"]:
		_add(out, rows, 0, key, "%s %d" % [_ui("status_%s" % key), int(stats[key])])
	var cores: Dictionary = pc.get("cores", {})
	var rules := M7Data.rules()
	var max_hp := M7Formulas.hp_max(stats, cores, rules, M7Cores.passives(cores)) + int(pc.get("bonus_max_hp", 0))
	_add(out, rows, 0, "hp", "%s %d/%d" % [_ui("status_hp"), int(pc["hp"]), max_hp])
	_add(out, rows, 0, "atb", "%s %s" % [_ui("status_atb"), _whole(M7Formulas.spd_base(stats, rules))])
	_add(out, rows, 0, "defence", "%s %s" % [_ui("status_def"), _whole(M7Formulas.def_base(stats, rules, M7Cores.passives(cores)))])
	_add(out, rows, 0, "resist", "%s %d" % [_ui("status_resist"), _resistance(session, pc, balance)])
	_add(out, rows, 0, "knowledge", "KNOWLEDGE %d" % int(pc.get("knowledge", 0)))
	_add(out, rows, 1, "mana", "%s %d/%d" % [_ui("status_mana"), int(pc.get("mana_reserve", 0)), int(pc.get("mana_reserve_max", 0))])
	_add(out, rows, 1, "core", "LOWER %d" % int(cores.get("lower", 0)))
	_add(out, rows, 1, "core_mid", "MIDDLE %d" % int(cores.get("middle", 0)))
	_add(out, rows, 1, "core_up", "UPPER %d" % int(cores.get("upper", 0)))
	_add(out, rows, 1, "aura", "AURA %d" % M7Formulas.aura_rank(cores))
	_add(out, rows, 1, "method", "%s %s" % [_ui("status_method"), _method_name(pc)])
	_add(out, rows, 1, "runes", "RUNES %s" % _rune_line(pc))
	_add(out, rows, 1, "art", "%s %s" % [_ui("status_art"), _m7_art_name(pc)])
	_add(out, rows, 1, "weapon", "WEAPON %s" % str(pc.get("equipped_weapon", "sword")).to_upper())
	return out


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
