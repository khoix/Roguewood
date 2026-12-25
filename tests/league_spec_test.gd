extends RefCounted
## E17-L01: the rival roster and the House League spec validate against the
## prospective catalogue (shipped catalogue plus authored batches), and each rule
## refuses a mutated copy: a rule shared or left without a rival, the wrong number of
## rivals for a League, seven Divisions, a falling boss target, a lane outside the
## pool, a champion with another League's rule, a missing reaction, an unknown kit.
## The D05 boss rules' counter tags are met by an initially available item.
## E17-L02 adds the Neon League spec (_neon); E17-L03 the Salvage League spec (_salvage);
## E17-L04 the Royal League spec (_royal); E17-L05 the Spectral League spec (_spectral);
## E17-L06 the Foundry League spec (_foundry); E17-L07 the Nature League spec (_nature).
const Leagues = preload("res://src/content/league_specs.gd")
const Authored = preload("res://src/content/authored_batches.gd")
const ContentSet = preload("res://src/rules/content_set.gd")
const Graph = preload("res://src/career/unlock_graph.gd")

static func run() -> Array[String]:
	var failures: Array[String] = []
	var catalogue: Dictionary = ContentSet.load_set("slice").catalogue
	var ahead: Dictionary = catalogue.duplicate(true)
	ahead.items.append_array(Authored.items(Authored.load_all()))
	var roster: Dictionary = Leagues.roster()
	var specs: Array = Leagues.load_all()
	var house: Dictionary = specs.filter(func(s): return s.data.get("id") == "league.house")[0].data if specs.any(func(s): return s.data.get("id") == "league.house") else {}
	_expect(Leagues.validate_roster(roster, ahead).is_empty(), "the roster validates: %s" % str(Leagues.validate_roster(roster, ahead)), failures)
	_expect(roster.rivals.size() == 24 and ahead.items.filter(func(i): return i.category == "boss_rule").size() == 24, "24 rivals for 24 boss rules", failures)
	_expect(not house.is_empty() and Leagues.validate_spec(house, roster, ahead, "house.json").is_empty(), "the House spec validates: %s" % str(Leagues.validate_spec(house, roster, ahead, "house.json")), failures)
	if house.is_empty():
		return failures
	# E24a: every League's targets are content/balance/E24a.json's curve (tools/apply_balance.py).
	var balance: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/balance/E24a.json"))
	var curve: Array = balance.targets.map(func(row): return row.map(func(t): return int(t)))
	_expect(house.divisions[7].matches[2].rival == "rival.custodian_champion" and house.divisions.map(func(d): return d.matches.map(func(m): return int(m.target))) == curve
		and house.divisions.map(func(d): return int(d.matches[2].target)) == [600, 1500, 2800, 4500, 7000, 10000, 13500, 18000],
		"eight Divisions on E24a's target curve; Division 8 is the championship", failures)
	# W20-13 (D11; owner, 2026-12-22): High Stakes is Division 3's and Division 6's features, in
	# every League, with E24a.json's target for that League and the Division's extra pay.
	var stakes: Array = balance.high_stakes
	_expect(stakes.map(func(s): return int(s.division)) == [3, 6], "the balance file sets High Stakes in Divisions 3 and 6", failures)
	for league_id in balance.leagues:
		var found := []
		for d in specs.filter(func(s): return s.data.id == league_id)[0].data.divisions:
			for m in d.matches.filter(func(m): return m.has("high_stakes")):
				found.append([int(d.division), m.kind, int(m.high_stakes.target), int(m.high_stakes.pay)])
		_expect(found == stakes.map(func(s): return [int(s.division), "feature", int(s.targets[league_id]), int(s.pay)]),
			"%s offers High Stakes as the balance file sets it: %s" % [league_id, str(found)], failures)
	_roster_refusals(roster, ahead, failures)
	_spec_refusals(house, roster, ahead, failures)
	_counters(catalogue, failures)
	_neon(specs, roster, ahead, catalogue, failures)
	_salvage(specs, roster, ahead, catalogue, failures)
	_royal(specs, roster, ahead, catalogue, failures)
	_spectral(specs, roster, ahead, catalogue, failures)
	_foundry(specs, roster, ahead, catalogue, failures)
	_nature(specs, roster, ahead, catalogue, failures)
	return failures

## E17-L02: the Neon League spec. Eight Divisions, open from the start, its three
## rivals recurring and DJ Flicker as champion with Strobe plus Oil Slick; its two
## lanes (Long Oil, Two-Tone) on features and bosses; the Neon Kit racks only items
## available from the start; the title opens the Royal League and counts toward Spectral.
static func _neon(specs: Array, roster: Dictionary, ahead: Dictionary, catalogue: Dictionary, failures: Array[String]) -> void:
	var found: Array = specs.filter(func(s): return s.data.get("id") == "league.neon")
	_expect(found.size() == 1, "content/leagues/neon.json is the Neon League spec", failures)
	if found.is_empty():
		return
	var neon: Dictionary = found[0].data
	var errors := Leagues.validate_spec(neon, roster, ahead, "neon.json")
	_expect(errors.is_empty(), "the Neon spec validates: %s" % str(errors), failures)
	var bosses: Array = neon.divisions.map(func(d): return String(d.matches[2].rival))
	_expect(bosses == ["rival.slick", "rival.laser_lena", "rival.dj_flicker", "rival.slick", "rival.laser_lena", "rival.dj_flicker", "rival.slick", "rival.dj_flicker_champion"],
		"Slick, Laser Lena and DJ Flicker recur, and DJ Flicker is the champion: %s" % str(bosses), failures)
	var champion: Dictionary = neon.divisions[7].rivals[0]
	_expect(champion.rule == "boss_rule.strobe" and champion.extra_rules == ["boss_rule.oil_slick"] and neon.divisions[7].matches[2].name == "Championship",
		"the champion plays Strobe plus Oil Slick in the Championship", failures)
	_expect(neon.access.is_empty() and not neon.championship.has("opens") and neon.championship.gates == ["gate.neon_champion"],
		"Neon is open from the start; its title opens nothing alone (owner, 2026-12-12: Spectral needs three titles)", failures)
	_expect(neon.lanes == ["lane_condition.house_oil", "lane_condition.long_oil", "lane_condition.two_tone"]
		and neon.divisions.slice(1).all(func(d): return d.matches[1].has("lanes")) and neon.divisions.all(func(d): return not d.matches[0].has("lanes")),
		"Long Oil and Two-Tone join House Oil; features from Division 2 play a Neon lane, openers keep House Oil", failures)
	_expect(neon.divisions.map(func(d): return d.matches.map(func(m): return int(m.target))) == specs.filter(func(s): return s.data.id == "league.house")[0].data.divisions.map(func(d): return d.matches.map(func(m): return int(m.target))),
		"Neon's targets follow the House League's curve (provisional until E24)", failures)
	var items := {}
	for item in ahead.items:
		items[item.id] = item
	var kit: Dictionary = neon.kits[0]
	_expect(neon.kits.size() == 2 and kit.id == "kit.neon" and kit.unlock == "initial" and items.get("kit.neon", {}).get("category") == "kit"
		and kit.pins.count("pin.prism") == 2 and kit.deck.count("ball.glow") == 2
		and (kit.pins + kit.deck).all(func(id): return catalogue.items.any(func(i): return i.id == id and i.unlock.kind == "initial")),
		"the Neon Kit is initial, carries Neon's Prism Pins and Glow Balls (KIT-2), and racks only shipped items available from the start", failures)
	_expect(_title_kit(neon.kits[1], "kit.afterglow", "gate.neon_champion", ["gate.slick_cleared", "gate.laser_lena_cleared", "gate.dj_flicker_cleared"], catalogue, items),
		"the Afterglow Kit waits for the Neon title and carries only items its bosses unlock (KIT-2)", failures)
	for lane in ["lane_condition.long_oil", "lane_condition.two_tone"]:
		_expect(items.get(lane, {}).get("category") == "lane_condition", "%s is an authored lane condition" % lane, failures)
	var copy: Dictionary = neon.duplicate(true)
	copy.divisions[3].matches[1].lanes = ["lane_condition.dry_backend"]
	_expect(Leagues.validate_spec(copy, roster, ahead, "neon.json").any(func(e): return e.contains("feature plays lanes from the League's pool")),
		"a feature lane outside the pool is refused", failures)

## E17-L03: the Salvage League spec. Eight Divisions, open from the start, Miser
## Moll, Grimewell and Scrapjack recurring and Scrapjack as champion with Rust plus
## Dull Pins on Grit; its two lanes (Grit, Warped Boards) on features from Division 2
## and on bosses from Division 3; the Salvage Kit racks only items available from the
## start; the title opens the Foundry League.
static func _salvage(specs: Array, roster: Dictionary, ahead: Dictionary, catalogue: Dictionary, failures: Array[String]) -> void:
	var found: Array = specs.filter(func(s): return s.data.get("id") == "league.salvage")
	_expect(found.size() == 1, "content/leagues/salvage.json is the Salvage League spec", failures)
	if found.is_empty():
		return
	var salvage: Dictionary = found[0].data
	var errors := Leagues.validate_spec(salvage, roster, ahead, "salvage.json")
	_expect(errors.is_empty(), "the Salvage spec validates: %s" % str(errors), failures)
	var bosses: Array = salvage.divisions.map(func(d): return String(d.matches[2].rival))
	_expect(bosses == ["rival.miser_moll", "rival.grimewell", "rival.scrapjack", "rival.miser_moll", "rival.grimewell", "rival.scrapjack", "rival.miser_moll", "rival.scrapjack_champion"],
		"Miser Moll, Grimewell and Scrapjack recur, and Scrapjack is the champion: %s" % str(bosses), failures)
	var champion: Dictionary = salvage.divisions[7].rivals[0]
	_expect(champion.rule == "boss_rule.rust" and champion.extra_rules == ["boss_rule.dull_pins"] and salvage.divisions[7].matches[2].name == "Championship"
		and salvage.divisions[7].matches[2].lanes == ["lane_condition.grit"],
		"the champion plays Rust plus Dull Pins on Grit in the Championship", failures)
	_expect(salvage.access.is_empty() and not salvage.championship.has("opens") and salvage.championship.gates == ["gate.salvage_champion"],
		"Salvage is open from the start; its title opens nothing alone (owner, 2026-12-12: Foundry needs four titles)", failures)
	_expect(salvage.lanes == ["lane_condition.house_oil", "lane_condition.grit", "lane_condition.warped_boards"]
		and salvage.divisions.slice(1).all(func(d): return d.matches[1].has("lanes")) and salvage.divisions.all(func(d): return not d.matches[0].has("lanes"))
		and salvage.divisions.slice(2).all(func(d): return d.matches[2].lanes[0] != "lane_condition.house_oil"),
		"Grit and Warped Boards join House Oil; features from Division 2 and bosses from Division 3 play a Salvage lane, openers keep House Oil", failures)
	var house: Dictionary = specs.filter(func(s): return s.data.id == "league.house")[0].data
	_expect(salvage.divisions.map(func(d): return d.matches.map(func(m): return int(m.target))) == house.divisions.map(func(d): return d.matches.map(func(m): return int(m.target))),
		"Salvage's targets follow the House League's curve (provisional until E24)", failures)
	var items := {}
	for item in ahead.items:
		items[item.id] = item
	var kit: Dictionary = salvage.kits[0]
	_expect(salvage.kits.size() == 2 and kit.id == "kit.salvage" and kit.unlock == "initial" and items.get("kit.salvage", {}).get("category") == "kit"
		and kit.pins.size() == 10 and kit.deck.size() == 6 and kit.pins[4] == "pin.chain" and kit.pins.count("pin.patched") == 2
		and (kit.pins + kit.deck).all(func(id): return catalogue.items.any(func(i): return i.id == id and i.unlock.kind == "initial")),
		"the Salvage Kit is initial, racks Salvage's Chain and Patched Pins (KIT-2), and only shipped items available from the start", failures)
	_expect(_title_kit(salvage.kits[1], "kit.scrapyard", "gate.salvage_champion", ["gate.grimewell_cleared", "gate.scrapjack_cleared"], catalogue, items),
		"the Scrapyard Kit waits for the Salvage title and carries only items its bosses unlock (KIT-2)", failures)
	for lane in ["lane_condition.grit", "lane_condition.warped_boards"]:
		_expect(items.get(lane, {}).get("category") == "lane_condition", "%s is an authored lane condition" % lane, failures)
	for rule in ["boss_rule.frugal_house", "boss_rule.dull_pins", "boss_rule.rust"]:
		_expect(items.get(rule, {}).get("category") == "boss_rule", "%s is an authored boss rule" % rule, failures)
	var copy: Dictionary = salvage.duplicate(true)
	copy.divisions[5].matches[2].rival = "rival.slick"
	_expect(not Leagues.validate_spec(copy, roster, ahead, "salvage.json").is_empty(), "another League's rival as a Salvage boss is refused", failures)

## E17-L04: the Royal League spec. Eight Divisions, opened by the House title; Lord
## Tally, the Herald and the Duchess recur and the Duchess is champion with One and Done
## plus Court Order on the Crowned Lane; Brass Inlay and the Crowned Lane join House
## Oil; the Royal Kit racks only items available from the start, and the Court Kit
## waits for the Royal title. E22-L04 made it live: its content set and registry entry.
static func _royal(specs: Array, roster: Dictionary, ahead: Dictionary, catalogue: Dictionary, failures: Array[String]) -> void:
	var found: Array = specs.filter(func(s): return s.data.get("id") == "league.royal")
	_expect(found.size() == 1, "content/leagues/royal.json is the Royal League spec", failures)
	if found.is_empty():
		return
	var royal: Dictionary = found[0].data
	var errors := Leagues.validate_spec(royal, roster, ahead, "royal.json")
	_expect(errors.is_empty(), "the Royal spec validates: %s" % str(errors), failures)
	var bosses: Array = royal.divisions.map(func(d): return String(d.matches[2].rival))
	_expect(bosses == ["rival.lord_tally", "rival.herald", "rival.duchess", "rival.lord_tally", "rival.herald", "rival.duchess", "rival.lord_tally", "rival.duchess_champion"],
		"Lord Tally, the Herald and the Duchess recur, and the Duchess is the champion: %s" % str(bosses), failures)
	var champion: Dictionary = royal.divisions[7].rivals[0]
	_expect(champion.rule == "boss_rule.one_and_done" and champion.extra_rules == ["boss_rule.court_order"] and royal.divisions[7].matches[2].name == "Championship"
		and royal.divisions[7].matches[2].lanes == ["lane_condition.crowned"],
		"the champion plays One and Done plus Court Order on the Crowned Lane in the Championship", failures)
	var house: Dictionary = specs.filter(func(s): return s.data.id == "league.house")[0].data
	_expect(royal.access == ["gate.house_champion", "gate.neon_champion", "gate.salvage_champion"] and int(royal.access_count) == 1 and not house.championship.has("opens")
		and royal.access_reach.leagues == ["league.house", "league.neon", "league.salvage"] and int(royal.access_reach.division) == 8 and int(royal.access_reach.count) == 2
		and royal.championship.gates == ["gate.royal_champion"] and not royal.championship.has("opens"),
		"LEAGUE-ACCESS (owner, 2026-12-22): any one of the House, Neon and Salvage titles opens Royal, or Division 8 reached in two of those Leagues; Royal's title is a branch's end and opens nothing", failures)
	var registered: Dictionary = ContentSet.career_graph().leagues.get("league.royal", {})
	_expect(registered.get("access", []) == royal.access and int(registered.get("access_count", 0)) == 1 and str(registered.get("access_reach", {})) == str(royal.access_reach),
		"the registry's Royal access matches its spec", failures)
	_expect(royal.lanes == ["lane_condition.house_oil", "lane_condition.inlay", "lane_condition.crowned"]
		and royal.divisions.slice(1).all(func(d): return d.matches[1].has("lanes")) and royal.divisions.all(func(d): return not d.matches[0].has("lanes"))
		and royal.divisions.slice(2).all(func(d): return d.matches[2].lanes[0] != "lane_condition.house_oil"),
		"Brass Inlay and the Crowned Lane join House Oil; features from Division 2 and bosses from Division 3 play a Royal lane, openers keep House Oil", failures)
	_expect(royal.divisions.map(func(d): return d.matches.map(func(m): return int(m.target))) == house.divisions.map(func(d): return d.matches.map(func(m): return int(m.target))),
		"Royal's targets follow the House League's curve (provisional until E24, and E24a)", failures)
	var items := {}
	for item in ahead.items:
		items[item.id] = item
	var kit: Dictionary = royal.kits[0]
	_expect(royal.kits.size() == 2 and kit.id == "kit.royal" and kit.unlock == "initial" and items.get("kit.royal", {}).get("category") == "kit"
		and kit.pins.size() == 10 and kit.pins[1] == "pin.page" and kit.pins[2] == "pin.page" and kit.deck.count("ball.scepter") == 2 and kit.deck.size() == 6 and int(kit.money) == 5
		and (kit.pins + kit.deck).all(func(id): return catalogue.items.any(func(i): return i.id == id and i.unlock.kind == "initial")),
		"the Royal Kit is initial, carries Royal's Page Pins and Scepter Balls (KIT-2), and racks only shipped items available from the start", failures)
	_expect(_title_kit(royal.kits[1], "kit.court", "gate.royal_champion", ["gate.lord_tally_cleared", "gate.herald_cleared", "gate.duchess_cleared"], catalogue, items),
		"the Court Kit waits for the Royal title and carries only items its bosses unlock (KIT-2)", failures)
	for lane in ["lane_condition.inlay", "lane_condition.crowned"]:
		_expect(items.get(lane, {}).get("category") == "lane_condition", "%s is an authored lane condition" % lane, failures)
	for rule in ["boss_rule.one_and_done", "boss_rule.mult_cap", "boss_rule.court_order"]:
		_expect(items.get(rule, {}).get("category") == "boss_rule", "%s is an authored boss rule" % rule, failures)
	_expect(ContentSet.SETS.has("royal") and ContentSet.career_graph().leagues.has("league.royal"), "Royal is live (E22-L04): a content set, in the registry", failures)
	var copy: Dictionary = royal.duplicate(true)
	copy.divisions[7].rivals[0].extra_rules = ["boss_rule.rust"]
	_expect(not Leagues.validate_spec(copy, roster, ahead, "royal.json").is_empty(), "a Royal champion with another League's rule is refused", failures)

## E17-L05 (W19-2): the Spectral League spec. Eight Divisions, opened by the Neon title
## alone; the Hush, the Winter Widow and Wisp recur, and the Widow is champion with
## Charm Freeze plus Silence on the Ghost Line; the Mirror Line and the Ghost Line
## (owner, 2026-12-11) on features from Division 2 and bosses from Division 3; two kits
## (owner, 2026-12-11), the initial one racking only shipped initial items; pending:
## no content set and not in the registry until E22-L05.
static func _spectral(specs: Array, roster: Dictionary, ahead: Dictionary, catalogue: Dictionary, failures: Array[String]) -> void:
	var found: Array = specs.filter(func(s): return s.data.get("id") == "league.spectral")
	_expect(found.size() == 1, "content/leagues/spectral.json is the Spectral League spec", failures)
	if found.is_empty():
		return
	var spectral: Dictionary = found[0].data
	var errors := Leagues.validate_spec(spectral, roster, ahead, "spectral.json")
	_expect(errors.is_empty(), "the Spectral spec validates: %s" % str(errors), failures)
	var bosses: Array = spectral.divisions.map(func(d): return String(d.matches[2].rival))
	_expect(bosses == ["rival.hush", "rival.winter_widow", "rival.wisp", "rival.hush", "rival.winter_widow", "rival.wisp", "rival.hush", "rival.winter_widow_champion"],
		"the Hush, the Winter Widow and Wisp recur, and the Widow is the champion: %s" % str(bosses), failures)
	var champion: Dictionary = spectral.divisions[7].rivals[0]
	_expect(champion.rule == "boss_rule.charm_freeze" and champion.extra_rules == ["boss_rule.silence"] and champion.of == "rival.winter_widow"
		and spectral.divisions[7].matches[2].name == "Championship" and spectral.divisions[7].matches[2].lanes == ["lane_condition.ghost_line"],
		"the champion plays Charm Freeze plus Silence on the Ghost Line in the Championship", failures)
	var neon: Dictionary = specs.filter(func(s): return s.data.id == "league.neon")[0].data
	_expect(spectral.access == ["gate.house_champion", "gate.neon_champion", "gate.salvage_champion", "gate.royal_champion"] and int(spectral.access_count) == 2 and not neon.championship.has("opens")
		and spectral.championship.gates == ["gate.spectral_champion"] and not spectral.championship.has("opens") and not spectral.has("access_reach"),
		"LEAGUE-ACCESS (owner, 2026-12-22): Spectral opens on any two of the House, Neon, Salvage and Royal titles (no Division route); its own title opens nothing alone and counts toward Foundry's three", failures)
	_expect(spectral.lanes == ["lane_condition.house_oil", "lane_condition.mirror", "lane_condition.ghost_line"]
		and spectral.divisions.slice(1).all(func(d): return d.matches[1].has("lanes")) and spectral.divisions.all(func(d): return not d.matches[0].has("lanes"))
		and not spectral.divisions[0].matches[1].has("lanes") and spectral.divisions.slice(2).all(func(d): return d.matches[2].lanes[0] != "lane_condition.house_oil"),
		"the Mirror Line and the Ghost Line join House Oil; features from Division 2 and bosses from Division 3 play a Spectral lane, openers keep House Oil", failures)
	var house: Dictionary = specs.filter(func(s): return s.data.id == "league.house")[0].data
	_expect(spectral.divisions.map(func(d): return d.matches.map(func(m): return int(m.target))) == house.divisions.map(func(d): return d.matches.map(func(m): return int(m.target))),
		"Spectral's targets follow E24a's curve (provisional until E24)", failures)
	var items := {}
	for item in ahead.items:
		items[item.id] = item
	var kit: Dictionary = spectral.kits[0]
	_expect(spectral.kits.size() == 2 and kit.id == "kit.spectral" and kit.unlock == "initial" and items.get("kit.spectral", {}).get("category") == "kit"
		and kit.pins.size() == 10 and kit.deck.count("ball.wraith") == 2 and int(kit.money) == 6
		and (kit.pins + kit.deck).all(func(id): return catalogue.items.any(func(i): return i.id == id and i.unlock.kind == "initial")),
		"the Spectral Kit is initial and carries only items available from the start, Spectral's Wraith Ball among them (W19-12)", failures)
	var seance: Dictionary = spectral.kits[1]
	_expect(_title_kit(seance, "kit.seance", "gate.spectral_champion", ["gate.hush_cleared", "gate.winter_widow_cleared", "gate.wisp_cleared"], catalogue, items),
		"the Séance Kit waits for the Spectral title and carries only items its bosses unlock (W19-12: the Winter Widow's Frost Pins, the Hush's Revenant Balls)", failures)
	for lane in ["lane_condition.mirror", "lane_condition.ghost_line"]:
		_expect(items.get(lane, {}).get("category") == "lane_condition", "%s is an authored lane condition" % lane, failures)
	for rule in ["boss_rule.charm_freeze", "boss_rule.silence", "boss_rule.fading"]:
		_expect(items.get(rule, {}).get("category") == "boss_rule", "%s is an authored boss rule" % rule, failures)
	var graph: Dictionary = ContentSet.career_graph()
	_expect(ContentSet.SETS.has("spectral") and "spectral" in ContentSet.LEAGUES and graph.leagues.has("league.spectral")
		and graph.leagues["league.spectral"].get("access", []) == spectral.access and int(graph.leagues["league.spectral"].get("access_count", 0)) == 2,
		"Spectral is live (E22-L05): its content set, a carried League for kits, and in the registry with its access", failures)
	var copy: Dictionary = spectral.duplicate(true)
	copy.divisions[7].rivals[0].extra_rules = ["boss_rule.court_order"]
	_expect(not Leagues.validate_spec(copy, roster, ahead, "spectral.json").is_empty(), "a Spectral champion with another League's rule is refused", failures)

## E17-L06 (W20-2): the Foundry League spec. Eight Divisions, opened by any four of the
## first five titles (owner, 2026-12-12); four rivals recur as the House League's do,
## and Iron Mae is champion with Heavy Set plus Pressure Gauge on the Slag Heap (D5);
## the Rolling Mill and the Slag Heap (D3) on features from Division 2 and bosses from
## Division 3; two kits (D6), the initial one racking only shipped initial items; the
## owner's track wired (D7); pending: no content set and not in the registry until W20-12.
static func _foundry(specs: Array, roster: Dictionary, ahead: Dictionary, catalogue: Dictionary, failures: Array[String]) -> void:
	var found: Array = specs.filter(func(s): return s.data.get("id") == "league.foundry")
	_expect(found.size() == 1, "content/leagues/foundry.json is the Foundry League spec", failures)
	if found.is_empty():
		return
	var foundry: Dictionary = found[0].data
	var errors := Leagues.validate_spec(foundry, roster, ahead, "foundry.json")
	_expect(errors.is_empty(), "the Foundry spec validates: %s" % str(errors), failures)
	var bosses: Array = foundry.divisions.map(func(d): return String(d.matches[2].rival))
	_expect(bosses == ["rival.gauge", "rival.iron_mae", "rival.glassjaw", "rival.foreman_kole", "rival.gauge", "rival.glassjaw", "rival.foreman_kole", "rival.iron_mae_champion"],
		"Gauge, Iron Mae, Glassjaw and Foreman Kole recur in the House League's order, and Iron Mae is the champion: %s" % str(bosses), failures)
	var champion: Dictionary = foundry.divisions[7].rivals[0]
	_expect(champion.rule == "boss_rule.heavy_set" and champion.extra_rules == ["boss_rule.pressure_gauge"] and champion.of == "rival.iron_mae"
		and foundry.divisions[7].matches[2].name == "Championship" and foundry.divisions[7].matches[2].lanes == ["lane_condition.slag_heap"],
		"D5: the champion plays Heavy Set plus Pressure Gauge on the Slag Heap in the Championship", failures)
	var spectral: Dictionary = specs.filter(func(s): return s.data.id == "league.spectral")[0].data
	_expect(foundry.access == ["gate.house_champion", "gate.neon_champion", "gate.salvage_champion", "gate.royal_champion", "gate.spectral_champion"] and int(foundry.access_count) == 3
		and not foundry.has("access_reach") and not spectral.championship.has("opens") and foundry.championship.gates == ["gate.foundry_champion"] and not foundry.championship.has("opens"),
		"LEAGUE-ACCESS (owner, 2026-12-22): Foundry opens on any three of the first five titles; its title opens nothing (D8: Nature stays a Coming Soon card)", failures)
	_expect(foundry.lanes == ["lane_condition.house_oil", "lane_condition.rolling_mill", "lane_condition.slag_heap"]
		and foundry.divisions.slice(1).all(func(d): return d.matches[1].has("lanes")) and foundry.divisions.all(func(d): return not d.matches[0].has("lanes"))
		and not foundry.divisions[0].matches[1].has("lanes") and foundry.divisions.slice(2).all(func(d): return d.matches[2].lanes[0] != "lane_condition.house_oil"),
		"D3: the Rolling Mill and the Slag Heap join House Oil; features from Division 2 and bosses from Division 3 play a Foundry lane, openers keep House Oil", failures)
	var gauge_frames := 0
	for d in foundry.divisions:
		var rival: Dictionary = d.rivals[0]
		if rival.rule == "boss_rule.pressure_gauge" or "boss_rule.pressure_gauge" in rival.get("extra_rules", []):
			gauge_frames += int(d.frames_per_match)
	_expect(gauge_frames == 6, "D4: a run plays at most six frames under Pressure Gauge (Divisions 1, 5 and the Championship), so Under Pressure's three are reachable: %d" % gauge_frames, failures)
	var house: Dictionary = specs.filter(func(s): return s.data.id == "league.house")[0].data
	_expect(foundry.divisions.map(func(d): return d.matches.map(func(m): return int(m.target))) == house.divisions.map(func(d): return d.matches.map(func(m): return int(m.target))),
		"Foundry's targets follow E24a's curve (provisional until E24)", failures)
	var items := {}
	for item in ahead.items:
		items[item.id] = item
	var kit: Dictionary = foundry.kits[0]
	_expect(foundry.kits.size() == 2 and kit.id == "kit.foundry" and kit.unlock == "initial" and items.get("kit.foundry", {}).get("category") == "kit"
		and kit.pins.size() == 10 and int(kit.money) == 6 and kit.deck.count("ball.wrecking") == 2 and kit.deck.count("ball.spark") == 2
		and (kit.pins + kit.deck).all(func(id): return catalogue.items.any(func(i): return i.id == id and i.unlock.kind == "initial")),
		"the Foundry Kit is initial and carries only items available from the start", failures)
	var forge: Dictionary = foundry.kits[1]
	_expect(_title_kit(forge, "kit.forge", "gate.foundry_champion", ["gate.gauge_cleared", "gate.iron_mae_cleared", "gate.glassjaw_cleared", "gate.foreman_kole_cleared"], catalogue, items),
		"the Forge Kit waits for the Foundry title, and carries only items its rivals unlock (KIT-FO)", failures)
	for lane in ["lane_condition.rolling_mill", "lane_condition.slag_heap"]:
		_expect(items.get(lane, {}).get("category") == "lane_condition" and "straight" in items[lane].synergy_tags,
			"%s is an authored lane condition that changes a straight throw (D3)" % lane, failures)
	for rule in ["boss_rule.heavy_set", "boss_rule.brittle_rack", "boss_rule.blast_doors", "boss_rule.pressure_gauge"]:
		_expect(items.get(rule, {}).get("category") == "boss_rule", "%s is an authored boss rule" % rule, failures)
	var graph: Dictionary = ContentSet.career_graph()
	var registered: Dictionary = graph.leagues.get("league.foundry", {})
	_expect(ContentSet.SETS.has("foundry") and "foundry" in ContentSet.LEAGUES and registered.get("content_set") == "foundry"
		and registered.get("access", []) == foundry.access and int(registered.get("access_count", 0)) == int(foundry.access_count)
		and registered.get("championship", {}).get("gates", []) == ["gate.foundry_champion"]
		and not preload("res://src/bootstrap/bootstrap.gd").PENDING_LEAGUES.any(func(p): return p[0] == "foundry"),
		"W20-12 (E22-L06): Foundry is live: its content set, the registry's League with the spec's access, its title gate, no Coming Soon card", failures)
	_expect(preload("res://src/presentation/soundtrack.gd").TRACKS.get("league.foundry", "") == "res://assets/audio/music/foundry.ogg",
		"D7: the owner's Foundry track is wired", failures)
	var copy: Dictionary = foundry.duplicate(true)
	copy.divisions[7].rivals[0].extra_rules = ["boss_rule.fading"]
	_expect(not Leagues.validate_spec(copy, roster, ahead, "foundry.json").is_empty(), "a Foundry champion with another League's rule is refused", failures)
	copy = foundry.duplicate(true)
	copy.divisions[3].matches[2].lanes = ["lane_condition.mirror"]
	_expect(not Leagues.validate_spec(copy, roster, ahead, "foundry.json").is_empty(), "a Foundry boss on another League's lane is refused", failures)

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(label)

## E17-L07 (owner, 2026-12-22): the Nature League spec. Eight Divisions, opened by any
## four of the first six titles; four rivals recur as the House League's do, and Briar is
## champion with Overgrowth plus Hibernation on the Moss lane; Thorns, Wind and Moss on
## features from Division 2 and bosses from Division 3; bees stay supplemental (one rival
## of four, not the champion); two kits, the initial one racking only shipped initial
## items; pending: no content set and not in the registry until E22-L07.
static func _nature(specs: Array, roster: Dictionary, ahead: Dictionary, catalogue: Dictionary, failures: Array[String]) -> void:
	var found: Array = specs.filter(func(s): return s.data.get("id") == "league.nature")
	_expect(found.size() == 1, "content/leagues/nature.json is the Nature League spec", failures)
	if found.is_empty():
		return
	var nature: Dictionary = found[0].data
	var errors := Leagues.validate_spec(nature, roster, ahead, "nature.json")
	_expect(errors.is_empty(), "the Nature spec validates: %s" % str(errors), failures)
	var bosses: Array = nature.divisions.map(func(d): return String(d.matches[2].rival))
	_expect(bosses == ["rival.wren", "rival.briar", "rival.queenie", "rival.burl", "rival.wren", "rival.queenie", "rival.burl", "rival.briar_champion"],
		"Wren, Briar, Queenie and Burl recur in the House League's order, and Briar is the champion: %s" % str(bosses), failures)
	var champion: Dictionary = nature.divisions[7].rivals[0]
	_expect(champion.rule == "boss_rule.overgrowth" and champion.extra_rules == ["boss_rule.hibernation"] and champion.of == "rival.briar"
		and nature.divisions[7].matches[2].name == "Championship" and nature.divisions[7].matches[2].lanes == ["lane_condition.moss"],
		"the champion plays Overgrowth plus Hibernation on the Moss lane in the Championship", failures)
	var honey: Array = nature.divisions.filter(func(d): return "boss_rule.honeytrap" in [d.rivals[0].rule] + d.rivals[0].get("extra_rules", []))
	_expect(honey.map(func(d): return int(d.division)) == [3, 6], "owner, 2026-12-22: bees are supplemental, so only Queenie's two matches play Honeytrap", failures)
	var foundry: Dictionary = specs.filter(func(s): return s.data.id == "league.foundry")[0].data
	_expect(nature.access == ["gate.house_champion", "gate.neon_champion", "gate.salvage_champion", "gate.royal_champion", "gate.spectral_champion", "gate.foundry_champion"] and int(nature.access_count) == 4
		and not nature.has("access_reach") and not foundry.championship.has("opens") and nature.championship.gates == ["gate.nature_champion"] and not nature.championship.has("opens"),
		"LEAGUE-ACCESS (owner, 2026-12-22): Nature opens on any four of the first six titles; its title opens nothing", failures)
	_expect(nature.lanes == ["lane_condition.house_oil", "lane_condition.thorns", "lane_condition.wind", "lane_condition.moss"]
		and nature.divisions.slice(1).all(func(d): return d.matches[1].has("lanes")) and nature.divisions.all(func(d): return not d.matches[0].has("lanes"))
		and not nature.divisions[0].matches[1].has("lanes") and nature.divisions.slice(2).all(func(d): return d.matches[2].lanes[0] != "lane_condition.house_oil"),
		"Thorns, Wind and Moss join House Oil; features from Division 2 and bosses from Division 3 play a Nature lane, openers keep House Oil", failures)
	var house: Dictionary = specs.filter(func(s): return s.data.id == "league.house")[0].data
	_expect(nature.divisions.map(func(d): return d.matches.map(func(m): return int(m.target))) == house.divisions.map(func(d): return d.matches.map(func(m): return int(m.target))),
		"Nature's targets follow E24a's curve (provisional until E24; High Stakes' are measured at go-live)", failures)
	var items := {}
	for item in ahead.items:
		items[item.id] = item
	var kit: Dictionary = nature.kits[0]
	_expect(nature.kits.size() == 2 and kit.id == "kit.meadow" and kit.unlock == "initial" and items.get("kit.meadow", {}).get("category") == "kit"
		and kit.pins.size() == 10 and int(kit.money) == 6
		and (kit.pins + kit.deck).all(func(id): return catalogue.items.any(func(i): return i.id == id and i.unlock.kind == "initial")),
		"the Meadow Kit is initial and carries only items available from the start (interim until the kit step)", failures)
	var grove: Dictionary = nature.kits[1]
	_expect(grove.id == "kit.grove" and grove.unlock == "gate.nature_champion" and items.get("kit.grove", {}).get("category") == "kit",
		"the Grove Kit waits for the Nature title", failures)
	for lane in ["lane_condition.thorns", "lane_condition.wind"]:
		_expect(items.get(lane, {}).get("category") == "lane_condition" and "straight" in items[lane].synergy_tags and not ["curve", "hook"].any(func(t): return t in items[lane].synergy_tags),
			"owner, 2026-12-24: %s is an authored lane condition that fights straight throws, not curves" % lane, failures)
	var played: Array = nature.divisions.slice(1).reduce(func(all, d): return all + d.matches[1].lanes + d.matches[2].lanes, [])
	_expect(played.filter(func(l): return l in ["lane_condition.thorns", "lane_condition.wind"]).size() >= 9 and not items.has("lane_condition.rainfall"),
		"owner, 2026-12-24: Nature fights straight throws, so Thorns or Wind plays in nine of the fourteen features and bosses from Division 2, and Rainfall is gone: %s" % str(played), failures)
	_expect(nature.divisions.slice(1).all(func(d): return d.matches[1].lanes != d.matches[2].lanes),
		"no Division from 2 on plays one lane in both its feature and its boss match", failures)
	_expect(items.get("lane_condition.moss", {}).get("category") == "lane_condition" and ["straight", "curve"].all(func(t): return t in items["lane_condition.moss"].synergy_tags),
		"Moss is an authored lane condition that answers a repeated line, straight or curved", failures)
	for rule in ["boss_rule.migration", "boss_rule.overgrowth", "boss_rule.honeytrap", "boss_rule.hibernation"]:
		_expect(items.get(rule, {}).get("category") == "boss_rule", "%s is an authored boss rule" % rule, failures)
	var graph: Dictionary = ContentSet.career_graph()
	var registered: Dictionary = graph.leagues.get("league.nature", {})
	_expect(ContentSet.SETS.has("nature") and "nature" in ContentSet.LEAGUES and registered.get("content_set") == "nature"
		and registered.get("access", []) == nature.access and int(registered.get("access_count", 0)) == int(nature.access_count)
		and registered.get("championship", {}).get("gates", []) == ["gate.nature_champion"]
		and not preload("res://src/bootstrap/bootstrap.gd").PENDING_LEAGUES.any(func(p): return p[0] == "nature"),
		"E22-L07 (W21-15): Nature is live: its content set, the registry's League with the spec's access, its title gate, no Coming Soon card", failures)
	_expect(preload("res://src/presentation/soundtrack.gd").TRACKS.get("league.nature", "") == "res://assets/audio/music/nature.ogg",
		"MUSIC-2: the owner's Nature track is wired", failures)
	var copy: Dictionary = nature.duplicate(true)
	copy.divisions[7].rivals[0].extra_rules = ["boss_rule.pressure_gauge"]
	_expect(not Leagues.validate_spec(copy, roster, ahead, "nature.json").is_empty(), "a Nature champion with another League's rule is refused", failures)
	copy = nature.duplicate(true)
	copy.divisions[3].matches[2].lanes = ["lane_condition.slag_heap"]
	_expect(not Leagues.validate_spec(copy, roster, ahead, "nature.json").is_empty(), "a Nature boss on another League's lane is refused", failures)

static func _roster_refusals(roster: Dictionary, ahead: Dictionary, failures: Array[String]) -> void:
	var refuses := func(change: Callable, text: String, label: String) -> void:
		var copy: Dictionary = roster.duplicate(true)
		change.call(copy)
		var errors := Leagues.validate_roster(copy, ahead)
		_expect(errors.any(func(e): return e.contains(text)), "%s is refused (%s): %s" % [label, text, str(errors)], failures)
	refuses.call(func(r): r.rivals[3].rule = r.rivals[2].rule, "one rival per rule", "two rivals sharing a rule")
	refuses.call(func(r): r.rivals.pop_back(), "has no rival", "a boss rule without a rival")
	refuses.call(func(r): r.rivals[4].league = "league.house", "the plan sets", "a League with the wrong number of rivals")
	refuses.call(func(r): r.rivals[0].rule = "charm.encore", "needs a boss rule", "a rival whose rule is not a boss rule")

static func _spec_refusals(house: Dictionary, roster: Dictionary, ahead: Dictionary, failures: Array[String]) -> void:
	var refuses := func(change: Callable, text: String, label: String) -> void:
		var copy: Dictionary = house.duplicate(true)
		change.call(copy)
		var errors := Leagues.validate_spec(copy, roster, ahead, "house.json")
		_expect(errors.any(func(e): return e.contains(text)), "%s is refused (%s): %s" % [label, text, str(errors)], failures)
	refuses.call(func(h): h.divisions.pop_back(), "a League has 8 Divisions", "seven Divisions")
	refuses.call(func(h): h.divisions[4].matches[2].target = 100; h.divisions[4].matches[1].target = 90; h.divisions[4].matches[0].target = 80, "rises across the League", "a falling boss target")
	refuses.call(func(h): h.divisions[0].matches[2].lanes = ["lane_condition.neon_glow"], "from the League's pool", "a lane outside the pool")
	refuses.call(func(h): h.divisions[7].rivals[0].extra_rules = ["boss_rule.oil_slick"], "extra rules from the same League", "a champion with another League's rule")
	refuses.call(func(h): h.divisions[2].rivals[0].reactions.erase("defeated"), "needs every reaction", "a missing reaction")
	refuses.call(func(h): h.kits[1].id = "kit.nope", "is not a kit item", "an unknown kit")
	refuses.call(func(h): h.divisions[3].matches[2].rival = "rival.slick"; h.divisions[3].rivals = [roster.rivals.filter(func(r): return r.id == "rival.slick")[0]], "not one of this League's roster rivals", "another League's rival")

## D05's nine boss rules: counter tags in the registry, each met by an initially available item.
static func _counters(catalogue: Dictionary, failures: Array[String]) -> void:
	var counters: Dictionary = Graph.read(ContentSet.UNLOCKS).counters
	var d05: Array = Authored.load_all().filter(func(b): return b.data.batch == "E17-D05")
	var rules: Array = d05[0].data.definitions.filter(func(d): return d.item.category == "boss_rule").map(func(d): return d.item.id) + d05[0].data.landed.filter(func(l): return l.id.begins_with("boss_rule.")).map(func(l): return l.id) if not d05.is_empty() else []
	_expect(rules.size() == 9, "D05 writes nine boss rules (House Pins landed by E18-C05)", failures)
	for id in rules:
		var tags: Array = counters.get(id, [])
		var answer: bool = catalogue.items.any(func(i): return i.unlock.kind == "initial" and float(i.pool_weight) > 0 and i.synergy_tags.any(func(t): return t in tags))
		_expect(not tags.is_empty() and answer, "%s has counter tags met by an initially available item" % id, failures)

## KIT-2: a title kit opens with its League's title, is in the catalogue, and holds only
## initial items or items the League's rivals unlock (a champion has beaten them all).
static func _title_kit(kit: Dictionary, id: String, gate: String, rival_gates: Array, catalogue: Dictionary, items: Dictionary) -> bool:
	var reward_items: Array = (kit.pins + kit.deck).filter(func(i): return i != "pin.wood")
	var allowed := func(i): return catalogue.items.any(func(e): return e.id == i and (e.unlock.kind == "initial" or (e.unlock.kind == "boss" and e.unlock.prerequisites.all(func(g): return g in rival_gates))))
	return (kit.id == id and kit.unlock == gate and items.get(id, {}).get("category") == "kit" and kit.pins.size() == 10 and not reward_items.is_empty()
		and (kit.pins + kit.deck).all(allowed))

