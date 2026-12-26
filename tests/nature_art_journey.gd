extends "res://tests/backdrop_journey.gd"
## J22L07ART (E22-L07, W21-15, shard: art): Nature's art in the real game, as J22L06ART
## shows Foundry's. With the Nature League's content (--content=nature):
## - every stage (Divisions 1-8 and the Championship): the painted room (Nano) on the
##   back wall, Nature's own sign, the oak-and-moss alley around the lane, the wood
##   beside it following the room; no collision in the dressing; portrait and landscape;
## - the lane finishes for House Oil, Thorns (its brambles), Wind and Moss;
## - the pins and balls in play: the Goose and Mushroom Pins racked on the lane (a close
##   capture), and the Hive, Heartwood, Acorn and Homing Balls armed from the hand (each
##   takes its own material; a close capture);
## - what Nature leaves on a pin (nature_growth.gd): honey, a regrown pin's moss and
##   leaves, and a vine between two tied pins, close and from the foul line;
## - pack 1's six items' icons and cards at game sizes (the shop's 64 px tile, the
##   inspector's 160 px card) in their frames;
## - the twenty celebrations (their final tableaux), the five rivals in six poses, the
##   plaques, the trophy and the three goal ribbons.
## Captures are for the owner and are never committed.
const LeagueTheme = preload("res://src/presentation/league_theme.gd")
const PinIdentity = preload("res://src/presentation/pin_identity.gd")
const Assets = preload("res://src/presentation/item_assets.gd")
const RivalArt = preload("res://src/presentation/rival_art.gd")
const Deck = preload("res://src/rules/card_deck.gd")
const Lane = preload("res://src/simulation/lane_spec.gd")
const NatureLane = preload("res://src/presentation/nature_lane.gd")
const Growth = preload("res://src/presentation/nature_growth.gd")
const ITEMS := ["pin.goose", "pin.mushroom", "ball.hive", "ball.heartwood", "charm.winter_store", "charm.wildwood"]
# W21-17 (AV-NA2): pack 2.
const ITEMS_2 := ["ball.acorn", "ball.homing", "pin.honeycomb", "pin.orchard", "pin.clover", "pin.cicada", "ball_mod.moss_wrap", "ball_mod.beeswax",
	"ball_mod.harvest_edge", "pin_mod.graft", "pin_mod.honey_jar", "pin_mod.ivy", "pin_mod.evergreen", "consumable.smoker", "consumable.leap_year",
	"consumable.replant", "consumable.tanglevine", "charm.almanac", "charm.busy_bees", "charm.food_chain", "charm.second_crop", "charm.late_bloomer",
	"charm.queen_bee", "charm.compost", "shop_upgrade.greenhouse"]
const KITS := ["kit.meadow", "kit.grove"]
const RIBBONS := ["beekeeper", "second_growth", "four_seasons"]
const RIVALS := ["rival.wren", "rival.briar", "rival.queenie", "rival.burl", "rival.briar_champion"]
const MOODS := ["entrance", "confident", "impressed", "threatened", "defeated", "victorious"]
var lab: Node

func _run() -> void:
	root.size = Vector2i(540, 960)
	var scene = load("res://src/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(scene)
	await _wait(func(): return scene.get("enter") != null and scene.enter.is_visible_in_tree())
	for i in 5: await process_frame
	_check(scene.content.id == "nature", "the Nature League's content (%s)" % scene.content.id)
	scene._begin_attempt(1)
	_check(await _wait(func(): return scene.lab != null and scene.lab.state == "aim"), "nature: the match reaches aim")
	lab = scene.lab
	_check(lab.league_theme != null and lab.league_theme.manifest.league_id == "league.nature", "nature: the Nature theme is on")
	for i in 45: await process_frame
	await _stages()
	await _lanes()
	await _in_play()
	await _close_camera()
	await _sheets()
	if failures.is_empty(): print("ROGUEWOOD_NATURE_ART_OK")
	quit(0 if failures.is_empty() else 1)

## W21-15: the camera that follows the ball down to the pins takes the horizon up the
## screen, over the match's bar. Every League's backdrop still paints there: a shape turned
## inside out draws nothing and writes an error each redraw (Nature's near trees did).
class Faults extends Logger:
	var said: Array = []
	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String, _editor: bool, _type: int, _traces: Array[ScriptBacktrace]) -> void:
		said.append(rationale if not rationale.is_empty() else code)

func _close_camera() -> void:
	if not _rendered(): return # the headless renderer draws no shapes
	for name in ["neon_city", "salvage_yard", "royal_palace", "spectral_manor", "foundry_works", "nature_wood"]:
		var faults := Faults.new()
		OS.add_logger(faults)
		var backdrop: Control = load("res://assets/ui/backdrops/%s.gd" % name).new()
		backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		root.add_child(backdrop)
		for stage in 9:
			backdrop.division = mini(stage + 1, 8)
			backdrop.championship = stage == 8
			for at in [0.08, 0.12, 0.2, 0.47]:
				for sky in [0.0, 0.14, 0.24]:
					backdrop.horizon = at
					backdrop.sky_top = sky
					backdrop._refresh()
					await process_frame
		OS.remove_logger(faults)
		backdrop.free()
		_check(faults.said.is_empty(), "%s paints with the camera down at the pins (%d errors: %s)" % [name, faults.said.size(), str(faults.said.slice(0, 1))])

func _capture(label: String) -> void:
	var image := await _shot()
	if artifact_dir.is_empty() or not _rendered(): return
	if image == null or image.is_empty() or image.save_png(artifact_dir.path_join(label + ".png")) != OK:
		_check(false, "cannot capture " + label)

func _stages() -> void:
	var pictures := {}
	for spec in [[1, false], [2, false], [3, false], [4, false], [5, false], [6, false], [7, false], [8, false], [8, true]]:
		lab.dress_stage(spec[0], spec[1])
		var key := "d%d%s" % [spec[0], "c" if spec[1] else ""]
		var expected := "environment.league.nature." + ("championship" if spec[1] else "division_%02d" % spec[0])
		var room: Node3D = lab.league_theme.environment
		_check(room != null and room.get_meta("environment_id", "") == expected and room.get_node_or_null("NatureBackdrop") != null, "nature %s: the painted room %s" % [key, expected])
		var sign: MeshInstance3D = room.get_node_or_null("DivisionSign") if room != null else null
		_check(sign != null and int((sign.material_override as ShaderMaterial).get_shader_parameter("style")) == 6, "nature %s: Nature's own sign" % key)
		_check(lab.alley != null and lab.alley.league == "nature" and lab.alley.get_child_count() > 0
			and lab.alley.find_children("*", "CollisionObject3D", true, false).is_empty(), "nature %s: the alley is Nature's, with no collision" % key)
		_check(lab.backdrop.get_meta("backdrop_id", "") == "backdrop.ui.nature.normal" and lab.backdrop.division == spec[0] and lab.backdrop.championship == spec[1],
			"nature %s: the wood beside the lane follows the room" % key)
		lab.backdrop.phase = 7.0
		for size in [Vector2i(540, 960), Vector2i(1280, 720)]:
			root.size = size
			for i in 6: await process_frame
			var image := await _shot()
			if size.x == 540: pictures[key] = image
			if _rendered() and not artifact_dir.is_empty(): image.save_png(artifact_dir.path_join("nature_%s_%s.png" % [key, "portrait" if size.x == 540 else "landscape"]))
	root.size = Vector2i(540, 960)
	if _rendered():
		_check(_changed_share(pictures.d1, pictures.d8c) > 0.02, "nature: Division 1 and the Championship look different")

func _lanes() -> void:
	for condition in ["lane_condition.house_oil", "lane_condition.thorns", "lane_condition.wind", "lane_condition.moss"]:
		var visual: String = lab.league_theme.dress_lane(lab.lane, condition)
		_check(visual == "lane_visual." + condition, "nature: %s wears its finish (%s)" % [condition, visual])
		if condition == Lane.THORNS: # this match's brambles, as a Thorns match lays them
			_check(NatureLane.show_thorns(lab.lane, Lane.thorn_clumps(hash([lab.equipment_seed, "match.nature_d3_feature"]))), "nature: the brambles stand on the lane")
		for i in 4: await process_frame
		await _capture("nature_lane_" + condition.trim_prefix("lane_condition."))

func _in_play() -> void:
	lab.dress_stage(3, false)
	for i in 6: await process_frame
	var racked := {1: "pin.goose", 2: "pin.mushroom", 3: "pin.honeycomb", 4: "pin.orchard", 5: "pin.mushroom", 6: "pin.clover", 7: "pin.goose", 10: "pin.cicada"}
	for position in racked:
		var pin: RigidBody3D = lab.lane.pins.get(position)
		_check(pin != null and PinIdentity.dress(pin, racked[position]) and pin.get_meta("art_item_id", "") == racked[position], "nature: the %s takes its in-play look" % racked[position])
	# A close look at the rack: the camera moves in for the capture and goes back.
	if _rendered():
		var camera: Transform3D = lab._camera.transform
		var head: Vector3 = lab.lane.pins[1].global_position
		lab._camera.position = head + Vector3(0.0, 0.35, 1.1)
		lab._camera.look_at(head + Vector3(0, 0.1, -0.3))
		for i in 6: await process_frame
		await _capture("nature_in_play_pins")
		lab._camera.transform = camera
	# Each ball arms from the hand (its card's own button), as a player arms it, and the
	# aim ball takes its in-play look. Fixture (logged): the deck is that one ball card.
	for ball_id in ["ball.hive", "ball.heartwood", "ball.acorn", "ball.homing"]:
		for key in lab.run.cards.keys(): lab.run.cards.erase(key)
		_check(lab.run.place(ball_id, 0, "card:new").is_empty(), "nature: a %s card joins the deck" % ball_id)
		var uid: String = lab.run.cards.keys()[0]
		lab.equipment = Deck.create_with(lab.run.deck_cards(), 1)
		lab.equipment.start_frame()
		lab.armed_ball = ""
		lab._refresh_hand()
		print("J22L07ART fixture: the hand is one %s card (%s)" % [ball_id, uid])
		var button = lab.card_hand.button_for(uid)
		_check(button != null, "nature: the %s card is in the hand" % ball_id)
		if button == null: continue
		button.pressed.emit()
		for i in 8: await process_frame
		_check(lab.armed_ball == uid and lab.lane.aim_ball.get_meta("art_item_id", "") == ball_id, "nature: the armed %s dresses the aim ball (%s)" % [ball_id, lab.lane.aim_ball.get_meta("art_item_id", "")])
		var mesh: MeshInstance3D = null
		for child in lab.lane.aim_ball.get_children():
			if child is MeshInstance3D: mesh = child; break
		_check(mesh != null and mesh.material_override == (Growth.look(ball_id, 0.0) if ball_id in ["ball.heartwood", "ball.acorn"] else Assets.slot(ball_id, "in_play")), "nature: the %s takes its in-play look" % ball_id)
		await _ball_capture("nature_in_play_" + ball_id.trim_prefix("ball."))
	await _growth()
	await _marks()

## Honey on pins 1, 4 and 7, pins 3 and 8 grown back, a vine between pins 2 and 10: the
## looks a roll's own rules put on (J03C48 and J03C53 play them), here all at once.
func _growth() -> void:
	print("J22L07ART fixture: honey on 1, 4 and 7, a vine from 2 to 10, pins 3 and 8 regrown")
	lab.lane.rules["sticky"] = [1, 4, 7]
	lab.lane.rules["vines"] = [[2, 10]]
	lab.frame_leave["regrown"] = [3, 8]
	for i in 3: await process_frame
	var wears := func(coat: String) -> Array: return lab.lane.pins.keys().filter(func(p): return lab.lane.pins[p].has_node(coat))
	_check(wears.call("Honey") == [1, 4, 7] and wears.call("Vine") == [2, 10] and wears.call("Regrown") == [3, 8], "nature: honey, a vine and new growth on their own pins (%s, %s, %s)" % [str(wears.call("Honey")), str(wears.call("Vine")), str(wears.call("Regrown"))])
	_check(lab.lane.get_node_or_null("Strand") != null and lab.lane.get_node("Strand").visible, "nature: the vine hangs between the two")
	_check(lab.lane.pins.values().all(func(p): return p.find_children("*", "CollisionObject3D", true, false).is_empty()), "nature: the growth has no collision")
	if _rendered():
		await _capture("nature_growth_lane")
		var camera: Transform3D = lab._camera.transform
		var head: Vector3 = lab.lane.pins[1].global_position
		lab._camera.position = head + Vector3(0.0, 0.55, 1.35)
		lab._camera.look_at(head + Vector3(0, 0.12, -0.4))
		await _capture("nature_growth_pins")
		lab._camera.transform = camera
	lab.lane.rules.erase("sticky")
	lab.lane.rules.erase("vines")
	lab.frame_leave.erase("regrown")
	for i in 3: await process_frame
	_check(wears.call("Honey").is_empty() and wears.call("Vine").is_empty() and wears.call("Regrown").is_empty(), "nature: each look goes with its rule")

## W21-18: how far each grown item has come, and each modification's mark. Orchard Pins at
## 1 (Evergreen, always Autumn), 2 and 3 through the four seasons; new and old Ivy at 7 and
## 4; a honeyed Honey Jar at 5; a Graft cut from the Orchard Pin at 6; Cicada Pins about to
## pay at 10 and new at 9. Then the balls: a Heartwood of ten years, a grown Acorn, and the
## three ball modifications.
func _marks() -> void:
	print("J22L07ART fixture: a rack of growth and marks, honey on 5, the season turned by hand")
	var kept: Dictionary = lab.run.rack.duplicate(true)
	var links: Dictionary = lab.run.mod_links.duplicate()
	for step in [[1, "pin.orchard", "pin_mod.evergreen", {}], [2, "pin.orchard", "", {}], [3, "pin.orchard", "", {}], [4, "pin.wood", "pin_mod.ivy", {"rooted": 10, "root_spot": 4}],
			[5, "pin.wood", "pin_mod.honey_jar", {}], [6, "pin.wood", "pin_mod.graft", {}], [7, "pin.wood", "pin_mod.ivy", {"rooted": 1, "root_spot": 7}],
			[8, "pin.wood", "", {}], [9, "pin.cicada", "", {}], [10, "pin.cicada", "", {"growth": 3}]]:
		lab.run.rack[step[0]].merge({"item_id": step[1], "mod": step[2], "growth": 0}, true)
		lab.run.rack[step[0]].merge(step[3], true)
	lab.run.mod_links[6] = 3
	lab._new_roll(false)
	lab.lane.rules["sticky"] = [5]
	var shift: int = lab.run.season_shift
	for turn in 4:
		lab.run.season_shift = turn
		for i in 6: await process_frame
		var pins: Dictionary = lab.lane.pins
		var at := {"spring": 0.0, "summer": 1.0, "autumn": 2.0, "winter": 3.0}[lab.season()] as float
		_check(pins[2].get_meta("grown", "") == "pin.orchard:%.2f" % at and pins[1].get_meta("grown", "") == "pin.orchard:2.00", "nature: in %s the Orchard Pin wears its season, and the Evergreen's its Autumn (%s, %s)" % [lab.season(), pins[2].get_meta("grown", ""), pins[1].get_meta("grown", "")])
		_check(pins[9].get_meta("grown", "") == "pin.cicada:0.00" and pins[10].get_meta("grown", "") == "pin.cicada:3.00", "nature: a Cicada Pin's shell splits as its falls count")
		var marks := range(1, 11).map(func(p): return pins[p].get_node_or_null("ModificationOverlay"))
		_check(marks[3].amount == 1.0 and is_equal_approx(marks[6].amount, 0.1) and marks[4].honey.visible and marks[5].tag != null, "nature: old Ivy is high and new Ivy low, the jar is full, and the Graft wears its tag")
		_check(pins.values().all(func(p): return p.find_children("*", "CollisionObject3D", true, false).is_empty()), "nature: no mark has collision")
		if _rendered():
			var camera: Transform3D = lab._camera.transform
			var head: Vector3 = pins[1].global_position
			lab._camera.position = head + Vector3(0.0, 0.42, 1.0)
			lab._camera.look_at(head + Vector3(0, 0.10, -0.38))
			await _capture("nature_marks_" + lab.season())
			lab._camera.transform = camera
	lab.run.season_shift = shift
	for step in [["ball.heartwood", "", {"age": 400}], ["ball.acorn", "", {"strikes": 10}], ["ball.house", "ball_mod.moss_wrap", {}], ["ball.house", "ball_mod.beeswax", {}], ["ball.house", "ball_mod.harvest_edge", {}]]:
		for key in lab.run.cards.keys(): lab.run.cards.erase(key)
		_check(lab.run.place(step[0], 0, "card:new").is_empty(), "nature: a %s card joins the deck" % step[0])
		var uid: String = lab.run.cards.keys()[0]
		lab.run.cards[uid].merge(step[2], true)
		lab.run.cards[uid].mod = step[1]
		lab.equipment = Deck.create_with(lab.run.deck_cards(), 1)
		lab.equipment.start_frame()
		lab.armed_ball = ""
		lab._refresh_hand()
		lab.card_hand.button_for(uid).pressed.emit()
		for i in 8: await process_frame
		var ball: Node3D = lab.lane.aim_ball
		var mark: Node = ball.get_node_or_null("ModificationOverlay")
		_check((mark != null and mark.item_id == step[1]) if not step[1].is_empty() else ball.get_meta("grown", "").begins_with(step[0]) and not ball.get_meta("grown", "").ends_with(":0.00"),
			"nature: the ball shows %s (%s)" % [step[1] if not step[1].is_empty() else "how far it has come", ball.get_meta("grown", "")])
		await _ball_capture("nature_marked_" + (step[1] if not step[1].is_empty() else step[0]).get_slice(".", 1))
	lab.run.rack = kept
	lab.run.mod_links = links
	lab._new_roll(false)
	for i in 3: await process_frame

## The armed ball close to, as the rack above: the camera moves in for the capture and goes back.
func _ball_capture(label: String) -> void:
	if not _rendered(): return
	var camera: Transform3D = lab._camera.transform
	var ball: Vector3 = lab.lane.aim_ball.global_position
	lab._camera.position = ball + Vector3(0.0, 0.16, 0.52)
	lab._camera.look_at(ball + Vector3(0, 0.02, 0))
	for i in 6: await process_frame
	await _capture(label)
	lab._camera.transform = camera

## Sheets of 2D art drawn over the game (a CanvasLayer on top), each captured.
func _sheets() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	root.add_child(layer)
	var sheet := ColorRect.new()
	sheet.color = Color("141c0e")
	sheet.size = Vector2(root.size)
	layer.add_child(sheet)
	# The items at game sizes: the shop tile (64) and the inspector card (160), framed.
	await _item_sheet(sheet, ITEMS, "nature_items_game_sizes")
	await _item_sheet(sheet, ITEMS_2.slice(0, 15), "nature_items_game_sizes_2")
	await _item_sheet(sheet, ITEMS_2.slice(15) + KITS, "nature_items_game_sizes_3")
	await _sheet_rest(sheet, layer)

func _item_sheet(sheet: Control, items: Array, capture: String) -> void:
	for i in items.size():
		var id: String = items[i]
		var frame := Panel.new()
		frame.add_theme_stylebox_override("panel", Assets.slot(id, "rarity_treatment") as StyleBox)
		frame.position = Vector2(8 + (i % 3) * 176, 8 + (i / 3) * 186)
		frame.size = Vector2(170, 180)
		sheet.add_child(frame)
		var card := TextureRect.new()
		card.texture = Assets.slot(id, "card") as Texture2D
		card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		card.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		card.position = Vector2(6, 6)
		card.size = Vector2(110, 110)
		frame.add_child(card)
		var icon := TextureRect.new()
		icon.texture = Assets.slot(id, "icon") as Texture2D
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.position = Vector2(104, 112)
		icon.size = Vector2(64, 64)
		frame.add_child(icon)
		_check(card.texture != null and icon.texture != null and frame.get_theme_stylebox("panel") is StyleBoxFlat, "nature: %s's card, icon and frame" % id)
	await _capture(capture)
	_clear(sheet)

func _sheet_rest(sheet: Control, layer: CanvasLayer) -> void:
	# The twenty celebrations, their final tableaux: the strikes and spares, then the rivals'.
	var paths: Array = lab.league_theme.manifest.celebrations.strike + lab.league_theme.manifest.celebrations.spare
	var bosses: Array = []
	for rival in RIVALS: bosses += lab.league_theme.manifest.celebrations.boss_defeated[rival]
	var names := {"rival.wren": "Wren", "rival.briar": "Briar", "rival.queenie": "Queenie", "rival.burl": "Burl",
		"rival.briar_champion": "Briar, Nature Champion"}
	_check(paths.size() == 10 and bosses.size() == 10, "nature: five strikes, five spares and two per rival (%d, %d)" % [paths.size(), bosses.size()])
	for set in [[paths, "nature_celebrations", false], [bosses, "nature_celebrations_2", true]]:
		for i in set[0].size():
			var node: Control = (load(set[0][i]) as PackedScene).instantiate()
			sheet.add_child(node)
			node.scale = Vector2(1, 1)
			node.position = Vector2(8 + (i % 2) * 262, 8 + (i / 2) * 100)
			var rival: String = RIVALS[i / 2] if set[2] else ""
			node.play({"rival_id": rival, "rival_name": names.get(rival, ""), "reduced_motion": true})
			_check(node.variant != "" and node.size == Vector2(252, 90), "nature: %s plays" % String(set[0][i]).get_file())
		for i in 4: await process_frame
		await _capture(set[1])
		_clear(sheet)
	# The five rivals in their six poses, the plaques and the trophy.
	for r in RIVALS.size():
		for m in MOODS.size():
			var pose := TextureRect.new()
			pose.texture = RivalArt.portrait(RIVALS[r], MOODS[m])
			pose.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pose.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pose.position = Vector2(8 + m * 86, 8 + r * 96)
			pose.size = Vector2(84, 84)
			sheet.add_child(pose)
			_check(pose.texture != null, "nature: %s %s" % [RIVALS[r], MOODS[m]])
		var plaque := TextureRect.new()
		plaque.texture = load("res://assets/clubhouse/plaque.%s.png" % RIVALS[r].trim_prefix("rival."))
		plaque.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		plaque.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		plaque.position = Vector2(8 + r * 106, 500)
		plaque.size = Vector2(100, 100)
		sheet.add_child(plaque)
		_check(plaque.texture != null, "nature: %s's plaque" % RIVALS[r])
	var trophy := TextureRect.new()
	trophy.texture = load("res://assets/clubhouse/trophy.nature.png")
	trophy.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	trophy.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	trophy.position = Vector2(175, 605)
	trophy.size = Vector2(190, 190)
	sheet.add_child(trophy)
	_check(trophy.texture != null, "nature: the trophy")
	# The mastery ribbons, as the Clubhouse loads them (ribbon.<goal>).
	for i in RIBBONS.size():
		var ribbon := TextureRect.new()
		ribbon.texture = load("res://assets/clubhouse/ribbon.%s.png" % RIBBONS[i])
		ribbon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ribbon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ribbon.position = Vector2(20 + i * 176, 800)
		ribbon.size = Vector2(150, 150)
		sheet.add_child(ribbon)
		_check(ribbon.texture != null, "nature: the %s ribbon" % RIBBONS[i])
	await _capture("nature_rivals_plaques_trophy")
	layer.queue_free()

func _clear(sheet: Control) -> void:
	for child in sheet.get_children():
		sheet.remove_child(child)
		child.queue_free()
