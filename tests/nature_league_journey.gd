extends "res://tests/spectral_league_journey.gd"
## J22L07 (E22-L07, W21-15): the full eight-Division Nature League, chosen on the League
## Board and played end to end in the real game with real input (assist throws).
## Fixture setup (logged, as J22L01 to J22L06 do): four titles are granted to the Career
## through its API (J22L01, J22L02, J22L04 and J22L05 earn them for real), and after the
## first opener the champion build is seated through the inventory API so assist throws can
## reach the League's targets (NATURE_BUILD on a Ruby rack); on Thorns, Wind and Moss the
## first throw hooks (J03C49's measured hook); everything else is real play.
##   menu:      the production board lists the seven Leagues, Nature last and no longer
##              Coming Soon; it is locked for a new Career and names the six titles (any
##              four, LEAGUE-ACCESS); three are not enough; with four it opens; choosing it
##              offers the Meadow Kit and the Grove Kit, the latter locked as "Win the
##              Nature League title", then the four titles' carried kits;
##   Divisions: the HUD "Dn/8" and the frame's season; every match on its lane (openers on
##              House Oil, features and bosses as nature.json lists, with their finishes,
##              the match's thorns, and the weathervane in the Wind alone); each rival's
##              introduction and rule in force (Migration, Overgrowth, Honeytrap,
##              Hibernation; the champion plays Overgrowth with Hibernation); each
##              Division's painted room (Nano) under Nature's sign and the Championship;
##              every bank equals an independent resolution, regrown and honeyed pins,
##              moved racks, the Clovers' luck and a sleeping Charm
##              included;
##   save:      left and resumed in Division 5's opener shop with the board on House;
##   title:     the title and five first clears; Nature's celebrations played; the Nature
##              trophy; a new attempt has the six rival and title rewards in its pool, and
##              the Grove Kit is open.
##   theme:     the owner's Nature track, the wood flank, no legacy mural in front of the
##              room, and the House frames (Nature has no frame kit).
## Run with --fixed-fps 60.
const NATURE_GATES := ["gate.wren_cleared", "gate.briar_cleared", "gate.queenie_cleared", "gate.burl_cleared",
	"gate.nature_champion_cleared", "gate.nature_champion"]
const NATURE_REWARDS := ["pin.goose", "pin.mushroom", "ball.hive", "charm.winter_store", "charm.wildwood", "ball.heartwood"]
const NATURE_RULES := {"rival.wren": ["boss_rule.migration"], "rival.briar": ["boss_rule.overgrowth"], "rival.queenie": ["boss_rule.honeytrap"],
	"rival.burl": ["boss_rule.hibernation"], "rival.briar_champion": ["boss_rule.overgrowth", "boss_rule.hibernation"]}
const Lane = preload("res://src/simulation/lane_spec.gd")
const ItemArt = preload("res://src/presentation/item_assets.gd")
const NATURE_LANES := [Lane.THORNS, Lane.WIND, Lane.MOSS]
const NATURE_INDEX := 6
const SIX_TITLES := "House League champion, Neon League champion, Salvage League champion, Royal League champion, Spectral League champion, Foundry League champion"
const HOOK := [0.6, 0.0, 0.5] # J03C49's hook, thrown with HOOK_SPIN
const HOOK_SPIN := -0.5
const NATURE_BUILD := ["charm.trophy_case", "charm.opening_act", "charm.finisher", "charm.turkey_club", "charm.house_special"]
const EDGE_SHOT := [0.75, 0.0, 0.6] # J03C48's: straight down the right edge, leaving pins
const SEASONS := ["spring", "summer", "autumn", "winter"]

func _run() -> void:
	tag = "J22L07"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--artifact-dir="): artifact_dir = arg.trim_prefix("--artifact-dir=")
	root.size = PORTRAIT
	manifest = JSON.parse_string(FileAccess.get_file_as_string("res://assets/leagues/nature/manifest.json"))
	scene = load("res://src/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await _wait_for(func(): return scene.enter.has_focus(), "menu focus")
	_check(scene.content.id == "house" and scene.league.item_count == 7 and scene.league.get_item_text(NATURE_INDEX) == "Nature League" and scene.league.is_item_disabled(NATURE_INDEX),
		"the board lists the Nature League seventh, locked for a new Career")
	var carousel: Control = scene.carousel
	await _show_carousel()
	_check(carousel.entries[NATURE_INDEX].name == "Nature League" and carousel.entries[NATURE_INDEX].locked and carousel.entries[NATURE_INDEX].subtitle == "Locked"
		and not carousel.entries[NATURE_INDEX].get("pending", false) and carousel.entries[NATURE_INDEX].room != null
		and carousel.entries.size() == 9 and carousel.entries.all(func(e): return not e.get("pending", false))
		and carousel.entries.slice(6).map(func(e): return e.name) == ["Nature League", "Puzzle Challenge", "Endless Tour"],
		"its card is live (its first room) and barred; no League is Coming Soon any more")
	await _to_nature_card()
	_check(scene.enter.disabled and scene.details.text == "Locked: Needs 4 of: " + SIX_TITLES,
		"a locked Nature cannot be entered, and names the six titles (%s)" % scene.details.text)
	await _board_capture("j22e_locked")
	# Logged fixture steps: four titles (LEAGUE-ACCESS, owner 2026-12-22: 4 for Nature), as
	# J22L01, J22L02, J22L04 and J22L05 earn them for real. Three are not enough.
	for gate in ["gate.house_champion", "gate.neon_champion", "gate.royal_champion"]:
		scene.career.unlocked.append(gate)
	scene._save_career()
	await _back_to_board()
	_check(scene.enter.disabled and scene.details.text == "Locked: Needs 1 more of: Salvage League champion, Spectral League champion, Foundry League champion",
		"three titles are not enough: Nature asks for one more (%s)" % scene.details.text)
	scene.career.unlocked.append("gate.spectral_champion")
	scene._save_career()
	print("%s fixture: granted the House, Neon, Royal and Spectral titles through the Career API (J22L01, J22L02, J22L04 and J22L05 earn them in play)" % tag)
	await _back_to_board()
	await _wait_for(func(): return scene.clubhouse.room_color.is_equal_approx(carousel.LOOKS.nature.room), "the Clubhouse in Nature's colours")
	_check(not scene.enter.disabled and scene.content.id == "nature" and scene.details.text == "The lanes are waiting." and carousel.entries[NATURE_INDEX].subtitle == "New League",
		"with four titles the Nature League opens (%s)" % scene.details.text)
	_check(scene.content.divisions.size() == 8 and scene.kit.item_count == 10 and scene.kit.get_item_text(0) == "Meadow Kit" and not scene.kit.is_item_disabled(0)
		and scene.kit.get_item_text(1) == "Grove Kit · Win the Nature League title" and scene.kit.is_item_disabled(1),
		"KIT-FIX: the Meadow Kit is open; the Grove Kit names its own gate (%s)" % scene.kit.get_item_text(1))
	# KIT-1: the four titles that opened Nature carry their Leagues' kits, after its own.
	var carried: Array = range(2, 10).map(func(i): return scene.kit.get_item_text(i))
	_check(carried == ["House Kit · House League", "Tournament Kit · House League", "Neon Kit · Neon League", "Afterglow Kit · Neon League",
		"Royal Kit · Royal League", "Court Kit · Royal League", "Spectral Kit · Spectral League", "Séance Kit · Spectral League"] and range(2, 10).all(func(i): return not scene.kit.is_item_disabled(i)),
		"KIT-1: the four titles carry their kits into Nature (%s)" % str(carried))
	await _board_capture("j22e_board")
	await _focus_accept(scene.enter)
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "aim", "throw lab ready")
	lab = scene.lab
	lab.trial_log_path = ""
	var deck: Array = lab.run.cards.values().map(func(c): return c.item_id)
	deck.sort()
	var rack: Array = range(1, 11).map(func(p): return lab.run.rack[p].item_id)
	_check(scene.session.league_id == "league.nature" and scene.session.kit_id == "kit.meadow" and lab.run.money == 6
		and deck == ["ball.acorn", "ball.acorn", "ball.hook", "ball.hook", "ball.spare_ball", "ball.spare_ball"]
		and rack.count("pin.wood") == 7 and rack[0] == "pin.honeycomb" and rack[3] == "pin.clover" and rack[5] == "pin.clover",
		"the attempt starts with the Meadow Kit (a Honeycomb Pin at 1, Clovers at 4 and 6; two Acorn, Hook and Spare Balls): %s, %s and $%d" % [str(deck), str(rack), lab.run.money])
	_check(lab.card_hand.buttons.values().all(func(b): return b.art.texture == ItemArt.slot(b.item_id, "card") if ItemArt.slot(b.item_id, "card") != null else b.art_pending),
		"a card in the hand shows its own picture, or that it is still to come (W21-17), never another ball's")
	for id in ["pin.honeycomb", "pin.wood", ""]:
		var tile: Button = lab.shop_panel._tile(lab, "Probe", id, "", "1", Vector2(90, 90), true)
		_check((tile.icon == null) == id.is_empty(), "in the Pins view %s" % ("an empty spot is empty" if id.is_empty() else "%s shows a pin, painted or not" % id))
		tile.free()
	_check(NATURE_REWARDS.all(func(id): return not _in_pool(id)), "the six rival and title rewards are not in a first attempt's pool")
	_check(_in_pool("pin.honeycomb") and _in_pool("ball.acorn") and _in_pool("consumable.tanglevine") and _in_pool("shop_upgrade.greenhouse"), "Nature's initial items are in the pool")
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	_check(lab.league_theme != null and lab.league_theme.music != null and lab.league_theme.music.playing
		and lab.league_theme.music.stream.resource_path == "res://assets/audio/music/nature.ogg", "Nature plays the owner's Nature track")
	_check(lab.backdrop.get_meta("backdrop_id", "") == manifest.flank.normal and lab.backdrop.reduced and lab.backdrop.get_index() == 0
		and lab.backdrop.mouse_filter == Control.MOUSE_FILTER_IGNORE, "the wood flank is behind the lane, still under reduced motion")
	_check(UiTheme.kit_id() == "house" and _frame(lab.hud.bar).begins_with("res://assets/ui/house/"), "Nature wears the House frames")
	_check(not lab.lane.get_node("Lane").get_children().any(func(c): return c is MeshInstance3D and c.mesh == lab._dressing._mural_mesh),
		"no legacy mural stands in front of the painted room")
	for division in range(1, 9):
		await _division(division)
	await _nature_title()
	await _nature_next_attempt()
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if lab.league_theme != null and lab.league_theme.music != null:
		lab.league_theme.music.stop()
	for i in 5: await process_frame
	if failures.is_empty(): print("ROGUEWOOD_J22L07_OK")
	quit(0 if failures.is_empty() else 1)

func _back_to_board() -> void:
	scene._show_menu()
	await _wait_for(func(): return scene.screen == "menu" and not scene.carousel.sliding(), "the board again")
	await _to_nature_card()

## Turns the cards right from the House to Nature (the keys, as a player would).
func _to_nature_card() -> void:
	scene.carousel.grab_focus()
	while scene.carousel.selected != NATURE_INDEX:
		await _action("ui_right")
		await _wait_for(func(): return not scene.carousel.sliding(), "the cards turned")
	for i in 10: await process_frame

## On Nature's lanes the throws hook: thorns catch a straight ball and the wind pushes it
## (the lanes' point, owner 2026-12-24); a hook goes round the one and feels none of the
## other.
func _throw(shot: Array, spin: float = 0.0, set_spin: bool = true) -> Dictionary:
	if shot == STRIKE and lab != null and lab.lane != null and lab.lane.lane_condition in NATURE_LANES and lab.frame_reports.is_empty():
		return await super._throw(HOOK, HOOK_SPIN, true)
	return await super._throw(shot, spin, set_spin)

## As the House journey's, with what Nature's rules do inside a frame and between frames:
## honey and regrown pins from the lab's own leave, and Hibernation's sleeper.
## The season is worked out here from the match's place in the run.
func _play_match(division: int, m: Dictionary) -> void:
	for frame in 2:
		var rules: Array = lab.active_rules()
		var context: Dictionary = RivalRules.frame_context(rules, lab.frame_context())
		var loadout: Dictionary = RivalRules.frame_loadout(rules, lab.run.loadout(), lab.run.item)
		if lab.match_asleep > 0 and "boss_rule.hibernation" in rules:
			loadout["charm_asleep"] = range(loadout.charms.size()).map(func(i): return i == lab.match_asleep - 1)
		var at: int = ((division - 1) * 3 + ["opener", "feature", "boss"].find(String(m.kind))) * 2 + frame
		_check(lab.season() == SEASONS[at % 4] and lab.hud.info.text.contains(SEASONS[at % 4].capitalize()), "D%d %s frame %d: it is %s, and the HUD says so (%s)" % [division, m.kind, frame + 1, SEASONS[at % 4], lab.hud.info.text])
		# Under Overgrowth and Honeytrap the first frame leaves pins, so the rule shows.
		var leaves: bool = frame == 0 and m.kind == "boss" and division in [2, 3]
		await _throw(EDGE_SHOT if leaves else STRIKE)
		var second := await _second_roll()
		var between := {}
		for key in ["honey", "regrown"]:
			if lab.frame_leave.has(key): between[key] = lab.frame_leave[key].duplicate(true)
		if leaves:
			var key: String = "regrown" if division == 2 else "honey"
			_check(second and between.has(key) and not between[key].is_empty(), "D%d %s: %s after a first roll that leaves pins (%s)" % [division, m.kind, "a pin grew back" if division == 2 else "the pins left turned sticky", str(between)])
			await _capture("j22e_%s" % key)
		if second:
			await _throw(STRIKE)
		between["luck"] = lab.frame_luck.duplicate(true) # the Clover Pins' draws (J03C52 checks them against its own)
		var scored := await _scored()
		await _check_review_layout(division, frame)
		var built := Builder.build(loadout, lab.content.catalogue, lab.frame_reports, {}, context.merged(between, true))
		var banked: int = RivalRules.bank(rules, Rules.resolve(built.frame)).score if built.ok else -1
		print("%s D%d %s frame %d: %s banked=%d expected=%d score=%d/%d rules=%s between=%s" % [tag, division, m.kind, frame + 1, scored.result.category, scored.banked, banked,
			lab.division.match_score, lab.division.target(), str(rules), str(between)])
		_check(built.ok and scored.banked == banked, "D%d %s frame %d banks the independent resolution (%d vs %d)" % [division, m.kind, frame + 1, scored.banked, banked])
		if scored.match_over:
			_check(scored.match_won, "D%d %s is won (%d of %d)" % [division, m.kind, lab.division.match_score, lab.division.target()])
			return
		await _focus_accept(lab.next_rack)
	_check(false, "D%d %s did not finish in two frames" % [division, m.kind])

func _check_stage(division: int, m: Dictionary) -> void:
	var lane: String = m.get("lane_condition", "lane.house")
	_check(lab.division.division_number() == division and lab.hud.info.text.contains("D%d/8" % division) and lab.lane.lane_condition == lane,
		"Division %d %s: HUD and lane %s (%s)" % [division, m.kind, lane, lab.lane.lane_condition])
	var championship: bool = m.kind == "boss" and division == 8
	var expected := _stage_id(division, championship)
	_check(not expected.is_empty() and _environment() == expected, "Division %d %s: room %s (%s)" % [division, m.kind, expected, _environment()])
	var music: AudioStreamPlayer = lab.league_theme.music if lab.league_theme != null else null
	var track := "championship.ogg" if championship else "nature.ogg"
	_check(music != null and music.playing and music.stream.resource_path.ends_with(track), "Division %d %s: the music is %s" % [division, m.kind, track])
	if m.has("lane_condition"):
		_check((lane in NATURE_LANES or (m.kind == "boss" and division <= 2)) and _lane_visual() == "lane_visual." + lane, "Division %d %s: the %s finish (%s)" % [division, m.kind, lane, _lane_visual()])
		if lane == Lane.THORNS:
			var clumps: Array = Lane.thorn_clumps(hash([lab.equipment_seed, String(lab.division.current().id)]))
			_check(lab.lane.thorns == clumps and clumps.size() == Lane.THORN_COUNT, "Division %d %s: the Thorns lay this match's clumps" % [division, m.kind])
		for i in 3: await process_frame
		_check(lab.weathervane.visible == (lane == Lane.WIND), "Division %d %s: the weathervane shows only in the Wind" % [division, m.kind])
		_check(lab.moss.is_empty(), "Division %d %s: no moss has grown yet" % [division, m.kind])
	if m.kind == "opener":
		_check(lane == "lane.house", "Division %d's opener keeps House Oil" % division)
	if m.kind == "feature" and division in [2, 3, 6]: # the Wind, the Thorns and the Moss
		await _capture("j22e_d%d_%s" % [division, lane.trim_prefix("lane_condition.")])
	if m.kind == "boss":
		var rules: Array = lab.active_rules()
		_check(lab.division.rival().id == m.rival and NATURE_RULES[m.rival].all(func(r): return r in rules),
			"Division %d boss: %s under %s (%s)" % [division, m.rival, str(NATURE_RULES[m.rival]), str(rules)])
		if division == 1: await _capture("j22e_wren")
		if division == 3: await _capture("j22e_queenie")
		if division == 4: await _capture("j22e_burl")
	await process_frame

## The House journeys' Charms on their Ruby rack.
func _seat_build() -> void:
	for id in NATURE_BUILD:
		lab.run.place(id, 0, "charm:new")
	for position in range(1, 11):
		lab.run.rack[position] = Inventory._entry("pin.ruby", 0)
	print("%s fixture: seated %s and a Ruby rack through the inventory API" % [tag, str(NATURE_BUILD)])

func _resumed_ok() -> bool:
	return scene.content.id == "nature" and scene.league.selected == NATURE_INDEX and scene.session.league_id == "league.nature" and lab.league_theme != null

func _nature_title() -> void:
	_check(lab.division.outcome == "won" and lab.next_rack.text == "Division Result", "the Nature champion is beaten: the League is won")
	await _capture("j22e_champion")
	await _focus_accept(lab.next_rack)
	await _wait_for(func(): return lab.hud.result.visible, "victory screen")
	var career: Dictionary = scene.career
	_check(lab.hud.result_view.find_child("ResultHeadline", true, false).text == "Nature League cleared!", "the end screen names the Nature League")
	_check(NATURE_RULES.keys().all(func(r): return career.first_clears.has(r)), "Wren, Briar, Queenie, Burl and the champion are first clears")
	_check(NATURE_GATES.all(func(g): return g in career.unlocked) and int(career.championships.get("league.nature", {}).get("wins", 0)) == 1
		and not career.championships.has("league.royal"), "the five rival gates and the Nature title are in the Career; no other title")
	var played: Array = lab.alley_screen.played
	var strikes: Array = lab.league_theme.celebrations("strike")
	var champion: Array = lab.league_theme.celebrations("boss_defeated", "rival.briar_champion")
	_check(strikes.size() == 5 and champion.size() == 2 and played.any(func(p): return p.event == "strike" and p.path in strikes)
		and played.any(func(p): return p.event == "boss_defeated" and p.path in champion),
		"real strikes and the champion's defeat play Nature's celebrations (%s)" % str(played.map(func(p): return "%s:%s" % [p.event, String(p.path).get_file()]).slice(-4)))
	await _capture("j22e_title")

func _nature_next_attempt() -> void:
	await _focus_accept(lab.hud.menu_button)
	await _through_awards()
	await _wait_for(func(): return scene.screen == "menu", "back to the menu", 400)
	await _to_lanes()
	_check(scene.content.id == "nature" and scene.enter.text == "Start Run" and scene.carousel.selected == NATURE_INDEX, "the board stays on the Nature League")
	var trophy: Array = ClubModel.trophies(scene.career, scene.career_graph).filter(func(t): return t.id == "league.nature")
	_check(trophy.size() == 1 and trophy[0].earned, "the Nature League trophy is on the shelf")
	_check(scene.kit.get_item_text(1) == "Grove Kit" and not scene.kit.is_item_disabled(1), "the Grove Kit is open now the title is won")
	await _focus_accept(scene.enter)
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "aim", "attempt 2")
	lab = scene.lab
	_check(NATURE_GATES.all(func(g): return g in lab.shop.unlocked) and NATURE_REWARDS.all(func(id): return _in_pool(id)),
		"the Goose and Mushroom Pins, the Hive Ball, Winter Store, Wildwood and the Heartwood Ball join this attempt's pool")
	await _capture("j22e_attempt2")
