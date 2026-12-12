extends SceneTree

## Native 384x216 frames, then a 2x nearest-neighbour copy.
##   godot --path . -s res://tests/capture_m3.gd

var _frames := 0
var _phase := 0
var _hold := 0


func _initialize() -> void:
	var packed: PackedScene = load("res://scenes/boot/boot.tscn")
	root.add_child(packed.instantiate())


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames < 8:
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
	var flow := _flow()
	match _phase:
		0:
			flow.debug_combat("whispering_ford", "enc_ford_bandit_bridge", Vector2i(9, 14))
		1:
			_save(image, folder, "m3_ford_combat")
			flow.debug_combat("ley_ruins", "enc_ley_ruins", Vector2i(8, 8), true)
		2:
			_save(image, folder, "m3_ley_combat")
			flow.debug_place("verdant_5a_outer", Vector2i(12, 12))
		3:
			_save(image, folder, "m3_verdant_5a")
			flow.debug_place("verdant_5b_heart", Vector2i(8, 8))
		4:
			_save(image, folder, "m3_verdant_5b")
			flow.debug_inventory()
		5:
			_save(image, folder, "m3_inventory")
			quit(0)
			return true
	_phase += 1
	_hold = 8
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
