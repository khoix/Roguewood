extends "res://tests/salvage_c24_journey.gd"
## Identity checkpoint: retain the native C24 mechanics/purchase journey.
const Assets = preload("res://src/presentation/item_assets.gd")
var spread_captured := false
var gold_rolls_checked := 0
func _confirm(control) -> void:
	if is_instance_valid(lab) and lab.shop_panel.offer_sheet.visible and lab.shop_panel.offer_card.item_id == "pin_mod.spread" and not spread_captured:
		for i in 8: await process_frame
		var card = lab.shop_panel.offer_card
		_check(not card.art_pending and card.art.texture == Assets.slot("pin_mod.spread", "card"), "real Spread offer uses painted identity")
		await _capture("s2_spread_offer")
		spread_captured = true
	await super._confirm(control)

func _win(label: String) -> void:
	await _aim()
	for i in 12: await process_frame
	for card in lab.card_hand.buttons.values():
		if card.item_id == "ball.gold":
			_check(not card.art_pending and card.art.texture == Assets.slot("ball.gold", "card"), "native hand retains Gold identity")
	_check(lab.run.mod_links.get(5, 0) == 9, "native Spread purchase still links 5 to 9")
	var key := "moll" if label == "Miser Moll" else "grimewell" if label == "Grimewell" else "rust"
	await _capture("s2_" + key + "_inventory")
	await _spatial_checkpoint(key)
	await super._win(label)

func _champion_batch() -> void:
	await super._champion_batch()
	_check(spread_captured, "native Spread offer captured before purchase")
	_check(gold_rolls_checked > 0, "live Gold material checked after real throws")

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
	var report: Dictionary = await super._throw(shot, spin, set_spin)
	if lab.lane.launch.get("ball_id", "") == "ball.gold":
		gold_rolls_checked += 1
		_check(lab.lane.ball.get_meta("art_item_id", "") == "ball.gold" and _surface(lab.lane.ball) == Assets.slot("ball.gold", "in_play"), "actual thrown Gold retains its live finish")
	return report
