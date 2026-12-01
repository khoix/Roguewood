extends "res://tests/salvage_c23_journey.gd"
var paid_captures := {}
const Presentation = preload("res://src/presentation/salvage_s1_presentation.gd")
func _fixture_rack() -> void:
	super._fixture_rack()
	_check(Presentation.right_target([]).is_empty(), "no copy without a source")
	_check(Presentation.right_target([{"item_id":"charm.flat_bonus"},{"item_id":"charm.carbon_copy"}]).is_empty(), "rightmost Carbon Copy has no target")
	_check(Presentation.right_target([{"item_id":"charm.carbon_copy"},{"item_id":"charm.flat_bonus"}]) == "charm.flat_bonus", "copy follows inventory order")

func _win(label: String) -> void:
	await _aim()
	await _wait_for(func(): return lab.motion.equipment_art.is_visible_in_tree(), "Charm rail visible after intro reaction", 1800)
	if not rebuilt.is_empty(): await _tap(lab.card_hand.button_for(rebuilt))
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
			for position in lab.lane.pins:
				var id: String = lab.run.rack.get(position, {}).get("item_id", "")
				if id not in ["pin.chain", "pin.polished"]: continue
				var material = _surface(lab.lane.pins[position])
				_check(material is ShaderMaterial and material.get_shader_parameter("identity") == (0 if id == "pin.chain" else 1), "real pin uses its Salvage finish: " + id)
			if not rebuilt.is_empty():
				var material = _surface(lab.lane.aim_ball)
				_check(material is ShaderMaterial and material.get_shader_parameter("identity") == 2 and material.get_shader_parameter("carried_modifications") == 2.0, "held Rebuilt has two repair studs")
			var copper = lab.lane.pins[3].get_node_or_null("ModificationOverlay")
			_check(copper != null and copper.has_method("set_active") and copper.active == (key != "rust") and copper.coating.get_shader_parameter("active") == (key != "rust"), "Copper sheen follows the actual rule suppression")
			_check(copper != null and copper.get_node_or_null("CopperSkin") != null, "Copper skin is on the real pin")
			if not rebuilt.is_empty():
				var weld = lab.lane.aim_ball.get_node_or_null("ModificationOverlay")
				_check(weld != null and weld.has_method("set_active") and weld.active and weld.get_node_or_null("TitleSeam") != null and weld.materials[0].emission_enabled and weld.materials[0].albedo_color == Color("edbf55"), "Title Weld stays active on the actual ball including Rust")
			await _capture("s1_%s_%s_%s" % [key, "portrait" if portrait else "landscape", "reduced" if reduced else "normal"])
	# Diagnostic camera only: inspect the actual production rack materials up close.
	var transform: Transform3D = lab._camera.transform
	lab.set_process(false)
	var focus: Vector3 = lab.lane.pins[1].global_position + Vector3(0, 0.16, 0)
	lab._camera.position = focus + Vector3(0.65, 0.48, 1.5)
	lab._camera.look_at(focus)
	await _capture("s1_" + key + "_rack_detail")
	lab._camera.transform = transform
	lab.set_process(true)
	var enabled: bool = lab.motion.sound.enabled
	lab.motion.sound.enabled = false
	for i in 3: await process_frame
	_check(art.copy_path.is_empty(), "ability-effects-off hides the copy connector")
	if not rebuilt.is_empty():
		var card = lab.card_hand.button_for(rebuilt)
		_check(card != null and not card.get_node("RebuiltHistory").visible, "ability-effects-off hides the counter overlay")
	var copper = lab.lane.pins[3].get_node_or_null("ModificationOverlay")
	_check(copper != null and not copper.effects_enabled and not copper.coating.get_shader_parameter("effects_enabled"), "effects-off removes coating emission")
	if not rebuilt.is_empty():
		var weld = lab.lane.aim_ball.get_node_or_null("ModificationOverlay")
		_check(weld != null and weld.active and not weld.effects_enabled and not weld.materials[0].emission_enabled, "effects-off preserves Title identity without glow")
	lab.motion.sound.enabled = enabled
	_check(JSON.stringify(lab.run.to_dict()) == before, "inventory unchanged by presentation")
	root.size = Vector2i(540, 960)
	lab.settings.reduced_motion = label != "Miser Moll"
	lab._apply_settings()
	for i in 12: await process_frame
	if not rebuilt.is_empty(): await _tap(lab.card_hand.button_for(rebuilt))
	_check(lab.armed_ball.is_empty(), "capture restores unarmed state before inherited throws")
	await super._win(label)

func _surface(body: Node3D) -> Material:
	for child in body.get_children():
		if child is MeshInstance3D: return child.material_override
	return null

func _scored() -> Dictionary:
	var history_start: int = lab.motion.abilities.history.size()
	for tick in ROLL_FRAMES * 4:
		if lab.state in ["scoring", "frame_done"]:
			var glyph = lab.motion.abilities.glyph
			if glyph.style != null and glyph.age < glyph.style.duration and glyph.style.item_id in preload("res://src/presentation/salvage_s1_events.gd").IDS:
				var id: String = glyph.style.item_id
				var d: Dictionary = glyph.details
				_check(glyph.still == bool(lab.settings.reduced_motion or lab.settings.reduced_flash), "paid cue respects reduced motion")
				if id == "pin.chain" and d.get("per", "") == "fallen_neighbours": _check(d.positions.size() == int(d.count), "chain links match actual counted neighbours")
				if id == "charm.carbon_copy": _check(d.get("copy_of", "") == "charm.flat_bonus", "Copy paid cue retains actual copied identity")
				if id == "ball.rebuilt": _check(d.count == 2 and d.amount == 4, "Rebuilt cue reads resolver count and amount")
				if id == "pin_mod.copper_coating": _check(d.amount == (1 if d.op == "payout" else 25), "Copper distinguishes paid money from Frugal Value")
				var key := "s1_paid_" + id.replace(".", "_") + "_" + String(d.op)
				if not paid_captures.has(key) and (id != "pin.chain" or d.get("per", "") == "fallen_neighbours"):
					paid_captures[key] = true
					await super._capture(key)
		if lab.state == "frame_done":
			var scored: Dictionary = lab.scored_frames[-1]
			var rules: Array = scored.frame.context.get("rival_rules", [])
			var events: Array = lab.motion.abilities.history.slice(history_start)
			if "boss_rule.frugal_house" in rules:
				_check(not events.any(func(e): return e.id == "pin_mod.copper_coating" and e.details.get("op", "") == "payout"), "Frugal House never displays Copper as paid money")
			if "boss_rule.rust" in rules:
				_check(not events.any(func(e): return e.id == "pin_mod.copper_coating"), "Rust has no paid Copper cue")
			return scored
		await process_frame
	_check(false, "unskipped Salvage cues finish")
	return lab.scored_frames[-1]
