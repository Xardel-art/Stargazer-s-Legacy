class_name OverworldMap
extends Node2D

## Parchment of the valley roads. The token walks an open edge. A sealed road does not move.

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
	var sheet := ValleyTravel.sheet_size(graph)
	_bounds = Rect2(Vector2.ZERO, sheet)
	_camera.position = IsoMath.clamp_camera(_token, _bounds, Vector2(384, 216))
	if is_inside_tree():
		_camera.make_current()
	queue_redraw()


func on_click(virtual_position: Vector2) -> void:
	if Game.paused or traveling or _camera == null or HudChrome.blocks_point(virtual_position):
		return
	var world := _camera.position + (virtual_position - Vector2(192, 108))
	var picked := _node_at(world)
	if picked == "":
		return
	if picked == node_id:
		request_enter()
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


func travel_to_node(dest: String) -> bool:
	if not _depart(dest):
		return false
	_token = _to
	traveling = false
	arrived.emit(node_id)
	return true


func _depart(dest: String) -> bool:
	var edge := ValleyTravel.edge_between(_graph, node_id, dest)
	if edge.is_empty():
		return false
	var flags: Dictionary = {}
	if not Game.session.is_empty():
		flags = Game.session.get("flags", {})
	if not WorldRules.travel_open(edge, flags):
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
	if _camera != null:
		var nxt := IsoMath.soft_follow(_camera.position, _token)
		_camera.position = IsoMath.clamp_camera(nxt, _bounds, Vector2(384, 216))
	modulate = TimeSystem.tint()
	queue_redraw()


func _draw() -> void:
	if _graph.is_empty():
		return
	var sheet := ValleyTravel.sheet_size(_graph)
	var pal: Dictionary = DataIndex.art["palette"]
	draw_rect(Rect2(Vector2.ZERO, sheet), Color(str(pal["slate"])))
	for edge in _graph.get("edges", []):
		var row: Dictionary = edge
		var a := ValleyTravel.layout_of(_graph, str(row["from"]))
		var b := ValleyTravel.layout_of(_graph, str(row["to"]))
		var open := true
		if not Game.session.is_empty():
			open = WorldRules.travel_open(row, Game.session.get("flags", {}))
		_road(a, b, open)
		var mid := (a + b) * 0.5
		PixelFont.draw(self, Vector2i(mid), "%dh" % int(row["hours"]), Color(str(pal["brass"])))
	for entry in _graph.get("nodes", []):
		var row: Dictionary = entry
		var at := ValleyTravel.layout_of(_graph, str(row["id"]))
		var here := str(row["id"]) == node_id and not traveling
		_node_mark(at, here)
		var label := str(row["display_name"])
		var origin := Vector2(at.x - float(PixelFont.width(label)) * 0.5, at.y + 10)
		PixelFont.draw(self, Vector2i(origin), label, Color(str(pal["brass_hi"])))
	_hood(_token)


func _road(a: Vector2, b: Vector2, open: bool) -> void:
	var pal: Dictionary = DataIndex.art["palette"]
	var ink := Color(str(pal["brass_dark"]))
	var line := Color(str(pal["brass"])) if open else Color(str(pal["outline"]))
	draw_line(a, b, ink, 3.0)
	draw_line(a, b, line, 1.0)


func _node_mark(at: Vector2, current: bool) -> void:
	var pal: Dictionary = DataIndex.art["palette"]
	var fill := Color(str(pal["brass_hi"])) if current else Color(str(pal["brass"]))
	var points := PackedVector2Array([
		at + Vector2(0, -7), at + Vector2(8, 0), at + Vector2(0, 7), at + Vector2(-8, 0),
	])
	draw_colored_polygon(points, Color(str(pal["outline"])))
	var inner := PackedVector2Array([
		at + Vector2(0, -5), at + Vector2(6, 0), at + Vector2(0, 5), at + Vector2(-6, 0),
	])
	draw_colored_polygon(inner, fill)


func _hood(at: Vector2) -> void:
	var pal: Dictionary = DataIndex.art["palette"]
	var x := int(at.x) - 4
	var y := int(at.y) - 14
	draw_rect(Rect2(x + 1, y, 6, 4), Color(str(pal["outline"])))
	draw_rect(Rect2(x + 2, y + 1, 4, 2), Color(str(pal["hood"])))
	draw_rect(Rect2(x, y + 4, 8, 6), Color(str(pal["outline"])))
	draw_rect(Rect2(x + 1, y + 5, 6, 4), Color(str(pal["hood_light"])))


func _node_at(world: Vector2) -> String:
	var best := ""
	var best_d := 18.0
	for entry in _graph.get("nodes", []):
		var row: Dictionary = entry
		var at := ValleyTravel.layout_of(_graph, str(row["id"]))
		var dist := at.distance_to(world)
		if dist < best_d:
			best_d = dist
			best = str(row["id"])
	return best
