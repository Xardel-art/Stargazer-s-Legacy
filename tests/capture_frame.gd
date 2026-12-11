extends SceneTree

## Saves the native 384×216 framebuffer, including the pause shell.
##   godot --path . -s res://tests/capture_frame.gd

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
	var folder := ProjectSettings.globalize_path("res://export")
	DirAccess.make_dir_recursive_absolute(folder)
	var wait := 2
	match _phase:
		0:
			_save(image, folder, "m1_native.png")
			var hud := root.find_child("HudChrome", true, false)
			var slot: Rect2i = HudLayout.build(1)["slots"][1]
			hud.set_pointer(Vector2(slot.position.x + 4, slot.position.y + 4))
		1:
			_save(image, folder, "m1_tooltip.png")
			_menu().show_stack(["pause"])
		2:
			_save(image, folder, "m1_pause.png")
			_menu().show_stack(["pause", "settings"])
		3:
			_save(image, folder, "m1_settings.png")
			_menu().show_stack(["pause", "settings", "graphics"])
		4:
			_save(image, folder, "m1_graphics.png")
			_menu().show_stack(["pause", "settings", "audio"])
		5:
			_save(image, folder, "m1_audio.png")
			_menu().show_stack(["pause", "settings", "controls"])
		6:
			_save(image, folder, "m1_controls.png")
			_menu().show_stack([])
			Input.action_press("move_east")
			wait = 30
		7:
			_save(image, folder, "m1_step.png")
			Input.action_release("move_east")
			quit(0)
			return true
	_phase += 1
	_hold = wait
	return false


func _menu() -> Node:
	return root.find_child("PauseMenu", true, false)


func _image() -> Image:
	var sub := root.find_child("NativeFramebuffer", true, false) as SubViewport
	if sub == null:
		push_error("framebuffer missing")
		return null
	var image := sub.get_texture().get_image()
	if image == null:
		push_error("framebuffer image is empty")
		return null
	return image


func _save(image: Image, folder: String, name: String) -> void:
	var err := image.save_png(folder.path_join(name))
	print("capture ", name, " ", err, " ", image.get_width(), "x", image.get_height())
