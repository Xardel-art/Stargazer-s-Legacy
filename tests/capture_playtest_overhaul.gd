extends SceneTree

## Capture day HUD, night lamps, combat vitals, and door/item/occlusion.


var _frames := 0
var _phase := 0
var _hold := 0
var _boot: Node


func _initialize() -> void:
	var packed: PackedScene = load("res://scenes/m4/m4_boot.tscn")
	_boot = packed.instantiate()
	root.add_child(_boot)


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames > 1200:
		quit(1)
		return true
	if _frames < 12:
		return false
	if _hold > 0:
		_hold -= 1
		return false
	var image := _image()
	if image == null:
		push_error("framebuffer missing")
		quit(1)
		return true
	var folder := "/opt/cursor/artifacts"
	DirAccess.make_dir_recursive_absolute(folder)
	match _phase:
		0:
			_boot.start_prologue(0)
			if _boot._create != null and _boot._create.open:
				_boot._create.name_text = "ROWAN"
				_boot._confirm_creation_look()
			_boot._close_dialogue()
			_boot._close_modal()
			_boot.set_clock_minutes(600)
			if _boot._room != null:
				_boot._room.warp_to(Vector2i(12, 14))
				_boot._room.recenter_camera()
		1:
			_save(image, folder, "playtest_day_exploration.png")
			_boot.set_clock_minutes(1320)
			if _boot._room != null:
				_boot._room.warp_to(Vector2i(12, 14))
		2:
			_save(image, folder, "playtest_night_lighting.png")
			_boot.set_clock_minutes(600)
			_boot.show_combat()
		3:
			_save(image, folder, "playtest_combat_hud.png")
			_boot.start_prologue(0)
			if _boot._create != null and _boot._create.open:
				_boot._create.name_text = "ROWAN"
				_boot._confirm_creation_look()
			_boot._close_dialogue()
			_boot._close_modal()
			_boot.set_clock_minutes(600)
			if _boot._room != null:
				_boot._room.warp_to(Vector2i(12, 10))
				_boot._update_hover(_boot._room.virtual_from_cell(Vector2i(12, 8)))
				_boot._room.set_hover(Vector2i(9, 12), "pickup", "")
				_boot._room.force_occlusion()
				_boot._update_hover(_boot._room.virtual_from_cell(Vector2i(12, 8)))
		4:
			_save(image, folder, "playtest_door_item_occlusion.png")
			quit(0)
			return true
	_phase += 1
	_hold = 18
	return false


func _image() -> Image:
	var viewport := _boot.get_node_or_null("VirtualViewport")
	if viewport == null:
		return null
	var sub := viewport.get_node_or_null("NativeFramebuffer") as SubViewport
	if sub == null:
		return null
	return sub.get_texture().get_image()


func _save(image: Image, folder: String, name: String) -> void:
	image.save_png("%s/%s" % [folder, name])
