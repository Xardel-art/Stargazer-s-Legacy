class_name Inventory
extends RefCounted

## Carried stacks. Effects come from item JSON. Gold stays a separate counter.


static func qty(stacks: Array, item_id: String) -> int:
	for entry in stacks:
		var row: Dictionary = entry
		if str(row["id"]) == item_id:
			return int(row["qty"])
	return 0


static func add(stacks: Array, item_id: String, amount: int, limit: int) -> Array:
	var next: Array = stacks.duplicate(true)
	if amount <= 0:
		return next
	for row in next:
		if str(row["id"]) == item_id:
			row["qty"] = mini(limit, int(row["qty"]) + amount)
			return next
	next.append({"id": item_id, "qty": mini(limit, amount)})
	return next


static func take(stacks: Array, item_id: String, amount: int) -> Dictionary:
	var next: Array = stacks.duplicate(true)
	for i in next.size():
		var row: Dictionary = next[i]
		if str(row["id"]) != item_id:
			continue
		if int(row["qty"]) < amount:
			return {"ok": false, "stacks": stacks}
		row["qty"] = int(row["qty"]) - amount
		if int(row["qty"]) <= 0:
			next.remove_at(i)
		return {"ok": true, "stacks": next}
	return {"ok": false, "stacks": stacks}


static func apply(item: Dictionary, vitals: Dictionary, balance: Dictionary) -> Dictionary:
	var hp := int(vitals["hp"])
	var max_hp := int(vitals["max_hp"])
	var pill := int(vitals.get("pill", 0))
	var learned := bool(vitals.get("learned", false))
	var minutes := 0
	for effect in item.get("effects", []):
		var row: Dictionary = effect
		var kind := str(row.get("type", ""))
		if kind == "heal":
			hp = mini(max_hp, hp + int(row.get("amount", 0)))
		elif kind == "cluster_resistance":
			var cap := int(balance["cluster"]["resistance"]["pill_max"])
			pill = mini(cap, pill + int(row.get("bonus", 0)))
			minutes = int(row.get("duration_minutes", 0))
		elif kind == "learn_method":
			learned = true
	return {"hp": hp, "pill": pill, "minutes": minutes, "learned": learned}


static func on_key(open: bool, key: String) -> Dictionary:
	if key == "toggle":
		return {"open": not open, "op": "close" if open else "open"}
	if key == "cancel":
		if open:
			return {"open": false, "op": "close"}
		return {"open": false, "op": "pass"}
	if not open:
		return {"open": false, "op": "pass"}
	return {"open": true, "op": key}
