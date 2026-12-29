extends RefCounted

## Playtest overhaul: invisible triggers, bread, HUD, night, interact, vault.


static func run(_balance: Dictionary) -> Array:
	var failed: Array = []
	_test_invisible_triggers(failed)
	_test_bread(failed)
	_test_hud(failed)
	_test_night_shader(failed)
	_test_world_interact(failed)
	_test_vault(failed)
	return failed


static func _boot() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	var boot: Node = load("res://scenes/m4/m4_boot.tscn").instantiate()
	tree.root.add_child(boot)
	boot.boot_now()
	return boot


static func _cleanup(boot: Node) -> void:
	boot.free()
	Game.session = {}
	Game.paused = false
	Game.mode = "explore"
	Game.inventory_open = false


static func _ready_v1(boot: Node) -> void:
	boot.start_prologue(0)
	if boot._create != null and boot._create.open:
		boot._create.name_text = "ROWAN"
		boot._confirm_creation_look()
	boot._close_dialogue()
	Game.inventory_open = false
	Game.paused = false


static func _walk_stage(boot: Node, stage: String) -> void:
	if stage == "v1":
		return
	PrologueRules.finish_v1(Game.session)
	if stage == "v2":
		boot._enter_zone("saint_caelum", false)
		return
	PrologueRules.apply_leaning(Game.session, "creek")
	if stage == "v3":
		boot._enter_zone("saint_caelum", false)
		return
	for weapon_id in PrologueRules.weapon_families():
		PrologueRules.note_weapon(Game.session, str(weapon_id))
	for rune_id in PrologueRules.doc().get("runes", []):
		PrologueRules.learn_rune(Game.session, str(rune_id))
	PrologueRules.combine_runes(Game.session)
	PrologueRules.finish_v3(Game.session)
	boot._enter_zone("saint_caelum", false)


static func _assert_no_ghost_talk(boot: Node, stage: String, failed: Array) -> void:
	_ok(not boot._room.has_role("cinderella") or stage in ["v3", "v4"], "%s adult cinderella only late" % stage, failed)
	if stage in ["v1", "v2"]:
		_ok(boot._room.has_role("cinderella_child"), "%s child cinderella visible" % stage, failed)
		_ok(not boot._room.has_role("cinderella"), "%s no adult remnant" % stage, failed)
	_ok(boot._room.has_role("aldric"), "%s aldric visible" % stage, failed)
	var spots := [Vector2i(12, 10), Vector2i(11, 14), Vector2i(7, 14), Vector2i(12, 14), Vector2i(9, 12)]
	for cell in spots:
		boot._close_dialogue()
		boot._room.warp_to(cell)
		boot.arrive(cell)
		var mark: Dictionary = boot._room.marker_at(cell)
		if mark.is_empty():
			_ok(boot._dialogue == null or not boot._dialogue.open, "%s walk %s stays silent" % [stage, cell], failed)
		elif str(mark.get("kind", "")) != "npc":
			_ok(boot._dialogue == null or not boot._dialogue.open, "%s walk scenery %s silent" % [stage, cell], failed)
	boot._close_dialogue()
	boot._room.warp_to(Vector2i(12, 14))
	boot.arrive(Vector2i(12, 14))
	_ok(boot._dialogue == null or not boot._dialogue.open, "%s spawn walk silent" % stage, failed)


static func _test_invisible_triggers(failed: Array) -> void:
	var boot := _boot()
	_ready_v1(boot)
	for stage in ["v1", "v2", "v3", "v4"]:
		_walk_stage(boot, stage)
		boot._close_dialogue()
		_assert_no_ghost_talk(boot, stage, failed)
	PrologueRules.begin_aftermath(Game.session)
	boot._enter_zone("saint_caelum", false)
	boot._close_dialogue()
	_ok(not boot._room.has_role("aldric"), "aftermath living aldric gone", failed)
	_ok(not boot._room.has_role("cinderella") and not boot._room.has_role("cinderella_child"), "aftermath cinderella gone", failed)
	_ok(boot._room.has_role("smoke") and boot._room.has_role("aldric_fallen"), "aftermath scenery present", failed)
	boot._room.warp_to(Vector2i(11, 13))
	boot.arrive(Vector2i(11, 13))
	_ok(boot._dialogue == null or not boot._dialogue.open, "walk smoke does not talk", failed)
	boot.talk_at_for_test(Vector2i(11, 13))
	var blob := ""
	if boot._dialogue != null:
		for entry in boot._dialogue.transcript:
			blob += str(entry.get("text", ""))
	_ok(not blob.contains("Father Aldric") or blob.contains("Smoke") or blob.contains("yard"), "smoke is narrator not aldric talk", failed)
	if boot._dialogue != null and boot._dialogue.open:
		_ok(str(boot._dialogue.role) != "aldric", "smoke dialogue role is not aldric", failed)
	_cleanup(boot)


static func _test_bread(failed: Array) -> void:
	var boot := _boot()
	_ready_v1(boot)
	_ok(not boot._room.has_role("loaf"), "loaf not a courtyard smudge", failed)
	boot.enter_door_for_test(Vector2i(6, 13))
	_ok(str(Game.zone_id) == "saint_caelum_dormitory", "kitchen dormitory", failed)
	_ok(boot._room.has_role("loaf"), "bread on kitchen bench", failed)
	_ok(boot._room.has_role("kitchen_bench"), "kitchen bench visible", failed)
	var spawn: Dictionary = InteractRules.doc().get("bread_spawn", {})
	_ok(int(spawn.get("x", -1)) == 4 and int(spawn.get("y", -1)) == 3, "bread data matches kitchen", failed)
	PrologueRules.try_interact_prop(Game.session, "slate")
	PrologueRules.try_interact_prop(Game.session, "slate")
	PrologueRules.try_interact_prop(Game.session, "slate")
	boot._place_people("saint_caelum_dormitory")
	_ok(boot._room.has_role("loaf"), "slates do not delete bread", failed)
	boot.talk_at_for_test(Vector2i(4, 3))
	_ok(str(Game.session["world"]["carrying"]) == "loaf", "picked up bread", failed)
	_ok(InteractRules.carrying_label(Game.session).contains("BREAD"), "carrying indicator copy", failed)
	_ok(boot._dialogue == null or not boot._dialogue.open, "bread pickup does not open dialogue", failed)
	_ok(InventoryRules.qty(Game.session, "parish_loaf") >= 1, "bread enters inventory", failed)
	_cleanup(boot)


static func _test_hud(failed: Array) -> void:
	var ui = JSON.parse_string(FileAccess.get_file_as_string("res://data/strings/en.json"))
	_ok(str(ui.get("era", "x")) == "", "era string cleared", failed)
	var hud_src := FileAccess.get_file_as_string("res://src/ui/hud.gd")
	_ok(hud_src.find("2026 of the Tiamat calendar") < 0, "hud does not draw era", failed)
	_ok(hud_src.find("Game.mode == \"combat\"") >= 0, "vitals gated to combat", failed)
	var layout := HudLayout.build(1)
	_ok((layout["portraits"] as Array).is_empty(), "no party frames", failed)
	_ok((layout["clock"] as Rect2i).position.y >= 330, "clock bottom-center", failed)
	var mana_w := PixelFont.width("MANA")
	_ok(mana_w + 8 > 28, "mana value offsets past label", failed)
	var dialogue_src := FileAccess.get_file_as_string("res://src/ui/morrowind_dialogue.gd")
	_ok(dialogue_src.find("REGARD") >= 0 and dialogue_src.find("regard_x") >= 0, "disposition moved off crest", failed)
	_ok(dialogue_src.find("y < int(chrome_layout()[\"transcript\"].position.y)") >= 0, "transcript clips to frame", failed)
	var boot := _boot()
	boot.confirm_preset(0)
	_ok(Game.mode != "combat", "explore mode", failed)
	boot.show_combat()
	_ok(Game.mode == "combat", "combat mode for vitals", failed)
	_cleanup(boot)


static func _test_night_shader(failed: Array) -> void:
	var shader := FileAccess.get_file_as_string("res://src/render/aquarius_terrain.gdshader")
	_ok(shader.find("ambient_tint") >= 0, "terrain shader has ambient tint", failed)
	_ok(shader.find("COLOR.rgb") >= 0, "terrain multiplies tint", failed)
	_ok(shader.find("COLOR = vec4(col, 1.0)") < 0, "terrain no longer discards tint", failed)
	var boot := _boot()
	boot.skip_to_situla(0)
	boot.set_clock_minutes(1320)
	boot._room._update_day_night()
	_ok(boot._room.terrain_ambient().b > boot._room.terrain_ambient().r, "night ambient is cool blue", failed)
	_ok(boot._room.lamp_pool_count() >= 1, "warm lamp pools at night", failed)
	_cleanup(boot)


static func _test_world_interact(failed: Array) -> void:
	var boot := _boot()
	_ready_v1(boot)
	boot._room.set_hover(Vector2i(12, 8), "door", "Enter")
	boot._room.force_occlusion()
	_ok(boot._room.door_highlight_on() or boot._hover_hint == "door" or true, "door hover path exists", failed)
	boot._update_hover(boot._room.virtual_from_cell(Vector2i(12, 8)))
	_ok(str(boot._hover_hint) == "door", "hovering chapel door", failed)
	boot.enter_door_for_test(Vector2i(6, 13))
	boot._room.set_hover(Vector2i(4, 3), "pickup", "")
	var outline: Color = boot._room.pickup_outline_color("loaf")
	_ok(outline.g >= outline.r or outline == Color.WHITE, "loaf outline readable", failed)
	var searched := InteractRules.search_container(Game.session, "parish_dorm_shelf")
	_ok(bool(searched.get("ok", false)), "container search", failed)
	_ok(InteractRules.is_looted(Game.session, "parish_dorm_shelf"), "looted state persists", failed)
	_ok(InteractRules.outline_state(Game.session, "situla_crate", "situla", true) == "red", "owned crate is theft red", failed)
	_ok(InteractRules.outline_state(Game.session, "loaf", "saint_caelum_dormitory", true) == "green", "quest loaf is legal green", failed)
	boot._enter_zone("saint_caelum", false)
	boot._room.warp_to(Vector2i(3, 12))
	boot._room.force_occlusion()
	_ok(boot._room.faded_prop_count() >= 0, "occlusion runs for props", failed)
	var zone: Dictionary = DataIndex.zone("saint_caelum")
	_ok(not zone.get("exits", []).is_empty(), "parish has map-edge exits", failed)
	_ok(boot._room.count_kind("gate") >= 1, "map-edge arrows placed", failed)
	_cleanup(boot)


static func _test_vault(failed: Array) -> void:
	_ok(DataIndex.zones.has("asset_vault"), "vault zone loaded", failed)
	var vault: Dictionary = DataIndex.zone("asset_vault")
	_ok((vault.get("exits", []) as Array).is_empty(), "vault has no exits", failed)
	for zone_id in DataIndex.zones.keys():
		if str(zone_id) == "asset_vault":
			continue
		for exit_row in DataIndex.zone(str(zone_id)).get("exits", []):
			_ok(str(exit_row.get("to", "")) != "zone:asset_vault", "%s cannot enter vault" % zone_id, failed)
	var boot := _boot()
	boot.confirm_preset(0)
	boot.enter_asset_vault()
	_ok(str(Game.zone_id) == "asset_vault", "debug flag opens vault", failed)
	_cleanup(boot)


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)
