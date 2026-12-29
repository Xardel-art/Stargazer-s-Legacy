class_name IsoRoom
extends Node2D

signal stepped(cell: Vector2i)

const NEIGHBOURS: Array[Vector2i] = [
	Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1),
	Vector2i(-1, 0), Vector2i(1, 0),
	Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1),
]

var _zone: Dictionary = {}
var _rows: PackedStringArray = PackedStringArray()
var _width := 0
var _height := 0
var _origin := Vector2.ZERO
var _blocked := {}
var _solid_cells := {}
var _tiles := {}
var _elevation := {}
var _tile := Vector2i.ZERO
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
var _bounds := Rect2()
var camera_follow := false
var hover_cell := Vector2i(-1, -1)
var hover_kind := ""
var hover_label := ""
var _hover_cue: Label
var _pointer := Vector2(-1, -1)
var _npc_solids := {}
var _outline_shader: Shader
var _sparkle_t := 0.0


func setup(zone: Dictionary) -> void:
	_zone = zone
	_width = int(zone["size"]["w"])
	_height = int(zone["size"]["h"])
	_rows = PackedStringArray(zone["rows"])
	for entry in zone["blocked"]:
		_blocked[str(entry)] = true
	_solid_cells.clear()
	_tiles = zone["tiles"]
	_elevation = zone.get("elevation", {})
	_stamp_building_footprints()
	_stamp_lamp_cells()
	var spawn: Dictionary = zone["spawn"]
	_tile = Vector2i(int(spawn["x"]), int(spawn["y"]))
	_origin = Vector2(32 + (_height - 1) * 32, 48)
	_tiles_per_second = Formulas.exploration_tiles_per_second(Balance.data) * GameSettings.walk_pace()
	_build()
	_place(1.0, _tile, _tile, _elev(_tile))
	_camera.position = IsoMath.clamp_camera(_foot(_tile, _elev(_tile)), _camera_bounds(), _view())
	if is_inside_tree():
		_camera.make_current()


func _process(delta: float) -> void:
	_update_day_night()
	_update_occlusion(delta)
	_sparkle_t += delta
	_update_pickup_sparkle()
	if Game.paused or Game.inventory_open:
		_refresh_gate_plates()
		return
	# Base rate stays in balance.json. The settings pace is presentation only.
	# Powers and Weapon Arts do not scale it.
	_tiles_per_second = Formulas.exploration_tiles_per_second(Balance.data) * GameSettings.walk_pace()
	if not _stepping:
		if _path.is_empty() and Game.mode != "combat":
			_poll_keys()
		if not _path.is_empty():
			var next: Vector2i = _path.pop_front()
			if _walkable(next):
				_begin_step(next)
	if _stepping:
		_step_t += delta * _tiles_per_second
		if _step_t >= 1.0:
			_tile = _step_to
			_stepping = false
			_step_t = 0.0
			_place(1.0, _tile, _tile, _elev(_tile))
			stepped.emit(_tile)
		else:
			_place(_step_t, _step_from, _step_to, _elev(_step_from) if _step_t < 0.5 else _elev(_step_to))
	_update_marker()
	_edge_pan(delta)
	if camera_follow:
		var nxt := IsoMath.soft_follow(_camera.position, _host.position)
		_camera.position = IsoMath.clamp_camera(nxt, _camera_bounds(), _view())
	else:
		_camera.position = IsoMath.clamp_camera(_camera.position, _camera_bounds(), _view())
	_refresh_gate_plates()


func cell() -> Vector2i:
	return _tile


func board_origin() -> Vector2:
	return _origin


func can_walk(at: Vector2i) -> bool:
	return _walkable(at)


func is_walkable(cell: Vector2i) -> bool:
	return _walkable(cell)


func actors_root() -> Node:
	return _actors()


func map_size() -> Vector2i:
	return Vector2i(_width, _height)


func tile_from_virtual(virtual_position: Vector2) -> Vector2i:
	if _camera == null:
		return Vector2i(-1, -1)
	var world := _camera.position + (virtual_position - _view() * 0.5)
	return _pick_tile(world)


func virtual_from_cell(at: Vector2i) -> Vector2:
	if _camera == null:
		return Vector2.ZERO
	var world := _foot(at, _elev(at))
	return world - _camera.position + _view() * 0.5


func set_combat_pose(at: Vector2i, facing: String) -> void:
	_path.clear()
	_stepping = false
	_tile = at
	_facing = facing
	_place(1.0, at, at, _elev(at))


func warp_to(at: Vector2i) -> void:
	_path.clear()
	_stepping = false
	_step_t = 0.0
	_tile = at
	_place(1.0, at, at, _elev(at))
	if _camera != null:
		_camera.position = IsoMath.clamp_camera(_foot(at, _elev(at)), _camera_bounds(), _view())


func char_at(at: Vector2i) -> String:
	if at.y < 0 or at.y >= _rows.size():
		return ""
	var row := _rows[at.y]
	if at.x < 0 or at.x >= row.length():
		return ""
	return row.substr(at.x, 1)


func place_markers(cells: Array) -> void:
	_npc_solids.clear()
	for entry in cells:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var role := str(entry.get("role", ""))
		var kind := str(entry.get("kind", MarkerCatalog.kind_for(role)))
		var at := Vector2i(int(entry["x"]), int(entry["y"]))
		var host := _marker_host(at, kind, role)
		if host == null:
			continue
		host.set_meta("cell_x", at.x)
		host.set_meta("cell_y", at.y)
		host.set_meta("facing", "se")
		var stem := L3Look.npc_stem(role)
		var sprite: Sprite2D
		if stem != "":
			sprite = Sprite2D.new()
			L3Look.apply(sprite, stem, "se")
		else:
			var path := WorldLook.parish_prop_path(role)
			if path == "" or not FileAccess.file_exists(path):
				path = WorldLook.person_path(role)
			if path == "" or not FileAccess.file_exists(path):
				path = L3Look.path("player", "se")
			sprite = _sprite_tex(path, false)
			if sprite.texture != null:
				sprite.position = Vector2(-sprite.texture.get_width() / 2.0, -sprite.texture.get_height())
		sprite.name = "Sprite"
		if role in ["milo", "tessa", "cinderella_child"] and not CastChibi.has_id(CastChibi.id_for_role(role)):
			sprite.scale = Vector2(0.78, 0.78)
		if role.ends_with("_fallen"):
			sprite.modulate = Color(0.78, 0.72, 0.68, 1)
		if kind == "pickup":
			sprite.scale *= 2.4
			if sprite.texture != null:
				sprite.position = Vector2(-sprite.texture.get_width() * sprite.scale.x / 2.0, -sprite.texture.get_height() * sprite.scale.y)
			_apply_outline(sprite, Color(1, 1, 1, 1))
			var spark := _sparkle_sprite()
			spark.name = "Sparkle"
			host.add_child(spark)
		var shade := _contact_shadow_sprite(14.0)
		shade.z_index = -3
		host.add_child(shade)
		host.add_child(sprite)
		if kind == "npc":
			_npc_solids["%d,%d" % [at.x, at.y]] = true


func place_foe(at: Vector2i, fill: Color, role: String, wide: bool = false) -> void:
	var host := _marker_host(at, "foe", role)
	if host == null:
		return
	host.z_index = 2
	var mark := FoeMarker.new()
	mark.setup(role, fill, wide, BanditLook.key_for_role(role))
	host.add_child(mark)


func place_trigger(at: Vector2i) -> void:
	var host := _marker_host(at, "trigger", "fight")
	if host == null:
		return
	host.z_index = -1
	var mat := _sprite_tex("res://assets/art/tilesets/tile_select.png", true)
	mat.modulate = Color(str(DataIndex.art["palette"]["hp"]))
	host.add_child(mat)


func place_banner(at: Vector2i, text: String) -> void:
	var host := _marker_host(at, "banner", "fight")
	if host == null:
		return
	host.z_index = 6
	var banner := FightBanner.new()
	banner.text = text
	host.add_child(banner)


func clear_kind(kind: String) -> void:
	var actors := _actors()
	if actors == null:
		return
	var doomed: Array = []
	for child in actors.get_children():
		if str(child.get_meta("kind", "")) == kind:
			doomed.append(child)
	for child in doomed:
		actors.remove_child(child)
		child.free()


func place_gates(cells: Array) -> void:
	for entry in cells:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var at := Vector2i(int(entry["x"]), int(entry["y"]))
		var host := _marker_host(at, "gate", str(entry.get("role", "gate")))
		if host == null:
			continue
		host.set_meta("cell_x", at.x)
		host.set_meta("cell_y", at.y)
		host.set_meta("dest", str(entry.get("dest", "")))
		host.z_index = 8
		var arrow := _exit_arrow_sprite(str(entry.get("dir", "south")))
		arrow.name = "Arrow"
		host.add_child(arrow)
		var label := str(entry.get("label", ""))
		if label != "":
			var plate := Label.new()
			plate.name = "Nameplate"
			plate.text = label
			plate.position = Vector2(-36, -52)
			plate.z_index = 9
			plate.add_theme_color_override("font_color", Color(0.92, 0.82, 0.48, 1))
			plate.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.05, 1))
			plate.add_theme_constant_override("outline_size", 4)
			plate.add_theme_font_size_override("font_size", 10)
			host.add_child(plate)
	_refresh_gate_plates()


func place_plant(at: Vector2i, node_id: String, color_hex: String, sprite_path: String, is_ready: bool) -> void:
	var host := _marker_host(at, "plant", node_id)
	if host == null:
		return
	host.z_index = 3
	var mark := PlantMarker.new()
	mark.setup(color_hex, sprite_path, is_ready)
	host.add_child(mark)


func place_guardian(at: Vector2i, guard_id: String) -> void:
	var host := _marker_host(at, "guardian", guard_id)
	if host == null:
		return
	host.z_index = 2
	var mark := FoeMarker.new()
	mark.setup(guard_id, Color.html(str(DataIndex.art["palette"]["power_speed"])), false)
	host.add_child(mark)


func set_plant_ready(node_id: String, is_ready: bool) -> void:
	var mark := _plant_marker(node_id)
	if mark == null:
		return
	mark.available = is_ready
	mark.progress = 0.0
	mark.queue_redraw()


func set_plant_progress(node_id: String, value: float) -> void:
	var mark := _plant_marker(node_id)
	if mark == null:
		return
	mark.progress = clampf(value, 0.0, 1.0)
	mark.queue_redraw()


func is_stepping() -> bool:
	return _stepping


func is_moving() -> bool:
	return _stepping or not _path.is_empty()


func clear_path() -> void:
	_path.clear()


func count_kind(kind: String) -> int:
	var actors := _actors()
	if actors == null:
		return 0
	var count := 0
	for child in actors.get_children():
		if str(child.get_meta("kind", "")) == kind:
			count += 1
	return count


func has_role(role: String) -> bool:
	var actors := _actors()
	if actors == null:
		return false
	for child in actors.get_children():
		if str(child.get_meta("role", "")) != role:
			continue
		if not child.visible:
			continue
		var sprite := child.get_node_or_null("Sprite") as Sprite2D
		if sprite != null:
			return sprite.visible and sprite.texture != null
		if child.get_child_count() < 1:
			return false
		return true
	return false


func focus() -> void:
	if _camera != null and is_inside_tree():
		_camera.make_current()


func _plant_marker(node_id: String) -> PlantMarker:
	var actors := _actors()
	if actors == null:
		return null
	for child in actors.get_children():
		if str(child.get_meta("kind", "")) != "plant":
			continue
		if str(child.get_meta("role", "")) != node_id:
			continue
		if child.get_child_count() < 1:
			return null
		return child.get_child(0) as PlantMarker
	return null


func _actors() -> Node:
	if _host == null:
		return null
	return _host.get_parent()


func _refresh_gate_plates() -> void:
	var actors := _actors()
	if actors == null or _camera == null:
		return
	for child in actors.get_children():
		if str(child.get_meta("kind", "")) != "gate":
			continue
		var plate := child.get_node_or_null("Nameplate") as Label
		if plate == null:
			continue
		plate.visible = not Game.inventory_open
		var at := Vector2i(int(child.get_meta("cell_x", 0)), int(child.get_meta("cell_y", 0)))
		var screen := virtual_from_cell(at)
		var text_w := float(plate.text.length() * 7 + 8)
		var left := screen.x - text_w * 0.5
		left = clampf(left, 8.0, 760.0 - text_w)
		plate.position = Vector2(left - screen.x, -68.0)


func _marker_host(at: Vector2i, kind: String, role: String) -> Node2D:
	var actors := _actors()
	if actors == null:
		return null
	var host := Node2D.new()
	host.position = IsoMath.project(at.x, at.y, 0, _origin, Balance.data)
	host.set_meta("kind", kind)
	host.set_meta("role", role)
	host.set_meta("cell_x", at.x)
	host.set_meta("cell_y", at.y)
	actors.add_child(host)
	return host


func queue_step(delta: Vector2i) -> void:
	var next := _tile + delta
	if _walkable(next):
		camera_follow = true
		_path = [next]


func walk_to(goal: Vector2i) -> void:
	if not _walkable(goal):
		return
	camera_follow = false
	_path = _route(goal)
	_stepping = false


func on_click(virtual_position: Vector2) -> void:
	if Game.paused or HudChrome.blocks_point(virtual_position):
		return
	var world := _camera.position + (virtual_position - _view() * 0.5)
	var goal := _pick_tile(world)
	if not _walkable(goal):
		return
	camera_follow = false
	_path = _route(goal)
	_stepping = false


func _poll_keys() -> void:
	var step := IsoMath.screen_step(
		Input.is_action_pressed("move_north"),
		Input.is_action_pressed("move_south"),
		Input.is_action_pressed("move_west"),
		Input.is_action_pressed("move_east")
	)
	if step == Vector2i.ZERO:
		return
	var next := _tile + step
	if _walkable(next):
		camera_follow = true
		_path = [next]


func pan_by(delta: Vector2) -> void:
	if _camera == null:
		return
	camera_follow = false
	_camera.position = IsoMath.clamp_camera(_camera.position + delta, _camera_bounds(), _view())


func recenter_camera() -> void:
	if _camera != null and _host != null:
		_camera.position = IsoMath.clamp_camera(_host.position, _camera_bounds(), _view())


func note_pointer(virtual_position: Vector2) -> void:
	_pointer = virtual_position


func camera_center() -> Vector2:
	if _camera == null:
		return Vector2.ZERO
	return _camera.position


func apply_edge_pan(delta: float) -> void:
	_edge_pan(delta)
	if _camera != null:
		_camera.position = IsoMath.clamp_camera(_camera.position, _camera_bounds(), _view())


func _camera_bounds() -> Rect2:
	return _bounds.grow(48.0)


func set_hover(cell: Vector2i, kind: String, label: String = "") -> void:
	hover_cell = cell
	hover_kind = kind
	hover_label = label
	_refresh_door_highlight()
	_refresh_pickup_outlines()
	_refresh_hover_cue()


func building_alpha(role: String) -> float:
	var actors := _actors()
	if actors == null:
		return 1.0
	for child in actors.get_children():
		if str(child.get_meta("kind", "")) == "building" and str(child.get_meta("role", "")) == role:
			for sub in child.get_children():
				if sub is Sprite2D:
					return (sub as Sprite2D).modulate.a
	return 1.0


func faded_building_count() -> int:
	var count := 0
	var actors := _actors()
	if actors == null:
		return 0
	for child in actors.get_children():
		var kind := str(child.get_meta("kind", ""))
		if kind not in ["building", "prop", "lamp", "world_prop"]:
			continue
		for sub in child.get_children():
			if sub is Sprite2D and (sub as Sprite2D).modulate.a < 0.9:
				count += 1
	return count


func force_occlusion() -> void:
	_update_occlusion(1.0)


func _edge_pan(delta: float) -> void:
	if _camera == null or delta <= 0.0:
		return
	if Game.paused or Game.inventory_open:
		return
	var view := _view()
	if _pointer.x < 0.0 or _pointer.y < 0.0 or _pointer.x > view.x or _pointer.y > view.y:
		return
	var margin := 20.0
	var dir := Vector2.ZERO
	if _pointer.x <= margin:
		dir.x -= 1.0
	elif _pointer.x >= view.x - margin:
		dir.x += 1.0
	if _pointer.y <= margin:
		dir.y -= 1.0
	elif _pointer.y >= view.y - margin:
		dir.y += 1.0
	if dir == Vector2.ZERO:
		return
	camera_follow = false
	var speed := 220.0
	_camera.position += dir.normalized() * speed * delta


func _update_occlusion(delta: float) -> void:
	if _host == null:
		return
	var actors := _actors()
	if actors == null:
		return
	var player_pos := _host.position
	var blend := clampf(delta * 6.0, 0.0, 1.0)
	for child in actors.get_children():
		var kind := str(child.get_meta("kind", ""))
		if kind not in ["building", "prop", "lamp", "world_prop"]:
			continue
		var sprite: Sprite2D = null
		for sub in child.get_children():
			if sub is Sprite2D:
				sprite = sub
				break
		if sprite == null or sprite.texture == null:
			continue
		var host := child as Node2D
		if host == null:
			continue
		var behind := player_pos.y < host.position.y - 2.0
		var half := float(sprite.texture.get_width()) * 0.5
		var top := host.position.y - float(sprite.texture.get_height())
		var overlaps := player_pos.x >= host.position.x - half and player_pos.x <= host.position.x + half and player_pos.y >= top and player_pos.y <= host.position.y + 8.0
		var target := 0.35 if behind and overlaps else 1.0
		sprite.modulate.a = lerpf(sprite.modulate.a, target, blend)


func _begin_step(next: Vector2i) -> void:
	_step_from = _tile
	_step_to = next
	_step_t = 0.0
	_stepping = true
	_facing = IsoMath.facing_from_delta(next - _tile)


func _place(t: float, a: Vector2i, b: Vector2i, elevation: int) -> void:
	var mx := lerpf(float(a.x), float(b.x), t)
	var my := lerpf(float(a.y), float(b.y), t)
	var foot := IsoMath.project(mx, my, elevation, _origin, Balance.data)
	_host.position = Vector2(roundf(foot.x), roundf(foot.y))
	PlayerLook.apply(_sprite, Game.session, _facing, _stepping, t)
	_bob_npcs()


func _build() -> void:
	var floors := Node2D.new()
	floors.name = "Floors"
	floors.z_index = 0
	add_child(floors)
	var zone_id := str(_zone.get("id", ""))
	if AquariusRules.is_aquarius_zone(zone_id) and not AquariusRules.is_interior(zone_id):
		var terrain := AquariusTerrain.new()
		floors.add_child(terrain)
		terrain.build(_zone, _origin, _tiles, _rows, _width, _height)
	var actors := Node2D.new()
	actors.name = "Actors"
	actors.y_sort_enabled = true
	actors.z_index = 4
	add_child(actors)
	var min_p := Vector2(INF, INF)
	var max_p := Vector2(-INF, -INF)
	for y in _height:
		var row := _rows[y]
		for x in _width:
			var ch := row.substr(x, 1)
			var kind := str(_tiles.get(ch, "stone"))
			var elev := _elev_at(x, y)
			var foot := IsoMath.project(x, y, 0, _origin, Balance.data)
			min_p.x = minf(min_p.x, foot.x - 32.0)
			min_p.y = minf(min_p.y, foot.y - 16.0)
			max_p.x = maxf(max_p.x, foot.x + 32.0)
			max_p.y = maxf(max_p.y, foot.y + 16.0)
			var aquarius_exterior := AquariusRules.is_aquarius_zone(zone_id) and not AquariusRules.is_interior(zone_id)
			if not aquarius_exterior:
				var edged := _paved_edge(zone_id, kind, x, y)
				var floor := _sprite_tex(WorldLook.floor_path(zone_id, kind, x, y, _width, _height, edged), true)
				floor.position = Vector2(roundf(foot.x), roundf(foot.y))
				floors.add_child(floor)
			if kind in ["timber", "willow", "lamp", "well", "crate"] or kind == "building":
				_place_contact_shadow(floors, foot, 18.0)
			if AquariusRules.is_interior(zone_id) and kind == "interior_wall":
				_place_interior_walls(actors, x, y, foot)
			elif kind == "wall" or kind == "timber" or kind == "willow" or kind == "boiler" or kind == "lamp" or kind == "crate" or kind == "hearth" or kind == "table" or kind == "bed" or kind == "workbench" or kind == "shelf" or kind == "barrels":
				var host := Node2D.new()
				host.position = Vector2(roundf(foot.x), roundf(foot.y - float(elev) * 32.0))
				host.set_meta("kind", "prop")
				host.set_meta("role", kind)
				host.set_meta("cell_x", x)
				host.set_meta("cell_y", y)
				var prop_path := WorldLook.prop_path(zone_id, kind, ch, x, y)
				if prop_path != "":
					var prop := _sprite_tex(prop_path, false)
					_anchor_on_tile(prop)
					host.add_child(prop)
					actors.add_child(host)
			var landmark := WorldLook.landmark_path(zone_id, kind, x)
			if landmark != "":
				var mark_host := Node2D.new()
				mark_host.position = Vector2(roundf(foot.x), roundf(foot.y - float(elev) * 32.0))
				var mark := _sprite_tex(landmark, false)
				_anchor_on_tile(mark)
				mark_host.add_child(mark)
				actors.add_child(mark_host)
	_place_streetlamps(actors)
	_place_world_props(actors)
	_bounds = Rect2(min_p, max_p - min_p)
	_place_buildings(actors)
	_host = Node2D.new()
	_host.name = "Walker"
	actors.add_child(_host)
	_marker = _sprite_tex("res://assets/art/tilesets/tile_select.png", true)
	_marker.z_index = -1
	_host.add_child(_marker)
	_sprite = Sprite2D.new()
	PlayerLook.apply(_sprite, Game.session, _facing)
	_host.add_child(_sprite)
	var contact := _contact_shadow_sprite(16.0)
	contact.z_index = -3
	_host.add_child(contact)
	var dress := FigureDress.new()
	dress.name = "FigureDress"
	_host.add_child(dress)
	var shadow := _sprite_tex("res://assets/art/tilesets/shadow.png", true)
	shadow.z_index = -2
	shadow.position = Vector2(0, 2)
	_host.add_child(shadow)
	_hover_cue = Label.new()
	_hover_cue.name = "HoverCue"
	_hover_cue.visible = false
	_hover_cue.z_index = 20
	_hover_cue.add_theme_color_override("font_color", Color(0.95, 0.84, 0.42, 1))
	_hover_cue.add_theme_font_size_override("font_size", 12)
	add_child(_hover_cue)
	_camera = Camera2D.new()
	_camera.position_smoothing_enabled = false
	add_child(_camera)


func _update_marker() -> void:
	var palette: Dictionary = DataIndex.art["palette"]
	match Game.active_power:
		"strength":
			_marker.modulate = Color.html(str(palette["power_strength"]))
		"defence":
			_marker.modulate = Color.html(str(palette["power_defence"]))
		"speed":
			_marker.modulate = Color.html(str(palette["power_speed"]))
		_:
			_marker.modulate = Color.WHITE
	if hover_kind == "door":
		_marker.visible = false
	elif hover_kind != "":
		_marker.modulate = Color(0.95, 0.82, 0.38, 1)
		_marker.visible = true


func _sprite_tex(path: String, centered: bool) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = load(path)
	sprite.centered = centered
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return sprite


func _stamp_building_footprints() -> void:
	var zone_id := str(_zone.get("id", ""))
	for row in AquariusRules.buildings_on(zone_id):
		for cell in row.get("footprint", []):
			if typeof(cell) != TYPE_ARRAY or cell.size() < 2:
				continue
			var at := Vector2i(int(cell[0]), int(cell[1]))
			if at.x == int(row.get("door_x", -1)) and at.y == int(row.get("door_y", -1)):
				continue
			_solid_cells["%d,%d" % [at.x, at.y]] = true


func _building_sort_cell(row: Dictionary) -> Vector2i:
	var best := Vector2i(int(row.get("x", 0)), int(row.get("y", 0)))
	for cell in row.get("footprint", []):
		if typeof(cell) != TYPE_ARRAY or cell.size() < 2:
			continue
		var at := Vector2i(int(cell[0]), int(cell[1]))
		if at.y > best.y or (at.y == best.y and at.x > best.x):
			best = at
	return best


func _place_interior_walls(actors: Node2D, x: int, y: int, foot: Vector2) -> void:
	# NW back edge runs down the left side; NE back edge runs along the top.
	if x == 0:
		_add_wall_sprite(actors, "res://assets/art/aquarius/interiors/interior_wall_nw.png", Vector2(foot.x - 32.0, foot.y - 75.0))
	if y == 0:
		_add_wall_sprite(actors, "res://assets/art/aquarius/interiors/interior_wall_ne.png", Vector2(foot.x - 1.0, foot.y - 16.0 - 59.0))


func _add_wall_sprite(actors: Node2D, path: String, at: Vector2) -> void:
	if not FileAccess.file_exists(path):
		return
	var host := Node2D.new()
	host.position = Vector2(roundf(at.x), roundf(at.y))
	host.z_index = -1
	var sprite := _sprite_tex(path, false)
	sprite.position = Vector2.ZERO
	host.add_child(sprite)
	actors.add_child(host)


func _place_contact_shadow(floors: Node2D, foot: Vector2, radius: float) -> void:
	var shadow := _contact_shadow_sprite(radius)
	shadow.position = Vector2(roundf(foot.x), roundf(foot.y + 2.0))
	shadow.z_index = 0
	floors.add_child(shadow)


func _contact_shadow_sprite(radius: float) -> Sprite2D:
	var image := Image.create(int(radius * 2.0), int(radius), false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var cx := radius
	var cy := radius * 0.5
	for py in image.get_height():
		for px in image.get_width():
			var dx := (float(px) - cx) / radius
			var dy := (float(py) - cy) / (radius * 0.45)
			var d := dx * dx + dy * dy
			if d <= 1.0:
				image.set_pixel(px, py, Color(0.12, 0.09, 0.06, 0.28 * (1.0 - d)))
	var sprite := Sprite2D.new()
	sprite.texture = ImageTexture.create_from_image(image)
	sprite.centered = true
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = Vector2(0, 2)
	return sprite


func _place_buildings(actors: Node2D) -> void:
	var zone_id := str(_zone.get("id", ""))
	for row in AquariusRules.buildings_on(zone_id):
		var path := str(row.get("sprite", ""))
		if path == "" or not FileAccess.file_exists(path):
			continue
		var host := Node2D.new()
		var sort_cell := _building_sort_cell(row)
		var foot := IsoMath.project(sort_cell.x, sort_cell.y, 0, _origin, Balance.data)
		host.position = Vector2(roundf(foot.x), roundf(foot.y))
		host.set_meta("kind", "building")
		host.set_meta("role", str(row.get("id", "")))
		var sprite := _sprite_tex(path, false)
		_anchor_on_tile(sprite)
		host.add_child(sprite)
		actors.add_child(host)
		var floor_layer := get_node_or_null("Floors") as Node2D
		if floor_layer != null:
			_place_contact_shadow(floor_layer, foot, 28.0)
		if sprite.texture != null:
			var top := host.position.y - float(sprite.texture.get_height())
			var half := float(sprite.texture.get_width()) * 0.5
			_bounds = _bounds.expand(Vector2(host.position.x - half, top))
			_bounds = _bounds.expand(Vector2(host.position.x + half, host.position.y + 8.0))


func _place_world_props(actors: Node2D) -> void:
	var zone_id := str(_zone.get("id", ""))
	if not AquariusRules.is_aquarius_zone(zone_id) or Game.session.is_empty():
		return
	for row in AquariusRules.extra_props(zone_id, Game.session):
		var cell := Vector2i(int(row.get("x", 0)), int(row.get("y", 0)))
		if not _walkable(cell):
			continue
		var host := Node2D.new()
		var foot := IsoMath.project(cell.x, cell.y, 0, _origin, Balance.data)
		host.position = Vector2(roundf(foot.x), roundf(foot.y))
		host.set_meta("kind", "world_prop")
		var prop := _sprite_tex(WorldLook.prop_path(zone_id, str(row.get("kind", "crate")), "C", cell.x, cell.y), false)
		_anchor_on_tile(prop)
		host.add_child(prop)
		actors.add_child(host)


func _place_streetlamps(actors: Node2D) -> void:
	var zone_id := str(_zone.get("id", ""))
	var lamps: Array = WorldLook.lamp_cells(zone_id)
	if AquariusRules.is_aquarius_zone(zone_id) and not Game.session.is_empty():
		for extra in AquariusRules.extra_lamps(zone_id, Game.session):
			lamps.append(extra)
	for cell in lamps:
		var host := Node2D.new()
		var foot := IsoMath.project(cell.x, cell.y, 0, _origin, Balance.data)
		host.position = Vector2(roundf(foot.x), roundf(foot.y))
		host.set_meta("kind", "lamp")
		var lamp := _sprite_tex(WorldLook.prop_path(zone_id, "lamp", "L", cell.x, cell.y), false)
		_anchor_on_tile(lamp)
		var shade := _contact_shadow_sprite(12.0)
		shade.z_index = -3
		host.add_child(shade)
		host.add_child(lamp)
		actors.add_child(host)
		var glow := _lamp_glow_sprite()
		glow.name = "Glow_%d_%d" % [cell.x, cell.y]
		glow.position = host.position + Vector2(0, -18)
		glow.z_index = 8
		var lights := get_node_or_null("Lights") as Node2D
		if lights == null:
			lights = Node2D.new()
			lights.name = "Lights"
			add_child(lights)
		lights.add_child(glow)
		var pool := _lamp_pool_sprite()
		pool.name = "Pool_%d_%d" % [cell.x, cell.y]
		pool.position = host.position + Vector2(0, 2)
		pool.z_index = 1
		lights.add_child(pool)
	_update_day_night()


func _stamp_lamp_cells() -> void:
	var zone_id := str(_zone.get("id", ""))
	if zone_id != "situla":
		return
	var lamps: Array = WorldLook.lamp_cells(zone_id)
	if not Game.session.is_empty():
		for extra in AquariusRules.extra_lamps(zone_id, Game.session):
			lamps.append(extra)
	for cell in lamps:
		_solid_cells["%d,%d" % [cell.x, cell.y]] = true


func _lamp_glow_sprite() -> Sprite2D:
	var radius := 104
	var image := Image.create(radius * 2, radius * 2, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var cx := float(radius)
	var cy := float(radius)
	for py in image.get_height():
		for px in image.get_width():
			var dx := (float(px) - cx) / float(radius)
			var dy := (float(py) - cy) / float(radius)
			var d := dx * dx + dy * dy
			if d <= 1.0:
				var fall := (1.0 - d) * (1.0 - d)
				image.set_pixel(px, py, Color(1.0, 0.76, 0.42, 0.65 * fall))
	var sprite := Sprite2D.new()
	sprite.texture = ImageTexture.create_from_image(image)
	sprite.centered = true
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = Vector2.ZERO
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	sprite.material = mat
	sprite.visible = false
	return sprite


func _update_day_night() -> void:
	var zone_id := str(_zone.get("id", ""))
	var exterior := bool(_zone.get("day_night", false)) and not AquariusRules.is_interior(zone_id)
	if not exterior:
		modulate = Color.WHITE
		return
	var minutes := 600
	if not Game.session.is_empty():
		minutes = posmod(int(Game.session.get("calendar", {}).get("total_minutes", 600)), 1440)
	var ambient := _situla_ambient(minutes)
	modulate = Color.WHITE
	var floors := get_node_or_null("Floors") as CanvasItem
	var actors_node := get_node_or_null("Actors") as CanvasItem
	if floors != null:
		floors.modulate = ambient
	if actors_node != null:
		actors_node.modulate = ambient
	var glow_on := minutes >= 17 * 60 or minutes < 6 * 60 + 30
	var lights := get_node_or_null("Lights")
	if lights != null:
		for child in lights.get_children():
			if child is CanvasItem:
				(child as CanvasItem).visible = glow_on
	var terrain := get_node_or_null("Floors/AquariusTerrain")
	if terrain != null:
		var canvas := terrain.get_node_or_null("TerrainCanvas") as Sprite2D
		if canvas != null and canvas.material is ShaderMaterial:
			(canvas.material as ShaderMaterial).set_shader_parameter("ambient_tint", ambient)


func _situla_ambient(minutes: int) -> Color:
	if minutes >= 360 and minutes < 480:
		return Color(0.95, 0.88, 0.84)
	if minutes >= 480 and minutes < 1020:
		return Color(1, 1, 1)
	if minutes >= 1020 and minutes < 1230:
		return Color(0.76, 0.68, 0.78)
	return Color(0.42, 0.48, 0.68)


func _anchor_on_tile(sprite: Sprite2D) -> void:
	if sprite.texture == null:
		sprite.position = Vector2(-32, -80)
		return
	sprite.position = Vector2(-sprite.texture.get_width() / 2.0, -sprite.texture.get_height())


func _foot(cell: Vector2i, elevation: int) -> Vector2:
	return IsoMath.project(cell.x, cell.y, elevation, _origin, Balance.data)


func _elev(cell: Vector2i) -> int:
	return _elev_at(cell.x, cell.y)


func _paved_edge(zone_id: String, kind: String, x: int, y: int) -> bool:
	if kind in ["wall", "timber", "boiler", "lamp", "crate", "vent", "dais"]:
		return false
	var here := WorldLook.floor_path(zone_id, kind, x, y, _width, _height, false)
	if not (here.contains("tile_stone") or here.contains("tile_cobble") or here.contains("tile_yard")):
		return false
	for delta in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var nx: int = x + delta.x
		var ny: int = y + delta.y
		if nx < 0 or ny < 0 or nx >= _width or ny >= _height:
			continue
		var nkind := str(_tiles.get(char_at(Vector2i(nx, ny)), "stone"))
		var there := WorldLook.floor_path(zone_id, nkind, nx, ny, _width, _height, false)
		if there.contains("tile_grass") or there.contains("tile_forest"):
			return true
	return false


func _view() -> Vector2:
	return Vector2(int(Balance.data["camera"]["virtual_width"]), int(Balance.data["camera"]["virtual_height"]))


func _elev_at(x: int, y: int) -> int:
	if y < 0 or y >= _height or x < 0 or x >= _width:
		return 0
	return int(_elevation.get(_rows[y].substr(x, 1), 0))


func _walkable(cell: Vector2i) -> bool:
	if cell.x < 0 or cell.y < 0 or cell.x >= _width or cell.y >= _height:
		return false
	if _solid_cells.has("%d,%d" % [cell.x, cell.y]):
		return false
	if _npc_solids.has("%d,%d" % [cell.x, cell.y]):
		return false
	return not _blocked.has(_rows[cell.y].substr(cell.x, 1))


func _pick_tile(world: Vector2) -> Vector2i:
	var guess := IsoMath.tile_at(world, _origin, Balance.data)
	var best := guess
	var best_d := 1000.0
	for y in range(guess.y - 2, guess.y + 3):
		for x in range(guess.x - 2, guess.x + 3):
			var elev := _elev_at(x, y)
			var foot := IsoMath.project(x, y, elev, _origin, Balance.data)
			var dx := absf(world.x - foot.x) / 32.0
			var dy := absf(world.y - foot.y) / 16.0
			var diamond := dx + dy
			if diamond <= 1.0 and diamond < best_d:
				best_d = diamond
				best = Vector2i(x, y)
	return best


func _route(goal: Vector2i) -> Array[Vector2i]:
	if goal == _tile:
		return []
	var queue: Array[Vector2i] = [_tile]
	var came := {}
	var head := 0
	while head < queue.size():
		var current := queue[head]
		head += 1
		if current == goal:
			break
		for delta in NEIGHBOURS:
			var nxt: Vector2i = current + delta
			if not _walkable(nxt) or came.has(nxt) or nxt == _tile:
				continue
			came[nxt] = current
			queue.append(nxt)
	if not came.has(goal):
		return []
	var out: Array[Vector2i] = []
	var cursor := goal
	while cursor != _tile:
		out.append(cursor)
		cursor = came[cursor]
	out.reverse()
	return out


func marker_at(cell: Vector2i) -> Dictionary:
	var actors := _actors()
	if actors == null:
		return {}
	for child in actors.get_children():
		if int(child.get_meta("cell_x", -99)) != cell.x or int(child.get_meta("cell_y", -99)) != cell.y:
			continue
		var kind := str(child.get_meta("kind", ""))
		if kind not in ["npc", "pickup", "scenery", "person", "gate"]:
			continue
		if not child.visible:
			continue
		var sprite := child.get_node_or_null("Sprite") as CanvasItem
		if sprite != null and not sprite.visible:
			continue
		return {
			"role": str(child.get_meta("role", "")),
			"kind": kind if kind != "person" else MarkerCatalog.kind_for(str(child.get_meta("role", ""))),
			"visible": true,
			"cell": cell,
		}
	return {}


func set_extra_solids(cells: Array) -> void:
	for key in _npc_solids.keys():
		if str(key).begins_with("live:"):
			_npc_solids.erase(key)
	for cell in cells:
		if cell is Vector2i:
			_npc_solids["%d,%d" % [cell.x, cell.y]] = true


func faded_prop_count() -> int:
	return faded_building_count()


func terrain_ambient() -> Color:
	var terrain := get_node_or_null("Floors/AquariusTerrain")
	if terrain == null:
		return Color.WHITE
	var canvas := terrain.get_node_or_null("TerrainCanvas") as Sprite2D
	if canvas == null or not (canvas.material is ShaderMaterial):
		return Color.WHITE
	var tint = (canvas.material as ShaderMaterial).get_shader_parameter("ambient_tint")
	if tint is Color:
		return tint
	return Color.WHITE


func lamp_pool_count() -> int:
	var lights := get_node_or_null("Lights")
	if lights == null:
		return 0
	var count := 0
	for child in lights.get_children():
		if str(child.name).begins_with("Pool_") and child is CanvasItem and (child as CanvasItem).visible:
			count += 1
	return count


func door_highlight_on() -> bool:
	var actors := _actors()
	if actors == null:
		return false
	for child in actors.get_children():
		if str(child.get_meta("kind", "")) != "building":
			continue
		var sprite := child.get_node_or_null("Sprite") as Sprite2D
		if sprite == null:
			for sub in child.get_children():
				if sub is Sprite2D:
					sprite = sub
					break
		if sprite != null and sprite.modulate.r > 1.05:
			return true
	return false


func pickup_outline_color(role: String) -> Color:
	var actors := _actors()
	if actors == null:
		return Color.WHITE
	for child in actors.get_children():
		if str(child.get_meta("role", "")) != role:
			continue
		var sprite := child.get_node_or_null("Sprite") as Sprite2D
		if sprite != null and sprite.material is ShaderMaterial:
			var col = (sprite.material as ShaderMaterial).get_shader_parameter("outline_color")
			if col is Color:
				return col
	return Color.WHITE


func _apply_outline(sprite: Sprite2D, color: Color) -> void:
	if _outline_shader == null:
		_outline_shader = load("res://src/render/sprite_outline.gdshader")
	var mat := ShaderMaterial.new()
	mat.shader = _outline_shader
	mat.set_shader_parameter("outline_color", color)
	sprite.material = mat


func _sparkle_sprite() -> Sprite2D:
	var image := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	for p in [Vector2i(3, 0), Vector2i(4, 0), Vector2i(3, 7), Vector2i(4, 7), Vector2i(0, 3), Vector2i(0, 4), Vector2i(7, 3), Vector2i(7, 4), Vector2i(3, 3), Vector2i(4, 4)]:
		image.set_pixel(p.x, p.y, Color(1.0, 0.94, 0.62, 0.95))
	var sprite := Sprite2D.new()
	sprite.texture = ImageTexture.create_from_image(image)
	sprite.centered = true
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = Vector2(10, -28)
	sprite.z_index = 4
	return sprite


func _exit_arrow_sprite(dir: String) -> Sprite2D:
	var image := Image.create(18, 14, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var brass := Color(0.86, 0.72, 0.34, 1)
	for y in 14:
		for x in 18:
			var tip := 17 - y if dir in ["east", "south"] else y
			if dir in ["north", "south"]:
				if abs(x - 9) <= int((13 - y) / 2.0) and y >= 2:
					image.set_pixel(x, y if dir == "south" else 13 - y, brass)
			else:
				if abs(y - 7) <= int((16 - x) / 2.0) and x >= 2:
					image.set_pixel(x if dir == "east" else 17 - x, y, brass)
			if tip < -1:
				pass
	var sprite := Sprite2D.new()
	sprite.texture = ImageTexture.create_from_image(image)
	sprite.centered = true
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = Vector2(0, -10)
	return sprite


func _lamp_pool_sprite() -> Sprite2D:
	var radius := 72
	var image := Image.create(radius * 2, radius, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var cx := float(radius)
	var cy := float(radius) * 0.5
	for py in image.get_height():
		for px in image.get_width():
			var dx := (float(px) - cx) / float(radius)
			var dy := (float(py) - cy) / (float(radius) * 0.45)
			var d := dx * dx + dy * dy
			if d <= 1.0:
				var fall := (1.0 - d) * (1.0 - d)
				image.set_pixel(px, py, Color(1.0, 0.74, 0.38, 0.42 * fall))
	var sprite := Sprite2D.new()
	sprite.texture = ImageTexture.create_from_image(image)
	sprite.centered = true
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	sprite.material = mat
	sprite.visible = false
	return sprite


func _update_pickup_sparkle() -> void:
	var actors := _actors()
	if actors == null:
		return
	var pulse := 0.55 + 0.45 * absf(sin(_sparkle_t * 4.0))
	for child in actors.get_children():
		var spark := child.get_node_or_null("Sparkle") as CanvasItem
		if spark != null:
			spark.modulate.a = pulse


func _refresh_hover_cue() -> void:
	if _hover_cue == null:
		return
	if hover_kind == "door" and hover_label != "":
		var foot := IsoMath.project(hover_cell.x, hover_cell.y, 0, _origin, Balance.data)
		_hover_cue.text = hover_label
		_hover_cue.position = Vector2(roundf(foot.x - 16.0), roundf(foot.y - 52.0))
		_hover_cue.visible = true
	else:
		_hover_cue.visible = false


func _refresh_door_highlight() -> void:
	var actors := _actors()
	if actors == null:
		return
	var zone_id := str(_zone.get("id", ""))
	var door := AquariusRules.building_at_door(zone_id, hover_cell) if hover_kind == "door" else {}
	var want := str(door.get("id", ""))
	for child in actors.get_children():
		if str(child.get_meta("kind", "")) != "building":
			continue
		var sprite: Sprite2D = null
		for sub in child.get_children():
			if sub is Sprite2D:
				sprite = sub
				break
		if sprite == null:
			continue
		if want != "" and str(child.get_meta("role", "")) == want:
			sprite.modulate = Color(1.18, 1.08, 0.72, sprite.modulate.a)
		else:
			sprite.modulate = Color(1, 1, 1, sprite.modulate.a)


func _refresh_pickup_outlines() -> void:
	var actors := _actors()
	if actors == null or Game.session.is_empty():
		return
	var zone_id := str(Game.session["location"]["zone_id"])
	for child in actors.get_children():
		if str(child.get_meta("kind", "")) != "pickup":
			continue
		var sprite := child.get_node_or_null("Sprite") as Sprite2D
		if sprite == null:
			continue
		var at := Vector2i(int(child.get_meta("cell_x", -1)), int(child.get_meta("cell_y", -1)))
		var near := absi(at.x - _tile.x) + absi(at.y - _tile.y) <= 1 or hover_cell == at
		var state := InteractRules.outline_state(Game.session, str(child.get_meta("role", "")), zone_id, near)
		var color := Color(1, 1, 1, 1)
		if state == "green":
			color = Color(0.32, 0.86, 0.38, 1)
		elif state == "red":
			color = Color(0.86, 0.22, 0.18, 1)
		_apply_outline(sprite, color)


func _bob_npcs() -> void:
	var actors := _actors()
	if actors == null:
		return
	for child in actors.get_children():
		if str(child.get_meta("kind", "")) != "npc":
			continue
		var sprite := child.get_node_or_null("Sprite") as Sprite2D
		if sprite == null:
			continue
		var facing := str(child.get_meta("facing", "se"))
		var stem := L3Look.npc_stem(str(child.get_meta("role", "")))
		if stem != "":
			L3Look.apply(sprite, stem, facing, false, 0.0)
		sprite.offset = Vector2.ZERO
