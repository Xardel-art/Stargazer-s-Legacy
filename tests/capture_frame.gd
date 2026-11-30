extends SceneTree

## Saves the native 384×216 framebuffer after the dummy room has drawn.
##   godot --headless --path . -s res://tests/capture_frame.gd

var _frames := 0
var _done := false


func _initialize() -> void:
	var packed: PackedScene = load("res://scenes/boot/boot.tscn")
	var boot: Node = packed.instantiate()
	root.add_child(boot)


func _process(_delta: float) -> bool:
	if _done:
		return true
	_frames += 1
	if _frames < 6:
		return false
	var sub: SubViewport = root.find_child("NativeFramebuffer", true, false) as SubViewport
	if sub == null:
		push_error("framebuffer missing")
		quit(1)
		return true
	var image: Image = sub.get_texture().get_image()
	if image == null:
		push_error("framebuffer image is empty")
		quit(1)
		_done = true
		return true
	var folder := ProjectSettings.globalize_path("res://export")
	DirAccess.make_dir_recursive_absolute(folder)
	if _frames == 6:
		var err := image.save_png(folder.path_join("m1_native.png"))
		print("capture ", err, " ", image.get_width(), "x", image.get_height())
		Input.action_press("move_east")
		return false
	if _frames < 40:
		return false
	var err2 := image.save_png(folder.path_join("m1_step.png"))
	print("step capture ", err2)
	_done = true
	quit(0 if err2 == OK else 1)
	return true
