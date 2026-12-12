extends Node

var hour := 10
var minute := 0
var elapsed_minutes := 0
var _acc := 0.0
var _periods: Array = []
var _rate := 1.0
var _last := ""


func _init() -> void:
	var clock: Dictionary = DataIndex.overworld["clock"]
	_periods = clock["periods"]
	_rate = float(clock["real_seconds_per_game_minute"])
	_last = period()


func set_clock(next_hour: int, next_minute: int) -> void:
	hour = posmod(next_hour, 24)
	minute = clampi(next_minute, 0, 59)
	elapsed_minutes = hour * 60 + minute
	_last = period()


func total_minutes() -> int:
	return elapsed_minutes


func advance_minutes(count: int) -> void:
	for _i in count:
		_advance_one()


func advance_hours(count: int) -> void:
	advance_minutes(count * 60)


func _process(delta: float) -> void:
	if Game.paused or Game.inventory_open or Game.in_combat:
		return
	_acc += delta
	while _acc >= _rate:
		_acc -= _rate
		_advance_one()


func _advance_one() -> void:
	minute += 1
	elapsed_minutes += 1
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
