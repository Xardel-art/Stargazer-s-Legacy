class_name VirtualViewport
extends Node

## 384×216 framebuffer, drawn with integer nearest-neighbour scale only.

signal clicked(virtual_position: Vector2)

var world: Node2D
var hud_layer: CanvasLayer
var scale := 4
var _sub: SubViewport
var _display: TextureRect
var _root: Control


func _ready() -> void:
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
	get_window().size_changed.connect(_relayout)
	_relayout()


func _relayout() -> void:
	var window := get_window().size
	scale = IsoMath.integer_scale(window.x, window.y, Balance.data)
	var box := IsoMath.letterbox(window.x, window.y, scale, Balance.data)
	_root.position = Vector2.ZERO
	_root.size = Vector2(window)
	_display.position = Vector2(box.position)
	_display.size = Vector2(box.size)


func _on_gui(event: InputEvent) -> void:
	if not (event is InputEventMouseButton):
		return
	var mouse := event as InputEventMouseButton
	if not mouse.pressed or mouse.button_index != MOUSE_BUTTON_LEFT:
		return
	var local := mouse.position - _display.position
	if local.x < 0.0 or local.y < 0.0 or local.x >= _display.size.x or local.y >= _display.size.y:
		return
	clicked.emit(local / float(scale))
