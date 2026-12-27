extends SceneTree

## Capture Cinderella dialogue, Aldric dialogue, and HUD + Quest Log.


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
			if _boot._create != null and _boot._create.open:
				_boot._create.name_text = "ROWAN"
				_boot._confirm_creation_look()
			_boot._close_dialogue()
			_boot._close_modal()
			var game := root.get_node("Game")
			if not game.session.is_empty():
				_boot._refill_mana(game.session["party"][0])
			_boot.set_clock_minutes(600)
			if _boot._room != null:
				_boot._room.warp_to(Vector2i(12, 14))
			_boot._open_dialogue("cinderella")
			if _boot._dialogue != null:
				_boot._dialogue.finish_typewriter()
		1:
			_save(image, folder, "ui_dialogue_portrait_cinderella.png")
			_boot._close_dialogue()
			_boot._open_dialogue("aldric")
			if _boot._dialogue != null:
				_boot._dialogue.finish_typewriter()
		2:
			_save(image, folder, "ui_dialogue_portrait_aldric.png")
			_boot._close_dialogue()
			var game := root.get_node("Game")
			if not game.session.is_empty():
				_boot._refill_mana(game.session["party"][0])
			_boot.press_key(KEY_J)
		3:
			_save(image, folder, "ui_hud_and_quest_log.png")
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
