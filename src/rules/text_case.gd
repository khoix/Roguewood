extends RefCounted
## Initial capitals (owner, 2026-12-17: "Always use initial capitalization"): text the
## player sees starts with a capital letter, and so does each part after " · ".
## A line that only continues a sentence (a toast's wrap) is not a start.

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
		if at < 0 or not _lower(part.unicode_at(at)): continue
		var word := part.substr(at).get_slice(" ", 0)
		if word.contains(".") or word.contains("_") or word.contains("/") or (word.length() >= 7 and word.is_valid_hex_number()) \
			or word.begins_with("iPhone") or word.begins_with("iPad") or word.begins_with("iOS") \
			or (word.begins_with("x") and word.substr(1, 1).is_valid_float()):
			continue
		return part.strip_edges()
	return ""

## Where a part's first letter or digit is, past spaces, quotes and brackets; -1 if none.
static func _start(part: String) -> int:
	for i in part.length():
		if not part[i] in " \t\n“\"'([•-–—:": return i
	return -1

static func _lower(c: int) -> bool:
	return c >= 97 and c <= 122
