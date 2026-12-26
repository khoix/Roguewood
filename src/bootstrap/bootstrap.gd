extends Control
## Functional shell; visual treatment remains E11/E12 work.
const ThrowLab = preload("res://src/presentation/throw_lab.gd")
const SaveStore = preload("res://src/persistence/save_store.gd")
const Snapshot = preload("res://src/persistence/attempt_snapshot.gd")
const WebQA = preload("res://src/platform/web_qa.gd")
const LeaguePacks = preload("res://src/platform/league_packs.gd")
const UiTheme = preload("res://src/presentation/house_ui_theme.gd")
const CareerProfile = preload("res://src/persistence/career_profile.gd")
const Contracts = preload("res://src/contracts/contracts.gd")
const FrameBuilder = preload("res://src/rules/frame_builder.gd")
const ContentSet = preload("res://src/rules/content_set.gd")
const UnlockGraph = preload("res://src/career/unlock_graph.gd")
const Clubhouse = preload("res://src/clubhouse/clubhouse.gd")
const LeagueCarousel = preload("res://src/clubhouse/league_carousel.gd")
const ClubhouseModel = preload("res://src/clubhouse/clubhouse_model.gd")
const MatchPanels = preload("res://src/presentation/match_panels.gd")
const TitleScreen = preload("res://src/bootstrap/title_screen.gd")
const Soundtrack = preload("res://src/presentation/soundtrack.gd")
const UiSounds = preload("res://src/presentation/ui_sounds.gd")
const ClubOptions = preload("res://src/clubhouse/clubhouse_options.gd")
const LargeText = preload("res://src/presentation/large_text.gd")
const GlossaryPage = preload("res://src/clubhouse/glossary_page.gd")
const PlayerData = preload("res://src/persistence/player_data.gd")
const DataFiles = preload("res://src/platform/data_files.gd")
const ConfirmOverlay = preload("res://src/presentation/confirm_overlay.gd")
const TutorialCoach = preload("res://src/presentation/tutorial_coach.gd")
const KitCarry = preload("res://src/career/kit_carry.gd")
const RunCode = preload("res://src/rules/run_code.gd")
const TopTen = preload("res://src/presentation/top_ten.gd")
const DeviceScores = preload("res://src/persistence/device_scores.gd")
const RunPass = preload("res://src/platform/run_pass.gd")
const UnsentScores = preload("res://src/platform/unsent_scores.gd")
const MusicFetch = preload("res://src/platform/music_fetch.gd")
const LeagueLoading = preload("res://src/presentation/league_loading.gd")
const Circuit = preload("res://src/rules/around_world.gd")
const AboutPage = preload("res://src/bootstrap/about_page.gd")
## UI-13: the tutorial's practice lane always deals the same cards.
const TUTORIAL_SEED := 7
## W19-13e (Astra's P2 puzzle): Leave One Standing's daily best, beside the saves.
const PUZZLE_RECORD := "anchor_puzzle.cfg"
const Puzzles = preload("res://src/rules/puzzles.gd") # W20-20: the puzzles' data
const PuzzleMenu = preload("res://src/presentation/puzzle_menu.gd") # W20-22
const ScoreLog = preload("res://src/rules/score_log.gd")
const TOUR_LOCK := "Reach Division 8 or win a League title"
const PUZZLE_LINE := "One frame · Leave only the Anchor standing." # W19-13h: the board's line on its card
## Every new run in the real game gets its own random seed and the next run number
## from the Career (owner, 2026-11-19: before, every run entered from the board was
## run 1 with seed 1, so every player saw the same shops and draws). The seed is
## saved with the run, so a restored run carries on exactly as before. Journeys and
## the browser QA run keep seed = run number, for reproducible checks; the tutorial
## and the test Campaign keep their fixed seeds.
var random_runs := false
var session: Dictionary = {}
var screen := "menu"
var heading: Label
var details: Label
var enter: Button
var reset: Button
var back: Button
var league: OptionButton
var carousel: Control # UI-75: the League cards; `league` keeps the choice
var run_actions: HBoxContainer
var play_box: VBoxContainer
var kit: OptionButton
var kit_entries: Array = [] # KIT-1: the picker's rows (KitCarry.picker), one per kit item
var kit_entries_set := "" # the content set they were listed for
var kit_choices := {} # KIT-DEF: the kit id chosen on each League's picker this session
var panel: VBoxContainer
## UI-5 (owner, 2026-11-10): one menu button on every match screen, beside the top
## bar, in place of a row of session buttons. Its sheet lists the entries; more can
## join through add_menu_entry.
var menu_button: Button
var retry_button: Button # W20-22: a puzzle's Retry, beside the menu
var puzzle_select: Button # W20-22: the session menu's way back to the puzzles
var session_menu: Control
var menu_list: VBoxContainer
var resume: Button
var options: Button
## UI-67: the pop-up that asks before Reset My Data, leaving a run and Restart Run.
var confirm: ConfirmOverlay
var lab: ThrowLab
## Throw settings shared by every session. UI-59 (owner, 2026-12-03: "Throw settings
## like sensitivity need to be persistent"): kept in settings.json beside the saves,
## loaded at start and saved whenever they change.
var throw_settings: Dictionary = {}
var _settings_dir := "user://saves"
var _settings_hash := 0
## Session-only keys: the lab fixture's equipment and practice switches (tests set them).
const SESSION_ONLY_SETTINGS := ["practice", "equipment"]
## The owner's Clubhouse music (2026-11-16): the title and the Clubhouse between
## attempts. A League's own music takes over during an attempt.
var clubhouse_music: AudioStreamPlayer
## The owner (2026-11-16): the Clubhouse music starts at the Clubhouse menu, after the
## title's tap (which plays its own sound), never under the title.
var _awaiting_title := false
const TITLE_TAP_SOUND := "res://assets/audio/ui_title_start.wav"
var tap_sound: AudioStreamPlayer
## UI-12 (owner's play notes, 2026-11-16): button taps, and the Clubhouse's own menu.
var ui_sounds: UiSounds
var club_menu_button: Button
var sound_entry: Button # UI-15: the session menu's Sound & Effects
var large_text: LargeText # W21-4
var large_text_entry: CheckButton # W21-4: Larger Text, on the session menu's Game Settings page
var club_large_text: CheckButton # and on the Clubhouse menu's
var graphics_entry: Button # PERF-1: the session menu's Graphics (on its Game Settings page)
var settings_entry: Button # the session menu's Game Settings, as the Clubhouse's
var settings_list: VBoxContainer # the session menu's Game Settings page
var settings_back: Button # that page's Back, to the menu's entries
var how_entry: Button # the session menu's How to Play, as the Clubhouse's
var data_entry: Button # Game Settings' Manage Data in a run
var about_entry: Button # Game Settings' About in a run
var _club_sheet: PanelContainer # the Clubhouse menu's sheet; its shared pages return here
var _menu_page := "" # the session menu's page that is open: "throw", "sound" or ""
var club_menu: Control
var club_menu_list: VBoxContainer
var _return_league := "" # ASTRA-ENDLESS: the board's League while a tour leg (or W20-17's shared seed) plays another
var scores: TopTen # W20-17: a run's code, its end's prompt and Try Seed; the Clubhouse's page has its own
var passes: RunPass # TOP10-TOKEN: what shows the score server that a run was played
var unsent: UnsentScores # TOP10-LATER: the scores still to be posted
var _shared_run := {} # the start a run code named, while its run is on
var club_options: ClubOptions
## UI-24 (owner, 2026-11-19): How to Play offers a choice, the tutorial or Talk the
## Talk (the words the game uses, with pictures), on a second page of the menu sheet.
var club_how_list: VBoxContainer
var club_settings_list: VBoxContainer # W19-13h: the menu's Game Settings page
## DATA-1: the menu's Player Data page, its file layer and an import waiting to be confirmed.
var club_data_list: VBoxContainer
## ABOUT-1: the menu's About page (version details and the update check).
var club_about: VBoxContainer
var data_files: Node
var data_status: Label
var data_import: Button
var data_cancel: Button
var _data_pending: Dictionary = {}
var club_glossary: GlossaryPage
## MUSIC-3 (owner, 2026-12-22): the Endless Tour's track: "only play this during the
## endless selection screen, and at half volume during the loading screens between legs,
## then fading it out and letting the league music play as it's playing now." Then: "play
## endless at half volume during route choice and during the pit stop", and "I want
## endless.mp3 also playing in the shop" (the Tour's: a League's keeps its League's).
const ENDLESS_HALF := 0.5
const ENDLESS_EASE := 0.4 # seconds from silence to full, or from full to half
const ENDLESS_FADE := 1.5 # seconds to fade out, and for the League's track to rise
var endless_music: AudioStreamPlayer
var endless_level := 0.0 # 0..1, easing to _endless_target()
var _league_yields := false # the League's track is down for a stop within a leg
var _endless_peak := 0.0 # the level it fades out from
var _tour_board: Node # the Tour's own board (kits, then routes) while it is open
var music_duck := 1.0 # the Clubhouse music eases to half under its Options
## UI-23 (owner, 2026-11-19): leaving a run for the Clubhouse is a slow fade: the
## screen and the run's music fade out together (EXIT_OUT). UI-25 (owner, the same
## day): the fade follows the award ceremony, and there is no fade into the
## Clubhouse: after a moment in the dark (EXIT_HOLD) it is simply there, with its music.
const EXIT_OUT := 1.5 # UI-31 (owner, 2026-11-20): half UI-25's 3 s
const EXIT_HOLD := 0.15
var curtain_layer: CanvasLayer
var curtain: ColorRect
var _score_offered := false # this run's end has had its prompt (TOP10-PROMPT)
var _asking_owed := false # CASE-SCORE: the owed score is on its way to its prompt
var _owed_open := false # and that prompt is open
var exiting := false # leaving a run: its awards, then the fade out
## UI-13 (owner, 2026-11-17): "Learn to Bowl", a guided practice match (the coach).
var coach: TutorialCoach
var tutorial_first_run := false # started by a new player's first Enter League
var _tutorial_return := "" # the League choice to restore when the tutorial ends
var _coach_from := "" # the coach's first step ("" from the start)
## Career record (E09), saved apart from attempts since E10 (career.json); E15
## (ADR 010) adds the validated unlock graph, records and mastery. Restart and
## retry keep it.
var career: Dictionary = {}
var career_graph: Dictionary = {}
var career_line: Label # the full sentence (read by tools and tests); the tiles and bars show it
var career_stats: HBoxContainer
var career_goals: VBoxContainer
var following: Label # UI-9: the caption over the followed goals
var _menu_sheet: PanelContainer
var league_sets: Array = [] # content set behind each League choice
## Owner, 2026-12-06: Leagues still to come show on the board's carousel as
## "Coming Soon" cards after the live ones; none can be entered. A League that goes
## live moves from here to `league_sets`.
const PENDING_LEAGUES := [] # [look, name]; none since Nature went live (E22-L07)
var pending_cards: Array = [] # [look, name] shown after the live Leagues
var _pending_card := -1 # the carousel's index while a pending card (or Puzzle Challenge) is in the middle
var puzzle_menu: Control # W20-22: Puzzle Challenge's menu, while it is up
var puzzle_racks := {} # W20-24: pattern puzzle id -> the rack the player last built (this session)
var puzzle_card := false # W19-13h: Puzzle Challenge's card follows the Leagues on the carousel
## The Clubhouse (E16): the home screen; its League Board holds the panel below.
var clubhouse: Clubhouse
## UI-7: the title screen over the Clubhouse when the game starts (null when the
## shell is embedded by a journey or tool, which opens at the Clubhouse).
var title: Control
## E10 saves: user://saves, or --save-dir=<path> for tests.
var store: RefCounted
var continue_button: Button
var seed_gap: Control # between the two rows
var seed_button: Button # SEED-SAVE: continue the run started from a run code
var notice: Label
var save_notice := ""
## The content set every attempt this run plays (E13): the slice, or --content=lab.
var content: Dictionary = {}
## MUSIC-LOAD (W18-10): the Web build fetches the League tracks (MusicFetch), and a
## League run starts behind its own loading screen while the stage is drawn and the
## track arrives. Natively the tracks are in the game, and the screen shows only when
## a test asks (`loading_always`), so the journeys keep their timing.
var music_fetch: MusicFetch
var loading: LeagueLoading
var loading_layer: CanvasLayer
var loading_always := false
var loading_log: Dictionary = {} # the last screen: what it waited for and how long (tests, WebQA)
const LOADING_MIN := 0.6 # seconds: the screen reads as a screen, not a flash
const PLAY_NOW_AFTER := 5.0 # a slow track: offer to play without it
const STAGE_FRAMES := 3 # frames drawn behind the screen before it lifts
const LOADING_SETS := ["house", "neon", "salvage", "royal", "spectral", "foundry", "nature"]

func _ready() -> void:
	_load_settings()
	large_text = LargeText.new() # W21-4
	add_child(large_text)
	if "--text-case-guard" in OS.get_cmdline_user_args():
		add_child(preload("res://src/presentation/text_case_guard.gd").new())
	ui_sounds = UiSounds.new()
	ui_sounds.settings = throw_settings
	add_child(ui_sounds)
	music_fetch = MusicFetch.new()
	music_fetch.name = "MusicFetch"
	add_child(music_fetch)
	music_fetch.arrived.connect(_on_track_arrived)
	_awaiting_title = show_title_on_start()
	random_runs = show_title_on_start() and not WebQA.requested()
	# UI-2: one House theme (frame kit, Pixelify Sans) for every screen.
	theme = UiTheme.build()
	get_window().size_changed.connect(_viewport_layout)
	_viewport_layout()
	clubhouse = Clubhouse.new()
	add_child(clubhouse)
	panel = VBoxContainer.new()
	panel.name = "LeaguePanel"
	panel.custom_minimum_size = Vector2(460, 0)
	panel.add_theme_constant_override("separation", 20)
	clubhouse.adopt_board(panel)
	# UI-9 (owner's play notes, 2026-11-15): the Clubhouse's logo names the game, so
	# the board's own "Roguewood" heading is kept for tools but hidden.
	heading = Label.new()
	heading.text = "Roguewood"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 48)
	heading.hide()
	panel.add_child(heading)
	details = Label.new()
	details.name = "BoardTagline"
	details.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_theme_font_size_override("font_size", 18)
	details.text = "The lanes are waiting."
	panel.add_child(details)
	content = ContentSet.load_set(ContentSet.requested())
	if not content.errors.is_empty():
		push_error("Content set %s invalid: %s" % [content.id, str(content.errors)])
	career_graph = ContentSet.career_graph(content.unlocks)
	if not career_graph.errors.is_empty():
		push_error("Unlock graph invalid: %s" % str(career_graph.errors))
	career_line = Label.new()
	career_line.name = "CareerSummary"
	career_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	career_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	career_line.custom_minimum_size = Vector2(460, 0)
	career_line.hide()
	panel.add_child(career_line)
	# The Career at a glance: a scoreboard of four figures, then each followed goal
	# with its progress (UI-9: one plate, so the figures never look like buttons).
	var scoreboard := PanelContainer.new()
	scoreboard.name = "CareerScoreboard"
	scoreboard.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scoreboard.add_theme_stylebox_override("panel", Clubhouse.scoreboard_style())
	panel.add_child(scoreboard)
	var plate := VBoxContainer.new()
	plate.add_theme_constant_override("separation", 8)
	scoreboard.add_child(plate)
	career_stats = HBoxContainer.new()
	career_stats.name = "CareerStats"
	career_stats.add_theme_constant_override("separation", 0)
	plate.add_child(career_stats)
	following = Clubhouse.caption("Following", "FollowingCaption")
	plate.add_child(following)
	career_goals = VBoxContainer.new()
	career_goals.name = "CareerGoals"
	career_goals.add_theme_constant_override("separation", 6)
	plate.add_child(career_goals)
	# The play card: the choices under their captions, then the action.
	var play := PanelContainer.new()
	play.name = "PlayCard"
	var play_style := StyleBoxFlat.new()
	play_style.bg_color = Color("13232a")
	play_style.border_color = Color("8a6a32")
	play_style.set_border_width_all(2)
	play_style.set_corner_radius_all(10)
	play_style.set_content_margin_all(14)
	play.add_theme_stylebox_override("panel", play_style)
	play.mouse_filter = Control.MOUSE_FILTER_PASS # UI-77: a drag on the card scrolls the board
	panel.add_child(play)
	play_box = VBoxContainer.new()
	play_box.name = "PlayBox"
	play_box.add_theme_constant_override("separation", 6)
	play.add_child(play_box)
	league = OptionButton.new()
	league.name = "LeagueChoice"
	league.add_item(content.get("name", "House League"))
	league_sets = [content.id]
	if content.id == "house":
		# E22-L02: the production board lists every live League.
		league.add_item(ContentSet.load_set("neon").get("name", "Neon League"))
		league_sets.append("neon")
		league.add_item(ContentSet.load_set("salvage").get("name", "Salvage League")) # E22-L03
		league_sets.append("salvage")
		league.add_item(ContentSet.load_set("royal").get("name", "Royal League")) # E22-L04 (opened by the House title)
		league_sets.append("royal")
		league.add_item(ContentSet.load_set("spectral").get("name", "Spectral League")) # E22-L05 (any three of the first four titles)
		league_sets.append("spectral")
		league.add_item(ContentSet.load_set("foundry").get("name", "Foundry League")) # E22-L06 (any three of the first five titles, LEAGUE-ACCESS)
		league_sets.append("foundry")
		league.add_item(ContentSet.load_set("nature").get("name", "Nature League")) # E22-L07 (any four of the first six titles, LEAGUE-ACCESS)
		league_sets.append("nature")
		pending_cards = PENDING_LEAGUES
	if content.id == "slice":
		# The provisional seeded campaign (E14) is a test fixture, not a League: it is
		# offered only beside the test slice, for J09 (owner, 2026-11-18).
		league.add_item("House Campaign · 8 Divisions (provisional)")
		league_sets.append("campaign")
	if league_sets.size() > 1:
		league.item_selected.connect(func(index):
			var turned := screen == "menu" # PERF-9: a turn of the carousel on the board
			content = ContentSet.load_set(league_sets[index])
			_show_menu(turned))
	play_box.add_child(league)
	Clubhouse.selector_style(league)
	league.clip_text = true # a long name is cut, never widens the column
	# UI-75 (owner, 2026-12-05): the League is chosen on a looping carousel of its
	# title cards; the list above stays, hidden, as the record of the choice.
	league.hide()
	carousel = LeagueCarousel.new()
	play_box.add_child(carousel)
	puzzle_card = content.id in ContentSet.LEAGUES
	clubhouse.keep_cards = carousel # the grade leaves the cards in their own colours
	carousel.room_changed.connect(func(color): clubhouse.set_room(color))
	carousel.chosen.connect(func(index):
		if index >= league_sets.size():
			# A League still to come: shown, not entered; the board keeps the last live one.
			_pending_card = index
			_show_menu()
			return
		var was_pending := _pending_card >= 0
		_pending_card = -1
		if index == league.selected:
			if was_pending: _show_menu()
			return
		league.select(index)
		league.item_selected.emit(index))
	var gap := Control.new()
	gap.custom_minimum_size.y = 4
	play_box.add_child(gap)
	play_box.add_child(Clubhouse.caption("Kit", "KitCaption"))
	kit = OptionButton.new()
	kit.name = "KitChoice"
	play_box.add_child(kit)
	Clubhouse.selector_style(kit)
	kit.clip_text = true
	_refresh_kits()
	var room := Control.new()
	room.custom_minimum_size.y = 8
	play_box.add_child(room)
	# UI-75: Continue and New Run share a row, half each; with no saved run, Start
	# Run takes the whole row.
	run_actions = HBoxContainer.new()
	run_actions.name = "RunActions"
	run_actions.add_theme_constant_override("separation", 12)
	play_box.add_child(run_actions)
	continue_button = _button(run_actions, "Continue Run", "ContinueAttempt", 0)
	continue_button.pressed.connect(_continue_attempt)
	enter = _button(run_actions, "Start Run", "EnterLeague", 0)
	for action in [continue_button, enter]:
		action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		action.size_flags_stretch_ratio = 1.0
	seed_gap = Control.new()
	play_box.add_child(seed_gap)
	seed_button = _button(play_box, "Continue Seed Run", "ContinueSeed", 0) # _place_seed_action
	seed_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seed_button.pressed.connect(_continue_seed)
	notice = Label.new()
	notice.name = "SaveNotice"
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.custom_minimum_size = Vector2(200, 0)
	notice.add_theme_color_override("font_color", Color(1.0, 0.75, 0.5))
	play_box.add_child(notice)
	var save_dir := "user://saves"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--save-dir="): save_dir = arg.trim_prefix("--save-dir=")
	store = SaveStore.create(save_dir)
	passes = RunPass.new(store)
	add_child(passes)
	unsent = UnsentScores.new(store, passes)
	unsent.may = func() -> bool: return screen == "menu" and not _awaiting_title
	unsent.settled.connect(_score_settled)
	add_child(unsent)
	_load_career()
	clubhouse.graph = career_graph
	clubhouse.settings = throw_settings
	clubhouse.career_changed.connect(_save_career)
	clubhouse.settled.connect(_ask_owed_score, CONNECT_DEFERRED)
	clubhouse.settled.connect(func(): unsent.send(), CONNECT_DEFERRED)
	_build_session_menu()
	_build_club_menu()
	confirm = ConfirmOverlay.new()
	add_child(confirm)
	resized.connect(_place_menu)
	resized.connect(_reveal_mode_action, CONNECT_DEFERRED)
	_viewport_layout()
	enter.pressed.connect(_start_session)
	_show_menu()
	if show_title_on_start():
		_open_title()
	# E26-W01: browser QA status, only in a Web build opened with ?qa=1.
	if WebQA.requested():
		var qa := WebQA.new()
		qa.name = "WebQA"
		qa.shell = self
		add_child(qa)
	if "--bootstrap-smoke" in OS.get_cmdline_user_args():
		print("ROGUEWOOD_BOOT_OK")
		get_tree().quit(0)

## The title opens the game when this shell is the running scene (the real game,
## desktop or web; J01 and the phone tour start it the same way). A journey or tool
## that embeds the shell as a child opens at the Clubhouse, as before.
func show_title_on_start() -> bool:
	return get_tree().current_scene == self

## Plays the Clubhouse track (once started, it keeps its place) at the session's
## Music level; a browser lets it sound from the first tap, which is the title's.
func _play_clubhouse_music() -> void:
	if not Soundtrack.has("clubhouse"): return
	if clubhouse_music == null:
		clubhouse_music = AudioStreamPlayer.new()
		clubhouse_music.name = "ClubhouseMusic"
		clubhouse_music.stream = Soundtrack.stream("clubhouse")
		add_child(clubhouse_music)
	clubhouse_music.volume_db = Soundtrack.level_db(throw_settings) + linear_to_db(maxf(music_duck, 0.0001))
	if not clubhouse_music.playing:
		clubhouse_music.play()

## MUSIC-3: how loud the Endless track should be now: full on the Tour's selection
## screen (its question, Abandon Tour?, included), half on a leg's loading screen, at a
## Pit Stop, at the route choice after a Checkpoint and in the shop after that.
func _endless_target() -> float:
	if is_instance_valid(_tour_board) and _tour_board.is_inside_tree(): return 1.0
	if (loading != null and content.has("tour")) or _tour_stop(): return ENDLESS_HALF
	if screen == "menu" and endless_level > 0.0 and on_tour_card() and confirm != null and confirm.is_open(): return 1.0
	return 0.0

## A stop within a leg: the Pit Stop (its rack too), the route choice or the shop.
func _tour_stop() -> bool:
	return screen == "session" and loading == null and not exiting and content.has("tour") \
		and lab != null and is_instance_valid(lab) and lab.state in ["pit", "routes", "shop"]

## At a stop the League's track gives way, and rises again from where it is after it.
func _yield_league() -> void:
	var stopped := _tour_stop() and Soundtrack.has("endless")
	if stopped == _league_yields: return
	_league_yields = stopped
	if screen != "session" or loading != null or exiting or lab == null or not is_instance_valid(lab): return
	lab.motion.sound.fade_to(0.0 if stopped else 1.0, ENDLESS_EASE if stopped else ENDLESS_FADE)

## Eases the Endless track to its target. On the Web it may still be on its way: the
## Clubhouse's music plays on until it starts.
func _mix_endless(delta: float) -> void:
	_yield_league()
	var target := _endless_target() if Soundtrack.has("endless") else 0.0
	if target <= 0.0 and endless_level <= 0.0: return
	if endless_music == null:
		endless_music = AudioStreamPlayer.new()
		endless_music.name = "EndlessMusic"
		add_child(endless_music)
	if target > 0.0:
		if not endless_music.playing:
			endless_music.stream = Soundtrack.stream("endless")
			endless_music.volume_db = Soundtrack.level_db(throw_settings) + linear_to_db(0.0001)
			endless_music.play()
		_stop_clubhouse_music()
		endless_level = move_toward(endless_level, target, delta / ENDLESS_EASE)
		_endless_peak = endless_level
	else:
		endless_level = move_toward(endless_level, 0.0, delta * _endless_peak / ENDLESS_FADE)
		if screen == "menu" and (clubhouse_music == null or not clubhouse_music.playing): _play_clubhouse_music()
	endless_music.volume_db = Soundtrack.level_db(throw_settings) + linear_to_db(maxf(endless_level, 0.0001))
	if endless_level <= 0.0: endless_music.stop()

## The Endless track gives way to a leg's League track, which starts from its beginning.
func _hand_over_to_league() -> void:
	if not content.has("tour") or lab == null or not is_instance_valid(lab) or lab.motion == null or lab.motion.get("sound") == null: return
	if endless_level <= 0.0 and lab.motion.sound.fade >= 1.0: return # it never played: the League's already does
	lab.motion.sound.raise_music(ENDLESS_FADE)
	var theme = lab.get("league_theme")
	if theme != null and theme.music != null: theme.music.play()

func _stop_clubhouse_music() -> void:
	if clubhouse_music != null:
		clubhouse_music.stop()

## Lets go of the loop when the shell closes, so the audio thread holds no playback
## at exit (as LeagueTheme does).
func _exit_tree() -> void:
	if tap_sound != null:
		tap_sound.stop()
		tap_sound.stream = null
	if clubhouse_music == null and endless_music == null and tap_sound == null and ui_sounds.played == 0: return
	if endless_music != null:
		endless_music.stop()
		endless_music.stream = null
	if clubhouse_music != null:
		clubhouse_music.stop()
		clubhouse_music.stream = null
	if AudioServer.get_driver_name() == "Dummy":
		# As PresentationAudio: under the Dummy driver (journeys) the stopped playback
		# is retired on the next mixer pass, so wait for an actual pass (bounded).
		var stopped_at := Time.get_ticks_usec()
		while Time.get_ticks_usec() - stopped_at < 1000000:
			var sampled_at := Time.get_ticks_usec()
			var since_mix := int(AudioServer.get_time_since_last_mix() * 1000000.0)
			if sampled_at - since_mix > stopped_at: break
			OS.delay_msec(1)

func _open_title() -> void:
	title = TitleScreen.new()
	add_child(title)
	title.started.connect(_title_done)
	screen = "title"
	title.tapped.connect(_title_tapped)
	title.open(bool(throw_settings.get("reduced_motion", false)))

## The tap's sound, at the session's sound-effects level (PresentationAudio's mix).
func _title_tapped() -> void:
	if bool(throw_settings.get("sound_muted", false)) or not ResourceLoader.exists(TITLE_TAP_SOUND): return
	if tap_sound == null:
		tap_sound = AudioStreamPlayer.new()
		tap_sound.name = "TitleTapSound"
		tap_sound.stream = load(TITLE_TAP_SOUND)
		add_child(tap_sound)
	tap_sound.volume_db = linear_to_db(maxf(0.0001, float(throw_settings.get("sound_volume", 0.65)) * 0.35 * 2.0))
	tap_sound.play()

func _title_done() -> void:
	_awaiting_title = false
	screen = "menu"
	_play_clubhouse_music()
	_first_action().grab_focus()
	_ask_owed_score()
	unsent.send()

func _button(parent: Node, label: String, node_name: String, width: float) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = label
	button.custom_minimum_size = Vector2(width, 64)
	parent.add_child(button)
	return button

func _start_session() -> void:
	if not _shared_run.is_empty(): # W20-17: the same start again
		_begin_attempt(1, {}, _shared_run)
		return
	if content.id == "tutorial": # Restart run within the tutorial starts it again
		_begin_tutorial()
		return
	if content.id == "practice": # UI-39: Restart in practice starts practice again
		_begin_attempt(1)
		return
	if on_tour_card():
		open_tour()
		return
	if on_puzzle_card():
		_show_puzzle_menu() # W20-22: the challenge first, then its loading screen
		return
	if _offer_tutorial():
		start_tutorial(true)
		return
	_begin_attempt(1)

## A new player's first Enter League opens the tutorial (the real game only: a shell
## embedded by a journey, and the browser QA run, enter the League as before).
func _offer_tutorial() -> bool:
	return show_title_on_start() and not WebQA.requested() and int(career.get("attempts", 0)) == 0 \
		and not bool(career.get("tutorial", {}).get("seen", false))

## UI-39: How to Play's Practice: the practice lane (content set "practice"), endless
## games with the House Ball. Like the tutorial, nothing counts: a throwaway Career,
## no saves. Leaving returns the League Board to the League chosen before.
func start_practice() -> void:
	if content.id not in ["tutorial", "practice"]: _tutorial_return = content.id
	content = ContentSet.load_set("practice")
	_begin_attempt(1)

## W19-13e (Astra's P2, review item 7): Leave One Standing, on a fresh copy of
## Practice, so the puzzle never touches the League's save. W20-20: the puzzle (its
## rack, Charms and frames) comes from content/puzzles/puzzles.json, and a solve's
## medal is the one thing it gives the Career (record_puzzle_medal).
## W20-22 (owner, 2026-12-18: the selection menu "needs to be before the loading
## screen, not after"): Play Puzzle opens the Puzzle Challenge menu (type, then
## challenge); the pick starts its puzzle here, behind the loading screen. Retry
## starts it again at once, with no loading screen.
## W20-24: a pattern puzzle plays on the rack the player built (spot -> pin id); an
## unbuilt one on its recorded solution's rack.
func start_puzzle(puzzle_id: String = Puzzles.FIRST, built: Dictionary = {}, quick: bool = false) -> void:
	if puzzle_id == Circuit.ID:
		if content.id not in ["tutorial", "practice"]: _tutorial_return = content.id
		content = ContentSet.load_set("practice")
		content.puzzle_record = store.directory.path_join(Circuit.FILE)
		content.puzzle = {"id": Circuit.ID, "family": "world"}
		content.world = true
		content.music = "puzzle"
		_begin_attempt(1)
		return
	var puzzle := Puzzles.find(puzzle_id)
	if puzzle.is_empty():
		push_error("Unknown puzzle: " + puzzle_id)
		return
	if content.id not in ["tutorial", "practice"]: _tutorial_return = content.id
	content = ContentSet.load_set("practice")
	content.puzzle_record = store.directory.path_join(PUZZLE_RECORD)
	content.puzzle = puzzle
	content.music = "puzzle" # MUSIC-2: every puzzle plays the puzzle track
	content.kits[0].pins = Puzzles.built_pins(built) if Puzzles.is_pattern(puzzle) and not built.is_empty() else Puzzles.pins(puzzle)
	content.divisions[0].frames_per_match = int(puzzle.frames)
	if quick: content.puzzle_started = true # from a puzzle's Next: no loading screen, as Retry
	_begin_attempt(1)

## W20-20: a solved puzzle's medal and score, kept in the Career (so Export Player
## Data carries them). The lab itself plays on a throwaway Career.
func record_puzzle_medal(puzzle_id: String, medal: String, score: int) -> void:
	if CareerProfile.record_puzzle(career, puzzle_id, medal, score):
		_save_career()

## Plays the tutorial on its practice lane. first_run: it was the player's first
## Enter League, so its last step (and Skip) go on to the chosen League.
func start_tutorial(first_run: bool = false) -> void:
	tutorial_first_run = first_run
	if content.id not in ["tutorial", "practice"]: _tutorial_return = content.id
	var record: Dictionary = career.get("tutorial", {})
	record["seen"] = true
	career["tutorial"] = record
	_save_career()
	content = ContentSet.load_set("tutorial")
	_begin_tutorial()

func _begin_tutorial(from_step: String = "") -> void:
	_coach_from = from_step
	_begin_attempt(1)

func _attach_coach() -> void:
	_drop_coach()
	coach = TutorialCoach.new()
	coach.name = "TutorialCoach"
	coach.lab = lab
	coach.first_run = tutorial_first_run
	coach.reduced = bool(throw_settings.get("reduced_motion", false))
	add_child(coach)
	lab.chrome.append(coach.card) # a touch on the coach's card is never a throw
	if not _coach_from.is_empty(): coach.step = maxi(coach._index(_coach_from), 0)
	coach.finished.connect(_on_coach_finished, CONNECT_DEFERRED)

## COACH-CARD (W21-19): the lane plays on after Keep Practising, so it lets go of the card
## first. A released game stops when a touch asks a freed card where it is.
func _drop_coach() -> void:
	if coach == null: return
	if is_instance_valid(lab): lab.chrome.erase(coach.card)
	coach.queue_free()
	coach = null

func _on_coach_finished(choice: String) -> void:
	if choice in ["run", "clubhouse", "practice"]:
		career.tutorial["completed"] = true
		_save_career()
	_drop_coach()
	match choice:
		"practice": pass # the practice lane plays on, unguided
		"retry": _begin_tutorial("aim")
		"run", "skip":
			if tutorial_first_run:
				_end_tutorial()
				_begin_attempt(1)
			else:
				exit_to_clubhouse()
		_: exit_to_clubhouse()

## Back to the League the player had chosen.
func _end_tutorial() -> void:
	_drop_coach()
	if content.id in ["tutorial", "practice"]:
		content = ContentSet.load_set(_tutorial_return if not _tutorial_return.is_empty() else league_sets[league.selected])

## The menu button (three bars, drawn; Codex can supply an icon by asset later) and
## its sheet: a dimmed layer over the match with a short list of large entries.
func _build_session_menu() -> void:
	menu_button = Button.new()
	menu_button.name = "SessionMenu"
	menu_button.tooltip_text = "Menu"
	_draw_bars(menu_button)
	menu_button.pressed.connect(open_menu)
	menu_button.hide()
	add_child(menu_button)
	# W20-22 (owner, 2026-12-18: "Both puzzle modes need a quick access minimal
	# 'Retry' button during gameplay to restart the puzzle"): beside the menu, a
	# puzzle's own; one tap starts the try again (no question: a puzzle keeps nothing).
	retry_button = Button.new()
	retry_button.name = "PuzzleRetry"
	retry_button.tooltip_text = "Retry"
	_draw_retry(retry_button)
	retry_button.pressed.connect(retry_puzzle)
	retry_button.hide()
	add_child(retry_button)
	menu_button.visibility_changed.connect(func(): retry_button.visible = menu_button.visible and content.has("puzzle_record") and not content.has("world"))
	session_menu = Control.new()
	session_menu.name = "SessionMenuSheet"
	session_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	session_menu.hide()
	add_child(session_menu)
	var dim := ColorRect.new()
	dim.color = UiTheme.SCRIM # UI-35: one scrim behind every overlay
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(event):
		if (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed: close_menu())
	session_menu.add_child(dim)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	session_menu.add_child(centre)
	var sheet := PanelContainer.new()
	_menu_sheet = sheet
	sheet.add_theme_stylebox_override("panel", UiTheme.frame("menu", 20.0, 18.0))
	centre.add_child(sheet)
	menu_list = VBoxContainer.new()
	menu_list.name = "Entries"
	menu_list.add_theme_constant_override("separation", 10)
	sheet.add_child(menu_list)
	var title := Label.new()
	title.text = "Menu"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	menu_list.add_child(title)
	# UI-15 (owner, 2026-11-18): the same menu as the Clubhouse's. Play notes (owner,
	# 2026-12-18: "All hamburger menus should use the same layout as the Clubhouse
	# one"): Sound & Effects, then Game Settings, its own page with Throw Settings and
	# Graphics (W19-13h's grouping); each page's Back returns to where it was opened.
	resume = add_menu_entry("Resume", "ResumeSession", func(): pass)
	# Play notes (owner, 2026-12-22: "Make the hamburger menu consistent throughout the
	# whole game. For example, About and Manage Data aren't here in puzzle challenge."):
	# How to Play, and every Game Settings entry, as in the Clubhouse; the pages are the
	# Clubhouse's own, moved into this sheet while a run's menu shows them.
	how_entry = add_menu_entry("How to Play", "HowToPlay", func(): pass, false)
	how_entry.pressed.connect(show_session_how)
	sound_entry = add_menu_entry("Sound & Effects", "SoundOptions", func(): pass, false)
	sound_entry.pressed.connect(func(): _open_page("sound"))
	settings_entry = add_menu_entry("Game Settings", "GameSettings", func(): pass, false)
	settings_entry.pressed.connect(show_session_settings)
	# UI-67 (owner, 2026-12-04): leaving and restarting ask in a pop-up over the menu
	# (Restart's button no longer changes to "Press Again"); Cancel leaves the menu open.
	back = add_menu_entry("Clubhouse", "BackToMenu", func(): pass, false)
	back.pressed.connect(ask_leave_run)
	# W20-22 play notes (owner, 2026-12-18: "There no menu option to go back to the
	# puzzle selection"): in a puzzle, back to Puzzle Challenge's menu, on its type.
	puzzle_select = add_menu_entry("Puzzle Select", "PuzzleSelect", func(): pass, false)
	puzzle_select.pressed.connect(back_to_puzzle_select)
	puzzle_select.hide()
	reset = add_menu_entry("Restart Run", "ResetSession", func(): pass, false)
	reset.pressed.connect(ask_restart_run)
	settings_list = VBoxContainer.new()
	settings_list.name = "GameSettingsPage"
	settings_list.add_theme_constant_override("separation", 10)
	settings_list.hide()
	sheet.add_child(settings_list)
	var heading := Label.new()
	heading.text = "Game Settings"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 30)
	settings_list.add_child(heading)
	options = _button(settings_list, "Throw Settings", "ThrowOptions", 320)
	options.pressed.connect(func(): _open_page("throw"))
	large_text_entry = _large_text_toggle(settings_list)
	# PERF-1 (owner, 2026-11-21): resolution and texture detail.
	graphics_entry = _button(settings_list, "Graphics", "GraphicsOptions", 320)
	graphics_entry.pressed.connect(func(): _open_page("graphics"))
	data_entry = _button(settings_list, "Manage Data", "ManageData", 320)
	data_entry.pressed.connect(func():
		_adopt_pages(_menu_sheet)
		show_player_data())
	about_entry = _button(settings_list, "About", "AboutGame", 320)
	about_entry.pressed.connect(func():
		_adopt_pages(_menu_sheet)
		show_about())
	settings_back = _button(settings_list, "Back", "GameSettingsBack", 320)
	settings_back.pressed.connect(session_settings_back)

## The session menu's Game Settings page (as the Clubhouse's), focus on `focus`.
func show_session_settings(focus: Button = null) -> void:
	menu_list.hide()
	settings_list.show()
	(focus if focus != null else options).grab_focus()

## Game Settings' Back: the menu's entries, on Game Settings.
func session_settings_back() -> void:
	settings_list.hide()
	menu_list.show()
	settings_entry.grab_focus()

## True while a run (a League, the Tour, Practice, the tutorial or a puzzle) is on.
func in_run() -> bool:
	return screen == "session"

## The Clubhouse menu's How to Play, Manage Data and About pages, moved into `sheet`
## (the run's menu or the Clubhouse's), so both menus show the very same pages.
func _adopt_pages(sheet: Control) -> void:
	for page in [club_how_list, club_data_list, club_about]:
		if page != null and sheet != null and page.get_parent() != sheet: page.reparent(sheet, false)

## The run's menu's How to Play page, its focus on `focus`.
func show_session_how(focus: String = "ClubPlayTutorial") -> void:
	_adopt_pages(_menu_sheet)
	menu_list.hide()
	settings_list.hide()
	club_how_list.show()
	club_how_list.get_node(focus).grab_focus()

## Manage Data's and About's Back: Game Settings, in whichever menu they are shown.
func _shared_page_back(page: String) -> void:
	if not in_run():
		show_game_settings("ClubPlayerData" if page == "data" else "ClubAbout")
		return
	club_data_list.hide()
	_data_reset()
	club_about.close()
	show_session_settings(data_entry if page == "data" else about_entry)

## In a run, How to Play's Play Tutorial and Practice ask to leave the run first (it is
## saved, as Clubhouse's entry leaves it); in the Clubhouse they start at once.
func _from_how_to_play(start: Callable) -> void:
	if not in_run():
		club_menu.hide()
		_show_club_entries()
		start.call()
		return
	ask_leave_run(start)

## Manage Data's import and reset replace the run in play too: in a run, the game
## first goes back to the Clubhouse without saving anything more, then writes.
func _leave_run_for_data() -> void:
	if not in_run(): return
	session_menu.hide()
	_close_puzzle_menu()
	_show_menu()

## UI-67: "Leave the run?" Its run is saved, so Continue picks it up. `then` runs in
## the Clubhouse once the run has left (How to Play's Play Tutorial and Practice).
func ask_leave_run(then: Callable = Callable()) -> void:
	var saved: bool = content.id not in ["tutorial", "practice"]
	var title := "Leave Puzzle?" if content.has("puzzle_record") else "Leave Practice?"
	var what := "Your run is saved. Continue it from the Clubhouse." if saved else "Head back to the Clubhouse."
	if not _shared_run.is_empty(): what = "This seed run is saved. Continue it from the Clubhouse."
	_ask("Leave This Run?" if saved else title, what,
		"Leave", func():
			close_menu()
			await exit_to_clubhouse()
			if then.is_valid() and screen == "menu": then.call())

## UI-67: "Restart the run?" The run in progress is discarded.
func ask_restart_run() -> void:
	if content.has("world"):
		_ask("Restart Around The World?", "Return to target 1. Your personal best stays.", "Restart", func():
			close_menu()
			_after_score(_restart_world), true)
		return
	if content.has("tour"):
		_ask("Restart Tour?", "Start a new tour with this kit.", "Restart",func():
			close_menu()
			_after_score(_restart_tour),true)
		return
	if not _shared_run.is_empty():
		_ask("Restart Run?", "Start again from the same seed.", "Restart", func():
			close_menu()
			_start_session(), true)
		return
	var puzzle := content.has("puzzle_record")
	_ask("Restart Puzzle?" if puzzle else "Restart Run?",
		"Start the frame again. Your best score stays." if puzzle else "This run ends here and a new one begins. Its progress is lost.", "Restart", func():
		close_menu()
		_after_score(_start_session), true)

func _restart_tour() -> void:
	store.clear("endless")
	var old: Dictionary = content.tour
	exit_to_clubhouse()
	_tour_begin(old.kit,old.opened)

## The pop-up, in the League's look during a run.
func _ask(title: String, text: String, label: String, action: Callable, warning: bool = false) -> void:
	confirm.theme = session_menu.theme if screen == "session" else null
	confirm.ask(title, text, label, action, warning)

## PERF-1: the Graphics autoload (src/platform/graphics.gd).
func graphics() -> Node:
	return get_node("/root/Graphics")

## Three drawn bars on a menu button.
## A circling arrow: Retry.
static func _draw_retry(button: Button) -> void:
	button.draw.connect(func():
		var c := button.size * 0.5
		var r := minf(button.size.x, button.size.y) * 0.24
		button.draw_arc(c, r, deg_to_rad(-60.0), deg_to_rad(230.0), 24, UiTheme.IVORY, 4.0)
		var tip := c + Vector2(cos(deg_to_rad(-60.0)), sin(deg_to_rad(-60.0))) * r
		button.draw_colored_polygon(PackedVector2Array([tip + Vector2(-7, -5), tip + Vector2(6, -6), tip + Vector2(1, 7)]), UiTheme.IVORY))

func _restart_world() -> void:
	var fresh := Circuit.new()
	fresh.best = lab.world.best
	fresh.path = content.puzzle_record
	fresh.restart()
	_start_session()

## W20-22: Retry, the puzzle again from its first roll.
func retry_puzzle() -> void:
	if content.has("world"): return
	if lab == null or not content.has("puzzle_record") or loading_shown(): return
	close_menu()
	_start_session()

static func _draw_bars(button: Button) -> void:
	button.draw.connect(func():
		var w := button.size.x
		var h := button.size.y
		for i in 3:
			var y := h * 0.5 + (i - 1) * 9.0
			button.draw_rect(Rect2(w * 0.5 - 12.0, y - 2.0, 24.0, 4.0), UiTheme.IVORY))

## A page from the session menu: the menu steps aside (the lane stays paused) and
## the page's Back brings it back.
func _open_page(page: String) -> void:
	if lab == null: return
	session_menu.hide()
	_menu_page = page
	if page in ["graphics", "crash", "log"]:
		graphics().open(_page_back.bind(page), page)
	elif page == "sound":
		lab.motion.sound.open()
	else:
		lab.settings_panel.show()
		lab.settings_panel.handedness.grab_focus()

func _page_back(page: String) -> void:
	if _menu_page != page: return
	_menu_page = ""
	open_menu()
	if page == "sound": sound_entry.grab_focus()
	elif page in ["crash", "log"]: # ABOUT-2: from About
		menu_list.hide()
		club_about.resume(page)
	else: show_session_settings(graphics_entry if page == "graphics" else options)

## UI-12 (owner's play notes, 2026-11-16): the Clubhouse's menu, at its top right.
## UI-15 (owner, 2026-11-18): the same entries and pages as a match's menu (Throw
## Settings and Sound & Effects, on the same session settings), each page's Back
## returning here; then Close.
func _build_club_menu() -> void:
	club_menu_button = Button.new()
	club_menu_button.name = "ClubhouseMenu"
	club_menu_button.tooltip_text = "Menu"
	club_menu_button.custom_minimum_size = Vector2(56, 56)
	_draw_bars(club_menu_button)
	club_menu_button.pressed.connect(open_club_menu)
	add_child(club_menu_button)
	club_menu = Control.new()
	club_menu.name = "ClubhouseMenuSheet"
	club_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	club_menu.hide()
	add_child(club_menu)
	var dim := ColorRect.new()
	dim.color = UiTheme.SCRIM # UI-35: one scrim behind every overlay
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(event):
		if (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed: close_club_menu())
	club_menu.add_child(dim)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	club_menu.add_child(centre)
	var sheet := PanelContainer.new()
	_club_sheet = sheet
	sheet.add_theme_stylebox_override("panel", UiTheme.frame("menu", 20.0, 18.0))
	centre.add_child(sheet)
	club_menu_list = VBoxContainer.new()
	club_menu_list.name = "Entries"
	club_menu_list.add_theme_constant_override("separation", 10)
	sheet.add_child(club_menu_list)
	var title_label := Label.new()
	title_label.text = "Menu"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 30)
	club_menu_list.add_child(title_label)
	# UI-13: the tutorial, any time; UI-24: beside Talk the Talk, on How to Play's page.
	var how := _button(club_menu_list, "How to Play", "ClubHowToPlay", 320)
	how.pressed.connect(show_how_to_play)
	# Owner, 2026-12-23: "make an overlay prompt option in the hamburger menu named "Try Seed"."
	_button(club_menu_list, "Try Seed", "ClubTrySeed", 320).pressed.connect(func():
		club_menu.hide()
		scores.open())
	_button(club_menu_list, "Sound & Effects", "ClubSound", 320).pressed.connect(func():
		club_menu.hide()
		club_options.open("sound"))
	# W19-13h (owner, 2026-12-17): "Throw Settings, Graphics, Player Data, and About
	# should go under a new "Game Settings" menu option."
	_button(club_menu_list, "Game Settings", "ClubGameSettings", 320).pressed.connect(func(): show_game_settings())
	var close_button := _button(club_menu_list, "Close", "CloseClubMenu", 320)
	close_button.pressed.connect(close_club_menu)
	_build_how_to_play(sheet)
	_build_game_settings(sheet)
	_build_player_data(sheet)
	club_about = AboutPage.new()
	club_about.make_button = _button
	club_about.save_versions = store.versions if store != null else {}
	club_about.build()
	club_about.hide()
	sheet.add_child(club_about)
	club_about.back_pressed.connect(_shared_page_back.bind("about"))
	club_about.updating.connect(save_settings)
	club_about.record_pressed.connect(open_record)
	club_options = ClubOptions.new()
	club_options.settings = throw_settings
	add_child(club_options)
	scores = TopTen.new()
	scores.settings = throw_settings
	scores.device = DeviceScores.new(store)
	scores.passes = passes
	scores.unsent = unsent
	add_child(scores)
	scores.closed.connect(_scores_closed)
	scores.posted.connect(func(): if _owed_open: store.clear("score"))
	scores.try_requested.connect(_try_run)
	if "scores" in clubhouse.tabs:
		var board := TopTen.new() # TOP10-TAB: the Clubhouse's own
		board.in_club = true
		board.device = scores.device
		board.unsent = unsent
		board.try_requested.connect(_try_run)
		clubhouse.adopt_scores(board)
		board.clip.covered = _club_covered
	club_options.closed.connect(func(page: String):
		if screen != "menu": return
		club_menu.show()
		if page == "sound": club_menu_list.get_node("ClubSound").grab_focus()
		else: show_game_settings("ClubOptions"))

## Something open over the Clubhouse's page. Only its menu leads to any of these.
func _club_covered() -> bool:
	return screen != "menu" or club_menu.visible or scores.visible or confirm.visible or club_options.is_open() or club_glossary.is_open() or graphics().is_open()

## W20-17: back from Try Seed to the menu, or from the run's code to its result.
func _scores_closed() -> void:
	if _owed_open: return # back to the page it was asked over
	if screen == "menu":
		club_menu.show()
		club_menu_list.get_node("ClubTrySeed").grab_focus()
		return
	if lab == null or exiting: return # the run's end prompt: on to where the player was going
	lab.input_paused = false
	if is_instance_valid(lab.hud.scores_button): lab.hud.scores_button.grab_focus()

## A League result's Run tile: the run's own code, to copy.
func _open_result_scores() -> void:
	var entry := RunCode.completed(lab)
	if entry.is_empty(): return
	lab.input_paused = true
	scores.open("league", entry)

## TOP10-PROMPT: the finished League run, Endless Tour or circuit whose end may ask to post
## it, or {}. A shared seed's run, a Tour still going and the browser QA's cannot post.
func _run_to_post() -> Dictionary:
	var entry := _finished_run()
	return entry if entry.is_empty() else entry.merged({"pass": passes.held()})

func _finished_run() -> Dictionary:
	if lab == null or _score_offered or WebQA.requested(): return {}
	if content.has("world"):
		return {"trace": lab.world.trace} if lab.world.finished() else {}
	if content.has("tour"): return Tour.completed(lab.tour) if lab.state == "division_over" else {}
	if content.id not in ContentSet.LEAGUES or not _shared_run.is_empty(): return {}
	return RunCode.completed(lab)

## TOP10-LATER: a score that waited is on the shared board, or never will be. Said on the
## Lanes page and, when it is open, the Top 10's.
func _score_settled(words: String) -> void:
	notice.text = words if notice.text.is_empty() else notice.text + "\n" + words
	notice.show()
	var page: Control = clubhouse.scores_page
	if page != null and page.visible: page.told(words)

## TOP10-TOKEN: a run whose end could ask to post it has the score server's token from its
## start. `fresh`: it was not saved before.
func _play_pass(fresh: bool) -> void:
	if content.has("world"):
		passes.play("world", {}, func(): return {"trace": lab.world.trace}, lab.world.trace.is_empty())
	elif content.has("tour"):
		passes.play("endless", {"seed": int(lab.tour.seed), "kit": lab.tour.kit}, func(): return RunPass.progress_of(lab.tour), fresh and int(lab.tour.leg) == 1)
	elif content.id in ContentSet.LEAGUES and _shared_run.is_empty() and not lab.division.practice:
		passes.play("league", RunCode.of(lab), func(): return {"matches": RunCode.matches(lab)}, fresh)

## Owner, 2026-12-23: "just prompt them at the end of their run after the League's end
## screen, and after the award screen if it triggers, to input their score." On the way
## from a finished run to `then`, whichever way the player leaves it.
func _after_score(then: Callable) -> void:
	if exiting: return
	var entry := _run_to_post()
	if not entry.is_empty():
		exiting = true
		await _offer_score(entry)
		exiting = false
	then.call()

func _offer_score(entry: Dictionary) -> void:
	lab.input_paused = true
	await scores.offer(entry)
	_score_offered = true

## CASE-SCORE (owner, 2026-12-25: "Make sure they don't lose the opportunity to input their
## score when they install the trophy case. It should happen after the install."): the score
## of a run that won the case is kept on disk until it has been asked about, so nothing the
## player does with the case, closing the game included, loses it. It is asked in the
## Clubhouse as soon as the case is up, or is left for later. A board that does not answer
## leaves it owed: the next page asks again. With no shared board it is this device's that
## asks, in the same place. False when it is not kept, to be asked at once.
func _owe_score(entry: Dictionary) -> bool:
	if entry.is_empty() or not TopTen.Scores.available(): return false
	var errors: Array[String] = store.write("score", entry)
	return errors.is_empty()

func _ask_owed_score() -> void:
	if _asking_owed or not _may_ask_owed() or not store.exists("score"): return
	var owed: Dictionary = store.read("score")
	if not owed.ok:
		store.clear("score")
		return
	_asking_owed = true
	var keep := func(): if store.exists("score"): store.write("score", owed.payload) # with its run's newest token
	passes.renewed.connect(keep)
	var focus: Array[Control] = [null]
	var settled: bool = await scores.offer(owed.payload, func() -> bool:
		focus[0] = get_viewport().gui_get_focus_owner()
		_owed_open = _may_ask_owed()
		return _owed_open)
	passes.renewed.disconnect(keep)
	_asking_owed = false
	_owed_open = false
	if not settled: return
	store.clear("score")
	if focus[0] != null and is_instance_valid(focus[0]) and focus[0].is_visible_in_tree(): focus[0].grab_focus()
	elif screen == "menu": clubhouse.tab_buttons[clubhouse.current_tab].grab_focus()

## In the Clubhouse, with nothing over it and no trophy case in the player's hands.
func _may_ask_owed() -> bool:
	return not _awaiting_title and not exiting and not _club_covered() and clubhouse.installing == null \
		and not (clubhouse.current_tab == "trophies" and clubhouse.case_waiting())

## Try Seed: the start a code names, on a throwaway Career. The board's League, the Career
## and the player's own saved run are as they were when it ends. SEED-SAVE (owner,
## 2026-12-24): the run is saved too, apart from the player's own, so it can be continued.
func _try_run(context: Dictionary) -> void:
	if screen != "menu" or not RunCode.valid(context): return
	if _return_league.is_empty(): _return_league = content.id
	content = ContentSet.load_set(context.league)
	club_menu.hide()
	_begin_attempt(1, {}, context)

## W19-13h: the menu's Game Settings page: Throw Settings, Graphics, Manage Data
## (DATA-1's page) and About (ABOUT-1's); each returns here, and Back to the menu.
func _build_game_settings(sheet: Control) -> void:
	club_settings_list = VBoxContainer.new()
	club_settings_list.name = "GameSettings"
	club_settings_list.add_theme_constant_override("separation", 10)
	club_settings_list.hide()
	sheet.add_child(club_settings_list)
	var heading := Label.new()
	heading.text = "Game Settings"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 30)
	club_settings_list.add_child(heading)
	_button(club_settings_list, "Throw Settings", "ClubOptions", 320).pressed.connect(func():
		club_menu.hide()
		club_options.open("throw"))
	club_large_text = _large_text_toggle(club_settings_list)
	_button(club_settings_list, "Graphics", "ClubGraphics", 320).pressed.connect(func():
		club_menu.hide()
		graphics().open(func():
			if screen != "menu": return
			club_menu.show()
			show_game_settings("ClubGraphics")))
	_button(club_settings_list, "Manage Data", "ClubPlayerData", 320).pressed.connect(show_player_data)
	_button(club_settings_list, "About", "ClubAbout", 320).pressed.connect(show_about)
	_button(club_settings_list, "Back", "GameSettingsBack", 320).pressed.connect(func():
		_show_club_entries()
		club_menu_list.get_node("ClubGameSettings").grab_focus())

## The Game Settings page, its focus on `focus` (Throw Settings by default).
func show_game_settings(focus: String = "ClubOptions") -> void:
	_show_club_entries()
	club_menu_list.hide()
	club_settings_list.show()
	club_settings_list.get_node(focus).grab_focus()

## UI-24: How to Play's page in the menu sheet: Play Tutorial (the practice lane,
## UI-13) or Talk the Talk (GlossaryPage); Back returns to the menu's entries.
func _build_how_to_play(sheet: Control) -> void:
	club_how_list = VBoxContainer.new()
	club_how_list.name = "HowToPlay"
	club_how_list.add_theme_constant_override("separation", 10)
	club_how_list.hide()
	sheet.add_child(club_how_list)
	var heading := Label.new()
	heading.text = "How to Play"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 30)
	club_how_list.add_child(heading)
	var tutorial := _button(club_how_list, "Play Tutorial", "ClubPlayTutorial", 320)
	tutorial.pressed.connect(_from_how_to_play.bind(start_tutorial.bind(false)))
	_how_caption("A guided practice lane")
	# UI-39 (owner, 2026-11-21): free practice: the House Ball, endless games.
	var practice := _button(club_how_list, "Practice", "ClubPractice", 320)
	practice.pressed.connect(_from_how_to_play.bind(start_practice))
	_how_caption("The House Ball, no items, endless games")
	var talk := _button(club_how_list, "Talk the Talk", "ClubTalkTheTalk", 320)
	talk.pressed.connect(open_glossary)
	_how_caption("Bowling words, explained with pictures")
	var back_button := _button(club_how_list, "Back", "HowToPlayBack", 320)
	back_button.pressed.connect(how_to_play_back)
	club_glossary = GlossaryPage.new()
	add_child(club_glossary)
	club_glossary.closed.connect(func():
		if in_run() and _menu_page == "glossary": # a run's How to Play
			_menu_page = ""
			open_menu()
			show_session_how("ClubTalkTheTalk")
			return
		if screen != "menu": return
		club_menu.show()
		show_how_to_play("ClubTalkTheTalk"))

## DATA-1 (owner, 2026-12-04: "a way to export/import player data between games"):
## the menu's Player Data page. Export saves the Career, any run in progress and the
## settings to a file (a download on the Web); Import reads one, says what it holds,
## and replaces this game's data only when Replace My Data is pressed.
func _build_player_data(sheet: Control) -> void:
	club_data_list = VBoxContainer.new()
	club_data_list.name = "PlayerData"
	club_data_list.add_theme_constant_override("separation", 10)
	club_data_list.hide()
	sheet.add_child(club_data_list)
	var heading := Label.new()
	heading.text = "Manage Data"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 30)
	club_data_list.add_child(heading)
	var about := _data_caption("Your Career, any run in progress,\nthe Top 10 kept on this device, and\nyour throw and sound settings.\nGraphics stay with this device.")
	about.name = "PlayerDataAbout"
	about.autowrap_mode = TextServer.AUTOWRAP_OFF
	var gap := Control.new() # the buttons' frames and focus ring reach past their rects
	gap.custom_minimum_size.y = 6
	club_data_list.add_child(gap)
	var export_button := _button(club_data_list, "Export to File", "ExportPlayerData", 320)
	export_button.pressed.connect(export_player_data)
	data_import = _button(club_data_list, "Import from File", "ImportPlayerData", 320)
	data_import.pressed.connect(func():
		if _data_pending.is_empty(): import_player_data()
		else: _apply_import())
	data_cancel = _button(club_data_list, "Cancel", "CancelImport", 320)
	data_cancel.pressed.connect(func():
		_data_reset()
		data_import.grab_focus())
	data_cancel.hide()
	# UI-67 (owner, 2026-12-04): "an option to reset data on that submenu", asked in a pop-up.
	var reset_button := _button(club_data_list, "Reset My Data", "ResetPlayerData", 320)
	reset_button.pressed.connect(ask_reset_player_data)
	data_status = _data_caption("")
	data_status.name = "PlayerDataStatus"
	data_status.hide()
	club_data_list.move_child(data_status, about.get_index() + 1) # what happened, read before the buttons
	var back_button := _button(club_data_list, "Back", "PlayerDataBack", 320)
	back_button.pressed.connect(_shared_page_back.bind("data"))
	data_files = DataFiles.new()
	data_files.name = "DataFiles"
	add_child(data_files)
	data_files.picker_button = data_import # the Web opens its picker from this tap
	data_files.saved.connect(func(where: String, error: String):
		_data_say("Could not export: %s." % error if not error.is_empty() else "Exported to %s." % where.get_file(), not error.is_empty()))
	data_files.opened.connect(_import_read)

func _data_caption(text: String) -> Label:
	var caption := Label.new()
	caption.text = text
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.custom_minimum_size.x = 320
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size", 16)
	caption.add_theme_color_override("font_color", Color("9aa8a6"))
	club_data_list.add_child(caption)
	return caption

func show_player_data() -> void:
	club_settings_list.hide()
	if settings_list != null: settings_list.hide()
	_data_reset()
	club_data_list.show()
	club_data_list.get_node("ExportPlayerData").grab_focus()

func export_player_data() -> void:
	_data_reset()
	data_files.save_text(PlayerData.file_name(), PlayerData.export_text(store, _settings_dir))

func import_player_data() -> void:
	_data_reset()
	data_files.open_text()

## A chosen file: checked whole, then described; nothing is written yet.
func _import_read(text: String, error: String) -> void:
	if not club_data_list.visible: return
	if text.is_empty() and error.is_empty(): return # cancelled
	if not error.is_empty():
		_data_say("Could not read the file: %s." % error, true)
		return
	var parsed := PlayerData.parse(text, store)
	if not parsed.ok:
		_data_say(parsed.error, true)
		return
	_data_pending = parsed
	var s := CareerProfile.stats(parsed.career, career_graph.get("objectives", []))
	var run := "a run in progress" if parsed.attempt != null else "no run in progress"
	if parsed.get("endless")!=null: run += " and an Endless Tour"
	var boards: bool = parsed.get("boards") != null
	if boards: run += ", and its own Top 10"
	var when := String(parsed.exported).substr(0, 10)
	_data_say("This file%s: %d rival%s cleared, %d run%s, %s.\nReplace your Career, run%s settings with it?" % [
		" (%s)" % when if not when.is_empty() else "", int(s.rivals), "" if int(s.rivals) == 1 else "s",
		int(s.attempts), "" if int(s.attempts) == 1 else "s", run, ", Top 10 and" if boards else " and"], false)
	data_import.text = "Replace My Data"
	data_files.picker_button = null # this press replaces; it opens no picker
	data_cancel.show()
	data_import.grab_focus()

func _apply_import() -> void:
	var parsed := _data_pending
	_data_reset()
	_leave_run_for_data()
	var errors := PlayerData.apply(parsed, store, _settings_dir)
	if not errors.is_empty():
		_data_say("Could not import: %s." % errors[0], true)
		return
	_load_career()
	_load_settings()
	save_notice = "Player data imported."
	close_club_menu()
	_show_menu()

func ask_reset_player_data() -> void:
	_data_reset()
	_ask("Reset Player Data?", "Your Career, any run in progress, the Top 10 kept on this device, and your throw and sound settings are deleted. This cannot be undone. Export first to keep a copy.",
		"Reset", reset_player_data, true)

## UI-67: a fresh start on this device. Graphics stay, as they do on import.
func reset_player_data() -> void:
	_leave_run_for_data()
	var record: String = store.directory.path_join(PUZZLE_RECORD)
	if FileAccess.file_exists(record): DirAccess.remove_absolute(record)
	store.clear("career")
	store.clear("attempt")
	store.clear("endless")
	store.clear("seed")
	store.clear("score")
	store.clear("boards")
	passes.clear()
	unsent.clear()
	var kept := {}
	for key in SESSION_ONLY_SETTINGS:
		if throw_settings.has(key): kept[key] = throw_settings[key]
	throw_settings.clear()
	throw_settings.merge(kept)
	ClubOptions.SettingsPanel.with_defaults(throw_settings)
	_apply_large_text()
	save_settings()
	_load_career()
	save_notice = "Player data reset."
	close_club_menu()
	_show_menu()

func _data_reset() -> void:
	_data_pending = {}
	if data_import == null: return
	data_import.text = "Import from File"
	data_files.picker_button = data_import
	data_cancel.hide()
	data_status.hide()

func _data_say(text: String, problem: bool) -> void:
	data_status.text = text
	data_status.add_theme_color_override("font_color", Color(1.0, 0.75, 0.5) if problem else UiTheme.IVORY)
	data_status.show()

func _how_caption(text: String) -> void:
	var caption := Label.new()
	caption.text = text
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size", 16)
	caption.add_theme_color_override("font_color", Color("9aa8a6"))
	club_how_list.add_child(caption)

## How to Play's page, its focus on `focus` (Play Tutorial by default).
func show_how_to_play(focus: String = "ClubPlayTutorial") -> void:
	club_menu_list.hide()
	club_how_list.show()
	club_how_list.get_node(focus).grab_focus()

func how_to_play_back() -> void:
	if in_run():
		club_how_list.hide()
		menu_list.show()
		how_entry.grab_focus()
		return
	_show_club_entries()
	club_menu_list.get_node("ClubHowToPlay").grab_focus()

## ABOUT-1: the About page, which checks for a newer build as it opens.
func show_about() -> void:
	club_settings_list.hide()
	if settings_list != null: settings_list.hide()
	club_about.open()

## ABOUT-2: About's Crash Record ("crash") or Performance Log ("log"), over either menu;
## Back returns to About.
func open_record(page: String) -> void:
	if in_run():
		_open_page(page)
		return
	club_menu.hide()
	graphics().open(func():
		if screen != "menu": return
		club_menu.show()
		club_about.resume(page), page)

func _show_club_entries() -> void:
	club_how_list.hide()
	if club_settings_list != null: club_settings_list.hide()
	if club_about != null: club_about.close()
	if club_data_list != null:
		club_data_list.hide()
		_data_reset()
	club_menu_list.show()

func open_glossary() -> void:
	club_menu.hide()
	if in_run():
		session_menu.hide() # the lane stays paused under it, as under a run's other pages
		_menu_page = "glossary"
	club_glossary.discovered_rules(career.get("endless",{}).get("seen",[]))
	club_glossary.open(throw_settings)

func open_club_menu() -> void:
	if screen != "menu": return
	_adopt_pages(_club_sheet)
	_show_club_entries()
	club_menu.show()
	club_menu_list.get_node("ClubHowToPlay").grab_focus()

func close_club_menu() -> void:
	if not club_menu.visible: return
	club_menu.hide()
	_show_club_entries()
	club_menu_button.grab_focus()

## The Clubhouse music eases to half while its Options are open (as a match's music
## does), and while Talk the Talk is (UI-24).
func _process(delta: float) -> void:
	if Engine.get_process_frames() % 30 == 0 and throw_settings.hash() != _settings_hash: save_settings()
	_mix_endless(minf(delta, 0.1)) # one long frame, as a stage is built, is not a whole fade
	if clubhouse_music == null or not clubhouse_music.playing: return
	var dipped := (club_options != null and club_options.is_open()) or (club_glossary != null and club_glossary.is_open())
	music_duck = move_toward(music_duck, 0.5 if dipped else 1.0, delta * 0.5 / 0.4)
	clubhouse_music.volume_db = Soundtrack.level_db(throw_settings) + linear_to_db(maxf(music_duck, 0.0001))

## UI-59: the saved settings, merged into the shared dictionary (every page holds
## this same dictionary). A value of the wrong type is ignored.
func _load_settings() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--save-dir="): _settings_dir = arg.trim_prefix("--save-dir=")
	var text := FileAccess.get_file_as_string(_settings_dir.path_join("settings.json"))
	var data = JSON.parse_string(text) if not text.is_empty() else null
	if data is Dictionary:
		var defaults: Dictionary = ClubOptions.SettingsPanel.DEFAULTS
		for key in data:
			if key in SESSION_ONLY_SETTINGS: continue
			var value = data[key]
			if defaults.has(key) and typeof(value) != typeof(defaults[key]): continue
			if typeof(value) in [TYPE_BOOL, TYPE_FLOAT, TYPE_STRING, TYPE_DICTIONARY]: throw_settings[key] = value
	_settings_hash = throw_settings.hash()
	_apply_large_text()

## W21-4 (owner, 2026-12-24): one switch for the clearer letters and the larger text,
## on both Game Settings pages, off by default.
func _large_text_toggle(list: VBoxContainer) -> CheckButton:
	var toggle := CheckButton.new()
	toggle.name = "LargeTextToggle"
	toggle.text = "Larger Text"
	toggle.custom_minimum_size = Vector2(320, 56)
	toggle.alignment = HORIZONTAL_ALIGNMENT_CENTER
	toggle.set_pressed_no_signal(UiTheme.large)
	toggle.toggled.connect(func(on: bool):
		throw_settings.large_text = on
		_apply_large_text())
	list.add_child(toggle)
	return toggle

## Lays the whole game out again when the setting has changed.
func _apply_large_text() -> void:
	var on := bool(throw_settings.get("large_text", false))
	for toggle in [large_text_entry, club_large_text]:
		if toggle != null: toggle.set_pressed_no_signal(on)
	if UiTheme.large == on: return
	UiTheme.set_large(on)
	if large_text == null: return # nothing is laid out yet
	large_text.refresh()
	_viewport_layout()
	get_tree().root.propagate_call("_large_text_changed")

func save_settings() -> void:
	_settings_hash = throw_settings.hash()
	var kept := {}
	for key in throw_settings:
		if key not in SESSION_ONLY_SETTINGS: kept[key] = throw_settings[key]
	DirAccess.make_dir_recursive_absolute(_settings_dir)
	var file := FileAccess.open(_settings_dir.path_join("settings.json"), FileAccess.WRITE)
	if file != null: file.store_string(JSON.stringify(kept))

func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT] and throw_settings.hash() != _settings_hash:
		save_settings()

## Adds an entry to the session menu and returns its button. `closes` entries close
## the menu before they act, so what they open is not under the sheet.
func add_menu_entry(label: String, node_name: String, action: Callable, closes: bool = true) -> Button:
	var entry := _button(menu_list, label, node_name, 320)
	if closes:
		entry.pressed.connect(func():
			close_menu()
			action.call())
	return entry

func open_menu() -> void:
	if screen != "session": return
	reset.text = "Restart Tour" if content.has("tour") else ("Restart Puzzle" if content.has("puzzle_record") else "Restart Run")
	puzzle_select.visible = content.has("puzzle_record")
	settings_list.hide()
	_adopt_pages(_menu_sheet)
	club_how_list.hide()
	club_data_list.hide()
	_data_reset()
	club_about.close()
	menu_list.show()
	session_menu.show()
	if lab: lab.input_paused = true
	resume.grab_focus()

func close_menu() -> void:
	if not session_menu.visible: return
	session_menu.hide()
	if lab: lab.input_paused = false
	if menu_button.visible: menu_button.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	# UI-15: Escape on a page goes back to its menu; on a menu, closes it.
	if _menu_page != "" and lab != null and event.is_action_pressed("ui_cancel"):
		if _menu_page == "glossary": club_glossary.go_back()
		elif _menu_page == "sound": lab.motion.sound.go_back()
		elif _menu_page in ["graphics", "crash", "log"]: graphics().go_back()
		else: lab.settings_panel.go_back()
		get_viewport().set_input_as_handled()
	elif session_menu != null and session_menu.visible and settings_list.visible and event.is_action_pressed("ui_cancel"):
		session_settings_back() # Game Settings goes back to the menu's entries, as the Clubhouse's
		get_viewport().set_input_as_handled()
	elif session_menu != null and session_menu.visible and club_how_list.is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		how_to_play_back() # a run's How to Play goes back to the menu's entries
		get_viewport().set_input_as_handled()
	elif session_menu != null and session_menu.visible and (club_data_list.is_visible_in_tree() or club_about.is_visible_in_tree()) and event.is_action_pressed("ui_cancel"):
		_shared_page_back("data" if club_data_list.visible else "about") # and Manage Data and About to Game Settings
		get_viewport().set_input_as_handled()
	elif session_menu != null and session_menu.visible and event.is_action_pressed("ui_cancel"):
		close_menu()
		get_viewport().set_input_as_handled()
	elif club_menu != null and club_menu.visible and club_how_list.visible and event.is_action_pressed("ui_cancel"):
		how_to_play_back() # UI-24: How to Play's page goes back to the menu's entries
		get_viewport().set_input_as_handled()
	elif club_menu != null and club_menu.visible and club_settings_list.visible and event.is_action_pressed("ui_cancel"):
		_show_club_entries() # W19-13h: Game Settings goes back to the menu's entries
		club_menu_list.get_node("ClubGameSettings").grab_focus()
		get_viewport().set_input_as_handled()
	elif club_menu != null and club_menu.visible and (club_data_list.visible or club_about.visible) and event.is_action_pressed("ui_cancel"):
		show_game_settings("ClubPlayerData" if club_data_list.visible else "ClubAbout") # and its pages to Game Settings
		get_viewport().set_input_as_handled()
	elif club_menu != null and club_menu.visible and event.is_action_pressed("ui_cancel"):
		close_club_menu()
		get_viewport().set_input_as_handled()
	elif club_glossary != null and club_glossary.is_open() and event.is_action_pressed("ui_cancel"):
		club_glossary.go_back()
		get_viewport().set_input_as_handled()
	elif club_options != null and club_options.is_open() and event.is_action_pressed("ui_cancel"):
		club_options.go_back()
		get_viewport().set_input_as_handled()

## Beside the top bar, where MatchPanels leaves room for it.
func _place_menu() -> void:
	if menu_button == null: return
	var rect := MatchPanels.menu_rect(size)
	menu_button.position = rect.position
	menu_button.size = rect.size
	if retry_button != null:
		retry_button.theme = menu_button.theme
		retry_button.size = rect.size
		retry_button.position = rect.position - Vector2(rect.size.x + 8.0, 0.0)
	if club_menu_button != null:
		club_menu_button.size = Vector2(56, 56)
		club_menu_button.position = Vector2(size.x - 16.0 - 56.0, 16.0)

## The board's Career summary and followed goals. With none followed the plate shows the
## figures alone, as the Goals page's empty tray does (owner, 2026-12-24).
func _refresh_career_line() -> void:
	career_line.text = CareerProfile.summary(career, career_graph.get("objectives", []))
	var goals: Array = CareerProfile.followed(career, career_graph.get("objectives", []), 0) # attempt-scoped goals start over
	if not goals.is_empty():
		career_line.text += "\nGoals: " + " · ".join(goals.map(func(g): return "%s %d/%d" % [g.name, mini(g.progress, g.threshold), g.threshold]))
	for box in [career_stats, career_goals]:
		for child in box.get_children():
			box.remove_child(child)
			child.queue_free()
	var stats: Dictionary = CareerProfile.stats(career, career_graph.get("objectives", []))
	var tiles := [[str(stats.rivals), "Rivals Beaten"], [str(stats.titles), "Titles"], ["%d/%d" % [stats.mastered, stats.goals], "Mastery"], [str(stats.attempts), "Runs"]]
	for i in tiles.size():
		career_stats.add_child(Clubhouse.score_column(tiles[i][0], tiles[i][1], i == 0))
	following.visible = not goals.is_empty()
	career_goals.visible = following.visible
	for goal in goals:
		var row := HBoxContainer.new()
		row.name = "Goal_" + String(goal.get("id", goal.name)).replace(".", "_")
		row.add_theme_constant_override("separation", 10)
		var title := Label.new()
		title.text = goal.name
		title.add_theme_font_size_override("font_size", 18)
		title.custom_minimum_size = Vector2(150, 0)
		row.add_child(title)
		var bar := Clubhouse.progress_row(int(goal.progress), int(goal.threshold))
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(bar)
		career_goals.add_child(row)

## Saves the Career after a Clubhouse change (tracked goals).
func _save_career() -> void:
	_refresh_career_line()
	var errors: Array[String] = store.write("career", CareerProfile.normalized(career))
	if not errors.is_empty():
		push_warning("Career not saved: " + str(errors))

func _load_career() -> void:
	var read: Dictionary = store.read("career")
	career = CareerProfile.normalized(read.payload) if read.ok else CareerProfile.fresh()
	if read.ok and career_graph.errors.is_empty() and CareerProfile.credit_prior_totals(career, career_graph.objectives):
		_save_career()
	if not read.notice.is_empty():
		save_notice = read.notice
	var unknown: Array = CareerProfile.unknown_ids(career, career_graph)
	if not unknown.is_empty():
		save_notice = ("%s\n" % save_notice if not save_notice.is_empty() else "") + "Your Career holds %d unlock(s) this version does not use. They are kept." % unknown.size()

## The saved attempt, if it can be resumed: {ok, payload, notice}. `kind` "seed": the run
## started from a run code.
func _saved_attempt(kind := "attempt") -> Dictionary:
	var read: Dictionary = store.read(kind)
	if not read.ok:
		return read
	if kind == "seed" and not RunCode.valid(read.payload.get("shared", {})):
		return {"ok": false, "notice": ""}
	# An attempt saved in another League on the board is continued in that League.
	var saved_set := String(read.payload.get("content_set", "lab"))
	var target: Dictionary = content
	if saved_set != content.id and (saved_set in league_sets or kind == "seed"):
		target = ContentSet.load_set(saved_set, int(read.payload.get("seed", 1)))
	var problems := Snapshot.validate(read.payload, target.catalogue, target.id)
	if not problems.is_empty():
		return {"ok": false, "notice": "The saved attempt no longer fits this version's content (%s). Start a new run." % problems[0]}
	if read.payload.phase == "division_over" and not (target.id == "campaign" and read.payload.division.current.outcome == "won"):
		return {"ok": false, "notice": read.notice}
	read["content_set"] = target.id
	return read

func _continue_attempt() -> void:
	var saved := _saved_attempt()
	if saved.ok:
		_pending_card = -1
		if saved.content_set != content.id:
			content = ContentSet.load_set(saved.content_set, int(saved.payload.get("seed", 1)))
			league.select(league_sets.find(saved.content_set))
		_begin_attempt(int(saved.payload.attempt), saved.payload)

func _continue_seed() -> void:
	var saved := _saved_attempt("seed")
	if not saved.ok: return
	if _return_league.is_empty(): _return_league = content.id
	content = ContentSet.load_set(saved.content_set)
	_begin_attempt(int(saved.payload.attempt), saved.payload, saved.payload.shared)

## A fresh seed for a new run (random_runs).
func new_run_seed() -> int:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return rng.randi_range(1, 2147483646)

## Attempt n of the content set's League (seed n; random_runs draws a fresh seed and
## numbers the run from the Career). Restart Session begins
## attempt 1 again; Retry and New Attempt begin the next one.
## A saved payload resumes that attempt instead of starting fresh.
## `shared`: a run code's start (W20-17), instead of the player's own.
func _begin_attempt(attempt: int, saved: Dictionary = {}, shared: Dictionary = {}) -> void:
	# W19-13f (Astra's PACK-B pilot): a Web export built with ROGUEWOOD_NEON_PACK=1 keeps
	# Neon's room and rivals in their own pack, fetched, checked and mounted here.
	if LeaguePacks.needed(content.id):
		if has_node("GettingLeague"): return
		clubhouse.hide()
		club_menu_button.hide()
		var pack := LeaguePacks.new()
		pack.name = "GettingLeague"
		add_child(pack)
		var available: bool = await pack.prepare()
		pack.queue_free()
		if not available:
			_show_menu()
			return
	_stop_clubhouse_music()
	_shared_run = shared
	_score_offered = false
	var run_seed := int(shared.get("seed", attempt))
	if not content.has("tour") and shared.is_empty() and saved.is_empty() and random_runs and content.id not in ["campaign", "tutorial", "practice"]:
		attempt = int(career.get("attempts", 0)) + 1
		run_seed = new_run_seed()
	if content.id == "campaign": content = ContentSet.load_set("campaign", int(saved.get("seed", attempt)))
	if not shared.is_empty():
		content.kit = ContentSet.find_kit(shared.kit, content.id)
	elif saved.is_empty() and not content.has("tour"): # a tour leg brings its own kit
		content.kit = _chosen_kit()
	elif not String(saved.get("kit_id", "")).is_empty():
		# KIT-1: a resumed attempt keeps the kit it began with, from whichever League.
		var resumed := ContentSet.find_kit(String(saved.kit_id), content.id)
		if not resumed.is_empty(): content.kit = resumed
	session = {"schema_version": 1, "seed": run_seed, "attempt": attempt, "league_id": String(content.get("league_id", "league.house")) if content.id != "campaign" else "league.house", "kit_id": content.kit.get("id", "kit.house"),
		"content": content.id, "division": 1, "match": 1, "frame": 1, "score": 0, "money": int(content.kit.get("money", 6))}
	if not saved.is_empty():
		session.seed = int(saved.seed)
		session.score = int(saved.lab.total_score)
		session.frame = int(saved.lab.frame_number)
		session.match = int(saved.lab.match_number)
		session.money = int(saved.run.money)
	screen = "session"
	details.text = "%s · %d Division%s" % [content.get("name", "House League"), content.divisions.size(), "" if content.divisions.size() == 1 else "s"]
	if content.id == "campaign": details.text += " · Seed %d" % int(session.seed)
	clubhouse.hide()
	club_menu_button.hide()
	club_menu.hide()
	club_options.close()
	club_glossary.close()
	_clear_lab()
	# E22-L02: the League's frame kit for everything the attempt builds, and for the
	# session menu over it. The lab's own Theme carries the kit to its buttons.
	UiTheme.use_kit(String(content.get("league_id", "")) if content.id in ["house", "neon", "salvage", "royal", "spectral", "foundry", "nature"] else "")
	_menu_sheet.add_theme_stylebox_override("panel", UiTheme.frame("menu", 20.0, 18.0))
	# Throw lab (E04–E09); the lane draws beneath the session controls.
	lab = ThrowLab.new()
	lab.name = "ThrowLab"
	if UiTheme.kit != UiTheme.KIT:
		lab.theme = UiTheme.build()
	menu_button.theme = lab.theme
	session_menu.theme = lab.theme
	lab.settings = throw_settings
	lab.content = content
	lab.equipment_seed = session.seed
	lab.career = career
	lab.career_graph = career_graph
	lab.attempt = attempt
	lab.save_store = store
	lab.restore_from = saved
	if content.has("tour"):
		# TOUR-SETTINGS (owner, 2026-12-22): the player's own settings, as in a League run,
		# so a change made in one leg lasts. The two switches are test fixtures only.
		lab.settings.practice = false
		lab.settings.equipment = "deck"
		lab.tour_next.connect(_tour_leg, CONNECT_DEFERRED)
	if not shared.is_empty():
		lab.shared = shared
		lab.settings.practice = false
		lab.settings.equipment = "deck"
		lab.career = CareerProfile.fresh()
	if content.id in ["tutorial", "practice"]:
		# UI-13: a practice lane. A throwaway Career and no saves, so nothing counts;
		# the same seed every time, so the cards and the first shop never change.
		# UI-39: the same for How to Play's Practice.
		lab.career = CareerProfile.fresh()
		lab.save_store = null
		lab.equipment_seed = TUTORIAL_SEED
		lab.restore_from = {}
	lab.attempt_finished.connect(func(outcome):
		session.outcome = outcome
		var entry := _run_to_post()
		if not entry.is_empty(): scores.look_ahead(entry))
	lab.retry_requested.connect(func(): _after_score(func(): _begin_attempt(int(session.attempt) + 1, {}, _shared_run)), CONNECT_DEFERRED)
	lab.next_puzzle_requested.connect(next_puzzle, CONNECT_DEFERRED) # owner's play notes, 2026-12-21
	lab.menu_requested.connect(func(): exit_to_clubhouse(true), CONNECT_DEFERRED) # the result sheet (UI-46: it fades)
	lab.frame_scored.connect(_on_frame_scored)
	if lab.content.has("world"):
		lab.world_again.connect(func(): _after_score(_restart_world), CONNECT_DEFERRED)
		lab.world_left.connect(func(): _after_score(back_to_puzzle_select), CONNECT_DEFERRED)
	elif lab.content.has("puzzle_record"):
		lab.ready.connect(func(): lab.puzzle.solved.connect(record_puzzle_medal), CONNECT_ONE_SHOT) # W20-20
	lab.money_changed.connect(func(money): session.money = money)
	lab.chrome = [menu_button, retry_button]
	add_child(lab)
	move_child(lab, 0)
	_play_pass(saved.is_empty())
	if content.id in ContentSet.LEAGUES and not content.has("tour"): # W20-17
		lab.hud.scores_label = "Run Code"
		lab.hud.scores_pressed.connect(_open_result_scores)
	_menu_page = ""
	lab.settings_panel.back.connect(_page_back.bind("throw"))
	lab.motion.sound.back.connect(_page_back.bind("sound"))
	session_menu.hide()
	menu_button.show()
	_place_menu()
	menu_button.grab_focus()
	if content.id == "tutorial" and (attempt == 1 or coach != null):
		_attach_coach()
	_start_run_music()

## MUSIC-LOAD: the run's tracks, the League's first; then its loading screen.
func _start_run_music() -> void:
	var theme = lab.get("league_theme")
	var key: String = theme.track_key() if theme != null else ""
	if not key.is_empty(): music_fetch.want(key, true)
	if content.has("tour"): music_fetch.want("endless") # MUSIC-3: for the next leg's screen, if it is not here yet
	if theme != null and content.id in LOADING_SETS:
		for later in ["championship", "awards"]: music_fetch.want(later)
	var puzzle_opens: bool = content.has("puzzle_record") and not content.get("puzzle_started", false)
	if content.has("puzzle_record"): content.puzzle_started = true # W20-22: Retry skips it
	if (content.id in LOADING_SETS or puzzle_opens) and (OS.has_feature("web") or loading_always):
		_show_loading(key) # W19-13h: Puzzle Challenge behind its own, in its card's crimson
	else:
		_hand_over_to_league() # MUSIC-3: natively a leg has no loading screen

## W20-22: the Puzzle Challenge menu, over the Clubhouse; a pick starts the puzzle,
## Back from its first page closes it.
func _show_puzzle_menu() -> void:
	if puzzle_menu != null and is_instance_valid(puzzle_menu): puzzle_menu.queue_free()
	var layer: CanvasLayer = get_node_or_null("PuzzleMenuLayer")
	if layer == null:
		layer = CanvasLayer.new()
		layer.name = "PuzzleMenuLayer"
		layer.layer = 39 # under the loading screen, over the run
		add_child(layer)
	puzzle_menu = PuzzleMenu.new()
	puzzle_menu.circuit.restore(store.directory.path_join(Circuit.FILE))
	if puzzle_menu.circuit.finished(): puzzle_menu.circuit.restart() # a closed board starts over
	puzzle_menu.records = career.get("puzzles", {})
	puzzle_menu.unlocked = career.get("unlocked", [])
	puzzle_menu.catalogue = content.catalogue
	puzzle_menu.reduced = bool(throw_settings.get("reduced_motion", false))
	puzzle_menu.racks = puzzle_racks # W20-24: each pattern's last rack, for this session
	layer.add_child(puzzle_menu)
	puzzle_menu.chosen.connect(func(id, built):
		_close_puzzle_menu()
		start_puzzle(id, built), CONNECT_DEFERRED)
	puzzle_menu.left.connect(func():
		_close_puzzle_menu()
		enter.grab_focus(), CONNECT_DEFERRED)
	club_menu_button.hide()

## W20-22: leave the puzzle for Puzzle Challenge's menu,
## on the page of the puzzle just played.
func back_to_puzzle_select() -> void:
	if not content.has("puzzle_record"): return
	var family := String(content.get("puzzle", {}).get("family", ""))
	var spot := String(content.get("puzzle", {}).get("id", ""))
	close_menu()
	exit_to_clubhouse()
	_show_puzzle_menu()
	puzzle_menu.open("world" if family == "world" else "lms" if family == "last_man_standing" else "pattern" if family == "pattern" else "types")
	for tile in puzzle_menu.tiles:
		if tile.get_meta("entry").get("puzzle", {}).get("id", "") == spot: tile.grab_focus()

## Owner's play notes, 2026-12-21: a finished puzzle's Next. The next Last Man
## Standing spot starts at once; the next pattern opens its rack builder (its rack
## must be built first).
func next_puzzle() -> void:
	if lab == null or not content.has("puzzle_record"): return
	var puzzle: Dictionary = content.get("puzzle", {})
	var next := Puzzles.next_id(puzzle, content.catalogue, career.get("unlocked", []))
	if next.is_empty(): return
	close_menu()
	if not Puzzles.is_pattern(puzzle):
		start_puzzle(next, {}, true)
		return
	exit_to_clubhouse()
	_show_puzzle_menu()
	puzzle_menu.open("pattern")
	for tile in puzzle_menu.tiles:
		if tile.get_meta("entry").get("puzzle", {}).get("id", "") == next: tile.grab_focus()
	puzzle_menu.open_build(Puzzles.find(next))

func _close_puzzle_menu() -> void:
	if puzzle_menu != null and is_instance_valid(puzzle_menu): puzzle_menu.queue_free()
	puzzle_menu = null
	if screen == "menu": club_menu_button.show()

## The run's tracks are fetched on the Web: one arriving starts or swaps the music.
func _on_track_arrived(_key: String) -> void:
	if lab == null or not is_instance_valid(lab) or lab.get("league_theme") == null: return
	var started: bool = lab.league_theme.track_arrived()
	if started and loading == null and lab.motion != null and lab.motion.get("sound") != null:
		# Late (after Play Now): it fades in.
		lab.motion.sound.raise_music(2.0)

func _show_loading(key: String) -> void:
	_hide_loading()
	var look: String = content.id if content.id in LeagueCarousel.LOOKS else "house"
	if loading_layer == null:
		loading_layer = CanvasLayer.new()
		loading_layer.name = "LoadingLayer"
		loading_layer.layer = 40 # over the run's views, under the exit curtain
		add_child(loading_layer)
	loading = LeagueLoading.new()
	if content.has("puzzle_record"):
		loading.look = "puzzle"
		loading.league_name = "Puzzle Challenge"
		loading.trophy = load("res://assets/items/pins/anchor-card.tres") # the Anchor in its place; the crimson felt for a room
	else:
		loading.look = look
		loading.league_name = String(content.get("name", "House League"))
		loading.room = _card_art("res://assets/leagues/%s/backdrop.league.%s.division_01.tres" % [look, look], ROOM_SIDE)
		loading.trophy = _card_art("res://assets/clubhouse/trophy.%s.png" % look, TROPHY_SIDE)
	loading.reduced = bool(throw_settings.get("reduced_motion", false))
	loading_layer.add_child(loading)
	loading.play_now.connect(func(): _reveal("play_now"))
	loading.grab_focus()
	lab.input_paused = true
	menu_button.hide()
	loading_log = {"league": key, "music": "resident" if not Soundtrack.remote(key) else "fetching", "drawn": 0, "seconds": 0.0, "revealed": "", "music_at_reveal": false}
	_hold_music_level()
	_run_loading(loading, key)

func _run_loading(screen_node: LeagueLoading, key: String) -> void:
	var frames_at := Engine.get_frames_drawn()
	var frames := 0
	var seconds := 0.0 # the game's own time (a test's fixed frame rate runs faster than the clock)
	while is_instance_valid(screen_node) and screen_node == loading and not screen_node.done:
		await get_tree().process_frame
		if not is_instance_valid(screen_node) or screen_node != loading: return
		frames += 1
		seconds += get_process_delta_time()
		var drawn := Engine.get_frames_drawn() - frames_at
		# Every frame draws on the Web (single-threaded: process, then draw); a test's
		# on-demand renderer draws only for its captures, so frames count there.
		var stage := clampf(float(maxi(frames, drawn)) / STAGE_FRAMES, 0.0, 1.0)
		var state := String(music_fetch.state.get(key, "ready")) if Soundtrack.TRACKS.has(key) else "none"
		if Soundtrack.has(key) or not Soundtrack.TRACKS.has(key): state = "ready"
		# While the track comes the ball keeps rolling: the bytes so far when the size is
		# known, else a creep toward the pin (owner, 2026-12-10: it "just sits at halfway").
		var heard := 1.0 if state == "ready" else maxf(_fetch_fraction(), 0.9 * (1.0 - exp(-seconds / 6.0)))
		screen_node.progress = 0.5 * stage + 0.5 * heard
		loading_log.drawn = drawn
		loading_log.frames = frames
		loading_log.seconds = seconds
		loading_log.music = state
		_hold_music_level()
		if stage >= 1.0 and state == "ready" and seconds >= LOADING_MIN:
			_reveal("ready")
			return
		screen_node.offer_play_now(stage >= 1.0 and (state == "failed" or seconds >= PLAY_NOW_AFTER))

## How much of the fetching track has arrived (0..1), from the request's own counts.
func _fetch_fraction() -> float:
	var http: HTTPRequest = music_fetch.get_node_or_null("MusicRequest")
	if http == null or http.get_body_size() <= 0: return 0.0
	return clampf(float(http.get_downloaded_bytes()) / http.get_body_size(), 0.0, 0.98)

## Under the screen the run's own mixer is busy with the stage; the music keeps the
## settings' level (the Music slider and Mute).
func _hold_music_level() -> void:
	var theme = lab.get("league_theme") if lab != null and is_instance_valid(lab) else null
	# MUSIC-3: on a Tour leg's screen the Endless track plays; the League's waits, silent.
	var waits := content.has("tour") and Soundtrack.has("endless")
	if waits and lab != null and is_instance_valid(lab): lab.motion.sound.fade = 0.0
	if theme != null and theme.music != null:
		theme.music.volume_db = Soundtrack.level_db(throw_settings) + (linear_to_db(0.0001) if waits else 0.0)

func _reveal(how: String) -> void:
	if loading == null or loading.done: return
	loading_log.revealed = how
	loading_log.music_at_reveal = lab != null and lab.get("league_theme") != null and lab.league_theme.music != null and lab.league_theme.music.playing
	loading.finish()
	loading = null
	_hand_over_to_league()
	if lab != null and is_instance_valid(lab):
		lab.input_paused = false
		menu_button.show()
		_place_menu()
		menu_button.grab_focus()

func _hide_loading() -> void:
	if loading != null and is_instance_valid(loading): loading.queue_free()
	loading = null
	if loading_layer != null and is_instance_valid(loading_layer):
		for child in loading_layer.get_children():
			if child.get("done") == true: continue # a fade still finishing frees itself
			child.queue_free()

## True while a run's loading screen is up.
func loading_shown() -> bool:
	return loading != null and is_instance_valid(loading) and not loading.done

## The session fixture tracks the lab's banked total and current frame.
func _on_frame_scored(scored: Dictionary) -> void:
	session.score = int(session.score) + int(scored.get("banked", scored.result.score))
	session.frame = int(scored.frame_number) + 1
	session.match = int(scored.get("match_number", session.match))
	if lab != null:
		session.division = lab.division.division_number()

## UI-23: from a run to the Clubhouse, slowly. UI-25: a run's awards come first
## (after its result sheet); the run then fades out, taking no input, and the
## Clubhouse appears without a fade, taking input at once.
## UI-46 (owner, 2026-11-23): "remove the slow fade transition to the clubhouse from
## everywhere but transitions from award to clubhouse or League's End to clubhouse."
## Only the result sheet's own way out (`slow`) and the end of the awards fade; the
## match menu's Clubhouse and the tutorial's end go there at once.
func exit_to_clubhouse(slow: bool = false) -> void:
	if exiting:
		return
	_close_puzzle_menu()
	if lab == null:
		_show_menu()
		return
	var awards: bool = lab.has_method("awards_pending") and lab.awards_pending()
	var case_won: bool = awards and lab.trophy_case_pending()
	var entry := _run_to_post()
	if case_won and _owe_score(entry): entry = {} # asked once the case is up
	if not slow and not awards:
		session_menu.hide()
		if not entry.is_empty():
			exiting = true
			await _offer_score(entry)
			exiting = false
		_show_menu()
		return
	exiting = true
	session_menu.hide()
	menu_button.hide()
	if awards:
		await lab.present_pending_awards()
		if lab == null or screen != "session":
			exiting = false
			return
	lab.input_paused = true
	if not entry.is_empty(): await _offer_score(entry) # TOP10-PROMPT: after League's End and the awards
	if lab.motion != null and lab.motion.get("sound") != null:
		lab.motion.sound.fade_music(EXIT_OUT)
	if lab.get("award_ceremony") != null:
		lab.award_ceremony.fade_music(EXIT_OUT)
	_curtain()
	curtain.mouse_filter = Control.MOUSE_FILTER_STOP
	curtain_layer.show()
	var out := create_tween()
	out.tween_property(curtain, "color:a", 1.0, EXIT_OUT * (1.0 - curtain.color.a))
	out.tween_interval(EXIT_HOLD)
	await out.finished
	# The Clubhouse, at once: no fade in (UI-25).
	exiting = false
	_show_menu()
	if case_won and clubhouse.case_waiting(): clubhouse.offer_case() # CASE-INSTALL
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	curtain.color.a = 0.0
	curtain_layer.hide()

## True while the screen is fading out of a run.
func transition_playing() -> bool:
	return curtain_layer != null and curtain_layer.visible

func _curtain() -> void:
	if curtain_layer != null: return
	curtain_layer = CanvasLayer.new()
	curtain_layer.name = "ExitCurtain"
	curtain_layer.layer = 50 # over the run's top-level views and the Clubhouse
	add_child(curtain_layer)
	curtain = ColorRect.new()
	curtain.name = "Curtain"
	curtain.color = Color(0.02, 0.02, 0.05, 0.0)
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	curtain_layer.add_child(curtain)

## PERF-9: `turned`, a turn of the League carousel on the board: the Career line and
## the board's records, the same for every League, are not built again.
func _show_menu(turned: bool = false) -> void:
	_shared_run = {}
	if not _return_league.is_empty():
		content = ContentSet.load_set(_return_league)
		_return_league = ""
	_end_tutorial()
	if not _awaiting_title: # under the title at start-up the menu is built, not yet seen
		_play_clubhouse_music()
	screen = "menu"
	session = {}
	details.text = "The lanes are waiting."
	_clear_lab()
	if not turned: _refresh_career_line()
	# League access from the unlock graph: a locked League is shown but cannot be entered.
	enter.disabled = false
	for i in league.item_count:
		var reason := UnlockGraph.league_access(career_graph, career, career_graph.get("league_of_set", {}).get(league_sets[i], ""))
		league.set_item_disabled(i, not reason.is_empty())
		if i == league.selected and not reason.is_empty():
			details.text = reason
			enter.disabled = true
	_refresh_kits()
	kit.disabled = _pending_card >= 0
	var special := on_tour_card() or on_puzzle_card()
	var tour_open := on_tour_card() and _tour_unlocked()
	if tour_open: music_fetch.want("endless") # MUSIC-3: on its way before the Tour is opened
	var resume_tour: bool = tour_open and store.exists("endless")
	if special:
		enter.disabled = false
		if on_tour_card():
			details.text = "Three matches per leg · One shop" if tour_open else TOUR_LOCK
		else:
			details.text = PUZZLE_LINE
	elif _pending_card >= 0:
		details.text = "The %s is coming soon." % pending_cards[_pending_card - league_sets.size()][1]
		enter.disabled = true
	kit.visible = not special
	kit.get_parent().get_node("KitCaption").visible = not special
	var saved := _saved_attempt()
	continue_button.visible = saved.ok and not special
	if on_tour_card():
		enter.text = "Continue Tour" if resume_tour else ("Join Tour" if tour_open else "Tour Details")
	elif on_puzzle_card():
		enter.text = "Play Puzzle"
	else:
		enter.text = "New Run" if saved.ok else "Start Run"
	if saved.ok:
		continue_button.text = "Continue Run %d\nMatch %d" % [int(saved.payload.attempt), int(saved.payload.lab.match_number)]
	_refresh_carousel()
	if not turned: _saved_seed = _saved_attempt("seed")
	var notes: Array = [save_notice, saved.get("notice", ""), _saved_seed.get("notice", "")].filter(func(n): return not n.is_empty())
	notice.text = "\n".join(notes)
	notice.visible = not notice.text.is_empty() # UI-9: no empty gap under the action
	save_notice = ""
	clubhouse.career = career
	clubhouse.league_sets = league_sets
	clubhouse.show()
	if not turned or clubhouse.current_tab != "board": clubhouse.show_tab("board")
	session_menu.hide()
	menu_button.hide()
	club_menu_button.show()
	# UI-9: the action to take is the brass one: Continue when an attempt is saved.
	# UI-78 (owner, 2026-12-05: "Continue button changes height size when
	# manipulating the carousel"): each style takes its final font size at once. A
	# passing 26 grew Continue's two lines past the row, and a Control keeps the size
	# it grew to when its minimum shrinks back, so it stayed taller than New Run.
	if special:
		Clubhouse.primary_style(enter, 26, Clubhouse.TOUR_ACTION if on_tour_card() else Clubhouse.PUZZLE_ACTION)
	else:
		Clubhouse.primary_style(continue_button if saved.ok else enter, 20 if saved.ok else 26)
		Clubhouse.secondary_style(enter if saved.ok else continue_button)
	_place_seed_action(turned, saved.ok, special)
	for action in [continue_button, enter, seed_button]:
		action.custom_minimum_size.y = 68
	run_actions.queue_sort() # the row sets both heights again
	if special: _reveal_mode_action.call_deferred()
	details.add_theme_color_override("font_color", Color("9aa8a6") if details.text == "The lanes are waiting." else Color(1.0, 0.75, 0.5))
	if not carousel.has_focus(): # turning the cards with the keys keeps them in hand
		_first_action().grab_focus()

## SEED-SAVE (owner, 2026-12-24: "A game crashed while I was trying a seed, and I was given
## no opportunity to resume the game after restart. Typically there is a continue run
## option."): with no run of the player's own saved, the seed run's Continue stands where
## Continue Run does, beside Start Run; with one, on a row of its own below.
var _saved_seed := {"ok": false} # read when the board opens, not at each turn of the carousel (PERF-9)

func _place_seed_action(turned: bool, own_run: bool, special: bool) -> void:
	seed_button.visible = _saved_seed.ok and not special
	if _saved_seed.ok and not turned:
		seed_button.text = "Continue Seed Run\n%s · Match %d" % [String(_saved_seed.payload.content_set).capitalize(), int(_saved_seed.payload.lab.match_number)]
	var row: Node = play_box if own_run else run_actions
	if seed_button.get_parent() != row: seed_button.reparent(row, false)
	row.move_child(seed_button, seed_gap.get_index() + 1 if own_run else 0)
	seed_gap.visible = own_run and seed_button.visible
	if own_run:
		Clubhouse.secondary_style(seed_button, 20)
	else:
		Clubhouse.primary_style(seed_button, 20)
		if seed_button.visible: Clubhouse.secondary_style(enter)

## The board's action to take: the run to continue, if there is one.
func _first_action() -> Button:
	if continue_button.visible: return continue_button
	return seed_button if seed_button.visible and seed_button.get_parent() == run_actions else enter

## UI-75: one title card per League on the board, in its look, with its trophy and
## first room, and a line from its record.
func _refresh_carousel() -> void:
	var rows := {}
	for row in ClubhouseModel.board(career, career_graph, league_sets):
		rows[row.content_set] = row
	var list: Array = []
	for i in league_sets.size():
		var set_id: String = league_sets[i]
		var row: Dictionary = rows.get(set_id, {})
		var look: String = set_id if set_id in LeagueCarousel.LOOKS else "house"
		var trophy_path := "res://assets/clubhouse/%s.png" % row.get("trophy", "trophy.house")
		var room_path := "res://assets/leagues/%s/backdrop.league.%s.division_01.tres" % [look, look]
		var line := "New League"
		if league.is_item_disabled(i): line = "Locked"
		elif int(row.get("titles", 0)) > 0: line = "Champion · %d %s" % [row.titles, "Title" if row.titles == 1 else "Titles"]
		elif int(row.get("attempts", 0)) > 0: line = "Best: Division %d" % maxi(1, int(row.best_division))
		list.append({"name": league.get_item_text(i), "look": look, "subtitle": line, "locked": league.is_item_disabled(i),
			"trophy": _card_art(trophy_path, TROPHY_SIDE), "room": _card_art(room_path, ROOM_SIDE)})
	for card in pending_cards:
		list.append({"name": card[1], "look": card[0], "subtitle": "", "locked": false, "pending": true,
			"trophy": _card_art("res://assets/clubhouse/trophy.house.png", TROPHY_SIDE), "room": null})
	if puzzle_card:
		var best: int = Puzzles.best_today(store.directory.path_join(PUZZLE_RECORD))
		list.append({"name": "Puzzle Challenge", "look": "puzzle", "numeral": "", "locked": false, "room": null,
			"subtitle": "Best today %s" % ScoreLog._n(best) if best > 0 else "Goal %s" % ScoreLog._n(Puzzles.goal(Puzzles.find(Puzzles.FIRST))),
			"trophy": load("res://assets/items/pins/anchor-card.tres")})
		var tour_best := int(career.get("endless",{}).get("leg",0))
		var subtitle := "Best Leg %d"%tour_best if tour_best>0 else "New Tour"
		if not _tour_unlocked(): subtitle = "Locked"
		elif store.exists("endless"): subtitle = "In progress"
		list.append({"name":"Endless Tour", "look":"endless", "numeral":"", "locked":subtitle=="Locked", "room":null,
			"subtitle":subtitle, "trophy":_card_art("res://assets/clubhouse/trophy.house_campaign.png", TROPHY_SIDE)})
	carousel.set_leagues(list, _pending_card if _pending_card >= 0 else league.selected)

## W19-13h: Puzzle Challenge's card is in the carousel's middle.
func on_puzzle_card() -> bool:
	return puzzle_card and _pending_card == league_sets.size() + pending_cards.size()

## PERF-8 (the owner's phone log, 2026-12-06: the browser lost the game's graphics
## three times in one run): the cards draw each League's trophy and room a few
## hundred pixels wide, so they hold copies that size, made once. The full-size art
## (about 6 MB each, every League's) was kept by the board for as long as the
## Clubhouse, which stays alive through every run.
const TROPHY_SIDE := 512
const ROOM_SIDE := 768
static var _card_copies := {}
static func _card_art(path: String, side: int) -> Texture2D:
	if _card_copies.has(path): return _card_copies[path]
	# W19-13f: a Web export carries the carousel's room and trophy baked small.
	var preview := preload("res://src/platform/web_art.gd").preview(path)
	if preview != null:
		_card_copies[path] = preview
		return preview
	if not ResourceLoader.exists(path): return null
	var made: Texture2D = preload("res://src/presentation/item_assets.gd").shrink(load(path) as Texture2D, side)
	_card_copies[path] = made
	return made

## E22-L01: the League's kits; one that waits for a gate (the Tournament Kit, the
## House title) is listed but disabled until the Career has earned it. KIT-FIX
## (E22-L04): its label names its own gate, so the Court Kit reads "win the Royal
## League title". KIT-1 (W18-7): then every other live League's kit that carries
## (KitCarry), marked with its home League: "Afterglow Kit · Neon League". The choice
## follows the kit's id across Leagues when it is listed in both.
## KIT-DEF (owner's play note, 2026-12-09: "Kit dropdown menu should default to that
## league's kit"): a choice is kept for the League it was made on, so a kit carried in
## from another League (House's, chosen on House) does not follow the carousel to the
## next League. Each League opens on the kit last chosen there this session, else its
## own first open kit.
func _refresh_kits() -> void:
	if not kit_entries_set.is_empty() and kit.selected >= 0 and kit.selected < kit_entries.size():
		kit_choices[kit_entries_set] = String(kit_entries[kit.selected].kit.get("id", ""))
	var chosen_id := String(kit_choices.get(content.id, ""))
	kit.clear()
	kit_entries = KitCarry.picker(content.id, content.get("kits", [content.kit]), career, career_graph)
	kit_entries_set = content.id
	var select := -1
	for i in kit_entries.size():
		var entry: Dictionary = kit_entries[i]
		var name := String(entry.kit.get("name", "House Kit"))
		if not entry.own: name += " · " + String(entry.home_name)
		elif not entry.open: name += " · " + kit_lock(career_graph, str(entry.kit.get("unlock", "")))
		kit.add_item(name)
		kit.set_item_disabled(i, not entry.open)
		if entry.open and String(entry.kit.get("id", "")) == chosen_id: select = i
	if select < 0:
		select = 0
		for i in kit_entries.size():
			if kit_entries[i].own and kit_entries[i].open:
				select = i
				break
	kit.select(select)

## How to earn a locked kit: the title of the League whose championship gate it waits
## for, else the gate's name.
static func kit_lock(graph: Dictionary, gate: String) -> String:
	for league_id in graph.get("leagues", {}):
		var league: Dictionary = graph.leagues[league_id]
		if gate in league.get("championship", {}).get("gates", []):
			return "Win the %s title" % league.get("name", league_id)
	return "Needs " + String(graph.get("gates", {}).get(gate, {}).get("name", gate))

func _chosen_kit() -> Dictionary:
	var kits: Array = content.get("kits", [content.kit])
	# The tutorial and How to Play's practice lane play their own kit, not the picker's.
	if kit_entries_set == content.id and kit.selected >= 0 and kit.selected < kit_entries.size() and kit_entries[kit.selected].open:
		return kit_entries[kit.selected].kit
	return kits[0]

func _clear_lab() -> void:
	_hide_loading()
	passes.leave()
	if lab:
		remove_child(lab)
		lab.free()
		lab = null
		_menu_page = ""
	UiTheme.use_kit("") # the shell and the Clubhouse are always the House kit
	if menu_button != null:
		menu_button.theme = null
		session_menu.theme = null
		_menu_sheet.add_theme_stylebox_override("panel", UiTheme.frame("menu", 20.0, 18.0))

## Preserve native reference typography in both orientations.
func _viewport_layout() -> void:
	var window := get_window()
	# UI-3 (owner phone trial, 2026-11-08): portrait lays out 540 wide, so every
	# label reads about a third larger on a phone; the screens are re-fitted for it.
	window.content_scale_size = UiTheme.pick(Vector2i(1280,720), Vector2i(1024,576)) if window.size.x > window.size.y else Vector2i(540,960)
	_place_menu.call_deferred()

const Tour = preload("res://src/rules/endless_run.gd")
const Board = preload("res://src/presentation/endless_board.gd")

## The League Board scrolls on short screens. Keep the mode action with its card.
func _reveal_mode_action() -> void:
	if screen != "menu" or not (on_tour_card() or on_puzzle_card()): return
	if not enter.is_visible_in_tree(): return
	var page: ScrollContainer = clubhouse.pages.board.get_parent()
	page.ensure_control_visible(enter)

func on_tour_card() -> bool:
	return content.id in ContentSet.LEAGUES and _pending_card == league_sets.size()+pending_cards.size()+1

func _tour_unlocked() -> bool:
	for id in ContentSet.LEAGUES:
		var key: String = career_graph.league_of_set[id]
		var record: Dictionary = career.records.get(key, {})
		if int(record.get("best_division", 0)) >= Tour.UNLOCK_DIVISION or int(record.get("wins", 0)) > 0:
			return true
		if int(career.championships.get(key, {}).get("wins", 0)) > 0:
			return true
	return false

func open_tour() -> void:
	var record: Dictionary = career.get("endless",{})
	var board = Board.show_on(self, "Endless Tour")
	if _tour_unlocked():
		_tour_board = board # MUSIC-3: the Endless track plays while it is open
		music_fetch.want("endless", true)
	Board.tally(board.rows, ["Best Leg", "Medal", "Points"], [record.get("leg",0), record.get("medal","—"), "%.1f"%(record.get("half_points",0)*0.5)])
	var saved: Dictionary = store.read("endless")
	if not _tour_unlocked():
		Board.header(Board.inset(board.rows), TOUR_LOCK + ".", 19, Board.Ui.IVORY, Board.LOCK, 44)
	elif saved.ok:
		var data: Dictionary = saved.payload
		if data.get("tour",{}).get("version")==1 and data.tour.league in ContentSet.LEAGUES:
			board.line("Leg %d · %s League"%[data.tour.leg,String(data.tour.league).capitalize()])
			Board.targets(board.rows,data.tour)
			board.action("Resume",_tour_leg.bind(data.tour,{},data),false,board.rows,Board.Art.slot(data.tour.kit,"icon"))
		board.action("Abandon Tour",func(): _ask("Abandon Tour?", "Your League attempt stays saved.", "Abandon",func():
			store.clear("endless")
			open_tour(),true))
	else:
		var opened := ContentSet.LEAGUES.filter(func(id): return UnlockGraph.league_access(career_graph,career,career_graph.league_of_set[id]).is_empty())
		board.line("Three matches per leg. Shop after each Checkpoint.")
		var tiles = board.grid()
		for id in opened:
			for kit_data in ContentSet.league_kits(id):
				var available := KitCarry.open_at_home(kit_data,career)
				var best: int = record.get("kits",{}).get(kit_data.id,{}).get("leg",0)
				board.kit_tile(tiles,id,kit_data,best,available,_tour_begin.bind(kit_data.id,opened))
	board.action("Clubhouse",func():
		_show_menu()
		carousel.grab_focus())

func _tour_begin(id: String, opened: Array) -> void:
	var board = Board.show_on(self,"Choose Your Route","First leg · Clear the Checkpoint to shop")
	_tour_board = board
	board.routes(Tour.offers(Tour.start(new_run_seed() if random_runs else 2,id,opened,career.unlocked),0), _tour_leg)
	board.action("Back",open_tour)

func _tour_leg(card: Dictionary, carry: Dictionary = {}, saved: Dictionary = {}) -> void:
	if _return_league.is_empty(): _return_league = content.id
	content = ContentSet.load_set(card.league)
	content.tour = card
	content.carry = carry
	content.divisions = [Tour.spec(card)]
	content.kit = ContentSet.find_kit(card.kit,card.league)
	_begin_attempt(int(card.seed),saved)
