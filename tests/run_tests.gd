extends SceneTree
const Contracts = preload("res://src/contracts/contracts.gd")
const ContractTests = preload("res://tests/contracts_test.gd")

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var mode := args[0] if not args.is_empty() else "unit"
	var failures: Array[String] = []
	if mode == "physics":
		call_deferred("_physics", args)
		return
	if mode == "content":
		failures = Contracts.validate("catalogue", Contracts.read_json("res://content/catalogue.json"))
		# W20-20: Puzzle Challenge's puzzles against the catalogue.
		for e in load("res://src/rules/puzzles.gd").validate(Contracts.read_json("res://content/puzzles/puzzles.json"), load("res://src/rules/content_set.gd").load_set("practice").catalogue):
			failures.append(e)
		# Each content set: catalogue, League (Divisions, rivals, rules) and kit (E13).
		for set_id in ["slice", "lab"]:
			for e in load("res://src/rules/content_set.gd").load_set(set_id).errors:
				failures.append("%s: %s" % [set_id, e])
		# The Career unlock graphs (E15, ADR 010): production and lab fixtures.
		var content_set = load("res://src/rules/content_set.gd")
		for registry in [content_set.UNLOCKS, content_set.LAB_UNLOCKS]:
			var graph: Dictionary = content_set.career_graph(registry)
			for e in graph.errors:
				failures.append("%s: %s" % [registry, e])
			print("Unlock graph %s: %d gates, %d objectives, availability %s" % [registry, graph.gates.size(), graph.objectives.size(), str(graph.availability)])
		# E17 authored batches: valid against the catalogue and the prospective graph.
		var authored = load("res://src/content/authored_batches.gd")
		var batches: Array = authored.load_all()
		var production: Dictionary = content_set.load_set("slice").catalogue
		# E18-C23: landed entries against the whole catalogue (the slice leaves out the
		# items of Leagues not live yet, ContentSet.PENDING).
		var whole: Dictionary = load("res://src/contracts/contracts.gd").read_json("res://content/catalogue.json")
		var prospective: Dictionary = content_set.career_graph(content_set.UNLOCKS, authored.items(batches))
		for e in authored.validate(batches, whole, prospective.errors):
			failures.append(e)
		print("Authored batches: %d; counts (implemented/authored/target) %s" % [batches.size(), str(authored.counts(production, batches))])
		print("Primitives for E18: %s" % str(authored.primitives(batches)))
		# E17-L League specs and the rival roster, against the prospective catalogue.
		var leagues = load("res://src/content/league_specs.gd")
		var catalogue_ahead: Dictionary = production.duplicate(true)
		catalogue_ahead.items.append_array(authored.items(batches))
		var roster: Dictionary = leagues.roster()
		for e in leagues.validate_roster(roster, catalogue_ahead):
			failures.append(e)
		var specs: Array = leagues.load_all()
		for spec in specs:
			for e in leagues.validate_spec(spec.data, roster, catalogue_ahead, String(spec.path).get_file()):
				failures.append(e)
		print("League specs: %s" % leagues.summary(specs, roster))
		# The C05 and C13 fixture registries are production's plus their own League
		# (J03C05 and J03C13 only).
		var live: Dictionary = Contracts.read_json(content_set.UNLOCKS)
		for fixture_name in ["house_c05_unlocks.json", "neon_c13_unlocks.json", "salvage_c20_unlocks.json", "royal_c29_unlocks.json", "spectral_c34_unlocks.json", "foundry_c41_unlocks.json", "foundry_c44_unlocks.json", "foundry_c45_unlocks.json", "nature_c49_unlocks.json", "nature_c51_unlocks.json", "nature_c52_unlocks.json", "nature_c53_unlocks.json", "nature_c54_unlocks.json"]:
			var fixture: Dictionary = Contracts.read_json("res://content/fixtures/" + fixture_name)
			for key in live:
				if key not in ["batch", "note", "leagues"] and fixture.get(key) != _with_ahead(live[key], fixture_name, key):
					failures.append("%s: %s differs from the production registry; regenerate it" % [fixture_name, key])
			if fixture.get("leagues", []).slice(0, live.leagues.size()) != live.leagues:
				failures.append("%s: its Leagues must start with the production Leagues" % fixture_name)
			var fixture_graph: Dictionary = content_set.career_graph("res://content/fixtures/" + fixture_name)
			for e in fixture_graph.errors:
				failures.append("%s: %s" % [fixture_name, e])
		# E22-L01: the slice's registry is production's, with the slice as the House
		# League and the full League as league.house_full.
		var slice_fixture: Dictionary = Contracts.read_json(content_set.SLICE_UNLOCKS)
		for key in live:
			if key not in ["batch", "note", "leagues"] and slice_fixture.get(key) != live[key]:
				failures.append("slice_unlocks.json: %s differs from the production registry; regenerate it" % key)
		var expected: Array = live.leagues.map(func(l): return l.merged({"content_set": "slice"}, true) if l.id == "league.house" else l)
		expected.append(live.leagues.filter(func(l): return l.id == "league.house")[0].merged({"id": "league.house_full"}, true))
		if slice_fixture.get("leagues", []) != expected:
			failures.append("slice_unlocks.json: its Leagues must be production's with the slice as league.house, then league.house_full")
		for e in content_set.career_graph(content_set.SLICE_UNLOCKS).errors:
			failures.append("slice_unlocks.json: %s" % e)
		# UI-20: a League whose celebrations are marked complete has every variant.
		var theme_script = load("res://src/presentation/league_theme.gd")
		for league_id in theme_script.MANIFESTS:
			var manifest: Dictionary = Contracts.read_json(theme_script.MANIFESTS[league_id])
			var spec: Dictionary = Contracts.read_json("res://content/leagues/%s.json" % String(league_id).trim_prefix("league."))
			var rival_ids := {}
			for d in spec.get("divisions", []):
				for r in d.get("rivals", []): rival_ids[r.id] = true
			failures.append_array(theme_script.celebration_gaps(manifest, rival_ids.keys()))
		# The rivals' library of lines (owner, 2026-11-19): every League rival has at
		# least six per mood, each short enough for the bubble; no stray ids.
		var lines_script = load("res://src/presentation/rival_lines.gd")
		var league_rivals := {}
		for league_file in DirAccess.get_files_at("res://content/leagues"):
			if not league_file.ends_with(".json"): continue
			var league_data = Contracts.read_json("res://content/leagues/" + league_file)
			if not (league_data is Dictionary and league_data.has("divisions")): continue # the roster is not a League
			for d in league_data.divisions:
				for r in d.get("rivals", []): league_rivals[r.id] = r
		failures.append_array(lines_script.gaps(league_rivals.values()))
		for id in lines_script.library():
			if not league_rivals.has(id): failures.append("rival_lines.json: %s is not a League rival" % id)
		# UI-24: Talk the Talk's words and pictures.
		var glossary_script = load("res://src/clubhouse/glossary.gd")
		failures.append_array(glossary_script.validate(glossary_script.data()))
	elif mode == "unit":
		failures = ContractTests.run()
		failures.append_array(load("res://tests/endless_test.gd").run())
		failures.append_array(load("res://tests/league_shop_test.gd").run()) # ASTRA-ENDLESS: the owner's locked-League shop backlog
		failures.append_array(load("res://tests/house_tactical_art_test.gd").run())
		failures.append_array(load("res://tests/house_cleanup_art_test.gd").run())
		failures.append_array(load("res://tests/neon_n1_art_test.gd").run())
		failures.append_array(load("res://tests/neon_n2_art_test.gd").run())
		failures.append_array(load("res://tests/neon_n3_art_test.gd").run())
		failures.append_array(load("res://tests/neon_n4_art_test.gd").run())
		failures.append_array(load("res://tests/neon_n5_art_test.gd").run())
		failures.append_array(load("res://tests/neon_pin_deck_art_test.gd").run())
		failures.append_array(load("res://tests/card_transparency_test.gd").run())
		failures.append_array(load("res://tests/ball_look_test.gd").run()) # BALL-LOOKS
		failures.append_array(load("res://tests/perf2_test.gd").run())
		failures.append_array(load("res://tests/perf8_test.gd").run())
		failures.append_array(load("res://tests/perf9_test.gd").run())
		failures.append_array(load("res://tests/crash_test.gd").run()) # CRASH-1
		failures.append_array(load("res://tests/music_load_test.gd").run())
		failures.append_array(load("res://tests/about_test.gd").run())
		failures.append_array(load("res://tests/ui_sounds_test.gd").run())
		failures.append_array(load("res://tests/alley_screen_test.gd").run())
		failures.append_array(load("res://tests/house_celebration_test.gd").run())
		failures.append_array(load("res://tests/rival_lines_test.gd").run())
		failures.append_array(load("res://tests/run_awards_test.gd").run())
		failures.append_array(load("res://tests/glossary_test.gd").run())
		failures.append_array(load("res://tests/puzzles_test.gd").run()) # W20-20
		failures.append_array(load("res://tests/world_test.gd").run())
		failures.append_array(load("res://tests/run_code_test.gd").run()) # W20-17
		failures.append_array(load("res://tests/score_service_test.gd").run())
		for path in ["res://tests/rules_test.gd", "res://tests/simulation_test.gd", "res://tests/input_test.gd", "res://tests/held_ball_test.gd", "res://tests/card_view_test.gd", "res://tests/rules_text_test.gd", "res://tests/text_case_test.gd", "res://tests/lane_view_test.gd", "res://tests/scoring_test.gd", "res://tests/deck_test.gd", "res://tests/economy_test.gd", "res://tests/division_test.gd", "res://tests/save_test.gd", "res://tests/slice_test.gd", "res://tests/campaign_generator_test.gd", "res://tests/campaign_integration_test.gd", "res://tests/career_test.gd", "res://tests/clubhouse_test.gd", "res://tests/authored_test.gd", "res://tests/mechanics_c02_test.gd", "res://tests/mechanics_c03_test.gd", "res://tests/mechanics_c04_test.gd", "res://tests/league_spec_test.gd", "res://tests/mechanics_c05_test.gd", "res://tests/mechanics_c06_test.gd", "res://tests/mechanics_c07_test.gd", "res://tests/mechanics_c08_test.gd", "res://tests/mechanics_c09_test.gd", "res://tests/mechanics_c10_test.gd", "res://tests/mechanics_c11_test.gd", "res://tests/mechanics_c13_test.gd", "res://tests/mechanics_c14_test.gd", "res://tests/mechanics_c15_test.gd", "res://tests/mechanics_c16_test.gd", "res://tests/mechanics_c17_test.gd", "res://tests/mechanics_c18_test.gd", "res://tests/mechanics_c19_test.gd", "res://tests/mechanics_c20_test.gd", "res://tests/mechanics_c29_test.gd", "res://tests/mechanics_c30_test.gd", "res://tests/mechanics_c31_test.gd", "res://tests/mechanics_c32_test.gd", "res://tests/mechanics_c33_test.gd", "res://tests/mechanics_c34_test.gd", "res://tests/mechanics_c35_test.gd", "res://tests/mechanics_c36_test.gd", "res://tests/mechanics_c37_test.gd", "res://tests/mechanics_c38_test.gd", "res://tests/mechanics_c39_test.gd", "res://tests/mechanics_c40_test.gd", "res://tests/mechanics_c41_test.gd", "res://tests/mechanics_c42_test.gd", "res://tests/mechanics_c43_test.gd", "res://tests/mechanics_c44_test.gd", "res://tests/mechanics_c45_test.gd", "res://tests/mechanics_c46_test.gd", "res://tests/mechanics_c47_test.gd", "res://tests/mechanics_c48_test.gd", "res://tests/mechanics_c49_test.gd", "res://tests/mechanics_c50_test.gd", "res://tests/mechanics_c51_test.gd", "res://tests/mechanics_c52_test.gd", "res://tests/mechanics_c53_test.gd", "res://tests/mechanics_c54_test.gd", "res://tests/spectral_events_test.gd", "res://tests/foundry_events_test.gd", "res://tests/mechanics_c21_test.gd", "res://tests/mechanics_c22_test.gd", "res://tests/mechanics_c23_test.gd", "res://tests/mechanics_c24_test.gd", "res://tests/mechanics_c25_test.gd", "res://tests/mechanics_c26_test.gd", "res://tests/mechanics_c27_test.gd", "res://tests/mechanics_c28_test.gd", "res://tests/league_house_test.gd", "res://tests/league_neon_test.gd", "res://tests/league_salvage_test.gd", "res://tests/league_royal_test.gd", "res://tests/league_spectral_test.gd", "res://tests/league_foundry_test.gd", "res://tests/kit_carry_test.gd"]:
			var suite = load(path)
			if suite == null:
				failures.append("Missing tests: " + path)
			else:
				failures.append_array(suite.run())
		failures.append_array(load("res://tests/house_equipment_art_test.gd").run())
		failures.append_array(load("res://tests/house_keepsake_art_test.gd").run())
		failures.append_array(load("res://tests/ability_events_test.gd").run())
		failures.append_array(load("res://tests/glass_presentation_test.gd").run())
		failures.append_array(load("res://tests/ability_v08_test.gd").run())
		failures.append_array(load("res://tests/ability_c03_test.gd").run())
		failures.append_array(load("res://tests/modification_art_test.gd").run())
		failures.append_array(load("res://tests/roll_preview_test.gd").run())
		failures.append_array(load("res://tests/strategy_comparison_test.gd").run())
		failures.append_array(load("res://tests/run_highlights_test.gd").run())
		failures.append_array(load("res://tests/salvage_s2_events_test.gd").run())
	elif mode == "integration":
		var suite = load("res://tests/contract_rules_test.gd")
		failures = suite.run()
	else:
		failures.append("Unknown test mode")
	for failure in failures: printerr("FAIL: " + failure)
	if failures.is_empty(): print("ROGUEWOOD_" + mode.to_upper() + "_OK")
	quit(0 if failures.is_empty() else 1)

## Physics fixtures need live physics ticks; run with --fixed-fps for speed.
## What a fixture registry binds ahead of production: Nature's mastery goals and their
## gates (nature_c54, E18-C54), until W21-15 binds them for real.
func _with_ahead(live: Variant, fixture_name: String, key: String) -> Variant:
	if fixture_name != "nature_c54_unlocks.json" or key not in ["gates", "objectives"]:
		return live
	var goals: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/catalogue/batches/E17-D45.json")).mastery_goals
	if key == "gates":
		return live + goals.map(func(g): return {"id": g.gates[0], "kind": "mastery", "name": g.name})
	return live + goals.map(func(g): return g.merged({"league": "league.nature_c54"}))

func _physics(args: Array) -> void:
	var report := ""
	for arg in args:
		if arg.begins_with("--report="): report = arg.trim_prefix("--report=")
	var suite = load("res://tests/physics_test.gd").new()
	var failures: Array[String] = await suite.run(self, report)
	for failure in failures: printerr("FAIL: " + failure)
	if failures.is_empty(): print("ROGUEWOOD_PHYSICS_OK")
	quit(0 if failures.is_empty() else 1)
