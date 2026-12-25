extends VBoxContainer
## ABOUT-1 (owner, 2026-12-10): the Clubhouse menu's About page: this build's
## version details, and a check for a newer one (BuildInfo). Opening the page checks;
## Update Now, once the server has a newer build, reloads into it (the Career and any
## run are saved as they are made; the shell saves the settings first).
## ABOUT-2 (owner, 2026-12-25): the Crash Record and the Performance Log open from here,
## each with its own button; the shell opens them (`record_pressed`) and comes back.
const BuildInfo = preload("res://src/platform/build_info.gd")
const UiTheme = preload("res://src/presentation/house_ui_theme.gd")

signal back_pressed
signal updating
signal record_pressed(page: String) # "crash" or "log": the pages in platform/graphics.gd

## Set by the shell: makes a button the menu's way (parent, label, node name, width).
var make_button: Callable
## {kind: schema version} of the save store, for the Saves row.
var save_versions := {}

var rows: GridContainer
var status: Label
var action: Button
var records: BoxContainer # holds the next two
var crash_entry: Button
var log_entry: Button
var back: Button
var _state := ""

func build() -> void:
	name = "About"
	add_theme_constant_override("separation", 10)
	var heading := Label.new()
	heading.text = "About"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 30)
	add_child(heading)
	rows = GridContainer.new()
	rows.name = "Details"
	rows.columns = 2
	rows.add_theme_constant_override("h_separation", 14)
	rows.add_theme_constant_override("v_separation", 6)
	add_child(rows)
	status = Label.new()
	status.name = "UpdateStatus"
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size.x = 320
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_font_size_override("font_size", 16)
	add_child(status)
	var gap := Control.new() # the buttons' frames and focus ring reach past their rects
	gap.custom_minimum_size.y = 4
	add_child(gap)
	action = make_button.call(self, "Check for Updates", "UpdateAction", 320)
	action.pressed.connect(_on_action)
	records = BoxContainer.new()
	records.name = "Records"
	records.add_theme_constant_override("separation", 10)
	add_child(records)
	crash_entry = make_button.call(records, "Crash Record", "AboutCrashRecord", 320)
	crash_entry.pressed.connect(func(): record_pressed.emit("crash"))
	log_entry = make_button.call(records, "Performance Log", "AboutPerformanceLog", 320)
	log_entry.pressed.connect(func(): record_pressed.emit("log"))
	back = make_button.call(self, "Back", "AboutBack", 320)
	back.pressed.connect(func(): back_pressed.emit())
	set_process(false)

## Fills the details and starts a check.
func open() -> void:
	for child in rows.get_children(): child.free()
	var stamp := BuildInfo.stamp()
	var parsed := BuildInfo.parse(stamp)
	_row("Version", str(parsed.get("commit", stamp)) if not stamp.is_empty() else "Development build")
	if parsed.has("built"): _row("Built", parsed.built)
	_row("Platform", BuildInfo.platform())
	_row("Engine", BuildInfo.engine())
	_row("Graphics", BuildInfo.graphics(), true) # the device's own name ("llvmpipe (LLVM …)")
	if not save_versions.is_empty():
		_row("Saves", "Career v%d · Run v%d" % [int(save_versions.get("career", 0)), int(save_versions.get("attempt", 0))])
	var last := BuildInfo.last_update()
	if not last.is_empty(): _row("Last update", last)
	_state = ""
	if BuildInfo.state() != "unavailable": BuildInfo.check()
	_show(BuildInfo.state())
	set_process(true)
	show()
	(action if action.visible else back).grab_focus()

## The two pages' buttons stand one above the other, or side by side where the screen is
## too short for that (sideways with Larger Text on).
func _fit() -> void:
	records.vertical = get_viewport().get_visible_rect().size.y >= 640.0
	add_theme_constant_override("separation", 10 if records.vertical else 5)

func _large_text_changed() -> void:
	_fit()

func _notification(what: int) -> void: # the page moves between the two menus' sheets
	if what == NOTIFICATION_ENTER_TREE:
		get_viewport().size_changed.connect(_fit)
		_fit()
	elif what == NOTIFICATION_EXIT_TREE:
		get_viewport().size_changed.disconnect(_fit)

## Back from the Crash Record or the Performance Log: the page as it was left, with no
## second check.
func resume(page: String) -> void:
	set_process(true)
	show()
	(crash_entry if page == "crash" else log_entry).grab_focus()

func close() -> void:
	set_process(false)
	hide()

## `device`: the value is the device's own text, shown as it reports it (no initial capital).
func _row(label: String, value: String, device: bool = false) -> void:
	var key := Label.new()
	key.name = label.replace(" ", "") + "Label"
	key.text = label
	key.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	key.add_theme_font_size_override("font_size", 16)
	key.add_theme_color_override("font_color", Color("9aa8a6"))
	rows.add_child(key)
	var shown := Label.new()
	shown.name = label.replace(" ", "")
	shown.text = value
	if device: shown.set_meta("text_case_exempt", true)
	shown.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shown.custom_minimum_size.x = 250
	shown.add_theme_font_size_override("font_size", 16)
	shown.add_theme_color_override("font_color", UiTheme.IVORY)
	rows.add_child(shown)

func row(label: String) -> String:
	var found := rows.get_node_or_null(label.replace(" ", ""))
	return found.text if found != null else ""

func _process(_delta: float) -> void:
	var now := BuildInfo.state()
	if now != _state: _show(now)

func _show(now: String) -> void:
	_state = now
	var newer := BuildInfo.short(BuildInfo.server())
	var text: String = {
		"unavailable": "This build doesn't check for updates.",
		"idle": "Checking for updates",
		"checking": "Checking for updates",
		"latest": "You have the latest version.",
		"update": "A newer version is ready (%s)." % newer,
		"offline": "Couldn't reach the server. Try again when you're online.",
		"updating": "Updating",
	}.get(now, "")
	status.text = text
	status.add_theme_color_override("font_color", Color("e7bc70") if now == "update" else (Color(1.0, 0.75, 0.5) if now == "offline" else UiTheme.IVORY))
	var had_focus := action.has_focus()
	action.visible = now != "unavailable"
	action.text = "Update Now" if now in ["update", "updating"] else "Check Again" if now in ["latest", "offline"] else "Check for Updates"
	action.disabled = now in ["idle", "checking", "updating"]
	if had_focus and not action.visible: back.grab_focus()

func _on_action() -> void:
	if _state == "update":
		updating.emit()
		BuildInfo.update_now()
	elif _state in ["latest", "offline"]:
		BuildInfo.check()
	_show(BuildInfo.state())
