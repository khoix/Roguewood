extends PanelContainer
## In-session throw settings: handedness, flick sensitivity, reduced motion, larger
## touch targets and the accessible controls (the equipment model is the deck, ADR 004;
## E09's practice is a test fixture since UI-39). Values live in the shell's settings
## dictionary, which the shell saves (UI-59, settings.json).
signal changed
## UI-15 (owner, 2026-11-18): Back returns to the menu that opened this page.
signal back
## Flick sensitivity 0.4 (owner's phone trial, 2026-11-08) and the depth spin view
## (owner's choice over flat, 2026-11-09; flat stays in Options).
const DEFAULTS := {"handedness": "right", "sensitivity": 0.4, "spin_view": "depth", "reduced_motion": false, "large_targets": false, "assist": false,
	"equipment": "deck", "practice": false, "reduced_flash": false, "large_text": false, "haptics": true, "throw_tuning": {}}
## E05-R2: the tethered-swing constants the tuning page adjusts (ADR 011), as
## [key, label, min, max, step, format]. Values live in settings.throw_tuning for the
## session; anything not set uses held_ball.gd's defaults.
const Held = preload("res://src/input/held_ball.gd")
const TUNABLE := [
	# E05-R5 (owner, 2026-11-15): which spin model the held ball uses, then the flywheel's own constants.
	["spin_model", "Spin model", 0.0, 2.0, 1.0, "%.0f"],
	["flywheel_gain", "Flywheel: Spin from circling", 15000.0, 300000.0, 5000.0, "%.0f"],
	["flywheel_half_life", "Flywheel: Spin half-life (s)", 0.1, 3.0, 0.05, "%.2f"],
	["flywheel_max", "Flywheel: Spin at full charge (rad/s)", 10.0, 60.0, 1.0, "%.0f"],
	["flywheel_window_ms", "Flywheel: Path window (ms)", 30.0, 150.0, 5.0, "%.0f"],
	["spin_tick_ms", "Flywheel: Tick per turn (ms, 0 off)", 0.0, 30.0, 1.0, "%.0f"],
	["full_charge_speed", "Ball spin for full charge (rad/s)", 12.5, 75.0, 0.5, "%.1f"],
	["gravity", "Gravity on the held ball", 0.0, 15.0, 0.5, "%.1f"],
	["pin_reach", "How far the ball hangs (× ball radius)", 0.5, 2.0, 0.05, "%.2f"],
	["swirl_half_life", "Drag half-life (s)", 0.03, 2.0, 0.01, "%.2f"],
	["spin_up_time", "Charge smoothing (s)", 0.05, 0.8, 0.01, "%.2f"],
	["swirl_start_deg", "Turn before a swirl counts (°)", 90.0, 540.0, 10.0, "%.0f"],
	["orbit_nudge", "Orbit nudge on release", 0.0, 1.0, 0.05, "%.2f"],
]

var settings: Dictionary = {}
var handedness: OptionButton
var sensitivity: HSlider
var spin_view: OptionButton
var reduced_motion: CheckButton
var reduced_flash: CheckButton
var large_targets: CheckButton
var assist: CheckButton
var close: Button
var _sensitivity_label: Label
var haptics: CheckButton
var tuning_button: Button
var tuning_box: VBoxContainer
var _main_box: VBoxContainer
var _pages: VBoxContainer
var _tuning_sliders: Dictionary = {}
var _tuning_labels: Dictionary = {}

static func with_defaults(values: Dictionary) -> Dictionary:
	for key in DEFAULTS:
		if not values.has(key):
			values[key] = DEFAULTS[key]
	return values

func _ready() -> void:
	name = "ThrowSettings"
	# UI-3 (owner, 2026-11-08): the panel fits the screen and scrolls, so every
	# setting and the tuning page are reachable on a phone.
	var scroll := ScrollContainer.new()
	scroll.name = "SettingsScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	add_child(scroll)
	_pages = VBoxContainer.new()
	_pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_pages)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pages.add_child(box)
	_main_box = box
	var title := Label.new()
	title.text = "Throw Settings"
	title.add_theme_font_size_override("font_size", 30)
	box.add_child(title)
	handedness = OptionButton.new()
	handedness.name = "Handedness"
	handedness.add_item("Right-handed")
	handedness.add_item("Left-handed")
	handedness.select(1 if settings.handedness == "left" else 0)
	handedness.item_selected.connect(func(index): _store("handedness", "left" if index == 1 else "right"))
	box.add_child(handedness)
	_sensitivity_label = Label.new()
	_sensitivity_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_sensitivity_label)
	sensitivity = HSlider.new()
	sensitivity.name = "Sensitivity"
	sensitivity.min_value = 0.25
	sensitivity.max_value = 2.0
	sensitivity.step = 0.05
	sensitivity.value = settings.sensitivity
	sensitivity.custom_minimum_size = Vector2(0, 44)
	sensitivity.value_changed.connect(func(value): _store("sensitivity", value))
	box.add_child(sensitivity)
	# How the held ball turns on screen (owner, 2026-11-08): flat, facing the player
	# like a coaster spun under a fingertip, or in depth, about the lane's axis.
	spin_view = OptionButton.new()
	spin_view.name = "SpinView"
	spin_view.add_item("Flat spin (the ball turns facing you)")
	spin_view.add_item("Depth spin (the ball turns along the lane)")
	spin_view.select(1 if settings.get("spin_view", "depth") == "depth" else 0)
	spin_view.item_selected.connect(func(index): _store("spin_view", "depth" if index == 1 else "flat"))
	box.add_child(spin_view)
	reduced_motion = _toggle(box, "ReducedMotion", "Reduced Motion (steady camera & foil)", "reduced_motion")
	reduced_flash = _toggle(box, "ReducedFlash", "Reduced Flash (no impact accents)", "reduced_flash")
	large_targets = _toggle(box, "LargeTargets", "Larger Touch Targets", "large_targets")
	assist = _toggle(box, "AssistControls", "Assist Controls (no gestures)", "assist")
	# UI-11 (owner, 2026-11-16): no vibration toggle; the charge cues always vibrate
	# where the device can (settings.haptics stays true).
	tuning_button = Button.new()
	tuning_button.name = "ThrowTuning"
	tuning_button.text = "Throw Tuning (Test)…"
	tuning_button.custom_minimum_size = Vector2(0, 56)
	tuning_button.pressed.connect(func(): _show_tuning(true))
	box.add_child(tuning_button)
	# ADR 004 decided the draw-and-cycle deck (owner, 2026-11-04): the player's Options
	# no longer offer direct selection. It stays a test fixture (use_equipment).
	# UI-39 (owner, 2026-11-21): no Practice toggle here; How to Play's Practice is
	# the practice mode. settings.practice stays a test fixture (use_practice).
	# UI-15 (owner, 2026-11-18): Back, centred at the bottom, returns to the menu.
	close = Button.new()
	close.name = "CloseSettings"
	close.text = "Back"
	close.custom_minimum_size = Vector2(220, 64)
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(go_back)
	box.add_child(close)
	_build_tuning()
	_refresh()

## Leave the page for the menu that opened it (Back, or Escape).
func go_back() -> void:
	hide()
	back.emit()

## A second page in the same panel: sliders for the held-ball constants, for
## tuning the throw on a real phone through the web build.
func _build_tuning() -> void:
	tuning_box = VBoxContainer.new()
	tuning_box.name = "TuningPage"
	tuning_box.add_theme_constant_override("separation", 6)
	tuning_box.visible = false
	tuning_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pages.add_child(tuning_box)
	var title := Label.new()
	title.text = "Throw Tuning (Test)"
	title.add_theme_font_size_override("font_size", 30)
	tuning_box.add_child(title)
	for row in TUNABLE:
		var label := Label.new()
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tuning_box.add_child(label)
		_tuning_labels[row[0]] = label
		var slider := HSlider.new()
		slider.name = "Tune_" + row[0]
		slider.min_value = row[2]
		slider.max_value = row[3]
		slider.step = row[4]
		slider.custom_minimum_size = Vector2(0, 40)
		slider.value = _tuned(row[0])
		slider.value_changed.connect(func(value): _store_tuning(row[0], value))
		tuning_box.add_child(slider)
		_tuning_sliders[row[0]] = slider
	var reset := Button.new()
	reset.name = "ResetTuning"
	reset.text = "Reset to Defaults"
	reset.custom_minimum_size = Vector2(0, 52)
	reset.pressed.connect(func():
		settings.throw_tuning = {}
		for key in _tuning_sliders: _tuning_sliders[key].set_value_no_signal(_tuned(key))
		_refresh()
		changed.emit())
	tuning_box.add_child(reset)
	var back := Button.new()
	back.name = "CloseTuning"
	back.text = "Back"
	back.custom_minimum_size = Vector2(0, 52)
	back.pressed.connect(func(): _show_tuning(false))
	tuning_box.add_child(back)

func _show_tuning(on: bool) -> void:
	_main_box.visible = not on
	tuning_box.visible = on
	(_tuning_sliders[TUNABLE[0][0]] if on else tuning_button).grab_focus()

func _tuned(key: String) -> float:
	return float(settings.get("throw_tuning", {}).get(key, Held.DEFAULTS[key]))

func _store_tuning(key: String, value: float) -> void:
	var tuning: Dictionary = settings.get("throw_tuning", {}).duplicate()
	tuning[key] = value
	settings.throw_tuning = tuning
	_refresh()
	changed.emit()

## Test fixture only: switches the equipment model (direct selection is not a player option).
func use_equipment(model: String) -> void:
	_store("equipment", model)

## Test fixture only (UI-39: no longer a player option): E09's target-free Division,
## for journeys that test their own subsystem. Applies before the first throw.
func use_practice(on: bool = true) -> void:
	_store("practice", on)

func _toggle(box: Container, node_name: String, text: String, key: String) -> CheckButton:
	var toggle := CheckButton.new()
	toggle.name = node_name
	toggle.text = text
	toggle.custom_minimum_size = Vector2(0, 56)
	toggle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toggle.button_pressed = settings[key]
	toggle.toggled.connect(func(on): _store(key, on))
	box.add_child(toggle)
	return toggle

func _store(key: String, value: Variant) -> void:
	settings[key] = value
	_refresh()
	changed.emit()

func _refresh() -> void:
	_sensitivity_label.text = "Flick sensitivity ×%.2f" % settings.sensitivity
	for row in TUNABLE:
		if _tuning_labels.has(row[0]):
			_tuning_labels[row[0]].text = ("%s: " + row[5]) % [row[1], _tuned(row[0])]
			if row[0] == "spin_model":
				_tuning_labels[row[0]].text = "%s: %s" % [row[1], Held.SPIN_MODELS[clampi(int(_tuned(row[0])), 0, 2)]]
