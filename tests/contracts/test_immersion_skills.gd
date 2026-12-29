extends RefCounted

## Sixteen immersion skills: lock, master unlock, practice 1-5, legend quests, save.


static func run(_balance: Dictionary) -> Array:
	var failed: Array = []
	_catalog(failed)
	_locked_guard(failed)
	_unlock_and_level(failed)
	_legend_machine(failed)
	_save_roundtrip(failed)
	_sheet(failed)
	return failed


static func _catalog(failed: Array) -> void:
	var doc := ImmersionRules.catalog()
	_ok(str(doc.get("id", "")) == "immersion_skills", "catalog id", failed)
	_ok(ImmersionRules.skills().size() == 16, "sixteen skills", failed)
	_ok(ImmersionRules.pillars().size() == 4, "four pillars", failed)
	_ok(int(doc.get("regular_max_level", 0)) == 5, "regular max 5", failed)
	var seen := {}
	for pillar in ImmersionRules.pillars():
		_ok(pillar.get("skill_ids", []).size() == 4, "pillar size %s" % str(pillar.get("id", "")), failed)
		for skill_id in pillar.get("skill_ids", []):
			seen[str(skill_id)] = true
			var row := ImmersionRules.skill(str(skill_id))
			_ok(not row.is_empty(), "skill loaded %s" % skill_id, failed)
			_ok(row.get("masters", []).size() >= 2, "masters %s" % skill_id, failed)
			_ok(row.get("levels", []).size() == 5, "levels %s" % skill_id, failed)
			_ok(row.get("legend_quest", {}).get("stages", []).size() == 3, "legend stages %s" % skill_id, failed)
	_ok(seen.size() == 16, "pillar coverage", failed)
	_ok(ImmersionRules.is_master("smithing_brasscraft", "npc_situla_doran"), "doran smith", failed)
	_ok(ImmersionRules.is_master("smithing_brasscraft", "npc_situla_bren"), "bren smith", failed)
	_ok(ImmersionRules.is_master("cooking_campcraft", "npc_situla_marta"), "marta cook", failed)
	_ok(ImmersionRules.is_master("medicine_triage", "npc_situla_mera"), "mera medicine", failed)
	_ok(ImmersionRules.is_master("alchemy_pillcraft", "npc_situla_mera"), "mera alchemy", failed)
	_ok(ImmersionRules.is_master("herbalism_foraging", "npc_situla_sela"), "sela herbs", failed)
	_ok(ImmersionRules.is_master("logging_fishing", "npc_situla_kale"), "kale fish", failed)
	_ok(ImmersionRules.is_master("logging_fishing", "npc_situla_oren"), "oren fish", failed)
	_ok(ImmersionRules.is_master("bartering_guildcraft", "npc_situla_orlo"), "orlo barter", failed)
	_ok(ImmersionRules.is_master("appraisal_relic_lore", "npc_situla_orlo"), "orlo appraisal", failed)
	_ok(ImmersionRules.is_master("history_ancient_script", "npc_situla_thal"), "thal history", failed)
	_ok(ImmersionRules.is_master("tactics_cartography", "npc_situla_veyra"), "veyra tactics", failed)


static func _locked_guard(failed: Array) -> void:
	var session := _fresh()
	var pc: Dictionary = session["party"][0]
	for skill_id in ImmersionRules.skill_ids():
		var state := ImmersionRules.skill_state(pc, str(skill_id))
		_ok(not bool(state["unlocked"]) and int(state["level"]) == 0 and int(state["xp"]) == 0, "locked %s" % skill_id, failed)
	var blocked := ImmersionRules.practice(session, "smithing_brasscraft")
	_ok(not bool(blocked.get("ok", true)) and str(blocked.get("reason", "")) == "locked", "practice locked", failed)
	var wrong := ImmersionRules.unlock(session, "smithing_brasscraft", "npc_situla_marta")
	_ok(not bool(wrong.get("ok", true)) and str(wrong.get("reason", "")) == "not_master", "wrong master", failed)
	var early := ImmersionRules.advance_legend(session, "smithing_brasscraft")
	_ok(not bool(early.get("ok", true)), "legend before unlock", failed)


static func _unlock_and_level(failed: Array) -> void:
	var session := _fresh()
	var opened := ImmersionRules.unlock(session, "smithing_brasscraft", "npc_situla_doran")
	_ok(bool(opened.get("ok", false)) and int(opened.get("level", 0)) == 1, "unlock level 1", failed)
	var pc: Dictionary = session["party"][0]
	var state := ImmersionRules.skill_state(pc, "smithing_brasscraft")
	_ok(bool(state["unlocked"]) and int(state["xp"]) == 0 and int(state["level"]) == 1, "unlock xp 0", failed)
	var again := ImmersionRules.unlock(session, "smithing_brasscraft", "npc_situla_bren")
	_ok(bool(again.get("already", false)), "second master no reset", failed)
	var first := ImmersionRules.practice(session, "smithing_brasscraft")
	_ok(bool(first.get("ok", false)) and int(first.get("gained", 0)) > 0, "practice xp", failed)
	_ok(int(state["level"]) == 1, "still level 1 after one drill", failed)
	while int(state["level"]) < 5:
		ImmersionRules.practice(session, "smithing_brasscraft")
	_ok(int(state["level"]) == 5, "reached level 5", failed)
	_ok(int(state["legend_stage"]) == 1, "level 5 opens legend quest", failed)
	var capped := ImmersionRules.practice(session, "smithing_brasscraft")
	_ok(int(capped.get("level", 0)) == 5 and int(state["level"]) == 5, "regular cap 5", failed)
	_ok(not bool(state["is_legend"]), "not legend at mere level 5", failed)
	_ok(ImmersionRules.bonuses(pc).get("atk", 0) >= 3, "level 5 smith perk", failed)


static func _legend_machine(failed: Array) -> void:
	var session := _fresh()
	ImmersionRules.unlock(session, "smithing_brasscraft", "npc_situla_doran")
	var pc: Dictionary = session["party"][0]
	var state := ImmersionRules.skill_state(pc, "smithing_brasscraft")
	while int(state["level"]) < 5:
		ImmersionRules.practice(session, "smithing_brasscraft")
	var denied := ImmersionRules.advance_legend(session, "smithing_brasscraft")
	_ok(not bool(denied.get("ok", true)), "discover blocked before lore", failed)
	_ok(int(state["legend_stage"]) == 1, "stage stays discover", failed)
	ImmersionRules.talk_npc(session, "npc_situla_thal")
	_ok(int(state["legend_stage"]) == 2, "discover completes after lore", failed)
	var walk_block := ImmersionRules.advance_legend(session, "smithing_brasscraft")
	_ok(not bool(walk_block.get("ok", true)), "walk blocked before kit", failed)
	session["inventory"].append({"item_id": "parish_training_sword", "qty": 1})
	ImmersionRules.note_zone(session, "situla")
	while int(state["practice_count"]) < 40:
		ImmersionRules.practice(session, "smithing_brasscraft")
	var walked := ImmersionRules.advance_legend(session, "smithing_brasscraft")
	_ok(bool(walked.get("ok", false)) and int(state["legend_stage"]) == 3, "walk completes", failed)
	var trial_block := ImmersionRules.advance_legend(session, "smithing_brasscraft")
	_ok(not bool(trial_block.get("ok", true)), "trial blocked before master feat", failed)
	session["gold"] = 50
	while int(state["practice_count"]) < 48:
		ImmersionRules.practice(session, "smithing_brasscraft")
	var before_mastery := float(pc.get("mastery", 0.0))
	ImmersionRules.talk_npc(session, "npc_situla_doran")
	_ok(bool(state["is_legend"]) and int(state["legend_stage"]) == 4, "legend awarded", failed)
	_ok(int(state["level"]) == 5, "legend stays past regular cap display", failed)
	_ok("Hearth-Anvil of the Delta" in pc["immersion"]["titles"], "legendary title", failed)
	_ok("masterwork_temper" in pc["immersion"]["capabilities"], "legendary capability", failed)
	_ok(float(pc.get("mastery", 0.0)) >= before_mastery + 8.0, "mastery boost", failed)
	_ok(float(ImmersionRules.bonuses(pc).get("atk", 0.0)) >= 9.0, "signature perk", failed)
	_ok(float(ImmersionRules.bonuses(pc).get("def", 0.0)) >= 4.0, "legend defence", failed)


static func _save_roundtrip(failed: Array) -> void:
	var session := _fresh()
	ImmersionRules.unlock(session, "cooking_campcraft", "npc_situla_marta")
	ImmersionRules.practice(session, "cooking_campcraft")
	var saved: Dictionary = SaveCodec.save_document(session)
	_ok(bool(saved.get("ok", false)), "save writes", failed)
	var loaded: Dictionary = SaveCodec.accept_loaded(saved["save"])
	_ok(bool(loaded.get("ok", false)), "save loads", failed)
	var pc: Dictionary = loaded["save"]["party"][0]
	var state := ImmersionRules.skill_state(pc, "cooking_campcraft")
	_ok(bool(state["unlocked"]) and int(state["level"]) == 1 and int(state["xp"]) > 0, "save keeps unlock xp", failed)
	_ok(not bool(ImmersionRules.skill_state(pc, "smithing_brasscraft")["unlocked"]), "save keeps other locks", failed)
	var old := SaveCodec._blank()
	old["party"][0].erase("immersion")
	var migrated: Dictionary = SaveCodec.accept_loaded(old)
	_ok(bool(migrated.get("ok", false)), "old save loads", failed)
	var fresh_pc: Dictionary = migrated["save"]["party"][0]
	ImmersionRules.ensure_pc(fresh_pc)
	_ok(ImmersionRules.skill_state(fresh_pc, "smithing_brasscraft")["unlocked"] == false, "old save starts locked", failed)


static func _sheet(failed: Array) -> void:
	var session := _fresh()
	ImmersionRules.unlock(session, "smithing_brasscraft", "npc_situla_doran")
	var rows := ImmersionSheet.build(session)
	_ok(rows.size() == 20, "sheet rows", failed)
	var tip := ImmersionSheet.tooltip(session, "smithing_brasscraft")
	_ok(str(tip.get("title", "")).find("SMITHING") >= 0, "tooltip title", failed)
	_ok(str(tip.get("body", "")).find("MASTER") >= 0, "tooltip master", failed)
	var locked := ImmersionSheet.tooltip(session, "alchemy_pillcraft")
	_ok(str(locked.get("body", "")).find("LOCKED") >= 0, "locked tooltip", failed)


static func _fresh() -> Dictionary:
	var session := SaveCodec._blank()
	session["location"]["zone_id"] = "situla"
	session["gold"] = 50
	ImmersionRules.ensure_session(session)
	return session


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)
