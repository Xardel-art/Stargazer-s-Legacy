class_name VirtualViewport
extends Node

## 768×432 framebuffer, drawn with integer nearest-neighbour scale only.

signal clicked(virtual_position: Vector2)
signal pointer_moved(virtual_position: Vector2)
signal pointer_left
signal pointer_pressed(virtual_position: Vector2)
signal pointer_released(virtual_position: Vector2)
signal wheel(up: bool)
signal pan_drag(delta: Vector2)
signal pan_ended

var world: Node2D
var hud_layer: CanvasLayer
var scale := 2
var _sub: SubViewport
var _display: TextureRect
var _root: Control
var _panning := false
var _pan_last := Vector2.ZERO
var _left_down := false
var _left_start := Vector2.ZERO
var _left_panning := false
const LEFT_DRAG_PX := 6.0


func _ready() -> void:
	build()
	if get_window() != null:
		if not get_window().size_changed.is_connected(_relayout):
			get_window().size_changed.connect(_relayout)
		_relayout()


func build() -> void:
	if hud_layer != null:
		return
	_sub = SubViewport.new()
	_sub.name = "NativeFramebuffer"
	_sub.size = Vector2i(int(Balance.data["camera"]["virtual_width"]), int(Balance.data["camera"]["virtual_height"]))
	_sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_sub.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_sub.snap_2d_transforms_to_pixel = true
	_sub.snap_2d_vertices_to_pixel = true
	_sub.transparent_bg = false
	_sub.disable_3d = true
	_sub.handle_input_locally = false
	add_child(_sub)

	world = Node2D.new()
	world.name = "World"
	_sub.add_child(world)

	hud_layer = CanvasLayer.new()
	hud_layer.name = "HudLayer"
	_sub.add_child(hud_layer)

	_root = Control.new()
	_root.name = "Letterbox"
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	_display = TextureRect.new()
	_display.texture = _sub.get_texture()
	_display.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_display.stretch_mode = TextureRect.STRETCH_SCALE
	_display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_display)
	_root.gui_input.connect(_on_gui)
	if is_inside_tree() and get_window() != null:
		get_window().size_changed.connect(_relayout)
		_relayout()


static func to_virtual(mouse_in_root: Vector2, display_origin: Vector2, display_scale: int) -> Vector2:
	if display_scale <= 0:
		return Vector2(-1, -1)
	return (mouse_in_root - display_origin) / float(display_scale)


func relayout() -> void:
	_relayout()


func _relayout() -> void:
	var window := get_window().size
	var fit := IsoMath.integer_scale(window.x, window.y, Balance.data)
	var chosen := fit
	if is_instance_valid(GameSettings):
		chosen = GameSettings.chosen_scale()
	scale = SettingsStore.effective_scale(chosen, fit)
	var box := IsoMath.letterbox(window.x, window.y, scale, Balance.data)
	_root.position = Vector2.ZERO
	_root.size = Vector2(window)
	_display.position = Vector2(box.position)
	_display.size = Vector2(box.size)


func _on_gui(event: InputEvent) -> void:
	if not (event is InputEventMouse):
		return
	var mouse := event as InputEventMouse
	var local := mouse.position - _display.position
	var inside := local.x >= 0.0 and local.y >= 0.0 and local.x < _display.size.x and local.y < _display.size.y
	var virtual := to_virtual(mouse.position, _display.position, scale)
	if event is InputEventMouseMotion:
		if inside and scale > 0:
			pointer_moved.emit(virtual)
		else:
			pointer_left.emit()
		if _left_down and not _left_panning and inside and virtual.distance_to(_left_start) > LEFT_DRAG_PX:
			_left_panning = true
			_panning = true
			_pan_last = virtual
		if _panning and inside and scale > 0:
			pan_drag.emit(_pan_last - virtual)
			_pan_last = virtual
		return
	if scale <= 0 or not (event is InputEventMouseButton):
		return
	var button := event as InputEventMouseButton
	if button.button_index == MOUSE_BUTTON_WHEEL_UP and button.pressed and inside:
		wheel.emit(true)
		return
	if button.button_index == MOUSE_BUTTON_WHEEL_DOWN and button.pressed and inside:
		wheel.emit(false)
		return
	if button.button_index == MOUSE_BUTTON_RIGHT or button.button_index == MOUSE_BUTTON_MIDDLE:
		if button.pressed and inside:
			_panning = true
			_pan_last = virtual
		elif not button.pressed:
			_panning = false
			pan_ended.emit()
		return
	if button.button_index != MOUSE_BUTTON_LEFT:
		return
	if not inside:
		virtual = Vector2(-1, -1)
	if button.pressed:
		if not inside:
			return
		_left_down = true
		_left_panning = false
		_left_start = virtual
		pointer_moved.emit(virtual)
		pointer_pressed.emit(virtual)
	else:
		if _left_panning:
			_panning = false
			pan_ended.emit()
		elif _left_down and inside:
			clicked.emit(virtual)
		_left_down = false
		_left_panning = false
		pointer_released.emit(virtual)
