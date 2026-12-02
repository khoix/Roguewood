extends RefCounted
const Project = preload("res://src/presentation/salvage_s2_events.gd")
const C24 = preload("res://tests/mechanics_c24_test.gd")
static func run() -> Array[String]:
	var failures: Array[String] = []
	var catalogue: Dictionary = preload("res://src/rules/content_set.gd").load_set("salvage_c20").catalogue
	var items := {}
	for item in catalogue.items: items[item.id] = item
	var loadout := C24._loadout({1:"pin.iron"},{5:"pin_mod.spread",10:"pin_mod.strongbox"},{5:9})
	for mode in ["strike","standing","frugal","rust"]:
		var rules: Array = ["boss_rule.frugal_house"] if mode == "frugal" else (["boss_rule.rust"] if mode == "rust" else [])
		var effective := preload("res://src/rules/rival_rules.gd").frame_loadout(rules,loadout,func(id): return items.get(id,{}))
		var fallen: Array = [] if mode == "standing" else C24.ALL
		var report := preload("res://tests/scoring_test.gd").report(1,fallen,fallen)
		for key in ["launch","roll_result","knockdown_log"]: report[key].ball_id = "ball.gold"
		var reports: Array = [report]
		if mode == "standing": reports.append(preload("res://tests/scoring_test.gd").report(2,[],[]))
		var built := preload("res://src/rules/frame_builder.gd").build(effective,catalogue,reports,{}, {"rival_rules":rules})
		if not built.ok: failures.append("S2 fixture invalid: " + mode); continue
		var result := preload("res://src/rules/frame_rules.gd").resolve(built.frame)
		var owners := Project.owners(built.frame,items,{"loadout":loadout,"pin_mods":loadout.pin_mods})
		var cues: Array = []
		for event in result.events: cues.append_array(Project.project(built.frame,event,owners,result))
		if mode == "strike":
			if not cues.any(func(c): return c.id == "ball.gold" and c.amount == 3 and c.count == 3): failures.append("Gold capped payment")
			if not cues.any(func(c): return c.id == "pin.iron" and c.first_hit and c.amount == 12): failures.append("Iron first hit")
			for pos in [5,9]:
				if not cues.any(func(c): return c.id == "pin_mod.spread" and c.position == pos): failures.append("Spread paid endpoint " + str(pos))
			if cues.any(func(c): return c.id == "pin_mod.strongbox"): failures.append("Strongbox cannot pay on strike")
		elif mode == "standing":
			if not cues.any(func(c): return c.id == "pin_mod.strongbox" and c.amount == 2 and c.position == 10): failures.append("Strongbox standing payment")
			if cues.any(func(c): return c.id == "ball.gold"): failures.append("Gold cannot pay for zero fallen")
		elif mode == "frugal" and cues.any(func(c): return c.id == "ball.gold"): failures.append("Frugal unpaid Gold")
		elif mode == "rust" and cues.any(func(c): return c.id in ["pin_mod.spread","pin_mod.strongbox"]): failures.append("Rust suppressed payment")
	for id in Project.ROLL_IDS:
		if not Project.launch_cue(id,{},{}).is_empty(): failures.append("No uncommitted launch cue")
		if not Project.launch_cue(id,{"launch_id":"test"},{}).is_empty(): failures.append("No suppressed roll cue")
		var applied := {"mass_scale":1.3} if id == "ball_mod.ballast" else {"drift_hold":true}
		if Project.launch_cue(id,{"launch_id":"test"},applied).get("id","") != id: failures.append("Applied roll cue " + id)
	return failures
