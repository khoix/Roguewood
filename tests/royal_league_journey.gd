extends "res://tests/neon_league_journey.gd"
## J22L04 (E22-L04): the full eight-Division Royal League, chosen on the League Board
## and played end to end in the real game with real input (assist strikes).
## Fixture setup (logged, as J22L01 to J22L03 do): the House and Neon titles are granted
## to the Career through its API (J22L01 and J22L02 earn them for real), and after the first opener the
## champion build is seated through the inventory API so assist strikes can reach the
## provisional targets: the House journeys' Charms on a value rack (Ruby Pins at 1 to 4,
## Marble Pins behind), since Lord Tally's Mult Cap stops a Mult-only build, as his
## introduction says; everything else is real play.
##   menu:      the production board lists House, Neon, Salvage and Royal; Royal is
##              locked for a new Career and names the three titles and the Division 8
##              route; Division 8 in one League is not enough; one title opens it
##              (LEAGUE-ACCESS, owner 2026-12-22); choosing it offers
##              the Royal Kit and the Court Kit, the latter locked as "win the Royal
##              League title" (KIT-FIX), then the two titles' carried kits;
##   Divisions: the HUD "Dn/8"; every match on its lane (openers on House Oil, features
##              and bosses on Brass Inlay or the Crowned Lane as royal.json lists, with
##              their finishes); each rival's introduction and rule in force (Mult Cap,
##              Court Order, One and Done; the champion plays One and Done with Court
##              Order); each Division's painted room (Nano) under Royal's sign and the
##              Championship; every bank equals an independent resolution;
##   save:      left and resumed in Division 5's opener shop with the board on House;
##   title:     the title and four first clears; Royal's celebrations played; the Royal
##              trophy; a new attempt has the five rival and title rewards in its pool,
##              and the Court Kit is open.
##   theme:     the owner's Royal track (W18-8; the House track until then), the palace flank, no legacy mural in
##              front of the room, and the House frames (Royal has no frame kit).
## Run with --fixed-fps 60.
const ROYAL_GATES := ["gate.lord_tally_cleared", "gate.herald_cleared", "gate.duchess_cleared", "gate.royal_champion_cleared", "gate.royal_champion"]
const ROYAL_REWARDS := ["pin.throne", "consumable.heralds_call", "ball.regent", "charm.bookends", "pin_mod.sash"]
const ROYAL_RULES := {"rival.lord_tally": ["boss_rule.mult_cap"], "rival.herald": ["boss_rule.court_order"], "rival.duchess": ["boss_rule.one_and_done"],
	"rival.duchess_champion": ["boss_rule.one_and_done", "boss_rule.court_order"]}
const CROWN_STRIKE := [0.1, -0.25, 0.7] # J03C29's line on the Crowned Lane, led by the head pin
const ROYAL_INDEX := 3

func _run() -> void:
	tag = "J22L04"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--artifact-dir="): artifact_dir = arg.trim_prefix("--artifact-dir=")
	root.size = PORTRAIT
	manifest = JSON.parse_string(FileAccess.get_file_as_string("res://assets/leagues/royal/manifest.json"))
	scene = load("res://src/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await _wait_for(func(): return scene.enter.has_focus(), "menu focus")
	_check(scene.content.id == "house" and scene.league.item_count == 6 and scene.league.get_item_text(ROYAL_INDEX) == "Royal League" and scene.league.is_item_disabled(ROYAL_INDEX),
		"the board lists the Royal League fourth, locked for a new Career")
	var carousel: Control = scene.carousel
	await _show_carousel()
	_check(carousel.entries[ROYAL_INDEX].name == "Royal League" and carousel.entries[ROYAL_INDEX].locked and carousel.entries[ROYAL_INDEX].subtitle == "Locked"
		and not carousel.entries[ROYAL_INDEX].get("pending", false) and carousel.entries[ROYAL_INDEX].room != null,
		"its card is live (its first room) and barred, not a Coming Soon card")
	await _to_royal_card()
	_check(scene.enter.disabled and scene.details.text == "Locked: Needs 1 of: House League champion, Neon League champion, Salvage League champion. Or Division 8 reached in 2 of: House League, Neon League, Salvage League",
		"a locked Royal cannot be entered, and names the three titles and the Division 8 route (%s)" % scene.details.text)
	await _board_capture("j22r_locked")
	# Logged fixture steps (LEAGUE-ACCESS, owner 2026-12-22: "One title (or two D8s)
	# unlocks Royal"): Division 8 reached in one League is not enough (J22L02 reaches a
	# second in play); then one title, as J22L01 earns it for real, opens it.
	scene.career.records["league.house"] = {"attempts": 1, "practice_attempts": 0, "best_division": 8, "best_total": 0, "best_frame": 0, "practice_best_frame": 0}
	scene._save_career()
	scene._show_menu()
	await _wait_for(func(): return scene.screen == "menu" and not scene.carousel.sliding(), "the board again")
	await _to_royal_card()
	_check(scene.enter.disabled and scene.details.text == "Locked: Needs 1 of: House League champion, Neon League champion, Salvage League champion. Or Division 8 reached in 1 more of: Neon League, Salvage League",
		"Division 8 in the House League is not enough: Royal asks for one title or one more League's Division 8 (%s)" % scene.details.text)
	scene.career.unlocked.append("gate.house_champion")
	scene._save_career()
	print("%s fixture: set the House League's best Division to 8 and granted gate.house_champion through the Career API (J22L01 earns both in play)" % tag)
	scene._show_menu()
	await _wait_for(func(): return scene.screen == "menu" and not scene.carousel.sliding(), "the board again")
	await _to_royal_card()
	await _wait_for(func(): return scene.clubhouse.room_color.is_equal_approx(carousel.LOOKS.royal.room), "the Clubhouse in Royal's colours")
	_check(not scene.enter.disabled and scene.content.id == "royal" and scene.details.text == "The lanes are waiting." and carousel.entries[ROYAL_INDEX].subtitle == "New League",
		"with the House title alone the Royal League opens (%s)" % scene.details.text)
	# The Neon title too (J22L02 earns it in play), so two Leagues' kits carry in.
	scene.career.unlocked.append("gate.neon_champion")
	scene._save_career()
	print("%s fixture: granted gate.neon_champion through the Career API (J22L02 earns it in play)" % tag)
	scene._show_menu()
	await _wait_for(func(): return scene.screen == "menu" and not scene.carousel.sliding(), "the board again")
	await _to_royal_card()
	_check(scene.content.divisions.size() == 8 and scene.kit.item_count == 6 and scene.kit.get_item_text(0) == "Royal Kit" and not scene.kit.is_item_disabled(0)
		and scene.kit.get_item_text(1) == "Court Kit · Win the Royal League title" and scene.kit.is_item_disabled(1),
		"KIT-FIX: the Royal Kit is open; the Court Kit names its own gate (%s)" % scene.kit.get_item_text(1))
	# KIT-1: the two titles that opened Royal carry their Leagues' kits, after Royal's own.
	var carried: Array = range(2, 6).map(func(i): return scene.kit.get_item_text(i))
	_check(carried == ["House Kit · House League", "Tournament Kit · House League", "Neon Kit · Neon League", "Afterglow Kit · Neon League"]
		and range(2, 6).all(func(i): return not scene.kit.is_item_disabled(i)),
		"KIT-1: the House and Neon titles carry their kits into Royal (%s)" % str(carried))
	await _board_capture("j22r_board")
	await _focus_accept(scene.enter)
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "aim", "throw lab ready")
	lab = scene.lab
	lab.trial_log_path = ""
	var deck: Array = lab.run.cards.values().map(func(c): return c.item_id)
	deck.sort()
	var rack: Array = range(1, 11).map(func(p): return lab.run.rack[p].item_id)
	_check(scene.session.league_id == "league.royal" and scene.session.kit_id == "kit.royal" and lab.run.money == 5
		and deck == ["ball.hammer", "ball.hammer", "ball.hook", "ball.hook", "ball.scepter", "ball.scepter"] and rack[1] == "pin.page" and rack[2] == "pin.page" and rack.count("pin.wood") == 8,
		"the attempt starts with the Royal Kit: %s, %s and $%d" % [str(deck), str(rack), lab.run.money])
	_check(ROYAL_REWARDS.all(func(id): return not _in_pool(id)), "the five rival and title rewards are not in a first attempt's pool")
	_check(_in_pool("pin.page") and _in_pool("charm.rear_guard") and _in_pool("shop_upgrade.royal_warrant"), "Royal's initial items are in the pool")
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	_check(lab.league_theme != null and lab.league_theme.music != null and lab.league_theme.music.playing
		and lab.league_theme.music.stream.resource_path == "res://assets/audio/music/royal.ogg", "Royal plays the owner's Royal track (W18-8)")
	_check(lab.backdrop.get_meta("backdrop_id", "") == manifest.flank.normal and lab.backdrop.reduced and lab.backdrop.get_index() == 0
		and lab.backdrop.mouse_filter == Control.MOUSE_FILTER_IGNORE, "the palace flank is behind the lane, still under reduced motion")
	_check(UiTheme.kit_id() == "house" and _frame(lab.hud.bar).begins_with("res://assets/ui/house/"), "Royal wears the House frames")
	_check(not lab.lane.get_node("Lane").get_children().any(func(c): return c is MeshInstance3D and c.mesh == lab._dressing._mural_mesh),
		"no legacy mural stands in front of the painted room")
	for division in range(1, 9):
		await _division(division)
	await _royal_title()
	await _royal_next_attempt()
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if lab.league_theme != null and lab.league_theme.music != null:
		lab.league_theme.music.stop()
	for i in 5: await process_frame
	if failures.is_empty(): print("ROGUEWOOD_J22L04_OK")
	quit(0 if failures.is_empty() else 1)

## Turns the cards right from the House to Royal (the keys, as a player would).
func _to_royal_card() -> void:
	scene.carousel.grab_focus()
	while scene.carousel.selected != ROYAL_INDEX:
		await _action("ui_right")
		await _wait_for(func(): return not scene.carousel.sliding(), "the cards turned")
	for i in 10: await process_frame

## On the Crowned Lane the assist strike aims back in, against the crown's push.
func _throw(shot: Array, spin: float = 0.0, set_spin: bool = true) -> Dictionary:
	if shot == STRIKE and lab != null and lab.lane != null and lab.lane.lane_condition == "lane_condition.crowned":
		shot = CROWN_STRIKE
	return await super._throw(shot, spin, set_spin)

func _check_stage(division: int, m: Dictionary) -> void:
	var lane: String = m.get("lane_condition", "lane.house")
	_check(lab.division.division_number() == division and lab.hud.info.text.contains("D%d/8" % division) and lab.lane.lane_condition == lane,
		"Division %d %s: HUD and lane %s (%s)" % [division, m.kind, lane, lab.lane.lane_condition])
	var championship: bool = m.kind == "boss" and division == 8
	var expected := _stage_id(division, championship)
	_check(not expected.is_empty() and _environment() == expected, "Division %d %s: room %s (%s)" % [division, m.kind, expected, _environment()])
	var music: AudioStreamPlayer = lab.league_theme.music if lab.league_theme != null else null
	var track := "championship.ogg" if championship else "royal.ogg"
	_check(music != null and music.playing and music.stream.resource_path.ends_with(track), "Division %d %s: the music is %s" % [division, m.kind, track])
	if m.has("lane_condition"):
		_check(_lane_visual() == "lane_visual." + lane, "Division %d %s: the %s finish (%s)" % [division, m.kind, lane, _lane_visual()])
	if m.kind == "opener":
		_check(lane == "lane.house", "Division %d's opener keeps House Oil" % division)
	if m.kind == "feature" and division in [2, 3]: # Brass Inlay and the Crowned Lane
		await _capture("j22r_d%d_%s" % [division, lane.trim_prefix("lane_condition.")])
	if m.kind == "boss":
		var rules: Array = lab.active_rules()
		_check(lab.division.rival().id == m.rival and ROYAL_RULES[m.rival].all(func(r): return r in rules),
			"Division %d boss: %s under %s (%s)" % [division, m.rival, str(ROYAL_RULES[m.rival]), str(rules)])
		if division == 1: await _capture("j22r_lord_tally")
	await process_frame

## The House journeys' Charms on a value rack: Value is never capped under Mult Cap.
func _seat_build() -> void:
	for id in BUILD:
		lab.run.place(id, 0, "charm:new")
	for position in range(1, 11):
		lab.run.rack[position] = Inventory._entry("pin.ruby" if position <= 4 else "pin.marble", 0)
	print("%s fixture: seated %s, Ruby Pins at 1-4 and Marble Pins at 5-10 through the inventory API" % [tag, str(BUILD)])

func _resumed_ok() -> bool:
	return scene.content.id == "royal" and scene.league.selected == ROYAL_INDEX and scene.session.league_id == "league.royal" and lab.league_theme != null

func _royal_title() -> void:
	_check(lab.division.outcome == "won" and lab.next_rack.text == "Division Result", "the Royal champion is beaten: the League is won")
	await _capture("j22r_champion")
	await _focus_accept(lab.next_rack)
	await _wait_for(func(): return lab.hud.result.visible, "victory screen")
	var career: Dictionary = scene.career
	_check(lab.hud.result_view.find_child("ResultHeadline", true, false).text == "Royal League cleared!", "the end screen names the Royal League")
	_check(ROYAL_RULES.keys().all(func(r): return career.first_clears.has(r)), "Lord Tally, the Herald, the Duchess and the champion are first clears")
	_check(ROYAL_GATES.all(func(g): return g in career.unlocked) and int(career.championships.get("league.royal", {}).get("wins", 0)) == 1
		and not career.championships.has("league.house"), "the four rival gates and the Royal title are in the Career; no other title")
	var played: Array = lab.alley_screen.played
	var strikes: Array = lab.league_theme.celebrations("strike")
	var champion: Array = lab.league_theme.celebrations("boss_defeated", "rival.duchess_champion")
	_check(strikes.size() == 5 and champion.size() == 2 and played.any(func(p): return p.event == "strike" and p.path in strikes)
		and played.any(func(p): return p.event == "boss_defeated" and p.path in champion),
		"real strikes and the champion's defeat play Royal's celebrations (%s)" % str(played.map(func(p): return "%s:%s" % [p.event, String(p.path).get_file()]).slice(-4)))
	await _capture("j22r_title")

func _royal_next_attempt() -> void:
	await _focus_accept(lab.hud.menu_button)
	await _through_awards()
	await _wait_for(func(): return scene.screen == "menu", "back to the menu", 400)
	await _to_lanes()
	_check(scene.content.id == "royal" and scene.enter.text == "Start Run" and scene.carousel.selected == ROYAL_INDEX, "the board stays on the Royal League")
	var trophy: Array = ClubModel.trophies(scene.career, scene.career_graph).filter(func(t): return t.id == "league.royal")
	_check(trophy.size() == 1 and trophy[0].earned, "the Royal League trophy is on the shelf")
	_check(scene.kit.get_item_text(1) == "Court Kit" and not scene.kit.is_item_disabled(1), "the Court Kit is open now the title is won")
	await _focus_accept(scene.enter)
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "aim", "attempt 2")
	lab = scene.lab
	_check(ROYAL_GATES.all(func(g): return g in lab.shop.unlocked) and ROYAL_REWARDS.all(func(id): return _in_pool(id)),
		"the Throne Pin, Herald's Call, Regent Ball, Bookends and Sash join this attempt's pool")
	await _capture("j22r_attempt2")
