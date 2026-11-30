class_name Resistance
extends RefCounted

## Cluster Resistance and the Strain bridge. Constants come only from balance.json cluster.


static func resistance_points(con: int, mana_level: int, attribute_match: bool, active_pill: int, adaptation: int, balance: Dictionary) -> int:
	var cfg: Dictionary = balance["cluster"]["resistance"]
	var match_bonus := int(cfg["attribute_match"]) if attribute_match else 0
	var pill := clampi(active_pill, 0, int(cfg["pill_max"]))
	var adapt := clampi(adaptation, 0, int(cfg["adaptation_max"]))
	var con_part := int(con) / int(cfg["con_div"])
	var level_part := int(mana_level) / int(cfg["mana_level_div"])
	return con_part + level_part + match_bonus + pill + adapt


static func density_rank(label: String, balance: Dictionary) -> int:
	return int(balance["cluster"]["density_rank"][label])


static func gap(density_label: String, resist: int, balance: Dictionary) -> Dictionary:
	var delta := density_rank(density_label, balance) - resist
	var state := "safe"
	var key := "0"
	if delta >= 3:
		state = "lethal"
		key = "3"
	elif delta == 2:
		state = "harsh"
		key = "2"
	elif delta == 1:
		state = "pressured"
		key = "1"
	var table: Dictionary = balance["cluster"]["strain_per_turn_by_delta"]
	var strain_add := int(table[key])
	var decay_applies := true
	if delta > 0 and not bool(balance["cluster"]["decay_while_pressured_or_worse"]):
		decay_applies = false
	var chip := 0.0
	if delta >= 2:
		chip = float(balance["cluster"]["harsh_chip_max_hp_frac"])
	return {
		"delta": delta,
		"state": state,
		"strain_per_turn": strain_add,
		"decay_applies": decay_applies,
		"chip_frac": chip,
		"rapid_rot": delta >= 3,
	}
