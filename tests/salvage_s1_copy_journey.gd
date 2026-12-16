extends "res://tests/salvage_c23_journey.gd"
## Logged Charm pairs; real input and independent score/pay resolution.
const CASES := [
	{"key":"multiplier", "target":"charm.finisher", "op":"multiply_mult", "amount":3}, # Finisher ×3 since W19-12b
	{"key":"payout", "target":"charm.tip_jar", "op":"payout", "amount":1},
	{"key":"zero", "target":"charm.last_stand", "op":"", "amount":0},
	{"key":"missing", "target":"", "op":"", "amount":0},
]
var current := {}
var captured := false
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
	_check(lab.content.id == "salvage_c20", "C20 fixture loaded")
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	lab.settings_panel.use_practice() # logged fixture: keep three control throws in one match
	await _focus_accept(lab.settings_panel.close)
	await _focus_accept(scene.resume)

	for fixture in CASES:
		current = fixture
		captured = false
		lab.run.charms = [{"item_id":"charm.carbon_copy", "paid":10, "mod":"", "mod_paid":0, "growth":0}]
		if not current.target.is_empty():
			lab.run.charms.append({"item_id":current.target, "paid":0, "mod":"", "mod_paid":0, "growth":0})
		print("JAVS1COPY fixture: Carbon Copy -> %s (%s)" % [current.target, current.key])
		lab._new_roll(false)
		await _aim()
		for i in 12: await process_frame
		var art = lab.motion.abilities.salvage_s1
		_check(art.copy_target == current.target, "native Copy target: " + current.key)
		_check(art.copy_path.is_empty() == current.target.is_empty(), "native link follows right neighbour: " + current.key)
		var source = lab.motion.equipment_art.get_node("charm_carbon_copy")
		var name: String = lab.run.item(current.target).get("name", "")
		_check(source.tooltip_text == ("No Charm to the right" if current.target.is_empty() else "Copy of " + name), "native target tooltip")
		var start: int = lab.motion.abilities.history.size()
		var frame := await _rule_frame([LEAVE, CLEANUP] if current.key == "payout" else [STRIKE, CLEANUP], [0.0, 0.0], current.key)
		var copies: Array = lab.motion.abilities.history.slice(start).filter(func(e): return e.id == "charm.carbon_copy")
		if current.amount > 0:
			_check(captured and copies.any(func(e): return e.details.get("copy_of", "") == current.target and e.details.get("op", "") == current.op and e.details.get("amount", 0) == current.amount), "exact copied paid event: " + current.key)
			_check(lab.scored_frames[-1].steps.any(func(step): return String(step.text).contains("Copy of " + name)), "native score log names copied Charm")
		else:
			_check(copies.is_empty(), "no success cue or sound for " + current.key)
			await _capture("s1_copy_" + current.key)
		if current.key != "missing":
			if frame.match_over:
				await _to_shop("copy cases")
				await _leave_shop()
			else: await _focus_accept(lab.next_rack)
			await _aim()
	if failures.is_empty(): print("ROGUEWOOD_SALVAGE_S1_COPY_OK")
	quit(0 if failures.is_empty() else 1)

func _scored() -> Dictionary:
	await _wait_for(func(): return lab.state == "scoring", "score reveal", ROLL_FRAMES)
	for tick in ROLL_FRAMES * 4:
		OS.delay_msec(16)
		var glyph = lab.motion.abilities.glyph
		if current.amount > 0 and not captured and glyph.style != null and glyph.style.item_id == "charm.carbon_copy" and glyph.age < glyph.style.duration:
			_check(glyph.details.get("copy_of", "") == current.target and glyph.details.get("op", "") == current.op and glyph.details.get("amount", 0) == current.amount, "visible copied cue identity/op/amount")
			captured = true
			await _capture("s1_copy_" + current.key)
		if lab.state == "frame_done": return lab.scored_frames[-1]
		await process_frame
	_check(false, "score reveal finishes")
	return lab.scored_frames[-1]
