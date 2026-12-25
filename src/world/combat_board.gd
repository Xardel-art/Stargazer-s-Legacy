class_name CombatBoard
extends Node2D

## Combat-only tile outlines, move highlights, attack tints, and facing chevrons.

var fight
var room: IsoRoom
var hover := Vector2i(-1, -1)
var _foe_sprites := {}


func setup(active_fight, iso_room: IsoRoom) -> void:
	fight = active_fight
	room = iso_room
	z_index = 8
	set_process(true)


func _process(_delta: float) -> void:
	_sync_foe_sprites()
	queue_redraw()


func _draw() -> void:
	if fight == null or room == null or str(Game.mode) != "combat":
		return
	var pal: Dictionary = DataIndex.art["palette"]
	var brass := Color(str(pal["brass_hi"]))
	var hi := Color(1, 0.98, 0.82, 1)
	var move_fill := Color(str(pal["brass_hi"]))
	move_fill.a = 0.34
	var attack := Color(str(pal["hp"]))
	attack.a = 0.30
	var origin: Vector2 = room.board_origin()
	for y in fight.height:
		for x in fight.width:
			var cell := Vector2i(x, y)
			if not room.can_walk(cell):
				continue
			_outline_open_edges(cell, origin, brass)
	var player_ready: bool = fight.player_ready() and not fight.acted
	if player_ready and not fight.moved and fight.pending_skill.is_empty():
		for cell in fight.reachable(fight.units[0]):
			_fill(cell, origin, move_fill)
			_outline_open_edges(cell, origin, hi)
	elif player_ready:
		for cell in fight.attack_tiles(fight.units[0]):
			_fill(cell, origin, attack)
	if hover.x >= 0 and room.can_walk(hover):
		_outline_open_edges(hover, origin, hi)
	for unit in fight.units:
		if not bool(unit["alive"]):
			continue
		_chevron(unit, origin, pal)
		if str(unit["side"]) != "player" and _foe_sprites.is_empty():
			_foe(unit, origin, pal)


func _outline_open_edges(cell: Vector2i, origin: Vector2, color: Color) -> void:
	var pts := _diamond(cell, origin)
	var neighbors: Array[Vector2i] = [
		Vector2i(cell.x, cell.y - 1),
		Vector2i(cell.x + 1, cell.y),
		Vector2i(cell.x, cell.y + 1),
		Vector2i(cell.x - 1, cell.y),
	]
	for i in 4:
		var next: Vector2i = neighbors[i]
		if _blocked_neighbor(next):
			continue
		_plot_line(pts[i], pts[(i + 1) % 4], color)


func _blocked_neighbor(cell: Vector2i) -> bool:
	var size: Vector2i = room.map_size()
	if cell.x < 0 or cell.y < 0 or cell.x >= size.x or cell.y >= size.y:
		return false
	return not room.can_walk(cell)


func _plot_line(a: Vector2, b: Vector2, color: Color) -> void:
	var x0 := int(round(a.x))
	var y0 := int(round(a.y))
	var x1 := int(round(b.x))
	var y1 := int(round(b.y))
	var dx := absi(x1 - x0)
	var dy := -absi(y1 - y0)
	var sx := 1 if x0 < x1 else -1
	var sy := 1 if y0 < y1 else -1
	var err := dx + dy
	while true:
		draw_rect(Rect2(x0, y0, 1, 1), color, true)
		if x0 == x1 and y0 == y1:
			break
		var e2 := 2 * err
		if e2 >= dy:
			err += dy
			x0 += sx
		if e2 <= dx:
			err += dx
			y0 += sy


func _fill(cell: Vector2i, origin: Vector2, color: Color) -> void:
	draw_colored_polygon(_diamond(cell, origin), color)


func _diamond(cell: Vector2i, origin: Vector2) -> PackedVector2Array:
	var foot := IsoMath.project(cell.x, cell.y, 0, origin, Balance.data)
	return PackedVector2Array([
		Vector2(roundf(foot.x), roundf(foot.y - 16.0)),
		Vector2(roundf(foot.x + 32.0), roundf(foot.y)),
		Vector2(roundf(foot.x), roundf(foot.y + 16.0)),
		Vector2(roundf(foot.x - 32.0), roundf(foot.y)),
	])


func _chevron(unit: Dictionary, origin: Vector2, pal: Dictionary) -> void:
	var cell := Vector2i(int(unit["x"]), int(unit["y"]))
	var foot := IsoMath.project(cell.x, cell.y, 0, origin, Balance.data)
	var face := M7Facing.vector(str(unit["facing"]))
	var tip := IsoMath.project(cell.x + face.x * 0.45, cell.y + face.y * 0.45, 0, origin, Balance.data)
	var color := Color(str(pal["brass_hi"])) if str(unit["side"]) == "player" else Color(0.62, 0.28, 0.26, 1)
	if fight.player_ready() and str(unit["side"]) == "player":
		color = Color(str(pal["brass_hi"]))
	var dir := (tip - foot).normalized()
	var left := Vector2(-dir.y, dir.x)
	var a := tip
	var b := tip - dir * 3.0 + left * 2.0
	var c := tip - dir * 3.0 - left * 2.0
	draw_line(a, b, color, 1.0)
	draw_line(a, c, color, 1.0)
	draw_line(b, c, color, 1.0)


func _sync_foe_sprites() -> void:
	if fight == null or room == null or str(Game.mode) != "combat":
		_clear_foe_sprites()
		_dress_player()
		return
	var origin: Vector2 = room.board_origin()
	var seen := {}
	for i in fight.units.size():
		var unit: Dictionary = fight.units[i]
		if str(unit["side"]) == "player" or not bool(unit["alive"]):
			continue
		var key := str(i)
		seen[key] = true
		var sprite: Sprite2D = _foe_sprites.get(key)
		if sprite == null:
			sprite = Sprite2D.new()
			sprite.centered = false
			sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sprite.z_index = 1
			add_child(sprite)
			_foe_sprites[key] = sprite
		var bandit_key := BanditLook.key_for_combat(str(Game.zone_id), i)
		var lift := 0
		if bandit_key != "":
			var wound := 0
			var frac := FigureDress.wound_frac(unit)
			if frac < 0.4:
				wound = 2
			elif frac < 0.75:
				wound = 1
			var facing := str(unit.get("facing", "sw"))
			sprite.texture = BanditLook.texture(bandit_key, BanditLook.view_for(facing), wound)
			sprite.flip_h = BanditLook.flip_for(facing)
			sprite.set_meta("modular_bandit", true)
			lift = BanditLook.foot_lift(sprite.texture)
		else:
			var path := WorldLook.combat_foe_path(str(Game.zone_id), unit)
			if not FileAccess.file_exists(path):
				continue
			sprite.texture = load(path)
			sprite.flip_h = false
		sprite.visible = true
		var foot := IsoMath.project(int(unit["x"]), int(unit["y"]), 0, origin, Balance.data)
		sprite.position = Vector2(roundf(foot.x - sprite.texture.get_width() / 2.0), roundf(foot.y - sprite.texture.get_height() + lift))
		FigureDress.dress_foe(sprite, unit)
	_dress_player()
	var doomed: Array = []
	for key in _foe_sprites.keys():
		if seen.has(key):
			continue
		doomed.append(key)
	for key in doomed:
		var sprite: Sprite2D = _foe_sprites[key]
		sprite.queue_free()
		_foe_sprites.erase(key)


func _dress_player() -> void:
	if room == null:
		return
	var dress := room.get_node_or_null("Actors/Walker/FigureDress") as FigureDress
	if dress == null:
		return
	if fight == null or str(Game.mode) != "combat" or fight.units.is_empty():
		dress.clear_unit()
		return
	dress.show_unit(fight.units[0])


func _clear_foe_sprites() -> void:
	for key in _foe_sprites.keys():
		var sprite: Sprite2D = _foe_sprites[key]
		if sprite != null:
			sprite.queue_free()
	_foe_sprites.clear()


func _foe(unit: Dictionary, origin: Vector2, pal: Dictionary) -> void:
	var cell := Vector2i(int(unit["x"]), int(unit["y"]))
	var foot := IsoMath.project(cell.x, cell.y, 0, origin, Balance.data)
	var x := roundf(foot.x)
	var y := roundf(foot.y)
	var path := WorldLook.combat_foe_path(str(Game.zone_id), unit)
	if FileAccess.file_exists(path):
		var tex: Texture2D = load(path)
		draw_texture(tex, Vector2(x - tex.get_width() / 2.0, y - tex.get_height()))
	else:
		var fill := Color(str(pal["power_defence"]))
		var outline := Color(str(pal["outline"]))
		var tone := fill.lightened(0.25)
		draw_rect(Rect2(x - 6, y - 20, 12, 14), outline, true)
		draw_rect(Rect2(x - 5, y - 19, 10, 12), fill, true)
		draw_rect(Rect2(x - 3, y - 16, 6, 3), tone, true)
		draw_rect(Rect2(x - 3, y - 27, 6, 6), outline, true)
		draw_rect(Rect2(x - 2, y - 26, 4, 4), tone, true)
		if str(unit.get("shield", "none")) != "none":
			draw_rect(Rect2(x + 5, y - 18, 4, 8), outline, true)
			draw_rect(Rect2(x + 6, y - 17, 2, 6), Color(str(pal["brass"])), true)
