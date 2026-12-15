extends RefCounted

## Status window: KEY_P, the STATUS tab, and the §4.4 sheet.


static func run(balance: Dictionary) -> Array:
	var failed: Array = []
	var tree := Engine.get_main_loop() as SceneTree
	var packed: PackedScene = load("res://scenes/m4/m4_boot.tscn")
	var boot: Node = packed.instantiate()
	tree.root.add_child(boot)
	boot.boot_now()
	if boot._chrome == null:
		failed.append("boot")
		_reset(boot)
		return failed
	boot.press_key(KEY_P)
	_ok(str(boot._chrome.mode) == "creation", "creation ignores p", failed)
	boot.confirm_preset(0)
	boot.press_key(KEY_P)
	_ok(str(boot._chrome.mode) == "inventory" and int(boot._chrome.tab) == StatusSheet.TAB, "p opens status", failed)
	_ok(bool(Game.inventory_open), "status pauses the clock", failed)
	_ok(str(boot._menu.page()) == "", "p does not pause", failed)
	_expect_sheet(boot, balance, failed)
	_ok(_hot(boot, "power_strength") and not _hot(boot, "power_defence") and not _hot(boot, "power_speed"), "active power", failed)
	_forbid(boot, failed)
	_inside(boot, failed)
	boot.press_key(KEY_P)
	_ok(str(boot._chrome.mode) == "" and not Game.inventory_open, "p closes status", failed)
	boot.press_key(KEY_I)
	_ok(str(boot._chrome.mode) == "inventory" and int(boot._chrome.tab) == 0, "i opens satchel", failed)
	var status_tab: Vector2 = boot._chrome.target_center("tab_3")
	_ok(status_tab.x >= 0 and str(_row(boot, "tab_3")["label"]) == "STATUS", "status tab header", failed)
	boot.click_at(status_tab)
	_ok(int(boot._chrome.tab) == StatusSheet.TAB and _label(boot, "mage_level").begins_with("Mage_Level"), "click status", failed)
	_ok(_label(boot, "spell_eml").begins_with("Spell_EML"), "spell field", failed)
	boot.press_key(KEY_ESCAPE)
	_ok(str(boot._chrome.mode) == "" and str(boot._menu.page()) == "", "esc closes status", failed)
	boot.press_key(KEY_I)
	for _step in StatusSheet.TAB:
		boot.press_key(KEY_RIGHT)
	_ok(int(boot._chrome.tab) == StatusSheet.TAB and _label(boot, "name") != "", "right reaches status", failed)
	boot.press_key(KEY_LEFT)
	_ok(int(boot._chrome.tab) == StatusSheet.TAB - 1, "left leaves status", failed)
	boot.press_key(KEY_RIGHT)
	_ok(int(boot._chrome.tab) == StatusSheet.TAB, "right returns", failed)
	boot.press_key(KEY_RIGHT)
	_ok(int(boot._chrome.tab) == 4 and str(_row(boot, "tab_4")["label"]) == "HERBS", "right opens herbs", failed)
	boot.press_key(KEY_RIGHT)
	_ok(int(boot._chrome.tab) == 0, "right wraps to satchel", failed)
	boot.press_key(KEY_LEFT)
	_ok(int(boot._chrome.tab) == 4, "left wraps to herbs", failed)
	boot.press_key(KEY_LEFT)
	_ok(int(boot._chrome.tab) == StatusSheet.TAB, "left returns to status", failed)
	boot.click_at(boot._chrome.target_center("close"))
	_ok(str(boot._chrome.mode) == "", "x closes status", failed)
	boot.press_key(KEY_I)
	boot.press_key(KEY_P)
	_ok(int(boot._chrome.tab) == StatusSheet.TAB, "p jumps to status", failed)
	boot.press_key(KEY_P)
	boot.confirm_preset(2)
	boot.press_key(KEY_P)
	var pc: Dictionary = Game.session["party"][0]
	var level := int(pc["mana"]["level"])
	var circle := int(pc["mana"]["circle"])
	var mage := Formulas.mage_level(level, circle)
	var spell := Formulas.spell_eml(level, circle, balance)
	_ok(_label(boot, "mana") == "MANA %d" % level, "mana level", failed)
	_ok(_label(boot, "mage_level") == "Mage_Level %d" % mage, "mage level field", failed)
	_ok(_label(boot, "spell_eml") == "Spell_EML %d" % spell, "spell eml field", failed)
	_ok(_label(boot, "mage_level") != _label(boot, "spell_eml") and mage != spell, "fields stay distinct", failed)
	_ok(_label(boot, "spells").find("First Circle Bolt") >= 0, "known spell", failed)
	_ok(_label(boot, "spell_1").find("First Circle Ward") >= 0, "known ward", failed)
	_ok(not _hot(boot, "power_strength") and not _hot(boot, "power_defence") and not _hot(boot, "power_speed"), "mage powers quiet", failed)
	_forbid(boot, failed)
	_inside(boot, failed)
	pc = Game.session["party"][0]
	pc["weapon_arts"]["equipped_id"] = "wa_forge_god"
	pc["weapon_arts"]["learned"] = [{"weapon_art_id": "wa_forge_god", "highest_stance": 2}]
	boot._refresh_bag()
	_ok(_label(boot, "art") == "ART Forge God 2", "weapon art stance", failed)
	Game.session = ProgressRules.apply_success(Game.session, balance, [])
	boot._refresh_bag()
	_ok(_label(boot, "core") == "CORE OPEN", "lower core", failed)
	_ok(_label(boot, "imbued") == "IMBUED WOOD", "imbued attribute", failed)
	var raised: Dictionary = Game.session["party"][0]
	_ok(_label(boot, "mage_level") == "Mage_Level %d" % Formulas.mage_level(int(raised["mana"]["level"]), int(raised["mana"]["circle"])), "mage level follows breakthrough", failed)
	_forbid(boot, failed)
	boot.press_key(KEY_P)
	boot.show_combat()
	boot.press_key(KEY_P)
	_ok(str(boot._chrome.mode) == "combat_bag" and int(boot._chrome.tab) == StatusSheet.TAB, "p during combat", failed)
	_ok(boot._chrome._panel_rect().size.x == int(balance["hud"]["inventory_panel"]["w"]), "full panel", failed)
	_ok(_label(boot, "spell_eml") != "" and not Game.inventory_open, "combat sheet", failed)
	boot.press_key(KEY_P)
	_ok(str(boot._chrome.mode) == "" and str(Game.mode) == "combat", "combat remains", failed)
	_reset(boot)
	return failed


static func _expect_sheet(boot: Node, balance: Dictionary, failed: Array) -> void:
	var pc: Dictionary = Game.session["party"][0]
	var stats: Dictionary = pc["stats"]
	var level := int(pc["mana"]["level"])
	var max_hp := Formulas.max_hp(stats, level, balance) + int(pc.get("bonus_max_hp", 0))
	var defence := EffectRules.trait_base_def(Formulas.base_def(stats, balance), str(pc["traits"][0]), balance)
	var resist := Resistance.resistance_points(int(stats["con"]), level, false, 0, 0, balance)
	_ok(_label(boot, "name") == "NAME Blade Student", "name", failed)
	_ok(_label(boot, "species") == "SPECIES HUMAN", "species", failed)
	_ok(_label(boot, "heritage") == "TRAIT Forged Body", "heritage", failed)
	for key in ["str", "con", "dex", "int", "luk"]:
		_ok(_label(boot, key) == "%s %d" % [key.to_upper(), int(stats[key])], key, failed)
	_ok(_label(boot, "hp") == "HP %d/%d" % [int(pc["hp"]), max_hp], "hp", failed)
	_ok(_label(boot, "atb") == "ATB %d" % int(round(Formulas.base_spd(stats, balance))), "atb", failed)
	_ok(_label(boot, "defence") == "Defence %d" % int(round(defence)), "defence", failed)
	_ok(_label(boot, "resist") == "RESIST %d" % resist, "resist", failed)
	_ok(_label(boot, "stream").begins_with("STREAM %d%% " % int(pc["mana"]["stream_pct"])), "stream", failed)
	_ok(_label(boot, "circle") == "CIRCLE %d" % int(pc["mana"]["circle"]), "circle", failed)
	_ok(_label(boot, "method") == "METHOD Basic Sword", "method", failed)
	_ok(_label(boot, "spells") == "SPELLS NONE", "spells", failed)
	_ok(_label(boot, "tier") == "TIER NOVICE", "tier", failed)
	_ok(_label(boot, "art") == "ART NONE", "art", failed)
	_ok(_label(boot, "strain") == "STRAIN %d SAFE" % int(pc["strain"]), "strain", failed)
	_ok(_label(boot, "rot") == "ROT NONE", "rot", failed)
	_ok(_label(boot, "core") == "CORE SHUT", "core", failed)
	_ok(_label(boot, "imbued") == "IMBUED NONE", "imbued", failed)
	_ok(_label(boot, "power_strength") == "Strength", "strength", failed)
	_ok(_label(boot, "power_defence") == "Defence", "defence power", failed)
	_ok(_label(boot, "power_speed") == "Speed", "speed", failed)
	var built: Array = StatusSheet.build(Game.session, balance)
	for entry in built:
		var field: Dictionary = entry
		_ok(_label(boot, str(field["id"])) == str(field["label"]), "drawn %s" % field["id"], failed)


static func _forbid(boot: Node, failed: Array) -> void:
	var texts := PackedStringArray()
	for row in boot._chrome.targets():
		texts.append(str(row["label"]))
	var hit := HudViewModel.contains_forbidden(texts, HudViewModel.forbidden_label_list())
	_ok(hit == "", "forbidden %s" % hit, failed)
	var blob := "\n".join(texts)
	_ok(blob.find("Defense") < 0, "defence spelling", failed)


static func _inside(boot: Node, failed: Array) -> void:
	var panel := Rect2(boot._chrome._panel_rect())
	var hint_y := panel.position.y + panel.size.y - 12.0
	for row in boot._chrome.targets():
		var rect: Rect2 = row["rect"]
		var id := str(row["id"])
		if rect.position.x < panel.position.x or rect.position.y < panel.position.y:
			failed.append("origin %s" % id)
		if rect.position.x + rect.size.x > panel.position.x + panel.size.x + 0.1:
			failed.append("wide %s" % id)
		if rect.position.y + rect.size.y > hint_y + 0.1:
			failed.append("low %s" % id)


static func _row(boot: Node, id: String) -> Dictionary:
	for row in boot._chrome.targets():
		if str(row["id"]) == id:
			return row
	return {}


static func _label(boot: Node, id: String) -> String:
	return str(_row(boot, id).get("label", ""))


static func _hot(boot: Node, id: String) -> bool:
	return bool(_row(boot, id).get("hot", false))


static func _reset(boot: Node) -> void:
	if is_instance_valid(boot):
		boot.free()
	Game.session = {}
	Game.paused = false
	Game.mode = "explore"
	Game.inventory_open = false


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)
