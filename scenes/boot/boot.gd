extends Node

var _viewport: VirtualViewport
var _room: IsoRoom
var _menu: PauseMenu


func _ready() -> void:
	var problem := DataIndex.validate_or_die()
	if problem != "":
		push_error(problem)
		get_tree().quit(1)
		return
	_viewport = VirtualViewport.new()
	_viewport.name = "VirtualViewport"
	add_child(_viewport)
	_room = IsoRoom.new()
	_viewport.world.add_child(_room)
	_room.setup(DataIndex.zone(Game.zone_id))
	var hud := HudChrome.new()
	hud.name = "HudChrome"
	_viewport.hud_layer.add_child(hud)
	_menu = PauseMenu.new()
	_menu.name = "PauseMenu"
	_viewport.hud_layer.add_child(_menu)
	_viewport.pointer_moved.connect(hud.set_pointer)
	_viewport.pointer_moved.connect(_menu.set_pointer)
	_viewport.pointer_left.connect(hud.clear_pointer)
	_viewport.pointer_left.connect(_menu.clear_pointer)
	_viewport.pointer_pressed.connect(_menu.on_pointer_down)
	_viewport.clicked.connect(_on_click)
	SignalBus.zone_entered.emit(Game.zone_id)


func _on_click(virtual_position: Vector2) -> void:
	if Game.paused:
		return
	_room.on_click(virtual_position)


func _unhandled_input(event: InputEvent) -> void:
	if _menu != null and _menu.handle_input(event):
		return
	if Game.paused:
		return
	if event.is_action_pressed("hotbar_attack"):
		Game.flash(0)
		Game.show_hint("attack")
	elif event.is_action_pressed("hotbar_power") or event.is_action_pressed("power_cycle"):
		Game.cycle_power()
		Game.flash(1)
		Game.show_hint("power_cycle")
	elif event.is_action_pressed("hotbar_stance"):
		Game.cycle_stance()
		Game.flash(2)
		Game.show_hint("stance_toggle")
	elif event.is_action_pressed("hotbar_guard"):
		Game.flash(3)
		Game.show_hint("guard_or_ward")
	elif event.is_action_pressed("hotbar_item"):
		Game.flash(4)
		Game.show_hint("item")
