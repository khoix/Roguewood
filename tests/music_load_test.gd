extends RefCounted
## MUSIC-LOAD (W18-10): the Web build fetches the League tracks. Each track's version
## names its file; fetched bytes become a looping track (and anything else is refused);
## a theme is silent until its track arrives, never playing a fallback; the fetcher
## puts an urgent track first.
const Soundtrack = preload("res://src/presentation/soundtrack.gd")
const LeagueTheme = preload("res://src/presentation/league_theme.gd")

static func run() -> Array[String]:
	var failures: Array[String] = []
	Soundtrack.fetched.clear()
	for key in Soundtrack.WEB_ONLY:
		var digest := FileAccess.get_sha256(Soundtrack.TRACKS[key]).substr(0, 12)
		if Soundtrack.VERSIONS.get(key, "") != digest:
			failures.append("MUSIC-LOAD: %s's version names its file (%s, the file is %s; tools/web_music.py)" % [key, Soundtrack.VERSIONS.get(key, ""), digest])
	if Soundtrack.WEB_ONLY.has("clubhouse") or Soundtrack.web_path("league.house") != "music/house.ogg?v=" + Soundtrack.VERSIONS["league.house"]:
		failures.append("MUSIC-LOAD: the Clubhouse track stays in the pack; a League's is fetched from music/ with its version (%s)" % Soundtrack.web_path("league.house"))
	if Soundtrack.from_bytes("league.neon", "<!doctype html>".to_utf8_buffer()) != null or Soundtrack.fetched.has("league.neon"):
		failures.append("MUSIC-LOAD: a page that is not Ogg (a server's error page) is refused")
	Soundtrack.as_web = true
	var theme: Node = LeagueTheme.for_league("league.neon")
	if not Soundtrack.remote("league.neon") or theme._track() != null:
		failures.append("MUSIC-LOAD: on the Web, a League with no fetched track is silent (no fallback loop)")
	var track := Soundtrack.from_bytes("league.neon", FileAccess.get_file_as_bytes(Soundtrack.TRACKS["league.neon"]))
	if track == null or not track.loop or track.get_length() < 120.0 or Soundtrack.remote("league.neon") or Soundtrack.stream("league.neon") != track:
		failures.append("MUSIC-LOAD: fetched bytes become the League's looping track")
	if theme._track() != track:
		failures.append("MUSIC-LOAD: once fetched, the theme plays the League's track")
	theme.free()
	# MUSIC-2 (owner, 2026-12-22): Puzzle Challenge's own track over the House theme it
	# borrows, fetched as a League's is; the Nature League's waits for its League.
	for key in ["puzzle", "league.nature"]:
		if not Soundtrack.remote(key):
			failures.append("MUSIC-2: %s is a track the Web build fetches" % key)
	var borrowed: Node = LeagueTheme.for_league("league.house")
	borrowed.track = "puzzle"
	if borrowed.track_key() != "puzzle" or borrowed._track() != null:
		failures.append("MUSIC-2: a puzzle is silent until its own track arrives, never the House League's")
	var puzzle_track := Soundtrack.from_bytes("puzzle", FileAccess.get_file_as_bytes("res://assets/audio/music/puzzle.ogg"))
	if puzzle_track == null or borrowed._track() != puzzle_track:
		failures.append("MUSIC-2: once fetched, a puzzle plays its own track")
	borrowed.track = ""
	if borrowed.track_key() != "league.house":
		failures.append("MUSIC-2: without its own track a theme plays its League's (%s)" % borrowed.track_key())
	borrowed.free()
	# The fetcher: an urgent track goes first, the rest wait in order.
	Soundtrack.fetched.clear()
	var fetch: Node = load("res://src/platform/music_fetch.gd").new()
	fetch._busy = "awards" # a background track on its way
	fetch._queue = ["championship"]
	fetch.state = {"awards": "fetching", "championship": "fetching"}
	fetch._http = HTTPRequest.new()
	fetch.want("league.royal", true)
	if fetch._busy != "" or fetch._queue != ["league.royal", "awards", "championship"]:
		failures.append("MUSIC-LOAD: an urgent track interrupts a background one, which goes next (%s)" % str(fetch._queue))
	fetch.want("league.salvage")
	if fetch._queue.back() != "league.salvage" or fetch.state.get("league.salvage") != "fetching":
		failures.append("MUSIC-LOAD: a background track waits its turn")
	fetch._http.free()
	fetch.free()
	Soundtrack.as_web = false
	Soundtrack.fetched.clear()
	return failures
