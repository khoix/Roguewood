extends "res://tests/neon_league_journey.gd"
## J22L03 (E22-L03): the full eight-Division Salvage League, chosen on the League Board
## and played end to end in the real game with real input (assist strikes).
## Fixture setup (logged, as J22L01 and J22L02 do): after the first opener the champion
## build is seated through the inventory API so assist strikes can reach the
## provisional targets; everything else is real play.
##   menu:      the production board lists House, Neon, Salvage; Salvage is open from
##              the start; choosing it offers the Salvage Kit (KIT-2: a Chain Pin at 5,
##              Patched Pins at 7 and 10, two Hammer, two Hook and two Spare Ball cards,
##              $6) and the Scrapyard Kit, locked, naming the Salvage title;
##   Divisions: the HUD "Dn/8"; every match on its lane (openers on House Oil, features
##              and bosses on Grit or Warped Boards as salvage.json lists, with their
##              finishes); each rival's introduction and rule in force (Frugal House,
##              Dull Pins, Rust; the champion plays Rust with Dull Pins); each
##              Division's painted room (Codex's E22-L03-ART) and the Championship;
##              every bank equals an independent resolution;
##   save:      left and resumed in Division 5's opener shop with the board on House;
##   title:     the title and four first clears; the Salvage trophy; a new attempt has
##              the five rival and title rewards in its pool.
##   theme:     the music, the flank backdrop, no legacy mural in front of the room,
##              and the House frames (Salvage has no frame kit).
## Run with --fixed-fps 60.
const SALVAGE_GATES := ["gate.miser_moll_cleared", "gate.grimewell_cleared", "gate.scrapjack_cleared", "gate.salvage_champion_cleared", "gate.salvage_champion"]
const SALVAGE_REWARDS := ["pin_mod.strongbox", "pin.polished", "ball.rebuilt", "charm.carbon_copy", "ball_mod.title_weld"]
const SALVAGE_RULES := {"rival.miser_moll": ["boss_rule.frugal_house"], "rival.grimewell": ["boss_rule.dull_pins"], "rival.scrapjack": ["boss_rule.rust"],
	"rival.scrapjack_champion": ["boss_rule.rust", "boss_rule.dull_pins"]}
const WARPED_STRIKE := [-0.12, 0.0, 0.7] # the line J03C20 found against the drift

func _run() -> void:
	tag = "J22L03"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--artifact-dir="): artifact_dir = arg.trim_prefix("--artifact-dir=")
	root.size = PORTRAIT
	manifest = JSON.parse_string(FileAccess.get_file_as_string("res://assets/leagues/salvage/manifest.json"))
	scene = load("res://src/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await _wait_for(func(): return scene.enter.has_focus(), "menu focus")
	_check(scene.content.id == "house" and scene.league.item_count == 6 and scene.league.get_item_text(2) == "Salvage League" and not scene.league.is_item_disabled(2)
		and scene.league.get_item_text(3) == "Royal League" and scene.league.is_item_disabled(3)
		and scene.league.get_item_text(4) == "Spectral League" and scene.league.is_item_disabled(4)
		and scene.league.get_item_text(5) == "Foundry League" and scene.league.is_item_disabled(5),
		"the board lists the Salvage League third, open from the start (Royal, Spectral and Foundry after it, each waiting for titles: E22-L04, E22-L05, E22-L06)")
	# UI-75: from the House, the last card peeks out on the left (the row wraps round).
	# Owner, 2026-12-06: after the live Leagues come the ones still to come, as
	# "Coming Soon" cards: Nature (owner, 2026-12-17; Foundry went live in E22-L06), waiting
	# on the House's left. A tap on it
	# brings it to the middle, but it cannot be entered, and the Clubhouse keeps the
	# House's colours.
	var carousel: Control = scene.carousel
	await _show_carousel()
	var last: int = carousel.entries.size() - 1
	_check(carousel.selected == 0 and carousel.entries.size() == 9 and carousel.offset(last) < -0.9
		and carousel.entries.slice(3).map(func(e): return e.name) == ["Royal League", "Spectral League", "Foundry League", "Nature League", "Puzzle Challenge", "Endless Tour"]
		and carousel.entries.slice(3, 6).all(func(e): return e.locked and not e.get("pending", false)) and carousel.entries[6].get("pending", false)
		and carousel.entries[last-1].look == "puzzle" and carousel.entries[last].look == "endless",
		"UI-75: after House, Neon and Salvage come Royal, Spectral and Foundry (live, locked: E22-L04, E22-L05, E22-L06), Nature as a Coming Soon card, then Puzzle Challenge and Endless Tour, waiting on the House's left")
	var side: Rect2 = carousel.card_rect(last)
	var middle: Rect2 = carousel.card_rect(0)
	var at := carousel.get_global_rect().position + Vector2((maxf(side.position.x, carousel.ARROW.x + 4.0) + middle.position.x) * 0.5, side.position.y + side.size.y * 0.25)
	await _touch(at, true)
	await _touch(at, false)
	await _wait_for(func(): return scene.on_tour_card() and not carousel.sliding(), "the Tour card in the middle")
	var tour_left: Vector2 = carousel.prev_button.get_global_rect().get_center()
	await _touch(tour_left, true)
	await _touch(tour_left, false)
	await _wait_for(func(): return scene.on_puzzle_card() and not carousel.sliding(), "Puzzle Challenge")
	await _wait_for(func(): return scene.clubhouse.room_color.is_equal_approx(carousel.LOOKS.puzzle.room), "the Clubhouse in the puzzle's crimson")
	_check(scene.on_puzzle_card() and not scene.enter.disabled and scene.enter.text == "Play Puzzle" and not scene.kit.visible and scene.clubhouse.grade.visible
		and scene.league.selected == 0, "W19-13h: the puzzle's card offers Play Puzzle, no Kit, in its own colours")
	await _board_capture("jui85_puzzle_card")
	var arrow_at: Vector2 = carousel.prev_button.get_global_rect().get_center()
	await _touch(arrow_at, true)
	await _touch(arrow_at, false)
	await _wait_for(func(): return carousel.selected == last - 2 and not carousel.sliding(), "the Nature card in the middle")
	await _wait_for(func(): return not scene.clubhouse.grade.visible, "the House's colours again, after the puzzle's")
	for i in 30: await process_frame
	_check(scene.enter.disabled and scene.kit.disabled and scene.details.text == "The Nature League is coming soon."
		and scene.league.selected == 0 and scene.content.id == "house" and not scene.clubhouse.grade.visible,
		"a Coming Soon card cannot be entered; the board keeps the House League and the House's colours (%s)" % scene.details.text)
	await _board_capture("jui85_coming_soon")
	# Four taps on the left arrow turn back through Foundry, Spectral and Royal to
	# Salvage, and the Clubhouse eases into Salvage's colours.
	for i in 4:
		var arrow: Rect2 = carousel.prev_button.get_global_rect()
		await _touch(arrow.get_center(), true)
		await _touch(arrow.get_center(), false)
		await _wait_for(func(): return not carousel.sliding(), "the cards turned")
	await _wait_for(func(): return scene.league.selected == 2 and scene.content.id == "salvage" and not carousel.sliding(), "the Salvage League chosen")
	await _wait_for(func(): return scene.clubhouse.room_color.is_equal_approx(carousel.LOOKS.salvage.room), "the Clubhouse in Salvage's colours")
	_check(scene.clubhouse.grade.visible and not scene.enter.disabled and not scene.kit.disabled and scene.details.text == "The lanes are waiting.",
		"owner, 2026-12-06: on the Salvage card the Clubhouse takes Salvage's colours, and the run can start")
	await _board_capture("jui85_salvage_colours")
	_check(scene.content.divisions.size() == 8 and scene.kit.item_count == 2 and scene.kit.get_item_text(0) == "Salvage Kit" and not scene.kit.is_item_disabled(0)
		and scene.kit.get_item_text(1) == "Scrapyard Kit · Win the Salvage League title" and scene.kit.is_item_disabled(1),
		"choosing it offers the eight-Division League, the Salvage Kit, and the Scrapyard Kit behind the Salvage title (%s)" % scene.kit.get_item_text(1))
	await _focus_accept(scene.enter)
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "aim", "throw lab ready")
	lab = scene.lab
	lab.trial_log_path = ""
	var deck: Array = lab.run.cards.values().map(func(c): return c.item_id)
	deck.sort()
	var rack: Array = range(1, 11).map(func(p): return lab.run.rack[p].item_id)
	_check(scene.session.league_id == "league.salvage" and scene.session.kit_id == "kit.salvage" and lab.run.money == 6
		and deck == ["ball.hammer", "ball.hammer", "ball.hook", "ball.hook", "ball.spare_ball", "ball.spare_ball"] and rack[4] == "pin.chain" and rack[6] == "pin.patched" and rack[9] == "pin.patched",
		"the attempt starts with the Salvage Kit: %s, %s and $%d" % [str(deck), str(rack), lab.run.money])
	_check(SALVAGE_REWARDS.all(func(id): return not _in_pool(id)), "the five rival and title rewards are not in a first attempt's pool")
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	_check(lab.league_theme != null and lab.league_theme.music != null and lab.league_theme.music.playing
		and lab.league_theme.music.stream.resource_path == "res://assets/audio/music/salvage.ogg", "the Salvage League's music loop is playing")
	_check(lab.backdrop.get_meta("backdrop_id", "") == manifest.flank.normal and lab.backdrop.reduced and lab.backdrop.get_index() == 0
		and lab.backdrop.mouse_filter == Control.MOUSE_FILTER_IGNORE, "the Salvage flank backdrop is behind the lane, still under reduced motion")
	_check(UiTheme.kit_id() == "house" and _frame(lab.hud.bar).begins_with("res://assets/ui/house/"), "Salvage wears the House frames")
	_check(not lab.lane.get_node("Lane").get_children().any(func(c): return c is MeshInstance3D and c.mesh == lab._dressing._mural_mesh),
		"no legacy mural stands in front of the painted room")
	for division in range(1, 9):
		await _division(division)
	await _salvage_title()
	await _salvage_next_attempt()
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if lab.league_theme != null and lab.league_theme.music != null:
		lab.league_theme.music.stop()
	for i in 5: await process_frame
	if failures.is_empty(): print("ROGUEWOOD_J22L03_OK")
	quit(0 if failures.is_empty() else 1)

## On Warped Boards the assist strike aims a little left, against the drift.
func _throw(shot: Array, spin: float = 0.0, set_spin: bool = true) -> Dictionary:
	if shot == STRIKE and lab != null and lab.lane != null and lab.lane.lane_condition == "lane_condition.warped_boards":
		shot = WARPED_STRIKE
	return await super._throw(shot, spin, set_spin)

func _check_stage(division: int, m: Dictionary) -> void:
	var lane: String = m.get("lane_condition", "lane.house")
	_check(lab.division.division_number() == division and lab.hud.info.text.contains("D%d/8" % division) and lab.lane.lane_condition == lane,
		"Division %d %s: HUD and lane %s (%s)" % [division, m.kind, lane, lab.lane.lane_condition])
	var expected := _stage_id(division, m.kind == "boss" and division == 8)
	_check(not expected.is_empty() and _environment() == expected, "Division %d %s: room %s (%s)" % [division, m.kind, expected, _environment()])
	if m.has("lane_condition"):
		_check(_lane_visual() == "lane_visual." + lane, "Division %d %s: the %s finish (%s)" % [division, m.kind, lane, _lane_visual()])
	if m.kind == "opener":
		_check(lane == "lane.house", "Division %d's opener keeps House Oil" % division)
	if m.kind == "feature" and division in [2, 3]: # the Grit and Warped Boards finishes
		await _capture("j22s_d%d_%s" % [division, lane.trim_prefix("lane_condition.")])
	if m.kind == "boss":
		var rules: Array = lab.active_rules()
		_check(lab.division.rival().id == m.rival and SALVAGE_RULES[m.rival].all(func(r): return r in rules),
			"Division %d boss: %s under %s (%s)" % [division, m.rival, str(SALVAGE_RULES[m.rival]), str(rules)])
	await process_frame

func _resumed_ok() -> bool:
	return scene.content.id == "salvage" and scene.league.selected == 2 and scene.session.league_id == "league.salvage" and lab.league_theme != null

func _salvage_title() -> void:
	_check(lab.division.outcome == "won" and lab.next_rack.text == "Division Result", "the Salvage champion is beaten: the League is won")
	await _capture("j22s_champion")
	await _focus_accept(lab.next_rack)
	await _wait_for(func(): return lab.hud.result.visible, "victory screen")
	var career: Dictionary = scene.career
	_check(lab.hud.result_view.find_child("ResultHeadline", true, false).text == "Salvage League cleared!", "the end screen names the Salvage League")
	_check(SALVAGE_RULES.keys().all(func(r): return career.first_clears.has(r)), "Miser Moll, Grimewell, Scrapjack and the champion are first clears")
	_check(SALVAGE_GATES.all(func(g): return g in career.unlocked) and int(career.championships.get("league.salvage", {}).get("wins", 0)) == 1
		and not career.championships.has("league.house") and not career.championships.has("league.neon"), "the four rival gates and the Salvage title are in the Career; no other title")
	await _capture("j22s_title")

func _salvage_next_attempt() -> void:
	await _focus_accept(lab.hud.menu_button)
	await _through_awards()
	await _wait_for(func(): return scene.screen == "menu", "back to the menu", 400)
	await _to_lanes()
	_check(scene.content.id == "salvage" and scene.enter.text == "Start Run" and scene.carousel.selected == 2, "the board stays on the Salvage League")
	var trophy: Array = ClubModel.trophies(scene.career, scene.career_graph).filter(func(t): return t.id == "league.salvage")
	_check(trophy.size() == 1 and trophy[0].earned, "the Salvage League trophy is on the shelf")
	await _focus_accept(scene.enter)
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "aim", "attempt 2")
	lab = scene.lab
	_check(SALVAGE_GATES.all(func(g): return g in lab.shop.unlocked) and SALVAGE_REWARDS.all(func(id): return _in_pool(id)),
		"Strongbox, Polished Pin, Rebuilt Ball, Carbon Copy and Title Weld join this attempt's pool")
	await _capture("j22s_attempt2")
