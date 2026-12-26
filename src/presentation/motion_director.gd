extends Control
## Observes the real lab; never writes physics, equipment, frame reports or scores.
const ItemAssets = preload("res://src/presentation/item_assets.gd")
var lab: Control
var equipment_art: FlowContainer
var sound: Node
var abilities: Node
var house_counts: Node
var spare_jar: Node
var modifications: Node
var tacticals: Control
var upgrades: Node
var rival: TextureRect
var reaction: Label
var reaction_state := 0
var reaction_count := 0
var impact_count := 0
var score_highlights := 0
var _state := ""
var _seen_fallen := 0
var _seen_step := 0
var _trail: Array[Vector2] = []
var _impact := Vector2.ZERO
var _impact_age := 1.0
var _samples: Array[float] = []
var _physics_samples: Array[float] = []
var _draw_samples: Array[float] = []
var _reaction_time := 0.0

func _ready() -> void:
	name = "MotionDirector"
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_IGNORE
	sound = preload("res://src/presentation/presentation_audio.gd").new()
	sound.lab = lab
	add_child(sound)
	equipment_art = preload("res://src/presentation/equipment_art_strip.gd").new()
	equipment_art.lab = lab
	add_child(equipment_art)
	rival=TextureRect.new()
	rival.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	rival.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rival.texture_filter=TEXTURE_FILTER_NEAREST
	rival.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(rival)
	reaction=Label.new()
	reaction.add_theme_font_size_override("font_size",17)
	reaction.add_theme_color_override("font_outline_color",Color.BLACK)
	reaction.add_theme_constant_override("outline_size",5)
	reaction.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(reaction)
	set_reaction(0,_line("entrance"))
	lab.frame_scored.connect(_scored)
	var glass := preload("res://src/presentation/glass_presentation.gd").new()
	glass.lab = lab
	add_child(glass)
	modifications = preload("res://src/presentation/modification_art.gd").new()
	modifications.lab = lab
	add_child(modifications)
	var growth := preload("res://src/presentation/nature_growth.gd").new() # E22-L07: honey, vines and new growth on the pins
	growth.lab = lab
	add_child(growth)
	abilities = preload("res://src/presentation/ability_director.gd").new()
	abilities.lab = lab
	abilities.nature_growth = growth
	add_child(abilities)
	tacticals = preload("res://src/presentation/tactical_art.gd").new()
	tacticals.lab = lab
	add_child(tacticals)
	upgrades = preload("res://src/presentation/upgrade_art.gd").new()
	upgrades.lab = lab
	add_child(upgrades)
	house_counts = preload("res://src/presentation/house_count_cards.gd").new()
	house_counts.lab = lab
	add_child(house_counts)
	spare_jar = preload("res://src/presentation/spare_jar_cards.gd").new()
	spare_jar.lab = lab
	add_child(spare_jar)

var _badge_key := "" # PERF-8: the rule the HUD's badge shows

## Legacy lab fixture only. Production rivals use the E21 manifest and HUD portraits.
const PORTRAITS := ["rival.lab_custodian"]

## The Division's rival (previewed before the boss match; practice shows the first
## Division's), or {}.
func _rival() -> Dictionary:
	if lab.division == null:
		return {}
	return lab.division.rival_for(lab.division.boss())

func _line(key: String) -> String:
	var r := _rival()
	var fallback := {"entrance": "Show me a clean rack.", "impressed": "Clean sweep. Well played.", "confident": "A clever line."}
	var said: String = preload("res://src/presentation/rival_lines.gd").line(r, key) if not r.is_empty() else ""
	return "%s\n%s" % [r.get("name", "The Custodian"), said if not said.is_empty() else fallback.get(key, "")]

## PERF-2: a reaction frame is made once and reused while it is shown (a weak
## reference, so the full-size sheet is freed while Low texture detail draws a copy).
var _reaction_frames: Array = [null, null, null]
func set_reaction(index: int, text: String) -> void:
	reaction_state=index
	var frame: AtlasTexture = _reaction_frames[index].get_ref() if _reaction_frames[index] != null else null
	# PERF-8: the portrait shows only for the lab's fixture rival; for the others its
	# sheet (6 MB) is not loaded at each frame's reaction.
	if frame == null and _rival().get("id", "") in PORTRAITS:
		var sheet: Texture2D = load("res://assets/motion/custodian.png")
		var width:=sheet.get_width()/3.0
		frame=AtlasTexture.new()
		frame.atlas=sheet
		frame.region=Rect2(index*width,0,width,sheet.get_height())
		_reaction_frames[index]=weakref(frame)
	rival.texture=frame
	reaction.text=text
	_reaction_time=2.0
	# UI-2: the line is spoken in the rival panel (MatchPanels).
	if lab.get("panels") != null: lab.panels.show_quote(text.get_slice("\n", 1) if text.contains("\n") else text)

func _scored(scored: Dictionary) -> void:
	reaction_count+=1
	set_reaction(2 if scored.result.category=="strike" else 1,_line("impressed") if scored.result.category=="strike" else _line("confident"))

func _process(delta: float) -> void:
	if not lab.lane: return
	# The HUD already previews the Division's boss. Resolve artwork from its stable
	# rule ID without parsing labels or changing any active rule/target.
	var boss := _rival()
	if lab.division.is_boss():
		preload("res://src/presentation/rival_lane_art.gd").dress(lab.lane, boss.get("id", ""))
	var extra_rules: Array = boss.get("extra_rules", [])
	lab.hud.show_extra_rule_badges([boss.get("rule", "")] + extra_rules if not extra_rules.is_empty() else [])
	# PERF-8 (the owner's phone log, 2026-12-06): the badge is set when its rule
	# changes, not whenever its icon differs. Low texture detail draws a small copy in
	# the icon's place; comparing against the full-size art put that art back the next
	# frame, and every few seconds loaded its sheet again from the pack.
	var badge_key := "" if not extra_rules.is_empty() else String(boss.get("rule", ""))
	if badge_key != _badge_key:
		_badge_key = badge_key
		lab.hud.badge.icon = null if badge_key.is_empty() else preload("res://src/presentation/rival_art.gd").rule_badge(badge_key)
		lab.hud.badge.expand_icon = true
		lab.hud.badge.add_theme_constant_override("icon_max_width", 32)
		lab.hud.badge.texture_filter = TEXTURE_FILTER_NEAREST
	var ball_id: String = lab.lane.launch.get("ball_id", "ball.house") if lab.state in ["rolling", "result", "scoring", "frame_done"] else lab.armed_ball_id()
	ItemAssets.dress_ball(lab.lane.ball, ball_id)
	if is_instance_valid(lab.lane.aim_ball): ItemAssets.dress_ball(lab.lane.aim_ball, ball_id)
	rival.position=Vector2(16,270 if size.y>size.x else 88)
	rival.size=Vector2(76,108 if size.y>size.x else 72)
	reaction.position=rival.position+(Vector2(0,112) if size.y>size.x else Vector2(84,8))
	reaction.size=Vector2(220,44)
	# UI-2: the rival panel shows the rival and this line, so the free-floating
	# portrait stays hidden while the match panels are up.
	rival.visible=lab.state in ["aim","holding","result","scoring","frame_done"] and not lab.settings_panel.visible and _rival().get("id","") in PORTRAITS and (lab.panels == null or not lab.panels.rival.visible)
	reaction.visible=rival.visible
	if _state!=lab.state:
		_state=lab.state
		if _state=="aim":
			_trail.clear()
			_seen_fallen=0
			_seen_step=0
			set_reaction(0,_line("entrance"))
		elif _state=="rolling":
			_samples.clear()
			_physics_samples.clear()
			_draw_samples.clear()
	if lab.state in ["rolling","result","scoring"]:
		_samples.append(Performance.get_monitor(Performance.TIME_PROCESS)*1000)
		_physics_samples.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000)
		_draw_samples.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		if _samples.size()>3600:
			_samples.pop_front()
			_physics_samples.pop_front()
			_draw_samples.pop_front()
	if lab.state=="rolling":
		var point: Vector2=lab.screen_point(lab.lane.ball_position())
		if not lab.settings.reduced_motion and not lab.settings.reduced_flash:
			_trail.append(point)
			if _trail.size()>10: _trail.pop_front()
		else: _trail.clear()
		# The tracker exists from the launch's first physics tick; the lab already reads
		# "rolling" for the frame before it.
		var fallen: int=lab.lane.tracker.sequence.size() if lab.lane.tracker!=null else 0
		if fallen>_seen_fallen:
			impact_count+=fallen-_seen_fallen
			_seen_fallen=fallen
			_impact=point
			_impact_age=0
			if reaction_state==0: set_reaction(1,"That got my attention.")
	else: _trail.clear()
	if lab.state=="scoring" and lab.score_panel.shown!=_seen_step:
		_seen_step=lab.score_panel.shown
		score_highlights+=1
	_impact_age+=delta
	_reaction_time=maxf(0,_reaction_time-delta)
	rival.modulate=Color.WHITE
	if not lab.settings.reduced_motion and _reaction_time>1.8:
		rival.modulate=Color(1,1,1,lerpf(0.5,1.0,(2.0-_reaction_time)/0.2))
	queue_redraw()

func _draw() -> void:
	if lab==null or lab.settings.reduced_motion or lab.settings.reduced_flash: return
	for i in range(1,_trail.size()):
		draw_line(_trail[i-1],_trail[i],Color(0.37,0.85,0.8,float(i)/_trail.size()*0.45),3,true)
		if i%2==0 and wax_trail_active():
			draw_line(_trail[i-1]+Vector2(5,0),_trail[i]+Vector2(5,0),Color(0.95,0.86,0.62,float(i)/_trail.size()*0.55),1,true)
	if _impact_age<0.22:
		var t:=_impact_age/0.22
		draw_arc(_impact,12+t*35,0,TAU,32,Color(0.95,0.78,0.45,(1-t)*0.65),3,true)

func wax_trail_active() -> bool:
	return lab.state=="rolling" and sound.enabled and lab.frame_mods.get(lab.roll_index,"")=="ball_mod.spin_wax" and preload("res://src/simulation/lane_spec.gd").is_curved(float(lab.lane.launch.get("spin",0))) and not lab.settings.reduced_motion and not lab.settings.reduced_flash

func metrics() -> Dictionary:
	return {"samples":_samples.size(),"process_ms":_summary(_samples),"physics_ms":_summary(_physics_samples),"draw_calls":_summary(_draw_samples),
		"scope":"Godot CPU monitors under this renderer; not GPU time or device certification", "renderer":RenderingServer.get_video_adapter_name(),
		"reduced_motion":lab.settings.reduced_motion,"impacts":impact_count,"score_highlights":score_highlights,"reactions":reaction_count}

func _summary(values: Array[float]) -> Dictionary:
	if values.is_empty(): return {}
	var ordered:=values.duplicate()
	ordered.sort()
	return {"p50":ordered[int((ordered.size()-1)*0.5)],"p95":ordered[int((ordered.size()-1)*0.95)],"max":ordered[-1]}
