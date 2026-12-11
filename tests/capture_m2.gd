extends SceneTree

## Native 384×216 frames, then a 2× nearest-neighbour copy.
##   godot --path . -s res://tests/capture_m2.gd

var _frames := 0
var _phase := 0
var _hold := 0


func _initialize() -> void:
	var packed: PackedScene = load("res://scenes/boot/boot.tscn")
	root.add_child(packed.instantiate())


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames < 12:
		return false
	if _hold > 0:
		_hold -= 1
		return false
	var image := _image()
	if image == null:
		quit(1)
		return true
	var folder := "/opt/cursor/artifacts"
	DirAccess.make_dir_recursive_absolute(folder)
	match _phase:
		0:
			_save(image, folder, "m2_courtyard")
			_flow().debug_zone("academy_yard")
			_flow().debug_strike()
		1:
			_save(image, folder, "m2_training_yard")
			_flow().debug_zone("crossroads")
		2:
			_save(image, folder, "m2_crossroads")
			_flow().debug_overworld()
		3:
			_save(image, folder, "m2_overworld")
			_flow().debug_stealth()
		4:
			_save(image, folder, "m2_stealth")
			quit(0)
			return true
	_phase += 1
	_hold = 6
	return false


func _flow() -> Node:
	return root.find_child("WorldFlow", true, false)


func _image() -> Image:
	var sub := root.find_child("NativeFramebuffer", true, false) as SubViewport
	if sub == null:
		push_error("framebuffer missing")
		return null
	var image := sub.get_texture().get_image()
	if image == null or image.get_width() != 384 or image.get_height() != 216:
		push_error("framebuffer is not 384x216")
		return null
	return image


func _save(image: Image, folder: String, name: String) -> void:
	var native := folder.path_join(name + "_384.png")
	var scaled := image.duplicate()
	scaled.resize(768, 432, Image.INTERPOLATE_NEAREST)
	var view := folder.path_join(name + ".png")
	print("capture ", name, " ", image.save_png(native), " ", scaled.save_png(view))
