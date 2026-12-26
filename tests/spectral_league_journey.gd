extends "res://tests/royal_league_journey.gd"
## J22L05 (E22-L05, W19-11): the full eight-Division Spectral League, chosen on the
## League Board and played end to end in the real game with real input (assist strikes).
## Fixture setup (logged, as J22L01 to J22L04 do): the House, Neon and Royal titles are
## granted to the Career through its API (J22L01, J22L02 and J22L04 earn them for real),
## and after the first opener the champion build is seated through the inventory API so
## assist strikes can reach the provisional targets: J22L04's Charms on its value rack
## (Ruby Pins at 1 to 4, Marble Pins behind); everything else is real play.
##   menu:      the production board lists House, Neon, Salvage, Royal and Spectral;
##              Spectral is locked for a new Career and names the four titles (any two,
##              owner 2026-12-22, LEAGUE-ACCESS); one title is not enough; with two it opens;
##              choosing it offers the Spectral Kit and the Séance Kit, the latter locked
##              as "Win the Spectral League title", then the three titles' carried kits;
##   Divisions: the HUD "Dn/8"; every match on its lane (openers on House Oil, features
##              and bosses on the Mirror Line or the Ghost Line as spectral.json lists,
##              with their finishes); each rival's introduction and rule in force
##              (Silence, Charm Freeze, Fading; the champion plays Charm Freeze with
##              Silence); each Division's painted room (Nano) under Spectral's sign and
##              the Championship; every bank equals an independent resolution;
##   save:      left and resumed in Division 5's opener shop with the board on House;
##   title:     the title and four first clears; Spectral's celebrations played; the
##              Spectral trophy; a new attempt has the six rival and title rewards in
##              its pool, and the Séance Kit is open.
##   theme:     the owner's Spectral track, the manor flank, no legacy mural in front of
##              the room, and the House frames (Spectral has no frame kit).
## Run with --fixed-fps 60.
const SPECTRAL_GATES := ["gate.hush_cleared", "gate.winter_widow_cleared", "gate.wisp_cleared", "gate.spectral_champion_cleared", "gate.spectral_champion"]
const SPECTRAL_REWARDS := ["ball.revenant", "pin.frost", "pin.phantom", "charm.requiem", "ball.spectre", "pin.bell"]
const SPECTRAL_RULES := {"rival.hush": ["boss_rule.silence"], "rival.winter_widow": ["boss_rule.charm_freeze"], "rival.wisp": ["boss_rule.fading"],
	"rival.winter_widow_champion": ["boss_rule.charm_freeze", "boss_rule.silence"]}
const SPECTRAL_LANES := ["lane_condition.mirror", "lane_condition.ghost_line"]
const SPECTRAL_INDEX := 4
const ALL_TITLES := "House League champion, Neon League champion, Salvage League champion, Royal League champion"

func _run() -> void:
	tag = "J22L05"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--artifact-dir="): artifact_dir = arg.trim_prefix("--artifact-dir=")
	root.size = PORTRAIT
	manifest = JSON.parse_string(FileAccess.get_file_as_string("res://assets/leagues/spectral/manifest.json"))
	scene = load("res://src/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await _wait_for(func(): return scene.enter.has_focus(), "menu focus")
	_check(scene.content.id == "house" and scene.league.item_count == 7 and scene.league.get_item_text(SPECTRAL_INDEX) == "Spectral League" and scene.league.is_item_disabled(SPECTRAL_INDEX),
		"the board lists the Spectral League fifth, locked for a new Career")
	var carousel: Control = scene.carousel
	await _show_carousel()
	_check(carousel.entries[SPECTRAL_INDEX].name == "Spectral League" and carousel.entries[SPECTRAL_INDEX].locked and carousel.entries[SPECTRAL_INDEX].subtitle == "Locked"
		and not carousel.entries[SPECTRAL_INDEX].get("pending", false) and carousel.entries[SPECTRAL_INDEX].room != null
		and carousel.entries.size() == 9 and carousel.entries[5].locked and carousel.entries[6].locked and carousel.entries.all(func(e): return not e.get("pending", false))
		and carousel.entries.slice(5).map(func(e): return e.name) == ["Foundry League", "Nature League", "Puzzle Challenge", "Endless Tour"],
		"its card is live (its first room) and barred, not a Coming Soon card; the Foundry and Nature Leagues are live and locked after it (E22-L06, E22-L07)")
	await _to_spectral_card()
	_check(scene.enter.disabled and scene.details.text == "Locked: Needs 2 of: " + ALL_TITLES,
		"a locked Spectral cannot be entered, and names the four titles (%s)" % scene.details.text)
	await _board_capture("j22s_locked")
	# Logged fixture steps: two titles (LEAGUE-ACCESS, owner 2026-12-22: "Two titles
	# unlock Spectral"), as J22L01 and J22L02 earn them for real. One is not enough.
	scene.career.unlocked.append("gate.house_champion")
	scene._save_career()
	await _back_to_board()
	_check(scene.enter.disabled and scene.details.text == "Locked: Needs 1 more of: Neon League champion, Salvage League champion, Royal League champion",
		"one title is not enough: Spectral asks for one more (%s)" % scene.details.text)
	scene.career.unlocked.append("gate.neon_champion")
	scene._save_career()
	await _back_to_board()
	await _wait_for(func(): return scene.clubhouse.room_color.is_equal_approx(carousel.LOOKS.spectral.room), "the Clubhouse in Spectral's colours")
	_check(not scene.enter.disabled and scene.content.id == "spectral" and scene.details.text == "The lanes are waiting." and carousel.entries[SPECTRAL_INDEX].subtitle == "New League",
		"with the House and Neon titles the Spectral League opens (%s)" % scene.details.text)
	# The Royal title too (J22L04 earns it in play), so three Leagues' kits carry in.
	scene.career.unlocked.append("gate.royal_champion")
	scene._save_career()
	print("%s fixture: granted gate.house_champion, gate.neon_champion and gate.royal_champion through the Career API (J22L01, J22L02 and J22L04 earn them in play)" % tag)
	await _back_to_board()
	_check(scene.content.divisions.size() == 8 and scene.kit.item_count == 8 and scene.kit.get_item_text(0) == "Spectral Kit" and not scene.kit.is_item_disabled(0)
		and scene.kit.get_item_text(1) == "Séance Kit · Win the Spectral League title" and scene.kit.is_item_disabled(1),
		"KIT-FIX: the Spectral Kit is open; the Séance Kit names its own gate (%s)" % scene.kit.get_item_text(1))
	# KIT-1: the three titles that opened Spectral carry their Leagues' kits, after its own.
	var carried: Array = range(2, 8).map(func(i): return scene.kit.get_item_text(i))
	_check(carried == ["House Kit · House League", "Tournament Kit · House League", "Neon Kit · Neon League", "Afterglow Kit · Neon League",
		"Royal Kit · Royal League", "Court Kit · Royal League"] and range(2, 8).all(func(i): return not scene.kit.is_item_disabled(i)),
		"KIT-1: the House, Neon and Royal titles carry their kits into Spectral (%s)" % str(carried))
	await _board_capture("j22s_board")
	await _focus_accept(scene.enter)
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "aim", "throw lab ready")
	lab = scene.lab
	lab.trial_log_path = ""
	var deck: Array = lab.run.cards.values().map(func(c): return c.item_id)
	deck.sort()
	var rack: Array = range(1, 11).map(func(p): return lab.run.rack[p].item_id)
	_check(scene.session.league_id == "league.spectral" and scene.session.kit_id == "kit.spectral" and lab.run.money == 6
		and deck == ["ball.hook", "ball.hook", "ball.spare_ball", "ball.spare_ball", "ball.wraith", "ball.wraith"] and rack.count("pin.wood") == 10,
		"the attempt starts with the Spectral Kit (W19-12: ten Wood pins; two Wraith, Hook and Spare Balls): %s, %s and $%d" % [str(deck), str(rack), lab.run.money])
	_check(SPECTRAL_REWARDS.all(func(id): return not _in_pool(id)), "the six rival and title rewards are not in a first attempt's pool")
	_check(_in_pool("ball.wraith") and _in_pool("charm.haunting") and _in_pool("shop_upgrade.clairvoyance"), "Spectral's initial items are in the pool")
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	_check(lab.league_theme != null and lab.league_theme.music != null and lab.league_theme.music.playing
		and lab.league_theme.music.stream.resource_path == "res://assets/audio/music/spectral.ogg", "Spectral plays the owner's Spectral track")
	_check(lab.backdrop.get_meta("backdrop_id", "") == manifest.flank.normal and lab.backdrop.reduced and lab.backdrop.get_index() == 0
		and lab.backdrop.mouse_filter == Control.MOUSE_FILTER_IGNORE, "the manor flank is behind the lane, still under reduced motion")
	_check(UiTheme.kit_id() == "house" and _frame(lab.hud.bar).begins_with("res://assets/ui/house/"), "Spectral wears the House frames")
	_check(not lab.lane.get_node("Lane").get_children().any(func(c): return c is MeshInstance3D and c.mesh == lab._dressing._mural_mesh),
		"no legacy mural stands in front of the painted room")
	for division in range(1, 9):
		await _division(division)
	await _spectral_title()
	await _spectral_next_attempt()
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if lab.league_theme != null and lab.league_theme.music != null:
		lab.league_theme.music.stop()
	for i in 5: await process_frame
	if failures.is_empty(): print("ROGUEWOOD_J22L05_OK")
	quit(0 if failures.is_empty() else 1)

func _back_to_board() -> void:
	scene._show_menu()
	await _wait_for(func(): return scene.screen == "menu" and not scene.carousel.sliding(), "the board again")
	await _to_spectral_card()

## Turns the cards right from the House to Spectral (the keys, as a player would).
func _to_spectral_card() -> void:
	scene.carousel.grab_focus()
	while scene.carousel.selected != SPECTRAL_INDEX:
		await _action("ui_right")
		await _wait_for(func(): return not scene.carousel.sliding(), "the cards turned")
	for i in 10: await process_frame

func _check_stage(division: int, m: Dictionary) -> void:
	var lane: String = m.get("lane_condition", "lane.house")
	_check(lab.division.division_number() == division and lab.hud.info.text.contains("D%d/8" % division) and lab.lane.lane_condition == lane,
		"Division %d %s: HUD and lane %s (%s)" % [division, m.kind, lane, lab.lane.lane_condition])
	var championship: bool = m.kind == "boss" and division == 8
	var expected := _stage_id(division, championship)
	_check(not expected.is_empty() and _environment() == expected, "Division %d %s: room %s (%s)" % [division, m.kind, expected, _environment()])
	var music: AudioStreamPlayer = lab.league_theme.music if lab.league_theme != null else null
	var track := "championship.ogg" if championship else "spectral.ogg"
	_check(music != null and music.playing and music.stream.resource_path.ends_with(track), "Division %d %s: the music is %s" % [division, m.kind, track])
	if m.has("lane_condition"):
		_check((lane in SPECTRAL_LANES or (m.kind == "boss" and division <= 2)) and _lane_visual() == "lane_visual." + lane, "Division %d %s: the %s finish (%s)" % [division, m.kind, lane, _lane_visual()])
	if m.kind == "opener":
		_check(lane == "lane.house", "Division %d's opener keeps House Oil" % division)
	if m.kind == "feature" and division in [2, 3]:
		await _capture("j22s_d%d_%s" % [division, lane.trim_prefix("lane_condition.")])
	if m.kind == "boss":
		var rules: Array = lab.active_rules()
		_check(lab.division.rival().id == m.rival and SPECTRAL_RULES[m.rival].all(func(r): return r in rules),
			"Division %d boss: %s under %s (%s)" % [division, m.rival, str(SPECTRAL_RULES[m.rival]), str(rules)])
		if division == 1: await _capture("j22s_hush")
	await process_frame

func _resumed_ok() -> bool:
	return scene.content.id == "spectral" and scene.league.selected == SPECTRAL_INDEX and scene.session.league_id == "league.spectral" and lab.league_theme != null

func _spectral_title() -> void:
	_check(lab.division.outcome == "won" and lab.next_rack.text == "Division Result", "the Spectral champion is beaten: the League is won")
	await _capture("j22s_champion")
	await _focus_accept(lab.next_rack)
	await _wait_for(func(): return lab.hud.result.visible, "victory screen")
	var career: Dictionary = scene.career
	_check(lab.hud.result_view.find_child("ResultHeadline", true, false).text == "Spectral League cleared!", "the end screen names the Spectral League")
	_check(SPECTRAL_RULES.keys().all(func(r): return career.first_clears.has(r)), "the Hush, the Winter Widow, Wisp and the champion are first clears")
	_check(SPECTRAL_GATES.all(func(g): return g in career.unlocked) and int(career.championships.get("league.spectral", {}).get("wins", 0)) == 1
		and not career.championships.has("league.royal"), "the four rival gates and the Spectral title are in the Career; no other title")
	var played: Array = lab.alley_screen.played
	var strikes: Array = lab.league_theme.celebrations("strike")
	var champion: Array = lab.league_theme.celebrations("boss_defeated", "rival.winter_widow_champion")
	_check(strikes.size() == 5 and champion.size() == 2 and played.any(func(p): return p.event == "strike" and p.path in strikes)
		and played.any(func(p): return p.event == "boss_defeated" and p.path in champion),
		"real strikes and the champion's defeat play Spectral's celebrations (%s)" % str(played.map(func(p): return "%s:%s" % [p.event, String(p.path).get_file()]).slice(-4)))
	await _capture("j22s_title")

func _spectral_next_attempt() -> void:
	await _focus_accept(lab.hud.menu_button)
	await _through_awards()
	await _wait_for(func(): return scene.screen == "menu", "back to the menu", 400)
	await _to_lanes()
	_check(scene.content.id == "spectral" and scene.enter.text == "Start Run" and scene.carousel.selected == SPECTRAL_INDEX, "the board stays on the Spectral League")
	var trophy: Array = ClubModel.trophies(scene.career, scene.career_graph).filter(func(t): return t.id == "league.spectral")
	_check(trophy.size() == 1 and trophy[0].earned, "the Spectral League trophy is on the shelf")
	_check(scene.kit.get_item_text(1) == "Séance Kit" and not scene.kit.is_item_disabled(1), "the Séance Kit is open now the title is won")
	await _focus_accept(scene.enter)
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "aim", "attempt 2")
	lab = scene.lab
	_check(SPECTRAL_GATES.all(func(g): return g in lab.shop.unlocked) and SPECTRAL_REWARDS.all(func(id): return _in_pool(id)),
		"the Revenant Ball, Frost and Phantom Pins, Requiem, the Spectre Ball and the Bell Pin join this attempt's pool")
	await _capture("j22s_attempt2")
