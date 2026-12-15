class_name MenuModel
extends RefCounted

## Pause, settings, and confirm navigation. Drawing and saving live elsewhere.

var stack: Array = []
var index := 0
var capture_action := ""


static func _combat_open() -> bool:
	var loop := Engine.get_main_loop()
	if loop == null or not (loop is SceneTree):
		return false
	var root := (loop as SceneTree).root
	if root == null or not root.has_node("Game"):
		return false
	return str(root.get_node("Game").get("mode")) == "combat"


static func rows_for(page: String) -> Array:
	match page:
		"pause":
			var pause_rows: Array = [{"id": "resume", "kind": "button"}]
			if _combat_open():
				pause_rows.append({"id": "forfeit", "kind": "button"})
			pause_rows.append({"id": "settings", "kind": "button"})
			pause_rows.append({"id": "exit", "kind": "button"})
			return pause_rows
		"forfeit":
			return [
				{"id": "forfeit_yes", "kind": "button"},
				{"id": "forfeit_no", "kind": "button"},
			]
		"confirm":
			return [
				{"id": "quit", "kind": "button"},
				{"id": "stay", "kind": "button"},
			]
		"settings":
			return [
				{"id": "audio", "kind": "button"},
				{"id": "graphics", "kind": "button"},
				{"id": "gameplay", "kind": "button"},
				{"id": "controls", "kind": "button"},
				{"id": "back", "kind": "button"},
			]
		"audio":
			return [
				{"id": "master", "kind": "slider"},
				{"id": "music", "kind": "slider"},
				{"id": "sfx", "kind": "slider"},
				{"id": "back", "kind": "button"},
			]
		"graphics":
			return [
				{"id": "scale", "kind": "choice"},
				{"id": "fullscreen", "kind": "toggle"},
				{"id": "vsync", "kind": "toggle"},
				{"id": "back", "kind": "button"},
			]
		"gameplay":
			return [
				{"id": "walk", "kind": "choice"},
				{"id": "tooltips", "kind": "toggle"},
				{"id": "hud_scale", "kind": "choice"},
				{"id": "reduce_flash", "kind": "toggle"},
				{"id": "back", "kind": "button"},
			]
		"controls":
			var rows: Array = [{"id": "pause_key", "kind": "info"}]
			for action in SettingsStore.BIND_ACTIONS:
				rows.append({"id": action, "kind": "bind"})
			rows.append({"id": "reset_binds", "kind": "button"})
			rows.append({"id": "back", "kind": "button"})
			return rows
		_:
			return []


func is_closed() -> bool:
	return stack.is_empty()


func page() -> String:
	if stack.is_empty():
		return ""
	return str(stack[-1]["page"])


func show_stack(pages: Array) -> void:
	stack.clear()
	capture_action = ""
	for entry in pages:
		stack.append({"page": str(entry), "index": 0})
	index = 0


func esc() -> Dictionary:
	if capture_action != "":
		capture_action = ""
		return {"op": "cancel_capture"}
	if is_closed():
		show_stack(["pause"])
		return {"op": "open"}
	if stack.size() == 1:
		close()
		return {"op": "resume"}
	_pop()
	return {"op": "back"}


func close() -> void:
	stack.clear()
	index = 0
	capture_action = ""


func move(delta: int) -> void:
	if is_closed() or capture_action != "":
		return
	var count := rows_for(page()).size()
	if count == 0:
		return
	index = posmod(index + delta, count)


func nudge(direction: int) -> Dictionary:
	if is_closed() or capture_action != "":
		return {}
	var row := current_row()
	var kind := str(row.get("kind", ""))
	if kind in ["slider", "choice", "toggle"]:
		return {"op": "adjust", "page": page(), "id": str(row["id"]), "dir": direction}
	return {}


func accept() -> Dictionary:
	if is_closed() or capture_action != "":
		return {}
	var row := current_row()
	var kind := str(row.get("kind", ""))
	var id := str(row.get("id", ""))
	if kind == "info":
		return {}
	if kind in ["slider", "choice", "toggle"]:
		return {"op": "adjust", "page": page(), "id": id, "dir": 1}
	if kind == "bind":
		capture_action = id
		return {"op": "capture", "id": id}
	match id:
		"resume":
			close()
			return {"op": "resume"}
		"exit":
			_push("confirm")
			return {"op": "push", "page": "confirm"}
		"forfeit":
			_push("forfeit")
			return {"op": "push", "page": "forfeit"}
		"forfeit_no":
			_pop()
			return {"op": "back"}
		"forfeit_yes":
			close()
			return {"op": "forfeit"}
		"settings", "audio", "graphics", "gameplay", "controls":
			_push(id)
			return {"op": "push", "page": id}
		"back", "stay":
			_pop()
			return {"op": "back"}
		"quit":
			return {"op": "quit"}
		"reset_binds":
			return {"op": "reset_binds"}
	return {}


func cancel_capture() -> void:
	capture_action = ""


func take_key(code: int) -> Dictionary:
	var id := capture_action
	capture_action = ""
	if id == "":
		return {}
	return {"op": "bind", "id": id, "code": code}


func current_row() -> Dictionary:
	var rows := rows_for(page())
	if rows.is_empty():
		return {}
	index = clampi(index, 0, rows.size() - 1)
	return rows[index]


func _push(next: String) -> void:
	if not stack.is_empty():
		stack[-1]["index"] = index
	stack.append({"page": next, "index": 0})
	index = 0


func _pop() -> void:
	if stack.is_empty():
		return
	stack.pop_back()
	capture_action = ""
	if stack.is_empty():
		index = 0
	else:
		index = int(stack[-1]["index"])
