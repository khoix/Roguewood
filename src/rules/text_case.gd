extends RefCounted
## Initial capitals (owner, 2026-12-17: "Always use initial capitalization"; 2026-12-23:
## "Please make sure that does not happen again"): text the player sees starts with a
## capital letter, and so do
## - each part after " · ";
## - the word a leading number counts ("2 Frames Left"; not "1 of 2", units or money);
## - the first word after a colon (UI-28).
## A semicolon never runs on in lowercase: write a new sentence instead.
## A button and a heading take a capital on every main word (UI-13): `untitled`.
## A line that only continues a sentence (a toast's wrap) is not a start.

## Words that may follow a leading number in lowercase: joining words and units.
const AFTER_NUMBER := ["of", "in", "at", "to", "on", "for", "per", "and", "or", "vs", "ft", "fps", "ms", "s", "px", "cm", "m", "kg"]

## The words a title leaves lowercase, unless first.
const TITLE_SMALL := ["a", "an", "and", "as", "at", "but", "by", "for", "from", "in", "into", "of", "off", "on", "or", "per", "the", "to", "up", "vs", "with"]
const TITLE_WORDS := 5 # longer is a sentence

static var _clause: RegEx

## The text with its start, and each part after " · ", capitalized.
static func initial(text: String) -> String:
	var parts := text.split(" · ")
	for i in parts.size():
		var at := _start(parts[i])
		if at >= 0 and _lower(parts[i].unicode_at(at)):
			parts[i] = parts[i].substr(0, at) + parts[i][at].to_upper() + parts[i].substr(at + 1)
	return " · ".join(parts)

## The first part of `text` that starts with a lowercase letter, or "" (TextCaseGuard).
## Identifiers, file paths, commit hashes and names such as iPhone are not words.
static func offending_part(text: String) -> String:
	for part in text.split(" · "):
		var at := _start(part)
		if at < 0 or not _lower(part.unicode_at(at)) or _not_a_word(part.substr(at)): continue
		return part.strip_edges()
	return ""

## The first clause after a colon or semicolon that starts lowercase, with its mark, or
## "". Read over the whole text, since a wrap can fall right after the mark.
static func offending_clause(text: String) -> String:
	if _clause == null: _clause = RegEx.create_from_string("[:;]\\s+[“”‘’\"'(\\[]*([a-z].*)")
	var flat := text.replace("\n", " ")
	var found := _clause.search(flat)
	while found != null:
		if not _not_a_word(found.get_string(1)): return found.get_string()
		found = _clause.search(flat, found.get_start(1))
	return ""

## The first part of a button or heading with a main word in lowercase, or "". A part
## longer than a title, or with a sentence's marks, is running text.
static func untitled(text: String) -> String:
	for part in text.split(" · "):
		var words := part.strip_edges().split(" ", false)
		if words.size() > TITLE_WORDS or [".", ",", "!", "?", ";", "\n"].any(func(mark): return part.contains(mark)): continue
		for word in words.slice(1):
			if _lower(word.unicode_at(0)) and word not in TITLE_SMALL and not _not_a_word(word): return part.strip_edges()
	return ""

## Where a part's first letter is, past spaces, quotes, brackets, symbols and a number
## that counts it; -1 if the part starts with money, a unit or no letter at all.
static func _start(part: String) -> int:
	var i := 0
	while i < part.length() and not _letter(part[i]) and not _digit(part[i]):
		if part[i] == "$" or part[i] == "%": return -1
		i += 1
	if i >= part.length(): return -1
	if _letter(part[i]): return i
	while i < part.length() and (_digit(part[i]) or part[i] in ".,"): i += 1
	if i + 1 >= part.length() or not part[i] in " -" or not _letter(part[i + 1]): return -1
	return -1 if part.substr(i + 1).get_slice(" ", 0) in AFTER_NUMBER else i + 1

static func _not_a_word(text: String) -> bool:
	var word := text.get_slice(" ", 0)
	return word.trim_suffix(".").contains(".") or word.contains("_") or word.contains("/") or (word.length() >= 7 and word.is_valid_hex_number()) \
		or word.begins_with("iPhone") or word.begins_with("iPad") or word.begins_with("iOS") \
		or (word.begins_with("x") and word.substr(1, 1).is_valid_float())

static func _letter(c: String) -> bool:
	return c.to_upper() != c.to_lower()

static func _digit(c: String) -> bool:
	return c >= "0" and c <= "9"

static func _lower(c: int) -> bool:
	return c >= 97 and c <= 122
