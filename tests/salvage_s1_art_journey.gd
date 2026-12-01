extends "res://tests/salvage_c23_journey.gd"
const Presentation = preload("res://src/presentation/salvage_s1_presentation.gd")
func _fixture_rack() -> void:
	super._fixture_rack()
	_check(Presentation.right_target([]).is_empty(), "no copy without a source")
	_check(Presentation.right_target([{"item_id":"charm.flat_bonus"},{"item_id":"charm.carbon_copy"}]).is_empty(), "rightmost Carbon Copy has no target")
	_check(Presentation.right_target([{"item_id":"charm.carbon_copy"},{"item_id":"charm.flat_bonus"}]) == "charm.flat_bonus", "copy follows inventory order")

func _win(label: String) -> void:
	await _aim()
	await _wait_for(func(): return lab.motion.equipment_art.is_visible_in_tree(), "Charm rail visible after intro reaction", 1800)
	var before := JSON.stringify(lab.run.to_dict())
	var key := "moll" if label == "Miser Moll" else "grimewell" if label == "Grimewell" else "rust"
	var art: Node2D = lab.motion.abilities.salvage_s1
	for portrait in [true, false]:
		root.size = Vector2i(540, 960) if portrait else Vector2i(1280, 720)
		for reduced in [false, true]:
			lab.settings.reduced_motion = reduced
			lab._apply_settings()
			for i in 12: await process_frame
			_check(art.copy_target == "charm.flat_bonus" and art.copy_path.size() >= 2, "visible copy link targets Flat Bonus")
			var source = lab.motion.equipment_art.get_node_or_null("charm_carbon_copy")
			_check(source != null and source.tooltip_text == "Copy of Flat Bonus", "copy names actual neighbour")
			if not rebuilt.is_empty():
				var card = lab.card_hand.button_for(rebuilt)
				var badge = card.get_node_or_null("RebuiltHistory") if card != null else null
				_check(badge != null and badge.text == "2 mods" and badge.get_meta("carried_modifications") == int(lab.run.cards[rebuilt].growth), "Rebuilt count reads carried modifications, including Rust")
			await _capture("s1_%s_%s_%s" % [key, "portrait" if portrait else "landscape", "reduced" if reduced else "normal"])
	var enabled: bool = lab.motion.sound.enabled
	lab.motion.sound.enabled = false
	for i in 3: await process_frame
	_check(art.copy_path.is_empty(), "ability-effects-off hides the copy connector")
	if not rebuilt.is_empty():
		var card = lab.card_hand.button_for(rebuilt)
		_check(card != null and not card.get_node("RebuiltHistory").visible, "ability-effects-off hides the counter overlay")
	lab.motion.sound.enabled = enabled
	_check(JSON.stringify(lab.run.to_dict()) == before, "inventory unchanged by presentation")
	root.size = Vector2i(540, 960)
	lab.settings.reduced_motion = true
	lab._apply_settings()
	await super._win(label)
