class_name ScheduleRules
extends RefCounted

## Pure Situla schedule math. Same clock and world flags always resolve the same posts.

const DOC_PATH := "res://data/schedules.json"
const DIALOGUE_PATH := "res://data/aquarius/dialogue.json"

static var _doc: Dictionary = {}
static var _dialogue: Dictionary = {}


static func load_doc() -> Dictionary:
	if _doc.is_empty():
		_doc = _read(DOC_PATH)
	return _doc


static func dialogue_doc() -> Dictionary:
	if _dialogue.is_empty():
		_dialogue = _read(DIALOGUE_PATH)
	return _dialogue


static func minute_of_day(total_minutes: int) -> int:
	return posmod(total_minutes, 1440)


static func window_for(minute_of_day: int) -> String:
	var m := posmod(minute_of_day, 1440)
	if m >= 360 and m < 540:
		return "morning"
	if m >= 540 and m < 1020:
		return "work"
	if m >= 1020 and m < 1260:
		return "evening_social"
	return "night_sleep"


static func clock_jumped(prev_total: int, now_total: int, threshold: int = 15) -> bool:
	return absi(now_total - prev_total) > threshold


static func zone_doc(zone_id: String) -> Dictionary:
	var zones: Dictionary = load_doc().get("zones", {})
	return zones.get(zone_id, {})


static func scheduled_zone(zone_id: String) -> bool:
	if not zone_doc("situla").is_empty() and (zone_id == "situla" or AquariusRules.is_interior(zone_id) and zone_id.begins_with("situla_")):
		return true
	return not zone_doc(zone_id).is_empty()


static func npc_by_id(npc_id: String) -> Dictionary:
	for zone_id in load_doc().get("zones", {}).keys():
		for row in zone_doc(str(zone_id)).get("npcs", []):
			if str(row.get("npc_id", "")) == npc_id:
				return row
	return {}


static func npc_active(npc: Dictionary, session: Dictionary) -> bool:
	var spawn: Dictionary = npc.get("spawn_if", {})
	if spawn.is_empty():
		return true
	var world: Dictionary = session.get("world", {})
	return str(world.get(str(spawn.get("world_key", "")), "")) == str(spawn.get("equals", ""))


static func block_for(npc: Dictionary, minute_of_day: int, session: Dictionary) -> Dictionary:
	var window := window_for(minute_of_day)
	var chosen: Dictionary = {}
	for row in npc.get("blocks", []):
		if str(row.get("window_id", "")) == window:
			chosen = row
			break
	if chosen.is_empty():
		return {}
	var world: Dictionary = session.get("world", {})
	for variant in chosen.get("variants", []):
		if str(world.get(str(variant.get("world_key", "")), "")) == str(variant.get("equals", "")):
			var merged := chosen.duplicate(true)
			for key in ["zone_id", "target_tile", "facing", "activity_tag", "dialogue_override_key"]:
				if variant.has(key):
					merged[key] = variant[key]
			return merged
	return chosen


static func resolve_npc_state(npc_id: String, total_minutes: int, session: Dictionary) -> Dictionary:
	var npc := npc_by_id(npc_id)
	if npc.is_empty() or not npc_active(npc, session):
		return {}
	var block := block_for(npc, minute_of_day(total_minutes), session)
	if block.is_empty():
		return {}
	var tile_row: Array = block.get("target_tile", [0, 0])
	var hidden := bool(block.get("sleep_hidden", false)) and str(block.get("activity_tag", "")) == "sleeping"
	return {
		"npc_id": npc_id,
		"role": str(npc.get("role", "villager")),
		"display_name": str(npc.get("display_name", npc_id)),
		"zone_id": str(block.get("zone_id", "")),
		"tile": Vector2i(int(tile_row[0]), int(tile_row[1])),
		"facing": str(block.get("facing", "se")),
		"activity_tag": str(block.get("activity_tag", "working")),
		"window_id": str(block.get("window_id", "")),
		"visible": not hidden,
		"interactable": not hidden,
		"shop_open": bool(block.get("shop_open", false)),
		"dialogue_key": block.get("dialogue_override_key", null),
		"waypoints": block.get("waypoints", []),
		"speed": float(npc.get("speed_tiles_per_second", load_doc().get("defaults", {}).get("npc_tiles_per_second", 1.4))),
	}


static func resolve_zone(zone_id: String, total_minutes: int, session: Dictionary) -> Array:
	var out: Array = []
	for host_id in load_doc().get("zones", {}).keys():
		for npc in zone_doc(str(host_id)).get("npcs", []):
			if not npc_active(npc, session):
				continue
			var state := resolve_npc_state(str(npc.get("npc_id", "")), total_minutes, session)
			if str(state.get("zone_id", "")) == zone_id:
				out.append(state)
	return out


static func home_glyph_keys(zone_id: String) -> Dictionary:
	var keys := {}
	for host_id in load_doc().get("zones", {}).keys():
		for npc in zone_doc(str(host_id)).get("npcs", []):
			var home: Dictionary = npc.get("home_glyph", {})
			if str(home.get("zone_id", "")) != zone_id:
				continue
			var tile: Array = home.get("tile", [0, 0])
			keys["%d,%d" % [int(tile[0]), int(tile[1])]] = str(npc.get("npc_id", ""))
	return keys


static func forbidden_tiles(zone_id: String, session: Dictionary) -> Dictionary:
	var out := {}
	var zone := _zone_data(zone_id)
	var w := int(zone.get("size", {}).get("w", 0))
	var h := int(zone.get("size", {}).get("h", 0))
	var flags: Dictionary = session.get("flags", {})
	for rect in zone_doc(zone_id).get("forbidden_rects", []):
		var flag := str(rect.get("unless_flag", ""))
		if flag != "" and bool(flags.get(flag, false)):
			continue
		var buffer := int(rect.get("buffer", 0))
		var x0 := int(rect.get("x", 0)) - buffer
		var y0 := int(rect.get("y", 0)) - buffer
		var x1 := int(rect.get("x", 0)) + int(rect.get("w", 1)) - 1 + buffer
		var y1 := int(rect.get("y", 0)) + int(rect.get("h", 1)) - 1 + buffer
		for y in range(y0, y1 + 1):
			for x in range(x0, x1 + 1):
				if x < 0 or y < 0 or x >= w or y >= h:
					continue
				var key := "%d,%d" % [x, y]
				if key in ["12,30", "13,30"]:
					continue
				out[key] = true
	return out


static func no_idle_tiles(zone_id: String) -> Dictionary:
	var out := {}
	for tile in zone_doc(zone_id).get("no_idle_tiles", []):
		out["%d,%d" % [int(tile[0]), int(tile[1])]] = true
	if AquariusRules.is_interior(zone_id):
		out["3,5"] = true
		out["3,6"] = true
	return out


static func portal_between(zone_a: String, zone_b: String) -> Dictionary:
	for portal in zone_doc("situla").get("portals", []):
		var exterior := str(portal.get("exterior_zone", ""))
		var interior := str(portal.get("interior_zone", ""))
		if (zone_a == exterior and zone_b == interior) or (zone_a == interior and zone_b == exterior):
			return portal
	return {}


static func portal_for_interior(interior_zone: String) -> Dictionary:
	for portal in zone_doc("situla").get("portals", []):
		if str(portal.get("interior_zone", "")) == interior_zone:
			return portal
	return {}


static func portal_for_door(door: Vector2i) -> Dictionary:
	for portal in zone_doc("situla").get("portals", []):
		var tile: Array = portal.get("door_tile", [-1, -1])
		if int(tile[0]) == door.x and int(tile[1]) == door.y:
			return portal
	return {}


static func is_lamp_tile(zone_id: String, cell: Vector2i) -> bool:
	if zone_id != "situla":
		return false
	for lamp in WorldLook.lamp_cells(zone_id):
		if lamp == cell:
			return true
	if not Game.session.is_empty():
		for extra in AquariusRules.extra_lamps(zone_id, Game.session):
			if extra == cell:
				return true
	return false


static func is_door_or_exit(zone_id: String, cell: Vector2i) -> bool:
	if AquariusRules.is_interior(zone_id) and cell == Vector2i(3, 6):
		return true
	if zone_id == "situla":
		for portal in zone_doc("situla").get("portals", []):
			var tile: Array = portal.get("door_tile", [-1, -1])
			if int(tile[0]) == cell.x and int(tile[1]) == cell.y:
				return true
	var zone := _zone_data(zone_id)
	for exit_row in zone.get("exits", []):
		if int(exit_row.get("x", -1)) == cell.x and int(exit_row.get("y", -1)) == cell.y:
			return true
	return false


static func tile_walkable(zone_id: String, cell: Vector2i, session: Dictionary, occupied: Array = []) -> bool:
	var zone := _zone_data(zone_id)
	if zone.is_empty():
		return false
	var w := int(zone.get("size", {}).get("w", 0))
	var h := int(zone.get("size", {}).get("h", 0))
	if cell.x < 0 or cell.y < 0 or cell.x >= w or cell.y >= h:
		return false
	var rows: Array = zone.get("rows", [])
	var glyph := str(rows[cell.y]).substr(cell.x, 1)
	if glyph in zone.get("blocked", []):
		return false
	for building in AquariusRules.buildings_on(zone_id):
		if int(building.get("door_x", -1)) == cell.x and int(building.get("door_y", -1)) == cell.y:
			continue
		for foot in building.get("footprint", []):
			if int(foot[0]) == cell.x and int(foot[1]) == cell.y:
				return false
	if forbidden_tiles(zone_id, session).has("%d,%d" % [cell.x, cell.y]):
		return false
	if is_lamp_tile(zone_id, cell):
		return false
	if is_door_or_exit(zone_id, cell):
		return false
	for other in occupied:
		if other is Vector2i and other == cell:
			return false
	return true


static func build_astar(zone_id: String, session: Dictionary, occupied: Array[Vector2i]) -> AStarGrid2D:
	var zone := _zone_data(zone_id)
	var grid := AStarGrid2D.new()
	var w := int(zone.get("size", {}).get("w", 1))
	var h := int(zone.get("size", {}).get("h", 1))
	grid.region = Rect2i(0, 0, w, h)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	for y in h:
		for x in w:
			var cell := Vector2i(x, y)
			if not tile_walkable(zone_id, cell, session, occupied):
				grid.set_point_solid(cell, true)
	return grid


static func route(zone_id: String, from: Vector2i, to: Vector2i, waypoints: Array, session: Dictionary, occupied: Array[Vector2i]) -> Array[Vector2i]:
	var goals: Array[Vector2i] = []
	for wp in waypoints:
		if typeof(wp) == TYPE_ARRAY and wp.size() >= 2:
			goals.append(Vector2i(int(wp[0]), int(wp[1])))
		elif wp is Vector2i:
			goals.append(wp)
	goals.append(to)
	var path: Array[Vector2i] = []
	var cursor := from
	var grid := build_astar(zone_id, session, occupied)
	if grid.is_in_boundsv(from):
		grid.set_point_solid(from, false)
	if grid.is_in_boundsv(to):
		grid.set_point_solid(to, false)
	for goal in goals:
		if cursor == goal:
			continue
		if not grid.is_in_boundsv(goal) or not grid.is_in_boundsv(cursor):
			continue
		grid.set_point_solid(goal, false)
		var ids: Array[Vector2i] = grid.get_id_path(cursor, goal)
		if ids.is_empty():
			continue
		for i in range(1, ids.size()):
			path.append(ids[i])
		cursor = goal
	return path


static func transition_plan(npc_id: String, from_state: Dictionary, to_state: Dictionary) -> Array:
	var legs: Array = []
	if from_state.is_empty() or to_state.is_empty():
		return legs
	var from_zone := str(from_state.get("zone_id", ""))
	var to_zone := str(to_state.get("zone_id", ""))
	var from_tile: Vector2i = from_state.get("tile", Vector2i.ZERO)
	var to_tile: Vector2i = to_state.get("tile", Vector2i.ZERO)
	if from_zone == to_zone:
		legs.append({"zone": from_zone, "walk_to": to_tile})
		return legs
	if from_zone == "situla" and AquariusRules.is_interior(to_zone):
		var portal := portal_between(from_zone, to_zone)
		legs.append({"zone": "situla", "walk_to": _tile_of(portal.get("exterior_approach", [0, 0]))})
		legs.append({"zone": to_zone, "walk_to": _tile_of(portal.get("interior_entry", [3, 5]))})
		legs.append({"zone": to_zone, "walk_to": to_tile})
		return legs
	if AquariusRules.is_interior(from_zone) and to_zone == "situla":
		var portal_out := portal_between(from_zone, to_zone)
		legs.append({"zone": from_zone, "walk_to": _tile_of(portal_out.get("interior_entry", [3, 5]))})
		legs.append({"zone": "situla", "walk_to": _tile_of(portal_out.get("exterior_approach", [0, 0]))})
		legs.append({"zone": "situla", "walk_to": to_tile})
		return legs
	if AquariusRules.is_interior(from_zone) and AquariusRules.is_interior(to_zone):
		var leave := portal_for_interior(from_zone)
		var enter := portal_for_interior(to_zone)
		legs.append({"zone": from_zone, "walk_to": _tile_of(leave.get("interior_entry", [3, 5]))})
		legs.append({"zone": "situla", "walk_to": _tile_of(leave.get("exterior_approach", [0, 0]))})
		legs.append({"zone": "situla", "walk_to": _tile_of(enter.get("exterior_approach", [0, 0]))})
		legs.append({"zone": to_zone, "walk_to": _tile_of(enter.get("interior_entry", [3, 5]))})
		legs.append({"zone": to_zone, "walk_to": to_tile})
		return legs
	legs.append({"zone": to_zone, "walk_to": to_tile})
	return legs


static func dialogue_for(npc_id: String, total_minutes: int, session: Dictionary) -> Array:
	var npc := npc_by_id(npc_id)
	if npc.is_empty():
		return ["..."]
	var role := str(npc.get("role", "villager"))
	var display := str(npc.get("display_name", role))
	var resolved := AquariusRules.resolution(session)
	var drying := str(session.get("world", {}).get("drying_locks", "none"))
	var npcs: Dictionary = dialogue_doc().get("npcs", {})
	var role_doc: Dictionary = npcs.get(role, {})
	if resolved != "" and role_doc.has(resolved):
		return _named(str(role_doc.get("name", display)), role_doc.get(resolved, ["..."]))
	if drying != "none" and role_doc.has("quest"):
		return _named(str(role_doc.get("name", display)), role_doc.get("quest", ["..."]))
	var state := resolve_npc_state(npc_id, total_minutes, session)
	var block := block_for(npc, minute_of_day(total_minutes), session)
	var lines_doc: Dictionary = dialogue_doc().get("schedule_lines", {})
	if not bool(block.get("shop_open", false)) and str(block.get("activity_tag", "")) == "shopping":
		var closed_key := str(block.get("closed_line_key", "shop_closed_generic"))
		if closed_key == "":
			closed_key = "shop_closed_generic"
		return _named(display, lines_doc.get(closed_key, ["Come back during working hours."]))
	var key = state.get("dialogue_key", null)
	if key != null and str(key) != "" and lines_doc.has(str(key)):
		return _named(display, lines_doc.get(str(key), ["..."]))
	var pool: Array = block.get("dialogue_pool", [])
	if not pool.is_empty():
		return _named(display, pool)
	if role_doc.has("idle"):
		return _named(str(role_doc.get("name", display)), role_doc.get("idle", ["..."]))
	if lines_doc.has("villager_day"):
		return _named(display, lines_doc.get("villager_day", ["..."]))
	return [display, "..."]


static func activity_suffix(activity: String) -> String:
	match activity:
		"working":
			return "WORKING"
		"sleeping":
			return "SLEEPING"
		"socializing":
			return "AT THE SQUARE"
		"patrolling":
			return "ON WATCH"
		"fishing":
			return "FISHING"
		"shopping":
			return "TRADING"
		"waking":
			return "WAKING"
		_:
			return activity.to_upper()


static func palette_for(npc_id: String) -> Color:
	match npc_id:
		"npc_situla_halda":
			return Color(1.08, 0.98, 0.78)
		"npc_situla_tovin":
			return Color(0.98, 0.78, 0.42)
		"npc_situla_marta":
			return Color(1.05, 0.72, 0.62)
		"npc_situla_sela":
			return Color(0.70, 0.90, 0.62)
		"npc_situla_doran":
			return Color(0.62, 0.58, 0.55)
		"npc_situla_kale":
			return Color(0.58, 0.72, 0.98)
		"npc_situla_veyra":
			return Color(0.62, 0.70, 0.98)
		"npc_situla_orlo":
			return Color(0.52, 0.88, 0.84)
		"npc_situla_pip":
			return Color(0.92, 0.82, 0.38)
		"npc_situla_bren":
			return Color(0.92, 0.78, 0.58)
		"npc_situla_mera":
			return Color(0.95, 0.90, 0.72)
		"npc_situla_oren":
			return Color(0.70, 0.86, 0.58)
		"npc_situla_thal":
			return Color(0.78, 0.84, 0.98)
		"npc_situla_cistern_warden":
			return Color(0.70, 0.74, 0.88)
		_:
			return Color.WHITE


static func stem_for(npc_id: String, role: String) -> String:
	match npc_id:
		"npc_situla_halda", "npc_situla_tovin", "npc_situla_doran", "npc_situla_bren":
			return "sluicewright"
		"npc_situla_marta", "npc_situla_orlo", "npc_situla_mera":
			return "cupbearer"
		"npc_situla_sela", "npc_situla_kale", "npc_situla_oren":
			return "reedborn"
		"npc_situla_veyra", "npc_situla_thal", "npc_situla_cistern_warden":
			return "cistern_kin"
		"npc_situla_pip":
			return "villager"
		_:
			return L3Look.npc_stem(role)


static func _named(display: String, lines: Array) -> Array:
	var named: Array = [display]
	for line in lines:
		named.append(str(line))
	return named


static func _tile_of(value) -> Vector2i:
	if value is Vector2i:
		return value
	if typeof(value) == TYPE_ARRAY and value.size() >= 2:
		return Vector2i(int(value[0]), int(value[1]))
	return Vector2i.ZERO


static func _zone_data(zone_id: String) -> Dictionary:
	if DataIndex.zones.has(zone_id):
		return DataIndex.zone(zone_id)
	return _read("res://data/zones/%s.json" % zone_id)


static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed
