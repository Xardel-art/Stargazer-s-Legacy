class_name CombatGroundGrid
extends Node2D

## Ground-layer combat diamonds. Drawn under actors, shadows, and props.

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
	var origin: Vector2 = room.board_origin()
	var move_fill := Color(0.78, 0.72, 0.52, 0.34)
	var move_edge := Color(0.62, 0.70, 0.48, 0.50)
	var attack_fill := Color(0.72, 0.38, 0.28, 0.36)
	var attack_edge := Color(0.78, 0.46, 0.28, 0.55)
	var hover_fill := Color(0.82, 0.58, 0.32, 0.38)
	var player_ready: bool = fight.player_ready() and not fight.acted
	if player_ready and not fight.moved and fight.pending_skill.is_empty():
		for cell in fight.reachable(fight.units[0]):
			_fill(cell, origin, move_fill)
			_border(cell, origin, move_edge)
	elif player_ready:
		for cell in fight.attack_tiles(fight.units[0]):
			_fill(cell, origin, attack_fill)
			_border(cell, origin, attack_edge)
	if hover.x >= 0 and room.can_walk(hover):
		_fill(hover, origin, hover_fill)
		_border(hover, origin, attack_edge)


func _fill(cell: Vector2i, origin: Vector2, color: Color) -> void:
	draw_colored_polygon(_diamond(cell, origin), color)


func _border(cell: Vector2i, origin: Vector2, color: Color) -> void:
	var pts := _diamond(cell, origin)
	for i in 4:
		draw_line(pts[i], pts[(i + 1) % 4], color, 1.0)


func _diamond(cell: Vector2i, origin: Vector2) -> PackedVector2Array:
	var foot := IsoMath.project(cell.x, cell.y, 0, origin, Balance.data)
	return PackedVector2Array([
		Vector2(roundf(foot.x), roundf(foot.y - 16.0)),
		Vector2(roundf(foot.x + 32.0), roundf(foot.y)),
		Vector2(roundf(foot.x), roundf(foot.y + 16.0)),
		Vector2(roundf(foot.x - 32.0), roundf(foot.y)),
	])
