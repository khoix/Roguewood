extends "res://tests/scrapjack_art_journey.gd"
## Additional fixture; J21R10 keeps the original champion and all C20 checks.
func _scrapjack() -> void:
	tested_id = "rival.scrapjack"
	var salvage: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/leagues/salvage.json"))
	var rival: Dictionary = salvage.divisions[2].rivals[0].duplicate(true)
	_check(rival.id == tested_id and rival.rule == "boss_rule.rust", "authored regular Scrapjack identity")
	rival.first_clear.unlocks = []
	lab.division.spec.rivals = [rival]
	lab.division.spec.matches[2].rival = tested_id
	print("J21R10SJ fixture: regular authored Scrapjack in C20 final Division; target retained, Career reward suppressed; J21R10 keeps original champion")
	await _to_boss("Regular Scrapjack")
	lab.run.rack[1].mod = "pin_mod.brass_cap"
	var card: String = lab.run.cards.keys()[0]
	lab.run.cards[card].mod = "ball_mod.bumper_guard"
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "Scrapjack ready")
	_check(lab.division.rules() == ["boss_rule.rust"], "regular Scrapjack has Rust only")
	_check(lab.card_rules({"ball_id": "ball.house", "mod": "ball_mod.bumper_guard"}).is_empty(), "Rust suppresses Bumper Guard")
	_check(RivalRules.frame_loadout(lab.division.rules(), lab.run.loadout()).pin_mods.is_empty(), "Rust suppresses pin modifications")
	await _win("Regular Scrapjack")
	_check(lab.run.rack[1].mod == "pin_mod.brass_cap" and lab.run.cards[card].mod == "ball_mod.bumper_guard", "regular Scrapjack preserves owned modifications")
