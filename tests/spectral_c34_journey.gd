extends "res://tests/royal_c29_journey.gd"
## J03C34 (E18-C34, W19-3, the rules and lanes of E17-L05): the Spectral League's three
## boss rules and two lanes in the real game, on the C34 fixture League
## (--content=spectral_c34: the production catalogue, ten Wood pins, a deck of two Echo
## Balls, three Divisions with low targets). Real input throughout, apart from one
## logged fixture step that seats two Patient Investors before the Winter Widow.
##   Division 1, Hush (Silence) on the Mirror Line: the introduction and status name
##            the rule and the lane, which wears its code-drawn mirror line; an Echo
##            Ball's strike crosses the line and its retrigger does nothing, and the
##            log says so.
##   Division 2, the Winter Widow (Charm Freeze) on the Ghost Line: the match's first
##            roll has no previous line; it leaves one (a sample a foot, 20 to 45 ft)
##            that the next roll's lane carries and draws, and the same line is
##            followed; the leftmost Patient Investor does nothing (the log names it)
##            and does not grow at match end, while the second grows.
##   Division 3, the Wisp (Fading) on the Mirror Line: a strike's pins, all down on
##            roll 1, add half their Value, and the log says so.
## G13: the Mirror Line's back lane is silvered, and the crossing flashes the lane: a
## soft glow under Reduced Motion (the Hush), a bright flash gone in half a second with
## it off (the Wisp, after the real settings turn it off), each on this lane's own copy
## of the finish.
## Every bank equals an independent resolution. Run with --fixed-fps 60.
var crossed := false # the rolling lane's Mirror Line turned the ball (seen during the roll)
## G13: the crossing flash as the watcher saw it: flashes counted by the game, the
## first frame's value, the brightest, and the value 80 frames on (-1: not seen).
var flash := {}
var flash_capture := "" # a capture taken in the flash (rendered runs)
var watching := false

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
	_check(lab.content.id == "spectral_c34", "the C34 fixture League is loaded")
	_check(lab.lane.lane_condition in ["lane.house", "lane_condition.house_oil"] and lab.lane.rules.is_empty(), "an opener plays House Oil")
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	await _hush()
	await _widow()
	await _wisp()
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if failures.is_empty(): print("ROGUEWOOD_J03C34_OK")
	quit(0 if failures.is_empty() else 1)

func _hush() -> void:
	await _to_boss("Division 1")
	_check(lab.hud.intro_body.text.contains("Silence"), "Hush's introduction names Silence")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "Hush's match ready")
	await _wait_for(func(): return lab.status.text.contains("\nLane: "), "Hush's status")
	_check(lab.division.rules() == ["boss_rule.silence"] and lab.lane.lane_condition == Lane.MIRROR, "Hush: Silence on the Mirror Line")
	_check(_lane_visual() == "lane_visual.lane_condition.mirror", "the lane wears the Mirror Line's code-drawn finish (%s)" % _lane_visual())
	_check(lab.status.text.contains("Silence") and lab.status.text.contains("Lane: Mirror Line"), "the status names the rule and the lane: %s" % lab.status.text)
	await _capture("c34_silence")
	_check(await _arm("ball.echo"), "an Echo Ball card arms from the hand")
	var frame := await _spectral_frame(STRIKE, "Hush, an Echo strike")
	var steps: Array = lab.scored_frames[-1].steps
	_check(crossed, "the ball crossed the Mirror Line at 42 ft, which turned its spin")
	await _wait_for(func(): return not watching, "the flash watched")
	_check(_silvered() and flash.count == 1 and flash.first < 0.1 and flash.peak > 0.2 and flash.peak < 0.32 and flash.end == 0.0 and _shared_flash() == 0.0,
		"under Reduced Motion the crossing glows softly on this lane's copy of the silvered finish: %s" % str(flash))
	var loud: Dictionary = _unruled(frame.reports)
	_check(frame.result.category == "strike" and frame.reports[0].roll_result.ball_id == "ball.echo" and steps.any(func(s): return String(s.text) == "Silence: 1 retrigger did nothing")
		and float(loud.get("pin_value", 0)) - float(frame.result.pin_value) == 10.0,
		"the Echo's retrigger did nothing (Value %s, %s without the rule), and the log says so" % [str(frame.result.pin_value), str(loud.get("pin_value"))])
	await _spectral_win("Hush", frame)

func _widow() -> void:
	await _to_boss("Division 2")
	_check(lab.hud.intro_body.text.contains("Charm Freeze"), "the Winter Widow's introduction names Charm Freeze")
	# Fixture (logged): two Patient Investors, as if bought, to see the leftmost frozen.
	for i in 2:
		lab.run.charms.append(Inventory._entry("charm.patient_investor", 0))
	print("J03C34 fixture: two Patient Investors seated before the Winter Widow")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "the Widow's match ready")
	await _wait_for(func(): return lab.status.text.contains("\nLane: "), "the Widow's status")
	_check(lab.division.rules() == ["boss_rule.charm_freeze"] and lab.lane.lane_condition == Lane.GHOST_LINE, "the Winter Widow: Charm Freeze on the Ghost Line")
	_check(_lane_visual() == "lane_visual.lane_condition.ghost_line", "the lane wears the Ghost Line's code-drawn finish (%s)" % _lane_visual())
	_check(lab.status.text.contains("Charm Freeze") and lab.status.text.contains("Lane: Ghost Line"), "the status names the rule and the lane: %s" % lab.status.text)
	_check(lab.ghost_path.is_empty() and lab.lane.ghost_path.is_empty() and _ghost_count() == 0, "the match's first roll has no previous line")
	await _capture("c34_charm_freeze")
	var first := await _spectral_frame(STRIKE, "the Widow, first roll")
	_check(lab.ghost_path.size() == Lane.ghost_samples() and first.reports[0].get("ghost_path", []) == lab.ghost_path,
		"the first roll leaves its line, a sample a foot from 20 to 45 ft (%d)" % lab.ghost_path.size())
	_check(lab.scored_frames[-1].steps.any(func(s): return String(s.text) == "Charm Freeze: Patient Investor, the leftmost Charm, did nothing"), "the log names the frozen Charm")
	var line: Array = lab.ghost_path.duplicate()
	await _focus_accept(lab.next_rack)
	await _aim()
	_check(lab.lane.ghost_path == line and _ghost_count() == line.size(), "the next roll's lane carries the previous line and draws it (%d)" % _ghost_count())
	var second := await _spectral_frame(STRIKE, "the Widow, second roll")
	var apart := 0.0
	for i in mini(line.size(), lab.ghost_path.size()):
		apart = maxf(apart, absf(float(line[i]) - float(lab.ghost_path[i])))
	_check(lab.ghost_path.size() == line.size() and apart < 0.02, "the same line is followed (%.4f m apart at most)" % apart)
	await _spectral_win("the Winter Widow", second, true)

func _wisp() -> void:
	await _to_boss("Division 3")
	_check(lab.hud.intro_body.text.contains("Fading"), "the Wisp's introduction names Fading")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "the Wisp's match ready")
	await _wait_for(func(): return lab.status.text.contains("\nLane: "), "the Wisp's status")
	_check(lab.division.rules() == ["boss_rule.fading"] and lab.lane.lane_condition == Lane.MIRROR, "the Wisp: Fading on the Mirror Line")
	_check(lab.status.text.contains("Fading") and lab.status.text.contains("Lane: Mirror Line"), "the status names the rule and the lane: %s" % lab.status.text)
	await _capture("c34_fading")
	await _focus_accept(scene.options) # Reduced Motion off, through the real settings
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	_check(not lab.settings.reduced_motion and not lab.settings.reduced_flash, "Reduced Motion is off for the Wisp")
	flash_capture = "c34_mirror_flash"
	var frame := await _spectral_frame(STRIKE, "the Wisp strike")
	await _wait_for(func(): return not watching, "the flash watched")
	_check(crossed and flash.count == 1 and flash.first > 0.8 and flash.end == 0.0 and _shared_flash() == 0.0,
		"the crossing flashes the lane silver and the flash is gone in half a second: %s" % str(flash))
	var steps: Array = lab.scored_frames[-1].steps
	var bright: Dictionary = _unruled(frame.reports)
	_check(frame.result.category == "strike" and float(bright.get("pin_value", 0)) - float(frame.result.pin_value) == 50.0
		and steps.filter(func(s): return String(s.text).ends_with("(Fading: Half of 10, rounded down)")).size() == 10,
		"every pin of the strike added half its 10 (Value %s, %s without the rule), and the log says so" % [str(frame.result.pin_value), str(bright.get("pin_value"))])
	await _spectral_win("the Wisp", frame)

## One frame: a throw (a clean-up roll only when the frame asks for one), watching the
## rolling lane for the Mirror Line's turn, then the bank against an independent
## resolution.
func _spectral_frame(shot: Array, label: String) -> Dictionary:
	await _aim()
	crossed = false
	_watch_mirror(lab.lane)
	return await _royal_frame([shot], label)

func _watch_mirror(world: Node) -> void:
	watching = true
	var flashes: int = lab.mirror_flashes
	flash = {"count": 0, "first": -1.0, "peak": -1.0, "end": -1.0}
	while is_instance_valid(world) and not bool(world.get("_mirrored")) and world.get("state") != "finished":
		await physics_frame
	crossed = crossed or (is_instance_valid(world) and bool(world.get("_mirrored")))
	if crossed and is_instance_valid(world):
		flash.count = lab.mirror_flashes - flashes
		for i in 80:
			await process_frame
			if not is_instance_valid(world): break
			var now := _mirror_flash(world)
			if i == 0: flash.first = now
			flash.peak = maxf(flash.peak, now)
			flash.end = now
			if i == 1 and not flash_capture.is_empty():
				await _capture(flash_capture)
				flash_capture = ""
	watching = false

## G13: the crossing flash on the lane's Mirror Line finish now (-1 with none).
func _mirror_flash(world: Node) -> float:
	for child in world.get_node("Lane").get_children():
		if child is MeshInstance3D and child.material_override is ShaderMaterial and String(child.get_meta("lane_visual", "")) == "lane_visual.lane_condition.mirror":
			var v = child.material_override.get_shader_parameter("mirror_flash")
			return float(v) if v != null else 0.0
	return -1.0

## The shared Mirror Line finish never flashes (each lane flashes its own copy).
func _shared_flash() -> float:
	var v = load("res://assets/leagues/spectral/lane_visual.lane_condition.mirror.tres").get_shader_parameter("mirror_flash")
	return float(v) if v != null else 0.0

## The lane wears the Mirror Line's finish (its silvered back lane is in the captures).
func _silvered() -> bool:
	return _lane_visual() == "lane_visual.lane_condition.mirror" and _mirror_flash(lab.lane) >= 0.0

## Plays the match out with strikes, then (`growth`) checks at the shop that the frozen
## Patient Investor did not grow and the second did, and leaves.
func _spectral_win(label: String, last: Dictionary, growth: bool = false) -> void:
	while not bool(last.get("match_over", false)):
		await _focus_accept(lab.next_rack)
		last = await _spectral_frame(STRIKE, label + " frame")
	_check(lab.division.outcome != "lost", "%s is beaten" % label)
	await _focus_accept(lab.next_rack)
	if growth:
		await _wait_for(func(): return lab.state == "shop", label + " shop")
		var grown: Array = lab.run.charms.map(func(c): return int(c.get("growth", 0)))
		_check(grown == [0, 1], "at match end the frozen leftmost Patient Investor did not grow, the second did: %s" % str(grown))
	if lab.state == "shop":
		await _leave_shop()

## The same rolls resolved without the rival's rules (what the rule took away).
func _unruled(reports: Array) -> Dictionary:
	var built := Builder.build(lab.run.loadout(), lab.content.catalogue, reports, {}, lab.frame_context())
	return Rules.resolve(built.frame) if built.ok else {}

## The Ghost Line finish's drawn sample count on the lane (0 when none).
func _ghost_count() -> int:
	for child in lab.lane.get_node("Lane").get_children():
		if child is MeshInstance3D and child.material_override is ShaderMaterial and String(child.get_meta("lane_visual", "")) == "lane_visual.lane_condition.ghost_line":
			var count = child.material_override.get_shader_parameter("ghost_count")
			return int(count) if count != null else 0
	return 0

func _capture(label: String) -> void:
	print("J03C34 %s lab=%s rules=%s lane=%s score=%d" % [label, lab.state, str(lab.division.rules()), lab.lane.lane_condition, lab.division.match_score])
	if artifact_dir.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(artifact_dir.path_join(label + ".png")) != OK:
		_check(false, "Cannot capture " + label)
