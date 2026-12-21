extends SceneTree
## Matched-seed exploratory simulation using E24a's synthetic pinfall profiles.
## Fixed route policies separate payouts from player selection effects.
const Sim = preload("res://tools/slice_strategies.gd")
const Tour = preload("res://src/rules/endless_run.gd")
const Rival = preload("res://src/rules/rival_rules.gd")
var leagues := {}
var checks := {}

func _initialize() -> void:
	var count := maxi(1,int(OS.get_cmdline_user_args()[0]))
	for id in Sim.ContentSet.LEAGUES: leagues[id] = Sim.ContentSet.load_set(id)
	var gates: Array = Sim.ContentSet.career_graph().gates.keys()
	var rows := []
	for home in leagues.values():
		for kit in home.kits:
			for skill in Sim.PROFILES:
				Sim.profile = Sim.PROFILES[skill]
				for mode in ["safe","random","high","gauntlet"]:
					var legs := []
					for i in count:
						var last := attempt(kit,mode,hash("tour-%d"%i)%2000000000+1,gates)
						if last<1:
							quit(1)
							return
						legs.append(last)
					legs.sort()
					rows.append({"kit":kit.id,"skill":skill,"mode":mode,"legs":legs})
	print(JSON.stringify({"rows":rows,"checkpoints":checks}))
	print("ROGUEWOOD_ENDLESS_BALANCE_OK")
	quit()

func attempt(kit: Dictionary, mode: String, n: int, gates: Array) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([n,"pinfall"])
	var policy := RandomNumberGenerator.new()
	policy.seed = hash([n,"buyer"])
	var cat: Dictionary = leagues.house.catalogue
	var run = Sim.RunInventory.create(cat,kit.pins,kit.deck,kit.money)
	run.seed_effects(n)
	var shop = Sim.Shop.create(cat,hash([n,"shop"]))
	shop.open_leagues = leagues.keys()
	shop.tour = true
	shop.unlocked = gates
	var stats := Sim.new_stats(150)
	var card := Tour.start(n,kit.id,shop.open_leagues,gates)
	for leg in range(1,51):
		var routes := Tour.offers(card,Tour.power(run,cat))
		var earned: bool = card.get("route",0)==2
		card = routes[1 if mode=="high" else (2 if mode=="gauntlet" and leg>=9 else 0)]
		if leg>1:
			shop.specialists = leagues[card.league].specialists
			shop.open_visit(run,leg)
			if earned: shop.guarantee_rare(run)
			if mode=="random": Sim._shop("random_buyer",Sim.STRATEGIES.random_buyer,run,shop,policy,stats)
			else: Sim._smart_shop(run,shop,cat,stats)
		var deck = Sim.Deck.create_with(run.deck_cards(),n+leg-1)
		var d = Sim.League.create([Tour.spec(card)])
		for i in 3:
			if i>0:
				d.next_match()
				deck.sync(run.deck_cards())
				deck.start_match()
			var rules: Array = d.rules()
			var key := Tour.summary(card)
			if i==2: checks.get_or_add(key,[0,0])[0]+=1
			while not d.match_over():
				deck.start_frame()
				var rack: Array = Sim.ALL.duplicate()
				var reports := []
				for roll in [1,2]:
					var pick := Sim._pick_ball(Sim.SMART,deck,policy,rules,roll)
					if not pick.uid.is_empty(): deck.play(pick.uid,roll)
					var spin := -0.6 if "wrong_hand" in rules else 0.0
					var fallen := Sim._pinfall(rng,roll,rack,pick.item_id,spin,"leave_one" if "courtesy_pin" in rules else "strike",run,rules,d.current().lane_condition)
					reports.append(Sim._report(roll,fallen,rack,pick.item_id,spin,rng,rules))
					if "called_shot" in rules: card.get_or_add("calls",{})[str(roll)] = Tour._draw(rack,card,"called/%d/%d"%[d.frames_played+1,roll])
					rack = rack.filter(func(p): return p not in fallen)
					if rack.is_empty() or Rival.single_roll(rules): break
				var ctx := Rival.frame_context(rules,{"money":run.money,"match_target":d.target(),"match_frame":d.frames_played+1,"strike_streak":run.strike_streak,"match_score":d.match_score,"lane_condition":d.current().lane_condition,"rival_rules":rules.map(func(r): return r if r.begins_with("boss_rule.") else "boss_rule."+r)})
				if ctx.has("pin_value_scale"): ctx.pin_value_scale = Tour.grade(card,"dull_pins")
				if ctx.has("mult_cap"): ctx.mult_cap = int(Tour.grade(card,"mult_cap"))
				var loadout := Rival.frame_loadout(rules,run.loadout(),run.item)
				if "reverse_order" in rules:
					loadout.charms.reverse()
					loadout.charm_growth.reverse()
				var frame := Sim.Builder.build(loadout,cat,reports,{},ctx)
				if not frame.ok:
					push_error(str(frame.errors))
					return -1
				var result := Sim.Rules.resolve(frame.frame)
				if not result.ok: return -1
				var bank := Rival.bank(rules,result)
				Tour.judge(card,rules,reports,"right",bank,result)
				if "courtesy_pin" in rules and rack.size()!=1: bank.score = 0
				if "toll_lane" in rules: card.toll = int(card.get("toll",0))+reports.size()
				run.credit_frame(Rival.paid(rules,result).result,frame.frame)
				run.apply_frame(result,frame.frame)
				d.record_frame(bank.score)
			if d.outcome=="lost": return leg
			run.drop_consumed(deck.exhausted.duplicate())
			run.settle_match(d.frames_played+2-d.frames_per_match(),Rival.frozen(rules),3 if card.route==1 else 0)
			if i==2:
				checks[key][1]+=1
				run.credit(9 if card.route==2 else 3,"payout")
				if card.get("toll",0)>0:
					run.pay(mini(run.money,card.toll),"toll")
					card.toll = 0
	return 51
