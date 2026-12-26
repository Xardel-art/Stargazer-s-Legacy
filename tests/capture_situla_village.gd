extends SceneTree

## Capture Situla work, night lamps, and two lived-in interiors.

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
	if _frames > 800:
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
			_boot.confirm_preset(0)
			_boot.set_clock_minutes(600)
			if _boot._room != null:
				_boot._room.warp_to(Vector2i(18, 16))
		1:
			_save(image, folder, "situla_work_1000_v2.png")
			_boot.set_clock_minutes(1320)
			if _boot._room != null:
				_boot._room.warp_to(Vector2i(18, 16))
		2:
			_save(image, folder, "situla_night_2200_v2.png")
			_boot.set_clock_minutes(600)
			_boot.arrive(Vector2i(9, 17))
			if _boot._room != null:
				_boot._room.warp_to(Vector2i(3, 4))
		3:
			_save(image, folder, "situla_tea_hearth_v2.png")
			_boot.arrive(Vector2i(3, 6))
			_boot.set_clock_minutes(420)
			_boot.arrive(Vector2i(25, 10))
			if _boot._room != null:
				_boot._room.warp_to(Vector2i(3, 4))
		4:
			_save(image, folder, "situla_sluicewright_shop.png")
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
