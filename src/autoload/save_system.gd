extends Node

## Three manual slots plus slot 0 autosave. Mid-fight writes are refused.


const DIR := "user://saves"


func snapshot() -> Dictionary:
	if Game.session.is_empty():
		return {
			"version": 1,
			"year": 1017,
			"gold": Game.gold,
			"zone_id": Game.zone_id,
			"strain": Game.strain,
			"rot_stacks": Game.rot_stacks,
			"shattered": Game.shattered,
			"note": "yard seed is not a valley save",
		}
	var saved: Dictionary = SaveCodec.save_document(Game.session)
	return saved.get("save", {})


func request_save(slot: int = 0) -> bool:
	SignalBus.save_requested.emit()
	if Game.session.is_empty() or Game.mode == "combat":
		SignalBus.save_completed.emit(false)
		return false
	Game.session["slot"] = slot
	var saved: Dictionary = SaveCodec.save_document(Game.session)
	if not bool(saved.get("ok", false)):
		SignalBus.save_completed.emit(false)
		return false
	DirAccess.make_dir_recursive_absolute(DIR)
	var file := FileAccess.open("%s/slot_%d.json" % [DIR, slot], FileAccess.WRITE)
	if file == null:
		SignalBus.save_completed.emit(false)
		return false
	file.store_string(JSON.stringify(saved["save"]))
	SignalBus.save_completed.emit(true)
	return true


func request_load(slot: int) -> bool:
	var file := FileAccess.open("%s/slot_%d.json" % [DIR, slot], FileAccess.READ)
	if file == null:
		return false
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var migrated: Dictionary = SaveCodec.migrate_save(parsed)
	if not bool(migrated.get("ok", false)):
		return false
	Game.session = SaveCodec.load_document(migrated["save"])
	ImmersionRules.ensure_session(Game.session)
	Game.mode = "explore"
	return true


func migrate_save(doc: Dictionary) -> Dictionary:
	return SaveCodec.migrate_save(doc)
