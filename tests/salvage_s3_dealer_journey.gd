extends "res://tests/salvage_c24_journey.gd"
## AV-S3: real match -> Pro Shop, then explicitly logged presentation stock.
## Independent sale/replacement wallet expectations; stock is an explicit fixture.
const Assets = preload("res://src/presentation/item_assets.gd")
func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--artifact-dir="): artifact_dir = arg.trim_prefix("--artifact-dir=")
	root.size = PORTRAIT
	scene = load("res://src/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await _wait_for(func(): return scene.enter.has_focus(), "menu focus")
	await _action("ui_accept")
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "aim", "throw lab ready")
	lab = scene.lab
	lab.trial_log_path = ""
	_check(lab.content.id == "salvage_c20", "C20 fixture loaded")
	await _focus_accept(scene.options)
	if lab.settings.reduced_motion: await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close)
	await _focus_accept(scene.resume)
	while true:
		var frame := await _rule_frame([STRIKE, CLEANUP], [0.0, 0.0], "shop opener")
		if frame.match_over: break
		await _focus_accept(lab.next_rack)
	await _to_shop("AV-S3 opener")
	_check(lab.division.outcome != "lost", "real match earns the Shop")
	await _transactions()
	if failures.is_empty(): print("ROGUEWOOD_SALVAGE_S3_DEALER_OK")
	quit(0 if failures.is_empty() else 1)

func _transactions() -> void:
	var run = lab.run
	run.charms = ["charm.scrap_dealer","charm.tin_tally","charm.cast_iron","charm.workshop","charm.bare_metal"].map(func(id): return {"item_id":id,"paid":4,"mod":"","mod_paid":0,"growth":0})
	run.credit(50,"fixture","")
	lab._refresh_shop()
	print("JAVS3D fixture: full five-Charm row with Scrap Dealer, $50 to test native replacement")
	for i in 4: await process_frame
	await _sell("card:"+str(run.cards.keys()[0]),true,"sale")
	# Logged stock fixture; actual Buy, Cancel and replacement inputs.
	lab.shop.offers = [{"slot":0,"item_id":"charm.rubber_band","price":4,"sold":false}]
	lab._refresh_shop()
	var before: String = JSON.stringify(run.to_dict())
	var count: int = _events().size()
	await _focus_accept(lab.shop_panel.button_for_offer(0))
	await _tap(lab.shop_panel.cancel_choice)
	for i in 4: await process_frame
	_check(JSON.stringify(run.to_dict()) == before and _events().size() == count,"Cancel changes no inventory or cue history")
	root.size = Vector2i(1280,720)
	await _focus_accept(scene.options)
	if not lab.settings.reduced_motion: await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.close); await _focus_accept(scene.resume)
	# Let finite audio voices expire in wall time even under accelerated headless frames.
	OS.delay_msec(400)
	var money: int = run.money
	var sale: int = run.sale_value("charm:2")
	await _focus_accept(lab.shop_panel.button_for_offer(0))
	await _focus_accept(lab.shop_panel.choice_button(1))
	for i in 4: await process_frame
	_check(run.charms[1].item_id == "charm.rubber_band" and run.money == money-4+sale+2,"replacement pays independent sale plus Dealer $2")
	_check(_events().size() == count+1,"replacement produces exactly one Dealer cue")
	await _paid("replacement")
	for mode in ["muted","flash","effects_off"]:
		root.size = PORTRAIT
		await _focus_accept(scene.sound_entry)
		if lab.motion.sound.muted != (mode == "muted"): await _focus_accept(lab.motion.sound.mute_button)
		if lab.motion.sound.enabled != (mode != "effects_off"): await _focus_accept(lab.motion.sound.effects_button)
		await _focus_accept(lab.motion.sound.back_button); await _focus_accept(scene.resume)
		await _focus_accept(scene.options)
		if lab.settings.reduced_motion: await _focus_accept(lab.settings_panel.reduced_motion)
		if lab.settings.reduced_flash != (mode == "flash"): await _focus_accept(lab.settings_panel.reduced_flash)
		await _focus_accept(lab.settings_panel.close); await _focus_accept(scene.resume)
		await _sell("card:"+str(run.cards.keys()[0]),true,mode)
	await _focus_accept(scene.sound_entry)
	await _focus_accept(lab.motion.sound.effects_button)
	await _focus_accept(lab.motion.sound.back_button); await _focus_accept(scene.resume)
	await _sell("charm:1",false,"self_sale")
	# Existing credits must not replay when presentation attaches to a restored run.
	var presenter = lab.motion.abilities.salvage_s3_shop
	presenter.observed_run = null
	count = _events().size()
	for i in 10: await process_frame
	_check(_events().size() == count,"historical ledger is not replayed on attach")

func _events() -> Array:
	return lab.motion.abilities.history.filter(func(e): return e.id == "charm.scrap_dealer")

func _sell(ref: String, paid: bool, label: String) -> void:
	OS.delay_msec(400)
	var money: int = lab.run.money
	var sale: int = lab.run.sale_value(ref)
	var count: int = _events().size()
	await _tap(lab.shop_panel.sell_button(ref))
	await _tap(lab.shop_panel.sell_confirm)
	for i in 4: await process_frame
	_check(lab.run.money == money+sale+(2 if paid else 0),"sale pays independently expected amount: "+label)
	_check(_events().size() == count+(1 if paid else 0),"exact Dealer event count: "+label)
	if paid: await _paid(label)
	else:
		for i in 90: await process_frame
		_check(not lab.motion.abilities.salvage_s3_shop.row.visible,"self-sale leaves no payout presentation")
		await _capture("s3_dealer_"+label)

func _paid(label: String) -> void:
	var presenter = lab.motion.abilities.salvage_s3_shop
	var event: Dictionary = _events()[-1]
	_check(event.details.amount == 2 and event.audio_played == (not lab.motion.sound.muted),"confirmed Dealer $2 dispatches sound")
	_check(presenter.row.visible == lab.motion.sound.enabled and presenter.glyph.details.amount == 2,"live shop glyph shows confirmed amount")
	_check(presenter.glyph.still == bool(lab.settings.reduced_motion or lab.settings.reduced_flash),"shop cue follows reduced settings")
	await _capture("s3_dealer_"+label)
