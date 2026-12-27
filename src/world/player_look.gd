class_name PlayerLook
extends RefCounted

## Recolor the L3 player from saved prologue appearance.

static var _cache := {}


static func apply(sprite: Sprite2D, session: Dictionary, facing: String, walking: bool = false, step_t: float = 0.0) -> void:
	if sprite == null:
		return
	if Cast96.apply(sprite, "player", facing, walking, step_t):
		var age := 18
		if not session.is_empty():
			age = int(session.get("world", {}).get("prologue_age", 18))
		sprite.scale = Vector2(0.78, 0.78) if age <= 11 and PrologueRules.in_prologue(session) else Vector2.ONE
		return
	var tex := texture_for(session, facing)
	sprite.texture = tex
	sprite.hframes = 1
	sprite.vframes = 1
	sprite.frame = 0
	sprite.flip_h = L3Look.flip_for(facing)
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if tex != null:
		sprite.position = Vector2(-tex.get_width() / 2.0, -tex.get_height())
	var age := 18
	if not session.is_empty():
		age = int(session.get("world", {}).get("prologue_age", 18))
	sprite.scale = Vector2(0.78, 0.78) if age <= 11 and PrologueRules.in_prologue(session) else Vector2.ONE


static func texture_for(session: Dictionary, facing: String) -> Texture2D:
	if Cast96.has_id("player"):
		return Cast96.texture("player", facing, false, 0.0)
	var style := "SHORT"
	var hair := "INK"
	var skin := "WARM"
	var tunic := "PARISH LINEN"
	if not session.is_empty():
		var world: Dictionary = session.get("world", {})
		style = str(world.get("prologue_hair_style", style))
		hair = str(world.get("prologue_hair_color", hair))
		skin = str(world.get("prologue_skin", skin))
		tunic = str(world.get("prologue_tunic", world.get("prologue_look", tunic)))
	var key := "%s|%s|%s|%s|%s" % [facing, style, hair, skin, tunic]
	if _cache.has(key):
		return _cache[key]
	var path := L3Look.path("player", facing)
	if not FileAccess.file_exists(path):
		path = L3Look.path("player", "s")
	var base := load(path) as Texture2D
	if base == null:
		return null
	var image := base.get_image()
	if image == null:
		_cache[key] = base
		return base
	image.convert(Image.FORMAT_RGBA8)
	_recolor(image, hair, skin, tunic)
	_hair_style(image, style, _hair_color(hair))
	var tex := ImageTexture.create_from_image(image)
	_cache[key] = tex
	return tex


static func preview(session: Dictionary) -> Texture2D:
	return texture_for(session, "s")


static func _recolor(image: Image, hair: String, skin: String, tunic: String) -> void:
	var hair_c := _hair_color(hair)
	var skin_c := _skin_color(skin)
	var cloth_c := _tunic_color(tunic)
	var hair_cut := int(image.get_height() * 0.38)
	for y in image.get_height():
		for x in image.get_width():
			var px := image.get_pixel(x, y)
			if px.a <= 0.05:
				continue
			if _is_outline(px):
				continue
			if _is_skin(px):
				image.set_pixel(x, y, _shift(px, skin_c))
			elif y <= hair_cut and _is_hair(px):
				image.set_pixel(x, y, _shift(px, hair_c))
			elif not _is_skin(px):
				image.set_pixel(x, y, _shift(px, cloth_c))


static func _hair_style(image: Image, style: String, hair: Color) -> void:
	var w := image.get_width()
	var h := image.get_height()
	var cx := int(w / 2)
	match style:
		"CROP":
			for y in range(0, int(h * 0.16)):
				for x in w:
					var px := image.get_pixel(x, y)
					if px.a > 0.05 and not _is_outline(px) and not _is_skin(px):
						image.set_pixel(x, y, Color(hair.r, hair.g, hair.b, px.a))
		"TIED":
			for y in range(2, 8):
				for x in range(cx - 2, cx + 3):
					if x >= 0 and x < w and y < h:
						image.set_pixel(x, y, hair)
		"LONG":
			for y in range(int(h * 0.22), int(h * 0.48)):
				for x in [cx - 8, cx - 7, cx + 7, cx + 8]:
					if x >= 0 and x < w:
						var px := image.get_pixel(x, y)
						if px.a <= 0.05 or _is_outline(px):
							image.set_pixel(x, y, hair)
		_:
			pass


static func _is_outline(px: Color) -> bool:
	return px.r < 0.18 and px.g < 0.16 and px.b < 0.16


static func _is_skin(px: Color) -> bool:
	if px.r < 0.42 or px.g < 0.26 or px.b < 0.16:
		return false
	if px.r <= px.g or px.g <= px.b:
		return false
	return px.r - px.b >= 0.10


static func _is_hair(px: Color) -> bool:
	var lum := px.r * 0.35 + px.g * 0.45 + px.b * 0.20
	return lum < 0.38


static func _shift(px: Color, target: Color) -> Color:
	var lum := px.r * 0.35 + px.g * 0.45 + px.b * 0.20
	var scale := clampf(lum / 0.45, 0.35, 1.35)
	return Color(
		clampf(target.r * scale, 0.0, 1.0),
		clampf(target.g * scale, 0.0, 1.0),
		clampf(target.b * scale, 0.0, 1.0),
		px.a
	)


static func _hair_color(id: String) -> Color:
	match id:
		"CHESTNUT":
			return Color(0.42, 0.26, 0.16)
		"AUBURN":
			return Color(0.54, 0.23, 0.13)
		"FLAX":
			return Color(0.78, 0.68, 0.38)
		_:
			return Color(0.16, 0.13, 0.12)


static func _skin_color(id: String) -> Color:
	match id:
		"FAIR":
			return Color(0.92, 0.78, 0.66)
		"OLIVE":
			return Color(0.72, 0.56, 0.38)
		"DEEP":
			return Color(0.48, 0.32, 0.22)
		_:
			return Color(0.86, 0.68, 0.52)


static func _tunic_color(id: String) -> Color:
	match id:
		"REED CLOAK":
			return Color(0.36, 0.50, 0.32)
		"TRAVEL GREY":
			return Color(0.46, 0.46, 0.48)
		"NAVY WOOL":
			return Color(0.22, 0.28, 0.42)
		_:
			return Color(0.72, 0.66, 0.50)
