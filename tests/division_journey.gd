extends SceneTree
## J06 Division journey (E09), driven through the real game with touch and keyboard:
## - attempt 1: the boss and its rule are previewed from the first frame and in every
##   shop; the opener and feature end early once their targets are crossed (and pay
##   the unused-frame bonus); the rival's introduction is skipped; its reactions
##   never block a throw; Clean Sweep banks an open frame as 0 and the boss is lost;
##   the result shows the unmet score and the rule; Retry starts attempt 2;
## - attempt 2: the shortened introduction advances on its own; two strikes defeat
##   The Custodian, and the first-clear reward is banked at once;
## - attempt 3: the reward survives (the shop pool is unlocked), an opener loss keeps
##   the Career record, and Clubhouse returns to the menu.
## Shots are the deterministic J03 assist throws. Run with --fixed-fps 60.
const Economy = preload("res://src/rules/economy.gd")
const RivalRules = preload("res://src/rules/rival_rules.gd")
const ROLL_FRAMES := 1800
const PORTRAIT := Vector2i(450, 800)
const STRIKE := [0.1, 0.0, 0.7]
const LEAVE := [-0.4, 0.0, 0.6]
const GUTTER := [0.8, 2.0, 0.6]
var failures: Array[String] = []
var artifact_dir := ""
var scene: Control
var lab: Control

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
		printerr("FAIL: " + label)

func _wait_for(predicate: Callable, label: String, frames: int = 240) -> bool:
	for i in frames:
		if predicate.call():
			return true
		await process_frame
	if predicate.call():
		return true
	_check(false, "Timeout: " + label)
	return false

func _capture(label: String) -> void:
	print("J06 %s attempt=%d lab=%s match=%s score=%d hud=%s" % [label, scene.session.get("attempt", 0), lab.state,
		lab.division.current().id, lab.division.match_score, lab.hud.info.text])
	if artifact_dir.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(artifact_dir.path_join(label + ".png")) != OK:
		_check(false, "Cannot capture " + label)

func _action(action: String, times: int = 1) -> void:
	for i in times:
		for pressed in [true, false]:
			var event := InputEventAction.new()
			event.action = action
			event.pressed = pressed
			Input.parse_input_event(event)
			await process_frame

## UI-5: what a player does first to reach a control that sits behind another:
## open the session menu or the shop's Sell sheet, or close a sheet that is in the way.
func _reach(control: Control) -> void:
	if scene == null: return
	if scene.session_menu.is_ancestor_of(control) and not scene.session_menu.visible:
		scene.menu_button.grab_focus()
		await _action("ui_accept")
	# Play notes (2026-12-18): Throw Settings and Graphics sit on the menu's Game
	# Settings page, as in the Clubhouse; a player taps through to them and back.
	if scene.settings_list.is_ancestor_of(control) and not scene.settings_list.visible:
		scene.settings_entry.grab_focus()
		await _action("ui_accept")
	elif scene.menu_list.is_ancestor_of(control) and scene.settings_list.visible:
		scene.settings_back.grab_focus()
		await _action("ui_accept")
	var shop: Control = scene.lab.shop_panel if scene.lab != null else null
	if shop == null or not shop.is_visible_in_tree(): return
	if shop.sell_sheet.is_ancestor_of(control):
		if not shop.sell_sheet.visible:
			shop.sell_open.grab_focus()
			await _action("ui_accept")
			await process_frame
	elif shop.sell_sheet.visible and not shop.sell_confirm_sheet.is_ancestor_of(control):
		shop.sell_close.grab_focus()
		await _action("ui_accept")
	if shop.offer_sheet.visible and not shop.offer_sheet.is_ancestor_of(control):
		shop.offer_back.grab_focus()
		await _action("ui_accept")

## UI-5b: a tapped offer opens large; a player then presses Buy (or Back when it
## cannot be bought).
func _confirm(control) -> void: # untyped: a pressed row may already be freed
	if scene == null or scene.lab == null or not is_instance_valid(control): return
	var shop: Control = scene.lab.shop_panel
	if shop.offer_sheet.visible and control in shop.offer_buttons:
		(shop.offer_back if shop.buy_button.disabled else shop.buy_button).grab_focus()
		await _action("ui_accept")
	# UI-12: a tap on a placement or Sell tile selects it; its Confirm finishes the tap.
	var pending: Button = shop.pending_confirm(control)
	if pending != null:
		pending.grab_focus()
		await _action("ui_accept")

## UI-29: from a result sheet to the next run. With awards waiting the sheet offers
## only Continue (the awards, then the Clubhouse), and Enter League starts the run.
func _new_run_from_result() -> void:
	if lab.hud.retry_button.visible:
		await _focus_accept(lab.hud.retry_button)
		return
	await _focus_accept(lab.hud.menu_button)
	await _through_awards()
	await _wait_for(func(): return scene.screen == "menu" and scene.lab == null, "the awards end in the Clubhouse", 400)
	await _focus_accept(scene.enter)

## UI-25: leaving a result sheet plays the run's waiting award ceremony first; a
## journey that is not about it goes through as a player can (Skip, then Continue).
func _through_awards() -> void:
	for i in 4: await process_frame
	if lab == null or not is_instance_valid(lab): return
	var ceremony = lab.get("award_ceremony")
	if ceremony == null or not ceremony.visible or not ceremony.playing: return
	await _focus_accept(ceremony.skip_button)
	await _wait_for(func(): return ceremony.step == "done" and not ceremony.continue_button.disabled, "Skip shows the awards summary", 120)
	await _focus_accept(ceremony.continue_button)

func _focus_accept(control: Control) -> void:
	await _reach(control)
	control.grab_focus()
	await _action("ui_accept")
	await _confirm(control)

func _tap(control: Control) -> void:
	# A player scrolls a control into view before tapping it (UI-3's portrait shop
	# scrolls under its pinned actions).
	await _reach(control)
	var scroll: Node = control.get_parent()
	while scroll != null and not (scroll is ScrollContainer): scroll = scroll.get_parent()
	if scroll != null and not (scroll as Control).get_global_rect().encloses(control.get_global_rect()):
		(scroll as ScrollContainer).ensure_control_visible(control)
		await process_frame
		await process_frame
	var at := root.get_screen_transform() * control.get_global_rect().get_center()
	for pressed in [true, false]:
		var event := InputEventScreenTouch.new()
		event.index = 0
		event.position = at
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame
	await _confirm(control)

func _slide(slider: HSlider, value: float) -> void:
	slider.grab_focus()
	var steps := roundi((value - slider.value) / slider.step)
	await _action("ui_right" if steps > 0 else "ui_left", absi(steps))

const CHIP_W := 150.0

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--artifact-dir="): artifact_dir = arg.trim_prefix("--artifact-dir=")
	root.size = PORTRAIT
	scene = load("res://src/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await _wait_for(func(): return scene.enter.has_focus(), "menu focus")
	await _action("ui_accept")
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "aim", "throw lab ready")
	lab = scene.lab
	lab.trial_log_path = ""
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	_check(not lab.division.practice and lab.settings.assist, "a Division attempt with assist controls")
	await _first_attempt()
	await _second_attempt()
	await _third_attempt()
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if not failures.is_empty() and lab != null: await _capture("failure")
	if failures.is_empty(): print("ROGUEWOOD_J06_OK")
	quit(0 if failures.is_empty() else 1)

func _aim() -> void:
	await _wait_for(func(): return (lab.state == "aim" and lab.lane.state == "ready") or (lab.state == "intro" and lab.hud.intro.visible), "aim", ROLL_FRAMES)
	if lab.state == "intro":
		# UI-8: a boss introduction waits for the player, who presses Begin.
		await _focus_accept(lab.hud.intro_button)
		await _wait_for(func(): return lab.state == "aim" and lab.lane.state == "ready", "aim after the introduction", ROLL_FRAMES)

func _throw(shot: Array) -> Dictionary:
	await _aim()
	var panel: Control = lab.assist_panel
	await _slide(panel.position_slider, shot[0])
	await _slide(panel.aim_slider, shot[1])
	await _slide(panel.power_slider, shot[2])
	await _slide(panel.spin_slider, 0.0)
	var count: int = lab.history.size()
	await _focus_accept(panel.throw_button)
	_check(lab.state == "rolling", "Throw commits")
	await _wait_for(func(): return lab.history.size() == count + 1, "roll settles", ROLL_FRAMES)
	return lab.history[-1]

## Waits for scoring, skips the reveal, returns the scored record.
func _scored() -> Dictionary:
	await _wait_for(func(): return lab.state == "scoring", "scoring", ROLL_FRAMES)
	await _focus_accept(lab.score_panel)
	await _wait_for(func(): return lab.state == "frame_done", "frame done", ROLL_FRAMES)
	return lab.scored_frames[-1]

## Plays the strike that ends an opener or feature early, then visits the shop.
func _win_early(kind: String, target: int, preview_contains: Array) -> void:
	_check(lab.division.current().kind == kind and lab.division.target() == target and lab.hud.info.text.contains("Target %d" % target), "%s posts target %d" % [kind, target])
	await _throw(STRIKE)
	var scored := await _scored()
	_check(scored.match_over and scored.match_won and lab.division.results[-1].frames == 1, "%s won in one frame" % kind)
	_check(lab.next_rack.text == "Collect & Shop" and lab.division.frames_left() == 1, "the crossing frame ends the match")
	var held: int = lab.run.money
	await _focus_accept(lab.next_rack)
	await _wait_for(func(): return lab.state == "shop", "%s shop" % kind)
	_check(lab.settlement.payout == Economy.MATCH_PAYOUT + Economy.UNUSED_FRAME_BONUS and lab.settlement.interest == Economy.interest(held), "an early win pays the unused-frame bonus ($%d)" % lab.settlement.payout)
	for text in preview_contains:
		_check(lab.shop_panel.preview.text.contains(text), "shop previews: " + text)
	await process_frame
	var shop_rect: Rect2 = lab.shop_panel.get_global_rect()
	_check(shop_rect.position.x >= 0.0 and shop_rect.end.x <= lab.size.x + 0.5 and lab.shop_panel.continue_button.get_global_rect().end.x <= shop_rect.end.x,
		"the shop and its pinned actions fit the phone's width (%s in %s)" % [str(shop_rect), str(lab.size)])

## W19-13d: the Breakdown's parts sit inside the sheet, none clipped or cut short.
func _breakdown_fits(page: Control, mode: String) -> void:
	var sheet: Rect2 = lab.hud.result.get_global_rect()
	var parts: Array = [page.find_child("BreakdownHead", true, false), page.find_child("Gains", true, false), page.find_child("BackToResults", true, false)]
	_check(parts.all(func(c): return c != null and sheet.encloses(c.get_global_rect())),
		"W19-13d: the Breakdown's head, gains and Back fit the sheet in " + mode)
	var names: Array = page.find_children("Source", "Label", true, false)
	_check(not names.is_empty() and names.all(func(l): return l.get_visible_line_count() == 1 and l.size.x >= l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x - 0.5),
		"W19-13d: every gain's name shows whole in " + mode)

func _first_attempt() -> void:
	# The boss, its rule and its reward are inspectable from the first frame.
	_check(lab.hud.badge.visible and lab.hud.badge.text.contains("The Custodian") and not lab.hud.rule_panel.visible, "the boss badge shows from the start")
	await _tap(lab.hud.badge)
	_check(lab.hud.rule_panel.visible and lab.hud.rule_text.text.contains("Clean Sweep") and lab.hud.rule_text.text.contains("target 800")
		and lab.hud.rule_text.text.contains("First clear"), "the badge opens the rival's rule, target and reward")
	_check(lab.state == "aim" and lab.history.is_empty(), "inspecting the rule throws nothing")
	_check(lab.assist_panel.visible and not (lab.prompt.visible and lab.assist_panel.get_global_rect().intersects(lab.prompt.get_global_rect())),
		"the assist panel never covers the prompt")
	await _capture("preview")
	await _tap(lab.hud.badge)
	_check(not lab.hud.rule_panel.visible, "the rule panel closes")
	await _win_early("opener", 300, ["Next: Feature — target 500", "Boss later: The Custodian"])
	await _capture("shop_preview")
	await _focus_accept(lab.shop_panel.continue_button)
	await _wait_for(func(): return lab.state == "aim", "feature starts", ROLL_FRAMES)
	await _win_early("feature", 500, ["Next: Boss — target 800", "The Custodian: Clean Sweep", "First clear:"])
	await _focus_accept(lab.shop_panel.continue_button)
	# The rival's entrance: modal, skippable.
	await _wait_for(func(): return lab.state == "intro" and lab.hud.intro.visible, "boss introduction")
	_check(lab.hud.intro_title.text.contains("The Custodian") and lab.hud.intro_body.text.contains("Posted target 800") and lab.hud.intro_body.text.contains("Clean Sweep")
		and lab.hud.intro_body.text.contains(lab.division.rival().intro), "the introduction names the rival, target, rule and reward")
	_check(lab.hud.reduced_motion and is_equal_approx(lab.hud.intro.modulate.a, 1.0), "reduced motion: the introduction appears without a fade")
	# UI-9 (owner's play notes, 2026-11-15): the introduction reads as parts, and the
	# rival's story waits behind "Scouting report".
	var hud = lab.hud
	_check(not hud.intro_body.visible and hud.intro_kicker.text.begins_with("BOSS MATCH") and hud.intro_title.text == "The Custodian"
		and hud.intro_quote.visible and hud.intro_quote_text.text == "“%s”" % hud.intro_line and _says(lab.division.rival(), "entrance", hud.intro_line), "the kicker, the name and the rival's line in a bubble")
	var rule_card: Control = hud.intro_rules.get_child(0) if hud.intro_rules.get_child_count() == 1 else null
	_check(rule_card != null and rule_card.find_child("RuleName", true, false).text == "Clean Sweep" and rule_card.find_child("RuleEffect", true, false).text.contains("open frames"),
		"one card for Clean Sweep: its name and what it does")
	var facts: Array = hud.intro_facts.get_children().map(func(f): return f.find_child("Value", true, false).text)
	_check(facts.size() >= 2 and facts[0] == "800" and facts[1] == str(lab.division.frames_per_match()), "the match's figures: target 800 and its frames (%s)" % str(facts))
	_check(hud.intro_reward_text.text.begins_with("First clear:") and not hud.intro_story.visible and hud.intro_story_button.visible, "the reward shows; the story waits")
	await _focus_accept(hud.intro_story_button)
	_check(hud.intro_story.visible and hud.intro_story.text == lab.division.rival().intro, "Scouting report opens the rival's story")
	await _focus_accept(hud.intro_story_button)
	_check(not hud.intro_story.visible, "and closes it")
	await _capture("intro")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim" and not lab.hud.intro.visible, "intro skipped")
	_check(lab.hud.reaction.visible and _says(lab.division.rival(), "entrance", lab.hud.last_line), "the rival's entrance reaction")
	# Reactions are visual only and sit clear of the ball and the rack.
	var bubble: Rect2 = lab.hud.reaction.get_global_rect()
	var head_pin: Vector2 = lab.get_global_transform() * lab.screen_point(Vector3(0.0, 0.0, -18.288))
	_check(lab.hud.reaction.mouse_filter == Control.MOUSE_FILTER_IGNORE and not bubble.has_point(lab.ball_screen_position()) and not bubble.has_point(head_pin),
		"the reaction takes no input and covers neither the ball nor the rack")
	_check(lab.hud.badge.text.contains("Clean Sweep") and lab.hud.info.text.contains("The Custodian · Boss 3/3 · Target 800"), "the boss HUD shows rival, target and rule badge")
	await _capture("boss")
	await _throw(STRIKE) # thrown while the reaction is on screen
	var first := await _scored()
	_check(first.banked == 600 and not first.match_over and lab.division.target() == 800, "a clean boss strike banks in full (BAL-1: 600); the target stays 800")
	await _focus_accept(lab.next_rack)
	var leave := await _throw(LEAVE)
	_check(not leave.knockdown_log.standing.is_empty(), "the leave leaves pins")
	await _aim()
	await _throw(GUTTER)
	var open := await _scored()
	var lines: Array = lab.score_panel.log_list.get_children().map(func(c): return c.text)
	_check(open.result.category == "open" and open.result.score > 0 and open.banked == 0 and lines.any(func(l): return l.contains("Clean Sweep: An open frame banks nothing")),
		"Clean Sweep banks the open frame as 0 and says so")
	_check(open.match_over and not open.match_won and lab.division.outcome == "lost" and lab.next_rack.text == "See Result", "600 of 800: the boss is lost")
	_check(_says(lab.division.rival(), "victorious", lab.hud.last_line), "the rival reacts to winning")
	await _focus_accept(lab.next_rack)
	await _wait_for(func(): return lab.hud.result.visible, "result screen")
	_check(lab.hud.result_title.text.contains("Boss lost") and lab.hud.result_body.text.contains("Scored 600 of the 800 target")
		and not lab.hud.result_body.text.contains("Rule in force"), "the loss shows the unmet score, without the rule (UI-40)")
	_check(scene.career.first_clears.is_empty() and scene.session.outcome == "lost", "no reward for a loss")
	# UI-11 (owner, 2026-11-16): a lost boss match ends on the rival's parting shot.
	var view: Control = lab.hud.result_view
	var headline: Label = view.find_child("ResultHeadline", true, false)
	var subtitle: Label = view.find_child("ResultSubtitle", true, false)
	_check(_says(lab.division.rival(), "victorious", headline.text.trim_prefix("“").trim_suffix("”")) and subtitle.text == "Boss Loss"
		and subtitle.get_theme_font_size("font_size") >= 36 and not headline.text.contains("Attempt over"),
		"the end screen leads with the rival's parting shot, then \"Boss Loss\" in large type (UI-56; %s / %s)" % [headline.text, subtitle.text])
	_check(lab.hud.result_portrait.custom_minimum_size.x >= (112.0 if lab.hud.size.x > lab.hud.size.y else 240.0), "UI-56: the rival's larger portrait")
	# UI-64 (owner, 2026-12-03): each match chip shows its frames' marks under the score.
	var down: int = 10 - leave.knockdown_log.standing.size() # the gutter ball added none
	var shown: Array = view.find_child("ResultMatches", true, false).find_children("FrameMarks", "", true, false).map(
		func(row): return row.get_children().map(func(c): return c.text))
	_check(shown == [["X"], ["X"], ["X", str(down)]], "the chips show each frame's mark: opener X, feature X, boss X then %d (%s)" % [down, str(shown)])
	# UI-65 (owner, 2026-12-04): the kinds read down the side, the Divisions across,
	# in a frame of their own; the scores are set larger.
	var frame: Control = view.find_child("ResultMatches", true, false)
	var kinds: Array = frame.find_child("MatchKinds", true, false).get_children().filter(func(c): return c is Label).map(func(l): return l.text)
	var grid: GridContainer = frame.find_child("MatchesGrid", true, false)
	var divisions: Array = grid.get_children().slice(0, grid.columns).map(func(l): return l.text)
	var score: Label = grid.get_child(grid.columns).get_child(0).get_child(0)
	_check(kinds == ["Opener", "Feature", "Boss"] and divisions.size() == 1 and frame.find_child("MatchesScroll", true, false).vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED
		and score.get_theme_font_size("font_size") >= 18, "UI-65: kinds down the side, Divisions across, larger scores (%s, %s)" % [str(kinds), str(divisions)])
	# UI-66 (owner, 2026-12-04): one Division does not span the frame; its chips widen to fill it.
	var scroller: Control = frame.find_child("MatchesScroll", true, false)
	_check(absf(score.get_parent().get_parent().size.x - scroller.size.x) <= 2.0 and scroller.size.x > CHIP_W + 40.0,
		"UI-66: the one column of chips fills the frame (%.0f of %.0f)" % [score.get_parent().get_parent().size.x, scroller.size.x])
	# UI-74 (owner, 2026-12-04): the kind names on a lighter column with a thin right line, level with their chips.
	var column: PanelContainer = frame.find_child("MatchKindsColumn", true, false)
	var column_style := column.get_theme_stylebox("panel") as StyleBoxFlat
	var frame_style := frame.get_theme_stylebox("panel") as StyleBoxFlat
	var first_kind: Control = frame.find_child("MatchKinds", true, false).get_child(1)
	var first_chip: Control = grid.get_child(grid.columns)
	_check(column_style != null and column_style.border_width_right == 1 and column_style.border_width_left == 0
		and column_style.bg_color.get_luminance() > frame_style.bg_color.get_luminance() and column.size.y >= scroller.size.y - 1.0
		and absf(first_kind.get_global_rect().get_center().y - first_chip.get_global_rect().get_center().y) <= 2.0,
		"UI-74: the kinds' column is lighter, with a right line, its names level with the chips")
	await _capture("lost")
	# W19-13d (Astra's P2 recap): the Total tile opens the Breakdown. The three strikes
	# count, the Clean Sweep open frame contributes nothing.
	var breakdown: Button = view.find_child("Breakdown", true, false)
	var stats: Control = view.find_child("ResultStats", true, false)
	_check(breakdown != null and stats.get_child(0) == breakdown and breakdown.find_child("Value", true, false).text == "1800"
		and stats.get_children().all(func(t): return absf(t.size.y - breakdown.size.y) < 0.5 and absf(t.size.x - breakdown.size.x) < 1.0),
		"W19-13d: the Total tile opens the Breakdown, as tall as the other tiles")
	await _focus_accept(breakdown)
	var page: Control = lab.hud.result.get_node("RunBreakdown")
	_check(page.is_visible_in_tree() and not view.is_visible_in_tree()
		and page.find_child("BreakdownTotal", true, false).text == "1800" and page.find_child("TotalUnit", true, false).text == "PTS"
		and page.find_child("Gain1", true, false).find_child("Gain", true, false).text == "+1200"
		and page.find_child("Gain1", true, false).find_child("Source", true, false).text == "Wood",
		"Result details attribute the three strikes' Wood gains and exclude the voided open frame")
	_breakdown_fits(page, "portrait")
	await _capture("breakdown")
	root.size = Vector2i(800, 450)
	for i in 6: await process_frame
	_breakdown_fits(page, "landscape")
	await _capture("breakdown_landscape")
	await _focus_accept(page.find_child("BackToResults", true, false))
	_check(view.is_visible_in_tree() and breakdown.has_focus(), "Back restores the League result")
	root.size = PORTRAIT
	for i in 6: await process_frame
	var old_id: int = lab.get_instance_id() # never capture the freed lab itself
	await _new_run_from_result()
	await _wait_for(func(): return scene.lab != null and scene.lab.get_instance_id() != old_id and scene.lab.state == "aim", "retry starts a new attempt")
	lab = scene.lab
	_check(scene.session.attempt == 2 and lab.attempt == 2 and lab.total_score == 0 and lab.run.money == Economy.STARTING_MONEY and lab.division.current().kind == "opener",
		"Retry begins attempt 2 from the opener")
	_check(lab.settings.assist and not lab.division.practice, "settings carry into the retry")

func _second_attempt() -> void:
	await _win_early("opener", 300, ["Next: Feature"])
	await _focus_accept(lab.shop_panel.continue_button)
	await _wait_for(func(): return lab.state == "aim", "feature starts", ROLL_FRAMES)
	await _win_early("feature", 500, ["The Custodian"])
	await _focus_accept(lab.shop_panel.continue_button)
	await _wait_for(func(): return lab.state == "intro", "boss introduction again")
	_check(not lab.hud.intro_body.text.contains(lab.division.rival().intro), "a repeat introduction is shortened")
	# UI-8: the introduction waits for the player (it used to advance on its own).
	for i in 420: await process_frame
	_check(lab.state == "intro" and lab.hud.intro.visible, "seven seconds later the introduction is still up, waiting for the player")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim" and not lab.hud.intro.visible, "the button starts the boss match", 300)
	await _throw(STRIKE)
	await _scored()
	await _focus_accept(lab.next_rack)
	await _throw(STRIKE)
	var win := await _scored()
	_check(win.match_over and win.match_won and lab.division.outcome == "won" and lab.division.match_score == 1200 and lab.next_rack.text == "Division Result", "two clean strikes (1200) defeat the boss")
	_check(_says(lab.division.rival(), "defeated", lab.hud.last_line), "the rival concedes")
	await _focus_accept(lab.next_rack)
	await _wait_for(func(): return lab.hud.result.visible, "victory screen")
	_check(lab.hud.result_title.text.contains("The Custodian defeated") and lab.hud.result_body.text.contains("First clear: Lab Lead"), "victory banks the first-clear reward")
	_check(scene.career.first_clears.has("rival.lab_custodian") and "gate.lab_rival" in scene.career.unlocked and scene.session.outcome == "won", "the reward is in the Career record at once")
	await _capture("won")
	var old_id: int = lab.get_instance_id() # never capture the freed lab itself
	await _new_run_from_result()
	await _wait_for(func(): return scene.lab != null and scene.lab.get_instance_id() != old_id and scene.lab.state == "aim", "a new attempt")
	lab = scene.lab

func _third_attempt() -> void:
	_check(lab.career_attempt == 3 and "gate.lab_rival" in lab.shop.unlocked and lab.hud.rule_text.text.contains("Reward already earned in an earlier run."), "the first clear carries into the next attempt")
	for frame in 2:
		await _throw(LEAVE)
		await _aim()
		await _throw(GUTTER)
		await _scored()
		if frame == 0:
			_check(lab.next_rack.text == "Next Rack", "a short opener continues")
			await _focus_accept(lab.next_rack)
	_check(lab.division.outcome == "lost" and lab.division.results[0].score == 140, "two open frames lose the opener (140 of 300)")
	await _focus_accept(lab.next_rack)
	await _wait_for(func(): return lab.hud.result.visible, "loss screen")
	var opener_head: Label = lab.hud.result_view.find_child("ResultHeadline", true, false)
	_check(opener_head != null and opener_head.text == "League's End", "UI-11: a loss with no rival reads League's End (%s)" % (opener_head.text if opener_head else ""))
	_check(lab.hud.result_body.text.contains("Career progress kept: 1 rival(s) cleared") and scene.career.first_clears.has("rival.lab_custodian"), "a later loss keeps the first clear")
	await _capture("lost_again")
	await _focus_accept(lab.hud.menu_button)
	await _through_awards()
	await _wait_for(func(): return scene.screen == "menu" and scene.lab == null, "Clubhouse returns to the menu", 400)
	_check(scene.career.first_clears.has("rival.lab_custodian"), "the Career record outlives the session")
	lab = null

## The rival said `line`, one of its lines for `mood` (the library, owner 2026-11-19),
## and the reaction bubble shows it.
func _says(rival: Dictionary, mood: String, line: String) -> bool:
	return not line.is_empty() and line in preload("res://src/presentation/rival_lines.gd").candidates(rival, mood)
