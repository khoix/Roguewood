extends ColorRect
## W20-17: the Top 10 and run codes (Astra's feature, rebuilt to the style rule), as a page
## of the Clubhouse (`in_club`; TOP10-TAB, owner, 2026-12-23: "a tab on the clubhouse page")
## and as a sheet: a League result's run code, the end of a run, and the Clubhouse menu's
## Try Seed, where a friend's code is pasted (owner, 2026-12-23: "The score board doesn't
## need to be a hub for trying a seed").
## Three boards behind tabs (score_service.gd): the best League runs, each a run code to
## copy or try, the furthest Endless Tours (TOP10-TOUR) and the shortest circuits. The ten
## are two columns of five in landscape, one in portrait.
## TOP10-LOCAL (owner, 2026-12-24: "the top 10 can be local when the server is unavailable"):
## with no server (the GitHub preview), or one that does not answer, the boards are this
## device's own (device_scores.gd), and the page and the prompt say so.
## TOP10-TOKEN (W21-6): a shared board takes only a run it knows of, whose entry carries its
## `pass` (run_pass.gd). A run without one, or one that is refused, is kept on the device.
## TOP10-LATER (W21-7): a run the shared board knows of, which ends while it does not answer,
## is saved on the device's and posted when the board is back (unsent_scores.gd).
## TOP10-PROMPT (owner, 2026-12-23): a score is not posted from a button to be found.
## `offer` asks for three initials, on letter wheels, when a League run, a Tour or a circuit
## ends and its score makes the ten.
signal try_requested(context: Dictionary)
signal posted ## the server, or this device, has the score
signal closed
const RunCode = preload("res://src/rules/run_code.gd")
const Scores = preload("res://src/platform/score_service.gd")
const DeviceScores = preload("res://src/persistence/device_scores.gd")
const RunPass = preload("res://src/platform/run_pass.gd")
const Unsent = preload("res://src/platform/unsent_scores.gd")
const Clip = preload("res://src/platform/clip.gd")
const Wheel = preload("res://src/presentation/letter_wheel.gd")
const Sheet = preload("res://src/presentation/endless_board.gd")
const Score = preload("res://src/presentation/score_panel.gd")
const Club = preload("res://src/clubhouse/clubhouse.gd")
const ClubArt = preload("res://src/clubhouse/clubhouse_art.gd")
const Art = preload("res://src/presentation/item_assets.gd")
const Sets = preload("res://src/rules/content_set.gd")
const Ui = preload("res://src/presentation/house_ui_theme.gd")
const ROW := 48.0
const MIDDLE := 420.0 # the posted score and its button, in landscape
const OFFLINE := "The board is out of reach."
const PATIENCE := 3000 # ms a run's end waits for the board, when it has not answered yet
const NAMES := {"league": "Top 10", "endless": "Endless Tour", "world": "Around The World"} # a posted score's board
const POSTING := {"league": "Posting shows everyone your initials, score and run.", "endless": "Posting shows your initials, leg, points and kit.", "world": "Posting shows everyone your initials and throws."}
const POSTING_HERE := "Saving keeps your score on this device."
const UNKNOWN_HERE := "The shared board could not confirm this run. Saving keeps your score on this device."
const LATER := "The shared board is out of reach. Your score is saved here now, and posted when the board is back."
const SAVED_FOR_LATER := "Saved. It will be posted when the shared board is back."
const KEPT_HERE := "These scores are kept on this device."
const OFFLINE_HERE := "The shared board is out of reach. These scores are kept on this device."
var in_club := false # the Clubhouse's page: no scrim, frame, title or Back, and it keeps no focus
var settings := {} # the shell's throw settings: the last initials are kept in them
var scores: Scores
var device: DeviceScores # this device's boards, set by the shell
var passes: RunPass # the runs' tokens, set by the shell
var unsent: Unsent # the scores still to be posted, set by the shell
var clip: Clip
var card: PanelContainer
var title: Label
var tabs := {} # board -> its tab
var rows: GridContainer
var scroll: ScrollContainer
var score_plate: Label
var points_text: Label # a Tour's points, under its leg
var place_text: Label
var wheels: Array = []
var post_button: Button
var note: Label
var code_text: Label
var paste_button: Button
var copy_button: Button
var try_button: Button
var close_button: Button
var board := "league"
var _ahead: Scores # asks for the board as a run ends, with the sheet still closed
var _standing := {} # its answer
var _prompting := false
var _here := false # what is asked about goes on this device's board
var _page_note := "" # the page's own line, back when a passing one is done
var _entry := {} # the finished run or circuit it was opened from
var _posted := false
var _later := false # and is posted when the shared board answers
var _context := {} # the start on the ticket
var _head: BoxContainer
var _heading: Control
var _columns: BoxContainer
var _tab_track: Control
var _board_box: Control
var _post_box: Control
var _drums: Control
var _score_caption: Label
var _ticket: PanelContainer
var _ticket_head: HBoxContainer
var _ticket_icon: TextureRect
var _ticket_kit: Label
var _ticket_seed: Label
var _ticket_hint: Label
var _actions: Control
var _lead: Control # the space over the posted score in landscape; _gap, under it
var _gap: Control
var _last_focus: Control

func _ready() -> void:
	name = "TopTen"
	color = Ui.SCRIM
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	scores = Scores.new()
	scores.passes = passes
	add_child(scores)
	scores.answered.connect(_answered)
	_ahead = Scores.new()
	add_child(_ahead)
	_ahead.answered.connect(func(answer): _standing = answer)
	clip = Clip.new()
	add_child(clip)
	clip.copied.connect(_copied)
	clip.pasted.connect(_pasted)
	card = PanelContainer.new()
	add_child(card)
	var body := _box(card, true, 8)
	_head = _box(body, true, 8)
	var heading := Sheet.strip(_head)
	_heading = heading
	heading.alignment = BoxContainer.ALIGNMENT_CENTER
	Sheet.icon(heading, Sheet.TARGET, 32)
	title = Sheet.ink(heading, "Top 10", 29, Ui.BRASS, false)
	_tab_track = PanelContainer.new()
	_tab_track.name = "ScoreTabs"
	var track := ClubArt.panel_style(Color("0b1519"), Color("2f474f"), 1)
	track.set_corner_radius_all(10)
	track.set_content_margin_all(4)
	_tab_track.add_theme_stylebox_override("panel", track)
	_tab_track.size_flags_horizontal = SIZE_EXPAND_FILL
	_head.add_child(_tab_track)
	var tab_row := Sheet.strip(_tab_track)
	var group := ButtonGroup.new()
	for tab in [["league", "Leagues"], ["endless", "Endless Tour"], ["world", "Around The World"]]:
		var button := _button(tab_row, tab[1], "Tab_" + tab[0], _show_board.bind(tab[0]))
		button.toggle_mode = true
		button.button_group = group
		Club.segment_style(button)
		button.custom_minimum_size.y = 46
		tabs[tab[0]] = button
	_columns = _box(body, true, 8)
	_columns.size_flags_vertical = SIZE_EXPAND_FILL
	_board_box = PanelContainer.new()
	_board_box.add_theme_stylebox_override("panel", Score.inset_style(8))
	_board_box.size_flags_vertical = SIZE_EXPAND_FILL
	_board_box.size_flags_horizontal = SIZE_EXPAND_FILL
	_columns.add_child(_board_box)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	_board_box.add_child(scroll)
	rows = GridContainer.new()
	rows.size_flags_horizontal = SIZE_EXPAND_FILL
	rows.size_flags_vertical = SIZE_EXPAND_FILL # a tall phone's ten places share the height
	rows.add_theme_constant_override("v_separation", 4)
	rows.add_theme_constant_override("h_separation", 8)
	scroll.add_child(rows)
	var side := _box(_columns, true, 8)
	side.size_flags_horizontal = SIZE_EXPAND_FILL
	_lead = Control.new()
	side.add_child(_lead)
	_build_post(side)
	note = Sheet.ink(side, "", 18, Ui.SEA_GLASS)
	note.name = "ScoresNote"
	note.custom_minimum_size.y = 26
	note.hide()
	_build_ticket(side)
	_gap = Control.new() # in landscape the buttons sit at the foot of the sheet
	_gap.size_flags_vertical = SIZE_EXPAND_FILL
	side.add_child(_gap)
	_actions = _box(side, false, 8)
	paste_button = _button(_actions, "Paste Code", "PasteCode", clip.paste)
	copy_button = _button(_actions, "Copy Code", "CopyCode", clip.copy)
	try_button = _button(_actions, "Try Seed", "TrySeed", _try)
	clip.copy_button = copy_button
	clip.paste_button = paste_button
	close_button = _button(side, "Back", "ScoresBack", close)
	resized.connect(_place)
	card.minimum_size_changed.connect(_place)
	if in_club:
		color = Color.TRANSPARENT
		mouse_filter = MOUSE_FILTER_PASS
		size_flags_vertical = SIZE_EXPAND_FILL
		size_flags_horizontal = SIZE_EXPAND_FILL
		_heading.hide()
		_gap.hide()
		close_button.hide()
		scroll.custom_minimum_size.y = 3 * ROW # a shorter window scrolls the page
		_tab_track.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		for tab in tabs.values():
			Club.tab_style(tab)
			tab.size_flags_horizontal = SIZE_SHRINK_CENTER
		(tabs.league.get_parent() as BoxContainer).alignment = BoxContainer.ALIGNMENT_CENTER
	else: get_viewport().gui_focus_changed.connect(_keep_focus)
	hide()

func _box(parent: Node, vertical: bool, gap: int) -> BoxContainer:
	var box := BoxContainer.new()
	box.vertical = vertical
	box.add_theme_constant_override("separation", gap)
	parent.add_child(box)
	return box

func _button(parent: Node, text: String, node_name: String, action: Callable) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text
	button.size_flags_horizontal = SIZE_EXPAND_FILL
	button.custom_minimum_size.y = 54
	button.add_theme_font_size_override("font_size", 19)
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _build_post(parent: Node) -> void:
	_post_box = PanelContainer.new()
	_post_box.name = "PostScore"
	_post_box.add_theme_stylebox_override("panel", Score.inset_style(8))
	parent.add_child(_post_box)
	var row := _box(_post_box, true, 14)
	var mine := _box(row, true, 4)
	mine.alignment = BoxContainer.ALIGNMENT_CENTER
	mine.size_flags_horizontal = SIZE_EXPAND_FILL
	_score_caption = Sheet.ink(mine, "", 16, Ui.SEA_GLASS, false)
	Sheet.plate(mine, "0")
	score_plate = mine.get_child(1).get_child(0)
	score_plate.add_theme_font_size_override("font_size", 44)
	points_text = Sheet.ink(mine, "", 24, Ui.BRASS, false)
	points_text.name = "TourPoints"
	place_text = Sheet.ink(mine, "", 20, Ui.IVORY, false)
	place_text.name = "ScorePlace"
	var drums := _box(row, false, 8)
	drums.alignment = BoxContainer.ALIGNMENT_CENTER
	_drums = drums
	for i in 3:
		var wheel := Wheel.new()
		wheel.name = "Initial%d" % (i + 1)
		wheel.custom_minimum_size = Wheel.BIG
		drums.add_child(wheel)
		wheels.append(wheel)
		wheel.changed.connect(func():
			if _prompting and not _posted and not post_button.disabled: _say(_posting_note())) # a refusal was for the old ones
		wheel.typed_letter.connect(func(): (wheels[i + 1] if i < 2 else post_button).grab_focus())
	post_button = _button(row, "Post Score", "PostButton", _post)

## The run on a paper slip: its League, kit and seed in words, the code under them.
func _build_ticket(parent: Node) -> void:
	_ticket = PanelContainer.new()
	_ticket.name = "RunTicket"
	_ticket.add_theme_stylebox_override("panel", Ui.frame("slip", 14, 10))
	parent.add_child(_ticket)
	var stack := _box(_ticket, true, 4)
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	_ticket_hint = Sheet.ink(stack, "", 18, Ui.INK)
	_ticket_head = Sheet.strip(stack)
	_ticket_head.add_theme_constant_override("separation", 10)
	Sheet.icon(_ticket_head, Sheet.TARGET, 48)
	_ticket_icon = _ticket_head.get_child(0)
	var words := _box(_ticket_head, true, 0)
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	_ticket_kit = Sheet.ink(words, "", 20, Ui.INK)
	_ticket_seed = Sheet.ink(words, "", 18, Color(Ui.INK, 0.8))
	for label in [_ticket_kit, _ticket_seed]: label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	code_text = Sheet.ink(stack, "", 15, Color(Ui.INK, 0.8))
	code_text.name = "RunCode"
	code_text.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY

static func _board_of(entry: Dictionary) -> String:
	return "world" if entry.has("trace") else ("endless" if entry.has("leg") else "league")

## Tour Points from the halves they are kept in: "13", or "13.5".
static func _points(row: Dictionary) -> String:
	return ("%d" if int(row.half_points) % 2 == 0 else "%.1f") % (0.5 * int(row.half_points))

## A run, Tour or circuit is over: asks what is on its board now, so its end need not wait.
func look_ahead(entry: Dictionary) -> void:
	_standing = {}
	if Scores.available() and _known(entry): _ahead.fetch(_board_of(entry))

## Whether the shared board, if there is one, can take this run.
static func _known(entry: Dictionary) -> bool:
	return Scores.shared() and RunPass.usable(entry.get("pass"))

## The end of a League run (RunCode.completed), a Tour (EndlessRun.completed) or a circuit
## ({trace}), after `look_ahead`:
## asks for initials when it makes the ten, and returns when the player has posted or
## skipped. At once when there is nothing to ask: a score the board would not keep. With no
## shared board, none that answers or one that does not know the run, it is this device's
## board that is asked. A run the shared board knows of is asked about whenever that board
## does not answer: its place there is not known yet.
## `may`: the score is kept until it is settled (CASE-SCORE); asked again once the board has
## answered, as the player may have moved on by then. True when the score is settled: asked
## about, or not one to ask about; false when it can be asked about later.
func offer(entry: Dictionary, may := Callable()) -> bool:
	if entry.is_empty(): return true
	if not Scores.available(): return false
	var later := false
	if _known(entry):
		if _standing.get("state", "") != "ok":
			if not _ahead.waiting(): look_ahead(entry) # not asked yet, or no answer: once more
			var until := Time.get_ticks_msec() + PATIENCE
			while _standing.is_empty() and Time.get_ticks_msec() < until: await get_tree().process_frame
		_ahead.cancel()
		later = _standing.get("state", "") != "ok"
	if _standing.get("state", "") != "ok": _standing = device.read(_board_of(entry))
	var place := Scores.place_for(_standing, Scores.ranked_by(entry), int(entry.get("half_points", 0)))
	var here: bool = _standing.get("device", false)
	_standing = {}
	if place == 0 and not (later and Scores.ranked_by(entry) > 0): return true
	if may.is_valid() and not may.call(): return false
	open(_board_of(entry), entry, place, here, later)
	await closed
	return true

## Opens on `on` ("league", "endless" or "world"). `entry`: the finished run, Tour or circuit
## it is opened for, {} in the Clubhouse and for its Try Seed; place: the end's prompt
## (`offer`), the place it would take; here: on this device's board; later: and to be posted.
func open(on: String = "league", entry: Dictionary = {}, place := 0, here := false, later := false) -> void:
	_prompting = place > 0 or later
	_here = here
	_later = later
	_entry = entry
	_posted = false
	_context = {}
	theme = Ui.build()
	card.add_theme_stylebox_override("panel", StyleBoxEmpty.new() if in_club else Ui.frame("panel", 18, 14))
	_ticket.add_theme_stylebox_override("panel", Ui.frame("slip", 14, 10))
	title.text = "You Made The Top 10!" if _prompting else ("Try Seed" if entry.is_empty() else "Run Code")
	close_button.text = "Skip" if _prompting else "Back"
	_tab_track.visible = in_club
	_board_box.visible = in_club
	_post_box.visible = _prompting
	if _prompting:
		for part in [_drums, post_button]: part.show()
		if place == 0: title.text = "Save Your Score"
		_offer_place(place)
		_score_caption.text = {"league": "Your Score", "endless": "You Reached", "world": "Your Throws"}[on]
		score_plate.text = ("Leg %d" if on == "endless" else "%d") % Scores.ranked_by(entry)
		points_text.visible = on == "endless"
		if on == "endless": points_text.text = _points(entry) + (" Tour Point" if int(entry.half_points) == 2 else " Tour Points")
		var kept := str(settings.get("initials", ""))
		if kept.length() != 3 or not RunCode.chars(kept, RunCode.LETTERS): kept = "AAA"
		for i in 3:
			wheels[i].reduced = bool(settings.get("reduced_motion", false))
			wheels[i].letter = kept[i]
			wheels[i].turn(0)
	show()
	tabs[on].set_pressed_no_signal(true)
	_show_board(on)
	_place()
	if in_club: return
	move_to_front()
	(wheels[0] if _prompting else (paste_button if entry.is_empty() else copy_button)).grab_focus()

func _show_board(on: String) -> void:
	board = on
	var codes := on == "league" and not _prompting
	_ticket.visible = codes
	copy_button.visible = codes and (in_club or not _entry.is_empty())
	paste_button.visible = codes and not copy_button.visible
	try_button.visible = codes and _entry.is_empty()
	if codes: _put_on_ticket(_entry)
	_fill([], 0, false)
	_page_note = ""
	if not _board_box.visible:
		post_button.disabled = false
		_say(_posting_note() if _prompting else "")
		return
	_say("")
	if Scores.shared(): scores.fetch(board)
	else: _show_device(KEPT_HERE)

## This device's own ten, under a line that says so.
func _show_device(words: String) -> void:
	_page_note = words
	_fill(device.read(board).rows)
	_say("")

## A score that waited is settled: the page's board again, under these words.
func told(words: String) -> void:
	_show_board(board)
	_page_note = words
	_say("")

func _still_to_post() -> String:
	var waiting := unsent.count(board) if unsent != null else 0
	return "" if waiting == 0 else (" One score is still to be posted." if waiting == 1 else " %d scores are still to be posted." % waiting)

func _posting_note() -> String:
	if not _here: return POSTING[board]
	if _later: return LATER
	return UNKNOWN_HERE if Scores.shared() and not _known(_entry) else POSTING_HERE

func _offer_place(place: int) -> void:
	place_text.visible = place > 0
	place_text.text = ("Number %d On This Device" if _here else "Number %d On The Board") % place
	post_button.text = "Save Score" if _here else "Post Score"

func close() -> void:
	scores.cancel()
	hide()
	_prompting = false
	closed.emit()

## A line over the slip and the buttons, which takes no room when there is nothing to say.
func _say(text: String) -> void:
	note.text = _page_note if text.is_empty() else text
	note.visible = not note.text.is_empty()

## The button itself answers a copy, so nothing moves under the finger.
func _copied(done: bool) -> void:
	if not done:
		_say("This device refused the copy.")
		return
	copy_button.text = "Copied"
	get_tree().create_timer(2.0).timeout.connect(func(): copy_button.text = "Copy Code")

func initials() -> String:
	return "".join(wheels.map(func(wheel): return wheel.letter))

func row_buttons() -> Array:
	var found := rows.get_children().filter(func(row): return row is Button and not row.is_queued_for_deletion())
	found.sort_custom(func(a, b): return a.get_meta("place") < b.get_meta("place"))
	return found

## The start on the ticket, or the ticket's own words when there is none.
func _put_on_ticket(context: Dictionary) -> void:
	_context = context
	var blank := context.is_empty()
	copy_button.disabled = blank
	try_button.disabled = blank
	_ticket_head.visible = not blank
	code_text.visible = not blank
	_ticket_hint.visible = blank
	_ticket_hint.text = "Choose a run to copy its code or try its seed." if in_club else "Paste a code a friend sent you to play the same start: League, kit, cards and shop."
	code_text.text = "" if blank else RunCode.format_code(context)
	clip.text = code_text.text
	if blank: return
	var kit := Sets.find_kit(context.kit, context.league)
	_ticket_icon.texture = Art.slot(context.kit, "icon")
	_ticket_icon.visible = _ticket_icon.texture != null
	_ticket_kit.text = "%s League · %s" % [String(context.league).capitalize(), kit.get("name", "")]
	_ticket_seed.text = "Seed %d" % int(context.seed)

func _build_note(context: Dictionary) -> String:
	return "" if RunCode.same_build(context) else "Made on another version: Some cards may differ."

func _pasted(text: String) -> void:
	if not visible or not paste_button.visible: return
	var found := RunCode.parse(text)
	_put_on_ticket(found)
	if not found.is_empty():
		_say(_build_note(found))
		try_button.grab_focus()
	else: _say("Copy a run code first, then paste it here." if text.strip_edges().is_empty() else RunCode.problem(text))

func _try() -> void:
	if _context.is_empty() or not _entry.is_empty(): return
	var context := _context
	close()
	try_requested.emit(context)

func _post() -> void:
	if not _prompting or _posted: return
	settings["initials"] = initials()
	post_button.disabled = true
	if _here:
		_answered(_save_here())
		return
	_say("Posting…")
	scores.post(board, _entry, initials())

## On this device's board, and among those to be posted when the shared one is back.
func _save_here() -> Dictionary:
	if _later and not unsent.add(board, _entry, initials()):
		return {"state": "unsaved", "board": board, "posted": true}
	var kept := _entry.duplicate()
	kept.erase("pass")
	return device.post(board, kept, initials())

## The shared board will not have this run: this device's may.
func _refused() -> void:
	_entry["pass"].token = ""
	_here = true
	var place := Scores.place_for(device.read(board), Scores.ranked_by(_entry), int(_entry.get("half_points", 0)))
	_offer_place(place)
	for part in [_drums, post_button]: part.visible = place > 0
	_say(_posting_note() if place > 0 else "The shared board could not confirm this run.")
	if place > 0: return
	title.text = "Not Posted"
	close_button.text = "Continue"
	close_button.grab_focus()

func _answered(answer: Dictionary) -> void:
	if not visible or answer.board != board: return
	post_button.disabled = _posted
	if answer.state != "ok" and not answer.posted:
		if device.read(board).rows.is_empty(): _say(OFFLINE)
		else: _show_device(OFFLINE_HERE + _still_to_post())
		return
	if answer.state == "offline" and not _here: # it stopped answering with the prompt open
		_here = true
		_later = true
		answer = _save_here()
	if answer.state in ["expired", "refused"]:
		_refused()
		return
	if answer.state != "ok":
		var refused: String = {"blocked": "Choose different initials.", "busy": "Too many posts right now. Try again in a minute.",
			"unsaved": "This device could not keep your score. Try again."}[answer.state]
		_say(refused)
		return
	_fill(answer.rows, int(answer.rank))
	if answer.posted:
		_posted = true
		posted.emit()
		_show_placed()
		post_button.disabled = true
		if _later: _say(SAVED_FOR_LATER)
		else: _say(("You placed number %d on this device." if _here else "You placed number %d.") % answer.rank if answer.rank > 0 else "Posted. The Top 10 is still ahead of you.")
	else: _say("")

## The prompt has done its part: the board with the run on it, its score beside it, and
## one way on.
func _show_placed() -> void:
	title.text = NAMES[board]
	for part in [_drums, post_button, place_text]: part.hide()
	_board_box.show()
	close_button.text = "Continue"
	close_button.grab_focus()
	_place()

## Ten places: a row for each run, and the open ones named so once the board has answered.
func _fill(found: Array, mine := 0, answered := true) -> void:
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	scroll.scroll_vertical = 0
	var by_place := {}
	for row in found: by_place[int(row.place)] = row
	for place in range(1, Scores.PLACES + 1):
		if by_place.has(place): _add_row(place, by_place[place], place == mine)
		else: _add_open(place, "Open" if answered else "")
	for i in rows.get_child_count():
		rows.get_child(i).set_meta("place", i + 1)
		rows.get_child(i).size_flags_vertical = SIZE_EXPAND_FILL
		rows.get_child(i).size_flags_horizontal = SIZE_EXPAND_FILL
	rows.columns = 1
	if in_club: _place()
	if mine > 0 and by_place.has(mine): scroll.ensure_control_visible.call_deferred(rows.get_child(mine - 1))

func _row_style(fill: Color, edge: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 6
	style.content_margin_right = 10
	return style

func _add_open(place: int, words: String) -> void:
	var panel := PanelContainer.new()
	panel.custom_minimum_size.y = ROW
	panel.add_theme_stylebox_override("panel", _row_style(Color(1, 1, 1, 0.02), Color(Ui.IVORY, 0.08)))
	rows.add_child(panel)
	var line := Sheet.strip(panel)
	_place_label(line, place, Color(Ui.IVORY, 0.35))
	Sheet.ink(line, words, 17, Color(Ui.IVORY, 0.35), false)

func _place_label(line: Control, place: int, ink: Color) -> void:
	var label := Sheet.ink(line, str(place), 22, ink, false)
	label.custom_minimum_size.x = 34

func _add_row(place: int, row: Dictionary, mine: bool) -> void:
	var league := board == "league"
	var button := Button.new()
	button.name = "Place%d" % place
	button.custom_minimum_size.y = ROW
	match board:
		"league": button.accessibility_name = "Place %d. %s. %d Points. %s League. Seed %d." % [place, row.initials, int(row.score), String(row.league).capitalize(), int(row.seed)]
		"endless": button.accessibility_name = "Place %d. %s. Leg %d. %s Tour Points. %s." % [place, row.initials, int(row.leg), _points(row), Sets.find_kit(row.kit, "house").get("name", "")]
		"world": button.accessibility_name = "Place %d. %s. %d Throws." % [place, row.initials, int(row.throws)]
	var fill := Color("244047") if mine else Color("16242b")
	button.add_theme_stylebox_override("normal", _row_style(fill, Ui.BRASS if mine else Color("2f474f")))
	button.add_theme_stylebox_override("hover", _row_style(Color("1d3038"), Color(Ui.BRASS, 0.55)))
	for key in ["pressed", "hover_pressed"]: button.add_theme_stylebox_override(key, _row_style(Color("244047"), Ui.BRASS))
	if league and _entry.is_empty():
		button.toggle_mode = true
		button.button_group = rows.get_meta("group") if rows.has_meta("group") and place > 1 else _new_group()
		button.pressed.connect(func():
			_put_on_ticket(row)
			_say(_build_note(row)))
	else: # nothing to choose: a Tour and a circuit have no code, and a result keeps its own
		button.focus_mode = FOCUS_NONE
		button.mouse_filter = MOUSE_FILTER_PASS
	rows.add_child(button)
	var line := Sheet.strip(button)
	line.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	line.offset_left = 6
	line.offset_right = -10
	line.add_theme_constant_override("separation", 10)
	_place_label(line, place, Ui.BRASS if place <= 3 else Ui.SEA_GLASS)
	Sheet.ink(line, row.initials, 24, Ui.IVORY, false).custom_minimum_size.x = 54
	if league: Sheet.league_pill(line, row.league)
	elif board == "endless": Sheet.icon(line, Art.slot(row.kit, "icon"), 34)
	line.add_spacer(false)
	match board:
		"league": Sheet.ink(line, str(int(row.score)), 22, Ui.BRASS, false)
		"endless":
			Sheet.ink(line, "Leg %d" % int(row.leg), 22, Ui.BRASS, false)
			var points := Sheet.ink(line, _points(row) + (" Pt" if int(row.half_points) == 2 else " Pts"), 18, Ui.SEA_GLASS, false)
			points.custom_minimum_size.x = 84 # the legs line up
			points.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		"world": Sheet.ink(line, "%d Throws" % int(row.throws), 22, Ui.BRASS, false)
	for part in line.find_children("*", "Control", true, false) + [line]: part.mouse_filter = MOUSE_FILTER_IGNORE

func _new_group() -> ButtonGroup:
	var group := ButtonGroup.new()
	rows.set_meta("group", group)
	return group

func _place() -> void:
	if not visible: return
	if in_club:
		_split(get_viewport_rect().size.x > get_viewport_rect().size.y)
		custom_minimum_size.y = card.get_combined_minimum_size().y
		card.size = Vector2(minf(size.x, 1140.0 if _board_box.visible else 620.0), size.y)
		card.position = Vector2(roundf((size.x - card.size.x) / 2.0), 0.0)
		return
	var wide := size.x > size.y
	var placed := wide and _prompting and _posted
	var room := size - Vector2(16, 20)
	var width := minf(room.x, (1140.0 if _board_box.visible else 560.0) if wide else 620.0)
	_place_posted(placed, room.y)
	var least := card.get_combined_minimum_size()
	card.size = Vector2(width, room.y if _board_box.visible and not placed else minf(room.y, least.y))
	card.position = ((size - card.size) / 2.0).round()

## Owner, 2026-12-23, a posted score in landscape: the ten in two columns of five, the
## score under them, midway to the button, and all three centred.
func _place_posted(on: bool, room: float) -> void:
	_split(on)
	_lead.visible = on
	_actions.visible = not on
	for space in [_lead, _gap]: space.custom_minimum_size.y = 12.0 if on else 0.0
	for part in [_post_box, close_button]:
		part.custom_minimum_size.x = MIDDLE if on else 0.0
		part.size_flags_horizontal = SIZE_SHRINK_CENTER if on else SIZE_EXPAND_FILL
	# A scroll box asks for no height of its own: here it asks for all five rows' if they fit.
	var others := card.get_combined_minimum_size().y - scroll.custom_minimum_size.y
	scroll.custom_minimum_size.y = minf(rows.get_combined_minimum_size().y, room - others) if on else 0.0

## The ten in two columns of five, or in one.
func _split(on: bool) -> void:
	var columns := 2 if on else 1
	if rows.columns != columns:
		rows.columns = columns
		var places := rows.get_children()
		places.sort_custom(func(a, b): return a.get_meta("place") < b.get_meta("place"))
		var half := places.size() / 2
		for i in places.size(): # the grid fills across: 1, 6, 2, 7
			rows.move_child(places[(i / 2 + (i % 2) * half) if on else i], i)

## The sheet keeps the focus while it is open.
func _keep_focus(control: Control) -> void:
	if not visible: return
	if is_ancestor_of(control): _last_focus = control
	elif _last_focus != null and is_instance_valid(_last_focus) and _last_focus.is_visible_in_tree(): _last_focus.grab_focus.call_deferred()
	else: close_button.grab_focus.call_deferred()

func _input(event: InputEvent) -> void:
	if visible and not in_club and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
