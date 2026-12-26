extends RefCounted
## TOP10-LOCAL (owner, 2026-12-24: "the top 10 can be local when the server is
## unavailable"): the three boards kept on this device, for a build with no score server and
## for a run that ends while the shared board does not answer. Same rows, order and ten
## places as the server's (server/serve.mjs), and answers in the shape ScoreService gives,
## with `device` set. They are never sent anywhere.
const Scores = preload("res://src/platform/score_service.gd")
const KIND := "boards"
## What makes two scores the same one, which takes a single place: the server's UNIQUE.
const SAME := {
	"league": ["version", "league", "kit", "seed", "pool", "opens", "score"],
	"endless": ["seed", "kit", "leg", "half_points"],
	"world": ["initials", "throws"],
}
var store: RefCounted # SaveStore

func _init(saves: RefCounted) -> void:
	store = saves

func read(board: String) -> Dictionary:
	return _answer(board, _list(board), -1)

## Keeps a finished run, Tour or circuit (as TopTen.offer takes it) and says which place it
## took, 0 when ten are ahead of it. State "unsaved" when it could not be written.
func post(board: String, entry: Dictionary, initials: String) -> Dictionary:
	var row := _row(board, entry, initials)
	var list := _list(board).filter(func(kept): return Scores.valid(board, kept))
	var at := list.find_custom(func(kept): return SAME[board].all(func(key): return kept[key] == row[key]))
	if at < 0:
		at = list.find_custom(func(kept): return _ahead(board, row, kept))
		if at < 0: at = list.size()
		list.insert(at, row)
		list.resize(mini(list.size(), Scores.PLACES))
		var boards := _boards()
		boards[board] = list
		if not store.write(KIND, boards).is_empty():
			return _answer(board, [], 0).merged({"state": "unsaved"}, true)
	return _answer(board, list, at + 1 if at < Scores.PLACES else 0)

static func _ahead(board: String, row: Dictionary, kept: Dictionary) -> bool:
	var score := int(row[{"league": "score", "endless": "leg", "world": "throws"}[board]])
	return Scores.beats(board, score, int(row.get("half_points", 0)), kept)

static func _row(board: String, entry: Dictionary, initials: String) -> Dictionary:
	if board == "world": return {"initials": initials, "throws": entry.trace.length()}
	var row := entry.merged({"initials": initials})
	row.erase("routes")
	if board == "league": row.matches = entry.matches.size()
	return row

## rank -1: only read.
static func _answer(board: String, list: Array, rank: int) -> Dictionary:
	return Scores.placed(board, list).merged({"rank": rank, "board": board, "posted": rank >= 0, "device": true})

func _boards() -> Dictionary:
	var saved: Dictionary = store.read(KIND) if store.exists(KIND) else {"ok": false}
	return saved.payload if saved.ok else {}

func _list(board: String) -> Array:
	var list: Variant = _boards().get(board)
	return list if list is Array else []
