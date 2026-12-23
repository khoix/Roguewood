extends "res://tests/anchor_puzzle_journey.gd"
## JPATTERN (W20-23..25, owner 2026-12-19: "If it's ready for play testing, make it
## playable now"). Pattern Recognition end to end in the real Clubhouse: the pattern
## page, a locked Phantom pattern, the rack builder (tray, a tapped spot, Fill Empty,
## Start), Diamond on a Wood rack solved with its recorded line in one frame (gold),
## a Broken try, then a frame whose rack carries into the next and a solve in frame 2.
## Keys and taps only; Assist's sliders for the recorded throws.
const DIAMOND := "puzzle.pattern.diamond"

func _throw_line(controls: Dictionary) -> Dictionary:
	await _wait_for(func(): return lab.state == "aim" and lab.lane.state == "ready", "aim before throw", ROLL_FRAMES)
	var panel: Control = lab.assist_panel
	await _slide(panel.position_slider, float(controls.start_x))
	await _slide(panel.aim_slider, float(controls.angle_deg))
	await _slide(panel.power_slider, float(controls.power))
	await _slide(panel.spin_slider, float(controls.spin))
	var count: int = lab.history.size()
	await _focus_accept(panel.throw_button)
	await _wait_for(func(): return lab.history.size() == count + 1, "roll settles", ROLL_FRAMES)
	var report: Dictionary = lab.history[-1]
	print("JPATTERN roll standing=%s gutter=%s" % [str(report.knockdown_log.standing), str(report.knockdown_log.gutter)])
	return report

func _to_puzzle_card() -> void:
	var c = scene.carousel
	# ASTRA-ENDLESS: Endless Tour is one turn left of House, Puzzle Challenge two.
	c.grab_focus()
	for turn in 2:
		if scene.on_puzzle_card(): break
		await _action("ui_left")
		await _wait_for(func(): return not c.sliding(), "the carousel to settle")
	_check(scene.on_puzzle_card(), "the Puzzle Challenge card, two turns left of House")
	for i in 3: await process_frame

func _status() -> String:
	return "%s | %s" % [lab.puzzle._status.text, lab.puzzle._headline.text]

func _standing_now() -> Array:
	var up: Array = lab.rack.get("standing", []).map(func(e): return int(e.position))
	up.sort()
	return up

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--artifact-dir="): artifact_dir = arg.trim_prefix("--artifact-dir=")
	root.size = PORTRAIT
	scene = load("res://src/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(scene)
	await _wait_for(func(): return scene.enter.has_focus(), "menu focus")
	await _to_puzzle_card()
	await _focus_accept(scene.enter)
	var menu = scene.puzzle_menu
	await _focus_accept(menu.tiles_box.get_node("Type_pattern"))
	_check(menu.page == "pattern" and menu.tiles.size() == 20 and menu.selected.name == "Front Pair", "the pattern page opens on its easiest, Front Pair")
	# Play notes (owner, 2026-12-21): locked patterns at the bottom of the list...
	var order: Array = menu.tiles.map(func(t): return t.get_meta("entry").get("locked", false))
	_check(order.size() == 20 and order.slice(0, 16).all(func(x): return not x) and order.slice(16).all(func(x): return x),
		"Play notes: the four locked patterns close the list (%s)" % str(menu.tiles.map(func(t): return t.get_meta("entry").name).slice(14)))
	# ...and the twenty fit on the page, with no scrolling (owner, 2026-12-21).
	await process_frame
	var page: Rect2 = menu.get_global_rect()
	var last: Rect2 = menu.tiles[-1].get_global_rect()
	_check(page.encloses(last) and not last.intersects(menu.detail.get_global_rect()) and last.end.y <= menu.detail.get_global_rect().position.y + 1.0,
		"Play notes: all twenty patterns fit above the detail, unscrolled (%s)" % str(last))
	root.size = Vector2i(390, 844) # the owner's phone
	for i in 6: await process_frame
	last = menu.tiles[-1].get_global_rect()
	_check(menu.get_global_rect().encloses(last) and last.end.y <= menu.detail.get_global_rect().position.y + 1.0
		and menu.detail.get_global_rect().end.y <= menu.back_button.get_global_rect().position.y, "Play notes: on the owner's phone too (%s)" % str(last))
	var grid: Rect2 = menu.tiles_box.get_global_rect()
	_check(absf(grid.position.x - (menu.get_global_rect().end.x - grid.end.x)) <= 2.0, "Play notes: the patterns are centred on the page (%s)" % str(grid))
	await _capture("pattern_list_phone")
	root.size = PORTRAIT
	for i in 6: await process_frame
	# A locked pattern (the Phantom, before the Wisp) cannot be built.
	var arrow: Button = menu.tiles.filter(func(t): return t.get_meta("entry").name == "Arrowhead")[0]
	arrow.grab_focus()
	await process_frame
	_check(menu.play_button.disabled and menu.play_button.text == "Locked", "W20-24: Arrowhead stays locked without the Phantom")
	var tile: Button = menu.tiles.filter(func(t): return t.get_meta("entry").name == "Diamond")[0]
	await _tap(tile)
	await process_frame
	var pills: Array = menu.detail.find_child("Medals", true, false).get_children().map(func(p): return p.get_node("Text").text)
	_check(menu.selected.puzzle.id == DIAMOND and pills == ["Bronze · 4 frames", "Silver · 3 frames", "Gold · 2 frames"] and scene.puzzle_menu != null,
		"W20-23: Diamond shows its frame medals, and a tap only selects it (%s)" % str(pills))
	await _footer_row("the pattern page")
	await _capture_both("pattern_list")
	# The rack builder.
	await _focus_accept(menu.play_button)
	_check(menu.page == "build" and menu.title.text == "Diamond" and menu.tray_buttons.size() == 1 and menu.brush == "pin.wood"
		and menu.start_button.disabled and menu.start_button.text == "Start" and menu.fill_note.text == "10 Spots to Fill", "W20-24: Play opens the rack builder, its tray Wood alone, Start waiting for ten pins")
	await _footer_row("the build page")
	await _capture_both("build_empty")
	await _tap(menu.spot_buttons[5])
	_check(menu.built == {"5": "pin.wood"} and menu.fill_note.text == "9 Spots to Fill", "W20-24: a tapped spot takes the tray's pin (%s)" % str(menu.built))
	await _action("ui_cancel")
	_check(menu.page == "pattern" and menu.selected.get("puzzle", {}).get("id") == DIAMOND, "W20-24: Back from the builder returns to the patterns, on Diamond")
	await _focus_accept(menu.play_button)
	await _focus_accept(menu.detail.get_node("Tools/FillEmpty"))
	_check(menu.rack_full() and not menu.start_button.disabled and menu.start_button.text == "Start", "W20-24: Fill Empty fills the rack and Start opens")
	await _capture_both("build_full")
	await _focus_accept(menu.start_button)
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "aim" and not scene.loading_shown(), "the pattern puzzle starts", 600)
	lab = scene.lab
	_check(lab.league_theme.music.playing and lab.league_theme.music.stream.resource_path == "res://assets/audio/music/puzzle.ogg", "MUSIC-2: a pattern plays the puzzle track")
	lab.trial_log_path = ""
	var loadout: Dictionary = lab.run.loadout()
	_check(lab.puzzle != null and lab.puzzle.is_pattern() and loadout.pins.values().count("pin.wood") == 10 and loadout.charms.is_empty()
		and lab.division.frames_per_match() == 4 and lab.armed_ball_id() == "ball.house", "W20-23: Diamond plays on the built Wood rack, no Charms, House Ball, four frames")
	_check(lab.hud.title_label.text in ["Pattern Recognition · Diamond", "Diamond"] and _status() == "GOAL | DIAMOND" and lab.puzzle._record.text == "4",
		"W20-23: the bar names it, the pill gives the goal and the plate four frames (%s, %s, %s)" % [lab.hud.title_label.text, _status(), lab.puzzle._record.text])
	var room: Node3D = lab.league_theme.environment
	var sign: Array = [room.find_child("HouseTitle", false, false), room.find_child("DivisionTitle", false, false)]
	_check(sign[0] != null and sign[0].text == "PATTERN RECOGNITION" and sign[1].text == "DIAMOND" and sign[0].pixel_size < 0.0021,
		"Play notes: the lane's sign names the mode and the pattern, set to fit (%s)" % str(sign.map(func(l): return l.text if l else "")))
	await _show("pattern_aim", PORTRAIT)
	await _show("pattern_aim_phone", Vector2i(390, 844))
	await _show("pattern_aim_wide", LANDSCAPE)
	root.size = PORTRAIT
	var fading: Array = scene.find_children("*", "Control", true, false).filter(func(n): return n.get_script() == scene.LeagueLoading)
	await _wait_for(func(): return fading.all(func(n): return not is_instance_valid(n)), "the loading screen has faded", 300)
	await _focus_accept(scene.menu_button)
	await _focus_accept(scene.settings_entry)
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close)
	await _focus_accept(scene.resume)
	# The recorded line: roll 1 leaves more than the pattern, roll 2 solves it.
	var line: Array = lab.puzzle.puzzle.solution
	var first := await _throw_line(line[0])
	var after: Array = first.knockdown_log.standing.duplicate()
	after.sort()
	_check([1, 2, 3, 5].all(func(s): return s in after) and after.size() > 4, "W20-21: the line's first roll keeps the pattern and more (%s)" % str(after))
	await _wait_for(func(): return lab.state == "aim" and lab.roll_index == 2, "second roll", ROLL_FRAMES)
	_check(lab.puzzle.standing.size() == after.size() and _status() == "GOAL | DIAMOND", "W20-23: the map follows the pins standing")
	await _show("pattern_roll2", PORTRAIT)
	await _throw_line(line[1])
	await _wait_for(func(): return lab.state == "frame_done", "the solve", ROLL_FRAMES)
	var medal: Dictionary = scene.career.get("puzzles", {}).get(DIAMOND, {})
	_check(_status() == "SOLVED | GOLD" and lab.next_rack.text == "Retry" and medal.get("medal") == "gold" and lab.puzzle._record.text == "3",
		"W20-23: exactly the pattern standing solves it in frame 1, gold, kept in the Career (%s, %s)" % [_status(), str(medal)])
	await _retry_next_row("a solved pattern")
	await _show("pattern_solved", PORTRAIT)
	await _show("pattern_solved_wide", LANDSCAPE)
	root.size = PORTRAIT
	# Broken: a strike fells the pattern; the try ends at once.
	await _focus_accept(lab.next_rack)
	_check(lab.match_number == 2 and lab.match_frame == 1 and _standing_now().size() == 10 and lab.puzzle._record.text == "4", "W20-23: Retry rebuilds the same rack, four frames again")
	await _throw_line({"start_x": 0.1, "angle_deg": 0.0, "power": 0.7, "spin": 0.0})
	await _wait_for(func(): return lab.state == "frame_done", "the broken try", ROLL_FRAMES)
	_check(_status().begins_with("BROKEN | SPOT ") and lab.next_rack.text == "Retry" and lab.puzzle.hint_button.visible and lab.history[-1].roll_result.roll_index == 1,
		"W20-23: a pattern pin down breaks the try after that roll, and offers the hint (%s)" % _status())
	await _show("pattern_broken", PORTRAIT)
	await _show("pattern_broken_wide", LANDSCAPE)
	root.size = PORTRAIT
	# The rack carries: frame 1's leave (roll 1, then a gutter) is frame 2's rack.
	await _focus_accept(lab.next_rack)
	first = await _throw_line(line[0])
	await _wait_for(func(): return lab.state == "aim" and lab.roll_index == 2, "second roll again", ROLL_FRAMES)
	var gutter := await _throw_line({"start_x": 0.8, "angle_deg": 3.0, "power": 1.0, "spin": 0.0})
	_check(gutter.knockdown_log.gutter, "a gutter ball (%s)" % str(gutter.knockdown_log.standing))
	await _wait_for(func(): return lab.state == "frame_done", "frame 1 banks", ROLL_FRAMES)
	_check(lab.next_rack.text == "Next Rack" and not lab.division.match_over(), "W20-23: an unfinished pattern goes on to the next frame")
	await _focus_accept(lab.next_rack)
	await _wait_for(func(): return lab.state == "aim" and lab.roll_index == 1, "frame 2", ROLL_FRAMES)
	_check(_standing_now() == after and lab.match_frame == 2 and lab.puzzle._record.text == "3" and lab.hud.score_label.text == "Frame 2 / 4",
		"W20-23: frame 2 starts on frame 1's leave, not a fresh rack (%s, %s)" % [str(_standing_now()), lab.hud.score_label.text])
	await _show("pattern_frame2", PORTRAIT)
	await _throw_line(line[1])
	await _wait_for(func(): return lab.state == "frame_done", "the solve in frame 2", ROLL_FRAMES)
	_check(_status() == "SOLVED | GOLD" and lab.scored_frames[-1].title.begins_with("Frame 2"), "W20-23: solved in frame 2 of 4 is still gold (%s)" % _status())
	# Puzzle Select goes back to the patterns, on Diamond; the rack is remembered.
	await _focus_accept(scene.menu_button)
	await _focus_accept(scene.puzzle_select)
	await _wait_for(func(): return scene.puzzle_menu != null and scene.puzzle_menu.is_visible_in_tree(), "Puzzle Select opens the puzzles")
	menu = scene.puzzle_menu
	for i in 3: await process_frame
	_check(menu.page == "pattern" and menu.selected.get("puzzle", {}).get("id") == DIAMOND, "W20-24: Puzzle Select returns to the patterns, on Diamond")
	await _focus_accept(menu.play_button)
	_check(menu.page == "build" and menu.rack_full() and menu.built.values().all(func(p): return p == "pin.wood"), "W20-24: the builder keeps the last rack built")
	await _capture("puzzle_select_pattern")
	# Next (owner's play notes, 2026-12-21): from a finished Diamond, the next pattern's
	# builder, Center Line, its rack still to build.
	await _focus_accept(menu.start_button)
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "aim" and not scene.loading_shown(), "Diamond again", 600)
	lab = scene.lab
	lab.trial_log_path = ""
	await _throw_line({"start_x": 0.1, "angle_deg": 0.0, "power": 0.7, "spin": 0.0})
	await _wait_for(func(): return lab.state == "frame_done", "a broken Diamond", ROLL_FRAMES)
	_check(lab.next_puzzle.visible and lab.next_puzzle.text == "Next", "Play notes: a finished try offers Next beside Retry")
	await _focus_accept(lab.next_puzzle)
	await _wait_for(func(): return scene.puzzle_menu != null and scene.puzzle_menu.is_visible_in_tree() and scene.puzzle_menu.page == "build", "Next opens the next builder")
	menu = scene.puzzle_menu
	for i in 3: await process_frame
	_check(scene.lab == null and menu.title.text == "Center Line" and menu.building.get("id") == "puzzle.pattern.center_line",
		"Play notes: Next on Diamond opens Center Line's rack builder (%s)" % menu.title.text)
	await _action("ui_cancel")
	_check(menu.page == "pattern" and menu.selected.get("puzzle", {}).get("id") == "puzzle.pattern.center_line", "Play notes: Back from it lands on Center Line")
	if failures.is_empty(): print("ROGUEWOOD_JPATTERN_OK")
	quit(0 if failures.is_empty() else 1)

## Owner's play notes, 2026-12-21: Retry and Next on one row, equal halves, in
## portrait, on the owner's phone and in landscape.
func _retry_next_row(what: String) -> void:
	for size in [PORTRAIT, Vector2i(390, 844), LANDSCAPE]:
		root.size = size
		for i in 6: await process_frame
		var a: Rect2 = lab.next_rack.get_global_rect()
		var b: Rect2 = lab.next_puzzle.get_global_rect()
		_check(lab.next_rack.text == "Retry" and lab.next_puzzle.visible and lab.next_puzzle.text == "Next" and absf(a.position.y - b.position.y) < 1.0
			and absf(a.size.x - b.size.x) < 1.0 and a.end.x < b.position.x and lab.get_global_rect().encloses(b),
			"Play notes: %s shows Retry and Next side by side at %s (%s, %s)" % [what, str(size), str(a), str(b)])
	root.size = PORTRAIT
	for i in 3: await process_frame
