extends VBoxContainer
## UI-57 (owner, 2026-12-03: "The plain text dumps under the pins, cards previews,
## and everywhere else need some stylized formatting. Font family is fine, but it all
## runs together. Needs subtle highlights and delineations for focus and
## readability."): an item's rules, read as parts instead of one block.
##
## `text` stays the plain text the game composes (tools and tests read it); the view
## sets it apart:
## - a heading: "The 3-pin: Tin Pin" (a place, small, and the item's name);
## - a meta line: "Ball · Common" (small capitals, dim);
## - the effect, with its amounts in colour: Value, Mult and money;
## - "Tradeoff: …" in a tinted box under a small TRADEOFF label;
## - a modification's "Name: effect" in a box of its own, under its name;
## - anything else as a small, dim note.
## Blocks are separated by a thin rule or their box.

const VALUE := Color("8fd0ff")
const MULT := Color("ffa36b")
const MONEY := Color("f0cf7a")
const INK := Color("f4e6cd")
const SOFT := Color("cdbfa8")
const NOTE := Color("9aa8a6")
const TRADEOFF := Color("e8907c")
const MOD := Color("95d9cb")
const RULE := Color("3a5158")

## The effect's font size; headings, labels and notes are set from it.
@export var font_size := 20:
	set(value):
		font_size = value
		_render()
## UI-60 (owner, 2026-12-03: "Make the details between Equipment and Tradeoff the
## same font size as the header"): the effect line's own size; 0 uses font_size.
@export var effect_font_size := 0:
	set(value):
		effect_font_size = value
		_render()
## Centred (an offer, an inspected card) or set from the left (the Pins view).
@export var centered := true:
	set(value):
		centered = value
		_render()
var text := "":
	set(value):
		if value == text: return
		text = value
		_render()
var _amounts: RegEx
var _place: RegEx
var _named: RegEx

func _init() -> void:
	add_theme_constant_override("separation", 6)
	# Money ($3, +$1), Mult (×2, ×1.5 Mult, +2 Mult, 2× Mult) and Value (+10 Value).
	_amounts = RegEx.create_from_string("(?<money>[+\\-−]?\\$\\d+(?:\\.\\d+)?)|(?<mult>[+\\-−]?\\d+(?:\\.\\d+)?\\s?Mult|×\\s?\\d+(?:\\.\\d+)?(?:\\s?Mult)?|\\d+(?:\\.\\d+)?×(?:\\s?Mult)?)|(?<value>[+\\-−]?\\d+\\s?Value)")
	_place = RegEx.create_from_string("^(The \\d+-pin|Reserve \\d+|Off [^:]+): (.+)$")
	_named = RegEx.create_from_string("^([A-Z][A-Za-z'’\\-]*(?: [A-Z][A-Za-z'’\\-]*){0,2}): (.+)$")

## The plain text as BBCode, with its amounts coloured.
func highlight(plain: String) -> String:
	var out := ""
	var at := 0
	for m in _amounts.search_all(plain):
		out += _escape(plain.substr(at, m.get_start() - at))
		var color := VALUE
		if not m.get_string("money").is_empty(): color = MONEY
		elif not m.get_string("mult").is_empty(): color = MULT
		out += "[color=#%s]%s[/color]" % [color.to_html(false), _escape(m.get_string())]
		at = m.get_end()
	return out + _escape(plain.substr(at))

static func _escape(plain: String) -> String:
	return plain.replace("[", "[lb]")

## The blocks the text is read as: [{kind, label, body}], kind one of heading, meta,
## effect, tradeoff, mod, note.
func blocks() -> Array:
	var parts: Array = []
	var lines := text.split("\n", false)
	var effect_seen := false
	for i in lines.size():
		var line := String(lines[i]).strip_edges()
		if line.is_empty(): continue
		var place := _place.search(line)
		if i == 0 and place != null:
			parts.append({"kind": "heading", "label": place.get_string(1), "body": place.get_string(2)})
		elif i == 0 and _is_meta(line):
			parts.append({"kind": "meta", "label": "", "body": line})
		elif line.begins_with("Tradeoff:"):
			parts.append({"kind": "tradeoff", "label": "Tradeoff", "body": line.trim_prefix("Tradeoff:").strip_edges()})
		elif not effect_seen:
			effect_seen = true
			parts.append({"kind": "effect", "label": "", "body": line})
		elif _named.search(line) != null:
			var named := _named.search(line)
			parts.append({"kind": "mod", "label": named.get_string(1), "body": named.get_string(2)})
		else:
			parts.append({"kind": "note", "label": "", "body": line})
	return parts

## "Ball · Rare": a kind and rarity, short words only. UI-60: an effect joined by
## " · " ("+10 Value when down · +$1 if standing") has amounts, so it is no meta line.
func _is_meta(line: String) -> bool:
	if not line.contains(" · ") or line.contains(":") or line.length() > 40: return false
	for part in line.split(" · "):
		if part.strip_edges().split(" ", false).size() > 2: return false
	return RegEx.create_from_string("[0-9$×+]").search(line) == null

func _render() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var parts := blocks()
	for i in parts.size():
		var part: Dictionary = parts[i]
		match String(part.kind):
			"heading":
				var where := _rich("Place", "[color=#%s]%s[/color]" % [NOTE.to_html(false), _escape(String(part.label).to_upper())], font_size - 4)
				add_child(where)
				add_child(_rich("Name", "[color=#%s]%s[/color]" % [INK.to_html(false), _escape(part.body)], font_size + 4))
				if i < parts.size() - 1: add_child(_rule())
			"meta":
				add_child(_rich("Meta", "[color=#%s]%s[/color]" % [UiTheme.BRASS.to_html(false), _escape(String(part.body).to_upper())], font_size - 5))
			"effect":
				add_child(_rich("Effect", highlight(part.body), effect_font_size if effect_font_size > 0 else font_size))
			"tradeoff":
				add_child(_box("Tradeoff", "TRADEOFF", TRADEOFF, part.body))
			"mod":
				add_child(_box("Modification", String(part.label).to_upper(), MOD, part.body))
			_:
				add_child(_rich("Note", "[color=#%s]%s[/color]" % [NOTE.to_html(false), highlight(part.body)], font_size - 3))

const UiTheme = preload("res://src/presentation/house_ui_theme.gd")

func _rich(node_name: String, bbcode: String, size: int) -> RichTextLabel:
	var label := RichTextLabel.new()
	label.name = node_name
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("normal_font_size", size)
	label.add_theme_color_override("default_color", INK)
	label.text = ("[center]%s[/center]" % bbcode) if centered else bbcode
	return label

## A tinted box with a small label over its text: a tradeoff, a modification.
func _box(node_name: String, caption: String, accent: Color, body: String) -> PanelContainer:
	var box := PanelContainer.new()
	box.name = node_name
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(accent, 0.09)
	style.border_color = Color(accent, 0.55)
	style.set_border_width_all(1)
	style.border_width_left = 1 if centered else 3
	style.set_corner_radius_all(6)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 5
	style.content_margin_bottom = 7
	box.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 1)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(column)
	column.add_child(_rich("Label", "[color=#%s]%s[/color]" % [accent.to_html(false), _escape(caption)], font_size - 5))
	var said := _rich("Body", highlight(body), font_size - 2)
	said.add_theme_color_override("default_color", SOFT)
	column.add_child(said)
	return box

func _rule() -> ColorRect:
	var line := ColorRect.new()
	line.name = "Rule"
	line.color = RULE
	line.custom_minimum_size.y = 1
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line
