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
				var cards := Tour.offers(state,i*2000)
				if cards.size()!=(2 if i<9 else 3): errors.append("Route unlock")
				for card in cards:
					if not Tour.legal(card.rules) or card.league not in pool or card.league in lap or card.league==state.get("league",""):
						errors.append("Rotation or compatibility at leg %d"%i)
					if card.base<=state.base or not (card.targets[0]<card.targets[1] and card.targets[1]<card.targets[2]):
						errors.append("Target order at leg %d"%i)
					for rule in card.rules:
						if rule in Tour.Config.data.extra: seen[rule] = true
						elif not pool.any(func(home): return card.lane in Tour._rules(home).get(rule,[])):
							errors.append("Unavailable rule or lane "+rule)
				state = cards[(seed_value+i)%cards.size()]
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
