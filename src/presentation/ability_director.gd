extends Node
## Read-only bridge from authoritative presentation steps to authored cues.
const Assets = preload("res://src/presentation/item_assets.gd")
var lab: Control
var marquee: TextureRect
var marquee_lit := false
var glyph: Control
var intro_glyph: Control
var history: Array = []
var _boss := ""
var _projected := {}
var _settlement := -1
var _counted_rack_active := false
var world_glyphs: Array[Control] = []
var _lane_id := 0
var _fallen := 0
var _hook := false
var _hammer := false
var _rubber := {}
var shop_glyph: Control
var growth_label: Label
var growth_row: HBoxContainer
var tactical_hand: TextureRect
var tactical_grey: ShaderMaterial
var neon: Node2D
var neon_n2: Node2D
var neon_n3: Node2D
var neon_n4: Node2D
var neon_n5: Node2D
var salvage_s1: Node2D
var salvage_s2: Node2D
var salvage_s4: Node2D
var salvage_grease: Node2D
var salvage_s3_shop: Node
var salvage_s4_shop: Node
var royal_shop: Node
var spectral_shop: Node
var foundry_shop: Node
var foundry_lane: Node2D
var nature_growth: Node
var nature_items: Node2D
var nature_shop: Node
func _ready() -> void:
	name = "AbilityDirector"
	marquee = TextureRect.new()
	marquee.texture = Assets.slot("charm.opening_act","icon")
	marquee.custom_minimum_size = Vector2(48,48)
	marquee.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	marquee.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	marquee.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	marquee.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lab.score_panel.header.get_parent().add_child(marquee)
	marquee.hide()
	glyph = preload("res://src/presentation/ability_glyph.gd").new()
	lab.score_panel.header.get_parent().add_child(glyph)
	intro_glyph = preload("res://src/presentation/ability_glyph.gd").new()
	intro_glyph.position = Vector2(8,4)
	intro_glyph.size = Vector2(64,64)
	lab.hud.intro_button.add_child(intro_glyph)
	growth_row = HBoxContainer.new()
	growth_row.name = "GrowthPresentation"
	growth_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lab.shop_panel._main.add_child(growth_row)
	lab.shop_panel._main.move_child(growth_row,2)
	shop_glyph = preload("res://src/presentation/ability_glyph.gd").new()
	growth_row.add_child(shop_glyph)
	growth_label = Label.new()
	growth_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	growth_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	growth_label.add_theme_font_size_override("font_size",20)
	growth_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	growth_row.add_child(growth_label)
	growth_row.hide()
	for i in 4:
		var marker: Control = preload("res://src/presentation/ability_glyph.gd").new()
		marker.size = Vector2(64,64)
		lab.motion.add_child(marker)
		world_glyphs.append(marker)
	lab.score_panel.step_revealed.connect(_step)
	lab.score_panel.rack_view.draw.connect(_draw_counted_rack)
	tactical_hand = TextureRect.new()
	tactical_hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tactical_hand.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tactical_hand.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tactical_hand.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tactical_hand.texture = Assets.slot("consumable.called_shot","icon")
	tactical_hand.size = Vector2(48,48)
	lab.score_panel.rack_view.add_child(tactical_hand)
	tactical_hand.hide()
	tactical_grey = ShaderMaterial.new()
	tactical_grey.shader = preload("res://assets/effects/house_tactical_miss.gdshader")
	neon = preload("res://src/presentation/neon_item_presentation.gd").new()
	neon.lab = lab
	neon.director = self
	lab.motion.add_child(neon)
	neon_n2 = preload("res://src/presentation/neon_n2_presentation.gd").new()
	neon_n2.lab = lab
	neon_n2.director = self
	lab.motion.add_child(neon_n2)
	neon_n3 = preload("res://src/presentation/neon_n3_presentation.gd").new()
	neon_n3.lab = lab
	neon_n3.director = self
	lab.motion.add_child(neon_n3)
	neon_n4 = preload("res://src/presentation/neon_n4_presentation.gd").new()
	neon_n4.lab = lab
	neon_n4.director = self
	lab.motion.add_child(neon_n4)
	neon_n5 = preload("res://src/presentation/neon_n5_presentation.gd").new()
	neon_n5.lab = lab
	neon_n5.director = self
	lab.motion.add_child(neon_n5)
	salvage_s1 = preload("res://src/presentation/salvage_s1_presentation.gd").new()
	salvage_s1.lab = lab
	lab.motion.add_child(salvage_s1)
	salvage_s2 = preload("res://src/presentation/salvage_s2_presentation.gd").new()
	salvage_s2.lab = lab
	lab.motion.add_child(salvage_s2)
	salvage_s4 = preload("res://src/presentation/salvage_s4_presentation.gd").new()
	salvage_s4.lab = lab
	lab.motion.add_child(salvage_s4)
	salvage_grease = preload("res://src/presentation/salvage_grease_presentation.gd").new()
	salvage_grease.lab = lab
	lab.motion.add_child(salvage_grease)
	salvage_s3_shop = preload("res://src/presentation/salvage_s3_shop.gd").new()
	salvage_s3_shop.lab = lab
	salvage_s3_shop.director = self
	lab.motion.add_child(salvage_s3_shop)
	salvage_s4_shop = preload("res://src/presentation/salvage_s4_shop.gd").new()
	salvage_s4_shop.lab = lab
	salvage_s4_shop.director = self
	lab.motion.add_child(salvage_s4_shop)
	royal_shop = preload("res://src/presentation/royal_shop.gd").new()
	royal_shop.lab = lab
	royal_shop.director = self
	lab.motion.add_child(royal_shop)
	spectral_shop = preload("res://src/presentation/spectral_shop.gd").new()
	spectral_shop.lab = lab
	spectral_shop.director = self
	lab.motion.add_child(spectral_shop)
	foundry_shop = preload("res://src/presentation/foundry_shop.gd").new()
	foundry_shop.lab = lab
	foundry_shop.director = self
	lab.motion.add_child(foundry_shop)
	foundry_lane = preload("res://src/presentation/foundry_lane.gd").new()
	foundry_lane.lab = lab
	foundry_lane.director = self
	lab.motion.add_child(foundry_lane)
	nature_items = preload("res://src/presentation/nature_items.gd").new()
	nature_items.lab = lab
	nature_items.director = self
	nature_items.growth = nature_growth
	lab.motion.add_child(nature_items)
	nature_shop = preload("res://src/presentation/nature_shop.gd").new()
	nature_shop.lab = lab
	nature_shop.director = self
	lab.motion.add_child(nature_shop)
func _process(_delta: float) -> void:
	if lab.run != null:
		marquee.visible = lab.run.charms.any(func(e): return e.item_id == "charm.opening_act")
		marquee_lit = int(lab.frame_context().get("match_frame",0)) == 1
		marquee.modulate = Color.WHITE if marquee_lit else Color(0.3,0.3,0.3,1)
		marquee.tooltip_text = "Opening Act · Frame 1 active" if marquee_lit else "Opening Act · Inactive after frame 1"
	_physical()
	glyph.enabled = lab.motion.sound.enabled
	var counted: bool = not counted_rack_positions().is_empty() or (glyph.style != null and glyph.style.item_id == "consumable.called_shot" and glyph.age < glyph.style.duration)
	if counted or _counted_rack_active: lab.score_panel.rack_view.queue_redraw()
	_counted_rack_active = counted
	tactical_hand.visible = glyph.enabled and glyph.style != null and glyph.style.item_id == "consumable.called_shot" and glyph.age < glyph.style.duration
	if tactical_hand.visible:
		tactical_hand.position = Vector2(lab.score_panel.rack_view.size.x*.5+25,lab.score_panel.rack_view.size.y-58)
		tactical_hand.material = null if glyph.details.get("lit",true) else tactical_grey
		tactical_hand.modulate = Color.WHITE if glyph.details.get("lit",true) else Color("889098")
	intro_glyph.enabled = lab.motion.sound.enabled
	shop_glyph.enabled = lab.motion.sound.enabled
	if lab.state == "shop" and int(lab.settlement.get("match",-1)) != _settlement:
		_settlement = int(lab.settlement.get("match",-1))
		growth_label.text = ""
		# Owner's play notes (2026-12-06): the growth is a brief toast over the shop,
		# with its activation glyph, not a line that stays.
		for growth in lab.settlement.get("grown",[]):
			if growth.item_id != "charm.patient_investor": continue
			cue(growth.item_id,"match_growth",false)
			var line := "Patient Investor · Growth +%d after match %d" % [int(growth.amount),_settlement]
			growth_label.text += line
			# The Charm's own icon beside the words, for as long as the toast shows (the
			# activation glyph finished early and left an empty square in the pill).
			var icon := TextureRect.new()
			icon.name = "ToastIcon"
			icon.texture = Assets.slot(growth.item_id,"icon")
			icon.custom_minimum_size = Vector2(36,36)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			lab.shop_panel.toast(line,false,icon if icon.texture != null else null)
		growth_row.visible = false
	if lab.division == null: return
	var rule: String = lab.division.rival_for(lab.division.current()).get("rule", "") if lab.division.is_boss() else ""
	if rule != _boss:
		_boss = rule
		if not rule.is_empty(): cue(rule,"encounter",false)
func cue(id: String, event: String, skipped: bool, details: Dictionary = {}) -> void:
	var recipe := Assets.slot(id,"activation")
	if recipe == null: return
	lab.score_panel.rack_view.queue_redraw()
	history.append({"id":id,"event":event,"skipped":skipped,"details":details.duplicate(true),"audio_played":false})
	if history.size() > 512: history.pop_front()
	if skipped: return
	glyph.show_cue(recipe,lab.settings.reduced_motion or lab.settings.reduced_flash,Assets.slot(id,"icon"),details)
	if event == "encounter": intro_glyph.show_cue(recipe,lab.settings.reduced_motion or lab.settings.reduced_flash,Assets.slot(id,"icon"))
	# An explained zero (Crown, an overheated Hot Iron) or a cost (Safety Valve's −1 Mult)
	# is legible, without a success sound.
	if details.get("zero",false) or details.get("lost",false): return
	# Distinct confirmed breaks are separate causes even at 4x score speed.
	# Keep the four-voice/priority limit, without debouncing adjacent rack slots.
	var audio_key := id + ":%d" % int(details.position) if details.has("position") else id
	var before: int = lab.motion.sound.played
	# KIT-2 (2026-12-08): a rack pin's scoring cue yields to the ball, consumable and charm the
	# player chose. With two Prism Pins in the Neon Kit, the rack alone filled the four voices
	# and Steady Hand's and Metronome's paid sounds were dropped.
	var priority: int = mini(recipe.priority, 2) if event == "fallen" and id.begins_with("pin.") else recipe.priority
	# Play notes (owner, 2026-12-09: the last tally items were silent): the tally's steps
	# come 0.3 s apart and their sounds last up to a second, so the four voices fill. Every
	# other scored step outranks a rack pin's, and the newest takes the oldest equal voice.
	if _tallying and not (event == "fallen" and id.begins_with("pin.")): priority = maxi(priority, 3)
	lab.motion.sound.cue(audio_key,Assets.slot(id,"sound"),priority)
	history[-1].audio_played = lab.motion.sound.played > before
var _tallying := false
func _step(step: Dictionary, index: int, skipped: bool) -> void:
	_tallying = true
	_tally_step(step, index, skipped)
	_tallying = false
func _tally_step(step: Dictionary, index: int, skipped: bool) -> void:
	if index == 0: _projected.clear()
	if step.phase == "rule" and int(step.get("pin",0)) == 0 and not _boss.is_empty(): cue(_boss,"bank_rule",skipped)
	if lab.scored_frames.is_empty(): return
	var scored: Dictionary = lab.scored_frames[-1]
	var broken := preload("res://src/presentation/glass_presentation.gd").broken_position(scored,lab.run.rack,step,index)
	if broken > 0:
		if String(step.get("lost","")) == "pin_mod.hairline_crack": # W20-16: its own draw, not a Glass Pin's break
			cue("pin_mod.hairline_crack","cracked",skipped,{"position":broken,"positions":[broken],"step":index,"phase":"cracked","caption":"CRACKED"})
			return
		cue("pin.glass","after_bank_break",skipped,{"position":broken,"step":index})
		return
	if not scored.has("frame"): return
	var row := preload("res://src/presentation/ability_score_rows.gd").at(scored,index)
	if row.get("zero","") == "pin.crown":
		cue("pin.crown","explained_zero",skipped,{"zero":true,"amount":0,"position":row.position,"last_fallen":int(scored.result.get("facts",{}).get("last_fallen",0))})
		return
	if index == 0:
		Assets._ensure()
		var pre_snapshot: Dictionary = lab.motion.modifications.snapshots.get(int(scored.get("frame_number",lab.frame_number)),{})
		var pre_owners: Dictionary = preload("res://src/presentation/modification_events.gd").owners(scored.frame,Assets._items,pre_snapshot)
		for missed in preload("res://src/presentation/house_tactical_events.gd").missed(scored.frame,pre_owners,scored.result):
			cue(missed.id,missed.phase,skipped,missed)
		for unpaid in preload("res://src/presentation/foundry_events.gd").unpaid(scored.frame,pre_owners):
			cue(unpaid.id,unpaid.phase,skipped,unpaid)
	if not row.has("event"): return
	var event: Dictionary = row.event
	var snapshot: Dictionary = lab.motion.modifications.snapshots.get(int(scored.get("frame_number",lab.frame_number)),{})
	Assets._ensure()
	var mod_events = preload("res://src/presentation/modification_events.gd")
	var owners: Dictionary = mod_events.owners(scored.frame,Assets._items,snapshot)
	var activations: Array = mod_events.combine(scored.frame,event,owners,scored.result.get("facts",{}))
	activations.append_array(preload("res://src/presentation/neon_n3_events.gd").project(event,owners))
	activations.append_array(preload("res://src/presentation/neon_n4_events.gd").project(event,owners))
	activations.append_array(preload("res://src/presentation/neon_n5_events.gd").project(event,owners))
	var salvage = preload("res://src/presentation/salvage_s1_events.gd")
	activations = activations.filter(func(a): return a.id not in salvage.IDS)
	activations.append_array(salvage.project(scored.frame,event,owners,scored.result))
	var opening = preload("res://src/presentation/salvage_s2_events.gd")
	activations = activations.filter(func(a): return a.id not in opening.IDS)
	activations.append_array(opening.project(scored.frame,event,opening.owners(scored.frame,Assets._items,snapshot),scored.result))
	var repair = preload("res://src/presentation/salvage_s4_events.gd")
	activations = activations.filter(func(a): return a.id not in repair.IDS)
	activations.append_array(repair.project(event,opening.owners(scored.frame,Assets._items,snapshot)))
	# W17-2: the mastery items own their events by effect index; a ball's generic cue
	# must not claim a Rebuild's Mult on its roll (echo retriggers keep their cause).
	var mastery = preload("res://src/presentation/salvage_s5_events.gd")
	var claimed: Array = mastery.project(scored.frame,event,opening.owners(scored.frame,Assets._items,snapshot))
	activations = activations.filter(func(a): return a.id not in mastery.IDS)
	if not claimed.is_empty():
		var host: String = preload("res://src/presentation/ability_events.gd").owner(scored.frame,event.get("source",""))
		activations = activations.filter(func(a): return a.id != host or a.get("phase","") == "retrigger")
	activations.append_array(claimed)
	# W18-8 (AV-R4): Royal's items, the same way: their events by effect index, the
	# decreed pin's doubled payment, and no generic cue for a modification or Charm.
	var royal = preload("res://src/presentation/royal_events.gd")
	var crowned: Array = royal.project(scored.frame,event,opening.owners(scored.frame,Assets._items,snapshot))
	activations = activations.filter(func(a): return a.id not in royal.IDS)
	if crowned.any(func(c): return c.id != "consumable.royal_decree"):
		var host: String = preload("res://src/presentation/ability_events.gd").owner(scored.frame,event.get("source",""))
		if host not in royal.IDS: activations = activations.filter(func(a): return a.id != host or a.get("phase","") == "retrigger")
	activations.append_array(crowned)
	# W19-10 (AV-SP3): Spectral's items, the same way: payments by effect index, and each
	# repeat cued by the item that caused it (cause, cause_effect).
	var spectral = preload("res://src/presentation/spectral_events.gd")
	var haunted: Array = spectral.project(scored.frame,event,opening.owners(scored.frame,Assets._items,snapshot))
	activations = activations.filter(func(a): return a.id not in spectral.IDS)
	activations.append_array(haunted)
	# W20-16 (AV-FO3): Foundry's items, the same way: payments and costs by effect index,
	# the Rivet's pull and the Safety Valve's floor. No generic cue for a modification.
	var foundry = preload("res://src/presentation/foundry_events.gd")
	var forged: Array = foundry.project(scored.frame,event,opening.owners(scored.frame,Assets._items,snapshot),snapshot.get("loadout",{}).get("pin_mod_links",{}))
	activations = activations.filter(func(a): return a.id not in foundry.IDS and a.id not in foundry.COSTS)
	activations.append_array(forged)
	# W21-18 (AV-NA3): Nature's items, the same way, with the honey a falling pin pays.
	var nature = preload("res://src/presentation/nature_events.gd")
	var grown: Array = nature.project(scored.frame,event,opening.owners(scored.frame,Assets._items,snapshot),scored.result.get("events",[]))
	activations = activations.filter(func(a): return a.id not in nature.IDS)
	activations.append_array(grown)
	# W17-3: under Frugal House the house keeps every item payout (the log strikes it);
	# a kept payout plays no coin and no sound, whichever item owns it (Tin, Gold, Charms).
	if event.get("op","") == "payout":
		var rules: Array = scored.frame.get("context",{}).get("rival_rules",[])
		if not preload("res://src/rules/rival_rules.gd").paid(rules,scored.result).result.get("future_effects",[]).has(event): activations.clear()
	for activation in activations:
		if _projected.has(activation.key): continue
		_projected[activation.key] = true
		cue(activation.id,activation.phase,skipped,activation)

func _physical() -> void:
	for marker in world_glyphs:
		marker.enabled = lab.motion.sound.enabled
		marker.visible = lab.state == "rolling" and not lab.settings_panel.visible
	if lab.lane == null: return
	if lab.lane.get_instance_id() != _lane_id:
		_lane_id = lab.lane.get_instance_id()
		_fallen = 0
		_hook = false
		_hammer = false
		_rubber.clear()
	for pin in lab.lane.pins.values():
		var identity=pin.get_node_or_null("CatalogueIdentity")
		if identity!=null and pin.get_meta("art_item_id","")=="pin.oak":
			identity.reduced=lab.settings.reduced_motion or lab.settings.reduced_flash
	if lab.state != "rolling": return
	_spectral_roll()
	var launch: Dictionary = lab.lane.launch
	var ball_id: String = launch.get("ball_id","")
	if ball_id == "ball.hook" and not _hook and preload("res://src/simulation/lane_spec.gd").is_curved(float(launch.get("spin",0))):
		_hook = true
		_world_cue(ball_id,"committed_curve",lab.screen_point(lab.lane.ball_position()))
	for position in lab.lane.pins:
		var pin: RigidBody3D = lab.lane.pins[position]
		if lab.run.rack[position].item_id == "pin.rubber" and not _rubber.has(position) and pin.linear_velocity.length() > 0.1:
			if pin.get_colliding_bodies().any(func(body): return body is RigidBody3D):
				_rubber[position] = true
				_world_cue("pin.rubber","physical_contact",lab.screen_point(pin.global_position))
	if lab.lane.tracker == null: return # until the launch's first physics tick
	var sequence: Array = lab.lane.tracker.sequence
	for i in range(_fallen,sequence.size()):
		var position: int = sequence[i]
		var id: String = lab.run.rack[position].item_id
		var point: Vector2 = lab.screen_point(lab.lane.pins[position].global_position)
		if ball_id == "ball.hammer" and not _hammer:
			_hammer = true
			_world_cue(ball_id,"physical_impact",point)
		if id in ["pin.wood","pin.ruby"]: _world_cue(id,"physical_knockdown",point)
	_fallen = sequence.size()
## W19-10 (AV-SP3): Spectral's cues while the ball rolls, each once a roll: the item
## that made the ball pass through a pin (the lane's own `phased`), Still Air where
## the Mirror Line would have turned the ball or the Ghost Line pulled it, and
## Apparition's float or the Ouija Ball's hook at the oil's end.
var _phase_roll := -1
var _still_roll := -1
var _spirit_roll := -1
func _spectral_roll() -> void:
	var lane = lab.lane
	var serial: int = lab.history.size() # this roll, until it is recorded
	var tactic: Array = lab.frame_tactics.get(lab.roll_index, [])
	if int(lane.phased) != 0 and _phase_roll != serial and lane.pins.has(int(lane.phased)):
		_phase_roll = serial
		var id := ""
		if "consumable.ghost_step" in tactic: id = "consumable.ghost_step"
		elif String(lab.frame_mods.get(lab.roll_index, "")) == "ball_mod.phase_coat": id = "ball_mod.phase_coat"
		elif String(lane.launch.get("ball_id", "")) == "ball.ghost": id = "ball.ghost"
		if not id.is_empty(): _world_cue(id, "phase", lab.screen_point(lane.pins[int(lane.phased)].global_position))
	if bool(lane.rules.get("oil_hold", false)) and _still_roll != serial and "consumable.still_air" in tactic:
		var spec = preload("res://src/simulation/lane_spec.gd")
		var at: float = {spec.MIRROR: spec.MIRROR_F, spec.GHOST_LINE: spec.GHOST_START_F}.get(lane.lane_condition, -1.0)
		if at > 0 and -lane.ball_position().z >= at:
			_still_roll = serial
			_world_cue("consumable.still_air", "held", lab.screen_point(lane.ball_position()))
	# Apparition's ball floats on past the oil's end, where a hook would have taken; the
	# Ouija Ball's hook takes there by itself.
	if not lab.spirit_roll.is_empty() and _spirit_roll != serial:
		if -lane.ball_position().z >= preload("res://src/simulation/lane_spec.gd").oil_end(lane.lane_condition):
			_spirit_roll = serial
			_world_cue("consumable.apparition" if lab.spirit_roll == "float" else "charm.ouija_ball", lab.spirit_roll, lab.screen_point(lane.ball_position()),
				{"caption": "FLOATS" if lab.spirit_roll == "float" else "HOOKS", "condition": lane.lane_condition, "roll": serial})
func _world_cue(id: String, event: String, point: Vector2, details: Dictionary = {}) -> void:
	var recipe := Assets.slot(id,"activation")
	if recipe == null: return
	cue(id,event,false,details)
	var selected: Control
	for marker in world_glyphs:
		if marker.style == null or marker.age > marker.style.duration:
			selected = marker
			break
	if selected == null:
		for marker in world_glyphs:
			if marker.style.priority < recipe.priority: selected = marker; break
	if selected == null: return
	selected.position = (point-Vector2(32,32)).clamp(Vector2.ZERO,lab.size-Vector2(64,64))
	selected.show_cue(recipe,lab.settings.reduced_motion or lab.settings.reduced_flash,Assets.slot(id,"icon"),details)

## Highlight actual counted slots without replacing the rack's roll colours,
## position labels or standing outlines. The resolver-owned count stays on the cue.
func counted_rack_positions() -> Array:
	if not glyph.enabled or glyph.style == null or glyph.style.item_id not in ["charm.front_line","charm.corner_pockets","charm.head_pin","charm.back_row","pin_mod.keystone","pin_mod.lantern","ball_mod.echo_charge","consumable.double_take","consumable.pin_count","charm.cleanup_crew"] + preload("res://src/presentation/salvage_s5_events.gd").COUNTED + preload("res://src/presentation/royal_events.gd").IDS + preload("res://src/presentation/spectral_events.gd").IDS + preload("res://src/presentation/foundry_events.gd").IDS + preload("res://src/presentation/nature_events.gd").IDS or glyph.age >= glyph.style.duration: return []
	return glyph.details.get("positions",[]).duplicate()
func _draw_counted_rack() -> void:
	var view: Control = lab.score_panel.rack_view
	var lane = preload("res://src/simulation/lane_spec.gd")
	var counted := counted_rack_positions()
	_draw_tactical_rack(view)
	_draw_salvage_links(view)
	var front: bool = glyph.style != null and glyph.style.item_id == "charm.front_line" and not counted.is_empty()
	for position in ([1,2,3] if front else counted):
		var at: Vector2 = lane.spot(position)
		var center := Vector2(view.size.x*0.5+at.x/lane.PIN_SPACING*44.0,view.size.y-44.0-(at.y-lane.HEAD_PIN_F)/lane.ROW_SPACING*36.0)
		if front:
			var flat: float = (1.0 if glyph.still else clampf(glyph.age/glyph.style.duration*3,0,1)) if position in counted else 0.0
			var shape := PackedVector2Array()
			for point in [Vector2(-19,-19),Vector2(19,-19),Vector2(19,9),Vector2(0,26),Vector2(-19,9),Vector2(-19,-19)]:
				shape.append(center+Vector2(point.x,point.y*(1-flat*0.8)+flat*22))
			view.draw_polyline(shape,Color("e8d69c"),2,true)
			continue
		if glyph.style.item_id == "charm.corner_pockets":
			view.draw_arc(center,25,0,TAU,24,Color("102f30"),8,true)
			view.draw_arc(center,27,0,TAU,24,Color("e8d69c"),2,true)
		view.draw_arc(center,21.0,0.0,TAU,24,Color("e8d69c"),2.0,true)
		view.draw_line(center+Vector2(-11,-24),center+Vector2(11,-24),Color("e8d69c"),3.0)

func _draw_tactical_rack(view:Control) -> void:
	if not glyph.enabled or glyph.style==null or glyph.age>=glyph.style.duration:return
	var id:String=glyph.style.item_id
	var lane=preload("res://src/simulation/lane_spec.gd")
	if id=="consumable.double_take":
		for position in glyph.details.get("positions",[]):
			var at:Vector2=lane.spot(position)
			var center:=Vector2(view.size.x*.5+at.x/lane.PIN_SPACING*44,view.size.y-44-(at.y-lane.HEAD_PIN_F)/lane.ROW_SPACING*36)
			for offset in [-5,5]:
				var outline:=PackedVector2Array()
				for point in [Vector2(-5,-19),Vector2(5,-19),Vector2(7,-12),Vector2(5,-6),Vector2(12,12),Vector2(10,20),Vector2(-10,20),Vector2(-12,12),Vector2(-5,-6),Vector2(-7,-12),Vector2(-5,-19)]:outline.append(center+point+Vector2(offset,0))
				view.draw_polyline(outline,Color("e8d69c"),2,true)
	if id=="consumable.called_shot":
		# The pocket lies between head pin and pin 3. This annotation has no hitbox.
		var pocket:=Vector2(view.size.x*.5+11,view.size.y-62)
		var color:=Color("e8d69c") if glyph.details.get("lit",true) else Color("667078")
		view.draw_line(pocket+Vector2(20,20),pocket,color,2,true)

func _draw_salvage_links(view: Control) -> void:
	if not glyph.enabled or glyph.style == null or glyph.style.item_id not in ["pin.chain","pin_mod.shared"] or glyph.age >= glyph.style.duration: return
	var lane = preload("res://src/simulation/lane_spec.gd")
	var origin: Vector2 = lane.spot(int(glyph.details.get("position", 0)))
	origin = Vector2(view.size.x*.5 + origin.x/lane.PIN_SPACING*44.0, view.size.y-44.0-(origin.y-lane.HEAD_PIN_F)/lane.ROW_SPACING*36.0)
	for position in glyph.details.get("positions", []):
		var at: Vector2 = lane.spot(position)
		at = Vector2(view.size.x*.5+at.x/lane.PIN_SPACING*44.0,view.size.y-44.0-(at.y-lane.HEAD_PIN_F)/lane.ROW_SPACING*36.0)
		view.draw_line(origin,at,Color("e8a35e"),2,true)
		for fraction in [.25,.5,.75]: view.draw_arc(origin.lerp(at,fraction),3,0,TAU,8,Color("ffe2ad"),1,true)
