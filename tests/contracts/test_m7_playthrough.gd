extends RefCounted

## Headless playthrough driven by real ATB ticks. No forced readiness.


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
	boot.confirm_preset(1)
	_ok(str(Game.session["party"][0]["equipped_weapon"]) == "sword", "fist preset still gets the sword", failed)
	boot._enter_zone("academy_yard", false)
	boot.arrive(Vector2i(20, 16))
	_ok(str(Game.mode) == "combat" and boot._fight != null, "enter combat", failed)
	_ok(boot._room.count_kind("banner") == 0, "fight banner hidden", failed)
	var fight: AtbFight = boot._fight
	fight.force_hit = true
	_ok(str(fight.units[1]["name"]) == "Armoured Guard", "yard foe is the guard", failed)
	_ok(_wait_player(fight, balance), "first turn starts from ticks", failed)
	var turns := 0
	# Turn 1: move
	var moved := false
	for cell in fight.reachable(fight.units[0]):
		if fight.move_to(cell):
			moved = true
			break
	_ok(moved, "moved on a real turn", failed)
	fight.wait_turn()
	turns += 1
	_ok(_wait_player(fight, balance), "second turn starts", failed)
	# Turn 2: front
	_place(fight, "sw")
	var hp := int(fight.units[1]["hp"])
	fight.basic_attack(Vector2i(int(fight.units[1]["x"]), int(fight.units[1]["y"])))
	_ok(int(fight.units[1]["hp"]) < hp and fight.last_arc == "front", "front attack", failed)
	turns += 1
	_restore(fight)
	_ok(_wait_player(fight, balance), "third turn starts", failed)
	# Turn 3: side
	_place(fight, "se")
	hp = int(fight.units[1]["hp"])
	fight.basic_attack(Vector2i(int(fight.units[1]["x"]), int(fight.units[1]["y"])))
	_ok(int(fight.units[1]["hp"]) < hp and fight.last_arc == "side", "side attack", failed)
	turns += 1
	_restore(fight)
	_ok(_wait_player(fight, balance), "fourth turn starts", failed)
	# Turn 4: back
	_place(fight, "ne")
	hp = int(fight.units[1]["hp"])
	fight.basic_attack(Vector2i(int(fight.units[1]["x"]), int(fight.units[1]["y"])))
	_ok(int(fight.units[1]["hp"]) < hp and fight.last_arc == "back", "back attack", failed)
	turns += 1
	_restore(fight)
	_ok(_wait_player(fight, balance), "fifth turn starts", failed)
	boot.press_key(KEY_1)
	_ok(str(fight.menu) == "attack", "attack menu", failed)
	boot.press_key(KEY_ESCAPE)
	_ok(str(fight.menu) == "", "esc closes submenu", failed)
	boot.press_key(KEY_2)
	_ok(str(fight.menu) == "defence", "defence menu", failed)
	var riposte := -1
	for i in fight.submenu.size():
		if str(fight.submenu[i].get("id", "")) == "wa_guarded_riposte":
			riposte = i
	if riposte >= 0:
		fight.choose_entry(riposte)
	_ok(not fight.units[0].get("guard", {}).is_empty(), "guard remains after defence", failed)
	turns += 1
	_restore(fight)
	_ok(_wait_player(fight, balance), "sixth turn starts", failed)
	boot.press_key(KEY_3)
	_ok(str(fight.menu) == "runes", "runes menu", failed)
	fight.close_menu()
	boot.press_key(KEY_4)
	_ok(not fight.player_ready(), "wait used", failed)
	turns += 1
	_ok(turns >= 5, "played at least 5 turns", failed)
	boot.press_key(KEY_ESCAPE)
	_ok(str(boot._menu.page()) == "pause", "esc opens pause", failed)
	boot.press_key(KEY_DOWN)
	boot.press_key(KEY_ENTER)
	_ok(str(boot._menu.page()) == "forfeit", "forfeit asks first", failed)
	boot.press_key(KEY_ENTER)
	_ok(str(boot._menu.page()) == "" and str(Game.mode) == "explore", "forfeit leaves fight", failed)
	_ok(boot._fight == null and boot._board == null, "combat ui hidden", failed)
	boot.press_key(KEY_P)
	_ok(int(boot._chrome.tab) == StatusSheet.TAB, "status still opens", failed)
	boot.press_key(KEY_P)
	boot.press_key(KEY_I)
	for _step in 4:
		boot.press_key(KEY_RIGHT)
	_ok(int(boot._chrome.tab) == 4, "herbs tab remains", failed)
	_reset(boot)
	return failed


static func _wait_player(fight: AtbFight, balance: Dictionary) -> bool:
	var steps := 0
	while fight != null and not fight.player_ready() and fight.outcome == "" and steps < 600:
		fight.tick(0.08, balance)
		steps += 1
	return fight != null and fight.player_ready()


static func _place(fight: AtbFight, facing: String) -> void:
	fight.units[1]["x"] = int(fight.units[0]["x"])
	fight.units[1]["y"] = int(fight.units[0]["y"]) - 1
	fight.units[1]["facing"] = facing
	fight.units[1]["alive"] = true
	fight.units[1]["hp"] = int(fight.units[1]["max_hp"])


static func _restore(fight: AtbFight) -> void:
	fight.units[1]["alive"] = true
	fight.units[1]["hp"] = int(fight.units[1]["max_hp"])
	fight.units[0]["alive"] = true
	fight.units[0]["hp"] = maxi(20, int(fight.units[0]["hp"]))
	fight.outcome = ""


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
