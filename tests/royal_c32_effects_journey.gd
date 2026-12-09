extends "res://tests/royal_c32_journey.gd"
## JAVR4C (W18-8, AV-R4): DC-R3's seven items' effects and sounds in the real game, on J03C32's
## run (--content=royal_c29). J03C32 turns Reduced Motion on, so the first matches'
## cues show still; the champion's are played with motion. Every cue comes from a
## scored event, checked by tests/royal_effects.gd against the resolver's count.
## Royal Decree and Second Audience also cue when played (tactical_art); the Royal
## Warrant cues for each first offer it drew, and the Treasury when it raised interest.
const Fx = preload("res://tests/royal_effects.gd")
const EXPECTED := ["charm.rear_guard", "charm.sentries", "charm.rank_and_file", "consumable.royal_decree", "shop_upgrade.royal_warrant", "shop_upgrade.treasury"]
var fx_seen := {}
var fx_ids := {}

func _scored() -> Dictionary:
	var director = lab.motion.abilities
	var start: int = director.history.size()
	for tick in ROLL_FRAMES * 4:
		# Dummy audio mixes on wall time even when simulation uses fixed fps.
		OS.delay_msec(16)
		if lab.state in ["scoring", "frame_done"]:
			var key: String = Fx.inspect(self, fx_seen)
			if not key.is_empty(): await _capture(key)
		if lab.state == "frame_done":
			for id in Fx.sounded(self, start): fx_ids[id] = true
			return lab.scored_frames[-1]
		await process_frame
	_check(false, "unskipped Royal cues finish")
	return lab.scored_frames[-1]

func _champion() -> void:
	await _motion_setting(false)
	await super._champion()
	print("JAVR4C cued: %s" % str(fx_ids.keys()))
	for id in EXPECTED: _check(fx_ids.has(id), "%s cued in the run" % id)
	# Royal Decree and Second Audience also cue when played: their glyph and sound.
	var tacticals = lab.motion.tacticals
	for id in ["consumable.royal_decree", "consumable.second_audience"]:
		var at: int = tacticals.played.find(id)
		_check(at >= 0 and tacticals.audio_events[at], "%s cued, with its sound, when played" % id)
	var rerolled: Array = lab.motion.abilities.royal_shop.history.filter(func(h): return h.id == "shop_upgrade.royal_warrant" and int(h.details.visit) == 3 and int(h.details.reroll) == 1)
	_check(rerolled.size() == 1, "the Warrant cued again after the reroll, once (%d)" % rerolled.size())
	_check(lab.motion.abilities.royal_shop.history.all(func(h): return h.id != "shop_upgrade.treasury" or int(h.details.amount) > 0), "the Treasury cues only when it raised the interest")

func _motion_setting(reduced: bool) -> void:
	if lab.settings.reduced_motion == reduced: return
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.close)
	await _focus_accept(scene.resume)
	_check(lab.settings.reduced_motion == reduced, "native Reduced Motion setting applies")

## Each shop: the Warrant's cue for the first offer it drew, and at the third visit the
## Treasury's for the interest its pins added (then J03C32 rerolls: checked at the end).
func _leave_shop() -> void:
	var shop = lab.motion.abilities.royal_shop
	var visit: int = lab.shop.visit
	if visit == 3:
		# The Treasury's cue comes first (the settlement), then the Warrant's.
		await _wait_for(func(): return shop.history.any(func(h): return h.id == "shop_upgrade.treasury"), "the Treasury cues", 240)
		var cue: Array = shop.history.filter(func(h): return h.id == "shop_upgrade.treasury")
		var s: Dictionary = lab.settlement
		if not cue.is_empty():
			await _capture("r4_shop_upgrade_treasury")
			var added: int = int(s.interest) - Economy.interest(int(s.balance_before))
			_check(int(cue[-1].details.count) == 2 and int(cue[-1].details.savings) == 6 and int(cue[-1].details.amount) == added and cue[-1].audio
				and cue[-1].text == "Treasury · 2 rack pins count as $6 held: interest +$%d" % added, "the Treasury's cue: two pins as $6, the interest it added, with its sound (%s)" % str(cue[-1]))
			fx_ids["shop_upgrade.treasury"] = true
	await _wait_for(func(): return shop.history.any(func(h): return h.id == "shop_upgrade.royal_warrant" and int(h.details.visit) == visit and int(h.details.reroll) == 0),
		"shop visit %d: the Royal Warrant cues" % visit, 240)
	var first: Array = lab.shop.offers.filter(func(o): return o.slot == 0)
	var warrant: Array = shop.history.filter(func(h): return h.id == "shop_upgrade.royal_warrant" and int(h.details.visit) == visit)
	if not warrant.is_empty():
		_check(not first.is_empty() and warrant[0].details.item == first[0].item_id and warrant[0].audio and warrant[0].text == "Royal Warrant · the first offer is positional: " + lab._names.get(first[0].item_id, first[0].item_id),
			"shop visit %d: the Warrant's cue names its offer and sounds (%s)" % [visit, str(warrant[0])])
		fx_ids["shop_upgrade.royal_warrant"] = true
		if visit == 1: await _capture("r4_shop_upgrade_royal_warrant")
	await super._leave_shop()
