class_name HardWalls
extends RefCounted

## Mana Level walls at 9/19/29 and Stream walls at every *9%.
## Phase 1 can stand on level 19 and Stream 79%, and cannot pass either cap.


static func is_mana_wall(level: int, balance: Dictionary) -> bool:
	for wall in balance["walls"]["mana_levels"]:
		if int(wall) == level:
			return true
	return false


static func is_stream_wall(pct: int, balance: Dictionary) -> bool:
	if not bool(balance["walls"]["stream_mod_9"]):
		return false
	return pct >= 9 and pct % 10 == 9


static func _broken(broken: Dictionary, key: int) -> bool:
	if bool(broken.get(key, false)):
		return true
	return bool(broken.get(str(key), false))


static func can_raise_mana_level(level: int, broken: Dictionary, balance: Dictionary) -> bool:
	var cap := int(balance["phase1_caps"]["mana_level_max_implemented"])
	if level >= cap:
		return false
	if is_mana_wall(level, balance):
		return _broken(broken, level)
	return true


static func can_raise_stream(pct: int, broken: Dictionary, balance: Dictionary) -> bool:
	var cap := int(balance["phase1_caps"]["stream_pct"])
	if pct >= cap:
		return false
	if is_stream_wall(pct, balance):
		return _broken(broken, pct)
	return true
