class_name StrainModel
extends RefCounted

## Mana Strain meter, Circuit Overload, Mana Rot latch, and the cluster bridge.
## TODO(earth_cosign): safe decay is faster with CON/INT in the Bible, but balance.json
## has no coefficient. Base decay only — do not invent a second table.
## TODO(earth_cosign): Overload HP-chip magnitude and Rot DoT magnitude are unnamed.
## This module reports the state and the stream multiplier; it does not invent those rates.


static func state_for(value: int, balance: Dictionary) -> String:
	if value >= int(balance["strain"]["rot_at"]):
		return "rot"
	if value >= int(balance["strain"]["overload_min"]):
		return "overload"
	return "safe"


static func stream_multiplier(value: int, rot_stacks: int, balance: Dictionary) -> float:
	if rot_stacks > 0 or value >= int(balance["strain"]["rot_at"]):
		return float(balance["strain"]["rot_stream_multiplier"])
	if value >= int(balance["strain"]["overload_min"]):
		return 1.0 - float(balance["strain"]["overload_stream_penalty"])
	return 1.0


static func marker_fractions(balance: Dictionary) -> Array:
	var span := float(balance["strain"]["max"])
	return [
		float(balance["strain"]["overload_min"]) / span,
		float(balance["strain"]["rot_at"]) / span,
	]


static func apply_tick(value: int, rot_stacks: int, cluster_gap, combat_spike: int, balance: Dictionary, void_active: bool = false) -> Dictionary:
	if void_active:
		return {
			"value": value,
			"rot_stacks": rot_stacks,
			"state": state_for(value, balance),
			"stream_multiplier": stream_multiplier(value, rot_stacks, balance),
			"chip_frac": 0.0,
			"rapid_rot": false,
			"immune": true,
		}
	var add := 0
	var decay := 0
	var chip := 0.0
	var rapid := false
	if cluster_gap == null:
		decay = int(balance["strain"]["safe_decay_per_turn"])
	else:
		add += int(cluster_gap["strain_per_turn"])
		if bool(cluster_gap["decay_applies"]):
			decay = int(balance["strain"]["safe_decay_per_turn"])
		chip = float(cluster_gap["chip_frac"])
		rapid = bool(cluster_gap["rapid_rot"])
	add += combat_spike
	var next := clampi(value + add + decay, int(balance["strain"]["min"]), int(balance["strain"]["max"]))
	var stacks := rot_stacks
	if next >= int(balance["strain"]["rot_at"]):
		if stacks <= 0:
			stacks = 1
		elif value >= int(balance["strain"]["rot_at"]) and add > 0:
			stacks += 1
	return {
		"value": next,
		"rot_stacks": stacks,
		"state": state_for(next, balance),
		"stream_multiplier": stream_multiplier(next, stacks, balance),
		"chip_frac": chip,
		"rapid_rot": rapid,
		"immune": false,
	}


static func apply_rest(value: int, rot_stacks: int, shattered: bool, place: String) -> Dictionary:
	# hub: Academy dorm or Hamlet inn. bed: a normal bed, which clears nothing here.
	var next_value := value
	var next_rot := rot_stacks
	var next_shattered := shattered
	if place == "hub":
		next_value = 0
		next_shattered = false
		if rot_stacks <= 1:
			next_rot = 0
	elif place == "shrine" or place == "elixir":
		next_rot = 0
	return {"value": next_value, "rot_stacks": next_rot, "shattered": next_shattered}
