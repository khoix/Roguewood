extends RefCounted
## The content an attempt is played with (E13, ADR 008): a catalogue, a League (one
## or more Divisions in the DivisionRun format) and its starting kits.
## - "house" (E22-L01): the production catalogue and the eight-Division House League
##   of content/leagues/house.json, with its rivals, boss lanes and two kits. The
##   game's default.
## - "neon" (E22-L02): the production catalogue and the eight-Division Neon League
##   of content/leagues/neon.json: Slick, Laser Lena and DJ Flicker, the Neon lanes
##   and the Neon Kit. Chosen on the League Board beside the House League.
## - "salvage" (E22-L03): the production catalogue and the eight-Division Salvage
##   League of content/leagues/salvage.json: Miser Moll, Grimewell and Scrapjack, Grit
##   and Warped Boards, and the Salvage Kit. Third on the League Board.
## - "royal" (E22-L04): the production catalogue and the eight-Division Royal League
##   of content/leagues/royal.json: Lord Tally, the Herald and the Duchess, Brass Inlay
##   and the Crowned Lane, the Royal and Court Kits. Opened by the House title; fourth
##   on the League Board.
## - "spectral" (E22-L05): the production catalogue and the eight-Division Spectral
##   League of content/leagues/spectral.json: the Hush, the Winter Widow and Wisp, the
##   Mirror and Ghost Lines, the Spectral and Séance Kits. Opened by any three of the
##   House, Neon, Salvage and Royal titles; fifth on the League Board.
## - "foundry" (E22-L06, W20-12): the production catalogue and the eight-Division
##   Foundry League of content/leagues/foundry.json: Gauge, Iron Mae, Glassjaw and
##   Foreman Kole, the Rolling Mill and the Slag Heap, the Foundry and Forge Kits.
##   Opened by any three of the House, Neon, Salvage, Royal and Spectral titles; sixth
##   on the League Board.
## - "slice": the production catalogue with E13's two-Division House League in
##   content/slice/league.json, the vertical slice its journeys play. It has its own
##   unlock registry (production's with the slice as the House League).
## - "lab": the E06–E10 fixture catalogue and single lab Division with the lab kit;
##   mechanism journeys and tests keep using it (`--content=lab`).
## Saves record their content set and only resume with the same one.
const Contracts = preload("res://src/contracts/contracts.gd")
const League = preload("res://src/rules/league_run.gd")
const RunInventory = preload("res://src/rules/run_inventory.gd")
const Generator = preload("res://src/procedural/campaign_generator.gd")
const UnlockGraph = preload("res://src/career/unlock_graph.gd")
const CAMPAIGN_PROFILE := "res://content/campaign/profile.json"
## Career unlock registries (E15, ADR 010): the production graph spans the slice and
## the campaign; the lab fixtures have their own.
const UNLOCKS := "res://content/career/unlocks.json"
const SLICE_UNLOCKS := "res://content/fixtures/slice_unlocks.json"
const LAB_UNLOCKS := "res://content/fixtures/lab_unlocks.json"
const DEFAULT := "house"
const SETS := {
	"house": {"catalogue": "res://content/catalogue.json", "league": "res://content/leagues/house.json", "unlocks": UNLOCKS},
	# E22-L02: the eight-Division Neon League of content/leagues/neon.json.
	"neon": {"catalogue": "res://content/catalogue.json", "league": "res://content/leagues/neon.json", "unlocks": UNLOCKS},
	# E22-L03: the eight-Division Salvage League of content/leagues/salvage.json.
	"salvage": {"catalogue": "res://content/catalogue.json", "league": "res://content/leagues/salvage.json", "unlocks": UNLOCKS},
	# E22-L04: the eight-Division Royal League of content/leagues/royal.json.
	"royal": {"catalogue": "res://content/catalogue.json", "league": "res://content/leagues/royal.json", "unlocks": UNLOCKS},
	# E22-L05: the eight-Division Spectral League of content/leagues/spectral.json.
	"spectral": {"catalogue": "res://content/catalogue.json", "league": "res://content/leagues/spectral.json", "unlocks": UNLOCKS},
	# E22-L06 (W20-12): the eight-Division Foundry League of content/leagues/foundry.json.
	"foundry": {"catalogue": "res://content/catalogue.json", "league": "res://content/leagues/foundry.json", "unlocks": UNLOCKS},
	"slice": {"catalogue": "res://content/catalogue.json", "league": "res://content/slice/league.json", "unlocks": SLICE_UNLOCKS},
	"lab": {"catalogue": "res://content/fixtures/lab_catalogue.json", "division": "res://content/fixtures/lab_division.json", "unlocks": LAB_UNLOCKS},
	# E18-C05 test fixture: the House champion and Old Lou on the production catalogue (J03C05 only).
	"house_c05": {"catalogue": "res://content/catalogue.json", "league": "res://content/fixtures/house_c05_league.json", "unlocks": "res://content/fixtures/house_c05_unlocks.json"},
	# J03C13 only (E18-C13): the Neon rules and lanes on three short Divisions.
	"neon_c13": {"catalogue": "res://content/catalogue.json", "league": "res://content/fixtures/neon_c13_league.json", "unlocks": "res://content/fixtures/neon_c13_unlocks.json"},
	# UI-13: the tutorial's fixed practice lane (one short House Division, fixed first shop).
	# It is in no unlock registry: the shell plays it on a throwaway Career, unsaved.
	"tutorial": {"catalogue": "res://content/catalogue.json", "league": "res://content/tutorial/league.json", "unlocks": LAB_UNLOCKS},
	# UI-39: How to Play's practice lane (House Ball only, endless ten-frame games). In no
	# unlock registry: the shell plays it on a throwaway Career, unsaved.
	"practice": {"catalogue": "res://content/catalogue.json", "league": "res://content/practice/league.json", "unlocks": LAB_UNLOCKS},
	# J03C20 only (E18-C20): the Salvage rules and lanes on three short Divisions.
	"salvage_c20": {"catalogue": "res://content/catalogue.json", "league": "res://content/fixtures/salvage_c20_league.json", "unlocks": "res://content/fixtures/salvage_c20_unlocks.json"},
	# J03C29 only (E18-C29): the Royal rules and lanes on three short Divisions.
	"royal_c29": {"catalogue": "res://content/catalogue.json", "league": "res://content/fixtures/royal_c29_league.json", "unlocks": "res://content/fixtures/royal_c29_unlocks.json"},
	# J03C34 only (E18-C34): the Spectral rules and lanes on three short Divisions.
	"spectral_c34": {"catalogue": "res://content/catalogue.json", "league": "res://content/fixtures/spectral_c34_league.json", "unlocks": "res://content/fixtures/spectral_c34_unlocks.json"},
	# J03C41 only (E18-C41): the Foundry rules and lanes on three short Divisions.
	"foundry_c41": {"catalogue": "res://content/catalogue.json", "league": "res://content/fixtures/foundry_c41_league.json", "unlocks": "res://content/fixtures/foundry_c41_unlocks.json"},
	# J03C44 only (E18-C44): Foundry's unlock spine, one rival's Division for each.
	"foundry_c44": {"catalogue": "res://content/catalogue.json", "league": "res://content/fixtures/foundry_c44_league.json", "unlocks": "res://content/fixtures/foundry_c44_unlocks.json"},
	# J03C45 only (E18-C45): Foundry's opening pool, on House Oil and Foundry's two lanes.
	"foundry_c45": {"catalogue": "res://content/catalogue.json", "league": "res://content/fixtures/foundry_c45_league.json", "unlocks": "res://content/fixtures/foundry_c45_unlocks.json"},
	# J03C46 only (E18-C46): Foundry's four tacticals and two shop upgrades, on House Oil.
	"foundry_c46": {"catalogue": "res://content/catalogue.json", "league": "res://content/fixtures/foundry_c46_league.json", "unlocks": "res://content/fixtures/foundry_c46_unlocks.json"},
	# J03C47 only (E18-C47): Foundry's nine mastery items, on House Oil.
	"foundry_c47": {"catalogue": "res://content/catalogue.json", "league": "res://content/fixtures/foundry_c47_league.json", "unlocks": "res://content/fixtures/foundry_c47_unlocks.json"},
	# J03C49 and J03C50 (E18-C49): the Nature rules and lanes on three short Divisions.
	"nature_c49": {"catalogue": "res://content/catalogue.json", "league": "res://content/fixtures/nature_c49_league.json", "unlocks": "res://content/fixtures/nature_c49_unlocks.json"},
	# J03C51 only (E18-C51): Nature's six earned items, in its kit and Charms.
	"nature_c51": {"catalogue": "res://content/catalogue.json", "league": "res://content/fixtures/nature_c51_league.json", "unlocks": "res://content/fixtures/nature_c51_unlocks.json"},
	# J03C52 only (E18-C52): Nature's opening pool, in its kit, Charms and modifications.
	"nature_c52": {"catalogue": "res://content/catalogue.json", "league": "res://content/fixtures/nature_c52_league.json", "unlocks": "res://content/fixtures/nature_c52_unlocks.json"},
	# J03C53 only (E18-C53): Nature's tactical cards and the Greenhouse.
	"nature_c53": {"catalogue": "res://content/catalogue.json", "league": "res://content/fixtures/nature_c53_league.json", "unlocks": "res://content/fixtures/nature_c53_unlocks.json"},
	# J03C54 only (E18-C54): Nature's mastery goals, bound, and their items.
	"nature_c54": {"catalogue": "res://content/catalogue.json", "league": "res://content/fixtures/nature_c54_league.json", "unlocks": "res://content/fixtures/nature_c54_unlocks.json"},
}
## KIT-1 (W18-7): the live Leagues whose kits can carry into one another, in board order.
const LEAGUES := ["house", "neon", "salvage", "royal", "spectral", "foundry"]

## A League's kits as its spec lists them (the first is its starter), without loading
## the whole set. [] for a set that is not a League.
static var _kits := {} # PERF-9: path -> {key, kits}

static func league_kits(set_id: String) -> Array:
	var path: String = SETS.get(set_id, {}).get("league", "")
	if path.is_empty(): return []
	var key := FileAccess.get_modified_time(path)
	if not _kits.has(path) or _kits[path].key != key:
		var spec: Variant = Contracts.read_json(path)
		_kits[path] = {"key": key, "kits": spec.get("kits", [spec.get("kit", {})]).filter(func(k): return k.has("pins")) if spec is Dictionary else []}
	return _kits[path].kits.duplicate(true)

## The kit with this id in `set_id`'s League or, failing that, any live League's.
static func find_kit(kit_id: String, set_id: String) -> Dictionary:
	for id in [set_id] + LEAGUES:
		for kit in league_kits(id):
			if String(kit.get("id", "")) == kit_id: return kit
	return {}

## E18-C23: items written for a League that is not live yet. Every other content set
## leaves them out (no shop offers them, the collection does not list them), so House
## and Neon stay as they are (owner, 2026-11-23); that League's own sets, and its test
## fixtures (League ids that begin with its id), keep them. E22-L03 removed Salvage's
## entry when it bound the League, E22-L04 Royal's (its 27 items, E18-C30 to E18-C33),
## E22-L05 Spectral's (its 30, E18-C36 to E18-C40) and E22-L06 Foundry's (its 36,
## E18-C44 to E18-C47); a later League lists its items here until it is live.
## Nature's (E18-C51 on) wait for W21-15.
const PENDING := {"league.nature": [
	"ball.hive", "ball.heartwood", "pin.goose", "pin.mushroom", "charm.winter_store", "charm.wildwood", # E18-C51
	"ball.acorn", "ball.homing", "pin.honeycomb", "pin.orchard", "pin.clover", "ball_mod.moss_wrap", "ball_mod.beeswax", "ball_mod.harvest_edge",
	"pin_mod.graft", "pin_mod.honey_jar", "pin_mod.ivy", "charm.almanac", "charm.busy_bees", "charm.food_chain", "charm.second_crop", "charm.late_bloomer", # E18-C52
	"consumable.smoker", "consumable.leap_year", "consumable.replant", "consumable.tanglevine", "shop_upgrade.greenhouse", # E18-C53
	"pin.cicada", "pin_mod.evergreen", "charm.queen_bee", "charm.compost"]} # E18-C54

## The catalogue without the items of Leagues not yet live, unless `league_id` is one.
static func without_pending(catalogue: Dictionary, league_id: String) -> Dictionary:
	var withheld: Array = []
	for pending in PENDING:
		if not league_id.begins_with(pending):
			withheld.append_array(PENDING[pending])
	if withheld.is_empty():
		return catalogue
	var out := catalogue.duplicate()
	out["items"] = catalogue.get("items", []).filter(func(i): return i.get("id", "") not in withheld)
	return out

static func without_pending_ids(catalogue: Dictionary, ids: Array) -> Dictionary:
	var out := catalogue.duplicate()
	out["items"] = catalogue.get("items", []).filter(func(i): return i.get("id", "") not in ids)
	return out

## Lab starting kit (fixture items, not the production kit): ten Wood pins and a deck
## of two copies of three lab ball types plus one tactical card.
const LAB_KIT := {"id": "kit.lab", "name": "Lab Kit", "pins": ["pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood"],
	"deck": ["ball.lab_value", "ball.lab_value", "ball.lab_mult", "ball.lab_mult", "ball.lab_coin", "ball.lab_coin", "consumable.lab_focus"], "money": 6}

## A boss with listed `lanes` (a League spec, E17-L01) plays one of them, chosen by
## Division number so a saved attempt always meets the same lane; openers and
## features keep the standard House pattern. Matches that name a lane keep it.
static func assign_lanes(divisions: Array) -> Array:
	var out: Array = divisions.duplicate(true)
	for d in out:
		for m in d.get("matches", []):
			var lanes: Array = m.get("lanes", [])
			if not m.has("lane_condition") and not lanes.is_empty():
				m["lane_condition"] = lanes[(int(d.get("division", 1)) - 1) % lanes.size()]
	return out

## The set named on the command line (--content=lab|slice), else the default.
static func requested() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--content="):
			return arg.trim_prefix("--content=")
	return DEFAULT

## {id, name, catalogue, divisions, kit, hashes, unlocks (registry path), errors};
## errors is [] when usable.
## PERF-9 (the owner's phone log, 2026-12-09: a 250-300 ms frame at each turn of the
## League carousel): a set is read and checked once per file version, then handed out
## as a deep copy (about 3 ms on desktop, against 40-55 ms to read the catalogue and
## validate it against its schema again).
static var _loaded := {} # set id -> {key, set}

static func load_set(set_id: String, seed_value: int = 1) -> Dictionary:
	if set_id == "campaign" or not SETS.has(set_id):
		return _read_set(set_id, seed_value)
	var paths: Dictionary = SETS[set_id]
	var key := "%d:%d" % [FileAccess.get_modified_time(paths.catalogue), FileAccess.get_modified_time(String(paths.get("league", paths.get("division", ""))))]
	if not _loaded.has(set_id) or _loaded[set_id].key != key:
		_loaded[set_id] = {"key": key, "set": _read_set(set_id, seed_value)}
	return _loaded[set_id].set.duplicate(true)

static var _catalogues := {} # path -> {key, catalogue, errors}

static func _catalogue(path: String) -> Dictionary:
	var key := FileAccess.get_modified_time(path)
	if not _catalogues.has(path) or _catalogues[path].key != key:
		var catalogue = Contracts.read_json(path)
		_catalogues[path] = {"key": key, "catalogue": catalogue, "errors": Contracts.validate("catalogue", catalogue) if catalogue is Dictionary else []}
	return _catalogues[path]

static func _read_set(set_id: String, seed_value: int = 1) -> Dictionary:
	if set_id == "campaign":
		var out := load_set("house")
		var profile: Dictionary = Contracts.read_json(CAMPAIGN_PROFILE)
		var schedule := Generator.generate(seed_value, profile, out.catalogue)
		out.errors.append_array(schedule.errors)
		out.id = "campaign"
		out.name = "House Campaign (provisional)"
		out["profile"] = profile
		out["campaign"] = schedule
		out.divisions = schedule.get("divisions", [])
		if schedule.errors.is_empty(): out.errors.append_array(League.validate({"schema_version": 1, "divisions": out.divisions, "championship_reuses_encountered_rule": profile.get("championship_reuses_encountered_rule", false)}, out.catalogue))
		out.hashes.division = FileAccess.get_file_as_string(CAMPAIGN_PROFILE).sha256_text()
		return out
	var out := {"id": set_id, "errors": [], "catalogue": {}, "divisions": [], "kit": {}, "name": "", "hashes": {}, "unlocks": ""}
	if not SETS.has(set_id):
		out.errors.append("unknown content set: " + set_id)
		return out
	var paths: Dictionary = SETS[set_id]
	out.unlocks = paths.unlocks
	# PERF-9: the Leagues share one catalogue; it is read and checked once per version.
	var read: Dictionary = _catalogue(paths.catalogue)
	out.catalogue = read.catalogue
	if not out.catalogue is Dictionary:
		out.errors.append("catalogue unreadable: " + paths.catalogue)
		return out
	out.errors.append_array(read.errors)
	var spec_path: String = paths.get("league", paths.get("division", ""))
	var spec: Variant = Contracts.read_json(spec_path)
	var league: Dictionary
	if paths.has("league"):
		league = spec if spec is Dictionary else {}
	else:
		league = {"schema_version": 1, "id": "league.lab", "name": "House League", "kit": LAB_KIT, "divisions": [spec]}
	out.catalogue = without_pending(out.catalogue, String(league.get("id", "")))
	out.errors.append_array(League.validate(league, out.catalogue))
	out.divisions = assign_lanes(league.get("divisions", []))
	# A League lists its kits (E22-L01) or names one; the first is the default.
	out["kits"] = league.get("kits", [league.get("kit", {})]).filter(func(k): return k.has("pins"))
	out.kit = out.kits[0] if not out.kits.is_empty() else {}
	out.name = league.get("name", "")
	out["league_id"] = league.get("id", "")
	out["opens"] = String(league.get("championship", {}).get("opens", "")) # the League its title opens (UI-44)
	out["specialists"] = league.get("specialists", {})
	# UI-13: a League can borrow another's look (the tutorial wears the House theme)
	# and fix its first shop's offers.
	out["theme"] = league.get("theme", out.league_id)
	if league.has("tutorial_offers"): out["tutorial_offers"] = league.tutorial_offers
	for kit in out.kits:
		out.errors.append_array(validate_kit(kit, out.catalogue))
	# Hashed for save warnings: a changed catalogue or League is reported on load.
	out.hashes = {"catalogue": FileAccess.get_file_as_string(paths.catalogue).sha256_text(),
		"division": FileAccess.get_file_as_string(spec_path).sha256_text()}
	return out

static func validate_kit(kit: Dictionary, catalogue: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	var items := {}
	for entry in catalogue.get("items", []):
		items[entry.id] = entry
	var pins: Array = kit.get("pins", [])
	if pins.size() != RunInventory.RACK_SIZE:
		errors.append("a kit racks exactly ten pins")
	for id in pins:
		if items.get(id, {}).get("category", "") != "pin":
			errors.append("kit pin is not a catalogue pin: " + str(id))
	var deck: Array = kit.get("deck", [])
	if deck.size() > RunInventory.DECK_CAP:
		errors.append("kit deck exceeds the deck cap")
	var copies := {}
	for id in deck:
		if items.get(id, {}).get("category", "") not in ["ball", "consumable"]:
			errors.append("kit card is not a ball or tactical card: " + str(id))
		copies[id] = int(copies.get(id, 0)) + 1
		if copies[id] > RunInventory.CARD_COPIES:
			errors.append("kit holds more than %d copies of %s" % [RunInventory.CARD_COPIES, id])
	if "ball.house" in deck:
		errors.append("the House ball stays outside the deck")
	if int(kit.get("money", -1)) < 0:
		errors.append("kit money must be set")
	return errors

## What a content set contributes to the unlock graph: the rivals that can appear
## (each may carry first-clear gates), each boss rule with the Division it first
## plays in, and the kit.
static func graph_source(content: Dictionary) -> Dictionary:
	var rivals: Array = []
	var bosses: Array = []
	if content.id == "campaign":
		# Any profile boss can be drawn for any Division, so each counts from Division 1.
		for boss in content.profile.get("bosses", []):
			rivals.append(boss)
			bosses.append({"rule": boss.rule, "division": 1})
	else:
		for spec in content.divisions:
			for rival in spec.get("rivals", []):
				rivals.append(rival)
				bosses.append({"rule": rival.rule, "division": int(spec.get("division", 1))})
	return {"rivals": rivals, "bosses": bosses, "kit": content.kit}

## The validated Career graph for a registry: every League it names is loaded through
## its content set. {errors, ...} as UnlockGraph.build, plus league_of_set. extra_items
## (E17's authored batches) builds the prospective graph; the shell never passes any.
static func career_graph(registry_path: String = UNLOCKS, extra_items: Array = []) -> Dictionary:
	var registry := UnlockGraph.read(registry_path)
	var sources := {}
	var catalogue := {}
	var catalogue_path := ""
	var league_ids: Array = []
	var errors: Array = []
	for league in registry.get("leagues", []):
		if not league is Dictionary or not league.get("content_set") is String:
			continue
		var content := load_set(league.content_set)
		if not content.errors.is_empty():
			errors.append("%s: content set %s invalid" % [league.get("id", "?"), league.content_set])
			continue
		var path: String = SETS.get(league.content_set, SETS[DEFAULT]).catalogue
		if not catalogue_path.is_empty() and path != catalogue_path:
			errors.append("%s: Leagues of one registry must share a catalogue" % league.get("id", "?"))
		catalogue_path = path
		league_ids.append(content.league_id)
		sources[league.get("id", "")] = graph_source(content)
	# E18-C23: one catalogue for the registry, keeping a pending League's items when one
	# of its Leagues is that League (or its fixture).
	if not catalogue_path.is_empty():
		catalogue = Contracts.read_json(catalogue_path)
		var keep: Array = PENDING.keys().filter(func(p): return league_ids.any(func(l): return String(l).begins_with(p)))
		for pending in PENDING:
			if pending not in keep:
				catalogue = without_pending_ids(catalogue, PENDING[pending])
	if registry.is_empty():
		errors.append("unlock registry unreadable: " + registry_path)
	if not extra_items.is_empty():
		catalogue = catalogue.duplicate(true)
		catalogue.items.append_array(extra_items)
	var graph := UnlockGraph.build(registry, catalogue, sources)
	graph.errors = errors + graph.errors
	graph["catalogue"] = catalogue
	return graph
