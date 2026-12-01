extends Node

var data: Dictionary = {}


func _ready() -> void:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("balance.json did not parse")
		return
	data = parsed
