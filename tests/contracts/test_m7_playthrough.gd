extends RefCounted

## Headless playthrough: enter combat, move, flank, use each menu option, forfeit.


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
	boot._enter_zone("academy_yard", false)
	boot.arrive(Vector2i(20, 16))
	_ok(str(Game.mode) == "combat" and boot._fight != null, "enter combat", failed)
	_ok(boot._combat_menu != null, "combat ui present", failed)
	_ok(boot._board != null, "tile board present", failed)
	var fight: AtbFight = boot._fight
	fight.force_hit = true
	_freeze(fight)
	fight.force_player_ready()
	var start := Vector2i(int(fight.units[0]["x"]), int(fight.units[0]["y"]))
	var foe := Vector2i(int(fight.units[1]["x"]), int(fight.units[1]["y"]))
	var moved := false
	for cell in fight.reachable(fight.units[0]):
		if fight.move_to(cell):
			moved = true
			break
	_ok(moved or start != foe, "moved on the grid", failed)
	fight.force_player_ready()
	_place_front(fight)
	var hp := int(fight.units[1]["hp"])
	fight.basic_attack(Vector2i(int(fight.units[1]["x"]), int(fight.units[1]["y"])))
	_ok(int(fight.units[1]["hp"]) < hp and fight.last_arc == "front", "front attack", failed)
	fight.units[1]["hp"] = int(fight.units[1]["max_hp"])
	fight.units[1]["alive"] = true
	fight.force_player_ready()
	_place_side(fight)
	hp = int(fight.units[1]["hp"])
	fight.basic_attack(Vector2i(int(fight.units[1]["x"]), int(fight.units[1]["y"])))
	_ok(int(fight.units[1]["hp"]) < hp and fight.last_arc == "side", "side attack", failed)
	fight.units[1]["hp"] = int(fight.units[1]["max_hp"])
	fight.units[1]["alive"] = true
	fight.force_player_ready()
	_place_back(fight)
	hp = int(fight.units[1]["hp"])
	fight.basic_attack(Vector2i(int(fight.units[1]["x"]), int(fight.units[1]["y"])))
	_ok(int(fight.units[1]["hp"]) < hp and fight.last_arc == "back", "back attack", failed)
	fight.units[1]["hp"] = int(fight.units[1]["max_hp"])
	fight.units[1]["alive"] = true
	fight.force_player_ready()
	boot.press_key(KEY_1)
	_ok(str(fight.menu) == "attack" and fight.submenu.size() > 0, "attack menu", failed)
	boot.press_key(KEY_ESCAPE)
	_ok(str(fight.menu) == "" and str(boot._menu.page()) == "", "esc closes submenu", failed)
	fight.force_player_ready()
	boot.press_key(KEY_2)
	_ok(str(fight.menu) == "defence", "defence menu", failed)
	if fight.submenu.size() > 0:
		fight.choose_entry(0)
	fight.close_menu()
	if str(boot._menu.page()) != "":
		boot.press_key(KEY_ESCAPE)
	_freeze(fight)
	fight.force_player_ready()
	boot.press_key(KEY_3)
	_ok(str(fight.menu) == "runes", "runes menu", failed)
	var talisman := -1
	for i in fight.submenu.size():
		if str(fight.submenu[i].get("kind", "")) == "talisman":
			talisman = i
	if talisman >= 0:
		fight.choose_entry(talisman)
		if not fight.pending_skill.is_empty():
			fight.click_tile(Vector2i(int(fight.units[1]["x"]), int(fight.units[1]["y"])))
	fight.close_menu()
	fight.units[1]["hp"] = int(fight.units[1]["max_hp"])
	fight.units[1]["alive"] = true
	_freeze(fight)
	fight.force_player_ready()
	boot.press_key(KEY_4)
	_ok(not fight.player_ready() or bool(fight.units[0].get("waited", false)) or float(fight.units[0]["atb"]) < 100.0, "wait used", failed)
	boot.press_key(KEY_ESCAPE)
	_ok(str(boot._menu.page()) == "pause", "esc opens pause", failed)
	boot.press_key(KEY_DOWN)
	boot.press_key(KEY_ENTER)
	_ok(str(boot._menu.page()) == "forfeit", "forfeit asks first", failed)
	boot.press_key(KEY_ENTER)
	_ok(str(boot._menu.page()) == "" and str(Game.mode) == "explore", "forfeit leaves fight", failed)
	_ok(boot._fight == null and boot._board == null, "combat ui hidden", failed)
	_ok(str(Game.zone_id) == "academy_yard", "returns to the area", failed)
	_ok(not bool(Game.session["flags"].get("ford_cleared", false)), "forfeit no reward", failed)
	boot.press_key(KEY_P)
	_ok(int(boot._chrome.tab) == StatusSheet.TAB, "status still opens", failed)
	boot.press_key(KEY_P)
	boot.press_key(KEY_I)
	boot.press_key(KEY_RIGHT)
	boot.press_key(KEY_RIGHT)
	boot.press_key(KEY_RIGHT)
	boot.press_key(KEY_RIGHT)
	_ok(int(boot._chrome.tab) == 4, "herbs tab remains", failed)
	_reset(boot)
	return failed


static func _freeze(fight) -> void:
	if fight == null:
		return
	for i in range(1, fight.units.size()):
		fight.units[i]["atb"] = 0.0
		fight.units[i]["alive"] = true
		if int(fight.units[i]["hp"]) <= 0:
			fight.units[i]["hp"] = int(fight.units[i]["max_hp"])
	fight.outcome = ""
	fight.units[0]["hp"] = maxi(1, int(fight.units[0]["hp"]))
	fight.units[0]["alive"] = true


static func _place_front(fight) -> void:
	fight.units[1]["x"] = 20
	fight.units[1]["y"] = 16
	fight.units[1]["facing"] = "sw"
	fight.units[0]["x"] = 20
	fight.units[0]["y"] = 17
	fight.units[1]["facing"] = "sw"


static func _place_side(fight) -> void:
	fight.units[1]["x"] = 20
	fight.units[1]["y"] = 16
	fight.units[1]["facing"] = "se"
	fight.units[0]["x"] = 20
	fight.units[0]["y"] = 17


static func _place_back(fight) -> void:
	fight.units[1]["x"] = 20
	fight.units[1]["y"] = 16
	fight.units[1]["facing"] = "ne"
	fight.units[0]["x"] = 20
	fight.units[0]["y"] = 17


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
