extends SceneTree

## Capture inventory, status, quests, dialogue wheel, story choice, and east garden.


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
	if _frames > 1400:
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
			_boot.enter_door_for_test(Vector2i(6, 13))
			_boot.talk_at_for_test(Vector2i(4, 3))
			if str(_boot._chrome.mode) == "story_choice":
				_boot._resolve_choice(0)
				_boot._close_dialogue()
			var session: Dictionary = _boot.get_node("/root/Game").session
			InventoryRules.grant(session, "crossroads_tonic", 2)
			InventoryRules.grant(session, "parish_training_sword", 1)
			InventoryRules.grant(session, "plant_dewcap_moss", 3)
			_boot.show_inventory(GameWindow.TAB_INVENTORY)
			_boot._chrome.inv_filter = "all"
			_boot._refresh_bag()
		1:
			_save(image, folder, "ux_inventory_icons.png")
			_boot.show_inventory(GameWindow.TAB_STATUS)
		2:
			_save(image, folder, "ux_status_tab.png")
			_boot.show_inventory(GameWindow.TAB_QUESTS)
		3:
			_save(image, folder, "ux_quest_tab.png")
			_boot.handle_esc()
			_boot._open_dialogue("cinderella_child")
			_boot._dialogue.finish_typewriter()
		4:
			_save(image, folder, "ux_dialogue_wheel.png")
			_boot._close_dialogue()
			_boot._open_story_choice("v1_share_loaf")
		5:
			_save(image, folder, "ux_story_choice.png")
			_boot._close_modal()
			var session: Dictionary = _boot.get_node("/root/Game").session
			session["world"]["carrying"] = ""
			PrologueRules.finish_v1(session)
			_boot._enter_zone("saint_caelum", false)
			_boot._close_modal()
			if _boot._room != null:
				_boot._room.warp_to(Vector2i(20, 18))
				_boot._room.recenter_camera()
		6:
			_save(image, folder, "ux_east_garden_entrance.png")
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
	image.save_png("%s/%s" % [folder, name])
	print("capture ", name)
