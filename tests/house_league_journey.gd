extends "res://tests/charm_c01_journey.gd"
## J22L01 (E22-L01): the full eight-Division House League, the game's default content,
## played end to end in the real game with real input (assist strikes).
## Fixture setup (logged, as J05 and J03C01 do): after the first opener a champion
## build is seated through the inventory API (Trophy Case, then Opening Act, Finisher,
## Turkey Club and House Special; a rack of Ruby Pins) so assist strikes can reach the
## provisional targets (60000 for the champion); everything else is real play.
##   menu:      the House League, its Clubhouse board, and the Tournament Kit listed
##              but locked until the title;
##   Divisions: every Division's environment from the theme manifest, the HUD "Dn/8",
##              its rival's introduction (Surveyor, Proprietor and Old Lou recur), each
##              boss on its lane with that lane's surface, the Championship stage for
##              the final boss, and the music loop; every bank equals an independent
##              resolution under the rules in force (House Pins scores the rack as Wood);
##   route:     W20-13: the shop after Division 3's and 6's opener offers Safe Lane or High Stakes;
##              High Stakes raises the feature's target through a resume, adds its pay to
##              the feature's payout once, and shopping first would have been Safe Lane;
##   save:      the attempt is left and resumed in Division 5's opener shop;
##   title:     the League victory banks the title, the first clears of The Proprietor
##              and Old Lou (House Special and Wood Grain join the pool) and the
##              Tournament Kit, which the menu then offers; a new attempt with it starts
##              with four ball cards and $10.
## Run with --fixed-fps 60.
const AccessGraph = preload("res://src/career/unlock_graph.gd") # LEAGUE-ACCESS
const RivalRules = preload("res://src/rules/rival_rules.gd")
const Inventory = preload("res://src/rules/run_inventory.gd")
## Additions before multipliers (Charms resolve left to right): Trophy Case first.
const BUILD := ["charm.trophy_case", "charm.opening_act", "charm.finisher", "charm.turkey_club", "charm.house_special"]

var manifest: Dictionary = {}
var tag := "J22L01" # J22L02 (the Neon League) extends this journey

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--artifact-dir="): artifact_dir = arg.trim_prefix("--artifact-dir=")
	root.size = PORTRAIT
	manifest = JSON.parse_string(FileAccess.get_file_as_string("res://assets/leagues/house/manifest.json"))
	scene = load("res://src/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await _wait_for(func(): return scene.enter.has_focus(), "menu focus")
	_check(scene.content.id == "house" and scene.content.divisions.size() == 8 and scene.league.get_item_text(0) == "House League", "the menu offers the eight-Division House League")
	_check(scene.kit.item_count == 2 and scene.kit.get_item_text(0) == "House Kit" and scene.kit.is_item_disabled(1) and scene.kit.get_item_text(1).contains("Win the House League title"),
		"the Tournament Kit is listed but locked until the title")
	await _action("ui_accept")
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "aim", "throw lab ready")
	lab = scene.lab
	lab.trial_log_path = ""
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	_check(lab.league_theme != null and lab.league_theme.music != null and lab.league_theme.music.playing, "the League's music loop is playing")
	for division in range(1, 9):
		await _division(division)
	await _title()
	await _tournament()
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	# The audio thread releases a playing loop's playback only after a few frames.
	if lab.league_theme != null and lab.league_theme.music != null:
		lab.league_theme.music.stop()
	for i in 5: await process_frame
	if failures.is_empty(): print("ROGUEWOOD_J22L01_OK")
	quit(0 if failures.is_empty() else 1)

func _stage_id(division: int, championship: bool) -> String:
	for s in manifest.stages:
		if int(s.division) == division and bool(s.championship) == championship:
			return s.environment_id
	return ""

func _environment() -> String:
	var node: Node = lab._viewport.get_node_or_null("LeagueEnvironment")
	return node.get_meta("environment_id") if node != null else ""

func _lane_visual() -> String:
	var body: Node = lab.lane.get_node_or_null("Lane")
	if body == null: return ""
	for child in body.get_children():
		if child.has_meta("lane_visual"): return child.get_meta("lane_visual")
	return ""

func _division(division: int) -> void:
	var spec: Dictionary = lab.content.divisions[division - 1]
	for index in 3:
		var m: Dictionary = spec.matches[index]
		await _wait_for(func(): return lab.state in ["aim", "intro"], "Division %d %s" % [division, m.kind], ROLL_FRAMES)
		if lab.state == "intro":
			var rival: Dictionary = lab.division.rival()
			_check(lab.hud.intro_title.text.contains(rival.name), "Division %d: %s's introduction" % [division, rival.name])
			await _focus_accept(lab.hud.intro_button)
			await _aim()
		if division == 8 and m.kind == "opener": # ASTRA-ENDLESS: reaching Division 8 opens the Tour
			_check(scene._tour_unlocked(), "Entering Division 8 unlocks the Tour before the first throw")
			# LEAGUE-ACCESS (owner, 2026-12-22): Division 8 in a second of the first three
			# Leagues opens Royal, and the lab says so while aiming (J22L02 has the House
			# League's seeded); the first League's says nothing.
			var note := "Division 8 reached: The Royal League is open."
			if tag == "J22L02":
				await _wait_for(func(): return note in lab.toasts.texts(), "the Royal League's notice")
				_check(lab.status.text.contains(note) and note in lab.toasts.texts() and AccessGraph.league_access(scene.career_graph, scene.career, "league.royal").is_empty(),
					"the first roll in Neon's Division 8, with the House League's reached, opens Royal and a notice says so (%s)" % str(lab.toasts.texts()))
				await _capture("j22n_royal_open")
			elif tag == "J22L01":
				_check(not lab.status.text.contains(note) and not AccessGraph.league_access(scene.career_graph, scene.career, "league.royal").is_empty(),
					"the House League's Division 8 alone does not open Royal, and nothing says so")
		var boss: bool = m.kind == "boss"
		await _check_stage(division, m) # the Neon journey's waits a frame for the Charm rail
		if division == 2 and index == 0 and tag == "J22L01":
			await _charm_quick_view()
		await _play_match(division, m)
		if division == 1 and index == 0:
			await _seat_build()
		if division == 8 and boss:
			return
		if tag == "J22L01" and division == 6 and index == 0:
			lab.run.rack[5].mod = "pin_mod.spread" # fixture: a Spread with no neighbour yet, which the next shop asks about
		await _to_shop("Division %d %s" % [division, m.kind])
		var stakes: Dictionary = lab.division.spec.matches[1].get("high_stakes", {})
		_check(stakes.is_empty() == (division not in [3, 6]), "Division %d %s High Stakes" % [division, "has" if division in [3, 6] else "has no"])
		if division in [3, 6] and index == 0:
			await _high_stakes(division, stakes)
		elif division in [3, 6] and index == 1 and tag == "J22L01":
			_check(lab.division.results[-1].target == int(stakes.target) and lab.settlement.route_bonus == int(stakes.pay)
				and lab.settlement.payout == 3 + int(stakes.pay) + 2 - int(lab.division.results[-1].frames), "High Stakes adds its pay to the feature's payout, once")
			_check(lab.hud.info.text.contains("Feature 2/3 · Target %d" % int(stakes.target)), "the HUD names the feature with High Stakes' target (%s)" % lab.hud.info.text)
			_check(lab.shop_panel.summary.text.contains("High Stakes: $%d of the payout" % int(stakes.pay)) and lab.shop_panel.next_box.find_child("HighRoute", true, false) == null,
				"the slip names High Stakes' pay, and the boss has no route")
			await _tap(lab.shop_panel.details_button)
			await _both_ways("j22_route_payout_d%d" % division)
			await _tap(lab.shop_panel.details_button)
		if division == 5 and index == 0:
			await _save_and_resume()
		await _leave_shop()

## The stage a match is played on: environment, HUD, and a boss's lane and surface.
func _check_stage(division: int, m: Dictionary) -> void:
	var boss: bool = m.kind == "boss"
	var expected := _stage_id(division, boss and division == 8)
	_check(lab.division.division_number() == division and lab.hud.info.text.contains("D%d/8" % division) and _environment() == expected,
		"Division %d %s: HUD and environment %s (%s)" % [division, m.kind, expected, _environment()])
	# The owner's soundtrack (2026-11-16): the House track, and the Championship's own.
	var music: AudioStreamPlayer = lab.league_theme.music if lab.league_theme != null else null
	var track := "championship.ogg" if boss and division == 8 else "house.ogg"
	_check(music != null and music.playing and music.stream.resource_path.ends_with(track), "Division %d %s: the music is %s (%s)" % [division, m.kind, track, music.stream.resource_path if music else "none"])
	if boss:
		var lane: String = m.lane_condition
		_check(lab.lane.lane_condition == lane and _lane_visual() == "lane_visual." + lane and lab.division.rival().id == m.rival,
			"Division %d boss: %s on %s with its surface (%s)" % [division, m.rival, lane, _lane_visual()])

func _resumed_ok() -> bool:
	return lab.league_theme != null

## Throws until the match is won, checking every bank against the rules in force.
func _play_match(division: int, m: Dictionary) -> void:
	for frame in 2:
		var rules: Array = lab.active_rules()
		# E22-L03: what the rules change in the calculation (Dull Pins' halving) and what
		# resists or is mended under Rust, as the lab scores it.
		var context: Dictionary = RivalRules.frame_context(rules, lab.frame_context())
		var loadout: Dictionary = RivalRules.frame_loadout(rules, lab.run.loadout(), lab.run.item)
		var before: int = lab.history.size()
		await _throw(STRIKE)
		if await _second_roll():
			await _throw(STRIKE)
		var scored := await _scored()
		await _check_review_layout(division, frame)
		var built := Builder.build(loadout, lab.content.catalogue, lab.history.slice(before), {}, context)
		var banked: int = RivalRules.bank(rules, Rules.resolve(built.frame)).score if built.ok else -1
		print("%s D%d %s frame %d: %s banked=%d expected=%d score=%d/%d rules=%s" % [tag, division, m.kind, frame + 1, scored.result.category, scored.banked, banked,
			lab.division.match_score, lab.division.target(), str(rules)])
		_check(built.ok and scored.banked == banked, "D%d %s frame %d banks the independent resolution (%d vs %d)" % [division, m.kind, frame + 1, scored.banked, banked])
		if scored.match_over:
			_check(scored.match_won, "D%d %s is won (%d of %d)" % [division, m.kind, lab.division.match_score, lab.division.target()])
			return
		await _focus_accept(lab.next_rack)
	_check(false, "D%d %s did not finish in two frames" % [division, m.kind])

## UI-47 (owner, 2026-11-24): a tap on a Charm in the rail opens its quick view
## beside the rail; it never throws or moves the target, a tap on another Charm
## switches, the same Charm or any tap elsewhere closes it.
func _charm_quick_view() -> void:
	for i in 3: await process_frame
	var view: Control = lab.charm_view
	var rail: Control = lab.panels.charms
	var pieces: Array = (lab.panels._strip.get_children() if lab.panels._strip != null else []).filter(func(p): return p is Control and p.visible)
	_check(rail.visible and pieces.size() >= 3, "UI-47: the Charm rail shows the build (%d pieces)" % pieces.size())
	if pieces.size() < 3: return
	var target: float = lab.target_x
	var first: Control = pieces[1] # the first Charm (the kit leads the strip)
	await _touch(first.get_global_rect().get_center(), true)
	await _touch(first.get_global_rect().get_center(), false)
	var bubble: Control = view.bubble
	var expected: String = lab.run.charms[0].item_id
	var name: String = lab.run.item(expected).name
	_check(view.visible and view.item_id == expected and view.title.text == name and not view.body.text.is_empty() and view.kind.text.contains("Charm")
		and bubble.get_global_rect().end.x <= rail.get_global_rect().position.x and bubble.get_global_rect().position.x >= 0.0
		and bubble.get_global_rect().end.y <= lab.get_viewport_rect().size.y,
		"UI-47: a tap on %s opens its quick view beside the rail (%s: %s)" % [name, view.kind.text, view.body.text])
	_check(lab.state == "aim" and is_equal_approx(lab.target_x, target), "UI-47: the tap neither throws nor moves the target")
	await _capture("j22_charm_quick_view")
	var second: Control = pieces[2]
	await _touch(second.get_global_rect().get_center(), true)
	await _touch(second.get_global_rect().get_center(), false)
	_check(view.visible and view.item_id == lab.run.charms[1].item_id, "UI-47: a tap on another Charm switches to it (%s)" % view.item_id)
	await _touch(second.get_global_rect().get_center(), true)
	await _touch(second.get_global_rect().get_center(), false)
	_check(not view.visible, "UI-47: the same Charm again closes it")
	await _touch(first.get_global_rect().get_center(), true)
	await _touch(first.get_global_rect().get_center(), false)
	var lane_spot := Vector2(lab.size.x * 0.3, lab.size.y * 0.45)
	await _touch(lane_spot, true)
	await _touch(lane_spot, false)
	_check(not view.visible and lab.state == "aim" and is_equal_approx(lab.target_x, target), "UI-47: a tap on the lane only closes it")

## UI-49 (owner, 2026-11-24): in the frame review the rack stays in one place as the
## counters change, and its back row stays below the Charm notes above it.
var _rack_x := -1.0
var _review_captured := false

func _check_review_layout(division: int, frame: int) -> void:
	if tag != "J22L01" or not lab.score_panel.visible: return
	await process_frame
	var rack: Control = lab.score_panel.rack_view
	var x: float = rack.get_global_rect().get_center().x
	var notes: Control = lab.motion.house_counts.cards
	var top: float = rack.get_global_rect().end.y - 176.0 # the back row's highlight ring
	var note_bottom: float = notes.get_global_rect().end.y if notes.visible else -INF
	if _rack_x < 0.0: _rack_x = x
	# The owner (2026-11-24): the layout stays as it was; only the note moves up.
	var portrait: bool = lab.size.y > lab.size.x
	var height_kept: bool = is_equal_approx(rack.size.y, 160.0 if portrait else 190.0)
	_check(absf(x - _rack_x) < 1.0 and top >= note_bottom - 1.0 and height_kept,
		"UI-49: D%d frame %d: the rack holds its place (%.0f vs %.0f) and height (%.0f), and its back row clears the Charm notes (%.0f vs %.0f)" % [division, frame + 1, x, _rack_x, rack.size.y, top, note_bottom])
	# UI-50 (owner, 2026-11-24): the Charm notes are centred in the panel.
	var row: ScrollContainer = lab.score_panel.notes_scroll
	if notes.visible:
		var strip: Control = lab.score_panel.notes
		_check(row.visible and absf(strip.get_global_rect().get_center().x - row.get_global_rect().get_center().x) < 1.5
			and absf(row.get_global_rect().get_center().x - lab.score_panel.get_global_rect().get_center().x) < 2.0,
			"UI-50: D%d frame %d: the Charm notes are centred (%.0f, row %.0f, panel %.0f)" % [division, frame + 1,
			strip.get_global_rect().get_center().x, row.get_global_rect().get_center().x, lab.score_panel.get_global_rect().get_center().x])
	if notes.visible and not _review_captured:
		_review_captured = true
		await _capture("j22_frame_review")
		await _notes_overflow(x)

## UI-50: more notes than fit scroll sideways inside the panel; the rack stays put.
func _notes_overflow(rack_x: float) -> void:
	var panel = lab.score_panel
	var rack_y: float = panel.rack_view.get_global_rect().position.y
	var extra: Array = []
	for i in 4:
		var note := PanelContainer.new()
		note.name = "OverflowNote%d" % i
		note.custom_minimum_size = Vector2(150, 48)
		panel.add_note(note)
		extra.append(note)
	for i in 3: await process_frame
	var row: ScrollContainer = panel.notes_scroll
	var bar := row.get_h_scroll_bar()
	var inside: bool = panel.get_global_rect().grow(1.0).encloses(row.get_global_rect())
	_check(inside and panel.notes.size.x > row.size.x and bar.max_value > bar.page and absf(panel.rack_view.get_global_rect().get_center().x - rack_x) < 1.0
		and absf(panel.rack_view.get_global_rect().position.y - rack_y) < 0.5 and panel.notes_beyond() == [false, true],
		"UI-50: overflowing notes scroll within the panel (row %.0f px, notes %.0f px, inside %s), the rack holds still, and the right edge shows more" % [row.size.x, panel.notes.size.x, inside])
	row.scroll_horizontal = int(bar.max_value)
	await process_frame
	_check(row.scroll_horizontal > 0 and panel.notes_beyond() == [true, false], "UI-50: the notes row scrolls, and its edges show which side has more")
	await _capture("j22_notes_overflow")
	row.scroll_horizontal = 0
	for note in extra: note.queue_free()
	await process_frame

func _second_roll() -> bool:
	await _wait_for(func(): return lab.state == "scoring" or (lab.state == "aim" and lab.lane.state == "ready"), "roll 2 or scoring", ROLL_FRAMES)
	return lab.state == "aim"

func _seat_build() -> void:
	for id in BUILD:
		lab.run.place(id, 0, "charm:new")
	for position in range(1, 11):
		lab.run.rack[position] = Inventory._entry("pin.ruby", 0)
	print("%s fixture: seated %s and a Ruby rack through the inventory API" % [tag, str(BUILD)])

## W20-13: the lane is picked before the shop opens (owner, 2026-12-22): High Stakes in the
## House journey, kept through a resume; Safe Lane in the other Leagues'.
func _high_stakes(division: int, stakes: Dictionary) -> void:
	var normal := int(lab.division.spec.matches[1].target)
	var board: Control = lab.get_node_or_null("EndlessBoard")
	_check(board != null and _veiled() and lab._choice.is_empty(), "%s: the lane alone is asked for, over a shop that can't be read or used" % tag)
	if board == null:
		return
	var words: Array = board.find_children("*", "Label", true, false).map(func(l): return l.text)
	var safe: Button = board.find_child("SafeRoute", true, false)
	var high: Button = board.find_child("HighRoute", true, false)
	_check(["Division %d Feature" % division, str(normal), str(int(stakes.target)), "$3", "$%d" % (3 + int(stakes.pay)), "A missed target ends the run."].all(func(w): return w in words)
		and safe.text == "Safe Lane" and high.text == "High Stakes", "%s: both lanes with their targets and pay: %s" % [tag, str(words)])
	await _both_ways("j22_routes_d%d" % division)
	if tag == "J22L01":
		await _resume_shop(division)
		_check(lab.get_node_or_null("EndlessBoard") != null and _veiled() and lab.division.active.feature_route == "pending", "a resume asks for the lane again")
	board = lab.get_node("EndlessBoard")
	var money: int = lab.run.money
	# Nothing in the shop answers behind the pane: a tap where Next Match is, or the arrow keys.
	await _tap(lab.shop_panel.continue_button)
	board.find_child("HighRoute", true, false).grab_focus()
	for i in 3: await _action("ui_down")
	_check(lab.state == "shop" and lab.division.active.feature_route == "pending" and lab.shop_panel.continue_button.get_focus_mode_with_override() == Control.FOCUS_NONE
		and board.is_ancestor_of(root.gui_get_focus_owner()), "%s: the shop behind the pane takes no tap and no focus" % tag)
	await _tap(board.find_child("SafeRoute" if tag != "J22L01" else "HighRoute", true, false))
	await _wait_for(func(): return not _veiled(), "the shop opens after the pick")
	if tag == "J22L01" and division == 6:
		_check(lab._choice.get("kind", "") == "link" and lab.shop_panel.choice_sheet.visible, "the Spread's neighbour is asked for after the lane")
		await _tap(lab.shop_panel.cancel_choice)
		lab.run.rack[5].mod = "" # fixture cleanup, saved for the resume below
		lab._checkpoint("shop")
	await _wait_for(func(): return lab.shop_panel.continue_button.has_focus(), "Next Match has the focus once the shop is open")
	var wanted := normal if tag != "J22L01" else int(stakes.target)
	_check(lab.division.active.feature_route == ("safe" if tag != "J22L01" else "high") and lab.division.upcoming().match.target == wanted and lab.run.money == money
		and lab.get_node_or_null("EndlessBoard") == null and lab.shop_panel.next_box.find_child("NextRoute", true, false) != null, "%s: the pick sets the next target, pays nothing yet, and the Next line names it" % tag)
	if tag != "J22L01":
		return
	await _both_ways("j22_high_stakes_d%d" % division)
	await _resume_shop(division)
	_check(lab.division.upcoming().match.target == wanted and lab.get_node_or_null("EndlessBoard") == null and not _veiled(), "a resume keeps High Stakes and does not ask again")

func _veiled() -> bool:
	return lab.shop_panel.visible and lab.shop_panel.find_child("Veil", true, false).visible

func _both_ways(shot: String) -> void:
	for i in 32: await process_frame # the offer cards settle
	await _capture(shot)
	root.size = Vector2i(1280, 720)
	for i in 12: await process_frame
	await _capture(shot + "_landscape")
	root.size = PORTRAIT
	for i in 12: await process_frame

func _save_and_resume() -> void:
	await _resume_shop(5)

func _resume_shop(division: int) -> void:
	var money: int = lab.run.money
	await _focus_accept(scene.back)
	# UI-46 (owner, 2026-11-23): leaving mid-run from the menu has no slow fade; only
	# League's End and the awards fade to the Clubhouse.
	_check(not scene.transition_playing() and not scene.exiting and scene.screen == "menu", "UI-46: the menu's Clubhouse goes there at once, without the fade")
	await _wait_for(func(): return scene.screen == "menu" and scene.continue_button.visible and scene.continue_button.has_focus(), "Continue Attempt offered")
	await _action("ui_accept")
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "shop", "the attempt resumes in Division %d's shop" % division)
	lab = scene.lab
	lab.trial_log_path = ""
	_check(lab.division.division_number() == division and lab.run.money == money and lab.run.charms.size() == BUILD.size() and _resumed_ok(),
		"the resumed attempt is in Division %d with its build and theme" % division)

func _title() -> void:
	_check(lab.division.outcome == "won" and lab.next_rack.text == "Division Result", "the House champion is beaten: the League is won")
	await _capture("j22_champion")
	await _focus_accept(lab.next_rack)
	await _wait_for(func(): return lab.hud.result.visible, "victory screen")
	var career: Dictionary = scene.career
	_check(lab.hud.result_title.text.contains("House League cleared") and lab.hud.result_body.text.contains("D8 Boss"), "the victory lists the League's Divisions")
	_check(["rival.surveyor", "rival.custodian", "rival.proprietor", "rival.old_lou", "rival.custodian_champion"].all(func(r): return career.first_clears.has(r)),
		"all five House rivals are first clears")
	_check(["gate.proprietor_cleared", "gate.old_lou_cleared", "gate.house_champion"].all(func(g): return g in career.unlocked)
		and int(career.championships.get("league.house", {}).get("wins", 0)) == 1, "the rival rewards and the title are in the Career")
	# UI-40 (owner, 2026-11-23): the sheet keeps the outcome, tiles and matches, and
	# shows the Career as a bar of rivals defeated; what was kept moves to the awards.
	var view: Control = lab.hud.result_view
	var headings: Array = view.find_children("ResultHeading", "", true, false).map(func(h): return h.text)
	var rivals: Dictionary = lab._rivals_defeated()
	var bar: Control = view.find_child("ResultRivals", true, false)
	var kept: Dictionary = lab._pending_awards.get("awards", {}).get("kept", {})
	var kept_items: Array = kept.get("items", []).map(func(i): return i.id)
	var opened: Array = kept.get("opened", []).map(func(o): return "%s:%s" % [o.kind, o.name])
	_check(view.find_children("ResultHighlight", "", true, false).is_empty() and "Goals" not in headings and "Kept" not in headings and "Rewards" not in headings
		and bar != null and int(rivals.progress) >= 5 and bar.get_child(2).text == "%d/%d" % [int(rivals.progress), int(rivals.threshold)]
		and not lab.hud.result_body.text.contains("Rule in force"),
		"UI-40: the sheet has no Kept or Goals, and a bar of rivals defeated (%s, headings %s)" % [str(rivals), str(headings)])
	# UI-44: what the run opened, as pieces for the award page: the items that join
	# the pool, the kit the title opens and the League. LEAGUE-ACCESS (owner, 2026-12-22):
	# "One title ... unlocks Royal", so the House title opens it.
	_check(["charm.house_special", "charm.wood_grain"].all(func(i): return i in kept_items) and "league:Royal League" in opened and "kit:Tournament Kit" in opened,
		"UI-44: the awards will show the unlocked items, the Tournament Kit and the Royal League (%s, %s)" % [str(kept_items), str(opened)])
	# UI-A9-H live (owner, 2026-11-24: enable the celebrations once viable): real
	# strikes and the champion's defeat play the House manifest's own scenes.
	var played: Array = lab.alley_screen.played
	var strikes: Array = lab.league_theme.celebrations("strike")
	var champion: Array = lab.league_theme.celebrations("boss_defeated", "rival.custodian_champion")
	_check(strikes.size() == 5 and champion.size() == 2 and played.any(func(p): return p.event == "strike" and p.path in strikes)
		and played.any(func(p): return p.event == "boss_defeated" and p.path in champion),
		"UI-A9-H: real House strikes and the champion's defeat play the manifest's celebrations (%s)" % str(played.map(func(p): return "%s:%s" % [p.event, String(p.path).get_file()]).slice(-4)))
	await _capture("j22_title")

func _tournament() -> void:
	var kept: Dictionary = lab._pending_awards.get("awards", {}).get("kept", {})
	await _focus_accept(lab.hud.menu_button)
	# UI-40: the award page lists what the run kept, above the goals.
	var ceremony = lab.award_ceremony
	await _wait_for(func(): return ceremony.visible and ceremony.playing, "the award ceremony", 120)
	await _focus_accept(ceremony.skip_button)
	await _wait_for(func(): return ceremony.step == "done" and not ceremony.continue_button.disabled, "Skip shows the awards summary", 120)
	# UI-44 (owner, 2026-11-23: "thematically appropriate for this page--not just a
	# wall of text"): a gold banner, a framed tile with art for each unlocked item,
	# a badge for each League or kit opened, and the goals as velvet award cards.
	var tiles: Array = ceremony.goals_box.find_children("KeptItem_*", "", true, false)
	var badges: Array = ceremony.goals_box.find_children("KeptOpened_*", "", true, false)
	var header = ceremony.goals_box.find_child("KeptHeader", true, false)
	_check(header != null and header.get_child(0).text == "NEW IN THE SHOP" and tiles.size() == kept.items.size() and badges.size() == kept.opened.size()
		and tiles.all(func(t): return t.find_child("Art", true, false).texture != null) and ceremony.goals_box.find_children("KeptLine*", "", true, false).is_empty(),
		"UI-44: the award page shows %d item tiles with art and %d badges, not lines of text (header %s, kept %d/%d, missing art %s)" % [tiles.size(), badges.size(),
			str(header.get_child(0).text) if header != null else "none", kept.items.size(), kept.opened.size(),
			str(tiles.filter(func(t): return t.find_child("Art", true, false).texture == null).map(func(t): return t.name))])
	# UI-45 (owner, 2026-11-23: "a clear divide/border instead of a hidden scrollable
	# section ... one scrollable row for mobile"): a bordered panel, its pieces in one
	# row that scrolls sideways, under a gold rule below the shelf.
	var row: Control = ceremony.goals_box.find_child("KeptItems", true, false)
	var pieces: Array = row.get_children() if row != null else []
	var panel = ceremony.goals_box.get_node_or_null("KeptPanel")
	_check(panel != null and panel.get_theme_stylebox("panel").border_width_top > 0 and row is HBoxContainer and pieces.size() == tiles.size() + badges.size()
		and ceremony.kept_scroll.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_AUTO and ceremony.kept_scroll.get_h_scroll_bar().max_value > ceremony.kept_scroll.size.x
		and ceremony.summary.get_node_or_null("SummaryRule") != null and panel.get_global_rect().size.y < 320.0,
		"UI-45: New in the Shop is a bordered panel with one sideways row (%d pieces, %.0f px wide in %.0f, panel %.0f px tall)" % [pieces.size(), ceremony.kept_scroll.get_h_scroll_bar().max_value, ceremony.kept_scroll.size.x, panel.get_global_rect().size.y if panel != null else 0.0])
	var goal_rows: Array = ceremony.goals_box.get_children().filter(func(n): return String(n.name).begins_with("Goal_"))
	_check(ceremony.awards.get("goals", []).is_empty() or ceremony.goals_box.get_node_or_null("GoalsHeader") is Control and ceremony.goals_box.get_node("GoalsHeader").get_child(0).text == "GOALS"
		and goal_rows.all(func(r): return r.get_theme_stylebox("panel").bg_color == ceremony.VELVET), "UI-44: the goals sit under their own banner, as velvet award cards (%d)" % goal_rows.size())
	await _capture("j22_awards_kept")
	ceremony.goals_scroll.scroll_vertical = int(ceremony.goals_scroll.get_v_scroll_bar().max_value)
	for i in 3: await process_frame
	await _capture("j22_awards_kept_end")
	await _focus_accept(ceremony.continue_button)
	await _wait_for(func(): return scene.screen == "menu", "back to the menu", 400)
	await _to_lanes()
	_check(not scene.kit.is_item_disabled(1) and scene.kit.get_item_text(1) == "Tournament Kit", "the title opens the Tournament Kit")
	scene.kit.grab_focus()
	await _action("ui_accept")
	await _action("ui_down")
	await _action("ui_accept")
	_check(scene.kit.selected == 1, "the Tournament Kit is chosen")
	await _focus_accept(scene.enter)
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "aim", "attempt 2 with the Tournament Kit")
	lab = scene.lab
	_check(lab.run.cards.size() == 4 and lab.run.money == 10 and scene.session.kit_id == "kit.tournament", "it starts with four ball cards and $10")
	_check(["gate.proprietor_cleared", "gate.old_lou_cleared"].all(func(g): return g in lab.shop.unlocked), "House Special and Wood Grain join this attempt's pool")
	await _capture("j22_tournament")

func _capture(label: String) -> void:
	print("%s %s lab=%s division=%d money=%d env=%s" % [tag, label, lab.state, lab.division.division_number(), lab.run.money, _environment()])
	if artifact_dir.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(artifact_dir.path_join(label + ".png")) != OK:
		_check(false, "Cannot capture " + label)

## CASE-INSTALL: the awards that bring the trophy case end on the Trophies page; the next
## run starts from Lanes, with the case left waiting.
func _to_lanes() -> void:
	var club = scene.clubhouse
	_check(club.current_tab == ("trophies" if club.case_waiting() else "board"), "the awards end where the case is, or on Lanes (%s)" % club.current_tab)
	await _focus_accept(club.tab_buttons.board)
	_check(club.current_tab == "board" and scene.enter.is_visible_in_tree(), "Lanes opens for the next run")
