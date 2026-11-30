extends "res://tests/salvage_c20_journey.gd"
## J21R08 preserves every C20 mechanics assertion and all three encounters.
const Art = preload("res://src/presentation/rival_art.gd")

func _focus_accept(control: Control) -> void:
	var miser_moll_intro: bool = lab != null and control == lab.hud.intro_button and lab.state == "intro" and lab.division.rival_for(lab.division.current()).id == "rival.miser_moll"
	if miser_moll_intro:
		_check(lab.hud.intro_portrait.texture == Art.portrait("rival.miser_moll", "entrance"), "Miser Moll authored intro")
		_check(lab.hud.intro_portrait.still, "reduced intro is still")
		await super._capture("miser_moll_intro")
		root.size = Vector2i(800, 450)
		for i in 12: await process_frame
		_check(lab.hud.intro.size.y + 1 >= lab.hud.intro.get_child(0).get_combined_minimum_size().y, "Miser Moll landscape intro fits")
		await super._capture("miser_moll_landscape")
		root.size = PORTRAIT
		for i in 12: await process_frame
	await super._focus_accept(control)
	if miser_moll_intro:
		await _wait_for(func(): return lab.state == "aim", "Miser Moll aim")
		await super._focus_accept(scene.options)
		await super._focus_accept(lab.settings_panel.reduced_motion)
		await super._focus_accept(lab.settings_panel.close);await super._focus_accept(scene.resume)
		_check(not lab.hud.intro_portrait.still, "normal portrait motion enabled")
		await super._capture("miser_moll_normal")
		await super._focus_accept(scene.options)
		await super._focus_accept(lab.settings_panel.reduced_motion)
		await super._focus_accept(lab.settings_panel.close);await super._focus_accept(scene.resume)
		_check(lab.hud.intro_portrait.still, "reduced motion restored")
		await super._capture("miser_moll_reduced")

func _rule_frame(shots: Array, spins: Array, label: String) -> Dictionary:
	var miser_moll: bool = lab.division.rival_for(lab.division.current()).get("id", "") == "rival.miser_moll"
	var scored := await super._rule_frame(shots, spins, label)
	if miser_moll:
		_check(lab.hud.reaction_portrait.texture == Art.portrait("rival.miser_moll", lab.hud.reaction_portrait.mood), "native selected Miser Moll reaction")
		_check(lab.hud.reaction_portrait.still, "native reduced reaction")
		if scored.match_over:
			_check(lab.hud.reaction_portrait.mood == "defeated", "native Miser Moll defeat")
			await super._capture("miser_moll_defeated")
		else:
			await super._capture("miser_moll_reaction")
	return scored
