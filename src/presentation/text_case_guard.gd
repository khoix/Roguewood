extends Node
## Initial capitals, checked in the real game (owner, 2026-12-17): with
## --text-case-guard (qa.py passes it to every journey), each shown Label, Button and
## rich text whose start, or a part after " · ", is lowercase is reported as an error,
## once, so the journey fails. Only the first line of a text and its " · " parts are
## starts: a later line may continue a sentence. A node with the "text_case_exempt"
## meta shows a device's own text (About's graphics adapter) and is skipped.
const TextCase = preload("res://src/rules/text_case.gd")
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
	if not text.is_empty() and not node.has_meta("text_case_exempt"):
		var lines := text.split("\n")
		var parts: Array = [lines[0]]
		for line in lines.slice(1): # a part after " · " on a later line is a start too
			parts.append_array(Array(line.split(" · ")).slice(1))
		for part in parts:
			var bad := TextCase.offending_part(String(part))
			if not bad.is_empty() and not _reported.has(bad):
				_reported[bad] = true
				push_error("Text case: \"%s\" starts lowercase (%s)" % [bad, node.get_path()])
	for child in node.get_children():
		_scan(child)
