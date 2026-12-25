class_name BanditLook
extends RefCounted

## Deterministic slight-chibi bandit mixes. Same key always rebuilds the same face.

const ROOT := "res://assets/art/mobs/bandit_modular_chibi"
const BODIES := ["bulky", "scrawny"]
const HAIRS := ["crop", "ponytail", "shaggy"]
const EYES := ["neutral", "squint", "fierce"]
const MOUTHS := ["neutral", "smirk", "scowl"]
const SCARS := ["eye", "cheek", "jaw"]

static var _cache := {}


static func is_bandit(role: String) -> bool:
	return role.begins_with("mob_ford_bandit_")


static func key_for_role(role: String) -> String:
	return role


static func key_for_combat(zone_id: String, index: int) -> String:
	if zone_id != "whispering_ford":
		return ""
	var path := "res://data/encounters/enc_ford_bandit_bridge.json"
	if not FileAccess.file_exists(path):
		return "mob_ford_bandit_strength"
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return "mob_ford_bandit_strength"
	var spots: Array = parsed.get("units", [])
	var slot := index - 1
	if slot < 0 or slot >= spots.size():
		return "mob_ford_bandit_strength"
	return str(spots[slot].get("unit_id", "mob_ford_bandit_strength"))


static func mix_for(key: String) -> Dictionary:
	var seed := absi(key.hash())
	return {
		"body": BODIES[seed % BODIES.size()],
		"hair": HAIRS[int(seed / 2) % HAIRS.size()],
		"eyes": EYES[int(seed / 6) % EYES.size()],
		"mouth": MOUTHS[int(seed / 18) % MOUTHS.size()],
		"scar": SCARS[int(seed / 54) % SCARS.size()],
	}


static func view_for(facing: String) -> String:
	match facing:
		"ne", "nw":
			return "back"
		"se":
			return "side"
		_:
			return "front"


static func flip_for(facing: String) -> bool:
	return facing == "sw" or facing == "nw"


static func texture(key: String, view: String, wound: int = 0) -> Texture2D:
	var cache_key := "%s|%s|%d" % [key, view, wound]
	if _cache.has(cache_key):
		return _cache[cache_key]
	var image := _compose(mix_for(key), view, wound)
	var tex := ImageTexture.create_from_image(image)
	_cache[cache_key] = tex
	return tex


static func foot_lift(texture: Texture2D) -> int:
	if texture == null:
		return 0
	var image := texture.get_image()
	if image == null:
		return 0
	for y in range(image.get_height() - 1, -1, -1):
		for x in image.get_width():
			if image.get_pixel(x, y).a > 0.05:
				return image.get_height() - 1 - y
	return 0


static func _compose(mix: Dictionary, view: String, wound: int) -> Image:
	var body := str(mix["body"])
	var hair := str(mix["hair"])
	var image := _load_image("%s/bodies/%s/%s_%s_%s.png" % [ROOT, body, body, hair, view])
	if view != "back":
		_stamp(image, "%s/parts/scar/%s_%s_%s.png" % [ROOT, mix["scar"], view, hair])
		_stamp(image, "%s/parts/eyes/%s_%s_%s.png" % [ROOT, mix["eyes"], view, hair])
		_stamp(image, "%s/parts/mouth/%s_%s_%s.png" % [ROOT, mix["mouth"], view, hair])
	_outline(image)
	if wound > 0 and view != "back":
		_wound(image, wound)
		_outline(image)
	return image


static func _load_image(path: String) -> Image:
	var texture := load(path) as Texture2D
	if texture == null:
		return Image.create(67, 90, false, Image.FORMAT_RGBA8)
	var image := texture.get_image()
	if image == null:
		return Image.create(67, 90, false, Image.FORMAT_RGBA8)
	image.convert(Image.FORMAT_RGBA8)
	return image


static func _stamp(base: Image, path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var part := _load_image(path)
	base.blend_rect(part, Rect2i(0, 0, part.get_width(), part.get_height()), Vector2i.ZERO)


static func _outline(image: Image) -> void:
	var w := image.get_width()
	var h := image.get_height()
	var pending: Array[Vector2i] = []
	for y in h:
		for x in w:
			if image.get_pixel(x, y).a > 0.05:
				continue
			if _opaque_neighbor(image, x, y):
				pending.append(Vector2i(x, y))
	for cell in pending:
		var source := _darkest_neighbor(image, cell.x, cell.y)
		image.set_pixel(cell.x, cell.y, Color(source.r * 0.35, source.g * 0.35, source.b * 0.35, 1.0))


static func _opaque_neighbor(image: Image, x: int, y: int) -> bool:
	for delta in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var nx: int = x + delta.x
		var ny: int = y + delta.y
		if nx < 0 or ny < 0 or nx >= image.get_width() or ny >= image.get_height():
			continue
		if image.get_pixel(nx, ny).a > 0.05:
			return true
	return false


static func _darkest_neighbor(image: Image, x: int, y: int) -> Color:
	var best := Color(1, 1, 1, 1)
	var best_sum := 99.0
	for delta in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var nx: int = x + delta.x
		var ny: int = y + delta.y
		if nx < 0 or ny < 0 or nx >= image.get_width() or ny >= image.get_height():
			continue
		var pixel := image.get_pixel(nx, ny)
		if pixel.a <= 0.05:
			continue
		var total := pixel.r + pixel.g + pixel.b
		if total < best_sum:
			best_sum = total
			best = pixel
	return best


static func _wound(image: Image, level: int) -> void:
	var blood := Color(0.63, 0.16, 0.16, 1)
	var cut := Color(0.48, 0.16, 0.16, 1)
	_dot(image, 36, 34, blood)
	_dot(image, 37, 35, cut)
	_dot(image, 38, 34, blood)
	if level < 2:
		return
	var bandage := Color(0.89, 0.85, 0.75, 1)
	for x in range(28, 40):
		_dot(image, x, 52, bandage)
		_dot(image, x, 53, Color(0.75, 0.71, 0.60, 1))
	_dot(image, 40, 40, blood)
	_dot(image, 30, 70, blood)


static func _dot(image: Image, x: int, y: int, color: Color) -> void:
	if x < 0 or y < 0 or x >= image.get_width() or y >= image.get_height():
		return
	if image.get_pixel(x, y).a <= 0.05:
		return
	image.set_pixel(x, y, color)
