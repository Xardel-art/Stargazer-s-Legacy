class_name CombatBoard
extends Node2D

## Combat-only tile outlines, move highlights, attack tints, and facing chevrons.

var fight
var room: IsoRoom
var hover := Vector2i(-1, -1)


func setup(active_fight, iso_room: IsoRoom) -> void:
	fight = active_fight
	room = iso_room
	z_index = 1
	set_process(true)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if fight == null or room == null or str(Game.mode) != "combat":
		return
	var pal: Dictionary = DataIndex.art["palette"]
	var brass := Color(str(pal["brass_hi"]))
	brass.a = 1.0
	var hi := Color(1, 0.95, 0.7, 1)
	var move_fill := Color(str(pal["brass_hi"]))
	move_fill.a = 0.28
	var attack := Color(str(pal["hp"]))
	attack.a = 0.30
	var origin: Vector2 = room.board_origin()
	for y in fight.height:
		for x in fight.width:
			var cell := Vector2i(x, y)
			if not room.can_walk(cell):
				continue
			_outline(cell, origin, brass, false)
	var player_ready: bool = fight.player_ready() and not fight.acted
	if player_ready and not fight.moved and fight.pending_skill.is_empty():
		for cell in fight.reachable(fight.units[0]):
			_fill(cell, origin, move_fill)
			_outline(cell, origin, hi, true)
	elif player_ready:
		for cell in fight.attack_tiles(fight.units[0]):
			_fill(cell, origin, attack)
	if hover.x >= 0:
		_outline(hover, origin, hi, true)
	for unit in fight.units:
		if not bool(unit["alive"]):
			continue
		_chevron(unit, origin, pal)
		if str(unit["side"]) != "player":
			_foe(unit, origin, pal)


func _outline(cell: Vector2i, origin: Vector2, color: Color, thick: bool) -> void:
	var pts := _diamond(cell, origin)
	for i in 4:
		draw_line(pts[i], pts[(i + 1) % 4], color, 1.0 if not thick else 1.0)


func _fill(cell: Vector2i, origin: Vector2, color: Color) -> void:
	draw_colored_polygon(_diamond(cell, origin), color)


func _diamond(cell: Vector2i, origin: Vector2) -> PackedVector2Array:
	var foot := IsoMath.project(cell.x, cell.y, 0, origin, Balance.data)
	return PackedVector2Array([
		Vector2(roundf(foot.x), roundf(foot.y - 8.0)),
		Vector2(roundf(foot.x + 16.0), roundf(foot.y)),
		Vector2(roundf(foot.x), roundf(foot.y + 8.0)),
		Vector2(roundf(foot.x - 16.0), roundf(foot.y)),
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


func _foe(unit: Dictionary, origin: Vector2, pal: Dictionary) -> void:
	var cell := Vector2i(int(unit["x"]), int(unit["y"]))
	var foot := IsoMath.project(cell.x, cell.y, 0, origin, Balance.data)
	var fill := Color(str(pal["power_defence"]))
	var outline := Color(str(pal["outline"]))
	var tone := fill.lightened(0.25)
	var x := roundf(foot.x)
	var y := roundf(foot.y)
	draw_rect(Rect2(x - 6, y - 20, 12, 14), outline, true)
	draw_rect(Rect2(x - 5, y - 19, 10, 12), fill, true)
	draw_rect(Rect2(x - 3, y - 16, 6, 3), tone, true)
	draw_rect(Rect2(x - 3, y - 27, 6, 6), outline, true)
	draw_rect(Rect2(x - 2, y - 26, 4, 4), tone, true)
	if str(unit.get("shield", "none")) != "none":
		draw_rect(Rect2(x + 5, y - 18, 4, 8), outline, true)
		draw_rect(Rect2(x + 6, y - 17, 2, 6), Color(str(pal["brass"])), true)
