extends "res://tests/salvage_c24_journey.gd"
## AV-S2 native presentation: retain C24 mechanics and the real Spread purchase.
const Assets = preload("res://src/presentation/item_assets.gd")
var spread_captured := false
var gold_rolls_checked := 0
var roll_captures := {}
var paid_captures := {}
var paid_start := 0
var launch_captures := {}
var quote_outlasted := 0 # UI-95: tallies in which a boss quote outlived its 2.5 s
func _confirm(control) -> void:
	if is_instance_valid(lab) and lab.shop_panel.offer_sheet.visible and lab.shop_panel.offer_card.item_id == "pin_mod.spread" and not spread_captured:
		for i in 8: await process_frame
		var card = lab.shop_panel.offer_card
		_check(not card.art_pending and card.art.texture == Assets.slot("pin_mod.spread", "card"), "real Spread offer uses painted identity")
		await _capture("s2_spread_offer")
		spread_captured = true
	await super._confirm(control)

func _division_one_shop() -> void:
	# Real controlled gutters exercise the standing payout before the usual win.
	await _rule_frame([GUTTER,GUTTER],[0.0,0.0],"AV-S2 Strongbox standing")
	_check(paid_captures.has("s2_paid_pin_mod_strongbox"), "native standing Strongbox capture")
	_check(lab.motion.abilities.history.any(func(e): return e.id == "pin_mod.strongbox" and e.audio_played and e.details.amount == 2), "native standing Strongbox audio")
	await _focus_accept(lab.next_rack)
	await super._division_one_shop()

func _win(label: String) -> void:
	await _aim()
	for i in 12: await process_frame
	for card in lab.card_hand.buttons.values():
		if card.item_id == "ball.gold":
			_check(not card.art_pending and card.art.texture == Assets.slot("ball.gold", "card"), "native hand retains Gold identity")
	_check(lab.run.mod_links.get(5, 0) == 9, "native Spread purchase still links 5 to 9")
	var key := "moll" if label == "Miser Moll" else "grimewell" if label == "Grimewell" else "rust"
	await _capture("s2_" + key + "_inventory")
	await _opening_checkpoint(key)
	await _spread_checkpoint(key)
	await _spatial_checkpoint(key)
	if key == "rust":
		await _spread_repair_checkpoint()
		var history_start: int = lab.motion.abilities.history.size()
		var denied := await _rule_frame([GUTTER,GUTTER],[0.0,0.0],"AV-S2 Rust standing Strongbox")
		_check(10 in denied.reports[-1].knockdown_log.standing, "Rust really leaves Strongbox standing")
		_check(not lab.scored_frames[-1].steps.any(func(step): return String(step.text).contains("Strongbox")), "Rust log has no Strongbox payment")
		_check(not lab.motion.abilities.history.slice(history_start).any(func(e): return e.id == "pin_mod.strongbox"), "Rust standing Strongbox has no success cue/audio")
		await _capture("s2_rust_strongbox_denied")
		lab.division.current().target = lab.division.match_score + 1
		print("JAVS2 fixture: champion target set one above current score after diagnostic gutters; no balance assertion")
	if key == "moll":
		var before: int = lab.run.money
		var history_start: int = lab.motion.abilities.history.size()
		var denied := await _rule_frame([GUTTER,GUTTER],[0.0,0.0],"AV-S2 Frugal standing Strongbox")
		_check(10 in denied.reports[-1].knockdown_log.standing, "Frugal test really leaves Strongbox standing")
		_check(lab.run.money == before and lab.scored_frames[-1].income == 0, "Frugal standing Strongbox pays no money")
		_check(lab.scored_frames[-1].steps.any(func(step): return String(step.text).contains("Strongbox") and String(step.text).contains("kept by the house")), "native log explains unpaid Strongbox")
		_check(not lab.motion.abilities.history.slice(history_start).any(func(e): return e.id == "pin_mod.strongbox"), "Frugal standing Strongbox has no success cue or audio")
		# W17-3: the Tin Pins at 7 and 10 stand too; the house keeps their dollar, so no coin cue or sound.
		_check(lab.scored_frames[-1].steps.any(func(step): return String(step.text).contains("Tin Pin") and String(step.text).contains("kept by the house")), "native log explains the unpaid Tin Pins")
		_check(not lab.motion.abilities.history.slice(history_start).any(func(e): return e.id == "pin.tin" and e.event == "after_bank"), "Frugal standing Tin Pins play no payout cue or sound")
		await _capture("s2_moll_strongbox_denied")
	await super._win(label)
	if key == "rust": _check(quote_outlasted > 0, "UI-95: a boss quote outlived its 2.5 s while a tally ran (%d)" % quote_outlasted)

func _champion_batch() -> void:
	await super._champion_batch()
	for key in ["s2_paid_ball_gold","s2_paid_pin_iron_first","s2_paid_pin_mod_spread_5","s2_paid_pin_mod_spread_9"]: _check(paid_captures.has(key), "native paid capture: " + key)
	_check(launch_captures.size() == 2, "both real launch activations captured")
	_check(spread_captured, "native Spread offer captured before purchase")
	_check(roll_captures.has("rail") and roll_captures.has("ballast"), "native True Rail and Ballast roll signals captured")
	_check(gold_rolls_checked > 0, "live Gold material checked after real throws")
	await _audio_checkpoint()

func _surface(body: Node3D) -> Material:
	for child in body.get_children():
		if child is MeshInstance3D: return child.material_override
	return null

func _spatial_checkpoint(key: String) -> void:
	var before := JSON.stringify(lab.run.to_dict())
	var pin: RigidBody3D = lab.lane.pins[1]
	_check(pin.get_meta("art_item_id", "") == "pin.iron" and _surface(pin) == Assets.slot("pin.iron", "in_play"), "real Iron pin uses its authored material")
	var mass_before := pin.mass
	var shapes_before := pin.find_children("*", "CollisionShape3D", false, false)
	_check(shapes_before.size() == 2 and is_equal_approx(pin.mass, Lane.PIN_MASS * 1.5), "Iron keeps its two physical hulls and heavy mass")
	await _tap(lab.card_hand.button_for(rail))
	for i in 12: await process_frame
	var ball: Node3D = lab.lane.aim_ball
	_check(lab.armed_ball == rail and ball.get_meta("art_item_id", "") == "ball.gold" and _surface(ball) == Assets.slot("ball.gold", "in_play"), "armed Gold uses live material")
	_check(ball.find_children("FingerHole*", "MeshInstance3D", false, false).size() == 3, "Gold preserves three dark finger holes")
	_check(ball.find_children("RollSpot*", "MeshInstance3D", false, false).size() == 6, "Gold preserves six turning roll markers")
	await _capture("s2_" + key + "_held_gold")
	# Diagnostic close views of the production bodies; no substitute geometry.
	var assist_visible: bool = lab.assist_panel.visible
	lab.assist_panel.hide()
	var transform: Transform3D = lab._camera.transform
	lab.set_process(false)
	var focus := ball.global_position
	lab._camera.position = focus + Vector3(.25, .18, .65)
	lab._camera.look_at(focus)
	await _capture("s2_" + key + "_gold_detail")
	focus = pin.global_position + Vector3(0, .19, 0)
	lab._camera.position = focus + Vector3(.25, .20, .85)
	lab._camera.look_at(focus)
	await _capture("s2_" + key + "_iron_detail")
	lab.assist_panel.visible = assist_visible
	lab._camera.transform = transform
	lab.set_process(true)
	_check(pin.mass == mass_before and pin.find_children("*", "CollisionShape3D", false, false) == shapes_before, "material presentation leaves Iron physics intact")
	await _tap(lab.card_hand.button_for(rail))
	for i in 4: await process_frame
	_check(lab.armed_ball.is_empty() and JSON.stringify(lab.run.to_dict()) == before, "spatial inspection restores unarmed inventory")

func _throw(shot: Array, spin: float = 0.0, set_spin: bool = true) -> Dictionary:
	await _aim()
	var panel: Control = lab.assist_panel
	await _slide(panel.position_slider, shot[0])
	await _slide(panel.aim_slider, shot[1])
	await _slide(panel.power_slider, shot[2])
	if set_spin: await _slide(panel.spin_slider, spin)
	if lab.roll_index == 1: paid_start = lab.motion.abilities.history.size()
	var count: int = lab.history.size()
	await _focus_accept(panel.throw_button)
	_check(lab.state == "rolling", "native AV-S2 throw commits")
	for tick in ROLL_FRAMES:
		var art = lab.motion.abilities.salvage_s2
		var mod: String = lab.frame_mods.get(lab.roll_index, "")
		if tick >= 4 and mod in ["ball_mod.ballast","ball_mod.true_rail"]:
			var entries: Array = lab.motion.abilities.history.filter(func(e): return e.event == "committed_launch" and e.details.get("launch_id","") == lab.lane.launch.get("launch_id",""))
			if "boss_rule.rust" in lab.active_rules():
				_check(entries.is_empty(), "Rust suppresses launch activation")
			else:
				_check(entries.size() == 1 and entries[0].id == mod, "exactly one cue for committed modified launch")
				_check(art.roll_glyph.still == (lab.settings.reduced_motion or lab.settings.reduced_flash), "roll activation respects reduced settings")
				if not launch_captures.has(mod):
					launch_captures[mod] = true
					_check(art.roll_glyph.style.item_id == mod and art.roll_glyph.age < art.roll_glyph.style.duration, "actual launch glyph visible")
					await _capture("s2_ballast_activation" if mod == "ball_mod.ballast" else "s2_true_rail_activation")
		if mod == "ball_mod.true_rail" and art.rail_path.size() >= 12 and not roll_captures.has("rail"):
			roll_captures.rail = true
			_check(bool(lab.lane.rules.get("drift_hold", false)), "True Rail trace reads the actual drift-hold roll")
			_check(art.rail_path.size() <= 64, "True Rail trace is bounded")
			await _capture("s2_true_rail_roll")
		if mod == "ball_mod.ballast" and lab.lane.rules.has("mass_scale") and tick >= 12 and not roll_captures.has("ballast"):
			roll_captures.ballast = true
			var overlay = lab.lane.ball.get_node_or_null("ModificationOverlay")
			_check(overlay != null and overlay.item_id == mod and overlay.active and is_equal_approx(float(lab.lane.rules.mass_scale),1.3), "Ballast weights remain on the actual heavy rolling ball")
			await _capture("s2_ballast_roll")
		if "boss_rule.rust" in lab.active_rules(): _check(art.rail_path.is_empty(), "Rust never draws a held-line signal")
		if lab.history.size() == count + 1:
			if lab.lane.launch.get("ball_id", "") == "ball.gold":
				gold_rolls_checked += 1
				_check(lab.lane.ball.get_meta("art_item_id", "") == "ball.gold" and _surface(lab.lane.ball) == Assets.slot("ball.gold", "in_play"), "actual thrown Gold retains its live finish")
			return lab.history[-1]
		await process_frame
	_check(false, "AV-S2 roll settles")
	return lab.history[-1]

func _spread_checkpoint(key: String) -> void:
	var art = lab.motion.abilities.salvage_s2
	var before := JSON.stringify(lab.run.to_dict())
	_check(art.links == {5: 9} and art.link_active.get(5, false) == (key != "rust"), "Spread uses the actual selected neighbour and Rust suppression")
	var bridge = art.deck.get_node_or_null("Link_5_9")
	_check(bridge != null and bridge.get_meta("origin") == 5 and bridge.get_meta("target") == 9, "pin-deck bridge connects only the purchased 5 to 9")
	_check(art.deck.find_children("*", "CollisionObject3D", true, false).is_empty(), "Spread art adds no physical bodies")
	await _tap(lab.card_hand.pins_button)
	for i in 6: await process_frame
	_check(lab.pins_view.visible and art.map_art.is_visible_in_tree(), "real Pins sheet displays Spread reach")
	await _tap(lab.pins_view.tile("Pin_5"))
	await _capture("s2_" + key + "_spread_map")
	await _tap(lab.pins_view.close_button)
	var transform: Transform3D = lab._camera.transform
	var assist_visible: bool = lab.assist_panel.visible
	lab.assist_panel.hide()
	lab.set_process(false)
	var focus: Vector3 = (art._point(5) + art._point(9)) * .5
	lab._camera.position = focus + Vector3(.1, 1.65, .25)
	lab._camera.look_at(focus)
	await _capture("s2_" + key + "_spread_deck")
	lab._camera.transform = transform
	lab.assist_panel.visible = assist_visible
	lab.set_process(true)
	await _focus_accept(scene.sound_entry)
	await _focus_accept(lab.motion.sound.effects_button)
	await _focus_accept(lab.motion.sound.back_button)
	await _focus_accept(scene.resume)
	for i in 4: await process_frame
	_check(not art.effects_enabled and not art.deck.visible, "Ability Effects off hides Spread connector")
	var box = lab.lane.pins[10].get_node("ModificationOverlay")
	_check(not box.effects_enabled and box.metals.all(func(m): return m.emission_energy_multiplier == 0.0), "effects-off keeps Strongbox identity without accents")
	await _tap(lab.card_hand.pins_button)
	await _capture("s2_" + key + "_spread_off")
	await _tap(lab.pins_view.close_button)
	await _focus_accept(scene.sound_entry)
	await _focus_accept(lab.motion.sound.effects_button)
	await _focus_accept(lab.motion.sound.back_button)
	await _focus_accept(scene.resume)
	for i in 4: await process_frame
	_check(art.effects_enabled and art.deck.visible and JSON.stringify(lab.run.to_dict()) == before, "effects positive control restores link without changing inventory")

func _opening_checkpoint(key: String) -> void:
	var before := JSON.stringify(lab.run.to_dict())
	var transform: Transform3D = lab._camera.transform
	var assist_visible: bool = lab.assist_panel.visible
	for uid in [rail, ballast]:
		await _tap(lab.card_hand.button_for(uid))
		for i in 8: await process_frame
		var body: Node3D = lab.lane.aim_ball
		var overlay = body.get_node_or_null("ModificationOverlay")
		var mod: String = lab.run.card_mod(uid)
		_check(overlay != null and overlay.item_id == mod and overlay.has_method("set_active") and overlay.active == (key != "rust"), "held attachment uses actual mod and Rust state: " + mod)
		_check(overlay.find_children("*", "CollisionObject3D", true, false).is_empty(), "attachment has no physical bodies")
		var badge = lab.card_hand.button_for(uid).get_node("ModificationBadge")
		_check(badge.self_modulate == (Color.WHITE if key != "rust" else Color("686d72")), "owned modification badge follows Rust")
		_check(overlay.get_child_count() >= (13 if uid == ballast else 4), "complete weight/guide geometry exists")
		lab.set_process(false)
		lab.assist_panel.hide()
		var focus := body.global_position
		lab._camera.position = focus + Vector3(.25,.22,.65)
		lab._camera.look_at(focus)
		await _capture("s2_" + key + "_" + ("ballast" if uid == ballast else "rail") + "_detail")
		lab._camera.transform = transform
		lab.assist_panel.visible = assist_visible
		lab.set_process(true)
		if key == "moll":
			await _s2_effects(false)
			var quiet = lab.lane.aim_ball.get_node("ModificationOverlay")
			_check(quiet.item_id == mod and quiet.active and not quiet.effects_enabled and quiet.metals.all(func(m): return m.emission_energy_multiplier == 0.0), "held effects-off preserves identity without accents: " + mod)
			lab.set_process(false)
			lab.assist_panel.hide()
			focus = lab.lane.aim_ball.global_position
			lab._camera.position = focus + Vector3(.25,.22,.65)
			lab._camera.look_at(focus)
			await _capture("s2_" + ("ballast" if uid == ballast else "rail") + "_effects_off")
			lab._camera.transform = transform
			lab.assist_panel.visible = assist_visible
			lab.set_process(true)
			await _s2_effects(true)
			_check(lab.lane.aim_ball.get_node("ModificationOverlay").effects_enabled, "held effects positive control restores accents")
		await _tap(lab.card_hand.button_for(uid))
	var pin: Node3D = lab.lane.pins[10]
	var box = pin.get_node_or_null("ModificationOverlay")
	_check(box != null and box.item_id == "pin_mod.strongbox" and box.active == (key != "rust") and box.get_child_count() == 7, "Strongbox is strapped to the actual 10 pin with Rust state")
	_check(box.find_children("*", "CollisionObject3D", true, false).is_empty(), "Strongbox adds no physical body")
	lab.set_process(false)
	lab.assist_panel.hide()
	var focus := pin.global_position + Vector3(0,.14,0)
	lab._camera.position = focus + Vector3(.15,.18,.55)
	lab._camera.look_at(focus)
	await _capture("s2_" + key + "_strongbox_detail")
	lab._camera.transform = transform
	lab.assist_panel.visible = assist_visible
	lab.set_process(true)
	_check(lab.armed_ball.is_empty() and JSON.stringify(lab.run.to_dict()) == before, "attachment inspection changes no inventory or armed card")

func _s2_effects(enabled: bool) -> void:
	if lab.motion.sound.enabled == enabled: return
	await _focus_accept(scene.sound_entry)
	await _focus_accept(lab.motion.sound.effects_button)
	await _focus_accept(lab.motion.sound.back_button)
	await _focus_accept(scene.resume)
	for i in 4: await process_frame
	_check(lab.motion.sound.enabled == enabled, "native ability-effects setting applies")

func _scored() -> Dictionary:
	var quote_held := false # UI-95: a quote up when the tally starts stays up until it ends
	var tally_ticks := 0
	var quote_dropped := false
	for tick in ROLL_FRAMES * 4:
		OS.delay_msec(16) # Dummy audio mixes on wall time, not fixed simulation fps.
		if lab.state == "scoring":
			if tally_ticks == 0: quote_held = lab.hud.reaction.visible
			tally_ticks += 1
			if quote_held and not lab.hud.reaction.visible: quote_dropped = true
			if quote_held and lab.reactions.visible_at(lab._clock_usec).is_empty() and tally_ticks % 30 == 0: quote_outlasted += 1
		var glyph = lab.motion.abilities.glyph
		if lab.state in ["scoring", "frame_done"] and glyph.style != null and glyph.age < glyph.style.duration and glyph.style.item_id in preload("res://src/presentation/salvage_s2_events.gd").IDS:
			var id: String = glyph.style.item_id
			var d: Dictionary = glyph.details
			_check(glyph.still == bool(lab.settings.reduced_motion or lab.settings.reduced_flash), "paid opening cue follows reduced settings")
			var key := "s2_paid_" + id.replace(".","_")
			if id == "pin.iron": key += "_first" if d.get("first_hit",false) else "_base"
			if id == "pin_mod.spread": key += "_" + str(d.position)
			if id == "ball.gold": _check(d.amount <= 3 and d.per_every == 3 and d.per_max == 3, "Gold cue carries actual capped payout")
			if id == "pin_mod.spread": _check(d.position in [5,9] and int(d.amount) in [7,10], "Spread names the actual paid slot and Dull-adjusted amount (BAL-S5: 10 dulls to 7)")
			if not paid_captures.has(key):
				paid_captures[key] = true
				await _capture(key)
		if lab.state == "frame_done":
			var scored: Dictionary = lab.scored_frames[-1]
			var events: Array = lab.motion.abilities.history.slice(paid_start)
			_check(not quote_dropped, "UI-95: the rival's quote stays up for the whole tally")
			for i in 2: await process_frame
			if lab.reactions.visible_at(lab._clock_usec).is_empty(): _check(not lab.hud.reaction.visible, "UI-95: a spent quote leaves once the tally is done")
			var rules: Array = scored.frame.context.get("rival_rules",[])
			if "boss_rule.frugal_house" in rules: _check(not events.any(func(e): return e.id in ["ball.gold","pin_mod.strongbox"]), "Frugal House never displays unpaid dollars")
			if scored.result.get("category", "") == "strike": _check(not events.any(func(e): return e.id == "pin_mod.strongbox"), "fallen Strongbox has no payout cue/sound")
			if "boss_rule.rust" in rules: _check(not events.any(func(e): return e.id == "pin_mod.spread"), "Rust never displays a suppressed Spread payment")
			return scored
		await process_frame
	_check(false,"paid opening reveal finishes")
	return lab.scored_frames[-1]


func _audio_checkpoint() -> void:
	var director = lab.motion.abilities
	var sound = lab.motion.sound
	for id in BATCH:
		_check(director.history.any(func(e): return e.id == id and e.audio_played and not e.skipped), "native AV-S2 audio dispatched: " + id)
	_check(sound.max_active > 0 and sound.max_active <= 4, "AV-S2 audio respects four-voice cap")
	# These are observed-event presentation probes, not new rule outcomes.
	var observed: Array = director.history.filter(func(e): return e.id in BATCH and e.audio_played)
	for id in BATCH:
		var candidates := observed.filter(func(e): return e.id == id)
		if candidates.is_empty(): continue
		var e: Dictionary = candidates[0]
		var before: int = sound.played
		director.cue(id,e.event,true,e.details)
		_check(sound.played == before and not director.history[-1].audio_played,"skipped sound quiet: " + id)
		OS.delay_msec(450)
		await process_frame
		var muted: bool = sound.muted
		sound.muted = true
		director.cue(id,e.event,false,e.details)
		_check(sound.played == before and not director.history[-1].audio_played,"muted sound quiet: " + id)
		sound.muted = false
		director.cue(id,e.event,false,e.details)
		_check(sound.played > before and director.history[-1].audio_played,"unmuted same-event positive control: " + id)
		sound.muted = muted


func _spread_repair_checkpoint() -> void:
	var art = lab.motion.abilities.salvage_s2
	var before := JSON.stringify(lab.run.to_dict())
	var old_mended: int = lab.run.mended_spot
	_check(lab.run.link_mod(5,2).is_empty(), "alternate Spread neighbour is legal")
	print("JAVS2 diagnostic fixture: Spread 5->2; Repair Bench mended spot 5; restore both after native inspection")
	for state in ["alternate","repaired","restored"]:
		lab.run.mended_spot = 5 if state == "repaired" else old_mended
		if state == "restored": _check(lab.run.link_mod(5,9).is_empty(), "restore purchased neighbour")
		var target := 9 if state == "restored" else 2
		for i in 8: await process_frame
		_check(art.links == {5: target}, "live link follows selected neighbour: " + state)
		_check(art.link_active.get(5,false) == (state == "repaired"), "repair alone restores Spread through Rust: " + state)
		_check((art.metals[5].emission_energy_multiplier > 0.0) == (state == "repaired"), "deck emission matches repair: " + state)
		_check(art.deck.get_node_or_null("Link_5_%d" % target) != null and art.deck.get_node_or_null("Link_5_%d" % (2 if target == 9 else 9)) == null, "no stale neighbour bridge: " + state)
		await _tap(lab.card_hand.pins_button)
		await _tap(lab.pins_view.tile("Pin_5"))
		await _capture("s2_spread_" + state + "_map")
		await _tap(lab.pins_view.close_button)
		var transform: Transform3D = lab._camera.transform
		var assist_visible: bool = lab.assist_panel.visible
		lab.assist_panel.hide()
		lab.set_process(false)
		var focus: Vector3 = (art._point(5) + art._point(target)) * .5
		lab._camera.position = focus + Vector3(.1,1.65,.25)
		lab._camera.look_at(focus)
		await _capture("s2_spread_" + state + "_deck")
		lab._camera.transform = transform
		lab.assist_panel.visible = assist_visible
		lab.set_process(true)
	_check(JSON.stringify(lab.run.to_dict()) == before, "diagnostic restores exact original inventory")
