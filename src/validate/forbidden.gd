class_name ForbiddenScan
extends RefCounted

const KEY_DENY := ["mp", "steam", "mana_points", "mana_point"]


static func walk_keys(value, path: String, errors: Array) -> void:
	if typeof(value) == TYPE_DICTIONARY:
		for key in value.keys():
			var name := str(key)
			if KEY_DENY.has(name.to_lower()):
				errors.append("%s key '%s'" % [path, name])
			walk_keys(value[key], "%s.%s" % [path, name], errors)
	elif typeof(value) == TYPE_ARRAY:
		for i in value.size():
			walk_keys(value[i], "%s[%d]" % [path, i], errors)
