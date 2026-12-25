extends Node
## W21-4 (owner, 2026-12-24: "Make the new lettering and larger text part of an
## accessibility game setting you can toggle."): the Larger Text setting's floor. While
## it is on, no label, button or rules text is drawn under UiTheme.floor_px(), about 13
## points on an iPhone, whatever size its screen asks for: a control's own size is kept
## and put back when the setting goes off. The screens that need more room than that lay
## themselves out for it (`UiTheme.large`), and hear a change through
## `_large_text_changed()`. Off, nothing here is connected and nothing is touched.
##
## A card's face is left alone (CardView sets its own sizes), and so is lettering that
## is part of a picture: the lane's screen, the League signs (they draw in views of
## their own).
const UiTheme = preload("res://src/presentation/house_ui_theme.gd")
const CardView = preload("res://src/presentation/card_view.gd")
const RICH := ["normal_font_size", "bold_font_size", "italics_font_size", "bold_italics_font_size", "mono_font_size"]
const META := "large_text"

var _busy := false

func _enter_tree() -> void:
	name = "LargeText"
	get_tree().root.size_changed.connect(_on_resized)
	refresh()

## Reads UiTheme.large: raises what is on screen, or puts every size back.
func refresh() -> void:
	var tree := get_tree()
	if UiTheme.large != tree.node_added.is_connected(_on_added):
		if UiTheme.large: tree.node_added.connect(_on_added)
		else: tree.node_added.disconnect(_on_added)
	_walk(tree.root)
	_redraw(tree.root)

## The letters changed under text that is already drawn, card faces and signs included.
func _redraw(node: Node) -> void:
	if node is CanvasItem: node.queue_redraw()
	for child in node.get_children(true): _redraw(child)

func _on_resized() -> void:
	if UiTheme.large: _walk(get_tree().root) # the floor differs between the two orientations

func _walk(node: Node) -> void:
	if node is CardView or (node is SubViewport): return
	if _is_text(node): _take(node)
	for child in node.get_children(true): _walk(child)

func _on_added(node: Node) -> void:
	if _is_text(node) and not _is_picture(node): _take(node)

static func _is_text(node: Node) -> bool:
	return node is Label or node is Button or node is LineEdit or node is RichTextLabel

static func _is_picture(node: Node) -> bool:
	if node is CardView: return true
	var at := node.get_parent()
	while at != null:
		if at is CardView or at is SubViewport: return true
		at = at.get_parent()
	return false

func _take(control: Control) -> void:
	var raise := _raise.bind(control)
	if UiTheme.large:
		if not control.theme_changed.is_connected(raise): control.theme_changed.connect(raise)
		_raise(control)
	elif control.has_meta(META):
		if control.theme_changed.is_connected(raise): control.theme_changed.disconnect(raise)
		var kept: Dictionary = control.get_meta(META)
		control.remove_meta(META)
		for key in kept: _put(control, key, kept[key].given)

## META keeps, per size, what the screen gave (0: nothing, the theme's) and what shows.
func _raise(control: Control) -> void:
	if _busy or not UiTheme.large: return
	var least := UiTheme.floor_px()
	var kept: Dictionary = control.get_meta(META, {})
	for key in RICH if control is RichTextLabel else ["font_size"]:
		var now := control.get_theme_font_size(key)
		var given := now if control.has_theme_font_size_override(key) else 0
		if kept.has(key) and kept[key].shown == now and given > 0: given = kept[key].given
		var asked := given
		if asked == 0: # the theme's own size, read without our override
			if kept.has(key):
				_put(control, key, 0)
				asked = control.get_theme_font_size(key)
			else:
				asked = now
		if asked >= least:
			if kept.has(key):
				_put(control, key, given)
				kept.erase(key)
		else:
			_put(control, key, least)
			kept[key] = {"given": given, "shown": least}
	if kept.is_empty(): control.remove_meta(META)
	else: control.set_meta(META, kept)

func _put(control: Control, key: String, size: int) -> void:
	_busy = true
	if size > 0: control.add_theme_font_size_override(key, size)
	else: control.remove_theme_font_size_override(key)
	_busy = false
