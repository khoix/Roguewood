extends Node
## E26-W01: browser QA status for the web journey (tests/web/web_journey.mjs).
## Present only in a Web build opened with `?qa=1`; players never get it. Once a
## second, and whenever the screen, lab state or magnifier changes, it prints one console
## line `ROGUEWOOD_WEB {json}` that the browser test reads: where the ball and
## buttons are in window pixels, the lab's state and history, whether a saved
## attempt exists, and the frame rate. It only reads; it never drives the game.
const PREFIX := "ROGUEWOOD_WEB "

var shell: Node
var _last := ""
var _clock := 0.0

static func requested() -> bool:
	if not OS.has_feature("web"):
		return false
	var search = JavaScriptBridge.eval("window.location.search", true)
	return typeof(search) == TYPE_STRING and "qa=1" in search

func _process(delta: float) -> void:
	_clock += delta
	var status := snapshot()
	var key := "%s|%s|%d|%s|%s" % [status.screen, status.get("state", ""), int(status.get("history", 0)), JSON.stringify(status.get("data", {})) + JSON.stringify(status.get("about", {})), str(status.get("loading", {}).get("shown", false))]
	# On a software renderer the periodic snapshot can be many wall-clock seconds apart.
	key += "|" + str(status.art) + JSON.stringify(status.get("top10", {}))
	key += "|" + str(status.get("reticle", {}).get("magnified", false))
	key += "|" + str(status.get("slip", {}).get("open", false)) + "|" + str(status.window)
	if key != _last or _clock >= 1.0:
		_last = key
		_clock = 0.0
		print(PREFIX + JSON.stringify(status))

## Logs pointer input as the game receives it, so a failed browser gesture can be
## diagnosed (event type, window position, engine time).
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		var kind := "drag" if event is InputEventScreenDrag else ("down" if event.pressed else "up")
		print("ROGUEWOOD_WEB_INPUT %s %.1f,%.1f t=%d" % [kind, event.position.x, event.position.y, Time.get_ticks_usec()])

## W19-13f: what the export baked (once: reading a texture back is slow). `previews` counts
## the carousel's rooms and trophies; `rival` is a portrait sheet's width as the game sees
## it and as stored (1536 and 960 on the Web, so every cell keeps its place).
var _baked_art := {}
func _baked() -> Dictionary:
	if _baked_art.is_empty():
		var files := DirAccess.get_files_at("res://league_previews") if DirAccess.dir_exists_absolute("res://league_previews") else PackedStringArray()
		var sheet := preload("res://src/presentation/rival_art.gd").portrait("rival.surveyor", "entrance") as AtlasTexture
		_baked_art = {"previews": Array(files).filter(func(f): return f.begins_with("backdrop.") or f.begins_with("trophy.")).size(),
			"rival": [sheet.atlas.get_width(), sheet.atlas.get_image().get_width()] if sheet != null else []}
	return _baked_art

func snapshot() -> Dictionary:
	var view := get_viewport()
	var to_window := view.get_final_transform()
	var out := {"screen": shell.screen, "fps": Engine.get_frames_per_second(), "window": [view.get_visible_rect().size.x, view.get_visible_rect().size.y],
		"saved": bool(shell._saved_attempt().ok),
		# PERF-1: the engine's own GPU and memory figures (MB), for phone budgets.
		"vram": snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.1),
		"tex": snappedf(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, 0.1),
		"buf": snappedf(Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0, 0.1),
		"mem": snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.1)}
	# W19-13f: which League's art is up, where a Neon pack came from and how many
	# carousel cards have their room and trophy (tests/web/neon_pack.mjs).
	var packs = preload("res://src/platform/league_packs.gd")
	out.art = {"league": shell.content.id, "source": packs.source}
	if shell.carousel != null:
		out.art.next = _point(to_window * shell.carousel.next_button.get_global_rect().get_center())
		out.art.previews = shell.carousel.entries.filter(func(e): return e.get("room") != null and e.get("trophy") != null).size()
	out.art.baked = _baked()
	var pack := shell.get_node_or_null("GettingLeague")
	if pack != null and pack._retry.visible:
		out.art.retry = _point(to_window * pack._retry.get_global_rect().get_center())
	var gfx := get_node_or_null("/root/Graphics")
	if gfx != null:
		out.graphics = {"resolution": gfx.level("resolution"), "textures": gfx.level("textures"), "log": gfx.log_entries.size(),
			"lost": gfx.log_entries.any(func(e): return String(e.get("what", "")).contains("context lost"))}
		# CRASH-1: what earlier sessions left, this one's place, and what a note costs (JW04).
		out.crash = {"entries": gfx.crash.entries, "where": gfx.crash._game.get("where", ""), "text": gfx.crash.text(), "usec": gfx.crash.write_usec, "worst": gfx.crash.worst_usec,
			"log": gfx.log_entries.back() if not gfx.log_entries.is_empty() else {}}
	# UI-7: the title screen, while it is up (its start is the whole screen).
	var title: Control = shell.title
	out.title = {"visible": title != null and title.is_visible_in_tree(), "at": _point(to_window * title.get_global_rect().get_center()) if title != null else [0, 0]}
	# UI-87: the install icon (a browser tab, not the Home Screen app) and the platform
	# the guide would open on, read through the browser.
	if title != null and title.get("install_button") != null:
		out.title.install = title.install_button.is_visible_in_tree()
		out.title.install_platform = preload("res://src/bootstrap/install_guide.gd").default_platform()
	for pair in [["enter", shell.enter], ["continue", shell.continue_button], ["continue_seed", shell.seed_button]]:
		var button: Button = pair[1]
		out[pair[0]] = {"visible": button.is_visible_in_tree(), "at": _point(to_window * button.get_global_rect().get_center())}
	# BETA-1: the build's label on the title's and the Clubhouse's logos.
	out.beta = {"title": title.beta.text if title != null and title.get("beta") != null else "", "clubhouse": shell.clubhouse.beta.text if shell.clubhouse != null and shell.clubhouse.beta != null else ""}
	# DATA-1: the Clubhouse menu's Player Data page.
	out.runs = int(shell.career.get("attempts", 0))
	out.menu = {"visible": shell.club_menu_button.is_visible_in_tree(), "at": _point(to_window * shell.club_menu_button.get_global_rect().get_center())}
	if shell.club_data_list != null:
		var data := {"status": shell.data_status.text if shell.data_status.visible else ""}
		for pair in [["settings", shell.club_menu_list.get_node("ClubGameSettings")], ["entry", shell.club_settings_list.get_node("ClubPlayerData")], ["export", shell.club_data_list.get_node("ExportPlayerData")], ["import", shell.data_import]]:
			var button: Button = pair[1]
			data[pair[0]] = {"visible": button.is_visible_in_tree(), "at": _point(to_window * button.get_global_rect().get_center()), "text": button.text}
		out.data = data
	# ABOUT-1: the menu's About page, its details and its update check.
	if shell.club_about != null:
		var page = shell.club_about
		var about := {"shown": page.is_visible_in_tree(), "version": page.row("Version"), "built": page.row("Built"), "last": page.row("Last update"),
			"platform": page.row("Platform"), "status": page.status.text}
		for pair in [["settings", shell.club_menu_list.get_node("ClubGameSettings")], ["entry", shell.club_settings_list.get_node("ClubAbout")], ["action", page.action], ["back", page.back]]:
			var button: Button = pair[1]
			about[pair[0]] = {"visible": button.is_visible_in_tree(), "at": _point(to_window * button.get_global_rect().get_center()), "text": button.text, "disabled": button.disabled}
		out.about = about
	# W20-17: the Top 10 and Try Seed (tests/web/scores_journey.mjs).
	if shell.scores != null:
		var prompt = shell.scores
		var trying := {"open": prompt.visible, "note": prompt.note.text, "code": prompt.code_text.text}
		for pair in [["entry", shell.club_menu_list.get_node("ClubTrySeed")], ["paste", prompt.paste_button], ["try", prompt.try_button], ["back", prompt.close_button]]:
			var button: Button = pair[1]
			trying[pair[0]] = {"visible": button.is_visible_in_tree(), "at": _point(to_window * button.get_global_rect().get_center())}
		out.try_seed = trying
	if shell.clubhouse != null and shell.clubhouse.scores_page != null:
		var sheet = shell.clubhouse.scores_page
		var open: bool = sheet.visible
		var top := {"open": open, "board": sheet.board, "note": sheet.note.text, "code": sheet.code_text.text, "rows": sheet.row_buttons().size() if open else 0}
		if top.rows > 0: top.first = _point(to_window * sheet.row_buttons()[0].get_global_rect().get_center())
		for pair in [["entry", shell.clubhouse.tab_buttons.scores], ["leagues", sheet.tabs.league], ["endless", sheet.tabs.endless], ["world", sheet.tabs.world], ["copy", sheet.copy_button], ["try", sheet.try_button]]:
			var button: Button = pair[1]
			top[pair[0]] = {"visible": button.is_visible_in_tree(), "at": _point(to_window * button.get_global_rect().get_center()), "text": button.text}
		out.top10 = top
	var lab = shell.lab
	if lab != null and is_instance_valid(lab) and not lab.shared.is_empty():
		out.shared = {"seed": int(lab.equipment_seed), "kit": lab.content.kit.id, "league": lab.content.id}
	if lab != null and is_instance_valid(lab) and lab.lane != null:
		out.state = lab.state
		out.history = lab.history.size()
		out.cancels = int(lab.cancels)
		out.last_cancel = str(lab.last_cancel)
		out.score = int(lab.total_score)
		out.match = int(lab.match_number)
		out.ball = _point(to_window * lab.ball_screen_position())
		out.ball_radius = lab.ball_touch_radius() * to_window.get_scale().x
		if lab.state == "aim":
			var target: Vector2 = lab.get_global_transform() * lab.screen_point(lab.aim_magnifier.target_point())
			out.reticle = {"at": _point(to_window * target), "x": lab.target_x, "magnified": lab.aim_magnifier.visible}
			if lab.roll_index == 2:
				var slip: Button = lab.panels.second_roll
				out.slip = {"at": _point(to_window * slip.get_global_rect().get_center()),
					"visible": slip.is_visible_in_tree(), "pins": lab.lane.pins.size(),
					"standing": slip.preview.get("standing", []), "leave": slip.preview.get("leave", {}),
					"open": lab.roll_details.visible, "back": _point(to_window * lab.roll_details.close_button.get_global_rect().get_center())}
		# MUSIC-LOAD (W18-10): the League's loading screen and its fetched music.
		var theme = lab.get("league_theme")
		var player: AudioStreamPlayer = theme.music if theme != null else null
		out.music = {"playing": player != null and player.playing, "track": player.stream.resource_name if player != null and player.stream != null else "",
			"fetched": preload("res://src/presentation/soundtrack.gd").fetched.keys(), "state": shell.music_fetch.state}
	out.loading = {"shown": shell.loading_shown(), "log": shell.loading_log}
	if shell.loading_shown():
		var play: Button = shell.loading.play_button
		out.loading.play_now = {"visible": play.is_visible_in_tree(), "at": _point(to_window * play.get_global_rect().get_center())}
	return out

static func _point(p: Vector2) -> Array:
	return [snappedf(p.x, 0.1), snappedf(p.y, 0.1)]
