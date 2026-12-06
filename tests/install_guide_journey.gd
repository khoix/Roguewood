extends "res://tests/slice_journey.gd"
## JUI87 (UI-87, owner 2026-12-06), in the real game, started as the engine starts it
## so the title comes first:
##   an install icon sits at the title's top right; a tap on it opens the themed
##   install guide over the title, never starting the game;
##   the guide has Android and iPhone & iPad tabs, a drawn phone ringing the button
##   to tap, and four numbered steps with icons (Chrome's menu, Add to Home screen,
##   Install; Safari's Share, Add to Home Screen, Open as Web App, Add);
##   a key pressed under the guide does not start the game; Got It, Escape and a tap
##   on the dim each close it, focus back on the icon; the card fits portrait and
##   landscape; a tap on the title afterwards starts as before.
const LANDSCAPE := Vector2i(800, 450)

func _capture(label: String) -> void:
	print("JUI87 %s screen=%s guide=%s platform=%s" % [label, scene.screen, scene.title.install_guide.visible, scene.title.install_guide.platform])
	if artifact_dir.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(artifact_dir.path_join(label + ".png")) != OK:
		_check(false, "Cannot capture " + label)

func _frames(count: int) -> void:
	for i in count: await process_frame

func _fits(control: Control, label: String) -> void:
	var screen: Rect2 = scene.title.get_global_rect() # the canvas, after the window's stretch
	_check(screen.encloses(control.get_global_rect()), "%s: the card %s fits the screen %s" % [label, control.get_global_rect(), screen])

func _still_title(label: String) -> void:
	_check(scene.screen == "title" and scene.title.visible and not scene.title._leaving, "%s: the title is still up, not starting (screen %s)" % [label, scene.screen])

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--artifact-dir="): artifact_dir = arg.trim_prefix("--artifact-dir=")
	root.size = PORTRAIT
	change_scene_to_file("res://src/bootstrap/bootstrap.tscn")
	await process_frame
	await process_frame
	scene = current_scene
	await _wait_for(func(): return scene.screen == "title" and scene.title.visible, "the title screen")
	await _frames(20) # the title's settle
	var title: Control = scene.title
	var icon: Button = title.install_button
	var guide: Control = title.install_guide
	_check(icon.is_visible_in_tree(), "the install icon shows on the title (not installed)")
	var canvas: Vector2 = title.size
	var corner := Rect2(Vector2(canvas.x - 110, 0), Vector2(110, 110))
	_check(corner.encloses(icon.get_global_rect()), "the install icon sits at the top right (%s)" % icon.get_global_rect())
	_check(icon.get_index() > title.start.get_index(), "the icon is above the full-screen start")
	_check(icon.get_node("Glyph").kind == "install", "the icon is the arrow into a tray")
	await _capture("ui87_title")
	# A tap on the icon opens the guide; the game does not start.
	await _tap(icon)
	await _frames(4)
	_check(guide.visible, "a tap on the install icon opens the guide")
	_still_title("the icon's tap")
	_check(guide.platform == "android" and guide.android_tab.button_pressed and not guide.ios_tab.button_pressed, "the guide opens on Android off the web (%s)" % guide.platform)
	var words: Array[String] = guide.step_texts()
	_check(words.size() == 4, "four Android steps (%d)" % words.size())
	_check(words.size() == 4 and words[0].contains("three dots") and words[1].contains("Add to Home screen") and words[2].contains("Install") and words[3].contains("Home screen"), "Android: Chrome's menu, Add to Home screen, Install, play (%s)" % str(words))
	_check(guide.browser.text == "In Chrome" and guide.phone.platform == "android", "Android: In Chrome, the phone rings Chrome's menu")
	_check(guide.android_tab.get_node("Face/Logo").kind == "android" and guide.ios_tab.get_node("Face/Logo").kind == "apple", "the tabs carry the Android and Apple logos")
	_check(guide.android_tab.get_node("Face/Words").text == "Android" and guide.ios_tab.get_node("Face/Words").text == "iPhone & iPad", "the tabs' names beside their logos")
	for row in guide.steps.get_children():
		_check(row.get_node("Icon/Glyph").kind != "", "%s has its icon" % row.name)
	_check(guide.android_tab.has_focus(), "focus is on the guide's Android tab")
	_fits(guide.card, "portrait Android")
	await _capture("ui87_android")
	# The iPhone & iPad tab.
	await _tap(guide.ios_tab)
	await _frames(4)
	words = guide.step_texts()
	_check(guide.platform == "ios" and guide.ios_tab.button_pressed and not guide.android_tab.button_pressed, "the iPhone & iPad tab shows iOS")
	_check(words.size() == 4 and words[0].contains("Share") and words[1].contains("Add to Home Screen") and words[2].contains("Open as Web App") and words[2].contains("Add"), "iOS: Share, Add to Home Screen, Open as Web App then Add (%s)" % str(words))
	_check(guide.browser.text == "In Safari" and guide.phone.platform == "ios", "iOS: In Safari, the phone rings Share")
	var glyphs: Array = guide.steps.get_children().map(func(row): return row.get_node("Icon/Glyph").kind)
	_check(glyphs == ["share", "plus_square", "toggle", "home"], "iOS step icons (%s)" % str(glyphs))
	_fits(guide.card, "portrait iOS")
	await _capture("ui87_ios")
	# A key under the guide does not start the game.
	for pressed in [true, false]:
		var key := InputEventKey.new()
		key.keycode = KEY_A
		key.physical_keycode = KEY_A
		key.pressed = pressed
		Input.parse_input_event(key)
		await process_frame
	await _frames(3)
	_check(guide.visible, "a key press leaves the guide open")
	_still_title("a key under the guide")
	# Got It closes it, focus back on the icon.
	await _tap(guide.close_button)
	await _frames(3)
	_check(not guide.visible and icon.has_focus(), "Got It closes the guide, focus on the icon")
	_still_title("Got It")
	# Escape closes it.
	await _tap(icon)
	await _frames(3)
	_check(guide.visible and guide.platform == "android", "the guide reopens on the player's platform")
	await _action("ui_cancel")
	await _frames(3)
	_check(not guide.visible, "Escape closes the guide")
	_still_title("Escape")
	# A tap on the dim closes it.
	await _tap(icon)
	await _frames(3)
	var outside := Vector2(title.size.x * 0.5, 6)
	_check(not guide.card.get_global_rect().has_point(outside), "the dim's tap point is outside the card")
	await _touch(outside, true)
	await _touch(outside, false)
	await _frames(3)
	_check(not guide.visible, "a tap on the dim closes the guide")
	_still_title("the dim's tap")
	# Landscape: the phone beside the steps, the card on the screen.
	root.size = LANDSCAPE
	await _frames(6)
	_check(icon.is_visible_in_tree() and Rect2(Vector2(title.size.x - 110, 0), Vector2(110, 110)).encloses(icon.get_global_rect()), "landscape: the icon at the top right (%s)" % icon.get_global_rect())
	await _tap(icon)
	await _frames(6)
	_check(guide.visible and not guide.body.vertical and not guide.subline.visible, "landscape: phone beside the steps, no subline")
	_fits(guide.card, "landscape")
	await _capture("ui87_landscape")
	await _tap(guide.close_button)
	await _frames(3)
	root.size = PORTRAIT
	await _frames(6)
	# The title still starts with a tap.
	await _touch(title.size * Vector2(0.5, 0.6), true)
	await _touch(title.size * Vector2(0.5, 0.6), false)
	await _wait_for(func(): return scene.screen == "menu" and not scene.title.visible, "a tap on the title starts as before")
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if failures.is_empty(): print("ROGUEWOOD_UI87_OK")
	else: printerr("JUI87 failures: " + str(failures))
	quit(0 if failures.is_empty() else 1)
