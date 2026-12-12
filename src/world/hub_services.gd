class_name HubServices
extends RefCounted

## Inn, dorm, shrine, and the Clan tonic. Recovery rules are StrainModel.apply_rest.
## TODO(earth_cosign): gold prices live on the zone marker until Earth ships a price table.


static func rest(hp: int, max_hp: int, strain: int, rot_stacks: int, shattered: bool, place: String) -> Dictionary:
	var cleared: Dictionary = StrainModel.apply_rest(strain, rot_stacks, shattered, place)
	var next_hp := hp
	if place == "hub":
		next_hp = max_hp
	return {
		"hp": next_hp,
		"strain": int(cleared["value"]),
		"rot_stacks": int(cleared["rot_stacks"]),
		"shattered": bool(cleared["shattered"]),
	}


static func buy(gold: int, cost: int, pill: int, bonus: int, balance: Dictionary) -> Dictionary:
	if cost < 0 or gold < cost:
		return {"ok": false, "gold": gold, "pill": pill}
	var next := pill
	if bonus > 0:
		var cap := int(balance["cluster"]["resistance"]["pill_max"])
		next = mini(cap, pill + bonus)
	return {"ok": true, "gold": gold - cost, "pill": next}


static func tonic_bonus(item: Dictionary) -> int:
	for effect in item.get("effects", []):
		var row: Dictionary = effect
		if str(row.get("type", "")) == "cluster_resistance":
			return int(row.get("bonus", 0))
	return 0


static func tonic_minutes(item: Dictionary) -> int:
	for effect in item.get("effects", []):
		var row: Dictionary = effect
		if str(row.get("type", "")) == "cluster_resistance":
			return int(row.get("duration_minutes", 0))
	return 0
