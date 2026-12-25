extends SceneTree

## Capture Situla, compact cottage, and Timber Wolf combat.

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
	if _frames > 600:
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
			if _boot._room != null:
				_boot._room.warp_to(Vector2i(10, 20))
		1:
			_save(image, folder, "aquarius_situla.png")
			_boot.arrive(Vector2i(16, 10))
			if _boot._room != null:
				_boot._room.warp_to(Vector2i(3, 4))
		2:
			_save(image, folder, "aquarius_cottage_interior.png")
			_boot.arrive(Vector2i(3, 6))
			_boot._enter_zone("situla", false)
			if _boot._room != null:
				_boot._room.warp_to(Vector2i(10, 22))
			_boot.arrive(Vector2i(8, 22))
			var section := InputEventKey.new()
			section.pressed = true
			section.unicode = 0x00A7
			_boot._unhandled_input(section)
		3:
			_save(image, folder, "aquarius_wolf_combat.png")
			_save(image, folder, "aquarius_log_compact.png")
			quit(0)
			return true
	_phase += 1
	_hold = 10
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
