extends RefCounted
## E22-L04: the Royal League is live, fourth on the League Board, opened by any one of the
## House, Neon and Salvage titles or by reaching Division 8 in two of those Leagues
## (owner, 2026-12-22, LEAGUE-ACCESS).
## - The `royal` content set loads content/leagues/royal.json on the production
##   catalogue and registry: eight Divisions, the House League's targets, recurring rivals.
## - Openers keep House Oil; features and bosses play their listed lane.
## - The Royal Kit (initial) and the Court Kit (the Royal title) are landed; the Royal Kit
##   has the House Kit's loadout and the Court Kit E17-L04's until KIT-2 (owner, 2026-12-08).
## - The registry lists the League behind the House title, with its four rival gates, its
##   title and its three mastery goals; the rewards wait for them; nothing is pending.
## - All 27 Royal items are offered (Spearhead, Sash and Treasury from Division 2).
## - KIT-FIX: a locked kit names its own gate (the Court Kit: the Royal League title).
## - The theme: nine painted rooms (Nano), Royal's sign, a lane finish for every lane,
##   the flank, the pin deck, the celebrations and stings, the trophy and plaques, and
##   the owner's Royal track (W18-8); the House frames.
const ContentSet = preload("res://src/rules/content_set.gd")
const LeagueTheme = preload("res://src/presentation/league_theme.gd")
const UiTheme = preload("res://src/presentation/house_ui_theme.gd")
const Soundtrack = preload("res://src/presentation/soundtrack.gd")
const Shop = preload("res://src/rules/shop.gd")
const UnlockGraph = preload("res://src/career/unlock_graph.gd")
const Clubhouse = preload("res://src/clubhouse/clubhouse_model.gd")
const Bootstrap = preload("res://src/bootstrap/bootstrap.gd")
const RivalArt = preload("res://src/presentation/rival_art.gd")
const REWARDS := {"pin.throne": "gate.lord_tally_cleared", "consumable.heralds_call": "gate.herald_cleared", "ball.regent": "gate.duchess_cleared",
	"charm.bookends": "gate.royal_champion_cleared", "pin_mod.sash": "gate.royal_champion", "kit.court": "gate.royal_champion",
	"ball.orb": "gate.mastery_head_of_the_table", "charm.chamberlain": "gate.mastery_head_of_the_table",
	"charm.single_combat": "gate.mastery_one_shot", "charm.grace": "gate.mastery_one_shot",
	"pin.signet": "gate.mastery_crown_jewels", "charm.regalia": "gate.mastery_crown_jewels", "charm.royal_mint": "gate.mastery_crown_jewels"}
const ROYAL := ["pin.page", "pin.throne", "consumable.heralds_call", "ball.regent", "pin_mod.sash", "charm.bookends",
	"pin.marble", "pin.coffer", "ball.scepter", "pin_mod.spearhead", "charm.precedence", "charm.heirloom", "charm.coronation",
	"charm.rear_guard", "charm.sentries", "charm.rank_and_file", "consumable.second_audience", "consumable.royal_decree",
	"shop_upgrade.royal_warrant", "shop_upgrade.treasury",
	"ball.orb", "charm.chamberlain", "charm.single_combat", "charm.grace", "pin.signet", "charm.regalia", "charm.royal_mint"]
const RIVALS := ["rival.lord_tally", "rival.herald", "rival.duchess", "rival.duchess_champion"]

static func run() -> Array[String]:
	var failures: Array[String] = []
	var royal: Dictionary = ContentSet.load_set("royal")
	var house: Dictionary = ContentSet.load_set("house")
	_expect(royal.errors.is_empty() and royal.league_id == "league.royal" and royal.name == "Royal League" and royal.divisions.size() == 8
		and royal.unlocks == ContentSet.UNLOCKS and royal.catalogue.items.size() == house.catalogue.items.size() and royal.opens == "",
		"the Royal League (eight Divisions) loads on the production catalogue and registry, and opens nothing: %s" % str(royal.errors), failures)
	_expect(not ContentSet.PENDING.has("league.royal") and ContentSet.PENDING.is_empty(), "no Royal item is pending, nor any League's since Foundry went live (W20-12)", failures)
	var targets := func(set_data): return set_data.divisions.map(func(d): return d.matches.map(func(m): return int(m.target)))
	_expect(targets.call(royal) == targets.call(house), "its provisional targets follow the House League's", failures)
	_expect(royal.divisions.all(func(d): return not d.matches[0].has("lane_condition")), "openers keep House Oil", failures)
	var lanes: Array = royal.divisions.map(func(d): return [d.matches[1].get("lane_condition", ""), d.matches[2].get("lane_condition", "")])
	_expect(lanes.slice(2).all(func(l): return l[1] != "lane_condition.house_oil") and lanes.slice(1).all(func(l): return l[0] in ["lane_condition.inlay", "lane_condition.crowned"]),
		"features from Division 2 and bosses from Division 3 play a Royal lane: %s" % str(lanes), failures)
	_expect(royal.divisions.map(func(d): return d.matches[2].rival) == ["rival.lord_tally", "rival.herald", "rival.duchess", "rival.lord_tally", "rival.herald",
		"rival.duchess", "rival.lord_tally", "rival.duchess_champion"], "Lord Tally, the Herald and the Duchess recur; the champion is last", failures)
	var court: Dictionary = royal.kits[1]
	_expect(royal.kits.size() == 2 and royal.kit.id == "kit.royal" and royal.kit.unlock == "initial" and int(royal.kit.money) == 5
		and royal.kit.pins == ["pin.wood", "pin.page", "pin.page", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood"]
		and royal.kit.deck.count("ball.scepter") == 2 and royal.kit.deck.count("ball.hook") == 2 and royal.kit.deck.count("ball.hammer") == 2
		and court.id == "kit.court" and court.unlock == "gate.royal_champion" and court.pins[0] == "pin.throne" and court.pins[6] == "pin.coffer" and court.pins[9] == "pin.coffer"
		and court.deck.count("ball.regent") == 2 and court.deck.count("ball.scepter") == 2 and int(court.money) == 10
		and royal.kits.all(func(k): return ContentSet.validate_kit(k, royal.catalogue).is_empty()),
		"KIT-2 (owner, 2026-12-08): the Royal Kit (Page Pins at 2 and 3, two Scepter, Hook and Hammer Balls, $5) is initial; the Court Kit (a Throne head pin, Coffer Pins at 7 and 10, two Regent and two Scepter Balls, $10) waits for the title", failures)
	var items := {}
	for item in royal.catalogue.items:
		items[item.id] = item
	_expect(items["kit.royal"].completeness.mechanics and items["kit.court"].completeness.mechanics and items["kit.court"].unlock.kind == "championship",
		"both kits are landed", failures)
	_expect(ROYAL.all(func(id): return float(items[id].pool_weight) == 1.0), "all 27 Royal items are offered", failures)
	_expect(["pin_mod.spearhead", "pin_mod.sash", "shop_upgrade.treasury"].all(func(id): return int(items[id].earliest_division) == 2)
		and ROYAL.filter(func(id): return int(items[id].earliest_division) != 1).size() == 3, "Spearhead, Sash and Treasury from Division 2; the rest from Division 1", failures)
	for id in REWARDS:
		_expect(items[id].unlock.kind != "initial" and items[id].unlock.prerequisites == [REWARDS[id]], "%s waits for %s" % [id, REWARDS[id]], failures)
	_expect(ROYAL.filter(func(id): return items[id].unlock.kind == "initial").size() == 15, "the other fifteen are initial", failures)
	var graph: Dictionary = ContentSet.career_graph()
	_expect(graph.get("errors", []).is_empty() and graph.leagues.has("league.royal") and graph.get("league_of_set", {}).get("royal", "") == "league.royal",
		"the registry lists the Royal League: %s" % str(graph.get("errors", [])), failures)
	var fresh := {"unlocked": [], "first_clears": {}, "championships": {}, "mastery": {}, "records": {}}
	_expect(UnlockGraph.league_access(graph, fresh, "league.royal") == "Locked: Needs 1 of: House League champion, Neon League champion, Salvage League champion. Or Division 8 reached in 2 of: House League, Neon League, Salvage League",
		"it is locked for a new Career, naming the three titles and the reach route: %s" % UnlockGraph.league_access(graph, fresh, "league.royal"), failures)
	# LEAGUE-ACCESS (owner, 2026-12-22: "One title (or two D8s) unlocks Royal"; "not
	# clearing D8s, getting to D8"): any one of the first three titles opens it ...
	var crowned := fresh.duplicate(true)
	for one in ["gate.house_champion", "gate.neon_champion", "gate.salvage_champion"]:
		crowned.unlocked = [one]
		_expect(UnlockGraph.league_access(graph, crowned, "league.royal").is_empty(), "%s alone opens it" % one, failures)
	# ... or reaching Division 8 (the record's best Division) in two of those Leagues.
	var reach := func(records: Dictionary) -> String:
		var career := fresh.duplicate(true)
		for id in records: career.records[id] = {"best_division": records[id]}
		return UnlockGraph.league_access(graph, career, "league.royal")
	_expect(reach.call({"league.house": 8}) == "Locked: Needs 1 of: House League champion, Neon League champion, Salvage League champion. Or Division 8 reached in 1 more of: Neon League, Salvage League",
		"Division 8 in one League: one more to go, and that League is not asked for again: %s" % reach.call({"league.house": 8}), failures)
	_expect(not reach.call({"league.house": 8, "league.neon": 7}).is_empty() and not reach.call({"league.house": 8, "league.spectral": 8, "league.royal": 8}).is_empty(),
		"Division 7 is not enough, and only the House, Neon and Salvage Leagues count", failures)
	for pair in [["league.house", "league.neon"], ["league.house", "league.salvage"], ["league.neon", "league.salvage"]]:
		_expect(reach.call({pair[0]: 8, pair[1]: 8}).is_empty(), "Division 8 in the %s and %s Leagues opens it" % pair, failures)
	_expect(UnlockGraph.opened_by(graph, ["gate.house_champion"], ["gate.house_champion"]) == ["league.royal"]
		and not UnlockGraph.opened_by(graph, ["gate.house_champion", "gate.neon_champion"], ["gate.neon_champion"]).has("league.royal")
		and not UnlockGraph.opened_by(graph, ["gate.house_champion"], ["gate.house_champion"], {"league.neon": {"best_division": 8}, "league.salvage": {"best_division": 8}}).has("league.royal"),
		"the award page names Royal for the run whose title is the first, not a later one, nor when Division 8 had opened it already", failures)
	var two := {"league.house": {"best_division": 8}, "league.neon": {"best_division": 8}}
	_expect(UnlockGraph.opened_by_reach(graph, [], two, "league.neon", 7) == ["league.royal"] and UnlockGraph.opened_by_reach(graph, [], two, "league.neon", 8).is_empty()
		and UnlockGraph.opened_by_reach(graph, [], {"league.neon": {"best_division": 8}}, "league.neon", 7).is_empty()
		and UnlockGraph.opened_by_reach(graph, ["gate.salvage_champion"], two, "league.neon", 7).is_empty(),
		"the lab says Royal is open when a run first reaches Division 8 in the second League, not the first, nor again, nor once a title had opened it", failures)
	_expect(Clubhouse.gate_rewards(graph, ["gate.neon_champion"]).ends_with("the Royal League and a step toward the Spectral League and Foundry League."), "the Neon title's sheet: %s" % Clubhouse.gate_rewards(graph, ["gate.neon_champion"]), failures)
	crowned.unlocked = ["gate.house_champion_cleared", "gate.royal_champion", "gate.spectral_champion"]
	_expect(not UnlockGraph.league_access(graph, crowned, "league.royal").is_empty(), "other gates do not count toward it", failures)
	for gate in REWARDS.values():
		_expect(graph.gates.has(gate), "%s is registered" % gate, failures)
	var goals: Array = graph.objectives.filter(func(o): return o.id in ["mastery.head_of_the_table", "mastery.one_shot", "mastery.crown_jewels"])
	_expect(goals.size() == 3 and goals.all(func(o): return o.scope == "attempt"), "its three mastery goals are registered, each within a run", failures)
	_kit_lock(graph, failures)
	_specialists(royal, failures)
	_art(items, failures)
	_theme(royal, failures)
	return failures

## KIT-FIX: the locked kit's label names its own gate.
static func _kit_lock(graph: Dictionary, failures: Array[String]) -> void:
	_expect(Bootstrap.kit_lock(graph, "gate.royal_champion") == "Win the Royal League title", "the Court Kit reads 'win the Royal League title'", failures)
	_expect(Bootstrap.kit_lock(graph, "gate.house_champion") == "Win the House League title", "the Tournament Kit still reads 'win the House League title'", failures)
	_expect(Bootstrap.kit_lock(graph, "gate.lord_tally_cleared") == "Needs Lord Tally cleared", "a gate that is no title is named", failures)

static func _specialists(royal: Dictionary, failures: Array[String]) -> void:
	_expect(royal.specialists.tags == ["positional", "value", "strike", "crown"] and int(royal.specialists.weight) == 2, "Royal names its specialist tags", failures)
	var biased = Shop.create(royal.catalogue, 11)
	biased.specialists = royal.specialists
	var items := {}
	for item in royal.catalogue.items:
		items[item.id] = item
	var tagged: Array = ROYAL.filter(func(id): return royal.specialists.tags.any(func(t): return t in items[id].synergy_tags))
	_expect(not tagged.is_empty() and tagged.all(func(id): return biased.pool_weight(items[id]) == 2.0), "a specialist counts twice in Royal: %s" % str(tagged), failures)

## The Nano art: all 27 items (pack 1's 13, W18-5's 14) have every art slot (pins and
## balls their in-play look) and the flag; the rivals have sheets and plaques; the three
## mastery goals have their Clubhouse ribbons.
static func _art(items: Dictionary, failures: Array[String]) -> void:
	var drawn := ["pin.page", "pin.throne", "pin.marble", "pin.coffer", "ball.regent", "ball.scepter", "pin_mod.sash", "pin_mod.spearhead",
		"consumable.heralds_call", "charm.bookends", "charm.precedence", "charm.heirloom", "charm.coronation",
		"ball.orb", "pin.signet", "consumable.second_audience", "consumable.royal_decree", "shop_upgrade.royal_warrant", "shop_upgrade.treasury",
		"charm.chamberlain", "charm.rear_guard", "charm.sentries", "charm.rank_and_file", "charm.single_combat", "charm.grace", "charm.regalia", "charm.royal_mint"]
	for id in drawn:
		var a: Dictionary = items[id].assets
		var slots := ["icon", "card", "rarity_treatment", "reduced_motion"] + (["in_play"] if items[id].category in ["pin", "ball"] else [])
		_expect(items[id].completeness.artwork and slots.all(func(s): return ResourceLoader.exists(a[s])), "%s: its Nano art resolves" % id, failures)
	_expect(drawn.size() == 27 and ROYAL.all(func(id): return id in drawn), "every Royal item has its Nano art", failures)
	for look in [["pin.throne", 1], ["ball.orb", 6], ["pin.signet", 7]]:
		var material: Material = load(items[look[0]].assets.in_play)
		_expect(material is ShaderMaterial and int(material.get_shader_parameter("identity")) == look[1] and not "TIME" in material.shader.code, "%s's in-play look is its own, and static" % look[0], failures)
	for goal in ["head_of_the_table", "one_shot", "crown_jewels"]:
		_expect(ResourceLoader.exists("res://assets/clubhouse/ribbon.%s.png" % goal), "mastery.%s has its Clubhouse ribbon" % goal, failures)
	for rival in RIVALS:
		_expect(RivalArt.portrait(rival, "defeated") != null and ResourceLoader.exists("res://assets/clubhouse/plaque.%s.png" % rival.trim_prefix("rival.")),
			"%s has its sheet and plaque" % rival, failures)

## The theme bound live.
static func _theme(royal: Dictionary, failures: Array[String]) -> void:
	var theme = LeagueTheme.for_league("league.royal")
	_expect(theme != null, "the Royal League has a theme", failures)
	if theme == null:
		return
	_expect(range(1, 9).all(func(d): return theme.stage(d, false).environment_id == "environment.league.royal.division_%02d" % d)
		and theme.stage(8, true).environment_id == "environment.league.royal.championship"
		and theme.manifest.stages.all(func(s): return ResourceLoader.exists(theme._asset(s.environment_id)) and ResourceLoader.exists(theme._asset(s.backdrop_id))),
		"stages: each Division's painted room and the Championship resolve", failures)
	for stage in ["division_03", "championship"]:
		var room: Node3D = (load(theme._asset("environment.league.royal." + stage)) as PackedScene).instantiate()
		room._ready()
		var board: MeshInstance3D = room.get_node_or_null("DivisionSign")
		var material: ShaderMaterial = board.material_override if board != null else null
		_expect(room.get_node_or_null("RoyalBackdrop") != null and room.get_node("LeagueTitle").text == "ROYAL"
			and room.get_node("DivisionTitle").text == ("CHAMPIONSHIP" if stage == "championship" else "DIVISION 03")
			and material != null and int(material.get_shader_parameter("style")) == 3 and material.get_shader_parameter("championship") == (stage == "championship"),
			"%s: the painted wall and Royal's own sign" % stage, failures)
		room.free()
	var listed := {}
	for d in royal.divisions:
		for m in d.matches:
			listed[m.get("lane_condition", "lane_condition.house_oil")] = true
	var finishes: Array = theme.manifest.lanes.map(func(l): return l.condition_id)
	_expect(listed.keys().all(func(c): return c in finishes) and theme.manifest.lanes.all(func(l): return ResourceLoader.exists(theme._asset(l.visual_id))),
		"every lane the League lists has a finish: %s" % str(listed.keys()), failures)
	var crowned: ShaderMaterial = load(theme._asset("lane_visual.lane_condition.crowned"))
	_expect(crowned != null and int(crowned.get_shader_parameter("finish")) == 2 and not "TIME" in crowned.shader.code, "the Crowned Lane's finish is a static shader", failures)
	_expect(Soundtrack.has("league.royal") and Soundtrack.TRACKS["league.royal"] == "res://assets/audio/music/royal.ogg", "the music is the owner's Royal track (W18-8)", failures)
	var royal_music: AudioStream = Soundtrack.stream("league.royal")
	_expect(royal_music is AudioStreamOggVorbis and royal_music.loop and royal_music.get_length() > 150.0, "the Royal track is a looping OGG of about 2 min 39 s", failures)
	_expect(ResourceLoader.exists(theme.manifest.pin_deck) and ResourceLoader.exists(theme._asset("trophy.royal")), "the pin deck and the trophy resolve", failures)
	_expect(bool(theme.manifest.get("celebrations_complete", false)) and LeagueTheme.celebration_gaps(theme.manifest, RIVALS).is_empty(),
		"the celebrations are complete: five strikes, five spares, two per rival", failures)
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
		node.play({"rival_id": "rival.herald", "rival_name": "The Herald", "reduced_motion": true})
		var done := [false]
		node.finished.connect(func(): done[0] = true)
		node.skip()
		_expect(done[0] and node.size == Vector2(252, 90) and node.duration() >= 1.6, "%s plays and skips" % path.get_file(), failures)
		variants[node.variant] = true
		node.free()
	_expect(variants.size() == 18, "eighteen distinct storyboards", failures)
	var flank: Control = theme.flank()
	_expect(flank != null and "reduced" in flank and flank.get_meta("backdrop_id") == "backdrop.ui.royal.normal", "the flank backdrop loads and can be stilled", failures)
	if flank != null: flank.free()
	theme.free()
	UiTheme.use_kit("league.royal")
	_expect(UiTheme.kit_id() == "house", "Royal has no frame kit of its own: it keeps the House frames", failures)

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(label)
