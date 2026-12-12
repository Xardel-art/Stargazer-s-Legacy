class_name EncounterStub
extends RefCounted

## Alert starts an encounter. Milestone 2 fires the signal and a banner only.
## The ATB scene arrives in Milestone 3.


static func should_fire(previous: String, current: String) -> bool:
	return current == "alert" and previous != "alert"


static func fire(zone_id: String, encounter_id: String) -> void:
	var bus := Engine.get_main_loop().root.get_node("SignalBus") as Node
	bus.emit_signal("combat_started", zone_id, encounter_id)
