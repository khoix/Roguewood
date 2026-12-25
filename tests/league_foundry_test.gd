extends RefCounted
## E22-L06 (W20-12): the Foundry League is live, sixth on the League Board, opened by any
## three of the House, Neon, Salvage, Royal and Spectral titles (owner, 2026-12-22,
## LEAGUE-ACCESS).
## - The `foundry` content set loads content/leagues/foundry.json on the production
##   catalogue and registry: eight Divisions, E24a's targets, recurring rivals.
## - Openers keep House Oil; features from Division 2 and bosses from Division 3 play the
##   Rolling Mill or the Slag Heap.
## - The Foundry Kit (initial) and the Forge Kit (the title) are landed, with their
##   interim loadouts until W20-14.
## - The registry lists the League with its four rival gates, its champion, its title and
##   its three mastery goals; the rewards wait for them; nothing is pending.
## - All 36 Foundry items are offered (the Cannonball from Division 2, the Splitter from
##   Division 3); twenty are initial.
## - The theme: nine painted rooms (Nano), Foundry's sign, a lane finish for every lane,
##   the flank, the pin deck, the celebrations and stings, the trophy and plaques, the
##   owner's Foundry track and the loading lines; the House frames.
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
const REWARDS := {"pin.boiler": "gate.gauge_cleared", "ball.counterweight": "gate.iron_mae_cleared", "pin.tempered": "gate.glassjaw_cleared",
	"pin.detonator": "gate.foreman_kole_cleared", "charm.molten_core": "gate.foundry_champion_cleared",
	"ball.splitter": "gate.foundry_champion", "pin.crucible": "gate.foundry_champion", "kit.forge": "gate.foundry_champion",
	"ball.cannonball": "gate.mastery_heavy_hitter", "charm.momentum": "gate.mastery_heavy_hitter", "charm.heavy_duty": "gate.mastery_heavy_hitter",
	"pin.fuse": "gate.mastery_demolition", "charm.chain_reaction": "gate.mastery_demolition", "charm.powder_room": "gate.mastery_demolition",
	"charm.redline": "gate.mastery_under_pressure", "charm.pressure_cooker": "gate.mastery_under_pressure", "charm.overtime_shift": "gate.mastery_under_pressure"}
const FOUNDRY := ["ball.cannonball", "ball.counterweight", "ball.spark", "ball.splitter", "ball.wrecking",
	"ball_mod.flux_coat", "ball_mod.hot_iron", "ball_mod.lead_core", "ball_mod.shrapnel_coat",
	"charm.blast_radius", "charm.chain_reaction", "charm.clean_hit", "charm.dead_weight", "charm.heavy_duty", "charm.molten_core", "charm.momentum",
	"charm.overtime_shift", "charm.powder_room", "charm.pressure_cooker", "charm.redline", "charm.safety_valve",
	"consumable.blowdown", "consumable.hard_hat", "consumable.powder_keg", "consumable.quench",
	"pin.boiler", "pin.crucible", "pin.detonator", "pin.fuse", "pin.tempered",
	"pin_mod.hairline_crack", "pin_mod.heat_sink", "pin_mod.lead_weight", "pin_mod.rivet", "shop_upgrade.pattern_shop", "shop_upgrade.smelter"]
## Pack 1 (W20-4): the unlock spine's art. The rest is pack 2 (W20-15); the Spark Ball,
## the Splitter Ball and the Fuse Pin keep E17-D01's.
const DRAWN := ["ball.counterweight", "pin.tempered", "pin.detonator", "pin.boiler", "charm.molten_core", "pin.crucible"]
const RIVALS := ["rival.gauge", "rival.iron_mae", "rival.glassjaw", "rival.foreman_kole", "rival.iron_mae_champion"]
const TITLES := ["gate.house_champion", "gate.neon_champion", "gate.salvage_champion", "gate.royal_champion", "gate.spectral_champion"]

static func run() -> Array[String]:
	var failures: Array[String] = []
	var foundry: Dictionary = ContentSet.load_set("foundry")
	var house: Dictionary = ContentSet.load_set("house")
	_expect(foundry.errors.is_empty() and foundry.league_id == "league.foundry" and foundry.name == "Foundry League" and foundry.divisions.size() == 8
		and foundry.unlocks == ContentSet.UNLOCKS and foundry.catalogue.items.size() == house.catalogue.items.size() and foundry.opens == "",
		"the Foundry League (eight Divisions) loads on the production catalogue and registry, and opens nothing alone: %s" % str(foundry.errors), failures)
	_expect(not ContentSet.PENDING.has("league.foundry") and "foundry" in ContentSet.LEAGUES and ContentSet.LEAGUES.find("foundry") == ContentSet.LEAGUES.find("spectral") + 1,
		"no Foundry item is pending; Foundry is the sixth League, after Spectral, and its kits carry like the others' (KIT-1)", failures)
	var targets := func(set_data): return set_data.divisions.map(func(d): return d.matches.map(func(m): return int(m.target)))
	_expect(targets.call(foundry) == targets.call(house), "its provisional targets follow E24a's curve", failures)
	_expect(foundry.divisions.all(func(d): return not d.matches[0].has("lane_condition")), "openers keep House Oil", failures)
	var lanes: Array = foundry.divisions.map(func(d): return [d.matches[1].get("lane_condition", ""), d.matches[2].get("lane_condition", "")])
	var own := ["lane_condition.rolling_mill", "lane_condition.slag_heap"]
	_expect(lanes.slice(2).all(func(l): return l[1] in own) and lanes.slice(1).all(func(l): return l[0] in own),
		"features from Division 2 and bosses from Division 3 play a Foundry lane: %s" % str(lanes), failures)
	_expect(foundry.divisions.map(func(d): return d.matches[2].rival) == ["rival.gauge", "rival.iron_mae", "rival.glassjaw", "rival.foreman_kole", "rival.gauge",
		"rival.glassjaw", "rival.foreman_kole", "rival.iron_mae_champion"], "Gauge, Iron Mae, Glassjaw and Foreman Kole recur; the champion is last", failures)
	var forge: Dictionary = foundry.kits[1]
	_expect(foundry.kits.size() == 2 and foundry.kit.id == "kit.foundry" and foundry.kit.unlock == "initial"
		and foundry.kit.pins == ["pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.iron", "pin.wood", "pin.wood", "pin.iron"]
		and foundry.kit.deck.count("ball.wrecking") == 2 and foundry.kit.deck.count("ball.hammer") == 2 and foundry.kit.deck.count("ball.spark") == 2 and foundry.kit.deck.size() == 6 and int(foundry.kit.money) == 6
		and forge.id == "kit.forge" and forge.unlock == "gate.foundry_champion"
		and forge.pins == ["pin.wood", "pin.tempered", "pin.tempered", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood"]
		and forge.deck.count("ball.counterweight") == 2 and forge.deck.count("ball.wrecking") == 2 and forge.deck.size() == 4 and int(forge.money) == 6
		and foundry.kits.all(func(k): return ContentSet.validate_kit(k, foundry.catalogue).is_empty()),
		"KIT-FO: the Foundry Kit (Iron Pins at 7 and 10; two Wrecking, Hammer and Spark Balls; $6) is initial and the Forge Kit (Tempered Pins at 2 and 3; two Counterweights and two Wrecking Balls; $6) waits for the title", failures)
	var items := {}
	for item in foundry.catalogue.items:
		items[item.id] = item
	_expect(items["kit.foundry"].completeness.mechanics and items["kit.forge"].completeness.mechanics and items["kit.forge"].unlock.kind == "championship",
		"both kits are landed", failures)
	var homes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/catalogue/homes.json")).homes
	var homed: Array = homes.keys().filter(func(id): return homes[id] == "foundry" and items.has(id) and items[id].category not in ["boss_rule", "lane_condition", "kit"])
	homed.sort()
	_expect(homed == FOUNDRY, "the 36 Foundry items are all homed in Foundry (ASTRA-ENDLESS's shop filter): %s" % str(homed), failures)
	_expect(FOUNDRY.all(func(id): return float(items[id].pool_weight) == 1.0), "all 36 Foundry items are offered", failures)
	_expect(int(items["ball.cannonball"].earliest_division) == 2 and int(items["ball.splitter"].earliest_division) == 3
		and FOUNDRY.filter(func(id): return int(items[id].earliest_division) != 1).size() == 2, "the Cannonball from Division 2, the Splitter from Division 3; the rest from Division 1", failures)
	for id in REWARDS:
		_expect(items[id].unlock.kind != "initial" and items[id].unlock.prerequisites == [REWARDS[id]], "%s waits for %s" % [id, REWARDS[id]], failures)
	_expect(FOUNDRY.filter(func(id): return items[id].unlock.kind == "initial").size() == 20, "the other twenty are initial (E17-L06's plan)", failures)
	_registry(failures)
	_specialists(foundry, items, failures)
	_art(items, failures)
	_theme(foundry, failures)
	return failures

## The registry: any three of the five titles open it (LEAGUE-ACCESS); the Board says so (G4).
static func _registry(failures: Array[String]) -> void:
	var graph: Dictionary = ContentSet.career_graph()
	_expect(graph.get("errors", []).is_empty() and graph.leagues.has("league.foundry") and graph.get("league_of_set", {}).get("foundry", "") == "league.foundry",
		"the registry lists the Foundry League: %s" % str(graph.get("errors", [])), failures)
	var fresh := {"unlocked": [], "first_clears": {}, "championships": {}, "mastery": {}, "records": {}}
	_expect(UnlockGraph.league_access(graph, fresh, "league.foundry") == "Locked: Needs 3 of: House League champion, Neon League champion, Salvage League champion, Royal League champion, Spectral League champion",
		"it is locked for a new Career, naming the five titles: %s" % UnlockGraph.league_access(graph, fresh, "league.foundry"), failures)
	var row: Dictionary = Clubhouse.board(fresh, graph).filter(func(r): return r.id == "league.foundry")[0]
	_expect(row.access == "Locked: 3 of these: Win the House League; Win the Neon League; Win the Salvage League; Win the Royal League; Win the Spectral League",
		"the League Board's lock text names three of the five titles (G4): %s" % row.access, failures)
	# LEAGUE-ACCESS (owner, 2026-12-22: "3 for Foundry"): any three of the five.
	var crowned := fresh.duplicate(true)
	for k in TITLES.size():
		var two: Array = [TITLES[k], TITLES[(k + 1) % 5]]
		crowned.unlocked = two
		var text := UnlockGraph.league_access(graph, crowned, "league.foundry")
		_expect(text.begins_with("Locked: Needs 1 more of: ") and two.all(func(g): return not text.contains(graph.gates[g].name)),
			"%s do not open it, and are not asked for again: %s" % [" and ".join(two), text], failures)
		var three: Array = two + [TITLES[(k + 2) % 5]]
		crowned.unlocked = three
		_expect(UnlockGraph.league_access(graph, crowned, "league.foundry").is_empty(), "%s open it" % ", ".join(three), failures)
	crowned.unlocked = []
	crowned.records = {"league.house": {"best_division": 8}, "league.neon": {"best_division": 8}, "league.salvage": {"best_division": 8},
		"league.royal": {"best_division": 8}, "league.spectral": {"best_division": 8}}
	_expect(not UnlockGraph.league_access(graph, crowned, "league.foundry").is_empty(), "reaching Division 8 does not open it (Royal's route only)", failures)
	_expect(UnlockGraph.opened_by(graph, TITLES.slice(0, 3), [TITLES[2]]).has("league.foundry")
		and not UnlockGraph.opened_by(graph, TITLES.slice(0, 2), [TITLES[1]]).has("league.foundry")
		and not UnlockGraph.opened_by(graph, TITLES.slice(0, 4), [TITLES[3]]).has("league.foundry"),
		"the award page names Foundry for the run whose title is the third, not the second or fourth", failures)
	crowned.records = {}
	crowned.unlocked = ["gate.house_champion", "gate.neon_champion", "gate.foundry_champion", "gate.gauge_cleared", "gate.spectral_champion_cleared"]
	_expect(not UnlockGraph.league_access(graph, crowned, "league.foundry").is_empty(), "other gates do not count toward it", failures)
	for gate in REWARDS.values():
		_expect(graph.gates.has(gate), "%s is registered" % gate, failures)
	var goals: Array = graph.objectives.filter(func(o): return o.id in ["mastery.heavy_hitter", "mastery.demolition", "mastery.under_pressure"])
	_expect(goals.size() == 3 and goals.filter(func(o): return o.scope == "career").size() == 2,
		"its three mastery goals are registered (Heavy Hitter and Demolition across the Career, Under Pressure within a run)", failures)
	_expect(Bootstrap.kit_lock(graph, "gate.foundry_champion") == "Win the Foundry League title", "KIT-FIX: the Forge Kit reads 'Win the Foundry League title'", failures)

static func _specialists(foundry: Dictionary, items: Dictionary, failures: Array[String]) -> void:
	_expect(foundry.specialists.tags == ["heavy", "blast", "fragile", "pressure"] and int(foundry.specialists.weight) == 2, "Foundry names its specialist tags", failures)
	var biased = Shop.create(foundry.catalogue, 11)
	biased.specialists = foundry.specialists
	var tagged: Array = FOUNDRY.filter(func(id): return foundry.specialists.tags.any(func(t): return t in items[id].synergy_tags))
	_expect(tagged.size() >= 18 and tagged.all(func(id): return biased.pool_weight(items[id]) == 2.0), "a specialist counts twice in Foundry: %s" % str(tagged), failures)

## The art: pack 1's six spine items (W20-4) and pack 2's other 27 (W20-15) have every
## art slot (pins and balls their in-play look, static, from foundry_identity.gdshader)
## and the flag; Hot Iron glows on its ball; the three ribbons and both kits have
## theirs (G8); the rivals have sheets and plaques.
static func _art(items: Dictionary, failures: Array[String]) -> void:
	var drawn: Array = FOUNDRY.filter(func(id): return id not in ["ball.spark", "ball.splitter", "pin.fuse"])
	_expect(drawn.size() == 33, "33 Foundry items have Foundry's Nano art (%d)" % drawn.size(), failures)
	var cells := {}
	for id in drawn:
		var a: Dictionary = items[id].assets
		var slots := ["icon", "card", "rarity_treatment", "reduced_motion"] + (["in_play"] if items[id].category in ["pin", "ball"] else [])
		var sheet := "source.foundry_items.png" if id in DRAWN else "source.foundry_items_2.png"
		var resolves: bool = items[id].completeness.artwork and slots.all(func(s): return ResourceLoader.exists(a[s]))
		_expect(resolves and (load(a.card) as AtlasTexture).atlas.resource_path.ends_with(sheet), "%s: its Nano art resolves (%s)" % [id, sheet], failures)
		if not resolves: continue
		var views: Array = ["icon", "card", "reduced_motion"].map(func(s): return (load(a[s]) as AtlasTexture).region)
		_expect(views[0] == views[1] and views[1] == views[2] and not cells.has([sheet, views[0]]), "%s: its icon, card and still card are its own cell of the sheet" % id, failures)
		cells[[sheet, views[0]]] = id
	for goal in ["heavy_hitter", "demolition", "under_pressure"]:
		_expect(ResourceLoader.exists("res://assets/clubhouse/ribbon.%s.png" % goal), "the %s ribbon is drawn" % goal, failures)
	for kit in ["kit.foundry", "kit.forge"]:
		var a: Dictionary = items[kit].assets
		_expect(items[kit].completeness.artwork and ["icon", "card", "rarity_treatment", "reduced_motion"].all(func(s): return ResourceLoader.exists(a[s]))
			and (load(a.card) as AtlasTexture).atlas.resource_path == "res://assets/items/kits/%s.png" % kit, "%s: its Nano art resolves (G8)" % kit, failures)
	for look in [["pin.tempered", 0], ["pin.detonator", 1], ["pin.boiler", 2], ["pin.crucible", 3], ["ball.counterweight", 4], ["ball.wrecking", 5], ["ball.cannonball", 6], ["ball.spark", 7], ["ball.splitter", 8]]:
		var material: Material = load(items[look[0]].assets.in_play) if ResourceLoader.exists(items[look[0]].assets.in_play) else null
		_expect(material is ShaderMaterial and int(material.get_shader_parameter("identity")) == look[1] and not "TIME" in material.shader.code, "%s's in-play look is its own, and static" % look[0], failures)
	var brand: PackedScene = load(items["ball_mod.hot_iron"].assets.in_play) if ResourceLoader.exists(items["ball_mod.hot_iron"].assets.in_play) else null
	_expect(brand != null, "Hot Iron has its glow in play", failures)
	if brand != null:
		var glow: Node3D = brand.instantiate()
		_expect(glow.item_id == "ball_mod.hot_iron" and glow.find_children("*", "CollisionObject3D", true, false).is_empty(), "Hot Iron's glow is dressing only", failures)
		glow.free()
	for rival in RIVALS:
		_expect(RivalArt.portrait(rival, "defeated") != null and ResourceLoader.exists("res://assets/clubhouse/plaque.%s.png" % rival.trim_prefix("rival.")),
			"%s has its sheet and plaque" % rival, failures)

## The theme bound live.
static func _theme(foundry: Dictionary, failures: Array[String]) -> void:
	var theme = LeagueTheme.for_league("league.foundry")
	var fixture = LeagueTheme.for_league("league.foundry_c41")
	_expect(theme != null and fixture != null and fixture.manifest == theme.manifest, "the Foundry League has a theme, and its C41 fixture wears it", failures)
	if fixture != null: fixture.free()
	if theme == null:
		return
	_expect(range(1, 9).all(func(d): return theme.stage(d, false).environment_id == "environment.league.foundry.division_%02d" % d)
		and theme.stage(8, true).environment_id == "environment.league.foundry.championship"
		and theme.manifest.stages.all(func(s): return ResourceLoader.exists(theme._asset(s.environment_id)) and ResourceLoader.exists(theme._asset(s.backdrop_id))),
		"stages: each Division's painted room and the Championship resolve", failures)
	for stage in ["division_03", "championship"]:
		var room: Node3D = (load(theme._asset("environment.league.foundry." + stage)) as PackedScene).instantiate()
		room._ready()
		var board: MeshInstance3D = room.get_node_or_null("DivisionSign")
		var material: ShaderMaterial = board.material_override if board != null else null
		_expect(room.get_node_or_null("FoundryBackdrop") != null and room.get_node("LeagueTitle").text == "FOUNDRY" and room.get_node("DivisionTitle").text == ("CHAMPIONSHIP" if stage == "championship" else "DIVISION 03")
			and material != null and int(material.get_shader_parameter("style")) == 5 and material.get_shader_parameter("championship") == (stage == "championship"),
			"%s: the painted wall and Foundry's own sign" % stage, failures)
		room.free()
	var listed := {}
	for d in foundry.divisions:
		for m in d.matches:
			listed[m.get("lane_condition", "lane_condition.house_oil")] = true
	var finishes: Array = theme.manifest.lanes.map(func(l): return l.condition_id)
	_expect(listed.keys().size() == 3 and listed.keys().all(func(c): return c in finishes) and theme.manifest.lanes.all(func(l): return ResourceLoader.exists(theme._asset(l.visual_id))),
		"every lane the League lists has a finish: %s" % str(listed.keys()), failures)
	_expect(Soundtrack.has("league.foundry") and Soundtrack.TRACKS["league.foundry"] == "res://assets/audio/music/foundry.ogg", "the music is the owner's Foundry track", failures)
	var music: AudioStream = Soundtrack.stream("league.foundry")
	_expect(music is AudioStreamOggVorbis and music.loop and music.get_length() > 60.0, "the Foundry track is a looping OGG", failures)
	_expect(ResourceLoader.exists(theme.manifest.pin_deck) and ResourceLoader.exists(theme._asset("trophy.foundry")), "the pin deck and the trophy resolve", failures)
	var deck: ShaderMaterial = load(theme.manifest.pin_deck)
	_expect(deck != null and not "TIME" in deck.shader.code, "the pin deck is static", failures)
	_expect(bool(theme.manifest.get("celebrations_complete", false)) and LeagueTheme.celebration_gaps(theme.manifest, RIVALS).is_empty(),
		"the celebrations are bound: five strikes, five spares, two per rival", failures)
	for event in ["strike", "spare", "boss_defeated"]:
		var sting: AudioStream = load(theme.manifest.celebration_sounds[event])
		_expect(sting != null and sting.get_length() > 0.5 and sting.get_length() < 1.4, "the %s sting resolves" % event, failures)
	var flank: Control = theme.flank()
	_expect(flank != null and "reduced" in flank and flank.get_meta("backdrop_id") == "backdrop.ui.foundry.normal", "the flank backdrop loads and can be stilled", failures)
	if flank != null: flank.free()
	theme.free()
	_expect(LeagueLoading.lines_for("foundry").size() == 6 and LeagueLoading.lines_for("foundry") != LeagueLoading.lines_for("house"), "the loading screen has Foundry's own lines", failures)
	UiTheme.use_kit("league.foundry")
	_expect(UiTheme.kit_id() == "house", "Foundry has no frame kit of its own: it keeps the House frames", failures)
	UiTheme.use_kit("")

static func _expect(condition: bool, message: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(message)
