class_name WorldLook
extends RefCounted

## Presentation-only tiles and figures. Collision and walk rules stay on the zone glyphs.


static func floor_path(zone_id: String, kind: String, x: int, y: int, width: int, height: int) -> String:
	if kind == "vent":
		return "res://assets/art/tilesets/tile_vent.png"
	if kind == "dais":
		return "res://assets/art/tilesets/tile_dais.png"
	if zone_id == "whispering_ford":
		if kind == "stone":
			return "res://assets/art/tilesets/tile_ford.png"
		if _ford_water(x, y):
			return "res://assets/art/tilesets/tile_water.png"
		if x <= 2 or x >= width - 3 or y <= 2 or y >= height - 3:
			return "res://assets/art/tilesets/tile_grass.png"
		return "res://assets/art/tilesets/tile_dirt.png"
	if zone_id.begins_with("verdant_"):
		return "res://assets/art/tilesets/tile_forest.png"
	if zone_id == "ley_ruins":
		if kind == "dirt":
			return "res://assets/art/tilesets/tile_dirt.png"
		return "res://assets/art/tilesets/tile_ruin.png"
	if zone_id == "academy_yard":
		if kind == "dirt":
			return "res://assets/art/tilesets/tile_dirt.png"
		return "res://assets/art/tilesets/tile_yard.png"
	if zone_id == "crossroads":
		if x <= 2 or y <= 2 or x >= width - 3 or y >= height - 3:
			return "res://assets/art/tilesets/tile_grass.png"
		if kind == "dirt":
			return "res://assets/art/tilesets/tile_dirt.png"
		return "res://assets/art/tilesets/tile_cobble.png"
	if zone_id == "academy_courtyard":
		if x <= 2 or y <= 2 or x >= width - 3 or y >= height - 3:
			return "res://assets/art/tilesets/tile_grass.png"
		if kind == "dirt":
			return "res://assets/art/tilesets/tile_dirt.png"
		return "res://assets/art/tilesets/tile_stone.png"
	if kind == "dirt":
		return "res://assets/art/tilesets/tile_dirt.png"
	return "res://assets/art/tilesets/tile_stone.png"


static func prop_path(zone_id: String, kind: String, glyph: String) -> String:
	if kind == "wall":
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
		return "res://assets/art/tilesets/prop_lamp.png"
	if kind == "crate":
		return "res://assets/art/tilesets/prop_crate.png"
	return "res://assets/art/tilesets/prop_timber.png"


static func landmark_path(zone_id: String, kind: String, x: int) -> String:
	if zone_id == "verdant_5b_heart" and kind == "dais" and x % 2 == 0:
		return "res://assets/art/tilesets/prop_monolith.png"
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
		_:
			if wide:
				return "res://assets/art/mobs/alpha.png"
			return "res://assets/art/mobs/guard.png"


static func combat_foe_path(zone_id: String, unit: Dictionary) -> String:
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


static func _ford_water(x: int, y: int) -> bool:
	if y < 7 or y > 13:
		return false
	if x >= 8 and x <= 12:
		return false
	return x <= 5 or x >= 15
