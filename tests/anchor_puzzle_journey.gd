extends "res://tests/scoring_journey.gd"
## JPUZZLE. Real Clubhouse, keyboard Throw controls, Jolt and frame banking.
## Keep the verified leave playable and a separate League run resumable.
const LANDSCAPE := Vector2i(800, 450)

func _leave() -> void:
	await _focus_accept(scene.back)
	await _focus_accept(scene.confirm.confirm_button)
	await _wait_for(func(): return scene.screen == "menu", "return to Clubhouse")

var _menu_seen := false
var _menu_seen_loading := false
var _picker_seen := false

## W19-13h (owner, 2026-12-17): Puzzle Challenge is the card before Endless Tour, two
## turns left of the House League, in its own crimson; Play Puzzle starts it.
func _puzzle() -> void:
	var c = scene.carousel
	var index: int = c.entries.size() - 2
	for turn in 2:
		if c.selected == index: break
		c.grab_focus() # the cards turn with Left and Right, as a keyboard player turns them
		await _action("ui_left")
		await _wait_for(func(): return not c.sliding(), "the Puzzle Challenge card")
		for i in 3: await process_frame
	var card: Dictionary = c.entries[index]
	_check(card.name == "Puzzle Challenge" and card.look == "puzzle" and card.numeral == "" and scene.on_puzzle_card(), "W19-13h: the card before Endless Tour is Puzzle Challenge (%s)" % card.name)
	_check(scene.enter.text == "Play Puzzle" and not scene.enter.disabled and not scene.continue_button.visible and not scene.kit.visible
		and scene.details.text == scene.PUZZLE_LINE, "W19-13h: on its card the action is Play Puzzle, with no Kit or Continue (%s)" % scene.enter.text)
	var plate: StyleBoxFlat = scene.enter.get_theme_stylebox("normal")
	_check(plate.bg_color == scene.Clubhouse.PUZZLE_ACTION.fill, "W19-13h: Play Puzzle is crimson, not brass (%s)" % str(plate.bg_color))
	if not _menu_seen:
		_menu_seen = true
		_check(card.subtitle == "Goal 1000", "W19-13h: an unsolved day's card shows its goal (%s)" % card.subtitle)
		await _capture("puzzle_card")
		root.size = LANDSCAPE
		for i in 6: await process_frame
		await _capture("puzzle_card_wide")
		root.size = PORTRAIT
		for i in 6: await process_frame
		await _focus_accept(scene.club_menu_button) # and the hamburger menu no longer holds it
		var entries: Array = scene.club_menu_list.get_children().filter(func(c): return c is Button).map(func(c): return c.text)
		_check(entries == ["How to Play", "Try Seed", "Sound & Effects", "Game Settings", "Close"], "W19-13h: the menu holds no game mode (%s)" % str(entries))
		scene.close_club_menu()
	else:
		_check(card.subtitle == "Best today 1200", "W19-13h: the card gives today's best (%s)" % card.subtitle)
	scene.loading_always = true # as on the Web, where every run starts behind its loading screen
	await _focus_accept(scene.enter)
	await _pick_spot(10)
	# W19-13h (owner, 2026-12-17: "It also needs a load screen as well."): its own,
	# in the card's crimson, the Anchor in the trophy's place, with its own lines.
	_check(scene.loading_shown() and scene.loading.look == "puzzle" and scene.loading.league_name == "Puzzle Challenge" and scene.loading.trophy != null
		and scene.loading.room == null and scene.loading.line in scene.LeagueLoading.LINES.puzzle and scene.lab.input_paused,
		"W19-13h: Play Puzzle opens Puzzle Challenge's loading screen (%s)" % scene.loading.line)
	if not _menu_seen_loading:
		_menu_seen_loading = true
		for i in 2: await process_frame
		await _capture("puzzle_loading")
		root.size = LANDSCAPE
		for i in 3: await process_frame
		await _capture("puzzle_loading_wide")
		root.size = PORTRAIT
	await _wait_for(func(): return not scene.loading_shown(), "the loading screen lifts", 600)
	_check(scene.loading_log.revealed == "ready", "W19-13h: it lifts by itself once the lane is drawn (%s)" % str(scene.loading_log))
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "aim", "puzzle ready")
	lab = scene.lab
	lab.trial_log_path = ""
	var place: String = root.get_node("Graphics").crash.place(scene)
	_check(place.begins_with("Puzzle · Lms ") and place.ends_with(" · Frame 1 · Roll 1 · Aim"), "CRASH-1: the crash record names a puzzle (%s)" % place)

## W20-22 (owner, 2026-12-18): Play Puzzle opens the Puzzle Challenge menu, before
## the loading screen: the type, then the challenge. Keys only, as a keyboard player.
func _pick_spot(spot: int) -> void:
	var menu = scene.puzzle_menu
	_check(menu != null and menu.is_visible_in_tree() and menu.page == "types" and not scene.loading_shown() and not scene.club_menu_button.visible,
		"W20-22: Play Puzzle opens the Puzzle Challenge menu first, before any loading screen")
	var lms: Button = menu.tiles_box.get_node("Type_lms")
	var pattern: Button = menu.tiles_box.get_node("Type_pattern")
	_check(menu.title.text == "Puzzle Challenge" and lms.has_focus() and menu.tiles.size() == 3, "W20-22: it asks for the type, Last Man Standing focused")
	if not _picker_seen:
		_picker_seen = true
		await _capture_both("picker_types")
		await _focus_accept(pattern)
		_check(menu.page == "pattern" and menu.tiles.size() == 20 and menu.title.text == "Pattern Recognition", "W20-22: Pattern Recognition lists twenty patterns")
		var locked: Array = menu.tiles.filter(func(t): return t.get_meta("entry").get("locked", false)).map(func(t): return t.get_meta("entry").name)
		_check(locked == ["Arrowhead", "Left Diamond", "Right Diamond", "Big Four"], "W20-22: a fresh Career's Phantom patterns are locked (%s)" % str(locked))
		_check(not menu.play_button.disabled and menu.play_button.text == "Play" and menu.selected.name == "Front Pair", "W20-24: the first pattern is open to play (%s)" % menu.play_button.text)
		menu.tiles.filter(func(t): return t.get_meta("entry").name == "Left Diamond")[0].grab_focus()
		await process_frame
		_check(menu.selected.name == "Left Diamond" and menu.detail.find_child("Locked", true, false).text.begins_with("Locked") and menu.play_button.disabled, "W20-22: a locked pattern says so, not which pin, and cannot be played")
		await _capture_both("picker_patterns")
		await _action("ui_cancel")
		_check(menu.page == "types" and (not is_instance_valid(pattern) or pattern.is_queued_for_deletion()) and menu.tiles_box.get_node("Type_pattern").has_focus(), "W20-22: Back returns to the types, on the one left")
		lms = menu.tiles_box.get_node("Type_lms")
		await _focus_accept(menu.back_button)
		_check(scene.puzzle_menu == null and scene.screen == "menu" and scene.on_puzzle_card() and scene.club_menu_button.visible, "W20-22: Back from the types closes the menu, on the puzzle's card")
		await _focus_accept(scene.enter)
		menu = scene.puzzle_menu
		lms = menu.tiles_box.get_node("Type_lms")
	await _focus_accept(lms)
	_check(menu.page == "lms" and menu.tiles.size() == 10 and menu.title.text == "Last Man Standing", "W20-22: Last Man Standing lists its ten spots")
	var tile: Button = menu.tiles_box.find_child("Spot%d" % spot, true, false)
	tile.grab_focus()
	await process_frame
	_check(menu.selected.puzzle.id == "puzzle.lms.%d" % spot and menu.detail.find_child("Name", true, false).text == "Spot %d" % spot
		and menu.detail.find_child("Medals", true, false).get_child_count() >= 3, "W20-22: a spot shows its medals beside the rack")
	await _footer_row("the Last Man Standing page")
	if not _menu_seen_loading: await _capture_both("picker_spots")
	await _tap(tile) # owner, 2026-12-19: a tap only selects, even on the chosen spot
	await _focus_accept(tile)
	for i in 3: await process_frame
	_check(scene.puzzle_menu != null and menu.page == "lms" and not scene.loading_shown() and menu.selected.puzzle.id == "puzzle.lms.%d" % spot,
		"W20-22: tapping or pressing a spot only selects it; nothing starts")
	await _focus_accept(menu.play_button)
	await _wait_for(func(): return scene.puzzle_menu == null and scene.loading_shown(), "Play opens the loading screen")
	_check(scene.content.puzzle.id == "puzzle.lms.%d" % spot, "W20-22: the spot picked is the puzzle played")

## Owner's play notes, 2026-12-21: Back and the action (Play or Start) share the
## bottom row, equal in width, spanning the screen (inside its margins).
func _footer_row(where: String) -> void:
	var menu = scene.puzzle_menu
	for i in 2: await process_frame
	var back: Rect2 = menu.back_button.get_global_rect()
	var action: Rect2 = menu.action_button.get_global_rect()
	var screen: Rect2 = menu.get_global_rect()
	_check(menu.action_button.visible and absf(back.position.y - action.position.y) < 1.0 and absf(back.size.x - action.size.x) < 2.0
		and back.position.x < action.position.x and back.position.x - screen.position.x < 40.0 and screen.end.x - action.end.x < 40.0
		and screen.end.y - back.end.y < 40.0, "Play notes: on %s, Back and %s share the bottom row, equal and full width (%s, %s in %s)" % [where, menu.action_button.text, str(back), str(action), str(screen)])

func _capture_both(label: String) -> void:
	for i in 4: await process_frame
	await _capture(label)
	root.size = LANDSCAPE
	for i in 6: await process_frame
	await _capture(label + "_wide")
	root.size = PORTRAIT
	for i in 6: await process_frame

func _show(label: String, dimensions: Vector2i) -> void:
	root.size = dimensions
	for i in 6: await process_frame
	await _capture(label)
	var box: Rect2 = lab.puzzle.get_global_rect()
	_check(lab.puzzle.is_visible_in_tree() and scene.get_global_rect().encloses(box), label + " fits")
	if lab.state == "frame_done":
		_check(not box.intersects(lab.score_panel.get_global_rect()), label + " leaves the tally clear")
	# W20-22 play notes (owner, 2026-12-18: "The retry button is blocking text"): the
	# bar's words keep clear of Retry and the menu button.
	_bar_clear(label)

## The words the bar draws (not their stretched boxes) keep clear of the two buttons.
func _bar_clear(label: String) -> void:
	var buttons: Rect2 = scene.retry_button.get_global_rect().merge(scene.menu_button.get_global_rect())
	var covered: Array = []
	for l in [lab.hud.title_label, lab.hud.score_label, lab.hud.frames_label]:
		if not l.is_visible_in_tree() or l.text.is_empty(): continue
		var box: Rect2 = l.get_global_rect()
		var width: float = l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
		var drawn := Rect2(box.position, Vector2(minf(width, box.size.x), box.size.y))
		if l.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT: drawn.position.x = box.end.x - drawn.size.x
		elif l.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER: drawn.position.x = box.get_center().x - drawn.size.x * 0.5
		if drawn.intersects(buttons): covered.append("%s %s" % [l.name, l.text])
	_check(scene.retry_button.visible and covered.is_empty(), "W20-22: %s, Retry covers none of the bar's words %s" % [label, str(covered)])

## The roll view's one-row bar, where the owner saw Retry over the score.
func _watch_roll(label: String) -> void:
	if await _wait_for(func(): return lab.state == "rolling", "the ball away", 600):
		for i in 2: await process_frame
		_bar_clear(label)
		await _capture(label)

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--artifact-dir="): artifact_dir = arg.trim_prefix("--artifact-dir=")
	root.size = PORTRAIT
	scene = load("res://src/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(scene)
	await _wait_for(func(): return scene.enter.has_focus(), "menu focus")
	await _focus_accept(scene.enter)
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "aim", "open House run")
	scene.open_menu()
	_check(not scene.puzzle_select.visible and not scene.retry_button.visible, "W20-22: a League run's menu has no Puzzle Select, and no Retry")
	scene.close_menu()
	await _leave()
	var career: Dictionary = scene.career.duplicate(true)
	var files := [FileAccess.get_sha256(scene.store.path("attempt")), FileAccess.get_sha256(scene.store.path("career"))]
	_check(scene.continue_button.visible and not files.has(""), "saved League run before puzzle")
	var previous := ConfigFile.new()
	previous.set_value("best", "date", "2001-01-01")
	previous.set_value("best", "score", 1500)
	_check(previous.save(scene.store.directory.path_join(scene.PUZZLE_RECORD)) == OK, "seed an older daily record")
	await _puzzle()
	var loadout: Dictionary = lab.run.loadout()
	_check(lab.save_store == null and lab.division.practice and lab.puzzle.best == 0, "isolated fresh puzzle")
	_check(lab.content.kit.deck.is_empty() and lab.armed_ball_id() == "ball.house" and lab.lane.lane_condition == "lane.house"
		and loadout.pins[10] == "pin.anchor" and loadout.pins.values().count("pin.wood") == 9
		and loadout.charms == ["charm.lone_survivor"], "fixed House loadout")
	_check(lab.hud.title_label.text in ["Last Man Standing · Spot 10", "Spot 10"], "W20-22: the bar names the challenge (%s)" % lab.hud.title_label.text)
	_check(lab.league_theme.music.playing and lab.league_theme.music.stream.resource_path == "res://assets/audio/music/puzzle.ogg", "MUSIC-2: a puzzle plays the puzzle track")
	_check(scene.retry_button.visible and scene.menu_button.visible, "W20-22: Retry sits beside the menu in a puzzle")
	var spot10: Array = ["HouseTitle", "DivisionTitle"].map(func(n): return lab.league_theme.environment.find_child(n, false, false).text)
	_check(spot10 == ["LAST MAN STANDING", "SPOT 10"], "Play notes: the lane's sign names the puzzle, not the League (%s)" % str(spot10))
	await _show("puzzle", PORTRAIT)
	await _show("puzzle_phone", Vector2i(390, 844)) # the owner's phone, where Retry covered the score
	await _show("puzzle_wide", LANDSCAPE)
	root.size = PORTRAIT
	var fading: Array = scene.find_children("*", "Control", true, false).filter(func(n): return n.get_script() == scene.LeagueLoading)
	await _wait_for(func(): return fading.all(func(n): return not is_instance_valid(n)), "the loading screen has faded", 300)
	# Play notes (owner, 2026-12-18: "All hamburger menus should use the same layout as
	# the Clubhouse one"; 2026-12-22: "Make the hamburger menu consistent throughout the
	# whole game. For example, About and Manage Data aren't here in puzzle challenge."):
	# the Clubhouse's entries and its very pages, with the run's own around them.
	await _focus_accept(scene.menu_button)
	var entries: Array = scene.menu_list.get_children().filter(func(c): return c is Button and c.visible).map(func(c): return c.text)
	_check(entries == ["Resume", "How to Play", "Sound & Effects", "Game Settings", "Clubhouse", "Puzzle Select", "Restart Puzzle"] and scene.resume.has_focus(),
		"Play notes: a puzzle's menu has the Clubhouse's entries (%s)" % str(entries))
	await _capture_both("puzzle_menu")
	await _focus_accept(scene.how_entry)
	_check(scene.club_how_list.is_visible_in_tree() and scene._menu_sheet.is_ancestor_of(scene.club_how_list) and not scene.menu_list.visible
		and scene.club_how_list.get_node("ClubPlayTutorial").has_focus(), "Play notes: How to Play opens the Clubhouse's own page in the run's menu")
	await _capture_both("puzzle_menu_how")
	await _focus_accept(scene.club_how_list.get_node("ClubTalkTheTalk"))
	_check(scene.club_glossary.is_open() and not scene.session_menu.visible and lab.input_paused, "Play notes: Talk the Talk opens over the paused puzzle")
	await _action("ui_cancel")
	await _wait_for(func(): return not scene.club_glossary.is_open(), "Talk the Talk closes", 120)
	_check(scene.session_menu.visible and scene.club_how_list.is_visible_in_tree() and scene.club_how_list.get_node("ClubTalkTheTalk").has_focus(),
		"Play notes: closing Talk the Talk returns to the run's How to Play")
	await _action("ui_cancel")
	_check(scene.menu_list.visible and not scene.club_how_list.is_visible_in_tree() and scene.how_entry.has_focus(), "Play notes: Escape on How to Play goes back to the entries")
	await _focus_accept(scene.settings_entry)
	var settings: Array = scene.settings_list.get_children().filter(func(c): return c is Button).map(func(c): return c.text)
	var club: Array = scene.club_settings_list.get_children().filter(func(c): return c is Button).map(func(c): return c.text)
	_check(settings == ["Throw Settings", "Larger Text", "Graphics", "Manage Data", "About", "Back"] and settings == club and not scene.menu_list.visible and scene.options.has_focus(),
		"Play notes: Game Settings holds the Clubhouse's very entries (%s)" % str(settings))
	await _capture_both("puzzle_menu_settings")
	await _focus_accept(scene.data_entry)
	_check(scene.club_data_list.is_visible_in_tree() and scene._menu_sheet.is_ancestor_of(scene.club_data_list) and not scene.settings_list.visible
		and scene.club_data_list.get_node("ExportPlayerData").has_focus(), "Play notes: Manage Data opens in the run's menu")
	await _capture_both("puzzle_menu_data")
	await _focus_accept(scene.club_data_list.get_node("PlayerDataBack"))
	_check(scene.settings_list.visible and not scene.club_data_list.is_visible_in_tree() and scene.data_entry.has_focus(), "Play notes: Manage Data's Back returns to Game Settings")
	await _focus_accept(scene.about_entry)
	_check(scene.club_about.is_visible_in_tree() and scene._menu_sheet.is_ancestor_of(scene.club_about), "Play notes: About opens in the run's menu")
	await _capture_both("puzzle_menu_about")
	# ABOUT-2 (owner, 2026-12-25): the Crash Record and the Performance Log from a run's About.
	var gfx: Node = root.get_node("Graphics")
	for entry in [["crash", scene.club_about.crash_entry], ["log", scene.club_about.log_entry]]:
		await _focus_accept(entry[1])
		_check(gfx.is_open() and gfx.page == gfx.pages[entry[0]] and not scene.session_menu.visible and lab.input_paused, "ABOUT-2: %s opens over the paused puzzle" % entry[1].text)
		await _action("ui_cancel")
		_check(not gfx.is_open() and scene.session_menu.visible and scene.club_about.is_visible_in_tree() and not scene.menu_list.visible and entry[1].has_focus() and lab.input_paused,
			"ABOUT-2: Escape on %s returns to the run's About" % entry[1].text)
	await _action("ui_cancel")
	_check(scene.settings_list.visible and not scene.club_about.is_visible_in_tree() and scene.about_entry.has_focus(), "Play notes: Escape on About returns to Game Settings")
	await _action("ui_cancel")
	_check(scene.session_menu.visible and scene.menu_list.visible and not scene.settings_list.visible and scene.settings_entry.has_focus(),
		"Play notes: Escape on Game Settings goes back to the menu's entries")
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close)
	await _focus_accept(scene.resume)
	_check(lab.settings.assist and lab.settings.reduced_motion, "assist and steady ring")
	_watch_roll("rolling") # runs beside the throw
	await _throw(0.10, 0.0, 0.7)
	if not await _wait_for(func(): return lab.state == "frame_done", "strike finishes", ROLL_FRAMES):
		quit(1)
		return
	_check(lab.puzzle.best == 600 and lab.next_rack.text == "Retry" and lab.next_puzzle.visible and lab.puzzle.hint_button.visible
		and not lab.puzzle.hint.visible and not scene.career.get("puzzles", {}).has("puzzle.lms.10"), "a Clean strike falls short and offers a hint (and no medal)")
	await _show("short_wide", LANDSCAPE)
	await _show("short", PORTRAIT)
	await _focus_accept(lab.puzzle.hint_button)
	_check(lab.puzzle.hint.visible, "hint revealed")
	await _show("hint_wide", LANDSCAPE)
	await _show("hint", PORTRAIT)
	# W20-22 (owner: "a quick access minimal 'Retry' button during gameplay"): one
	# press starts the same puzzle again, at once, with no question or loading screen.
	var before := lab.get_instance_id()
	await _focus_accept(scene.retry_button)
	await _wait_for(func(): return scene.lab != null and scene.lab.get_instance_id() != before and scene.lab.state == "aim", "Retry restarts the puzzle")
	lab = scene.lab
	lab.trial_log_path = ""
	_check(not scene.loading_shown() and not scene.confirm.is_open() and lab.content.puzzle.id == "puzzle.lms.10" and lab.match_number == 1
		and lab.roll_index == 1 and lab.division.match_score == 0 and lab.puzzle.best == 600 and scene.retry_button.visible,
		"W20-22: Retry starts Spot 10 again at once, today's best kept")
	root.size = Vector2i(390, 844) # the owner's phone, in the roll view's one-row bar
	_watch_roll("rolling_phone")
	await _throw(0.10, 0.0, 0.7)
	await _wait_for(func(): return lab.state == "frame_done", "strike finishes again", ROLL_FRAMES)
	root.size = PORTRAIT
	await _focus_accept(lab.next_rack)
	_check(lab.match_number == 2 and lab.division.match_score == 0 and lab.roll_index == 1, "fresh frame on retry")
	var first := await _throw(-0.60, 0.0, 0.7)
	_check(first.roll_result.fallen_positions == [2, 3, 4, 5, 6, 7, 8], "first roll leaves 1, 9 and 10")
	await _wait_for(func(): return lab.state == "aim" and lab.roll_index == 2, "second roll", ROLL_FRAMES)
	await _show("leave", PORTRAIT)
	var second := await _throw(0.11, 0.0, 0.7)
	_check(second.roll_result.fallen_positions == [1, 9], "only the Anchor stands")
	await _wait_for(func(): return lab.state == "frame_done", "puzzle finishes", ROLL_FRAMES)
	_check(lab.division.match_score == 1200 and lab.puzzle.best == 1200 and not lab.puzzle.hint_button.visible, "verified solution banks 1200")
	var medal: Dictionary = scene.career.get("puzzles", {}).get("puzzle.lms.10", {})
	_check(medal.get("medal") == "silver" and int(medal.get("best", 0)) == 1200 and scene.store.read("career").payload.get("puzzles", {}).has("puzzle.lms.10"),
		"W20-20: the solve's silver medal is kept in the saved Career (%s)" % str(medal))
	await _show("solved", PORTRAIT)
	_check(lab.panels.slip_total.text == "1200", "the slip excludes points from the previous try")
	await _show("solved_wide", LANDSCAPE)
	await _show("solved_phone", Vector2i(390, 844))
	# W20-22 play notes (owner: "There no menu option to go back to the puzzle
	# selection"): the menu's Puzzle Select reopens the puzzles, on Spot 10's page.
	root.size = PORTRAIT
	await _focus_accept(scene.puzzle_select)
	await _wait_for(func(): return scene.puzzle_menu != null and scene.puzzle_menu.is_visible_in_tree(), "Puzzle Select opens the puzzles")
	var menu = scene.puzzle_menu
	for i in 3: await process_frame
	_check(scene.screen == "menu" and scene.lab == null and menu.page == "lms" and menu.selected.get("puzzle", {}).get("id") == "puzzle.lms.10"
		and menu.tiles_box.find_child("Spot10", true, false).has_focus(), "W20-22: Puzzle Select leaves the puzzle for Last Man Standing, Spot 10 chosen")
	await _capture("puzzle_select")
	# Next (owner's play notes, 2026-12-21): Spot 10's next is Spot 1, started at once.
	await _focus_accept(menu.action_button)
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "aim" and scene.lab.content.puzzle.id == "puzzle.lms.10", "Spot 10 again", 600)
	lab = scene.lab
	lab.trial_log_path = ""
	await _throw(0.10, 0.0, 0.7)
	await _wait_for(func(): return lab.state == "frame_done", "a strike on Spot 10", ROLL_FRAMES)
	var a: Rect2 = lab.next_rack.get_global_rect()
	var b: Rect2 = lab.next_puzzle.get_global_rect()
	_check(lab.next_puzzle.visible and absf(a.position.y - b.position.y) < 1.0 and absf(a.size.x - b.size.x) < 1.0 and a.end.x < b.position.x,
		"Play notes: Retry and Next share a row, equal halves (%s, %s)" % [str(a), str(b)])
	var was := lab.get_instance_id()
	await _focus_accept(lab.next_puzzle)
	await _wait_for(func(): return scene.lab != null and scene.lab.get_instance_id() != was and scene.lab.state == "aim", "Next starts Spot 1")
	lab = scene.lab
	lab.trial_log_path = ""
	var sign: Array = ["HouseTitle", "DivisionTitle"].map(func(n): return lab.league_theme.environment.find_child(n, false, false).text)
	_check(sign == ["LAST MAN STANDING", "SPOT 1"], "Play notes: the lane's sign follows Next to Spot 1 (%s)" % str(sign))
	_check(lab.content.puzzle.id == "puzzle.lms.1" and not scene.loading_shown() and lab.match_number == 1 and lab.roll_index == 1,
		"Play notes: Next on Spot 10 starts Spot 1 at once, no loading screen (%s)" % lab.content.puzzle.id)
	await _focus_accept(scene.menu_button)
	await _focus_accept(scene.puzzle_select)
	await _wait_for(func(): return scene.puzzle_menu != null and scene.puzzle_menu.is_visible_in_tree(), "back to the puzzles")
	menu = scene.puzzle_menu
	for i in 3: await process_frame
	await _action("ui_cancel")
	await _action("ui_cancel")
	await _wait_for(func(): return scene.puzzle_menu == null, "Back twice closes the puzzles")
	await _puzzle()
	_check(lab.puzzle.best == 1200 and lab.division.match_score == 0, "today's best survives leaving and re-entering")
	await _leave()
	await _focus_accept(scene.club_menu_button)
	await _focus_accept(scene.club_menu_list.get_node("ClubHowToPlay"))
	await _focus_accept(scene.club_how_list.get_node("ClubPractice"))
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "aim", "Practice ready")
	lab = scene.lab
	_check(lab.puzzle == null and lab.run.loadout().pins.values().count("pin.wood") == 10
		and lab.run.charms.is_empty() and lab.division.frames_left() == 10, "ordinary Practice stays unchanged")
	sign = ["HouseTitle", "DivisionTitle"].map(func(n): return lab.league_theme.environment.find_child(n, false, false).text)
	_check(lab.league_theme.music.stream.resource_path == "res://assets/audio/music/house.ogg", "MUSIC-2: Practice keeps the House track")
	_check(sign == ["PRACTICE", "GAME 01"], "Play notes: Practice's sign names Practice, not the League (%s)" % str(sign))
	await _leave()
	_check(scene.on_puzzle_card() and not scene.continue_button.visible, "W19-13h: back on the board, the puzzle's card is still in the middle")
	scene.carousel.grab_focus()
	await _action("ui_right")
	await _wait_for(func(): return scene.on_tour_card() and not scene.carousel.sliding(), "Endless Tour")
	await _action("ui_right")
	await _wait_for(func(): return not scene.carousel.sliding() and scene.carousel.selected == 0, "the House League's card")
	_check(scene.enter.text == "New Run" and scene.kit.visible, "W19-13h: the House card brings back Kit and New Run")
	# W20-20 (owner, 2026-12-18: medals "travel with Export Player Data"): the puzzle's
	# medal is the one thing it adds to the Career; the House run's save is untouched.
	var after: Dictionary = scene.career.duplicate(true)
	after.puzzles = career.get("puzzles", {})
	_check(scene.content.id == "house" and after == career and scene.continue_button.visible
		and files[0] == FileAccess.get_sha256(scene.store.path("attempt")),
		"House save unchanged, and the Career only by the puzzle's medal")
	if failures.is_empty(): print("ROGUEWOOD_JPUZZLE_OK")
	quit(0 if failures.is_empty() else 1)

## A finger's tap at the middle of what is drawn.
func _tap(control: Control) -> void:
	var at := root.get_screen_transform() * control.get_global_rect().get_center()
	for pressed in [true, false]:
		var event := InputEventScreenTouch.new()
		event.index = 0
		event.position = at
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame
