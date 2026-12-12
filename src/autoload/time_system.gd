extends Node

var hour := 10
var minute := 0
var _acc := 0.0
var _periods: Array = []
var _rate := 1.0
var _last := ""


func _ready() -> void:
	var clock: Dictionary = DataIndex.overworld["clock"]
	_periods = clock["periods"]
	_rate = float(clock["real_seconds_per_game_minute"])
	_last = period()


func set_clock(next_hour: int, next_minute: int) -> void:
	hour = next_hour
	minute = next_minute
	_last = period()


func _process(delta: float) -> void:
	if Game.paused or Game.inventory_open:
		return
	_acc += delta
	while _acc >= _rate:
		_acc -= _rate
		minute += 1
		if minute >= 60:
			minute = 0
			hour = (hour + 1) % 24
		var now := period()
		if now != _last:
			_last = now
			SignalBus.tod_changed.emit(now)


func period() -> String:
	return IsoMath.period_for(hour, _periods)


func display() -> String:
	return "%02d:%02d" % [hour, minute]


func tint() -> Color:
	for entry in _periods:
		var start := int(entry["start_hour"])
		var finish := int(entry["end_hour"])
		if start <= hour and hour < finish:
			return Color(str(entry["tint"]))
	return Color.WHITE
