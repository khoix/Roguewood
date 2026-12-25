extends "res://tests/career_journey.gd"
## J11 Clubhouse (E16) through the real game, with touch and keyboard. Two engine
## processes share one save directory (tools/qa.py):
##   1 a fresh Career: the Binder shows Locked and Available cards (inspecting
##     Encore names the rival that unlocks it); follow a goal, which the League
##     Board then shows; play attempt 1 of the slice to a House League title (the
##     J06 path); back in the Clubhouse, cards owned in the win are Mastered, the
##     unlocks are Available, and the title, plaques and decorations are earned;
##   2 restart: everything above survived; Try Again, win the opener, buy a Charm
##     never owned before, then lose; the Clubhouse still shows every reward, the
##     new Charm is Discovered and the record counts both attempts; then return to
##     play from the Binder through the League Board.
## Shots are the deterministic J03 assist throws. Run with --fixed-fps 60.

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--artifact-dir="): artifact_dir = arg.trim_prefix("--artifact-dir=")
		if arg.begins_with("--stage="): stage = int(arg.trim_prefix("--stage="))
	root.size = PORTRAIT
	scene = load("res://src/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await _wait_for(func(): return scene.screen == "menu" and (scene.enter.has_focus() or scene.continue_button.has_focus()), "menu focus")
	_check(scene.clubhouse.visible and scene.clubhouse.current_tab == "board", "the Clubhouse opens on the League Board")
	_check(scene.clubhouse.tab_buttons.board.text == "Lanes", "its tab is named Lanes (%s)" % scene.clubhouse.tab_buttons.board.text)
	# The phone layout: the tabs on one row inside the screen, and the Career as tiles.
	var tabs: Array = scene.clubhouse.tab_buttons.values()
	_check(tabs.all(func(b): return is_equal_approx(b.global_position.y, tabs[0].global_position.y) and b.get_global_rect().end.x <= scene.clubhouse.size.x and b.size.y >= 52),
		"the tabs share one row on a phone")
	_check(scene.clubhouse.tab_buttons.keys() == ["board", "binder", "trophies", "goals"] and scene.clubhouse.scores_page == null, "TOP10-NOTES: no Top 10 tab without a score server")
	_check(scene.career_stats.get_child_count() == 4 and not scene.career_line.visible, "the League Board shows the Career as four tiles")
	_ui9_board()
	# The owner's soundtrack (2026-11-16): the Clubhouse has its own music.
	_check(scene.clubhouse_music != null and scene.clubhouse_music.playing and scene.clubhouse_music.stream.resource_path.ends_with("clubhouse.ogg"), "the Clubhouse music plays")
	if stage == 1:
		await _ui12_menu()
		await _perf1_graphics()
		await _ui24_how_to_play()
		await _ui39_practice()
	match stage:
		1: await _stage_one_clubhouse()
		2: await _stage_two_clubhouse()
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if not failures.is_empty() and lab != null: await _capture("clubhouse_failure")
	if failures.is_empty(): print("ROGUEWOOD_J11_OK" if stage == 2 else "ROGUEWOOD_J11_STAGE%d_OK" % stage)
	quit(0 if failures.is_empty() else 1)

## UI-9 (owner's play notes, 2026-11-15): the logo heads the Clubhouse; the pages
## scroll without a bar; the Career is one scoreboard; the choices sit under
## captions on a play card and the action is the brass button; each League is a card.
func _ui9_board() -> void:
	var club = scene.clubhouse
	var logo: Control = club.find_child("ClubhouseLogo", true, false)
	_check(logo != null and logo.visible and logo.get_global_rect().end.y <= club.tab_buttons.board.get_global_rect().position.y and club.find_child("ClubhouseWordmark", true, false) == null,
		"the game's logo heads the Clubhouse, above the tabs")
	_check(club.pages.values().all(func(p): return p.get_parent().vertical_scroll_mode == ScrollContainer.SCROLL_MODE_SHOW_NEVER), "no page shows a scroll bar")
	var play: Control = scene.find_child("PlayCard", true, false)
	_check(play != null and play.is_ancestor_of(scene.league) and play.is_ancestor_of(scene.kit) and play.is_ancestor_of(scene.enter)
		and scene.league.get_node_or_null("BrassEdge") != null, "the League and kit choices and the action sit on the play card")
	_check(play.is_ancestor_of(scene.carousel) and scene.carousel.is_visible_in_tree() and not scene.league.visible
		and scene.carousel.entries.size() == scene.league_sets.size() and scene.carousel.selected == scene.league.selected,
		"UI-75: the League is chosen on its cards, one per League on the board")
	var action: Button = scene.continue_button if scene.continue_button.visible else scene.enter
	var brass: StyleBox = action.get_theme_stylebox("normal")
	_check(brass is StyleBoxFlat and (brass as StyleBoxFlat).bg_color.is_equal_approx(Color("d8b873")), "the action to take is the brass button")
	var footer: Control = club.pages.board.get_node_or_null("BoardFooter")
	_check(footer != null and footer.get_index() == club.pages.board.get_child_count() - 1 and footer.find_child("FooterCredit", true, false).text == "Roguewood 2026 | khoix"
		and footer.find_child("FooterRule", true, false) != null, "UI-10: the board ends with a short rule and the footer line")
	_check(club.league_cards.get_child_count() == club.records_label.text.split("\n").size() and club.records_label.visible == false,
		"each League's record is a card (%d)" % club.league_cards.get_child_count())
	var offers_campaign: bool = "campaign" in scene.league_sets
	_check(club.league_sets == scene.league_sets and club.league_cards.get_child_count() == scene.league_sets.size()
		and club.records_label.text.contains("House Campaign") == offers_campaign,
		"UI-37: the League records hold only the Leagues the board offers (%s)" % ", ".join(scene.league_sets))

## UI-12 (owner's play notes, 2026-11-16): the Clubhouse has a menu at its top right,
## with Options and Sound & effects on the same session settings as a match; the
## Clubhouse music eases to half under them; every button tap makes a sound.
func _ui12_menu() -> void:
	var button: Button = scene.club_menu_button
	_check(button.visible and button.get_global_rect().end.x <= scene.size.x and button.get_global_rect().position.y < scene.clubhouse.tab_buttons.board.get_global_rect().position.y,
		"the Clubhouse menu button sits at the top right, above the tabs")
	var taps: int = scene.ui_sounds.played
	await _tap(button)
	_check(scene.club_menu.visible and scene.ui_sounds.played > taps and scene.ui_sounds.last_kind == "tap", "a tap opens the Clubhouse menu, with a tap sound")
	_check(scene.ui_sounds.last_stream == scene.ui_sounds.SOUNDS.tap, "AV-UI1: the Clubhouse's buttons take the House sounds")
	# UI-15 (owner, 2026-11-18): the same menu as a match's, with Throw Settings and
	# Sound & Effects as sibling pages whose Back returns here.
	var entries: Array = scene.club_menu_list.get_children().filter(func(c): return c is Button).map(func(c): return c.text)
	_check(entries == ["How to Play", "Try Seed", "Sound & Effects", "Game Settings", "Close"], "W19-13h: the Clubhouse menu's entries (%s)" % str(entries))
	# W19-13h (owner, 2026-12-17): Throw Settings, Graphics, Manage Data and About on
	# their own Game Settings page; each comes back to it, and its Back to the menu.
	var settings: VBoxContainer = scene.club_settings_list
	await _tap(scene.club_menu_list.get_node("ClubGameSettings"))
	var choices: Array = settings.get_children().filter(func(c): return c is Button).map(func(c): return c.text)
	_check(scene.club_menu.visible and settings.visible and not scene.club_menu_list.visible and choices == ["Throw Settings", "Larger Text", "Graphics", "Manage Data", "About", "Back"]
		and settings.get_node("ClubOptions").has_focus(), "W19-13h: Game Settings offers Throw Settings, Graphics, Manage Data and About (%s)" % str(choices))
	await _capture("game_settings")
	await _action("ui_cancel")
	_check(scene.club_menu_list.visible and not settings.visible and scene.club_menu_list.get_node("ClubGameSettings").has_focus(), "W19-13h: Escape on Game Settings returns to the menu's entries")
	await _tap(scene.club_menu_list.get_node("ClubGameSettings"))
	await _tap(settings.get_node("GameSettingsBack"))
	_check(scene.club_menu_list.visible and not settings.visible and scene.club_menu_list.get_node("ClubGameSettings").has_focus() and scene.ui_sounds.last_kind == "back",
		"W19-13h: Back on Game Settings returns to the menu, with the back sound")
	await _tap(scene.club_menu_list.get_node("ClubGameSettings"))
	await _tap(settings.get_node("ClubOptions"))
	var options = scene.club_options
	await process_frame
	_check(not scene.club_menu.visible and options.is_open() and options.settings_panel.visible and not options.sound.panel.visible
		and options.settings_panel.get_global_rect().intersects(scene.get_global_rect()), "Throw Settings opens from the Clubhouse menu, on its own")
	_check(options.settings_panel.find_child("SoundAndEffects", true, false) == null and options.settings_panel.close.text == "Back", "Throw Settings has no Sound & Effects row, and a Back")
	var music: AudioStreamPlayer = scene.clubhouse_music
	await _wait_for(func(): return is_equal_approx(scene.music_duck, 0.5), "the Clubhouse music eases down under Throw Settings")
	_check(absf(music.volume_db - (scene.Soundtrack.level_db(scene.throw_settings) + linear_to_db(0.5))) < 0.01, "Throw Settings halves the Clubhouse music (%.1f dB)" % music.volume_db)
	options.settings_panel.sensitivity.value = 0.6
	_check(is_equal_approx(float(scene.throw_settings.sensitivity), 0.6), "a setting changed in the Clubhouse is the session's")
	await _tap(options.settings_panel.close)
	_check(not options.is_open() and scene.club_menu.visible and settings.visible and settings.get_node("ClubOptions").has_focus() and scene.ui_sounds.last_kind == "back",
		"Back from Throw Settings returns to Game Settings, with the back sound")
	await _tap(settings.get_node("GameSettingsBack"))
	await _tap(scene.club_menu_list.get_node("ClubSound"))
	_check(not scene.club_menu.visible and options.sound.panel.visible and not options.settings_panel.visible, "Sound & Effects opens from the Clubhouse menu, on its own")
	await _wait_for(func(): return is_equal_approx(scene.music_duck, 0.5), "the Clubhouse music eases down under Sound & Effects")
	options.sound.music_slider.value = 0.5
	await process_frame
	_check(is_equal_approx(float(scene.throw_settings.music_volume), 0.5) and absf(music.volume_db - (scene.Soundtrack.level_db(scene.throw_settings) + linear_to_db(0.5))) < 0.01
		and scene.Soundtrack.level_db(scene.throw_settings) < scene.Soundtrack.MUSIC_DB - 5.0, "the music slider lowers the Clubhouse music")
	options.sound.music_slider.value = 1.0
	await _action("ui_cancel")
	_check(not options.is_open() and scene.club_menu.visible and scene.club_menu_list.get_node("ClubSound").has_focus(), "Escape on Sound & Effects goes back to the Clubhouse menu")
	await _tap(scene.club_menu_list.get_node("CloseClubMenu"))
	_check(not scene.club_menu.visible and button.has_focus(), "Close closes the Clubhouse menu, back on the menu button")
	await _wait_for(func(): return is_equal_approx(scene.music_duck, 1.0), "the Clubhouse music eases back")
	scene.throw_settings.sensitivity = 0.4
	# Escape closes the menu itself.
	await _focus_accept(button)
	await _action("ui_cancel")
	_check(not scene.club_menu.visible and button.has_focus(), "Escape closes the Clubhouse menu")
	scene.throw_settings.sound_muted = true
	taps = scene.ui_sounds.played
	await _tap(scene.clubhouse.tab_buttons.binder)
	_check(scene.ui_sounds.played == taps, "Mute silences the taps")
	scene.throw_settings.sound_muted = false
	await _tap(scene.clubhouse.tab_buttons.board)
	_check(scene.ui_sounds.played == taps + 1 and scene.ui_sounds.last_kind == "select", "a tab tap makes the select sound")

## PERF-1 (owner, 2026-11-21): Graphics, from the Clubhouse menu: Resolution and
## Texture Detail (Low, Normal, High; Normal by default), then the Performance log and
## the crash record from About (ABOUT-2), all saved on the device. Low texture detail draws large art from a smaller copy (only
## a rendered run draws, so the art is checked there); Normal puts the art back.
func _perf1_graphics() -> void:
	var gfx: Node = root.get_node("Graphics")
	_check(gfx.level("resolution") == "normal" and gfx.level("textures") == "normal" and not gfx.settings.perf_log and gfx.swapped == 0,
		"PERF-1: Graphics starts at Normal, Normal, log off, and changes nothing")
	await _tap(scene.club_menu_button)
	await _tap(scene.club_menu_list.get_node("ClubGameSettings"))
	await _tap(scene.club_settings_list.get_node("ClubGraphics"))
	await process_frame
	_check(gfx.is_open() and not scene.club_menu.visible and gfx.resolution_choice.has_focus() and gfx.resolution_choice.selected == 1 and gfx.texture_choice.selected == 1,
		"PERF-1: Graphics opens from the Clubhouse menu at Normal and Normal")
	var notes: Array = [gfx.resolution_choice.get_meta("note").text, gfx.texture_choice.get_meta("note").text]
	_check(notes[0].begins_with("Normal") and notes[1].begins_with("Normal"), "PERF-1: each choice explains itself (%s)" % str(notes))
	var logo: TextureRect = scene.clubhouse.find_child("ClubLogo", true, false) if scene.clubhouse.find_child("ClubLogo", true, false) is TextureRect else null
	var big: Array = root.find_children("*", "TextureRect", true, false).filter(func(t): return t.texture != null and maxi(t.texture.get_width(), t.texture.get_height()) > gfx.TEXTURE_CAP)
	var art: TextureRect = big[0] if not big.is_empty() else logo
	var source_path: String = art.texture.resource_path if art != null else ""
	gfx.texture_choice.select(0)
	gfx.texture_choice.item_selected.emit(0)
	gfx.resolution_choice.select(0)
	gfx.resolution_choice.item_selected.emit(0)
	for i in 90: await process_frame
	var saved = JSON.parse_string(FileAccess.get_file_as_string(gfx.save_dir.path_join("graphics.json")))
	_check(saved is Dictionary and saved.resolution == "low" and saved.textures == "low" and gfx.texture_choice.get_meta("note").text.begins_with("Low"),
		"PERF-1: Low and Low are saved on the device (%s)" % str(saved))
	if DisplayServer.get_name() != "headless" and art != null:
		_check(maxi(art.texture.get_width(), art.texture.get_height()) == gfx.TEXTURE_CAP and art.texture.resource_path.is_empty() and gfx.swapped > 0,
			"PERF-1: Low draws large art from a %d px copy (%s, %d swapped)" % [gfx.TEXTURE_CAP, source_path, gfx.swapped])
		await _capture("graphics_low")
		# PERF-1b (owner: Low or High textures dropped a phone under 20 fps): once the art
		# is swapped, following it costs next to nothing a frame.
		var spent := 0
		for i in 120:
			await process_frame
			spent += gfx.sweep_usec
		_check(spent / 120.0 < 300.0 and gfx.sweep_worst_usec < 60000, "PERF-1b: the texture sweep costs %.3f ms a frame (worst %.1f ms)" % [spent / 120000.0, gfx.sweep_worst_usec / 1000.0])
		# PERF-2 (the owner's phone log: GPU memory climbed through a run at Low): a copy
		# is freed with the last node that drew it, once it leaves the recent few.
		var shown := TextureRect.new()
		var original := ImageTexture.create_from_image(Image.create(1024, 1024, false, Image.FORMAT_RGBA8)) # nothing else draws it
		shown.texture = original
		root.add_child(shown)
		for i in 240:
			await process_frame
			if shown.texture != original: break
		var copy: WeakRef = weakref(shown.texture)
		var made: bool = shown.texture != original and maxi(shown.texture.get_width(), shown.texture.get_height()) == gfx.TEXTURE_CAP
		shown.queue_free()
		shown = null
		await process_frame
		var kept: bool = copy.get_ref() != null # one of the recent copies
		gfx.set_recent_cap(0)
		await process_frame
		_check(made and kept and copy.get_ref() == null and gfx.live_copies().recent_bytes == 0,
			"PERF-2: a Low copy stays while recent, then is freed with the last node that drew it (made %s, kept %s)" % [made, kept])
		gfx.set_recent_cap(gfx.RECENT_BYTES)
	gfx.texture_choice.select(1)
	gfx.texture_choice.item_selected.emit(1)
	gfx.resolution_choice.select(1)
	gfx.resolution_choice.item_selected.emit(1)
	for i in 90: await process_frame
	if DisplayServer.get_name() != "headless" and art != null:
		_check(art.texture.resource_path == source_path, "PERF-1: Normal puts the art back (%s)" % art.texture.resource_path)
	_check(root.msaa_3d == Viewport.MSAA_DISABLED, "PERF-1: Normal resolution draws the lane as before")
	_check(gfx.page.find_children("*", "CheckButton", true, false).is_empty() and not gfx.page.is_ancestor_of(gfx.log_label) and not gfx.page.is_ancestor_of(gfx.crash_list),
		"ABOUT-2: Graphics holds neither the Performance Log nor the Crash Record")
	await _capture("graphics")
	await _action("ui_cancel")
	_check(not gfx.is_open() and scene.club_menu.visible and scene.club_settings_list.get_node("ClubGraphics").has_focus(), "PERF-1: Escape on Graphics goes back to Game Settings")
	# ABOUT-2 (owner, 2026-12-25): "move the crash record and the performance log from
	# under Graphics to two separate buttons under About."
	var about: Control = scene.club_about
	await _tap(scene.club_settings_list.get_node("ClubAbout"))
	for i in 2: await process_frame
	await _tap(about.log_entry)
	await process_frame
	_check(gfx.is_open() and gfx.page == gfx.pages.log and not scene.club_menu.visible and gfx.log_toggle.has_focus() and gfx.hud_toggle.disabled and gfx.readout == null and not gfx.crash_list.is_visible_in_tree(),
		"ABOUT-2: About's Performance Log opens its own page")
	await _capture("performance_log_off")
	# The Performance log: a long frame is recorded with where the game was.
	await _tap(gfx.log_toggle)
	_check(gfx.settings.perf_log and gfx.readout.visible, "PERF-1: the Performance log turns on, with its corner readout")
	await process_frame
	var corner: Rect2 = gfx.readout.get_global_rect()
	var screen: Vector2 = gfx.readout.get_viewport_rect().size
	_check(corner.end.x <= screen.x - 20.0 and corner.end.x >= screen.x - 40.0 and corner.end.y <= screen.y - 20.0 and corner.end.y >= screen.y - 40.0 and corner.size.y > 0.0,
		"PERF-2c: the readout sits in the bottom-right corner, kept in from the rounded corner (%s in %s)" % [str(corner), str(screen)])
	# Owner, 2026-12-25: "under Performance Log, provide an option for hiding the FPS HUD."
	await _tap(gfx.hud_toggle)
	var kept = JSON.parse_string(FileAccess.get_file_as_string(gfx.save_dir.path_join("graphics.json")))
	_check(gfx.settings.perf_log and not gfx.readout.visible and kept is Dictionary and kept.perf_hud == false and kept.perf_log == true, "ABOUT-2: Show FPS HUD off hides the readout, saved, with the log still on (%s)" % str(kept))
	await _capture_wide("performance_log_no_hud")
	await process_frame
	OS.delay_msec(int(gfx.LONG_FRAME_MS) + 60)
	await process_frame
	await process_frame
	var last: Dictionary = gfx.log_entries.back() if not gfx.log_entries.is_empty() else {}
	_check(int(last.get("ms", 0)) >= int(gfx.LONG_FRAME_MS) and String(last.get("where", "")).begins_with("menu") and gfx.log_label.text.contains("ms")
		and gfx.log_text().contains("resolution normal · textures normal"), "PERF-1: a long frame is logged with where the game was (%s)" % str(last))
	# PERF-2: a second long frame at the same place joins the first line, with the
	# frames' CPU time and draw calls.
	var lines: int = gfx.log_entries.size()
	OS.delay_msec(int(gfx.LONG_FRAME_MS) + 60)
	await process_frame
	await process_frame
	last = gfx.log_entries.back()
	_check(gfx.log_entries.size() == lines and int(last.get("count", 1)) >= 2 and last.has("script") and last.has("render") and last.has("draws") and last.has("tex") and last.has("steps")
		and gfx.log_text().contains("frames to") and gfx.log_text().contains("script ") and gfx.log_text().contains("render "),
		"PERF-2/3: a run of long frames is one line, with script time, render time and draw calls (%s)" % gfx.log_text().get_slice("\n", 1))
	# PERF-7 (the owner's log: 5 to 9 s stalls after releasing the ball, little script
	# or render time): a stall in a physics step is reported as physics time.
	var stall := Node.new()
	var code := GDScript.new()
	code.source_code = "extends Node\nvar once := true\nfunc _physics_process(_d: float) -> void:\n\tif once:\n\t\tonce = false\n\t\tOS.delay_msec(%d)\n" % (int(gfx.LONG_FRAME_MS) + 60)
	code.reload()
	stall.set_script(code)
	stall.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(stall)
	for i in 4: await process_frame
	stall.free()
	last = gfx.log_entries.back()
	_check(float(last.get("physics", 0.0)) >= float(gfx.LONG_FRAME_MS) and last.has("lane") and gfx.log_text().contains("physics ") and gfx.log_text().contains("lane render "),
		"PERF-7: a physics stall is logged as physics time, beside the lane's render time (%s)" % str(last))
	# PERF-3 (the owner's log: 38 s to 2,199 s "frames"): time away from the app is no
	# long frame.
	var before: int = gfx.long_frames
	gfx._away = true
	OS.delay_msec(int(gfx.LONG_FRAME_MS) + 60)
	await process_frame
	await process_frame
	_check(gfx.long_frames == before, "PERF-3: a gap while the app was away is not logged")
	await _tap(gfx.hud_toggle)
	_check(gfx.readout.visible and gfx.settings.perf_hud, "ABOUT-2: and on shows it again")
	await _capture_wide("performance_log")
	# A later session with the log on starts with the HUD up, and with it hidden, without.
	for hud in [true, false]:
		gfx.settings.perf_hud = hud
		gfx._save()
		var later: Node = load("res://src/platform/graphics.gd").new()
		later.save_dir = gfx.save_dir
		later._load()
		later._show_readout()
		_check(later.settings.perf_log and (later.readout != null and later.readout.visible) == hud, "ABOUT-2: the next start keeps the HUD %s" % ("shown" if hud else "hidden"))
		later.free()
	gfx.set_value("perf_hud", true)
	await _tap(gfx.copy_button)
	_check(gfx.copy_button.text == "Copied", "PERF-1: Copy Log copies the log")
	await _tap(gfx.find_child("GraphicsClearLog", true, false))
	await _tap(gfx.log_toggle)
	_check(not gfx.settings.perf_log and not gfx.readout.visible and gfx.log_entries.is_empty(), "PERF-1: Clear empties the log; it turns off")
	await _tap(gfx.pages.log.find_child("PerformanceLogBack", true, false))
	_check(not gfx.is_open() and scene.club_menu.visible and about.visible and about.log_entry.has_focus(), "ABOUT-2: Back on the Performance Log returns to About")
	await _tap(about.crash_entry)
	await process_frame
	_check(gfx.is_open() and gfx.page == gfx.pages.crash and not scene.club_menu.visible and gfx.crash_list.copy_button.has_focus() and not gfx.log_toggle.is_visible_in_tree(),
		"ABOUT-2: About's Crash Record opens its own page")
	await _capture("crash_record_empty")
	await _crash_record(gfx)
	await _action("ui_cancel")
	_check(not gfx.is_open() and scene.club_menu.visible and about.visible and about.crash_entry.has_focus(), "ABOUT-2: Escape on the Crash Record returns to About")
	await _tap(about.back)
	await _tap(scene.club_settings_list.get_node("GameSettingsBack"))
	await _tap(scene.club_menu_list.get_node("CloseClubMenu"))

## CRASH-1 (W21-1): the crash record, on with the log off, on its page from About.
func _crash_record(gfx: Node) -> void:
	var record: Node = gfx.crash
	_check(record._game.where == "Clubhouse · Lanes" and record.entries.is_empty() and gfx.crash_list.count.text == "No Crashes" and gfx.crash_list.clear_button.disabled,
		"CRASH-1: with the log off the record knows the place, and has no crash (%s)" % record._game.where)
	var note = JSON.parse_string(FileAccess.get_file_as_string(record.save_dir.path_join("crash_session.json")))
	_check(note is Dictionary and note.game.where == "Clubhouse · Lanes", "CRASH-1: this session's note is on the device")
	_check(record.worst_usec < 50000, "CRASH-1: a note costs %.2f ms, at worst %.2f ms" % [record.write_usec / 1000.0, record.worst_usec / 1000.0])
	for sample in [["background", {"away": "2026-12-24 13:20:00"}, {"where": "Clubhouse · Binder", "vram": 96.4, "peak": 151.0, "tex": 80.0}],
			["lost", {"lost": "2026-12-24 13:41:09"}, {"where": "House League · Division 5 · Match 3 · Frame 2 · Roll 1 · Rolling", "vram": 301.5, "peak": 318.2, "tex": 240.0, "long": {"ms": 640, "at": "2026-12-24 13:41:02", "where": "House League", "count": 4}}],
			["stopped", {"stopped": "2026-12-24 13:55:30", "error": "RuntimeError: null function"}, {"where": "Endless Tour · Leg 4 · Royal League · Division 1 · Match 2 · Frame 1 · Roll 2 · Scoring", "vram": 201.0, "peak": 220.0, "tex": 150.0}],
			["view", {}, {"where": "Seed Run · Neon League · Division 2 · Match 1 · Frame 3 · Roll 2 · Rolling", "vram": 231.0, "peak": 240.5, "tex": 180.0, "long": {"ms": 412, "at": "2026-12-24 14:03:20", "where": "Neon League", "count": 1}}]]:
		var page: Dictionary = sample[1]
		page.at = "2026-12-24 14:03:22"
		record.keep({"id": "sample." + sample[0], "page": page, "game": sample[2]})
	gfx.crash_list.refresh()
	for i in 3: await process_frame
	var slips: Array = gfx.crash_list.slips.get_children()
	_check(gfx.crash_list.count.text == "3 Crashes" and slips.size() == 3 and gfx.crash_list.more.visible and _shown_text(slips[0]).contains("Seed Run · Neon League"),
		"CRASH-1: the newest three are shown, the background one is not counted (%s, %d)" % [gfx.crash_list.count.text, slips.size()])
	await _capture_wide("crash_record")
	await _tap(gfx.crash_list.copy_button)
	_check(gfx.crash_list.copy_button.text == "Copied", "CRASH-1: Copy Record copies it")
	await _tap(gfx.crash_list.clear_button)
	_check(record.entries.is_empty() and gfx.crash_list.slips.get_child_count() == 0 and gfx.crash_list.count.text == "No Crashes", "CRASH-1: Clear empties the record")

## A capture upright, then sideways.
func _capture_wide(label: String) -> void:
	await _capture(label)
	var size := root.size
	root.size = Vector2i(1280, 720)
	for i in 4: await process_frame
	await _capture(label + "_wide")
	root.size = size
	for i in 4: await process_frame

func _shown_text(node: Node) -> String:
	return " ".join(node.find_children("*", "Label", true, false).map(func(l): return l.text))

## UI-39 (owner, 2026-11-21): How to Play's Practice: the House Ball and ten Wood
## pins, no shop, rules, cards or Charms; games of ten frames scored as normal, one
## after another. Nothing counts: the Career and the League choice are as before.
func _ui39_practice() -> void:
	var attempts: int = int(scene.career.get("attempts", 0))
	var chosen: String = scene.content.id
	var assist_was: bool = bool(scene.throw_settings.get("assist", false))
	scene.throw_settings.assist = true # the deterministic assist throws (J03)
	await _tap(scene.club_menu_button)
	await _tap(scene.club_menu_list.get_node("ClubHowToPlay"))
	await _tap(scene.club_how_list.get_node("ClubPractice"))
	await _wait_for(func(): return scene.screen == "session" and scene.lab != null and scene.content.id == "practice" and scene.lab.state == "aim", "Practice opens its lane", ROLL_FRAMES)
	lab = scene.lab
	_check(lab.practice_lane() and lab.division.practice and lab.save_store == null and lab.active_rules().is_empty(), "UI-39: Practice is a practice lane: no rules, nothing saved")
	_check(lab.equipment.options().is_empty() and lab.armed_ball_id() == "ball.house" and lab.run.charms.is_empty() and lab.run.loadout().pins.values().all(func(id): return id == "pin.wood"),
		"UI-39: the House Ball only, ten Wood pins, no cards or Charms")
	_check(not lab.hud.money.get_parent().visible and not lab.panels.rival.visible and not lab.panels.charms.visible and not lab.card_hand.visible,
		"UI-39: no money, rival, Charms or card hand on screen")
	_check(lab.hud.info.text.begins_with("Practice · Game 1"), "UI-39: the bar says Practice · Game 1 (%s)" % lab.hud.info.text)
	await _capture("practice_lane")
	# A whole game of ten frames, scored as normal.
	var banked := 0
	for frame in 10:
		await _throw(STRIKE)
		await _wait_for(func(): return lab.state in ["aim", "scoring"], "the second roll or the tally", ROLL_FRAMES)
		if lab.state == "aim": await _throw(LEAVE) # pins left standing: the second roll
		var scored: Dictionary = await _scored()
		banked += int(scored.banked)
		if frame < 9:
			_check(not scored.match_over and lab.next_rack.text == "Next Rack", "UI-39: frame %d is followed by the next rack" % (frame + 1))
			await _focus_accept(lab.next_rack)
	var first_game: int = lab.division.match_score
	_check(lab.division.match_over() and first_game == banked and first_game > 0 and lab.next_rack.text == "Next Game", "UI-39: ten frames make a game (%d), then Next Game" % first_game)
	await _focus_accept(lab.next_rack)
	await _wait_for(func(): return lab.state == "aim", "the next game", ROLL_FRAMES)
	_check(lab.match_number == 2 and lab.match_frame == 1 and lab.division.match_score == 0 and not lab.shop_panel.visible and lab.practice_best() == first_game
		and lab.hud.info.text.begins_with("Practice · Game 2") and lab.hud.info.text.contains("Best %d" % first_game), "UI-39: no shop; game 2 begins, with game 1 as the best (%s)" % lab.hud.info.text)
	await _focus_accept(scene.menu_button)
	await _focus_accept(scene.back)
	await _wait_for(func(): return scene.screen == "menu", "back to the Clubhouse", ROLL_FRAMES)
	_check(scene.content.id == chosen and int(scene.career.get("attempts", 0)) == attempts, "UI-39: leaving practice keeps the League choice and the Career (%s, %d attempts)" % [scene.content.id, int(scene.career.get("attempts", 0))])
	scene.throw_settings.assist = assist_was
	lab = null

## UI-24 (owner, 2026-11-19): How to Play offers Play Tutorial (JTUT plays it) or
## Talk the Talk, the words the game uses, each with its picture, tab by tab; its
## pictures of a throw follow the player's hand; Back and Escape step back a page.
func _ui24_how_to_play() -> void:
	var Glossary = load("res://src/clubhouse/glossary.gd")
	_check(Glossary.validate(Glossary.data()).is_empty(), "the glossary is valid: %s" % str(Glossary.validate(Glossary.data())))
	await _tap(scene.club_menu_button)
	var entries: Array = scene.club_menu_list.get_children().filter(func(c): return c is Button).map(func(c): return c.text)
	_check(entries == ["How to Play", "Try Seed", "Sound & Effects", "Game Settings", "Close"] and scene.club_menu_list.get_node("ClubHowToPlay").has_focus(),
		"the Clubhouse menu still leads with How to Play")
	await _tap(scene.club_menu_list.get_node("ClubHowToPlay"))
	var how: VBoxContainer = scene.club_how_list
	var choices: Array = how.get_children().filter(func(c): return c is Button).map(func(c): return c.text)
	_check(scene.club_menu.visible and how.visible and not scene.club_menu_list.visible and choices == ["Play Tutorial", "Practice", "Talk the Talk", "Back"]
		and how.get_node("ClubPlayTutorial").has_focus(), "How to Play offers Play Tutorial and Talk the Talk (%s)" % str(choices))
	await _capture("how_to_play")
	await _action("ui_cancel")
	_check(scene.club_menu.visible and scene.club_menu_list.visible and not how.visible and scene.club_menu_list.get_node("ClubHowToPlay").has_focus(),
		"Escape on How to Play returns to the menu's entries")
	await _tap(scene.club_menu_list.get_node("ClubHowToPlay"))
	await _tap(how.get_node("HowToPlayBack"))
	_check(scene.club_menu.visible and scene.club_menu_list.visible and not how.visible and scene.ui_sounds.last_kind == "back", "Back on How to Play returns to the menu, with the back sound")
	await _tap(scene.club_menu_list.get_node("ClubHowToPlay"))
	await _tap(how.get_node("ClubTalkTheTalk"))
	var page = scene.club_glossary
	await process_frame
	var screen_rect: Rect2 = scene.get_global_rect()
	_check(page.is_open() and not scene.club_menu.visible and page.section == "run" and page.tab_buttons.run.has_focus() and page.tab_buttons.run.button_pressed
		and screen_rect.encloses(page.panel.get_global_rect()), "Talk the Talk opens on The Run, inside the screen")
	await _wait_for(func(): return is_equal_approx(scene.music_duck, 0.5), "the Clubhouse music eases down under Talk the Talk")
	var sections: Array = Glossary.sections()
	var tab_names: Array = page.tabs.get_children().map(func(b): return b.text)
	var tabs: Array = page.tab_buttons.values()
	var panel_end: float = page.panel.get_global_rect().end.x
	var in_row := func(b: Button) -> bool: return is_equal_approx(b.global_position.y, tabs[0].global_position.y) and b.size.y >= 52 and b.get_global_rect().end.x <= panel_end + 1
	_check(tab_names == sections.map(func(s): return s.get("tab", s.name)) and tabs.all(in_row), "five tabs on one row inside the page (%s)" % str(tab_names))
	await _capture("glossary_run")
	# Every word of every tab, with its picture: walk on with Next, or tap a tab.
	var words := 0
	for i in sections.size():
		var section: Dictionary = sections[i]
		if i > 0:
			if i % 2 == 1: await _tap(page.next_button)
			else: await _tap(page.tab_buttons[section.id])
			await process_frame
		_check(page.section == section.id and page.tab_buttons[section.id].button_pressed and page.scroll.scroll_vertical == 0
			and page.entries.size() == section.terms.size(), "the %s tab shows its %d words, from the top" % [section.name, section.terms.size()])
		var expect_next: String = ("Next: " + String(sections[i + 1].name)) if i < sections.size() - 1 else ""
		_check((page.next_button.text if page.next_button != null else "") == expect_next, "the %s tab ends on '%s'" % [section.name, expect_next])
		for term in section.terms:
			var row: Control = page.entries[term.id]
			var picture: Control = page.diagram(term.id)
			_check(picture != null and picture.kind() == term.diagram.kind and picture.size.x >= 150 and row.find_child("Word", true, false).text == term.term
				and row.find_child("Meaning", true, false).text == term.text and row.get_global_rect().end.x <= page.panel.get_global_rect().end.x + 1,
				"%s: its picture (%s) and meaning, inside the page" % [term.term, term.diagram.kind])
			words += 1
		if section.id == "lane":
			var bar: VScrollBar = page.scroll.get_v_scroll_bar()
			_check(bar.max_value > page.scroll.size.y, "Lane & Ball's words scroll")
			await _capture("glossary_lane")
			page.scroll.ensure_control_visible(page.entries.pocket)
			await process_frame
			_check(page.diagram("pocket").handedness == "right" and page.diagram("pocket").side() > 0, "the pocket is drawn for a right-hander")
			await _capture("glossary_pocket")
			await _ui27_overlay(page)
		if section.id == "score": await _capture("glossary_scoring")
		if section.id == "cards": await _capture("glossary_cards")
	_check(words == Glossary.terms().size() and words >= 40, "every word shown (%d)" % words)
	# The pictures of a throw follow the hand in Throw Settings.
	await _action("ui_cancel")
	_check(not page.is_open() and scene.club_menu.visible and how.visible and how.get_node("ClubTalkTheTalk").has_focus(), "Escape on Talk the Talk returns to How to Play")
	scene.throw_settings.handedness = "left"
	await _tap(how.get_node("ClubTalkTheTalk"))
	page.show_section("lane")
	await process_frame
	page.scroll.ensure_control_visible(page.entries.pocket)
	await process_frame
	_check(page.diagram("pocket").handedness == "left" and page.diagram("pocket").side() < 0 and page.diagram("hook").side() < 0, "a left-hander's pocket and hook are mirrored")
	await _capture("glossary_pocket_left")
	scene.throw_settings.handedness = "right"
	# Landscape: a centred column.
	root.size = Vector2i(1280, 720)
	for i in 8: await process_frame
	var column: Rect2 = page.panel.get_global_rect()
	_check(absf(column.get_center().x - scene.get_global_rect().get_center().x) < 2.0 and column.size.x < scene.size.x * 0.75 and scene.get_global_rect().encloses(column),
		"in landscape Talk the Talk is a centred column")
	await _capture("glossary_landscape")
	root.size = PORTRAIT
	for i in 8: await process_frame
	await _tap(page.back_button)
	_check(not page.is_open() and how.visible and how.get_node("ClubTalkTheTalk").has_focus(), "Back on Talk the Talk returns to How to Play")
	await _tap(how.get_node("HowToPlayBack"))
	await _tap(scene.club_menu_list.get_node("CloseClubMenu"))
	_check(not scene.club_menu.visible and scene.club_menu_button.has_focus(), "the menu closes")
	await _wait_for(func(): return is_equal_approx(scene.music_duck, 1.0), "the Clubhouse music eases back")

## UI-27 (owner, 2026-11-19): Talk the Talk scrolls from anywhere, its tabs are the
## Clubhouse's, and a tapped word opens large in an overlay.
func _ui27_overlay(page) -> void:
	var stops := func(root_node: Node) -> bool:
		for node in root_node.find_children("*", "Control", true, false):
			if (node as Control).mouse_filter == Control.MOUSE_FILTER_STOP: return true
		return false
	_check(not stops.call(page.list) and page.list.get_children().all(func(r): return (r as Control).mouse_filter == Control.MOUSE_FILTER_PASS),
		"no word's row stops a drag: a finger anywhere scrolls the list")
	_check(page.scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_SHOW_NEVER, "the list scrolls by finger, with no bar, as the Clubhouse's pages")
	var tab: Button = page.tab_buttons.lane
	_check(page.tabs.get_parent().name == "GlossaryTabTrack" and tab.get_theme_stylebox("pressed") is StyleBoxFlat
		and (tab.get_theme_stylebox("pressed") as StyleBoxFlat).border_color == Color("d8b873"), "the tabs are the Clubhouse's segments in a track")
	# A press that ends in a scroll opens nothing.
	var row: Control = page.entries.hook
	page.scroll.ensure_control_visible(row)
	await process_frame
	var before: int = page.scroll.scroll_vertical
	var press := InputEventScreenTouch.new()
	press.index = 0
	press.pressed = true
	press.position = row.get_global_rect().get_center()
	page._row_input(press, "hook")
	page.scroll.scroll_vertical = before + 120
	var lift := press.duplicate()
	lift.pressed = false
	page._row_input(lift, "hook")
	_check(not page.overlay.visible, "a press that scrolled the list opens nothing")
	page.scroll.scroll_vertical = before
	await process_frame
	# A tap opens the word large.
	await _tap(row)
	await process_frame
	var big: Control = page.overlay_picture
	_check(page.overlay.visible and page.shown_term == "hook" and page.overlay_word.text == "Hook" and page.overlay_meaning.text == page.diagram("hook").get_parent().get_parent().find_child("Meaning", true, false).text
		and big.kind() == "lane" and big.size.x > page.diagram("hook").size.x * 1.8 and page.overlay_close.has_focus()
		and scene.get_global_rect().encloses(page.overlay.find_child("TermCard", true, false).get_global_rect()), "a tapped word opens large: picture, name and meaning, on screen")
	await _capture("glossary_overlay")
	await _tap(page.overlay_close)
	_check(not page.overlay.visible and page.is_open() and page.section == "lane", "Close returns to the list")
	page.entries.pocket.grab_focus()
	await _action("ui_accept")
	_check(page.overlay.visible and page.shown_term == "pocket", "Enter on a focused word opens it")
	var scrim := preload("res://src/presentation/house_ui_theme.gd").SCRIM # UI-35: one scrim for every overlay
	_check(page.overlay.get_child(0).color == scrim and page.dim.color == scrim, "the word overlay and the guide darken with the game's one scrim")
	await _action("ui_cancel")
	_check(not page.overlay.visible and page.is_open(), "Escape closes the open word, not the guide")

## UI-9: on the Trophies and Goals pages a finger that lands on a row or a button
## drags the page; a Follow press that ended in a scroll follows nothing.
func _ui9_scroll() -> void:
	var club = scene.clubhouse
	await _tab("trophies")
	var stops := func(root_node: Node) -> bool:
		for node in root_node.find_children("*", "Control", true, false):
			if (node as Control).mouse_filter == Control.MOUSE_FILTER_STOP: return true
		return false
	_check(club.trophy_grid.get_child_count() > 0 and not stops.call(club.trophy_grid), "no trophy row stops a drag")
	await _tab("goals")
	var cards: Array = club.goals_list.find_children("Goal_*", "PanelContainer", true, false)
	_check(cards.size() == club.Model.goals(scene.career, scene.career_graph).size() and not stops.call(club.goals_list), "no goal card or star stops a drag")
	var page: ScrollContainer = club.pages.goals.get_parent()
	var first: Dictionary = {"id": ""}
	for row in cards:
		var button: Button = row.find_child("Track", true, false)
		if not button.disabled and not button.button_pressed:
			first.id = String(row.name).trim_prefix("Goal_")
			break
	var track: Button = club.goals_list.find_child("Goal_" + first.id, true, false).find_child("Track", true, false)
	var before: int = scene.career.get("tracked", []).size()
	track.button_down.emit()
	page.scroll_vertical += 200
	await process_frame
	track.pressed.emit()
	await process_frame
	_check(scene.career.get("tracked", []).size() == before, "a Follow press that ended in a scroll follows nothing")
	page.scroll_vertical = 0
	await _tab("board")

func _capture(label: String) -> void:
	var club = scene.clubhouse
	print("J11 stage=%d %s screen=%s tab=%s counts=%s selected=%s detail=%s" % [stage, label, scene.screen, club.current_tab,
		club.binder_counts.text, club.selected_item, club.binder_detail.text.get_slice("\n", 0)])
	if artifact_dir.is_empty() or DisplayServer.get_name() == "headless": return
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(artifact_dir.path_join(label + ".png")) != OK:
		_check(false, "Cannot capture " + label)

func _tab(tab: String, touch: bool = false) -> void:
	var button: Button = scene.clubhouse.tab_buttons[tab]
	if touch:
		await _tap(button)
	else:
		await _focus_accept(button)
	await process_frame
	_check(scene.clubhouse.current_tab == tab and scene.clubhouse.pages[tab].get_parent().visible, "the %s tab opens" % tab)

func _card(item_id: String) -> Dictionary:
	await _focus_accept(scene.clubhouse.entry_button(item_id))
	await process_frame
	for entry in scene.clubhouse.Model.binder(scene.career, scene.career_graph, scene.career_graph.catalogue):
		if entry.id == item_id:
			return entry
	return {}

func _state(item_id: String) -> String:
	for entry in scene.clubhouse.Model.binder(scene.career, scene.career_graph, scene.career_graph.catalogue):
		if entry.id == item_id:
			return entry.state
	return ""

func _shelf(id: String) -> Control:
	return scene.clubhouse.trophy_grid.find_child("Trophy_" + id.replace(".", "_"), true, false)

## UI-89 (owner's play notes, 2026-12-07: "Trophies page continues to scroll well past
## the last item"): scrolled to the end, the page stops at the case's foot.
func _trophy_scroll_end() -> void:
	var club = scene.clubhouse
	var page: ScrollContainer = club.pages.trophies.get_parent()
	for i in 4: await process_frame
	page.scroll_vertical = 100000
	for i in 4: await process_frame
	var case_end: float = club.pages.trophies.get_node("CaseHolder/TrophyCase").get_global_rect().end.y
	var last_end: float = club.trophy_grid.get_child(-1).get_global_rect().end.y
	var view_end: float = page.get_global_rect().end.y
	var overflows: bool = club.pages.trophies.size.y > page.size.y + 1.0
	_check((not overflows or view_end - case_end <= 24.0) and case_end - last_end <= 40.0,
		"the Trophies page ends at the case (page %.0f, case %.0f, last shelf %.0f)" % [view_end, case_end, last_end])

## CASE-LOOK (owner, 2026-12-25: "on the open shelves, don't provide the label for
## trophies you haven't won yet. And don't let the player tap on them to get more
## details."): a piece won before the first title keeps both.
func _bare_shelves() -> void:
	var club = scene.clubhouse
	var pieces: Array = club.trophy_grid.find_children("Trophy_*", "VBoxContainer", true, false)
	_check(not pieces.is_empty() and pieces.all(func(p): return not p.get_node("Plate").visible and p.focus_mode == Control.FOCUS_NONE and p.get_node("Stage/Art").visible),
		"a piece not yet won is only its silhouette (%d)" % pieces.size())
	await _tap(_shelf("league.house"))
	for i in 4: await process_frame
	_check(not club.binder_preview.visible, "a tap on a silhouette opens nothing")
	scene.career.first_clears["rival.surveyor"] = {"career_attempt": 1}
	club.refresh()
	for i in 4: await process_frame
	var won: Control = _shelf("rival.surveyor")
	_check(won.get_node("Plate").visible and not _shelf("rival.custodian").get_node("Plate").visible and not club.trophy_grid.get_parent().get_node("CaseGlass").visible,
		"a plaque won before the first title has its label, and its neighbours none")
	await _focus_accept(won)
	_check(club.binder_preview.visible and club.binder_sheet.find_child("SheetName", true, false).text.begins_with("The Surveyor"), "and it opens")
	await _focus_accept(club.preview_close)
	await _capture("clubhouse_trophies_plaque")
	scene.career.first_clears.erase("rival.surveyor")
	club.refresh()
	for i in 4: await process_frame

## CASE-INSTALL (owner, 2026-12-25, "Build it" on the clip): the awards that bring the
## trophy case end on the Trophies page, where it waits behind its button. The scene
## plays to its end or is cut short in every way a player can, and always leaves the
## page a fresh visit shows.
func _install_the_case() -> void:
	var club = scene.clubhouse
	var button := func() -> Button: return club.trophy_crown.find_child("InstallCase", true, false)
	var bare := func() -> bool: return club.trophy_crown.find_child("CaseTop", true, false) == null and not club.trophy_grid.get_parent().get_node("CaseGlass").visible
	_check(club.current_tab == "trophies" and button.call() != null and button.call().has_focus() and bare.call()
		and club.trophy_crown.find_child("CaseHint", true, false).text == "Your Trophy Case Has Arrived", "the first title's awards end on the bare Trophies page, its button in hand")
	_check(not _shelf("league.house_campaign").get_node("Plate").visible and _shelf("league.house").get_node("Plate").visible, "until it is up, a piece not yet won has no label")
	await _capture("clubhouse_case_waiting")
	# Left alone it waits, and a phone on its side shows the button too.
	await _tab("goals")
	await _tab("trophies")
	_check(button.call() != null and bare.call() and not _disk().get("club", {}).has("case_installed"), "left without installing, the button waits on the page")
	root.size = Vector2i(PORTRAIT.y, PORTRAIT.x)
	for i in 10: await process_frame
	_check(button.call() != null and club.pages.trophies.get_parent().get_global_rect().encloses(button.call().get_global_rect()), "a phone on its side shows the whole button")
	root.size = PORTRAIT
	for i in 10: await process_frame
	# The whole scene, by touch.
	await _tap(button.call())
	var show = club.installing
	_check(show != null and _disk().get("club", {}).get("case_installed", false) == true, "a tap starts the install, and it is saved at once")
	if show == null: return
	await _wait_for(func(): return show.now >= 0.7, "the gust", 120)
	await _tap_at(club.pages.board.get_parent().get_global_rect().position + Vector2(-8, -8)) # beside the page: no skip
	_check(club.installing == show and show.hero == "Trophy_league_house" and show._behind.visible and _shelf("league.house_campaign").get_node("Plate").modulate.a == 0.0,
		"the bare page is still there while the cabinet waits, and the title that won it is the one to light last")
	await _capture("clubhouse_case_gust")
	await _wait_for(func(): return show.now >= show.LAND - 0.25, "the drop", 180)
	await _capture("clubhouse_case_drop")
	await _wait_for(func(): return show.now >= show.LAMPS + 0.6, "the lamps", 300)
	var lit := func(id: String) -> float: return float(_shelf(id).get_meta("power", 1.0))
	_check(lit.call("league.house_campaign") > 0.5 and lit.call("league.house") == 0.0 and _shelf("league.house_campaign").get_node("Plate").modulate.a == 0.0
		and club.trophy_grid.get_parent().get_node("CaseGlass").visible, "behind the glass the lamps come on one by one, the title's not yet, and no name shows")
	await _capture("clubhouse_case_lamps")
	await _wait_for(func(): return show.now >= show.title_at + 0.4, "the title", 300)
	_check(lit.call("league.house") > 0.5 and _shelf("league.house_campaign").get_node("Plate").modulate.a == 0.0, "the title lights last, before the names")
	await _capture("clubhouse_case_title")
	var sounds: int = show.played
	await _wait_for(func(): return club.installing == null, "the install ends by itself", 400)
	_check(sounds >= 20, "the scene is heard (%d sounds)" % sounds)
	await _case_stands("played to its end")
	# Cut short, each time from the button again.
	for way in ["tap", "key", "tab", "turn", "calm"]:
		scene.career.club.clear()
		if way == "calm": scene.throw_settings.reduced_motion = true
		club.refresh()
		for i in 4: await process_frame
		await _focus_accept(button.call())
		show = club.installing
		_check(show != null, "the install starts again (%s)" % way)
		if show == null: continue
		await _wait_for(func(): return show.now >= {"tap": 2.0, "key": 1.0, "tab": 3.0, "turn": 5.0, "calm": 0.5}[way], "partway (%s)" % way, 400)
		match way:
			"tap": await _tap_at(club.pages.trophies.get_parent().get_global_rect().get_center())
			"key":
				await _action("ui_accept")
				_check(_shelf("league.house").has_focus(), "skipped by key, the keys go on from the new trophy")
			"tab":
				await _tab("goals")
				_check(club.installing == null, "another tab ends the install")
				await _tab("trophies")
			"turn":
				root.size = Vector2i(PORTRAIT.y, PORTRAIT.x)
				for i in 10: await process_frame
				_check(club.installing == null and _lamps_off() < 1.0, "turning the phone ends the install, each lamp over its piece")
				root.size = PORTRAIT
				for i in 10: await process_frame
			"calm":
				_check(show.calm and show._ghosts.is_empty() and club.position.y == 0.0 and show._body.position.y == show._rest.y, "with Reduced Motion nothing flies, falls or shakes")
				await _wait_for(func(): return club.installing == null, "the calm install ends", 400)
				_check(show == null or not is_instance_valid(show) or show.end_at < 5.0, "and it is shorter")
				scene.throw_settings.reduced_motion = false
		_check(club.installing == null, "the install is over (%s)" % way)
		await _case_stands(way)
	_check(_disk().get("club", {}).get("case_installed", false) == true and button.call() == null, "installed, the button does not come back")

## Owner, 2026-12-25, of the ring left round a tapped trophy: "Anyway we can drop that
## highlight box?" A finger leaves none; the keys still show where they are.
func _no_box_after_a_tap() -> void:
	var club = scene.clubhouse
	var piece := _shelf("league.house")
	await _tap(piece)
	_check(club.binder_preview.visible, "a tapped trophy opens")
	await _tap(club.preview_close)
	_check(not club.binder_preview.visible and piece.has_focus() and not club.ringed(piece), "closed by a tap, the trophy has no box round it")
	await _capture("clubhouse_trophy_tapped")
	await _action("ui_accept")
	_check(club.binder_preview.visible, "the keys go on from the same trophy")
	await _action("ui_accept")
	_check(not club.binder_preview.visible and club.ringed(piece), "closed by a key, its ring shows where the keys are")
	await _capture("clubhouse_trophy_keyed")
	await _tap(piece)
	await _tap(club.preview_close)
	_check(not club.ringed(piece), "and a tap takes it away again")

## The page after an install is the page a fresh visit lays out, piece for piece.
func _case_stands(way: String) -> void:
	var club = scene.clubhouse
	var look := func() -> Array:
		var out: Array = [club.position, club.pages.trophies.position, club.pages.trophies.modulate, club.trophy_crown.find_child("CrownText", true, false).text]
		var glass: Control = club.trophy_grid.get_parent().get_node("CaseGlass")
		out.append_array([glass.get_global_rect(), glass.visible, glass.modulate, glass.get_parent().clip_contents])
		for piece in club.trophy_grid.find_children("Trophy_*", "VBoxContainer", true, false):
			var plate: Control = piece.get_node("Plate")
			out.append([piece.name, piece.get_global_rect(), piece.is_visible_in_tree(), piece.get_node("Stage/Art").modulate, plate.modulate, plate.scale, plate.visible, piece.get_meta("power", 1.0), piece.focus_mode])
		return out
	for i in 4: await process_frame
	_check(club.find_child("BarePage", true, false) == null and club.find_child("CaseInstall", true, false) == null, "the install leaves nothing behind (%s)" % way)
	var after: Array = look.call()
	club.refresh()
	for i in 4: await process_frame
	var fresh: Array = look.call()
	var differs: Array = range(after.size()).filter(func(i): return i >= fresh.size() or str(after[i]) != str(fresh[i])).map(func(i): return after[i])
	_check(differs.is_empty() and after.size() == fresh.size(), "the page is the one a fresh visit shows (%s): %s" % [way, str(differs.slice(0, 2))])

func _tap_at(at: Vector2) -> void:
	for down in [true, false]:
		var touch := InputEventMouseButton.new()
		touch.button_index = MOUSE_BUTTON_LEFT
		touch.pressed = down
		touch.position = root.get_final_transform() * at
		touch.global_position = touch.position
		Input.parse_input_event(touch)
		await process_frame

## How far the worst-placed lamp of the case hangs from its piece's middle.
func _lamps_off() -> float:
	var worst := 0.0
	for tier in scene.clubhouse.trophy_grid.get_children().filter(func(n): return n is VBoxContainer):
		var row: Control = tier.get_children().filter(func(n): return n is HBoxContainer)[0]
		if not tier.has_meta("lamps"): return INF
		for i in row.get_child_count():
			var piece: Control = row.get_child(i)
			worst = maxf(worst, absf(tier.get_meta("lamps")[i] - row.position.x - piece.position.x - piece.size.x / 2))
	return worst

func _earned(id: String) -> bool:
	var box := _shelf(id)
	return box != null and not box.find_child("Name", true, false).text.ends_with("(not yet)")

func _back_to_clubhouse() -> void:
	await _focus_accept(lab.hud.menu_button)
	await _through_awards()
	await _wait_for(func(): return scene.screen == "menu" and scene.lab == null and scene.clubhouse.visible, "the Clubhouse after the result", 400)
	lab = null

## Scrolls the Binder to its end, a group at a time; how many cards it then holds.
func _binder_to_end(club) -> int:
	var page: ScrollContainer = club.pages.binder.get_parent()
	for pull in 40:
		var before: int = club.binder_grid.get_child_count()
		page.scroll_vertical = 100000
		for i in 14: await process_frame
		if club.binder_grid.get_child_count() == before: break
	return club.binder_grid.get_child_count()

## BINDER-GROUPS (owner, 2026-12-24: "Need to load about 27 at a time (a multiple of
## however many fit in a row), then let the player scroll to the bottom to trigger
## loading the next group."): full rows only, nothing more until the page nears its
## end, and the cards already there stay.
func _binder_groups(club) -> void:
	var page: ScrollContainer = club.pages.binder.get_parent()
	var grid: Control = club.binder_grid
	for i in 20: await process_frame
	_check(grid.get_child_count() == 27, "the Binder opens with 27 cards, nine rows of three, and waits (%d)" % grid.get_child_count())
	page.scroll_vertical = 200
	for i in 14: await process_frame
	_check(grid.get_child_count() == 27, "a small scroll loads nothing more (%d)" % grid.get_child_count())
	var first: Control = grid.get_child(0)
	page.scroll_vertical = 100000
	await process_frame
	await process_frame
	_check(grid.get_child_count() < 54, "the next group comes a row a frame, not all at once (%d)" % grid.get_child_count())
	var at := page.scroll_vertical
	for i in 14: await process_frame
	_check(grid.get_child_count() == 54 and grid.get_child(0) == first and page.scroll_vertical == at,
		"the page's end brings the next 27, under the cards already there (%d)" % grid.get_child_count())
	_check(await _binder_to_end(club) == 242, "scrolling on brings every card (%d)" % grid.get_child_count())
	_check(page.get_global_rect().end.y - grid.get_child(-1).get_global_rect().end.y <= 40.0 and club.pages.binder.find_child("BinderNote", true, false) == null,
		"the page ends at its last card, with no note under it")
	# A wide window: a group is as near 27 as full rows allow, and a group never ends mid-row.
	root.size = Vector2i(1280, 720)
	await _focus_accept(club.filter_button(""))
	for i in 20: await process_frame
	var tops := {}
	for card in grid.get_children(): tops[card.global_position.y] = tops.get(card.global_position.y, 0) + 1
	var rows: Array = tops.values()
	_check(rows[0] > 3 and rows.all(func(n): return n == rows[0]) and grid.get_child_count() == rows[0] * roundi(27.0 / rows[0]) and page.scroll_vertical == 0,
		"a wide Binder opens with full rows, about 27 cards (%s)" % str(rows))
	root.size = PORTRAIT
	for i in 6: await process_frame
	# Away and back: the Binder opens at its top with the first group again.
	await _tab("goals")
	await _tab("binder")
	_check(grid.get_child_count() == 27 and page.scroll_vertical == 0, "opened again, the Binder is its first group (%d)" % grid.get_child_count())
	# A kit has no rules text: its sheet leaves the line out.
	await _card("kit.house")
	_check(club.selected_item == "kit.house" and club.binder_sheet.find_child("SheetRules", true, false) == null, "a kit's sheet shows no lone dash")
	await _focus_accept(club.preview_close)
	await _focus_accept(club.filter_button(""))

func _stage_one_clubhouse() -> void:
	var club = scene.clubhouse
	await _tab("binder", true)
	_check(club.binder_counts.text == "86 Locked · 156 Available · 0 Discovered · 0 Mastered", "a fresh binder: %s" % club.binder_counts.text)
	var tiles: Array = club.binder_stats.get_children().map(func(t): return t.get_child(0).get_child(0).text + " " + t.get_child(0).get_child(1).text)
	_check(" · ".join(tiles) == club.binder_counts.text, "the binder's tiles show the same counts: %s" % str(tiles))
	var cards: Array = club.binder_grid.get_children()
	_check(is_equal_approx(cards[2].global_position.y, cards[0].global_position.y) and not is_equal_approx(cards[3].global_position.y, cards[0].global_position.y)
		and cards[2].get_global_rect().end.x <= club.size.x, "a phone's binder is three cards across")
	await _binder_groups(club)
	# Owner (2026-11-17): in landscape the category tabs and the cards are centred.
	root.size = Vector2i(1000, 506)
	for i in 6: await process_frame
	var page: Rect2 = club.pages.binder.get_global_rect()
	var shown: Array = club.binder_grid.get_children().filter(func(c): return c.visible and not c.is_queued_for_deletion()) # the grid is rebuilt for the new width
	var row: Array = shown.filter(func(c): return is_equal_approx(c.global_position.y, shown[0].global_position.y))
	var strip: Rect2 = club.binder_tabs.get_global_rect()
	var tabs: Array = club.binder_filters.get_children().filter(func(c): return not c.is_queued_for_deletion())
	var gaps := [row[0].global_position.x - page.position.x, page.end.x - row[-1].get_global_rect().end.x,
		tabs[0].global_position.x - strip.position.x, strip.end.x - tabs[-1].get_global_rect().end.x]
	_check(row.size() > 3 and absf(gaps[0] - gaps[1]) <= 4.0 and gaps[2] > 40.0 and absf(gaps[2] - gaps[3]) <= 4.0,
		"in landscape the Binder's cards and tabs are centred (gaps %s)" % str(gaps.map(func(g): return roundi(g))))
	root.size = PORTRAIT
	for i in 6: await process_frame
	await _focus_accept(club.filter_button("charm"))
	_check(club.category == "charm" and club.binder_grid.get_child_count() == 27 and club.pages.binder.get_parent().scroll_vertical == 0,
		"a category opens at its top with its first 27 cards (BINDER-GROUPS)")
	_check(await _binder_to_end(club) == 101, "the Charms filter shows the hundred and one Charms (Salvage's, Royal's, Spectral's and Foundry's included, E22-L06)")
	await _focus_accept(club.filter_button("charm")) # its top again
	# UI-90: the cards near the screen get their pictures a few a frame; those far
	# down the page wait until they are scrolled near.
	for i in 12: await process_frame
	var first_card = club.binder_grid.get_child(0)
	var last_card = club.binder_grid.get_child(-1) # the first group's: a screen or more below the page
	_check(not first_card.art_deferred and first_card.art.texture != null and last_card.art_deferred and last_card.art.texture == null,
		"Binder pictures load near the screen first (first card %s, last card %s)" % ["loaded" if not first_card.art_deferred else "waiting", "waiting" if last_card.art_deferred else "loaded"])
	var encore := await _card("charm.encore")
	_check(encore.state == "locked" and club.selected_item == "charm.encore" and club.binder_detail.text.contains("Unlock: Beat The Surveyor (House League)")
		and club.binder_art.get_child(0) is TextureRect and club.binder_art.get_child(0).texture == load(encore.asset), "inspecting Encore: Locked, the rival that unlocks it, actual catalogue artwork")
	# UI-8: a tapped card opens in a preview over the page; Close returns to the grid,
	# which has not moved. The categories are tabs above the scrolling page.
	var scroll: ScrollContainer = club.pages.binder.get_parent()
	var grid_y: float = club.binder_grid.global_position.y - scroll.scroll_vertical
	var chosen: Control = club.entry_button("charm.encore")
	_check(club.binder_preview.visible and club.binder_preview.is_ancestor_of(club.binder_detail) and club.binder_preview.is_ancestor_of(club.binder_art)
		and club.preview_close.has_focus(), "the tapped card opens in the preview, its picture and history over the page")
	_check(club.binder_tabs.visible and club.binder_tabs.get_global_rect().end.y <= scroll.global_position.y + 1.0 and club.filter_button("charm").button_pressed,
		"the categories are tabs above the scrolling page, Charms chosen")
	_check(chosen.global_position.x - 3.0 >= scroll.global_position.x and chosen.get_global_rect().end.x + 3.0 <= scroll.get_global_rect().end.x,
		"the page's edges leave room for the chosen card's ring: %s in %s" % [str(chosen.get_global_rect()), str(scroll.get_global_rect())])
	_check(club.binder_preview.get_child(0).color == preload("res://src/presentation/house_ui_theme.gd").SCRIM, "the Binder preview darkens with the game's one scrim (UI-35)")
	# UI-88: the preview is styled, not a wall of text: the name, a state chip, the
	# rules with their amounts in colour, and the Career in a box.
	var sheet: Control = club.binder_sheet
	_check(sheet.is_visible_in_tree() and not club.binder_detail.visible and sheet.find_child("SheetName", true, false).text == "Encore"
		and sheet.find_child("SheetState", true, false).find_children("*", "Label", true, false)[0].text.contains("LOCKED")
		and sheet.find_child("SheetRules", true, false) != null and sheet.find_child("SheetUnlock", true, false) != null
		and sheet.find_child("SheetUnlock", true, false).find_child("Body", true, false).text.contains("Beat The Surveyor"),
		"the Binder preview is a styled sheet: name, Locked chip, rules and the unlock box")
	await _capture("clubhouse_preview")
	await _focus_accept(club.preview_close)
	_check(not club.binder_preview.visible and chosen.has_focus(), "Close returns to the chosen card")
	var kept: Control = club.binder_grid.get_child(0)
	var other: Dictionary = await _card("charm.flat_bonus")
	_check(other.state != "locked" and club.selected_item == "charm.flat_bonus" and club.binder_detail.text != "" and club.binder_preview.visible,
		"choosing another card opens its preview")
	_check(is_instance_valid(kept) and club.binder_grid.get_child(0) == kept, "a tap does not build the Binder's grid again (UI-90)")
	_check(is_equal_approx(club.binder_grid.global_position.y - scroll.scroll_vertical, grid_y), "the grid does not move")
	await _focus_accept(club.preview_close)
	# A finger that lands on a card and drags scrolls the page: the cards pass the drag
	# on, never tilt, and a press that ended in a scroll opens nothing.
	var card: Control = club.entry_button("charm.flat_bonus")
	_check(card.mouse_filter == Control.MOUSE_FILTER_PASS and not card.tilt_enabled, "binder cards pass a drag to the page and do not tilt")
	card.button_down.emit()
	scroll.scroll_vertical += 120
	card.pressed.emit()
	_check(not club.binder_preview.visible and club.selected_item == "charm.flat_bonus", "a press that turned into a scroll opens no preview")
	scroll.scroll_vertical = 0
	encore = await _card("charm.encore")
	await _capture("clubhouse_locked")
	# UI-89, CASE-LOOK: before a League title the Trophies page is bare shelves, no cabinet.
	await _tab("trophies")
	_check(club.trophy_crown.find_child("CrownText", true, false).text == "TROPHIES" and not club.trophy_grid.get_parent().get_node("CaseGlass").visible
		and club.trophy_crown.find_child("CaseHint", true, false) != null and club.trophy_crown.find_child("CaseTop", true, false) == null,
		"before a title the shelves are bare, with how to win the glass")
	await _bare_shelves()
	await _capture("clubhouse_trophies_open")
	await _trophy_scroll_end()
	await _tab("goals")
	await _focus_accept(club.track_button("mastery.mixed_rack"))
	_check(scene.career.tracked == ["mastery.mixed_rack"] and _disk().get("tracked", []) == ["mastery.mixed_rack"]
		and club.track_button("mastery.mixed_rack").tooltip_text == "Following", "following Mixed Rack is saved")
	await _capture("clubhouse_goals")
	await _goal_cards()
	await _tab("board", true)
	_check(scene.career_line.text.contains("Goals: Mixed Rack 0/3") and not scene.career_line.text.contains("Spare Hand"), "the League Board shows the followed goal")
	_check(scene.following.is_visible_in_tree() and scene.career_goals.is_visible_in_tree() and scene.career_goals.get_child_count() == 1
		and scene.career_goals.get_child(0).find_child("Count", true, false).text == "0/3", "the followed goal on the board has a progress bar and its count")
	# Attempt 1: the J06 slice path to the House League title.
	scene.enter.grab_focus()
	await _enter(scene.enter)
	await _assist_on()
	await _division_one()
	await _division_two()
	# E22-L05: the Charms the shop happened to offer (Spectral's items joined the pool),
	# not a fixed one: whichever were owned in the win.
	var owned: Array = lab.run.charms.map(func(e): return e.item_id)
	await _back_to_clubhouse()
	await _install_the_case()
	await _no_box_after_a_tap()
	await _tab("binder")
	_check(_state("pin.wood") == "mastered" and _state("ball.echo") == "mastered" and not owned.is_empty() and owned.all(func(id): return _state(id) == "mastered"),
		"cards owned in the win are Mastered (Charms %s)" % str(owned))
	_check(_state("charm.encore") == "available" and _state("charm.standing_order") == "available" and _state("charm.gold_rush") == "available",
		"both unlocks and never-owned cards are Available")
	await _focus_accept(club.filter_button(""))
	var wood := await _card("pin.wood")
	_check(club.binder_detail.text.contains("Mastered") and club.binder_detail.text.contains("and 1 League win"), "inspecting Wood shows its win")
	var record: Control = club.binder_sheet.find_child("SheetRecord", true, false)
	_check(record != null and record.get_child_count() == 2 and record.get_child(1).find_children("*", "Label", true, false)[0].text == "1",
		"the mastered sheet shows its record as tiles, one League win")
	await _capture("clubhouse_mastered")
	await _tab("trophies")
	_check(_earned("league.house") and _earned("rival.surveyor") and _earned("rival.custodian") and _earned("deco.club_sign")
		and not _earned("league.house_campaign") and not _earned("deco.lane_trim"), "the title, both plaques and the club sign are on the shelf")
	_check(_shelf("deco.trophy_case") == null, "the trophy case is the cabinet, not a piece on its own shelf (UI-91)")
	_check(club.trophy_crown.find_child("CrownText", true, false).text.contains("TROPHY CASE") and club.trophy_grid.get_parent().get_node("CaseGlass").visible
		and club.trophy_crown.find_child("CaseTop", true, false) != null and club.trophy_crown.find_child("CaseHint", true, false) == null,
		"the won trophy case is a glazed cabinet under a gold plate")
	var pieces: Array = club.trophy_grid.find_children("Trophy_*", "VBoxContainer", true, false)
	_check(not pieces.is_empty() and pieces.all(func(p): return p.get_node("Plate").visible and p.focus_mode == Control.FOCUS_ALL),
		"CASE-LOOK: in the case every piece has its label and opens, won or not (%d)" % pieces.size())
	await _capture("clubhouse_trophies")
	# CASE-LOOK: the lamps stay over their pieces when the phone is turned and turned back.
	for turned in [Vector2i(PORTRAIT.y, PORTRAIT.x), PORTRAIT]:
		root.size = turned
		for i in 40: await process_frame
		_check(_lamps_off() < 1.0, "each lamp hangs over its piece at %s (off by %.0f)" % [turned, _lamps_off()])
	# UI-91: a tap opens a piece's preview card. UI-92: the shelf shows only the
	# nameplate, and the preview says what the shelf cannot, without repeating itself.
	var house_title: Control = _shelf("league.house")
	_check(house_title.find_child("Brief", true, false) == null and house_title.find_child("Detail", true, false) == null,
		"a shelf piece shows only its nameplate (UI-92)")
	await _tap(house_title)
	for i in 4: await process_frame
	var story: Label = club.binder_sheet.find_child("SheetStory", true, false).find_child("Body", true, false)
	_check(club.binder_preview.visible and club.binder_sheet.find_child("SheetName", true, false).text == "House League Title"
		and story.text.begins_with("First won on run ") and story.text.contains("beating ") and story.text.contains("final Division"),
		"tapping a trophy opens its preview: when it was won and the champion beaten")
	_check(club.binder_sheet.find_child("SheetRecord", true, false).get_child_count() == 3
		and club.binder_sheet.find_child("SheetQuote", true, false).find_child("Body", true, false).text.begins_with("“")
		and _sheet_texts().filter(func(t): return t.to_lower().contains("won 1 time")).is_empty(),
		"the preview shows the record as tiles and a line from the champion, with no repeated status")
	await _capture("clubhouse_trophy_preview")
	await _focus_accept(club.preview_close)
	_check(not club.binder_preview.visible and house_title.has_focus(), "Close returns to the trophy")
	var plaque: Control = _shelf("rival.surveyor")
	await _focus_accept(plaque)
	_check(club.binder_sheet.find_child("SheetMeta", true, false).text.contains("DIVISION 1")
		and club.binder_sheet.find_child("SheetQuote", true, false) != null, "a plaque names its Division and quotes the rival")
	await _capture("clubhouse_plaque_preview")
	await _focus_accept(club.preview_close)
	var trim: Control = _shelf("deco.lane_trim")
	await _focus_accept(trim)
	_check(club.binder_preview.visible and club.binder_sheet.find_child("SheetStory", true, false).find_child("Label", true, false).text == "TO EARN"
		and club.binder_sheet.find_child("SheetProgress", true, false) != null
		and club.binder_sheet.find_child("SheetQuote", true, false) == null,
		"Enter on a piece not yet earned opens how to earn it, with progress and no rival's line")
	await _capture("clubhouse_unearned_preview")
	await _focus_accept(club.preview_close)
	await _trophy_scroll_end()
	await _ui9_scroll()

## GOALS-CARDS (owner, 2026-12-24: "Ribbon Cards, but with the tapped popup from Ribbon
## Wall"), by touch: a tap on a card opens the goal and nothing else, a tap on its star
## follows it and opens nothing, the tray shows what is followed, a fourth goal is
## refused where it was asked for, and a turned phone lays the cards out in columns.
func _goal_cards() -> void:
	var club = scene.clubhouse
	var page: ScrollContainer = club.pages.goals.get_parent()
	var goals: Array = club.Model.goals(scene.career, scene.career_graph)
	var tray := func() -> Array: return [club.goals_list.find_child("FollowingCount", true, false).text,
		club.goals_list.find_children("Slot_*", "PanelContainer", true, false).size(), club.goals_list.find_children("EmptySlot*", "PanelContainer", true, false).size()]
	_check(tray.call()[0] == "1 of 3" and tray.call()[1] == 1, "the tray shows the followed goal (%s)" % str(tray.call()))
	for goal in goals:
		var card: Control = club.goals_list.card(goal.id)
		var art: TextureRect = card.find_child("Art", true, false)
		_check(art.texture != null and art.texture.get_height() <= 300 and card.find_child("Wins", true, false).find_children("Item_*", "PanelContainer", true, false).size() == goal.items.size()
			and (card.find_child("Pins", true, false) != null) == (goal.threshold <= 5) and card.get_global_rect().end.x <= club.size.x - 15.0,
			"%s's card shows its small ribbon, its progress and the %d items it wins" % [goal.name, goal.items.size()])
	# A card's tap opens the preview; Follow there follows, and Close returns to the card.
	page.ensure_control_visible(club.goals_list.card("mastery.true_curve"))
	for i in 4: await process_frame
	await _tap(club.goals_list.card("mastery.true_curve"))
	for i in 4: await process_frame
	var sheet: Control = club.binder_sheet
	_check(club.binder_preview.visible and sheet.get_node("SheetName").text == "True Curve" and scene.career.tracked == ["mastery.mixed_rack"], "a tap on a card opens its goal and follows nothing")
	_check(sheet.find_child("Item_charm_banana_ball", true, false) != null and "Spin Wax" in _sheet_texts() and "0/3" in _sheet_texts(), "the popup names what the goal wins, with its progress")
	await _capture("clubhouse_goal_preview")
	await _focus_accept(sheet.get_node("SheetFollow"))
	for i in 4: await process_frame
	_check(_disk().get("tracked", []) == ["mastery.mixed_rack", "mastery.true_curve"] and sheet.get_node("SheetFollow").text == "Stop Following" and club.binder_preview.visible,
		"Follow in the popup is saved, and the popup stays")
	await _focus_accept(club.preview_close)
	_check(not club.binder_preview.visible and club.goals_list.card("mastery.true_curve").has_focus(), "Close returns to the goal's card")
	# A star's tap follows its goal and opens nothing.
	page.ensure_control_visible(club.goals_list.card("mastery.spare_hand"))
	for i in 4: await process_frame
	await _tap(club.track_button("mastery.spare_hand"))
	for i in 4: await process_frame
	_check("mastery.spare_hand" in scene.career.tracked and not club.binder_preview.visible and tray.call() == ["3 of 3", 3, 0], "a tap on a star follows the goal and opens nothing (%s)" % str(tray.call()))
	# A fourth is refused, on its own card and in its popup.
	var fourth: String = goals[3].id
	await _focus_accept(club.track_button(fourth))
	var said: Label = club.goals_list.card(fourth).find_child("Refused", true, false)
	_check(said.visible and said.text.contains("follow 3 goals at once") and scene.career.tracked.size() == 3 and not club.track_button(fourth).button_pressed and not club.binder_preview.visible,
		"a fourth goal is refused on its own card")
	await _focus_accept(club.goals_list.card(fourth))
	_check(club.binder_preview.visible, "Enter on a card opens its goal")
	await _focus_accept(sheet.get_node("SheetFollow"))
	_check(sheet.get_node_or_null("SheetRefused") != null and sheet.get_node("SheetFollow").text == "Follow", "and in its popup")
	await _focus_accept(club.preview_close)
	# A slot in the tray opens its goal; the popup can stop following it.
	for id in ["mastery.spare_hand", "mastery.true_curve"]:
		page.scroll_vertical = 0
		for i in 4: await process_frame
		await _tap(club.goals_list.find_child("Slot_" + id.replace(".", "_"), true, false))
		for i in 4: await process_frame
		await _focus_accept(sheet.get_node("SheetFollow"))
		await _focus_accept(club.preview_close)
	_check(scene.career.tracked == ["mastery.mixed_rack"] and tray.call()[0] == "1 of 3", "a slot's popup stops following its goal (%s)" % str(scene.career.tracked))
	# A phone on its side: three columns inside the page, and a popup that fits.
	root.size = Vector2i(1688, 780)
	for i in 8: await process_frame
	var tops: Array = goals.slice(0, 3).map(func(g): return club.goals_list.card(g.id).global_position.y)
	_check(tops[0] == tops[1] and tops[1] == tops[2] and club.goals_list.card(goals[2].id).get_global_rect().end.x <= club.size.x - 15.0, "a wide page lays the cards in three columns")
	await _capture("clubhouse_goals_landscape")
	await _focus_accept(club.goals_list.card("mastery.true_curve"))
	for i in 4: await process_frame
	_check(Rect2(Vector2.ZERO, club.size).grow(1).encloses(club.preview_panel.get_global_rect()), "the popup fits a phone on its side")
	await _capture("clubhouse_goal_preview_landscape")
	await _focus_accept(club.preview_close)
	root.size = PORTRAIT
	for i in 8: await process_frame
	page.scroll_vertical = 0

## Every label's text in the preview sheet.
func _sheet_texts() -> Array:
	return scene.clubhouse.binder_sheet.find_children("*", "Label", true, false).map(func(l): return String(l.text))

func _stage_two_clubhouse() -> void:
	var club = scene.clubhouse
	_check(scene.enter.text == "Start Run" and club.records_label.text.contains("House League · 1 Run") and club.records_label.text.contains("1 Title"),
		"after a restart the board offers Start Run (no saved run, UI-75) and keeps the record")
	var house: Dictionary = scene.carousel.entries[scene.league_sets.find("slice")]
	_check(house.subtitle == "Champion · 1 Title", "UI-75: the House card carries its title (%s)" % house.subtitle)
	var captions: Array = club.league_cards.find_children("Figures", "", true, false).map(func(f): return f.get_child(0).get_child(1).text)
	_check(captions.has("RUN") and not captions.any(func(c): return c.contains("ATTEMPT")), "UI-42: the League Record counts runs (%s)" % str(captions))
	await _tab("binder")
	_check(_state("pin.wood") == "mastered" and _state("charm.encore") == "available", "Mastered and unlocked cards survive the restart")
	await _tab("board")
	scene.enter.grab_focus()
	await _enter(scene.enter)
	_check(not scene.clubhouse_music.playing, "the Clubhouse music stops when an attempt begins")
	await _assist_on()
	_check(lab.career_attempt == 2 and lab.shop.ineligibility(_encore(), lab.run).is_empty(), "attempt 2 has Encore in its pool")
	await _strike_out()
	await _to_shop("opener")
	# Buy the first Charm never owned before, rerolling (a real tap) while none is on offer.
	var bought := ""
	for visit in 4:
		for index in lab.shop.offers.size():
			var offer: Dictionary = lab.shop.offers[index]
			var known: bool = scene.career.items.has(offer.item_id)
			if bought.is_empty() and offer.item_id.begins_with("charm.") and not known and not offer.sold and offer.price <= lab.run.money:
				await _tap(lab.shop_panel.button_for_offer(index))
				await process_frame
				if lab.shop.offers[index].sold:
					bought = offer.item_id
		if not bought.is_empty() or lab.run.money < lab.shop.reroll_cost() + 3:
			break
		await _tap(lab.shop_panel.reroll_button)
		await process_frame
	print("J11 stage=2 bought %s from %s" % [bought, str(lab.shop.offers.map(func(o): return "%s $%d" % [o.item_id, o.price]))])
	_check(not bought.is_empty(), "a Charm never owned before is bought")
	await _leave_shop()
	await _lose()
	await _back_to_clubhouse()
	_check(club.current_tab == "board" and club.records_label.text.contains("House League · 2 Runs") and club.latest_label.text.contains("Encore joins the shop pool"),
		"after the loss the board counts both attempts and still lists the unlocks")
	await _tab("binder")
	_check(_state(bought) == "discovered" and _state("pin.wood") == "mastered" and _state("charm.encore") == "available", "the new Charm is Discovered; earlier rewards stay")
	await _card(bought)
	_check(club.binder_detail.text.contains("Discovered") and club.binder_detail.text.contains("Win a League with it"), "inspecting it explains how to master it")
	await _capture("clubhouse_discovered")
	await _tab("trophies")
	_check(_earned("league.house") and _earned("rival.surveyor") and club.trophy_crown.find_child("CrownText", true, false).text.contains("TROPHY CASE"),
		"a loss takes nothing off the shelf, and the case stays glazed")
	# Return to play: Binder -> League Board -> Try Again.
	await _tab("board", true)
	scene.enter.grab_focus()
	await _enter(scene.enter)
	_check(lab.state == "aim" and lab.career_attempt == 3, "Try Again returns to play")
	await _capture("clubhouse_return")
