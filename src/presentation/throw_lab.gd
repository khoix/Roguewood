extends Control
## Throw lab (E04 straight, E05 spin/curve, E06 scoring, E07 equipment, E08 shop,
## E09 Division, E10 saves, E13 vertical slice): elevated
## behind-ball camera, hold / circle / flick gestures, a movable contracting target
## ring, accessible controls and a two-roll frame where survivors are respotted,
## then scored by FrameRules and explained step by step. The equipment row plays
## special balls and tactical cards from the experimental deck or the direct
## selection model (ADR 004); House is thrown when nothing is armed. A Division
## (ADR 006) runs an opener, a feature and a rival boss, each a posted target in two
## frames; won matches are paid and visit the Pro Shop (ADR 005), and what the run
## owns (rack, Charms, deck, modifications) is what scores. Practice drops the
## targets. Every committed step is saved as one snapshot (ADR 007): a launch before
## it animates, each resolved roll and frame, every shop transaction, cycle and frame
## start, so a restart resumes exactly where play was and never rerolls. Since E13
## (ADR 008) the attempt plays a content set: the production slice (two Divisions,
## The Surveyor's Dead Straight and The Custodian's Clean Sweep, item physics, run
## growth and the strike streak) or the lab fixtures. Every roll runs in a fresh
## World3D so it depends only on its rack state, item physics and committed launch.
## Developmental presentation.
signal roll_reported(report: Dictionary)
signal frame_scored(scored: Dictionary)
signal money_changed(money: int)
signal attempt_finished(outcome: String)
signal retry_requested
signal next_puzzle_requested # owner's play notes, 2026-12-21: a finished puzzle's Next
signal menu_requested
signal checkpoint_written(phase: String)
signal tactic_played(action: Dictionary)
## W17-1 (AV-S4): a Repair Bench mends a spot, and the Scrap Stall sells a modification
## on its own, in the shop. Emitted only by the action itself, never by a restore.
signal spot_mended(spot: int)
signal mod_sold(ref: String, mod_id: String, amount: int)
## E05-R1b: held-ball cues for effects and sound (AV-T01): "throw.charge" when the
## swing starts charging, "throw.curve_ready" when the spin will curve (the sparkle),
## "throw.full_charge" at full spin. Fired once each per hold, with the signed charge.
signal throw_cue(id: String, charge: float)
## UI-3: true while the ball rolls and the frame scores (the shell hides its bar).
signal chrome_compact_changed(compact: bool)
const Sentence = preload("res://src/presentation/sentence.gd")
const TextCase = preload("res://src/rules/text_case.gd")
const PinsView = preload("res://src/presentation/pins_view.gd") # UI-53
const LaneView = preload("res://src/presentation/lane_view.gd") # UI-61
const ClubhouseModel = preload("res://src/clubhouse/clubhouse_model.gd")
const ThrowToasts = preload("res://src/presentation/throw_toasts.gd")
const CharmQuickView = preload("res://src/presentation/charm_quick_view.gd")
const AlleyInterior = preload("res://src/presentation/alley_interior.gd")
const Lane = preload("res://src/simulation/lane_spec.gd")
const LaneWorld = preload("res://src/simulation/lane_world.gd")
const Dressing = preload("res://src/presentation/live_dressing.gd")
const AimOverlay = preload("res://src/presentation/aim_overlay.gd")
const RollPreview = preload("res://src/rules/roll_preview.gd")
const SecondRollDetails = preload("res://src/presentation/second_roll_details.gd")
signal world_again
signal world_left
const Circuit = preload("res://src/rules/around_world.gd")
const Dial = preload("res://src/presentation/world_board.gd")
var world: Circuit
var world_board: Dial
const WORLD_DART = preload("res://assets/audio/world_dart.wav")
const PURCHASE_SOUND = preload("res://assets/audio/shop_purchase.wav")
var world_hit := 0 # the number just cleared, for the dart
var world_darts := 0 # darts thrown (tests)
const AnchorPuzzle = preload("res://src/presentation/anchor_puzzle.gd")
const UiTheme = preload("res://src/presentation/house_ui_theme.gd")
const MatchPanels = preload("res://src/presentation/match_panels.gd")
const SettingsPanel = preload("res://src/presentation/throw_settings_panel.gd")
const AssistPanel = preload("res://src/presentation/assist_panel.gd")
const Held = preload("res://src/input/held_ball.gd")
const Mapper = preload("res://src/input/launch_mapper.gd")
const Ring = preload("res://src/input/target_ring.gd")
const Contracts = preload("res://src/contracts/contracts.gd")
const Rules = preload("res://src/rules/frame_rules.gd")
const FrameBuilder = preload("res://src/rules/frame_builder.gd")
const ScoreLog = preload("res://src/rules/score_log.gd")
const RunCode = preload("res://src/rules/run_code.gd")
const ScorePanel = preload("res://src/presentation/score_panel.gd")
const CardHand = preload("res://src/presentation/card_hand.gd")
const Deck = preload("res://src/rules/card_deck.gd")
const Direct = preload("res://src/rules/direct_loadout.gd")
const Economy = preload("res://src/rules/economy.gd")
const RunInventory = preload("res://src/rules/run_inventory.gd")
const Shop = preload("res://src/rules/shop.gd")
const ShopPanel = preload("res://src/presentation/shop_panel.gd")
const Division = preload("res://src/rules/division_run.gd")
const RivalRules = preload("res://src/rules/rival_rules.gd")
const Reactions = preload("res://src/presentation/rival_reactions.gd")
const DivisionHud = preload("res://src/presentation/division_hud.gd")
const Snapshot = preload("res://src/persistence/attempt_snapshot.gd")
const CareerProfile = preload("res://src/persistence/career_profile.gd")
const UnlockGraph = preload("res://src/career/unlock_graph.gd")
const ContentSet = preload("res://src/rules/content_set.gd")
const Generator = preload("res://src/procedural/campaign_generator.gd")
const Streams = preload("res://src/procedural/random_streams.gd")
const League = preload("res://src/rules/league_run.gd")
const ItemPhysics = preload("res://src/simulation/item_physics.gd")
const Tactics = preload("res://src/rules/tactics.gd")
const Seasons = preload("res://src/rules/seasons.gd")
const Regrowth = preload("res://src/rules/regrowth.gd")
const Upgrades = preload("res://src/rules/upgrades.gd")
const LeagueTheme = preload("res://src/presentation/league_theme.gd")
const NatureLane = preload("res://src/presentation/nature_lane.gd")
const Weathervane = preload("res://src/presentation/weathervane.gd")
const LeagueSign = preload("res://assets/leagues/league_sign.gd") # the lane-end sign (play notes, 2026-12-21)
const RunHighlights = preload("res://src/rules/run_highlights.gd")
const RunAwards = preload("res://src/clubhouse/run_awards.gd")
const TacticSheet = preload("res://src/presentation/tactic_sheet.gd")
const Puzzles = preload("res://src/rules/puzzles.gd")
const NEAR_VICTORY := 0.75 # share of the target that makes a rival nervous
const HOUSE := "ball.house"
const LANDSCAPE_HAND_WIDTH := 440.0
const RESULT_HOLD_SEC := 1.2
const AIM_BACK := 2.0
const AIM_HEIGHT := 1.05
const DECK_VIEW_F := Lane.HEAD_PIN_F - 4.0
const MAX_HELD_BACK := 1.3 # metres a held ball may come back toward the player
const PORTRAIT_HAND_HEIGHT := 300.0 # UI-3: the fanned hand panel at the thumbs
const PORTRAIT_CARD_HEIGHT := 230.0
const TOP_UI_HEIGHT := 12.0 # the top margin; the bar below it is one of the HUD's blocking controls
const RING_COLORS := {"clean": Color(1.0, 1.0, 1.0), "sweet": Color(0.3, 0.95, 0.85), "perfect": Color(1.0, 0.8, 0.2)}

var state := "aim"
var frame_number := 1
var roll_index := 1
var rack: Dictionary = Lane.fresh_rack()
var start_x := 0.0
var target_x := Lane.DEFAULT_TARGET_X
var ring_radius := Ring.RING_MAX
var frame_reports: Array = []
var history: Array = []
var trials: Array = []
var cancels := 0
var last_cancel := ""
var last_source := ""
var settings: Dictionary = {}
## G13: Mirror Line crossings flashed this session (journeys read it).
var mirror_flashes := 0
var trial_log_path := "user://throw_trials.jsonl"
var lane: LaneWorld
var status: Label
var next_rack: Button
var next_puzzle: Button # a finished puzzle try's Next, beside its Retry (next_rack)
var pit_stop: Button
const NEXT_RACK_HEIGHT := 72.0
var _bar_extra := 0.0 # extra height of portrait's top bar (DivisionHud.bar_extra)
var _score_top := 450.0 # where the frame review starts (set by the layout)
var settings_panel: SettingsPanel
var assist_panel: AssistPanel
var score_panel: ScorePanel
var total_score := 0
var scored_frames: Array = []
var _catalogue: Dictionary = {}
var _names: Dictionary = {}
var pins_view: Control # UI-53
var lane_view: Control # UI-61
var _viewport: SubViewport
var _camera: Camera3D
var _marker: MeshInstance3D
var _dressing := Dressing.new()
var _flick := Held.new()
## Gesture timing: the input event's own time in real play, the frame clock when a
## journey drives the game (it runs under --script with --fixed-fps), so automated
## gestures stay deterministic (ADR 011).
var _event_clock := not ("--script" in OS.get_cmdline_args())
var _cues_fired: Dictionary = {}
var _spin_angle := 0.0
var _spin_turns := 0 # E05-R5: full turns of the held flywheel, for the optional tick
var backdrop: Control
var alley: Node3D # UI-A8: the alley's structure around the lane (alley_interior.gd)
var roll_details: SecondRollDetails
var _preview_key: Array = []
var _preview: Dictionary = {}
var puzzle: AnchorPuzzle # W19-13e: Leave One Standing's panel, on Practice's lane
## W20-23: a Pattern Recognition try that ended before its last frame ("solved" or
## "broken"; "" while it goes on).
var pattern_end := ""
var panels: Control # UI-2 match panels: slip, rival, Charms, fold toggles
var regions: Dictionary = {} # UI-2 screen regions (MatchPanels.compute)
var _ball_line := 0.0 # the aim layout's ball line (the roll view never moves the camera)
var _compact := false
## UI-5: the shell's own controls over the lab (the session menu button), which a
## touch never throws through; and its menu, which pauses the lab's input while open.
var chrome: Array = []
var input_paused := false
## UI-3: the player-facing prompt (the hint lines of `status`, which keeps the full
## sentence for tools and tests); it sits above the hand, out of the pins' way.
var prompt: Label
var charm_view: Control # UI-47: a Charm's quick view, from a tap on the rail
var toasts: VBoxContainer # UI-43: ThrowToasts, the hint and the brief notices above the cards
var _prompt_state := ""
var _hint_dismissed := false
var _toasted := {}
var _cancel_serial := 0
var _pitch := 0.0 # extra camera pitch that puts the ball on the layout's ball line
var _framed_for := Rect2() # (lab size, viewport size) the pitch was solved for
var _touch := -1
var _target_touch := -1
var _hold_source := "touch"
var _hold_start_x := 0.0
var _clock_usec := 0
var _ring_start_usec := 0
var _result_timer := 0.0
var _launch_serial := 0
## W19-10 (AV-SP3): what moved this launch's ball by itself, for its cue while it rolls:
## "float" (Apparition), "ouija" (the Ouija Ball's hook) or "".
var spirit_roll := ""
var _last_input: Dictionary = {}
var _handedness := ""
var equipment: RefCounted # CardDeck or DirectLoadout
var equipment_seed := 1
var card_hand: CardHand
var inspector: Control
var motion: Control
var armed_ball := "" # card uid (deck) or item id (direct); empty throws House
var armed_tactical := ""
var keep_card := ""
var cycling := false
var frame_tactics: Dictionary = {} # roll index -> tactical item ids
var frame_leave: Dictionary = {} # W21-2: what honey holds and what grew back before roll 2 (Regrowth)
var frame_actions: Array = [] # E18-C06: instant tactics played this frame (Tactics actions)
var tactic_sheet: Control
var _tactic: Dictionary = {} # the instant tactic being chosen: {uid, item_id, kind, values, ...}
var _tactic_note := ""
var _league_note := "" # LEAGUE-ACCESS: a League this roll's Division opened, told while aiming
var league_theme: Node # E22-L01: the League's environment, lane surfaces, music and backdrop (House and Neon)
var match_number := 1
var match_frame := 1
var _equipment_model := ""
var _kept_last_frame := ""
var frame_mods: Dictionary = {} # roll index -> ball modification of the thrown card
var frame_cards: Dictionary = {} # E18-C50: roll index -> the ball card thrown (its uid)
var frame_luck: Dictionary = {} # E18-C50: rack spot -> a draw (0..99) for each of its falls this frame
var frame_growth: Dictionary = {} # E18-C22: roll index -> the thrown card's growth
var match_mended := false # E18-C26: a Quick Fix lifted Rust for the rest of this match
var match_quenched := false # W20-9: a Quench stopped every crack for the rest of this match
## E18-C34: the Ghost Line's previous line, the match's last roll on it (LaneSpec
## ghost samples); empty at a match's start, saved with the attempt.
var ghost_path: Array = []
## E18-C49 (Nature): the match's lines so far on the Moss (each a roll's moss_path) and the
## run's Charm slot (1-based, 0: none) that Hibernation has asleep; both empty at a match's
## start and saved with the attempt. When this roll's wind began (wind_now()).
var moss: Array = []
var match_asleep := 0
var _wind_from_usec := 0
var weathervane: Weathervane
var _thorn_seed := 0
var _thorn_clumps: Array = []
var run: RunInventory
var shop: Shop
var shop_panel: ShopPanel
var settlement: Dictionary = {}
## The shop's latest notice. Each assignment is a new notice (shop_message_serial),
## so the shop toasts it even when the words repeat (two Cancels in a row).
var shop_message := "":
	set(value):
		shop_message = value
		shop_message_serial += 1
var shop_message_serial := 0
var _shop_stale := false # PERF-8: pins moved in the Pins view; the shop rebuilds when it closes
var _choice: Dictionary = {} # pending shop choice: {kind, index, targets}
## The attempt's League run (one or more Divisions); it answers DivisionRun's questions.
var division: League
var divisions: Array = []
## ContentSet.load_set() result the shell hands in; the lab content when unset.
var content: Dictionary = {}
var hud: DivisionHud
var reactions := Reactions.new()
## Career record shared by the shell across attempts (CareerProfile, saved apart
## from the attempt since E10). E15 (ADR 010): each attempt has a Career uid; frames,
## first clears, championships and discoveries are banked into it at once.
var career: Dictionary = {}
var attempt := 1
var career_attempt := 0
## W20-17: the start a run code named (RunCode.parse), {} for the player's own run. Its shop
## has the code's items; nothing it does counts for the Career, and it is saved apart.
var shared := {}
## ContentSet.career_graph() for this content's registry (the shell hands it in).
var career_graph: Dictionary = {}
var league_entry: Dictionary = {} # the registry's League for this content set
## E10 saves: the shell hands in its store (null = no saving) and, to resume, the
## loaded snapshot payload before the lab enters the tree.
var save_store: RefCounted
var restore_from: Dictionary = {}
var restored_phase := "" # the phase a resume started from ("" for a new attempt)
var restore_warnings: Array = []
var checkpoints := 0
var pending_launch: Dictionary = {} # committed launch not yet resolved: {launch, input}
var _result_view: Dictionary = {}
var _run_highlights: Dictionary = {} # W19-13d: the result sheet's Breakdown (RunHighlights)
var _replay_only := false # showing a restored, already banked frame
var _content: Dictionary = {}
var aim_magnifier: Control # UI-14
var alley_screen: Control # UI-20: celebrations in the magnifier's window
var award_ceremony: Control # UI-22: what a run earned, presented when it ends
var _pending_awards: Dictionary = {} # UI-25: shown when the player leaves the result sheet

func _ready() -> void:
	SettingsPanel.with_defaults(settings)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# UI-2: the side space behind the lane is the House night sky (UI-A1-C option 1,
	# Constellations, the coordinator's default until the owner picks; 0 is Slow
	# stars). The lane renders over it on a transparent background, full width.
	# UI-A8 (owner, 2026-11-24): the House night (string lights, the waxing moon,
	# the treeline); a League with its own flank backdrop replaces it below.
	backdrop = load("res://assets/ui/backdrops/house_night.gd").new()
	backdrop.name = "Backdrop"
	backdrop.option = 1
	backdrop.reduced = bool(settings.get("reduced_motion", false)) or bool(settings.get("reduced_flash", false))
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var container := SubViewportContainer.new()
	container.name = "LaneView"
	container.stretch = true
	container.stretch_shrink = 2
	container.texture_filter = Control.TEXTURE_FILTER_NEAREST
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(container)
	_viewport = SubViewport.new()
	_viewport.transparent_bg = true
	container.add_child(_viewport)
	var gfx := get_node_or_null("/root/Graphics")
	if gfx != null and gfx.has_method("measure_viewport"): gfx.measure_viewport(_viewport) # PERF-7
	_camera = Camera3D.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR # transparent: the backdrop shows through
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.55, 0.52, 0.65)
	environment.ambient_light_energy = 0.7
	_camera.environment = environment
	_viewport.add_child(_camera)
	_camera.current = true
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-50.0, 25.0, 0.0)
	light.light_energy = 1.1
	_viewport.add_child(light)
	_build_ring()
	var overlay := AimOverlay.new()
	overlay.name = "AimOverlay"
	overlay.lab = self
	add_child(overlay)
	weathervane = Weathervane.new()
	weathervane.hide()
	add_child(weathervane)
	status = Label.new()
	status.name = "ThrowStatus"
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.add_theme_font_size_override("font_size", 26)
	status.add_theme_color_override("font_outline_color", Color.BLACK)
	status.add_theme_constant_override("outline_size", 6)
	status.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	status.offset_top = TOP_UI_HEIGHT + 100.0 # below the Division match bar
	status.offset_left = 24
	status.offset_right = -24
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status.visible = false
	add_child(status)
	prompt = Label.new()
	prompt.name = "Prompt"
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt.add_theme_font_size_override("font_size", 20)
	prompt.add_theme_color_override("font_outline_color", Color.BLACK)
	prompt.add_theme_constant_override("outline_size", 6)
	prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# UI-43: the aim hint is a pill just above the cards, under brief toasts.
	toasts = ThrowToasts.new(prompt)
	add_child(toasts)
	next_rack = Button.new()
	next_rack.name = "NextRack"
	next_rack.text = "Next Rack"
	next_rack.custom_minimum_size = Vector2(320, 72)
	next_rack.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	next_rack.position = Vector2(-160, -36)
	next_rack.pressed.connect(_next_rack)
	next_rack.hide()
	add_child(next_rack)
	# Owner's play notes, 2026-12-21: "Instead of just prompting the user to try
	# again, add a 'next' button on the same row for next puzzle. And change 'Try
	# Again' to 'Retry'." It shows with Retry and leaves with it.
	next_puzzle = Button.new()
	next_puzzle.name = "NextPuzzle"
	next_puzzle.text = "Next"
	next_puzzle.pressed.connect(func(): if state == "frame_done": next_puzzle_requested.emit())
	next_puzzle.hide()
	add_child(next_puzzle)
	next_rack.visibility_changed.connect(func(): if not next_rack.visible: next_puzzle.hide())
	pit_stop = Button.new()
	pit_stop.name = "PitStop"
	pit_stop.text = "Pit Stop"
	pit_stop.pressed.connect(_next_rack.bind(true))
	pit_stop.hide()
	add_child(pit_stop)
	if content.is_empty():
		content = ContentSet.load_set("lab")
	if not content.errors.is_empty():
		push_error("Content set %s invalid: %s" % [content.id, str(content.errors)])
	_catalogue = content.catalogue
	if content.get("id", "") in ["house", "neon", "salvage", "royal", "spectral", "foundry", "nature", "tutorial", "practice"]: # UI-13: the tutorial (and UI-39 practice) wear the House theme
		league_theme = LeagueTheme.for_league(content.get("theme", content.get("league_id", "")))
		if league_theme != null:
			_dressing.league_room = true # E22-L03: no fallback mural in front of the League's room
			add_child(league_theme)
			league_theme.track = String(content.get("music", "")) # MUSIC-2: a puzzle's own track
			league_theme.play_music()
			# A League's own backdrop replaces the House sky behind the lane.
			var flank: Control = league_theme.flank()
			if flank != null:
				flank.name = "Backdrop"
				flank.reduced = backdrop.reduced
				flank.mouse_filter = Control.MOUSE_FILTER_IGNORE
				flank.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				var at := backdrop.get_index()
				remove_child(backdrop)
				backdrop.free()
				backdrop = flank
				add_child(backdrop)
				move_child(backdrop, at)
	for entry in _catalogue.items:
		_names[entry.id] = entry.name
	run = RunInventory.create(_catalogue, content.kit.pins, content.kit.deck, int(content.kit.money))
	# E18-C02: after-bank chances (Glass breaking) use the attempt's effects stream.
	run.seed_effects(equipment_seed, int(content.campaign.rng.states.effects) if content.id == "campaign" else 0)
	shop = Shop.create(_catalogue, int(content.campaign.rng.states.shops) if content.id == "campaign" else hash([equipment_seed, "shop"])) # its own stream, never the deck's
	shop.specialists = content.get("specialists", {})
	var blank := CareerProfile.fresh()
	for key in blank:
		if not career.has(key):
			career[key] = blank[key] # in place: the shell shares this record
	if career_graph.is_empty():
		career_graph = ContentSet.career_graph(content.get("unlocks", ContentSet.LAB_UNLOCKS))
	league_entry = career_graph.get("leagues", {}).get(career_graph.get("league_of_set", {}).get(content.id, ""), {})
	shop.unlocked = career.unlocked.duplicate() # a snapshot: later unlocks wait for the next attempt (§16)
	# The owner's backlog (2026-12-20): a League run's shop offers only items from the
	# Leagues the player has opened, snapshot with the unlocks.
	if content.id in ContentSet.LEAGUES:
		shop.open_leagues = opened_leagues(career_graph, career)
	if not shared.is_empty():
		shop.unlocked = RunCode.unlocked(shared)
		shop.open_leagues = RunCode.opened(shared)
	tour = content.get("tour",{})
	if not tour.is_empty():
		if not content.carry.is_empty():
			run = RunInventory.from_dict(content.carry.run,_catalogue)
			shop = Shop.from_dict(content.carry.shop,_catalogue)
			shop.specialists = content.specialists
			run.tidy_reserves() # PIN-KEEP: carried from a shop saved before it
			content.carry = {}
		_tour_shop_setup()
	divisions = content.divisions
	division = League.create(divisions, settings.get("practice", false) or practice_lane())
	division.campaign = content.get("campaign", {}).duplicate(true)
	_content = content.hashes
	score_panel = ScorePanel.new()
	score_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	score_panel.offset_top = -540.0
	score_panel.offset_left = 16.0
	score_panel.offset_right = -16.0
	score_panel.offset_bottom = -16.0
	score_panel.finished.connect(_on_scored)
	score_panel.hide()
	add_child(score_panel)
	card_hand = CardHand.new()
	card_hand.card_pressed.connect(_on_card)
	card_hand.cycle_pressed.connect(_on_cycle)
	card_hand.inspect_requested.connect(_inspect_card)
	card_hand.pins_pressed.connect(open_pins)
	card_hand.lane_pressed.connect(open_lane)
	add_child(card_hand)
	assist_panel = AssistPanel.new()
	assist_panel.throw_requested.connect(_assist_throw)
	assist_panel.preview_changed.connect(_assist_preview)
	add_child(assist_panel)
	if content.has("world"):
		world = Circuit.new()
		world.restore(content.puzzle_record)
		world_board = Dial.new()
		world_board.game = world
		add_child(world_board)
		assist_panel.position_slider.step = 0.01
		if world.pending_pins:
			rack = world.rack.duplicate(true)
			roll_index = 2
	elif content.has("puzzle_record"):
		for charm in content.get("puzzle", {}).get("charms", ["charm.lone_survivor"]): # W20-20: the puzzle's own
			var errors: Array[String] = run.place(String(charm), 0, "charm:new")
			if not errors.is_empty(): push_error("Puzzle setup: " + str(errors))
		puzzle = AnchorPuzzle.new()
		puzzle.puzzle = content.get("puzzle", {})
		add_child(puzzle)
		puzzle.load_record(content.puzzle_record)
		# Reach the verified +0.11 line with keyboard controls.
		assist_panel.position_slider.step = 0.01
		assist_panel.target_slider.step = 0.01
	shop_panel = ShopPanel.new()
	shop_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shop_panel.offset_top = TOP_UI_HEIGHT + 84.0 # below the Division match bar
	shop_panel.offset_left = 12.0
	shop_panel.offset_right = -12.0
	shop_panel.offset_bottom = -12.0
	shop_panel.offer_pressed.connect(_on_offer)
	shop_panel.offer_kept.connect(_on_keep_offer)
	shop_panel.reroll_pressed.connect(_on_reroll)
	shop_panel.sell_pressed.connect(_on_sell)
	shop_panel.continue_pressed.connect(func():
		var at := Time.get_ticks_usec()
		_start_next_match()
		_span("next match", at))
	shop_panel.choice_made.connect(_on_choice)
	shop_panel.choice_cancelled.connect(_on_choice_cancelled)
	shop_panel.charm_reordered.connect(_on_charm_reordered)
	shop_panel.pins_opened.connect(open_shop_pins)
	shop_panel.smelt_pressed.connect(_on_smelt) # W20-9
	shop_panel.cast_pressed.connect(_on_cast)
	shop_panel.hide()
	add_child(shop_panel)
	panels = MatchPanels.new()
	panels.fold_changed.connect(_update_status)
	add_child(panels)
	move_child(panels, card_hand.get_index())
	hud = DivisionHud.new()
	hud.endless_pressed.connect(_continue_endless)
	add_child(hud)
	if not tour.is_empty():
		hud.rule_text.hide()
		Board.inspect_leg(hud.rule_panel,tour)
	hud.layout(TOP_UI_HEIGHT, TOP_UI_HEIGHT + 300.0)
	resized.connect(_layout_resolution)
	hud.intro_done.connect(_on_intro_done)
	hud.retry_pressed.connect(_leave_for_new_run)
	hud.menu_pressed.connect(func(): menu_requested.emit())
	settings_panel = SettingsPanel.new()
	settings_panel.settings = settings
	settings_panel.changed.connect(_apply_settings)
	settings_panel.hide()
	add_child(settings_panel)
	inspector = preload("res://src/presentation/card_inspector.gd").new()
	add_child(inspector)
	pins_view = PinsView.new() # UI-53
	add_child(pins_view)
	pins_view.swap_requested.connect(_on_pins_swap)
	shop_panel.toast_over = pins_view.rack_map
	pins_view.sell_requested.connect(_on_pins_sell)
	pins_view.closed.connect(func(): # PROX-1: a Spread moved away from its neighbour asks again
		if _shop_stale: _refresh_shop() # PERF-8: the moves made in the view
		if state == "shop" and _choice.is_empty() and _unlinked_spread() > 0: _ask_link(_unlinked_spread()))
	lane_view = LaneView.new() # UI-61
	add_child(lane_view)
	tactic_sheet = TacticSheet.new()
	tactic_sheet.chosen.connect(_on_tactic_choice)
	tactic_sheet.cancelled.connect(_close_tactic)
	pins_view.picked.connect(_on_tactic_pick) # PIN-PICK
	pins_view.pick_cancelled.connect(_close_tactic)
	add_child(tactic_sheet)
	motion = preload("res://src/presentation/motion_director.gd").new()
	motion.lab = self
	add_child(motion)
	move_child(motion, 2)
	# UI-14: the top bar becomes a magnifier while the target reticle is moved.
	aim_magnifier = preload("res://src/presentation/aim_magnifier.gd").new()
	aim_magnifier.lab = self
	add_child(aim_magnifier)
	alley_screen = preload("res://src/presentation/alley_screen.gd").new()
	alley_screen.lab = self
	add_child(alley_screen)
	alley_screen.finished.connect(_on_alley_finished)
	award_ceremony = preload("res://src/presentation/award_ceremony.gd").new()
	award_ceremony.lab = self
	add_child(award_ceremony)
	panels.host_equipment_strip(motion.equipment_art) # UI-3: out of the lane
	charm_view = CharmQuickView.new()
	add_child(charm_view)
	panels.charms_tapped.connect(_on_charm_tapped)
	panels.rival_tapped.connect(func(): hud.toggle_rules()) # W21-4
	charm_view.dismissed.connect(_on_charm_view_dismissed)
	roll_details = SecondRollDetails.new()
	add_child(roll_details)
	panels.second_roll.pressed.connect(_show_roll_details)
	roll_details.hidden.connect(func():
		if panels.second_roll.is_visible_in_tree(): panels.second_roll.grab_focus())
	if not restore_from.is_empty():
		_restore(restore_from)
		return
	career_attempt = CareerProfile.begin_attempt(career) if tour.is_empty() else int(tour.seed)
	CareerProfile.record_items(career, _owned_ids(), career_attempt)
	_save_career()
	_apply_settings()
	_new_roll()
	if world != null and world.finished(): _world_result()

## Item ids the run owns now (rack, reserves, Charms, cards and their modifications).
func _owned_ids() -> Array:
	var ids: Array = []
	for owned in run.entries():
		for id in [owned.entry.item_id, String(owned.entry.get("mod", ""))]:
			if not id.is_empty() and id not in ids:
				ids.append(id)
	return ids

## A rival's rules: its own, then any extra rules a League champion carries.
func _rival_rules(rival: Dictionary) -> Array:
	return [rival.get("rule", "")] + rival.get("extra_rules", [])

func _league_key() -> String:
	return league_entry.get("id", "league." + String(content.get("id", "lab")))

## The selected model over the run's card collection; the deck shuffles from the
## session seed. Direct selection is rebuilt every match (its uses are per match).
func _build_equipment() -> void:
	_equipment_model = settings.equipment
	if _equipment_model == "direct":
		var balls: Array = []
		var tacticals: Array = []
		var tactical_uids: Array = []
		for owned in run.entries():
			if not owned.ref.begins_with("card:"):
				continue
			var id: String = owned.entry.item_id
			if Deck.kind(id) == "ball" and id not in balls:
				balls.append(id)
			elif Deck.kind(id) == "tactical":
				tacticals.append(id)
				tactical_uids.append(owned.ref.trim_prefix("card:"))
		equipment = Direct.create(balls, tacticals, tactical_uids)
	else:
		equipment = Deck.create_with(run.deck_cards(), equipment_seed+int(tour.get("leg",1))-1)
	equipment.start_frame()
	_clear_choices()

func _clear_choices() -> void:
	armed_ball = ""
	armed_tactical = ""
	keep_card = ""
	cycling = false

func _item_of(uid: String) -> String:
	return equipment.cards.get(uid, "") if equipment.MODEL == "deck" else equipment.tacticals.get(uid, uid)

func armed_ball_id() -> String:
	return HOUSE if armed_ball.is_empty() else _item_of(armed_ball)

func _on_card(uid: String) -> void:
	if state == "frame_done":
		if equipment.can_retain() and not division.match_over():
			keep_card = "" if keep_card == uid else uid
		_refresh_hand()
		return
	if state != "aim":
		return
	if cycling:
		var errors: Array[String] = equipment.cycle(uid)
		if errors.is_empty():
			if armed_ball == uid: armed_ball = ""
			if armed_tactical == uid: armed_tactical = ""
		cycling = false
		if errors.is_empty():
			_checkpoint("aim") # the draw is spent; a reload cannot fish again
	elif Deck.kind(_item_of(uid)) == "ball":
		if armed_ball != uid and not RivalRules.ball_allowed(active_rules(), _item_of(uid)):
			last_cancel = "house_rules"
			_cancel_serial += 1
		else:
			armed_ball = "" if armed_ball == uid else uid
	elif not Tactics.kind(_item_of(uid)).is_empty():
		_open_tactic(uid)
		return
	elif armed_tactical != uid and roll_index in equipment.tactical_rolls:
		_refuse_tactic("One tactical card per roll.")
	elif armed_tactical != uid and not Tactics.armed_blocked(run.item(_item_of(uid)), blast_rules().get("sticky", [])).is_empty(): # W21-12: Smoker
		_refuse_tactic(Tactics.armed_blocked(run.item(_item_of(uid)), []))
	else:
		armed_tactical = "" if armed_tactical == uid else uid
	_update_status()

## E18-C06: the rules in force this frame (the rival's, unless a Rule Waiver
## suspended them). Introductions, badges and results still name the rival's rules.
func active_rules() -> Array:
	return Tactics.active_rules(division.rules(), frame_actions, match_mended) if division != null else []

func _refuse_tactic(reason: String) -> void:
	last_cancel = "tactic"
	_cancel_serial += 1
	_tactic_note = reason
	_update_status()

## An instant tactic opens its chooser; nothing is spent until a choice is made.
func _open_tactic(uid: String) -> void:
	var item_id := _item_of(uid)
	var reason := Tactics.blocked(item_id, {"roll_index": roll_index, "thrown": frame_reports.size(), "boss": division.is_boss(),
		"rules": division.rules(), "rack": rack, "run": run, "actions": frame_actions, "mended": match_mended, "quenched": match_quenched,
		"reports": frame_reports, "leave": frame_leave})
	if reason.is_empty() and roll_index in equipment.tactical_rolls:
		reason = "One tactical card per roll."
	if not reason.is_empty():
		_refuse_tactic(reason)
		return
	_tactic = {"uid": uid, "item_id": item_id, "kind": Tactics.kind(item_id)}
	state = "tactic"
	last_cancel = ""
	_tactic_step()

## The next question for the tactic being chosen. PIN-PICK (owner, 2026-12-09): a
## question about pins is asked on the Pins view (`_ask_pins`); the list sheet keeps
## only the confirmations (Rule Waiver, Quick Fix, Second Audience).
func _tactic_step() -> void:
	var name_at := func(entry): return _names.get(entry.item_id, entry.item_id)
	var text := ""
	var labels: Array = []
	var values: Array = []
	match _tactic.kind:
		"relocate_pin":
			var options: Array = Tactics.nudge_options(rack)
			if not _tactic.has("position"):
				_ask_pins("Nudge: Which standing pin moves?", options.map(func(o): return int(o.position)), false,
					"Tap a standing pin to read it, then Choose. It moves to an empty spot beside it, this roll only.", "Choose")
			else:
				var to: Array = []
				for option in options:
					if option.position == _tactic.position: to = option.to.map(func(q): return int(q))
				_ask_pins("Nudge: Move pin %d to which empty spot?" % _tactic.position, to, false,
					"Tap an empty spot beside it, then Move Here.", "Move Here", "Pin_%d" % _tactic.position)
			return
		"reserve_swap":
			if not _tactic.has("reserve"):
				_ask_pins("Reserve Call: Which reserve pin plays this frame?", Tactics.reserve_options(run), true,
					"Tap a reserve to read it, then Choose.", "Choose")
			else:
				_ask_pins("Reserve Call: %s replaces which rack pin, this frame only?" % name_at.call(run.reserves[_tactic.reserve - 1]),
					range(1, RunInventory.RACK_SIZE + 1), false, "Tap the rack pin it stands in for, then Swap In.", "Swap In", "Reserve_%d" % _tactic.reserve)
			return
		"waive_rule":
			var rules: Array = division.rules().map(func(r): return _names.get(r, r))
			text = "Rule Waiver: %s will not apply for the rest of this frame." % " + ".join(rules)
			labels.append("Waive %s" % " + ".join(rules))
			values.append(true)
		"mend_match":
			text = "Quick Fix: Rust is lifted for the rest of this match, so every modification works."
			labels.append("Lift Rust")
			values.append(true)
		"second_roll": # E18-C32
			text = "Second Audience: One and Done is lifted for this frame, so it gets its second roll."
			labels.append("Take a Second Roll")
			values.append(true)
		"decree": # E18-C32
			_ask_pins("Royal Decree: Which pin's Value counts double this frame?", range(1, RunInventory.RACK_SIZE + 1), false,
				"Tap a pin to read it, then Double.", "Double")
			return
		"keg": # W20-9
			_ask_pins("Powder Keg: Which pin bursts when it falls this frame?", range(1, RunInventory.RACK_SIZE + 1), false,
				"Tap a pin to read it, then Prime. It adds no Value this frame.", "Prime")
			return
		"quench":
			text = "Quench: No pin cracks for the rest of this match. Pins already cracked stay Wood."
			labels.append("Quench the Rack")
			values.append(true)
		"brace":
			text = "Hard Hat: On this roll only the ball can knock pins down, +10 Value for each it does."
			labels.append("Brace the Pins")
			values.append(true)
		"blowdown":
			text = "Blowdown: Pressure Gauge is lifted for this frame, so it banks in full. It costs $%d now." % Tactics.BLOWDOWN_COST
			labels.append("Blow Down · $%d" % Tactics.BLOWDOWN_COST)
			values.append(true)
		"turn_season": # W21-12
			var next := Seasons.name_of(Seasons.after(season()))
			text = "Leap Year: Turn %s to %s? The year stays a season ahead." % [Seasons.name_of(season()), next]
			labels.append("Turn to %s" % next)
			values.append(true)
		"replant": # every pin shows: the ones to choose from are down
			_ask_pins("Replant: Which fallen pin stands up?", Tactics.replant_options(frame_reports, frame_leave, rack), false,
				"Tap a fallen pin to read it, then Replant. It pays again if it falls again.", "Replant", "", false)
			return
		"tangle":
			var pairs: Array = Tactics.tangle_options(rack, frame_actions, frame_reports)
			if not _tactic.has("position"):
				_ask_pins("Tanglevine: Which standing pin do you tie?", pairs.map(func(o): return int(o.position)), false,
					"Tap a pin to read it, then Choose. You pick the other one next.", "Choose")
			else:
				_ask_pins("Tanglevine: Tie pin %d to which pin?" % _tactic.position, pairs.filter(func(o): return o.position == _tactic.position).front().to, false,
					"Tap any standing pin, near or far, then Tie. When one falls, so does the other.", "Tie", "Pin_%d" % _tactic.position)
			return
		"swap_charms": # E18-C38: two questions on the list sheet, a Charm each
			var charm_label := func(slot): return "Charm %d: %s" % [slot, _names.get(run.charms[slot - 1].item_id, run.charms[slot - 1].item_id)]
			if not _tactic.has("first"):
				text = "Changeling: Which Charm changes places, for this frame only?"
				values = range(1, run.charms.size() + 1)
			else:
				text = "Changeling: %s changes places with which Charm?" % charm_label.call(int(_tactic.first))
				values = range(1, run.charms.size() + 1).filter(func(slot): return slot != int(_tactic.first))
			labels = values.map(func(slot): return charm_label.call(slot))
		"move_mod":
			var options: Array = Tactics.refit_options(run)
			if not _tactic.has("position"):
				_ask_pins("Strip and Refit: Which pin's modification moves?", options.map(func(o): return int(o.position)), false,
					"Tap a modified pin to read it, then Choose.", "Choose", "", false)
			else:
				var mod_id: String = run.rack[_tactic.position].mod
				var to: Array = []
				for option in options:
					if option.position == _tactic.position: to = option.to.map(func(q): return int(q))
				_ask_pins("Strip and Refit: Move %s from pin %d to which pin?" % [_names.get(mod_id, mod_id), _tactic.position], to, false,
					"Tap a pin without a modification, then Refit. It stays there for the run.", "Refit", "Pin_%d" % _tactic.position, false)
			return
	_tactic.values = values
	tactic_sheet.open(text, labels)
	_update_status()

## PIN-PICK: asks a tactic's question about pins on the Pins view. `values` are rack
## positions, or reserve slots (1-based) when `reserve`; `source` is the place a second
## question moves. Owner, 2026-12-09: "the pin view shouldn't show pins not currently
## up in-game unless it makes sense for the mod/feature": the pins down this roll show
## as empty spots and cannot be chosen, except for a choice that outlasts the roll
## (`standing_only` false: Strip and Refit's modification stays for the run).
func _ask_pins(question: String, values: Array, reserve: bool, hint: String, choose_text: String, source: String = "", standing_only: bool = true) -> void:
	var rack_entries := _rack_entries(standing_only)
	if standing_only and not reserve: # a spot asked for empty (Nudge) is still a choice
		values = values.filter(func(v): return not String(rack_entries[int(v) - 1].item_id).is_empty() or source.begins_with("Pin_"))
	_tactic.values = values
	tactic_sheet.hide()
	var reserves: Array = []
	for i in run.reserves.size():
		reserves.append(_pin_entry(run.reserves[i] if run.reserves[i] is Dictionary else {}, "Reserve %d" % (i + 1), 0))
	var allowed: Array = values.map(func(v): return ("Reserve_%d" if reserve else "Pin_%d") % int(v))
	pins_view.make_tile = shop_panel._tile
	pins_view.open_pick(rack_entries, reserves, question, allowed, hint, choose_text, source)
	_update_status()

## The Pins view's rack (1..10). `standing_only`: a pin down this roll is an empty spot.
func _rack_entries(standing_only: bool) -> Array:
	var standing := {}
	for entry in rack.get("standing", []):
		standing[int(entry.position)] = true
	var out: Array = []
	for position in range(1, RunInventory.RACK_SIZE + 1):
		if standing_only and not standing.has(position):
			out.append({"item_id": "", "mod": "", "text": "The %d-pin's spot: Empty, its pin is down this roll." % position})
		else:
			out.append(_pin_entry(run.rack.get(_next_spot_of(position), {}), "The %d-pin" % position, position))
	return out

## E18-C49 (Migration): between frames the Pins view shows the next frame's rack: the spot
## now of the pin that will stand at `position` (home again once the match is over).
func _next_spot_of(position: int) -> int:
	if state != "frame_done":
		return position
	var by := RunInventory.RACK_SIZE - run.shifted if division.match_over() else int(RivalRules.shifts(active_rules()))
	return run.spot_before(position, by) # E18-C50: and a Goose Pin's own move

## PIN-PICK: Choose on the Pins view answers the tactic's question.
func _on_tactic_pick(tile_name: String) -> void:
	if state != "tactic": return
	_on_tactic_choice(_tactic.get("values", []).find(int(tile_name.get_slice("_", 1))))

func _on_tactic_choice(index: int) -> void:
	if state != "tactic" or index < 0 or index >= _tactic.get("values", []).size():
		return
	var value = _tactic.values[index]
	match _tactic.kind:
		"relocate_pin":
			if not _tactic.has("position"):
				_tactic.position = value
				_tactic_step()
				return
			_play_tactic({"position": _tactic.position, "to": value})
		"reserve_swap":
			if not _tactic.has("reserve"):
				_tactic.reserve = value
				_tactic_step()
				return
			_play_tactic({"reserve": _tactic.reserve, "position": value, "called": run.reserves[_tactic.reserve - 1].item_id,
				"displaced": run.rack[value].item_id, "restored": false})
		"waive_rule":
			_play_tactic({"rules": division.rules().duplicate()})
		"mend_match", "second_roll", "quench", "brace", "blowdown", "turn_season":
			_play_tactic({})
		"decree", "keg":
			_play_tactic({"position": value, "pin": run.rack[value].item_id})
		"replant": # W21-12
			_play_tactic({"position": value})
		"tangle":
			if not _tactic.has("position"):
				_tactic.position = value
				_tactic_step()
				return
			_play_tactic({"spots": [int(_tactic.position), int(value)]})
		"swap_charms":
			if not _tactic.has("first"):
				_tactic.first = value
				_tactic_step()
				return
			_play_tactic({"slots": [int(_tactic.first), int(value)], "charms": [run.charms[int(_tactic.first) - 1].item_id, run.charms[int(value) - 1].item_id]})
		"move_mod":
			if not _tactic.has("position"):
				_tactic.position = value
				_tactic_step()
				return
			_play_tactic({"position": _tactic.position, "to": value, "mod": run.rack[_tactic.position].mod})

## Spends the card and applies the tactic now, before the throw; saved at once.
func _play_tactic(fields: Dictionary) -> void:
	var errors: Array[String] = equipment.play(_tactic.uid, roll_index)
	if not errors.is_empty():
		push_error("Tactical card not played: " + str(errors))
		_close_tactic()
		return
	var action := {"kind": _tactic.kind, "item_id": _tactic.item_id, "roll": roll_index}
	action.merge(fields)
	match action.kind:
		"relocate_pin":
			rack = Tactics.apply_nudge(rack, int(action.position), int(action.to))
		"reserve_swap":
			Tactics.swap_reserve(run, int(action.reserve), int(action.position))
		"mend_match":
			match_mended = true
		"quench": # W20-9
			match_quenched = true
		"blowdown": # W20-9: paid as it is played; saved with the action below
			var paid: Array[String] = run.pay(Tactics.BLOWDOWN_COST, "tactic", action.item_id)
			if not paid.is_empty():
				push_error("Blowdown not paid: " + str(paid))
		"replant": # E18-C50
			frame_leave = Regrowth.replant(frame_leave, int(action.position))
			rack = LaneWorld.regrow(rack, [int(action.position)])
		"turn_season":
			run.turn_season()
			action["season"] = season()
		"move_mod":
			var moved: Array[String] = run.refit(int(action.position), int(action.to))
			if not moved.is_empty():
				push_error("Strip and Refit not applied: " + str(moved))
	frame_actions.append(action)
	frame_tactics[roll_index] = [action.item_id]
	armed_tactical = "" # one tactical card per roll
	_tactic = {}
	tactic_sheet.hide()
	_end_pick()
	if action.kind in ["waive_rule", "mend_match", "second_roll", "decree", "swap_charms", "keg", "quench", "brace", "blowdown", "turn_season", "tangle"]: # the rack is unchanged
		state = "aim"
		_checkpoint("aim")
		_update_status()
	else:
		_new_roll() # the lane rebuilds with the moved or called pin; saved as aim
	tactic_played.emit(action.duplicate(true))

func _close_tactic() -> void:
	if state != "tactic":
		return
	_tactic = {}
	tactic_sheet.hide()
	_end_pick()
	state = "aim"
	_update_status()

## PIN-PICK: puts away a question still open on the Pins view, without answering it.
func _end_pick() -> void:
	if pins_view != null and pins_view.picking:
		pins_view.picking = false
		pins_view.hide()

## Cycle arms a one-card swap: the next card pressed is discarded and replaced.
func _on_cycle() -> void:
	if state == "aim" and equipment.can_cycle():
		cycling = not cycling
		_update_status()

func _refresh_hand() -> void:
	if card_hand == null or equipment == null:
		return
	# PERF-4: the run's cards and Charms keep their art loaded while in the run.
	var owned: Array = run.deck_cards().values() + run.charms.map(func(e): return String(e.item_id))
	preload("res://src/presentation/item_assets.gd").hold(owned)
	var cards: Array = []
	for option in equipment.options():
		var item := FrameBuilder.item(_catalogue, option.item_id)
		var detail := _effect_text(item)
		if equipment.MODEL == "direct" and option.kind == "ball":
			detail += "\n%d left" % option.uses
		elif equipment.MODEL == "deck" and not run.card_mod(option.uid).is_empty():
			detail += "\n+ " + _names.get(run.card_mod(option.uid), "")
		# UI-43: a ball the rule in force forbids is marked (dimmed) while aiming.
		var barred: bool = state == "aim" and option.kind == "ball" and not RivalRules.ball_allowed(active_rules(), option.item_id)
		# UI-53: what a pulled card shows above itself: its effect, and its modification's.
		var peek := "%s: %s" % [item.get("name", option.item_id), Sentence.cap(_effect_text(item))]
		var card_mod: String = run.card_mod(option.uid) if equipment.MODEL == "deck" else ""
		if not card_mod.is_empty():
			peek += "\n+ %s: %s" % [_names.get(card_mod, card_mod), Sentence.cap(_effect_text(run.item(card_mod)))]
			if not RivalRules.mod_plays(active_rules(), run.item(card_mod)):
				peek += " (off under Rust)"
		elif option.kind == "ball":
			peek += "\nNo modification"
		cards.append({"uid": option.uid, "item_id": option.item_id, "title": item.get("name", option.item_id), "detail": detail, "kind": option.kind, "rarity": item.get("rarity","common"), "art_index": 3 if option.kind == "tactical" else 2, "barred": barred, "peek": peek})
	var marks := {}
	if not armed_ball.is_empty(): marks[armed_ball] = "ball"
	if not armed_tactical.is_empty(): marks[armed_tactical] = "tactical"
	if not keep_card.is_empty(): marks[keep_card] = "keep"
	var counts: Dictionary = equipment.counts()
	var header: String
	if equipment.MODEL == "deck":
		# UI-61 (owner, 2026-12-03: "You can remove the 'Draw/Discard/Used' text from the
		# hand section so there's room for another button"): no pile counts.
		header = ""
		if state == "frame_done":
			header = UiTheme.pick("Keep a card? (optional) · Hold or double-tap to inspect", "Keep a card? (optional)") if not division.match_over() else UiTheme.pick("Match over — the deck recombines and reshuffles", "Match over")
		elif cycling:
			header = "Select discard:" # UI-72 (owner, 2026-12-04), one line
	else:
		header = "Bag · House always ready · Specials %d uses left this match" % counts.special_uses
	var choosing: bool = state == "aim" or (state == "frame_done" and equipment.can_retain() and not division.match_over())
	card_hand.reduced_motion = settings.reduced_motion
	shop_panel.reduced_motion = settings.reduced_motion
	# UI-2: portrait fans the hand at the thumbs (above the score once a frame is
	# done); landscape lays it in the hand flank, folded away on narrow screens.
	var portrait := size.y >= size.x
	var rect: Rect2 = regions.get("hand", Rect2(16, size.y - 300, size.x - 32, 284))
	if portrait and state == "frame_done":
		var top: float = regions.rival.end.y + 8.0
		rect = Rect2(rect.position.x, top, rect.size.x, maxf(_score_top - 8.0 - top, 200.0))
	# UI-8: choosing a card to keep, the hand has no Cycle or Pins button and its
	# cards are as tall as the section allows (the header, the frame, the fan's drop).
	card_hand.keep_mode = state == "frame_done"
	# UI-9: keeping a card, the hand itself takes off its chrome (padding, the header
	# as it reads then, the fan's drop: CardHand.keep_reserve), so the cards take the
	# rest of the section's height.
	card_hand.max_card_height = (rect.size.y if state == "frame_done" else PORTRAIT_CARD_HEIGHT) if portrait else 400.0
	card_hand.show_cards(cards, marks, header, equipment.MODEL == "deck", state == "aim" and equipment.can_cycle(), choosing)
	card_hand.cycle_button.text = "Cancel" if cycling else "Cycle"
	# The roll view (UI-3): the hand leaves once the ball is away, and while the ball
	# is held, so the whole lower screen is room to swirl (owner, 2026-11-08).
	card_hand.visible = state not in ["holding", "rolling", "result", "scoring", "shop", "intro", "division_over"] and (portrait or not regions.get("fold", false) or panels.show_hand) \
		and not practice_lane() # UI-39: the practice lane has no cards
	card_hand.set_mode("fan" if portrait else "flank", settings.handedness == "left")
	card_hand.set_anchors_preset(Control.PRESET_TOP_LEFT)
	card_hand.grow_vertical = Control.GROW_DIRECTION_END
	card_hand.position = rect.position
	card_hand.custom_minimum_size = rect.size
	card_hand.size = rect.size
	if world_board != null: world_board.present(rect, state)
	if puzzle != null:
		if puzzle.is_pattern() and state == "aim": # W20-23: the map and the frames left
			puzzle.track(rack.get("standing", []).map(func(e): return int(e.position)), division.frames_left())
		puzzle.present(rect, state)

func _effect_text(item: Dictionary) -> String:
	return ScoreLog.item_text(item, _names)

## UI-34 (owner, 2026-11-20): an owned item's full rules, as its offer showed them:
## its effect, any tradeoff, and its modification's effect.
func _owned_rules(item: Dictionary, mod: String) -> String:
	var rules := _effect_text(item)
	if not String(item.get("downside", "")).is_empty():
		rules += "\nTradeoff: " + String(item.downside)
	if not mod.is_empty():
		var mod_item: Dictionary = run.item(mod)
		rules += "\n%s: %s" % [mod_item.get("name", mod), Sentence.cap(_effect_text(mod_item))]
	return rules

## In-world target marker; the readable ring itself is drawn by the aim overlay.
func _build_ring() -> void:
	var arrow := PrismMesh.new()
	arrow.size = Vector3(0.12, 0.14, 0.03)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.no_depth_test = true
	_marker = MeshInstance3D.new()
	_marker.name = "TargetMarker"
	_marker.mesh = arrow
	_marker.material_override = material
	_marker.rotation_degrees = Vector3(0.0, 0.0, 180.0)
	_viewport.add_child(_marker)

## PERF-8: every shader a lane has drawn stays compiled for the session, so a later
## lane re-uses the program instead of compiling it again: a custom shader is kept
## itself; a StandardMaterial3D's generated shader (shared by every material with the
## same features, and freed with the last of them) is kept by a stand-in with the
## same features and a blank texture for each of its textures, so no art is held.
## A few dozen small resources at most. The old lane's own materials are also kept
## until the next roll, so a shader is never without a user while a stand-in or a
## new material takes it up. The same holds for the League environment and the
## alley when a new stage replaces them.
var _kept_materials: Array = []
var _stage_kept: Array = []
static var _shaders_by_code := {}
static var _kept_looks := {}
static var _blank_texture: Texture2D

## Every material drawn under `root`, once each (overrides, surfaces, next passes).
static func _materials_in(root: Node) -> Array:
	var seen: Array = []
	if root == null: return seen
	for node in root.find_children("*", "GeometryInstance3D", true, false):
		var shape := node as GeometryInstance3D
		var list: Array = [shape.material_override, shape.material_overlay]
		if shape is MeshInstance3D:
			var instance := shape as MeshInstance3D
			for i in instance.get_surface_override_material_count(): list.append(instance.get_surface_override_material(i))
			if instance.mesh != null:
				for i in instance.mesh.get_surface_count(): list.append(instance.mesh.surface_get_material(i))
		for material in list:
			while material != null and material not in seen:
				seen.append(material)
				material = material.next_pass
	return seen

func _keep_lane_shaders(root: Node) -> Array:
	var seen := _materials_in(root)
	for material in seen:
		if material is ShaderMaterial and material.shader != null:
			if not _shaders_by_code.has(material.shader.code): _shaders_by_code[material.shader.code] = material.shader
		elif material is BaseMaterial3D:
			_keep_look(material)
	return seen

## PERF-8: one Shader for each shader code. Lane finishes carry their own Shader with
## the same code (a .tres per lane condition), and each League environment makes a
## new one; the Web build compiles every Shader object anew, so the first boss's lane
## and each Division's backdrop compiled 5–6 programs again. Newly built art takes
## the Shader already compiled for its code; a material keeps its parameters when
## its shader is swapped.
static func share_shaders(root: Node) -> void:
	for material in _materials_in(root):
		if not (material is ShaderMaterial) or material.shader == null: continue
		var shared: Shader = _shaders_by_code.get(material.shader.code)
		if shared == null: _shaders_by_code[material.shader.code] = material.shader
		elif shared != material.shader: material.shader = shared

static func _keep_look(material: BaseMaterial3D) -> void:
	var parts: PackedStringArray = [material.get_class()]
	var textures: Array = []
	for prop in material.get_property_list():
		if not (prop.usage & PROPERTY_USAGE_STORAGE) or prop.name == "next_pass": continue
		var value = material.get(prop.name)
		if prop.type == TYPE_BOOL or prop.type == TYPE_INT: parts.append("%s=%s" % [prop.name, value])
		elif value is Texture2D:
			parts.append(prop.name)
			textures.append(prop.name)
	var key := "|".join(parts)
	if _kept_looks.has(key): return
	if _blank_texture == null:
		_blank_texture = ImageTexture.create_from_image(Image.create(1, 1, false, Image.FORMAT_RGBA8))
	var stand_in := material.duplicate() as BaseMaterial3D
	stand_in.next_pass = null
	for prop in textures: stand_in.set(prop, _blank_texture)
	# A material takes its shader only once its render ID is asked for (Godot sets
	# materials up lazily); a stand-in never drawn would otherwise hold nothing.
	# Checked with Mesa's shader dump and the shader caches off: without this the
	# next lane compiled the shader again; with it, nothing.
	stand_in.get_rid()
	_kept_looks[key] = stand_in

## Kept stand-ins and shaders (the scratch probe and tests read the count).
static func kept_shader_count() -> int:
	return _shaders_by_code.size() + _kept_looks.size()

## A fresh lane for the next roll; saves the aim checkpoint unless a restore is
## rebuilding a lane for a state that is already saved.
func _new_roll(save: bool = true) -> void:
	_league_note = ""
	if run != null and frame_reports.is_empty(): # E18-C50: a frame begins with the honey Queen Bee kept
		var kept: Dictionary = run.kept_honey() if _nature_charms().keeps > 0 else {}
		frame_leave = {"honey": kept, "kept": kept.duplicate()} if not kept.is_empty() else {}
	# A player can return to the board before banking the first frame in D8.
	if division.division_number() == Tour.UNLOCK_DIVISION and not _uncounted() and tour.is_empty():
		var record: Dictionary = career.records.get(_league_key(), {})
		if not record.is_empty() and int(record.best_division) < Tour.UNLOCK_DIVISION:
			var before := int(record.best_division)
			record.best_division = Tour.UNLOCK_DIVISION
			_save_career()
			# LEAGUE-ACCESS (owner, 2026-12-22: "two D8s" open Royal): reaching it says so.
			var opened: Array = UnlockGraph.opened_by_reach(career_graph, career.get("unlocked", []), career.records, _league_key(), before)
			if not opened.is_empty():
				_league_note = "Division %d reached: The %s %s open." % [Tour.UNLOCK_DIVISION, ClubhouseModel._listed(opened.map(func(id): return String(career_graph.leagues[id].get("name", id)))),
					"is" if opened.size() == 1 else "are"]
	_preview_key = []
	_preview = {}
	var started := Time.get_ticks_usec()
	# PERF-8 (the owner's phone log, 2026-12-06: a 0.7–0.9 s hitch at every new aim):
	# the old lane is freed only once the new one is built and dressed. Godot frees a
	# StandardMaterial3D's generated shader with the last material that uses it, so
	# freeing the old lane first threw away and re-compiled 18 shader programs every
	# roll (seen by counting WebGL links in the web build); a phone's browser compiles
	# each one slowly.
	var old_lane := lane
	if old_lane:
		_viewport.remove_child(old_lane)
	# Keep the old world alive until the viewport has detached from its scenario.
	var retired := _viewport.world_3d
	_viewport.world_3d = World3D.new()
	retired = null
	lane = LaneWorld.new()
	lane.name = "Lane"
	_viewport.add_child(lane)
	lane.lane_condition = division.current().get("lane_condition", "lane.house")
	lane.ghost_path = ghost_path.duplicate()
	lane.slag = slag_lumps() # E18-C41: the Slag Heap's lumps this match
	lane.thorns = thorn_clumps() # E18-C49: Nature's lanes
	lane.moss = moss.duplicate(true)
	_wind_from_usec = _clock_usec
	_arm_lane_rules()
	var setup_at := Time.get_ticks_usec()
	# W20-6: each pin's modification weighs in too, if it plays under the rules in force.
	lane.setup(rack, _dressing, ItemPhysics.profiles(_catalogue, run.loadout().pins, RivalRules.frame_loadout(active_rules(), run.loadout(), run.item).get("pin_mods", {})))
	if "blind_rack" in active_rules() and roll_index==2:
		for pin in lane.pins.values(): pin.hide()
	_span("lane setup", setup_at)
	dress_stage(division.division_number(), division.division_number() == division.division_count() and division.is_boss())
	if league_theme != null:
		league_theme.dress_lane(lane, lane.lane_condition)
	else: # E18-C29: a lane drawn in code needs no theme (Royal's, on its fixture League)
		LeagueTheme.dress_code_finish(lane, lane.lane_condition)
	LeagueTheme.show_ghost_path(lane, ghost_path) # E18-C34: the previous line on the Ghost Line
	LeagueTheme.show_slag(lane, lane.slag) # E18-C41: the lumps on the Slag Heap
	NatureLane.show_thorns(lane, lane.thorns) # E18-C49: the brambles, the strips of moss, the leaves
	NatureLane.show_moss(lane, moss)
	NatureLane.show_wind(lane, wind_now, func(): return settings.reduced_motion)
	share_shaders(lane)
	if old_lane:
		# Materials dressed onto the lane after this point (ball art, pin identities
		# loaded from their .tres) find their shaders still compiled.
		_kept_materials = _keep_lane_shaders(old_lane) + _stage_kept
		old_lane.free()
	_stage_kept = []
	lane.roll_finished.connect(func(report):
		var at := Time.get_ticks_usec()
		_on_roll_finished(report)
		_span("roll end", at))
	lane.mirror_crossed.connect(func(): # G13: the Mirror Line's crossing flash
		mirror_flashes += 1
		LeagueTheme.flash_mirror(lane, settings.reduced_motion or settings.reduced_flash))
	start_x = assist_panel.values().start_x if settings.assist else 0.0
	lane.place_ball(start_x)
	state = "aim"
	_ring_start_usec = _clock_usec
	_aim_camera()
	_update_status()
	if save:
		_checkpoint("aim")
	_span("new roll", started)

func _apply_settings() -> void:
	if not tour.is_empty():
		settings.practice = false
		settings.equipment = "deck"
	if settings.handedness != _handedness:
		_handedness = settings.handedness
		_set_target(Ring.default_target(_handedness))
	_flick.tuning = Held.DEFAULTS.duplicate()
	_flick.tuning.merge(settings.get("throw_tuning", {}), true)
	_flick.tuning.sensitivity = settings.sensitivity
	assist_panel.visible = settings.assist
	_layout_resolution()
	if settings.assist and state == "aim" and lane:
		_assist_preview(assist_panel.values())
	# Practice applies to an attempt that has not thrown yet, otherwise to the next attempt.
	# (A test fixture since UI-39; How to Play's practice lane is always in practice.)
	if division != null and not practice_lane() and settings.get("practice", false) != division.practice and _launch_serial == 0:
		division = League.create(divisions, settings.practice)
		_checkpoint("aim")
	if hud != null:
		hud.reduced_motion = settings.reduced_motion
	if backdrop != null:
		backdrop.reduced = settings.reduced_motion or settings.get("reduced_flash", false)
	# A model switch applies now at the very start of a match, otherwise at the next match.
	if settings.equipment != _equipment_model and (equipment == null or (state == "aim" and roll_index == 1 and match_frame == 1)):
		var first := equipment == null
		_build_equipment()
		if not first:
			_checkpoint("aim")
	_update_status()

func toggle_settings() -> void:
	settings_panel.visible = not settings_panel.visible
	if settings_panel.visible:
		settings_panel.handedness.grab_focus()

func _process(delta: float) -> void:
	_clock_usec += int(round(delta * 1000000.0))
	_frame_camera()
	if state in ["rolling", "result", "frame_done"] and not settings.reduced_motion:
		var ball_f: float = -lane.ball_position().z
		var cam_f := clampf(ball_f - 2.6, Lane.BALL_START_F - AIM_BACK, DECK_VIEW_F)
		var target := Lane.world(0.0, cam_f, lerpf(AIM_HEIGHT, 1.25, inverse_lerp(0.0, DECK_VIEW_F, cam_f)))
		_camera.position = _camera.position.lerp(target, 1.0 - exp(-8.0 * delta))
		_camera.look_at(Lane.world(0.0, minf(_camera.position.z * -1.0 + 6.0, Lane.HEAD_PIN_F + 0.35), 0.12))
		_camera.rotate_object_local(Vector3.RIGHT, _pitch)
	_track_horizon()
	# UI-95 (owner, 2026-12-07): a rival's quote stays up until the pin tally is done,
	# so a strike's line can be read while the frame is counted.
	if hud != null and hud.reaction.visible and state != "scoring" and reactions.visible_at(_clock_usec).is_empty():
		hud.hide_reaction()
	var ringing: bool = state == "holding" or (state == "aim" and settings.assist)
	ring_radius = Ring.radius(_clock_usec - _ring_start_usec, settings.reduced_motion) if ringing else Ring.RING_MAX
	_update_ring()
	_update_weathervane()
	assist_panel.visible = settings.assist and state == "aim"
	if state == "holding" and lane.state == "ready":
		_flick.tick(_input_usec())
		_draw_held_ball(delta)
	if state == "result":
		_result_timer += delta
		if _result_timer >= RESULT_HOLD_SEC:
			_advance()

## E18-C49: the weathervane at the left side of the screen, like a gauge, while a ball may be
## thrown on the Wind and until it has rolled.
func _update_weathervane() -> void:
	weathervane.visible = lane != null and lane.lane_condition == Lane.WIND and state in ["aim", "holding", "rolling"]
	if weathervane.visible:
		if lane.state == "ready" or weathervane.position == Vector2.ZERO: # it stays put once the hand leaves
			weathervane.position = MatchPanels.vane_at(regions, [card_hand, panels.slip])
		weathervane.show_wind(wind_now(), lane.state != "ready", settings.reduced_motion)

func _update_ring() -> void:
	_marker.visible = state in ["aim", "holding"]
	if _marker.visible:
		_marker.position = Lane.world(target_x * Lane.LANE_HALF_WIDTH, Lane.TARGET_PLANE_F, 0.55)
		(_marker.material_override as StandardMaterial3D).albedo_color = ring_color()

func ring_color() -> Color:
	return RING_COLORS[Ring.grade(ring_radius, zone_scale())]

## E17-L02: what the rules in force change in the roll (Oil Slick, Narrow Lane,
## Strobe). Set on each new lane and again at commit, so a Rule Waiver played while
## aiming is honoured, and on resume, so a restart re-simulates the same roll.
func lane_rules() -> Dictionary:
	var ids := active_rules()
	var values := RivalRules.lane_rules(ids)
	if not tour.is_empty():
		if "boss_rule.oil_slick" in ids: values.hook_scale = Tour.grade(tour,"oil_slick")
		if "boss_rule.narrow_lane" in ids: values.gutter_edge = Lane.LANE_HALF_WIDTH-Tour.grade(tour,"narrow_lane")*Lane.BOARD_WIDTH
		if "boss_rule.strobe" in ids: values.zone_scale = Tour.grade(tour,"strobe")
		if "crosswind" in ids: values.crosswind = 0.14
		if "shrinking_ring" in ids: values.zone_scale = values.get("zone_scale",1.0)*pow(0.8,match_frame)
	return values

## E18-C41: the Slag Heap's lumps for this match, from the attempt's seed and the
## match, so a restored attempt meets the same lumps (nothing else to save). Empty on
## every other lane.
func slag_lumps() -> Array:
	if division == null or String(division.current().get("lane_condition", "")) != Lane.SLAG_HEAP:
		return []
	return Lane.slag_lumps(hash([equipment_seed, String(division.current().id)]))

## E18-C49: the Thorns' clumps for this match, as the Slag Heap's lumps; laid once a match.
func thorn_clumps() -> Array:
	if division == null or String(division.current().get("lane_condition", "")) != Lane.THORNS:
		return []
	var laid := hash([equipment_seed, String(division.current().id)])
	if _thorn_clumps.is_empty() or laid != _thorn_seed:
		_thorn_seed = laid
		_thorn_clumps = Lane.thorn_clumps(laid)
	return _thorn_clumps

## E18-C49: the wind across the Wind lane now (m/s², + to the bowler's right): it keeps
## changing until the release, on this roll's own course, and then holds the value the ball
## was thrown in. 0 on every other lane.
func wind_now() -> float:
	if lane == null or lane.lane_condition != Lane.WIND:
		return 0.0
	if lane.state != "ready":
		return lane.wind
	return Lane.wind_at(hash([equipment_seed, String(division.current().id), match_frame, roll_index]), (_clock_usec - _wind_from_usec) / 1000000.0)

## What the rules in force and the thrown card change in the next roll. `thrown`
## ({ball_id, mod}) is a committed launch's card on resume; otherwise the armed card.
func _arm_lane_rules(thrown: Dictionary = {}) -> void:
	if lane != null:
		lane.rules = lane_rules()
		lane.rules.merge(card_rules(thrown))
		lane.rules.merge(blast_rules())

## W20-6 (E18-C43): the frame's blasts so far, for the next roll: a falling pin's blast
## (Fuse Pins) is once a frame, and so is Chain Reaction's (a Charm's, not a frozen one).
func blast_rules() -> Dictionary:
	if run == null:
		return {}
	var had := func(kind: String) -> bool:
		return frame_reports.any(func(r): return Array(r.knockdown_log.get("blasts", [])).any(func(b): return b.kind == kind))
	var out := {}
	if had.call("fall"):
		out["fall_burst_used"] = true
	var keg := Tactics.keg(frame_actions) # W20-9: the Powder Keg's pin bursts as a Fuse Pin does
	if keg > 0:
		out["burst_spots"] = {keg: Tactics.KEG_BURST.duplicate()}
	if Tactics.braced(frame_actions, frame_reports.size() + 1): # W20-9: Hard Hat's roll
		out["braced"] = true
	var honey := RivalRules.honey(active_rules(), frame_leave.get("honey", {})) # W21-2: the pins honey holds this roll
	var up: Array = rack.standing.map(func(e): return int(e.position)) # E18-C50: kept honey stays listed after its pin falls
	var fallen := {}
	for report in frame_reports:
		for p in report.roll_result.fallen_positions: fallen[int(p)] = true
	var sticky: Array = honey.keys().filter(func(p): return p in up and not fallen.has(int(p)))
	if not sticky.is_empty():
		out["sticky"] = sticky
	var vines := Tactics.vines(frame_actions, frame_reports) # W21-2: the ties still holding
	if not vines.is_empty():
		out["vines"] = vines
	out.merge(ItemPhysics.charm_rules(working_charms().map(func(id): return run.item(String(id))), had.call("chain")))
	return out

## E18-C14: what the card brings to its own roll (ItemPhysics.roll_rules): a ball
## that holds its hook through oil, a modification's rebound or hook scale. Bumper
## Guard's rebound is once a frame, so a second roll after a rebound has none.
func card_rules(thrown: Dictionary = {}) -> Dictionary:
	if run == null: return {}
	var ball_id: String = String(thrown.get("ball_id", armed_ball_id()))
	var mod_id: String = String(thrown.get("mod", run.card_mod(armed_ball) if not armed_ball.is_empty() and equipment != null and equipment.MODEL == "deck" else ""))
	if not RivalRules.ball_allowed(active_rules(), ball_id):
		return {} # House Rules throws the House Ball in the card's place
	if not mod_id.is_empty() and not RivalRules.mod_plays(active_rules(), run.item(mod_id)):
		mod_id = "" # Rust: the modification does nothing in the roll either (unless it resists, E18-C22)
	var used: bool = frame_reports.any(func(r): return bool(r.knockdown_log.get("rebounded", false)))
	var tactic_id: String = String(thrown.get("tactical", _item_of(armed_tactical) if not armed_tactical.is_empty() else ""))
	# E18-C35: phasing can be a roll's own (Phase Coat on roll 2).
	return ItemPhysics.roll_rules(run.item(ball_id), run.item(mod_id) if not mod_id.is_empty() else {}, used, run.item(tactic_id) if not tactic_id.is_empty() else {}, int(thrown.get("roll_index", frame_reports.size() + 1)),
		run.card_strikes(String(thrown.get("card", armed_ball)))) # E18-C50: the Acorn Ball's weight

## Strobe's narrowed ring zones (1.0 otherwise), for the ring's colour.
func zone_scale() -> float:
	return float(lane_rules().get("zone_scale", 1.0))

## Oil Slick's halved hook (1.0 otherwise), for the aim guide's bend.
func hook_scale() -> float:
	return float(lane_rules().get("hook_scale", 1.0)) * float(card_rules().get("spin_scale", 1.0))

func _input(event: InputEvent) -> void:
	if input_paused: return
	if roll_details != null and roll_details.visible: return
	if inspector and inspector.visible: return
	if charm_view != null and charm_view.visible: return # UI-47: the next tap only closes it
	if pins_view != null and pins_view.visible: return # UI-53: the Pins view is over the lane
	if lane_view != null and lane_view.visible: return # UI-61: so is the Lane view
	if event is InputEventScreenTouch:
		if event.pressed and state == "aim" and _touch == -1 and _target_touch == -1 and not _over_ui(event.position):
			if _on_ball(event.position) and not settings.assist:
				_touch = event.index
				_hold_source = "mouse" if event.device == InputEvent.DEVICE_ID_EMULATION else "touch"
				_hold_start_x = start_x
				_ring_start_usec = _clock_usec
				# The pin: the ball's centre hangs within `pin_reach` (0.8) of its on-screen
				# radius from the touch point, so the finger stays inside the ball (E05-R4).
				_flick.tuning.orbit_cap = float(_flick.tuning.get("pin_reach", 0.8)) * _ball_screen_radius() / minf(size.x, size.y)
				_flick.begin(_normalized(event.position), _input_usec())
				_cues_fired = {}
				_spin_angle = 0.0
				_spin_turns = 0
				state = "holding"
				_update_status()
			elif _in_target_zone(event.position):
				_target_touch = event.index
				_set_target_from(event.position)
			else:
				return
		elif not event.pressed and state == "holding" and event.index == _touch:
			if event.canceled:
				_cancel("touch_canceled")
			else:
				_release(event.position)
		elif not event.pressed and event.index == _target_touch:
			_target_touch = -1
		else:
			return
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		if state == "holding" and event.index == _touch:
			_flick.move(_normalized(event.position), _input_usec())
		elif state == "aim" and event.index == _target_touch:
			_set_target_from(event.position)
		else:
			return
		get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout_resolution()
		_refresh_hand()
	if state == "holding" and what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		_cancel("interrupted")
	# Backgrounding or closing: save the current resting state (a committed throw,
	# resolved roll or scored frame is already saved, so those need nothing more).
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		var phase: String = {"aim": "aim", "frame_done": "frame_done", "shop": "shop", "intro": "intro", "division_over": "division_over"}.get(state, "")
		if not phase.is_empty():
			_checkpoint(phase)

func _release(position: Vector2) -> void:
	var origin := _flick.origin
	var frozen := Ring.radius(_clock_usec - _ring_start_usec, settings.reduced_motion)
	var flick := _flick.release(_normalized(position), _input_usec())
	if not flick.committed:
		_cancel(flick.reason)
		return
	var x := _placed_x(flick.placement, origin)
	var launch := RivalRules.constrain_launch(active_rules(), Mapper.to_launch(flick, x, "lab-%d" % (_launch_serial + 1), roll_index, target_x, frozen, armed_ball_id()))
	_last_input = {"source": _hold_source, "model": "held", "charge": flick.charge, "tuning": _flick.tuning.duplicate(),
		"speed": flick.speed, "screen_angle_deg": flick.angle_deg, "turn_deg": flick.turn_deg,
		"spin": flick.spin, "power": flick.power}
	_commit(launch, _hold_source)

func _assist_throw(controls: Dictionary) -> void:
	if state != "aim" or not settings.assist:
		return
	target_x = tour.get("locked_x",controls.target_x)
	var frozen := Ring.radius(_clock_usec - _ring_start_usec, settings.reduced_motion)
	var launch := RivalRules.constrain_launch(active_rules(), Mapper.from_controls(controls, "lab-%d" % (_launch_serial + 1), roll_index, target_x, frozen, armed_ball_id()))
	_last_input = {"source": "assist", "controls": controls.duplicate()}
	_commit(launch, "assist")

func _assist_preview(controls: Dictionary) -> void:
	if state != "aim":
		return
	start_x = controls.start_x
	if target_x != controls.target_x:
		target_x = tour.get("locked_x",controls.target_x)
		_compose_status(false)
	lane.place_ball(start_x)

func _commit(launch: Dictionary, source: String) -> void:
	var releasing := Time.get_ticks_usec()
	_commit_launch(launch, source)
	_span("release", releasing) # PERF-7: the release runs in input handling

func _commit_launch(launch: Dictionary, source: String) -> void:
	_arm_lane_rules()
	spirit_roll = "float" if floating() else ("ouija" if not is_zero_approx(ouija_spin()) else "")
	launch = spirit_launch(launch)
	if not tour.is_empty():
		var reach := Lane.max_start_x(lane.gutter_edge())
		launch.start_x = clampf(launch.start_x,-reach,reach)
		if "called_shot" in active_rules():
			tour.get_or_add("calls",{})[str(roll_index)] = called_pin()
		if "blind_rack" in active_rules():
			for pin in lane.pins.values(): pin.show()
	lane.wind = wind_now() # E18-C49: locked at the release
	var errors := lane.commit(launch)
	if not errors.is_empty():
		push_error("Rejected lab launch: " + str(errors))
		_cancel("rejected")
		return
	if "locked_line" in active_rules(): tour.locked_x = target_x
	_launch_serial += 1
	start_x = launch.start_x
	_play_armed()
	_touch = -1
	last_cancel = ""
	last_source = source
	state = "rolling"
	# Saved before the roll animates: the spent cards and this launch are one
	# transaction, and a restart re-simulates exactly this launch.
	pending_launch = {"launch": launch.duplicate(true), "input": _last_input.duplicate(true)}
	if lane.lane_condition == Lane.WIND:
		pending_launch["wind"] = lane.wind # E18-C49: beside the launch, so a resumed roll meets the same wind
	_checkpoint("committed")
	_update_status()

## Resume a committed launch after a restart: the same launch, in the same rack,
## with the cards already spent. There is no way to throw it again differently.
func _resume_commit(pending: Dictionary) -> void:
	# The same card physics as when it was thrown, from the saved input.
	var saved: Dictionary = pending.get("input", {}).get("equipment", {})
	_arm_lane_rules({"ball_id": String(pending.launch.get("ball_id", HOUSE)), "mod": String(saved.get("mod", "")) if saved.get("mod") != null else "",
		"tactical": String(saved.get("tactical", "")) if saved.get("tactical") != null else "", "card": String(saved.get("card", "")) if saved.get("card") != null else "",
		"roll_index": int(pending.launch.get("roll_index", frame_reports.size() + 1))})
	lane.wind = float(pending.get("wind", 0.0))
	var errors := lane.commit(pending.launch)
	if not errors.is_empty():
		push_error("Saved launch rejected on resume: " + str(errors))
		return
	pending_launch = pending
	_last_input = pending.input.duplicate(true)
	start_x = pending.launch.start_x
	last_source = String(pending.input.get("source", ""))
	state = "rolling"
	_update_status()

## Committed cards are spent exactly once; a cancelled or rejected throw spends none.
func _play_armed() -> void:
	_last_input.equipment = {"model": equipment.MODEL, "ball_id": armed_ball_id(), "card": armed_ball, "tactical": frame_tactics.get(roll_index, [null])[0],
		"hand": equipment.options().map(func(o): return o.item_id), "cycled": equipment.MODEL == "deck" and equipment.cycled,
		"kept": _kept_last_frame, "counts": equipment.counts()}
	if not armed_ball.is_empty():
		var errors: Array[String] = equipment.play(armed_ball, roll_index)
		if not errors.is_empty():
			push_error("Ball card not played: " + str(errors))
		elif equipment.MODEL == "deck" and not run.card_mod(armed_ball).is_empty():
			frame_mods[roll_index] = run.card_mod(armed_ball)
			_last_input.equipment.mod = frame_mods[roll_index]
		if errors.is_empty() and equipment.MODEL == "deck":
			frame_cards[roll_index] = armed_ball # E18-C50
		# E18-C22: the card's growth (modifications carried) goes with the roll.
		if equipment.MODEL == "deck" and run.cards.has(armed_ball) and int(run.cards[armed_ball].get("growth", 0)) > 0:
			frame_growth[roll_index] = int(run.cards[armed_ball].growth)
	if not armed_tactical.is_empty():
		var tactical_id := _item_of(armed_tactical)
		var errors: Array[String] = equipment.play(armed_tactical, roll_index)
		if errors.is_empty():
			frame_tactics[roll_index] = [tactical_id]
			_last_input.equipment.tactical = tactical_id
		else:
			push_error("Tactical card not played: " + str(errors))
	armed_ball = ""
	armed_tactical = ""
	cycling = false

## Cancelling restores the pre-gesture ball and consumes no roll or launch.
func _cancel(reason: String) -> void:
	_flick.cancel()
	_touch = -1
	start_x = _hold_start_x
	lane.place_ball(start_x)
	lane.aim_ball.rotation = Vector3.ZERO
	_spin_angle = 0.0
	cancels += 1
	last_cancel = reason
	_cancel_serial += 1
	state = "aim"
	_update_status()

func _on_roll_finished(report: Dictionary) -> void:
	frame_reports.append(report)
	if world != null:
		var before := world.target
		world.settle(report.rack_after)
		world_hit = before if world.target > before else 0 # ASTRA-WORLD-3: the dart flies on the next aim
	if report.has("ghost_path"): # E18-C34: the next roll's Ghost Line
		ghost_path = report.ghost_path.duplicate()
	if run != null: # E18-C50: the Clover Pins it felled are lucky or not from now on; saved below
		frame_luck = run.draw_luck(report.roll_result.fallen_positions, frame_luck)
	if Array(report.get("moss_path", [])).size() > 1: # E18-C49: moss grows on this roll's line
		moss.append(report.moss_path.duplicate())
	history.append(report)
	if world != null and history.size() > 32: history.pop_front()
	pending_launch = {}
	_checkpoint("roll_resolved")
	_log_trial(report)
	if report.knockdown_log.gutter:
		_react("gutter")
	elif report.roll_result.roll_index == 1 and report.roll_result.fallen_positions.size() == 10:
		_react("strike")
	# UI-20: a strike or a spare celebrates on the alley screen (when the League has art).
	if world == null and report.knockdown_log.standing.is_empty():
		celebrate("strike" if report.roll_result.roll_index == 1 else "spare")
	state = "result"
	_result_timer = 0.0
	_update_status()
	roll_reported.emit(report)

## One JSON line per committed roll: what the player did and what happened. Device
## trials (docs/playtests) read this file; nothing here affects play.
func _log_trial(report: Dictionary) -> void:
	var hook := Lane.hook_at_target(report.launch, report.knockdown_log)
	var entry := {"schema_version": 1, "clock_usec": _clock_usec, "frame": frame_number, "roll": roll_index, "input": _last_input,
		"launch": report.launch, "curved": Lane.is_curved(report.launch.spin), "hook_m": null if is_nan(hook) else hook,
		"fallen": report.roll_result.fallen_positions, "standing": report.knockdown_log.standing, "gutter": report.knockdown_log.gutter,
		"accuracy": report.roll_result.accuracy, "settings": settings.duplicate(), "viewport": [size.x, size.y]}
	trials.append(entry)
	if world != null and trials.size() > 32: trials.pop_front()
	if trial_log_path.is_empty():
		return
	var file := FileAccess.open(trial_log_path, FileAccess.READ_WRITE)
	if file == null:
		file = FileAccess.open(trial_log_path, FileAccess.WRITE)
	if file == null:
		push_warning("Trial log unavailable: " + trial_log_path)
		return
	file.seek_end()
	file.store_line(JSON.stringify(entry, "", true, true))

func _advance() -> void:
	if world != null:
		_show_banner()
		if world.finished():
			_world_result()
			return
		if world.pending_pins:
			roll_index = 2
			rack = world.rack.duplicate(true)
		else:
			_advance_frame()
			equipment.start_frame()
		_new_roll()
		if world_hit: _world_dart(world_board)
		return
	var report: Dictionary = frame_reports[-1]
	# W20-23: Pattern Recognition judges every roll. A pattern pin down breaks the try,
	# exactly the pattern standing solves it; either way the frame banks and it ends.
	if puzzle != null and puzzle.is_pattern():
		pattern_end = Puzzles.verdict(puzzle.puzzle, report.knockdown_log.standing)
		if not pattern_end.is_empty():
			_score_frame()
			if not division.match_over(): division.end_match()
			return
	# One and Done (E18-C29): the frame ends after its first roll, whatever it left.
	if roll_index == 1 and not report.knockdown_log.standing.is_empty() and not RivalRules.single_roll(active_rules()):
		roll_index = 2
		rack = report.rack_after
		_between_rolls(report)
		_new_roll()
	else:
		_score_frame()

## W21-2 (E18-C48): what grows back and what turns sticky before roll 2 (Regrowth), kept
## with the frame and saved with the checkpoint the new roll writes.
func _between_rolls(report: Dictionary) -> void:
	if run == null:
		frame_leave = {}
		return
	var more := RivalRules.between_rolls(active_rules()) # E18-C49: Overgrowth and Honeytrap
	more["charm_regrow"] = _nature_charms().regrow # E18-C50: Wildwood, and what Queen Bee kept
	more["kept"] = frame_leave.get("kept", {})
	frame_leave = Regrowth.between(RivalRules.frame_loadout(active_rules(), run.loadout(), run.item), run.item, report, more, run._draw_effect)
	if frame_leave.has("regrown"):
		rack = LaneWorld.regrow(rack, frame_leave.regrown)

## E18-C50: what the working Charms do between the rolls and to honey (Regrowth.charms).
func _nature_charms() -> Dictionary:
	return Regrowth.charms(working_charms().map(func(id): return run.item(String(id))))

## E18-C50: the season of the frame being played (in the shop, of the next match's first).
func season() -> String:
	return run.season(match_frame if state != "shop" else 1)

## The player is shown it in the Nature League, and in any while an owned item reads it or
## a followed goal counts it (W21-13).
func season_shown() -> bool:
	return run != null and world == null and puzzle == null and not practice_lane() and (String(content.get("id", "")).begins_with("nature") or run.reads_season()
		or (not _uncounted() and CareerProfile.follows(career, career_graph.get("objectives", []), "season_strikes")))

## The frame's rule context before it banks: its place in the match, the strike streak
## and the match score against its target (0 in Practice, which has none).
func frame_context() -> Dictionary:
	return {"match_frame": match_frame, "strike_streak": run.strike_streak, "match_score": division.match_score,
		"match_target": 0 if division.practice else division.target(), "lane_condition": lane.lane_condition if lane != null else "lane.house",
		"rival_rules": active_rules().map(func(r): return r if r.begins_with("boss_rule.") else "boss_rule."+r), # E18-C22: for conditions on the rules in force
		"sold_count": int(tour.get("old_sales",0))+run.ledger.filter(func(row): return row.kind == "sale").size(), # E18-C28: items sold or replaced this run
		"money": run.money, # E18-C31: money held before this frame (the Coffer Pin)
		"decree": Tactics.decree(frame_actions), # E18-C32: Royal Decree's spot this frame (0: none)
		"keg": Tactics.keg(frame_actions), # W20-9: the Powder Keg's spot this frame (0: none)
		"honey": RivalRules.honey(active_rules(), frame_leave.get("honey", {})), "regrown": frame_leave.get("regrown", []), # W21-2: before roll 2
		"season": season(), "harvest": run.harvest, "luck": frame_luck, # E18-C50
		"match_banks": division.match_points.duplicate(), "match_kind": String(division.current().get("kind", "")), # E18-C42: the previous frames' banks; the kind of match
		"floor_used": run.floor_used} # E18-C42: a bank floor already used this match

## Use the same modifiers, tactics and rival rules for estimates and the actual bank.
## While aiming, roll two's cards are selected but have not been spent yet.
func _frame_inputs(preview: bool = false) -> Dictionary:
	var pending: bool = preview and not armed_ball.is_empty() and equipment.MODEL == "deck"
	var extras := {}
	for roll in [1, 2]:
		# Rust switches the ball modification off (RivalRules.mods_off); the card still plays.
		var mod_id: String = String(frame_mods.get(roll, frame_mods.get(str(roll), "")))
		if pending and roll == 2:
			mod_id = run.card_mod(armed_ball)
		var played: Array = ([mod_id] if not mod_id.is_empty() and RivalRules.mod_plays(active_rules(), run.item(mod_id)) else []) + frame_tactics.get(roll, [])
		if preview and roll == 2 and not armed_tactical.is_empty():
			played.append(_item_of(armed_tactical))
		if not played.is_empty():
			extras[roll] = played
	# House Pins scores every racked pin as plain Wood and Rust drops the pin
	# modifications (RivalRules.frame_loadout); Dull Pins cuts pin Value by a quarter
	# (frame_context); a Rule Waiver suspends the rival's rules for the frame (active_rules).
	var loadout := frame_loadout()
	if not frame_growth.is_empty():
		loadout["roll_growth"] = frame_growth.duplicate()
	if pending and run.cards.has(armed_ball) and int(run.cards[armed_ball].get("growth", 0)) > 0:
		loadout.get_or_add("roll_growth", {})[2] = int(run.cards[armed_ball].growth)
	var years := {} # E18-C50: the thrown cards' years in the deck (the armed card's, as above)
	for roll in frame_cards:
		years[int(roll)] = run.card_years(String(frame_cards[roll]))
	if pending:
		years[2] = run.card_years(armed_ball)
	if years.values().any(func(n): return n > 0):
		loadout["roll_years"] = years
	var context: Dictionary = RivalRules.frame_context(active_rules(), frame_context())
	if not tour.is_empty():
		Tour.regrade(context,tour)
		if "reverse_order" in active_rules():
			loadout.charms.reverse()
			if loadout.has("charm_growth"): loadout.charm_growth.reverse()
			if loadout.has("charm_asleep"): loadout.charm_asleep.reverse()
	# W20-23: a Pattern Recognition try that ends on roll 1 (solved or broken) banks that
	# roll alone, as One and Done's frames do.
	if not pattern_end.is_empty() and frame_reports.size() == 1:
		context["single_roll"] = true
	return {"loadout": loadout, "extras": extras, "context": context}

## The run's loadout as this frame plays it: the rules in force, the Charm Hibernation has
## asleep (E18-C49) and a Changeling's swap (E18-C38).
func frame_loadout() -> Dictionary:
	var out: Dictionary = RivalRules.frame_loadout(active_rules(), run.loadout(), run.item)
	if match_asleep > 0 and RivalRules.sleeps(active_rules()):
		out["charm_asleep"] = range(out.charms.size()).map(func(i): return i == match_asleep - 1)
	return Tactics.swap_charms(out, frame_actions)

## Scores the completed frame from its roll reports and plays the explanation.
func _score_frame() -> void:
	var inputs := _frame_inputs()
	var built := FrameBuilder.build(inputs.loadout, _catalogue, frame_reports, inputs.extras, inputs.context)
	var result := Rules.resolve(built.frame) if built.ok else {"ok": false, "errors": built.errors}
	if not result.ok:
		push_error("Frame could not be scored: " + str(result.errors))
		_frame_done()
		return
	var steps := ScoreLog.steps(result, built.frame, _names, built.owners)
	# A rival's rule decides what the match banks; the calculation above stays as resolved.
	for action in frame_actions: # E18-C06: each tactic played this frame, before the rule lines
		steps.append({"phase": "rule", "symbol": "◆", "pin": 0, "text": Tactics.text(action, _names), "pin_value": steps[-1].pin_value, "mult": steps[-1].mult, "score": int(result.score)})
	if match_mended and not frame_actions.any(func(a): return a.kind == "mend_match") and RivalRules.mods_off(division.rules()):
		steps.append({"phase": "rule", "symbol": "◆", "pin": 0, "text": "Quick Fix: Rust is lifted for this match.", "pin_value": steps[-1].pin_value, "mult": steps[-1].mult, "score": int(result.score)})
	if match_quenched and not frame_actions.any(func(a): return a.kind == "quench"): # W20-9
		steps.append({"phase": "rule", "symbol": "◆", "pin": 0, "text": "Quench: No pin cracks for the rest of this match.", "pin_value": steps[-1].pin_value, "mult": steps[-1].mult, "score": int(result.score)})
	var banked: Dictionary = RivalRules.bank(active_rules(), result)
	if not tour.is_empty():
		Tour.judge(tour,active_rules(),frame_reports,_handedness,banked,result)
	if "courtesy_pin" in active_rules() and Rules.standing_after(built.frame.rolls).size() != 1:
		banked.score = 0
		banked.notes.append("Courtesy Pin · Leave one pin standing")
	if "toll_lane" in active_rules(): tour.toll = int(tour.get("toll",0))+frame_reports.size()
	for note in RivalRules.leave_notes(active_rules(), frame_leave) + banked.notes:
		steps.append({"phase": "rule", "symbol": "✕", "pin": 0, "text": note, "pin_value": steps[-1].pin_value, "mult": steps[-1].mult, "score": banked.score})
	# Frugal House: the payouts stay in the explanation, marked as kept by the house.
	var paid: Dictionary = RivalRules.paid(active_rules(), result)
	if int(paid.kept) > 0:
		for step in steps:
			if step.phase == "after_bank" and String(step.text).contains("+$"):
				step.text += " · Kept by the house (Frugal House)"
				step["struck"] = true
	if not tour.is_empty(): # TOUR-SCALE: against the build that bowled it
		Tour.bowled(tour,int(banked.score),Tour.worth(run,_catalogue,active_rules(),tour))
	var income := run.credit_frame(paid.result, built.frame)
	var actions := frame_actions
	if "reverse_order" in active_rules():
		actions = frame_actions.duplicate()
		for i in floori(run.charms.size()/2.0):
			actions.append({"kind":"swap_charms","slots":[i+1,run.charms.size()-i]})
	# Growth and the strike streak, banked with the frame (E18-C38: to the run's own Charm slots); E18-C41: Brittle Rack's cracks.
	var grown: Array = run.apply_frame(Tactics.run_slots(result, actions), built.frame, RivalRules.crack_chance(active_rules()), match_quenched)
	for change in run.transformed: # rolled once on the effects stream; saved with the frame below
		var cracked := "%s at %d cracked: Now a %s." % [_names.get(change.from, change.from), int(change.position), _names.get(change.into, change.into)]
		if change.get("crack", false) and not String(change.get("lost", "")).is_empty(): # E18-C42: a crack loses the modification
			cracked = cracked.trim_suffix(".") + ", and %s is lost." % _names.get(change.lost, change.lost)
			if change.from == change.into: # E18-C45: a Wood Pin stays Wood; only its modification goes
				cracked = "%s at %d cracked: %s is lost." % [_names.get(change.from, change.from), int(change.position), _names.get(change.lost, change.lost)]
		steps.append({"phase": "rule", "symbol": "✕", "pin": int(change.position), "pin_value": steps[-1].pin_value, "mult": steps[-1].mult, "score": banked.score,
			"text": ("%s: %s" % [_names.get(change.rule, "Brittle Rack"), cracked]) if change.has("rule") else cracked})
		if change.has("rule") or change.get("crack", false):
			steps[-1]["cracked"] = true # E18-C41: GlassPresentation dresses it as Wood too (E18-C42: a crack effect's too)
		if change.get("crack", false): # W20-16: the modification that cracked it, for its own cue
			steps[-1]["lost"] = String(change.get("lost", ""))
	# E18-C50: what the frame leaves on the run for Nature's items: the pins that stayed put and
	# the honey still on them, the Autumn frame's store, and the card that threw a strike.
	run.settle_pins(built.frame.rolls, inputs.context.get("honey", {}), _nature_charms().keeps)
	run.store_harvest(season(), int(banked.score))
	if String(result.category) == "strike" and frame_cards.has(1):
		run.card_struck(frame_cards[1])
		if equipment.MODEL == "deck" and bool(run.item(_item_of(frame_cards[1])).get("returns", false)):
			equipment.recall(frame_cards[1])
	Tactics.restore_swaps(run, frame_actions) # a Reserve Call lasts one frame; saved with the frame below
	# UI-64: the frame's mark (X, / or the pins down) for League's End
	var outcome: Dictionary = division.record_frame(banked.score, Division.frame_mark(String(result.category), 10 - Rules.standing_after(built.frame.rolls).size()))
	total_score += int(banked.score)
	if not outcome.over: # E18-C49: what Nature's rules do to the match's next frame
		if match_frame == 1 and RivalRules.sleeps(active_rules()):
			var best := RivalRules.top_charm(built.frame, int(result.score))
			if not best.is_empty():
				match_asleep = Tactics.run_slot(int(best.slot), actions)
				var sleeper := String(run.charms[match_asleep - 1].item_id)
				steps.append({"phase": "rule", "symbol": "◆", "pin": 0, "pin_value": steps[-1].pin_value, "mult": steps[-1].mult, "score": banked.score,
					"text": "Hibernation: %s was worth the most, %d of the points, and falls asleep until the match ends" % [_names.get(sleeper, sleeper), int(best.points)]})
		if RivalRules.shifts(active_rules()):
			steps.append({"phase": "rule", "symbol": "◆", "pin": 0, "text": "Migration: Every pin moves one spot along for the next frame", "pin_value": steps[-1].pin_value, "mult": steps[-1].mult, "score": banked.score})
	if not division.practice:
		RunHighlights.record(_run_highlights, frame_number, built, result, int(banked.score))
	# E15: the frame counts toward Career records and mastery once, saved before the
	# attempt's frame_done checkpoint (a crash between them cannot count it twice).
	var stats := CareerProfile.frame_stats(result.category, frame_reports, run.loadout().pins, func(spin): return Lane.is_curved(spin), lane.lane_condition,
		{"modified": run.loadout().pin_mods.size(), "rust": RivalRules.mods_off(active_rules()), # E18-C28
		"first_fallen": int(result.get("facts", {}).get("first_fallen", 0)), "single_roll": RivalRules.single_roll(active_rules()), # E18-C33
		"retriggers": int(result.get("retriggers", 0)), "silence": active_rules().any(func(r): return RivalRules.kind(r) == "silence"), # E18-C39
		"fading": active_rules().any(func(r): return RivalRules.kind(r) == "fading"),
		"pressure": active_rules().any(func(r): return RivalRules.kind(r) == "min_bank"), "banked": int(banked.score), "target": 0 if division.practice else division.target(), # W20-10
		"honeyed": int(result.get("facts", {}).get("honeyed", 0)), "regrown": int(result.get("facts", {}).get("regrown", 0)), "season": season()}) # W21-13
	var counted: Dictionary = _tour_frame(stats,banked.score) if not tour.is_empty() else CareerProfile.bank_frame(career, career_attempt, frame_number, stats, {"league": _league_key(),
		"practice": _uncounted(), "division": division.division_number(), "total": total_score, "frame_score": int(banked.score)},
		career_graph.get("objectives", []))
	if counted.counted:
		_save_career()
	var title := "Frame %d — %s" % [(match_frame if puzzle.is_pattern() else 1) if puzzle != null else frame_number, String(result.category).capitalize()]
	scored_frames.append({"frame_number": frame_number, "match_number": match_number, "frame": built.frame, "result": result, "steps": steps,
		"income": income, "grown": grown, "money": run.money, "banked": banked.score, "match_score": division.match_score, "match_over": outcome.over, "match_won": outcome.won,
		"title": title})
	# The frame is banked (score, income, match result) before its explanation plays.
	_checkpoint("frame_done")
	money_changed.emit(run.money)
	state = "scoring"
	_update_status()
	score_panel.reduced_motion = settings.reduced_motion or settings.reduced_flash
	score_panel.play(steps, frame_reports, title)

func _on_scored() -> void:
	var scored: Dictionary = scored_frames[-1]
	if _replay_only: # a restored frame: already banked, so only show it
		_replay_only = false
		_frame_done()
		return
	var boss_win: bool = scored.match_over and scored.match_won and not division.practice and division.is_boss()
	if scored.match_over:
		_react("victory" if scored.match_won else "defeat")
	elif not division.practice and division.match_score >= NEAR_VICTORY * division.target():
		_react("near_victory")
	elif scored.result.category == "open":
		_react("open")
	_frame_done()
	if boss_win and _celebrate_boss():
		next_rack.hide() # Division Result waits for the celebration, or a tap on it
	frame_scored.emit(scored.duplicate(true))

## UI-20: queues a celebration on the alley screen; false when none plays (the
## League has no art for it yet, or this is the tutorial).
func celebrate(event: String, context: Dictionary = {}) -> bool:
	if alley_screen == null or content.get("id", "") == "tutorial":
		return false
	var at := Time.get_ticks_usec()
	var played: bool = alley_screen.celebrate(event, context)
	_span("celebration", at)
	return played

func _celebrate_boss() -> bool:
	var rival: Dictionary = division.rival_for(division.boss())
	return celebrate("boss_defeated", {"rival_id": String(rival.get("id", "")), "rival_name": String(rival.get("name", "")),
		"rival_color": String(rival.get("color", "")), "championship": division.division_number() == division.division_count()})

func _on_alley_finished(event: String) -> void:
	if event == "boss_defeated" and state == "frame_done" and not next_rack.visible:
		next_rack.show()
		next_rack.grab_focus()

func _frame_done() -> void:
	state = "frame_done"
	next_rack.text = "Next Rack"
	if division.match_over() and practice_lane():
		if puzzle != null:
			puzzle.finish(int(division.match_score), frame_reports[-1].knockdown_log.standing if not frame_reports.is_empty() else [], match_frame)
			next_rack.text = "Retry"
			next_puzzle.show()
		else:
			_practice_games.append(int(division.match_score))
			next_rack.text = "Next Game"
	elif division.match_over():
		if division.outcome == "lost":
			next_rack.text = "See Result"
		elif not tour.is_empty():
			pit_stop.visible = division.match_index < 2
			next_rack.text = "Continue" if pit_stop.visible else "Choose Route"
		elif division.outcome == "won":
			next_rack.text = "Division Result"
		elif division.division_cleared():
			next_rack.text = "Division Cleared · Shop"
		else:
			next_rack.text = "Collect & Shop"
	next_rack.show()
	next_rack.grab_focus()
	_update_status()

func _next_rack(visit_pit := false) -> void:
	if state != "frame_done":
		return
	if division.match_over() and practice_lane():
		_next_practice_game()
		return
	if division.match_over():
		run.restore_rack() # E18-C49: Migration's moves end with the match
		run.wander() # E18-C50: a Goose Pin's do not
		if not tour.is_empty():
			if division.outcome=="lost": _tour_result()
			else: _tour_clear(visit_pit)
		elif division.is_finished():
			_show_result()
		else:
			_open_shop()
		return
	_kept_last_frame = _item_of(keep_card) if not keep_card.is_empty() else ""
	# W20-23: Pattern Recognition's rack is never reset: the next frame starts on the
	# rack the last roll left, as the solver's lines do (tools/puzzle_solver.gd).
	var carried: Dictionary = frame_reports[-1].rack_after if puzzle != null and puzzle.is_pattern() and not frame_reports.is_empty() else {}
	if RivalRules.shifts(active_rules()): # E18-C49: Migration (a Rule Waiver this frame stops it)
		run.shift_rack()
	run.wander() # E18-C50
	_advance_frame()
	if not carried.is_empty(): rack = carried
	match_frame += 1
	var errors: Array[String] = equipment.start_frame(keep_card)
	if not errors.is_empty():
		push_error("Frame start: " + str(errors))
	_clear_choices()
	_new_roll()

## UI-39 (owner, 2026-11-21): How to Play's practice lane. The House Ball only, ten
## Wood pins, no Charms, cards, shop or rival rules; games of ten frames, scored as
## normal, one after another for as long as the player likes.
const SHARED_NOTE := "This run is a shared seed: Your Career is unchanged."

func practice_lane() -> bool:
	return content.get("id", "") == "practice"

## The practice lane's games so far (each game's score), and its best.
var _practice_games: Array = []
func practice_best() -> int:
	return _practice_games.max() if not _practice_games.is_empty() else 0

## A new game straight after the last: no shop, no payout.
func _next_practice_game() -> void:
	pattern_end = ""
	_kept_last_frame = ""
	_advance_frame()
	match_number += 1
	match_mended = false
	match_quenched = false
	ghost_path = []
	moss = []
	match_asleep = 0
	match_frame = 1
	division.next_match()
	equipment.start_match()
	equipment.start_frame()
	_clear_choices()
	_new_roll()

func _advance_frame() -> void:
	frame_number += 1
	roll_index = 1
	# UI-52 (owner, 2026-11-25: "Reset the circular reticle to center at the beginning of
	# every frame"): each frame's first ball aims from the start position again; a spare
	# ball keeps the aim of the frame's first.
	_set_target(Ring.default_target(_handedness))
	frame_reports = []
	frame_tactics = {}
	frame_actions = []
	frame_leave = {}
	frame_mods = {}
	frame_cards = {}
	frame_luck = {}
	frame_growth = {}
	rack = Lane.fresh_rack()
	next_rack.hide()
	score_panel.hide()

## A won match: used tactical cards leave the run, interest and the payout (with
## its unused-frame bonus) are paid, and the Pro Shop opens with the next match,
## and the rival's rule, on show before anything is bought.
func _open_shop() -> void:
	shop_message = ""
	if division.division_cleared():
		# A boss beaten mid-League: its first-clear reward is banked now (Career
		# first, so a crash can neither repeat nor lose it), then the shop opens.
		var rival: Dictionary = division.rival()
		shop_message = "%s defeated — Division %d cleared!" % [rival.name, division.division_number()]
		if CareerProfile.record_first_clear(career, rival, attempt, career_attempt, _uncounted()):
			_save_career()
			shop_message += " First clear: " + rival.first_clear.text
	run.drop_consumed(equipment.exhausted.duplicate())
	settlement = run.settle_match(int(division.results[-1].frames), RivalRules.frozen(division.rules()), division.active.route_bonus()) # E18-C34: Charm Freeze; W20-13: High Stakes
	division.active.offer_feature_route() # W20-13: before a feature with High Stakes
	shop.open_visit(run, division.division_number() + (1 if division.division_cleared() else 0))
	if shop.visit == 1 and content.has("tutorial_offers"):
		_fix_offers(content.tutorial_offers)
	state = "shop"
	_checkpoint("shop")
	next_rack.hide()
	score_panel.hide()
	_enter_shop()
	_update_status()
	money_changed.emit(run.money)
	if division.active.feature_route != "pending": _shop_asks()

## The shop's cards, or first the lane while the next match has two (W20-13; owner,
## 2026-12-22: picked before the shop opens, as the Tour's routes are).
func _enter_shop() -> void:
	var picking: bool = division.active.route_preview().get("choice", "") == "pending"
	shop_panel.show()
	shop_panel.veil(picking)
	_refresh_shop()
	if picking:
		var board = Board.show_on(self, "Division %d Feature" % division.division_number(), "Pick a lane before shopping.", Board.TARGET)
		board.color.a = 0.4 # the blurred shop shows behind the pane
		board.lanes(division.active.route_preview(), String(_next_match_parts().lane), _on_route)
		return
	shop_panel.continue_button.grab_focus()

## What a rack item still needs once the shop opens.
func _shop_asks() -> void:
	# PROX-1: a Spread on the rack with no neighbour yet (moved, or its pick cancelled)
	# asks again when the shop opens.
	var unlinked := _unlinked_spread()
	if unlinked > 0:
		_ask_link(unlinked)
	_ask_mend() # E18-C27: a Repair Bench whose spot was not picked yet

## UI-13: the tutorial's first shop sells fixed items, one per ordinary slot, so
## its steps can always point at the same offers. Prices follow the shop's rules.
func _fix_offers(item_ids: Array) -> void:
	for i in mini(item_ids.size(), shop.offers.size()):
		var item: Dictionary = run.item(String(item_ids[i]))
		if item.is_empty() or int(shop.offers[i].slot) >= Shop.EXTRA: continue
		shop.offers[i].item_id = item.id
		shop.offers[i].sold = false
	shop.reprice(run)

func _start_next_match() -> void:
	if state != "shop" or not _choice.is_empty():
		return
	shop_panel.hide()
	if CareerProfile.record_items(career, _owned_ids(), career_attempt): # purchases are discoveries
		_save_career()
	if not destination.is_empty():
		state = "travel"
		# Keep sale counts for Scrap Pile and one row per item for Risen.
		var sold := {}
		var count := 0
		for row in run.ledger:
			if row.kind=="sale":
				sold[row.item_id] = row
				count += 1
		destination.old_sales = int(tour.get("old_sales",0))+count-sold.size()
		run.ledger = sold.values()
		shop.selection_log.clear()
		tour_next.emit(destination,{"run":run.to_dict(),"shop":shop.to_dict()})
		return
	_kept_last_frame = ""
	_advance_frame()
	match_number += 1
	match_mended = false
	match_quenched = false
	ghost_path = []
	moss = []
	match_asleep = 0
	match_frame = 1
	division.next_match()
	if settings.equipment != _equipment_model or _equipment_model == "direct":
		_build_equipment()
	else:
		equipment.sync(run.deck_cards())
		equipment.start_match()
		equipment.start_frame()
	_clear_choices()
	_new_roll()
	if not tour.is_empty() and division.match_index==2:
		_tour_intro()
	elif division.is_boss():
		_show_intro()

## The rival's entrance before the boss match: skippable, shorter once seen.
## UI-73 (owner, 2026-12-04: 'What does "First clear: Already cleared" mean?'): the
## reward for beating a rival the first time. Once the Career has it, the line says so.
func _first_clear_line(rival: Dictionary) -> String:
	if not shared.is_empty(): return "A shared seed: No reward to earn."
	if career.first_clears.has(rival.id):
		return "Reward already earned in an earlier run."
	return "First clear: " + String(rival.first_clear.text)

func _show_intro() -> void:
	var rival: Dictionary = division.rival()
	var seen: bool = career.intros_seen.has(rival.id)
	career.intros_seen[rival.id] = true
	_save_career()
	state = "intro"
	_checkpoint("intro")
	var lane_name := ""
	if lane != null and lane.lane_condition.begins_with("lane_condition.") and lane.lane_condition != "lane_condition.house_oil":
		lane_name = _lane_text(lane.lane_condition)
	var kicker := "Championship" if String(division.current().get("name", "")) == "Championship" else "Boss match"
	if division.division_count() > 1:
		kicker += " · Division %d of %d" % [division.division_number(), division.division_count()]
	hud.show_intro(rival, division.target(), RivalRules.summaries(_rival_rules(rival)), _first_clear_line(rival), seen,
		{"rules": _rival_rules(rival), "frames": division.frames_per_match(), "lane": lane_name, "kicker": kicker})
	_update_status()

func _on_intro_done() -> void:
	if state != "intro":
		return
	state = "aim"
	_ring_start_usec = _clock_usec
	_react("entrance")
	_update_status()

## Rival reactions during the boss match only; they never pause or block input.
func _react(event: String) -> void:
	if division == null or not division.is_boss():
		return
	var key: String = reactions.react(event, _clock_usec)
	if not key.is_empty():
		hud.show_reaction(division.rival(), key)

## Attempt over: the boss defeated (first clear banks its Career reward at once) or
## a target missed (the unmet score and the active rule are shown).
func _show_result() -> void:
	state = "division_over"
	next_rack.hide()
	score_panel.hide()
	var last: Dictionary = division.results[-1]
	var lines: Array = []
	if content.id == "campaign": lines.append("Campaign seed %d · Provisional targets" % equipment_seed)
	for r in division.results:
		var where := "D%d " % int(r.division) if division.division_count() > 1 else ""
		lines.append("%s%s: %d / %d %s" % [where, String(r.kind).capitalize(), r.score, r.target, "✓" if r.won else "✗"])
	var title: String
	if division.outcome == "won":
		var rival: Dictionary = division.rival()
		title = "%s defeated — %s cleared!" % [rival.name, "Division" if division.division_count() == 1 else content.get("name", "League")]
		# The Career is saved before the attempt records its result, so a crash
		# between the two can neither repeat an award nor lose it.
		CareerProfile.record_items(career, _owned_ids(), career_attempt)
		if CareerProfile.record_first_clear(career, rival, attempt, career_attempt, _uncounted()):
			lines.append("First clear: " + rival.first_clear.text)
		elif shared.is_empty():
			lines.append("Already cleared before. No new reward.")
		if not league_entry.is_empty():
			var title_won: Dictionary = CareerProfile.record_championship(career, league_entry, career_attempt, _owned_ids(), _uncounted())
			var wins := int(career.championships.get(league_entry.id, {}).get("wins", 0))
			if title_won.first:
				lines.append("Champion: First %s title. %s" % [league_entry.name, league_entry.championship.text])
			elif wins > 1:
				lines.append("Champion again: %d %s titles (a record, not a repeat unlock)." % [wins, league_entry.name])
		_save_career()
	else:
		title = "Run over — %s lost" % String(last.kind).capitalize()
		lines.append("Scored %d of the %d target." % [last.score, last.target])
		# UI-40 (owner, 2026-11-23): no "Rule in force" on League's End.
		if not career.first_clears.is_empty():
			lines.append("Career progress kept: %d rival(s) cleared." % career.first_clears.size())
		if CareerProfile.record_items(career, _owned_ids(), career_attempt):
			_save_career()
	var career_lines := _career_lines() if shared.is_empty() else []
	if not shared.is_empty(): lines.append(SHARED_NOTE)
	lines.append_array(career_lines)
	lines.append("Run %d · Total %d · $%d left" % [attempt, total_score, run.money])
	_result_view = {"title": title, "body": "\n".join(lines), "won": division.outcome == "won", "sections": _result_sections(lines, career_lines, last)}
	_checkpoint("division_over")
	hud.show_result(title, _result_view.body, _result_view.won, _retry_label(), _result_view.sections)
	hud.endless_button.visible = _can_endless()
	_queue_awards()
	_update_status()
	attempt_finished.emit(division.outcome)

## A run that leaves the Career as it was: practice, or a shared seed (W20-17).
func _uncounted() -> bool:
	return division.practice or not shared.is_empty()

## UI-22: when the run earned a trophy or moved a goal, the award ceremony presents
## it (never in the tutorial, or for a restored result). UI-25 (owner, 2026-11-19):
## it follows the result sheet ("League's End"), playing when the player leaves it.
func _queue_awards() -> void:
	_pending_awards = {}
	if award_ceremony == null or content.get("id", "") == "tutorial" or not shared.is_empty():
		return
	var awards: Dictionary = RunAwards.for_run(career, career_graph, career_attempt)
	# UI-40 (owner, 2026-11-23): what the run kept (first clears, titles, unlocks)
	# moves from the result sheet to the award page.
	awards["kept"] = _kept_awards()
	if RunAwards.is_empty(awards):
		return
	var league_name := String(content.get("name", "League"))
	_pending_awards = {"awards": awards, "context": {"league_id": String(content.get("league_id", "")), "run": attempt,
		"title": "Run %d · %s · %s" % [attempt, league_name, "Champion" if division.outcome == "won" else "Run Complete"]}}
	# UI-29 (owner, 2026-11-19): the award screen always ends in the Clubhouse, so a
	# run with awards waiting offers one way on: Continue (to the awards, then the
	# fade, then the Clubhouse). New Run and Retry start from the Clubhouse instead.
	hud.retry_button.hide()
	hud.menu_button.text = "Continue"
	hud.menu_button.grab_focus()

## The run's awards are waiting for the player to leave the result sheet.
func awards_pending() -> bool:
	return not _pending_awards.is_empty()

## CASE-INSTALL: the run waiting for its awards won the Clubhouse's trophy case.
func trophy_case_pending() -> bool:
	return _pending_awards.get("awards", {}).get("trophies", []).any(func(t): return t.id == "deco.trophy_case")

## UI-25: plays the waiting ceremony over the result sheet and returns when its
## Continue is pressed; it stays on screen, with its music, for what follows.
func present_pending_awards() -> void:
	if _pending_awards.is_empty(): return
	var pending := _pending_awards
	_pending_awards = {}
	award_ceremony.present(pending.awards, pending.context, true)
	await award_ceremony.finished

## The result sheet's New Run (or Retry): the ceremony first, when there is one.
func _leave_for_new_run() -> void:
	if award_ceremony != null and award_ceremony.visible: return
	if awards_pending(): # UI-29: awards lead to the Clubhouse, never into a run
		menu_requested.emit()
		return
	retry_requested.emit()

## UI-8: the result sheet's sections (DivisionHud._build_sections), from the same
## facts as its full text: the outcome in one line, the attempt's numbers, every
## match, what was won or kept, the goals in progress and the small print.
func _result_sections(lines: Array, career_lines: Array, last: Dictionary) -> Dictionary:
	var won: bool = division.outcome == "won"
	var highlights: Array = []
	var notes: Array = []
	for line in lines:
		var text := String(line)
		if text.begins_with("First clear:") or text.begins_with("Champion"):
			highlights.append(text)
		elif text.begins_with("Already cleared") or text.begins_with("Campaign seed") or text == SHARED_NOTE:
			notes.append(text)
	for line in career_lines:
		var text := String(line)
		if text.begins_with("Mastery complete") or text.begins_with("Unlocked") or text.begins_with("Earned"):
			highlights.append(text)
		elif text.begins_with("Practice:"):
			notes.append(text)
	var reached := "D%d/%d" % [division.division_number(), division.division_count()] if division.division_count() > 1 else String(last.kind).capitalize()
	var place: String = "Division" if division.division_count() == 1 else String(content.get("name", "League"))
	# UI-11 (owner's play notes, 2026-11-16): a lost attempt ends on the boss's own
	# parting shot when a rival beat it, otherwise on "League's End"; never "Attempt over".
	# UI-56 (owner, 2026-12-03): the loss is named in large type, "Boss Loss (D2)"; the
	# score it missed is in the match chips below.
	var lost := "%s Loss" % String(last.kind).capitalize() + (" (D%d)" % division.division_number() if division.division_count() > 1 else "")
	var headline := ("%s cleared!" % place) if won else "League's End"
	var quip := ""
	if not won and String(last.kind) == "boss" and not division.rival().is_empty():
		quip = preload("res://src/presentation/rival_lines.gd").line(division.rival(), "victorious")
	if not quip.is_empty():
		headline = "“%s”" % quip
	return {
		"headline": headline,
		"quip": not quip.is_empty(),
		"subtitle": ("%s defeated." % division.rival().name) if won else lost,
		"recap": RunHighlights.summary(_run_highlights, _names),
		"stats": [[str(total_score), "Total"], [reached, "Reached"], ["$%d" % run.money, "Left"], [str(attempt), "Run"]],
		"matches": division.results.map(func(r): return {"division": int(r.get("division", 1)), "kind": String(r.kind), "score": int(r.score), "target": int(r.target), "won": bool(r.won), "marks": r.get("marks", [])}),
		# UI-40 (owner, 2026-11-23): the sheet no longer lists what was kept or the
		# goals; the award page does (_kept_awards). The Career's progress is a bar of
		# rivals defeated: the shelf's plaques earned.
		"rivals": _rivals_defeated() if shared.is_empty() else {},
		"notes": notes}

## UI-44 (owner, 2026-11-23: "Make the kept and goal sections thematically
## appropriate for this page--not just a wall of text"): what this run opened, for
## the award page to present as pieces, not sentences. Rival plaques and titles are
## already the page's trophies; what is left is the items that join the shop pool
## (`items`: [{id, name}]) and the Leagues and kits the run opened (`opened`:
## [{kind, name}]).
func _kept_awards() -> Dictionary:
	var items: Array = []
	var opened: Array = []
	var seen := {}
	var earned := CareerProfile.gates_from(career, career_attempt)
	# KIT-1 (owner, 2026-12-09): a League is opened by this run when its access is met
	# now and was not without its gates (one its reach route opened was told at the time).
	for league_id in UnlockGraph.opened_by(career_graph, career.get("unlocked", []), earned, career.get("records", {})):
		opened.append({"kind": "league", "name": String(career_graph.leagues[league_id].get("name", league_id))})
	for gate in earned:
		for item_id in career_graph.get("items_by_gate", {}).get(gate, []):
			if seen.has(item_id) or String(item_id).begins_with("kit."): continue # a kit is a badge below
			seen[item_id] = true
			items.append({"id": String(item_id), "name": String(_names.get(item_id, item_id))})
		for kit in content.get("kits", []):
			if String(kit.get("unlock", "")) == String(gate):
				opened.append({"kind": "kit", "name": String(kit.get("name", kit.id))})
		# A roster League not yet in the game (as the Foundry League was before E22-L06) is
		# named by the title's "opens"; a League in the graph is counted above.
		var opens := String(content.get("opens", ""))
		if String(gate) in league_entry.get("championship", {}).get("gates", []) and not opens.is_empty() and not career_graph.get("leagues", {}).has(opens):
			opened.append({"kind": "league", "name": opens.trim_prefix("league.").capitalize() + " League"})
	return {"items": items, "opened": opened}

## PERF-4: the game's heavy steps report their time to the Performance log, which
## lists a long frame's largest (Graphics.span); nothing runs while the log is off.
func _span(label: String, start_usec: int) -> void:
	var gfx := get_node_or_null("/root/Graphics")
	if gfx != null and gfx.has_method("span"): gfx.span(label, start_usec)

## UI-47 (owner, 2026-11-24): "make the in-game charm column tappable to extend out
## a quick view/bubble overlay with a short description of what that charm is/does."
func _on_charm_tapped(at: Vector2) -> void:
	_open_charm_at(at, "")

func _on_charm_view_dismissed(at: Vector2, closed_id: String) -> void:
	if panels.charms.visible and panels.charms.get_global_rect().has_point(at):
		_open_charm_at(at, closed_id) # another Charm on the rail opens at once

func _open_charm_at(at: Vector2, skip_id: String) -> void:
	if state not in ["aim", "frame_done", "tactic"]: return
	var piece: Array = panels.charm_piece_at(at)
	if piece.is_empty(): return
	var id := _rail_item(piece[0])
	if id.is_empty() or id == skip_id: return
	var item := FrameBuilder.item(_catalogue, id)
	var rules := _owned_rules(item, "")
	if id.begins_with("kit."): rules = "Your starting kit." if rules.strip_edges().is_empty() else rules
	var subtitle := "%s %s" % [String(item.get("rarity", "")).capitalize(), String(item.get("category", "")).capitalize()]
	var rect: Rect2 = charm_view.get_global_transform().affine_inverse() * piece[1]
	charm_view.open(id, String(item.get("name", _names.get(id, id))), subtitle.strip_edges(), rules, rect, rect.get_center().x > size.x * 0.5)

## The item a rail piece shows: an owned Charm, or the kit.
func _rail_item(piece: Node) -> String:
	var ids: Array = run.charms.map(func(e): return String(e.item_id))
	ids.append(String(content.get("kit", {}).get("id", "")))
	for id in ids:
		var key: String = String(id).replace(".", "_")
		if not key.is_empty() and (piece.name == key or piece.name == "Charm_" + key): return String(id)
	return ""

## UI-40: rivals defeated for the first time, of the rival plaques on the shelf.
func _rivals_defeated() -> Dictionary:
	var plaques: Array = ClubhouseModel.trophies(career, career_graph).filter(func(slot): return slot.kind == "plaque")
	return {"name": "Rivals Defeated", "progress": plaques.filter(func(slot): return slot.earned).size(), "threshold": plaques.size()}

## What this attempt changed in the Career, and up to three goals in progress (§16):
## unlocks join the pool from the next attempt, never this one.
func _career_lines() -> Array:
	var lines: Array = []
	for objective in career_graph.get("objectives", []):
		if int(career.mastery.get(objective.id, {}).get("career_attempt", -1)) == career_attempt:
			lines.append("Mastery complete: %s — %s" % [objective.name, objective.reward])
	for gate in CareerProfile.gates_from(career, career_attempt):
		var source := String(career.awards[gate].source)
		if source.begins_with("mastery:") or source.begins_with("championship:"):
			continue # announced with its objective or title
		var items: Array = career_graph.get("items_by_gate", {}).get(gate, [])
		var gate_name: String = career_graph.get("gates", {}).get(gate, {}).get("name", gate)
		if items.is_empty():
			lines.append("Earned: %s (kept for good)." % gate_name)
		else:
			lines.append("Unlocked: %s join%s the shop pool from your next run." % [", ".join(items.map(func(i): return _names.get(i, i))), "s" if items.size() == 1 else ""])
	if division.practice:
		lines.append("Practice: Discoveries and practice records only. No unlocks or mastery progress.")
	var goals: Array = CareerProfile.goals(career, career_graph.get("objectives", []), career_attempt)
	if not goals.is_empty():
		lines.append("Goals: " + " · ".join(goals.map(func(g): return "%s %d/%d" % [g.name, mini(g.progress, g.threshold), g.threshold])))
	return lines

## A retry always starts a new attempt from the first Division.
func _retry_label() -> String:
	return "Retry Division" if division.division_count() == 1 else "Retry League"

## Writes the attempt as one snapshot at a committed point (ADR 007).
func _checkpoint(phase: String) -> void:
	if save_store == null or equipment == null or run == null:
		return
	var last_scored = null
	if phase == "frame_done" and not scored_frames.is_empty():
		var s: Dictionary = scored_frames[-1]
		last_scored = {"steps": s.steps, "title": s.get("title", ""), "banked": s.banked, "category": s.result.category,
			"score": s.result.score, "income": s.income, "match_over": s.match_over, "match_won": s.match_won, "frame_number": s.frame_number}
	var lab := {"frame_number": frame_number, "roll_index": roll_index, "match_number": match_number, "match_frame": match_frame,
		"total_score": total_score, "launch_serial": _launch_serial, "rack": rack, "frame_reports": frame_reports,
		"frame_tactics": frame_tactics, "frame_actions": frame_actions, "frame_mods": frame_mods, "frame_growth": frame_growth, "frame_cards": frame_cards, "frame_luck": frame_luck, "match_mended": match_mended, "match_quenched": match_quenched, "frame_leave": frame_leave, "ghost_path": ghost_path, "moss": moss, "match_asleep": match_asleep, "kept_last_frame": _kept_last_frame, "equipment_model": _equipment_model,
		"settlement": settlement, "last_scored": last_scored, "pending": pending_launch if phase == "committed" else null,
		"result": _result_view if phase == "division_over" else null}
	lab["run_highlights"] = _run_highlights
	var saving := Time.get_ticks_usec()
	var payload := Snapshot.build({"attempt": attempt, "seed": equipment_seed, "phase": phase, "lab": lab, "run": run, "shop": shop,
		"division": division, "equipment": equipment, "career_attempt": career_attempt, "kit_id": String(content.get("kit", {}).get("id", ""))}, _content, content.id)
	if not tour.is_empty():
		payload.tour = tour
		payload.destination = destination
	if not shared.is_empty(): payload.shared = shared
	var errors: Array[String] = save_store.write("seed" if not shared.is_empty() else "attempt" if tour.is_empty() else "endless", payload)
	_span("save", saving)
	if not errors.is_empty():
		push_warning("Attempt not saved: " + str(errors))
		return
	checkpoints += 1
	checkpoint_written.emit(phase)

func _save_career() -> void:
	if save_store != null and shared.is_empty(): # a shared seed has a throwaway Career
		var errors: Array[String] = save_store.write("career", CareerProfile.normalized(career))
		if not errors.is_empty():
			push_warning("Career not saved: " + str(errors))

## Rebuilds a saved attempt and continues from its phase without re-applying any
## committed step: a committed launch re-simulates, a banked frame is only shown.
func _restore(payload: Dictionary) -> void:
	var parts := Snapshot.restore(payload, _catalogue, divisions, _content)
	restore_warnings = parts.warnings
	career_attempt = int(payload.get("career_attempt", 0))
	if career_attempt <= 0: # saved before E15: give it its own uid from now on
		career_attempt = CareerProfile.begin_attempt(career)
		_save_career()
	run = parts.run
	shop = parts.shop
	if String(payload.get("phase", "")) in ["shop", "pit", "routes"]:
		run.tidy_reserves() # PIN-KEEP: a run saved before it, between matches (no Reserve Call is out)
	shop.specialists = content.get("specialists", {})
	if not tour.is_empty():
		target_x = tour.get("locked_x",target_x)
		destination = payload.get("destination",{})
		_tour_shop_setup()
	division = parts.division
	divisions = division.specs
	equipment = parts.equipment
	var lab: Dictionary = parts.lab
	frame_number = lab.frame_number
	roll_index = lab.roll_index
	match_number = lab.match_number
	match_frame = lab.match_frame
	total_score = lab.total_score
	_run_highlights = lab.get("run_highlights", {})
	_launch_serial = lab.launch_serial
	rack = lab.rack
	frame_reports = lab.frame_reports
	history = frame_reports.duplicate()
	frame_tactics = lab.frame_tactics
	frame_actions = lab.get("frame_actions", [])
	frame_mods = lab.frame_mods
	frame_growth = lab.get("frame_growth", {})
	frame_cards = lab.get("frame_cards", {})
	frame_luck = lab.get("frame_luck", {})
	frame_leave = lab.get("frame_leave", {})
	match_mended = bool(lab.get("match_mended", false))
	match_quenched = bool(lab.get("match_quenched", false))
	ghost_path = lab.get("ghost_path", [])
	moss = lab.get("moss", [])
	match_asleep = int(lab.get("match_asleep", 0))
	_kept_last_frame = lab.kept_last_frame
	_equipment_model = lab.equipment_model
	settlement = lab.settlement if lab.settlement is Dictionary else {}
	# The saved model and mode win over this session's settings, so loading never
	# rebuilds (and redraws) the equipment or resets the Division.
	settings.equipment = _equipment_model
	settings.practice = division.practice
	restored_phase = payload.phase
	_apply_settings()
	_new_roll(false)
	match restored_phase:
		"pit": _pit()
		"routes": _routes()
		"plaque": _tour_intro()
		"committed":
			_resume_commit(lab.pending)
		"roll_resolved":
			state = "result"
			_advance()
		"frame_done":
			var last: Dictionary = lab.last_scored
			scored_frames.append({"frame_number": int(last.frame_number), "match_number": match_number, "result": {"category": last.category, "score": last.score},
				"steps": last.steps, "income": last.income, "money": run.money, "banked": int(last.banked), "match_score": division.match_score,
				"match_over": last.match_over, "match_won": last.match_won, "title": last.title})
			state = "scoring"
			_replay_only = true
			score_panel.play(last.steps, frame_reports, last.title)
			score_panel.skip()
		"shop":
			state = "shop"
			_enter_shop()
		"intro":
			_show_intro()
		"division_over":
			state = "division_over"
			_result_view = lab.result
			hud.show_result(_result_view.title, _result_view.body, _result_view.won, _retry_label(), _result_view.get("sections", {}))
			hud.endless_button.visible = _can_endless()
	_update_status()
	money_changed.emit(run.money)

func _on_offer(index: int) -> void:
	if state != "shop" or not _choice.is_empty():
		return
	var plan: Dictionary = shop.plan(index, run)
	if not plan.ok:
		shop_message = "Can't buy that: %s." % Sentence.cap(String(plan.reason))
		_refresh_shop()
		return
	var options: Array = plan.placements
	var simple: bool = options.size() == 1 and options[0].replaces.is_empty() and options[0].moves_to.is_empty() and options[0].target.ends_with(":new")
	if simple:
		_finish_buy(index, options[0].target)
		return
	var item_name: String = _names.get(plan.item_id, plan.item_id)
	var full: bool = options.all(func(o): return not o.replaces.is_empty() and not o.has("gives_up"))
	# UI-51 (owner, 2026-11-25): "make it less redundant and more thematically aligned".
	var prompt := "Set the %s · $%d" % [item_name, plan.price]
	if full:
		prompt = "No room for the %s · $%d: Pick one to sell" % [item_name, plan.price]
	elif RunInventory.slot_kind(run.item(plan.item_id).category) == "mod":
		prompt = "Fit the %s · $%d" % [item_name, plan.price]
	_choice = {"kind": "buy", "index": index, "targets": options.map(func(o): return o.target)}
	shop_panel.show_choices(prompt, options.map(_placement_label), options.map(func(o): return _choice_visual(o, plan.item_id)), _rack_art())
	_refresh_shop()

## CHA-CHING (owner, 2026-12-24): the cash register rings once for everything paid for,
## a Pattern Shop cast included. An upgrade's own sound still plays with it.
func _ring_register() -> void:
	if motion != null and motion.sound != null: motion.sound.cue("shop.purchase", PURCHASE_SOUND, 2)

## link_to: the neighbour a reaching modification (Spread) was given before it was
## bought; it is linked in the same transaction.
func _finish_buy(index: int, target: String, link_to: int = 0, give_up: String = "") -> void:
	var item_id: String = shop.offers[index].item_id
	var fate := _fate_note(item_id, target, give_up)
	var errors: Array[String] = shop.buy(index, target, run, give_up)
	shop_message = ("Bought %s.%s" % [_names.get(item_id, item_id), fate]) if errors.is_empty() else "Can't buy that: %s." % Sentence.cap(", ".join(errors))
	if errors.is_empty() and link_to > 0:
		var position := int(target.get_slice(":", 1))
		if run.link_mod(position, link_to).is_empty():
			shop_message = "Bought %s: %s" % [_names.get(item_id, item_id), _link_said(item_id, position, link_to)]
	if errors.is_empty():
		_checkpoint("shop") # payment, the item, its link and the sold offer: one transaction
		_ring_register()
	_refresh_shop()
	# PROX-1 (owner, 2026-11-23): Spread fitted to a rack pin asks which neighbour it reaches.
	# (PLAY-SPREAD: one bought from the shop has its neighbour already, link_to.)
	if errors.is_empty() and link_to == 0 and target.begins_with("rack:") and run.reaches(item_id):
		_ask_link(int(target.get_slice(":", 1)))
	# E18-C27: a Repair Bench asks which rack spot it mends.
	if errors.is_empty() and Upgrades.kind(item_id) == "mend_spot":
		_ask_mend()

## E18-C27: the Repair Bench's spot, picked on the rack map. Cancelled, the next shop
## asks again (the bench mends nothing until then).
func _ask_mend() -> void:
	if not _choice.is_empty() or run.mended_spot > 0 or not Upgrades.owned(run, "mend_spot"):
		return
	var targets: Array = range(1, RunInventory.RACK_SIZE + 1).map(func(q): return "rack:%d" % q)
	_choice = {"kind": "mend", "targets": targets}
	shop_panel.show_choices("Repair Bench: Pick the rack spot it mends",
		targets.map(func(t): return TextCase.initial(_spot_name(t))), targets.map(func(t): return _mend_visual(t)), _rack_art())

func _mend_visual(target: String) -> Dictionary:
	var entry: Dictionary = run.entry_at(target)
	var mod_id: String = String(entry.mod)
	var then: String = ("Its %s works through Rust" % _names.get(mod_id, mod_id)) if not mod_id.is_empty() else "Whatever modification goes here works through Rust"
	return {"target": target, "item_id": entry.item_id, "mod": mod_id, "caption": target.get_slice(":", 1),
		"detail": "The Repair Bench mends the %s\n%s" % [_spot_name(target), then],
		"verb": "Mend", "placing": "", "placing_mod": false, "hint": "Tap a pin to see what the bench mends."}

## PLAY-SPREAD (owner's play notes, 2026-12-08: cancelling the neighbour pick settled
## the purchase and never asked again; "Canceling should back up to allow the player to
## choose the pin to attach"): a Spread offered for a rack pin asks for its neighbour
## before it is bought. Its pick buys and links it in one step; Cancel goes back to the
## pin picker, with nothing bought.
func _ask_buy_link(index: int, target: String) -> void:
	var item_id: String = shop.offers[index].item_id
	var position := int(target.get_slice(":", 1))
	var targets: Array = run.reach_choices(position, item_id).map(func(q): return "rack:%d" % q)
	_choice = {"kind": "buy_link", "index": index, "target": target, "position": position, "targets": targets}
	var rack := _rack_art()
	rack[position - 1]["host"] = true
	rack[position - 1]["mod"] = item_id # previewed on its pin
	shop_panel.show_choices("%s on the %d-pin · $%d: %s" % [_names.get(item_id, item_id), position, int(shop.offers[index].price), _link_ask(item_id)],
		targets.map(func(t): return TextCase.initial(_spot_name(t))), targets.map(func(t): return _link_visual(position, t, item_id)), rack)
	_refresh_shop()

## PIN-KEEP: the reserves that could make room for the pin `item_id` would replace at
## `target` ([] when nobody needs asking).
func _gives_up(item_id: String, target: String) -> Array:
	for option in run.placements(item_id):
		if option.target == target:
			return option.get("gives_up", [])
	return []

## PIN-KEEP (owner, 2026-12-22: "If a pin is in the reserve slot with none free, prompt
## the user on selling the reserved one to free up that slot"): a pin bought (or cast)
## over a rack pin with the reserves full asks which pin is sold, on the same sheet,
## before anything is paid: a reserve, whose slot the replaced pin takes, or the
## replaced pin itself. Cancel goes back to the pin picker. `deal` is {item_id, price}
## and, for a purchase, the offer's `index`.
func _ask_give_up(deal: Dictionary, target: String) -> void:
	var targets: Array = _gives_up(deal.item_id, target) + [target]
	_choice = {"kind": "give_up", "item_id": deal.item_id, "target": target, "targets": targets}
	if deal.has("index"): _choice["index"] = deal.index
	shop_panel.show_choices("Reserves are full: Pick a pin to sell", targets.map(func(t): return _sold_text(t, deal.item_id, target).get_slice("\n", 0)),
		targets.map(func(t): return _give_up_visual(t, deal.item_id, target)), _rack_art())
	_refresh_shop()

func _sold_text(sold: String, item_id: String, target: String) -> String:
	var old: String = _names.get(run.entry_at(target).item_id, "")
	if sold == target:
		return "Sell the %s for $%d\nThe reserves stay as they are" % [old, run.sale_value(target, run.carried_mod(item_id, target).is_empty())]
	var held: Dictionary = run.entry_at(sold)
	var with_mod: String = "" if String(held.mod).is_empty() else " + " + _names.get(held.mod, held.mod)
	return "Sell the %s%s for $%d\n%s goes to %s" % [_names.get(held.item_id, held.item_id), with_mod, run.sale_value(sold), old, _spot_name(sold)]

func _give_up_visual(sold: String, item_id: String, target: String) -> Dictionary:
	var entry: Dictionary = run.entry_at(sold)
	return {"target": sold, "item_id": entry.item_id, "mod": String(entry.mod), "caption": ("R" if sold.begins_with("reserve:") else "") + sold.get_slice(":", 1),
		"detail": _sold_text(sold, item_id, target), "verb": "Sell", "placing": "", "placing_mod": false,
		"hint": "Tap a pin to see what it sells for."}

## PROX-1: the first rack spot whose reaching modification (Spread) has no neighbour.
func _unlinked_spread() -> int:
	for position in range(1, RunInventory.RACK_SIZE + 1):
		if not run.link_choices(position).is_empty() and int(run.mod_links.get(position, 0)) not in run.link_choices(position):
			return position
	return 0

## PROX-1 (owner, 2026-11-23: "When the player attaches Spread to a pin, they also
## choose which neighbouring pin it spreads to... on the rack map"): the placement map
## again, with only that pin's neighbours to pick. The link stays with the spot.
func _ask_link(position: int) -> void:
	var choices: Array = run.link_choices(position)
	if choices.is_empty() or not _choice.is_empty():
		return
	var mod_id: String = run.rack[position].mod
	var targets: Array = choices.map(func(q): return "rack:%d" % q)
	_choice = {"kind": "link", "position": position, "targets": targets}
	var rack := _rack_art()
	rack[position - 1]["host"] = true
	shop_panel.show_choices("%s on the %d-pin: %s" % [_names.get(mod_id, mod_id), position, _link_ask(mod_id)],
		targets.map(func(t): return TextCase.initial(_spot_name(t))), targets.map(func(t): return _link_visual(position, t, mod_id)), rack)

## W20-8 (E18-C45): what the neighbour pick asks for: the Rivet holds its pin to the
## neighbour; Spread reaches it; W21-11 (E18-C52): Graft takes its kind.
func _link_ask(mod_id: String) -> String:
	if bool(run.item(mod_id).get("grafts", false)): return "Pick the neighbour to graft from"
	return "Pick the neighbour to rivet it to" if bool(run.item(mod_id).get("rivet", false)) else "Pick the neighbour it reaches"

## What a link does once it is made, for the shop's line and the Pins view.
func _link_said(mod_id: String, position: int, to: int) -> String:
	if bool(run.item(mod_id).get("grafts", false)):
		return "The %d-pin also counts as the %d-pin's kind, %s." % [position, to, _names.get(run.rack[to].item_id, "")]
	if bool(run.item(mod_id).get("rivet", false)):
		return "It holds the %d-pin and the %d-pin together." % [position, to]
	return "It reaches from the %d-pin to the %d-pin." % [position, to]

func _link_visual(position: int, target: String, mod_id: String) -> Dictionary:
	var entry: Dictionary = run.entry_at(target)
	var name: String = _names.get(mod_id, mod_id)
	if bool(run.item(mod_id).get("grafts", false)):
		var same: bool = entry.item_id == run.rack[position].item_id
		return {"target": target, "item_id": entry.item_id, "mod": String(entry.mod), "caption": target.get_slice(":", 1),
			"detail": "The %d-pin will also count as %s\n%s" % [position, _names.get(entry.item_id, ""), "They are the same kind already: Nothing changes" if same else "For effects that count or name a kind of pin"],
			"verb": "Graft", "placing": mod_id, "placing_mod": true, "hint": "Tap a neighbour to see its kind."}
	if bool(run.item(mod_id).get("rivet", false)):
		return {"target": target, "item_id": entry.item_id, "mod": String(entry.mod), "caption": target.get_slice(":", 1),
			"detail": "%s holds the %s to the %d-pin\nWhen either falls, the other falls too" % [name, _spot_name(target), position],
			"verb": "Rivet", "placing": mod_id, "placing_mod": true, "hint": "Tap a neighbour to see the pair."}
	return {"target": target, "item_id": entry.item_id, "mod": String(entry.mod), "caption": target.get_slice(":", 1),
		"detail": "%s reaches the %s\nIt works on the %d-pin and this one" % [name, _spot_name(target), position],
		"verb": "Reach", "placing": mod_id, "placing_mod": true, "hint": "Tap a neighbour to see the reach."}

func _on_choice(index: int) -> void:
	var choice := _choice
	_choice = {}
	shop_panel.hide_choices()
	match choice.get("kind", ""):
		"buy":
			var target: String = choice.targets[index]
			if target.begins_with("rack:") and not run.reach_choices(int(target.get_slice(":", 1)), shop.offers[choice.index].item_id).is_empty():
				_ask_buy_link(choice.index, target)
			elif not _gives_up(shop.offers[choice.index].item_id, target).is_empty():
				_ask_give_up({"index": choice.index, "item_id": shop.offers[choice.index].item_id, "price": int(shop.offers[choice.index].price)}, target)
			else:
				_finish_buy(choice.index, target)
		"buy_link":
			_finish_buy(choice.index, choice.target, int(String(choice.targets[index]).get_slice(":", 1)))
		"link":
			var to := int(String(choice.targets[index]).get_slice(":", 1))
			var mod_id: String = run.rack[int(choice.position)].mod
			var errors: Array[String] = run.link_mod(int(choice.position), to)
			shop_message = ("%s: %s" % [_names.get(mod_id, mod_id), _link_said(mod_id, int(choice.position), to)]) if errors.is_empty() else "Can't link: %s." % Sentence.cap(", ".join(errors))
			if errors.is_empty():
				_checkpoint("shop")
			_refresh_shop()
		"smelt": # W20-9
			_finish_smelt(String(choice.targets[index]))
		"cast":
			_ask_cast_place(String(choice.targets[index]).trim_prefix("cast:"))
		"cast_place":
			if not _gives_up(String(choice.item_id), String(choice.targets[index])).is_empty():
				_ask_give_up({"item_id": choice.item_id, "price": shop.cast_price(String(choice.item_id), run)}, String(choice.targets[index]))
			else:
				_finish_cast(String(choice.item_id), String(choice.targets[index]))
		"give_up":
			var sold: String = choice.targets[index]
			var give_up := "" if sold == choice.target else sold
			if choice.has("index"):
				_finish_buy(int(choice.index), choice.target, 0, give_up)
			else:
				_finish_cast(String(choice.item_id), choice.target, give_up)
		"mend":
			var spot := int(String(choice.targets[index]).get_slice(":", 1))
			run.mended_spot = spot
			shop_message = "The Repair Bench mends the %s: Its modification works through Rust." % _spot_name(choice.targets[index])
			_checkpoint("shop")
			_refresh_shop()
			spot_mended.emit(spot)

func _on_choice_cancelled() -> void:
	var cancelled := _choice
	_choice = {}
	shop_panel.hide_choices()
	shop_message = "Cancelled — nothing changed."
	if cancelled.get("kind", "") == "buy_link":
		# PLAY-SPREAD: back to the pin picker; nothing was bought.
		var item_id: String = shop.offers[int(cancelled.index)].item_id
		_on_offer(int(cancelled.index))
		if _choice.get("kind", "") == "buy":
			shop_message = "Nothing bought yet: Pick the pin for the %s, or Cancel." % _names.get(item_id, item_id)
			_refresh_shop()
		return
	if cancelled.get("kind", "") == "give_up": # PIN-KEEP: back to the pin picker
		if cancelled.has("index"): _on_offer(int(cancelled.index))
		else: _ask_cast_place(String(cancelled.item_id))
		if not _choice.is_empty():
			shop_message = "Nothing sold or bought: Pick a spot for the %s, or Cancel." % _names.get(cancelled.item_id, cancelled.item_id)
			_refresh_shop()
		return
	if cancelled.get("kind", "") == "link":
		var mod_id: String = run.rack[int(cancelled.position)].mod
		shop_message = "%s works on the %d-pin alone for now. The next shop asks again." % [_names.get(mod_id, mod_id), int(cancelled.position)]
	elif cancelled.get("kind", "") == "mend":
		shop_message = "The Repair Bench mends nothing yet. The next shop asks again."
	elif cancelled.get("kind", "") == "smelt": # W20-9
		shop_message = "Nothing melted. The Smelter is still free this visit."
	elif cancelled.get("kind", "") in ["cast", "cast_place"]:
		shop_message = "Nothing cast. The Pattern Shop is still free this visit."
	_refresh_shop()
	shop_panel.continue_button.grab_focus()

## W20-9 (E18-C46): the Smelter. The item to melt is picked and confirmed on the
## placement sheet (pins on the rack map, the rest as tiles); a rarer one of its kind
## takes its place. Nothing changes until then.
func _on_smelt() -> void:
	if state != "shop" or not _choice.is_empty():
		return
	var refs: Array = shop.meltable(run)
	if refs.is_empty():
		shop_message = "The Smelter has nothing to melt." if shop.smelted != shop.visit else "The Smelter has melted this visit."
		_refresh_shop()
		return
	_choice = {"kind": "smelt", "targets": refs}
	shop_panel.show_choices("Smelter: Pick an item to melt", refs.map(func(r): return _melt_label(r)),
		refs.map(func(r): return _melt_visual(r)), _rack_art())
	_refresh_shop()

## A melt choice's tile: the item at its place, what it melts into.
func _melt_visual(ref: String) -> Dictionary:
	var id: String = Shop.held(ref, run)
	var item: Dictionary = run.item(id)
	var entry = run.entry_at(ref.trim_prefix(RunInventory.MOD_REF))
	var is_mod := ref.begins_with(RunInventory.MOD_REF)
	return {"target": ref, "item_id": id if is_mod or entry == null else String(entry.item_id), "mod": "" if is_mod or entry == null else String(entry.mod), "caption": _melt_caption(ref),
		"detail": "%s · %s\nMelts into a random %s %s" % [item.get("name", id), _melt_place(ref), Shop.next_rarity(String(item.rarity)).capitalize(), _category_word(String(item.category))],
		"verb": "Melt", "placing": "", "placing_mod": false, "hint": "Tap an item to melt. A random rarer one takes its place."}

func _melt_label(ref: String) -> String:
	var id: String = Shop.held(ref, run)
	return "%s · %s" % [_names.get(id, id), _melt_place(ref)]

## Where an owned item is, in the sheet's words.
func _melt_place(ref: String) -> String:
	if ref.begins_with(RunInventory.MOD_REF):
		var host_ref := ref.trim_prefix(RunInventory.MOD_REF)
		var host = run.entry_at(host_ref)
		return "On the " + _spot_name(host_ref) if host_ref.begins_with("rack:") else "On " + (_names.get(host.item_id, host.item_id) if host != null else host_ref)
	if ref.begins_with("card:"):
		return "In the deck"
	return TextCase.initial(_spot_name(ref))

func _melt_caption(ref: String) -> String:
	var parts := ref.trim_prefix(RunInventory.MOD_REF).split(":")
	if ref.begins_with(RunInventory.MOD_REF):
		return "On %s" % parts[1] if parts[0] == "rack" else "On card"
	match parts[0]:
		"rack": return parts[1]
		"reserve": return "R" + parts[1]
	return _names.get(Shop.held(ref, run), "")

static func _category_word(category: String) -> String:
	return {"charm": "Charm", "ball": "ball", "pin": "pin", "consumable": "tactical card", "pin_mod": "pin modification", "ball_mod": "ball modification"}.get(category, category)

func _finish_smelt(ref: String) -> void:
	var lost: String = _names.get(Shop.held(ref, run), "")
	var result: Dictionary = shop.smelt(ref, run)
	if not result.errors.is_empty():
		shop_message = "Can't melt that: %s." % Sentence.cap(", ".join(result.errors))
		_refresh_shop()
		return
	shop_message = "Smelter: The %s melted down into the %s." % [lost, _names.get(result.item_id, result.item_id)]
	_checkpoint("shop") # melted and the pour placed: one transaction
	_refresh_shop()
	var place := ref.trim_prefix(RunInventory.MOD_REF)
	if ref.begins_with(RunInventory.MOD_REF) and place.begins_with("rack:") and run.reaches(String(result.item_id)):
		_ask_link(int(place.get_slice(":", 1))) # a poured Spread, Rivet or Graft picks its neighbour

## W20-9 (E18-C46): the Pattern Shop. The run's items that can take another copy, as
## tiles with the copy's price; then where it goes (the placement sheet, as a purchase).
func _on_cast() -> void:
	if state != "shop" or not _choice.is_empty():
		return
	var ids: Array = shop.castable(run)
	if ids.is_empty():
		shop_message = "The Pattern Shop has nothing to copy." if shop.cast_visit != shop.visit else "The Pattern Shop has cast this visit."
		_refresh_shop()
		return
	_choice = {"kind": "cast", "targets": ids.map(func(id): return "cast:" + id)}
	shop_panel.show_choices("Pattern Shop: Pick an item to copy", ids.map(func(id): return "%s · $%d" % [_names.get(id, id), shop.cast_price(id, run)]),
		ids.map(func(id): return _cast_visual(id)), [])
	_refresh_shop()

func _cast_visual(item_id: String) -> Dictionary:
	var item: Dictionary = run.item(item_id)
	var price: int = shop.cast_price(item_id, run)
	var short := "" if price <= run.money else " (can't afford)"
	return {"target": "cast:" + item_id, "item_id": item_id, "mod": "", "caption": "$%d" % price,
		"detail": "Cast another %s · $%d%s\n$%d under its price · You own %d of %d" % [item.get("name", item_id), price, short, Upgrades.CAST_DISCOUNT, run.owned_count(item_id), run.copy_limit(item_id)],
		"verb": "Cast", "placing": "", "placing_mod": false, "hint": "Tap an item to cast another copy."}

func _ask_cast_place(item_id: String) -> void:
	var plan: Dictionary = shop.cast_plan(item_id, run)
	if not plan.ok:
		shop_message = "Can't cast that: %s." % Sentence.cap(String(plan.reason))
		_refresh_shop()
		return
	var options: Array = plan.placements
	if options.size() == 1 and options[0].replaces.is_empty() and options[0].moves_to.is_empty() and options[0].target.ends_with(":new"):
		_finish_cast(item_id, options[0].target)
		return
	var item_name: String = _names.get(item_id, item_id)
	var prompt := "Cast the %s · $%d: Set it" % [item_name, plan.price]
	if RunInventory.slot_kind(run.item(item_id).category) == "mod":
		prompt = "Cast the %s · $%d: Fit it" % [item_name, plan.price]
	elif options.all(func(o): return not o.replaces.is_empty() and not o.has("gives_up")):
		prompt = "No room for the %s · $%d: Pick one to sell" % [item_name, plan.price]
	_choice = {"kind": "cast_place", "item_id": item_id, "targets": options.map(func(o): return o.target)}
	shop_panel.show_choices(prompt, options.map(_placement_label), options.map(func(o): return _choice_visual(o, item_id)), _rack_art())
	_refresh_shop()

func _finish_cast(item_id: String, target: String, give_up: String = "") -> void:
	var price: int = shop.cast_price(item_id, run)
	var fate := _fate_note(item_id, target, give_up)
	var errors: Array[String] = shop.cast(item_id, target, run, give_up)
	shop_message = ("Pattern Shop: Cast another %s for $%d.%s" % [_names.get(item_id, item_id), price, fate]) if errors.is_empty() else "Can't cast that: %s." % Sentence.cap(", ".join(errors))
	if errors.is_empty():
		_checkpoint("shop") # paid, cast and placed: one transaction
		_ring_register()
	_refresh_shop()
	if errors.is_empty() and target.begins_with("rack:") and run.reaches(item_id):
		_ask_link(int(target.get_slice(":", 1))) # a copied Spread, Rivet or Graft picks its neighbour

## W20-9: the shop's Smelter and Pattern Shop buttons ({} when the run has neither).
func _workshop_tool(kind: String) -> Dictionary:
	if not Upgrades.owned(run, kind):
		return {}
	if kind == "smelt":
		var used: bool = shop.smelted == shop.visit
		var ready: bool = not shop.meltable(run).is_empty() # empty once used this visit
		return {"text": "Smelter · " + ("Used" if used else ("Melt One" if ready else "None")), "enabled": ready}
	var cast_used: bool = shop.cast_visit == shop.visit
	var can: bool = not shop.castable(run).is_empty() # empty once used this visit
	return {"text": "Pattern Shop · " + ("Used" if cast_used else ("Copy" if can else "None")), "enabled": can}

## W21-12 (E18-C53, the Greenhouse): the offer waits for the next visit, or is let go.
func _on_keep_offer(index: int) -> void:
	if state != "shop" or not _choice.is_empty():
		return
	var last: Array = shop.offers.filter(func(o): return o.has("kept"))
	var errors: Array[String] = shop.keep(index, run)
	if not errors.is_empty():
		shop_message = "Can't keep: %s." % Sentence.cap(", ".join(errors))
	else:
		var name: String = _names.get(shop.offers[index].item_id, "")
		if not shop.offers[index].has("kept"):
			shop_message = "Greenhouse: %s let go." % name
		else:
			shop_message = "Greenhouse: %s waits for your next visit, $%d cheaper." % [name, Upgrades.KEPT_DISCOUNT]
			if not last.is_empty(): shop_message += " %s let go." % _names.get(last[0].item_id, "")
		_checkpoint("shop")
	_refresh_shop()

## W20-13 (D11): the feature's lane is picked; the shop opens.
func _on_route(high: bool) -> void:
	if division.active.choose_feature_route(high):
		_checkpoint("shop")
	_enter_shop()
	_shop_asks()

func _on_reroll() -> void:
	if state != "shop" or not _choice.is_empty():
		return
	var errors: Array[String] = shop.reroll(run)
	shop_message = "New offers." if errors.is_empty() else "Can't reroll: %s." % Sentence.cap(", ".join(errors))
	if errors.is_empty():
		_checkpoint("shop") # paid and drawn: reloading cannot undo or repeat a reroll
	_refresh_shop()

func _on_sell(ref: String) -> void:
	if state != "shop" or not _choice.is_empty():
		return
	var label := _ref_label(ref)
	var value: int = run.sale_value(ref)
	var host: Variant = run.entry_at(ref.trim_prefix(RunInventory.MOD_REF)) if ref.begins_with(RunInventory.MOD_REF) else null
	var sold_mod: String = String(host.get("mod", "")) if host is Dictionary else ""
	var errors: Array[String] = run.sell(ref)
	shop_message = ("Sold %s for $%d." % [label, value]) if errors.is_empty() else "Can't sell: %s." % Sentence.cap(", ".join(errors))
	if errors.is_empty():
		_checkpoint("shop")
	_refresh_shop()
	if errors.is_empty() and not sold_mod.is_empty():
		mod_sold.emit(ref, sold_mod, value)

## Reorders Charms between matches (saved like any other shop change). UI-32: the
## Inventory's Charm row drags a Charm from one slot to another.
func _on_charm_reordered(from: int, to: int) -> void:
	if state != "shop" or not _choice.is_empty():
		return
	var errors: Array[String] = run.move_charm(from, to)
	shop_message = ("Moved %s to Charm slot %d." % [_names.get(run.charms[to - 1].item_id, ""), to]) if errors.is_empty() else "Can't move: %s." % Sentence.cap(", ".join(errors))
	if errors.is_empty():
		_checkpoint("shop")
	_refresh_shop()

## What comes next, shown before any purchase: the target and, for the boss, the
## rival, its rule and the first-clear reward.
func _next_match_preview() -> String:
	if not destination.is_empty(): return Tour.describe(destination)
	if division.practice:
		return "Next: Another practice match (no target)."
	var next: Dictionary = division.upcoming()
	var where := "Division %d " % int(next.division) if division.division_count() > 1 else ""
	var text := "Next: %s%s — target %d in two frames." % [where, next.match.name, int(next.match.target)]
	var rival: Dictionary = next.rival
	if not rival.is_empty():
		text += "\n%s: %s\n%s" % [rival.name, RivalRules.summaries(_rival_rules(rival)), _first_clear_line(rival)]
	else:
		text += "\nBoss later: %s (%s)." % [next.boss_rival.name, RivalRules.summaries(_rival_rules(next.boss_rival)).trim_suffix(".")]
	if content.id == "campaign":
		text += "\nLane: " + _lane_text(next.match.get("lane_condition", ""))
		text += "\nDivision boss target %d · %s" % [int(next.boss.target), _lane_text(next.boss.get("lane_condition", ""))]
	return text

## UI-5b: the shop's one-line preview. The boss's rule is behind the ⓘ on the bar.
## The next match in parts, for the shop's styled Next line: {heading, target, rival, lane}.
func _next_match_parts() -> Dictionary:
	if not destination.is_empty(): return {"tour":destination,"heading":"Leg %d · %s · %s"%[destination.leg,String(destination.league).capitalize(),Tour.Routes[int(destination.route)]],"target":0,"rival":"","lane":""}
	if division.practice:
		return {"heading": "A Practice Match", "target": 0, "rival": "", "lane": ""}
	var next: Dictionary = division.upcoming()
	var lane_id := String(next.match.get("lane_condition", ""))
	return {"heading": ("Division %d " % int(next.division) if division.division_count() > 1 else "") + String(next.match.name),
		"route": division.active.route_preview(), "target": int(next.match.target), "rival": String(next.rival.get("name", "")) if not next.rival.is_empty() else "",
		"lane": _lane_text(lane_id) if lane_id.begins_with("lane_condition.") and lane_id != "lane_condition.house_oil" else ""}

func _next_match_short() -> String:
	if not destination.is_empty(): return Tour.describe(destination)
	if division.practice:
		return "Next: A Practice Match"
	var next: Dictionary = division.upcoming()
	var where := "Division %d " % int(next.division) if division.division_count() > 1 else ""
	var text := "Next: %s%s · Target %d" % [where, next.match.name, int(next.match.target)]
	if not next.rival.is_empty():
		text += " · " + String(next.rival.name)
	var lane_id := String(next.match.get("lane_condition", ""))
	if lane_id.begins_with("lane_condition.") and lane_id != "lane_condition.house_oil":
		text += " · " + _lane_text(lane_id)
	return text

## A readable name for an owned place, with its modification.
func _ref_label(ref: String) -> String:
	if ref.begins_with(RunInventory.MOD_REF): # E18-C27: a modification sold on its own
		var host_ref := ref.trim_prefix(RunInventory.MOD_REF)
		var host = run.entry_at(host_ref)
		if host == null:
			return ref
		return "%s off %s" % [_names.get(host.mod, host.mod), ("the " + _spot_name(host_ref)) if host_ref.begins_with("rack:") else _names.get(host.item_id, host.item_id)]
	var entry = run.entry_at(ref)
	if entry == null:
		return ref
	var text: String = _names.get(entry.item_id, entry.item_id)
	if not String(entry.mod).is_empty():
		text += " + " + _names.get(entry.mod, entry.mod)
	var parts := ref.split(":")
	match parts[0]:
		"rack": return "Rack %s %s" % [parts[1], text]
		"reserve": return "Reserve %s %s" % [parts[1], text]
		"charm": return "Charm %s %s" % [parts[1], text]
		"upgrade": return "Upgrade " + text
	return "Card " + text

## UI-12: what the visual placement sheet shows for one choice: the place's current
## occupant (art, modification badge, a short caption), the swap (UI-51) and the
## Confirm button's word.
func _choice_visual(option: Dictionary, item_id: String, verb: String = "") -> Dictionary:
	var target: String = option.target
	var parts := target.split(":")
	var entry = run.entry_at(target) if not target.ends_with(":new") else null
	var is_mod: bool = not item_id.is_empty() and RunInventory.slot_kind(String(run.item(item_id).get("category", ""))) == "mod"
	if verb.is_empty():
		verb = "Replace" if not String(option.get("replaces", "")).is_empty() else ("Attach" if is_mod else "Place")
	# UI-51: rack and reserve tiles carry their number in the corner (1–10, R1, R2).
	var caption: String = parts[1] if parts[0] == "rack" else ("R" + parts[1] if parts[0] == "reserve" else
		("New" if target.ends_with(":new") else (_names.get(entry.item_id, "") if entry != null else _spot_name(target))))
	var keeps: String = option.get("keeps_mod", "")
	return {"target": target, "item_id": entry.item_id if entry != null else item_id, "mod": String(entry.mod) if entry != null else "",
		"caption": caption, "detail": _swap_text(option, item_id, verb), "verb": verb,
		"placing": item_id if verb != "Remove" else "", "placing_mod": is_mod, "keeps_mod": keeps} # UI-13: previewed on the picked place

## UI-51 (owner, 2026-11-25: "less redundant and more thematically aligned"): what a
## place becomes and what happens to what was there, each said once, in two lines.
## The first line is the place and what will stand there; the second is the old
## occupant's fate.
func _swap_text(option: Dictionary, item_id: String, verb: String) -> String:
	var target: String = option.target
	var parts := target.split(":")
	var entry = run.entry_at(target) if not target.ends_with(":new") else null
	var name: String = _names.get(item_id, item_id)
	var old: String = _names.get(entry.item_id, entry.item_id) if entry != null else ""
	var old_mod: String = _names.get(entry.mod, entry.mod) if entry != null and not String(entry.mod).is_empty() else ""
	var keeps: String = option.get("keeps_mod", "")
	var spot := TextCase.initial(_spot_name(target))
	if verb == "Remove":
		return "%s leaves the deck
For good, no refund" % old
	if target == "card:new":
		return "Into the deck: %s
%d of %d cards" % [name, run.cards.size() + 1, RunInventory.DECK_CAP]
	if RunInventory.slot_kind(String(run.item(item_id).get("category", ""))) == "mod":
		var on := "%s: %s with the %s" % [spot, old, name] if entry != null else "%s: %s" % [spot, name]
		return on + "
" + ("It replaces the %s" % old_mod if not old_mod.is_empty() else "Its first modification")
	var first := "%s: %s" % [spot, name] + (", keeping the %s" % _names.get(keeps, keeps) if not keeps.is_empty() else "")
	var fate := "An open spot" if entry == null else ""
	if not String(option.get("moves_to", "")).is_empty():
		fate = "%s goes to %s" % [old, _spot_name(option.moves_to)]
	elif option.has("gives_up"): # PIN-KEEP: asked next
		fate = "Reserves are full: Pick a pin to sell"
	elif not String(option.get("replaces", "")).is_empty():
		fate = "%s is sold for $%d" % [old if not old.is_empty() else _ref_label(option.replaces), int(option.get("sale", 0))]
	elif target.begins_with("rack:") and RunInventory.slot_kind(String(run.item(item_id).get("category", ""))) == "pin":
		fate = "In place of a Wood Pin"
	return first + ("
" + fate if not fate.is_empty() else "")

## PIN-KEEP: after a pin is bought, its notice says where the pin it replaced went, and
## what was sold for it (" Ruby Pin goes to Reserve 1."); "" when it replaced plain Wood
## or nothing. Read before the purchase, from the same plan.
func _fate_note(item_id: String, target: String, give_up: String = "") -> String:
	if RunInventory.slot_kind(String(run.item(item_id).get("category", ""))) != "pin" or run.entry_at(target) == null:
		return ""
	for option in run.placements(item_id):
		if option.target != target or (option.replaces.is_empty() and option.moves_to.is_empty()):
			continue
		var old: String = _names.get(run.entry_at(target).item_id, "")
		if not give_up.is_empty():
			return " Sold %s for $%d. %s goes to %s." % [_names.get(run.entry_at(give_up).item_id, ""), run.sale_value(give_up), old, _spot_name(give_up)]
		if not option.moves_to.is_empty():
			return " %s goes to %s." % [old, _spot_name(option.moves_to)]
		return " Sold %s for $%d." % [old, int(option.sale)]
	return ""

## A place in bowling words: the 1-pin, Reserve 2, Charm slot 3, the deck.
func _spot_name(ref: String) -> String:
	var parts := ref.split(":")
	match parts[0]:
		"rack": return "%s-pin" % parts[1]
		"reserve": return "Reserve %s" % parts[1]
		"charm": return "Charm slot %d" % (run.charms.size() + 1) if parts[1] == "new" else "Charm slot %s" % parts[1]
		"card": return "The deck"
	return ref

## The ten pins for the placement map: {item_id, mod} by position.
func _rack_art() -> Array:
	var out: Array = []
	for position in range(1, 11):
		var pin: Dictionary = run.rack.get(position, {})
		out.append({"item_id": String(pin.get("item_id", "")), "mod": String(pin.get("mod", "")),
			"mended": run.mended_spot == position}) # W17-1: the Repair Bench's spot, marked on the map
	return out

## One short line per place (the tile's tooltip): where, and the swap.
func _placement_label(option: Dictionary) -> String:
	var target: String = option.target
	if target == "card:new":
		return "Into the deck"
	var spot := TextCase.initial(_spot_name(target))
	var entry = run.entry_at(target) if not target.ends_with(":new") else null
	if entry == null:
		return spot
	var old: String = _names.get(entry.item_id, entry.item_id)
	var keeps: String = option.get("keeps_mod", "")
	var tail := ", keeping the %s" % _names.get(keeps, keeps) if not keeps.is_empty() else ""
	if not String(option.get("moves_to", "")).is_empty():
		return "%s · %s to %s%s" % [spot, old, _spot_name(option.moves_to), tail]
	if option.has("gives_up"):
		return "%s · %s, pick a pin to sell%s" % [spot, old, tail]
	if not String(option.get("replaces", "")).is_empty():
		return "%s · Sell %s (+$%d)%s" % [spot, old, int(option.get("sale", 0)), tail]
	return "%s · %s%s" % [spot, old, tail]

func _refresh_shop() -> void:
	if shop_panel == null or state != "shop":
		return
	var at := Time.get_ticks_usec() # PERF-8: the shop's rebuild, named in the phone log
	_shop_stale = false
	_refresh_shop_view()
	_span("shop", at)

func _refresh_shop_view() -> void:
	var offers: Array = []
	for index in shop.offers.size():
		var offer: Dictionary = shop.offers[index]
		var slot_name: String = Shop.SLOT_NAMES[offer.slot]
		if offer.item_id.is_empty():
			offers.append({"text": "%s\nNothing available" % slot_name, "state": "empty", "item_id": ""})
			continue
		var item: Dictionary = run.item(offer.item_id)
		var text := "%s · %s\n%s\n%s\n$%d" % [slot_name, String(item.rarity).capitalize(), item.name, _effect_text(item), offer.price]
		var offer_state := "buy"
		if offer.sold:
			offer_state = "sold"
			text += "  SOLD"
		else:
			var plan: Dictionary = shop.plan(index, run)
			if not plan.ok:
				offer_state = "poor" if plan.reason == "insufficient funds" else "blocked"
				var short := {"insufficient funds": "can't afford", "owned limit": "owned max", "incompatible with owned items": "incompatible",
					"nothing to modify": "no target", "no place for it": "no slot"}
				text += "  (%s)" % short.get(plan.reason, plan.reason)
		var status := ""
		if offer_state != "buy":
			status = "SOLD" if offer_state == "sold" else text.get_slice("  (", 1).trim_suffix(")").to_upper()
		# UI-5b: the opened offer shows its kind, its full rule text and why it cannot be bought.
		var detail: String = _effect_text(item)
		if not String(item.get("downside", "")).is_empty():
			detail += "\nTradeoff: " + String(item.downside)
		var reason := ""
		if offer_state in ["poor", "blocked"]:
			reason = String(shop.plan(index, run).reason)
		var kept: bool = offer.has("kept") # W21-12: the Greenhouse's
		if kept and not offer.sold: status = "KEPT"
		var keep := "" if not shop.keep_blocked(index, run).is_empty() else ("Let Go" if kept else "Keep")
		offers.append({"keep": keep,"text": text, "state": offer_state, "item_id": offer.item_id, "price": offer.price, "status": status, "slot": slot_name, "name": item.name,
			"kind": "%s · %s%s" % [slot_name, String(item.rarity).capitalize(), " · Kept" if kept else ""], "detail": detail, "reason": reason}) # item_id: presentation art (Codex Wave 1 request)
	var pins: Array = []
	for position in range(1, 11):
		var pin: Dictionary = run.rack[position]
		# PROX-1: a Spread names the neighbour it reaches ("5 Wood+Spread→6").
		var reach := int(run.mod_links.get(position, 0))
		var arrow := ("→%d" % reach) if reach in run.link_choices(position) else ""
		pins.append("%d %s%s%s" % [position, _names.get(pin.item_id, ""), "+" + _names.get(pin.mod, "") if not String(pin.mod).is_empty() else "", arrow])
	# UI-5b: the commonest pin is named once with its count; the others keep their positions.
	var counts: Dictionary = {}
	for entry in pins:
		var kind: String = entry.substr(entry.find(" ") + 1)
		counts[kind] = int(counts.get(kind, 0)) + 1
	var common := ""
	for kind in counts:
		if common.is_empty() or counts[kind] > counts[common]: common = kind
	var rack_text := "Rack: " + ", ".join(pins)
	if not common.is_empty() and counts[common] >= 3:
		var others: Array = pins.filter(func(entry): return entry.substr(entry.find(" ") + 1) != common)
		rack_text = "Rack: " + (("All %d %s" % [counts[common], common]) if others.is_empty() else ", ".join(others) + ", the other %d %s" % [counts[common], common])
	# Owner's play notes (2026-12-06): the slip puts each position in parentheses,
	# "(1) Grower Pin", with a modification after " + ".
	var slip_pins: Array = pins.map(func(entry): return "(%s) %s" % [entry.get_slice(" ", 0), entry.substr(entry.find(" ") + 1).replace("+", " + ")])
	var slip_line := ", ".join(slip_pins)
	if not common.is_empty() and counts[common] >= 3:
		var slip_others: Array = []
		for i in pins.size():
			if pins[i].substr(pins[i].find(" ") + 1) != common: slip_others.append(slip_pins[i])
		var common_name: String = common.replace("+", " + ")
		slip_line = ("All %d %s" % [counts[common], common_name]) if slip_others.is_empty() else ", ".join(slip_others) + ", the other %d %s" % [counts[common], common_name]
	var reserves: Array = run.reserves.map(func(e): return "empty" if e == null else _names.get(e.item_id, ""))
	rack_text += "\nReserves: " + Sentence.cap(", ".join(reserves)) + " · Charms %d/%d · Deck %d/%d" % [run.charms.size(), RunInventory.CHARM_SLOTS, run.cards.size(), RunInventory.DECK_CAP]
	if not run.upgrades.is_empty():
		rack_text += "\nUpgrades (kept for the run): " + Upgrades.summary(run, _names)
	var sellables: Array = []
	for owned in run.entries():
		if run.can_sell(owned.ref):
			# UI-12: a tile per item (art, badge, name, price) that opens to confirm the sale.
			var entry: Dictionary = owned.entry
			var item: Dictionary = run.item(entry.item_id)
			var ref_parts: PackedStringArray = String(owned.ref).split(":")
			var place: String = ("%s %s" % [String(ref_parts[0]).capitalize(), ref_parts[1]]) if ref_parts[0] in ["rack", "reserve", "charm"] else "Deck card"
			var with_mod: String = "" if String(entry.mod).is_empty() else " + " + _names.get(entry.mod, entry.mod)
			sellables.append({"ref": owned.ref, "label": "%s  +$%d" % [_ref_label(owned.ref), run.sale_value(owned.ref)], # the sheet's title says Sell
				"item_id": entry.item_id, "mod": String(entry.mod), "name": item.get("name", entry.item_id), "value": run.sale_value(owned.ref),
				"place": place, "text": _effect_text(item), "rules": _owned_rules(item, String(entry.mod)),
				# UI-34 (owner, 2026-11-20): no "sells for $" here; the tile and Sell say it.
				"detail": "%s%s · %s" % [item.get("name", entry.item_id), with_mod, place]})
	# E18-C27: with a Scrap Stall, each modification can be sold on its own.
	for owned in run.entries():
		var mod_ref: String = RunInventory.MOD_REF + String(owned.ref)
		if run.can_sell(mod_ref):
			var host: Dictionary = owned.entry
			var mod_item: Dictionary = run.item(host.mod)
			var mod_name: String = mod_item.get("name", host.mod)
			var from: String = "the " + _spot_name(owned.ref) if String(owned.ref).begins_with("rack:") else _names.get(host.item_id, host.item_id)
			sellables.append({"ref": mod_ref, "label": "%s off %s  +$%d" % [mod_name, from, run.sale_value(mod_ref)],
				"item_id": host.mod, "mod": "", "name": mod_name, "value": run.sale_value(mod_ref),
				"place": "Off " + from, "text": _effect_text(mod_item), "rules": _owned_rules(mod_item, ""),
				"detail": "%s · Off %s (it stays)" % [mod_name, from]})
	var summary := "Match %d paid: Payout $%d · Interest $%d (on $%d held) · Item income $%d" % [settlement.match, settlement.payout,
		settlement.interest, settlement.balance_before, settlement.item_income]
	var notes: Array = []
	if int(settlement.get("route_bonus", 0)) > 0: # W20-13
		summary += " · High Stakes: $%d of the payout" % int(settlement.route_bonus)
		notes.append("High Stakes: $%d of the payout" % int(settlement.route_bonus))
	if Upgrades.owned(run, "interest_cap"):
		summary += " · Savings Book: Interest cap $%d" % (Economy.INTEREST_CAP + Upgrades.INTEREST_BONUS)
		notes.append("Savings Book: Interest cap $%d" % (Economy.INTEREST_CAP + Upgrades.INTEREST_BONUS))
	if Upgrades.owned(run, "rack_savings"): # E18-C32
		summary += " · Treasury: Rack pins count as $%d held" % Upgrades.savings(run)
		notes.append("Treasury: Rack pins count as $%d held" % Upgrades.savings(run))
	# UI-32: the same numbers for the shop's payout and rack slip.
	var pin_view := func(e): return {} if e == null else {"item_id": e.item_id, "mod": String(e.mod), "name": _names.get(e.item_id, e.item_id) + (" + " + _names.get(e.mod, "") if not String(e.mod).is_empty() else "")}
	var payout := {"match": settlement.match, "payout": settlement.payout, "interest": settlement.interest, "held": settlement.balance_before,
		"item_income": settlement.item_income, "notes": notes}
	var holdings := {"pins": range(1, 11).map(func(p): return pin_view.call(run.rack[p])), "reserves": run.reserves.map(pin_view),
		"charms": [run.charms.size(), RunInventory.CHARM_SLOTS], "deck": [run.cards.size(), RunInventory.DECK_CAP],
		"rack_line": slip_line, "upgrades": Upgrades.summary(run, _names) if not run.upgrades.is_empty() else ""}
	shop_panel.show_view({"title": "Pro Shop", "summary": summary, "preview": _next_match_preview(), "preview_short": _next_match_short(), "next": _next_match_parts(), "money": run.money, "offers": offers,
		"reroll_cost": shop.reroll_cost(run), "can_reroll": run.money >= shop.reroll_cost(run),
		"rack": rack_text, "sellables": sellables, "payout": payout, "holdings": holdings,
		"message": shop_message, "message_serial": shop_message_serial, "columns": 3, "landscape": size.x > size.y, "vision": shop_vision(),
		"smelter": _workshop_tool("smelt"), "pattern": _workshop_tool("cast")}) # W20-9
	money_changed.emit(run.money)

## W19-9a (Clairvoyance): what the visit's first reroll would offer, as one line, or
## "" when there is no vision.
func shop_vision() -> String:
	var seen: Array = shop.vision(run)
	if seen.is_empty():
		return ""
	var names: Array = seen.map(func(o): return "nothing" if String(o.item_id).is_empty() else _names.get(o.item_id, o.item_id))
	return "%s · The reroll would bring: %s" % [_names.get("shop_upgrade.clairvoyance", "Clairvoyance"), ", ".join(names)]

func _normalized(position: Vector2) -> Vector2:
	return position / minf(size.x, size.y)

## Ball lane x for a finger position: the ball follows sideways finger travel at
## the ball's own depth, so the lane under the finger stays under the finger.
func _placed_x(finger: Vector2, origin: Vector2) -> float:
	return clampf(_hold_start_x + (finger.x - origin.x) * _lane_units_per_norm(), -Lane.MAX_START_X, Lane.MAX_START_X)

## Normalized lane x per normalized screen unit at the ball's depth.
func _lane_units_per_norm() -> float:
	var left := _screen(Lane.world(-Lane.LANE_HALF_WIDTH, Lane.BALL_START_F, Lane.BALL_RADIUS))
	var right := _screen(Lane.world(Lane.LANE_HALF_WIDTH, Lane.BALL_START_F, Lane.BALL_RADIUS))
	return 2.0 * minf(size.x, size.y) / maxf(right.x - left.x, 1.0)

func _screen(point: Vector3) -> Vector2:
	return _camera.unproject_position(point) * size / Vector2(_viewport.size)

## Lab-local screen position of a lane point (overlay drawing, automated input).
func screen_point(point: Vector3) -> Vector2:
	return _screen(point)

## Assist throws use the slider's stepped value. Show that same target before the
## throw, while keeping the full precision of gestures when assist is off.
func _set_target(x: float) -> void:
	x = tour.get("locked_x",x)
	assist_panel.set_target(x)
	target_x = assist_panel.target_slider.value if settings.assist else x

## Moves the target to the lane x under the finger on the ring's plane.
func _set_target_from(position: Vector2) -> void:
	var local := position * Vector2(_viewport.size) / size
	var origin := _camera.project_ray_origin(local)
	var direction := _camera.project_ray_normal(local)
	if absf(direction.z) < 1e-6:
		return
	var t := (-Lane.TARGET_PLANE_F - origin.z) / direction.z
	if t <= 0.0:
		return
	var before := target_x
	_set_target(Ring.clamp_target((origin.x + direction.x * t) / Lane.LANE_HALF_WIDTH))
	# W19-12b (G18): a drag changes only the target; the ring follows target_x, and the
	# HUD, hand and layout stay as they are (each move re-laid out the bar before).
	if status != null and target_x != before:
		_compose_status(false)

func _in_target_zone(position: Vector2) -> bool:
	return position.y < _screen(lane.ball_position()).y - ball_touch_radius() * 1.2

func _over_ui(position: Vector2) -> bool:
	if position.y < TOP_UI_HEIGHT:
		return true
	var global := get_global_transform() * position
	if puzzle != null and puzzle.visible and puzzle.get_global_rect().has_point(global):
		return true
	for control in [settings_panel, assist_panel, next_rack, next_puzzle, pit_stop, card_hand, shop_panel, inspector] + chrome + (hud.blocking_controls() if hud else []) + (panels.blocking_controls() if panels else []):
		if control.visible and control.get_global_rect().has_point(global):
			return true
	return false

## Canvas position of the ball, for touch hit-testing and automated input.
func ball_screen_position() -> Vector2:
	return get_global_transform() * _screen(lane.ball_position())

func ball_touch_radius() -> float:
	var center := _screen(lane.ball_position())
	var edge := _screen(lane.ball_position() + _camera.global_transform.basis.x * Lane.BALL_RADIUS * lane.ball_scale())
	var factor := 2.6 if settings.large_targets else 1.8
	var minimum := 0.1 if settings.large_targets else 0.07
	return maxf(center.distance_to(edge) * factor, minimum * minf(size.x, size.y))

func _on_ball(position: Vector2) -> bool:
	return lane != null and position.distance_to(_screen(lane.ball_position())) <= ball_touch_radius()

## The held spin as it builds, below the curve threshold too, for the meter and the
## ball's rotation; zero while spin is disabled.
func held_charge() -> float:
	return 0.0 if spin_disabled() or state != "holding" else _flick.charge()

## True when a held throw would curve now (the sparkle state); full_charge at full spin.
func curve_ready() -> bool:
	return state == "holding" and not spin_disabled() and _flick.curve_ready()

func full_charge() -> bool:
	return curve_ready() and _flick.full_charge()

## The ball's radius on screen, in lab pixels.
func _ball_screen_radius() -> float:
	var center := _screen(lane.ball_position())
	return center.distance_to(_screen(lane.ball_position() + _camera.global_transform.basis.x * Lane.BALL_RADIUS * lane.ball_scale()))

## Microseconds for gesture samples (see _event_clock).
func _input_usec() -> int:
	return Time.get_ticks_usec() if _event_clock else _clock_usec

## Draws the held ball where the spring carries it: sideways along the approach,
## lifted as the finger rises, spinning with the charge and leaning into its motion;
## fires the charge cues and their vibration once each per hold.
func _draw_held_ball(delta: float) -> void:
	var place := _flick.placement()
	lane.place_ball(_placed_x(place, _flick.origin))
	var scale := _lane_units_per_norm() * Lane.LANE_HALF_WIDTH
	# Held, the ball floats one orbit above the lane, so the lower half of its swirl
	# never clips into the boards. Above the touch point it lifts; below it (owner,
	# 2026-11-08: the swirl must not stop at the foul line) it comes back toward the
	# player over the approach, so it follows the finger down the screen too.
	var rise := _flick.origin.y - place.y + float(_flick.tuning.orbit_cap)
	var flat: bool = settings.get("spin_view", "depth") == "flat"
	var shrink := 1.0
	if flat:
		var held := _flat_held(place, scale)
		lane.aim_ball.position = held.position
		shrink = held.scale
	elif rise >= 0.0:
		lane.aim_ball.position.y += clampf(rise * scale, 0.0, 0.8)
	else:
		var near := _screen(Lane.world(0.0, Lane.BALL_START_F - 0.5, Lane.BALL_RADIUS)).y
		var at := _screen(Lane.world(0.0, Lane.BALL_START_F, Lane.BALL_RADIUS)).y
		var pixels_per_metre := maxf((near - at) / 0.5, 1.0)
		lane.aim_ball.position.z += clampf(-rise * minf(size.x, size.y) / pixels_per_metre, 0.0, MAX_HELD_BACK)
	var charge := held_charge()
	if settings.reduced_motion:
		lane.aim_ball.basis = Basis.IDENTITY.scaled(Vector3.ONE * shrink)
	elif flat:
		# Flat spin: the ball turns about the camera's line of sight, facing the
		# player like a coaster spun under a fingertip (positive is clockwise on screen).
		_spin_angle = _flick.body_angle
		lane.aim_ball.basis = Basis(-_camera.global_transform.basis.z.normalized(), _spin_angle).scaled(Vector3.ONE * shrink)
	else:
		# E05-R4: the ball turns with its pin, as a body pinned off-centre does: what
		# the player sees spinning is the physics, not an animation.
		_spin_angle = _flick.body_angle
		var lean := clampf(_flick.ball_velocity.x * 0.25, -0.35, 0.35)
		var pitch := clampf(-_flick.ball_velocity.y * 0.15, -0.3, 0.3)
		lane.aim_ball.basis = Basis(Vector3.BACK, -lean) * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.FORWARD, _spin_angle)
	# E05-R5: an optional tick at each full turn of a flywheel spinning past the curve
	# threshold, like a ratchet (spin_tick_ms on the tuning page; 0 is off).
	var turns := int(floor(absf(_flick.body_angle) / TAU))
	if _flick.flywheel() and turns != _spin_turns:
		_spin_turns = turns
		var tick_ms := int(_flick.tuning.get("spin_tick_ms", 0.0))
		if tick_ms > 0 and curve_ready() and settings.get("haptics", true):
			throw_cue.emit("throw.spin_tick", charge)
			Input.vibrate_handheld(tick_ms)
	for cue in [["throw.charge", absf(charge) >= 0.05, 0], ["throw.curve_ready", curve_ready(), 25], ["throw.full_charge", full_charge(), 45]]:
		if cue[1] and not _cues_fired.has(cue[0]):
			_cues_fired[cue[0]] = true
			throw_cue.emit(cue[0], charge)
			if cue[2] > 0 and settings.get("haptics", true):
				Input.vibrate_handheld(cue[2])

## Flat spin (owner, 2026-11-08): the held ball follows the swing exactly on screen
## and never changes size, wherever the finger goes. A ball kept at its own depth
## would sink under the boards when the finger goes well below its start, so it is
## drawn nearer the camera, in front of every part of the lane, and scaled down by the
## same factor: it looks exactly like the ball at its place on the approach (lifted
## one orbit), at one size. Visual only: the launch is made exactly as in depth spin.
## Returns {position, scale}.
const FLAT_NEAR := 0.5 # share of the nearest lane depth on screen the held ball is drawn at
## UI-11 (owner's play notes, 2026-11-16): in flat spin the held ball is drawn this
## much bigger, as if held closer to the player. Visual only.
const FLAT_ZOOM := 1.5

func _flat_held(place: Vector2, metres_per_norm: float) -> Dictionary:
	var home := Lane.world(_hold_start_x * Lane.LANE_HALF_WIDTH, Lane.BALL_START_F, Lane.BALL_RADIUS + float(_flick.tuning.orbit_cap) * metres_per_norm)
	var at := _screen(home) + (place - _flick.origin) * minf(size.x, size.y)
	var local := at * Vector2(_viewport.size) / size
	var depth := -(_camera.global_transform.affine_inverse() * home).z
	var near := maxf(minf(depth, _nearest_lane_depth()) * FLAT_NEAR, _camera.near * 4.0)
	return {"position": _camera.project_position(local, near), "scale": near / depth * FLAT_ZOOM}

## The smallest view depth at which the lane's surface shows on screen: where the rays
## through the bottom corners and bottom centre of the view meet the lane.
func _nearest_lane_depth() -> float:
	var nearest := INF
	var inverse := _camera.global_transform.affine_inverse()
	var bottom := float(_viewport.size.y)
	for x in [0.0, _viewport.size.x * 0.5, float(_viewport.size.x)]:
		var origin := _camera.project_ray_origin(Vector2(x, bottom))
		var normal := _camera.project_ray_normal(Vector2(x, bottom))
		if normal.y < -1e-6:
			nearest = minf(nearest, -(inverse * (origin + normal * (-origin.y / normal.y))).z)
	return nearest

## W19-9a: the side spin the items give this throw in place of the player's, as
## committed: Apparition's floating ball none at all, the Ouija Ball its own hook.
func spirit_launch(launch: Dictionary) -> Dictionary:
	if floating():
		launch = launch.duplicate(true)
		launch.spin = 0.0
	elif not is_zero_approx(ouija_spin()):
		launch = launch.duplicate(true)
		launch.spin = ouija_spin()
	return launch

## W19-9a: true while the armed tactical card floats the ball (Apparition).
func floating() -> bool:
	return bool(card_rules().get("float", false))

## W19-9a: the frame's Charm row as it scores (Changeling's swap included).
func frame_charms() -> Array:
	if run == null:
		return []
	return frame_loadout().get("charms", [])

## Those of frame_charms() that do anything on the lane: not the one Charm Freeze stops, nor
## the one Hibernation has asleep (E18-C49).
func working_charms() -> Array:
	if run == null:
		return []
	var loadout := frame_loadout()
	var asleep: Array = loadout.get("charm_asleep", [])
	var out: Array = []
	for i in loadout.charms.size():
		if not (i == 0 and RivalRules.frozen(active_rules())) and not (i < asleep.size() and asleep[i]):
			out.append(loadout.charms[i])
	return out

## W19-9a: the Ouija Ball's spin, or 0 while it does not work. It works while it is
## the frame's rightmost Charm: not when Charm Freeze stops it (the leftmost Charm, so
## when it is the only one), not under Dead Straight, and not for a floating ball.
## The hook breaks toward the bowler's pocket: left for a right hand (negative spin).
func ouija_spin() -> float:
	var charms := frame_charms()
	if charms.is_empty() or spin_disabled() or floating():
		return 0.0
	var hook := float(run.item(String(charms[-1])).get("physics", {}).get("auto_hook", 0.0))
	if hook <= 0.0 or working_charms().is_empty() or working_charms()[-1] != charms[-1]:
		return 0.0
	return hook if settings.handedness == "left" else -hook

## True while a rule in force (Dead Straight) disables charged spin.
func spin_disabled() -> bool:
	return division != null and RivalRules.spin_disabled(active_rules())

## Spin shown by the meter and guide: live gesture charge or the assist setting;
## always zero while spin is disabled, because that is what will be committed.
func charged_spin() -> float:
	if spin_disabled() or floating():
		return 0.0
	var ouija := ouija_spin()
	if ouija != 0.0:
		return ouija # W19-9a: the Ouija Ball hooks the ball by itself
	if state == "holding":
		var raw := _flick.charge()
		return raw if absf(raw) >= float(_flick.tuning.curve_threshold) else 0.0
	return assist_panel.values().spin if settings.assist and state == "aim" else 0.0

func _update_status() -> void:
	if status == null:
		return
	_compose_status()
	_place_prompt()

## `relayout` false (a target drag): the status text alone.
func _compose_status(relayout: bool = true) -> void:
	if relayout:
		var at := Time.get_ticks_usec()
		_layout_resolution()
		_span("layout", at)
		at = Time.get_ticks_usec()
		_refresh_hand()
		_span("hand", at)
		at = Time.get_ticks_usec()
		_refresh_hud()
		_span("hud", at)
		assist_panel.spin_slider.editable = not spin_disabled()
	if state in ["shop", "intro", "division_over"]:
		status.text = ""
		return
	var lead := "Match %d · Frame %d · Roll %d · $%d · Target %+.2f" % [match_number, frame_number, roll_index, run.money, target_x]
	if equipment != null and state in ["aim", "holding", "rolling"]:
		var ball_id: String = lane.launch.get("ball_id", HOUSE) if state == "rolling" else armed_ball_id()
		lead += "\nBall: %s" % _names.get(ball_id, ball_id)
		var tactical: Array = frame_tactics.get(roll_index, []) if state == "rolling" else ([_item_of(armed_tactical)] if not armed_tactical.is_empty() else [])
		if not tactical.is_empty():
			lead += " · Tactic: %s" % _names.get(tactical[0], tactical[0])
	match state:
		"aim":
			if settings.assist:
				status.text = lead + "\nSet position, aim, power and spin, then Throw."
			else:
				status.text = lead + "\nHold the ball, swirl to curve, flick up · Tap the lane to aim"
			if spin_disabled():
				status.text += "\nDead Straight: Spin is disabled — every throw rolls straight."
			elif floating(): # W19-9a
				status.text += "\n%s: The ball floats — straight, past the oil and the lane." % _names.get("consumable.apparition", "Apparition")
			elif not is_zero_approx(ouija_spin()):
				status.text += "\n%s: The ball hooks by itself — aim where the hook should land." % _names.get("charm.ouija_ball", "Ouija Ball")
			if not RivalRules.ball_allowed(active_rules(), "ball.hook"):
				status.text += "\nHouse Rules: Only the House Ball may be thrown. Tactical cards are allowed."
			for rule in active_rules():
				if RivalRules.kind(rule) == "min_bank" and not division.practice: # E18-C41: Pressure Gauge's needle
					status.text += "\nPressure Gauge: A frame under %d banks 0 (a fifth of %d)." % [RivalRules.needle(active_rules(), division.target()), division.target()]
				elif RivalRules.kind(rule) in ["hook_scale", "lane_width", "ring_scale", "no_item_income", "pin_value_scale", "no_mods", "single_roll", "first_pin_required", "mult_cap", "silence", "charm_freeze", "fading",
						"pin_mass_scale", "crack_chance", "direct_only", "rack_shift", "regrow", "sticky_leave", "sleep_top_charm"]:
					var said := RivalRules.summary(rule).split(" — ", true, 1)
					status.text += "\n" + (said[0] + ": " + Sentence.cap(said[1]) if said.size() == 2 else said[0])
				if RivalRules.kind(rule) == "sleep_top_charm" and match_asleep > 0: # E18-C49: which one
					var sleeper := String(run.charms[match_asleep - 1].item_id)
					status.text += "\n%s is asleep until the match ends." % _names.get(sleeper, sleeper)
			if lane != null and lane.lane_condition.begins_with("lane_condition.") and lane.lane_condition != "lane_condition.house_oil":
				status.text += "\nLane: %s" % _lane_text(lane.lane_condition)
			if not _league_note.is_empty():
				status.text += "\n" + _league_note
			for action in frame_actions:
				status.text += "\n" + Tactics.text(action, _names)
			if last_cancel == "house_rules":
				status.text += "\nHouse Rules: That ball cannot be thrown here."
			elif last_cancel == "tactic":
				status.text += "\n" + _tactic_note
			elif not last_cancel.is_empty():
				status.text += "\nNo throw (%s) — nothing used." % last_cancel.replace("_", " ")
		"tactic":
			status.text = lead + "\nChoose how to play %s, or Cancel." % _names.get(_tactic.get("item_id", ""), "the card")
		"holding":
			status.text = lead + "\nSwirl the ball to charge a curve, flick up to release. Let go without a flick to cancel."
		"rolling":
			var spin: float = lane.launch.get("spin", 0.0)
			status.text = lead + "\nRolling… " + ("curved %s" % ("right" if spin > 0.0 else "left") if Lane.is_curved(spin) else "straight")
		"result":
			status.text = lead + "\n" + _describe(frame_reports[-1])
		"scoring":
			status.text = lead + "\nScoring…"
		"frame_done":
			var parts: Array = frame_reports.map(func(r): return str(r.roll_result.fallen_positions.size()))
			status.text = "Frame %d complete · %s" % [frame_number, " / ".join(parts)]
			if not scored_frames.is_empty() and scored_frames[-1].frame_number == frame_number:
				var result: Dictionary = scored_frames[-1].result
				status.text += " · %s %s · Total %s" % [String(result.category).capitalize(), ScoreLog._n(result.score), ScoreLog._n(total_score)]

## The match score the top bar shows. While a frame's tally plays, it holds the
## score from before that frame, so the bar does not give the tally away (owner,
## 2026-11-18); it catches up when the tally finishes.
func shown_score() -> int:
	if state == "scoring" and not scored_frames.is_empty():
		return int(division.match_score) - int(scored_frames[-1].get("banked", 0))
	return int(division.match_score)

## The match bar: which match, its target, the banked score and frames left; the
## badge inspects the rival's rule (boss) or previews the boss (earlier matches).
func _refresh_hud() -> void:
	if hud == null or division == null:
		return
	var shown := shown_score()
	var m: Dictionary = division.current()
	var left: int = division.frames_left()
	var frames := "%d Frame%s Left" % [left, "" if left == 1 else "s"]
	if season_shown() and not division.match_over(): # E18-C50: the frame's season
		frames += " · " + Seasons.name_of(season())
	var view := {"text": "", "badge": "", "rule_text": "", "frames": frames}
	if not tour.is_empty():
		view.title = "Leg %d · %s"%[tour.leg,m.name]
		view.short_title = view.title
		view.text = view.title
		view.score = "%s / %s"%[Tour.compact(shown),Tour.compact(division.target())]
		view.badge = "Checkpoint ⓘ" if division.match_index<2 else (Tour.summary(tour)+" ⓘ" if tour.rules.size()==1 else "%d Rules ⓘ"%tour.rules.size())
		if "called_shot" in active_rules(): view.badge = "Hit Pin %d ⓘ"%called_pin()
		if "crosswind" in active_rules(): view.badge = "Crosswind → ⓘ"
		if "speed_limit" in active_rules(): view.badge = "Max Power 75% ⓘ"
		if "wrong_hand" in active_rules(): view.badge = ("Spin +25% or more" if _handedness=="left" else "Spin −25% or less")+" ⓘ"
		view.rule_text = Tour.describe(tour)+"\n"+Tour.explanation(tour)
	elif world != null:
		view.title = "Around The World · " + world.label()
		view.short_title = world.label()
		view.score = "%d Throw%s" % [world.trace.length(), "" if world.trace.length() == 1 else "s"]
		view.frames = world.objective()
		view.text = view.title + " · " + view.score + " · " + view.frames
	elif puzzle != null and puzzle.is_pattern(): # W20-23
		view.title = "Pattern Recognition · %s" % String(puzzle.puzzle.get("name", ""))
		view.short_title = String(puzzle.puzzle.get("name", ""))
		view.score = "Frame %d / %d" % [mini(match_frame, division.frames_per_match()), division.frames_per_match()]
		view.frames = "Try %d · Roll %d" % [match_number, roll_index]
		view.text = "%s · %s · %s" % [view.title, view.score, view.frames]
	elif puzzle != null:
		view.title = "Last Man Standing · Spot %d" % puzzle.spot() # W20-22 (owner Q1: the new name)
		view.short_title = "Spot %d" % puzzle.spot()
		view.score = "%s / %s" % [ScoreLog._n(shown), ScoreLog._n(puzzle.goal())]
		view.frames = "Try %d · Roll %d" % [match_number, roll_index]
		view.text = "%s · %s · %s" % [view.title, view.score, view.frames]
	elif practice_lane():
		var best := practice_best()
		view.text = "Practice · Game %d · Score %d · %s%s" % [match_number, shown, frames, (" · Best %d" % best) if best > 0 else ""]
		view.title = "Practice · Game %d" % match_number
		view.short_title = view.title
		view.score = ScoreLog._n(shown)
	elif division.practice:
		view.text = "Practice · No target · Score %d · %s · No unlocks" % [shown, frames]
		view.title = "Practice · No Unlocks"
		view.score = ScoreLog._n(shown)
	else:
		var index: int = division.match_index + 1
		view.text = "%s %d/3 · Target %d · Score %d · %s" % [m.name, index, division.target(), shown, frames]
		view.title = "%s %d/3" % [m.name, index]
		view.short_title = view.title # the roll view's slim bar has no room for the Division or the rival
		view.score = "%s / %s" % [ScoreLog._n(shown), ScoreLog._n(division.target())]
		if division.division_count() > 1:
			view.text = "D%d/%d · %s" % [division.division_number(), division.division_count(), view.text]
			view.title = "D%d/%d · %s" % [division.division_number(), division.division_count(), view.title]
		if content.id == "campaign": view.text += " · " + ("Dry backend" if m.get("lane_condition") == "lane.dry" else "House oil")
		var boss: Dictionary = division.boss()
		var rival: Dictionary = division.rival_for(boss)
		if division.is_boss():
			view.text = "%s · %s" % [rival.name, view.text]
			view.title = "%s · %s" % [rival.name, view.title]
			var rule_names: Array = _rival_rules(rival).map(func(r): return _names.get(r, r))
			view.badge = "%s ⓘ" % " + ".join(rule_names)
			if Tactics.waived(frame_actions):
				view.badge = view.badge.replace(" ⓘ", " — waived this frame ⓘ")
			elif match_mended:
				view.badge = view.badge.replace(" ⓘ", " — Rust lifted ⓘ")
			if frame_actions.any(func(a): return a.kind == "blowdown"): # W20-9
				view.badge = view.badge.replace("Pressure Gauge", "Pressure Gauge lifted this frame")
			if frame_actions.any(func(a): return a.kind == "second_roll"): # E18-C32
				view.badge = view.badge.replace("One and Done", "One and Done lifted this frame")
		else:
			view.badge = "Boss: %s ⓘ" % rival.name
		view.rule_text = "%s — target %d in two frames.\n%s\n%s" % [rival.name, int(boss.target), RivalRules.summaries(_rival_rules(rival)), _first_clear_line(rival)]
	hud.show_match(view)
	if size.y >= size.x and not _compact and not is_equal_approx(hud.bar_extra(), _bar_extra):
		_layout_resolution() # a two-rule badge makes portrait's bar a line taller
		_refresh_hand() # the hand was placed against the old rows
	_refresh_panels()
	if state in ["shop", "division_over"] or not division.is_boss() or (state != "scoring" and reactions.visible_at(_clock_usec).is_empty()):
		hud.hide_reaction()

func _describe(report: Dictionary) -> String:
	var knockdowns: Dictionary = report.knockdown_log
	if knockdowns.gutter:
		return "Gutter — Pinfall doesn't count. Rack respotted."
	var fallen: Array = report.roll_result.fallen_positions
	var text := "%d Down %s · %s" % [fallen.size(), str(fallen), report.roll_result.accuracy]
	if not knockdowns.standing.is_empty():
		text += " · Standing %s" % str(knockdowns.standing)
	return text

## UI-61 (owner, 2026-12-03): the hand's Lane button. The lane from above, as the
## roll will meet it: its condition and the rules in force that change the roll.
func open_lane() -> void:
	if state not in ["aim", "frame_done"] or lane == null: return
	lane_view.open(LaneView.spec(lane.lane_condition, lane_rules(), lane_name(), lane_notes(), ghost_path, lane.slag, {"thorns": lane.thorns, "moss": moss}))

## The lane condition's name ("House Oil" for the standard lane).
func lane_name() -> String:
	var id: String = lane.lane_condition if lane != null else ""
	if id.is_empty() or id == "lane.house": return "House Oil"
	return String(_names.get(id, _lane_text(id)))

## What the Lane view says under the map: the condition, then each rule in force
## that changes the roll ("Narrow Lane: …", read as its own box).
func lane_notes() -> String:
	var id: String = lane.lane_condition if lane != null else ""
	var item: Dictionary = run.item(id) if run != null and not id.is_empty() else {}
	var lines: Array = [Sentence.cap(String(item.get("downside", "")).trim_prefix("No change: ")) if not String(item.get("downside", "")).is_empty() else "The standard oil pattern."]
	for rule in active_rules():
		if RivalRules.kind(rule) in ["hook_scale", "lane_width", "ring_scale", "dead_straight", "pin_mass_scale"]:
			var said := RivalRules.summary(rule).split(" — ", true, 1)
			if said.size() == 2: lines.append("%s: %s" % [said[0], Sentence.cap(said[1])])
	return "\n".join(lines)

## UI-53 (owner, 2026-12-01): the hand's Pins button. The run's rack in the shop's
## triangle and its reserves, read-only; a tap shows a pin's description. Owner,
## 2026-12-09: in play, the pins knocked down this roll show as empty spots; between
## frames the next frame's full rack shows.
func open_pins() -> void:
	if state not in ["aim", "frame_done"] or run == null: return
	pins_view.make_tile = shop_panel._tile
	var rack: Array = _rack_entries(state == "aim")
	var reserves: Array = []
	for i in run.reserves.size():
		reserves.append(_pin_entry(run.reserves[i] if run.reserves[i] is Dictionary else {}, "Reserve %d" % (i + 1), 0))
	pins_view.open(rack, reserves, "Tap a pin to read it.")

## Shop play notes (2026-12-06): the shop's slip opens the Pins view to manage the
## pins: Move swaps two places (RunInventory.swap_pins), Sell opens the item's sale.
## `select` is the tile to show first ("Pin_3", "Reserve_1"), or none.
func open_shop_pins(select: String = "") -> void:
	if state != "shop" or run == null or not _choice.is_empty(): return
	pins_view.make_tile = shop_panel._tile
	var lists := _managed_pins()
	var at := Time.get_ticks_usec()
	pins_view.open(lists[0], lists[1], "Tap a pin to read it, then Move or Sell it.", true)
	_span("pins view", at)
	if not select.is_empty() and pins_view.tile(select) != null:
		pins_view.select(select)

## [rack, reserves] for the managing Pins view.
func _managed_pins() -> Array:
	var rack: Array = []
	for position in range(1, RunInventory.RACK_SIZE + 1):
		rack.append(_managed_pin("rack:%d" % position, "The %d-pin" % position, position))
	var reserves: Array = []
	for i in run.reserves.size():
		reserves.append(_managed_pin("reserve:%d" % (i + 1), "Reserve %d" % (i + 1), 0))
	return [rack, reserves]

func _managed_pin(ref: String, where: String, position: int) -> Dictionary:
	var held = run.entry_at(ref)
	var entry := _pin_entry(held if held is Dictionary else {}, where, position)
	if held is Dictionary:
		entry["name"] = _names.get(held.item_id, held.item_id)
		entry["sellable"] = run.can_sell(ref)
		entry["value"] = run.sale_value(ref)
	return entry

## "Pin_3" -> "rack:3", "Reserve_1" -> "reserve:1".
static func _tile_ref(tile_name: String) -> String:
	return ("rack:" if tile_name.begins_with("Pin_") else "reserve:") + tile_name.get_slice("_", 1)

func _on_pins_swap(from_tile: String, to_tile: String) -> void:
	if state=="pit":
		var errors: Array[String] = run.swap_pins(_tile_ref(from_tile), _tile_ref(to_tile))
		if errors.is_empty():
			_checkpoint("pit")
			var updated := _managed_pins()
			pins_view.restock(updated[0],updated[1])
			pins_view.select(to_tile)
		else:
			pins_view.detail.text = Sentence.cap(", ".join(errors))
		return
	if state != "shop" or not _choice.is_empty(): return
	var from := _tile_ref(from_tile)
	var to := _tile_ref(to_tile)
	var moved = run.entry_at(from)
	var other = run.entry_at(to)
	var errors: Array[String] = run.swap_pins(from, to)
	if errors.is_empty():
		if RunInventory.plain_wood(moved) and other != null and to.begins_with("reserve:"): # the reserve's pin is what moved
			moved = other
			other = null
			to = from
		elif RunInventory.plain_wood(other) and from.begins_with("reserve:"):
			other = null
		var moved_name: String = _names.get(moved.item_id, moved.item_id)
		shop_message = ("Swapped %s and %s: The %s goes to the %s." % [moved_name, _names.get(other.item_id, other.item_id), moved_name, _spot_name(to)]) if other != null \
			else "Moved %s to %s." % [moved_name, ("the " if to.begins_with("rack:") else "") + _spot_name(to)]
		_checkpoint("shop")
	else:
		shop_message = "Can't move that: %s." % Sentence.cap(", ".join(errors))
	# PERF-8 (the owner's phone log: about 350 ms for each Move, the shop and the
	# view both built again): the view rebuilds only the two tiles that changed, the
	# notice toasts at once, and the slip under the view catches up when it closes.
	var at := Time.get_ticks_usec()
	_shop_stale = true
	shop_panel.toast_message(shop_message, shop_message_serial)
	var lists := _managed_pins()
	pins_view.restock(lists[0], lists[1])
	var shown := to_tile if errors.is_empty() else from_tile
	if pins_view.tile(shown) != null: pins_view.select(shown)
	_span("pins view", at)

func _on_pins_sell(tile_name: String) -> void:
	if state != "shop" or not _choice.is_empty(): return
	pins_view.close()
	shop_panel.open_sell_confirm(_tile_ref(tile_name))

## W21-13 (E18-C54): what a pin has kept: the falls it has counted (the Cicada Pin) and the
## honey on it now, this frame's and the frames' before (the Queen Bee). While the frame is
## bowled, its own falls so far count too: a regrown pin's.
func _kept_said(entry: Dictionary, item: Dictionary, position: int) -> Array:
	var lines: Array = []
	var bowling: bool = position > 0 and state not in ["frame_done", "shop"]
	var fell := frame_reports.filter(func(r): return r.roll_result.fallen_positions.any(func(p): return int(p) == position)).size() if bowling else 0
	for effect in item.get("effects", []):
		if effect.get("condition", {}).has("nth_fall"):
			var every := int(effect.condition.nth_fall)
			var left := every - (int(entry.get("growth", 0)) + fell) % every
			lines.append("Down %d of %d times: %s" % [every - left, every, "The next fall pays." if left == 1 else "It pays in %d more." % left])
	var honey := int(frame_leave.get("honey", {}).get(position, 0)) if bowling and frame_leave.has("honey") else int(entry.get("honey", 0))
	if honey > 0 and fell == 0:
		lines.append("Honeyed: +%d Value when it falls." % honey)
	return lines

## A pin's place in the Pins view: art, badge and its full description.
func _pin_entry(entry: Dictionary, where: String, position: int) -> Dictionary:
	var item_id := String(entry.get("item_id", ""))
	if item_id.is_empty():
		return {"item_id": "", "mod": "", "text": "%s: Empty" % where}
	var item: Dictionary = run.item(item_id)
	var mod := String(entry.get("mod", ""))
	var lines: Array = ["%s: %s" % [where, item.get("name", item_id)], Sentence.cap(_effect_text(item))]
	if not String(item.get("downside", "")).is_empty():
		lines.append("Tradeoff: " + String(item.downside))
	if not mod.is_empty():
		lines.append("%s: %s" % [_names.get(mod, mod), Sentence.cap(_effect_text(run.item(mod)))])
		if position > 0 and run.reaches(mod) and run.mod_links.has(position):
			lines.append(_link_said(mod, position, int(run.mod_links[position])))
	lines.append_array(_kept_said(entry, item, position))
	if position > 0 and run.mended_spot == position:
		lines.append("The Repair Bench mends this spot: Its modification works through Rust.")
	return {"item_id": item_id, "mod": mod, "text": "\n".join(lines)}

func _inspect_card(card: Dictionary, origin: Control) -> void:
	if state not in ["aim", "frame_done"]: return
	inspector.inspect(card, origin, settings.reduced_motion)

## W21-4: Larger Text was turned on or off (the shell tells every screen, children
## first): the match is laid out again where it stands.
func _large_text_changed() -> void:
	_refresh_hand()
	_layout_resolution()
	_update_status()
	if state == "shop": _refresh_shop()

## UI-2: places every match control in the approved layout (MatchPanels.compute):
## the top bar, the slip/rival/Charms panels, the prompt, assist controls, the
## score and Next Rack. The hand is placed with its cards (_refresh_hand).
func _layout_resolution() -> void:
	if not score_panel or panels == null: return
	var portrait := size.y >= size.x
	var left_hand: bool = settings.get("handedness", "right") == "left"
	# UI-3 roll view: once the ball is away, the hand and details leave and the bar slims.
	var compact: bool = state in ["rolling", "result", "scoring"]
	# Portrait's bar is as tall as its badge needs (measured outside the roll view,
	# so the ball's line never moves while a ball is away).
	if not compact:
		_bar_extra = hud.bar_extra() if portrait else 0.0
	var aim_layout := MatchPanels.compute(size, left_hand, PORTRAIT_HAND_HEIGHT, false, _bar_extra)
	_ball_line = aim_layout.ball_y
	regions = MatchPanels.compute(size, left_hand, PORTRAIT_HAND_HEIGHT, true) if compact else aim_layout
	if compact != _compact:
		_compact = compact
		chrome_compact_changed.emit(compact)
	# W20-22 play notes (owner, 2026-12-18: "The retry button is blocking text"): a
	# puzzle's Retry sits left of the menu button, so the bar keeps room for both.
	var room := MatchPanels.menu_room(size) + (MatchPanels.menu_rect(size).size.x + 8.0 if puzzle != null else 0.0)
	hud.layout_regions(regions.top_bar, regions.bubble, portrait and not compact, compact, MatchPanels.menu_rect(size).end.y + 8.0, room)
	panels.rail_hidden = state == "frame_done" # the hand and the review take its place
	# W21-4: sideways on a tablet or an older phone, Larger Text's review has no room between the flanks.
	var review_wide: bool = UiTheme.large and not portrait and size.x < 1160.0 and state in ["scoring", "frame_done"]
	panels.details_hidden = review_wide
	panels.apply(regions, state not in ["shop", "intro", "division_over"])
	if world != null: panels.slip.hide()
	panels.hand_toggle.text = "Hand %d" % (card_hand.buttons.size() if card_hand else 0)
	_place_prompt()
	var inner: float = 12.0 if portrait else regions.hand.size.x + UiTheme.pick(40.0, 32.0)
	score_panel.offset_left = inner
	score_panel.offset_right = -inner
	if review_wide:
		if left_hand: score_panel.offset_left = 12.0
		else: score_panel.offset_right = -12.0
	# The frame review fills the lower part and stops above the action row at the
	# bottom edge, where Next Rack appears once the frame is done (owner, 2026-11-11:
	# the button belongs at the bottom, not between the hand and the review). In
	# portrait the hand (to keep a card) sits above the review.
	var action := Rect2(inner, size.y - 12.0 - NEXT_RACK_HEIGHT, size.x - 2.0 * inner, NEXT_RACK_HEIGHT)
	if not portrait:
		action = Rect2(size.x / 2.0 - 180.0, action.position.y, 360.0, NEXT_RACK_HEIGHT)
		if review_wide: action.position.x = (score_panel.offset_left + size.x + score_panel.offset_right) * 0.5 - 180.0
	# UI-9: on a tall phone the review starts a little lower (620 from the bottom, was
	# 680), so the keep section above it has room for bigger cards; the log scrolls.
	var score_top := maxf(450.0, size.y - 620.0) if portrait else maxf(size.y - 636.0, regions.top_bar.end.y + 8.0)
	if UiTheme.large and portrait and puzzle != null and puzzle.visible: # W21-4: under the puzzle's own panel
		score_top = maxf(score_top, puzzle.position.y + puzzle.get_combined_minimum_size().y + 8.0)
	_score_top = score_top
	score_panel.offset_top = score_top - size.y
	score_panel.offset_bottom = action.position.y - 8.0 - size.y
	score_panel.fit(portrait)
	if UiTheme.large and portrait and puzzle != null and size.y < 1040.0: score_panel.log_scroll.custom_minimum_size.y = 30.0 # a short screen: the list gives way
	shop_panel.offset_top = regions.top_bar.end.y + 12.0
	if state == "shop" and shop_panel._shelf.visible != (not portrait):
		_refresh_shop.call_deferred() # the shop reflows between its two layouts
	if puzzle != null and not portrait:
		action = Rect2(action.get_center().x - 260.0, action.position.y, 520.0, NEXT_RACK_HEIGHT) # room for Retry and Next
	if pit_stop.visible:
		const GAP := 12.0
		action.size.x = floorf((action.size.x - GAP) / 2.0)
		pit_stop.position = action.position
		pit_stop.size = action.size
		action.position.x += action.size.x + GAP
	var half := action
	if next_puzzle.visible: # Retry and Next share the row, equal halves
		half.size.x = (action.size.x - 12.0) / 2.0
		next_puzzle.set_anchors_preset(Control.PRESET_TOP_LEFT)
		next_puzzle.custom_minimum_size = half.size
		next_puzzle.position = Vector2(action.end.x - half.size.x, action.position.y)
		next_puzzle.size = half.size
	next_rack.set_anchors_preset(Control.PRESET_TOP_LEFT)
	next_rack.custom_minimum_size = half.size
	next_rack.position = half.position
	next_rack.size = half.size
	# The settings page fits the screen and scrolls (UI-3): the full width in
	# portrait, a centred column in landscape, below the session menu button.
	settings_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	settings_panel.offset_top = MatchPanels.menu_rect(size).end.y + 8.0
	settings_panel.offset_bottom = -12.0
	if portrait:
		settings_panel.offset_left = 12.0
		settings_panel.offset_right = -12.0
	else:
		settings_panel.anchor_left = 0.5
		settings_panel.anchor_right = 0.5
		settings_panel.offset_left = -320.0
		settings_panel.offset_right = 320.0
	assist_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	if portrait:
		# Beside the ball, above the hand, on the throwing hand's side.
		var tall := assist_panel.get_combined_minimum_size().y
		assist_panel.size = Vector2(300, tall)
		assist_panel.position = Vector2(12.0 if left_hand else size.x - 312.0, maxf(regions.lane.position.y, regions.lane.end.y - tall))
	else:
		var details: Rect2 = regions.details
		assist_panel.position = details.position
		assist_panel.size = Vector2(details.size.x, 0)
	_frame_camera()

## The prompt: the hint lines of the status (the match line is the bar's job), with
## its bottom edge on the layout's prompt line.
func _place_prompt() -> void:
	if prompt == null or regions.is_empty(): return
	var lines := status.text.split("\n")
	if lines.size() > 1 and lines[0].begins_with("Match "):
		lines.remove_at(0)
	# The armed card already shows the ball; a tactic stays named.
	if lines.size() > 1 and lines[0].begins_with("Ball: "):
		var tactic := lines[0].find(" · Tactic: ")
		if tactic < 0: lines.remove_at(0)
		else: lines[0] = lines[0].substr(tactic + 3)
	var rect: Rect2 = regions.prompt
	var portrait := size.y >= size.x
	# UI-43 (owner, 2026-11-23): no wall of text under the ball. While aiming, the
	# hint stays (a pill just above the cards) until the ball is touched; everything
	# else (rules, the lane, tactics in play, alerts) is a brief toast above it, shown
	# when an aim starts and when a new alert comes. Nothing shows while the ball
	# rolls or a frame scores; the status line (tests, logs) is unchanged.
	var aiming := state in ["aim", "tactic"]
	if charm_view != null and charm_view.visible and state not in ["aim", "tactic", "frame_done"]: charm_view.close() # UI-47
	if aiming and _prompt_state not in ["aim", "tactic", "holding"]:
		_toasted.clear() # a new aim (not one resumed after a cancel)
		_hint_dismissed = false
		toasts.clear_toasts()
	if state == "holding": _hint_dismissed = true
	if not aiming and state != "holding": toasts.clear_toasts()
	_prompt_state = state
	var hint: Array = []
	var notices: Array = []
	if aiming:
		for line in lines:
			if line.begins_with("Hold the ball") or line.begins_with("Set position, aim") or line.begins_with("Choose how to play"): hint.append(line)
			elif not line.is_empty(): notices.append(line)
	# The assist sliders name what to set, so that hint goes while their panel shows;
	# the stack keeps to the free side beside the panel (ThrowToasts.avoid).
	if assist_panel != null and assist_panel.visible:
		hint = hint.filter(func(line): return not line.begins_with("Set position, aim"))
	toasts.avoid = assist_panel
	var alerts := ["House Rules: That ball cannot be thrown here.", "No throw ("]
	if aiming: # W19-9a: a notice no longer true goes, and may show again once it is
		toasts.keep_only(notices)
		for key in _toasted.keys().filter(func(k): return not String(k).contains("#") and not k in notices):
			_toasted.erase(key)
	for line in notices:
		var alert: bool = line == _tactic_note or alerts.any(func(a): return String(line).begins_with(a))
		var key: String = line + ("#%d" % _cancel_serial if alert else "")
		if _toasted.has(key): continue
		_toasted[key] = true
		toasts.show_toast(line, alert)
	prompt.text = "\n".join(hint)
	if UiTheme.large: prompt.text = prompt.text.replace(" · ", "\n") # W21-4: a line each
	prompt.add_theme_font_size_override("font_size", UiTheme.pick(17 if portrait else 16, 23))
	toasts.reduced_motion = settings.reduced_motion
	toasts.hint_wanted = aiming and not prompt.text.is_empty() and not (_hint_dismissed and state == "aim")
	prompt.visible = toasts.hint_wanted
	toasts.top_limit = ball_screen_position().y + _ball_screen_radius() + 4.0 if lane != null else -INF
	toasts.place(rect)

## Fits the aim camera to the layout: vertical framing as before, pitched so the
## ball sits on the lane region's ball line (UI-A1-C: 0.667 of its height).
## UI-A8: the match's room. The League's environment (the room picture, the alley's
## back wall), the alley's structure around the lane (built again only when the League
## or room changes; never by a roll) and the backdrop beyond, for Division `number` (or
## the Championship stage).
func dress_stage(number: int, at_championship: bool) -> void:
	if league_theme != null:
		# PERF-8: a new stage's art takes the shaders the old one compiled.
		var old_environment: Node3D = league_theme.environment
		var next_stage: Dictionary = league_theme.stage(number, at_championship)
		var changing: bool = old_environment != null and not next_stage.is_empty() and String(next_stage.environment_id) != league_theme.stage_id
		var old_materials: Array = _keep_lane_shaders(old_environment) if changing else []
		league_theme.show_stage(_viewport, number, at_championship)
		if league_theme.environment != old_environment:
			_stage_kept += old_materials
			share_shaders(league_theme.environment)
		var key := String(league_theme.manifest.get("league_id", "")).trim_prefix("league.")
		if key in ["house", "neon", "salvage", "royal", "spectral", "foundry", "nature"]:
			if alley == null:
				alley = AlleyInterior.new()
				alley.name = "AlleyInterior"
				_viewport.add_child(alley)
			if alley.league != key or alley.division != number or alley.championship != at_championship or alley.get_child_count() == 0:
				_stage_kept += _keep_lane_shaders(alley)
				alley.build(key, number, at_championship)
				share_shaders(alley)
	if backdrop != null and backdrop.has_method("set_stage"):
		backdrop.set_stage(number, at_championship)
	_show_banner()

## Owner's play notes, 2026-12-21: "The banner at the end of the lane should reflect
## what's being played for all non-league modes, not just the league banner." The
## sign's two lines for a mode other than a League run, or {} to keep the League's:
## a mode may set its own (set_banner, or the content set's "banner": {title,
## subtitle}); the puzzles, Practice and the tutorial name themselves.
var banner_override: Dictionary = {}
func banner_words() -> Dictionary:
	if not banner_override.is_empty(): return banner_override
	if content.get("banner") is Dictionary and not content.banner.is_empty(): return content.banner
	if world != null: # ASTRA-WORLD: the target in play
		return {"title": "Around The World", "subtitle": world.label()}
	if puzzle != null and puzzle.is_pattern():
		return {"title": "Pattern Recognition", "subtitle": String(puzzle.puzzle.get("name", ""))}
	if puzzle != null:
		return {"title": "Last Man Standing", "subtitle": "Spot %d" % puzzle.spot()}
	if practice_lane():
		return {"title": "Practice", "subtitle": "Game %02d" % match_number}
	if content.get("id", "") == "tutorial":
		return {"title": "Tutorial", "subtitle": "How to Play"}
	return {}

## For modes that change their sign as they go (a tour's stop, a world's lane).
func set_banner(title: String, subtitle: String) -> void:
	banner_override = {"title": title, "subtitle": subtitle}
	_show_banner()

func _show_banner() -> void:
	var words := banner_words()
	if words.is_empty() or league_theme == null or league_theme.environment == null: return
	LeagueSign.retitle(league_theme.environment, String(words.get("title", "")).to_upper(), String(words.get("subtitle", "")).to_upper())

## UI-A8: the backdrop's horizon follows the camera's eye line (a point far ahead at
## the camera's height), so the scenery beyond the colonnade lines up with its floor.
func _track_horizon() -> void:
	if backdrop == null or not backdrop.has_method("set_horizon") or _camera == null or _viewport == null: return
	# UI-A8c: the sky shows below the top bar and info row (the lane's region starts there).
	if backdrop.has_method("set_sky_top") and regions.has("lane") and size.y > 0.0:
		backdrop.set_sky_top((regions.lane as Rect2).position.y / size.y)
	var ahead := -_camera.global_transform.basis.z
	ahead.y = 0.0
	if ahead.length() < 0.01: return
	var far := _camera.global_position + ahead.normalized() * 400.0
	if _camera.is_position_behind(far) or _viewport.size.y <= 0: return
	backdrop.set_horizon(_camera.unproject_position(far).y / float(_viewport.size.y))

func _frame_camera() -> void:
	if _camera == null or _viewport == null or regions.is_empty() or _ball_line <= 0.0: return
	_camera.keep_aspect = Camera3D.KEEP_WIDTH if size.y > size.x else Camera3D.KEEP_HEIGHT
	_camera.fov = 44.0 if size.y > size.x else 50.0
	var key := Rect2(size, Vector2(_viewport.size))
	if key == _framed_for or _viewport.size.x <= 0: return
	_framed_for = key
	var aim_pose := Transform3D(Basis(), Lane.world(0.0, Lane.BALL_START_F - AIM_BACK, AIM_HEIGHT)).looking_at(Lane.world(0.0, 11.0, 0.0))
	var keep := _camera.global_transform
	var ball := Lane.world(0.0, Lane.BALL_START_F, Lane.BALL_RADIUS)
	var lo := -0.6
	var hi := 0.6
	for i in 32:
		var mid := (lo + hi) * 0.5
		_camera.global_transform = aim_pose.rotated_local(Vector3.RIGHT, mid)
		if _screen(ball).y < _ball_line: lo = mid
		else: hi = mid
	_pitch = (lo + hi) * 0.5
	_camera.global_transform = keep
	if state in ["aim", "holding", "tactic"] or settings.reduced_motion:
		_aim_camera()

func _aim_camera() -> void:
	_camera.position = Lane.world(0.0, Lane.BALL_START_F - AIM_BACK, AIM_HEIGHT)
	_camera.look_at(Lane.world(0.0, 11.0, 0.0))
	_camera.rotate_object_local(Vector3.RIGHT, _pitch)

## Recompute only on entering roll two or changing its cards or tactics.
## Moving the reticle or charging spin never needs another scoring pass.
func _second_roll_preview() -> Dictionary:
	if world != null: return {}
	if active_rules().any(func(r): return r in ["blind_rack","speed_limit","wrong_hand","called_shot","courtesy_pin"]): return {}
	if state not in ["aim", "holding"] or roll_index != 2 or frame_reports.size() != 1:
		return {}
	var key := [armed_ball, armed_tactical, frame_actions.size(), match_mended, match_quenched]
	if key == _preview_key: return _preview
	_preview_key = key
	var inputs := _frame_inputs(true)
	_preview = RollPreview.compare(frame_reports[0], _catalogue, inputs.loadout, inputs.extras,
		inputs.context, armed_ball_id(), active_rules(), ouija_spin())
	if _preview.is_empty(): return {}
	if card_rules().get("phase_first", false):
		_preview.spare = {}
	for action in frame_actions:
		if action.kind == "relocate_pin":
			_preview.nudge = {"pin": int(action.position), "spot": int(action.to)}
	_preview.ball_name = _names.get(armed_ball_id(), armed_ball_id())
	for bonus in _preview.bonuses:
		bonus.label = _names.get(bonus.id, bonus.id)
	return _preview

func _show_roll_details() -> void:
	if state == "aim" and _target_touch == -1 and not input_paused and roll_index == 2 and not _preview.is_empty():
		roll_details.make_tile = shop_panel._tile # the rack in the shop's tiles, as the Pins view
		roll_details.open(_preview, scored_frames[-1] if not scored_frames.is_empty() else {}, _rack_entries(false) if run != null else [])

## The slip, rival and Charms panels (UI-2).
func _refresh_panels() -> void:
	if panels == null: return
	# W19-13e: the puzzle's slip shows this try's frame, not every try's total.
	var slip_score: int = division.match_score if puzzle != null else total_score
	panels.show_slip(slip_score, division.match_marks, division.match_points, division.frames_per_match(), _second_roll_preview())
	panels.practice = practice_lane() # UI-39: no rival or Charms panel
	if practice_lane() and not hud.money_hidden:
		hud.money_hidden = true
		hud.money.get_parent().hide()
	if not tour.is_empty():
		panels.show_rival({}, "", false)
		panels.rival_text.text = "%s · %s"%[String(tour.league).capitalize(),Tour.Routes[int(tour.route)]]
	elif division.practice:
		panels.show_rival({}, "", false)
	else:
		var rival: Dictionary = division.rival_for(division.boss())
		var rule_names: Array = _rival_rules(rival).map(func(r): return _names.get(r, r))
		panels.show_rival(rival, " + ".join(rule_names), division.is_boss())
	panels.show_charms(run.charms.map(func(e): return e.item_id), RunInventory.CHARM_SLOTS, _names)
	hud.show_money(run.money)

func _can_endless() -> bool:
	return content.id == "campaign" and division.outcome == "won" and division.specs.size() < Generator.MAX_DIVISIONS

func _continue_endless() -> void:
	if state != "division_over" or not _can_endless(): return
	var last := int(division.specs.back().matches.back().target)
	var extended := Generator.extend_endless(division.campaign, content.profile, _catalogue, [last + 10, last + 20, last + 30], true)
	if not extended.errors.is_empty(): return
	division.campaign = extended
	division.specs = extended.divisions
	divisions = division.specs
	hud.hide_result()
	_open_shop()

func _lane_text(id: String) -> String:
	for entry in content.get("profile", {}).get("lanes", []):
		if entry.id == id: return entry.text
	return _names.get(id, id)

const Tour = preload("res://src/rules/endless_run.gd")
const Board = preload("res://src/presentation/endless_board.gd")
signal tour_next(card: Dictionary, carry: Dictionary)
var tour := {}
var destination := {}

func called_pin() -> int:
	var pins: Array = lane.pins.keys()
	if pins.is_empty(): return 0
	pins.sort()
	return int(Tour._draw(pins,tour,"called/%d/%d"%[match_frame,roll_index]))

## The live Leagues this Career has opened (their access met), by content set id.
static func opened_leagues(graph: Dictionary, record: Dictionary) -> Array:
	return ContentSet.LEAGUES.filter(func(id): return UnlockGraph.league_access(graph, record, graph.get("league_of_set", {}).get(id, "")).is_empty())

func _tour_shop_setup() -> void:
	shop.open_leagues = tour.opened
	shop.tour = true
	shop.unlocked = tour.unlocked.duplicate()
	if not destination.is_empty():
		shop.specialists = ContentSet.load_set(destination.league).specialists

func _tour_frame(stats: Dictionary, score: int) -> Dictionary:
	tour.best = maxi(score,tour.best)
	tour.frames += 1
	for key in CareerProfile.COUNTED:
		tour.totals[key] = int(tour.totals.get(key,0))+int(stats.get(key,0))
	return {"counted":false}

func _tour_clear(visit_pit: bool) -> void:
	pit_stop.hide()
	next_rack.hide()
	score_panel.hide()
	run.drop_consumed(equipment.exhausted.duplicate())
	var bonus := 3 if int(tour.route)==1 else 0
	settlement = run.settle_match(division.frames_played+2-division.frames_per_match(),RivalRules.frozen(division.rules()),bonus)
	tour.half_points += [2,int(Tour.Config.data.high_stakes.half_points),4][int(tour.route)]
	tour.highest = maxi(tour.highest,division.target())
	if division.match_index < 2:
		if visit_pit:
			_pit()
		else:
			_tour_continue()
		return
	var prize := 9 if int(tour.route)==2 else 3
	run.credit(prize,"payout")
	settlement.payout += prize
	if tour.get("toll",0)>0: run.pay(mini(run.money,tour.toll),"toll")
	settlement.balance = run.money
	_routes()

func _pit() -> void:
	state = "pit"
	_checkpoint("pit")
	var m: Dictionary = division.spec.matches[division.match_index+1]
	var board = Board.show_on(self, "Pit Stop")
	Board.tally(board.rows, ["Pay","Interest","Cash","Points"], ["$%d"%settlement.payout,"$%d"%settlement.interest,"$%d"%run.money,Tour.points(tour)])
	var next := Board.header(board.rows,m.name+" · "+_lane_text(m.lane_condition),19,Board.Ui.IVORY,Board.TARGET)
	Board.plate(next,Tour.compact(m.target))
	if m.kind=="checkpoint": Board.seals(board.rows,tour,true)
	board.action("Play "+m.name,_tour_continue)
	board.action("Manage Pins",_pit_pins,false,board.rows,preload("res://assets/ui/cards/pin.svg"))
	var deck_box := Board.inset(board.rows)
	Board.ink(deck_box,"Deck",18,Board.Ui.SEA_GLASS)
	var tiles := HFlowContainer.new()
	tiles.alignment = FlowContainer.ALIGNMENT_CENTER
	deck_box.add_child(tiles)
	for uid in run.cards:
		var card = run.cards[uid]
		var tile = shop_panel._tile(tiles,uid,card.item_id,card.mod,"",Vector2(62,66),true)
		tile.focus_mode = Control.FOCUS_NONE
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.tooltip_text = run.name_of(card.item_id)
	if not run.charms.is_empty():
		board.line("Move a Charm to the front" if run.charms.size()>1 else "Charm")
		var charms = board.grid()
		for i in run.charms.size():
			var id: String = run.charms[i].item_id
			board.action(run.name_of(id),_tour_charm.bind(i+1),i==0,charms,Board.Art.slot(id,"icon"))

func _pit_pins() -> void:
	pins_view.make_tile = shop_panel._tile
	var lists := _managed_pins()
	pins_view.open(lists[0],lists[1],"Select a pin, then Move to swap places.",true,false)
	pins_view.closed.connect(_pit, CONNECT_ONE_SHOT)

func _tour_charm(slot: int) -> void:
	run.move_charm(slot,1)
	_pit()

func _tour_continue() -> void:
	state = "shop"
	_start_next_match()

func _routes() -> void:
	state = "routes"
	_checkpoint("routes")
	var board = Board.show_on(self, "Checkpoint Cleared", "Choose a route before shopping.")
	Board.tally(board.rows,["Leg","Points","Cash"],[tour.leg,Tour.points(tour),"$%d"%run.money])
	board.routes(Tour.offers(tour,Tour.power(run,_catalogue),func(rules,card): return Tour.worth(run,_catalogue,rules,card)),_choose_route)

func _choose_route(card: Dictionary) -> void:
	destination = card
	destination.toll = 0
	destination.erase("locked_x")
	destination.erase("calls")
	_tour_shop_setup()
	shop.open_visit(run,int(card.leg))
	if int(tour.route)==2: shop.guarantee_rare(run)
	state = "shop"
	_checkpoint("shop")
	shop_panel.show()
	_refresh_shop()
	shop_panel.continue_button.grab_focus()
	_update_status()

func _tour_result() -> void:
	state = "division_over"
	score_panel.hide()
	next_rack.hide()
	Tour.record(career,tour)
	var records: Dictionary = career.endless
	if int(records.get("last_seed",-1))!=int(tour.seed):
		for key in tour.totals: career.totals[key] = int(career.totals.get(key,0))+int(tour.totals[key])
		records.last_seed = tour.seed
	_save_career()
	if save_store!=null: save_store.clear("endless")
	var board = Board.show_on(self, "Tour’s End", "Leg %d · %s · %s"%[tour.leg,String(tour.league).capitalize(),division.current().name])
	Board.tally(board.rows,["Score","Target","Points"],[Tour.compact(division.match_score),Tour.compact(division.target()),Tour.points(tour)])
	Board.tally(board.rows,["Cleared","Best Frame","Best Target"],[tour.leg-1,Tour.compact(tour.best),Tour.compact(tour.highest)])
	board.line("Routes Taken")
	Board.tally(board.rows,Tour.Routes,tour.routes)
	board.line(", ".join(tour.visited).capitalize())
	Board.tally(board.rows,["Best Leg","Medal"],[records.leg,records.get("medal","—")])
	attempt_finished.emit("lost") # TOP10-TOUR: its end asks for initials on the way out
	board.action("Clubhouse",func(): menu_requested.emit())

func _tour_intro() -> void:
	state = "plaque"
	_checkpoint("plaque")
	var board = Board.show_on(self, "Checkpoint", "Leg %d · %s League"%[tour.leg,String(tour.league).capitalize()])
	Board.tally(board.rows,["Target","Frames"],[Tour.compact(division.target()),division.frames_per_match()])
	Board.seals(board.rows,tour,true)
	for id in tour.rules:
		if id not in career.endless.get_or_add("seen",[]): career.endless.seen.append(id)
		if id not in tour.seen: tour.seen.append(id)
	_save_career()
	board.action("Bowl",func():
		state = "aim"
		_checkpoint("aim")
		_update_status())

func _world_result() -> void:
	state = "division_over"
	_update_status()
	var sheet = Board.show_on(self, "Around The World", world.medal() + " · Board Closed")
	Board.tally(sheet.rows, ["Throws","Best","Streak","Bull Tries"], [world.trace.length(),world.best,world.longest,world.closing_attempts])
	var dial := Dial.new()
	dial.dial_only = true
	dial.game = world
	dial.custom_minimum_size.y = 188
	sheet.rows.add_child(dial)
	# Owner, 2026-12-22: "Dart should stay on the bullseye for the end screen."
	dial.dart_stays = true
	if world_hit: _world_dart(dial) # the inner bull closes the board
	else: dial.throw_dart(22, true) # a closed board reopened: the dart is already there
	# Owner, 2026-12-21: puzzle buttons are standardized. The pair sits on the
	# bottom action row, equal halves, as Retry and Next after a puzzle try.
	# Owner, 2026-12-22: "Change “puzzle select” to “Return”".
	var row := HBoxContainer.new()
	row.name = "WorldActions"
	row.add_theme_constant_override("separation", 12)
	sheet.add_child(row)
	attempt_finished.emit("won") # TOP10-PROMPT: its end asks for initials on the way out
	for pair in [["Play Again", world_again.emit], ["Return", world_left.emit]]:
		var button := Button.new()
		button.text = pair[0]
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(pair[1])
		row.add_child(button)
	var place := func():
		var wide: bool = sheet.size.x > sheet.size.y
		var width: float = 520.0 if wide else sheet.size.x - 24.0
		row.position = Vector2((sheet.size.x - width) / 2.0, sheet.size.y - 12.0 - NEXT_RACK_HEIGHT)
		row.size = Vector2(width, NEXT_RACK_HEIGHT)
	sheet.resized.connect(place)
	place.call_deferred()
	row.get_child(0).grab_focus.call_deferred()

## ASTRA-WORLD-3: a dart into the number just cleared, with its sound.
func _world_dart(board: Dial) -> void:
	var reduced := bool(settings.get("reduced_motion", false))
	board.throw_dart(world_hit, reduced)
	world_hit = 0
	world_darts += 1
	if motion != null and motion.sound != null: motion.sound.cue("world.dart", WORLD_DART, 2)

