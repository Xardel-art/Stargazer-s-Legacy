extends SceneTree

## Capture the PATH Method list and the Retaliation combat HUD.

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
	if _frames > 700:
		quit(1)
		return true
	if _frames < 10:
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
			_boot.confirm_preset(0)
			_boot.press_key(KEY_I)
			_boot.press_key(KEY_RIGHT)
			_boot.press_key(KEY_RIGHT)
		1:
			_save(image, folder, "aquarius_path_methods.png")
			_boot.press_key(KEY_ESCAPE)
			_boot._enter_zone("situla", false)
			if _boot._room != null:
				_boot._room.warp_to(Vector2i(10, 22))
			_boot.arrive(Vector2i(8, 22))
			if _boot._fight != null:
				_boot._fight.units[0]["retaliation"] = 4
				_boot._fight._note_retal("YOU RETAL 4/5 (+50% READY)")
				var game := root.get_node_or_null("Game")
				if game != null:
					for event_line in _boot._fight.events:
						game.push_log(str(event_line))
				_boot._fight.events.clear()
		2:
			_save(image, folder, "aquarius_retaliation_combat.png")
			quit(0)
			return true
	_phase += 1
	_hold = 12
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
	image.save_png(folder.path_join(name))
	print("saved ", name)
