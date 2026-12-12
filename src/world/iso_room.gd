class_name IsoRoom
extends Node2D

## One isometric zone. Tiles come from zone JSON. The camera soft-follows
## and clamps to the map. Patrols, exits, and the yard dummy live here.

signal exited(dest: String, entry_name: String)
signal alerted(encounter_id: String)
signal triggered(encounter_id: String)

const NEIGHBOURS: Array[Vector2i] = [
	Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1),
	Vector2i(-1, 0), Vector2i(1, 0),
	Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1),
]

var map := ZoneMap.new()
var suppress := false
var tile := Vector2i.ZERO

var _origin := Vector2.ZERO
var _step_from := Vector2i.ZERO
var _step_to := Vector2i.ZERO
var _step_t := 0.0
var _stepping := false
var _path: Array[Vector2i] = []
var _facing := "se"
var _tiles_per_second := 3.0
var _camera: Camera2D
var _host: Node2D
var _sprite: Sprite2D
var _marker: Sprite2D
var _actors: Node2D
var _bounds := Rect2()
var _guards: Array = []
var _floaters: Array = []
var _dummy_hp := 0
var _dummy_max := 0
var _overlay: Node2D
var _tokens: Array = []
var _combat_focus := Vector2i(-1, -1)
var _fired := {}


func setup(zone: Dictionary, entry_name: String = "spawn") -> void:
	_clear()
	map.load_zone(zone)
	_origin = Vector2(16 + (map.height - 1) * 16, 24)
	_tiles_per_second = Formulas.exploration_tiles_per_second(Balance.data)
	tile = map.entry_cell(entry_name)
	_dummy_max = _dummy_stat("hp", 80)
	_dummy_hp = _dummy_max
	_build()
	_place(1.0, tile, tile, map.elevation_at(tile))
	_snap_camera()


func on_click(virtual_position: Vector2) -> void:
	if Game.paused or suppress or HudChrome.blocks_point(virtual_position):
		return
	var world := _camera.position + (virtual_position - Vector2(192, 108))
	var goal := _pick_tile(world)
	if not map.walkable(goal):
		return
	_path = _route(goal)
	_stepping = false


func nearest_marker() -> Dictionary:
	var best := {}
	var best_d := 99
	for entry in map.markers:
		var row: Dictionary = entry
		var cell := Vector2i(int(row["x"]), int(row["y"]))
		var dist := GridQuery.chebyshev(cell - tile)
		if dist <= 1 and dist < best_d:
			best = row
			best_d = dist
	return best


func dummy_marker() -> Dictionary:
	var reach := int(Balance.data["combat"]["melee_range_tiles"])
	for entry in map.markers:
		var row: Dictionary = entry
		if str(row.get("kind", "")) != "dummy":
			continue
		var cell := Vector2i(int(row["x"]), int(row["y"]))
		if TrainingStrike.in_reach(tile, cell, reach) and _dummy_hp > 0:
			return row
	return {}


func apply_hit(damage: int, readout: String, strain_line: String) -> void:
	_dummy_hp = maxi(0, _dummy_hp - damage)
	var at := _foot(_dummy_cell(), 0) + Vector2(-20, -36)
	_floaters.append({"text": readout, "pos": at, "life": 1.7, "age": 0.0})
	_floaters.append({"text": strain_line, "pos": at + Vector2(0, 10), "life": 1.7, "age": 0.0})
	if _dummy_hp <= 0:
		_floaters.append({"text": "Down", "pos": at + Vector2(0, 20), "life": 1.7, "age": 0.0})


func reset_dummy() -> void:
	_dummy_hp = _dummy_max
	var at := _foot(_dummy_cell(), 0) + Vector2(-16, -36)
	_floaters.append({"text": "Reset", "pos": at, "life": 1.4, "age": 0.0})


func debug_place(cell: Vector2i) -> void:
	tile = cell
	_path.clear()
	_stepping = false
	_place(1.0, tile, tile, map.elevation_at(tile))
	_snap_camera()


func debug_pose_guard(index: int, cell: Vector2i, facing: Vector2i) -> void:
	if index < 0 or index >= _guards.size():
		return
	var guard: Dictionary = _guards[index]
	guard["cell"] = cell
	guard["facing"] = facing
	guard["stepping"] = false
	guard["state"] = "unaware"
	var host: Node2D = guard["host"]
	host.position = _foot(cell, 0)
	_guards[index] = guard


func _process(delta: float) -> void:
	if Game.paused or Game.inventory_open:
		_overlay.queue_redraw()
		return
	if suppress:
		_tick_floaters(delta)
		_follow(_combat_focus if _combat_focus.x >= 0 else tile)
		_tint()
		_overlay.queue_redraw()
		return
	_tiles_per_second = Formulas.exploration_tiles_per_second(Balance.data) * GameSettings.walk_pace()
	_step_player(delta)
	_step_guards(delta)
	_sense()
	_tick_floaters(delta)
	_follow(tile)
	_tint()
	_overlay.queue_redraw()


func _step_player(delta: float) -> void:
	if not _stepping:
		if _path.is_empty():
			_poll_keys()
		if not _path.is_empty():
			var next: Vector2i = _path.pop_front()
			if map.walkable(next):
				_begin_step(next)
	if not _stepping:
		return
	_step_t += delta * _tiles_per_second
	if _step_t >= 1.0:
		tile = _step_to
		_stepping = false
		_step_t = 0.0
		_place(1.0, tile, tile, map.elevation_at(tile))
		var gate := map.exit_at(tile)
		if not gate.is_empty():
			_path.clear()
			exited.emit(str(gate["to"]), str(gate.get("entry", "")))
			return
		_check_trigger()
	else:
		var elev := map.elevation_at(_step_from) if _step_t < 0.5 else map.elevation_at(_step_to)
		_place(_step_t, _step_from, _step_to, elev)


func _poll_keys() -> void:
	var step := IsoMath.screen_step(
		Input.is_action_pressed("move_north"),
		Input.is_action_pressed("move_south"),
		Input.is_action_pressed("move_west"),
		Input.is_action_pressed("move_east")
	)
	if step == Vector2i.ZERO:
		return
	var next := tile + step
	if map.walkable(next):
		_path = [next]


func _begin_step(next: Vector2i) -> void:
	_step_from = tile
	_step_to = next
	_step_t = 0.0
	_stepping = true
	_facing = IsoMath.facing_from_delta(next - tile)


func _step_guards(delta: float) -> void:
	if not map.stealth:
		return
	var speed := 1.5
	for index in _guards.size():
		var guard: Dictionary = _guards[index]
		if str(guard["state"]) == "alert":
			continue
		if not bool(guard["stepping"]):
			var path: Array = guard["path"]
			if path.size() < 2:
				continue
			var cursor := int(guard["index"])
			var nxt := cursor + (1 if bool(guard["forward"]) else -1)
			if nxt < 0 or nxt >= path.size():
				guard["forward"] = not bool(guard["forward"])
				nxt = cursor + (1 if bool(guard["forward"]) else -1)
			guard["step_from"] = guard["cell"]
			guard["step_to"] = path[nxt]
			guard["index"] = nxt
			guard["step_t"] = 0.0
			guard["stepping"] = true
			guard["facing"] = GridQuery.sign_delta(guard["step_to"] - guard["step_from"])
		guard["step_t"] = float(guard["step_t"]) + delta * speed
		if float(guard["step_t"]) >= 1.0:
			guard["cell"] = guard["step_to"]
			guard["stepping"] = false
			guard["step_t"] = 0.0
		var from: Vector2i = guard["step_from"]
		var to: Vector2i = guard["step_to"]
		var t := clampf(float(guard["step_t"]), 0.0, 1.0)
		var host: Node2D = guard["host"]
		host.position = _foot(from, 0).lerp(_foot(to, 0), t)
		_guards[index] = guard


func _sense() -> void:
	if not map.stealth:
		return
	var period := TimeSystem.period()
	var lit := map.lit_near(tile)
	for index in _guards.size():
		var guard: Dictionary = _guards[index]
		var state := Stealth.sense(guard["cell"], guard["facing"], tile, period, lit, Balance.data)
		var previous := str(guard["state"])
		guard["state"] = state
		_guards[index] = guard
		if EncounterStub.should_fire(previous, state):
			alerted.emit(str(guard["encounter_id"]))


func _tick_floaters(delta: float) -> void:
	var kept: Array = []
	for entry in _floaters:
		var row: Dictionary = entry
		row["age"] = float(row["age"]) + delta
		row["pos"] = row["pos"] + Vector2(0, -10.0 * delta)
		if float(row["age"]) < float(row["life"]):
			kept.append(row)
	_floaters = kept


func paint_overlay(canvas: CanvasItem) -> void:
	if _tokens.is_empty():
		for y in map.height:
			for x in map.width:
				var cell := Vector2i(x, y)
				if map.kind_at(cell) != "fissure":
					continue
				var at := _foot(cell, 0) + Vector2(-6, -28)
				PixelFont.draw(canvas, Vector2i(at), "D3", Color(0.78, 0.45, 0.95))
	if map.stealth and _tokens.is_empty():
		_paint_cones(canvas)
	for entry in _tokens:
		var row: Dictionary = entry
		if not bool(row["alive"]):
			continue
		var cell: Vector2i = row["cell"]
		var color := Color(0.2, 0.75, 0.45, 0.45) if str(row["id"]) == "" else _power_tint(str(row["power"]))
		color.a = 0.35
		if int(row["windup"]) > 0:
			color = Color(0.9, 0.35, 0.15, 0.45)
		canvas.draw_colored_polygon(_diamond(cell), color)
	for entry in _floaters:
		var row: Dictionary = entry
		var fade := 1.0 - float(row["age"]) / float(row["life"])
		var color := Color(0.94, 0.83, 0.55, clampf(fade, 0.0, 1.0))
		PixelFont.draw(canvas, Vector2i(row["pos"]), str(row["text"]), color)
	var near := nearest_marker()
	if not near.is_empty() and _floaters.is_empty():
		var cell := Vector2i(int(near["x"]), int(near["y"]))
		var at := _foot(cell, map.elevation_at(cell)) + Vector2(-4, -40)
		PixelFont.draw(canvas, Vector2i(at), "E", Color(0.94, 0.83, 0.55))


func _paint_cones(canvas: CanvasItem) -> void:
	var period := TimeSystem.period()
	for guard in _guards:
		var cell: Vector2i = guard["cell"]
		var facing: Vector2i = guard["facing"]
		var reach := Stealth.cone_range(period, false, Balance.data) + 1
		for y in range(cell.y - reach, cell.y + reach + 1):
			for x in range(cell.x - reach, cell.x + reach + 1):
				var spot := Vector2i(x, y)
				if spot == cell or not map.in_bounds(spot):
					continue
				var state := Stealth.sense(cell, facing, spot, period, map.lit_near(spot), Balance.data)
				if state == "unaware":
					continue
				var color := Color(0.85, 0.55, 0.22, 0.28) if state == "alert" else Color(0.35, 0.75, 0.85, 0.2)
				canvas.draw_colored_polygon(_diamond(spot), color)
		if str(guard["state"]) == "suspicious" or str(guard["state"]) == "alert":
			var host: Node2D = guard["host"]
			var mark := "?" if str(guard["state"]) == "suspicious" else "!"
			PixelFont.draw(canvas, Vector2i(host.position + Vector2(-3, -40)), mark, Color(0.96, 0.9, 0.7))


func _build() -> void:
	var floors := Node2D.new()
	floors.name = "Floors"
	add_child(floors)
	_actors = Node2D.new()
	_actors.name = "Actors"
	_actors.y_sort_enabled = true
	add_child(_actors)
	var min_p := Vector2(INF, INF)
	var max_p := Vector2(-INF, -INF)
	for y in map.height:
		for x in map.width:
			var cell := Vector2i(x, y)
			var kind := map.kind_at(cell)
			var foot := IsoMath.project(x, y, 0, _origin, Balance.data)
			min_p.x = minf(min_p.x, foot.x - 16.0)
			min_p.y = minf(min_p.y, foot.y - 8.0)
			max_p.x = maxf(max_p.x, foot.x + 16.0)
			max_p.y = maxf(max_p.y, foot.y + 8.0)
			var floor_name := "tile_stone"
			if kind == "dirt" or kind == "mote":
				floor_name = "tile_dirt"
			elif kind == "vent" or kind == "water":
				floor_name = "tile_vent"
			elif kind == "dais":
				floor_name = "tile_dais"
			var floor := _sprite_tex("res://assets/art/tilesets/%s.png" % floor_name, true, "tilesets/%s" % floor_name)
			if kind == "mote":
				floor.modulate = Color(0.45, 0.9, 0.85)
			elif kind == "water":
				floor.modulate = Color(0.45, 0.62, 0.72)
			elif kind == "fissure":
				floor.modulate = Color(0.55, 0.3, 0.7)
			floor.position = Vector2(roundf(foot.x), roundf(foot.y))
			floors.add_child(floor)
			_add_prop(cell, kind, foot)
	_bounds = Rect2(min_p, max_p - min_p)
	_build_markers()
	_build_guards()
	_host = Node2D.new()
	_host.name = "Walker"
	_actors.add_child(_host)
	_marker = _sprite_tex("res://assets/art/tilesets/tile_select.png", true)
	_marker.z_index = -1
	_host.add_child(_marker)
	_sprite = _sprite_tex("res://assets/art/characters/pc_hood.png", false)
	_sprite.hframes = 4
	_sprite.vframes = 2
	_sprite.frame = 0
	_sprite.position = Vector2(-16, -32)
	_host.add_child(_sprite)
	var shadow := _sprite_tex("res://assets/art/tilesets/shadow.png", true)
	shadow.z_index = -2
	shadow.position = Vector2(0, 2)
	_host.add_child(shadow)
	_camera = Camera2D.new()
	_camera.name = "ZoneCamera"
	add_child(_camera)
	_overlay = Overlay.new()
	_overlay.room = self
	_overlay.z_index = 20
	add_child(_overlay)


func _add_prop(cell: Vector2i, kind: String, foot: Vector2) -> void:
	var prop_names := {
		"wall": "tile_wall",
		"timber": "prop_timber",
		"boiler": "prop_boiler",
		"lamp": "prop_lamp",
		"crate": "prop_crate",
		"fire": "prop_lamp",
		"pillar": "prop_timber",
		"fissure": "prop_crate",
	}
	if kind == "dummy":
		var post := Node2D.new()
		post.position = Vector2(roundf(foot.x), roundf(foot.y))
		var prop := _sprite_tex("res://assets/art/tilesets/prop_timber.png", false)
		prop.position = Vector2(-16, -32)
		post.add_child(prop)
		var ring := TargetRing.new()
		ring.position = Vector2(0, -18)
		post.add_child(ring)
		_actors.add_child(post)
		return
	if not prop_names.has(kind):
		return
	var host := Node2D.new()
	var elev := map.elevation_at(cell)
	host.position = Vector2(roundf(foot.x), roundf(foot.y - float(elev) * 16.0))
	var sprite := _sprite_tex("res://assets/art/tilesets/%s.png" % str(prop_names[kind]), false)
	sprite.position = Vector2(-16, -32)
	if kind == "fire":
		sprite.modulate = Color(1.0, 0.62, 0.28)
	elif kind == "pillar":
		sprite.modulate = Color(0.62, 0.64, 0.68)
	elif kind == "fissure":
		sprite.modulate = Color(0.45, 0.18, 0.62)
	host.add_child(sprite)
	_actors.add_child(host)


func _build_markers() -> void:
	for entry in map.markers:
		var row: Dictionary = entry
		if str(row.get("kind", "")) == "dummy":
			continue
		if str(row.get("kind", "")) == "notice" or str(row.get("kind", "")) == "note" or str(row.get("kind", "")) == "stub":
			continue
		var cell := Vector2i(int(row["x"]), int(row["y"]))
		var host := Node2D.new()
		host.position = _foot(cell, map.elevation_at(cell))
		var sprite := _sprite_tex("res://assets/art/characters/pc_hood.png", false)
		sprite.hframes = 4
		sprite.vframes = 2
		sprite.frame = 0
		sprite.position = Vector2(-16, -32)
		sprite.modulate = _tint_for(row)
		host.add_child(sprite)
		_actors.add_child(host)


func _build_guards() -> void:
	_guards.clear()
	for entry in map.patrols:
		var row: Dictionary = entry
		var path: Array[Vector2i] = []
		for spot in row["path"]:
			var point: Dictionary = spot
			path.append(Vector2i(int(point["x"]), int(point["y"])))
		if path.is_empty():
			continue
		var host := Node2D.new()
		host.position = _foot(path[0], 0)
		var sprite := _sprite_tex("res://assets/art/characters/pc_hood.png", false)
		sprite.hframes = 4
		sprite.vframes = 2
		sprite.frame = 0
		sprite.position = Vector2(-16, -32)
		sprite.modulate = Color(0.78, 0.32, 0.28)
		host.add_child(sprite)
		_actors.add_child(host)
		var facing := Vector2i(1, 1)
		if path.size() > 1:
			facing = GridQuery.sign_delta(path[1] - path[0])
		_guards.append({
			"id": str(row["id"]),
			"encounter_id": str(row.get("encounter_id", "enc_stub")),
			"path": path,
			"index": 0,
			"forward": true,
			"cell": path[0],
			"facing": facing,
			"step_from": path[0],
			"step_to": path[0],
			"step_t": 0.0,
			"stepping": false,
			"state": "unaware",
			"host": host,
		})


func _tint_for(row: Dictionary) -> Color:
	match str(row.get("service", row.get("kind", ""))):
		"npc":
			return Color(0.93, 0.86, 0.72)
		"rest":
			return Color(0.75, 0.64, 0.48)
		"merchant":
			return Color(0.78, 0.68, 0.38)
		"shrine":
			return Color(0.88, 0.86, 0.78)
		"apothecary":
			return Color(0.5, 0.82, 0.8)
		_:
			return Color(0.8, 0.8, 0.86)


func _place(t: float, a: Vector2i, b: Vector2i, elevation: int) -> void:
	var mx := lerpf(float(a.x), float(b.x), t)
	var my := lerpf(float(a.y), float(b.y), t)
	var foot := IsoMath.project(mx, my, elevation, _origin, Balance.data)
	_host.position = Vector2(roundf(foot.x), roundf(foot.y))
	var column: int = int({"se": 0, "sw": 1, "nw": 2, "ne": 3}.get(_facing, 0))
	var frame_row := 1 if _stepping and _step_t > 0.5 else 0
	_sprite.frame = frame_row * 4 + column
	_update_marker()


func _update_marker() -> void:
	match Game.active_power:
		"strength":
			_marker.modulate = Color.html("d04545")
		"defence":
			_marker.modulate = Color.html("e0b050")
		"speed":
			_marker.modulate = Color.html("40a868")
		_:
			_marker.modulate = Color.WHITE


func _snap_camera() -> void:
	_camera.position = IsoMath.clamp_camera(_host.position, _bounds, Vector2(384, 216))
	_camera.make_current()


func _foot(cell: Vector2i, elevation: int) -> Vector2:
	return IsoMath.project(cell.x, cell.y, elevation, _origin, Balance.data)


func _diamond(cell: Vector2i) -> PackedVector2Array:
	var center := _foot(cell, 0)
	return PackedVector2Array([
		center + Vector2(0, -8),
		center + Vector2(16, 0),
		center + Vector2(0, 8),
		center + Vector2(-16, 0),
	])


func _dummy_cell() -> Vector2i:
	for entry in map.markers:
		var row: Dictionary = entry
		if str(row.get("kind", "")) == "dummy":
			return Vector2i(int(row["x"]), int(row["y"]))
	return tile


func _dummy_stat(key: String, fallback: int) -> int:
	for entry in map.markers:
		var row: Dictionary = entry
		if str(row.get("kind", "")) == "dummy":
			return int(row.get(key, fallback))
	return fallback


func _pick_tile(world: Vector2) -> Vector2i:
	var guess := IsoMath.tile_at(world, _origin, Balance.data)
	var best := guess
	var best_d := 1000.0
	for y in range(guess.y - 2, guess.y + 3):
		for x in range(guess.x - 2, guess.x + 3):
			var cell := Vector2i(x, y)
			var foot := _foot(cell, map.elevation_at(cell))
			var dx := absf(world.x - foot.x) / 16.0
			var dy := absf(world.y - foot.y) / 8.0
			var diamond := dx + dy
			if diamond <= 1.0 and diamond < best_d:
				best_d = diamond
				best = cell
	return best


func _route(goal: Vector2i) -> Array[Vector2i]:
	if goal == tile:
		return []
	var queue: Array[Vector2i] = [tile]
	var came := {}
	var head := 0
	while head < queue.size():
		var current := queue[head]
		head += 1
		if current == goal:
			break
		for delta in NEIGHBOURS:
			var nxt: Vector2i = current + delta
			if not map.walkable(nxt) or came.has(nxt) or nxt == tile:
				continue
			came[nxt] = current
			queue.append(nxt)
	if not came.has(goal):
		return []
	var out: Array[Vector2i] = []
	var cursor := goal
	while cursor != tile:
		out.append(cursor)
		cursor = came[cursor]
	out.reverse()
	return out


func _sprite_tex(path: String, centered: bool, manifest_id: String = "") -> Sprite2D:
	var sprite := Sprite2D.new()
	var resolved := ArtLibrary.resolve(DataIndex.art, manifest_id, path)
	sprite.texture = load(resolved)
	sprite.centered = centered
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return sprite


func show_combat(tokens: Array, focus: Vector2i) -> void:
	_tokens = tokens
	_combat_focus = focus
	for entry in tokens:
		var row: Dictionary = entry
		if str(row.get("side", "")) == "player" and bool(row.get("alive", false)):
			var cell: Vector2i = row["cell"]
			if cell != tile:
				tile = cell
				_path.clear()
				_stepping = false
				_place(1.0, tile, tile, map.elevation_at(tile))
	_sync_tokens()
	_follow(focus)


func hide_combat() -> void:
	_tokens.clear()
	_combat_focus = Vector2i(-1, -1)
	for child in _actors.get_children():
		if str(child.name).begins_with("Foe"):
			child.queue_free()


func camera_world(virtual_position: Vector2) -> Vector2:
	return _camera.position + (virtual_position - Vector2(192, 108))


func pick_tile(world: Vector2) -> Vector2i:
	return _pick_tile(world)


func _follow(cell: Vector2i) -> void:
	if _camera == null:
		return
	var nxt := IsoMath.soft_follow(_camera.position, _foot(cell, map.elevation_at(cell)))
	_camera.position = IsoMath.clamp_camera(nxt, _bounds, Vector2(384, 216))


func _tint() -> void:
	var tint := TimeSystem.tint()
	if map.density != "D0" and map.density != "":
		var gap: Dictionary = Resistance.gap(map.density, Game.resistance_points(), Balance.data)
		var state := str(gap["state"])
		if state == "pressured":
			tint = tint.lerp(Color(1.0, 0.72, 0.35), 0.28)
		elif state == "harsh" or state == "lethal":
			tint = tint.lerp(Color(0.75, 0.28, 0.22), 0.34)
	modulate = tint


func _check_trigger() -> void:
	for entry in map.triggers:
		var row: Dictionary = entry
		if int(row["x"]) != tile.x or int(row["y"]) != tile.y:
			continue
		var id := str(row["encounter_id"])
		if _fired.has(id) or bool(Game.cleared.get(id, false)):
			return
		_fired[id] = true
		_path.clear()
		triggered.emit(id)
		return


func _sync_tokens() -> void:
	if _actors == null:
		return
	var seen := {}
	for entry in _tokens:
		var row: Dictionary = entry
		if str(row["side"]) != "foe" or not bool(row["alive"]):
			continue
		var node_name := "Foe_%s" % str(row["id"])
		seen[node_name] = true
		var host := _actors.get_node_or_null(node_name) as Node2D
		if host == null:
			host = Node2D.new()
			host.name = node_name
			var sprite := _sprite_tex("res://assets/art/characters/pc_hood.png", false, "characters/pc_hood")
			sprite.name = "Body"
			sprite.hframes = 4
			sprite.vframes = 2
			sprite.position = Vector2(-16, -32)
			host.add_child(sprite)
			_actors.add_child(host)
		var cell: Vector2i = row["cell"]
		host.position = _foot(cell, map.elevation_at(cell))
		var body := host.get_node_or_null("Body") as Sprite2D
		if body:
			body.modulate = Color(0.95, 0.55, 0.2) if int(row["windup"]) > 0 else _power_tint(str(row["power"]))
	for child in _actors.get_children():
		if str(child.name).begins_with("Foe_") and not seen.has(str(child.name)):
			child.queue_free()


func _power_tint(power: String) -> Color:
	match power:
		"strength":
			return Color(0.85, 0.28, 0.24)
		"defence":
			return Color(0.86, 0.68, 0.28)
		"speed":
			return Color(0.28, 0.72, 0.48)
		_:
			return Color(0.45, 0.78, 0.82)


func _clear() -> void:
	for child in get_children():
		remove_child(child)
		child.free()
	_guards.clear()
	_floaters.clear()
	_tokens.clear()
	_fired.clear()
	_combat_focus = Vector2i(-1, -1)
	_path.clear()
	_stepping = false


class Overlay extends Node2D:
	var room: IsoRoom

	func _draw() -> void:
		if room:
			room.paint_overlay(self)


class TargetRing extends Node2D:
	func _draw() -> void:
		draw_rect(Rect2(-6, -6, 12, 12), Color.html("1D1715"))
		draw_rect(Rect2(-5, -5, 10, 10), Color.html("F0D48A"))
		draw_rect(Rect2(-3, -3, 6, 6), Color.html("D04545"))
		draw_rect(Rect2(-1, -1, 2, 2), Color.html("1D1715"))
