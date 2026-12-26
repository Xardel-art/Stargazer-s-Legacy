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
		"sluicewright", "cupbearer", "reedborn", "cisternkin", "warden", "customs", "villager", "guard":
			return L3Look.path(L3Look.npc_stem(role), "s")
		_:
			return "res://assets/art/characters/npc_greeter.png"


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
			return _ground_variant("tile_cobble", x, y)
		"planks":
			return "res://assets/art/aquarius/tiles/tile_planks.png"
		"water":
			return "res://assets/art/aquarius/tiles/tile_water.png"
		"dirt":
			return _ground_variant("tile_dirt", x, y)
		_:
			return _ground_variant("tile_grass", x, y)


static func _ground_variant(stem: String, x: int, y: int) -> String:
	var pick := absi((x * 73856093) ^ (y * 19349663)) % 2
	if pick == 1:
		return "res://assets/art/aquarius/tiles/%s_v2.png" % stem
	return "res://assets/art/aquarius/tiles/%s.png" % stem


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
