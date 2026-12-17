extends RefCounted
## A portable start, independent of the player's save. RW1 freezes the bit
## positions of shop prerequisites. Bump the format if seed semantics change.
const Sets = preload("res://src/rules/content_set.gd")
const Build = preload("res://src/platform/build_info.gd")
const VERSION := "RW1"
const MAX_SEED := 2147483646
const MAX_SCORE := 9007199254740991
const KITS := ["kit.house", "kit.tournament", "kit.neon", "kit.afterglow", "kit.salvage",
	"kit.scrapyard", "kit.royal", "kit.court", "kit.spectral", "kit.seance"]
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
]

static func encode_pool(unlocked: Array) -> String:
	var bits := 0
	for i in GATES.size():
		if GATES[i] in unlocked: bits |= 1 << i
	return "%010x" % bits

static func decode_pool(pool: String) -> Array:
	var bits := pool.hex_to_int()
	var unlocked := []
	for i in GATES.size():
		if bits & (1 << i): unlocked.append(GATES[i])
	return unlocked

static func _chars(text: String, alphabet: String) -> bool:
	for ch in text:
		if not alphabet.contains(ch): return false
	return true

static func _number(v: Variant, limit: int) -> bool:
	return typeof(v) in [TYPE_INT, TYPE_FLOAT] and v >= 1 and v <= limit and int(v) == v

static func valid(context: Dictionary) -> bool:
	for key in ["version", "league", "kit", "pool", "build"]:
		if not context.get(key) is String: return false
	if context.version != VERSION or context.league not in Sets.LEAGUES or context.kit not in KITS:
		return false
	if not _number(context.get("seed"), MAX_SEED): return false
	var pool: String = context.pool
	var build: String = context.build
	if pool.length() != 10 or not _chars(pool, "0123456789abcdef") or pool.hex_to_int() >= (1 << GATES.size()):
		return false
	return build in ["native", "local"] or (build.length() >= 7 and build.length() <= 12 and _chars(build, "0123456789abcdef"))

static func valid_row(row: Variant) -> bool:
	return row is Dictionary and valid(row) and _number(row.get("score"), MAX_SCORE) and _number(row.get("matches"), 24) \
		and row.get("initials") is String and row.initials.length() == 3 and _chars(row.initials, "ABCDEFGHIJKLMNOPQRSTUVWXYZ")

static func start(league: String, kit: String, seed: int, unlocked: Array) -> Dictionary:
	var build := Build.short(Build.stamp())
	return {"version": VERSION, "league": league, "kit": kit, "seed": seed,
		"pool": encode_pool(unlocked), "build": "native" if build.is_empty() else build}

static func format_code(context: Dictionary) -> String:
	return "%s-%s-%s-%d-%s-%s" % [VERSION, String(context.league).to_upper(),
		String(context.kit).trim_prefix("kit.").to_upper(), int(context.seed), context.pool.to_upper(), String(context.build).to_upper()]

static func parse(text: String) -> Dictionary:
	var parts := text.strip_edges().to_lower().split("-")
	if parts.size() != 6 or parts[3].length() > 10 or not _chars(parts[3], "0123456789"): return {}
	var context := {"version": parts[0].to_upper(), "league": parts[1], "kit": "kit." + parts[2],
		"seed": int(parts[3]), "pool": parts[4], "build": parts[5]}
	return context if valid(context) else {}

## Only public game facts go to the board. No save payload, account ID or
## Career record is transmitted. Totals are independently summed by the server.
static func completed(lab) -> Dictionary:
	if lab.content.id not in Sets.LEAGUES or lab.division.practice or not lab.division.is_finished(): return {}
	var entry := start(lab.content.id, lab.content.kit.id, lab.equipment_seed, lab.shop.unlocked)
	if not valid(entry): return {}
	entry.score = lab.total_score
	entry.matches = lab.division.results.map(func(m): return [int(m.score), int(m.target), int(m.frames)])
	return entry
