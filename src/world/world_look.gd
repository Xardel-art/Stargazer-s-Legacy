class_name WorldLook
extends RefCounted

## Presentation-only tiles and figures. Collision and walk rules stay on the zone glyphs.


static func floor_path(zone_id: String, kind: String, x: int, y: int, width: int, height: int, edge: bool = false) -> String:
	if edge:
		var edged := edge_path(zone_id, kind, x, y, width, height)
		if edged != "":
			return edged
	if kind == "vent":
		return "res://assets/art/tilesets/tile_vent.png"
	if kind == "dais":
		return "res://assets/art/tilesets/tile_dais.png"
	if AquariusRules.is_interior(zone_id):
		return _interior_floor(zone_id, kind)
	if _aquarius(zone_id):
		return _aquarius_floor(kind, zone_id, x, y)
	if zone_id == "whispering_ford":
		if kind == "stone":
			return _variant("tile_ford", x, y)
		if _ford_water(x, y):
			return _variant("tile_water", x, y)
		if x <= 2 or x >= width - 3 or y <= 2 or y >= height - 3:
			return _variant("tile_grass", x, y)
		return _variant("tile_dirt", x, y)
	if zone_id.begins_with("verdant_"):
		return _variant("tile_forest", x, y)
	if zone_id == "ley_ruins":
		if kind == "dirt":
			return _variant("tile_dirt", x, y)
		return _variant("tile_ruin", x, y)
	if zone_id == "academy_yard":
		if kind == "dirt":
			return _variant("tile_dirt", x, y)
		return _variant("tile_yard", x, y)
	if zone_id == "crossroads":
		if x <= 2 or y <= 2 or x >= width - 3 or y >= height - 3:
			return _variant("tile_grass", x, y)
		if kind == "dirt":
			return _variant("tile_dirt", x, y)
		return _variant("tile_cobble", x, y)
	if zone_id == "academy_courtyard":
		if x <= 2 or y <= 2 or x >= width - 3 or y >= height - 3:
			return _variant("tile_grass", x, y)
		if kind == "dirt":
			return _variant("tile_dirt", x, y)
		return _variant("tile_stone", x, y)
	if kind == "dirt":
		return _variant("tile_dirt", x, y)
	return _variant("tile_stone", x, y)


static func edge_path(zone_id: String, kind: String, x: int, y: int, width: int, height: int) -> String:
	if _aquarius(zone_id):
		return ""
	var base := floor_path(zone_id, kind, x, y, width, height, false)
	if base.contains("tile_stone"):
		return "res://assets/art/tilesets/tile_stone_edge.png"
	if base.contains("tile_cobble"):
		return "res://assets/art/tilesets/tile_cobble_edge.png"
	if base.contains("tile_yard"):
		return "res://assets/art/tilesets/tile_yard_edge.png"
	return ""


static func _variant(stem: String, x: int, y: int) -> String:
	var pick := (x * 3 + y * 5) % 3
	if pick == 1:
		return "res://assets/art/tilesets/%s_b.png" % stem
	if pick == 2:
		return "res://assets/art/tilesets/%s_c.png" % stem
	return "res://assets/art/tilesets/%s.png" % stem


static func prop_path(zone_id: String, kind: String, glyph: String, x: int = 0, y: int = 0) -> String:
	if _aquarius(zone_id):
		return _aquarius_prop(kind, glyph)
	if kind == "wall":
		var facade := building_path(zone_id, x, y)
		if facade != "":
			return facade
		if glyph == "X" and zone_id == "verdant_5b_heart":
			return "res://assets/art/tilesets/prop_fissure.png"
		if zone_id.begins_with("verdant_"):
			return "res://assets/art/tilesets/tile_wall_palisade.png"
		if zone_id == "ley_ruins":
			return "res://assets/art/tilesets/tile_wall_ruin.png"
		if zone_id == "crossroads" or zone_id == "whispering_ford":
			return "res://assets/art/tilesets/tile_wall_timber.png"
		return "res://assets/art/tilesets/tile_wall.png"
	if kind == "timber":
		if zone_id == "ley_ruins":
			return "res://assets/art/tilesets/prop_pillar.png"
		if zone_id.begins_with("verdant_"):
			return "res://assets/art/tilesets/prop_tree.png"
		return "res://assets/art/tilesets/prop_timber.png"
	if kind == "boiler":
		return "res://assets/art/tilesets/prop_boiler.png"
	if kind == "lamp":
		return "res://assets/art/props/streetlamp_steam_70_30.png"
	if kind == "crate":
		return "res://assets/art/tilesets/prop_crate.png"
	return "res://assets/art/tilesets/prop_timber.png"


static func building_path(zone_id: String, x: int, y: int) -> String:
	# Facades sit on existing wall tiles. Collision and paths stay unchanged.
	if zone_id == "academy_courtyard" and y == 0 and x >= 4 and x <= 20 and x % 4 == 0:
		return "res://assets/art/tilesets/building_academy.png"
	if zone_id == "academy_yard" and y == 0 and x >= 6 and x <= 24 and x % 6 == 0:
		return "res://assets/art/tilesets/building_academy.png"
	if zone_id == "crossroads" and y == 0:
		if x >= 5 and x <= 7:
			return "res://assets/art/tilesets/building_shop.png"
		if x >= 9 and x <= 11:
			return "res://assets/art/tilesets/building_inn.png"
		if x >= 13 and x <= 15:
			return "res://assets/art/tilesets/building_shrine.png"
		if x >= 17 and x <= 19:
			return "res://assets/art/tilesets/building_forge.png"
	if zone_id == "dummy_room" and y == 0 and x >= 8 and x <= 11:
		return "res://assets/art/tilesets/building_forge.png"
	return ""


static func lamp_cells(zone_id: String) -> Array[Vector2i]:
	# Presentation lamps. These tiles stay walkable; collision stays on the zone glyphs.
	match zone_id:
		"academy_courtyard":
			return [Vector2i(6, 4), Vector2i(4, 7), Vector2i(9, 5)]
		"academy_yard":
			return [Vector2i(6, 4), Vector2i(3, 6)]
		"crossroads":
			return [Vector2i(6, 12), Vector2i(10, 12), Vector2i(8, 15)]
		"situla":
			return [
				Vector2i(16, 4), Vector2i(21, 4),
				Vector2i(13, 11), Vector2i(24, 11),
				Vector2i(13, 17), Vector2i(24, 17),
				Vector2i(16, 23), Vector2i(30, 24),
			]
		"sadalsuud":
			return [Vector2i(6, 15), Vector2i(16, 15), Vector2i(26, 15), Vector2i(11, 21), Vector2i(21, 21)]
		"canal_road":
			return [Vector2i(8, 3), Vector2i(12, 7), Vector2i(8, 11), Vector2i(12, 15)]
		"saint_caelum":
			return [Vector2i(9, 9), Vector2i(15, 9), Vector2i(8, 17), Vector2i(16, 17)]
		_:
			return []


static func landmark_path(zone_id: String, kind: String, x: int) -> String:
	if zone_id == "verdant_5b_heart" and kind == "dais" and x % 2 == 0:
		return "res://assets/art/tilesets/prop_monolith.png"
	if _aquarius(zone_id):
		match kind:
			"well":
				return ""
			"mill":
				return ""
			"aqueduct":
				return ""
	return ""


static func parish_prop_path(role: String) -> String:
	match role:
		"smoke":
			return "res://assets/art/aquarius/props/parish_smoke.png"
		"bench":
			return "res://assets/art/aquarius/props/parish_bench_overturned.png"
		"shroud":
			return "res://assets/art/aquarius/props/parish_shroud.png"
		"dummy":
			return "res://assets/art/aquarius/props/parish_dummy.png"
		"firewood":
			return "res://assets/art/aquarius/props/parish_firewood.png"
		"medallion":
			return "res://assets/art/aquarius/props/parish_medallion.png"
		"slate":
			return "res://assets/art/aquarius/props/parish_slate.png"
		"loaf":
			return "res://assets/art/aquarius/props/parish_loaf.png"
		"well":
			return "res://assets/art/aquarius/props/parish_well.png"
		"trough":
			return "res://assets/art/aquarius/props/parish_trough.png"
		"herbs":
			return "res://assets/art/aquarius/props/parish_herbs.png"
		"hymnal":
			return "res://assets/art/aquarius/props/parish_hymnal.png"
		"willow_beam":
			return "res://assets/art/aquarius/props/parish_willow_beam.png"
		"kitchen_bench":
			return "res://assets/art/aquarius/props/parish_bench_overturned.png"
		"rune_fire", "rune_shape", "rune_ward":
			return "res://assets/art/aquarius/props/parish_rune.png"
		"bucket":
			return "res://assets/art/aquarius/props/parish_bucket.png"
		"quest_marker", "garden_gate":
			return "res://assets/art/aquarius/props/parish_herbs.png"
		_:
			return ""


static func person_path(role: String) -> String:
	match role:
		"greeter":
			return "res://assets/art/characters/npc_greeter.png"
		"dorm":
			return "res://assets/art/characters/npc_dorm.png"
		"yard":
			return "res://assets/art/characters/npc_yard.png"
		"vendor":
			return "res://assets/art/characters/npc_vendor.png"
		"innkeeper":
			return "res://assets/art/characters/npc_innkeeper.png"
		"shrine":
			return "res://assets/art/characters/npc_shrine.png"
		"sluicewright", "cupbearer", "reedborn", "cisternkin", "warden", "customs", "villager", "guard", "aldric", "aldric_fallen", "garret", "garret_fallen", "cinderella", "cinderella_child", "milo", "milo_fallen", "tessa", "tessa_fallen", "shrine_keeper":
			return L3Look.path(L3Look.npc_stem(role), "s")
		_:
			return ""


static func foe_path(role: String, wide: bool = false) -> String:
	match role:
		"mob_ford_bandit_strength":
			return "res://assets/art/mobs/bandit_strength.png"
		"mob_ford_bandit_defence":
			return "res://assets/art/mobs/bandit_defence.png"
		"mob_ford_bandit_speed":
			return "res://assets/art/mobs/bandit_speed.png"
		"mob_ley_mage", "mob_ley_mage_c1":
			return "res://assets/art/mobs/mage.png"
		"mob_ley_rune_construct":
			return "res://assets/art/mobs/construct.png"
		"mob_yard_dummy":
			return "res://assets/art/mobs/dummy.png"
		"mob_verdant_alpha":
			return "res://assets/art/mobs/alpha.png"
		"mob_verdant_beast":
			return "res://assets/art/mobs/beast.png"
		"mob_armoured_guard":
			return "res://assets/art/mobs/guard.png"
		"razor_mantis":
			return "res://assets/art/mobs/mantis.png"
		"verdant_thorn_stag":
			return "res://assets/art/mobs/stag.png"
		"mob_timber_wolf":
			return "res://assets/art/aquarius/characters/wolf_front.png"
		_:
			if wide:
				return "res://assets/art/mobs/alpha.png"
			return "res://assets/art/mobs/guard.png"


static func combat_foe_path(zone_id: String, unit: Dictionary) -> String:
	if str(unit.get("unit_id", "")) == "mob_timber_wolf" or str(unit.get("name", "")) == "Timber Wolf":
		return "res://assets/art/aquarius/characters/wolf_front.png"
	if zone_id == "situla":
		return "res://assets/art/aquarius/characters/wolf_front.png"
	if zone_id == "verdant_5b_heart":
		return "res://assets/art/mobs/alpha.png"
	if zone_id == "ley_ruins":
		return "res://assets/art/mobs/mage.png"
	if zone_id == "whispering_ford":
		return "res://assets/art/mobs/bandit_defence.png" if str(unit.get("shield", "none")) != "none" else "res://assets/art/mobs/bandit_strength.png"
	if zone_id == "academy_yard":
		return "res://assets/art/mobs/guard.png"
	return "res://assets/art/mobs/guard.png"


static func node_icon(node_id: String) -> String:
	match node_id:
		"node_academy":
			return "res://assets/art/overworld/node_academy.png"
		"node_crossroads":
			return "res://assets/art/overworld/node_hamlet.png"
		"node_ford":
			return "res://assets/art/overworld/node_ford.png"
		"node_ruins":
			return "res://assets/art/overworld/node_ruins.png"
		"node_verdant":
			return "res://assets/art/overworld/node_verdant.png"
		_:
			return "res://assets/art/overworld/node_academy.png"


static func _aquarius(zone_id: String) -> bool:
	return AquariusRules.is_aquarius_zone(zone_id)


static func _interior_floor(zone_id: String, kind: String) -> String:
	if kind == "exit_rug":
		return "res://assets/art/aquarius/interiors/interior_exit_rug_64x32.png"
	if zone_id in ["situla_elder_cottage", "situla_tea_hearth", "situla_herbalist_hut", "situla_reedborn_shed"] or kind == "wood":
		return "res://assets/art/aquarius/interiors/interior_wood_floor_64x32.png"
	return "res://assets/art/aquarius/interiors/interior_stone_floor_64x32.png"


static func _aquarius_floor(kind: String, zone_id: String = "", x: int = 0, y: int = 0) -> String:
	var ground := kind
	if kind == "well" and zone_id == "situla":
		ground = "cobble"
	elif kind in ["well", "aqueduct"]:
		ground = "grass"
	elif kind in ["lamp", "crate"]:
		ground = _prop_ground(zone_id, kind, x, y)
	elif kind in ["timber", "willow"]:
		ground = "dirt" if kind == "willow" else "grass"
	match ground:
		"cobble", "stone":
			return _pick_cobble(zone_id, x, y)
		"planks":
			return _pick_planks(zone_id, x, y)
		"water":
			return "res://assets/art/aquarius/tiles/tile_water.png"
		"dirt":
			return _pick_dirt(zone_id, x, y)
		_:
			return _pick_grass(zone_id, x, y)


static func _tile_file(stem: String) -> String:
	return "res://assets/art/aquarius/tiles/%s.png" % stem


static func _spatial(x: int, y: int, salt: int) -> int:
	return absi((x * 73856093) ^ (y * 19349663) ^ (salt * 83492791))


static func _cluster(x: int, y: int, salt: int) -> int:
	return _spatial(x >> 1, y >> 1, salt)


static func _kind_at(zone_id: String, x: int, y: int) -> String:
	if not DataIndex.zones.has(zone_id):
		return ""
	var zone: Dictionary = DataIndex.zone(zone_id)
	var rows: Array = zone.get("rows", [])
	if y < 0 or y >= rows.size():
		return ""
	var row := str(rows[y])
	if x < 0 or x >= row.length():
		return ""
	var tiles: Dictionary = zone.get("tiles", {})
	return str(tiles.get(row.substr(x, 1), ""))


static func _near_kind(zone_id: String, x: int, y: int, kinds: Array, radius: int = 1) -> bool:
	for oy in range(-radius, radius + 1):
		for ox in range(-radius, radius + 1):
			if ox == 0 and oy == 0:
				continue
			if str(_kind_at(zone_id, x + ox, y + oy)) in kinds:
				return true
	return false


static func _near_door(zone_id: String, x: int, y: int) -> bool:
	for row in AquariusRules.buildings_on(zone_id):
		var dx := int(row.get("door_x", -1))
		var dy := int(row.get("door_y", -1))
		if dx < 0:
			continue
		if absi(dx - x) + absi(dy - y) <= 2:
			return true
		var rx := int(row.get("return_x", dx))
		var ry := int(row.get("return_y", dy))
		if absi(rx - x) + absi(ry - y) <= 1:
			return true
	return false


static func _near_building(zone_id: String, x: int, y: int) -> bool:
	for row in AquariusRules.buildings_on(zone_id):
		for cell in row.get("footprint", []):
			if typeof(cell) != TYPE_ARRAY or cell.size() < 2:
				continue
			if absi(int(cell[0]) - x) + absi(int(cell[1]) - y) <= 2:
				return true
	return false


static func _near_well(zone_id: String, x: int, y: int) -> bool:
	if zone_id != "situla":
		return false
	return absi(x - 18) + absi(y - 15) <= 3 or absi(x - 19) + absi(y - 14) <= 3


static func _high_traffic(zone_id: String, x: int, y: int) -> bool:
	if zone_id == "situla":
		if x >= 13 and x <= 24 and y >= 11 and y <= 17:
			return true
		if x >= 17 and x <= 20 and y >= 4 and y <= 29:
			return true
		if y >= 11 and y <= 13 and x >= 24 and x <= 38:
			return true
		if y >= 17 and y <= 18 and x >= 16 and x <= 21:
			return true
		if y >= 23 and y <= 24 and x >= 16 and x <= 21:
			return true
	if zone_id == "canal_road" and x >= 9 and x <= 11:
		return true
	if zone_id == "sadalsuud" and x >= 14 and x <= 17:
		return true
	return false


static func _meadow(zone_id: String, x: int, y: int) -> bool:
	if zone_id == "situla" and y >= 30:
		return true
	if zone_id == "reed_flats":
		return true
	if zone_id == "canal_road":
		return true
	return false


static func _damp(zone_id: String, x: int, y: int) -> bool:
	if _near_kind(zone_id, x, y, ["water", "planks"], 1):
		return true
	if zone_id == "situla" and (y == 18 or y == 23 or y >= 36):
		return true
	if zone_id == "reed_flats" and _near_kind(zone_id, x, y, ["water"], 2):
		return true
	return false


static func _pick_cobble(zone_id: String, x: int, y: int) -> String:
	var local := _spatial(x, y, 11)
	var patch := _cluster(x, y, 19)
	if _near_well(zone_id, x, y) and local % 3 != 0:
		return _tile_file("tile_cobble_puddle" if local % 2 == 0 else "tile_cobble_puddle_v2")
	if _damp(zone_id, x, y) and local % 4 == 0:
		return _tile_file("tile_cobble_puddle" if local % 2 == 0 else "tile_cobble_moss")
	if (_near_building(zone_id, x, y) or _near_kind(zone_id, x, y, ["grass", "dirt", "willow"], 1)) and local % 3 == 0:
		return _tile_file("tile_cobble_moss")
	if (_near_door(zone_id, x, y) or _high_traffic(zone_id, x, y)) and patch % 3 == 0:
		return _tile_file("tile_cobble_worn")
	if patch % 7 == 0:
		return _tile_file("tile_cobble_cracked")
	if patch % 5 == 0:
		return _tile_file("tile_cobble_pebbles")
	var bases := ["tile_cobble", "tile_cobble_v2", "tile_cobble_v3", "tile_cobble_v4"]
	return _tile_file(bases[local % 4])


static func _pick_grass(zone_id: String, x: int, y: int) -> String:
	var local := _spatial(x, y, 23)
	var patch := _cluster(x, y, 29)
	if _damp(zone_id, x, y):
		if local % 3 == 0:
			return _tile_file("tile_grass_mud")
		if local % 3 == 1:
			return _tile_file("tile_grass_moss")
	if _near_kind(zone_id, x, y, ["timber", "willow"], 2) and local % 2 == 0:
		return _tile_file("tile_grass_moss" if local % 4 == 0 else "tile_grass_rocks")
	if _meadow(zone_id, x, y):
		match patch % 5:
			0:
				return _tile_file("tile_grass_dirt")
			1:
				return _tile_file("tile_grass_clover")
			2:
				return _tile_file("tile_grass_rocks")
			3:
				return _tile_file("tile_grass_v3" if local % 2 == 0 else "tile_grass_moss")
			_:
				return _tile_file("tile_grass" if local % 2 == 0 else "tile_grass_v2")
	if patch % 8 == 0:
		return _tile_file("tile_grass_clover")
	if patch % 9 == 0:
		return _tile_file("tile_grass_rocks")
	var bases := ["tile_grass", "tile_grass_v2", "tile_grass_v3", "tile_grass_v4"]
	return _tile_file(bases[local % 4])


static func _pick_dirt(zone_id: String, x: int, y: int) -> String:
	var local := _spatial(x, y, 31)
	var patch := _cluster(x, y, 37)
	var herb := zone_id == "situla" and x >= 10 and x <= 16 and y >= 30 and y <= 35
	var trail := zone_id == "situla" and ((x >= 12 and x <= 16 and y >= 24) or (x >= 24 and x <= 28 and y >= 24 and y <= 29) or (y >= 11 and y <= 13 and x >= 24))
	if (_damp(zone_id, x, y) or _near_kind(zone_id, x, y, ["crate"], 1)) and local % 3 == 0:
		return _tile_file("tile_dirt_puddle")
	if trail:
		if _near_kind(zone_id, x, y, ["grass"], 1) and local % 2 == 0:
			return _tile_file("tile_dirt_tufts")
		return _tile_file("tile_dirt_ruts" if local % 3 != 0 else "tile_dirt_path")
	if herb:
		return _tile_file("tile_dirt_path" if local % 2 == 0 else "tile_dirt_tufts")
	if _near_kind(zone_id, x, y, ["grass"], 1) and local % 3 == 0:
		return _tile_file("tile_dirt_tufts")
	if patch % 5 == 0:
		return _tile_file("tile_dirt_gravel")
	if patch % 4 == 0:
		return _tile_file("tile_dirt_path")
	var bases := ["tile_dirt", "tile_dirt_v2", "tile_dirt_v3", "tile_dirt_v4"]
	return _tile_file(bases[local % 4])


static func _pick_planks(zone_id: String, x: int, y: int) -> String:
	var local := _spatial(x, y, 41)
	if _near_kind(zone_id, x, y, ["water"], 1) and local % 3 == 0:
		return _tile_file("tile_planks_wet")
	if local % 3 == 1:
		return _tile_file("tile_planks_worn")
	return _tile_file("tile_planks")


static func _prop_ground(zone_id: String, kind: String, x: int, y: int) -> String:
	if kind == "crate" and ((zone_id == "situla" and y >= 23) or (zone_id == "sadalsuud" and y >= 24)):
		return "planks"
	if kind == "lamp" and zone_id == "situla" and y >= 23:
		return "planks"
	if kind == "lamp" and zone_id == "canal_road":
		return "cobble"
	return "cobble"


static func _aquarius_prop(kind: String, _glyph: String) -> String:
	match kind:
		"wall":
			return "res://assets/art/aquarius/props/stone_timber_wall.png"
		"timber":
			return "res://assets/art/aquarius/props/tree_broadleaf_large.png"
		"willow":
			return "res://assets/art/aquarius/props/tree_willow_canal_large.png"
		"lamp":
			return "res://assets/art/aquarius/props/streetlamp.png"
		"crate":
			return "res://assets/art/aquarius/props/village_props_cluster.png"
		"well":
			return "res://assets/art/aquarius/buildings/situla_wellhead_large.png"
		"mill":
			return "res://assets/art/aquarius/buildings/situla_mill_large.png"
		"aqueduct":
			return "res://assets/art/aquarius/buildings/sadalsuud_aqueduct_arch_large.png"
		"hearth":
			return "res://assets/art/aquarius/interiors/interior_hearth_prop.png"
		"table":
			return "res://assets/art/aquarius/interiors/interior_table_prop.png"
		"bed":
			return "res://assets/art/aquarius/interiors/interior_bed_prop.png"
		"workbench":
			return "res://assets/art/aquarius/interiors/interior_workbench_prop.png"
		"shelf":
			return "res://assets/art/aquarius/interiors/interior_shelf_prop.png"
		"barrels":
			return "res://assets/art/aquarius/interiors/interior_barrels_prop.png"
		"interior_wall":
			return ""
		_:
			return "res://assets/art/aquarius/props/village_props_cluster.png"


static func _ford_water(x: int, y: int) -> bool:
	if y < 7 or y > 13:
		return false
	if x >= 8 and x <= 12:
		return false
	return x <= 5 or x >= 15
