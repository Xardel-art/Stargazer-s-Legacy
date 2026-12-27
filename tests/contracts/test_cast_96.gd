extends RefCounted

## 96×96 cast assets, distinct Cinderella ages, and Situla model variety.


static func run(_balance: Dictionary) -> Array:
	var failed: Array = []
	_ok(Cast96.IDS.size() == 17, "seventeen cast ids", failed)
	for cast_id in Cast96.IDS:
		_ok(Cast96.has_id(str(cast_id)), "%s idle exists" % cast_id, failed)
		for card in ["front", "right", "back", "left"]:
			var idle := "res://assets/art/characters_96px/%s/idle_%s.png" % [cast_id, card]
			_ok(FileAccess.file_exists(idle), "%s idle %s" % [cast_id, card], failed)
			var tex: Texture2D = load(idle)
			_ok(tex != null, "%s idle %s loads" % [cast_id, card], failed)
			if tex != null:
				_ok(int(tex.get_width()) == 96 and int(tex.get_height()) == 96, "%s idle %s 96" % [cast_id, card], failed)
			for frame in 4:
				var walk := "res://assets/art/characters_96px/%s/walk_%s_%d.png" % [cast_id, card, frame]
				_ok(FileAccess.file_exists(walk), "%s walk %s %d" % [cast_id, card, frame], failed)
				var walk_tex: Texture2D = load(walk)
				_ok(walk_tex != null, "%s walk loads %s %d" % [cast_id, card, frame], failed)
				if walk_tex != null:
					_ok(int(walk_tex.get_width()) == 96 and int(walk_tex.get_height()) == 96, "%s walk 96 %s %d" % [cast_id, card, frame], failed)
		_ok(FileAccess.file_exists("res://assets/art/characters_96px/%s/spritesheet.png" % cast_id), "%s sheet" % cast_id, failed)
	_ok(Cast96.adult_child_differ(), "cinderella_adult != cinderella_child", failed)
	_ok(Cast96.id_for_role("cinderella") == "cinderella_adult", "adult cinderella id", failed)
	_ok(Cast96.id_for_role("cinderella_child") == "cinderella_child", "child cinderella id", failed)
	var seen := {}
	for npc_id in [
		"npc_situla_bren", "npc_situla_mera", "npc_situla_veyra", "npc_situla_doran",
		"npc_situla_marta", "npc_situla_orlo", "npc_situla_sela", "npc_situla_kale",
		"npc_situla_thal", "npc_situla_halda",
	]:
		var model := Cast96.id_for_npc(str(npc_id), "villager")
		_ok(Cast96.has_id(model), "%s model %s" % [npc_id, model], failed)
		seen[model] = true
	_ok(seen.size() >= 8, "situla uses varied models", failed)
	var sprite := Sprite2D.new()
	_ok(Cast96.apply(sprite, "player", "se", false, 0.0), "player idle applies", failed)
	_ok(sprite.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "nearest filter", failed)
	_ok(Cast96.apply(sprite, "player", "ne", true, 0.6), "player walk applies", failed)
	sprite.free()
	var hud_src := FileAccess.get_file_as_string("res://src/ui/hud.gd")
	_ok(hud_src.find("text_end + 8") >= 0, "mana bar clears the numbers", failed)
	return failed


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)
