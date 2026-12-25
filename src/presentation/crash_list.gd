extends VBoxContainer
## CRASH-1 (W21-1): the Crash Record's page, from About (ABOUT-2; until then on Graphics). The
## newest few endings as slips: what happened, when, where the game was and its figures.
## Copy Record puts all of it, with the errors and settings, on the clipboard.
const Ui = preload("res://src/presentation/house_ui_theme.gd")
const Record = preload("res://src/platform/crash_record.gd")
const SHOWN := 3
const EDGES := {"lost": Color("e7bc70"), "stopped": Color("d9604c"), "view": Color("d9604c"), "background": Color("5f8f88")}
const QUIET := Color("c9d3cf")

var record: Node
var count: Label
var slips: VBoxContainer
var more: Label
var copy_button: Button
var clear_button: Button
var _drawn := "?"

func _init() -> void:
	name = "CrashRecordList"
	add_theme_constant_override("separation", 10)
	var head := HBoxContainer.new()
	add_child(head)
	var heading := _ink(head, "Crash Record", 30, Ui.IVORY)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	count = _pill(head, "", Ui.SEA_GLASS)
	count.name = "CrashCount"
	var hint := _ink(self, "Always on. It notes where the game was if it ends without warning, and stays on this device. Copy it to send it.", 18, QUIET)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	slips = VBoxContainer.new()
	slips.name = "CrashSlips"
	slips.add_theme_constant_override("separation", 8)
	add_child(slips)
	more = _ink(self, "", 16, QUIET)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	copy_button = _button(row, "Copy Record", "GraphicsCopyCrashes", 180)
	copy_button.pressed.connect(func():
		DisplayServer.clipboard_set(record.text())
		copy_button.text = "Copied")
	clear_button = _button(row, "Clear", "GraphicsClearCrashes", 140)
	clear_button.pressed.connect(func():
		record.clear()
		refresh())

func refresh() -> void:
	copy_button.text = "Copy Record"
	var entries: Array = record.entries
	var key := "%d %s" % [entries.size(), entries.back().id if not entries.is_empty() else ""]
	if key == _drawn: return
	_drawn = key
	for slip in slips.get_children():
		slips.remove_child(slip)
		slip.queue_free()
	var found: int = record.crashes().size()
	count.text = "No Crashes" if found == 0 else "%d Crash%s" % [found, "" if found == 1 else "es"]
	for i in range(entries.size() - 1, maxi(-1, entries.size() - 1 - SHOWN), -1): _slip(entries[i])
	more.visible = entries.size() > SHOWN
	more.text = "%d Earlier, in the copy." % (entries.size() - SHOWN)
	clear_button.disabled = entries.is_empty()

func _slip(entry: Dictionary) -> void:
	var game: Dictionary = entry.game
	var edge: Color = EDGES[entry.kind]
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.05, 0.07, 0.7)
	style.border_color = edge
	style.border_width_left = 5
	style.set_corner_radius_all(6)
	style.set_content_margin_all(10)
	style.content_margin_left = 16
	panel.add_theme_stylebox_override("panel", style)
	slips.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	_ink(head, Record.TITLES[entry.kind], 20, edge.lightened(0.25)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ink(head, _when(String(entry.page.get("at", ""))), 16, QUIET)
	for line in [[Record.MEANINGS[entry.kind], QUIET], [String(game.get("where", "Loading the Game")), Ui.IVORY]]:
		_ink(box, line[0], 16, line[1]).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var figures := HFlowContainer.new()
	figures.add_theme_constant_override("h_separation", 8)
	figures.add_theme_constant_override("v_separation", 6)
	box.add_child(figures)
	if float(game.get("peak", 0.0)) > 0.0: _pill(figures, "GPU %.0f MB · Most %.0f MB" % [float(game.get("vram", 0.0)), float(game.peak)], Ui.SEA_GLASS)
	if game.get("long") is Dictionary: _pill(figures, "Long Frame %d ms" % int(game.long.ms), Ui.BRASS)
	if game.get("error") is Dictionary or not String(entry.page.get("error", "")).is_empty(): _pill(figures, "Error Noted", EDGES.view.lightened(0.2))

## "2026-12-24 14:03:22" as "24 Dec, 14:03".
static func _when(at: String) -> String:
	const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
	if at.length() < 16: return at
	return "%d %s, %s" % [int(at.substr(8, 2)), MONTHS[clampi(int(at.substr(5, 2)), 1, 12) - 1], at.substr(11, 5)]

static func _ink(parent: Control, value: String, pixels: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

static func _pill(parent: Control, value: String, color: Color) -> Label:
	var pill := PanelContainer.new()
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var style := StyleBoxFlat.new()
	style.bg_color = Color(color, 0.12)
	style.border_color = Color(color, 0.7)
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	pill.add_theme_stylebox_override("panel", style)
	parent.add_child(pill)
	return _ink(pill, value, 16, color)

static func _button(parent: Control, label: String, node_name: String, width: float) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = label
	button.custom_minimum_size = Vector2(width, 56)
	parent.add_child(button)
	return button
