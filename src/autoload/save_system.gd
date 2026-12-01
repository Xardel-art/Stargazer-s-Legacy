extends Node

## Milestone 1 keeps the new-game seed in memory. Disk save/load is Milestone 4.


func snapshot() -> Dictionary:
	return {
		"version": 1,
		"year": 1017,
		"gold": Game.gold,
		"zone_id": Game.zone_id,
		"strain": Game.strain,
		"rot_stacks": Game.rot_stacks,
		"shattered": Game.shattered,
		"note": "disk save arrives in milestone 4",
	}


func request_save() -> void:
	SignalBus.save_requested.emit()
	SignalBus.save_completed.emit(false)
