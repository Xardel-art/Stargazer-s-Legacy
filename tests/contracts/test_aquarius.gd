extends RefCounted

## Situla, Sadalsuud, kingdom creation, and the 3-tier M map.


static func run(_balance: Dictionary) -> Array:
	var failed: Array = []
	var kingdoms: Array = AquariusRules.kingdoms()
	_ok(kingdoms.size() == 12, "twelve kingdoms", failed)
	_ok(str(AquariusRules.default_kingdom()) == "aquarius", "aquarius default", failed)
	_ok(bool(AquariusRules.kingdom("aquarius").get("playable", false)), "aquarius playable", failed)
	_ok(not bool(AquariusRules.kingdom("leo").get("playable", true)), "leo coming soon", failed)
	_ok(str(AquariusRules.kingdom("aquarius").get("capital", "")) == "Sadalsuud", "capital", failed)
	_ok(str(AquariusRules.kingdom("aquarius").get("village", "")) == "Situla", "village", failed)
	_ok(DataIndex.zones.has("situla") and DataIndex.zones.has("sadalsuud"), "zones loaded", failed)
	_ok(DataIndex.zones.has("situla_elder_cottage") and DataIndex.zones.has("situla_sluicewright_shop") and DataIndex.zones.has("situla_mill_interior"), "north interiors loaded", failed)
	_ok(DataIndex.zones.has("situla_tea_hearth") and DataIndex.zones.has("situla_herbalist_hut") and DataIndex.zones.has("situla_reedborn_shed") and DataIndex.zones.has("sadalsuud_guild_interior"), "south interiors loaded", failed)
	_ok(int(DataIndex.zone("situla")["size"]["w"]) == 40 and int(DataIndex.zone("situla")["size"]["h"]) == 40, "situla 40x40", failed)
	_ok(not ("#" in "".join(DataIndex.zone("situla")["rows"])), "situla has no wall strips", failed)
	_ok(not ("#" in "".join(DataIndex.zone("sadalsuud")["rows"])), "sadalsuud has no wall strips", failed)
	_ok(FileAccess.file_exists("res://assets/art/aquarius/characters/player_front.png"), "painterly player", failed)
	_ok(FileAccess.file_exists("res://assets/art/aquarius/buildings/situla_mill_large.png"), "large mill", failed)
	_ok(DataIndex.zones.has("reed_flats") and DataIndex.zones.has("canal_road"), "road and flats", failed)
	_ok(str(DataIndex.zone("situla")["display_name"]) == "Situla", "situla name", failed)
	_ok(str(DataIndex.zone("sadalsuud")["display_name"]) == "Sadalsuud", "sadalsuud name", failed)
	_forbid_zone("situla", failed)
	_forbid_zone("sadalsuud", failed)
	_forbid_zone("reed_flats", failed)
	_forbid_zone("canal_road", failed)
	var tree := Engine.get_main_loop() as SceneTree
	var boot: Node = load("res://scenes/m4/m4_boot.tscn").instantiate()
	tree.root.add_child(boot)
	boot.boot_now()
	_ok(boot._chrome != null, "boot", failed)
	if boot._chrome == null:
		boot.free()
		return failed
	var ids: Array = []
	for row in boot._chrome.targets():
		ids.append(str(row["id"]))
	_ok("kingdom_aquarius" in ids and "kingdom_pisces" in ids, "kingdom roster", failed)
	boot._activate_creation("kingdom_leo")
	_ok(str(boot._chrome.kingdom_note).contains("COMING SOON"), "leo locked", failed)
	boot.confirm_preset(0)
	_ok(str(Game.zone_id) == "situla", "spawn situla", failed)
	_ok(str(Game.session["world"]["starting_kingdom"]) == "aquarius", "kingdom saved", failed)
	_ok(boot._room.has_role("sluicewright") and boot._room.has_role("cupbearer"), "starter guilds", failed)
	_ok(boot._room.has_role("reedborn") and boot._room.has_role("cisternkin"), "starter tribes", failed)
	_ok(boot._room.count_kind("foe") >= 1, "situla wolf present", failed)
	_ok(boot._room.can_walk(Vector2i(6, 34)), "wolf stands on open grass", failed)
	_ok(not boot._room.can_walk(Vector2i(3, 3)), "corner tree stays solid", failed)
	var wolf_tex: Texture2D = load("res://assets/art/aquarius/characters/wolf_front.png")
	_ok(wolf_tex != null and wolf_tex.get_width() == 54 and wolf_tex.get_height() == 48, "painterly wolf sprite", failed)
	_ok(FileAccess.file_exists("res://assets/art/aquarius/tiles/tile_grass_v2.png"), "grass v2", failed)
	_ok(FileAccess.file_exists("res://assets/art/aquarius/terrain/grass.png"), "seamless grass", failed)
	_ok(FileAccess.file_exists("res://assets/art/aquarius/terrain/flagstone.png"), "calm flagstone", failed)
	_ok(FileAccess.file_exists("res://assets/art/aquarius/terrain/decal_puddle.png"), "puddle decal", failed)
	_ok(FileAccess.file_exists("res://assets/art/aquarius/terrain/curb.png"), "canal curb", failed)
	_ok(FileAccess.file_exists("res://assets/art/aquarius/terrain/curb_lip_se.png"), "canal curb lip", failed)
	_ok(FileAccess.file_exists("res://src/render/aquarius_terrain.gdshader"), "terrain shader", failed)
	_ok(boot._room.get_node_or_null("Floors/AquariusTerrain") != null, "situla uses layered terrain", failed)
	_ok(boot._room.get_node_or_null("Floors/AquariusTerrain/TerrainCanvas") != null, "terrain canvas baked", failed)
	var floors := boot._room.get_node_or_null("Floors") as CanvasItem
	var actors := boot._room.get_node_or_null("Actors") as CanvasItem
	_ok(floors != null and actors != null and actors.z_index > floors.z_index, "actors draw above ground", failed)
	var curbs := boot._room.get_node_or_null("Floors/AquariusTerrain/CanalCurbs") as CanvasItem
	var decals := boot._room.get_node_or_null("Floors/AquariusTerrain/Decals") as CanvasItem
	_ok(curbs != null and curbs.z_index <= 0, "curbs stay on the ground layer", failed)
	_ok(decals != null and decals.z_index <= 0, "decals stay on the ground layer", failed)
	Game.push_log("+25 XP")
	_ok(Game.event_log.has("+25 XP"), "xp log entry", failed)
	_ok(PixelFont.width("LOG", 1) * 2 == PixelFont.width("LOG"), "compact log font", failed)
	var section := InputEventKey.new()
	section.pressed = true
	section.unicode = 0x00A7
	boot._unhandled_input(section)
	_ok(Game.log_expanded, "section opens log", failed)
	boot._unhandled_input(section)
	_ok(not Game.log_expanded, "section closes log", failed)
	var grave := InputEventKey.new()
	grave.pressed = true
	grave.keycode = KEY_QUOTELEFT
	boot._unhandled_input(grave)
	_ok(Game.log_expanded, "quoteleft opens log", failed)
	Game.log_expanded = false
	_ok(not boot._room.can_walk(Vector2i(11, 7)), "cottage footprint blocks", failed)
	_ok(not boot._room.can_walk(Vector2i(28, 15)), "mill footprint blocks", failed)
	_ok(not boot._room.can_walk(Vector2i(18, 14)), "wellhead blocks", failed)
	_ok(boot._room.can_walk(Vector2i(11, 9)), "cottage door stays open", failed)
	_ok(boot._room.can_walk(Vector2i(27, 18)), "mill door stays open", failed)
	boot.arrive(Vector2i(11, 9))
	_ok(str(Game.zone_id) == "situla", "walking onto a door does not enter", failed)
	boot.enter_door_for_test(Vector2i(11, 9))
	_ok(str(Game.zone_id) == "situla_elder_cottage", "cottage door enters interior", failed)
	_ok(int(DataIndex.zone("situla_elder_cottage")["size"]["w"]) == 7, "compact cottage", failed)
	_ok(not boot._room.can_walk(Vector2i(1, 1)), "hearth blocks", failed)
	_ok(not boot._room.can_walk(Vector2i(4, 2)), "table blocks", failed)
	_ok(boot._room.can_walk(Vector2i(4, 4)), "cottage floor stays open", failed)
	_ok(boot._room.can_walk(Vector2i(3, 6)), "exit rug stays open", failed)
	_ok(FileAccess.file_exists("res://assets/art/aquarius/interiors/interior_wall_nw.png"), "nw wall art", failed)
	_ok(FileAccess.file_exists("res://assets/art/aquarius/interiors/interior_wall_ne.png"), "ne wall art", failed)
	boot.arrive(Vector2i(3, 6))
	_ok(str(Game.zone_id) == "situla", "cottage exit returns outside", failed)
	_ok(boot._room.cell() == Vector2i(11, 10), "cottage returns to its door", failed)
	boot.enter_door_for_test(Vector2i(27, 18))
	_ok(str(Game.zone_id) == "situla_mill_interior", "mill door enters interior", failed)
	_ok(boot._room.has_role("villager"), "mill engineer", failed)
	boot._interact()
	if str(Game.zone_id) != "situla":
		boot.arrive(Vector2i(3, 6))
	_ok(str(Game.zone_id) == "situla", "mill exit returns outside", failed)
	boot._enter_zone("sadalsuud", false)
	_ok(not boot._room.can_walk(Vector2i(13, 6)), "aqueduct pier blocks", failed)
	_ok(boot._room.can_walk(Vector2i(8, 20)), "guild door stays open", failed)
	boot.enter_door_for_test(Vector2i(8, 20))
	_ok(str(Game.zone_id) == "sadalsuud_guild_interior", "guild door enters interior", failed)
	boot.arrive(Vector2i(3, 6))
	_ok(str(Game.zone_id) == "sadalsuud", "guild exit returns outside", failed)
	boot._enter_zone("situla", false)
	boot.press_key(KEY_M)
	_ok(boot._map != null and boot._map.visible and int(boot._map.tier) == 1, "m opens local", failed)
	boot._map.zoom(1)
	_ok(int(boot._map.tier) == 2, "zoom kingdom", failed)
	boot._map.zoom(1)
	_ok(int(boot._map.tier) == 2, "map stays on aquarius", failed)
	_ok(AquariusRules.star_settlements().size() == 9, "nine star settlements", failed)
	_ok(AquariusRules.map_doc()["constellation_edges"].size() >= 8, "constellation roads", failed)
	_ok(AquariusRules.can_fast_travel(Game.session, "sadalsuud"), "dev marks travel", failed)
	boot._fast_travel("sadalsuud")
	_ok(str(Game.zone_id) == "sadalsuud", "fast travel capital", failed)
	_ok(boot._room.has_role("warden") and boot._room.has_role("customs"), "capital npcs", failed)
	AquariusRules.set_resolution(Game.session, "free_sluices")
	boot._enter_zone("situla", false)
	_ok(AquariusRules.resolution(Game.session) == "free_sluices", "free sluices", failed)
	AquariusRules.set_resolution(Game.session, "brass_steam_locks")
	_ok(AquariusRules.extra_lamps("situla", Game.session).size() >= 1, "brass lamps", failed)
	AquariusRules.set_resolution(Game.session, "seal_high_cisterns")
	boot._enter_zone("sadalsuud", false)
	_ok(AquariusRules.extra_wardens("sadalsuud", Game.session).size() >= 1, "sealed wardens", failed)
	Game.dev_auto_mark_all_areas = false
	Game.dev_reveal_all_map_locations = false
	Game.session["world"]["discovered_areas"] = ["situla"]
	Game.session["world"]["marked_areas"] = []
	_ok(not AquariusRules.can_fast_travel(Game.session, "reed_flats"), "undiscovered locked", failed)
	AquariusRules.mark(Game.session, "reed_flats")
	_ok(AquariusRules.can_fast_travel(Game.session, "reed_flats"), "npc mark unlocks", failed)
	Game.dev_auto_mark_all_areas = true
	Game.dev_reveal_all_map_locations = true
	boot.free()
	Game.session = {}
	Game.paused = false
	Game.mode = "explore"
	Game.inventory_open = false
	return failed


static func _forbid_zone(zone_id: String, failed: Array) -> void:
	var blob := JSON.stringify(DataIndex.zone(zone_id))
	for term in ["Stargazer Academy", "Six Great Families", "Church of the Creator", "Mana Stream"]:
		if term in blob:
			failed.append("%s mentions %s" % [zone_id, term])


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)
