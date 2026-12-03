extends RefCounted
## UI-53: real touches for the journeys. A long press (held past CardView's 0.45 s)
## inspects a card, now that the hand's Inspect button is Pins; a pull drags a card
## upward and lets go.
static func hold(tree: SceneTree, control: Control, frames: int = 40) -> void:
	var at := tree.root.get_screen_transform() * control.get_global_rect().get_center()
	_touch(at, true)
	for i in frames: await tree.process_frame
	_touch(at, false)
	await tree.process_frame
	await tree.process_frame

## Presses the control, drags `distance` px straight up in `steps`, and (unless
## `keep` is set) releases. Returns where the finger is.
static func pull(tree: SceneTree, control: Control, distance: float, steps: int = 6, keep: bool = false) -> Vector2:
	var screen := tree.root.get_screen_transform()
	var at := screen * control.get_global_rect().get_center()
	distance *= screen.get_scale().y # the game's units to the window's pixels
	_touch(at, true)
	await tree.process_frame
	var to := at
	for i in steps:
		var drag := InputEventScreenDrag.new()
		drag.index = 0
		drag.position = at - Vector2(0, distance * float(i + 1) / steps)
		drag.relative = Vector2(0, -distance / steps)
		to = drag.position
		Input.parse_input_event(drag)
		await tree.process_frame
	if not keep:
		_touch(to, false)
		await tree.process_frame
		await tree.process_frame
	return to

static func release(tree: SceneTree, at: Vector2) -> void:
	_touch(at, false)
	await tree.process_frame
	await tree.process_frame

static func _touch(at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 0
	event.position = at
	event.pressed = pressed
	Input.parse_input_event(event)
