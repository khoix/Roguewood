extends "res://tests/slice_journey.gd"
## JKIT1 (KIT-1, W18-7): a kit earned in one League is chosen in another, and the run
## keeps it across a real restart. The House League, two engine processes sharing one
## save directory. Fixture steps (logged, through the Career API): the Neon title's
## gate, and nine, then ten, Salvage runs that reached Division 4 (J22L02 wins the
## Neon title in play; a deep run is counted by career_profile, kit_carry_test).
##   1 a fresh Career lists only the House kits. With the Neon title and nine deep
##     Salvage runs, the House picker adds the Neon Kit and the Afterglow Kit, each
##     marked "· Neon League", and hides the Salvage Kit (one run short), the Scrapyard
##     Kit and the Court Kit. The Afterglow Kit, chosen with real input, starts the run
##     with its Tempo Pin, two Laser and two Oilskin Balls and $10; a frame is played and
##     the attempt saved with the kit's id;
##   2 restart: Continue resumes the run with the Afterglow Kit (not the House Kit), a
##     second frame is played, and back in the Clubhouse a tenth deep Salvage run adds
##     the Salvage Kit, still without the Scrapyard Kit.
const UiTheme = preload("res://src/presentation/house_ui_theme.gd")
var stage := 1

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--artifact-dir="): artifact_dir = arg.trim_prefix("--artifact-dir=")
		if arg.begins_with("--stage="): stage = int(arg.trim_prefix("--stage="))
	root.size = PORTRAIT
	scene = load("res://src/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await _wait_for(func(): return scene.screen == "menu", "menu")
	if stage == 1: await _stage_one()
	else: await _stage_two()
	if failures.is_empty(): print("ROGUEWOOD_JKIT1_OK" if stage == 2 else "ROGUEWOOD_JKIT1_STAGE%d_OK" % stage)
	quit(0 if failures.is_empty() else 1)

func _capture(label: String) -> void:
	print("JKIT1 %s screen=%s kits=%s session=%s" % [label, scene.screen, str(_kits()), str(scene.session)])
	if artifact_dir.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(artifact_dir.path_join(label + ".png")) != OK:
		_check(false, "Cannot capture " + label)

func _kits() -> Array:
	var out: Array = []
	for i in scene.kit.item_count:
		out.append(scene.kit.get_item_text(i) + (" (locked)" if scene.kit.is_item_disabled(i) else ""))
	return out

func _salvage_deep_runs(n: int) -> void:
	scene.career.records["league.salvage"] = {"attempts": n, "practice_attempts": 0, "best_division": 4, "best_total": 0, "best_frame": 0,
		"practice_best_frame": 0, "wins": 0, "deep_runs": n}
	scene._save_career()
	print("JKIT1 fixture: %d Salvage runs that reached Division 4, through the Career API" % n)
	scene._show_menu()
	await _wait_for(func(): return scene.screen == "menu" and not scene.carousel.sliding(), "the menu again")
	for i in 5: await process_frame

## Opens the kit list and moves to `index` with the keys, as a player does.
func _choose_kit(index: int) -> void:
	scene.kit.grab_focus()
	await _action("ui_accept")
	var popup: PopupMenu = scene.kit.get_popup()
	await _wait_for(func(): return popup.visible, "the kit list opens")
	for i in 8:
		if popup.get_focused_item() == index: break
		await _action("ui_down")
	await _capture("jkit1_kit_list")
	await _action("ui_accept")

func _play_frame(label: String) -> void:
	await _aim()
	if not lab.settings_panel.assist.button_pressed: # throw settings outlast a restart (UI-59)
		await _focus_accept(scene.options)
		if not lab.settings_panel.reduced_motion.button_pressed: await _focus_accept(lab.settings_panel.reduced_motion)
		await _focus_accept(lab.settings_panel.assist)
		await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	await _throw(STRIKE)
	var scored := await _scored()
	_check(scored.has("banked"), "%s: a frame is scored with the carried kit" % label)

func _stage_one() -> void:
	_check(scene.content.id == "house" and _kits() == ["House Kit", "Tournament Kit · win the House League title (locked)"],
		"a fresh Career: the House picker lists only the House kits (%s)" % str(_kits()))
	scene.career.unlocked.append("gate.neon_champion")
	print("JKIT1 fixture: granted gate.neon_champion through the Career API (J22L02 earns it in play)")
	await _salvage_deep_runs(9)
	var expected := ["House Kit", "Tournament Kit · win the House League title (locked)", "Neon Kit · Neon League", "Afterglow Kit · Neon League"]
	_check(_kits() == expected, "the Neon title carries both Neon kits after the House kits; nine deep Salvage runs carry nothing (%s)" % str(_kits()))
	await _capture("jkit1_house_picker")
	await _choose_kit(3)
	_check(scene.kit.selected == 3 and scene._chosen_kit().get("id") == "kit.afterglow", "the Afterglow Kit is chosen with the keys (%d)" % scene.kit.selected)
	# KIT-DEF (owner, 2026-12-09): the next League opens on its own kit, not the one
	# chosen on House; turning back to House finds the Afterglow Kit still chosen.
	scene.carousel.grab_focus()
	await _action("ui_right")
	await _wait_for(func(): return scene.content.id == "neon" and not scene.carousel.sliding(), "the Neon League on the carousel")
	_check(scene.kit.selected == 0 and scene._chosen_kit().get("id") == "kit.neon", "the Neon League opens on the Neon Kit, not the Afterglow Kit chosen on House (%d: %s)" % [scene.kit.selected, scene.kit.get_item_text(scene.kit.selected)])
	await _action("ui_left")
	await _wait_for(func(): return scene.content.id == "house" and not scene.carousel.sliding(), "the House League again")
	_check(scene.kit.selected == 3 and scene._chosen_kit().get("id") == "kit.afterglow", "back on House, the Afterglow Kit is still chosen (%d)" % scene.kit.selected)
	await _focus_accept(scene.enter)
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "aim", "the run starts", ROLL_FRAMES)
	lab = scene.lab
	var cards: Array = lab.run.deck_cards().values()
	cards.sort()
	_check(scene.session.league_id == "league.house" and scene.session.kit_id == "kit.afterglow" and lab.run.money == 10
		and cards == ["ball.laser", "ball.laser", "ball.oilskin", "ball.oilskin"] and String(lab.run.rack[1].item_id) == "pin.tempo",
		"the House run starts with the Afterglow Kit: Tempo Pin at 1, two Laser and two Oilskin Balls, $10 (%s, %s)" % [str(cards), str(lab.run.money)])
	_check(UiTheme.kit_id() == "house" and scene.content.kit.get("id") == "kit.afterglow", "it is the House League, in House's frames, with Neon's kit")
	await _play_frame("stage 1")
	await _capture("jkit1_afterglow_in_house")
	var saved: Dictionary = scene._saved_attempt()
	_check(saved.ok and saved.payload.get("kit_id") == "kit.afterglow", "the attempt is saved with its kit's id (%s)" % str(saved.payload.get("kit_id")))

func _stage_two() -> void:
	await _wait_for(func(): return scene.continue_button.visible, "the saved run is offered")
	await _focus_accept(scene.continue_button)
	await _wait_for(func(): return scene.lab != null and scene.lab.state in ["aim", "frame_done", "shop"], "the run resumes", ROLL_FRAMES)
	lab = scene.lab
	print("JKIT1 resumed in %s" % lab.state)
	_check(scene.content.kit.get("id") == "kit.afterglow" and scene.session.kit_id == "kit.afterglow" and scene.content.id == "house",
		"after a restart the run keeps the Afterglow Kit, not the House League's first kit (%s)" % str(scene.content.kit.get("id")))
	if lab.state == "frame_done": await _focus_accept(lab.next_rack)
	await _wait_for(func(): return lab.state in ["aim", "intro", "shop"], "the next frame or the shop", ROLL_FRAMES)
	if lab.state == "shop": await _leave_shop()
	await _play_frame("stage 2")
	await _capture("jkit1_resumed")
	await _focus_accept(scene.back)
	await _wait_for(func(): return scene.screen == "menu", "back in the Clubhouse")
	await _salvage_deep_runs(10)
	_check(_kits().slice(2) == ["Neon Kit · Neon League", "Afterglow Kit · Neon League", "Salvage Kit · Salvage League"],
		"the tenth deep Salvage run carries the Salvage Kit; the Scrapyard Kit stays hidden (%s)" % str(_kits()))
	await _capture("jkit1_salvage_carried")
