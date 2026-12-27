class_name NpcScheduleController
extends Node2D

## Drives Situla NPCs from the clock. Logical posts stay deterministic for save/load.

var _boot: Node
var _actors: Dictionary = {}
var _logical: Dictionary = {}
var _last_total := -1
var _talk_id := ""
var _talk_window := ""
var _zone_id := ""


func setup(boot: Node) -> void:
	_boot = boot
	name = "NpcScheduleController"


func on_zone_entered(zone_id: String) -> void:
	_zone_id = zone_id
	_clear_actors()
	if not ScheduleRules.scheduled_zone(zone_id):
		_last_total = _now()
		return
	_snap_all()
	_last_total = _now()


func snap_now() -> void:
	if ScheduleRules.scheduled_zone(_zone_id):
		_snap_all()
	_last_total = _now()


func npc_at(cell: Vector2i) -> Dictionary:
	for npc_id in _actors.keys():
		var actor: Dictionary = _actors[npc_id]
		if not bool(actor.get("visible", false)) or not bool(actor.get("interactable", false)):
			continue
		if actor.get("tile", Vector2i(-1, -1)) == cell:
			return actor
	return {}


func npc_near(cell: Vector2i) -> Dictionary:
	var hit := npc_at(cell)
	if not hit.is_empty():
		return hit
	for delta in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN, Vector2i(-1, -1), Vector2i(1, 1)]:
		hit = npc_at(cell + delta)
		if not hit.is_empty():
			return hit
	return {}


func is_home_glyph(zone_id: String, cell: Vector2i) -> bool:
	return ScheduleRules.home_glyph_keys(zone_id).has("%d,%d" % [cell.x, cell.y])


func begin_talk(npc_id: String) -> void:
	_talk_id = npc_id
	_talk_window = ScheduleRules.window_for(ScheduleRules.minute_of_day(_now()))
	if not _actors.has(npc_id):
		return
	var actor: Dictionary = _actors[npc_id]
	actor["saved_state"] = str(actor.get("state", "IDLE"))
	actor["saved_path"] = (actor.get("path", []) as Array).duplicate()
	actor["saved_legs"] = (actor.get("legs", []) as Array).duplicate(true)
	actor["state"] = "PAUSED_TALKING"
	var host: Node2D = actor.get("host")
	if host != null and is_instance_valid(host) and _boot != null and _boot._room != null:
		var player: Vector2i = _boot._room.cell()
		var facing := IsoMath.facing_from_delta(player - actor.get("tile", player))
		_apply_look(actor, facing)
	_actors[npc_id] = actor


func end_talk() -> void:
	if _talk_id == "":
		return
	var npc_id := _talk_id
	_talk_id = ""
	if not _actors.has(npc_id):
		return
	var actor: Dictionary = _actors[npc_id]
	var now := _now()
	var window_changed := ScheduleRules.window_for(ScheduleRules.minute_of_day(now)) != _talk_window
	if ScheduleRules.clock_jumped(_last_total, now) or window_changed:
		actor["state"] = "IDLE"
		_actors[npc_id] = actor
		_plan_or_snap(npc_id, ScheduleRules.clock_jumped(_last_total, now))
		_last_total = now
		return
	var saved_path: Array = actor.get("saved_path", [])
	var saved_legs: Array = actor.get("saved_legs", [])
	if not saved_path.is_empty() or not saved_legs.is_empty() or str(actor.get("saved_state", "")) == "WALKING":
		actor["path"] = saved_path
		actor["legs"] = saved_legs
		actor["state"] = "WALKING"
		if (actor.get("path", []) as Array).is_empty():
			_resume_goal(actor)
	else:
		actor["state"] = "IDLE"
		_resume_goal(actor)
	_actors[npc_id] = actor
	_last_total = now


func talking_id() -> String:
	return _talk_id


func actor_state(npc_id: String) -> String:
	if not _actors.has(npc_id):
		return ""
	return str(_actors[npc_id].get("state", ""))


func logical_state(npc_id: String) -> Dictionary:
	return _logical.get(npc_id, {})


func tick_for_test(delta: float) -> void:
	_process(delta)


func _process(delta: float) -> void:
	if _boot == null or Game.session.is_empty():
		return
	if not ScheduleRules.scheduled_zone(_zone_id):
		return
	if _paused():
		return
	var now := _now()
	if _last_total < 0:
		_last_total = now
	elif now != _last_total:
		if ScheduleRules.clock_jumped(_last_total, now):
			_snap_all()
		elif ScheduleRules.window_for(ScheduleRules.minute_of_day(now)) != ScheduleRules.window_for(ScheduleRules.minute_of_day(_last_total)):
			_replan_window()
		_last_total = now
	_tick_actors(delta)


func _paused() -> bool:
	if Game.paused or Game.inventory_open or Game.mode == "combat":
		return true
	if _boot != null and _boot._chrome != null and str(_boot._chrome.mode) != "":
		return true
	return false


func _now() -> int:
	if Game.session.is_empty():
		return 600
	return int(Game.session.get("calendar", {}).get("total_minutes", 600))


func _snap_all() -> void:
	_clear_actors()
	_logical.clear()
	var now := _now()
	for host_id in ScheduleRules.load_doc().get("zones", {}).keys():
		for npc in ScheduleRules.zone_doc(str(host_id)).get("npcs", []):
			var npc_id := str(npc.get("npc_id", ""))
			if not ScheduleRules.npc_active(npc, Game.session):
				continue
			var state := ScheduleRules.resolve_npc_state(npc_id, now, Game.session)
			if state.is_empty():
				continue
			_logical[npc_id] = state
			if str(state.get("zone_id", "")) == _zone_id and bool(state.get("visible", false)):
				_spawn_actor(state)


func _replan_window() -> void:
	for host_id in ScheduleRules.load_doc().get("zones", {}).keys():
		for npc in ScheduleRules.zone_doc(str(host_id)).get("npcs", []):
			var npc_id := str(npc.get("npc_id", ""))
			if not ScheduleRules.npc_active(npc, Game.session):
				continue
			_plan_or_snap(npc_id, false)


func _plan_or_snap(npc_id: String, snap: bool) -> void:
	var target := ScheduleRules.resolve_npc_state(npc_id, _now(), Game.session)
	if target.is_empty():
		_despawn(npc_id)
		_logical.erase(npc_id)
		return
	var current: Dictionary = _logical.get(npc_id, target)
	if snap or (str(current.get("zone_id", "")) != _zone_id and str(target.get("zone_id", "")) != _zone_id):
		_logical[npc_id] = target
		_despawn(npc_id)
		if str(target.get("zone_id", "")) == _zone_id and bool(target.get("visible", false)):
			_spawn_actor(target)
		return
	if str(current.get("zone_id", "")) != _zone_id:
		_logical[npc_id] = target
		_despawn(npc_id)
		if str(target.get("zone_id", "")) == _zone_id and bool(target.get("visible", false)):
			_spawn_actor(target)
		return
	if not _actors.has(npc_id):
		if bool(current.get("visible", false)):
			_spawn_actor(current)
		else:
			_logical[npc_id] = target
			return
	var actor: Dictionary = _actors[npc_id]
	actor["goal"] = target
	actor["legs"] = ScheduleRules.transition_plan(npc_id, current, target)
	actor["state"] = "WALKING"
	actor["stuck"] = 0.0
	actor["window_time"] = 0.0
	actor["window_disp"] = 0.0
	actor["repathed"] = false
	_start_leg(actor)
	if _actors.has(npc_id):
		_actors[npc_id] = actor


func _resume_goal(actor: Dictionary) -> void:
	var npc_id := str(actor.get("npc_id", ""))
	var target := ScheduleRules.resolve_npc_state(npc_id, _now(), Game.session)
	if target.is_empty():
		return
	var here: Vector2i = actor.get("tile", Vector2i.ZERO)
	if str(target.get("zone_id", "")) == _zone_id and target.get("tile", here) == here:
		actor["state"] = "IDLE"
		actor["goal"] = target
		_apply_look(actor, str(target.get("facing", "se")))
		return
	var current := {
		"zone_id": _zone_id,
		"tile": here,
	}
	actor["goal"] = target
	actor["legs"] = ScheduleRules.transition_plan(npc_id, current, target)
	actor["state"] = "WALKING"
	_start_leg(actor)


func _tick_actors(delta: float) -> void:
	var ids: Array = _actors.keys()
	ids.sort()
	for npc_id in ids:
		if not _actors.has(npc_id):
			continue
		var actor: Dictionary = _actors[npc_id]
		if str(actor.get("state", "")) == "PAUSED_TALKING":
			continue
		if str(actor.get("state", "")) == "FADING_OUT" or str(actor.get("state", "")) == "FADING_IN":
			_tick_fade(actor, delta)
			if _actors.has(npc_id):
				_actors[npc_id] = actor
			continue
		if str(actor.get("state", "")) != "WALKING":
			_maybe_sidestep(actor, delta)
			if _actors.has(npc_id):
				_actors[npc_id] = actor
			continue
		_tick_walk(actor, delta, str(npc_id))
		if _actors.has(npc_id):
			_actors[npc_id] = actor


func _tick_walk(actor: Dictionary, delta: float, npc_id: String) -> void:
	var path: Array = actor.get("path", [])
	if path.is_empty():
		_arrive_leg(actor)
		return
	var nxt: Vector2i = path[0]
	var here: Vector2i = actor.get("tile", nxt)
	if _other_idle_at(nxt, npc_id):
		actor["yield"] = float(actor.get("yield", 0.0)) + delta
		if float(actor["yield"]) < 1.0:
			actor["state"] = "YIELDING"
			return
		actor["yield"] = 0.0
		actor["path"] = _route_actor(actor, actor.get("leg_goal", nxt), [nxt])
		return
	actor["state"] = "WALKING"
	var speed := float(actor.get("speed", 1.4))
	var prev_t := float(actor.get("t", 0.0))
	actor["t"] = prev_t + delta * speed
	var from_tile: Vector2i = actor.get("step_from", here)
	var host: Node2D = actor.get("host")
	if host != null and is_instance_valid(host) and _boot != null and _boot._room != null:
		var t := clampf(float(actor["t"]), 0.0, 1.0)
		var foot := IsoMath.project(lerpf(float(from_tile.x), float(nxt.x), t), lerpf(float(from_tile.y), float(nxt.y), t), 0, _boot._room.board_origin(), Balance.data)
		host.position = Vector2(roundf(foot.x), roundf(foot.y))
		_apply_look(actor, IsoMath.facing_from_delta(nxt - from_tile), true, t)
	var moved := maxf(0.0, minf(float(actor["t"]), 1.0) - prev_t)
	actor["window_time"] = float(actor.get("window_time", 0.0)) + delta
	actor["window_disp"] = float(actor.get("window_disp", 0.0)) + moved
	if float(actor.get("t", 0.0)) < 1.0:
		_check_stuck(actor, npc_id)
		return
	actor["tile"] = nxt
	actor["step_from"] = nxt
	actor["t"] = 0.0
	path.pop_front()
	actor["path"] = path
	actor["stuck"] = 0.0
	actor["window_time"] = 0.0
	actor["window_disp"] = 0.0
	if _logical.has(npc_id):
		_logical[npc_id]["tile"] = nxt
		_logical[npc_id]["zone_id"] = _zone_id
	if path.is_empty():
		_arrive_leg(actor)


func _check_stuck(actor: Dictionary, _npc_id: String) -> void:
	var defaults: Dictionary = ScheduleRules.load_doc().get("defaults", {})
	var window := float(defaults.get("stuck_repath_seconds", 1.5))
	if float(actor.get("window_time", 0.0)) < window:
		return
	var displaced := float(actor.get("window_disp", 0.0))
	actor["window_time"] = 0.0
	actor["window_disp"] = 0.0
	if displaced >= 0.1:
		actor["stuck"] = 0.0
		return
	actor["stuck"] = float(actor.get("stuck", 0.0)) + window
	if float(actor.get("stuck", 0.0)) >= float(defaults.get("stuck_snap_seconds", 3.0)):
		var goal: Dictionary = actor.get("goal", {})
		actor["state"] = "FADING_OUT"
		actor["fade"] = 0.0
		actor["fade_to"] = goal
		actor["stuck"] = 0.0
		return
	if not bool(actor.get("repathed", false)):
		actor["repathed"] = true
		actor["path"] = _route_actor(actor, actor.get("leg_goal", actor.get("tile")), [])


func _tick_fade(actor: Dictionary, delta: float) -> void:
	var fade_s := float(ScheduleRules.load_doc().get("defaults", {}).get("door_fade_seconds", 0.25))
	actor["fade"] = float(actor.get("fade", 0.0)) + delta
	var host: Node2D = actor.get("host")
	var host_ok := host != null and is_instance_valid(host)
	var t := clampf(float(actor["fade"]) / fade_s, 0.0, 1.0)
	if host_ok:
		host.modulate.a = 1.0 - t if str(actor.get("state", "")) == "FADING_OUT" else t
	if t < 1.0:
		return
	if str(actor.get("state", "")) == "FADING_OUT":
		var goal: Dictionary = actor.get("fade_to", actor.get("goal", {}))
		var npc_id := str(actor.get("npc_id", ""))
		_logical[npc_id] = goal
		if str(goal.get("zone_id", "")) != _zone_id or not bool(goal.get("visible", false)):
			_despawn(npc_id)
			return
		actor["tile"] = goal.get("tile", Vector2i(3, 5))
		actor["state"] = "FADING_IN"
		actor["fade"] = 0.0
		_place_host(actor)
		host = actor.get("host")
		if host != null and is_instance_valid(host):
			host.modulate.a = 0.0
		return
	actor["state"] = "IDLE"
	host = actor.get("host")
	if host != null and is_instance_valid(host):
		host.modulate.a = 1.0
	_apply_look(actor, str(actor.get("goal", {}).get("facing", "se")))
	if not (actor.get("legs", []) as Array).is_empty():
		actor["state"] = "WALKING"
		_arrive_leg(actor)


func _arrive_leg(actor: Dictionary) -> void:
	var legs: Array = actor.get("legs", [])
	if legs.is_empty():
		_finish_goal(actor)
		return
	var leg: Dictionary = legs.pop_front()
	actor["legs"] = legs
	var walk_to: Vector2i = leg.get("walk_to", actor.get("tile"))
	if str(leg.get("zone", _zone_id)) != _zone_id:
		actor["legs"] = [leg] + legs
		_begin_cross_fade(actor)
		return
	if actor.get("tile") != walk_to:
		actor["leg_goal"] = walk_to
		actor["path"] = _route_actor(actor, walk_to, [])
		actor["step_from"] = actor.get("tile")
		actor["t"] = 0.0
		if not (actor.get("path", []) as Array).is_empty():
			return
	if not legs.is_empty():
		var next_leg: Dictionary = legs[0]
		if str(next_leg.get("zone", "")) != _zone_id:
			_begin_cross_fade(actor)
			return
	_finish_goal(actor)


func _begin_cross_fade(actor: Dictionary) -> void:
	var legs: Array = actor.get("legs", [])
	if legs.is_empty():
		_finish_goal(actor)
		return
	var next_leg: Dictionary = legs[0]
	actor["state"] = "FADING_OUT"
	actor["fade"] = 0.0
	var goal: Dictionary = actor.get("goal", {})
	var portal := ScheduleRules.portal_between(_zone_id, str(next_leg.get("zone", "")))
	var mid := goal.duplicate(true)
	mid["zone_id"] = str(next_leg.get("zone", ""))
	if str(next_leg.get("zone", "")) == "situla":
		mid["tile"] = ScheduleRules._tile_of(portal.get("exterior_approach", [0, 0]))
	else:
		mid["tile"] = ScheduleRules._tile_of(portal.get("interior_entry", [3, 5]))
	mid["visible"] = true
	actor["fade_to"] = mid
	actor["legs"] = legs


func _finish_goal(actor: Dictionary) -> void:
	var goal: Dictionary = actor.get("goal", {})
	var npc_id := str(actor.get("npc_id", ""))
	if str(goal.get("zone_id", "")) != _zone_id or not bool(goal.get("visible", false)):
		_logical[npc_id] = goal
		_despawn(npc_id)
		return
	actor["tile"] = goal.get("tile", actor.get("tile"))
	actor["state"] = "IDLE"
	actor["path"] = []
	_logical[npc_id] = goal
	_place_host(actor)
	_apply_look(actor, str(goal.get("facing", "se")))
	_set_zzz(actor, str(goal.get("activity_tag", "")) == "sleeping")


func _start_leg(actor: Dictionary) -> void:
	_arrive_leg(actor)


func _route_actor(actor: Dictionary, goal: Vector2i, extra_solid: Array) -> Array:
	var occupied: Array[Vector2i] = []
	for other_id in _actors.keys():
		if str(other_id) == str(actor.get("npc_id", "")):
			continue
		var other: Dictionary = _actors[other_id]
		if str(other.get("state", "")) == "IDLE":
			occupied.append(other.get("tile", Vector2i.ZERO))
	for cell in extra_solid:
		occupied.append(cell)
	var waypoints: Array = []
	if _zone_id == "situla" and str(actor.get("goal", {}).get("zone_id", "")) == "situla":
		waypoints = actor.get("goal", {}).get("waypoints", [])
	var from_tile: Vector2i = actor.get("tile", goal)
	if AquariusRules.is_interior(_zone_id):
		var zone := DataIndex.zone(_zone_id)
		var w := int(zone.get("size", {}).get("w", 7))
		var h := int(zone.get("size", {}).get("h", 7))
		if goal.x < 0 or goal.y < 0 or goal.x >= w or goal.y >= h:
			goal = Vector2i(3, 5)
		if from_tile.x < 0 or from_tile.y < 0 or from_tile.x >= w or from_tile.y >= h:
			from_tile = Vector2i(3, 5)
			actor["tile"] = from_tile
	return ScheduleRules.route(_zone_id, from_tile, goal, waypoints, Game.session, occupied)


func _spawn_actor(state: Dictionary) -> void:
	if _boot == null or _boot._room == null:
		return
	var actors: Node = _boot._room.actors_root()
	if actors == null:
		return
	var npc_id := str(state.get("npc_id", ""))
	_despawn(npc_id)
	var host := Node2D.new()
	host.set_meta("kind", "person")
	host.set_meta("role", str(state.get("role", "villager")))
	host.set_meta("npc_id", npc_id)
	actors.add_child(host)
	var sprite := Sprite2D.new()
	sprite.name = "Sprite"
	NpcLook.apply(sprite, npc_id, str(state.get("role", "")), str(state.get("facing", "se")))
	host.add_child(sprite)
	var tag := Label.new()
	tag.name = "Zzz"
	tag.text = "Zzz"
	tag.visible = false
	tag.position = Vector2(-10, -52)
	host.add_child(tag)
	var actor := {
		"npc_id": npc_id,
		"role": str(state.get("role", "")),
		"display_name": str(state.get("display_name", "")),
		"tile": state.get("tile", Vector2i.ZERO),
		"visible": true,
		"interactable": bool(state.get("interactable", true)),
		"host": host,
		"state": "IDLE",
		"path": [],
		"speed": float(state.get("speed", 1.4)),
		"goal": state,
	}
	_actors[npc_id] = actor
	_place_host(actor)
	_apply_look(actor, str(state.get("facing", "se")))
	_set_zzz(actor, str(state.get("activity_tag", "")) == "sleeping")


func _place_host(actor: Dictionary) -> void:
	var host: Node2D = actor.get("host")
	if host == null or not is_instance_valid(host) or _boot == null or _boot._room == null:
		return
	var tile: Vector2i = actor.get("tile", Vector2i.ZERO)
	var foot := IsoMath.project(tile.x, tile.y, 0, _boot._room.board_origin(), Balance.data)
	host.position = Vector2(roundf(foot.x), roundf(foot.y))


func _apply_look(actor: Dictionary, facing: String, walking: bool = false, step_t: float = 0.0) -> void:
	var host: Node2D = actor.get("host")
	if host == null or not is_instance_valid(host):
		return
	var sprite := host.get_node_or_null("Sprite") as Sprite2D
	if sprite == null:
		return
	NpcLook.apply(sprite, str(actor.get("npc_id", "")), str(actor.get("role", "")), facing, walking, step_t)


func _set_zzz(actor: Dictionary, on: bool) -> void:
	var host: Node2D = actor.get("host")
	if host == null or not is_instance_valid(host):
		return
	var tag := host.get_node_or_null("Zzz") as Label
	if tag != null:
		tag.visible = on


func _maybe_sidestep(actor: Dictionary, delta: float) -> void:
	if _boot == null or _boot._room == null:
		return
	if str(actor.get("state", "")) != "IDLE":
		return
	var player: Vector2i = _boot._room.cell()
	var tile: Vector2i = actor.get("tile", Vector2i.ZERO)
	var assigned: Vector2i = actor.get("goal", {}).get("tile", tile)
	if bool(actor.get("sidestepped", false)):
		if player != assigned and player != tile:
			actor["tile"] = assigned
			actor["sidestepped"] = false
			_place_host(actor)
		return
	if player != tile:
		actor["push"] = 0.0
		return
	var near_portal := ScheduleRules.no_idle_tiles(_zone_id).has("%d,%d" % [tile.x, tile.y])
	if not near_portal:
		for delta_cell in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if ScheduleRules.is_door_or_exit(_zone_id, tile + delta_cell):
				near_portal = true
	if not near_portal:
		return
	actor["push"] = float(actor.get("push", 0.0)) + delta
	if float(actor["push"]) < 0.25:
		return
	for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var dest: Vector2i = tile + step
		if ScheduleRules.tile_walkable(_zone_id, dest, Game.session) and not ScheduleRules.no_idle_tiles(_zone_id).has("%d,%d" % [dest.x, dest.y]):
			actor["assigned"] = assigned
			actor["tile"] = dest
			actor["sidestepped"] = true
			_place_host(actor)
			actor["push"] = 0.0
			return


func _other_idle_at(cell: Vector2i, npc_id: String) -> bool:
	for other_id in _actors.keys():
		if str(other_id) == npc_id:
			continue
		var other: Dictionary = _actors[other_id]
		if other.get("tile") == cell and str(other.get("state", "")) in ["IDLE", "PAUSED_TALKING"]:
			return str(other_id) < npc_id
	return false


func _despawn(npc_id: String) -> void:
	if not _actors.has(npc_id):
		return
	var actor: Dictionary = _actors[npc_id]
	var host: Node2D = actor.get("host")
	actor["host"] = null
	_actors.erase(npc_id)
	if host != null and is_instance_valid(host):
		host.queue_free()


func _clear_actors() -> void:
	var ids: Array = _actors.keys()
	for npc_id in ids:
		_despawn(str(npc_id))
	_actors.clear()
