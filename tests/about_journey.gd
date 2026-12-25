extends "res://tests/slice_journey.gd"
## JABOUT (ABOUT-1, owner 2026-12-10: "add a build version check. Also an about page
## to the hamburger menu where I can see version details"): the Clubhouse menu's
## About page, in the real game.
##   1 Menu > About, on screen in portrait: the version details (this native build is
##     not stamped: Development build, Platform, Engine, Graphics, Saves) and no
##     update check; Back returns to the menu with About focused;
##   2 a stamped build (BuildInfo.fake stands in for the Web page's stamp and its
##     version.json): opening checks; the latest build says so and offers Check
##     Again; a newer one on the server offers Update Now, which saves the settings
##     and updates once; a failed check says so and Check Again checks again; the page
##     fits in landscape.
##   Both hold ABOUT-2's Crash Record and Performance Log buttons (owner, 2026-12-25);
##     J11 opens them.
##   BETA-1 (owner, 2026-12-10: "Beta" under the title on the GitHub preview, "bottom
##   right, near the D"): the game starts with the build labelled "Beta" (as
##   `web_post.py --label=Beta` makes the preview); the Clubhouse's logo and the title
##   screen's carry it at the lettering's bottom right, inside the logo.
## The browser's own check and reload are JW01's (tests/web/web_journey.mjs).
const BuildInfo = preload("res://src/platform/build_info.gd")
const LANDSCAPE := Vector2i(1280, 720)

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--artifact-dir="): artifact_dir = arg.trim_prefix("--artifact-dir=")
	root.size = PORTRAIT
	BuildInfo.fake = {"label": "Beta"} # BETA-1: the preview's label; no stamp, no check
	scene = load("res://src/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await _wait_for(func(): return scene.screen == "menu", "menu")
	await _beta()
	await _unstamped()
	await _stamped()
	BuildInfo.fake = {}
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if failures.is_empty(): print("ROGUEWOOD_JABOUT_OK")
	quit(0 if failures.is_empty() else 1)

func _capture(label: String) -> void:
	var page = scene.club_about
	print("JABOUT %s version='%s' status='%s' action='%s'" % [label, page.row("Version"), page.status.text, page.action.text if page.action.visible else "-"])
	if DisplayServer.get_name() == "headless" or artifact_dir.is_empty(): return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(artifact_dir.path_join(label + ".png")) != OK:
		_check(false, "Cannot capture " + label)

## BETA-1: "Beta" at the logo's bottom right, under the D, in the Clubhouse and on the title.
func _beta() -> void:
	await _badge_check(scene.clubhouse.logo, scene.clubhouse.beta, "the Clubhouse")
	await _capture("beta_clubhouse")
	var title: Control = preload("res://src/bootstrap/title_screen.gd").new()
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scene.add_child(title)
	for i in 3: await process_frame
	await _badge_check(title.logo, title.beta, "the title screen")
	await _capture("beta_title")
	title.queue_free()
	await process_frame

func _badge_check(logo: TextureRect, badge: Label, where: String) -> void:
	for i in 2: await process_frame
	_check(logo != null and badge != null and badge.text == "Beta" and badge.is_visible_in_tree(), "BETA-1: %s's logo carries the label" % where)
	if logo == null or badge == null: return
	var art := logo.texture.get_size()
	var k := minf(logo.size.x / art.x, logo.size.y / art.y)
	var drawn := Rect2(logo.global_position + (logo.size - art * k) * 0.5, art * k)
	var box := badge.get_global_rect()
	var d_right := drawn.position.x + 2150.0 * k
	var d_bottom := drawn.position.y + 521.0 * k
	_check(absf(box.end.x - d_right) < 3.0 and box.position.y >= d_bottom - box.size.y * 0.4 and box.position.y <= d_bottom + 6.0,
		"BETA-1: on %s it sits under the D, at the lettering's bottom right (label %s, lettering ends %.0f, %.0f)" % [where, str(box), d_right, d_bottom])
	_check(scene.get_viewport_rect().encloses(box) and box.size.y < (521.0 - 203.0) * k, "BETA-1: on %s it is on screen and smaller than the lettering (%s)" % [where, str(box.size)])

func _open_about() -> void:
	await _tap(scene.club_menu_button)
	await _wait_for(func(): return scene.club_menu.visible, "the Clubhouse menu")
	# A player taps what is drawn: Game Settings, once the menu has laid out. (Tapped
	# as soon as the menu showed, a slow runner could tap the entry's place before
	# layout and miss it: "Timeout: the Game Settings page" on CI #908 and #159.)
	var settings: Button = scene.club_menu_list.get_node("ClubGameSettings")
	await _settled(settings, "the menu laid out")
	await _tap(settings) # W19-13h: under Game Settings
	await _wait_for(func(): return scene.club_settings_list.visible, "the Game Settings page")
	var entry: Button = scene.club_settings_list.get_node("ClubAbout")
	# The menu's entries are laid out a frame after it shows; a player taps what is drawn.
	await _settled(entry, "the Game Settings page laid out")
	_check(entry.is_visible_in_tree() and scene.get_viewport_rect().encloses(entry.get_global_rect()), "About is in the menu, on screen (%s)" % str(entry.get_global_rect()))
	await _tap(entry)
	await _wait_for(func(): return scene.club_about.visible, "the About page")
	for i in 2: await process_frame

## Waits until a control's place on screen holds still for a frame, on screen.
func _settled(control: Control, label: String) -> void:
	var last := [Rect2()]
	await _wait_for(func():
		var rect := control.get_global_rect()
		var still: bool = control.is_visible_in_tree() and rect == last[0] and scene.get_viewport_rect().encloses(rect)
		last[0] = rect
		return still, label)

func _on_screen(page: Control) -> bool:
	var view: Rect2 = scene.get_viewport_rect()
	for node in [page.rows, page.status, page.crash_entry, page.log_entry, page.back] + ([page.action] if page.action.visible else []):
		if not view.encloses(node.get_global_rect()): return false
	return true

func _unstamped() -> void:
	await _open_about()
	var page = scene.club_about
	var engine := Engine.get_version_info()
	_check(page.row("Version") == "Development build" and page.row("Built") == "", "an unstamped build says so (%s)" % page.row("Version"))
	_check(page.row("Platform") == OS.get_name(), "Platform names this one (%s)" % page.row("Platform"))
	_check(page.row("Engine").begins_with("Godot %d.%d.%d · " % [engine.major, engine.minor, engine.patch]), "Engine names Godot and the renderer (%s)" % page.row("Engine"))
	_check(not page.row("Graphics").is_empty(), "Graphics names the adapter (%s)" % page.row("Graphics"))
	_check(page.row("Saves") == "Career v%d · Run v%d" % [scene.store.versions.career, scene.store.versions.attempt], "Saves gives the save formats (%s)" % page.row("Saves"))
	_check(page.row("Last update") == "", "no Last update on a build that never updated itself")
	_check(not page.action.visible and page.status.text == "This build doesn't check for updates." and page.back.has_focus(),
		"an unstamped build offers no check, and Back has the focus (%s)" % page.status.text)
	_check(_on_screen(page), "the page fits in portrait")
	_check(page.find_children("*", "Button", true, false).filter(func(c): return c.is_visible_in_tree()).map(func(c): return c.text) == ["Crash Record", "Performance Log", "Back"],
		"ABOUT-2: About offers the Crash Record and the Performance Log")
	await _capture("about_native")
	await _action("ui_accept")
	await _wait_for(func(): return scene.club_settings_list.visible and not page.visible, "Back to Game Settings")
	_check(scene.club_settings_list.get_node("ClubAbout").has_focus(), "Back returns to Game Settings with About focused")
	scene.close_club_menu()

func _stamped() -> void:
	BuildInfo.fake = {"stamp": "c34330e-20261210034757", "state": "latest", "server": "c34330e-20261210034757", "seen": "c1da83f-20261209120000 -> c34330e-20261210034757"}
	BuildInfo.updates = 0
	await _open_about()
	var page = scene.club_about
	_check(BuildInfo.fake.state == "checking" and page.status.text == "Checking for updates" and page.action.disabled, "opening the page checks (%s)" % page.status.text)
	_check(page.row("Version") == "c34330e" and page.row("Built") == "10 Dec 2026, 03:47 UTC", "Version and Built read the stamp (%s, %s)" % [page.row("Version"), page.row("Built")])
	_check(page.row("Last update") == "c1da83f → c34330e", "Last update names the page's own update (%s)" % page.row("Last update"))
	BuildInfo.fake.state = "latest"
	await process_frame
	_check(page.status.text == "You have the latest version." and page.action.text == "Check Again" and not page.action.disabled, "the latest build says so (%s)" % page.status.text)
	BuildInfo.fake.state = "update"
	BuildInfo.fake.server = "d4e5f60-20261211090000"
	await process_frame
	_check(page.status.text == "A newer version is ready (d4e5f60)." and page.action.text == "Update Now", "a newer build on the server offers Update Now (%s)" % page.status.text)
	_check(_on_screen(page), "the page fits in portrait, with Update Now")
	await _capture("about_update")
	scene.throw_settings["spin_view"] = "flat" if scene.throw_settings.get("spin_view", "depth") == "depth" else "depth"
	var settings_saved := [false]
	scene.club_about.updating.connect(func(): settings_saved[0] = scene.throw_settings.hash() == scene._settings_hash, CONNECT_DEFERRED)
	page.action.grab_focus()
	await _action("ui_accept")
	await process_frame
	_check(BuildInfo.updates == 1 and page.status.text == "Updating" and page.action.disabled, "Update Now updates once (%d, %s)" % [BuildInfo.updates, page.status.text])
	_check(settings_saved[0], "Update Now saves the settings first")
	scene.throw_settings["spin_view"] = "flat" if scene.throw_settings.get("spin_view", "depth") == "depth" else "depth"
	BuildInfo.fake.state = "offline"
	await process_frame
	_check(page.status.text.begins_with("Couldn't reach the server") and page.action.text == "Check Again", "a failed check says so (%s)" % page.status.text)
	await _action("ui_accept")
	await process_frame
	_check(BuildInfo.fake.state == "checking" and BuildInfo.updates == 1, "Check Again checks again, without updating")
	BuildInfo.fake.state = "latest"
	root.size = LANDSCAPE
	for i in 3: await process_frame
	_check(_on_screen(page), "the page fits in landscape")
	await _capture("about_landscape")
	scene.throw_settings.large_text = true # ABOUT-2: the shortest screen the page meets
	scene._apply_large_text()
	for i in 4: await process_frame
	_check(_on_screen(page) and not page.records.vertical, "ABOUT-2: and with Larger Text on, its two records side by side")
	await _capture("about_landscape_large")
	root.size = PORTRAIT
	for i in 4: await process_frame
	_check(_on_screen(page) and page.records.vertical, "ABOUT-2: and upright, one above the other")
	await _capture("about_large")
	scene.throw_settings.large_text = false
	scene._apply_large_text()
	root.size = LANDSCAPE
	for i in 4: await process_frame
	_check(_on_screen(page) and page.records.vertical, "ABOUT-2: off, the page is as it was")
	page.back.grab_focus()
	await _action("ui_accept")
	await _wait_for(func(): return scene.club_settings_list.visible, "Back to Game Settings, in landscape")
	var view: Rect2 = scene.get_viewport_rect()
	var back: Button = scene.club_settings_list.get_node("GameSettingsBack")
	_check(view.encloses(scene.club_settings_list.get_node("ClubOptions").get_global_rect()) and view.encloses(back.get_global_rect()),
		"Game Settings, About included, fits in landscape (Back at %s)" % str(back.get_global_rect()))
	await _capture("game_settings_landscape")
	await _action("ui_cancel")
	await _wait_for(func(): return scene.club_menu_list.visible, "Back to the menu, in landscape")
	var close: Button = scene.club_menu_list.get_node("CloseClubMenu")
	_check(view.encloses(scene.club_menu_list.get_node("ClubHowToPlay").get_global_rect()) and view.encloses(close.get_global_rect()),
		"the menu fits in landscape (Close at %s)" % str(close.get_global_rect()))
	scene.close_club_menu()
	root.size = PORTRAIT
