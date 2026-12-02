extends "res://tests/salvage_c24_journey.gd"
## Identity checkpoint: retain the native C24 mechanics/purchase journey.
const Assets = preload("res://src/presentation/item_assets.gd")
var spread_captured := false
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
	await super._win(label)

func _champion_batch() -> void:
	await super._champion_batch()
	_check(spread_captured, "native Spread offer captured before purchase")
