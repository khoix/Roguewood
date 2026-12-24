extends RefCounted
const Tour = preload("res://src/rules/endless_run.gd")
const Inventory = preload("res://src/rules/run_inventory.gd")
const Shop = preload("res://src/rules/shop.gd")

static func run() -> Array[String]:
	var errors: Array[String] = []
	var opened := ["house","neon","salvage"]
	var setup := Tour.Sets.load_set("house")
	var kit: Dictionary = setup.kit
	var inv = Inventory.create(setup.catalogue,kit.pins,kit.deck,kit.money)
	var before: Dictionary = inv.to_dict()
	if Tour.power(inv,setup.catalogue)!=560 or before!=inv.to_dict(): errors.append("Reference strike changed the rack or score")
	_result(errors,kit,opened)
	var old := Tour.start(2,kit.id,opened,[])
	var choices := Tour.offers(old,0)
	if choices[0].targets!=[150,225,350] or choices[1].targets!=[188,282,438] or choices[0].league!=choices[1].league:
		errors.append("First leg and premium")
	if choices!=Tour.offers(old,0) or old.leg!=0: errors.append("Preview consumes a draw")
	for league in opened: # W20-13: a leg built on a League's Division 3 keeps the Tour's own routes
		var third: Dictionary = choices[0].merged({"leg":3,"league":league},true)
		if Tour.spec(third).matches.any(func(m): return m.has("high_stakes")): errors.append("%s's leg 3 carries the League's High Stakes"%league)
	if Tour.requirement(9,18000,40000).base!=30000: errors.append("Adaptive build pressure")
	if Tour.requirement(44,0,0).base<1400000000: errors.append("Floor past one billion")
	_scaling(errors,setup,kit,opened)
	var shot := {"launch":{"roll_index":1,"spin":-0.25,"power":0.75},"roll_result":{"fallen_positions":[3,6]}}
	var scored := {"pin_value":100,"mult":3}
	for rule in ["called_shot","wrong_hand","speed_limit"]:
		var bank := {"score":300,"notes":[]}
		var call := {"calls":{"1":3}}
		Tour.judge(call,[rule],[shot],"right",bank,scored)
		if bank.score!=300: errors.append("Rejected legal throw for "+rule)
		var bad: Dictionary = shot.duplicate(true)
		bad.launch.power = 0.76
		bad.launch.spin = 0.25
		bad.roll_result.fallen_positions = [6]
		Tour.judge(call,[rule],[bad],"right",bank,scored)
		if bank.score!=(150 if rule=="called_shot" else 0): errors.append("Penalty for "+rule)
	var seen := {}
	for id in Tour.Sets.LEAGUES:
		for item in Tour.Sets.load_set(id).catalogue.items:
			if item.id not in Shop.Homes.data.homes: errors.append("Missing home for "+item.id)
	for count in range(3,6):
		var pool := Tour.Sets.LEAGUES.slice(0,count)
		for seed_value in range(1,9):
			var state := Tour.start(seed_value,kit.id,pool,[])
			var lap := []
			var bags := {}
			for i in range(1,46):
				var strength := i*(2000 if i<25 else 1000000000) # past the floor once Short Match joins
				var ruled := floori(strength*(0.45 if i%3==0 else 1.0)) # a Checkpoint rule that cuts the build
				var cards := Tour.offers(state,strength,func(_rules,_card): return ruled)
				if cards.size()!=(2 if i<9 else 3): errors.append("Route unlock")
				for card in cards:
					if not Tour.legal(card.rules) or card.league not in pool or card.league in lap or card.league==state.get("league",""):
						errors.append("Rotation or compatibility at leg %d"%i)
					if card.base<=state.base or not (card.targets[0]<card.targets[1] and card.targets[1]<card.targets[2]):
						errors.append("Target order at leg %d"%i)
					if card.route==1 and i>1: # TOUR-SCALE: the Checkpoint's own worth and frames
						var short: bool = "short_match" in card.rules
						var plain: float = card.base*pow(0.84,card.rules.size()-1)*(0.6/0.84 if short else 1.0)
						if card.worth!=ruled or absf(card.targets[2]-maxf(1.1*plain,(1 if short else 2)*ruled*card.share/1000.0))>1.0: errors.append("High Stakes at leg %d: %s"%[i,str(card.targets)])
					for rule in card.rules:
						if rule in Tour.Config.data.extra: seen[rule] = true
						elif not pool.any(func(home): return card.lane in Tour._rules(home).get(rule,[])):
							errors.append("Unavailable rule or lane "+rule)
				state = cards[(seed_value+i)%cards.size()]
				if not Tour.valid_card(JSON.parse_string(JSON.stringify(state))): errors.append("Rejected leg %d's %s"%[i,Tour.Routes[state.route]])
				for f in 4: Tour.bowled(state,((seed_value*f+i)%3+2)*floori(strength/2.0),strength)
				lap.append(state.league)
				if lap.size()==pool.size(): lap.clear()
				var bag: Array = bags.get_or_add(state.league,[])
				if state.rules[0] in bag: errors.append("Repeated main rule")
				bag.append(state.rules[0])
				if bag.size()==Tour._rules(state.league).size(): bag.clear()
				if i==8:
					if not Tour.valid_card(state): errors.append("Rejected a valid offer")
					if not Tour.valid_card(JSON.parse_string(JSON.stringify(state))): errors.append("Save round-trip failed")
					var tampered: Dictionary = state.duplicate(true)
					tampered.targets[2] += 1
					if Tour.valid_card(tampered): errors.append("Accepted altered target")
					tampered.targets[2] = null
					if Tour.valid_card(tampered): errors.append("Accepted missing target")
					tampered = state.duplicate(true)
					tampered.previous.base = "unknown"
					if Tour.valid_card(tampered): errors.append("Accepted malformed prior base")
					var restored: Dictionary = JSON.parse_string(JSON.stringify(state))
					if JSON.parse_string(JSON.stringify(Tour.offers(restored,45000)))!=JSON.parse_string(JSON.stringify(Tour.offers(state,45000))): errors.append("Resume changed route cards")
	if seen.size()!=12: errors.append("Missing Endless-only variants "+str(seen.keys()))
	var shop = Shop.create(setup.catalogue,12)
	shop.open_leagues = opened
	shop.tour = true
	shop.open_visit(inv,9)
	if shop.offers.size()<7 or shop.reroll_cost(inv)!=1: errors.append("Tour shop size or price")
	for offer in shop.offers:
		if offer.item_id!="" and Shop.Homes.data.homes[offer.item_id] not in opened: errors.append("Locked item")
	return errors


## TOP10-TOUR: what a finished Tour posts: public facts only, whole numbers even after a
## save, and nothing for a Tour that never cleared a match.
static func _result(errors: Array[String], kit: Dictionary, opened: Array) -> void:
	var state := Tour.start(2,kit.id,opened,[])
	for i in 9: # Safe Lane to leg 8, then the Gauntlet, lost after one match
		var card: Dictionary = Tour.offers(state,560)[2 if i==8 else 0]
		if i==0 and not Tour.completed(card).is_empty(): errors.append("A Tour without a point can be posted")
		card.half_points += 3*2 if i<8 else 4
		state = card
	var want := {"seed":2,"kit":kit.id,"leg":9,"half_points":52,"routes":[8,0,1]}
	for card in [state,JSON.parse_string(JSON.stringify(state))]:
		var entry: Dictionary = Tour.completed(card)
		if entry!=want or JSON.stringify(entry)!=JSON.stringify(want): errors.append("A Tour posts %s"%JSON.stringify(entry))
	if int(state.half_points)!=52 or state.get("initials")!=null: errors.append("Posting changed the Tour")

## TOUR-SCALE: High Stakes follows the bowling and the build; Safe Lane never does.
static func _scaling(errors: Array[String], setup: Dictionary, kit: Dictionary, opened: Array) -> void:
	var expect := func(ok: bool, what: String) -> void:
		if not ok: errors.append("Scaling: "+what)
	var card := {}
	for score in [500,1000,0]: Tour.bowled(card,score,1000)
	expect.call(card.recent==[500,1000,0],"a frame is a share of a strike's worth")
	Tour.bowled(card,300,0)
	expect.call(card.recent.size()==3,"a build worth nothing measures nothing")
	for i in 12: Tour.bowled(card,800,2000)
	expect.call(card.recent.size()==12 and card.recent.all(func(x): return x==400),"the last twelve frames count, whatever the build")
	Tour.bowled(card,90000,1000)
	expect.call(card.recent[-1]==5000 and Tour.usual(card.recent,0)==400,"one huge frame does not move the usual one")
	expect.call(Tour.usual([],700)==0 and Tour.usual(card.recent,0)==400 and Tour.usual(card.recent,1000)==900,"no history, the middle, and at most a tenth lost a leg")
	expect.call(Tour.usual([0,0],0)>0 and Tour.usual([0,0],0)<Tour.usual([1000,1000],0),"an average bowler fills in until twelve frames")

	var safe := [1200.0,1650.0,2300.0]
	var ask := func(share: int, strength: int, worth: int, frames: int) -> Array: return Tour.stakes(safe,share,strength,worth,frames).map(func(x): return roundi(x))
	expect.call(ask.call(790,2000,2000,2)==[1896,2528,3160],"60, 80 and 100% of a usual match")
	expect.call(ask.call(790,4000,4000,2)==[3792,5056,6320],"twice the build, twice the targets")
	expect.call(ask.call(100,1000,1000,2)==[1320,1815,2530],"never under Safe Lane and a tenth")
	expect.call(ask.call(0,4000,4000,2)==[1500,2063,2875],"a quarter more before any frame")
	expect.call(ask.call(1000,4000,2000,2)==[2400,3200,4000],"a Checkpoint rule that cuts the build cuts the leg")
	expect.call(ask.call(1000,4000,4000,1)==[2400,3200,4000],"a one-frame Checkpoint asks for one")

	# Rules in the reference strike: Dull Pins at its grade, House Pins, and the plain one.
	var inv = Inventory.create(setup.catalogue,kit.pins,kit.deck,kit.money)
	var before: Dictionary = inv.to_dict()
	var graded := {"grade":1,"cap_scale":1.0}
	var plain: int = Tour.worth(inv,setup.catalogue,[],{})
	var dull: int = Tour.worth(inv,setup.catalogue,["boss_rule.dull_pins"],graded)
	var duller: int = Tour.worth(inv,setup.catalogue,["boss_rule.dull_pins"],graded.merged({"grade":3},true))
	var odd: int = Tour.worth(inv,setup.catalogue,["odd_pins_only"],graded)
	expect.call(plain==Tour.power(inv,setup.catalogue) and duller<dull and dull<plain and odd<plain,"the Checkpoint's rules in a strike's worth: %s"%str([plain,dull,duller,odd]))
	Tour.worth(inv,setup.catalogue,["reverse_order"],graded)
	expect.call(inv.to_dict()==before,"measuring changes nothing")

	# A Tour: the same leg for two bowlers and two builds. Only High Stakes differs.
	var legs := {}
	for share in [500,1000]:
		for strength in [4000,8000]:
			var state := Tour.start(2,kit.id,opened,[])
			state = Tour.offers(state,560)[0]
			for i in 12: Tour.bowled(state,share,1000)
			legs[[share,strength]] = Tour.offers(state,strength)
	var base: Array = legs[[500,4000]]
	expect.call(legs.values().all(func(cards): return cards[0].targets==base[0].targets and cards[0].base==base[0].base),"Safe Lane does not follow the player")
	var tops: Array = legs.values().map(func(cards): return cards[1].targets[2])
	expect.call(tops[0]<tops[1] and tops[0]<tops[2] and tops[1]<tops[3] and tops[2]<tops[3],"bowling and build each raise High Stakes: %s"%str(tops))
	expect.call(Tour.offers(base[1],4000)[0].targets==Tour.offers(base[0],4000)[0].targets,"High Stakes raises no later Safe Lane")
	expect.call(base[0].source in Tour.describe(base[0]) and not base[1].source in Tour.describe(base[1]),"High Stakes says how it is set: "+Tour.describe(base[1]))

	# Saves: altered readings are refused; a card from before the rule still loads.
	var saved: Dictionary = JSON.parse_string(JSON.stringify(base[1]))
	expect.call(Tour.valid_card(saved),"a High Stakes card loads")
	for change in [["share",900],["worth",-1],["recent",[-5]],["recent",range(13)]]:
		var bad: Dictionary = saved.duplicate(true)
		bad[change[0]] = change[1]
		expect.call(not Tour.valid_card(bad),"refuses "+str(change))
	var history: Dictionary = saved.duplicate(true)
	history.previous.recent = history.previous.recent.map(func(_x): return 100)
	expect.call(not Tour.valid_card(history),"refuses another history")
	var old: Dictionary = JSON.parse_string(JSON.stringify(Tour.offers(Tour.start(2,kit.id,opened,[]),560)[1]))
	for key in ["share","worth","recent"]: old.erase(key)
	for key in ["share","recent"]: old.previous.erase(key)
	expect.call(Tour.valid_card(old) and old.targets.map(func(x): return int(x))==[188,282,438],"a High Stakes leg saved before this loads as it was")
	Tour.bowled(old,560,560)
	expect.call(Tour.offers(old,560)[1].share>0,"and its next leg follows the player")
