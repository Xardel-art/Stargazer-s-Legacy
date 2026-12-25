class_name FigureDress
extends Node2D

## Presentation-only gear and wounds. Reads tracked equipment and HP. Does not change combat.

var _weapon: Sprite2D
var _shield: Sprite2D
var _wound: Sprite2D
var _combat_unit: Dictionary = {}


func _ready() -> void:
	_weapon = _layer()
	_shield = _layer()
	_wound = _layer()
	set_process(true)


func show_unit(unit: Dictionary) -> void:
	_combat_unit = unit


func clear_unit() -> void:
	_combat_unit = {}


func _process(_delta: float) -> void:
	var pc := _combat_unit if not _combat_unit.is_empty() else _pc()
	if pc.is_empty():
		return
	var flip := _mirrored()
	_weapon.flip_h = flip
	_shield.flip_h = flip
	_wound.flip_h = flip
	# Painterly L3 figures keep weapons sheathed as drawn. No floating gear overlay.
	_weapon.visible = false
	_shield.visible = false
	_show(_wound, _wound_path(_hp_frac(pc)))
	_align_to_host()


static func wound_frac(unit: Dictionary) -> float:
	return _hp_frac_static(unit)


static func dress_foe(sprite: Sprite2D, unit: Dictionary) -> void:
	if sprite == null:
		return
	if bool(sprite.get_meta("modular_bandit", false)):
		var wound := sprite.get_node_or_null("Wound") as Sprite2D
		if wound != null:
			wound.visible = false
		return
	var wound := sprite.get_node_or_null("Wound") as Sprite2D
	if wound == null:
		wound = Sprite2D.new()
		wound.name = "Wound"
		wound.centered = false
		wound.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		wound.position = Vector2.ZERO
		sprite.add_child(wound)
	var path := _wound_path_static(_hp_frac_static(unit))
	if path == "":
		wound.visible = false
		return
	wound.texture = load(path)
	wound.visible = true
	wound.position = Vector2.ZERO


func _layer() -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = Vector2(-16, -58)
	add_child(sprite)
	return sprite


func _show(sprite: Sprite2D, path: String) -> void:
	if path == "" or not FileAccess.file_exists(path):
		sprite.visible = false
		return
	sprite.texture = load(path)
	sprite.visible = true


func _gear_path(weapon: String) -> String:
	match weapon:
		"dagger":
			return "res://assets/art/characters/gear_dagger.png"
		"spear":
			return "res://assets/art/characters/gear_spear.png"
		"staff":
			return "res://assets/art/characters/gear_staff.png"
		"sword", "axe", "mace", "warhammer":
			return "res://assets/art/characters/gear_sword.png"
		_:
			return "res://assets/art/characters/gear_sword.png"


func _wound_path(frac: float) -> String:
	if frac < 0.4:
		return "res://assets/art/characters/wound_bad.png"
	if frac < 0.75:
		return "res://assets/art/characters/wound_cut.png"
	return ""


static func _wound_path_static(frac: float) -> String:
	if frac < 0.4:
		return "res://assets/art/characters/wound_bad.png"
	if frac < 0.75:
		return "res://assets/art/characters/wound_cut.png"
	return ""


static func _hp_frac_static(unit: Dictionary) -> float:
	var hp := float(unit.get("hp", 1))
	var max_hp := float(unit.get("max_hp", 0))
	if max_hp <= 0.0:
		max_hp = maxf(hp, 1.0)
	return hp / max_hp


func _hp_frac(unit: Dictionary) -> float:
	var hp := float(unit.get("hp", 1))
	var max_hp := float(unit.get("max_hp", 0))
	if max_hp <= 0.0 and unit.has("stats") and unit.has("cores"):
		max_hp = float(M7Formulas.hp_max(unit["stats"], unit["cores"], M7Data.rules(), M7Cores.passives(unit["cores"])))
		max_hp += float(unit.get("bonus_max_hp", 0))
	if max_hp <= 0.0 and unit.has("stats"):
		var mana_level := 1
		if unit.has("mana") and typeof(unit["mana"]) == TYPE_DICTIONARY:
			mana_level = int(unit["mana"].get("level", 1))
		max_hp = float(Formulas.max_hp(unit["stats"], mana_level, Balance.data))
	if max_hp <= 0.0:
		max_hp = maxf(hp, 1.0)
	return hp / max_hp


func _align_to_host() -> void:
	var host := get_parent()
	if host == null:
		return
	for child in host.get_children():
		if child is Sprite2D and (child as Sprite2D).texture != null and (child as Sprite2D).name != "Wound":
			var sprite := child as Sprite2D
			var pos := Vector2(-sprite.texture.get_width() / 2.0, -sprite.texture.get_height())
			_weapon.position = pos
			_shield.position = pos
			_wound.position = pos
			return


func _mirrored() -> bool:
	var host := get_parent()
	if host == null:
		return false
	for child in host.get_children():
		if child is Sprite2D and (child as Sprite2D).texture != null and (child as Sprite2D).name != "Wound":
			if (child as Sprite2D).hframes == 4:
				return int((child as Sprite2D).frame) % 2 == 1
			return (child as Sprite2D).flip_h
	return false


func _pc() -> Dictionary:
	if Game.session.is_empty():
		return {}
	var party = Game.session.get("party", [])
	if typeof(party) != TYPE_ARRAY or party.is_empty():
		return {}
	return party[0]
