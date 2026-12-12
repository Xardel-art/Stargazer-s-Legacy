extends Node

var _viewport: VirtualViewport
var _flow: WorldFlow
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
	var hud := HudChrome.new()
	hud.name = "HudChrome"
	_viewport.hud_layer.add_child(hud)
	_menu = PauseMenu.new()
	_menu.name = "PauseMenu"
	_viewport.hud_layer.add_child(_menu)
	_flow = WorldFlow.new()
	_flow.name = "WorldFlow"
	add_child(_flow)
	_flow.setup(_viewport.world, _viewport.hud_layer)
	_viewport.pointer_moved.connect(hud.set_pointer)
	_viewport.pointer_moved.connect(_menu.set_pointer)
	_viewport.pointer_moved.connect(_flow.set_pointer)
	_viewport.pointer_left.connect(hud.clear_pointer)
	_viewport.pointer_left.connect(_menu.clear_pointer)
	_viewport.pointer_left.connect(_flow.clear_pointer)
	_viewport.pointer_pressed.connect(_menu.on_pointer_down)
	_viewport.pointer_pressed.connect(_flow.on_pointer_down)
	_viewport.clicked.connect(_on_click)


func _on_click(virtual_position: Vector2) -> void:
	if Game.paused:
		return
	_flow.on_click(virtual_position)


func _unhandled_input(event: InputEvent) -> void:
	if _flow != null and _flow.handle_inventory(event):
		return
	if _flow != null and _flow.blocks_cancel() and event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).keycode == KEY_ESCAPE:
			_flow.close_speech()
			return
	if _menu != null and _menu.handle_input(event):
		return
	if Game.paused:
		return
	if _flow != null and _flow.handle_input(event):
		return
	if _flow != null and Game.in_combat:
		if event.is_action_pressed("hotbar_attack"):
			_flow.combat_command("attack")
			Game.flash(0)
		elif event.is_action_pressed("hotbar_power") or event.is_action_pressed("power_cycle"):
			_flow.combat_command("power")
			Game.flash(1)
		elif event.is_action_pressed("hotbar_stance"):
			_flow.combat_command("stance")
			Game.flash(2)
		elif event.is_action_pressed("hotbar_guard"):
			_flow.combat_command("guard")
			Game.flash(3)
		elif event.is_action_pressed("hotbar_item"):
			_flow.combat_command("item")
			Game.flash(4)
		return
	if event.is_action_pressed("hotbar_attack"):
		if not _flow.try_strike():
			Game.show_hint("attack")
		Game.flash(0)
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
		if not Game.use_quick():
			Game.show_hint("item")
		Game.flash(4)
