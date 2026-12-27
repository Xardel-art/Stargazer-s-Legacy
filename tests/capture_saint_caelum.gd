extends SceneTree

## Capture Saint-Caelum courtyard, aftermath, and the Aquarius constellation chart.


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
			_boot.handle_esc()
			_boot._close_modal()
			_boot.set_clock_minutes(600)
			if _boot._room != null:
				_boot._room.warp_to(Vector2i(12, 14))
		1:
			_save(image, folder, "saint_caelum_courtyard.png")
			_boot.prologue_advance_for_test()
			var game := root.get_node("Game")
			PrologueRules.begin_aftermath(game.session)
			game.session["world"]["medallion_found"] = false
			game.session["world"]["ashes_quest"] = "none"
			_boot._enter_zone("saint_caelum_chapel", false)
			_boot._close_modal()
			_boot.set_clock_minutes(1140)
			if _boot._room != null:
				_boot._room.warp_to(Vector2i(3, 5))
			if _boot._room != null:
				_boot._room.warp_to(Vector2i(3, 5))
		2:
			_save(image, folder, "saint_caelum_aftermath.png")
			_boot._close_modal()
			_boot.skip_to_situla(0)
			_boot.press_key(KEY_M)
			if _boot._map != null:
				_boot._map.zoom(1)
		3:
			_save(image, folder, "aquarius_kingdom_map.png")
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
