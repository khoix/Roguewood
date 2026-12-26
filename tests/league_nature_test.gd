extends RefCounted
## E22-L07 (W21-15): the Nature League is live, seventh and last on the League Board,
## opened by any four of the six titles before it (owner, 2026-12-22, LEAGUE-ACCESS).
## - The `nature` content set loads content/leagues/nature.json on the production
##   catalogue and registry: eight Divisions, E24a's targets, recurring rivals.
## - Openers and the first two bosses keep House Oil; the other features and bosses play
##   Thorns, Wind or Moss, as the owner approved them (2026-12-24).
## - The Meadow Kit (initial) and the Grove Kit (the title) are landed with the plan's loadouts,
##   which the owner settles in W21-16.
## - The registry lists the League with its four rival gates, its champion, its title and
##   its three mastery goals; the rewards wait for them; nothing is pending.
## - All 31 Nature items are offered, each from Division 1; 21 are initial.
## - The theme: nine painted rooms (Nano), Nature's sign, a lane finish for every lane, the
##   flank, the pin deck, the celebrations and stings, the trophy and plaques, the owner's
##   Nature track and the loading lines; the House frames.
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
const REWARDS := {"pin.goose": "gate.wren_cleared", "pin.mushroom": "gate.briar_cleared", "ball.hive": "gate.queenie_cleared",
	"charm.winter_store": "gate.burl_cleared", "charm.wildwood": "gate.nature_champion_cleared",
	"ball.heartwood": "gate.nature_champion", "kit.grove": "gate.nature_champion",
	"charm.queen_bee": "gate.mastery_beekeeper", "charm.compost": "gate.mastery_second_growth",
	"pin.cicada": "gate.mastery_four_seasons", "pin_mod.evergreen": "gate.mastery_four_seasons"}
const NATURE := ["ball.acorn", "ball.heartwood", "ball.hive", "ball.homing",
	"ball_mod.beeswax", "ball_mod.harvest_edge", "ball_mod.moss_wrap",
	"charm.almanac", "charm.busy_bees", "charm.compost", "charm.food_chain", "charm.late_bloomer", "charm.queen_bee", "charm.second_crop",
	"charm.wildwood", "charm.winter_store",
	"consumable.leap_year", "consumable.replant", "consumable.smoker", "consumable.tanglevine",
	"pin.cicada", "pin.clover", "pin.goose", "pin.honeycomb", "pin.mushroom", "pin.orchard",
	"pin_mod.evergreen", "pin_mod.graft", "pin_mod.honey_jar", "pin_mod.ivy", "shop_upgrade.greenhouse"]
## The owner's rule (2026-12-22): bees and honey support the League, they don't lead it.
const BEES := ["ball.hive", "ball_mod.beeswax", "charm.busy_bees", "charm.queen_bee", "consumable.smoker", "pin.honeycomb", "pin_mod.honey_jar"]
## Pack 1 (2026-12-23): the unlock spine's art. Pack 2 (W21-17): the other 25.
const DRAWN := ["pin.goose", "pin.mushroom", "ball.hive", "charm.winter_store", "charm.wildwood", "ball.heartwood"]
const RIVALS := ["rival.wren", "rival.briar", "rival.queenie", "rival.burl", "rival.briar_champion"]
const TITLES := ["gate.house_champion", "gate.neon_champion", "gate.salvage_champion", "gate.royal_champion", "gate.spectral_champion", "gate.foundry_champion"]

static func run() -> Array[String]:
	var failures: Array[String] = []
	var nature: Dictionary = ContentSet.load_set("nature")
	var house: Dictionary = ContentSet.load_set("house")
	_expect(nature.errors.is_empty() and nature.league_id == "league.nature" and nature.name == "Nature League" and nature.divisions.size() == 8
		and nature.unlocks == ContentSet.UNLOCKS and nature.catalogue.items.size() == house.catalogue.items.size() and nature.opens == "",
		"the Nature League (eight Divisions) loads on the production catalogue and registry, and opens nothing alone: %s" % str(nature.errors), failures)
	_expect(ContentSet.PENDING.is_empty() and ContentSet.LEAGUES.back() == "nature" and ContentSet.LEAGUES.size() == 7,
		"nothing is pending; Nature is the seventh League, after Foundry, and its kits carry like the others' (KIT-1)", failures)
	var targets := func(set_data): return set_data.divisions.map(func(d): return d.matches.map(func(m): return int(m.target)))
	_expect(targets.call(nature) == targets.call(house), "its targets follow E24a's curve", failures)
	_expect(nature.divisions.all(func(d): return not d.matches[0].has("lane_condition")), "openers keep House Oil", failures)
	var lanes: Array = nature.divisions.map(func(d): return [d.matches[1].get("lane_condition", ""), d.matches[2].get("lane_condition", "")])
	var oil := "lane_condition.house_oil"
	_expect(lanes == [["", oil], ["lane_condition.wind", oil], ["lane_condition.thorns", "lane_condition.moss"], ["lane_condition.wind", "lane_condition.thorns"],
		["lane_condition.thorns", "lane_condition.moss"], ["lane_condition.moss", "lane_condition.wind"], ["lane_condition.wind", "lane_condition.thorns"],
		["lane_condition.thorns", "lane_condition.moss"]], "features and bosses play the lanes the owner approved: %s" % str(lanes), failures)
	_expect(nature.divisions.map(func(d): return d.matches[2].rival) == ["rival.wren", "rival.briar", "rival.queenie", "rival.burl", "rival.wren",
		"rival.queenie", "rival.burl", "rival.briar_champion"], "Wren, Briar, Queenie and Burl recur; the champion is last", failures)
	var stakes: Array = nature.divisions.map(func(d): return not d.matches[1].get("high_stakes", {}).is_empty())
	_expect(stakes == [false, false, true, false, false, true, false, false], "High Stakes are offered at Divisions 3 and 6 (W20-13)", failures)
	var grove: Dictionary = nature.kits[1]
	_expect(nature.kits.size() == 2 and nature.kit.id == "kit.meadow" and nature.kit.unlock == "initial" and int(nature.kit.money) == 6
		and nature.kit.pins == ["pin.orchard", "pin.clover", "pin.clover", "pin.wood", "pin.honeycomb", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood"]
		and nature.kit.deck == ["ball.acorn", "ball.acorn", "ball.hook", "ball.hook", "ball.hammer", "ball.hammer"],
		"the Meadow Kit is the owner's pick (W21-16): an Orchard Pin at 1, Clovers at 2 and 3, a Honeycomb at 5; two Acorn, Hook and Hammer Balls; $6", failures)
	_expect(grove.id == "kit.grove" and grove.unlock == "gate.nature_champion" and int(grove.money) == 6 and grove.pins[0] == "pin.mushroom" and grove.pins.count("pin.wood") == 9
		and grove.deck == ["ball.heartwood", "ball.heartwood", "ball.homing", "ball.homing"] and nature.kits.all(func(k): return ContentSet.validate_kit(k, nature.catalogue).is_empty()),
		"the Grove Kit is the owner's pick (W21-16): a Mushroom Pin at 1, two Heartwood and two Homing Balls, $6, for the title", failures)
	var items := {}
	for item in nature.catalogue.items:
		items[item.id] = item
	_expect(items["kit.meadow"].completeness.mechanics and items["kit.grove"].completeness.mechanics and items["kit.grove"].unlock.kind == "championship",
		"both kits are landed", failures)
	var homes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/catalogue/homes.json")).homes
	var homed: Array = homes.keys().filter(func(id): return homes[id] == "nature" and items.has(id) and items[id].category not in ["boss_rule", "lane_condition", "kit"])
	homed.sort()
	_expect(homed == NATURE, "the 31 Nature items are all homed in Nature (ASTRA-ENDLESS's shop filter): %s" % str(homed), failures)
	_expect(NATURE.all(func(id): return float(items[id].pool_weight) == 1.0), "all 31 Nature items are offered", failures)
	_expect(NATURE.all(func(id): return int(items[id].earliest_division) == 1), "each from Division 1", failures)
	_expect(BEES.all(func(id): return id in NATURE and "honey" in items[id].synergy_tags)
		and NATURE.filter(func(id): return "honey" in items[id].synergy_tags).size() == BEES.size(), "seven of the 31 are bees and honey, no more (owner, 2026-12-22)", failures)
	for id in REWARDS:
		_expect(items[id].unlock.kind != "initial" and items[id].unlock.prerequisites == [REWARDS[id]], "%s waits for %s" % [id, REWARDS[id]], failures)
	_expect(NATURE.filter(func(id): return items[id].unlock.kind == "initial").size() == 21, "the other 21 are initial (E17-L07's plan)", failures)
	_registry(failures)
	_specialists(nature, items, failures)
	_art(items, failures)
	_theme(nature, failures)
	return failures

## The registry: any four of the six titles open it (LEAGUE-ACCESS); the Board says so (G4).
static func _registry(failures: Array[String]) -> void:
	var graph: Dictionary = ContentSet.career_graph()
	_expect(graph.get("errors", []).is_empty() and graph.leagues.has("league.nature") and graph.get("league_of_set", {}).get("nature", "") == "league.nature",
		"the registry lists the Nature League: %s" % str(graph.get("errors", [])), failures)
	var fresh := {"unlocked": [], "first_clears": {}, "championships": {}, "mastery": {}, "records": {}}
	_expect(UnlockGraph.league_access(graph, fresh, "league.nature") == "Locked: Needs 4 of: House League champion, Neon League champion, Salvage League champion, Royal League champion, Spectral League champion, Foundry League champion",
		"it is locked for a new Career, naming the six titles: %s" % UnlockGraph.league_access(graph, fresh, "league.nature"), failures)
	var row: Dictionary = Clubhouse.board(fresh, graph).filter(func(r): return r.id == "league.nature")[0]
	_expect(row.access == "Locked: 4 of these: Win the House League; Win the Neon League; Win the Salvage League; Win the Royal League; Win the Spectral League; Win the Foundry League",
		"the League Board's lock text names four of the six titles (G4): %s" % row.access, failures)
	# LEAGUE-ACCESS (owner, 2026-12-22): any four of the six.
	var crowned := fresh.duplicate(true)
	for k in TITLES.size():
		var three: Array = [TITLES[k], TITLES[(k + 1) % 6], TITLES[(k + 2) % 6]]
		crowned.unlocked = three
		var text := UnlockGraph.league_access(graph, crowned, "league.nature")
		_expect(text.begins_with("Locked: Needs 1 more of: ") and three.all(func(g): return not text.contains(graph.gates[g].name)),
			"%s do not open it, and are not asked for again: %s" % [", ".join(three), text], failures)
		var four: Array = three + [TITLES[(k + 3) % 6]]
		crowned.unlocked = four
		_expect(UnlockGraph.league_access(graph, crowned, "league.nature").is_empty(), "%s open it" % ", ".join(four), failures)
	crowned.unlocked = []
	crowned.records = {}
	for id in ContentSet.LEAGUES: crowned.records["league." + id] = {"best_division": 8}
	_expect(not UnlockGraph.league_access(graph, crowned, "league.nature").is_empty(), "reaching Division 8 does not open it (Royal's route only)", failures)
	_expect(UnlockGraph.opened_by(graph, TITLES.slice(0, 4), [TITLES[3]]).has("league.nature")
		and not UnlockGraph.opened_by(graph, TITLES.slice(0, 3), [TITLES[2]]).has("league.nature")
		and not UnlockGraph.opened_by(graph, TITLES.slice(0, 5), [TITLES[4]]).has("league.nature"),
		"the award page names Nature for the run whose title is the fourth, not the third or fifth", failures)
	crowned.records = {}
	crowned.unlocked = ["gate.house_champion", "gate.neon_champion", "gate.royal_champion", "gate.nature_champion", "gate.wren_cleared", "gate.foundry_champion_cleared"]
	_expect(not UnlockGraph.league_access(graph, crowned, "league.nature").is_empty(), "other gates do not count toward it", failures)
	for gate in REWARDS.values():
		_expect(graph.gates.has(gate), "%s is registered" % gate, failures)
	var goals: Array = graph.objectives.filter(func(o): return o.id in ["mastery.beekeeper", "mastery.second_growth", "mastery.four_seasons"])
	_expect(goals.size() == 3 and goals.all(func(o): return o.league == "league.nature") and goals.filter(func(o): return o.scope == "career").size() == 2,
		"its three mastery goals are registered as Nature's (Beekeeper and Second Growth across the Career, Four Seasons within a run)", failures)
	_expect(Bootstrap.kit_lock(graph, "gate.nature_champion") == "Win the Nature League title", "KIT-FIX: the Grove Kit reads 'Win the Nature League title'", failures)

static func _specialists(nature: Dictionary, items: Dictionary, failures: Array[String]) -> void:
	_expect(nature.specialists.tags == ["season", "regrowth", "honey", "growth"] and int(nature.specialists.weight) == 2, "Nature names its specialist tags", failures)
	var biased = Shop.create(nature.catalogue, 11)
	biased.specialists = nature.specialists
	var tagged: Array = NATURE.filter(func(id): return nature.specialists.tags.any(func(t): return t in items[id].synergy_tags))
	_expect(tagged.size() >= 18 and tagged.all(func(id): return biased.pool_weight(items[id]) == 2.0), "a specialist counts twice in Nature: %s" % str(tagged), failures)

## The art: all 31 items have every art slot, their own cells of the two packs' sheets
## (pins and balls their in-play look too, static, from nature_identity.gdshader), and the
## three ribbons are painted (W21-17). The kits' own pictures
## show the pins and balls they hold (W21-16).
## The rivals have sheets and plaques.
static func _art(items: Dictionary, failures: Array[String]) -> void:
	_expect((NATURE + ["kit.meadow", "kit.grove"]).all(func(id): return items[id].completeness.artwork), "all 31 Nature items and both kits have their art", failures)
	var cells := {}
	for id in NATURE:
		var a: Dictionary = items[id].assets
		var slots := ["icon", "card", "rarity_treatment", "reduced_motion"] + (["in_play"] if items[id].category in ["pin", "ball"] else [])
		var sheet := "source.nature_items.png" if id in DRAWN else "source.nature_items_2.png"
		var resolves: bool = items[id].completeness.artwork and slots.all(func(s): return ResourceLoader.exists(a[s]))
		_expect(resolves and (load(a.card) as AtlasTexture).atlas.resource_path.ends_with(sheet), "%s: its Nano art resolves (%s)" % [id, sheet], failures)
		if not resolves: continue
		var views: Array = ["icon", "card", "reduced_motion"].map(func(s): return (load(a[s]) as AtlasTexture).region)
		_expect(views[0] == views[1] and views[1] == views[2] and not cells.has([sheet, views[0]]), "%s: its icon, card and still card are its own cell of the sheet" % id, failures)
		cells[[sheet, views[0]]] = id
	for goal in ["beekeeper", "second_growth", "four_seasons"]:
		_expect(ResourceLoader.exists("res://assets/clubhouse/ribbon.%s.png" % goal) and ResourceLoader.exists("res://assets/clubhouse/goals/ribbon.%s.png" % goal),
			"the %s ribbon and its small picture are drawn (GOALS-CARDS)" % goal, failures)
	for look in [["pin.goose", 0], ["pin.mushroom", 1], ["ball.hive", 2], ["ball.heartwood", 3], ["ball.acorn", 4], ["ball.homing", 5],
			["pin.honeycomb", 6], ["pin.orchard", 7], ["pin.clover", 8], ["pin.cicada", 9]]:
		var material: Material = load(items[look[0]].assets.in_play) if ResourceLoader.exists(items[look[0]].assets.in_play) else null
		_expect(material is ShaderMaterial and int(material.get_shader_parameter("identity")) == look[1] and not "TIME" in material.shader.code, "%s's in-play look is its own, and static" % look[0], failures)
	for rival in RIVALS:
		_expect(RivalArt.portrait(rival, "defeated") != null and ResourceLoader.exists("res://assets/clubhouse/plaque.%s.png" % rival.trim_prefix("rival.")),
			"%s has its sheet and plaque" % rival, failures)

## The theme bound live.
static func _theme(nature: Dictionary, failures: Array[String]) -> void:
	var theme = LeagueTheme.for_league("league.nature")
	var fixture = LeagueTheme.for_league("league.nature_c49")
	_expect(theme != null and fixture != null and fixture.manifest == theme.manifest, "the Nature League has a theme, and its C49 fixture wears it", failures)
	if fixture != null: fixture.free()
	if theme == null:
		return
	_expect(range(1, 9).all(func(d): return theme.stage(d, false).environment_id == "environment.league.nature.division_%02d" % d)
		and theme.stage(8, true).environment_id == "environment.league.nature.championship"
		and theme.manifest.stages.all(func(s): return ResourceLoader.exists(theme._asset(s.environment_id)) and ResourceLoader.exists(theme._asset(s.backdrop_id))),
		"stages: each Division's painted room and the Championship resolve", failures)
	for stage in ["division_03", "championship"]:
		var room: Node3D = (load(theme._asset("environment.league.nature." + stage)) as PackedScene).instantiate()
		room._ready()
		var board: MeshInstance3D = room.get_node_or_null("DivisionSign")
		var material: ShaderMaterial = board.material_override if board != null else null
		_expect(room.get_node_or_null("NatureBackdrop") != null and room.get_node("LeagueTitle").text == "NATURE" and room.get_node("DivisionTitle").text == ("CHAMPIONSHIP" if stage == "championship" else "DIVISION 03")
			and material != null and int(material.get_shader_parameter("style")) == 6 and material.get_shader_parameter("championship") == (stage == "championship"),
			"%s: the painted wall and Nature's own sign" % stage, failures)
		room.free()
	var listed := {}
	for d in nature.divisions:
		for m in d.matches:
			listed[m.get("lane_condition", "lane_condition.house_oil")] = true
	var finishes: Array = theme.manifest.lanes.map(func(l): return l.condition_id)
	_expect(listed.keys().size() == 4 and listed.keys().all(func(c): return c in finishes) and theme.manifest.lanes.all(func(l): return ResourceLoader.exists(theme._asset(l.visual_id))),
		"every lane the League lists has a finish: %s" % str(listed.keys()), failures)
	_expect(Soundtrack.has("league.nature") and Soundtrack.TRACKS["league.nature"] == "res://assets/audio/music/nature.ogg", "the music is the owner's Nature track", failures)
	var music: AudioStream = Soundtrack.stream("league.nature")
	_expect(music is AudioStreamOggVorbis and music.loop and music.get_length() > 60.0, "the Nature track is a looping OGG", failures)
	_expect(ResourceLoader.exists(theme.manifest.pin_deck) and ResourceLoader.exists(theme._asset("trophy.nature")), "the pin deck and the trophy resolve", failures)
	var deck: ShaderMaterial = load(theme.manifest.pin_deck)
	_expect(deck != null and not "TIME" in deck.shader.code, "the pin deck is static", failures)
	_expect(bool(theme.manifest.get("celebrations_complete", false)) and LeagueTheme.celebration_gaps(theme.manifest, RIVALS).is_empty(),
		"the celebrations are bound: five strikes, five spares, two per rival", failures)
	for event in ["strike", "spare", "boss_defeated"]:
		var sting: AudioStream = load(theme.manifest.celebration_sounds[event])
		_expect(sting != null and sting.get_length() > 0.5 and sting.get_length() < 1.4, "the %s sting resolves" % event, failures)
	var flank: Control = theme.flank()
	_expect(flank != null and "reduced" in flank and flank.get_meta("backdrop_id") == "backdrop.ui.nature.normal", "the flank backdrop loads and can be stilled", failures)
	if flank != null: flank.free()
	theme.free()
	_expect(LeagueLoading.lines_for("nature").size() == 6 and LeagueLoading.lines_for("nature") != LeagueLoading.lines_for("house"), "the loading screen has Nature's own lines", failures)
	UiTheme.use_kit("league.nature")
	_expect(UiTheme.kit_id() == "house", "Nature has no frame kit of its own: it keeps the House frames", failures)
	UiTheme.use_kit("")

static func _expect(condition: bool, message: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(message)
