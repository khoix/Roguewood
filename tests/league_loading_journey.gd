extends "res://tests/slice_journey.gd"
## JLOAD (MUSIC-LOAD, W18-10): a League run starts behind its own loading screen while
## the stage is drawn and the League's track is fetched, as on the Web. Natively the
## tracks are in the game, so the journey plays the Web build's case: Soundtrack.as_web
## leaves the Web-only tracks out, the screen is asked for (`loading_always`), and the
## fetcher answers from the track files on disk (`fake`) or fails (offline).
##   1 the track arrives: Enter League shows the House screen over the run (input held,
##     the menu button hidden). On a slow network it waits, the stage drawn, while the
##     track comes (1.5 s; a League quip, never what it waits for: owner, 2026-12-09); it lifts once the stage has drawn
##     three frames, the track has arrived and 0.6 s have passed, with the House track
##     playing; the run then takes input. The Championship and Awards tracks follow;
##   2 offline: the track fails, and the screen offers
##     Play Now once the stage is drawn, waiting for the player; Play Now starts the run in silence, and the
##     track arriving later fades in (the run's mixer from 0 up);
##   3 a puzzle (MUSIC-2; owner, 2026-12-22: "puzzle should also preload during the game
##     loading screen and play then"): its screen waits for its own track, and only that
##     one is fetched; it lifts with the track playing, and Retry keeps it playing;
##   4 the Endless Tour (MUSIC-3; owner, 2026-12-22: "only play this during the endless
##     selection screen, and at half volume during the loading screens between legs, then
##     fading it out and letting the league music play"): its track is fetched while the
##     Clubhouse's plays on, then plays on the kit and route boards; at half on a leg's
##     loading screen, the League's silent under it; as the screen lifts it fades out and
##     the League's rises. Leg 2 the same. Leaving brings the Clubhouse's back;
##   5 rendered only: the screen of each live League, captured.
const Soundtrack = preload("res://src/presentation/soundtrack.gd")
const LeagueLoading = preload("res://src/presentation/league_loading.gd")

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--artifact-dir="): artifact_dir = arg.trim_prefix("--artifact-dir=")
	root.size = PORTRAIT
	Soundtrack.as_web = true
	Soundtrack.fetched.clear()
	scene = load("res://src/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await _wait_for(func(): return scene.screen == "menu", "menu")
	scene.loading_always = true
	_check(Soundtrack.remote("league.house") and not Soundtrack.remote("clubhouse"), "as on the Web, the League tracks are fetched and the Clubhouse's is in the game")
	await _arrives()
	await _offline()
	await _puzzle()
	await _endless()
	await _gallery()
	if lab != null and lab.league_theme != null and lab.league_theme.music != null: lab.league_theme.music.stop()
	for i in 4: await process_frame
	if failures.is_empty(): print("ROGUEWOOD_JLOAD_OK")
	quit(0 if failures.is_empty() else 1)

func _bytes() -> Dictionary:
	var out := {}
	for key in Soundtrack.WEB_ONLY:
		out[key] = FileAccess.get_file_as_bytes(Soundtrack.TRACKS[key])
	return out

func _arrives() -> void:
	scene.music_fetch.fake = _bytes()
	scene.music_fetch.hold = true # a slow network: the track is on its way
	await _focus_accept(scene.enter)
	lab = scene.lab
	_check(scene.loading_shown() and lab != null and lab.input_paused and not scene.menu_button.visible
		and scene.loading.mouse_filter == Control.MOUSE_FILTER_STOP and scene.loading.look == "house" and scene.loading.league_name == "House League"
		and scene.loading.room != null and scene.loading.trophy != null,
		"Enter League shows the House League's screen over the run, input held (%s)" % str(scene.loading_log))
	for i in 90: await process_frame # 1.5 s: the stage has drawn, the track is still coming
	_check(scene.loading_shown() and scene.loading_log.music == "fetching" and scene.loading.line in LeagueLoading.LINES.house and not scene.loading.play_button.visible
		and lab.input_paused and (lab.league_theme.music == null or not lab.league_theme.music.playing),
		"with the stage drawn, the screen waits for the track (%s)" % str(scene.loading_log))
	await _capture_screen("jload_house_loading")
	# Owner, 2026-12-10: "League loading screen just sits at halfway and never moves", and
	# "give 10 seconds for each quote". With the size unknown the ball keeps rolling; the
	# quote holds for 10 s; Play Now comes at 5 s.
	var early: float = scene.loading.progress
	var quote: String = scene.loading.line
	for i in 240: await process_frame # 5.5 s in all
	var later: float = scene.loading.progress
	_check(early > 0.5 and later > early + 0.1 and later < 0.96, "while the track comes the ball keeps rolling, short of the pin (%.2f, then %.2f)" % [early, later])
	_check(scene.loading.line == quote, "a quote stays for 10 s (%s)" % quote)
	_check(scene.loading.play_button.visible and scene.loading_shown(), "after 5 s Play Now is offered")
	for i in 300: await process_frame # 10.5 s in all
	_check(scene.loading.line != quote and scene.loading.line in LeagueLoading.LINES.house, "then the next quote (%s)" % scene.loading.line)
	var start := Time.get_ticks_msec()
	scene.music_fetch.release()
	await _wait_for(func(): return not scene.loading_shown(), "the screen lifts", 600)
	var log: Dictionary = scene.loading_log
	_check(log.revealed == "ready" and int(log.frames) >= scene.STAGE_FRAMES and float(log.seconds) >= scene.LOADING_MIN and log.music == "ready" and log.music_at_reveal,
		"it lifts once the stage has drawn, the track is in and %.1f s have passed (%s)" % [scene.LOADING_MIN, str(log)])
	_check(lab.league_theme.music != null and lab.league_theme.music.playing and lab.league_theme.music.stream == Soundtrack.fetched.get("league.house"),
		"the fetched House track is playing")
	_check(not lab.input_paused and scene.menu_button.visible and lab.state == "aim", "the run then takes input")
	await _wait_for(func(): return Soundtrack.fetched.has("championship") and Soundtrack.fetched.has("awards"), "the Championship and Awards tracks", 240)
	_check(Soundtrack.fetched.has("championship") and Soundtrack.fetched.has("awards"), "the Championship and Awards tracks follow in the background")
	print("JLOAD arrives: %s, %d ms" % [str(log), Time.get_ticks_msec() - start])
	await _capture_screen("jload_house_revealed")

func _offline() -> void:
	scene.exit_to_clubhouse()
	await _wait_for(func(): return scene.screen == "menu", "the Clubhouse")
	Soundtrack.fetched.clear()
	scene.music_fetch.state.clear()
	scene.music_fetch.fake = {} # every fetch fails
	await _focus_accept(scene.enter)
	lab = scene.lab
	await _wait_for(func(): return scene.loading_shown() and scene.loading.play_button.visible, "Play Now", 300)
	_check(scene.loading_shown() and scene.loading.play_button.visible and scene.loading_log.music == "failed" and scene.loading.line in LeagueLoading.LINES.house
		and (lab.league_theme.music == null or not lab.league_theme.music.playing),
		"offline: the screen offers Play Now, saying nothing of what it waits for (%s)" % str(scene.loading_log))
	for i in 90: await process_frame
	_check(scene.loading_shown() and scene.loading.play_button.visible and lab.input_paused, "without the music it waits for the player, never lifting on its own")
	await _capture_screen("jload_offline")
	scene.loading.play_button.grab_focus()
	await _action("ui_accept")
	await _wait_for(func(): return not scene.loading_shown(), "Play Now starts the run")
	_check(scene.loading_log.revealed == "play_now" and not lab.input_paused and (lab.league_theme.music == null or not lab.league_theme.music.playing),
		"Play Now starts the run in silence (%s)" % str(scene.loading_log))
	scene.music_fetch.fake = _bytes()
	scene.music_fetch.want("league.house", true)
	await _wait_for(func(): return lab.league_theme.music != null and lab.league_theme.music.playing, "the late track")
	var fade: float = lab.motion.sound.fade
	_check(lab.league_theme.music != null and lab.league_theme.music.playing and fade < 0.6, "the track arriving later fades in (mixer at %.2f)" % fade)
	for i in 30: await process_frame
	_check(lab.motion.sound.fade > fade, "and keeps rising (%.2f)" % lab.motion.sound.fade)

func _puzzle() -> void:
	scene.exit_to_clubhouse()
	await _wait_for(func(): return scene.screen == "menu", "the Clubhouse again")
	Soundtrack.fetched.clear()
	scene.music_fetch.state.clear()
	scene.music_fetch.fake = _bytes()
	scene.music_fetch.hold = true
	scene.start_puzzle("puzzle.lms.10")
	await _wait_for(func(): return scene.loading_shown(), "the puzzle's loading screen")
	lab = scene.lab
	for i in 90: await process_frame # 1.5 s, as for a League's
	_check(scene.loading_shown() and scene.loading.look == "puzzle" and scene.loading_log.league == "puzzle" and scene.loading_log.music == "fetching"
		and lab.input_paused and (lab.league_theme.music == null or not lab.league_theme.music.playing),
		"MUSIC-2: the puzzle's screen waits for the puzzle track (%s)" % str(scene.loading_log))
	scene.music_fetch.release()
	await _wait_for(func(): return not scene.loading_shown(), "the puzzle's screen lifts", 600)
	_check(scene.loading_log.revealed == "ready" and scene.loading_log.music_at_reveal, "MUSIC-2: it lifts with the music playing (%s)" % str(scene.loading_log))
	_check(lab.league_theme.music != null and lab.league_theme.music.playing and Soundtrack.fetched.has("puzzle") and lab.league_theme.music.stream == Soundtrack.fetched.get("puzzle"),
		"MUSIC-2: the fetched puzzle track plays")
	for i in 30: await process_frame
	_check(Soundtrack.fetched.keys() == ["puzzle"], "MUSIC-2: a puzzle fetches its own track only (%s)" % str(Soundtrack.fetched.keys()))
	var before: int = lab.get_instance_id()
	scene.retry_puzzle()
	await _wait_for(func(): return scene.lab != null and scene.lab.get_instance_id() != before and scene.lab.state == "aim", "Retry")
	lab = scene.lab
	_check(not scene.loading_shown() and lab.league_theme.music != null and lab.league_theme.music.playing and lab.league_theme.music.stream == Soundtrack.fetched.get("puzzle"),
		"MUSIC-2: Retry plays it again at once, with no loading screen")

func _press(prefix: String) -> void:
	for button in scene.get_node("EndlessBoard").find_children("*", "Button", true, false):
		if button.text.begins_with(prefix):
			await _focus_accept(button)
			return
	_check(false, "Missing button " + prefix)

## The Endless track's drawn level against the settings' (0 when it is not playing).
func _endless_heard() -> float:
	var player: AudioStreamPlayer = scene.endless_music
	if player == null or not player.playing: return 0.0
	return db_to_linear(player.volume_db - Soundtrack.level_db(scene.throw_settings))

func _endless_leg(name: String) -> void:
	await _wait_for(func(): return scene.loading_shown(), name + "'s loading screen")
	lab = scene.lab
	for i in 90: await process_frame # 1.5 s: the League's track is still coming
	_check(scene.loading_shown() and absf(_endless_heard() - 0.5) < 0.01, "MUSIC-3: %s's loading screen plays the Endless track at half (%.2f)" % [name, _endless_heard()])
	scene.music_fetch.release()
	await _wait_for(func(): return lab.league_theme.music != null and lab.league_theme.music.playing, name + "'s League track")
	if scene.loading_shown():
		await process_frame
		if scene.loading_shown(): _check(lab.motion.sound.fade < 0.01, "MUSIC-3: the League's track is silent under %s's screen (%.2f)" % [name, lab.motion.sound.fade])
	await _wait_for(func(): return not scene.loading_shown(), name + "'s screen lifts", 600)
	for i in 30: await process_frame
	var heard := _endless_heard()
	_check(heard > 0.01 and heard < 0.49 and lab.motion.sound.fade > 0.01 and lab.motion.sound.fade < 0.99,
		"MUSIC-3: %s's Endless track fades out as the League's rises (%.2f, %.2f)" % [name, heard, lab.motion.sound.fade])
	for i in 90: await process_frame
	_check(not scene.endless_music.playing and lab.motion.sound.fade > 0.99 and lab.league_theme.music.playing
		and lab.league_theme.music.stream == Soundtrack.fetched.get("league." + lab.content.id), "MUSIC-3: then %s has the League's track alone" % name)

func _endless() -> void:
	scene.exit_to_clubhouse()
	await _wait_for(func(): return scene.screen == "menu", "the Clubhouse before the Tour")
	Soundtrack.fetched.clear()
	scene.music_fetch.state.clear()
	scene.music_fetch.fake = _bytes()
	scene.music_fetch.hold = true
	scene.open_tour()
	for i in 10: await process_frame
	_check(scene.clubhouse_music.playing and _endless_heard() == 0.0 and not scene.music_fetch.state.has("endless"), "MUSIC-3: a locked Tour keeps the Clubhouse's music")
	await _press("Clubhouse")
	scene.career.records["league.house"] = {"best_division": 8}
	scene.open_tour()
	for i in 10: await process_frame
	_check(scene.clubhouse_music.playing and _endless_heard() == 0.0 and scene.music_fetch.state.get("endless") == "fetching", "MUSIC-3: the Clubhouse's music plays on while the Endless track comes")
	scene.music_fetch.release()
	await _wait_for(func(): return _endless_heard() > 0.99, "the Endless track", 120)
	_check(_endless_heard() > 0.99 and not scene.clubhouse_music.playing and scene.endless_music.stream == Soundtrack.fetched.get("endless"), "MUSIC-3: the Endless selection screen plays its own track")
	await _press("House")
	await process_frame
	_check(_endless_heard() > 0.99, "MUSIC-3: and the route board after it, without a break (%.2f)" % _endless_heard())
	scene.music_fetch.hold = true
	await _press("Safe Lane")
	await _endless_leg("leg 1")
	var Tour := preload("res://src/rules/endless_run.gd")
	Soundtrack.fetched.erase("league.house")
	for league in ["neon", "salvage"]: Soundtrack.fetched.erase("league." + league)
	scene.music_fetch.hold = true
	lab.tour_next.emit(Tour.offers(lab.tour, 0)[0], {"run": lab.run.to_dict(), "shop": lab.shop.to_dict()})
	for i in 3: await process_frame
	await _endless_leg("leg 2")
	_check(int(lab.tour.leg) == 2, "MUSIC-3: that was leg 2")
	scene.exit_to_clubhouse()
	await _wait_for(func(): return scene.screen == "menu", "the Clubhouse after the Tour")
	_check(scene.clubhouse_music.playing and _endless_heard() == 0.0, "MUSIC-3: leaving the Tour brings the Clubhouse's music back")
	scene.open_tour()
	await _wait_for(func(): return _endless_heard() > 0.99, "the Endless track again", 120)
	await _press("Clubhouse")
	_check(scene.clubhouse_music.playing, "MUSIC-3: so does leaving its board")
	for i in 120: await process_frame
	_check(_endless_heard() == 0.0 and scene.clubhouse_music.playing, "MUSIC-3: the Endless track has faded out")

func _gallery() -> void:
	if artifact_dir.is_empty() or DisplayServer.get_name() == "headless": return
	for look in ["neon", "salvage", "royal"]:
		var layer := CanvasLayer.new()
		layer.layer = 60
		root.add_child(layer)
		var screen := LeagueLoading.new()
		screen.look = look
		screen.league_name = "%s League" % look.capitalize()
		screen.room = scene._card_art("res://assets/leagues/%s/backdrop.league.%s.division_01.tres" % [look, look], scene.ROOM_SIDE)
		screen.trophy = scene._card_art("res://assets/clubhouse/trophy.%s.png" % look, scene.TROPHY_SIDE)
		screen.progress = 0.7
		layer.add_child(screen)
		for i in 40: await process_frame
		await _capture_screen("jload_%s_loading" % look)
		layer.queue_free()
		await process_frame

func _capture_screen(label: String) -> void:
	print("JLOAD %s loading=%s" % [label, str(scene.loading_log)])
	if artifact_dir.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(artifact_dir.path_join(label + ".png")) != OK:
		_check(false, "Cannot capture " + label)
