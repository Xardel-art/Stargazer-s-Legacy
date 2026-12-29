class_name AquariusTerrain
extends Node2D

## Reusable 4-layer Aquarius exterior ground.
## The 64×32 tile grid stays on IsoRoom for logic, collision, movement, and combat.
## Layer 1 blends seamless screen-space terrain. Layer 2 paints wear and dampness.
## Layer 3 scatters off-grid decals. Layer 4 adds canal curbs and contact shade.

const SAMPLE := 8
const TEX_ROOT := "res://assets/art/aquarius/terrain/"
const SHADER_PATH := "res://src/render/aquarius_terrain.gdshader"
const CURB_SHADER_PATH := "res://src/render/aquarius_curb.gdshader"

static var _cache := {}

var _origin := Vector2.ZERO
var _width := 0
var _height := 0
var _baked := {}


func build(zone: Dictionary, origin: Vector2, tiles: Dictionary, rows: PackedStringArray, width: int, height: int) -> void:
	_origin = origin
	_width = width
	_height = height
	name = "AquariusTerrain"
	z_index = 0
	var zone_id := str(zone.get("id", ""))
	var key := "%s:%d:%d" % [zone_id, width, height]
	var baked: Dictionary = _cache.get(key, {})
	if baked.is_empty():
		baked = _bake_weights(zone_id, tiles, rows)
		_cache[key] = baked
	_baked = baked
	_place_canvas(baked)
	_place_canal_curbs(tiles, rows)
	_place_decals(zone_id, tiles, rows)
	_place_building_shade(zone_id)


static func clear_cache() -> void:
	_cache.clear()


func _bake_weights(zone_id: String, tiles: Dictionary, rows: PackedStringArray) -> Dictionary:
	var classes := _class_grid(tiles, rows)
	var sw := _width * SAMPLE
	var sh := _height * SAMPLE
	var img_a := Image.create(sw, sh, false, Image.FORMAT_RGBA8)
	var img_b := Image.create(sw, sh, false, Image.FORMAT_RGBA8)
	for sy in sh:
		for sx in sw:
			var mx := (float(sx) + 0.5) / float(SAMPLE)
			var my := (float(sy) + 0.5) / float(SAMPLE)
			var acc: Array = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
			var total := 0.0
			var cx := int(floor(mx))
			var cy := int(floor(my))
			for oy in range(-2, 3):
				for ox in range(-2, 3):
					var tx := cx + ox
					var ty := cy + oy
					if tx < 0 or ty < 0 or tx >= _width or ty >= _height:
						continue
					var dx := mx - (float(tx) + 0.5)
					var dy := my - (float(ty) + 0.5)
					var w := exp(-(dx * dx + dy * dy) / 0.62)
					acc[classes[ty * _width + tx]] = float(acc[classes[ty * _width + tx]]) + w
					total += w
			if total <= 0.0:
				img_a.set_pixel(sx, sy, Color(1, 0, 0, 0))
				img_b.set_pixel(sx, sy, Color(0, 0, 0, 0))
				continue
			img_a.set_pixel(sx, sy, Color(float(acc[0]) / total, float(acc[1]) / total, float(acc[2]) / total, float(acc[3]) / total))
			var wear := _wear_at(classes, mx, my)
			var damp := _damp_at(classes, mx, my, zone_id)
			img_b.set_pixel(sx, sy, Color(float(acc[4]) / total, float(acc[5]) / total, wear, damp))
	var min_p := Vector2(INF, INF)
	var max_p := Vector2(-INF, -INF)
	for y in _height:
		for x in _width:
			var foot := IsoMath.project(x, y, 0, _origin, Balance.data)
			min_p.x = minf(min_p.x, foot.x - 32.0)
			min_p.y = minf(min_p.y, foot.y - 16.0)
			max_p.x = maxf(max_p.x, foot.x + 32.0)
			max_p.y = maxf(max_p.y, foot.y + 16.0)
	var canvas_origin := Vector2(floorf(min_p.x), floorf(min_p.y))
	var canvas_size := Vector2(ceilf(max_p.x) - canvas_origin.x, ceilf(max_p.y) - canvas_origin.y)
	return {
		"weights_a": ImageTexture.create_from_image(img_a),
		"weights_b": ImageTexture.create_from_image(img_b),
		"origin": canvas_origin,
		"size": canvas_size,
	}


func _place_canvas(baked: Dictionary) -> void:
	var canvas_size: Vector2 = baked["size"]
	var fill := Image.create(int(canvas_size.x), int(canvas_size.y), false, Image.FORMAT_RGBA8)
	fill.fill(Color.WHITE)
	var sprite := Sprite2D.new()
	sprite.name = "TerrainCanvas"
	sprite.texture = ImageTexture.create_from_image(fill)
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = baked["origin"]
	var mat := ShaderMaterial.new()
	mat.shader = load(SHADER_PATH)
	mat.set_shader_parameter("weights_a", baked["weights_a"])
	mat.set_shader_parameter("weights_b", baked["weights_b"])
	mat.set_shader_parameter("grass_tex", load(TEX_ROOT + "grass.png"))
	mat.set_shader_parameter("dirt_tex", load(TEX_ROOT + "dirt.png"))
	mat.set_shader_parameter("stone_tex", load(TEX_ROOT + "flagstone.png"))
	mat.set_shader_parameter("silt_tex", load(TEX_ROOT + "silt.png"))
	mat.set_shader_parameter("water_tex", load(TEX_ROOT + "water.png"))
	mat.set_shader_parameter("plank_tex", load(TEX_ROOT + "planks.png"))
	mat.set_shader_parameter("curb_tex", load(TEX_ROOT + "curb.png"))
	mat.set_shader_parameter("canvas_origin", baked["origin"])
	mat.set_shader_parameter("canvas_size", canvas_size)
	mat.set_shader_parameter("iso_origin", _origin)
	mat.set_shader_parameter("map_size", Vector2(_width, _height))
	var tint := Color(0.78, 0.86, 0.9, 1)
	if not Game.session.is_empty():
		tint = AquariusRules.water_tint(Game.session)
	mat.set_shader_parameter("water_tint", tint)
	mat.set_shader_parameter("ambient_tint", Color.WHITE)
	sprite.material = mat
	add_child(sprite)


func _class_grid(tiles: Dictionary, rows: PackedStringArray) -> PackedInt32Array:
	var grid := PackedInt32Array()
	grid.resize(_width * _height)
	for y in _height:
		var row := rows[y]
		for x in _width:
			var kind := str(tiles.get(row.substr(x, 1), "grass"))
			grid[y * _width + x] = _class_for(kind, x, y, tiles, rows)
	return grid


func _class_for(kind: String, x: int, y: int, tiles: Dictionary, rows: PackedStringArray) -> int:
	if kind == "water":
		return 4
	if kind == "planks":
		return 5
	if kind in ["cobble", "stone", "well", "lamp"] or (kind == "crate" and y < 23):
		return 2
	if kind == "dirt" or kind == "willow":
		if _near_class_kind(x, y, tiles, rows, "water"):
			return 3
		return 1
	if kind == "crate" and y >= 23:
		return 5
	return 0


func _near_class_kind(x: int, y: int, tiles: Dictionary, rows: PackedStringArray, want: String) -> bool:
	for oy in range(-1, 2):
		for ox in range(-1, 2):
			var nx := x + ox
			var ny := y + oy
			if nx < 0 or ny < 0 or nx >= _width or ny >= _height:
				continue
			if str(tiles.get(rows[ny].substr(nx, 1), "")) == want:
				return true
	return false


func _wear_at(classes: PackedInt32Array, mx: float, my: float) -> float:
	var x := int(round(mx))
	var y := int(round(my))
	if not _in_map(x, y):
		return 0.0
	var here := classes[y * _width + x]
	if here != 1 and here != 2 and here != 5:
		return 0.0
	var cx := mx - (float(x) + 0.5)
	var center := 1.0 - clampf(absf(cx) * 1.35, 0.0, 1.0)
	var along := 0.55 + 0.45 * _noise(mx * 0.28, my * 0.7, 44)
	return center * along * (0.5 if here == 2 else 0.82)


func _damp_at(classes: PackedInt32Array, mx: float, my: float, zone_id: String) -> float:
	var damp := 0.0
	var x := int(round(mx))
	var y := int(round(my))
	for oy in range(-2, 3):
		for ox in range(-2, 3):
			var nx := x + ox
			var ny := y + oy
			if not _in_map(nx, ny):
				continue
			if classes[ny * _width + nx] == 4:
				var dx := mx - (float(nx) + 0.5)
				var dy := my - (float(ny) + 0.5)
				damp = maxf(damp, 1.0 - clampf(sqrt(dx * dx + dy * dy) / 2.3, 0.0, 1.0))
	if zone_id == "situla":
		var wx := mx - 18.5
		var wy := my - 14.5
		damp = maxf(damp, 1.0 - clampf(sqrt(wx * wx + wy * wy) / 2.8, 0.0, 1.0))
	if zone_id == "saint_caelum":
		var cx := mx - 2.0
		var cy := my - 12.0
		damp = maxf(damp, 1.0 - clampf(sqrt(cx * cx + cy * cy) / 3.2, 0.0, 1.0))
	return damp * (0.7 + 0.3 * _noise(mx, my, 63))


func _place_canal_curbs(tiles: Dictionary, rows: PackedStringArray) -> void:
	var host := Node2D.new()
	host.name = "CanalCurbs"
	host.z_index = 0
	add_child(host)
	if not FileAccess.file_exists(TEX_ROOT + "curb_lip_se.png"):
		return
	for y in _height:
		for x in _width:
			var kind := str(tiles.get(rows[y].substr(x, 1), ""))
			if kind == "water" or kind == "planks":
				continue
			if _near_kind(x, y, tiles, rows, ["planks"]):
				continue
			for delta in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx: int = x + delta.x
				var ny: int = y + delta.y
				if nx < 0 or ny < 0 or nx >= _width or ny >= _height:
					continue
				if str(tiles.get(rows[ny].substr(nx, 1), "")) != "water":
					continue
				if _near_kind(nx, ny, tiles, rows, ["planks"]):
					continue
				var land := IsoMath.project(x, y, 0, _origin, Balance.data)
				var water := IsoMath.project(nx, ny, 0, _origin, Balance.data)
				# Sit the coping on the shared bank edge, then clip water and plank pixels.
				var edge := land.lerp(water, 0.46)
				var sprite := Sprite2D.new()
				# +x / -x edges run down-right; +y / -y edges run down-left.
				var se: bool = delta.x != 0
				sprite.texture = load(TEX_ROOT + ("curb_lip_se.png" if se else "curb_lip_sw.png"))
				sprite.centered = true
				sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				sprite.position = Vector2(roundf(edge.x), roundf(edge.y))
				sprite.material = _curb_material()
				host.add_child(sprite)


func _curb_material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load(CURB_SHADER_PATH)
	mat.set_shader_parameter("weights_b", _baked.get("weights_b"))
	mat.set_shader_parameter("canvas_origin", _baked.get("origin", Vector2.ZERO))
	mat.set_shader_parameter("canvas_size", _baked.get("size", Vector2.ONE))
	mat.set_shader_parameter("iso_origin", _origin)
	mat.set_shader_parameter("map_size", Vector2(_width, _height))
	return mat


func _place_decals(zone_id: String, tiles: Dictionary, rows: PackedStringArray) -> void:
	var host := Node2D.new()
	host.name = "Decals"
	host.z_index = 0
	add_child(host)
	_place_puddles(host, zone_id, tiles, rows)
	for y in _height:
		for x in _width:
			var kind := str(tiles.get(rows[y].substr(x, 1), "grass"))
			var h := _hash(x, y, 9)
			var foot := IsoMath.project(float(x) + 0.37, float(y) + 0.61, 0, _origin, Balance.data)
			var ox := float((h % 19) - 9)
			var oy := float(((h >> 5) % 11) - 5)
			var on_soft_ground := kind in ["grass", "dirt", "timber", "willow"]
			var in_building := _inside_building(zone_id, x, y)
			if on_soft_ground and not in_building and (kind in ["timber", "willow"] or _near_kind(x, y, tiles, rows, ["timber", "willow"])):
				if h % 2 == 0:
					_add_decal(host, "decal_tuft.png", foot + Vector2(ox, oy))
				if (kind == "willow" or _near_kind(x, y, tiles, rows, ["willow"])) and h % 3 == 0:
					_add_decal(host, "decal_leaves.png", foot + Vector2(-ox * 0.7, oy + 3.0))
			if on_soft_ground and not in_building and _near_building(zone_id, x, y) and h % 3 == 0:
				_add_decal(host, "decal_tuft.png", foot + Vector2(ox * 0.8, oy))
			if kind == "grass" and not in_building and _near_kind(x, y, tiles, rows, ["cobble", "dirt"]) and h % 4 == 0:
				_add_decal(host, "decal_clover.png", foot + Vector2(ox * 0.5, oy))
			if kind == "grass" and h % 9 == 0 and not _path_center(zone_id, x, y, kind):
				_add_decal(host, "decal_pebbles.png", foot + Vector2(ox, oy))
			if zone_id in ["saint_caelum", "situla"] and kind == "grass" and not in_building and h % 3 == 0:
				_add_decal(host, "decal_tuft.png", foot + Vector2(ox * 0.6, oy * 0.5))
			if zone_id in ["saint_caelum", "situla"] and kind in ["grass", "dirt"] and not in_building and h % 5 == 0:
				_add_decal(host, "decal_leaves.png", foot + Vector2(-ox * 0.4, oy + 2.0))
			if zone_id in ["saint_caelum", "situla"] and kind == "dirt" and h % 4 == 0 and not _path_center(zone_id, x, y, kind):
				_add_decal(host, "decal_pebbles.png", foot + Vector2(ox * 0.5, oy * 0.4))
			if kind in ["cobble", "stone"] and h % 15 == 0 and not _path_center(zone_id, x, y, kind):
				_add_decal(host, "decal_crack.png", foot + Vector2(ox * 0.4, oy * 0.3))


func _place_puddles(host: Node2D, zone_id: String, tiles: Dictionary, rows: PackedStringArray) -> void:
	var sites: Array[Vector2i] = []
	if zone_id == "situla":
		sites = [Vector2i(17, 16), Vector2i(21, 18), Vector2i(16, 23), Vector2i(27, 18)]
	for y in _height:
		for x in _width:
			var kind := str(tiles.get(rows[y].substr(x, 1), ""))
			if kind in ["water", "planks"]:
				continue
			if _near_kind(x, y, tiles, rows, ["water"]) and _hash(x, y, 21) % 11 == 0:
				sites.append(Vector2i(x, y))
	var used := {}
	for cell in sites:
		var stamp := "%d,%d" % [cell.x, cell.y]
		if used.has(stamp):
			continue
		if _inside_building(zone_id, cell.x, cell.y):
			continue
		var site_kind := str(tiles.get(rows[cell.y].substr(cell.x, 1), ""))
		if site_kind in ["water", "planks", "timber", "willow", "well"]:
			continue
		used[stamp] = true
		var h := _hash(cell.x, cell.y, 33)
		var foot := IsoMath.project(float(cell.x) + 0.28, float(cell.y) + 0.54, 0, _origin, Balance.data)
		var stem := "decal_puddle.png"
		if h % 3 == 1:
			stem = "decal_puddle_b.png"
		elif h % 3 == 2:
			stem = "decal_puddle_c.png"
		_add_decal(host, stem, foot + Vector2(float((h % 13) - 6), float(((h >> 4) % 7) - 3)))


func _inside_building(zone_id: String, x: int, y: int) -> bool:
	for row in AquariusRules.buildings_on(zone_id):
		for cell in row.get("footprint", []):
			if typeof(cell) != TYPE_ARRAY or cell.size() < 2:
				continue
			if int(cell[0]) == x and int(cell[1]) == y:
				return true
	return false


func _near_building(zone_id: String, x: int, y: int) -> bool:
	for row in AquariusRules.buildings_on(zone_id):
		for cell in row.get("footprint", []):
			if typeof(cell) != TYPE_ARRAY or cell.size() < 2:
				continue
			if absi(int(cell[0]) - x) + absi(int(cell[1]) - y) <= 2:
				return true
	return false


func _path_center(zone_id: String, x: int, y: int, kind: String) -> bool:
	if kind in ["cobble", "dirt"] and zone_id == "situla":
		if x >= 17 and x <= 20:
			return true
		if y >= 13 and y <= 15 and x >= 15 and x <= 22:
			return true
	if kind == "cobble" and zone_id == "canal_road" and x >= 9 and x <= 11:
		return true
	if zone_id == "saint_caelum" and kind in ["cobble", "dirt"] and x >= 10 and x <= 13:
		return true
	return false


func _place_building_shade(zone_id: String) -> void:
	var host := Node2D.new()
	host.name = "ContactShade"
	host.z_index = 0
	add_child(host)
	for row in AquariusRules.buildings_on(zone_id):
		var foot := IsoMath.project(int(row.get("x", 0)), int(row.get("y", 0)), 0, _origin, Balance.data)
		var radius := 34.0 if str(row.get("id", "")).contains("well") else 48.0
		_add_shade(host, foot, radius)


func _add_decal(host: Node2D, stem: String, at: Vector2) -> void:
	var path := TEX_ROOT + stem
	if not FileAccess.file_exists(path):
		return
	var sprite := Sprite2D.new()
	sprite.texture = load(path)
	sprite.centered = true
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = Vector2(roundf(at.x), roundf(at.y))
	host.add_child(sprite)


func _add_shade(host: Node2D, foot: Vector2, radius: float) -> void:
	var image := Image.create(int(radius * 2.0), int(radius), false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var cx := radius
	var cy := radius * 0.5
	for py in image.get_height():
		for px in image.get_width():
			var dx := (float(px) - cx) / radius
			var dy := (float(py) - cy) / (radius * 0.42)
			var d := dx * dx + dy * dy
			if d <= 1.0:
				image.set_pixel(px, py, Color(0.14, 0.10, 0.07, 0.34 * (1.0 - d)))
	var sprite := Sprite2D.new()
	sprite.texture = ImageTexture.create_from_image(image)
	sprite.centered = true
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = Vector2(roundf(foot.x), roundf(foot.y + 4.0))
	host.add_child(sprite)


func _near_kind(x: int, y: int, tiles: Dictionary, rows: PackedStringArray, kinds: Array) -> bool:
	for oy in range(-1, 2):
		for ox in range(-1, 2):
			if ox == 0 and oy == 0:
				continue
			var nx := x + ox
			var ny := y + oy
			if nx < 0 or ny < 0 or nx >= _width or ny >= _height:
				continue
			if str(tiles.get(rows[ny].substr(nx, 1), "")) in kinds:
				return true
	return false


func _noise(mx: float, my: float, salt: int) -> float:
	return float(_hash(int(floor(mx * 3.0)), int(floor(my * 3.0)), salt) % 1000) / 999.0


func _hash(x: int, y: int, salt: int) -> int:
	return absi((x * 73856093) ^ (y * 19349663) ^ (salt * 83492791))


func _in_map(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < _width and y < _height
