extends SceneTree

## Capture the life-skills panel and a Situla master unlock.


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
			_boot.confirm_preset(0)
			_boot.set_clock_minutes(600)
			if _boot._room != null:
				_boot._room.warp_to(Vector2i(21, 11))
			_boot._interact()
		1:
			_save(image, folder, "immersion_situla_unlock.png")
			_boot.handle_esc()
			_seed_panel()
			_boot.show_inventory(ImmersionSheet.TAB)
			_hover_skill("smithing_brasscraft")
		2:
			_save(image, folder, "immersion_skills_panel.png")
			quit(0)
			return true
	_phase += 1
	_hold = 14
	return false


func _seed_panel() -> void:
	var game = root.get_node("Game")
	var session: Dictionary = game.session
	ImmersionRules.unlock(session, "smithing_brasscraft", "npc_situla_doran")
	ImmersionRules.unlock(session, "cooking_campcraft", "npc_situla_marta")
	ImmersionRules.unlock(session, "herbalism_foraging", "npc_situla_sela")
	ImmersionRules.unlock(session, "medicine_triage", "npc_situla_mera")
	var pc: Dictionary = session["party"][0]
	var smith := ImmersionRules.skill_state(pc, "smithing_brasscraft")
	while int(smith["level"]) < 5:
		ImmersionRules.practice(session, "smithing_brasscraft")
	ImmersionRules.practice(session, "cooking_campcraft")
	ImmersionRules.practice(session, "cooking_campcraft")
	ImmersionRules.practice(session, "herbalism_foraging")
	_boot._refresh_bag()


func _hover_skill(skill_id: String) -> void:
	var at: Vector2 = _boot._chrome.target_center(skill_id)
	_boot._chrome.hover_id = skill_id
	_boot._chrome.hover_point = Vector2(at.x + 40, at.y + 8)
	_boot._refresh_bag()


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
