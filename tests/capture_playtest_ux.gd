extends SceneTree

## Capture dialogue wheel, story choice, East Garden, inventory tooltip, status, and team.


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
	if _frames > 1600:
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
			_boot._open_dialogue("cinderella_child")
			_boot._dialogue.finish_typewriter()
		1:
			_save(image, folder, "ux_dialogue_wheel.png")
			_boot._close_dialogue()
			_boot._open_story_choice("v1_share_loaf")
		2:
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
		3:
			_save(image, folder, "ux_east_garden_entrance.png")
			var bag: Dictionary = _boot.get_node("/root/Game").session
			InventoryRules.grant(bag, "parish_training_sword", 1)
			InventoryRules.grant(bag, "crossroads_tonic", 2)
			InventoryRules.grant(bag, "parish_loaf", 1)
			_boot.show_inventory(GameWindow.TAB_INVENTORY)
			_boot._chrome.inv_filter = "all"
			_boot._refresh_bag()
			var hover := Vector2(-1, -1)
			for row in _boot._chrome.targets():
				if str(row.get("item_id", "")) == "parish_training_sword":
					var rect: Rect2 = row["rect"]
					hover = rect.position + rect.size * 0.5
					break
			_boot._chrome.hover_point = hover
			_boot._chrome.note_hover_item(hover)
		4:
			_save(image, folder, "ux_inventory_tooltip.png")
			_boot.show_inventory(GameWindow.TAB_STATUS)
		5:
			_save(image, folder, "ux_status_tab.png")
			_boot.show_inventory(GameWindow.TAB_TEAM)
		6:
			_save(image, folder, "ux_team_tab.png")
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
