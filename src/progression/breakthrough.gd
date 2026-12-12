class_name Breakthrough
extends RefCounted

## Lv 9 and Stream *9% trials. XP cannot cross a wall.
## TODO(earth_cosign): Bible section 9 leaves Breakthrough odds to a later balance pass.
## The chance uses only CON, INT, and LUK against the wall. No second odds table.


static func chance(con: int, intel: int, luk: int, wall: int) -> float:
	if wall <= 0:
		return 0.0
	return clampf(float(con + intel + luk) / float(wall * 4), 0.05, 0.85)


static func attempt(stats: Dictionary, wall: int, roll: float, strain: int, rot_stacks: int, balance: Dictionary) -> Dictionary:
	var odds := chance(int(stats["con"]), int(stats["int"]), int(stats["luk"]), wall)
	var success := roll < odds
	var spike := 0
	if not success:
		spike = int(balance["strain"]["over_tier_per_turn"][0])
	elif strain >= int(balance["strain"]["overload_min"]):
		spike = int(balance["strain"]["over_tier_per_turn"][1])
	var tick: Dictionary = StrainModel.apply_tick(strain, rot_stacks, null, spike, balance)
	return {
		"success": success,
		"chance": odds,
		"strain": int(tick["value"]),
		"rot_stacks": int(tick["rot_stacks"]),
		"state": str(tick["state"]),
		"warning": "Strain may rise. Rot risk if the trial fails.",
	}


static func grant_levels(level: int, steps: int, broken: Dictionary, balance: Dictionary) -> int:
	var next := level
	for _i in steps:
		if not HardWalls.can_raise_mana_level(next, broken, balance):
			break
		next += 1
	return next


static func grant_stream(pct: int, steps: int, broken: Dictionary, balance: Dictionary) -> int:
	var next := pct
	for _i in steps:
		if not HardWalls.can_raise_stream(next, broken, balance):
			break
		next += 1
	return next
