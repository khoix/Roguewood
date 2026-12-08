extends RefCounted
## E22-L03: the Salvage League is live beside the House and Neon Leagues.
## - The `salvage` content set loads content/leagues/salvage.json on the production
##   catalogue and registry: eight Divisions, the House League's targets, recurring rivals.
## - Openers keep House Oil; features and bosses play their listed lane.
## - The Salvage Kit (six Wood, two Tin, two Rubber; two Hammer, two Hook, two Spare
##   Ball cards; $8) is landed and open.
## - The registry lists the League, open from the start, with its four rival gates, its
##   title and its three mastery goals; the rewards wait for them; nothing is pending.
## - The theme: nine painted rooms (E22-L03-ART), a lane finish for every lane, the
##   flank backdrop, the pin deck, the celebrations and the trophy; the House frames.
const ContentSet = preload("res://src/rules/content_set.gd")
const LeagueTheme = preload("res://src/presentation/league_theme.gd")
const UiTheme = preload("res://src/presentation/house_ui_theme.gd")
const Soundtrack = preload("res://src/presentation/soundtrack.gd")
const Shop = preload("res://src/rules/shop.gd")
const UnlockGraph = preload("res://src/career/unlock_graph.gd")
const REWARDS := {"pin_mod.strongbox": "gate.miser_moll_cleared", "pin.polished": "gate.grimewell_cleared", "ball.rebuilt": "gate.scrapjack_cleared",
	"charm.carbon_copy": "gate.salvage_champion_cleared", "ball_mod.title_weld": "gate.salvage_champion",
	"pin.alloy": "gate.mastery_mixed_metal", "charm.mixed_bag": "gate.mastery_mixed_metal",
	"pin_mod.shared": "gate.mastery_full_kit", "consumable.rebuild": "gate.mastery_full_kit", "charm.full_kit": "gate.mastery_full_kit",
	"charm.mended": "gate.mastery_rust_proof", "charm.rust_proof": "gate.mastery_rust_proof", "charm.scrap_pile": "gate.mastery_rust_proof"}

static func run() -> Array[String]:
	var failures: Array[String] = []
	var salvage: Dictionary = ContentSet.load_set("salvage")
	var house: Dictionary = ContentSet.load_set("house")
	_expect(salvage.errors.is_empty() and salvage.league_id == "league.salvage" and salvage.name == "Salvage League" and salvage.divisions.size() == 8
		and salvage.unlocks == ContentSet.UNLOCKS and salvage.catalogue.items.size() == house.catalogue.items.size(),
		"the Salvage League (eight Divisions) loads on the production catalogue and registry: %s" % str(salvage.errors), failures)
	_expect(not ContentSet.PENDING.has("league.salvage"), "Salvage's items are no longer pending (E18-C30 lists Royal's)", failures)
	var targets := func(set_data): return set_data.divisions.map(func(d): return d.matches.map(func(m): return int(m.target)))
	_expect(targets.call(salvage) == targets.call(house), "its provisional targets follow the House League's", failures)
	_expect(salvage.divisions.all(func(d): return not d.matches[0].has("lane_condition")), "openers keep House Oil", failures)
	var lanes: Array = salvage.divisions.map(func(d): return [d.matches[1].get("lane_condition", ""), d.matches[2].get("lane_condition", "")])
	_expect(lanes == [["", "lane_condition.house_oil"], ["lane_condition.grit", "lane_condition.house_oil"], ["lane_condition.warped_boards", "lane_condition.warped_boards"],
		["lane_condition.grit", "lane_condition.grit"], ["lane_condition.warped_boards", "lane_condition.warped_boards"], ["lane_condition.grit", "lane_condition.grit"],
		["lane_condition.warped_boards", "lane_condition.warped_boards"], ["lane_condition.grit", "lane_condition.grit"]],
		"features and bosses play their listed lanes: %s" % str(lanes), failures)
	_expect(salvage.divisions.map(func(d): return d.matches[2].rival) == ["rival.miser_moll", "rival.grimewell", "rival.scrapjack", "rival.miser_moll", "rival.grimewell",
		"rival.scrapjack", "rival.miser_moll", "rival.scrapjack_champion"], "Miser Moll, Grimewell and Scrapjack recur; the champion is last", failures)
	var deck: Array = salvage.kit.deck.duplicate()
	deck.sort()
	var pins: Array = salvage.kit.pins.duplicate()
	pins.sort()
	_expect(salvage.kits.size() == 2 and salvage.kit.id == "kit.salvage" and salvage.kit.unlock == "initial" and int(salvage.kit.money) == 6
		and deck == ["ball.hammer", "ball.hammer", "ball.hook", "ball.hook", "ball.spare_ball", "ball.spare_ball"]
		and salvage.kit.pins[4] == "pin.chain" and salvage.kit.pins[6] == "pin.patched" and salvage.kit.pins[9] == "pin.patched" and pins.count("pin.wood") == 7
		and salvage.kits.all(func(k): return ContentSet.validate_kit(k, salvage.catalogue).is_empty()),
		"the Salvage Kit (KIT-2): a Chain Pin at 5, Patched Pins at 7 and 10, two Hammer, two Hook and two Spare Ball cards, $6", failures)
	var title: Dictionary = salvage.kits[1]
	_expect(title.id == "kit.scrapyard" and title.unlock == "gate.salvage_champion" and title.pins.slice(0, 3) == ["pin.polished", "pin.polished", "pin.polished"] and title.pins[4] == "pin.chain"
		and title.deck.count("ball.rebuilt") == 2 and title.deck.count("ball.hammer") == 2 and title.deck.size() == 4 and int(title.money) == 6,
		"the Scrapyard Kit (KIT-2): behind the Salvage title, Polished Pins at 1 to 3, a Chain Pin at 5, two Rebuilt and two Hammer Ball cards, $6", failures)
	var items := {}
	for item in salvage.catalogue.items:
		items[item.id] = item
	_expect(items["kit.salvage"].completeness.mechanics, "the Salvage Kit is landed", failures)
	for id in REWARDS:
		_expect(items[id].unlock.kind != "initial" and items[id].unlock.prerequisites == [REWARDS[id]], "%s waits for %s" % [id, REWARDS[id]], failures)
	var graph: Dictionary = ContentSet.career_graph()
	_expect(graph.get("errors", []).is_empty() and graph.leagues.has("league.salvage") and graph.get("league_of_set", {}).get("salvage", "") == "league.salvage",
		"the registry lists the Salvage League: %s" % str(graph.get("errors", [])), failures)
	var fresh := {"unlocked": [], "first_clears": {}, "championships": {}, "mastery": {}, "records": {}}
	_expect(UnlockGraph.league_access(graph, fresh, "league.salvage").is_empty(), "it is open to a new Career", failures)
	for gate in REWARDS.values():
		_expect(graph.gates.has(gate), "%s is registered" % gate, failures)
	var goals: Array = graph.objectives.filter(func(o): return o.id in ["mastery.mixed_metal", "mastery.full_kit", "mastery.rust_proof"])
	_expect(goals.size() == 3 and goals.all(func(o): return o.scope == "attempt"), "its three mastery goals are registered, each within a run", failures)
	_specialists(salvage, failures)
	_theme(salvage, failures)
	return failures

## E22-L03: the theme bound live.
static func _theme(salvage: Dictionary, failures: Array[String]) -> void:
	var theme = LeagueTheme.for_league("league.salvage")
	_expect(theme != null, "the Salvage League has a theme", failures)
	if theme == null:
		return
	_expect(range(1, 9).all(func(d): return theme.stage(d, false).environment_id == "environment.league.salvage.division_%02d" % d)
		and theme.stage(8, true).environment_id == "environment.league.salvage.championship"
		and theme.manifest.stages.all(func(s): return ResourceLoader.exists(theme._asset(s.environment_id)) and ResourceLoader.exists(theme._asset(s.backdrop_id))),
		"stages: each Division's painted room and the Championship resolve", failures)
	var room: Node3D = (load(theme._asset("environment.league.salvage.division_03")) as PackedScene).instantiate()
	room._ready()
	_expect(room.get_node_or_null("SalvageBackdrop") != null and room.get_node("DivisionTitle").text == "DIVISION 03" and room.get_node("LeagueTitle").text == "SALVAGE",
		"a room shows its painted wall and its sign", failures)
	room.free()
	# UI-54: each League's sign in its own style (House marquee, Neon tubes, Salvage
	# plate on chains), the Championship marked, the lettering in the UI's font.
	var styles := {}
	for league in ["house", "neon", "salvage"]:
		for stage in ["division_02", "championship"]:
			var r: Node3D = (load("res://assets/leagues/%s/environment.league.%s.%s.tscn" % [league, league, stage]) as PackedScene).instantiate()
			r._ready()
			var board: MeshInstance3D = r.get_node_or_null("DivisionSign")
			var material: ShaderMaterial = board.material_override if board != null else null
			var title: Label3D = r.get_node_or_null("HouseTitle" if league == "house" else "LeagueTitle")
			_expect(material != null and material.get_shader_parameter("championship") == (stage == "championship") and title != null and title.font != null
				and (r.find_children("ChainLink*", "", false, false).size() > 0) == (league == "salvage"),
				"%s %s: the sign is the League's own" % [league, stage], failures)
			if material != null: styles[material.get_shader_parameter("style")] = league
			r.free()
	_expect(styles.size() == 3, "three Leagues, three sign styles", failures)
	var listed := {}
	for d in salvage.divisions:
		for m in d.matches:
			if m.has("lane_condition"): listed[m.lane_condition] = true
	var finishes: Array = theme.manifest.lanes.map(func(l): return l.condition_id)
	_expect(listed.keys().all(func(c): return c in finishes) and theme.manifest.lanes.all(func(l): return ResourceLoader.exists(theme._asset(l.visual_id))),
		"every lane the League lists has a finish: %s" % str(listed.keys()), failures)
	var grit: ShaderMaterial = load(theme._asset("lane_visual.lane_condition.grit"))
	_expect(grit != null and int(grit.get_shader_parameter("finish")) == 1 and not "TIME" in grit.shader.code, "Grit's finish is a static shader", failures)
	_expect(Soundtrack.has("league.salvage"), "the music resolves", failures)
	_expect(ResourceLoader.exists(theme.manifest.pin_deck) and ResourceLoader.exists(theme._asset("trophy.salvage")), "the pin deck and the trophy resolve", failures)
	_expect(bool(theme.manifest.get("celebrations_complete", false)) and LeagueTheme.celebration_gaps(theme.manifest, ["rival.miser_moll", "rival.grimewell", "rival.scrapjack", "rival.scrapjack_champion"]).is_empty(),
		"the celebrations are complete: five strikes, five spares, two per rival", failures)
	var flank: Control = theme.flank()
	_expect(flank != null and "reduced" in flank and flank.get_meta("backdrop_id") == "backdrop.ui.salvage.normal", "the flank backdrop loads and can be stilled", failures)
	if flank != null: flank.free()
	theme.free()
	UiTheme.use_kit("league.salvage")
	_expect(UiTheme.kit_id() == "house", "Salvage has no frame kit of its own: it keeps the House frames", failures)

static func _specialists(salvage: Dictionary, failures: Array[String]) -> void:
	_expect(salvage.specialists.tags == ["material", "modification", "repair", "rack", "economy"] and int(salvage.specialists.weight) == 2,
		"Salvage names its specialist tags", failures)
	var biased = Shop.create(salvage.catalogue, 11)
	biased.specialists = salvage.specialists
	var items := {}
	for item in salvage.catalogue.items:
		items[item.id] = item
	_expect(biased.pool_weight(items["charm.tin_tally"]) == 2.0 and biased.pool_weight(items["pin_mod.patch"]) == 2.0 and biased.pool_weight(items["charm.trophy_case"]) == 1.0,
		"a specialist counts twice in Salvage", failures)

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(label)
