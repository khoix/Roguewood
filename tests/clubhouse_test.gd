extends RefCounted
## E16 Clubhouse model: League board rows and records, binder states and their
## requirements and history, trophy shelf (titles, ribbons, plaques, decorations),
## goals with tracking, latest unlocks, cosmetic validation and art placeholders.
const Model = preload("res://src/clubhouse/clubhouse_model.gd")
const Art = preload("res://src/clubhouse/clubhouse_art.gd")
const Career = preload("res://src/persistence/career_profile.gd")
const ContentSet = preload("res://src/rules/content_set.gd")
const Graph = preload("res://src/career/unlock_graph.gd")

static func run() -> Array[String]:
	var failures: Array[String] = []
	var graph := ContentSet.career_graph(ContentSet.UNLOCKS)
	_expect(graph.errors.is_empty(), "the production graph (with cosmetics) validates: %s" % str(graph.errors), failures)
	_fresh(graph, failures)
	_after_play(graph, failures)
	_goals(graph, failures)
	_cosmetic_rules(failures)
	_art(failures)
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(label)

static func _entry(entries: Array, id: String) -> Dictionary:
	for e in entries:
		if e.id == id:
			return e
	return {}

static func _fresh(graph: Dictionary, failures: Array[String]) -> void:
	var career := Career.fresh()
	var rows := Model.board(career, graph)
	_expect(rows.size() == 8 and rows[0].id == "league.house" and rows[0].access.is_empty() and Model.record_line(rows[0]) == "House League · Not played yet"
		and rows[1].id == "league.neon" and rows[1].access.is_empty() and Model.record_line(rows[1]) == "Neon League · Not played yet"
		and rows[2].id == "league.salvage" and rows[2].access.is_empty() and Model.record_line(rows[2]) == "Salvage League · Not played yet"
		and rows[3].id == "league.royal" and rows[3].access == "Locked: 1 of these: Win the House League; Win the Neon League; Win the Salvage League. Or reach Division 8 in any 2 of the House League, the Neon League and the Salvage League"
		and rows[4].id == "league.spectral" and rows[4].access == "Locked: 2 of these: Win the House League; Win the Neon League; Win the Salvage League; Win the Royal League"
		and rows[5].id == "league.foundry" and rows[5].access == "Locked: 3 of these: Win the House League; Win the Neon League; Win the Salvage League; Win the Royal League; Win the Spectral League"
		and rows[6].id == "league.nature" and rows[6].access == "Locked: 4 of these: Win the House League; Win the Neon League; Win the Salvage League; Win the Royal League; Win the Spectral League; Win the Foundry League",
		"a fresh board: the House, Neon, Salvage and campaign Leagues open, Royal locked behind one of their titles or Division 8 in two of them, Spectral behind two of four, Foundry behind three of five, Nature behind four of six (LEAGUE-ACCESS, E22-L07), nothing played: %s / %s / %s / %s" % [rows[3].access, rows[4].access, rows[5].access, rows[6].access], failures)
	# LEAGUE-ACCESS (owner, 2026-12-22): Division 8 reached in one League; the Board asks for one more of the others.
	var deep := Career.fresh()
	deep.records["league.neon"] = {"best_division": 8}
	var royal_row: Dictionary = Model.board(deep, graph)[3]
	_expect(royal_row.access == "Locked: 1 of these: Win the House League; Win the Neon League; Win the Salvage League. Or reach Division 8 in 1 more of the House League and the Salvage League",
		"Division 8 in the Neon League: one more of the other two: %s" % royal_row.access, failures)
	deep.records["league.salvage"] = {"best_division": 8}
	_expect(Model.board(deep, graph)[3].access.is_empty(), "and in the Salvage League too: Royal is open", failures)
	var binder := Model.binder(career, graph, graph.catalogue)
	var counts := Model.binder_counts(binder)
	_expect(binder.size() == 275 and counts.locked == 97 and counts.available == 178 and counts.discovered == 0, "a fresh binder: 97 Locked, 178 Available (boss rules excluded; E22-L04 adds Royal's 29, KIT-2 two title kits, E22-L05 Spectral's 32, E22-L06 Foundry's 38, E22-L07 Nature's 33)", failures)
	var encore := _entry(binder, "charm.encore")
	_expect(encore.state == "locked" and encore.requirement == "Beat The Surveyor (House League)" and encore.asset == _entry(graph.catalogue.items, "charm.encore").assets.card and Art.has_art(encore.asset),
		"Encore names its unlocking rival and resolves its catalogue card artwork", failures)
	_expect(Model.inspect(encore, graph.catalogue).contains("Unlock: Beat The Surveyor (House League). It then joins the pool from your next run."),
		"inspecting a locked card explains the unlock and the next-attempt rule", failures)
	var shelf := Model.trophies(career, graph)
	_expect(shelf.all(func(t): return not t.earned) and shelf.filter(func(t): return t.kind == "plaque").map(func(t): return t.id) == ["rival.briar", "rival.briar_champion", "rival.burl", "rival.custodian", "rival.custodian_champion", "rival.dj_flicker", "rival.dj_flicker_champion", "rival.duchess", "rival.duchess_champion", "rival.foreman_kole", "rival.gauge", "rival.glassjaw", "rival.grimewell", "rival.herald", "rival.hush", "rival.iron_mae", "rival.iron_mae_champion", "rival.laser_lena", "rival.lord_tally", "rival.miser_moll", "rival.old_lou", "rival.proprietor", "rival.queenie", "rival.scrapjack", "rival.scrapjack_champion", "rival.slick", "rival.surveyor", "rival.winter_widow", "rival.winter_widow_champion", "rival.wisp", "rival.wren"],
		"a fresh shelf: nothing earned; plaques for the House League's five rivals, the Neon League's four, Salvage's four, Royal's four, Spectral's four, Foundry's five and Nature's five, not provisional encounters", failures)
	_expect(shelf.filter(func(t): return t.kind == "trophy").map(func(t): return t.asset) == ["trophy.house", "trophy.neon", "trophy.salvage", "trophy.royal", "trophy.spectral", "trophy.foundry", "trophy.nature", "trophy.house_campaign"]
		and shelf.filter(func(t): return t.kind == "decoration").size() == 3, "trophy and decoration slots carry stable asset IDs", failures)
	# UI-37: the game's board offers House, Neon and (E22-L03) Salvage; the provisional House Campaign gets no record or trophy there.
	var offered := ["house", "neon", "salvage"]
	_expect(Model.board(career, graph, offered).map(func(r): return r.id) == ["league.house", "league.neon", "league.salvage"]
		and Model.trophies(career, graph, offered).filter(func(t): return t.kind == "trophy").map(func(t): return t.id) == ["league.house", "league.neon", "league.salvage"]
		and Model.board(career, graph, ["slice", "campaign"]).any(func(r): return r.id == "league.house_campaign"),
		"League records and trophies list only the Leagues the board offers (the Campaign only beside the test slice)", failures)
	_expect(Model.latest(career, graph).is_empty(), "no unlocks yet", failures)

static func _after_play(graph: Dictionary, failures: Array[String]) -> void:
	var career := Career.fresh()
	var slice := ContentSet.load_set("slice")
	var uid := Career.begin_attempt(career)
	Career.record_items(career, ["pin.wood", "ball.echo", "charm.flat_bonus"], uid)
	Career.record_first_clear(career, slice.divisions[0].rivals[0], 1, uid)
	Career.bank_frame(career, uid, 1, {"spares": 1, "strikes": 0, "curved_strikes": 0, "materials": ["pin.wood"]},
		{"league": "league.house", "practice": false, "division": 2, "total": 4000, "frame_score": 600}, graph.objectives)
	var later := Career.begin_attempt(career)
	Career.record_items(career, ["pin.wood", "charm.finisher"], later)
	Career.record_first_clear(career, slice.divisions[1].rivals[0], 1, later)
	Career.record_championship(career, graph.leagues["league.house"], later, ["pin.wood", "charm.finisher"])
	var binder := Model.binder(career, graph, graph.catalogue)
	_expect(_entry(binder, "pin.wood").state == "mastered" and _entry(binder, "charm.flat_bonus").state == "discovered"
		and _entry(binder, "charm.encore").state == "available" and _entry(binder, "charm.gold_rush").state == "available",
		"all four states: Mastered (owned in a win), Discovered, Available (unlocked or never owned)", failures)
	_expect(Model.inspect(_entry(binder, "pin.wood"), graph.catalogue).contains("Owned in 2 runs and 1 League win.")
		and Model.inspect(_entry(binder, "charm.flat_bonus"), graph.catalogue).contains("Win a League with it in your build to master it."), "inspect shows history", failures)
	_expect(Model.binder(career, graph, graph.catalogue, "pin").all(func(e): return e.category == "pin") and Model.binder(career, graph, graph.catalogue, "pin").size() == 38,
		"the binder filters by category", failures)
	var row: Dictionary = Model.board(career, graph)[0]
	_expect(row.titles == 1 and row.attempts == 1 and row.best_total == 4000 and Model.record_line(row).contains("Best Division 2 · Best total 4000 · Best frame 600 · 1 Title"),
		"the board shows records and titles", failures)
	var shelf := Model.trophies(career, graph)
	var earned: Array = shelf.filter(func(t): return t.earned).map(func(t): return t.id)
	_expect(earned == ["league.house", "rival.custodian", "rival.surveyor", "deco.club_sign", "deco.trophy_case"],
		"titles, plaques and the milestone decorations are earned: %s" % str(earned), failures)
	# UI-92: each piece's preview story, with nothing that repeats its name or status.
	var title := Model.story(shelf.filter(func(t): return t.id == "league.house")[0], career, graph)
	_expect(title.tiles.size() == 3 and title.tiles[0] == ["1", "Title"] and title.boxes[0].caption == "Record"
		and String(title.boxes[0].body).begins_with("First won on run ") and title.boxes[1].caption == "Opened"
		and String(title.boxes[1].body).contains("Tournament Kit") and title.quote.mood == "defeated"
		and title.quote.rival == graph.champions["league.house"].rival, "a won title: its record, what it opened, the champion's line: %s" % str(title), failures)
	var plaque := Model.story(shelf.filter(func(t): return t.id == "rival.surveyor")[0], career, graph)
	_expect(String(plaque.meta).ends_with("Division 1") and plaque.boxes.any(func(b): return b.caption == "Opened" and String(b.body) == "Encore for the shop.")
		and plaque.quote == {"rival": "rival.surveyor", "mood": "defeated"}, "a won plaque: its Division, what it opened, the rival's line: %s" % str(plaque), failures)
	var neon := Model.story(Model.trophies(career, graph).filter(func(t): return t.id == "league.neon")[0], career, graph)
	_expect(neon.boxes[0].caption == "To earn" and neon.quote.is_empty() and neon.tiles.is_empty(), "a title not yet won: how to win it, and no rival's line until it is won (UI-93): %s" % str(neon), failures)
	var unbeaten: Array = Model.trophies(career, graph).filter(func(t): return t.kind == "plaque" and not t.earned)
	_expect(not unbeaten.is_empty() and Model.story(unbeaten[0], career, graph).quote.is_empty() and Model.story(unbeaten[0], career, graph).boxes[0].caption == "To earn",
		"a plaque not yet won: how to win it, and no rival's line (UI-93)", failures)
	var ribbon := Model.story(shelf.filter(func(t): return t.id == "mastery.both_halves")[0], career, graph)
	_expect(ribbon.meta == "One-run goal" and ribbon.progress.of == 2 and ribbon.quote.is_empty(), "a ribbon not yet earned: its goal and progress: %s" % str(ribbon), failures)
	_expect(Model.gate_rewards(graph, []) == "" and Model._listed(["A", "B", "C"]) == "A, B and C", "rewards in the player's words", failures)
	var latest := Model.latest(career, graph)
	_expect(latest.size() == 3 and latest[0].gate == "gate.house_champion" and latest[0].text == "Win the House League: Crown Pin, Split Specialist, Crown Jewel, Echo Charge, Tournament Kit join the shop pool from your next run."
		and latest[2].text == "Beat The Surveyor (House League): Encore joins the shop pool from your next run.", "latest unlocks, newest first: %s" % str(latest.map(func(l): return l.text)), failures)
	# UI-95: an unlock with no item shows what it awarded, with real art in every League.
	var Art = load("res://src/clubhouse/clubhouse_art.gd")
	for league_id in graph.leagues.keys():
		for rival_id in graph.rivals.keys():
			if graph.rivals[rival_id].league != league_id: continue
			var picture := Model.award_asset(graph, league_id + ":" + rival_id)
			_expect(not picture.is_empty() and Art.has_art(picture), "UI-95: beating %s shows %s, with art" % [rival_id, picture], failures)
		var trophy := Model.award_asset(graph, "championship:" + league_id)
		_expect(trophy == Model.asset_id("trophy", league_id) and Art.has_art(trophy), "UI-95: the %s title shows its trophy (%s)" % [league_id, trophy], failures)
	# Every mastery goal shows its ribbon (Foundry's three landed with pack 2, W20-15).
	for objective in graph.objectives:
		var goal_ribbon := Model.award_asset(graph, "mastery:" + objective.id)
		_expect(Art.has_art(goal_ribbon), "UI-95: %s shows its ribbon (%s)" % [objective.id, goal_ribbon], failures)
	var cleared := Career.fresh()
	cleared.unlocked = ["gate.house_champion_cleared"]
	var champion := "rival.custodian_champion"
	cleared.awards = {"gate.house_champion_cleared": {"source": "league.house:" + champion}}
	var cleared_row: Dictionary = Model.latest(cleared, graph)[0]
	_expect(graph.items_by_gate.get("gate.house_champion_cleared", []).is_empty() and cleared_row.asset == Model.asset_id("plaque", champion),
		"UI-95: the House champion cleared, which adds no item, shows the champion's plaque (%s, %s)" % [champion, cleared_row.asset], failures)

static func _goals(graph: Dictionary, failures: Array[String]) -> void:
	var career := Career.fresh()
	var objectives: Array = graph.objectives
	_expect(Career.goals(career, objectives, 0).map(func(g): return g.id) == ["mastery.spare_hand", "mastery.true_curve", "mastery.mixed_rack"], "untracked: the first three open goals", failures)
	_expect(Career.followed(career, objectives, 0).is_empty(), "nothing followed: no followed goals", failures)
	_expect(Career.toggle_tracked(career, "mastery.mixed_rack", objectives).is_empty() and Career.followed(career, objectives, 0).map(func(g): return g.id) == ["mastery.mixed_rack"] and Career.goals(career, objectives, 0).map(func(g): return g.id) == ["mastery.mixed_rack"],
		"following one goal shows it alone", failures)
	var done: Dictionary = career.duplicate(true)
	done.mastery["mastery.mixed_rack"] = {"career_attempt": 1}
	_expect(Career.followed(done, objectives, 0).is_empty(), "a followed goal that is complete leaves the list", failures)
	Career.toggle_tracked(career, "mastery.spare_hand", objectives)
	Career.toggle_tracked(career, "mastery.true_curve", objectives)
	var extra := {"id": "mastery.extra", "name": "E", "text": "e", "metric": "strikes", "threshold": 1, "scope": "career", "prerequisites": [], "gates": ["gate.e"], "reward": "e"}
	_expect(Career.toggle_tracked(career, "mastery.extra", objectives + [extra]).contains("follow 3 goals at once") and career.tracked.size() == 3, "at most three goals are followed", failures)
	_expect(Career.toggle_tracked(career, "mastery.true_curve", objectives).is_empty() and career.tracked.size() == 2, "unfollowing frees a place", failures)
	_expect(not Career.toggle_tracked(career, "mastery.nope", objectives).is_empty(), "unknown goals are refused", failures)
	career.mastery["mastery.spare_hand"] = {"career_attempt": 1}
	_expect(Career.toggle_tracked(career, "mastery.spare_hand", objectives).is_empty() and "mastery.spare_hand" not in career.tracked, "a completed goal can be unfollowed", failures)
	_expect(Career.toggle_tracked(career, "mastery.spare_hand", objectives) == "already complete", "a completed goal cannot be followed", failures)
	var rows := Model.goals(career, graph)
	_expect(rows.filter(func(g): return g.done).map(func(g): return g.id) == ["mastery.spare_hand"] and rows.filter(func(g): return g.tracked).map(func(g): return g.id) == ["mastery.mixed_rack"],
		"the Goals page shows done and tracked states", failures)
	# GOALS-CARDS: each goal under its League, with the items it wins, and a small copy
	# of every picture the page draws (tools/author_goal_art.py).
	var Page = load("res://src/clubhouse/goals_page.gd")
	for i in rows.size():
		var goal: Dictionary = rows[i]
		_expect(objectives[i].has("league") and goal.league_name == graph.leagues[goal.league].name and Page.LOOKS.has(String(goal.league).get_slice(".", 1)),
			"%s names its League (%s)" % [goal.id, goal.league], failures)
		# An item whose card is not painted yet (Nature's until W21-17) has no small copy to make.
		for asset in [goal.asset] + goal.items.filter(func(item): return bool(_entry(graph.catalogue.items, item.id).completeness.artwork)).map(func(item): return "card." + item.id):
			_expect(ResourceLoader.exists(Page.ART_DIR + asset + ".png"), "%s has a small %s (run tools/author_goal_art.py)" % [goal.id, asset], failures)
	var curve: Dictionary = rows.filter(func(g): return g.id == "mastery.true_curve")[0]
	_expect(curve.items.size() == 2 and {"id": "charm.banana_ball", "name": "Banana Ball"} in curve.items and {"id": "ball_mod.spin_wax", "name": "Spin Wax"} in curve.items,
		"True Curve wins the Banana Ball and Spin Wax: %s" % str(curve.items), failures)
	_expect(Page.SLOTS == Career.TRACK_LIMIT, "the tray has a slot for each goal that can be followed", failures)
	_expect(Career.validate(Career.normalized({"first_clears": {}, "unlocked": [], "awards": {}, "intros_seen": {}, "attempts": 0, "championships": {}, "mastery": {},
		"totals": {}, "tally": {}, "records": {}, "items": {}})).is_empty(), "a schema 2 Career saved before tracking still validates", failures)

static func _cosmetic_rules(failures: Array[String]) -> void:
	var registry := Graph.read(ContentSet.UNLOCKS)
	var graph := ContentSet.career_graph(ContentSet.UNLOCKS)
	var sources := {}
	for league_id in graph.leagues:
		sources[league_id] = ContentSet.graph_source(ContentSet.load_set(graph.leagues[league_id].content_set))
	registry.cosmetics.append({"id": "deco.club_sign", "name": "Again", "requires": {"first_clears": 1}})
	_expect(Graph.build(registry, graph.catalogue, sources).errors.any(func(e): return e.contains("duplicate id: deco.club_sign")), "cosmetic IDs are unique", failures)
	registry.cosmetics[-1] = {"id": "deco.bad", "name": "Bad", "requires": {"score": 100}}
	_expect(Graph.build(registry, graph.catalogue, sources).errors.any(func(e): return e.contains("deco.bad: requires one milestone count")), "cosmetics need a known milestone", failures)

static func _art(failures: Array[String]) -> void:
	var slot := Art.slot("test.missing_clubhouse_art", 96)
	_expect(slot.name == "Placeholder" and slot.get_child(0).text.contains("test.missing_clubhouse_art"), "missing art draws a placeholder naming its asset ID", failures)
	_expect(Art.path_for("trophy.house") == "res://assets/clubhouse/trophy.house.png" and Art.path_for("res://x.png") == "res://x.png", "asset paths resolve by ID", failures)
	slot.free()
