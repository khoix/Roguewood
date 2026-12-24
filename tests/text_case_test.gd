extends RefCounted
## Initial capitals (owner, 2026-12-17 and 2026-12-23): the rule itself (TextCase), then
## every text in the content files and every string in the source against it, so text no
## journey happens to show is caught too. The journeys' --text-case-guard checks what is
## composed on screen.
const TextCase = preload("res://src/rules/text_case.gd")
const CONTENT := "res://content"
## Content written for developers, never shown.
const DEVELOPER_KEYS := ["note", "_note", "about", "pool", "trigger", "counterplay", "presentation_needs", "visual", "audio"]
## Folders of design records and test fixtures.
const DEVELOPER_CONTENT := ["res://content/catalogue/batches", "res://content/fixtures", "res://content/schemas"]
## Source whose strings are validation errors, developer previews or browser code.
const DEVELOPER_SOURCE := ["res://src/content/", "res://src/contracts/", "res://src/procedural/", "res://src/clubhouse/glossary.gd",
	"res://src/rules/puzzles.gd", "res://src/rules/frame_rules.gd", "res://src/rules/content_set.gd", "res://src/presentation/motion_director.gd",
	"res://src/presentation/live_dressing.gd", "res://src/presentation/league_theme.gd", "res://src/presentation/neon_theme_preview.gd",
	"res://src/presentation/ui_a1_composition.gd", "res://src/presentation/ui_a1_preview.gd", "res://src/presentation/ui_a1_revision.gd"]
## Lines whose strings no player reads: errors, browser code, or marked with a reason.
const NOT_SHOWN := ["errors.append(", "push_error(", "push_warning(", "JavaScriptBridge", "window.", "# text-case: not shown"]
## A drawn text is no node, so the guard cannot see it.
const DRAWN := ["draw_string(", "draw_multiline_string(", "_text(font", "_bracket(", "_line(area", "caption =", "caption=", "notes :="]
## Lines that put words on a button or in a heading: title case (UI-13). A button can come
## and go between two of the guard's looks, so the source is read for them too.
const TITLED := ["button.text = ", "reroll.text = ", "title.text = ", "heading.text = ", "labels.append(", "_section(", "tally(", "board.action("]
## What stands before a string that is a key, a colour or a path, not a text.
const KEYS := ["get(", "has(", "Color(", "load(", "[", "== ", "!= "]

static func run() -> Array[String]:
	var failures: Array[String] = []
	_rule(failures)
	var texts := 0
	for path in _files(CONTENT, ".json"):
		if DEVELOPER_CONTENT.any(func(folder): return path.begins_with(folder)): continue
		texts += _content(JSON.parse_string(FileAccess.get_file_as_string(path)), path, failures)
	_expect(texts > 1500, "the content's texts are read (%d)" % texts, failures)
	var strings := 0
	for path in _files("res://src", ".gd"):
		if DEVELOPER_SOURCE.any(func(place): return path.begins_with(place)): continue
		strings += _source(path, failures)
	_expect(strings > 3000, "the source's strings are read (%d)" % strings, failures)
	return failures

static func _rule(failures: Array[String]) -> void:
	for good in ["2 Frames Left", "Leg 2 · Checkpoint", "0 / 625", "1 of 2 · One more strike", "+$1 if standing", "+10 Value when down",
			"42 ft", "60 fps", "The 5-pin: Tin Pin", "4-Pin · Reserve 1", "“Filed under: Unexpected.”", "iPhone & iPad", "×1.5 Mult", "34ft", "$4: Set it", "50% of it", "—", ""]:
		_expect(_bad(good).is_empty(), "\"%s\" keeps the rule: %s" % [good, _bad(good)], failures)
	for wrong in ["frames left", "2 frames left", "9 Down · 3 left", "Kept · once", "+1 offer", "◆ 1 title", "✕  court Order", "4-pin: Ruby Pin",
			"A single roll: a strike", "Smelter:\npick an item", "“Hear ye: the challenger”", "No money this match; match pay still comes."]:
		_expect(not _bad(wrong).is_empty(), "\"%s\" breaks the rule" % wrong, failures)
	_expect(TextCase.initial("passes through · 2 frames left · +1 offer · 1 of 2 · +$1 if standing") == "Passes through · 2 Frames left · +1 Offer · 1 of 2 · +$1 if standing",
		"joined parts are capitalized, a counted word too: " + TextCase.initial("passes through · 2 frames left · +1 offer · 1 of 2 · +$1 if standing"), failures)

	for title in ["Manage Pins", "Brace the Pins", "Smelter · Melt One", "Discard This Run? Press Again", "The Lane: House Oil", "Win a title to open the glass case"]:
		_expect(TextCase.untitled(title).is_empty(), "\"%s\" may stand on a button" % title, failures)
	for wrong in ["Manage pins", "Smelter · Melt one", "The lane: House Oil"]:
		_expect(not TextCase.untitled(wrong).is_empty(), "\"%s\" is not title case" % wrong, failures)

static func _bad(text: String) -> String:
	var part := TextCase.offending_part(text)
	return part if not part.is_empty() else TextCase.offending_clause(text)

## Every text of two words or more, under any key a player's screen may read.
static func _content(value: Variant, where: String, failures: Array[String]) -> int:
	var count := 0
	if value is Dictionary:
		for key in value:
			if key not in DEVELOPER_KEYS: count += _content(value[key], where + " " + str(key), failures)
	elif value is Array:
		for entry in value: count += _content(entry, where, failures)
	elif value is String and value.contains(" "):
		count = 1
		_expect(_bad(value).is_empty(), "%s: \"%s\" starts lowercase" % [where, _bad(value)], failures)
	return count

## Every string literal: a clause after a colon or semicolon, and a word a number
## counts, start with a capital; a drawn one starts with a capital too. (Other lowercase
## strings are ids, or pieces of a sentence, as is one that starts with a space: the
## guard reads the whole text.)
static func _source(path: String, failures: Array[String]) -> int:
	var count := 0
	var literal := RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"")
	var counted := RegEx.create_from_string("(^| · )[^A-Za-z0-9%$·]*(%d|[0-9]+)[ -][a-z]")
	var number := 0
	for line in FileAccess.get_file_as_string(path).split("\n"):
		number += 1
		if line.strip_edges().begins_with("#") or NOT_SHOWN.any(func(mark): return line.contains(mark)): continue
		var drawn := DRAWN.any(func(call): return line.contains(call))
		var titled := TITLED.any(func(call): return line.contains(call))
		for found in literal.search_all(line):
			if line.substr(0, found.get_start()).contains(" # "): break
			var text := found.get_string(1).replace("\\n", "\n")
			var before := line.substr(0, found.get_start())
			var key := KEYS.any(func(sign): return before.ends_with(sign)) or line.substr(found.get_end(), 1) == ":"
			count += 1
			var bad := TextCase.offending_clause(text)
			if bad.is_empty() and not text.begins_with(" ") and counted.search(text) != null: bad = TextCase.offending_part(text.replace("%d", "1").get_slice("\n", 0))
			if bad.is_empty() and drawn and not key and text.length() > 1: bad = TextCase.offending_part(text)
			_expect(bad.is_empty(), "%s:%d: \"%s\" starts lowercase" % [path, number, bad], failures)
			var lapse := TextCase.untitled(text) if titled and not key else ""
			_expect(lapse.is_empty(), "%s:%d: \"%s\" is a button or heading, not in title case" % [path, number, lapse], failures)
	return count

static func _files(folder: String, ending: String) -> Array:
	var out: Array = []
	for name in DirAccess.get_files_at(folder):
		if name.ends_with(ending): out.append(folder.path_join(name))
	for name in DirAccess.get_directories_at(folder):
		out.append_array(_files(folder.path_join(name), ending))
	return out

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition: failures.append(label)
