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
	var mapped := VirtualViewport.to_virtual(Vector2(100, 80), Vector2(20, 10), 2)
	_ok(is_equal_approx(mapped.x, 40.0) and is_equal_approx(mapped.y, 35.0), "mouse maps at 2x", failed)
	var mapped_full := VirtualViewport.to_virtual(Vector2(768 * 2, 432 * 2), Vector2.ZERO, 2)
	_ok(is_equal_approx(mapped_full.x, 768.0) and is_equal_approx(mapped_full.y, 432.0), "mouse maps at 2x", failed)
	boot.click_at(boot._chrome.target_center("customize"))
	_ok(boot._custom, "click customize", failed)
	var species_before := int(boot._species_i)
	boot.click_at(boot._chrome.target_center("species"))
	_ok(boot._species_i != species_before, "click species", failed)
	var str_before := int(boot._build["str"])
	boot.click_at(boot._chrome.target_center("plus_0"))
	_ok(int(boot._build["str"]) == str_before + 1, "click plus", failed)
	boot.click_at(boot._chrome.target_center("confirm"))
	_ok(str(boot._chrome.mode) == "creation", "confirm waits", failed)
	boot.click_at(boot._chrome.target_center("preset_0"))
	_ok(str(Game.session["party"][0]["methods"]["equipped_id"]) == "method_basic_sword", "click preset", failed)
	boot._talk(["Hello."])
	boot.press_key(KEY_ESCAPE)
	_ok(str(boot._chrome.mode) == "", "talk enter", failed)
	boot._talk(["Hello."])
	boot.press_key(KEY_ESCAPE)
	_ok(str(boot._chrome.mode) == "", "talk space", failed)
	boot._talk(["Hello."])
	boot.click_at(boot._dialogue.target_center("goodbye") if boot._dialogue != null else boot._chrome.target_center("title"))
	_ok(str(boot._chrome.mode) == "" and (boot._dialogue == null or not boot._dialogue.open), "talk click", failed)
	boot._chrome.mode = "notes"
	boot._refresh_notes()
	boot.click_at(Vector2(80, 80))
	_ok(str(boot._chrome.mode) == "", "notes click", failed)
	boot.confirm_preset(0)
	_ok(str(Game.session["party"][0]["methods"]["equipped_id"]) == "method_basic_sword", "preset 1 blade", failed)
	boot.confirm_preset(1)
	_ok(str(Game.session["party"][0]["methods"]["equipped_id"]) == "method_basic_sword", "preset 2 keeps the M7 kit", failed)
	_ok(str(Game.session["party"][0]["equipped_weapon"]) == "sword", "preset 2 starts with the sword", failed)
	boot.confirm_preset(2)
	_ok(str(Game.session["party"][0]["mana"]["path"]) == "mage", "preset 3 mage", failed)
	boot.confirm_preset(3)
	_ok(str(Game.session["party"][0]["traits"][0]) == "trait_wanderer", "preset 4 optional", failed)
	_ok(boot.confirm_custom("dwarf", {"str": 6, "con": 4, "dex": 4, "int": 4, "luk": 4}), "dwarf custom", failed)
	_ok(str(Game.session["party"][0]["species"]) == "dwarf", "species kept", failed)
	_ok(not boot.confirm_custom("human", {"str": 10, "con": 10, "dex": 10, "int": 10, "luk": 10}), "reject overspent", failed)
	_ok(str(Game.zone_id) == "situla", "aquarius starts in situla", failed)
	_ok(boot._room.has_role("sluicewright"), "situla sluicewright", failed)
	_ok(boot._room.has_role("cupbearer"), "situla cupbearer", failed)
	_ok(boot._room.has_role("reedborn"), "situla reedborn", failed)
	_ok(boot._room.has_role("cisternkin"), "situla cisternkin", failed)
	boot._enter_zone("academy_courtyard", false)
	_ok(boot._room.has_role("greeter"), "courtyard greeter", failed)
	_ok(boot._room.has_role("dorm"), "dorm keeper", failed)
	_ok(boot._room.count_kind("gate") >= 1, "courtyard gate", failed)
	boot.arrive(Vector2i(16, 30))
	_ok(str(Game.zone_id) == "academy_yard", "gate enters the yard", failed)
	_ok(boot._room.has_role("yard"), "yard npc visible", failed)
	boot.arrive(Vector2i(16, 1))
	_ok(str(Game.zone_id) == "academy_courtyard", "gate returns to the court", failed)
	var roads: Array = boot.travel_choices()
	var cross := _index_dest(roads, "node_crossroads")
	_ok(cross >= 0, "academy road to hamlet", failed)
	_ok(boot.travel_to(cross), "travel to hamlet", failed)
	_ok(str(boot._node) == "node_crossroads", "node moved", failed)
	_ok(str(Game.zone_id) == "crossroads", "room zone follows", failed)
	_ok(boot._room.has_role("vendor"), "vendor visible", failed)
	_ok(boot._room.has_role("innkeeper"), "innkeeper visible", failed)
	_ok(boot._room.has_role("shrine"), "shrine keeper visible", failed)
	_ok(int(boot._room.count_kind("npc")) >= 3, "hamlet people", failed)
	_ok(boot._room.count_kind("gate") >= 1, "hamlet gate", failed)
	boot._open_travel()
	var road_count := int(boot.travel_choices().size())
	for _step in road_count + 4:
		boot.press_key(KEY_DOWN)
	_ok(int(boot._chrome.tab) == road_count - 1, "travel down clamps", failed)
	boot._on_pointer(boot._chrome.target_center("row_0"))
	_ok(str(boot._chrome.hover_id) == "row_0", "travel hover", failed)
	boot.handle_esc()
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
	boot.show_inventory(GameWindow.TAB_INVENTORY)
	_ok(str(boot._chrome.mode) == "inventory", "inventory open", failed)
	boot.click_at(boot._chrome.target_center("tab_2"))
	_ok(int(boot._chrome.tab) == 2, "inventory tab click", failed)
	boot.click_at(boot._chrome.target_center("tab_1"))
	_ok(int(boot._chrome.tab) == GameWindow.TAB_INVENTORY, "satchel tab click", failed)
	boot._bag_i = 4
	boot.click_at(boot._chrome.target_center("slot_0"))
	_ok(int(boot._bag_i) == 0, "inventory item click", failed)
	boot.click_at(boot._chrome.target_center("close"))
	_ok(str(boot._chrome.mode) == "", "inventory close click", failed)
	boot.show_inventory(GameWindow.TAB_INVENTORY)
	_ok(boot.handle_esc(), "esc closes inventory", failed)
	_ok(str(boot._chrome.mode) == "" and str(boot._menu.page()) == "", "pause stayed closed", failed)
	_ok(not boot.shop_buy("void_pill"), "void pill refused", failed)
	_ok(not boot.shop_buy("parish_training_sword"), "unsold weapon refused", failed)
	_ok(not boot.shop_buy("refined_blooming_pill"), "null price refused", failed)
	boot._open_shop()
	var goods: Array = WorldRules.shop_goods()
	for _step in goods.size() + 3:
		boot.press_key(KEY_DOWN)
	_ok(int(boot._chrome.tab) == goods.size() - 1, "shop down clamps", failed)
	var tonic := -1
	for i in goods.size():
		if str(goods[i]) == "crossroads_tonic":
			tonic = i
	var gold_before := int(Game.session["gold"])
	boot.click_at(boot._chrome.target_center("row_%d" % tonic))
	_ok(int(Game.session["gold"]) < gold_before, "shop click buys", failed)
	boot.click_at(boot._chrome.target_center("close"))
	_ok(str(boot._chrome.mode) == "", "shop close click", failed)
	_ok(boot.shop_buy("crossroads_tonic"), "tonic sold", failed)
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
	boot._open_travel()
	var node_before := str(boot._node)
	boot.click_at(boot._chrome.target_center("row_0"))
	_ok(str(boot._node) != node_before, "travel click", failed)
	boot._node = "node_academy"
	boot.show_roads()
	_ok(boot._roads.try_move(Vector2i(1, -1)), "east takes the road", failed)
	boot._roads._process(2.0)
	_ok(str(boot._node) == "node_crossroads", "road arrives", failed)
	boot.press_key(KEY_ENTER)
	_ok(not boot._on_roads and str(Game.zone_id) == "crossroads", "enter leaves the road", failed)
	boot._node = "node_ford"
	Game.session["flags"]["ford_cleared"] = false
	boot.show_roads()
	_ok(not boot._roads.travel_to_node("node_ruins"), "sealed road stays shut", failed)
	_ok(str(boot._node) == "node_ford", "still at the ford", failed)
	boot.handle_esc()
	boot.show_ritual_card()
	_ok(str(boot._chrome.mode) == "ritual", "ritual open", failed)
	boot.click_at(boot._chrome.target_center("force"))
	_ok(boot._force, "force click", failed)
	boot.pointer_down(boot._chrome.target_center("hold"))
	boot._process(0.9)
	_ok(str(boot._ritual.get("phase", "")) != "prepare", "hold click confirms", failed)
	boot.pointer_up(Vector2.ZERO)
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
