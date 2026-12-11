class_name OverworldMap
extends Node2D

## Parchment of the 5 Central River Valley nodes. The token walks edges.
## Fast travel is refused: a node with no shared edge does not move.

signal arrived(node_id: String)
signal enter_requested(node_id: String)
signal rejected

var node_id := ""
var travel_from := ""
var traveling := false

var _graph: Dictionary = {}
var _camera: Camera2D
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _travel_t := 0.0
var _token := Vector2.ZERO
var _bounds := Rect2(0, 0, 384, 216)


func setup(graph: Dictionary, start_id: String) -> void:
	_graph = graph
	node_id = start_id
	_token = ValleyTravel.layout_of(graph, start_id)
	traveling = false
	if _camera == null:
		_camera = Camera2D.new()
		_camera.name = "OverworldCamera"
		add_child(_camera)
	var sheet: Dictionary = graph["layout"]["parchment"]
	_bounds = Rect2(0, 0, float(sheet["w"]), float(sheet["h"]))
	_snap()
	queue_redraw()


func on_click(virtual_position: Vector2) -> void:
	if Game.paused or traveling or HudChrome.blocks_point(virtual_position):
		return
	var world := _camera.position + (virtual_position - Vector2(192, 108))
	var picked := _node_at(world)
	if picked == "" or picked == node_id:
		return
	if not _depart(picked):
		rejected.emit()


func try_move(step: Vector2i) -> bool:
	if traveling or step == Vector2i.ZERO:
		return false
	var best := ""
	var best_dot := 0.15
	var here := ValleyTravel.layout_of(_graph, node_id)
	for other in ValleyTravel.neighbours(_graph, node_id):
		var there := ValleyTravel.layout_of(_graph, str(other))
		var delta := there - here
		if delta.length() < 1.0:
			continue
		var dot := Vector2(step).dot(delta.normalized())
		if dot > best_dot:
			best_dot = dot
			best = str(other)
	if best == "":
		return false
	return _depart(best)


func request_enter() -> void:
	if traveling:
		return
	enter_requested.emit(node_id)


func _depart(dest: String) -> bool:
	if not ValleyTravel.can_travel(_graph, node_id, dest):
		return false
	travel_from = node_id
	_from = ValleyTravel.layout_of(_graph, node_id)
	_to = ValleyTravel.layout_of(_graph, dest)
	_travel_t = 0.0
	traveling = true
	node_id = dest
	return true


func _process(delta: float) -> void:
	if Game.paused:
		return
	if traveling:
		_travel_t += delta / 1.6
		if _travel_t >= 1.0:
			_token = _to
			traveling = false
			arrived.emit(node_id)
		else:
			_token = _from.lerp(_to, _travel_t)
	var nxt := IsoMath.soft_follow(_camera.position, _token)
	_camera.position = IsoMath.clamp_camera(nxt, _bounds, Vector2(384, 216))
	modulate = TimeSystem.tint()
	queue_redraw()


func _draw() -> void:
	var sheet: Dictionary = _graph["layout"]["parchment"]
	draw_rect(Rect2(0, 0, float(sheet["w"]), float(sheet["h"])), Color.html("1A140F"))
	for edge in _graph["edges"]:
		var row: Dictionary = edge
		var a := ValleyTravel.layout_of(_graph, str(row["from"]))
		var b := ValleyTravel.layout_of(_graph, str(row["to"]))
		_road(a, b)
		var delta := b - a
		var side := Vector2.ZERO
		if delta.length() > 1.0:
			side = Vector2(-delta.y, delta.x).normalized() * 10.0
			if side.y > 0.0:
				side = -side
		var mid := (a + b) * 0.5 + side
		PixelFont.draw(self, Vector2i(mid), "%dh" % int(row["hours"]), Color.html("C6A15A"))
	for entry in _graph["nodes"]:
		var row: Dictionary = entry
		var at := ValleyTravel.layout_of(_graph, str(row["id"]))
		var here := str(row["id"]) == node_id and not traveling
		_node_mark(at, here)
		_label(at, str(row["display_name"]))
	_hood(_token)


func _road(a: Vector2, b: Vector2) -> void:
	draw_line(a, b, Color.html("7A5A28"), 3.0)
	draw_line(a, b, Color.html("C6A15A"), 1.0)


func _node_mark(at: Vector2, current: bool) -> void:
	var fill := Color.html("F0D48A") if current else Color.html("C6A15A")
	var points := PackedVector2Array([
		at + Vector2(0, -7), at + Vector2(8, 0), at + Vector2(0, 7), at + Vector2(-8, 0),
	])
	draw_colored_polygon(points, Color.html("1D1715"))
	var inner := PackedVector2Array([
		at + Vector2(0, -5), at + Vector2(6, 0), at + Vector2(0, 5), at + Vector2(-6, 0),
	])
	draw_colored_polygon(inner, fill)


func _label(at: Vector2, text: String) -> void:
	var origin := Vector2(at.x - float(PixelFont.width(text)) * 0.5, at.y + 10)
	if at.y >= 140:
		origin.y = at.y - 18
	PixelFont.draw(self, Vector2i(origin), text, Color.html("F0D48A"))


func _hood(at: Vector2) -> void:
	var x := int(at.x) - 4
	var y := int(at.y) - 14
	draw_rect(Rect2(x + 1, y, 6, 4), Color.html("1D1715"))
	draw_rect(Rect2(x + 2, y + 1, 4, 2), Color.html("243868"))
	draw_rect(Rect2(x, y + 4, 8, 6), Color.html("1D1715"))
	draw_rect(Rect2(x + 1, y + 5, 6, 4), Color.html("4E70BA"))
	draw_rect(Rect2(x + 5, y + 2, 2, 2), Color.html("3EC8E0"))


func _node_at(world: Vector2) -> String:
	var best := ""
	var best_d := 18.0
	for entry in _graph["nodes"]:
		var row: Dictionary = entry
		var at := ValleyTravel.layout_of(_graph, str(row["id"]))
		var dist := at.distance_to(world)
		if dist < best_d:
			best_d = dist
			best = str(row["id"])
	return best


func _snap() -> void:
	_camera.position = IsoMath.clamp_camera(_token, _bounds, Vector2(384, 216))
	_camera.make_current()
