class_name NpcLook
extends RefCounted

## Skin-preserving Situla recolors. Outline and warm skin stay untouched.

static var _cache := {}


static func stem_for(npc_id: String, role: String) -> String:
	if npc_id == "npc_situla_doran":
		return "bandit"
	return ScheduleRules.stem_for(npc_id, role)


static func apply(sprite: Sprite2D, npc_id: String, role: String, facing: String, walking: bool = false, step_t: float = 0.0) -> void:
	if sprite == null:
		return
	var cast_id := Cast96.id_for_npc(npc_id, role)
	if cast_id != "" and Cast96.apply(sprite, cast_id, facing, walking, step_t):
		if npc_id == "npc_situla_pip":
			sprite.scale = Vector2(0.78, 0.78)
		else:
			sprite.scale = Vector2.ONE
		return
	var stem := stem_for(npc_id, role)
	var tex := texture_for(npc_id, stem, facing)
	sprite.texture = tex
	sprite.hframes = 1
	sprite.vframes = 1
	sprite.frame = 0
	sprite.flip_h = L3Look.flip_for(facing)
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.modulate = Color.WHITE
	if tex != null:
		sprite.position = Vector2(-tex.get_width() / 2.0, -tex.get_height())
	if npc_id == "npc_situla_pip":
		sprite.scale = Vector2(0.78, 0.78)
	else:
		sprite.scale = Vector2.ONE


static func texture_for(npc_id: String, stem: String, facing: String) -> Texture2D:
	var key := "%s|%s|%s" % [npc_id, stem, facing]
	if _cache.has(key):
		return _cache[key]
	var path := L3Look.path(stem, facing)
	if stem == "bandit":
		path = "res://assets/art/aquarius/characters/bandit_front.png"
	if not FileAccess.file_exists(path):
		path = L3Look.path(stem, "s")
	var base := load(path) as Texture2D
	if base == null:
		return null
	var image := base.get_image()
	if image == null:
		_cache[key] = base
		return base
	image.convert(Image.FORMAT_RGBA8)
	_recolor(image, npc_id)
	var tex := ImageTexture.create_from_image(image)
	_cache[key] = tex
	return tex


static func _recolor(image: Image, npc_id: String) -> void:
	var cloth := _cloth_for(npc_id)
	var hair := _hair_for(npc_id)
	var hair_cut := int(image.get_height() * 0.42)
	for y in image.get_height():
		for x in image.get_width():
			var px := image.get_pixel(x, y)
			if px.a <= 0.05:
				continue
			if _is_outline(px) or _is_skin(px):
				continue
			var target := hair if y <= hair_cut else cloth
			image.set_pixel(x, y, _shift(px, target))


static func _is_outline(px: Color) -> bool:
	return px.r < 0.18 and px.g < 0.16 and px.b < 0.16


static func _is_skin(px: Color) -> bool:
	if px.r < 0.42 or px.g < 0.26 or px.b < 0.16:
		return false
	if px.r <= px.g or px.g <= px.b:
		return false
	if px.r - px.b < 0.10:
		return false
	return px.r < 0.98


static func _shift(px: Color, target: Color) -> Color:
	var lum := px.r * 0.35 + px.g * 0.45 + px.b * 0.20
	var scale := clampf(lum / 0.45, 0.35, 1.35)
	return Color(
		clampf(target.r * scale, 0.0, 1.0),
		clampf(target.g * scale, 0.0, 1.0),
		clampf(target.b * scale, 0.0, 1.0),
		px.a
	)


static func _cloth_for(npc_id: String) -> Color:
	match npc_id:
		"npc_situla_thal":
			return Color(0.28, 0.32, 0.52)
		"npc_situla_veyra":
			return Color(0.28, 0.30, 0.32)
		"npc_situla_orlo":
			return Color(0.78, 0.52, 0.22)
		"npc_situla_doran":
			return Color(0.28, 0.24, 0.22)
		"npc_situla_pip":
			return Color(0.38, 0.55, 0.28)
		"npc_situla_halda":
			return Color(0.86, 0.78, 0.58)
		"npc_situla_tovin":
			return Color(0.72, 0.52, 0.22)
		"npc_situla_marta":
			return Color(0.72, 0.38, 0.28)
		"npc_situla_sela":
			return Color(0.42, 0.58, 0.36)
		"npc_situla_kale":
			return Color(0.28, 0.38, 0.62)
		"npc_situla_bren":
			return Color(0.62, 0.46, 0.28)
		"npc_situla_mera":
			return Color(0.78, 0.72, 0.52)
		"npc_situla_oren":
			return Color(0.36, 0.52, 0.30)
		"npc_situla_cistern_warden":
			return Color(0.34, 0.38, 0.50)
		_:
			return Color(0.55, 0.48, 0.38)


static func _hair_for(npc_id: String) -> Color:
	match npc_id:
		"npc_situla_thal":
			return Color(0.86, 0.86, 0.88)
		"npc_situla_veyra":
			return Color(0.38, 0.24, 0.16)
		"npc_situla_orlo":
			return Color(0.18, 0.14, 0.12)
		"npc_situla_doran":
			return Color(0.42, 0.40, 0.38)
		"npc_situla_pip":
			return Color(0.78, 0.58, 0.22)
		"npc_situla_halda":
			return Color(0.42, 0.26, 0.16)
		"npc_situla_tovin":
			return Color(0.62, 0.28, 0.16)
		"npc_situla_marta":
			return Color(0.62, 0.58, 0.54)
		"npc_situla_sela":
			return Color(0.28, 0.22, 0.14)
		"npc_situla_kale":
			return Color(0.55, 0.46, 0.28)
		_:
			return Color(0.32, 0.22, 0.16)
