class_name UiKit
extends RefCounted

## 70/30 dark-slate and tarnished-brass UI kit. Nearest-neighbour 9-slice only.

const UI_DIR := "res://assets/ui/"
const PORTRAIT_DIR := "res://assets/portraits/"
const PORTRAIT_IDS := ["aldric", "cinderella", "cinderella_child", "garret", "milo", "tessa", "villager"]
const BTN_MARGIN := 12
const FRAME_MARGIN := 24
const HUD_MARGIN := 18
const CREST_SRC := Rect2(171, 18, 66, 42)

static var _cache: Dictionary = {}


static func tex(path: String) -> Texture2D:
	if _cache.has(path):
		return _cache[path]
	if not ResourceLoader.exists(path) and not FileAccess.file_exists(path):
		_cache[path] = null
		return null
	var loaded = load(path)
	_cache[path] = loaded
	return loaded


static func ui(name: String) -> Texture2D:
	return tex(UI_DIR + name)


static func portrait_id(role: String) -> String:
	if role in PORTRAIT_IDS:
		return role
	if role.begins_with("cinderella"):
		return "cinderella_child" if role.contains("child") else "cinderella"
	return "villager"


static func portrait(role: String, mouth_open: bool) -> Texture2D:
	var id := portrait_id(role)
	var suffix := "open" if mouth_open else "closed"
	var path := "%s%s_%s.png" % [PORTRAIT_DIR, id, suffix]
	var found := tex(path)
	if found != null:
		return found
	return tex("%svillager_%s.png" % [PORTRAIT_DIR, suffix])


static func pitch_hz(role: String) -> float:
	match portrait_id(role):
		"aldric":
			return 210.0
		"garret":
			return 155.0
		"cinderella":
			return 370.0
		"cinderella_child":
			return 430.0
		"milo":
			return 350.0
		"tessa":
			return 320.0
		_:
			return 260.0


static func draw_nine(canvas: CanvasItem, texture: Texture2D, dest: Rect2, margin: int) -> void:
	if texture == null:
		return
	var tw := float(texture.get_width())
	var th := float(texture.get_height())
	if tw <= 0.0 or th <= 0.0 or dest.size.x <= 0.0 or dest.size.y <= 0.0:
		return
	var m := float(mini(margin, int(mini(tw, th) / 2.0)))
	var dx := dest.position.x
	var dy := dest.position.y
	var dw := dest.size.x
	var dh := dest.size.y
	var inner_w := maxf(0.0, dw - m * 2.0)
	var inner_h := maxf(0.0, dh - m * 2.0)
	var src_inner_w := maxf(0.0, tw - m * 2.0)
	var src_inner_h := maxf(0.0, th - m * 2.0)
	_blit(canvas, texture, Rect2(dx, dy, m, m), Rect2(0, 0, m, m))
	_blit(canvas, texture, Rect2(dx + dw - m, dy, m, m), Rect2(tw - m, 0, m, m))
	_blit(canvas, texture, Rect2(dx, dy + dh - m, m, m), Rect2(0, th - m, m, m))
	_blit(canvas, texture, Rect2(dx + dw - m, dy + dh - m, m, m), Rect2(tw - m, th - m, m, m))
	if inner_w > 0.0:
		_blit(canvas, texture, Rect2(dx + m, dy, inner_w, m), Rect2(m, 0, src_inner_w, m))
		_blit(canvas, texture, Rect2(dx + m, dy + dh - m, inner_w, m), Rect2(m, th - m, src_inner_w, m))
	if inner_h > 0.0:
		_blit(canvas, texture, Rect2(dx, dy + m, m, inner_h), Rect2(0, m, m, src_inner_h))
		_blit(canvas, texture, Rect2(dx + dw - m, dy + m, m, inner_h), Rect2(tw - m, m, m, src_inner_h))
	if inner_w > 0.0 and inner_h > 0.0:
		_blit(canvas, texture, Rect2(dx + m, dy + m, inner_w, inner_h), Rect2(m, m, src_inner_w, src_inner_h))


static func draw_dialogue_frame(canvas: CanvasItem, dest: Rect2) -> void:
	var texture := ui("dialogue_frame.png")
	if texture == null:
		return
	# Keep corner brackets intact and stamp the Aquarius crest at native size.
	draw_nine(canvas, texture, dest, FRAME_MARGIN)
	var top_mid := Rect2(dest.position.x + FRAME_MARGIN, dest.position.y, dest.size.x - FRAME_MARGIN * 2, FRAME_MARGIN)
	_blit(canvas, texture, top_mid, Rect2(FRAME_MARGIN, 0, texture.get_width() - FRAME_MARGIN * 2, 16))
	var crest_w := CREST_SRC.size.x
	var crest_h := CREST_SRC.size.y
	var crest_dest := Rect2(
		dest.position.x + (dest.size.x - crest_w) * 0.5,
		dest.position.y + 6,
		crest_w,
		crest_h
	)
	_blit(canvas, texture, crest_dest, CREST_SRC)


static func draw_quest_frame(canvas: CanvasItem, dest: Rect2) -> void:
	draw_nine(canvas, ui("quest_frame.png"), dest, FRAME_MARGIN)


static func draw_hud_panel(canvas: CanvasItem, dest: Rect2) -> void:
	draw_nine(canvas, ui("hud_panel.png"), dest, HUD_MARGIN)


static func draw_button(canvas: CanvasItem, dest: Rect2, state: String) -> void:
	var name := "btn_normal.png"
	if state == "pressed":
		name = "btn_pressed.png"
	elif state == "hover":
		name = "btn_hover.png"
	draw_nine(canvas, ui(name), dest, BTN_MARGIN)


static func draw_compass(canvas: CanvasItem, dest: Rect2) -> void:
	var texture := ui("compass_bezel.png")
	if texture == null:
		return
	canvas.draw_texture_rect(texture, dest, false)


static func draw_portrait(canvas: CanvasItem, dest: Rect2, role: String, mouth_open: bool) -> void:
	draw_quest_frame(canvas, dest)
	var inset := 8.0
	var inner := Rect2(dest.position.x + inset, dest.position.y + inset, dest.size.x - inset * 2.0, dest.size.y - inset * 2.0)
	canvas.draw_rect(inner, Color(0.07, 0.06, 0.07, 1), true)
	var texture := portrait(role, mouth_open)
	if texture == null:
		return
	var side := minf(inner.size.x, inner.size.y)
	var at := Vector2(inner.position.x + (inner.size.x - side) * 0.5, inner.position.y + (inner.size.y - side) * 0.5)
	canvas.draw_texture_rect(texture, Rect2(at, Vector2(side, side)), false)


static func _blit(canvas: CanvasItem, texture: Texture2D, dest: Rect2, src: Rect2) -> void:
	if dest.size.x <= 0.0 or dest.size.y <= 0.0 or src.size.x <= 0.0 or src.size.y <= 0.0:
		return
	canvas.draw_texture_rect_region(texture, dest, src)
