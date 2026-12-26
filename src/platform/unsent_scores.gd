extends Node
## TOP10-LATER (W21-7; owner, 2026-12-24): scores made while the shared board was out of
## reach. Each waits on the device with its run's pass (run_pass.gd) and is sent from the
## Clubhouse when the board answers. A score that arrived but whose answer was lost is sent
## again, which the server takes as the same one. One it refuses is dropped, and the player
## is told either way.
signal settled(words: String) ## a score is posted, or never will be
const Scores = preload("res://src/platform/score_service.gd")
const RunPass = preload("res://src/platform/run_pass.gd")
const KIND := "unsent"
const EVERY := 60.0 # s between tries while the Clubhouse is open
var may := func() -> bool: return true # whether now is a time to send, and to tell the player
var _store: RefCounted # SaveStore
var _scores := Scores.new()
var _waiting: Array = [] # {board, entry (as TopTen.offer takes it), initials}, the oldest first
var _sending := false

func _init(saves: RefCounted, passes: RunPass) -> void:
	_store = saves
	_scores.passes = passes
	add_child(_scores)
	passes.renewed.connect(func(): if _sending: _save()) # with its newest token
	var saved: Dictionary = _store.read(KIND) if _store.exists(KIND) else {"ok": false}
	if saved.ok and saved.payload.get("scores") is Array: _waiting = saved.payload.scores.filter(_whole)
	var timer := Timer.new()
	timer.wait_time = EVERY
	timer.autostart = true
	timer.timeout.connect(send)
	add_child(timer)

static func _whole(score: Variant) -> bool:
	return score is Dictionary and score.get("board") in Scores.PATHS and score.get("initials") is String and score.get("entry") is Dictionary and RunPass.usable(score.entry.get("pass"))

func count(board: String) -> int:
	return _waiting.filter(func(score): return score.board == board).size()

## False when it could not be written.
func add(board: String, entry: Dictionary, initials: String) -> bool:
	_waiting = _waiting.filter(func(score): return not is_same(score.entry, entry)) # Save pressed again
	_waiting.append({"board": board, "entry": entry, "initials": initials})
	if _save(): return true
	_waiting.pop_back()
	return false

func clear() -> void:
	_waiting.clear()
	_store.clear(KIND)

## Sends what waits, until the board does not answer.
func send() -> void:
	if _sending or not Scores.shared(): return
	_sending = true
	while not _waiting.is_empty() and may.call():
		var score: Dictionary = _waiting[0]
		_scores.post(score.board, score.entry, score.initials)
		var answer: Dictionary = await _scores.answered
		if answer.state in ["offline", "busy"] or _waiting.is_empty(): break
		_waiting.pop_front()
		_save()
		settled.emit(words(score, answer))
	_sending = false

static func words(score: Dictionary, answer: Dictionary) -> String:
	var what: String = {"league": "score of %d", "endless": "Tour to leg %d", "world": "circuit of %d throws"}[score.board] % Scores.ranked_by(score.entry)
	if answer.state == "blocked": return "Your %s was not posted. Its initials are not allowed." % what
	if answer.state != "ok": return "Your %s was not posted. The shared board could not confirm it." % what
	if answer.rank == 0: return "Your %s was sent. The Top 10 is still ahead of it." % what
	return "Your %s is now number %d on the shared Top 10." % [what, answer.rank]

func _save() -> bool:
	if _waiting.is_empty():
		_store.clear(KIND)
		return true
	return _store.write(KIND, {"scores": _waiting}).is_empty()
