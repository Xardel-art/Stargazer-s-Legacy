extends RefCounted

## Gates, parchment enter, visible fights, and forfeit.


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
	boot.confirm_preset(0)
	boot._node = "node_academy"
	boot.show_roads()
	boot.click_at(Vector2(144, 216))
	_ok(not boot._on_roads and str(Game.zone_id) == "academy_courtyard", "click current node enters", failed)
	var gold := int(Game.session["gold"])
	boot._enter_zone("whispering_ford", false)
	_ok(str(Game.mode) == "explore", "ford waits", failed)
	_ok(boot._room.count_kind("foe") >= 3, "ford foes", failed)
	_ok(boot._room.count_kind("gate") >= 1, "ford gate", failed)
	_ok(boot._room.count_kind("banner") >= 1 and boot._room.count_kind("trigger") >= 1, "ford banner", failed)
	boot.arrive(Vector2i(10, 10))
	_ok(str(Game.mode) == "combat", "ford trigger", failed)
	_forfeit_menu(boot, failed)
	_ok(str(Game.mode) == "explore" and str(Game.zone_id) == "whispering_ford", "forfeit stays in the ford", failed)
	_ok(not bool(Game.session["flags"].get("ford_cleared", false)), "forfeit gives no ford reward", failed)
	_ok(int(Game.session["gold"]) == gold, "forfeit gives no gold", failed)
	_ok(boot._room.cell() == Vector2i(4, 4), "forfeit returns to the spawn", failed)
	_ok(_hp_safe(balance), "forfeit restores hp", failed)
	_ok(boot._room.count_kind("gate") >= 1, "gate remains", failed)
	boot.arrive(Vector2i(10, 18))
	_ok(boot._on_roads and str(boot._node) == "node_ford", "ford gate opens the road", failed)
	boot._enter_zone("ley_ruins", false)
	_ok(boot._room.count_kind("foe") >= 2 and boot._room.count_kind("gate") >= 1, "ley foes and gate", failed)
	boot.arrive(Vector2i(12, 8))
	_ok(str(Game.mode) == "combat", "ley trigger", failed)
	boot._fight.units = [boot._fight.units[0]]
	boot._fight.outcome = ""
	_forfeit_menu(boot, failed)
	_ok(str(Game.mode) == "explore" and boot._fight == null, "forfeit clears a stuck fight", failed)
	_ok(str(Game.zone_id) == "ley_ruins", "stuck fight stays in the ruins", failed)
	boot.arrive(Vector2i(14, 26))
	_ok(boot._on_roads and str(boot._node) == "node_ruins", "ruins gate opens the road", failed)
	boot._enter_zone("verdant_5b_heart", false)
	_ok(boot._room._walkable(Vector2i(8, 11)), "alpha tile is open", failed)
	_ok(boot._room.count_kind("foe") >= 1 and boot._room.has_role("mob_verdant_alpha"), "alpha visible", failed)
	boot.arrive(Vector2i(8, 13))
	_ok(str(Game.mode) == "combat", "alpha trigger", failed)
	_forfeit_menu(boot, failed)
	_ok(not bool(Game.session["flags"].get("alpha_cleared", false)), "forfeit skips the alpha", failed)
	boot._enter_zone("academy_yard", false)
	_ok(boot._room.has_role("yard") and boot._room.count_kind("foe") >= 1, "yard partner and npc", failed)
	boot.arrive(Vector2i(20, 16))
	_ok(str(Game.mode) == "combat" and str(boot._fight.units[1]["name"]) == "Armoured Guard", "spar starts", failed)
	_forfeit_menu(boot, failed)
	_ok(str(Game.mode) == "explore" and str(Game.zone_id) == "academy_yard", "spar forfeit", failed)
	boot.press_key(KEY_P)
	_ok(int(boot._chrome.tab) == StatusSheet.TAB and str(boot._chrome.mode) == "inventory", "status still opens", failed)
	boot.press_key(KEY_P)
	_reset(boot)
	return failed


static func _forfeit_menu(boot: Node, failed: Array) -> void:
	boot.press_key(KEY_ESCAPE)
	_ok(str(boot._menu.page()) == "pause", "esc opens combat menu", failed)
	boot.press_key(KEY_DOWN)
	boot.press_key(KEY_ENTER)
	_ok(str(boot._menu.page()) == "forfeit", "forfeit asks first", failed)
	boot.press_key(KEY_DOWN)
	boot.press_key(KEY_ENTER)
	_ok(str(boot._menu.page()) == "pause" and str(Game.mode) == "combat", "stay keeps the fight", failed)
	boot.press_key(KEY_ENTER)
	boot.press_key(KEY_ENTER)
	_ok(str(boot._menu.page()) == "" and not Game.paused, "forfeit closes the menu", failed)


static func _hp_safe(balance: Dictionary) -> bool:
	var pc: Dictionary = Game.session["party"][0]
	var max_hp := M7Formulas.hp_max(pc["stats"], pc["cores"], M7Data.rules(), M7Cores.passives(pc["cores"])) + int(pc.get("bonus_max_hp", 0))
	return int(pc["hp"]) == maxi(1, max_hp)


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
