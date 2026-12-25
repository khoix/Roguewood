extends "res://tests/spectral_league_journey.gd"
## J22L06 (E22-L06, W20-12): the full eight-Division Foundry League, chosen on the League
## Board and played end to end in the real game with real input (assist throws).
## Fixture setup (logged, as J22L01 to J22L05 do): the House, Neon and Royal titles are
## granted to the Career through its API (J22L01, J22L02 and J22L04 earn them for real),
## and after the first opener the champion build is seated through the inventory API so
## assist throws can reach the provisional targets (FOUNDRY_BUILD on a Ruby rack); on
## the Rolling Mill and the Slag Heap the throws hook (J03C41's measured hook: it hops the
## grooves and usually rolls past the lumps); everything else is real play.
##   menu:      the production board lists House, Neon, Salvage, Royal, Spectral and
##              Foundry; Foundry is locked for a new Career and names the five titles (any
##              three, owner 2026-12-22, LEAGUE-ACCESS); two titles are not enough; with
##              three it opens; choosing it offers the Foundry Kit and the Forge Kit, the
##              latter locked as "Win the Foundry League title", then the three titles'
##              carried kits;
##   Divisions: the HUD "Dn/8"; every match on its lane (openers on House Oil, features
##              and bosses on the Rolling Mill or the Slag Heap as foundry.json lists, with
##              their finishes and the Slag Heap's lumps); each rival's introduction and
##              rule in force (Pressure Gauge, Heavy Set, Brittle Rack, Blast Doors; the
##              champion plays Heavy Set with Pressure Gauge); each Division's painted room
##              (Nano) under Foundry's sign and the Championship; every bank equals an
##              independent resolution;
##   save:      left and resumed in Division 5's opener shop with the board on House;
##   title:     the title and five first clears; Foundry's celebrations played; the
##              Foundry trophy; a new attempt has the seven rival and title rewards in its
##              pool, and the Forge Kit is open.
##   theme:     the owner's Foundry track, the foundry flank, no legacy mural in front of
##              the room, and the House frames (Foundry has no frame kit).
## Run with --fixed-fps 60.
const FOUNDRY_GATES := ["gate.gauge_cleared", "gate.iron_mae_cleared", "gate.glassjaw_cleared", "gate.foreman_kole_cleared",
	"gate.foundry_champion_cleared", "gate.foundry_champion"]
const FOUNDRY_REWARDS := ["pin.boiler", "ball.counterweight", "pin.tempered", "pin.detonator", "charm.molten_core", "ball.splitter", "pin.crucible"]
const FOUNDRY_RULES := {"rival.gauge": ["boss_rule.pressure_gauge"], "rival.iron_mae": ["boss_rule.heavy_set"], "rival.glassjaw": ["boss_rule.brittle_rack"],
	"rival.foreman_kole": ["boss_rule.blast_doors"], "rival.iron_mae_champion": ["boss_rule.heavy_set", "boss_rule.pressure_gauge"]}
const FOUNDRY_LANES := ["lane_condition.rolling_mill", "lane_condition.slag_heap"]
const FOUNDRY_INDEX := 5
const Lane = preload("res://src/simulation/lane_spec.gd")
const FIVE_TITLES := "House League champion, Neon League champion, Salvage League champion, Royal League champion, Spectral League champion"
const HOOK := [0.6, 0.0, 0.5] # J03C41's hook, thrown with HOOK_SPIN
const HOOK_SPIN := -0.5
const HEAVY_LINE := [0.3, 0.0, 0.7] # thrown with HOOK_SPIN: measured, it strikes under Heavy Set past the champion's lumps (attempt seed 1) with the House, Workhorse and Hammer Balls
const FOUNDRY_BUILD := ["charm.trophy_case", "charm.opening_act", "charm.finisher", "charm.turkey_club", "charm.house_special"]

func _run() -> void:
	tag = "J22L06"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--artifact-dir="): artifact_dir = arg.trim_prefix("--artifact-dir=")
	root.size = PORTRAIT
	manifest = JSON.parse_string(FileAccess.get_file_as_string("res://assets/leagues/foundry/manifest.json"))
	scene = load("res://src/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await _wait_for(func(): return scene.enter.has_focus(), "menu focus")
	_check(scene.content.id == "house" and scene.league.item_count == 7 and scene.league.get_item_text(FOUNDRY_INDEX) == "Foundry League" and scene.league.is_item_disabled(FOUNDRY_INDEX),
		"the board lists the Foundry League sixth, locked for a new Career")
	var carousel: Control = scene.carousel
	await _show_carousel()
	_check(carousel.entries[FOUNDRY_INDEX].name == "Foundry League" and carousel.entries[FOUNDRY_INDEX].locked and carousel.entries[FOUNDRY_INDEX].subtitle == "Locked"
		and not carousel.entries[FOUNDRY_INDEX].get("pending", false) and carousel.entries[FOUNDRY_INDEX].room != null
		and carousel.entries.size() == 9 and carousel.entries[6].locked and not carousel.entries[6].get("pending", false)
		and carousel.entries.slice(6).map(func(e): return e.name) == ["Nature League", "Puzzle Challenge", "Endless Tour"],
		"its card is live (its first room) and barred, not a Coming Soon card; the Nature League is live and locked after it (E22-L07)")
	await _to_foundry_card()
	_check(scene.enter.disabled and scene.details.text == "Locked: Needs 3 of: " + FIVE_TITLES,
		"a locked Foundry cannot be entered, and names the five titles (%s)" % scene.details.text)
	await _board_capture("j22f_locked")
	# Logged fixture steps: three titles (LEAGUE-ACCESS, owner 2026-12-22: "3 for
	# Foundry"), as J22L01, J22L02 and J22L04 earn them for real. Two are not enough.
	scene.career.unlocked.append("gate.house_champion")
	scene.career.unlocked.append("gate.neon_champion")
	scene._save_career()
	await _back_to_board()
	_check(scene.enter.disabled and scene.details.text == "Locked: Needs 1 more of: Salvage League champion, Royal League champion, Spectral League champion",
		"two titles are not enough: Foundry asks for one more (%s)" % scene.details.text)
	scene.career.unlocked.append("gate.royal_champion")
	scene._save_career()
	print("%s fixture: granted gate.house_champion, gate.neon_champion and gate.royal_champion through the Career API (J22L01, J22L02 and J22L04 earn them in play)" % tag)
	await _back_to_board()
	await _wait_for(func(): return scene.clubhouse.room_color.is_equal_approx(carousel.LOOKS.foundry.room), "the Clubhouse in Foundry's colours")
	_check(not scene.enter.disabled and scene.content.id == "foundry" and scene.details.text == "The lanes are waiting." and carousel.entries[FOUNDRY_INDEX].subtitle == "New League",
		"with the House, Neon and Royal titles the Foundry League opens (%s)" % scene.details.text)
	_check(scene.content.divisions.size() == 8 and scene.kit.item_count == 8 and scene.kit.get_item_text(0) == "Foundry Kit" and not scene.kit.is_item_disabled(0)
		and scene.kit.get_item_text(1) == "Forge Kit · Win the Foundry League title" and scene.kit.is_item_disabled(1),
		"KIT-FIX: the Foundry Kit is open; the Forge Kit names its own gate (%s)" % scene.kit.get_item_text(1))
	# KIT-1: the three titles that opened Foundry carry their Leagues' kits, after its own.
	var carried: Array = range(2, 8).map(func(i): return scene.kit.get_item_text(i))
	_check(carried == ["House Kit · House League", "Tournament Kit · House League", "Neon Kit · Neon League", "Afterglow Kit · Neon League",
		"Royal Kit · Royal League", "Court Kit · Royal League"] and range(2, 8).all(func(i): return not scene.kit.is_item_disabled(i)),
		"KIT-1: the House, Neon and Royal titles carry their kits into Foundry (%s)" % str(carried))
	await _board_capture("j22f_board")
	await _focus_accept(scene.enter)
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "aim", "throw lab ready")
	lab = scene.lab
	lab.trial_log_path = ""
	var deck: Array = lab.run.cards.values().map(func(c): return c.item_id)
	deck.sort()
	var rack: Array = range(1, 11).map(func(p): return lab.run.rack[p].item_id)
	_check(scene.session.league_id == "league.foundry" and scene.session.kit_id == "kit.foundry" and lab.run.money == 6
		and deck == ["ball.hammer", "ball.hammer", "ball.spark", "ball.spark", "ball.wrecking", "ball.wrecking"]
		and rack.count("pin.wood") == 8 and rack[6] == "pin.iron" and rack[9] == "pin.iron",
		"the attempt starts with the Foundry Kit (Iron Pins at 7 and 10; two Wrecking, Hammer and Spark Balls): %s, %s and $%d" % [str(deck), str(rack), lab.run.money])
	_check(FOUNDRY_REWARDS.all(func(id): return not _in_pool(id)), "the seven rival and title rewards are not in a first attempt's pool")
	_check(_in_pool("ball.spark") and _in_pool("charm.blast_radius") and _in_pool("shop_upgrade.smelter"), "Foundry's initial items are in the pool")
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	_check(lab.league_theme != null and lab.league_theme.music != null and lab.league_theme.music.playing
		and lab.league_theme.music.stream.resource_path == "res://assets/audio/music/foundry.ogg", "Foundry plays the owner's Foundry track")
	_check(lab.backdrop.get_meta("backdrop_id", "") == manifest.flank.normal and lab.backdrop.reduced and lab.backdrop.get_index() == 0
		and lab.backdrop.mouse_filter == Control.MOUSE_FILTER_IGNORE, "the foundry flank is behind the lane, still under reduced motion")
	_check(UiTheme.kit_id() == "house" and _frame(lab.hud.bar).begins_with("res://assets/ui/house/"), "Foundry wears the House frames")
	_check(not lab.lane.get_node("Lane").get_children().any(func(c): return c is MeshInstance3D and c.mesh == lab._dressing._mural_mesh),
		"no legacy mural stands in front of the painted room")
	for division in range(1, 9):
		await _division(division)
	await _foundry_title()
	await _foundry_next_attempt()
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if lab.league_theme != null and lab.league_theme.music != null:
		lab.league_theme.music.stop()
	for i in 5: await process_frame
	if failures.is_empty(): print("ROGUEWOOD_J22L06_OK")
	quit(0 if failures.is_empty() else 1)

func _back_to_board() -> void:
	scene._show_menu()
	await _wait_for(func(): return scene.screen == "menu" and not scene.carousel.sliding(), "the board again")
	await _to_foundry_card()

## Turns the cards right from the House to Foundry (the keys, as a player would).
func _to_foundry_card() -> void:
	scene.carousel.grab_focus()
	while scene.carousel.selected != FOUNDRY_INDEX:
		await _action("ui_right")
		await _wait_for(func(): return not scene.carousel.sliding(), "the cards turned")
	for i in 10: await process_frame

## On Foundry's lanes the throws hook: a straight ball rides the Mill's grooves and meets
## the Slag Heap's lumps (the lanes' point, owner 2026-12-17, D3). Under Heavy Set the
## player arms a Hammer Ball from the hand when one is there (a heavier ball keeps its
## strikes), and on the champion's Slag Heap throws HEAVY_LINE past this attempt's lumps.
func _throw(shot: Array, spin: float = 0.0, set_spin: bool = true) -> Dictionary:
	if shot != STRIKE or lab == null or lab.lane == null:
		return await super._throw(shot, spin, set_spin)
	if "boss_rule.heavy_set" in lab.active_rules():
		await _aim()
		var armed := await _arm("ball.hammer")
		print("%s Heavy Set: %s" % [tag, "armed the Hammer Ball" if armed else "no Hammer Ball in the hand"])
		if lab.lane.lane_condition == Lane.SLAG_HEAP:
			return await super._throw(HEAVY_LINE, HOOK_SPIN, true)
	if lab.lane.lane_condition in [Lane.ROLLING_MILL, Lane.SLAG_HEAP]:
		return await super._throw(HOOK, HOOK_SPIN, true)
	return await super._throw(shot, spin, set_spin)

func _check_stage(division: int, m: Dictionary) -> void:
	var lane: String = m.get("lane_condition", "lane.house")
	_check(lab.division.division_number() == division and lab.hud.info.text.contains("D%d/8" % division) and lab.lane.lane_condition == lane,
		"Division %d %s: HUD and lane %s (%s)" % [division, m.kind, lane, lab.lane.lane_condition])
	var championship: bool = m.kind == "boss" and division == 8
	var expected := _stage_id(division, championship)
	_check(not expected.is_empty() and _environment() == expected, "Division %d %s: room %s (%s)" % [division, m.kind, expected, _environment()])
	var music: AudioStreamPlayer = lab.league_theme.music if lab.league_theme != null else null
	var track := "championship.ogg" if championship else "foundry.ogg"
	_check(music != null and music.playing and music.stream.resource_path.ends_with(track), "Division %d %s: the music is %s" % [division, m.kind, track])
	if m.has("lane_condition"):
		_check((lane in FOUNDRY_LANES or (m.kind == "boss" and division <= 2)) and _lane_visual() == "lane_visual." + lane, "Division %d %s: the %s finish (%s)" % [division, m.kind, lane, _lane_visual()])
		if lane == Lane.SLAG_HEAP:
			var lumps: Array = Lane.slag_lumps(hash([lab.equipment_seed, String(lab.division.current().id)]))
			_check(lab.lane.slag == lumps and lumps.size() == Lane.SLAG_COUNT, "Division %d %s: the Slag Heap lays this match's lumps (%s)" % [division, m.kind, str(lab.lane.slag)])
	if m.kind == "opener":
		_check(lane == "lane.house", "Division %d's opener keeps House Oil" % division)
	if m.kind == "feature" and division in [2, 3]: # the Rolling Mill and the Slag Heap
		await _capture("j22f_d%d_%s" % [division, lane.trim_prefix("lane_condition.")])
	if m.kind == "boss":
		var rules: Array = lab.active_rules()
		_check(lab.division.rival().id == m.rival and FOUNDRY_RULES[m.rival].all(func(r): return r in rules),
			"Division %d boss: %s under %s (%s)" % [division, m.rival, str(FOUNDRY_RULES[m.rival]), str(rules)])
		if division == 1: await _capture("j22f_gauge")
		if division == 4: await _capture("j22f_kole")
	await process_frame

## The House journeys' Charms on their Ruby rack: no pin heavier than Wood, as Heavy Set
## makes every pin two and a half times as heavy (Marble's ×1.8 left the champion open).
func _seat_build() -> void:
	for id in FOUNDRY_BUILD:
		lab.run.place(id, 0, "charm:new")
	for position in range(1, 11):
		lab.run.rack[position] = Inventory._entry("pin.ruby", 0)
	print("%s fixture: seated %s and a Ruby rack through the inventory API" % [tag, str(FOUNDRY_BUILD)])

func _resumed_ok() -> bool:
	return scene.content.id == "foundry" and scene.league.selected == FOUNDRY_INDEX and scene.session.league_id == "league.foundry" and lab.league_theme != null

func _foundry_title() -> void:
	_check(lab.division.outcome == "won" and lab.next_rack.text == "Division Result", "the Foundry champion is beaten: the League is won")
	await _capture("j22f_champion")
	await _focus_accept(lab.next_rack)
	await _wait_for(func(): return lab.hud.result.visible, "victory screen")
	var career: Dictionary = scene.career
	_check(lab.hud.result_view.find_child("ResultHeadline", true, false).text == "Foundry League cleared!", "the end screen names the Foundry League")
	_check(FOUNDRY_RULES.keys().all(func(r): return career.first_clears.has(r)), "Gauge, Iron Mae, Glassjaw, Foreman Kole and the champion are first clears")
	_check(FOUNDRY_GATES.all(func(g): return g in career.unlocked) and int(career.championships.get("league.foundry", {}).get("wins", 0)) == 1
		and not career.championships.has("league.royal"), "the five rival gates and the Foundry title are in the Career; no other title")
	var played: Array = lab.alley_screen.played
	var strikes: Array = lab.league_theme.celebrations("strike")
	var champion: Array = lab.league_theme.celebrations("boss_defeated", "rival.iron_mae_champion")
	_check(strikes.size() == 5 and champion.size() == 2 and played.any(func(p): return p.event == "strike" and p.path in strikes)
		and played.any(func(p): return p.event == "boss_defeated" and p.path in champion),
		"real strikes and the champion's defeat play Foundry's celebrations (%s)" % str(played.map(func(p): return "%s:%s" % [p.event, String(p.path).get_file()]).slice(-4)))
	await _capture("j22f_title")

func _foundry_next_attempt() -> void:
	await _focus_accept(lab.hud.menu_button)
	await _through_awards()
	await _wait_for(func(): return scene.screen == "menu", "back to the menu", 400)
	await _to_lanes()
	_check(scene.content.id == "foundry" and scene.enter.text == "Start Run" and scene.carousel.selected == FOUNDRY_INDEX, "the board stays on the Foundry League")
	var trophy: Array = ClubModel.trophies(scene.career, scene.career_graph).filter(func(t): return t.id == "league.foundry")
	_check(trophy.size() == 1 and trophy[0].earned, "the Foundry League trophy is on the shelf")
	_check(scene.kit.get_item_text(1) == "Forge Kit" and not scene.kit.is_item_disabled(1), "the Forge Kit is open now the title is won")
	await _focus_accept(scene.enter)
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "aim", "attempt 2")
	lab = scene.lab
	_check(FOUNDRY_GATES.all(func(g): return g in lab.shop.unlocked) and FOUNDRY_REWARDS.all(func(id): return _in_pool(id)),
		"the Boiler Pin, the Counterweight, the Tempered and Detonator Pins, Molten Core, the Splitter and the Crucible Pin join this attempt's pool")
	await _capture("j22f_attempt2")
