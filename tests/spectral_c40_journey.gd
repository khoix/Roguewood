extends "res://tests/spectral_c38_journey.gd"
## J03C40 (W19-9a, E18-C40): Spectral's own ideas in the real game, on the C34 fixture
## League (--content=spectral_c34, whose catalogue keeps Spectral's pending items). The
## four are offered only from E22-L05 (shop weight 0 before it), so logged fixture steps seat
## Flat Bonus, Reflection and the Ouija Ball (rightmost), Clairvoyance and Wake the Dead,
## and deal Apparition into the hand before the Hush. Real input:
##   opener: the Ouija Ball rightmost: the aim guide is spirit teal and the status says
##            so; the assist's own spin (+0.5, rightward) is overruled: the throw hooks
##            by itself, left toward a right-hander's pocket;
##   shop 1: Clairvoyance's vision is on the shop; Flat Bonus is sold by a tap, the vision
##            then shows it rising on the Risen shelf; the tapped reroll brings exactly
##            the vision, and Flat Bonus is bought back by a tap at half price. It rejoins
##            at the end of the row, so the Ouija Ball is no longer the rightmost;
##   feature: the Ouija Ball in the middle does nothing: the player's own spin is thrown;
##   shop 2: nothing more rises (Flat Bonus rose once); the row is dragged back so the
##            Ouija Ball is rightmost again;
##   the Hush (the Mirror Line): Apparition, armed: the ball floats, so the Ouija Ball
##            cannot hook it and the player's spin is dropped: it runs straight and the
##            Mirror Line never turns it; the rest of the match hooks by itself again;
##   shop 5: Flat Bonus and Reflection are sold by taps, leaving the Ouija Ball alone;
##            the vision shows Reflection rising, not Flat Bonus again;
##   the Winter Widow (Charm Freeze): the only Charm is the leftmost, so it is frozen:
##            the player's own spin is thrown.
## Every bank equals an independent resolution. Run with --fixed-fps 60.
const Shop = preload("res://src/rules/shop.gd")
const AimOverlay = preload("res://src/presentation/aim_overlay.gd")
const NEW := ["consumable.apparition", "charm.ouija_ball", "shop_upgrade.clairvoyance", "shop_upgrade.wake_the_dead"]
const OUIJA := "charm.ouija_ball"
const FLAT := "charm.flat_bonus"
const REFLECTION := "charm.reflection"
## Aimed right of the pocket: the Ouija Ball's hook brings it in (a strike on House Oil
## and on the Mirror Line; probed before writing this journey).
const OUIJA_SHOT := [0.5, 0.0, 0.7]
var visions := 0 # shop visits whose vision line was checked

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
	_check(lab.content.id == "spectral_c34", "the C34 fixture League is loaded")
	var items: Array = lab.content.catalogue.items.filter(func(i): return i.id in NEW)
	_check(items.size() == NEW.size() and items.all(func(i): return float(i.pool_weight) == 1.0), "the fixture's catalogue has the four, offered since E22-L05")
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	_check(lab.settings.handedness == "right", "a right-handed bowler")
	lab.run.charms = [Inventory._entry(FLAT, 0), Inventory._entry(REFLECTION, 6), Inventory._entry(OUIJA, 6)]
	lab.run.upgrades.append(Inventory._entry("shop_upgrade.clairvoyance", 6))
	lab.run.upgrades.append(Inventory._entry("shop_upgrade.wake_the_dead", 8))
	lab._update_status() # the fixture changed the row behind the game's back
	print("J03C40 fixture: Flat Bonus, Reflection and the Ouija Ball; Clairvoyance and Wake the Dead")
	await _ouija_opener()
	await _ouija_aside()
	await _apparition()
	await _frozen()
	_check(visions >= 5, "Clairvoyance's vision was checked at %d shops" % visions)
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	for i in 60: await process_frame
	if failures.is_empty(): print("ROGUEWOOD_J03C40_OK")
	quit(0 if failures.is_empty() else 1)

## While the Ouija Ball hooks by itself, the journey's straight strike is aimed for the
## hook instead, as a player would aim it.
func _throw(shot: Array, spin: float = 0.0, set_spin: bool = true) -> Dictionary:
	if shot == STRIKE and not is_zero_approx(lab.ouija_spin()):
		shot = OUIJA_SHOT
	return await super._throw(shot, spin, set_spin)

func _guide() -> Color:
	for i in 2: await process_frame
	return lab.get_node("AimOverlay").guide_color

func _ouija_opener() -> void:
	await _wait_for(func(): return lab.state == "aim", "the opener ready")
	await _aim()
	_check(lab.frame_charms() == [FLAT, REFLECTION, OUIJA] and is_equal_approx(lab.ouija_spin(), -0.6), "the Ouija Ball is the rightmost Charm: it hooks left by itself (%.2f)" % lab.ouija_spin())
	_check(await _guide() == AimOverlay.SPIRIT_COLOR and is_equal_approx(lab.charged_spin(), -0.6), "the aim guide turns spirit teal and bends with the hook")
	_check(lab.status.text.contains("Ouija Ball: The ball hooks by itself"), "the status says the ball hooks by itself")
	await _capture("c40_ouija") # the spirit guide, before the throw
	var before: int = lab.history.size()
	var roll := await _throw(OUIJA_SHOT, 0.5)
	var hook := Lane.hook_at_target(roll.launch, roll.knockdown_log)
	_check(is_equal_approx(float(roll.launch.spin), -0.6) and is_equal_approx(lab.assist_panel.spin_slider.value, 0.5),
		"the assist's spin was +0.5, the throw's is the Ouija Ball's (%.2f)" % float(roll.launch.spin))
	_check(hook < -0.05, "the ball hooked left, toward a right-hander's pocket (%.3f m)" % hook)
	var frame := await _bank_with("opener, the Ouija Ball rightmost", before, {})
	_check(not frame.lines.any(func(l): return l.contains("Ouija")), "the Ouija Ball adds no Value or Mult: the log never names it")
	await _finish_match("the opener", frame)

func _ouija_aside() -> void:
	await _wait_for(func(): return lab.state == "aim", "the feature ready")
	await _aim()
	_check(lab.frame_charms() == [REFLECTION, OUIJA, FLAT] and is_zero_approx(lab.ouija_spin()), "Flat Bonus, bought back, is rightmost: the Ouija Ball does nothing")
	_check(await _guide() == AimOverlay.GUIDE_COLOR and not lab.status.text.contains("Ouija Ball:"), "the guide is the usual white, and the status is silent")
	var before: int = lab.history.size()
	var roll := await _throw(STRIKE, 0.25)
	_check(is_equal_approx(float(roll.launch.spin), 0.25), "the player's own spin is thrown (%.2f)" % float(roll.launch.spin))
	var frame := await _bank_with("feature, the Ouija Ball in the middle", before, {})
	await _finish_match("the feature", frame)

func _apparition() -> void:
	await _wait_for(func(): return lab.state == "intro" and lab.hud.intro.visible, "the Hush's introduction")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "the Hush's match ready")
	_check(lab.lane.lane_condition == Lane.MIRROR and lab.frame_charms()[-1] == OUIJA and is_equal_approx(lab.ouija_spin(), -0.6), "the Hush on the Mirror Line, the Ouija Ball rightmost again")
	await _aim()
	var uid := await _deal("consumable.apparition")
	_check(await _arm_thrown(uid) and lab.floating() and lab.card_rules().get("oil_hold", false), "Apparition arms: the next ball floats")
	_check(is_zero_approx(lab.ouija_spin()) and is_zero_approx(lab.charged_spin()), "a floating ball cannot hook: the Ouija Ball yields")
	_check(await _guide() == AimOverlay.GUIDE_COLOR and lab.status.text.contains("Apparition: The ball floats"), "the guide is straight and white; the status says the ball floats")
	_check(lab.toasts.texts().any(func(t): return String(t).begins_with("Apparition: The ball floats")), "the floating ball's line joins the toasts: %s" % str(lab.toasts.texts()))
	print("J03C40 toasts: %s" % str(lab.toasts.texts()))
	_check(not lab.toasts.texts().any(func(t): return String(t).begins_with("Ouija Ball:")), "the Ouija Ball's toast, no longer true, is gone")
	await _wait_for(func(): return not lab.toasts.texts().is_empty() and String(lab.toasts.texts()[0]).begins_with("Apparition"), "the floating ball's toast shows", 900)
	await _capture("c40_apparition") # the straight guide and its toast, before the throw
	var before: int = lab.history.size()
	crossed = false
	_watch_mirror(lab.lane)
	var roll := await _throw(STRIKE, 0.5)
	var hook := Lane.hook_at_target(roll.launch, roll.knockdown_log)
	_check(is_zero_approx(float(roll.launch.spin)) and bool(lab.lane.rules.get("float", false)), "the player's +0.5 spin is dropped: the throw floats with none")
	_check(not crossed and absf(hook) < 0.01, "it ran straight (%.4f m) and the Mirror Line never turned it" % hook)
	var frame := await _bank_with("the Hush, an Apparition throw", before, {1: ["consumable.apparition"]})
	await _spectral_win("the Hush", {"match_over": frame.match_over})
	_check(not lab.run.cards.has(uid) and not lab.equipment.options().any(func(o): return o.uid == uid), "thrown with the Hush's first roll, the card is spent")

func _frozen() -> void:
	await _to_boss("Division 2")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "the Widow's match ready")
	_check(lab.division.rules() == ["boss_rule.charm_freeze"] and lab.frame_charms() == [OUIJA], "the Winter Widow's Charm Freeze, and the Ouija Ball alone")
	_check(is_zero_approx(lab.ouija_spin()) and await _guide() == AimOverlay.GUIDE_COLOR, "the only Charm is the leftmost: frozen, it does nothing")
	var before: int = lab.history.size()
	var roll := await _throw(STRIKE, 0.25)
	_check(is_equal_approx(float(roll.launch.spin), 0.25), "the player's own spin is thrown (%.2f)" % float(roll.launch.spin))
	await _bank_with("the Widow, the Ouija Ball frozen", before, {})
	await _capture("c40_frozen")

## Every shop: Clairvoyance's vision line is the next reroll's; the first, second and
## fifth visits play Wake the Dead and the row (see the header).
func _leave_shop() -> void:
	var shop = lab.shop
	_check(shop.rerolls == 0 and lab.shop_panel.vision.visible and lab.shop_panel.vision.text == lab.shop_vision() and lab.shop_panel.vision.text.begins_with("Clairvoyance · The reroll would bring: "),
		"shop visit %d: Clairvoyance shows the next reroll (%s)" % [shop.visit, lab.shop_panel.vision.text])
	visions += 1
	print("J03C40 shop visit %d: %s" % [shop.visit, lab.shop_panel.vision.text])
	match int(shop.visit):
		1: await _wake()
		2:
			_check(not shop.offers.any(func(o): return o.slot == Shop.RISEN), "nothing more rises: Flat Bonus has risen once")
			lab.shop_panel.charm_reordered.emit(3, 1) # UI-32: the Inventory row's drag, Flat Bonus to the front
			await process_frame
			_check(lab.run.charms.map(func(c): return c.item_id) == [FLAT, REFLECTION, OUIJA], "the row is dragged back: Flat Bonus, Reflection, the Ouija Ball")
		5:
			for i in 2:
				await _tap(lab.shop_panel.sell_button("charm:1"))
				await process_frame
			_check(lab.run.charms.map(func(c): return c.item_id) == [OUIJA], "Flat Bonus and Reflection are sold by taps: the Ouija Ball is alone")
			await _close_inventory()
			var risen: Array = shop.vision(lab.run).filter(func(o): return o.slot == Shop.RISEN).map(func(o): return o.item_id)
			_check(risen == [REFLECTION] and lab.shop_panel.vision.text.contains("Reflection"), "the vision shows Reflection rising, not Flat Bonus again (%s)" % str(risen))
	await super._leave_shop()

func _wake() -> void:
	var shop = lab.shop
	if lab.run.money < 30:
		lab.run.credit(30 - lab.run.money, "fixture: money for the reroll and the buyback")
		lab._refresh_shop()
		print("J03C40 fixture: money for the reroll and the buyback")
	var money: int = lab.run.money
	var sale: int = lab.run.sale_value("charm:1")
	await _tap(lab.shop_panel.sell_button("charm:1"))
	await process_frame
	_check(lab.run.charms.map(func(c): return c.item_id) == [REFLECTION, OUIJA] and lab.run.money == money + sale, "Flat Bonus is sold by a tap for $%d" % sale)
	await _close_inventory()
	var seen: Array = shop.vision(lab.run)
	_check(lab.shop_panel.vision.text == lab.shop_vision() and seen.any(func(o): return o.slot == Shop.RISEN and o.item_id == FLAT) and lab.shop_panel.vision.text.contains("Flat Bonus"),
		"the vision now shows Flat Bonus rising: %s" % lab.shop_panel.vision.text)
	await _capture("c40_vision")
	await _tap(lab.shop_panel.reroll_button)
	await process_frame
	var offered: Array = shop.offers.filter(func(o): return o.slot != Shop.LICENSE).map(func(o): return {"slot": o.slot, "item_id": o.item_id, "price": o.price})
	_check(shop.rerolls == 1 and offered == seen, "the tapped reroll brings exactly what the vision showed")
	_check(not lab.shop_panel.vision.visible, "after the visit's first reroll there is no more vision")
	var risen: Array = shop.offers.filter(func(o): return o.slot == Shop.RISEN)
	var half := ceili(int(lab.run.item(FLAT).purchase_price) / 2.0)
	_check(risen.size() == 1 and risen[0].item_id == FLAT and int(risen[0].price) == half and half >= sale, "Flat Bonus is on the Risen shelf at half price, $%d (sold for $%d)" % [half, sale])
	if risen.is_empty():
		return
	var index: int = shop.offers.find(risen[0])
	money = lab.run.money
	await _tap(lab.shop_panel.button_for_offer(index))
	await process_frame
	_check(shop.offers[index].sold and lab.run.money == money - half and lab.run.charms.map(func(c): return c.item_id) == [REFLECTION, OUIJA, FLAT] and FLAT in shop.risen,
		"Flat Bonus is bought back by a tap: it rejoins at the end of the row")
	await _capture("c40_risen")
	_check(is_zero_approx(lab.ouija_spin()), "with Flat Bonus rightmost the Ouija Ball no longer hooks")

## The Inventory sheet a sale was made from closes with its Done button.
func _close_inventory() -> void:
	if lab.shop_panel.sell_sheet.visible:
		await _tap(lab.shop_panel.sell_close)
		await process_frame
	_check(not lab.shop_panel.sell_sheet.visible, "the Inventory sheet is closed")

func _capture(label: String) -> void:
	print("J03C40 %s lab=%s rules=%s lane=%s score=%d" % [label, lab.state, str(lab.division.rules()), lab.lane.lane_condition, lab.division.match_score])
	if artifact_dir.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(artifact_dir.path_join(label + ".png")) != OK:
		_check(false, "Cannot capture " + label)
