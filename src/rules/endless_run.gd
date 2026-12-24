extends RefCounted
## A route offer is a value. Only the selected copy consumes a League or bag draw.
const Sets = preload("res://src/rules/content_set.gd")
const Builder = preload("res://src/rules/frame_builder.gd")
const Rules = preload("res://src/rules/frame_rules.gd")
const Rival = preload("res://src/rules/rival_rules.gd")
const Config = preload("res://content/endless/endless.json")
const UNLOCK_DIVISION := 8
const Routes = ["Safe Lane", "High Stakes", "Gauntlet"]
const Cap = 9007199254740991

static func start(seed_value: int, kit: String, opened: Array, unlocked: Array) -> Dictionary:
	return {"version": 1, "seed": seed_value, "kit": kit, "opened": opened.duplicate(), "unlocked": unlocked.duplicate(),
		"leg": 0, "remaining": [], "bags": {}, "base": 0, "half_points": 0, "routes": [0,0,0],
		"best": 0, "highest": 0, "visited": [], "frames": 0, "totals": {}, "seen": [], "recent": [], "share": 0}

static func power(run, catalogue: Dictionary) -> int:
	return worth(run, catalogue, [], {})

## What one reference strike banks with this build: under a Checkpoint's scoring rules when
## `rules` names them (`card` gives their grades). Rules of the roll itself don't change it.
static func worth(run, catalogue: Dictionary, rules: Array, card: Dictionary) -> int:
	var strike := {"roll_index": 1, "ball_id": "ball.house", "fallen_positions": range(1,11), "accuracy": "miss",
		"first_direct": 1, "first_fallen": 1, "last_fallen": 10, "order": range(1,11), "direct": [1], "curved": false,
		"effects": Builder.item(catalogue, "ball.house").effects}
	var loadout: Dictionary = Rival.frame_loadout(rules, run.loadout(), run.item)
	if "reverse_order" in rules:
		loadout.charms.reverse()
		if loadout.has("charm_growth"): loadout.charm_growth.reverse()
	var context: Dictionary = Rival.frame_context(rules, {"money": run.money, "rival_rules": rules.map(rule_id)})
	regrade(context, card)
	var built := Builder.build(loadout, catalogue, [], {}, context, strike)
	if not built.ok:
		push_error(str(built.errors))
		return 0
	return int(Rules.resolve(built.frame).get("score", 0))

static func rule_id(rule: String) -> String:
	return rule if rule.begins_with("boss_rule.") else "boss_rule."+rule

## A frame context's rule strengths at the card's grade.
static func regrade(context: Dictionary, card: Dictionary) -> void:
	if context.has("pin_value_scale"): context.pin_value_scale = grade(card,"dull_pins")
	if context.has("mult_cap"): context.mult_cap = int(grade(card,"mult_cap"))

## TOUR-SCALE: High Stakes follows the player. Each banked frame is kept as a share
## (per mille) of what a strike was worth when it was bowled, which leaves the bowling
## without the build. The last twelve frames count.
static func bowled(card: Dictionary, banked: int, strength: int) -> void:
	if strength <= 0: return # nothing to measure against
	var rule: Dictionary = Config.data.high_stakes
	var recent: Array = card.get("recent",[]).duplicate()
	recent.append(int(clampf(roundf(1000.0*banked/strength),0,rule.most)))
	card.recent = recent.slice(-int(rule.frames))

## The usual frame, per mille of a strike: the middle of every two-frame average, with an
## average bowler's frames until there are twelve. It falls at most a tenth a leg, so
## holding back does not buy easy targets. 0 without a frame bowled.
static func usual(recent: Array, previous: int) -> int:
	if recent.is_empty(): return 0
	var rule: Dictionary = Config.data.high_stakes
	var frames := recent.duplicate()
	if frames.size() < int(rule.frames): frames.append_array(rule.start)
	var pairs: Array[int] = []
	for i in frames.size():
		for j in range(i+1,frames.size()): pairs.append(int(frames[i])+int(frames[j]))
	pairs.sort()
	return maxi(floori(pairs[floori(pairs.size()/2.0)]/2.0), ceili(previous*float(rule.hold)))

## High Stakes' targets over `safe`, Safe Lane's for the same rules. The Opener and the
## Feature ask no more than their share of the Checkpoint, so targets always rise.
static func stakes(safe: Array, share: int, strength: int, checkpoint: int, frames: int) -> Array:
	var rule: Dictionary = Config.data.high_stakes
	if share <= 0: return safe.map(func(x): return x*float(rule.first)) # no frames to go by yet
	var least := safe.map(func(x): return x*float(rule.least))
	var top := maxf(least[2], float(rule.shares[2])*frames*checkpoint*share/1000.0)
	var out := [0.0,0.0,top]
	for i in 2:
		out[i] = maxf(least[i], float(rule.shares[i])*minf(2.0*strength*share/1000.0, top))
	return out

static func requirement(n: int, previous: int, strength: int) -> Dictionary:
	var curve: Array = Config.data.targets
	var minimum := float(curve[mini(n,8)-1][2])
	for i in 3:
		minimum *= pow(Config.data.growth[i], clampi(n-8*(i+1),0,8 if i < 2 else 100))
	var beta := 0.0 if n <= 4 else (0.5 if n <= 8 else (0.75 if n <= 16 else minf(2,1 + maxf(n-24,0)*0.05)))
	var terms := [minimum, beta*strength, previous*1.1]
	var largest: float = terms.max()
	return {"base": ceili(minf(largest, Cap)), "source": ["Floor","Build","Previous Leg"][terms.find(largest)], "minimum": minimum}

static func _draw(pool: Array, state: Dictionary, stream: String) -> Variant:
	return pool[hash("%s/%s/%s" % [int(state.seed), int(state.leg), stream]) % pool.size()]

static var _decks := {}
static var _specs := {}

static func _divisions(id: String) -> Array:
	if not _specs.has(id): _specs[id] = Sets.load_set(id).divisions
	return _specs[id]

static func _rules(id: String) -> Dictionary:
	if _decks.has(id): return _decks[id]
	var out := {}
	for d in _divisions(id):
		var m: Dictionary = d.matches[2]
		var r: Dictionary = d.rivals[0]
		for key in [r.rule] + r.get("extra_rules", []):
			var lanes: Array = out.get_or_add(key, [])
			for lane in m.lanes:
				if lane not in lanes: lanes.append(lane)
	_decks[id] = out
	return out

static func legal(a: Array) -> bool:
	for pair in Config.data.exclusions:
		if pair[0] in a and pair[1] in a: return false
	return true

## `rated` gives a strike's worth under a card's Checkpoint rules (rules, card) -> int; the
## plain strength stands in without it.
static func offers(old: Dictionary, strength: int, rated: Callable = Callable()) -> Array:
	var n := int(old.leg)+1
	var pool: Array = old.remaining.duplicate()
	if pool.is_empty(): pool = old.opened.duplicate()
	var candidates := pool.duplicate()
	if candidates.size()>1: candidates.erase(old.get("league",""))
	var next := old.duplicate(true)
	next.leg = n
	next.previous = {"remaining":old.remaining,"bags":old.bags,"base":old.base,"league":old.get("league",""),
		"recent":old.get("recent",[]).duplicate(),"share":int(old.get("share",0))}
	var req := requirement(n, old.base, strength)
	next.base = req.base
	next.source = req.source
	next.power = strength
	next.erase("worth") # the last leg's, when it was High Stakes
	next.recent = next.previous.recent.duplicate()
	next.share = usual(next.recent,next.previous.share)
	next.grade = mini(3,1+floori((n-1)/8.0))
	next.cap_scale = sqrt(maxf(1,req.minimum/18000.0))
	var decks := {}
	for id in old.opened: decks[id] = _rules(id)
	var cards := []
	for risk in (3 if n>=9 else 2):
		var card := next.duplicate(true)
		var id: String = _draw(candidates,card,"league")
		if n>1 and candidates.size()>1: candidates.erase(id)
		card.league = id
		card.remaining = pool.duplicate()
		card.remaining.erase(id)
		card.route = risk
		card.routes[risk] = int(card.routes[risk])+1
		if id not in card.visited: card.visited.append(id)
		var deck: Dictionary = decks[id]
		if card.bags.get(id,[]).is_empty(): card.bags[id] = deck.keys()
		var main: String = _draw(card.bags[id],card,"main/"+id)
		card.bags[id].erase(main)
		var rules := [main]
		var lanes: Array = deck[main].duplicate()
		var extras := (1 if n>=17 else 0)+(1 if risk==2 else 0)
		for j in extras:
			var possible := {}
			for home in decks.values():
				for rule in home:
					if rule in rules or not legal(rules+[rule]): continue
					var shared := lanes.filter(func(x): return x in home[rule])
					if not shared.is_empty(): possible[rule] = shared
			if possible.is_empty(): break
			var key: String = _draw(possible.keys(),card,"pair%d"%j)
			rules.append(key)
			lanes = possible[key]
		if n>=25 or (risk==2 and rules.size()<=extras):
			var eligible := Config.data.extra.keys().filter(func(x): return legal(rules+[x]))
			rules.append(_draw(eligible,card,"extra"))
		card.rules = rules
		card.lane = _draw(lanes,card,"lane")
		var factor := pow(Config.data.factor,rules.size()-1)
		if "short_match" in rules: factor *= 0.6/Config.data.factor
		var c := float(card.base)*factor
		var a: float = float(Config.data.targets[n-1][0]) if n<=8 else 0.6*card.base
		var b: float = float(Config.data.targets[n-1][1]) if n<=8 else 0.8*card.base
		if b>=c: b = c*0.8
		if a>=b: a = c*0.6
		var asked := [a,b,c]
		if risk==1:
			card.worth = int(rated.call(rules,card)) if rated.is_valid() else strength
			asked = stakes(asked,card.share,strength,card.worth,1 if "short_match" in rules else 2)
		card.targets = asked.map(func(x): return ceili(minf(x,Cap)))
		cards.append(card)
	return cards

static func spec(card: Dictionary) -> Dictionary:
	var ds: Array = _divisions(card.league)
	var d: Dictionary = ds[(int(card.leg)-1)%ds.size()].duplicate(true)
	d.rivals = []
	d.division = 1
	d.erase("championship")
	for i in 3:
		var m: Dictionary = d.matches[i]
		m.target = int(card.targets[i])
		m.erase("high_stakes") # W20-13: the Leagues' route; the Tour has its own
		if i==0: m.lane_condition = "lane_condition.house_oil"
		if i==1:
			var lanes: Array = []
			for list in _rules(card.league).values():
				for lane in list:
					if lane not in lanes and lane!="lane_condition.house_oil": lanes.append(lane)
			m.lane_condition = lanes[(int(card.leg)-1)%lanes.size()] if not lanes.is_empty() else "lane_condition.house_oil"
		m.name = ["Opener","Feature","Checkpoint"][i]
		if i==2:
			m.kind = "checkpoint"
			m.erase("rival")
			m.rules = card.rules
			m.lane_condition = card.lane
			m.frames = 1 if "short_match" in card.rules else 2
	return d

static func summary(card: Dictionary) -> String:
	var names := []
	for r in card.rules:
		var key := String(r).trim_prefix("boss_rule.")
		names.append(key.capitalize()+(" %d"%int(card.grade) if key in Config.data.grades and card.grade>1 else ""))
	return " + ".join(names)

static func describe(card: Dictionary) -> String:
	var source: String = "" if int(card.route)==1 else "  ·  "+card.source # High Stakes never says how it is set
	return "Leg %d · %s · %s\n%d  →  %d  →  %d%s\n%s" % [card.leg,String(card.league).capitalize(),Routes[int(card.route)],card.targets[0],card.targets[1],card.targets[2],source,summary(card)]

static func points(card: Dictionary) -> String:
	return "%.1f" % (0.5*card.half_points)

## TOP10-TOUR: a finished Tour as the score server wants it: only public facts. The routes
## show how its points came about. {} when no match was cleared.
static func completed(card: Dictionary) -> Dictionary:
	if int(card.half_points)<1: return {}
	return {"seed": int(card.seed), "kit": card.kit, "leg": int(card.leg), "half_points": int(card.half_points),
		"routes": card.routes.map(func(n): return int(n))}

static func reward(card: Dictionary) -> String:
	return ["Standard pay · 1 Point per match", "Double base pay · 3 Points per match", "$9 bonus and Rare offer · 2 Points per match"][int(card.route)]

static func record(career: Dictionary, card: Dictionary) -> void:
	var all: Dictionary = career.get_or_add("endless",{})
	var kit: Dictionary = all.get_or_add("kits",{}).get_or_add(card.kit,{})
	for entry in [all,kit]:
		for key in ["leg","half_points","highest","best"]:
			entry[key] = maxi(entry.get(key,0),card[key])
		for id in card.visited:
			if id not in entry.get_or_add("visited",[]): entry.visited.append(id)
		for i in 4:
			if entry.leg>=Config.data.medals[i]: entry.medal = ["Bronze","Silver","Gold","Platinum"][i]

static func explanation(card: Dictionary) -> String:
	var lines := []
	for id in card.rules:
		var v := grade(card,id)
		if id=="boss_rule.mult_cap": lines.append("Mult Cap · Maximum %d"%v)
		elif id=="boss_rule.oil_slick": lines.append("Oil Slick · Hook at %d%%"%roundi(v*100))
		elif id=="boss_rule.narrow_lane": lines.append("Narrow Lane · Gutters %d boards in"%v)
		elif id=="boss_rule.strobe": lines.append("Strobe · Accuracy bands at %d%%"%roundi(v*100))
		elif id=="boss_rule.dull_pins": lines.append("Dull Pins · Pin Value at %d%%"%roundi(v*100))
		elif Config.data.extra.has(id):
			lines.append(String(id).capitalize()+" · "+Config.data.extra[id])
		else:
			lines.append(Rival.summary(id))
	return "\n".join(lines)

static func compact(number: int) -> String:
	if number>=1000000000: return "%.2fB"%(number/1e9)
	if number>=1000000: return "%.2fM"%(number/1e6)
	return str(number)

static func grade(card: Dictionary, id: String) -> float:
	var key := id.trim_prefix("boss_rule.")
	if not Config.data.grades.has(key): return 0.0
	var value: float = Config.data.grades[key][int(card.grade)-1]
	return roundf(value*card.cap_scale) if key=="mult_cap" else value

static func judge(card: Dictionary, rules: Array, reports: Array, hand: String, banked: Dictionary, result: Dictionary) -> void:
	var factor := 1.0
	for report in reports:
		var shot: Dictionary = report.launch
		if "called_shot" in rules:
			var called := int(card.calls[str(int(shot.roll_index))])
			if not report.roll_result.fallen_positions.any(func(p): return int(p)==called):
				factor *= 0.5
				banked.notes.append("Called Shot · Missed pin %d · Half Value"%called)
		if "wrong_hand" in rules and shot.spin*(1 if hand=="left" else -1)<0.25:
			factor = 0
			banked.notes.append("Wrong Hand · Hook against your hand")
		if "speed_limit" in rules and shot.power>0.75001:
			factor = 0
			banked.notes.append("Speed Limit · %.0f%% exceeds 75%%"%(shot.power*100))
	if factor<1.0:
		banked.score = mini(banked.score,floori(result.pin_value*factor*result.mult))

## Validate one generation step. The previous draw inputs are constant in size
## and preserve pre-purchase strength, including across a shop restart.
static func _count(value: Variant) -> bool:
	return typeof(value) in [TYPE_FLOAT,TYPE_INT] and value>=0 and value<=Cap and int(value)==value

static func _shares(value: Variant) -> bool:
	return value is Array and value.size()<=int(Config.data.high_stakes.frames) and value.all(func(x): return _count(x) and x<=Config.data.high_stakes.most)

static func valid_card(card: Dictionary) -> bool:
	if card.get("version")!=1 or card.get("league") not in Sets.LEAGUES: return false
	if not card.get("opened") is Array or card.league not in card.opened: return false
	if not card.opened.all(func(id): return id in Sets.LEAGUES): return false
	if not card.get("kit") is String or Sets.find_kit(card.kit,card.league).is_empty(): return false
	for field in ["seed","leg","route","power","half_points","highest","best","frames"]:
		if not _count(card.get(field)): return false
	for field in ["remaining","visited","seen","routes","unlocked","rules","targets"]:
		if not card.get(field) is Array: return false
	if not card.targets.all(_count) or not card.routes.all(_count): return false
	if typeof(card.get("cap_scale")) not in [TYPE_FLOAT,TYPE_INT]: return false
	if not card.get("totals") is Dictionary or card.routes.size()!=3: return false
	for field in ["share","worth"]: # absent before TOUR-SCALE
		if not _count(card.get(field,0)): return false
	if not _shares(card.get("recent",[])): return false
	var input = card.get("previous")
	if not input is Dictionary or not input.get("bags") is Dictionary or not input.get("remaining") is Array: return false
	if not input.remaining.all(func(id): return id in card.opened): return false
	for id in input.bags:
		if id not in card.opened or not input.bags[id] is Array: return false
		for rule in input.bags[id]:
			if rule not in _rules(id): return false
	if card.leg<1 or card.leg>1000000 or not _count(input.get("base")): return false
	if not _shares(input.get("recent",[])) or not _count(input.get("share",0)): return false
	var old := start(card.seed,card.kit,card.opened,card.unlocked)
	old.recent = input.get("recent",[])
	old.share = input.get("share",0)
	for key in ["remaining","bags","league","base"]: old[key] = input.get(key,"")
	old.leg = int(card.leg)-1
	var options := offers(old,card.power,func(_rules,_card): return int(card.get("worth",card.power)))
	if card.route>=options.size(): return false
	var expected: Dictionary = options[int(card.route)]
	if not is_equal_approx(card.cap_scale,expected.cap_scale): return false
	if card.has("share") and int(card.share)!=int(expected.share): return false
	for key in ["base","source","targets","rules","lane","league","remaining","bags","grade"]:
		if key=="targets":
			if card.targets.size()!=3 or card.targets.map(func(x): return int(x))!=expected.targets: return false
		elif card.get(key)!=expected[key]: return false
	return true

static func valid_save(data: Dictionary) -> bool:
	if not data.get("tour") is Dictionary or not valid_card(data.tour): return false
	if data.get("content_set")!=data.tour.league or data.get("kit_id")!=data.tour.kit: return false
	if data.get("seed")!=data.tour.seed or data.get("phase") not in ["pit","routes","plaque","shop","committed","roll_resolved","frame_done","aim"]: return false
	for key in ["division","run","equipment","shop","lab","content","destination"]:
		if not data.get(key) is Dictionary: return false
	var d: Dictionary = data.division
	if d.get("index")!=0 or d.get("done")!=[] or not d.get("current") is Dictionary: return false
	var index = d.current.get("match_index",-1)
	if not _count(index) or int(index) not in [0,1,2]: return false
	if data.phase=="pit" and index==2: return false
	if data.phase in ["routes","shop","plaque"] and index!=2: return false
	if data.phase!="shop": return data.destination.is_empty()
	var next: Dictionary = data.destination
	if not valid_card(next) or next.leg!=data.tour.leg+1: return false
	for key in ["seed","kit","opened","unlocked","half_points","highest","best","frames"]:
		if next[key]!=data.tour[key]: return false
	for key in ["remaining","bags","league","base"]:
		if next.previous.get(key)!=data.tour[key]: return false
	if next.previous.get("recent",[]).map(func(x): return int(x))!=data.tour.get("recent",[]).map(func(x): return int(x)): return false
	if int(next.previous.get("share",0))!=int(data.tour.get("share",0)): return false
	return true
