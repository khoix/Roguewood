extends Node
## Initial capitals, checked in the real game (owner, 2026-12-17): with
## --text-case-guard (qa.py passes it to every journey), each shown Label, Button and
## rich text (and its tooltip) whose start, a part after " · ", or a clause after a colon
## or semicolon is lowercase, and each button or heading not in title case (TextCase
## has the rule) is reported as an error, once, so
## the journey fails. Only the first line of a text and its " · " parts are starts: a
## later line may continue a sentence. tests/text_case_test.gd reads the content and the
## source for text no journey shows. A node with the "text_case_exempt"
## meta shows a device's own text (About's graphics adapter) and is skipped.
const TextCase = preload("res://src/rules/text_case.gd")
const CardView = preload("res://src/presentation/card_view.gd")
var _reported := {}
var _frame := 0

func _process(_delta: float) -> void:
	_frame += 1
	if _frame % 10 == 0:
		_scan(get_tree().root)

func _scan(node: Node) -> void:
	if node is CanvasItem and not (node as CanvasItem).is_visible_in_tree(): return
	var text := ""
	if node is Label: text = (node as Label).text
	elif node is Button: text = (node as Button).text
	elif node is RichTextLabel: text = (node as RichTextLabel).get_parsed_text()
	if not node.has_meta("text_case_exempt"):
		_check(text, node)
		_check_title(node)
		if node is Control: _check((node as Control).tooltip_text, node)
	for child in node.get_children():
		_scan(child)

func _check(text: String, node: Node) -> void:
	if text.is_empty(): return
	var lines := text.split("\n")
	var parts: Array = [lines[0]]
	for line in lines.slice(1): # a part after " · " on a later line is a start too
		parts.append_array(Array(line.split(" · ")).slice(1))
	var bad: Array = parts.map(func(part): return TextCase.offending_part(String(part)))
	bad.append(TextCase.offending_clause(text))
	for found in bad:
		if not String(found).is_empty() and not _reported.has(found):
			_reported[found] = true
			push_error("Text case: \"%s\" starts lowercase (%s)" % [found, node.get_path()])

## A button, and a label named as a title or heading, takes title case (UI-13). Toggles
## and lists hold settings and options, and an item card its effect, not titles.
func _check_title(node: Node) -> void:
	var heading := node is Label and (String(node.name).ends_with("Title") or String(node.name).ends_with("Heading"))
	if not heading and (node.get_class() != "Button" or node is CardView): return
	var found := TextCase.untitled(node.text)
	if not found.is_empty() and not _reported.has(found):
		_reported[found] = true
		push_error("Text case: \"%s\" is a button or heading, not in title case (%s)" % [found, node.get_path()])
