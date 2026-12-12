class_name ZoneMap
extends RefCounted

var id := ""
var display_name := ""
var kind := ""
var density := "D0"
var stealth := false
var stub := false
var width := 0
var height := 0
var rows: PackedStringArray = PackedStringArray()
var blocked := {}
var tiles := {}
var elevation := {}
var lit := {}
var exits: Array = []
var markers: Array = []
var patrols: Array = []
var triggers: Array = []
var spawn := Vector2i.ZERO
var entries := {}


func load_zone(zone: Dictionary) -> void:
	id = str(zone["id"])
	display_name = str(zone.get("display_name", id))
	kind = str(zone.get("kind", ""))
	density = str(zone.get("density", "D0"))
	stealth = bool(zone.get("stealth_enabled", false))
	stub = bool(zone.get("stub", false))
	width = int(zone["size"]["w"])
	height = int(zone["size"]["h"])
	rows = PackedStringArray(zone.get("rows", []))
	blocked = {}
	for entry in zone.get("blocked", []):
		blocked[str(entry)] = true
	tiles = zone.get("tiles", {})
	elevation = zone.get("elevation", {})
	lit = {}
	for entry in zone.get("lit", []):
		lit[str(entry)] = true
	exits = zone.get("exits", [])
	markers = zone.get("markers", [])
	patrols = zone.get("patrols", [])
	triggers = zone.get("triggers", [])
	var spot: Dictionary = zone.get("spawn", {"x": 1, "y": 1})
	spawn = Vector2i(int(spot["x"]), int(spot["y"]))
	entries = zone.get("entries", {})


func rows_match() -> bool:
	if rows.size() != height:
		return false
	for row in rows:
		if row.length() != width:
			return false
	return true


func in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < width and cell.y < height


func glyph(cell: Vector2i) -> String:
	if not in_bounds(cell):
		return "#"
	return rows[cell.y].substr(cell.x, 1)


func kind_at(cell: Vector2i) -> String:
	return str(tiles.get(glyph(cell), "stone"))


func walkable(cell: Vector2i) -> bool:
	if not in_bounds(cell):
		return false
	return not blocked.has(glyph(cell))


func elevation_at(cell: Vector2i) -> int:
	return int(elevation.get(glyph(cell), 0))


func lit_near(cell: Vector2i) -> bool:
	for y in range(cell.y - 1, cell.y + 2):
		for x in range(cell.x - 1, cell.x + 2):
			var other := Vector2i(x, y)
			if in_bounds(other) and lit.has(glyph(other)):
				return true
	return false


func exit_at(cell: Vector2i) -> Dictionary:
	for entry in exits:
		var row: Dictionary = entry
		if int(row["x"]) == cell.x and int(row["y"]) == cell.y:
			return row
	return {}


func entry_cell(entry_name: String) -> Vector2i:
	if entry_name == "spawn" or entry_name == "" or not entries.has(entry_name):
		return spawn
	var spot: Dictionary = entries[entry_name]
	return Vector2i(int(spot["x"]), int(spot["y"]))


func has_exit_to(dest: String) -> bool:
	for entry in exits:
		var row: Dictionary = entry
		if str(row["to"]) == dest:
			return true
	return false


func marker_kind(kind_name: String) -> bool:
	for entry in markers:
		var row: Dictionary = entry
		if str(row.get("kind", "")) == kind_name:
			return true
	return false


func marker_service(service: String) -> bool:
	for entry in markers:
		var row: Dictionary = entry
		if str(row.get("service", "")) == service:
			return true
	return false


func marker_unit(unit_id: String) -> bool:
	for entry in markers:
		var row: Dictionary = entry
		if str(row.get("unit_id", "")) == unit_id:
			return true
	return false


func reachable_from(start: Vector2i) -> Dictionary:
	var seen := {}
	var queue: Array[Vector2i] = [start]
	var head := 0
	while head < queue.size():
		var current: Vector2i = queue[head]
		head += 1
		if seen.has(current) or not walkable(current):
			continue
		seen[current] = true
		for delta in _neighbours():
			queue.append(current + delta)
	return seen


func _neighbours() -> Array[Vector2i]:
	return [
		Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1),
		Vector2i(-1, 0), Vector2i(1, 0),
		Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1),
	]
