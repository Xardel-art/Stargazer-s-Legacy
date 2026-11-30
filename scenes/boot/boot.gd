extends Node

var _viewport: VirtualViewport
var _room: IsoRoom


func _ready() -> void:
	_bind_input()
	var problem := DataIndex.validate_or_die()
	if problem != "":
		push_error(problem)
		get_tree().quit(1)
		return
	_viewport = VirtualViewport.new()
	add_child(_viewport)
	_room = IsoRoom.new()
	_viewport.world.add_child(_room)
	_room.setup(DataIndex.zone(Game.zone_id))
	var hud := HudChrome.new()
	_viewport.hud_layer.add_child(hud)
	_viewport.clicked.connect(_room.on_click)
	SignalBus.zone_entered.emit(Game.zone_id)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var key := event as InputEventKey
	match key.keycode:
		KEY_1:
			Game.flash(0)
		KEY_2, KEY_Q:
			Game.cycle_power()
			Game.flash(1)
		KEY_3:
			Game.cycle_stance()
			Game.flash(2)
		KEY_4:
			Game.flash(3)
		KEY_5:
			Game.flash(4)
		KEY_ESCAPE:
			Game.paused = not Game.paused
	add_to_group("m1_boot")


func _bind_input() -> void:
	_key("move_north", KEY_W)
	_key("move_north", KEY_UP)
	_key("move_south", KEY_S)
	_key("move_south", KEY_DOWN)
	_key("move_west", KEY_A)
	_key("move_west", KEY_LEFT)
	_key("move_east", KEY_D)
	_key("move_east", KEY_RIGHT)


func _key(action: String, code: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var event := InputEventKey.new()
	event.keycode = code
	InputMap.action_add_event(action, event)
