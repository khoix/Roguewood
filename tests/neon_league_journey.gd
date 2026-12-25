extends "res://tests/house_league_journey.gd"
## J22L02 (E22-L02): the full eight-Division Neon League, chosen on the League Board
## and played end to end in the real game with real input (assist strikes).
## Fixture setup (logged, as J22L01 does): after the first opener the champion build
## is seated through the inventory API so assist strikes can reach the provisional
## targets; everything else is real play.
##   menu:      the production board lists House, Neon and the campaign; Neon is open
##              from the start; choosing it offers the Neon Kit (KIT-2: Prism Pins at 7
##              and 10, two Hook, two Glow and two Spare Ball cards, $6) and the
##              Afterglow Kit, locked, naming the Neon title;
##   Divisions: the HUD "Dn/8"; every match on the lane neon.json gives it (openers
##              on House Oil, features and bosses on Long Oil or Two-Tone); each
##              rival's introduction (Slick, Laser Lena and DJ Flicker recur) and its
##              rule in force (Oil Slick, Narrow Lane, Strobe; the champion plays
##              Strobe with Oil Slick); every bank equals an independent resolution;
##   save:      the attempt is left and resumed in Division 5's opener shop. The
##              board is on the House League when Continue is pressed, so the saved
##              attempt's own League is restored;
##   title:     the League victory banks the title and the first clears of all four
##              rivals; the board's Neon trophy is earned; a new Neon attempt has the
##              five gated rewards in its pool.
##   theme:     Codex's Neon theme (E22-L02-ART) is live: each Division's room and
##              the Championship stage, the Long Oil and Two-Tone finishes, the
##              music loop, the flank backdrop and the Neon frame kit; the House
##              kit returns at the Clubhouse.
## Run with --fixed-fps 60.
const UiTheme = preload("res://src/presentation/house_ui_theme.gd")
const ClubModel = preload("res://src/clubhouse/clubhouse_model.gd")
const GATES := ["gate.slick_cleared", "gate.laser_lena_cleared", "gate.dj_flicker_cleared", "gate.neon_champion_cleared", "gate.neon_champion"]
const REWARDS := ["ball.oilskin", "ball.laser", "pin.tempo", "charm.neon_sign", "ball_mod.blacklight"]
const RULES := {"rival.slick": ["boss_rule.oil_slick"], "rival.laser_lena": ["boss_rule.narrow_lane"], "rival.dj_flicker": ["boss_rule.strobe"],
	"rival.dj_flicker_champion": ["boss_rule.strobe", "boss_rule.oil_slick"]}

func _run() -> void:
	tag = "J22L02"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--artifact-dir="): artifact_dir = arg.trim_prefix("--artifact-dir=")
	root.size = PORTRAIT
	manifest = JSON.parse_string(FileAccess.get_file_as_string("res://assets/leagues/neon/manifest.json"))
	scene = load("res://src/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await _wait_for(func(): return scene.enter.has_focus(), "menu focus")
	_check(scene.content.id == "house" and scene.league.item_count == 6 and not scene.league.get_item_text(scene.league.item_count - 1).contains("Campaign") and scene.league.get_item_text(1) == "Neon League" and not scene.league.is_item_disabled(1),
		"the board lists the Neon League after the House League, open from the start (Salvage third, E22-L03; Royal, Spectral and Foundry after), and no test Campaign")
	await _choose_neon()
	_check(scene.content.id == "neon" and scene.content.divisions.size() == 8 and scene.kit.item_count == 2 and scene.kit.get_item_text(0) == "Neon Kit"
		and not scene.kit.is_item_disabled(0) and scene.kit.get_item_text(1) == "Afterglow Kit · Win the Neon League title" and scene.kit.is_item_disabled(1)
		and scene.enter.text == "Start Run", "choosing it offers the eight-Division League, the Neon Kit, and the Afterglow Kit behind the Neon title (%s)" % scene.kit.get_item_text(1))
	_check(not scene.continue_button.visible and is_equal_approx(scene.enter.size.x, scene.run_actions.size.x),
		"UI-75: with no saved run, Start Run takes the whole row")
	await _focus_accept(scene.enter)
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "aim", "throw lab ready")
	lab = scene.lab
	lab.trial_log_path = ""
	var deck: Array = lab.run.cards.values().map(func(c): return c.item_id)
	deck.sort()
	var rack: Array = range(1, 11).map(func(p): return lab.run.rack[p].item_id)
	_check(scene.session.league_id == "league.neon" and scene.session.kit_id == "kit.neon" and lab.run.money == 6
		and deck == ["ball.glow", "ball.glow", "ball.hook", "ball.hook", "ball.spare_ball", "ball.spare_ball"] and rack[6] == "pin.prism" and rack[9] == "pin.prism",
		"the attempt starts with the Neon Kit: %s, %s and $%d" % [str(deck), str(rack), lab.run.money])
	_check(REWARDS.all(func(id): return not _in_pool(id)), "the five rival rewards are not in a first attempt's pool")
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	# In reduced motion the static diamonds still mark the kit's two Prisms.
	var overlay = lab.get_node("AimOverlay")
	await _slide(lab.assist_panel.spin_slider, -0.25)
	_check(overlay.prism_targets(lab.charged_spin()) == [7, 10], "a left curve at the threshold lights both Prism Pins")
	await _capture("neon_prism_ready")
	await _slide(lab.assist_panel.spin_slider, 0.0)
	_check(overlay.prism_targets(lab.charged_spin()).is_empty(), "returning to straight aim clears the highlights")
	# The Neon theme (E22-L02-ART) is live: music, the flank backdrop behind the lane
	# (still, since reduced motion is on) and the Neon frame kit on the attempt's screens.
	_check(lab.league_theme != null and lab.league_theme.music != null and lab.league_theme.music.playing
		and lab.league_theme.music.stream.resource_path == "res://assets/audio/music/neon.ogg", "the Neon League's music loop is playing (the owner's Neon track, 2026-11-16)")
	_check(lab.backdrop.get_meta("backdrop_id", "") == manifest.flank.normal and lab.backdrop.reduced and lab.backdrop.get_index() == 0
		and lab.backdrop.mouse_filter == Control.MOUSE_FILTER_IGNORE, "the Neon flank backdrop is behind the lane, still under reduced motion")
	_check(UiTheme.kit_id() == "neon" and _frame(lab.hud.bar) == "res://assets/ui/neon/hud.svg" and _frame(lab.score_panel) == "res://assets/ui/neon/menu.svg"
		and _frame(lab.panels.slip) == "res://assets/ui/neon/slip.svg" and _frame(lab.card_hand) == "res://assets/ui/neon/panel.svg"
		and lab.next_rack.get_theme_stylebox("normal").texture.resource_path == "res://assets/ui/neon/shop.svg",
		"the attempt's bar, review, slip, hand and buttons wear the Neon frames (%s, %s)" % [_frame(lab.hud.bar), _frame(lab.card_hand)])
	for division in range(1, 9):
		if division == 7:
			# LEAGUE-ACCESS (owner, 2026-12-22: "two D8s" open Royal): a logged fixture
			# step, the House League's Division 8 reached (J22L01 reaches it in play), so
			# this run's own first roll in Division 8 opens the Royal League.
			scene.career.records["league.house"] = {"attempts": 1, "practice_attempts": 0, "best_division": 8, "best_total": 0, "best_frame": 0, "practice_best_frame": 0}
			print("%s fixture: the House League's best Division set to 8 through the Career API (J22L01 reaches it in play)" % tag)
		await _division(division)
	await _title()
	await _next_attempt()
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if lab.league_theme != null and lab.league_theme.music != null:
		lab.league_theme.music.stop() # the audio thread lets go of a playing loop after a few frames
	for i in 5: await process_frame
	if failures.is_empty(): print("ROGUEWOOD_J22L02_OK")
	quit(0 if failures.is_empty() else 1)

## UI-75 (owner, 2026-12-05): the League is chosen on the carousel of title cards. A
## finger swipe to the left brings the next League, Neon, to the middle.
func _choose_neon() -> void:
	var carousel: Control = scene.carousel
	_check(not scene.league.visible and carousel.entries.size() == scene.league.item_count + scene.pending_cards.size() + 2 and carousel.selected == 0
		and carousel.prev_button.visible and carousel.next_button.visible and not scene.clubhouse.grade.visible,
		"UI-75: the board shows one card per League (and one per League to come, and Puzzle Challenge's), House in the middle, with arrows; the House's colours")
	await _scroll_on_carousel()
	await _swipe_carousel(1)
	_check(swipe_followed, "UI-75: the cards follow the finger during the swipe")
	await _wait_for(func(): return scene.league.selected == 1 and scene.content.id == "neon" and not carousel.sliding(), "the Neon League chosen")
	_check(carousel.selected == 1 and is_equal_approx(carousel.offset(1), 0.0) and is_equal_approx(carousel.offset(0), -1.0) and is_equal_approx(carousel.offset(2), 1.0),
		"UI-75: Neon in the middle, House to its left, Salvage to its right")
	# Owner, 2026-12-06: the Clubhouse eases into the highlighted League's colours.
	await _wait_for(func(): return scene.clubhouse.room_color.is_equal_approx(carousel.LOOKS.neon.room), "the Clubhouse in Neon's colours")
	await process_frame
	var kept: Array = scene.clubhouse.grade.material.get_shader_parameter("cards")
	var middle: Rect2 = carousel.visible_cards()[0].rect
	var origin: Vector2 = scene.clubhouse.grade.get_global_rect().position
	_check(scene.clubhouse.grade.visible and kept.size() == 4 and kept[0].is_equal_approx(Vector4(middle.position.x - origin.x, middle.position.y - origin.y, middle.end.x - origin.x, middle.end.y - origin.y)),
		"the Clubhouse takes Neon's colours; the cards keep their own (%s)" % str(kept[0]))
	await _board_capture("jui75_neon_card")

var swipe_followed := false

## A capture of the Clubhouse, where no run's lab is open.
func _board_capture(label: String) -> void:
	print("%s %s screen=%s league=%s" % [tag, label, scene.screen, scene.content.id])
	if artifact_dir.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(artifact_dir.path_join(label + ".png")) != OK:
		_check(false, "Cannot capture " + label)

## The board scrolls; a player brings the cards into view first.
func _show_carousel() -> void:
	var scroll: Node = scene.carousel.get_parent()
	while scroll != null and not (scroll is ScrollContainer): scroll = scroll.get_parent()
	if scroll != null and not (scroll as Control).get_global_rect().encloses(scene.carousel.get_global_rect()):
		(scroll as ScrollContainer).ensure_control_visible(scene.carousel)
		await process_frame
		await process_frame

## UI-77 (owner, 2026-12-05): a finger that starts on the cards and moves up scrolls
## the board, and leaves the League as it was.
func _scroll_on_carousel() -> void:
	var scroll: Node = scene.carousel.get_parent()
	while scroll != null and not (scroll is ScrollContainer): scroll = scroll.get_parent()
	var page := scroll as ScrollContainer
	page.scroll_vertical = 0
	await process_frame
	var start: Vector2 = scene.carousel.get_global_rect().get_center()
	var chosen: int = scene.carousel.selected
	await _touch(start, true)
	for i in 8:
		await _drag(start + Vector2(0, -15.0 * (i + 1)), Vector2(0, -15))
	await _touch(start + Vector2(0, -120), false)
	for i in 5: await process_frame
	_check(page.scroll_vertical > 40 and scene.carousel.selected == chosen and scene.content.id == "house",
		"UI-77: an upward drag that starts on the cards scrolls the board (%d px) and keeps the League" % page.scroll_vertical)
	page.scroll_vertical = 0
	await process_frame

## A finger drawn across the carousel's middle, from right to left for `direction` 1.
func _swipe_carousel(direction: int) -> void:
	var carousel: Control = scene.carousel
	await _show_carousel()
	var start := carousel.get_global_rect().get_center()
	var step := Vector2(-direction * 20.0, 0)
	var before: float = carousel._pos
	swipe_followed = false
	await _touch(start, true)
	for i in 8:
		await _drag(start + step * (i + 1), step)
		if i == 4: swipe_followed = absf(carousel._pos - before) > 0.1 and absf(carousel._pos - before) < 0.9
	await _touch(start + step * 8, false)

func _in_pool(id: String) -> bool:
	for item in lab.content.catalogue.items:
		if item.id == id:
			return item.unlock.kind == "initial" or item.unlock.prerequisites.all(func(p): return p in lab.shop.unlocked)
	return false

func _frame(control: Control) -> String:
	var style := control.get_theme_stylebox("panel") as StyleBoxTexture
	return style.texture.resource_path if style != null and style.texture != null else ""

func _check_stage(division: int, m: Dictionary) -> void:
	var lane: String = m.get("lane_condition", "lane.house") # no listed lane: the standard House Oil lane
	_check(lab.division.division_number() == division and lab.hud.info.text.contains("D%d/8" % division) and lab.lane.lane_condition == lane,
		"Division %d %s: HUD and lane %s (%s)" % [division, m.kind, lane, lab.lane.lane_condition])
	# The theme: each Division's room, the Championship stage for the final boss,
	# and the listed lane's finish.
	var expected := _stage_id(division, m.kind == "boss" and division == 8)
	_check(not expected.is_empty() and _environment() == expected, "Division %d %s: environment %s (%s)" % [division, m.kind, expected, _environment()])
	if m.has("lane_condition"):
		_check(_lane_visual() == "lane_visual." + lane, "Division %d %s: the %s finish (%s)" % [division, m.kind, lane, _lane_visual()])
	if m.kind == "opener":
		_check(lane == "lane.house", "Division %d's opener keeps House Oil" % division)
		if division >= 2:
			for i in 3: await process_frame # the strip shows itself on its own frame
			_check_rail(division)
	if m.kind == "boss":
		var rules: Array = lab.active_rules()
		_check(lab.division.rival().id == m.rival and RULES[m.rival].all(func(r): return r in rules),
			"Division %d boss: %s under %s (%s)" % [division, m.rival, str(RULES[m.rival]), str(rules)])

## UI-6: with the build's five Charms, portrait's rail holds every one on the
## screen, between the info row and the hand, and the slip shows its whole chain.
func _check_rail(division: int) -> void:
	var rail: Control = lab.panels.charms
	var slots: Array = lab.motion.equipment_art.get_children()
	var screen := Rect2(Vector2.ZERO, lab.size)
	_check(rail.visible and lab.panels.charm_count.text == "%d/5" % BUILD.size() and slots.size() == BUILD.size()
		and slots.all(func(s): return s.is_visible_in_tree() and screen.encloses(s.get_global_rect()) and is_equal_approx(s.size.x, slots[0].size.x) and is_equal_approx(s.size.y, slots[0].size.y)),
		"Division %d: the rail shows all %d Charms on the screen, in equal slots (%s; %d slots, strip %s, reaction %s, review %s, options %s, state %s)" % [division, BUILD.size(), str(rail.get_global_rect()),
			slots.size(), str(lab.motion.equipment_art.visible), str(lab.hud.reaction.visible), str(lab.score_panel.visible), str(lab.settings_panel.visible), lab.state])
	_check(rail.global_position.y >= lab.panels.rival.get_global_rect().end.y and rail.get_global_rect().end.y <= lab.card_hand.global_position.y and rail.get_global_rect().end.x <= lab.size.x,
		"Division %d: the rail sits between the info row and the hand (%s; hand at %s)" % [division, str(rail.get_global_rect()), str(lab.card_hand.global_position.y)])
	# W19-13: the slip shows the run score and this match's frame boxes, inside its frame.
	var slip: Control = lab.panels.slip_card
	_check(slip.visible and lab.panels.slip_total.text == str(lab.total_score) and lab.panels.slip.get_global_rect().grow(0.5).encloses(slip.get_global_rect())
		and is_equal_approx(lab.panels.slip.size.y, lab.regions.slip.size.y),
		"Division %d: the slip shows the run score %s inside its frame (%s in %s)" % [division, lab.panels.slip_total.text, str(slip.get_global_rect()), str(lab.panels.slip.get_global_rect())])

func _resumed_ok() -> bool:
	return scene.content.id == "neon" and scene.league.selected == 1 and scene.session.league_id == "league.neon" and lab.league_theme != null and UiTheme.kit_id() == "neon"

## The board is put back on the House League before Continue, so the saved attempt
## must bring its own League with it.
func _save_and_resume() -> void:
	var money: int = lab.run.money
	await _focus_accept(scene.back)
	await _wait_for(func(): return scene.screen == "menu" and scene.continue_button.visible, "Continue Attempt offered")
	# UI-75: Continue and New Run share the row, half each.
	_check(scene.enter.text == "New Run" and scene.continue_button.get_parent() == scene.enter.get_parent()
		and is_equal_approx(scene.continue_button.global_position.y, scene.enter.global_position.y)
		and absf(scene.continue_button.size.x - scene.enter.size.x) <= 1.0 and scene.continue_button.text.contains("\nMatch ")
		and is_equal_approx(scene.continue_button.size.y, scene.enter.size.y)
		and (scene.enter.get_theme_stylebox("normal") as StyleBoxFlat).border_width_bottom == (scene.continue_button.get_theme_stylebox("normal") as StyleBoxFlat).border_width_bottom
		and (scene.enter.get_theme_stylebox("normal") as StyleBoxFlat).shadow_size == (scene.continue_button.get_theme_stylebox("normal") as StyleBoxFlat).shadow_size,
		"UI-75 and UI-77: Continue (%s) and New Run share one row, half each, the same height with the same lip and shadow" % scene.continue_button.text.replace("\n", " / "))
	var holder: Node = scene.run_actions.get_parent()
	while holder != null and not (holder is ScrollContainer): holder = holder.get_parent()
	(holder as ScrollContainer).ensure_control_visible(scene.run_actions)
	for i in 3: await process_frame
	await _board_capture("jui75_continue_row")
	# Right on the keys turns the cards; past the last League they wrap round to the House.
	scene.carousel.grab_focus()
	for i in scene.carousel.entries.size() - scene.league.selected: # Neon is second, Salvage (J22L03) third, Royal (J22L04) fourth; the Coming Soon cards follow
		await _action("ui_right")
		_check(scene.carousel.has_focus(), "UI-75: the cards keep the keyboard focus as they turn")
	await _wait_for(func(): return scene.content.id == "house" and scene.continue_button.visible and not scene.carousel.sliding(), "the board on the House League, Continue still offered")
	_check(UiTheme.kit_id() == "house" and scene.clubhouse.visible, "back at the Clubhouse the House frames return")
	await process_frame
	_check(is_equal_approx(scene.continue_button.size.y, scene.enter.size.y) and is_equal_approx(scene.continue_button.size.y, scene.run_actions.size.y),
		"UI-78: after the cards turn, Continue (%.0f) is still New Run's height (%.0f)" % [scene.continue_button.size.y, scene.enter.size.y])
	await _focus_accept(scene.continue_button)
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "shop", "the attempt resumes in Division 5's shop")
	lab = scene.lab
	lab.trial_log_path = ""
	_check(lab.division.division_number() == 5 and lab.run.money == money and lab.run.charms.size() == BUILD.size() and _resumed_ok(),
		"the resumed attempt is the Neon League's, in Division 5 with its build")

func _title() -> void:
	_check(lab.division.outcome == "won" and lab.next_rack.text == "Division Result", "the Neon champion is beaten: the League is won")
	await _capture("j22n_champion")
	await _focus_accept(lab.next_rack)
	await _wait_for(func(): return lab.hud.result.visible, "victory screen")
	var career: Dictionary = scene.career
	_check(lab.hud.result_title.text.contains("Neon League cleared") and lab.hud.result_body.text.contains("D8 Boss"), "the victory lists the League's Divisions")
	# UI-8: the end screen reads as sections: a headline, tiles, rewards, goals, and
	# one row of match chips per Division under a header row.
	var view: Control = lab.hud.result_view
	var matches: Control = view.find_child("ResultMatches", true, false)
	_check(view.visible and not lab.hud.result_body.visible and view.find_child("ResultHeadline", true, false).text == "Neon League cleared!"
		and view.find_child("ResultStats", true, false).get_child_count() == 4 and matches != null and matches.find_child("MatchesGrid", true, false).columns == 8 and matches.find_child("MatchKinds", true, false).get_child_count() == 4
		and view.find_children("ResultHighlight", "", true, false).is_empty() and not lab._pending_awards.get("awards", {}).get("kept", {}).get("items", []).is_empty(),
		"the end screen is sections: headline, four tiles and the matches, eight Division columns by three kinds (UI-65); what was kept waits for the awards (UI-40)")
	await _matches_scroll(matches)
	_check(RULES.keys().all(func(r): return career.first_clears.has(r)), "Slick, Laser Lena, DJ Flicker and the champion are first clears")
	_check(GATES.all(func(g): return g in career.unlocked) and int(career.championships.get("league.neon", {}).get("wins", 0)) == 1
		and not career.championships.has("league.house"), "the four rival gates and the Neon title are in the Career; the House title is not")
	var opened: Array = lab._pending_awards.get("awards", {}).get("kept", {}).get("opened", []).map(func(o): return "%s:%s" % [o.kind, o.name])
	_check("league:Royal League" not in opened and "kit:Afterglow Kit" in opened,
		"LEAGUE-ACCESS: the awards do not name the Royal League again (Division 8 opened it), only the Afterglow Kit (%s)" % str(opened))
	await _capture("j22n_title")

## UI-65 (owner, 2026-12-04): only the matches scroll, sideways, in their own frame.
## Real input: the mouse wheel over the frame moves it right; the page itself does not
## scroll in portrait, and the kind names stay put.
func _matches_scroll(matches: Control) -> void:
	for i in 4: await process_frame # the sheet settles its height (_fit_result)
	var scroll: ScrollContainer = matches.find_child("MatchesScroll", true, false)
	var grid: Control = scroll.find_child("MatchesGrid", true, false)
	var kinds: Control = matches.find_child("MatchKinds", true, false)
	var page: ScrollContainer = lab.hud.result_sections.get_parent()
	_check(grid.size.x > scroll.size.x + 100.0, "the eight Divisions are wider than the frame (%.0f in %.0f)" % [grid.size.x, scroll.size.x])
	# UI-68: the matches go to the last Division. Reduced motion is on: they are there at once.
	for i in 4: await process_frame
	var last: Control = grid.get_child(grid.columns - 1) # the last Division's heading
	_check(not lab.hud.revealing_matches() and scroll.scroll_horizontal == lab.hud._matches_end(scroll) and last.text == "D8"
		and scroll.get_global_rect().grow(1.0).encloses(last.get_global_rect()), "reduced motion: the matches open at D8, in view (%d)" % scroll.scroll_horizontal)
	# With motion: a beat at D1, then a visible glide to D8.
	print("J22L02 fixture: the reveal again with reduced motion off")
	lab.hud.reduced_motion = false
	scroll.scroll_horizontal = 0
	lab.hud._reveal_last_division()
	for i in 8: await process_frame
	_check(lab.hud.revealing_matches() and scroll.scroll_horizontal == 0, "with motion the matches open at D1, then glide (%d)" % scroll.scroll_horizontal)
	var seen := 0
	var glide := 0
	while lab.hud.revealing_matches() and glide < 180:
		await process_frame
		glide += 1
		if scroll.scroll_horizontal > 0 and scroll.scroll_horizontal < lab.hud._matches_end(scroll): seen += 1
	lab.hud.reduced_motion = lab.settings.reduced_motion
	_check(scroll.scroll_horizontal == lab.hud._matches_end(scroll) and seen >= 10 and last.text == "D8"
		and scroll.get_global_rect().grow(1.0).encloses(last.get_global_rect()),
		"the matches scroll visibly (%d frames between) to D8, in view at the frame's right (%d of %d)" % [seen, scroll.scroll_horizontal, lab.hud._matches_end(scroll)])
	await _capture("j22n_matches_revealed")
	_check(page.get_v_scroll_bar().max_value <= page.size.y + 1.0, "portrait: the page holds everything without scrolling (%.0f of %.0f)" % [page.get_v_scroll_bar().max_value, page.size.y])
	_check(lab.get_viewport_rect().encloses(matches.get_global_rect()), "the matches frame is on screen (%s)" % str(matches.get_global_rect()))
	var kinds_at := kinds.get_global_rect().position
	var at := root.get_screen_transform() * scroll.get_global_rect().get_center()
	for i in 8:
		for pressed in [true, false]:
			var wheel := InputEventMouseButton.new()
			wheel.button_index = MOUSE_BUTTON_WHEEL_UP # back toward D1
			wheel.pressed = pressed
			wheel.position = at
			wheel.global_position = at
			Input.parse_input_event(wheel)
		await process_frame
	await process_frame
	_check(scroll.scroll_horizontal < lab.hud._matches_end(scroll) and kinds.get_global_rect().position == kinds_at and page.scroll_vertical == 0,
		"the wheel scrolls the matches sideways (%d), not the page; the kind names stay" % scroll.scroll_horizontal)
	await _capture("j22n_matches_scrolled")
	scroll.scroll_horizontal = 0
	await process_frame

func _next_attempt() -> void:
	await _focus_accept(lab.hud.menu_button)
	await _through_awards()
	await _wait_for(func(): return scene.screen == "menu", "back to the menu", 400)
	await _to_lanes()
	_check(scene.content.id == "neon" and scene.enter.text == "Start Run" and scene.carousel.selected == 1, "the board stays on the Neon League")
	var trophy: Array = ClubModel.trophies(scene.career, scene.career_graph).filter(func(t): return t.id == "league.neon")
	_check(trophy.size() == 1 and trophy[0].earned, "the Neon League trophy is on the shelf")
	await _focus_accept(scene.enter)
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "aim", "attempt 2")
	lab = scene.lab
	_check(GATES.all(func(g): return g in lab.shop.unlocked) and REWARDS.all(func(id): return _in_pool(id)),
		"Oilskin Ball, Laser Ball, Tempo Pin, Neon Sign and Blacklight join this attempt's pool")
	await _capture("j22n_attempt2")
