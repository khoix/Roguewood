extends RefCounted
## The owner's soundtrack (2026-11-16, made with Suno; assets/audio/music/): the
## Clubhouse, each League and the Championship. A track here takes precedence over a
## League theme's own loop (LeagueTheme falls back to its manifest's music). The
## files are trimmed before Suno's fade-out and crossfaded into their own start, so
## each loops seamlessly (tools/author_soundtrack.py); the Clubhouse's, Salvage's,
## the puzzles' and the Endless Tour's keep their whole opening instead of the crossfade
## (CLUB-OPENING and TRACK-OPENINGS, 2026-12-24).
const TRACKS := {
	"clubhouse": "res://assets/audio/music/clubhouse.ogg",
	"league.house": "res://assets/audio/music/house.ogg",
	"league.neon": "res://assets/audio/music/neon.ogg",
	# 2026-11-30: the owner's Salvage track, ready for when Salvage goes live (E22-L03;
	# left out of the Web build until then, tools/web_textures.py WEB_EXCLUDE).
	"league.salvage": "res://assets/audio/music/salvage.ogg",
	# W18-8 (2026-12-09): the owner's Royal track, in source/ since 2026-11-20. E22-L04
	# had missed it, so Royal played the House track.
	"league.royal": "res://assets/audio/music/royal.ogg",
	# E17-L05 (W19-2, 2026-12-11): the owner's Spectral track, ready for when Spectral
	# goes live (E22-L05), as Salvage's was; fetched on the Web like the others.
	"league.spectral": "res://assets/audio/music/spectral.ogg",
	# E17-L06 (W20-2, 2026-12-18; D7): the owner's Foundry track, ready for when Foundry
	# goes live (W20-12), as Spectral's was; fetched on the Web like the others.
	"league.foundry": "res://assets/audio/music/foundry.ogg",
	# MUSIC-2 (2026-12-22): the owner's Nature track, ready for when the Nature League is
	# built, as Foundry's was; nothing plays it yet.
	"league.nature": "res://assets/audio/music/nature.ogg",
	# MUSIC-2 (owner, 2026-12-22): every Puzzle Challenge's own track (LeagueTheme.track).
	"puzzle": "res://assets/audio/music/puzzle.ogg",
	# MUSIC-3 (owner, 2026-12-22): the Endless Tour's selection screen, and its loading
	# screens at half volume (bootstrap.gd _mix_endless); each leg keeps its League's track.
	"endless": "res://assets/audio/music/endless.ogg",
	"championship": "res://assets/audio/music/championship.ogg",
	# UI-22: the award ceremony after a run. The owner's Suno track goes here (run
	# tools/author_soundtrack.py awards.mp3); until then the ceremony plays without it.
	"awards": "res://assets/audio/music/awards.ogg",
}
## The music sits under the sound effects (as the League loops did).
const MUSIC_DB := -18.0
## MUSIC-LOAD (W18-10, owner 2026-12-09: "Initial preload could just grab the clubhouse
## music, then maybe a thematic preload screen for each league to get that music"):
## the Web pack keeps only the Clubhouse track. The others are copied beside the page
## (music/<file>, tools/web_music.py) and fetched when a run needs them (MusicFetch);
## the service worker keeps them. Each file's SHA-256, cut to 12, names its version, so
## a re-authored track is fetched again (league_house_test checks these against the files).
const WEB_ONLY := ["league.house", "league.neon", "league.salvage", "league.royal", "league.spectral", "league.foundry", "league.nature", "puzzle", "endless", "championship", "awards"]
const VERSIONS := {"league.house": "169634cd4255", "league.neon": "a21d85d50d44", "league.salvage": "c505a03e2053",
	"league.royal": "384926562e6f", "league.spectral": "19544b36a71e", "league.foundry": "b4e90704ee5e", "league.nature": "42ae5bf0ea52", "puzzle": "d5860b5b07ef", "endless": "139a1bfe4890", "championship": "5a00e81e4086", "awards": "6609304f04bd"}
## Tracks fetched this session (key -> AudioStreamOggVorbis).
static var fetched := {}
## A test plays the Web build's case natively: WEB_ONLY tracks are not in the game.
static var as_web := false

## In the game's own files (every track natively; on the Web only the Clubhouse's).
static func resident(key: String) -> bool:
	if as_web and key in WEB_ONLY: return false
	return TRACKS.has(key) and ResourceLoader.exists(TRACKS[key])

## Ready to play: in the game's files, or fetched.
static func has(key: String) -> bool:
	return fetched.has(key) or resident(key)

## A track the soundtrack has that must be fetched before it plays (the Web build).
static func remote(key: String) -> bool:
	return TRACKS.has(key) and not has(key)

static func stream(key: String) -> AudioStream:
	if fetched.has(key): return fetched[key]
	return load(TRACKS[key]) if resident(key) else null

## A fetched file's bytes as a looping track, or null when they are not Ogg Vorbis.
static func from_bytes(key: String, bytes: PackedByteArray) -> AudioStream:
	if bytes.size() < 4 or bytes.slice(0, 4).get_string_from_ascii() != "OggS": return null
	var track := AudioStreamOggVorbis.load_from_buffer(bytes)
	if track == null: return null
	track.loop = true
	track.resource_name = key
	fetched[key] = track
	return track

## The address of a track beside the Web page, its version in the query.
static func web_path(key: String) -> String:
	return "music/%s?v=%s" % [String(TRACKS[key]).get_file(), VERSIONS.get(key, "0")]

## The music's level for the session's settings: the Music slider (UI-11) and Mute.
static func level_db(settings: Dictionary) -> float:
	var level: float = 0.0 if bool(settings.get("sound_muted", false)) else float(settings.get("music_volume", 1.0))
	return MUSIC_DB + linear_to_db(maxf(level, 0.0001))
