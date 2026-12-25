class_name M7Loadout
extends RefCounted

## Applies the Milestone 7 starter kit to a save party member.


static func apply_player(pc: Dictionary) -> Dictionary:
	var kit: Dictionary = M7Data.loadout().get("player", {})
	var rules := M7Data.rules()
	pc["stats"] = kit.get("stats", pc.get("stats", {})).duplicate()
	pc["knowledge"] = int(kit.get("knowledge", 3))
	pc["cores"] = M7Cores.fresh(int(kit.get("cores", {}).get("lower", 4)))
	pc["weapons"] = kit.get("weapons", ["sword"]).duplicate()
	pc["equipped_weapon"] = str(kit.get("equipped_weapon", "sword"))
	pc["armour"] = str(kit.get("armour", "medium_light"))
	pc["shield"] = str(kit.get("shield", "none"))
	pc["runes"] = kit.get("runes", []).duplicate()
	pc["combinations"] = kit.get("combinations", []).duplicate()
	pc["talismans"] = kit.get("talismans", []).duplicate(true)
	pc["m7_arts"] = kit.get("weapon_arts", []).duplicate()
	if typeof(pc.get("methods")) != TYPE_DICTIONARY:
		pc["methods"] = {"equipped_id": "method_basic_sword", "learned": []}
	pc["methods"]["equipped_id"] = "method_basic_sword"
	pc["methods"]["learned"] = []
	for method_id in kit.get("methods", []):
		pc["methods"]["learned"].append({"method_id": str(method_id), "uses": 0, "pips": 0})
	pc["known_methods"] = kit.get("methods", ["method_basic_sword", "method_twin_fang"]).duplicate()
	pc["main_method_id"] = "method_basic_sword"
	M7Methods.ensure(pc)
	M7Mastery.ensure(pc)
	M7Mastery.seed_known(pc)
	var mastery := float(pc.get("mastery", 0.0))
	pc["mana_reserve"] = M7Formulas.mana_max(pc["stats"], pc["cores"], rules, mastery)
	pc["mana_reserve_max"] = int(pc["mana_reserve"])
	var passives := M7Cores.passives(pc["cores"])
	pc["hp"] = M7Formulas.hp_max(pc["stats"], pc["cores"], rules, passives, mastery)
	pc["m7_ready"] = true
	return pc


static func ensure(pc: Dictionary) -> Dictionary:
	if bool(pc.get("m7_ready", false)) and typeof(pc.get("cores")) == TYPE_DICTIONARY:
		M7Mastery.ensure(pc)
		M7Methods.ensure(pc)
		return pc
	return apply_player(pc)


static func method_for_weapon(pc: Dictionary, weapon: String) -> String:
	if weapon == "dagger":
		return "method_twin_fang"
	if weapon == "spear":
		return "method_long_spear"
	if weapon == "sword" and str(pc.get("shield", "none")) != "none":
		return "method_shield_wall"
	return "method_basic_sword"
