extends "res://tests/salvage_c20_journey.gd"
## J21R09 preserves every C20 mechanics assertion and all three encounters.
const Art = preload("res://src/presentation/rival_art.gd")

func _focus_accept(control: Control) -> void:
	var grimewell_intro: bool = lab != null and control == lab.hud.intro_button and lab.state == "intro" and lab.division.rival_for(lab.division.current()).id == "rival.grimewell"
	if grimewell_intro:
		_check(lab.hud.intro_portrait.texture == Art.portrait("rival.grimewell", "entrance"), "Grimewell authored intro")
		_check(lab.hud.intro_portrait.still, "reduced intro is still")
		await super._capture("grimewell_intro")
		root.size = Vector2i(800, 450)
		for i in 12: await process_frame
		_check(lab.hud.intro.size.y + 1 >= lab.hud.intro.get_child(0).get_combined_minimum_size().y, "Grimewell landscape intro fits")
		await super._capture("grimewell_landscape")
		root.size = PORTRAIT
		for i in 12: await process_frame
	await super._focus_accept(control)
	if grimewell_intro:
		await _wait_for(func(): return lab.state == "aim", "Grimewell aim")
		await super._focus_accept(scene.options)
		await super._focus_accept(lab.settings_panel.reduced_motion)
		await super._focus_accept(lab.settings_panel.close);await super._focus_accept(scene.resume)
		_check(not lab.hud.intro_portrait.still, "normal portrait motion enabled")
		await super._capture("grimewell_normal")
		await super._focus_accept(scene.options)
		await super._focus_accept(lab.settings_panel.reduced_motion)
		await super._focus_accept(lab.settings_panel.close);await super._focus_accept(scene.resume)
		_check(lab.hud.intro_portrait.still, "reduced motion restored")
		await super._capture("grimewell_reduced")

func _rule_frame(shots: Array, spins: Array, label: String) -> Dictionary:
	var grimewell: bool = lab.division.rival_for(lab.division.current()).get("id", "") == "rival.grimewell"
	var scored := await super._rule_frame(shots, spins, label)
	if grimewell:
		_check(lab.hud.reaction_portrait.texture == Art.portrait("rival.grimewell", lab.hud.reaction_portrait.mood), "native selected Grimewell reaction")
		_check(lab.hud.reaction_portrait.still, "native reduced reaction")
		if scored.match_over:
			_check(lab.hud.reaction_portrait.mood == "defeated", "native Grimewell defeat")
			await super._capture("grimewell_defeated")
		else:
			await super._capture("grimewell_reaction")
	return scored

## Native losing frame before the inherited win gives a non-defeat reaction.
## No rule/target substitution; the inherited scorer checks this frame too.
func _win(label: String) -> void:
	if label == "Grimewell":
		var frame := await _rule_frame([GUTTER, GUTTER], [0.0, 0.0], "Grimewell reaction gutter frame")
		_check(not frame.match_over, "Grimewell reaction precedes the final defeat")
	await super._win(label)
