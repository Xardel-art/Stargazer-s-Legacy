class_name PlantRules
extends RefCounted

## Gathering rules for data/plants.json.
## Respawn is a timestamp checked when a map loads. There is no live regrow timer.
## Vision uses balance.stealth (90 degree cone, short rear radius, day/night range).
## It is consulted while a gather is in progress, not on every step.
## The canopy nest has no fight of its own: unseen is the way past it.
## Night pups on the hamlet fences and the ford turtle are not spawned.


const _FACING := {
	"n": Vector2i(0, -1),
	"ne": Vector2i(1, -1),
	"e": Vector2i(1, 0),
	"se": Vector2i(1, 1),
	"s": Vector2i(0, 1),
	"sw": Vector2i(-1, 1),
	"w": Vector2i(-1, 0),
	"nw": Vector2i(-1, -1),
}

static var _doc: Dictionary = {}


static func catalog() -> Dictionary:
	if _doc.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/plants.json"))
		if typeof(parsed) == TYPE_DICTIONARY:
			_doc = parsed
	return _doc


static func plants() -> Array:
	return catalog().get("plants", [])


static func plant(plant_id: String) -> Dictionary:
	for row in plants():
		if str(row.get("id", "")) == plant_id:
			return row
	return {}


static func nodes() -> Array:
	return catalog().get("nodes", [])


static func node_by_id(node_id: String) -> Dictionary:
	for row in nodes():
		if str(row.get("id", "")) == node_id:
			return row
	return {}


static func nodes_on(map_id: String) -> Array:
	var out: Array = []
	for row in nodes():
		if str(row.get("map", "")) == map_id:
			out.append(row)
	return out


static func guardians() -> Array:
	return catalog().get("guardians", [])


static func guardian(guardian_id: String) -> Dictionary:
	for row in guardians():
		if str(row.get("id", "")) == guardian_id:
			return row
	return {}


static func guardians_on(map_id: String) -> Array:
	var out: Array = []
	for row in guardians():
		if str(row.get("map", "")) == map_id:
			out.append(row)
	return out


static func item_id(plant_id: String) -> String:
	return "plant_%s" % plant_id


static func is_plant_item(id: String) -> bool:
	if not id.begins_with("plant_"):
		return false
	return not plant(id.trim_prefix("plant_")).is_empty()


static func flat_value(id: String) -> int:
	var row := plant(id.trim_prefix("plant_")) if id.begins_with("plant_") else plant(id)
	if row.is_empty():
		return 0
	return int(row.get("value", 0))


static func nearest(map_id: String, cell: Vector2i) -> Dictionary:
	var best: Dictionary = {}
	var best_d := 99
	for row in nodes_on(map_id):
		var dist := _chebyshev(cell, Vector2i(int(row["x"]), int(row["y"])))
		if dist <= 1 and dist < best_d:
			best = row
			best_d = dist
	return best


static func is_ready(node_id: String, state: Dictionary, now_minutes: int) -> bool:
	var picked: Dictionary = _plants(state).get("picked", {})
	if not picked.has(node_id):
		return true
	return int(picked[node_id]) <= now_minutes


static func refresh_map(state: Dictionary, map_id: String) -> Dictionary:
	if state.is_empty():
		return state
	var next: Dictionary = ProgressRules._clone(state)
	_ensure(next)
	var now := _now(next)
	var picked: Dictionary = next["world"]["plants"]["picked"]
	var gone: Array = []
	for row in nodes_on(map_id):
		var node_id := str(row["id"])
		if picked.has(node_id) and int(picked[node_id]) <= now:
			gone.append(node_id)
	for node_id in gone:
		picked.erase(node_id)
	return next


static func time_open(row: Dictionary, period: String) -> bool:
	var window = row.get("time_of_day", null)
	if window == null:
		return true
	var now := period.to_lower()
	for entry in window:
		if str(entry).to_lower() == now:
			return true
	return false


static func capped(row: Dictionary, state: Dictionary, now_minutes: int) -> bool:
	var cap = row.get("daily_cap", null)
	if cap == null:
		return false
	var day := int(now_minutes / 1440)
	var daily: Dictionary = _plants(state).get("daily", {})
	var bucket = daily.get(str(row["id"]), {})
	if typeof(bucket) != TYPE_DICTIONARY or int(bucket.get("day", -1)) != day:
		return false
	return int(bucket.get("count", 0)) >= int(cap)


static func adjacent_strain(map_id: String, cell: Vector2i, state: Dictionary) -> int:
	var now := _now(state)
	var total := 0
	for row in nodes_on(map_id):
		if _chebyshev(cell, Vector2i(int(row["x"]), int(row["y"]))) > 1:
			continue
		if not is_ready(str(row["id"]), state, now):
			continue
		var flora := plant(str(row["plant_id"]))
		total += int(flora.get("strain_per_adjacent_tick", 0))
	return total


static func roll_yield(row: Dictionary, roll: int) -> int:
	var span: Array = row.get("yield", [1])
	var lo := int(span[0])
	var hi := lo
	if span.size() > 1:
		hi = int(span[1])
	if hi < lo:
		var swap := lo
		lo = hi
		hi = swap
	return lo + posmod(roll, hi - lo + 1)


static func begin_check(state: Dictionary, node: Dictionary, player: Vector2i, period: String, watchers: Array, lit: bool, balance: Dictionary) -> Dictionary:
	var flora := plant(str(node.get("plant_id", "")))
	if flora.is_empty():
		return {"ok": false, "reason": "picked"}
	var now := _now(state)
	if not is_ready(str(node.get("id", "")), state, now):
		return {"ok": false, "reason": "picked"}
	if not time_open(flora, period):
		return {"ok": false, "reason": "time"}
	if capped(flora, state, now):
		return {"ok": false, "reason": "cap"}
	if _guardian_blocks(flora, player, watchers, state.get("flags", {}), period, lit, _in_cluster(str(node.get("map", ""))), balance):
		return {"ok": false, "reason": "guarded"}
	return {"ok": true, "reason": ""}


static func finish(state: Dictionary, node: Dictionary, roll: int, balance: Dictionary) -> Dictionary:
	var flora := plant(str(node.get("plant_id", "")))
	if flora.is_empty() or not is_ready(str(node.get("id", "")), state, _now(state)):
		return {"ok": false, "reason": "picked", "state": state, "toast": ""}
	var next: Dictionary = ProgressRules._clone(state)
	_ensure(next)
	var qty := roll_yield(flora, roll)
	ImmersionRules.ensure_session(next)
	qty += int(ImmersionRules.bonuses(next["party"][0]).get("gather_qty", 0))
	WorldRules._add_item(next, item_id(str(flora["id"])), qty)
	if bool(ImmersionRules.skill_state(next["party"][0], "herbalism_foraging").get("unlocked", false)):
		ImmersionRules.field_practice(next, "herbalism_foraging")
	var gain := int(flora.get("strain_on_gather", 0))
	if gain > 0:
		_add_strain(next["party"][0], gain, balance)
	var now := _now(next)
	next["world"]["plants"]["picked"][str(node["id"])] = now + int(flora["respawn_days"]) * 1440
	var cap = flora.get("daily_cap", null)
	if cap != null:
		var day := int(now / 1440)
		var daily: Dictionary = next["world"]["plants"]["daily"]
		var bucket = daily.get(str(flora["id"]), {})
		var count := 0
		if typeof(bucket) == TYPE_DICTIONARY and int(bucket.get("day", -1)) == day:
			count = int(bucket.get("count", 0))
		daily[str(flora["id"])] = {"day": day, "count": count + 1}
	return {
		"ok": true,
		"reason": "",
		"state": next,
		"toast": "+%d %s" % [qty, str(flora["name"])],
		"qty": qty,
	}


static func sees(player: Vector2i, watcher: Dictionary, period: String, lit: bool, in_cluster: bool, balance: Dictionary) -> bool:
	var origin := Vector2i(int(watcher.get("x", 0)), int(watcher.get("y", 0)))
	var delta := player - origin
	if delta == Vector2i.ZERO:
		return true
	if _chebyshev(player, origin) > WorldRules.vision_tiles(period, lit, in_cluster, balance):
		return false
	var facing := str(watcher.get("facing", "s"))
	if _in_cone(facing, delta):
		return true
	return _in_rear(facing, delta, int(balance["stealth"]["rear_radius_tiles"]))


static func hears(player: Vector2i, watcher: Dictionary, period: String, lit: bool, in_cluster: bool, balance: Dictionary) -> bool:
	var origin := Vector2i(int(watcher.get("x", 0)), int(watcher.get("y", 0)))
	return _chebyshev(player, origin) <= WorldRules.vision_tiles(period, lit, in_cluster, balance)


static func _guardian_blocks(flora: Dictionary, player: Vector2i, watchers: Array, flags: Dictionary, period: String, lit: bool, in_cluster: bool, balance: Dictionary) -> bool:
	var guardian_id = flora.get("guardian_id", null)
	if guardian_id == null or str(guardian_id) == "":
		return false
	var guard := guardian(str(guardian_id))
	var flag := str(guard.get("defeated_flag", ""))
	if flag != "" and bool(flags.get(flag, false)):
		return false
	for watcher in watchers:
		if typeof(watcher) != TYPE_DICTIONARY:
			continue
		if str(watcher.get("guardian_id", "")) != str(guardian_id):
			continue
		if sees(player, watcher, period, lit, in_cluster, balance):
			return true
	return false


static func _add_strain(pc: Dictionary, amount: int, balance: Dictionary) -> void:
	var strain := clampi(int(pc["strain"]) + amount, 0, int(balance["strain"]["max"]))
	var tier := str(pc["rot"]["tier"])
	if strain >= int(balance["strain"]["rot_at"]):
		var rot: Dictionary = EffectRules.on_strain_100(tier, balance)
		tier = str(rot["tier"])
		strain = int(rot["strain"])
	pc["strain"] = strain
	pc["rot"]["tier"] = tier
	pc["strain_state"] = "rot" if tier != "none" else StrainModel.state_for(strain, balance)


static func _in_cluster(map_id: String) -> bool:
	if map_id == "" or not DataIndex.zones.has(map_id):
		return false
	return str(DataIndex.zone(map_id).get("density", "D0")) != "D0"


static func _plants(state: Dictionary) -> Dictionary:
	var world = state.get("world", {})
	if typeof(world) != TYPE_DICTIONARY:
		return {"picked": {}, "daily": {}}
	var plants = world.get("plants", {})
	if typeof(plants) != TYPE_DICTIONARY:
		return {"picked": {}, "daily": {}}
	return plants


static func _ensure(state: Dictionary) -> void:
	if typeof(state.get("world")) != TYPE_DICTIONARY:
		state["world"] = {}
	var world: Dictionary = state["world"]
	if typeof(world.get("plants")) != TYPE_DICTIONARY:
		world["plants"] = {"picked": {}, "daily": {}}
	var plants: Dictionary = world["plants"]
	if typeof(plants.get("picked")) != TYPE_DICTIONARY:
		plants["picked"] = {}
	if typeof(plants.get("daily")) != TYPE_DICTIONARY:
		plants["daily"] = {}


static func _now(state: Dictionary) -> int:
	var calendar = state.get("calendar", {})
	if typeof(calendar) != TYPE_DICTIONARY:
		return 0
	return int(calendar.get("total_minutes", 0))


static func _chebyshev(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


static func _in_cone(facing: String, delta: Vector2i) -> bool:
	var fwd: Vector2i = _FACING.get(facing.to_lower(), Vector2i(0, 1))
	var dot := fwd.x * delta.x + fwd.y * delta.y
	var mag_f := sqrt(float(fwd.x * fwd.x + fwd.y * fwd.y))
	var mag_d := sqrt(float(delta.x * delta.x + delta.y * delta.y))
	if mag_f <= 0.0 or mag_d <= 0.0:
		return false
	return float(dot) / (mag_f * mag_d) >= 0.70710678 - 0.001


static func _in_rear(facing: String, delta: Vector2i, radius: int) -> bool:
	var fwd: Vector2i = _FACING.get(facing.to_lower(), Vector2i.ZERO)
	var back := Vector2i(-fwd.x, -fwd.y)
	if back == Vector2i.ZERO or radius < 1:
		return false
	for step in range(1, radius + 1):
		if delta == back * step:
			return true
	return false
