extends RefCounted

## Drives the real main scene: creation, travel, Esc, shop, and save rebuild.


static func run(balance: Dictionary) -> Array:
	var failed: Array = []
	var tree := Engine.get_main_loop() as SceneTree
	var packed: PackedScene = load("res://scenes/m4/m4_boot.tscn")
	var boot: Node = packed.instantiate()
	tree.root.add_child(boot)
	boot.boot_now()
	_ok(boot._chrome != null, "boot ready", failed)
	if boot._chrome == null:
		boot.free()
		return failed
	_ok(boot.handle_esc(), "creation consumes esc", failed)
	_ok(str(boot._chrome.mode) == "creation" and bool(tree.root.get_node("Game").paused), "creation stays paused", failed)
	_ok(str(boot._menu.page()) == "", "esc did not open pause", failed)
	boot.confirm_preset(0)
	_ok(str(Game.session["party"][0]["methods"]["equipped_id"]) == "method_basic_sword", "preset 1 blade", failed)
	boot.confirm_preset(1)
	_ok(str(Game.session["party"][0]["methods"]["equipped_id"]) == "method_pugnum", "preset 2 fist", failed)
	boot.confirm_preset(2)
	_ok(str(Game.session["party"][0]["mana"]["path"]) == "mage", "preset 3 mage", failed)
	boot.confirm_preset(3)
	_ok(str(Game.session["party"][0]["traits"][0]) == "trait_wanderer", "preset 4 optional", failed)
	_ok(boot.confirm_custom("dwarf", {"str": 6, "con": 4, "dex": 4, "int": 4, "luk": 4}), "dwarf custom", failed)
	_ok(str(Game.session["party"][0]["species"]) == "dwarf", "species kept", failed)
	_ok(not boot.confirm_custom("human", {"str": 10, "con": 10, "dex": 10, "int": 10, "luk": 10}), "reject overspent", failed)
	var roads: Array = boot.travel_choices()
	var cross := _index_dest(roads, "node_crossroads")
	_ok(cross >= 0, "academy road to hamlet", failed)
	_ok(boot.travel_to(cross), "travel to hamlet", failed)
	_ok(str(boot._node) == "node_crossroads", "node moved", failed)
	_ok(str(Game.zone_id) == "crossroads", "room zone follows", failed)
	Game.session["flags"]["ford_cleared"] = false
	var locked: Array = boot.travel_choices()
	_ok(_index_dest(locked, "node_ford") >= 0, "ford road open", failed)
	_ok(_index_dest(locked, "node_ruins") >= 0 and _index_dest(locked, "node_verdant") >= 0, "ruins and verdant", failed)
	boot._node = "node_ford"
	Game.session["flags"]["ford_cleared"] = false
	_ok(_index_dest(boot.travel_choices(), "node_ruins") < 0, "ruins locked", failed)
	Game.session["flags"]["ford_cleared"] = true
	_ok(_index_dest(boot.travel_choices(), "node_ruins") >= 0, "ruins unlock", failed)
	boot._node = "node_crossroads"
	Game.session["flags"]["ford_cleared"] = false
	boot.show_inventory(0)
	_ok(str(boot._chrome.mode) == "inventory", "inventory open", failed)
	_ok(boot.handle_esc(), "esc closes inventory", failed)
	_ok(str(boot._chrome.mode) == "" and str(boot._menu.page()) == "", "pause stayed closed", failed)
	_ok(not boot.shop_buy("item_void_pill"), "void pill refused", failed)
	_ok(not boot.shop_buy("item_academy_sword"), "unsold weapon refused", failed)
	_ok(not boot.shop_buy("item_refined_blooming_pill"), "null price refused", failed)
	_ok(boot.shop_buy("item_crossroads_tonic"), "tonic sold", failed)
	var zone_before := str(Game.session["location"]["zone_id"])
	_ok(boot.save_slot(1), "save slot", failed)
	var verdant := _index_dest(boot.travel_choices(), "node_verdant")
	_ok(boot.travel_to(verdant), "travel verdant", failed)
	_ok(str(Game.zone_id) != zone_before, "left the saved zone", failed)
	_ok(boot.load_slot(1), "load slot", failed)
	_ok(str(Game.session["location"]["zone_id"]) == zone_before, "session restored", failed)
	_ok(str(Game.zone_id) == zone_before and str(boot._node) == str(Game.session["location"]["overworld_node"]), "scene rebuilt", failed)
	var bad := FileAccess.open("user://saves/slot_3.json", FileAccess.WRITE)
	bad.store_string("{\"version\":2}")
	bad.close()
	var keep := str(Game.session["location"]["zone_id"])
	_ok(not boot.load_slot(3), "corrupt save rejected", failed)
	_ok(str(Game.session["location"]["zone_id"]) == keep, "corrupt load kept the session", failed)
	boot.free()
	Game.session = {}
	Game.paused = false
	Game.mode = "explore"
	Game.inventory_open = false
	return failed


static func _index_dest(rows: Array, dest: String) -> int:
	for i in rows.size():
		if str(rows[i]["dest"]) == dest:
			return i
	return -1


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)
