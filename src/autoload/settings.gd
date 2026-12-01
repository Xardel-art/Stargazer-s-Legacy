extends Node

## Loads and applies user://settings.cfg. Window changes are skipped when headless.

const PATH := "user://settings.cfg"

var data: Dictionary = {}


func _init() -> void:
	data = SettingsStore.defaults()


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		data = SettingsStore.read_from(cfg)
	apply_all()
	call_deferred("apply_graphics")


func save() -> void:
	var cfg := ConfigFile.new()
	SettingsStore.write_to(cfg, data)
	cfg.save(PATH)


func apply_all() -> void:
	_apply_audio()
	apply_graphics()
	_apply_controls()


func nudge(page: String, id: String, direction: int) -> void:
	SettingsStore.nudge(data, page, id, direction)
	save()
	apply_all()


func set_audio_ratio(id: String, ratio: float) -> void:
	SettingsStore.set_audio_percent(data, id, int(round(clampf(ratio, 0.0, 1.0) * 100.0)))
	save()
	_apply_audio()


func assign_binding(action: String, code: int) -> void:
	SettingsStore.assign_binding(data, action, code)
	save()
	_apply_controls()


func reset_bindings() -> void:
	data["controls"] = SettingsStore.default_bindings()
	save()
	_apply_controls()


func chosen_scale() -> int:
	if not data.has("graphics"):
		return 4
	return int(data["graphics"]["scale"])


func hud_scale() -> int:
	if not data.has("gameplay"):
		return 1
	return int(data["gameplay"]["hud_scale"])


func tooltips_enabled() -> bool:
	return bool(data.get("gameplay", {}).get("tooltips", true))


func walk_pace() -> float:
	if not data.has("gameplay"):
		return 1.0
	return SettingsStore.pace(str(data["gameplay"]["walk"]))


func apply_graphics() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var vsync := DisplayServer.VSYNC_ENABLED if bool(data["graphics"]["vsync"]) else DisplayServer.VSYNC_DISABLED
	DisplayServer.window_set_vsync_mode(vsync)
	var scale := int(data["graphics"]["scale"])
	var vw := int(Balance.data["camera"]["virtual_width"])
	var vh := int(Balance.data["camera"]["virtual_height"])
	if bool(data["graphics"]["fullscreen"]):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		var size := Vector2i(vw * scale, vh * scale)
		DisplayServer.window_set_size(size)
		var screen := DisplayServer.screen_get_size()
		DisplayServer.window_set_position(Vector2i(int((screen.x - size.x) / 2.0), int((screen.y - size.y) / 2.0)))
	var tree := Engine.get_main_loop()
	if tree is SceneTree:
		var viewport := (tree as SceneTree).root.find_child("VirtualViewport", true, false)
		if viewport != null and viewport.has_method("relayout"):
			viewport.relayout()


func _apply_audio() -> void:
	_bus_volume("Master", int(data["audio"]["master"]))
	_bus_volume("Music", int(data["audio"]["music"]))
	_bus_volume("SFX", int(data["audio"]["sfx"]))


func _bus_volume(bus_name: String, percent: int) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	AudioServer.set_bus_volume_db(idx, SettingsStore.volume_db(percent))


func _apply_controls() -> void:
	SettingsStore.install_bindings(data["controls"])
