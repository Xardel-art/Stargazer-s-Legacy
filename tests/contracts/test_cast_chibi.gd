extends RefCounted

## Compact 48×64 chibi cast, distinct Cinderella ages, and Situla variety.


static func run(_balance: Dictionary) -> Array:
	var failed: Array = []
	_ok(CastChibi.IDS.size() == 15, "fifteen chibi ids", failed)
	_ok(DirAccess.open("res://assets/art/characters_96px") == null, "96px cast removed", failed)
	for cast_id in CastChibi.IDS:
		var path := "res://assets/art/characters_chibi/%s.png" % cast_id
		_ok(FileAccess.file_exists(path), "%s file" % cast_id, failed)
		_ok(CastChibi.has_id(str(cast_id)), "%s loads" % cast_id, failed)
		var tex: Texture2D = load(path)
		_ok(tex != null, "%s texture" % cast_id, failed)
		if tex != null:
			_ok(int(tex.get_width()) == 48 and int(tex.get_height()) == 64, "%s 48x64" % cast_id, failed)
	_ok(CastChibi.adult_child_differ(), "cinderella_adult != cinderella_child", failed)
	_ok(CastChibi.id_for_role("cinderella") == "cinderella_adult", "adult cinderella id", failed)
	_ok(CastChibi.id_for_role("cinderella_child") == "cinderella_child", "child cinderella id", failed)
	var seen := {}
	for npc_id in [
		"npc_situla_bren", "npc_situla_mera", "npc_situla_veyra", "npc_situla_doran",
		"npc_situla_marta", "npc_situla_orlo", "npc_situla_sela", "npc_situla_kale",
	]:
		var model := CastChibi.id_for_npc(str(npc_id), "villager")
		_ok(CastChibi.has_id(model), "%s model %s" % [npc_id, model], failed)
		seen[model] = true
	_ok(seen.size() == 8, "situla uses eight distinct models", failed)
	var sprite := Sprite2D.new()
	_ok(CastChibi.apply(sprite, "player", "se", false, 0.0), "player idle applies", failed)
	_ok(sprite.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "nearest filter", failed)
	_ok(sprite.scale == Vector2.ONE, "1:1 scale", failed)
	_ok(sprite.position == Vector2(-24, -62), "bottom-centered anchor", failed)
	_ok(CastChibi.apply(sprite, "player", "sw", true, 0.5), "left walk applies", failed)
	_ok(sprite.flip_h, "left facing flips", failed)
	_ok(sprite.offset.y < 0.0, "walk bob", failed)
	sprite.free()
	return failed


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)
