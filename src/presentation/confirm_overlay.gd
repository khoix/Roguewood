extends Control
## UI-67 (owner, 2026-12-04): "an overlay pop-up confirmation" before an action the
## player may not mean: resetting their data, leaving a run for the Clubhouse,
## restarting a run. Over the dimmed screen, a framed card with a heading, a line
## of what will happen, and two buttons. Cancel (or Escape, or a tap on the dim)
## changes nothing and returns focus to the button that asked; the other button
## closes the pop-up and acts. Focus starts on Cancel, so a stray accept is safe.
signal answered(confirmed: bool)

const UiTheme = preload("res://src/presentation/house_ui_theme.gd")
const WARNING := Color(1.0, 0.75, 0.5)

var heading: Label
var message: Label
var confirm_button: Button
var cancel_button: Button
var card: PanelContainer
var _action: Callable
var _return_focus: Control

func _ready() -> void:
	name = "ConfirmOverlay"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = UiTheme.SCRIM
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(event):
		if (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed: cancel())
	add_child(dim)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	card = PanelContainer.new()
	card.name = "Card"
	centre.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	card.add_child(box)
	heading = Label.new()
	heading.name = "Heading"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 28)
	box.add_child(heading)
	message = Label.new()
	message.name = "Message"
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.custom_minimum_size.x = 340
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.add_theme_font_size_override("font_size", 18)
	message.add_theme_color_override("font_color", UiTheme.IVORY)
	box.add_child(message)
	var gap := Control.new() # the buttons' frames and focus ring reach past their rects
	gap.custom_minimum_size.y = 4
	box.add_child(gap)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	cancel_button = _button(row, "ConfirmCancel")
	cancel_button.text = "Cancel"
	cancel_button.pressed.connect(cancel)
	confirm_button = _button(row, "ConfirmAccept")
	confirm_button.pressed.connect(_confirm)

func _button(row: Node, node_name: String) -> Button:
	var button := Button.new()
	button.name = node_name
	button.custom_minimum_size = Vector2(162, 64)
	row.add_child(button)
	return button

## Shows the pop-up. `action` runs only if the player confirms; `warning` colours
## the confirm button's words for an action that cannot be undone.
func ask(title: String, text: String, confirm_label: String, action: Callable, warning: bool = false) -> void:
	card.add_theme_stylebox_override("panel", UiTheme.frame("menu", 24.0, 20.0)) # the League's kit in a run
	heading.text = title
	message.text = text
	confirm_button.text = confirm_label
	if warning:
		for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
			confirm_button.add_theme_color_override(state, WARNING)
	else:
		for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
			confirm_button.remove_theme_color_override(state)
	_action = action
	_return_focus = get_viewport().gui_get_focus_owner()
	move_to_front()
	show()
	cancel_button.grab_focus()

func is_open() -> bool:
	return visible

func cancel() -> void:
	if not visible: return
	hide()
	_action = Callable()
	if _return_focus != null and is_instance_valid(_return_focus) and _return_focus.is_visible_in_tree():
		_return_focus.grab_focus()
	answered.emit(false)

func _confirm() -> void:
	if not visible: return
	hide()
	var action := _action
	_action = Callable()
	answered.emit(true)
	if action.is_valid(): action.call()

## Escape is Cancel; the pages under the pop-up do not see it.
func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		cancel()
		get_viewport().set_input_as_handled()
