extends SceneTree

## Capture Aquarius creation, Situla, Sadalsuud, and the 3-tier map.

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
	if _frames > 500:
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
	var folder := ProjectSettings.globalize_path("res://export")
	DirAccess.make_dir_recursive_absolute(folder)
	match _phase:
		0:
			_save(image, folder, "aquarius_creation.png")
			_boot.confirm_preset(0)
			if _boot._room != null:
				_boot._room.warp_to(Vector2i(13, 9))
		1:
			_save(image, folder, "aquarius_situla.png")
			_boot._enter_zone("sadalsuud", false)
			if _boot._room != null:
				_boot._room.warp_to(Vector2i(16, 10))
		2:
			_save(image, folder, "aquarius_sadalsuud.png")
			_boot._enter_zone("situla", false)
			_boot.press_key(KEY_M)
			_boot._map.zoom(1)
		3:
			_save(image, folder, "aquarius_map_kingdom.png")
			_boot._map.zoom(1)
		4:
			_save(image, folder, "aquarius_map_continent.png")
			quit(0)
			return true
	_phase += 1
	_hold = 6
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
