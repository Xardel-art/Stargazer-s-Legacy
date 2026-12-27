extends SceneTree

## Capture dialogue, occlusion, custom name, and courtyard after the playtest fixes.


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
	if _frames > 900:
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
			_boot._create.name_text = "MAE LI"
			_boot._create.name_dirty = true
		1:
			_save(image, folder, "fix_char_create_custom_name.png")
			_boot._confirm_creation_look()
			_boot._close_dialogue()
			_boot._open_dialogue("aldric")
		2:
			_save(image, folder, "fix_morrowind_dialogue.png")
			_boot._close_dialogue()
			if _boot._room != null:
				_boot._room.warp_to(Vector2i(12, 5))
				_boot._room.force_occlusion()
				_boot._room.pan_by(Vector2(0, -20))
		3:
			_save(image, folder, "fix_building_occlusion.png")
			if _boot._room != null:
				_boot._room.warp_to(Vector2i(12, 14))
				_boot._room.recenter_camera()
				_boot._room.force_occlusion()
		4:
			_save(image, folder, "fix_prologue_courtyard.png")
			quit(0)
			return true
	_phase += 1
	_hold = 16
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
