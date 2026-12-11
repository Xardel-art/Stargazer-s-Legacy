class_name ValleyTravel
extends RefCounted

## 5-node Central River Valley. Roads are bidirectional. Fast travel is off:
## only a graph edge can be walked, and each walk spends that edge's hours.


static func edge_between(graph: Dictionary, a: String, b: String) -> Dictionary:
	for edge in graph["edges"]:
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
	for edge in graph["edges"]:
		var row: Dictionary = edge
		var left := str(row["from"])
		var right := str(row["to"])
		if left == node_id:
			out.append(right)
		elif right == node_id:
			out.append(left)
	return out


static func add_hours(hour: int, minute: int, amount: int) -> Dictionary:
	var total := posmod(hour * 60 + minute + amount * 60, 24 * 60)
	return {"hour": int(total / 60), "minute": total % 60}


static func find_node(graph: Dictionary, node_id: String) -> Dictionary:
	for entry in graph["nodes"]:
		var row: Dictionary = entry
		if str(row["id"]) == node_id:
			return row
	return {}


static func zone_for(graph: Dictionary, node_id: String) -> String:
	var found := find_node(graph, node_id)
	if found.is_empty():
		return ""
	var zones: Array = found["zones"]
	if zones.is_empty():
		return ""
	return str(zones[0])


static func layout_of(graph: Dictionary, node_id: String) -> Vector2:
	var nodes: Dictionary = graph["layout"]["nodes"]
	var spot: Dictionary = nodes[node_id]
	return Vector2(float(spot["x"]), float(spot["y"]))
