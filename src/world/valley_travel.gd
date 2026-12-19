class_name ValleyTravel
extends RefCounted

## 5-node Central River Valley. Roads are bidirectional. Only a graph edge can be walked.

const SHEET := Vector2(768, 432)
const LAYOUT := {
	"node_academy": Vector2(144, 216),
	"node_crossroads": Vector2(392, 216),
	"node_ford": Vector2(636, 140),
	"node_ruins": Vector2(392, 104),
	"node_verdant": Vector2(600, 324),
}


static func edge_between(graph: Dictionary, a: String, b: String) -> Dictionary:
	for edge in graph.get("edges", []):
		var row: Dictionary = edge
		var left := str(row["from"])
		var right := str(row["to"])
		if (left == a and right == b) or (left == b and right == a):
			return row
	return {}


static func can_travel(graph: Dictionary, a: String, b: String) -> bool:
	return a != b and not edge_between(graph, a, b).is_empty()


static func hours_between(graph: Dictionary, a: String, b: String) -> int:
	var edge := edge_between(graph, a, b)
	if edge.is_empty():
		return 0
	return int(edge["hours"])


static func neighbours(graph: Dictionary, node_id: String) -> Array:
	var out: Array = []
	for edge in graph.get("edges", []):
		var row: Dictionary = edge
		var left := str(row["from"])
		var right := str(row["to"])
		if left == node_id:
			out.append(right)
		elif right == node_id:
			out.append(left)
	return out


static func find_node(graph: Dictionary, node_id: String) -> Dictionary:
	for entry in graph.get("nodes", []):
		var row: Dictionary = entry
		if str(row["id"]) == node_id:
			return row
	return {}


static func zone_for(graph: Dictionary, node_id: String) -> String:
	var found := find_node(graph, node_id)
	if found.is_empty():
		return ""
	var zones: Array = found.get("zones", [])
	if zones.is_empty():
		return ""
	return str(zones[0])


static func layout_of(graph: Dictionary, node_id: String) -> Vector2:
	var layout: Dictionary = graph.get("layout", {})
	var nodes: Dictionary = layout.get("nodes", {})
	if nodes.has(node_id):
		var spot: Dictionary = nodes[node_id]
		return Vector2(float(spot["x"]), float(spot["y"]))
	return LAYOUT.get(node_id, Vector2(384, 216))


static func sheet_size(graph: Dictionary) -> Vector2:
	var layout: Dictionary = graph.get("layout", {})
	var sheet: Dictionary = layout.get("parchment", {})
	if sheet.is_empty():
		return SHEET
	return Vector2(float(sheet["w"]), float(sheet["h"]))
