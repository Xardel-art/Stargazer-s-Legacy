extends RefCounted

## Status tab of the unified game window: KEY_C, STATUS sheet, and the §4.4 fields.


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
	boot.press_key(KEY_C)
	_ok(str(boot._chrome.mode) == "creation", "creation ignores c", failed)
	boot.confirm_preset(0)
	boot.press_key(KEY_C)
	_ok(str(boot._chrome.mode) == "inventory" and int(boot._chrome.tab) == StatusSheet.TAB, "c opens status", failed)
	_ok(bool(Game.inventory_open), "status pauses the clock", failed)
	_ok(str(boot._menu.page()) == "", "c does not pause", failed)
	_expect_sheet(boot, balance, failed)
	_ok(_label(boot, "core").begins_with("CORES"), "cores shown", failed)
	_forbid(boot, failed)
	_inside(boot, failed)
	boot.press_key(KEY_C)
	_ok(str(boot._chrome.mode) == "" and not Game.inventory_open, "c closes status", failed)
	boot.press_key(KEY_I)
	_ok(str(boot._chrome.mode) == "inventory" and int(boot._chrome.tab) == GameWindow.TAB_INVENTORY, "i opens inventory", failed)
	var status_tab: Vector2 = boot._chrome.target_center("tab_0")
	_ok(status_tab.x >= 0 and str(_row(boot, "tab_0")["label"]) == "STATUS", "status tab header", failed)
	boot.click_at(status_tab)
	_ok(int(boot._chrome.tab) == StatusSheet.TAB and _label(boot, "mana").begins_with("MANA"), "click status", failed)
	_ok(_label(boot, "mastery").begins_with("MASTERY"), "mastery field", failed)
	boot.press_key(KEY_ESCAPE)
	_ok(str(boot._chrome.mode) == "" and str(boot._menu.page()) == "", "esc closes status", failed)
	boot.press_key(KEY_I)
	boot.press_key(KEY_LEFT)
	_ok(int(boot._chrome.tab) == StatusSheet.TAB and _label(boot, "name") != "", "left reaches status", failed)
	boot.press_key(KEY_RIGHT)
	_ok(int(boot._chrome.tab) == GameWindow.TAB_INVENTORY, "right returns inventory", failed)
	boot.press_key(KEY_RIGHT)
	_ok(int(boot._chrome.tab) == GameWindow.TAB_ABILITIES, "right opens abilities", failed)
	boot.press_key(KEY_RIGHT)
	_ok(int(boot._chrome.tab) == ImmersionSheet.TAB and str(_row(boot, "tab_3")["label"]) == "SKILL", "right opens skills", failed)
	boot.press_key(KEY_RIGHT)
	_ok(int(boot._chrome.tab) == GameWindow.TAB_QUESTS and str(_row(boot, "tab_4")["label"]) == "QUEST", "right opens quests", failed)
	boot.press_key(KEY_RIGHT)
	_ok(int(boot._chrome.tab) == GameWindow.TAB_TEAM, "right opens team", failed)
	boot.press_key(KEY_RIGHT)
	_ok(int(boot._chrome.tab) == StatusSheet.TAB, "right wraps to status", failed)
	boot.press_key(KEY_LEFT)
	_ok(int(boot._chrome.tab) == GameWindow.TAB_TEAM, "left wraps to team", failed)
	boot.click_at(boot._chrome.target_center("close"))
	_ok(str(boot._chrome.mode) == "", "x closes status", failed)
	boot.press_key(KEY_I)
	boot.press_key(KEY_C)
	_ok(int(boot._chrome.tab) == StatusSheet.TAB, "c jumps to status", failed)
	boot.press_key(KEY_C)
	boot.confirm_preset(2)
	boot.press_key(KEY_C)
	var pc: Dictionary = Game.session["party"][0]
	_ok(_label(boot, "mana").begins_with("MANA "), "mana reserve", failed)
	_ok(_label(boot, "knowledge").begins_with("KNOWLEDGE"), "knowledge field", failed)
	_ok(_label(boot, "atk").begins_with("ATK"), "atk field", failed)
	_ok(_label(boot, "mdef").begins_with("MDEF"), "mdef field", failed)
	_forbid(boot, failed)
	_inside(boot, failed)
	pc = Game.session["party"][0]
	boot._refresh_bag()
	_ok(_label(boot, "crit").begins_with("CRIT"), "crit field", failed)
	_ok(_label(boot, "core").begins_with("CORES L4"), "lower core", failed)
	_forbid(boot, failed)
	boot.press_key(KEY_C)
	boot.show_combat()
	boot.press_key(KEY_C)
	_ok(str(boot._chrome.mode) == "combat_bag" and int(boot._chrome.tab) == StatusSheet.TAB, "c during combat", failed)
	_ok(boot._chrome._panel_rect().size.x == int(balance["hud"]["inventory_panel"]["w"]), "full panel", failed)
	_ok(_label(boot, "mana") != "" and not Game.inventory_open, "combat sheet", failed)
	boot.press_key(KEY_C)
	_ok(str(boot._chrome.mode) == "" and str(Game.mode) == "combat", "combat remains", failed)
	_reset(boot)
	return failed


static func _expect_sheet(boot: Node, balance: Dictionary, failed: Array) -> void:
	var pc: Dictionary = Game.session["party"][0]
	var stats: Dictionary = pc["stats"]
	var cores: Dictionary = pc["cores"]
	var max_hp := M7Formulas.hp_max(stats, cores, M7Data.rules(), M7Cores.passives(cores)) + int(pc.get("bonus_max_hp", 0))
	var resist := Resistance.resistance_points(int(stats["con"]), int(pc["mana"]["level"]), false, 0, 0, balance)
	_ok(_label(boot, "name") == "NAME Canal Blade", "name", failed)
	_ok(_label(boot, "species") == "SPECIES HUMAN", "species", failed)
	for key in ["str", "con", "dex", "int", "luk"]:
		_ok(_label(boot, key) == "%s %d" % [key.to_upper(), int(stats[key])], key, failed)
	_ok(_label(boot, "hp") == "HP %d/%d" % [int(pc["hp"]), max_hp], "hp", failed)
	_ok(_label(boot, "defence").begins_with("DEF"), "defence", failed)
	_ok(_label(boot, "mastery").begins_with("MASTERY"), "mastery", failed)
	_ok(_label(boot, "mana").begins_with("MANA "), "mana", failed)
	_ok(_label(boot, "atk").begins_with("ATK"), "atk", failed)
	_ok(_label(boot, "mdef").begins_with("MDEF"), "mdef", failed)
	_ok(_label(boot, "core").begins_with("CORES"), "core", failed)
	_ok(_label(boot, "knowledge") == "KNOWLEDGE 3", "knowledge", failed)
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
