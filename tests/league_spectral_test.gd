extends RefCounted
## E22-L05 (W19-11): the Spectral League is live, fifth on the League Board, opened by any
## two of the House, Neon, Salvage and Royal titles (owner, 2026-12-22, LEAGUE-ACCESS).
## - The `spectral` content set loads content/leagues/spectral.json on the production
##   catalogue and registry: eight Divisions, E24a's targets, recurring rivals.
## - Openers keep House Oil; features from Division 2 and bosses from Division 3 play the
##   Mirror Line or the Ghost Line.
## - The Spectral Kit (initial) and the Séance Kit (the title) are landed, with their
##   interim loadouts until W19-12.
## - The registry lists the League with its four rival gates, its title and its three
##   mastery goals; the rewards wait for them; nothing is pending.
## - All 30 Spectral items are offered (the Echo Pin, the Ghost Ball and Wake the Dead
##   from Division 2).
## - The theme: nine painted rooms (Nano), Spectral's sign, a lane finish for every lane,
##   the flank, the pin deck, W19-10a's celebrations and stings, the trophy and plaques,
##   and the owner's Spectral track; the House frames.
const ContentSet = preload("res://src/rules/content_set.gd")
const LeagueTheme = preload("res://src/presentation/league_theme.gd")
const UiTheme = preload("res://src/presentation/house_ui_theme.gd")
const Soundtrack = preload("res://src/presentation/soundtrack.gd")
const Shop = preload("res://src/rules/shop.gd")
const UnlockGraph = preload("res://src/career/unlock_graph.gd")
const Clubhouse = preload("res://src/clubhouse/clubhouse_model.gd")
const Bootstrap = preload("res://src/bootstrap/bootstrap.gd")
const RivalArt = preload("res://src/presentation/rival_art.gd")
const LeagueLoading = preload("res://src/presentation/league_loading.gd")
const REWARDS := {"ball.revenant": "gate.hush_cleared", "pin.frost": "gate.winter_widow_cleared", "pin.phantom": "gate.wisp_cleared",
	"charm.requiem": "gate.spectral_champion_cleared", "ball.spectre": "gate.spectral_champion", "pin.bell": "gate.spectral_champion",
	"kit.seance": "gate.spectral_champion",
	"pin.echo": "gate.mastery_echo_chamber", "charm.choir": "gate.mastery_echo_chamber", "charm.bell_tower": "gate.mastery_echo_chamber",
	"ball_mod.second_echo": "gate.mastery_unbroken_silence", "charm.vow_of_silence": "gate.mastery_unbroken_silence", "charm.stillness": "gate.mastery_unbroken_silence",
	"ball.ghost": "gate.mastery_last_light", "charm.ember": "gate.mastery_last_light", "charm.wick": "gate.mastery_last_light"}
const SPECTRAL := ["ball.revenant", "pin.frost", "pin.phantom", "charm.requiem", "ball.spectre", "pin.bell",
	"ball.wraith", "ball_mod.phase_coat", "charm.haunting", "charm.reflection", "charm.last_rites", "charm.second_sight", "charm.vigil",
	"consumable.ghost_step", "consumable.echo_call", "consumable.changeling", "consumable.still_air",
	"pin.echo", "charm.choir", "charm.bell_tower", "ball_mod.second_echo", "charm.vow_of_silence", "charm.stillness", "ball.ghost", "charm.ember", "charm.wick",
	"consumable.apparition", "charm.ouija_ball", "shop_upgrade.clairvoyance", "shop_upgrade.wake_the_dead"]
## Pack 1 (AV-SP1): the unlock spine's art. The rest is pack 2 (W19-13).
const DRAWN := ["ball.revenant", "ball.spectre", "charm.requiem", "pin.frost", "pin.phantom", "pin.bell"]
const RIVALS := ["rival.hush", "rival.winter_widow", "rival.wisp", "rival.winter_widow_champion"]
const TITLES := ["gate.house_champion", "gate.neon_champion", "gate.salvage_champion", "gate.royal_champion"]

static func run() -> Array[String]:
	var failures: Array[String] = []
	var spectral: Dictionary = ContentSet.load_set("spectral")
	var house: Dictionary = ContentSet.load_set("house")
	_expect(spectral.errors.is_empty() and spectral.league_id == "league.spectral" and spectral.name == "Spectral League" and spectral.divisions.size() == 8
		and spectral.unlocks == ContentSet.UNLOCKS and spectral.catalogue.items.size() == house.catalogue.items.size() and spectral.opens == "",
		"the Spectral League (eight Divisions) loads on the production catalogue and registry, and opens nothing alone: %s" % str(spectral.errors), failures)
	_expect(ContentSet.PENDING.is_empty() and "spectral" in ContentSet.LEAGUES, "no Spectral item is pending (nor any League's since Foundry went live, W20-12); Spectral's kits carry like the other Leagues' (KIT-1)", failures)
	var targets := func(set_data): return set_data.divisions.map(func(d): return d.matches.map(func(m): return int(m.target)))
	_expect(targets.call(spectral) == targets.call(house), "its provisional targets follow E24a's curve", failures)
	_expect(spectral.divisions.all(func(d): return not d.matches[0].has("lane_condition")), "openers keep House Oil", failures)
	var lanes: Array = spectral.divisions.map(func(d): return [d.matches[1].get("lane_condition", ""), d.matches[2].get("lane_condition", "")])
	_expect(lanes.slice(2).all(func(l): return l[1] in ["lane_condition.mirror", "lane_condition.ghost_line"]) and lanes.slice(1).all(func(l): return l[0] in ["lane_condition.mirror", "lane_condition.ghost_line"]),
		"features from Division 2 and bosses from Division 3 play a Spectral lane: %s" % str(lanes), failures)
	_expect(spectral.divisions.map(func(d): return d.matches[2].rival) == ["rival.hush", "rival.winter_widow", "rival.wisp", "rival.hush", "rival.winter_widow",
		"rival.wisp", "rival.hush", "rival.winter_widow_champion"], "the Hush, the Winter Widow and Wisp recur; the champion is last", failures)
	var seance: Dictionary = spectral.kits[1]
	_expect(spectral.kits.size() == 2 and spectral.kit.id == "kit.spectral" and spectral.kit.unlock == "initial"
		and spectral.kit.pins == ["pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood"]
		and spectral.kit.deck.count("ball.wraith") == 2 and spectral.kit.deck.count("ball.hook") == 2 and spectral.kit.deck.count("ball.spare_ball") == 2 and int(spectral.kit.money) == 6
		and seance.id == "kit.seance" and seance.unlock == "gate.spectral_champion"
		and seance.pins == ["pin.wood", "pin.frost", "pin.frost", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood"]
		and seance.deck.count("ball.revenant") == 2 and seance.deck.count("ball.wraith") == 2 and seance.deck.size() == 4 and int(seance.money) == 6
		and spectral.kits.all(func(k): return ContentSet.validate_kit(k, spectral.catalogue).is_empty()),
		"W19-12 (owner, 2026-12-14): the Spectral Kit (ten Wood pins; two Wraith, Hook and Spare Balls; $6) is initial and the Séance Kit (Frost Pins at 2 and 3; two Revenant and two Wraith Balls; $6) waits for the title", failures)
	var items := {}
	for item in spectral.catalogue.items:
		items[item.id] = item
	_expect(items["kit.spectral"].completeness.mechanics and items["kit.seance"].completeness.mechanics and items["kit.seance"].unlock.kind == "championship",
		"both kits are landed", failures)
	_expect(SPECTRAL.all(func(id): return float(items[id].pool_weight) == 1.0), "all 30 Spectral items are offered", failures)
	_expect(["pin.echo", "ball.ghost", "shop_upgrade.wake_the_dead"].all(func(id): return int(items[id].earliest_division) == 2)
		and SPECTRAL.filter(func(id): return int(items[id].earliest_division) != 1).size() == 3, "the Echo Pin, the Ghost Ball and Wake the Dead from Division 2; the rest from Division 1", failures)
	for id in REWARDS:
		_expect(items[id].unlock.kind != "initial" and items[id].unlock.prerequisites == [REWARDS[id]], "%s waits for %s" % [id, REWARDS[id]], failures)
	_expect(SPECTRAL.filter(func(id): return items[id].unlock.kind == "initial").size() == 15, "the other fifteen are initial (E17-L05's plan)", failures)
	_registry(failures)
	_specialists(spectral, failures)
	_art(items, failures)
	_theme(spectral, failures)
	return failures

## The registry: any two of the four titles open it (LEAGUE-ACCESS); the Board says so (G4).
static func _registry(failures: Array[String]) -> void:
	var graph: Dictionary = ContentSet.career_graph()
	_expect(graph.get("errors", []).is_empty() and graph.leagues.has("league.spectral") and graph.get("league_of_set", {}).get("spectral", "") == "league.spectral",
		"the registry lists the Spectral League: %s" % str(graph.get("errors", [])), failures)
	var fresh := {"unlocked": [], "first_clears": {}, "championships": {}, "mastery": {}, "records": {}}
	_expect(UnlockGraph.league_access(graph, fresh, "league.spectral") == "Locked: Needs 2 of: House League champion, Neon League champion, Salvage League champion, Royal League champion",
		"it is locked for a new Career, naming the four titles: %s" % UnlockGraph.league_access(graph, fresh, "league.spectral"), failures)
	var row: Dictionary = Clubhouse.board(fresh, graph).filter(func(r): return r.id == "league.spectral")[0]
	_expect(row.access == "Locked: 2 of these: Win the House League; Win the Neon League; Win the Salvage League; Win the Royal League",
		"the League Board's lock text names two of the four titles (G4): %s" % row.access, failures)
	# LEAGUE-ACCESS (owner, 2026-12-22: "Two titles unlock Spectral"): any two of the four.
	var crowned := fresh.duplicate(true)
	for k in TITLES.size():
		var one: String = TITLES[k]
		crowned.unlocked = [one]
		var text := UnlockGraph.league_access(graph, crowned, "league.spectral")
		_expect(text.begins_with("Locked: Needs 1 more of: ") and not text.contains(graph.gates[one].name), "%s alone does not open it, and is not asked for again: %s" % [one, text], failures)
		var two: Array = [one, TITLES[(k + 1) % 4]]
		crowned.unlocked = two
		_expect(UnlockGraph.league_access(graph, crowned, "league.spectral").is_empty(), "%s open it" % " and ".join(two), failures)
	crowned.unlocked = []
	crowned.records = {"league.house": {"best_division": 8}, "league.neon": {"best_division": 8}, "league.salvage": {"best_division": 8}, "league.royal": {"best_division": 8}}
	_expect(not UnlockGraph.league_access(graph, crowned, "league.spectral").is_empty(), "reaching Division 8 does not open it (Royal's route only)", failures)
	_expect(UnlockGraph.opened_by(graph, TITLES.slice(0, 2), [TITLES[1]]) == ["league.spectral"]
		and not UnlockGraph.opened_by(graph, TITLES.slice(0, 1), [TITLES[0]]).has("league.spectral")
		and not UnlockGraph.opened_by(graph, TITLES.slice(0, 3), [TITLES[2]]).has("league.spectral"),
		"the award page names Spectral for the run whose title is the second, not the first or third", failures)
	crowned.records = {}
	crowned.unlocked = ["gate.house_champion", "gate.spectral_champion", "gate.hush_cleared", "gate.royal_champion_cleared"]
	_expect(not UnlockGraph.league_access(graph, crowned, "league.spectral").is_empty(), "other gates do not count toward it", failures)
	for gate in REWARDS.values():
		_expect(graph.gates.has(gate), "%s is registered" % gate, failures)
	var goals: Array = graph.objectives.filter(func(o): return o.id in ["mastery.echo_chamber", "mastery.unbroken_silence", "mastery.last_light"])
	_expect(goals.size() == 3 and goals.filter(func(o): return o.scope == "career").size() == 2, "its three mastery goals are registered (Echo Chamber and Last Light across the Career, Unbroken Silence within a run)", failures)
	_expect(Bootstrap.kit_lock(graph, "gate.spectral_champion") == "Win the Spectral League title", "KIT-FIX: the Séance Kit reads 'win the Spectral League title'", failures)

static func _specialists(spectral: Dictionary, failures: Array[String]) -> void:
	_expect(spectral.specialists.tags == ["retrigger", "echo", "phase", "order"] and int(spectral.specialists.weight) == 2, "Spectral names its specialist tags", failures)
	var biased = Shop.create(spectral.catalogue, 11)
	biased.specialists = spectral.specialists
	var items := {}
	for item in spectral.catalogue.items:
		items[item.id] = item
	var tagged: Array = SPECTRAL.filter(func(id): return spectral.specialists.tags.any(func(t): return t in items[id].synergy_tags))
	_expect(tagged.size() >= 10 and tagged.all(func(id): return biased.pool_weight(items[id]) == 2.0), "a specialist counts twice in Spectral: %s" % str(tagged), failures)

## The art: pack 1's six spine items and pack 2's other 22 (W19-13) have every art
## slot (pins and balls their in-play look) and the flag; the Ghost Ball and the Echo
## Pin keep E17-D01's art; the three ribbons and both kits have theirs; the rivals have
## sheets and plaques.
static func _art(items: Dictionary, failures: Array[String]) -> void:
	var drawn: Array = SPECTRAL.filter(func(id): return id not in ["ball.ghost", "pin.echo"])
	_expect(drawn.size() == 28, "28 Spectral items have Spectral's Nano art (%d)" % drawn.size(), failures)
	for id in drawn:
		var a: Dictionary = items[id].assets
		var slots := ["icon", "card", "rarity_treatment", "reduced_motion"] + (["in_play"] if items[id].category in ["pin", "ball"] else [])
		var sheet := "source.spectral_items.png" if id in DRAWN else "source.spectral_items_2.png"
		_expect(items[id].completeness.artwork and slots.all(func(s): return ResourceLoader.exists(a[s]))
			and (load(a.card) as AtlasTexture).atlas.resource_path.ends_with(sheet), "%s: its Nano art resolves (%s)" % [id, sheet], failures)
	for goal in ["echo_chamber", "unbroken_silence", "last_light"]:
		_expect(ResourceLoader.exists("res://assets/clubhouse/ribbon.%s.png" % goal), "the %s ribbon is drawn" % goal, failures)
	for kit in ["kit.spectral", "kit.seance"]:
		var a: Dictionary = items[kit].assets
		_expect(items[kit].completeness.artwork and ["icon", "card", "rarity_treatment", "reduced_motion"].all(func(s): return ResourceLoader.exists(a[s]))
			and (load(a.card) as AtlasTexture).atlas.resource_path == "res://assets/items/kits/%s.png" % kit, "%s: its Nano art resolves (G8)" % kit, failures)
	for look in [["pin.frost", 0], ["pin.phantom", 1], ["pin.bell", 2], ["ball.revenant", 3], ["ball.spectre", 4], ["ball.wraith", 5], ["ball.ghost", 6]]:
		var material: Material = load(items[look[0]].assets.in_play)
		_expect(material is ShaderMaterial and int(material.get_shader_parameter("identity")) == look[1] and not "TIME" in material.shader.code, "%s's in-play look is its own, and static" % look[0], failures)
	for rival in RIVALS:
		_expect(RivalArt.portrait(rival, "defeated") != null and ResourceLoader.exists("res://assets/clubhouse/plaque.%s.png" % rival.trim_prefix("rival.")),
			"%s has its sheet and plaque" % rival, failures)

## The theme bound live.
static func _theme(spectral: Dictionary, failures: Array[String]) -> void:
	var theme = LeagueTheme.for_league("league.spectral")
	var fixture = LeagueTheme.for_league("league.spectral_c34")
	_expect(theme != null and fixture != null and fixture.manifest == theme.manifest, "the Spectral League has a theme, and its C34 fixture wears it", failures)
	if fixture != null: fixture.free()
	if theme == null:
		return
	_expect(range(1, 9).all(func(d): return theme.stage(d, false).environment_id == "environment.league.spectral.division_%02d" % d)
		and theme.stage(8, true).environment_id == "environment.league.spectral.championship"
		and theme.manifest.stages.all(func(s): return ResourceLoader.exists(theme._asset(s.environment_id)) and ResourceLoader.exists(theme._asset(s.backdrop_id))),
		"stages: each Division's painted room and the Championship resolve", failures)
	for stage in ["division_03", "championship"]:
		var room: Node3D = (load(theme._asset("environment.league.spectral." + stage)) as PackedScene).instantiate()
		room._ready()
		var board: MeshInstance3D = room.get_node_or_null("DivisionSign")
		var material: ShaderMaterial = board.material_override if board != null else null
		_expect(room.get_node_or_null("SpectralBackdrop") != null and room.get_node("LeagueTitle").text == "SPECTRAL"
			and room.get_node("DivisionTitle").text == ("CHAMPIONSHIP" if stage == "championship" else "DIVISION 03")
			and material != null and int(material.get_shader_parameter("style")) == 4 and material.get_shader_parameter("championship") == (stage == "championship"),
			"%s: the painted wall and Spectral's own sign" % stage, failures)
		room.free()
	var listed := {}
	for d in spectral.divisions:
		for m in d.matches:
			listed[m.get("lane_condition", "lane_condition.house_oil")] = true
	var finishes: Array = theme.manifest.lanes.map(func(l): return l.condition_id)
	_expect(listed.keys().size() == 3 and listed.keys().all(func(c): return c in finishes) and theme.manifest.lanes.all(func(l): return ResourceLoader.exists(theme._asset(l.visual_id))),
		"every lane the League lists has a finish: %s" % str(listed.keys()), failures)
	var oil: ShaderMaterial = load(theme._asset("lane_visual.lane_condition.house_oil"))
	_expect(oil != null and int(oil.get_shader_parameter("finish")) == 0 and not "TIME" in oil.shader.code, "House Oil plays on Spectral's boards, a static shader", failures)
	_expect(Soundtrack.has("league.spectral") and Soundtrack.TRACKS["league.spectral"] == "res://assets/audio/music/spectral.ogg", "the music is the owner's Spectral track", failures)
	var music: AudioStream = Soundtrack.stream("league.spectral")
	_expect(music is AudioStreamOggVorbis and music.loop and music.get_length() > 60.0, "the Spectral track is a looping OGG", failures)
	_expect(ResourceLoader.exists(theme.manifest.pin_deck) and ResourceLoader.exists(theme._asset("trophy.spectral")), "the pin deck and the trophy resolve", failures)
	var deck: ShaderMaterial = load(theme.manifest.pin_deck)
	_expect(deck != null and not "TIME" in deck.shader.code, "the pin deck is static", failures)
	_expect(bool(theme.manifest.get("celebrations_complete", false)) and LeagueTheme.celebration_gaps(theme.manifest, RIVALS).is_empty(),
		"W19-10a's celebrations are bound: five strikes, five spares, two per rival", failures)
	var scene_list: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/ui/alley_screen/spectral/celebrations.json"))
	_expect(theme.manifest.celebrations == scene_list.celebrations and theme.manifest.celebration_sounds == scene_list.celebration_sounds,
		"the manifest's celebrations are the scene list beside them", failures)
	for event in ["strike", "spare", "boss_defeated"]:
		var sting: AudioStream = load(theme.manifest.celebration_sounds[event])
		_expect(sting != null and sting.get_length() > 0.5 and sting.get_length() < 1.4, "the %s sting resolves" % event, failures)
	# Every storyboard plays, finishes and skips on the UI-A9-H contract.
	var scenes: Array = theme.manifest.celebrations.strike + theme.manifest.celebrations.spare
	for rival in RIVALS: scenes += theme.manifest.celebrations.boss_defeated[rival]
	var variants := {}
	for path in scenes:
		var node: Control = (load(path) as PackedScene).instantiate()
		node._ready()
		node.play({"rival_id": "rival.wisp", "rival_name": "Wisp", "reduced_motion": true})
		var done := [false]
		node.finished.connect(func(): done[0] = true)
		node.skip()
		_expect(done[0] and node.size == Vector2(252, 90) and node.duration() >= 1.6, "%s plays and skips" % path.get_file(), failures)
		variants[node.variant] = true
		node.free()
	_expect(variants.size() == 18, "eighteen distinct storyboards", failures)
	var flank: Control = theme.flank()
	_expect(flank != null and "reduced" in flank and flank.get_meta("backdrop_id") == "backdrop.ui.spectral.normal", "the flank backdrop loads and can be stilled", failures)
	if flank != null: flank.free()
	theme.free()
	_expect(LeagueLoading.lines_for("spectral").size() == 6 and LeagueLoading.lines_for("spectral") != LeagueLoading.lines_for("house"), "the loading screen has Spectral's own lines", failures)
	UiTheme.use_kit("league.spectral")
	_expect(UiTheme.kit_id() == "house", "Spectral has no frame kit of its own: it keeps the House frames", failures)
	UiTheme.use_kit("")

static func _expect(condition: bool, message: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(message)
