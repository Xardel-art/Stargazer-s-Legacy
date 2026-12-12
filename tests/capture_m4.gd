extends SceneTree

## Native 384×216 frames for the Milestone 4 screens.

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
	if _frames > 400:
		quit(1)
		return true
	if _frames < 8:
		return false
	if _hold > 0:
		_hold -= 1
		return false
	var image := _image()
	if image == null:
		push_error("framebuffer missing")
		quit(1)
		return true
	var folder := ProjectSettings.globalize_path("res://export")
	DirAccess.make_dir_recursive_absolute(folder)
	match _phase:
		0:
			_save(image, folder, "m4_creation.png")
			_boot.confirm_preset(3)
		1:
			_boot.show_combat()
		2:
			_save(image, folder, "m4_combat_hud.png")
			_boot.show_inventory(0)
		3:
			_save(image, folder, "m4_inventory_satchel.png")
			_boot.show_inventory(1)
		4:
			_save(image, folder, "m4_inventory_arms.png")
			_boot.show_inventory(2)
		5:
			_save(image, folder, "m4_inventory_path.png")
			_boot.show_ritual_card()
		6:
			_save(image, folder, "m4_breakthrough.png")
			_boot.show_verdant()
		7:
			_save(image, folder, "m4_verdant_5b.png")
			quit(0)
			return true
	_phase += 1
	_hold = 4
	return false


func _image() -> Image:
	var sub := root.find_child("NativeFramebuffer", true, false) as SubViewport
	if sub == null:
		return null
	var image := sub.get_texture().get_image()
	if image == null or image.get_width() != 384:
		return image
	return image


func _save(image: Image, folder: String, name: String) -> void:
	var path := folder.path_join(name)
	var err := image.save_png(path)
	print("saved %s %s" % [path, err])
