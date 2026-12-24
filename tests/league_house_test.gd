extends RefCounted
## E22-L01: the eight-Division House League is the live production League.
## - The `house` content set loads content/leagues/house.json: eight Divisions with
##   rising targets, recurring rivals (rivals_recur), and two kits with loadouts.
## - Each boss plays one of its listed lanes, chosen by Division number.
## - Rival recurrence is refused without the League's opt-in.
## - The first clears of The Proprietor and Old Lou unlock House Special and Wood Grain.
## - The theme binds each Division's environment, the Championship stage and the lane
##   surfaces by manifest id.
const Soundtrack = preload("res://src/presentation/soundtrack.gd")
const ContentSet = preload("res://src/rules/content_set.gd")
const League = preload("res://src/rules/league_run.gd")
const LeagueTheme = preload("res://src/presentation/league_theme.gd")
const Contracts = preload("res://src/contracts/contracts.gd")

static func run() -> Array[String]:
	var failures: Array[String] = []
	var house: Dictionary = ContentSet.load_set("house")
	_expect(house.errors.is_empty() and ContentSet.DEFAULT == "house" and house.league_id == "league.house" and house.divisions.size() == 8,
		"the House League (eight Divisions) is the game's default content: %s" % str(house.errors), failures)
	var bosses: Array = house.divisions.map(func(d): return d.matches[2])
	_expect(bosses.map(func(b): return b.lane_condition) == ["lane_condition.house_oil", "lane_condition.dry_backend", "lane_condition.house_oil", "lane_condition.dry_backend",
		"lane_condition.house_oil", "lane_condition.dry_backend", "lane_condition.dry_backend", "lane_condition.dry_backend"],
		"each boss plays one of its listed lanes by Division: %s" % str(bosses.map(func(b): return b.lane_condition)), failures)
	_expect(house.divisions.all(func(d): return d.matches.slice(0, 2).all(func(m): return not m.has("lane_condition"))), "openers and features keep the standard pattern", failures)
	_expect(bosses.map(func(b): return b.rival) == ["rival.surveyor", "rival.custodian", "rival.proprietor", "rival.old_lou", "rival.surveyor", "rival.proprietor", "rival.old_lou", "rival.custodian_champion"],
		"the House rivals, three of them recurring, and the champion last", failures)
	_expect(house.kits.size() == 2 and house.kit.id == "kit.house" and house.kits[1].id == "kit.tournament" and house.kits[1].deck.size() == 4 and int(house.kits[1].money) == 10
		and house.kits[1].unlock == "gate.house_champion", "two kits: House (the default) and Tournament after the title", failures)
	var spec: Dictionary = Contracts.read_json("res://content/leagues/house.json")
	var strict := spec.duplicate(true)
	strict.erase("rivals_recur")
	_expect(League.validate(spec, house.catalogue).is_empty() and League.validate(strict, house.catalogue).any(func(e): return e.contains("boss repeated")),
		"rivals recur only with the League's opt-in", failures)
	var slice: Dictionary = ContentSet.load_set("slice")
	_expect(slice.errors.is_empty() and slice.divisions.size() == 2 and slice.unlocks == ContentSet.SLICE_UNLOCKS, "the two-Division slice stays, with its own registry", failures)
	var campaign: Dictionary = ContentSet.load_set("campaign", 7)
	_expect(campaign.errors.is_empty() and campaign.unlocks == ContentSet.UNLOCKS, "the campaign builds on the House content and the production registry", failures)
	var items := {}
	for item in house.catalogue.items:
		items[item.id] = item
	_expect(items["charm.house_special"].unlock.prerequisites == ["gate.proprietor_cleared"] and items["charm.wood_grain"].unlock.prerequisites == ["gate.old_lou_cleared"]
		and items["kit.tournament"].completeness.mechanics, "the two rival rewards wait for their gates; the Tournament Kit is landed", failures)
	_theme(failures)
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(label)

## CLUB-OPENING (owner, 2026-12-24: "the very beginning of the clubhouse.MP3 is cut
## off"): the track opens as the owner's file does, a breath and then the first note at
## 0.055 s, and its loop comes round to that same note out of a quiet end.
static func _clubhouse_opening(failures: Array[String]) -> void:
	var stream: AudioStream = Soundtrack.stream("clubhouse")
	var opening := _heard(stream, 0.0, 0.12)
	_expect(_peak(opening, 0.0, 0.045) < 0.05 and _peak(opening, 0.055, 0.12) > 0.1, "the Clubhouse track starts with its own first note", failures)
	var seam := _heard(stream, stream.get_length() - 0.02, 0.14)
	_expect(_peak(seam, 0.0, 0.065) < 0.05 and _peak(seam, 0.075, 0.14) > 0.1, "the Clubhouse track loops from a quiet end to its first note", failures)

## What a stream plays from a place on, for a number of seconds.
static func _heard(stream: AudioStream, from: float, seconds: float) -> PackedVector2Array:
	var playback := stream.instantiate_playback()
	playback.start(from)
	return playback.mix_audio(1.0, int(seconds * AudioServer.get_mix_rate()))

static func _peak(heard: PackedVector2Array, from: float, to: float) -> float:
	var loudest := 0.0
	for i in range(int(from * AudioServer.get_mix_rate()), mini(int(to * AudioServer.get_mix_rate()), heard.size())):
		loudest = maxf(loudest, maxf(absf(heard[i].x), absf(heard[i].y)))
	return loudest

static func _theme(failures: Array[String]) -> void:
	var theme = LeagueTheme.for_league("league.house")
	_expect(theme != null and LeagueTheme.for_league("league.unthemed") == null and theme.flank() == null, "the House League has a theme and keeps the House sky; Leagues without a theme have none", failures)
	if theme == null:
		return
	_expect(theme.stage(3, false).environment_id == "environment.league.house.division_03" and theme.stage(8, false).environment_id == "environment.league.house.division_08"
		and theme.stage(8, true).environment_id == "environment.league.house.championship", "stages: each Division, and the Championship for the final boss", failures)
	var stages: Array = theme.manifest.stages
	_expect(stages.all(func(s): return ResourceLoader.exists(theme._asset(s.environment_id))) and ResourceLoader.exists(theme._asset(theme.manifest.music.asset_id)),
		"every stage's environment and the music resolve", failures)
	# The owner's soundtrack (2026-11-16) takes precedence over the theme's own loop,
	# and the Championship stage has its own track.
	_expect(theme._track().resource_path == Soundtrack.TRACKS["league.house"], "the House League plays the owner's House track", failures)
	theme._championship = true
	_expect(theme._track().resource_path == Soundtrack.TRACKS.championship, "the Championship plays its own track", failures)
	var neon = LeagueTheme.for_league("league.neon")
	_expect(neon._track().resource_path == Soundtrack.TRACKS["league.neon"], "the Neon League plays the owner's Neon track", failures)
	for key in Soundtrack.TRACKS:
		if key == "awards" and not Soundtrack.has(key):
			continue # UI-22: the owner's ceremony track is still to come; the ceremony plays without it
		var stream: AudioStream = Soundtrack.stream(key)
		_expect(stream is AudioStreamOggVorbis and stream.loop and stream.get_length() > 120.0, "%s is a looping track over two minutes" % key, failures)
	_clubhouse_opening(failures)
	neon.free()
	theme.free()
