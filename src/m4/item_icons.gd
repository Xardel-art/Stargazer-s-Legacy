class_name ItemIcons
extends RefCounted

## Loads 32x32 item icons by item_id. Missing art falls back to a brass plate.

const DIR := "res://assets/art/icons/items/"
const STORE_DIR := "/cursor/stores/bot/aquarius-item-icons/icons_32/"
const ROLE_ALIASES := {
	"loaf": "parish_loaf",
	"slate": "prayer_slate",
	"bucket": "well_bucket",
	"firewood": "firewood_bundle",
	"herbs": "parish_herbs",
	"hymnal": "parish_hymnal",
	"parish_loaf": "loaf",
	"prayer_slate": "slate",
	"well_bucket": "bucket",
	"firewood_bundle": "firewood",
	"parish_herbs": "herbs",
	"parish_hymnal": "hymnal",
}

static var _cache: Dictionary = {}


static func texture(item_id: String) -> Texture2D:
	item_id = InventoryRules.canonical_id(item_id)
	if item_id == "":
		return placeholder(item_id)
	if _cache.has(item_id):
		return _cache[item_id]
	var found := _load_first(item_id)
	if found == null:
		found = placeholder(item_id)
	_cache[item_id] = found
	return found


static func has_art(item_id: String) -> bool:
	return _resolve_path(item_id) != ""


static func placeholder(item_id: String) -> Texture2D:
	var key := "placeholder:%s" % item_id
	if _cache.has(key):
		return _cache[key]
	var image := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	var fill := Color(0.18, 0.16, 0.14, 1)
	var brass := Color(0.72, 0.58, 0.28, 1)
	var ink := Color(0.11, 0.09, 0.08, 1)
	image.fill(fill)
	for i in 32:
		image.set_pixel(i, 0, brass)
		image.set_pixel(i, 31, brass)
		image.set_pixel(0, i, brass)
		image.set_pixel(31, i, brass)
	var glyph := _glyph(item_id)
	_stamp(image, glyph, Color(0.90, 0.84, 0.68, 1), ink)
	var tex := ImageTexture.create_from_image(image)
	_cache[key] = tex
	return tex


static func import_store_pack() -> int:
	var copied := 0
	var src := STORE_DIR
	if not DirAccess.dir_exists_absolute(src) and not DirAccess.dir_exists_absolute("/cursor/stores/bot/aquarius-item-icons"):
		return 0
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var folder := DirAccess.open(src)
	if folder == null:
		folder = DirAccess.open("/cursor/stores/bot/aquarius-item-icons/icons_32")
	if folder == null:
		return 0
	folder.list_dir_begin()
	var name := folder.get_next()
	while name != "":
		if name.ends_with(".png"):
			var stem := name.trim_suffix(".png")
			var dest_stem := InventoryRules.canonical_id(str(ROLE_ALIASES.get(stem, stem)))
			if dest_stem in ["loaf", "slate", "bucket", "firewood", "herbs", "hymnal"]:
				dest_stem = InventoryRules.canonical_id(str(ROLE_ALIASES.get(dest_stem, dest_stem)))
			var from_path := src.path_join(name)
			var to_path := ProjectSettings.globalize_path(DIR.path_join("%s.png" % dest_stem))
			var bytes := FileAccess.get_file_as_bytes(from_path)
			if bytes.size() > 0:
				var out := FileAccess.open(to_path, FileAccess.WRITE)
				if out != null:
					out.store_buffer(bytes)
					copied += 1
		name = folder.get_next()
	folder.list_dir_end()
	_cache.clear()
	return copied


static func _load_first(item_id: String) -> Texture2D:
	for candidate in _candidates(item_id):
		var found := _load_png("%s%s.png" % [DIR, candidate])
		if found != null:
			return found
		found = _load_png("%s%s.png" % [STORE_DIR, candidate])
		if found != null:
			return found
	return null


static func _resolve_path(item_id: String) -> String:
	for candidate in _candidates(item_id):
		var repo := "%s%s.png" % [DIR, candidate]
		if FileAccess.file_exists(repo) or ResourceLoader.exists(repo):
			return repo
		var store := "%s%s.png" % [STORE_DIR, candidate]
		if FileAccess.file_exists(store):
			return store
	return ""


static func _candidates(item_id: String) -> Array:
	var out: Array = [item_id]
	if ROLE_ALIASES.has(item_id):
		out.append(str(ROLE_ALIASES[item_id]))
	return out


static func _load_png(path: String) -> Texture2D:
	if path.begins_with("res://"):
		if ResourceLoader.exists(path):
			var loaded = load(path)
			if loaded is Texture2D:
				return loaded
		if not FileAccess.file_exists(path):
			return null
	elif not FileAccess.file_exists(path):
		return null
	var image := Image.new()
	var err := image.load(path if not path.begins_with("res://") else ProjectSettings.globalize_path(path))
	if err != OK:
		return null
	return ImageTexture.create_from_image(image)


static func _glyph(item_id: String) -> String:
	var name := InventoryRules.display_name(item_id)
	if name.length() >= 2:
		return name.substr(0, 2).to_upper()
	if name.length() == 1:
		return name.to_upper()
	return "?"


static func _stamp(image: Image, text: String, color: Color, shadow: Color) -> void:
	var x := 8
	var y := 12
	for i in text.length():
		_draw_char(image, x + 1, y + 1, text.substr(i, 1), shadow)
		_draw_char(image, x, y, text.substr(i, 1), color)
		x += 8


static func _draw_char(image: Image, x: int, y: int, glyph: String, color: Color) -> void:
	var rows: Array = PixelFont.GLYPHS.get(glyph, PixelFont.GLYPHS.get("?", []))
	for row_i in rows.size():
		var bits := str(rows[row_i])
		for col in bits.length():
			if bits.substr(col, 1) != "1":
				continue
			var px := x + col
			var py := y + row_i
			if px >= 0 and py >= 0 and px < 32 and py < 32:
				image.set_pixel(px, py, color)
