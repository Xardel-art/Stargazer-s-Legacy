class_name PauseMenu
extends Control

## Pause, settings, and quit. Keyboard, gamepad, and mouse share one cursor.

signal forfeit_chosen

const TITLE_KEY := {
	"pause": "paused",
	"settings": "settings",
	"confirm": "quit_title",
	"forfeit": "forfeit_title",
	"audio": "audio",
	"graphics": "graphics",
	"gameplay": "gameplay",
	"controls": "controls",
}
const LABEL_KEY := {
	"reset_binds": "reset",
	"forfeit_yes": "forfeit",
	"forfeit_no": "stay",
	"pause_key": "pause",
	"tooltips": "tips",
	"hud_scale": "hud",
	"reduce_flash": "flash",
}

var _model := MenuModel.new()
var _pal: Dictionary = {}
var _nav_at := {}
var _menu_open := false
var _pause_restore := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2.ZERO
	size = Vector2(384, 216)
	_pal = DataIndex.art["palette"]
	set_process(true)


func _process(_delta: float) -> void:
	if not _model.is_closed():
		queue_redraw()


func page() -> String:
	return _model.page()


func show_stack(pages: Array) -> void:
	_model.show_stack(pages)
	_sync()
	queue_redraw()


func set_pointer(point: Vector2) -> void:
	if _model.is_closed():
		return
	var hit := MenuLayout.hit_index(MenuLayout.build(_model.page()), point)
	if hit >= 0 and hit != _model.index:
		_model.index = hit
		queue_redraw()


func clear_pointer() -> void:
	pass


func on_pointer_down(point: Vector2) -> void:
	if _model.is_closed():
		return
	var layout := MenuLayout.build(_model.page())
	var hit := MenuLayout.hit_index(layout, point)
	if hit < 0:
		return
	_model.index = hit
	var row: Dictionary = layout["rows"][hit]
	var kind := str(row["kind"])
	if kind == "slider" and MenuLayout.over_track(row["rect"], point):
		GameSettings.set_audio_ratio(str(row["id"]), MenuLayout.track_ratio(row["rect"], point))
		Audio.play_ui("tick")
		queue_redraw()
		return
	if kind == "button":
		_run(_model.accept())
		return
	if kind == "choice" or kind == "toggle":
		_run(_model.nudge(1))
		return
	if kind == "bind":
		_run(_model.accept())


func handle_input(event: InputEvent) -> bool:
	if not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion):
		return false
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START:
		_run(_model.esc())
		return true
	if _model.capture_action != "" and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			_model.cancel_capture()
			_sync()
			queue_redraw()
		else:
			_run(_model.take_key(event.keycode))
		return true
	if _model.capture_action != "":
		return event is InputEventKey or event is InputEventJoypadButton
	if _model.is_closed():
		if _pressed(event, "ui_cancel"):
			_run(_model.esc())
			return true
		return false
	if _pressed(event, "ui_cancel"):
		_run(_model.esc())
	elif _pressed(event, "ui_accept"):
		_run(_model.accept())
	elif _pressed(event, "ui_up"):
		_model.move(-1)
		_sync()
		queue_redraw()
	elif _pressed(event, "ui_down"):
		_model.move(1)
		_sync()
		queue_redraw()
	elif _pressed(event, "ui_left"):
		_run(_model.nudge(-1))
	elif _pressed(event, "ui_right"):
		_run(_model.nudge(1))
	return true


func _pressed(event: InputEvent, action: String) -> bool:
	if not event.is_action(action):
		return false
	if event is InputEventKey:
		return event.pressed
	if event is InputEventJoypadButton:
		return event.pressed
	if event is InputEventJoypadMotion:
		if absf(event.axis_value) < 0.55:
			return false
		var now := Time.get_ticks_msec()
		if now < int(_nav_at.get(action, 0)):
			return false
		_nav_at[action] = now + 180
		return true
	return false


func _run(cmd: Dictionary) -> void:
	match str(cmd.get("op", "")):
		"quit":
			_sync()
			get_tree().quit()
			return
		"forfeit":
			forfeit_chosen.emit()
			Audio.play_ui("tick")
		"adjust":
			GameSettings.nudge(str(cmd["page"]), str(cmd["id"]), int(cmd["dir"]))
			if str(cmd["page"]) == "audio":
				Audio.play_ui("tick")
		"reset_binds":
			GameSettings.reset_bindings()
			Audio.play_ui("tick")
		"bind":
			GameSettings.assign_binding(str(cmd["id"]), int(cmd["code"]))
			Audio.play_ui("tick")
		"open", "back", "resume", "push", "cancel_capture":
			if str(cmd.get("op", "")) != "cancel_capture":
				Audio.play_ui("tick")
	_sync()
	queue_redraw()


func _sync() -> void:
	var open := not _model.is_closed()
	if open and not _menu_open:
		_pause_restore = Game.paused
	_menu_open = open
	Game.paused = true if open else _pause_restore
	Audio.set_music_preview(_model.page() == "audio")


func _draw() -> void:
	if _model.is_closed() or _pal.is_empty():
		return
	draw_rect(Rect2(0, 0, 384, 216), Color(0.02, 0.015, 0.03, 0.62), true)
	var page := _model.page()
	var layout := MenuLayout.build(page)
	var panel: Rect2i = layout["panel"]
	PixelChrome.panel(self, panel, _pal, false)
	var menu: Dictionary = DataIndex.ui["menu"]
	_centered(str(menu[TITLE_KEY[page]]), panel, int(layout["title_y"]), _c("brass_hi"))
	if page == "confirm":
		_centered(str(menu["quit_body"]), panel, int(layout["body_y"]), _c("brass"))
	elif page == "forfeit":
		_centered(str(menu["forfeit_body"]), panel, int(layout["body_y"]), _c("brass"))
	var rows: Array = layout["rows"]
	for i in rows.size():
		var row: Dictionary = rows[i]
		var rect: Rect2i = row["rect"]
		var selected := i == _model.index
		if selected:
			draw_rect(Rect2(rect), _c("slate_mid"), true)
			draw_rect(Rect2(rect.position.x, rect.position.y, 2, rect.size.y), _c("brass_hi"), true)
		var kind := str(row["kind"])
		var id := str(row["id"])
		var text_y := rect.position.y + int((rect.size.y - 7) / 2.0)
		var color := _c("brass_hi") if selected else _c("brass")
		PixelFont.draw(self, Vector2i(rect.position.x + 6, text_y), _label(id), color)
		var value := _value(id, kind)
		if value != "":
			var value_w := PixelFont.width(value)
			var value_x := rect.position.x + rect.size.x - 4 - value_w
			if kind == "choice":
				PixelFont.draw(self, Vector2i(value_x - 8, text_y), "-", color)
				PixelFont.draw(self, Vector2i(value_x + value_w + 2, text_y), "+", color)
			PixelFont.draw(self, Vector2i(value_x, text_y), value, _c("brass_hi"))
		if kind == "slider":
			var track := MenuLayout.track_rect(rect)
			draw_rect(Rect2(track), _c("outline"), true)
			var percent := int(GameSettings.data["audio"][id])
			var fill_w := int(round(float(track.size.x) * float(percent) / 100.0))
			if fill_w > 0:
				draw_rect(Rect2(track.position.x, track.position.y, fill_w, track.size.y), _c("stream"), true)
	var hint_key := "hint_resume" if page == "pause" else "hint_back"
	_centered(str(menu[hint_key]), Rect2i(0, 0, 384, 216), int(layout["hint_y"]), _c("brass"))


func _label(id: String) -> String:
	var menu: Dictionary = DataIndex.ui["menu"]
	var key := str(LABEL_KEY.get(id, id))
	if menu.has(key):
		return str(menu[key])
	var binds: Dictionary = DataIndex.ui["binds"]
	if binds.has(id):
		return str(binds[id])
	return id


func _value(id: String, kind: String) -> String:
	var menu: Dictionary = DataIndex.ui["menu"]
	if _model.capture_action == id:
		return str(menu["wait"])
	match kind:
		"slider":
			return "%d%%" % int(GameSettings.data["audio"][id])
		"toggle":
			var enabled := false
			if id == "fullscreen":
				enabled = bool(GameSettings.data["graphics"]["fullscreen"])
			elif id == "vsync":
				enabled = bool(GameSettings.data["graphics"]["vsync"])
			elif id == "tooltips":
				enabled = bool(GameSettings.data["gameplay"]["tooltips"])
			elif id == "reduce_flash":
				enabled = bool(GameSettings.data["gameplay"]["reduce_flash"])
			return str(menu["on"] if enabled else menu["off"])
		"choice":
			if id == "scale":
				return "%dX" % int(GameSettings.data["graphics"]["scale"])
			if id == "hud_scale":
				return "%dX" % int(GameSettings.data["gameplay"]["hud_scale"])
			if id == "walk":
				return str(menu[str(GameSettings.data["gameplay"]["walk"])])
		"bind":
			return SettingsStore.key_name(int(GameSettings.data["controls"][id]))
		"info":
			return str(menu["esc"])
	return ""


func _centered(text: String, panel: Rect2i, y: int, color: Color) -> void:
	var text_w := PixelFont.width(text)
	PixelFont.draw(self, Vector2i(panel.position.x + int((panel.size.x - text_w) / 2.0), y), text, color)


func _c(key: String) -> Color:
	return Color(str(_pal[key]))
