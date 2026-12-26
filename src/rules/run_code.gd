extends RefCounted
## W20-17 (ported from Astra's branch): a run's start as a short text to share. It
## names everything a League run's cards and shops are drawn from: the League, the kit,
## the seed, the gates that had opened shop items and the Leagues that were open, and the
## build it was made on. Whoever enters it gets the same start on their own build.
##
##   RW2-FOUNDRY-FORGE-2147483646-4000000001-21-ABCDEF1
##   version, League, kit, seed, unlocked gates (hex), open Leagues (hex), build
##
## GATES and LEAGUES are bit positions: only ever add to their ends. A new version
## (RW3) is for a change that would read an old code as a different start. RW1 was the
## form on Astra's branch: five Leagues, one route choice, no open Leagues.
const Build = preload("res://src/platform/build_info.gd")
const VERSION := "RW2"
const MAX_SEED := 2147483646 # bootstrap.new_run_seed's own limit
const MAX_SCORE := 9007199254740991 # the largest whole number JSON keeps exactly
const MAX_MATCHES := 24
const LONGEST := 96
const LEAGUES := ["house", "neon", "salvage", "royal", "spectral", "foundry", "nature"]
const KITS := ["kit.house", "kit.tournament", "kit.neon", "kit.afterglow", "kit.salvage",
	"kit.scrapyard", "kit.royal", "kit.court", "kit.spectral", "kit.seance", "kit.foundry", "kit.forge", "kit.meadow", "kit.grove"]
## The gates that open shop items (UnlockGraph.items_by_gate). RW1's 39 first.
const GATES := [
	"gate.custodian_cleared", "gate.dj_flicker_cleared", "gate.duchess_cleared",
	"gate.grimewell_cleared", "gate.herald_cleared", "gate.house_champion",
	"gate.hush_cleared", "gate.laser_lena_cleared", "gate.lord_tally_cleared",
	"gate.mastery_both_halves", "gate.mastery_controlled_curve", "gate.mastery_crown_jewels",
	"gate.mastery_echo_chamber", "gate.mastery_full_kit", "gate.mastery_head_of_the_table",
	"gate.mastery_last_light", "gate.mastery_mixed_metal", "gate.mastery_mixed_rack",
	"gate.mastery_one_shot", "gate.mastery_rebound_rescue", "gate.mastery_rust_proof",
	"gate.mastery_true_curve", "gate.mastery_unbroken_silence", "gate.miser_moll_cleared",
	"gate.neon_champion", "gate.neon_champion_cleared", "gate.old_lou_cleared",
	"gate.proprietor_cleared", "gate.royal_champion", "gate.royal_champion_cleared",
	"gate.salvage_champion", "gate.salvage_champion_cleared", "gate.scrapjack_cleared",
	"gate.slick_cleared", "gate.spectral_champion", "gate.spectral_champion_cleared",
	"gate.surveyor_cleared", "gate.winter_widow_cleared", "gate.wisp_cleared",
	# Foundry's (Wave 20)
	"gate.gauge_cleared", "gate.iron_mae_cleared", "gate.glassjaw_cleared", "gate.foreman_kole_cleared",
	"gate.foundry_champion", "gate.foundry_champion_cleared",
	"gate.mastery_heavy_hitter", "gate.mastery_demolition", "gate.mastery_under_pressure",
	# Nature's (Wave 21)
	"gate.wren_cleared", "gate.briar_cleared", "gate.queenie_cleared", "gate.burl_cleared",
	"gate.nature_champion", "gate.nature_champion_cleared",
	"gate.mastery_beekeeper", "gate.mastery_second_growth", "gate.mastery_four_seasons",
]
const HEX := "0123456789abcdef"
const LETTERS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ"

static func start(league: String, kit: String, run_seed: int, unlocked_gates: Array, open_leagues: Array) -> Dictionary:
	return {"version": VERSION, "league": league, "kit": kit, "seed": run_seed,
		"pool": _bits(GATES, unlocked_gates), "opens": _bits(LEAGUES, open_leagues), "build": here()}

## This build's mark in a code: its commit, or "native" where builds are not stamped.
static func here() -> String:
	var build := Build.short(Build.stamp())
	return "native" if build.is_empty() else build

## The gates open when the run began, and the Leagues whose items its shop could offer
## ([]: no filter, as Shop.open_leagues has it).
static func unlocked(context: Dictionary) -> Array:
	return _listed(GATES, context.pool)

static func opened(context: Dictionary) -> Array:
	return _listed(LEAGUES, context.opens)

static func _bits(places: Array, held: Array) -> String:
	var bits := 0
	for i in places.size():
		if places[i] in held: bits |= 1 << i
	return "%x" % bits

static func _listed(places: Array, hex: String) -> Array:
	var bits := hex.hex_to_int()
	return range(places.size()).filter(func(i): return bits & (1 << i)).map(func(i): return places[i])

static func chars(text: String, alphabet: String) -> bool:
	return Array(text.split("")).all(func(c): return c in alphabet)

static func _number(value: Variant, limit: int) -> bool:
	return typeof(value) in [TYPE_INT, TYPE_FLOAT] and value >= 1 and value <= limit and int(value) == value

## A hex number in its one shortest form, within `places` bits.
static func _hex(value: Variant, places: Array) -> bool:
	return value is String and value.length() in range(1, 16) and chars(value, HEX) and (value == "0" or value[0] != "0") \
		and value.hex_to_int() < (1 << places.size())

static func valid(context: Dictionary) -> bool:
	for key in ["version", "league", "kit", "build"]:
		if not context.get(key) is String: return false
	var build: String = context.build
	return context.version == VERSION and context.league in LEAGUES and context.kit in KITS and _number(context.get("seed"), MAX_SEED) \
		and _hex(context.get("pool"), GATES) and _hex(context.get("opens"), LEAGUES) \
		and (build in ["native", "local"] or (build.length() in range(7, 13) and chars(build, HEX)))

## A row of the shared board: a start, and who scored what with it.
static func valid_row(row: Variant) -> bool:
	return row is Dictionary and valid(row) and _number(row.get("score"), MAX_SCORE) and _number(row.get("matches"), MAX_MATCHES) \
		and row.get("initials") is String and row.initials.length() == 3 and chars(row.initials, LETTERS)

static func format_code(context: Dictionary) -> String:
	return ("%s-%s-%s-%d-%s-%s-%s" % [VERSION, context.league, String(context.kit).trim_prefix("kit."),
		int(context.seed), context.pool, context.opens, context.build]).to_upper()

## The start a code names, or {}.
static func parse(text: String) -> Dictionary:
	if text.length() > LONGEST: return {}
	var parts := text.strip_edges().to_lower().split("-")
	if parts.size() != 7 or parts[3].length() > 10 or not chars(parts[3], "0123456789") or parts[3].begins_with("0"): return {}
	var context := {"version": parts[0].to_upper(), "league": parts[1], "kit": "kit." + parts[2],
		"seed": int(parts[3]), "pool": parts[4], "opens": parts[5], "build": parts[6]}
	return context if valid(context) else {}

## Why a text is not a code this build can start, or "".
static func problem(text: String) -> String:
	if not parse(text).is_empty(): return ""
	var version := text.strip_edges().to_upper().get_slice("-", 0)
	if text.length() <= LONGEST and version.length() == 3 and version.begins_with("RW") and version[2] in "13456789":
		return "That code is from %s version of the game." % ("an older" if version < VERSION else "a newer")
	return "That is not a run code."

## Whether the code was made on this build: items change between builds, and with them
## what the same seed draws.
static func same_build(context: Dictionary, build: String = here()) -> bool:
	return context.build == build

## The code of a finished League run with its score, as the server wants it: only public
## facts of the run. The server adds the matches up itself. {} when it cannot be shared.
static func completed(lab) -> Dictionary:
	if lab.content.id not in LEAGUES or lab.division.practice or not lab.division.is_finished(): return {}
	var entry := of(lab)
	if not valid(entry): return {}
	entry.score = lab.total_score
	entry.matches = matches(lab)
	return entry

## The start of the run on the lane.
static func of(lab) -> Dictionary:
	return start(lab.content.id, lab.content.kit.id, lab.equipment_seed, lab.shop.unlocked, lab.shop.open_leagues)

## Its matches so far, each [score, target, frames].
static func matches(lab) -> Array:
	return lab.division.results.map(func(m): return [int(m.score), int(m.target), int(m.frames)])
