extends "res://tests/slice_journey.gd"
## JTOP10 (W20-17): run codes, Try Seed and the two boards, against a private server that
## tools/test_scores.py starts and fills. Stage 1, with the server:
##   a House run is saved, then the Clubhouse's Top 10 tab shows ten runs; the leader's code
##   is chosen, copied and tried: a Neon run with its kit, seed, unlocks and open Leagues,
##   which restarts to the same hand and leaves no mark on the Career or the saved run;
##   the House run goes on and is lost through real throws; its end asks for initials by
##   itself, after League's End and the awards (TOP10-PROMPT; refused ones first); the next
##   run's is skipped on the way to a third, whose empty score asks for nothing; a circuit
##   is closed and its own end asks the same; an Endless Tour is lost and its end asks too,
##   from the Clubhouse button and from the menu's Restart (TOP10-TOUR).
## Stage 2, with no server (the GitHub preview; TOP10-LOCAL, W21-5): the tab holds this
##   device's own boards and says so, a run's end keeps its score there, and the menu's Try
##   Seed is as it was.
## Stage 3, with a server that does not answer: the same, and the tab says that the shared
##   board is out of reach.
## CASE-SCORE (owner, 2026-12-25: "Make sure they don't lose the opportunity to input their
## score when they install the trophy case. It should happen after the install."): a run that
## wins the trophy case is asked once the case is up. Stage 4, with the server: after the
## whole install; after one skipped; on leaving the Trophies page without installing; and a
## game closed partway through one, which stage 5 opens again on the same saves. Stages 2
## and 3 win a case too: without a server this device's board asks for it, and with one that
## does not answer the score is saved there to be posted later.
## Stage 6, with an empty server: what a run's token goes through (TOP10-TOKEN, W21-6),
## renewed, out of time, refused or missing.
## Stage 7, with a server that stops and comes back: the scores that wait for it
## (TOP10-LATER, W21-7).
const LANDSCAPE := Vector2i(800, 450)
const PHONE := Vector2i(390, 844)
const RunCode = preload("res://src/rules/run_code.gd")
const Circuit = preload("res://src/rules/around_world.gd")
const Tour = preload("res://src/rules/endless_run.gd")
const NOTHING_NEW := "This run is a shared seed: Your Career is unchanged."
var stage := 1

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--artifact-dir="): artifact_dir = arg.trim_prefix("--artifact-dir=")
		if arg.begins_with("--stage="): stage = int(arg.trim_prefix("--stage="))
	root.size = PORTRAIT
	scene = load("res://src/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(scene)
	if stage == 5: # as the game opens for a player: under its title
		scene._awaiting_title = true
		scene._open_title()
		await _stays_unasked(30, "the title screen")
		await _focus_accept(scene.title.start)
		await _wait_for(func(): return scene.screen == "menu", "the title gives way", ROLL_FRAMES)
	await process_frame
	if stage != 5: await _wait_for(func(): return scene.enter.has_focus() or scene.continue_button.has_focus(), "Clubhouse")
	if stage == 1:
		await _focus_accept(scene.enter)
		await _enter_lane()
		_check(lab.content.id == "house" and lab.equipment_seed == 1, "the player's own House run")
		await _focus_accept(scene.back)
		await _wait_for(func(): return scene.screen == "menu" and scene.continue_button.visible, "the run is saved")
		await _try_leader()
		if failures.is_empty(): await _post_result()
		if failures.is_empty(): await _post_circuit()
		if failures.is_empty(): await _post_tour()
	elif stage == 4:
		await _after_the_install()
	elif stage == 5:
		await _owed_at_the_start()
	elif stage == 6:
		await _tokens()
	elif stage == 7:
		await _sent_later()
	else:
		await _empty_device_board()
		if stage == 2 and failures.is_empty(): await _codes_only()
		if failures.is_empty(): await _keep_on_the_device()
		if failures.is_empty(): await _case_without_the_shared_board()
	if failures.is_empty(): print("ROGUEWOOD_JTOP10_STAGE%d_OK" % stage)
	quit(0 if failures.is_empty() else 1)

func _enter_lane() -> void:
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "aim", "the alley opens", ROLL_FRAMES)
	lab = scene.lab
	lab.trial_log_path = ""

## Every size the sheet must fit, with a capture of each.
func _snap(label: String, sheet: Control = scene.scores) -> void:
	for view in [[PORTRAIT, "portrait"], [PHONE, "phone"], [LANDSCAPE, "landscape"]]:
		root.size = view[0]
		for i in 8: await process_frame
		var screen: Rect2 = scene.get_viewport_rect()
		_check(screen.encloses(sheet.card.get_global_rect()), "%s: the sheet fits %s (%s in %s)" % [label, view[1], sheet.card.get_global_rect(), screen])
		for button in sheet.find_children("*", "Button", true, false) + sheet.wheels:
			if not button.is_visible_in_tree() or sheet.rows.is_ancestor_of(button): continue
			_check(sheet.card.get_global_rect().encloses(button.get_global_rect()), "%s: %s is inside the sheet, %s" % [label, button.name, view[1]])
			_check(button.size.y >= 44.0, "%s: %s is tall enough to tap, %s (%d)" % [label, button.name, view[1], button.size.y])
		if sheet.row_buttons().size() > 0:
			_check(sheet.scroll.size.y >= 3 * sheet.row_buttons()[0].size.y, "%s: at least three places show, %s (%d)" % [label, view[1], sheet.scroll.size.y])
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			_check(root.get_texture().get_image().save_png(artifact_dir.path_join("%s_%s.png" % [label, view[1]])) == OK, "save " + label)
	root.size = PORTRAIT
	for i in 8: await process_frame

## The ten in landscape: two columns of five, all showing.
func _two_columns(label: String, sheet: Control) -> void:
	root.size = LANDSCAPE
	for i in 8: await process_frame
	var places: Array = range(1, 11).map(func(place): return sheet.rows.get_children().filter(func(row): return row.get_meta("place") == place)[0].get_global_rect())
	for i in 5:
		_check(places[i].position.x == places[0].position.x and places[i + 5].position.x == places[5].position.x and places[i].position.y == places[i + 5].position.y, "%s: places %d and %d are level, in two columns" % [label, i + 1, i + 6])
		if i > 0: _check(places[i].position.y > places[i - 1].position.y, "%s: place %d is under place %d" % [label, i + 1, i])
	_check(places[5].position.x >= places[0].end.x, "%s: six to ten are the second column" % label)
	_check(places.all(func(row): return sheet._board_box.get_global_rect().encloses(row)), "%s: all ten show without scrolling" % label)
	root.size = PORTRAIT
	for i in 8: await process_frame
	_check(sheet.rows.columns == 1 and sheet.row_buttons().map(func(row): return row.get_meta("place")) == range(1, sheet.row_buttons().size() + 1), "%s: one column again in portrait" % label)

## Owner, 2026-12-23, the posted board in landscape: "Split the top 10 into two 5 row
## columns. Put your score details under that, vertically centered between the top 10 and
## buttons. Also horizontally center all three sections."
func _placed_in_landscape(label: String) -> void:
	var sheet: Control = scene.scores
	await _two_columns(label, sheet)
	root.size = LANDSCAPE
	for i in 8: await process_frame
	var board: Rect2 = sheet._board_box.get_global_rect()
	var details: Rect2 = sheet._post_box.get_global_rect().merge(sheet.note.get_global_rect())
	var button: Rect2 = sheet.close_button.get_global_rect()
	var above := details.position.y - board.end.y
	var below := button.position.y - details.end.y
	_check(above > 0.0 and absf(above - below) <= 1.0, "%s: the score sits midway between the board and the button (%s, %s)" % [label, above, below])
	for part in [board, details, button]:
		_check(absf(part.get_center().x - sheet.card.get_global_rect().get_center().x) <= 1.0, "%s: every section is centred" % label)
	root.size = PORTRAIT
	for i in 8: await process_frame

func _saves() -> Array:
	return ["attempt", "career"].map(func(kind): return FileAccess.get_sha256(scene.store.path(kind)))

## TOP10-TAB (owner, 2026-12-23): "the Top 10 as a tab on the clubhouse page ... Right of
## Board." It took the menu's entry with it.
func _open_tab() -> Control:
	var club: Control = scene.clubhouse
	var sheet: Control = club.scores_page
	_check(club.tab_buttons.keys().slice(0, 2) == ["board", "scores"] and club.tab_buttons.board.text == "Lanes" and club.tab_buttons.scores.text == "Top 10", "right of Lanes (%s, %s)" % [club.tab_buttons.board.text, club.tab_buttons.scores.text])
	_check(scene.club_menu_list.get_node_or_null("ClubScores") == null and not sheet.visible, "not in the menu, and it waits for its tab")
	await _tap(club.tab_buttons.scores)
	await _wait_for(func(): return sheet.is_visible_in_tree(), "the page opens")
	_check(not sheet.close_button.is_visible_in_tree() and not sheet.title.is_visible_in_tree() and not scene.scores.visible, "a page, not a sheet over one")
	return sheet

## Owner, 2026-12-23: "Remove the "places open" notes. Shift content beneath up. Remove
## "Furthest leg..." note." Nothing between the ten and what follows them.
func _no_note(sheet: Control) -> void:
	_check(not sheet.note.is_visible_in_tree() and sheet.note.text.is_empty(), "no note under the board (%s)" % sheet.note.text)
	var under: Rect2 = (sheet._ticket if sheet._ticket.visible else sheet.card).get_global_rect()
	var gap: float = (under.position.y if sheet._ticket.visible else under.end.y) - sheet._board_box.get_global_rect().end.y
	_check(gap >= 0.0 and gap <= 24.0, "and no room kept for one (%s)" % gap)

## The menu's Try Seed (owner, 2026-12-23): a prompt over the Clubhouse for a friend's code.
func _open_try_seed() -> Control:
	await _tap(scene.club_menu_button)
	var entry: Button = scene.club_menu_list.get_node("ClubTrySeed")
	_check(entry.text == "Try Seed", "the menu names it (%s)" % entry.text)
	await _tap(entry)
	var sheet: Control = scene.scores
	_check(sheet.visible and not scene.club_menu.visible and sheet.title.text == "Try Seed" and sheet.paste_button.has_focus(), "its own prompt, ready to paste")
	_check(sheet.try_button.is_visible_in_tree() and sheet.try_button.disabled and not sheet.copy_button.is_visible_in_tree() and not sheet.scroll.is_visible_in_tree() and not sheet.tabs["world"].is_visible_in_tree(), "Paste Code and Try Seed, and no board")
	return sheet

func _leave_tab(sheet: Control) -> void:
	await _tap(scene.clubhouse.tab_buttons.board)
	_check(not sheet.visible and scene.enter.is_visible_in_tree(), "Lanes is the League Board again")

func _try_leader() -> void:
	var before := _saves()
	_check("" not in before, "both the run and the Career are on disk")
	var career: Dictionary = scene.career.duplicate(true)
	var sheet := await _open_tab()
	if not await _wait_for(func(): return sheet.row_buttons().size() == 10, "ten runs from the server", ROLL_FRAMES): return
	_check(not sheet.post_button.is_visible_in_tree() and sheet.try_button.disabled and sheet.copy_button.disabled, "nothing to post, copy or try yet")
	_check(not sheet.paste_button.is_visible_in_tree(), "and nowhere to paste: that is the menu's Try Seed")
	var copy: Rect2 = sheet.copy_button.get_global_rect()
	var attempt: Rect2 = sheet.try_button.get_global_rect()
	_check(absf(copy.size.x - attempt.size.x) <= 1.0 and absf(copy.position.x - sheet._ticket.get_global_rect().position.x) <= 1.0 and absf(attempt.end.x - sheet._ticket.get_global_rect().end.x) <= 1.0, "the two buttons share the width (%s, %s)" % [copy, attempt])
	_no_note(sheet)
	var first: Button = sheet.row_buttons()[0]
	_check(first.accessibility_name == "Place 1. ABC. 199 Points. Neon League. Seed 123.", "the first row says who, what and where (%s)" % first.accessibility_name)
	await _snap("top10", sheet)
	await _two_columns("top10", sheet)
	await _tap(first)
	var code: String = RunCode.format_code({"league": "neon", "kit": "kit.afterglow", "seed": 123, "pool": "3000000", "opens": "b", "build": "abcdef1"})
	_check(sheet.code_text.text == code, "the leader's code (%s)" % sheet.code_text.text)
	_check(sheet.note.text == "Made on another version: Some cards may differ.", "says it is from another build (%s)" % sheet.note.text)
	await _snap("chosen", sheet)
	# In a browser the page's own listener copies and pastes (clip.gd): only while a tap would reach the buttons.
	_check(not sheet.clip._rect(sheet.copy_button).is_empty(), "Copy Code is there to tap")
	await _tap(scene.club_menu_button)
	_check(scene.club_menu.visible and sheet.clip._rect(sheet.copy_button).is_empty(), "but not under the menu")
	await _action("ui_cancel")
	_check(not scene.club_menu.visible and sheet.visible and not sheet.clip._rect(sheet.copy_button).is_empty(), "the menu closes, back to the page")
	var prompt := await _open_try_seed()
	_check(sheet.clip._rect(sheet.copy_button).is_empty() and not prompt.clip._rect(prompt.paste_button).is_empty(), "nor under Try Seed, whose Paste Code is there")
	await _action("ui_cancel")
	_check(not prompt.visible and scene.club_menu.visible and scene.club_menu_list.get_node("ClubTrySeed").has_focus(), "Try Seed goes back to the menu")
	await _action("ui_cancel")
	_check(sheet.code_text.text == code, "and the page keeps the chosen run")
	await _focus_accept(sheet.copy_button)
	_check(sheet.copy_button.text == "Copied", "Copy Code answers (%s)" % sheet.copy_button.text)
	if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD): _check(DisplayServer.clipboard_get() == code, "the code is on the clipboard")
	await _tap(sheet.try_button)
	await _enter_lane()
	_check(lab.content.id == "neon" and lab.content.kit.id == "kit.afterglow" and lab.equipment_seed == 123 and lab.shop.rng_seed == hash([123, "shop"]), "the code's League, kit, seed and shop")
	_check(lab.shop.unlocked == ["gate.neon_champion", "gate.neon_champion_cleared"] and lab.shop.open_leagues == ["house", "neon", "royal"], "the code's shop items (%s, %s)" % [lab.shop.unlocked, lab.shop.open_leagues])
	_check(int(lab.shared.seed) == 123 and lab.career != scene.career, "a run of its own")
	var hand: Array = lab.equipment.options()
	scene.open_menu()
	_check(scene.reset.text == "Restart Run", "the match menu is the same (%s)" % scene.reset.text)
	await _capture("seed_run_menu")
	await _focus_accept(scene.reset)
	await _enter_lane()
	_check(lab.equipment_seed == 123 and int(lab.shared.seed) == 123 and lab.equipment.options() == hand and lab.content.kit.id == "kit.afterglow", "Restart deals the same hand")
	await _lose()
	var sections: Dictionary = lab._result_view.sections
	_check(NOTHING_NEW in sections.notes and sections.rivals.is_empty() and not lab.awards_pending(), "the result promises nothing (%s)" % str(sections.notes))
	_check(lab.career.totals.is_empty() and lab.career.unlocked.is_empty(), "its frames count toward no goal, even on its own Career (%s)" % str(lab.career.totals))
	await _capture("seed_run_result")
	await _run_code_tile("RW2-NEON-AFTERGLOW-123-3000000-B-")
	await _focus_accept(lab.hud.menu_button)
	await _to_clubhouse_unasked("a seed run")
	_check(scene.continue_button.visible, "back at the saved run")
	_check(scene.content.id == "house" and scene.career == career and _saves() == before, "no change to the League, the Career or either file")

## The result's Run tile shows the run's code, and nothing to post or hunt for.
func _run_code_tile(code: String) -> void:
	_check(lab.hud.scores_button.accessibility_name.ends_with("Run Code"), "the tile is named for the code (%s)" % lab.hud.scores_button.accessibility_name)
	await _focus_accept(lab.hud.scores_button)
	var sheet: Control = scene.scores
	_check(sheet.visible and sheet.title.text == "Run Code" and sheet.code_text.text.begins_with(code), "the run's own code (%s)" % sheet.code_text.text)
	_check(not sheet.post_button.is_visible_in_tree() and not sheet.scroll.is_visible_in_tree() and not sheet.try_button.is_visible_in_tree() and not sheet.paste_button.is_visible_in_tree(), "only the code, to copy")
	await _action("ui_cancel")
	_check(not sheet.visible and lab.hud.result.visible and lab.hud.scores_button.has_focus(), "Back returns to the result")

## From a result to the Clubhouse, with no prompt on the way.
func _to_clubhouse_unasked(what: String) -> void:
	var asked := [false]
	var watch := func(): if scene.scores.visible: asked[0] = true
	process_frame.connect(watch)
	await _wait_for(func(): return scene.screen == "menu", "the Clubhouse after " + what, 600)
	process_frame.disconnect(watch)
	_check(not asked[0], "%s asks for no initials" % what)

## TOP10-LOCAL (owner, 2026-12-24): "the top 10 can be local when the server is unavailable."
func _empty_device_board() -> void:
	var sheet := await _open_tab()
	var words: String = sheet.KEPT_HERE if stage == 2 else sheet.OFFLINE
	_check(await _wait_for(func(): return sheet.note.text == words, "the tab says whose scores these are", ROLL_FRAMES), "said: %s" % sheet.note.text)
	_check(sheet.row_buttons().is_empty() and sheet.rows.get_child_count() == 10, "ten places, none taken")
	await _snap("device_empty_%d" % stage, sheet)
	await _leave_tab(sheet)

func _keep_on_the_device() -> void:
	var sheet: Control = scene.scores
	await _focus_accept(scene.enter)
	await _enter_lane()
	await _lose()
	var score: int = lab.total_score
	_check(score > 1, "a score worth keeping")
	await _focus_accept(lab.hud.menu_button)
	await _through_awards()
	if not await _wait_for(func(): return sheet.visible, "the prompt, with no shared board", ROLL_FRAMES): return
	_check(sheet.title.text == "You Made The Top 10!" and sheet.score_plate.text == str(score) and sheet.place_text.text == "Number 1 On This Device", "its place on this device (%s, %s)" % [sheet.score_plate.text, sheet.place_text.text])
	var why: String = sheet.POSTING_HERE if stage == 2 else sheet.UNKNOWN_HERE
	_check(sheet.post_button.text == "Save Score" and sheet.note.text == why and sheet.close_button.text == "Skip", "nothing is posted (%s, %s)" % [sheet.post_button.text, sheet.note.text])
	for ch in "ace": await _key(ch)
	_check(sheet.note.text == why, "new initials change no words (%s)" % sheet.note.text)
	await _snap("device_prompt_%d" % stage)
	await _tap(sheet.post_button)
	_check(sheet.note.text == "You placed number 1 on this device." and sheet.close_button.text == "Continue" and sheet.row_buttons().size() == 1, "kept at once (%s)" % sheet.note.text)
	await _snap("device_saved_%d" % stage)
	await _placed_in_landscape("device_saved_%d" % stage)
	await _focus_accept(sheet.close_button)
	await _to_clubhouse_unasked("a kept run")
	sheet = await _open_tab()
	var words: String = sheet.KEPT_HERE if stage == 2 else sheet.OFFLINE_HERE
	if not await _wait_for(func(): return sheet.row_buttons().size() == 1, "the kept run on the tab", ROLL_FRAMES): return
	_check(sheet.note.text == words and sheet.row_buttons()[0].accessibility_name.begins_with("Place 1. ACE. %d Points. House League." % score), "whose it is, and whose board (%s, %s)" % [sheet.note.text, sheet.row_buttons()[0].accessibility_name])
	await _tap(sheet.row_buttons()[0])
	_check(sheet.code_text.text.begins_with("RW2-HOUSE-HOUSE-") and not sheet.try_button.disabled and sheet.note.text == words, "its code can be copied and tried, and the line stays (%s, %s)" % [sheet.code_text.text, sheet.note.text])
	await _snap("device_tab_%d" % stage, sheet)
	for tab in ["endless", "world"]:
		await _focus_accept(sheet.tabs[tab])
		var said: String = sheet.KEPT_HERE if stage == 2 else sheet.OFFLINE
		_check(await _wait_for(func(): return sheet.note.text == said, "the %s board" % tab, ROLL_FRAMES) and sheet.row_buttons().is_empty(), "each board is its own")
	await _leave_tab(sheet)

## A run that wins the League title, and with it the trophy case, up to the Trophies page.
## As if its title were won: the frames thrown are a small, real score's.
func _win_the_case(token := "") -> int:
	scene.career.championships.clear()
	scene.career.get("club", {}).clear()
	await _focus_accept(scene.enter)
	await _enter_lane()
	lab.career.championships["league.house"] = {"wins": 1, "first_attempt": lab.career_attempt, "last_attempt": lab.career_attempt}
	await _lose()
	_check(lab.trophy_case_pending(), "this run won the trophy case")
	if not token.is_empty():
		scene.passes.play("league", {}, func(): return {"matches": []}, true)
		scene.passes._live.token = token
	var score: int = lab.total_score
	await _focus_accept(lab.hud.menu_button)
	await _through_awards()
	await _to_clubhouse_unasked("the way to the Trophies page")
	if not failures.is_empty(): return -1
	_check(scene.clubhouse.current_tab == "trophies" and scene.clubhouse.case_waiting(), "the case waits to be installed")
	await _stays_unasked(40, "the waiting case")
	return score

func _stays_unasked(frames: int, what: String) -> void:
	var asked := false
	for i in frames:
		await process_frame
		asked = asked or scene.scores.visible
	_check(not asked, "%s asks for no initials" % what)

func _start_the_install() -> void:
	await _tap(scene.clubhouse.trophy_crown.find_child("InstallCase", true, false))
	_check(scene.clubhouse.installing != null, "the install plays")

func _asked_once(score: int, what: String) -> bool:
	var sheet: Control = scene.scores
	if not await _wait_for(func(): return sheet.visible, "the prompt after " + what, ROLL_FRAMES): return false
	_check(scene.screen == "menu" and scene.clubhouse.installing == null, "asked in the Clubhouse, with nothing playing (%s)" % what)
	_check(sheet.title.text == "You Made The Top 10!" and sheet.score_plate.text == str(score) and sheet.post_button.is_visible_in_tree() and sheet.wheels[0].has_focus(), "the run's own score (%s: %s)" % [what, sheet.score_plate.text])
	return failures.is_empty()

## Skip is final: nothing more is asked, wherever the player goes, and the keys go on from
## the page.
func _skip_for_good(what: String) -> void:
	await _focus_accept(scene.scores.close_button)
	for i in 4: await process_frame
	var focus: Control = root.gui_get_focus_owner()
	_check(not scene.scores.visible and not scene.club_menu.visible and focus != null and scene.clubhouse.is_ancestor_of(focus), "back on the page (%s, %s)" % [what, focus])
	_check(not scene.store.exists("score"), "nothing is owed (%s)" % what)
	for tab in ["goals", "trophies", "board"]:
		await _tap(scene.clubhouse.tab_buttons[tab])
		await _stays_unasked(20, "the %s tab after %s" % [tab, what])

func _after_the_install() -> void:
	var club: Control = scene.clubhouse
	var score := await _win_the_case()
	if score < 0: return
	await _start_the_install()
	while club.installing != null and club.installing.now < club.installing.end_at - 0.1 and failures.is_empty():
		await process_frame
		if scene.scores.visible: _check(false, "the prompt waits for the end of the install")
	if not await _asked_once(score, "the whole install"): return
	_check(club.current_tab == "trophies" and not club.case_waiting(), "over the installed case")
	await _snap("prompt_after_install")
	await _skip_for_good("the whole install")
	score = await _win_the_case()
	if score < 0: return
	await _start_the_install()
	await _wait_for(func(): return club.installing.now >= 1.0, "partway")
	await _tap(club.installing)
	if not await _asked_once(score, "a skipped install"): return
	await _skip_for_good("a skipped install")
	# Left without installing: asked on the way out, and the case still waits.
	score = await _win_the_case()
	if score < 0: return
	await _tap(club.tab_buttons.goals)
	if not await _asked_once(score, "leaving the case for later"): return
	await _capture_menu("prompt_case_left")
	_check(club.current_tab == "goals" and club.case_waiting(), "the player is where they were going, and the case still waits")
	await _skip_for_good("leaving the case for later")
	# Into a run from the menu instead: asked back in the Clubhouse.
	score = await _win_the_case()
	if score < 0: return
	scene.start_practice()
	await _enter_lane()
	await _stays_unasked(20, "practice")
	scene.open_menu()
	await _focus_accept(scene.back)
	await _wait_for(func(): return scene.screen == "menu", "the Clubhouse after practice")
	if not await _asked_once(score, "practice"): return
	await _skip_for_good("practice")
	# The game is closed partway through the install (stage 5 opens it again).
	score = await _win_the_case()
	if score < 0: return
	await _start_the_install()
	await _wait_for(func(): return club.installing.now >= 1.0, "partway")
	_check(scene.store.exists("score") and not scene.scores.visible, "closed partway, the score is on disk")
	print("JTOP10 owed score=%d" % score)

## The game opened again: asked at once, the score posted, and never asked again.
func _owed_at_the_start() -> void:
	var sheet: Control = scene.scores
	_check(not scene.clubhouse.case_waiting(), "the case stayed installed")
	var owed: Dictionary = scene.store.read("score").get("payload", {})
	if not await _asked_once(int(owed.get("score", 0)), "the game opened again"): return
	await _capture_menu("prompt_at_the_start")
	var kept := [""]
	scene.passes.renewed.connect(func(): kept[0] = scene.store.read("score").payload["pass"].token)
	for ch in "own": await _key(ch)
	await _tap(sheet.post_button)
	if not await _wait_for(func(): return sheet.note.text.begins_with("You placed"), "the server places it", ROLL_FRAMES): return
	_check(not kept[0].is_empty() and kept[0] != owed["pass"].token, "with a new token, kept with the score until it was posted")
	_check(not scene.store.exists("score"), "posted, it is owed no more, though the board is still open")
	await _skip_for_good("the posted score")

func _case_without_the_shared_board() -> void:
	# Stage 3: as if the run had begun before the server stopped answering.
	if stage == 3: scene.store.write("boards", {"league": _ten_better()})
	var score := await _win_the_case("a token" if stage == 3 else "")
	if score < 0: return
	await _tap(scene.clubhouse.tab_buttons.goals)
	if stage == 3: # the shared board may still take it
		var sheet: Control = scene.scores
		if not await _wait_for(func(): return sheet.visible, "the prompt after the case", ROLL_FRAMES): return
		# This device has ten better, but what the shared board has is not known.
		_check(sheet.title.text == "Save Your Score" and sheet.score_plate.text == str(score) and not sheet.place_text.visible and sheet.post_button.text == "Save Score" and sheet.note.text == sheet.LATER, "to be posted later (%s, %s)" % [sheet.title.text, sheet.note.text])
		await _snap("later_no_place")
		await _tap(sheet.post_button)
		_check(sheet.note.text == sheet.SAVED_FOR_LATER and scene.unsent.count("league") == 1, "saved for the shared board too (%s)" % sheet.note.text)
		await _skip_for_good("the saved score")
		sheet = await _open_tab()
		_check(await _wait_for(func(): return sheet.note.text == sheet.OFFLINE_HERE + " One score is still to be posted.", "the tab says so", ROLL_FRAMES), "said: %s" % sheet.note.text)
		await _snap("waiting", sheet)
		return
	if not await _asked_once(score, "a case won with no server"): return
	_check(scene.scores.post_button.text == "Save Score", "for this device's board")
	await _skip_for_good("a case won with no server")

func _capture_menu(label: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(artifact_dir.path_join(label + ".png")) == OK, "save " + label)

## Two open frames: the opener is lost with a small score, or none.
func _lose(pins := true) -> void:
	if not lab.settings_panel.assist.button_pressed: await _toggle_assist()
	for frame in 2:
		await _throw(LEAVE if frame == 0 and pins else GUTTER)
		await _throw(GUTTER)
		await _scored()
		await _focus_accept(lab.next_rack)
	await _wait_for(func(): return lab.hud.result.visible, "League's End", ROLL_FRAMES)

func _post_result() -> void:
	var put_down: String = scene.passes._passes.league.token
	_check(not put_down.is_empty() and scene.passes.held().is_empty(), "the run put down keeps its last token, and nothing renews it")
	await _focus_accept(scene.continue_button)
	await _enter_lane()
	_check(lab.content.id == "house" and lab.equipment_seed == 1 and lab.shared.is_empty(), "the same House run")
	_check(await _another_token(put_down), "continued with a new token")
	await _lose()
	_check(lab.division.outcome == "lost" and lab.total_score > 1, "a real, small score")
	await _capture("result")
	for i in 30: await process_frame
	var sheet: Control = scene.scores
	_check(not sheet.visible and lab.hud.result.visible, "League's End comes first")
	await _run_code_tile("RW2-HOUSE-HOUSE-1-0-7-")
	# TOP10-PROMPT (owner, 2026-12-23): "just prompt them at the end of their run after the
	# League's end screen, and after the award screen if it triggers, to input their score."
	_check(not lab.awards_pending(), "this run has no awards to show")
	await _focus_accept(lab.hud.menu_button)
	if not await _wait_for(func(): return sheet.visible, "the prompt after League's End", ROLL_FRAMES): return
	_check(scene.screen == "session" and not scene.transition_playing(), "the prompt comes before the fade")
	_check(sheet.title.text == "You Made The Top 10!" and sheet.score_plate.text == str(lab.total_score) and sheet.place_text.text == "Number 7 On The Board", "says the score and its place (%s, %s, %s)" % [sheet.title.text, sheet.score_plate.text, sheet.place_text.text])
	_check(sheet.wheels[0].has_focus() and sheet.post_button.is_visible_in_tree() and sheet.close_button.text == "Skip", "initials, Post Score and Skip")
	_check(not sheet.scroll.is_visible_in_tree() and not sheet.code_text.is_visible_in_tree() and not sheet.copy_button.is_visible_in_tree(), "nothing else to look at")
	for ch in "xxx": await _key(ch)
	_check(sheet.initials() == "XXX", "typed initials turn the wheels (%s)" % sheet.initials())
	await _tap(sheet.post_button)
	if not await _wait_for(func(): return sheet.note.text == "Choose different initials.", "blocked initials", ROLL_FRAMES): return
	_check(not sheet.post_button.disabled and not sheet.scroll.is_visible_in_tree(), "the player can choose again")
	# A finger: a tap at the drum's foot turns it on by one; a drag turns it back.
	await _touch_at(sheet.wheels[0], Vector2(0.5, 0.9))
	_check(sheet.initials() == "YXX", "a tap below the letter brings the next (%s)" % sheet.initials())
	_check(sheet.note.text == sheet.POSTING.league, "new initials take the refusal away (%s)" % sheet.note.text)
	await _touch_at(sheet.wheels[0], Vector2(0.5, 0.1))
	_check(sheet.initials() == "XXX", "a tap above it brings the last (%s)" % sheet.initials())
	sheet.wheels[0].grab_focus()
	for ch in "ace": await _key(ch)
	await _snap("prompt")
	await _tap(sheet.post_button)
	if not await _wait_for(func(): return sheet.note.text.begins_with("You placed"), "the server places it", ROLL_FRAMES): return
	var mine: Array = sheet.row_buttons().filter(func(row): return row.accessibility_name.contains("ACE"))
	_check(mine.size() == 1 and mine[0].accessibility_name.contains(". %d Points." % lab.total_score), "one row holds the real result")
	_check(not sheet.post_button.is_visible_in_tree() and sheet.close_button.text == "Continue" and sheet.close_button.has_focus() and sheet.title.text == "Top 10", "the board, and one way on")
	_check(sheet.scroll.get_global_rect().encloses(mine[0].get_global_rect()), "the board shows the player's own row")
	_check(sheet.note.text == "You placed number %d." % (sheet.row_buttons().find(mine[0]) + 1), "posted once (%s)" % sheet.note.text)
	_check(scene.throw_settings.get("initials") == "ACE", "the initials are kept for next time")
	await _snap("posted")
	await _placed_in_landscape("posted")
	print("JTOP10 ACE score=%d code=%s note=%s" % [lab.total_score, sheet.code_text.text, sheet.note.text])
	await _focus_accept(sheet.close_button)
	_check(not sheet.visible, "Continue goes on")
	await _to_clubhouse_unasked("a posted run")
	await _skip_and_empty()

## The next run's prompt comes before Retry League's new run, and Skip posts nothing; with
## awards it follows them; a run without a pin asks for nothing.
func _skip_and_empty() -> void:
	var sheet: Control = scene.scores
	await _focus_accept(scene.enter)
	await _enter_lane()
	await _lose()
	var run := lab.get_instance_id()
	await _focus_accept(lab.hud.retry_button)
	if not await _wait_for(func(): return sheet.visible, "the prompt before the next run", ROLL_FRAMES): return
	_check(scene.lab.get_instance_id() == run and sheet.initials() == "ACE" and sheet.post_button.is_visible_in_tree() and not sheet.post_button.disabled, "a fresh prompt, the last initials kept")
	await _focus_accept(sheet.close_button)
	await _wait_for(func(): return scene.lab != null and scene.lab.get_instance_id() != run, "Skip goes on to the next run")
	await _enter_lane()
	# As if this run had beaten the Custodian for the first time: a plaque to present.
	lab.career.first_clears["rival.custodian"] = {"attempt": lab.attempt, "career_attempt": lab.career_attempt}
	await _lose()
	_check(lab.awards_pending(), "this run has an award to show")
	await _focus_accept(lab.hud.menu_button)
	await _wait_for(func(): return lab.award_ceremony.playing, "the awards")
	_check(not sheet.visible, "the awards come before the prompt")
	await _through_awards()
	if not await _wait_for(func(): return sheet.visible, "the prompt after the awards", ROLL_FRAMES): return
	_check(scene.screen == "session" and not scene.transition_playing(), "and before the fade")
	await _capture("prompt_after_awards")
	await _action("ui_cancel")
	await _to_clubhouse_unasked("a skipped prompt")
	await _focus_accept(scene.enter)
	await _enter_lane()
	await _lose(false)
	_check(lab.total_score == 0, "a run without a pin (%d)" % lab.total_score)
	await _focus_accept(lab.hud.menu_button)
	await _through_awards()
	await _to_clubhouse_unasked("an empty score")

## The circuit's last throw, for real, then its own board.
func _post_circuit() -> void:
	var almost := Circuit.new()
	almost.path = scene.store.directory.path_join(Circuit.FILE)
	for symbol in "123456789090807060504030201000": almost._record(Circuit.COUNTS.find(symbol))
	_check(almost.target == 22 and not almost.finished(), "one strike from the end")
	# Its pass, as if the earlier throws had been thrown with it.
	scene.passes.play("world", {}, func(): return {"trace": ""}, true)
	_check(await _another_token(""), "a circuit's first token")
	scene.passes.leave()
	almost.save()
	scene.throw_settings.assist = true
	scene.carousel.grab_focus()
	for i in 2:
		await _action("ui_left")
		await _wait_for(func(): return not scene.carousel.sliding(), "carousel")
	await _focus_accept(scene.enter)
	await _wait_for(func(): return scene.puzzle_menu != null, "Puzzle Challenge")
	await _tap(scene.puzzle_menu.tiles_box.get_node("Type_world"))
	await _focus_accept(scene.puzzle_menu.play_button)
	await _enter_lane()
	var panel = lab.assist_panel
	panel.position_slider.value = 0.10
	panel.aim_slider.value = 0.0
	panel.power_slider.value = 0.7
	await _focus_accept(panel.throw_button)
	if not await _wait_for(func(): return lab.state == "division_over", "the board closes", ROLL_FRAMES): return
	var done: Control = lab.get_node("EndlessBoard")
	await _capture("world_result")
	_check(done.find_child("WorldTop10", true, false) == null, "no button to find")
	await _focus_accept(done.find_child("WorldActions", true, false).get_child(1))
	var sheet: Control = scene.scores
	if not await _wait_for(func(): return sheet.visible, "the prompt after the closed board", ROLL_FRAMES): return
	_check(sheet.title.text == "You Made The Top 10!" and sheet.initials() == "ACE" and sheet.score_plate.text == "31" and sheet.place_text.text == "Number 1 On The Board" and not sheet.code_text.is_visible_in_tree(), "a circuit posts its throws, and has no run code (%s)" % sheet.place_text.text)
	await _capture("world_prompt")
	await _tap(sheet.post_button)
	if not await _wait_for(func(): return sheet.note.text == "You placed number 1.", "the perfect circuit leads", ROLL_FRAMES): return
	await _snap("world")
	await _placed_in_landscape("world")
	await _focus_accept(sheet.close_button)
	await _wait_for(func(): return scene.puzzle_menu != null and is_instance_valid(scene.puzzle_menu) and scene.puzzle_menu.is_inside_tree(), "Puzzle Challenge again")
	_check(not sheet.visible and scene.puzzle_menu.page == "world", "on to where Return leads, asked once")
	await _focus_accept(scene.puzzle_menu.back_button)
	await _wait_for(func(): return scene.puzzle_menu == null or not is_instance_valid(scene.puzzle_menu) or not scene.puzzle_menu.is_inside_tree() or scene.puzzle_menu.page != "world", "back out")
	if scene.puzzle_menu != null and is_instance_valid(scene.puzzle_menu): await _focus_accept(scene.puzzle_menu.back_button)
	sheet = await _open_tab()
	await _focus_accept(sheet.tabs["world"])
	_check(await _wait_for(func(): return sheet.row_buttons().size() == 4 and sheet.row_buttons()[0].accessibility_name == "Place 1. ACE. 31 Throws.", "the other tab shows the circuits", ROLL_FRAMES), "both boards from the Clubhouse")
	await _leave_tab(sheet)

## The button of the Tour's own sheet, in the Clubhouse or over the lane.
func _sheet_button(host: Node, words: String) -> void:
	for button in host.get_node("EndlessBoard").find_children("*", "Button", true, false):
		if button.text.begins_with(words):
			await _focus_accept(button)
			return
	_check(false, "the Tour's sheet has %s" % words)

## A High Stakes Tour whose Opener is banked as cleared, then lost at the Feature through
## real gutter balls: leg 1 with 3 Tour Points. `clear` false: lost at the Opener.
func _lose_tour(clear := true) -> void:
	await _sheet_button(scene, "High Stakes")
	await _enter_lane()
	_check(lab.tour.route == 1 and lab.tour.leg == 1, "a first leg on High Stakes")
	if clear:
		lab.division.record_frame(lab.division.target())
		lab._tour_clear(false)
	for frame in 2:
		await _throw(GUTTER)
		await _throw(GUTTER)
		await _scored()
		await _focus_accept(lab.next_rack)
	await _wait_for(func(): return lab.state == "division_over", "Tour's End", ROLL_FRAMES)

## TOP10-TOUR (owner, 2026-12-23): "Primarily by leg, and include tour points as well. Leg
## ranking tiebreakers settled by points."
func _post_tour() -> void:
	var sheet: Control = scene.scores
	scene.career.records["league.house"] = {"best_division": 8}
	scene.carousel.grab_focus()
	while not scene.on_tour_card():
		await _action("ui_right")
		await _wait_for(func(): return not scene.carousel.sliding(), "carousel")
	await _focus_accept(scene.enter)
	await _sheet_button(scene, "House")
	await _lose_tour()
	_check(int(lab.tour.half_points) == 6, "3 Tour Points (%s)" % lab.tour.half_points)
	for i in 30: await process_frame
	_check(not sheet.visible and lab.get_node("EndlessBoard").visible, "Tour's End comes first")
	await _capture("tour_end")
	await _sheet_button(lab, "Clubhouse")
	if not await _wait_for(func(): return sheet.visible, "the prompt after Tour's End", ROLL_FRAMES): return
	_check(scene.screen == "session" and not scene.transition_playing(), "the prompt comes before the fade")
	_check(sheet.title.text == "You Made The Top 10!" and sheet.score_plate.text == "Leg 1" and sheet.points_text.text == "3 Tour Points" and sheet.points_text.is_visible_in_tree(), "says the leg and the points (%s, %s)" % [sheet.score_plate.text, sheet.points_text.text])
	_check(sheet.place_text.text == "Number 4 On The Board", "behind every further leg, ahead of leg 1 with 2 points (%s)" % sheet.place_text.text)
	_check(sheet.initials() == "ACE" and sheet.close_button.text == "Skip" and not sheet.code_text.is_visible_in_tree() and sheet.note.text == sheet.POSTING.endless, "initials, Post Score and Skip")
	await _snap("tour_prompt")
	await _tap(sheet.post_button)
	if not await _wait_for(func(): return sheet.note.text == "You placed number 4.", "the server places the Tour", ROLL_FRAMES): return
	_check(sheet.title.text == "Endless Tour" and sheet.row_buttons().map(func(row): return row.accessibility_name) == [
		"Place 1. ZOE. Leg 21. 96 Tour Points. Afterglow Kit.", "Place 2. MID. Leg 3. 13.5 Tour Points. Afterglow Kit.", "Place 3. RSK. Leg 2. 5 Tour Points. Afterglow Kit.",
		"Place 4. ACE. Leg 1. 3 Tour Points. House Kit.", "Place 5. LOW. Leg 1. 2 Tour Points. House Kit."], "by leg, then by points (%s)" % str(sheet.row_buttons().map(func(row): return row.accessibility_name)))
	await _snap("tour_posted")
	await _placed_in_landscape("tour_posted")
	await _focus_accept(sheet.close_button)
	await _to_clubhouse_unasked("a posted Tour")
	# Lost at the Opener: no point, nothing to ask. Then the menu's Restart from a Tour's end
	# asks before the next Tour's routes.
	await _focus_accept(scene.enter)
	await _sheet_button(scene, "House")
	await _lose_tour(false)
	_check(int(lab.tour.half_points) == 0, "no Tour Points")
	await _sheet_button(lab, "Clubhouse")
	await _to_clubhouse_unasked("a Tour without a point")
	await _focus_accept(scene.enter)
	await _sheet_button(scene, "House")
	await _lose_tour()
	scene.ask_restart_run()
	await _focus_accept(scene.confirm.confirm_button)
	if not await _wait_for(func(): return sheet.visible, "the prompt before a new Tour", ROLL_FRAMES): return
	_check(scene.lab == lab and scene.get_node_or_null("EndlessBoard") == null, "the new Tour waits for the prompt")
	await _focus_accept(sheet.close_button)
	await _wait_for(func(): return scene.screen == "menu" and scene.get_node_or_null("EndlessBoard") != null, "Skip goes on to the new Tour's routes")
	_check(not sheet.visible, "asked once")
	await _sheet_button(scene, "Back")
	await _sheet_button(scene, "Clubhouse")
	sheet = await _open_tab()
	await _focus_accept(sheet.tabs["endless"])
	_check(await _wait_for(func(): return sheet.row_buttons().size() == 5, "the Tour's tab", ROLL_FRAMES), "the Tour's board from the Clubhouse")
	_check(not sheet.copy_button.is_visible_in_tree(), "a Tour has no code")
	_no_note(sheet)
	await _snap("tour_board", sheet)
	await _leave_tab(sheet)

## The run on the lane has a token, and not this one.
func _another_token(than: String) -> bool:
	return await _wait_for(func(): return scene.passes.held().get("token", than) != than, "a token", ROLL_FRAMES)

## A new House run, from the Clubhouse to its end.
func _another_run() -> void:
	await _focus_accept(scene.enter)
	await _enter_lane()
	_check(await _another_token(""), "a run begins with a token")

func _to_the_prompt() -> bool:
	await _focus_accept(lab.hud.menu_button)
	await _through_awards()
	return await _wait_for(func(): return scene.scores.visible, "the prompt", ROLL_FRAMES)

## TOP10-TOKEN (owner, 2026-12-24): each token is short-lived and good for one renewal, and a
## score needs its run's own.
func _tokens() -> void:
	var sheet: Control = scene.scores
	var passes: Node = scene.passes
	await _another_run()
	# As if the server had not answered as it began.
	passes._live.token = ""
	passes._asked = Time.get_ticks_msec() - passes.RETRY
	_check(await _another_token(""), "asked again until the first match is over")
	var first: String = passes.held().token
	passes._asked = Time.get_ticks_msec() - passes.RENEW
	_check(await _another_token(first), "a minute on, the token is renewed as the run is played")
	_check(scene.store.read("passes").payload.league.token == passes.held().token, "and kept on the device")
	await _lose()
	if not await _to_the_prompt(): return
	# As if the last renewal's answer had been lost, and the game thought its token good.
	passes.held().token = first
	passes._taken = {first: Time.get_ticks_msec()}
	for ch in "tok": await _key(ch)
	await _tap(sheet.post_button)
	if not await _wait_for(func(): return sheet.note.text.begins_with("You placed"), "a token out of time is renewed and the score posted", ROLL_FRAMES): return
	_check(sheet.row_buttons().filter(func(row): return row.accessibility_name.contains("TOK")).size() == 1, "once")
	await _focus_accept(sheet.close_button)
	await _to_clubhouse_unasked("a posted run")
	# A token the server never signed: the score is not lost, but it is the device's.
	await _another_run()
	await _lose()
	if not await _to_the_prompt(): return
	_check(sheet.place_text.text.ends_with("On The Board"), "asked for the shared board (%s)" % sheet.place_text.text)
	passes.held().token = "made.up.token"
	for ch in "fkd": await _key(ch)
	await _tap(sheet.post_button)
	if not await _wait_for(func(): return sheet.note.text == sheet.UNKNOWN_HERE, "refused", ROLL_FRAMES): return
	_check(sheet.title.text == "You Made The Top 10!" and sheet.place_text.text == "Number 1 On This Device" and sheet.post_button.text == "Save Score" and not sheet.post_button.disabled and sheet.initials() == "FKD", "offered this device's board instead (%s, %s)" % [sheet.place_text.text, sheet.post_button.text])
	await _snap("refused")
	await _tap(sheet.post_button)
	_check(sheet.note.text == "You placed number 1 on this device." and scene.scores.device.read("league").rows.size() == 1, "and kept there (%s)" % sheet.note.text)
	await _focus_accept(sheet.close_button)
	await _to_clubhouse_unasked("a refused run")
	# A score that is not the run the server was told of.
	await _another_run()
	await _lose()
	first = passes.held().token
	passes._check_in()
	_check(await _another_token(first), "the server knows how the run ended")
	if not await _to_the_prompt(): return
	for part in [sheet._entry.matches[0], sheet._entry]: part[0 if part is Array else "score"] += 1
	await _tap(sheet.post_button)
	if not await _wait_for(func(): return sheet.note.text == sheet.UNKNOWN_HERE, "refused too", ROLL_FRAMES): return
	_check(passes.held().is_empty() and not sheet.post_button.disabled, "for good")
	# And with a device's board that would not keep it either, there is one way on.
	var kept: Dictionary = scene.store.read("boards").payload
	scene.store.write("boards", {"league": _ten_better()})
	sheet._refused()
	_check(sheet.title.text == "Not Posted" and not sheet.post_button.visible and not sheet._drums.visible and sheet.close_button.text == "Continue" and sheet.note.text == "The shared board could not confirm this run.", "said plainly (%s, %s)" % [sheet.title.text, sheet.note.text])
	await _snap("refused_for_good")
	scene.store.write("boards", kept)
	await _focus_accept(sheet.close_button)
	await _to_clubhouse_unasked("a changed score")
	# A run the server never heard of, such as one begun while it was down.
	await _another_run()
	passes.held().token = ""
	await _lose()
	passes._asked = Time.get_ticks_msec() - passes.RETRY
	for i in 60: await process_frame
	while passes._busy: await process_frame
	_check(passes.held().is_empty() and passes._live.is_empty(), "too late to begin: its first match is over")
	if not await _to_the_prompt(): return
	_check(sheet.place_text.text.ends_with("On This Device") and sheet.note.text == sheet.UNKNOWN_HERE and sheet.post_button.text == "Save Score", "asked for this device's board (%s)" % sheet.place_text.text)
	await _focus_accept(sheet.close_button)
	await _to_clubhouse_unasked("a run without a token")

func _ten_better() -> Array:
	return range(10).map(func(i): return RunCode.start("house", "kit.house", 50 + i, [], []).merged({"initials": "TOP", "score": 5000, "matches": 1}))

## The server, stopped or started by tools/test_scores.py.
func _server(state: String) -> void:
	var folder := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--server-dir="): folder = arg.trim_prefix("--server-dir=")
	FileAccess.open(folder.path_join("asked"), FileAccess.WRITE).store_string(state)
	var until := Time.get_ticks_msec() + 20000
	while FileAccess.get_file_as_string(folder.path_join("now")) != state and Time.get_ticks_msec() < until: await process_frame
	_check(Time.get_ticks_msec() < until, "the server is " + state)

## TOP10-LATER (owner, 2026-12-24): a score made while the server is down is kept on the
## device and sent when it is back.
func _sent_later() -> void:
	var sheet: Control = scene.scores
	await _another_run()
	await _server("down")
	await _lose()
	var score: int = lab.total_score
	if not await _to_the_prompt(): return
	_check(sheet.place_text.text == "Number 1 On This Device" and sheet.post_button.text == "Save Score" and sheet.note.text == sheet.LATER, "saved now, posted later (%s, %s)" % [sheet.place_text.text, sheet.note.text])
	await _snap("later_prompt")
	for ch in "bak": await _key(ch)
	await _tap(sheet.post_button)
	_check(sheet.note.text == sheet.SAVED_FOR_LATER and sheet.row_buttons().size() == 1 and sheet.close_button.text == "Continue", "saved (%s)" % sheet.note.text)
	await _snap("later_saved")
	await _placed_in_landscape("later_saved")
	await _focus_accept(sheet.close_button)
	await _to_clubhouse_unasked("a saved run")
	await _stays_unasked(20, "the Clubhouse with the server down")
	_check(scene.unsent.count("league") == 1 and not scene.notice.visible, "it waits, and nothing is said while it does")
	# Back: the next page sends it, and says so.
	var timer: Timer = scene.unsent.find_children("*", "Timer", false, false)[0]
	timer.stop()
	var kept := ["", ""]
	kept[0] = scene.store.read("unsent").payload.scores[0].entry["pass"].token
	scene.passes._taken = {}
	scene.passes.renewed.connect(func(): kept[1] = scene.store.read("unsent").payload.scores[0].entry["pass"].token, CONNECT_ONE_SHOT)
	await _server("up")
	await _tap(scene.clubhouse.tab_buttons.goals)
	var words := "Your score of %d is now number 1 on the shared Top 10." % score
	if not await _wait_for(func(): return scene.notice.text == words, "sent, and the player is told", ROLL_FRAMES): return
	_check(kept[0] != kept[1] and not kept[1].is_empty(), "with a new token, kept with the score until it was posted")
	_check(scene.unsent.count("league") == 0 and not scene.store.exists("unsent"), "nothing waits")
	await _tap(scene.clubhouse.tab_buttons.board)
	_check(scene.notice.is_visible_in_tree(), "on the Lanes page")
	await _capture_menu("later_told")
	# The server stops with the prompt already open. Another seed, or it would be the same run.
	scene.random_runs = true
	await _another_run()
	await _lose()
	if not await _to_the_prompt(): return
	_check(sheet.post_button.text == "Post Score", "asked for the shared board")
	await _server("down")
	for ch in "two": await _key(ch)
	await _tap(sheet.post_button)
	if not await _wait_for(func(): return sheet.note.text == sheet.SAVED_FOR_LATER, "saved instead", ROLL_FRAMES): return
	_check(scene.unsent.count("league") == 1 and sheet.close_button.text == "Continue", "and it waits")
	await _focus_accept(sheet.close_button)
	await _to_clubhouse_unasked("the second saved run")
	# It arrives, its answer is lost, and it is sent again: one row (tools/test_scores.py).
	await _server("up")
	var waiting: Dictionary = scene.unsent._waiting[0]
	_check(await scene.passes.ready_to_post(waiting.entry) == "ok" and (await sheet.scores._send("league", sheet.Scores.body(waiting.entry, "TWO"))).state == "ok", "it arrived")
	timer.start() # with no page opened, within the minute
	if not await _wait_for(func(): return scene.unsent.count("league") == 0, "sent again", 3700): return
	_check(scene.notice.text.contains("on the shared Top 10."), "the player is told once (%s)" % scene.notice.text)
	# And one the server will not have, on the Top 10's own page.
	scene.unsent.add("league", waiting.entry.merged({"score": 7, "pass": {"board": "league", "start": {}, "token": "made.up.token"}}, true), "BAD")
	var page: Control = await _open_tab()
	if not await _wait_for(func(): return page.note.text == "Your score of 7 was not posted. The shared board could not confirm it.", "the refused one is dropped, with a word", ROLL_FRAMES): return
	if not await _wait_for(func(): return page.row_buttons().size() == 2, "both runs on the shared board", ROLL_FRAMES): return
	_check(page.note.text.begins_with("Your score of 7"), "the word stays with the board (%s)" % page.note.text)
	await _snap("later_refused", page)

func _codes_only() -> void:
	var sheet := await _open_try_seed()
	for text in [["hello, this is not a code", "That is not a run code."], ["RW1-NEON-NEON-123-0000000000-NATIVE", "That code is from an older version of the game."], ["", "Copy a run code first, then paste it here."]]:
		sheet.clip.pasted.emit(text[0])
		_check(sheet.note.text == text[1] and sheet.try_button.disabled and sheet.code_text.text.is_empty(), "%s: %s" % text)
	await _snap("codes_empty")
	sheet.clip.pasted.emit("  rw2-foundry-forge-57063-0-3f-native ")
	_check(sheet.code_text.text == "RW2-FOUNDRY-FORGE-57063-0-3F-NATIVE" and not sheet.try_button.disabled and sheet.try_button.has_focus() and sheet.note.text.is_empty(), "a pasted code is read (%s, %s)" % [sheet.code_text.text, sheet.note.text])
	await _snap("codes")
	await _focus_accept(sheet.try_button)
	await _enter_lane()
	_check(lab.content.id == "foundry" and lab.content.kit.id == "kit.forge" and lab.equipment_seed == 57063 and lab.shop.open_leagues == RunCode.LEAGUES.slice(0, 6), "a League and kit this Career has not opened; the shop sells the six Leagues the code names, not Nature's (E22-L07)")
	scene.open_menu()
	await _focus_accept(scene.back)
	await _wait_for(func(): return scene.screen == "menu", "the Clubhouse")

func _key(ch: String) -> void:
	for pressed in [true, false]:
		var key := InputEventKey.new()
		key.keycode = ch.to_upper().unicode_at(0)
		key.unicode = ch.unicode_at(0)
		key.pressed = pressed
		Input.parse_input_event(key)
		await process_frame

func _touch_at(control: Control, where: Vector2) -> void:
	var rect := control.get_global_rect()
	for pressed in [true, false]:
		var event := InputEventScreenTouch.new()
		event.index = 0
		event.position = root.get_screen_transform() * (rect.position + rect.size * where)
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame
	await process_frame
