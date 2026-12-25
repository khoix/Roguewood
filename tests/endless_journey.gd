extends "res://tests/scoring_journey.gd"
## JENDLESS · Real throws, a rival-free Checkpoint, separate saves and a route.
const Tour = preload("res://src/rules/endless_run.gd")
const Board = preload("res://src/presentation/endless_board.gd")
const Carousel = preload("res://src/clubhouse/league_carousel.gd")

func _press(host: Node, prefix: String) -> void:
	for child in host.get_node("EndlessBoard").find_children("*","Button",true,false):
		if child is Button and child.text.begins_with(prefix):
			await _focus_accept(child)
			return
	_check(false,"Missing button "+prefix)

## UI-98: each kit tile opens with its League's name in a pill at the left edge, in
## that League's own colours, clear of the plate at the right.
func _league_pills(board: Node, leagues: Array) -> void:
	var seen := {}
	for pill in board.find_children("*LeaguePill*", "PanelContainer", true, false):
		var head: Control = pill.get_parent()
		var id: String = pill.get_child(0).text.trim_suffix(" League").to_lower()
		seen[id] = true
		_check(is_equal_approx(pill.global_position.x, head.global_position.x), "UI-98: %s's pill is at the left" % id)
		_check(pill.get_theme_stylebox("panel").border_color == Carousel.LOOKS[id].edge, "UI-98: %s's pill wears its League's colour" % id)
		var status: Control = head.get_child(-1)
		_check(status.global_position.x >= pill.get_global_rect().end.x and is_equal_approx(status.get_global_rect().end.x, head.get_global_rect().end.x), "UI-98: %s's status is at the right" % id)
	_check(not seen.is_empty() and leagues.all(func(id): return seen.has(id)), "UI-98: every League has its pill")

## Each route card wears its own League's colours (owner, 2026-12-23).
func _dressed(board: Node, leagues: Array, where: String) -> void:
	var edges: Array = []
	for button in board.find_children("*","Button",true,false):
		if button.text not in Tour.Routes: continue
		var card: StyleBox = button.get_parent().get_parent().get_theme_stylebox("panel")
		_check(button.get_theme_stylebox("normal").border_color==card.border_color, "%s: a route's button matches its card"%where)
		edges.append(card.border_color)
	_check(edges==leagues.map(func(id): return Carousel.LOOKS[id].edge), "%s: the routes wear %s's colours"%[where,str(leagues)])

static func _ints(values: Array) -> Array:
	return values.map(func(x): return int(x))

## TOUR-SCALE: High Stakes' card pays 3 points and says nothing of how its targets are set
## (owner, 2026-12-23: "We don't need to expose to the player how or where we're ranking them.").
func _stakes_card(board: Node, where: String) -> Array:
	var words: Array = board.find_children("*","Label",true,false).map(func(l): return l.text)
	_check(words.has("3 Pts / match"), "TOUR-SCALE: %s's High Stakes pays 3 points: %s"%[where,str(words)])
	var sources: Array = words.filter(func(w): return w in ["Floor","Build","Previous Leg"])
	_check(sources.size()==1 and not words.any(func(w): return "%" in w or "bowling" in w.to_lower()) and board.find_children("*","ProgressBar",true,false).is_empty(), "TOUR-SCALE: %s's High Stakes shows a rating: %s"%[where,str(words)])
	return words

## HEADER-1 (owner, 2026-12-23: "Some headers, like “Court Order” aren't properly
## centered. Usually ones with an icon left of them."): a title is centred on its row,
## with its icon, and never in what an icon or a tag beside it leaves.
func _centred(label: String) -> void:
	for row in root.find_children("*","HBoxContainer",true,false):
		if not row.is_visible_in_tree(): continue
		if String(row.name).begins_with("Header"):
			var middle: Control = row.get_child(1)
			headers += 1
			_check(absf(middle.get_global_rect().get_center().x-row.get_global_rect().get_center().x)<=1.5, "HEADER-1: %s: \"%s\" is off centre"%[label,middle.get_child(-1).text])
			_check(row.get_global_rect().grow(1).encloses(middle.get_global_rect().merge(row.get_child(2).get_global_rect())), "HEADER-1: %s: \"%s\" does not fit"%[label,middle.get_child(-1).text])
		elif row.get_children().any(func(c): return c is TextureRect and c.visible):
			for part in row.get_children():
				if part is Label and part.visible and part.horizontal_alignment==HORIZONTAL_ALIGNMENT_CENTER:
					_check(not part.size_flags_horizontal & Control.SIZE_EXPAND, "HEADER-1: %s: \"%s\" is centred beside its icon"%[label,part.text])

var headers := 0

func _screens(label: String) -> void:
	for dimensions in [PORTRAIT,Vector2i(800,450)]:
		root.size = dimensions
		for i in 6: await process_frame
		_centred(label)
		if label.begins_with("card"):
			var page: Control = scene.clubhouse.pages.board.get_parent()
			_check(page.get_global_rect().encloses(scene.enter.get_global_rect()),"Mode action visible")
		if label == "pit_choice":
			var pit: Rect2 = lab.pit_stop.get_global_rect()
			var play: Rect2 = lab.next_rack.get_global_rect()
			_check(not pit.intersects(play) and root.get_visible_rect().encloses(pit.merge(play)), "Pit Stop and Continue fit")
		if label=="pit_pins":
			_check(Rect2(Vector2.ZERO,root.get_visible_rect().size).encloses(lab.pins_view.close_button.get_global_rect()),"Rack controls fit")
		await _capture(label if dimensions==PORTRAIT else label+"_wide")
	root.size = PORTRAIT
	for i in 6: await process_frame

## MUSIC-3 (owner, 2026-12-22: "play endless at half volume during route choice and
## during the pit stop", then "I want endless.mp3 also playing in the shop"): the Endless track at half with the League's silent, or the
## League's alone.
func _music(endless: bool, where: String) -> void:
	var heard := func() -> float:
		return db_to_linear(scene.endless_music.volume_db - scene.Soundtrack.level_db(lab.settings)) if scene.endless_music.playing else 0.0
	for i in 120: await process_frame # past either fade
	var league: float = lab.motion.sound.fade
	_check(absf(heard.call() - (0.5 if endless else 0.0)) < 0.01 and absf(league - (0.0 if endless else 1.0)) < 0.01 and lab.league_theme.music.playing,
		"MUSIC-3: %s plays %s (Endless %.2f, League %.2f)" % [where, "Endless at half" if endless else "the League's track", heard.call(), league])

## TOUR-SETTINGS: a change made in one leg is still there in the next, on its pages and
## in the player's own settings (each leg used to start from a copy taken before it).
func _kept_settings(where: String) -> void:
	var sound = lab.motion.sound
	_check(is_equal_approx(sound.music_volume, 0.5) and is_equal_approx(sound.music_slider.value, 0.5) and sound.muted and sound.mute_button.button_pressed
		and lab.settings.get("reduced_flash", false) and is_equal_approx(float(scene.throw_settings.get("music_volume", 1.0)), 0.5)
		and scene.throw_settings.get("sound_muted", false) and scene.throw_settings.get("reduced_flash", false),
		"TOUR-SETTINGS: %s keeps the Music slider, Mute and Reduced Flash (%.2f, %s)" % [where, sound.music_volume, sound.muted])

func _resume_board(phase: String) -> void:
	var balance: int = lab.run.money
	var points: int = lab.tour.half_points
	scene.exit_to_clubhouse()
	await process_frame
	await _focus_accept(scene.enter)
	await _press(scene,"Resume")
	lab = scene.lab
	_check(lab.state==phase and lab.run.money==balance and lab.tour.half_points==points,"Resume "+phase+" without repeat settlement")

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--artifact-dir="): artifact_dir = arg.trim_prefix("--artifact-dir=")
	root.size = PORTRAIT
	scene = load("res://src/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(scene)
	await _wait_for(func(): return scene.enter.has_focus(),"menu")
	await _focus_accept(scene.enter)
	await _wait_for(func(): return scene.lab!=null,"league")
	scene.exit_to_clubhouse()
	await process_frame
	var original := FileAccess.get_sha256(scene.store.path("attempt"))
	_check(not original.is_empty(),"League save before tour")
	scene.carousel.grab_focus()
	await _action("ui_left")
	await _wait_for(func(): return scene.on_tour_card() and not scene.carousel.sliding(),"Tour card left of House")
	_check(not scene.kit.visible and not scene.continue_button.visible,"Tour hides League actions")
	_check(not scene._tour_unlocked() and scene.enter.text == "Tour Details", "Fresh Career is locked")
	_check(scene.details.text == "Reach Division 8 or win a League title", "Both unlock paths shown")
	await _screens("card_locked")
	await _focus_accept(scene.enter)
	await _screens("locked")
	await _press(scene,"Clubhouse")
	scene.career.records["league.house"] = {"best_division":7, "deep_runs":5}
	_check(not scene._tour_unlocked(), "D7 and repeated deep runs do not qualify")
	scene.career.championships["league.neon"] = {"wins":1}
	_check(scene._tour_unlocked(), "A title alone qualifies in another League")
	scene.career.championships.erase("league.neon")
	scene.career.records["league.house"].best_division = 8
	_check(scene._tour_unlocked(), "D8 qualifies without a title")
	scene.throw_settings.assist = true
	scene.throw_settings.reduced_motion = true
	await _focus_accept(scene.club_menu_button)
	await _screens("club")
	_check(scene.club_menu_list.find_child("ClubEndless",true,false)==null,"No Tour in hamburger")
	await _focus_accept(scene.club_menu_list.get_node("CloseClubMenu"))
	scene.carousel.grab_focus()
	await _action("ui_left")
	await _wait_for(func(): return scene.on_puzzle_card() and not scene.carousel.sliding(),"Puzzle next to Tour")
	await _action("ui_right")
	await _wait_for(func(): return scene.on_tour_card() and not scene.carousel.sliding(),"Tour returns")
	_check(scene.enter.text == "Join Tour", "Unlocked Tour card invites the player to join")
	await _screens("card")
	await _focus_accept(scene.enter)
	await _wait_for(func(): return scene.endless_level > 0.99, "the Endless track", 60)
	_check(scene.endless_music != null and scene.endless_music.playing and not scene.clubhouse_music.playing
		and scene.endless_music.stream.resource_path == "res://assets/audio/music/endless.ogg", "MUSIC-3: the selection screen plays the Endless track")
	_league_pills(scene.get_node("EndlessBoard"), [])
	await _screens("kits")
	# Every live League's pill, with an earned best and kits still locked.
	var every = Board.show_on(scene, "Endless Tour")
	every.name = "EveryLeague"
	var tiles = every.grid()
	for id in Tour.Sets.LEAGUES:
		for kit in Tour.Sets.league_kits(id):
			every.kit_tile(tiles, id, kit, 24 if id=="neon" else 0, kit.unlock.is_empty() or id=="neon", func(): pass)
	await process_frame
	_league_pills(every, Tour.Sets.LEAGUES)
	await _screens("kits_every_league")
	every.free()
	await _press(scene,"House")
	_stakes_card(scene.get_node("EndlessBoard"), "the first leg")
	await _screens("opening")
	await _press(scene,"Safe Lane")
	lab = scene.lab
	_check(lab.tour.leg==1 and lab.shop.visit==0,"Start without shop")
	var place: String = root.get_node("Graphics").crash.place(scene)
	_check(place.begins_with("Endless Tour · Leg 1 · ") and place.contains(" League · Division 1 · Match 1 · Frame 1 · Roll 1 · "), "CRASH-1: the crash record names the Tour (%s)" % place)
	await _wait_for(func(): return not scene.endless_music.playing and lab.motion.sound.fade > 0.99, "the Endless track fades out", 240)
	_check(not scene.endless_music.playing and lab.league_theme.music.playing and lab.motion.sound.fade > 0.99, "MUSIC-3: the leg plays its League's track")
	await _focus_accept(scene.menu_button)
	await _screens("session_menu")
	await _focus_accept(scene.settings_entry)
	await _screens("game_settings")
	await _focus_accept(scene.settings_back)
	await _focus_accept(scene.resume)
	for i in 3:
		for j in 2:
			await _throw(0.10,0.0,0.7)
			await _wait_for(func(): return lab.state in ["frame_done","aim"],"First ball",ROLL_FRAMES)
			if lab.state=="aim": await _throw(-0.1,0.0,0.7)
			await _wait_for(func(): return lab.state=="frame_done","Frame banked",ROLL_FRAMES)
			var over: bool = lab.division.match_over()
			_check(lab.pit_stop.visible == (over and i < 2), "Pit Stop only between matches")
			if over and i < 2:
				_check(lab.next_rack.text == "Continue" and lab.pit_stop.text == "Pit Stop", "Optional pit stop")
				if i == 0: await _screens("pit_choice")
			await _focus_accept(lab.pit_stop if over and i == 0 else lab.next_rack)
			if over: break
		if lab.state=="division_over":
			printerr("Unexpected loss ",lab.tour)
			quit(1)
			return
		if i < 2:
			_check(not lab.pit_stop.visible and lab.shop.visit == 0, "No shop or leftover pit button")
			_check(lab.tour.half_points == 2 * (i + 1), "Settle either choice once")
			if i == 0:
				_check(lab.state == "pit", "Pit Stop opens rack management")
				await _music(true, "the Pit Stop")
				lab.motion.sound.music_slider.value = 0.5
				await _music(true, "the Pit Stop with the Music slider at half")
				# TOUR-SETTINGS (owner, 2026-12-22): kept for the rest of the Tour, and after it.
				lab.motion.sound.mute_button.button_pressed = true
				lab.settings_panel._store("reduced_flash", true)
				await _screens("pit")
				await _press(lab,"Manage Pins")
				_check(lab.pins_view.visible and not lab.pins_view.sell_button.visible,"Pit rack excludes sales")
				await _music(true, "the Pit Stop's rack")
				await _screens("pit_pins")
				await _focus_accept(lab.pins_view.tile("Pin_1"))
				await _focus_accept(lab.pins_view.move_button)
				await _focus_accept(lab.pins_view.tile("Pin_2"))
				await process_frame
				_check(lab.pins_view._selected=="Pin_2" and lab.state=="pit","Swap from the visual rack")
				await _focus_accept(lab.pins_view.close_button)
				await _resume_board("pit")
				await _music(true, "a resumed Pit Stop")
				_kept_settings("a resumed Tour")
				await _press(lab,"Play")
				await _music(false, "the match after the Pit Stop")
			else:
				_check(lab.division.match_index == 2, "Continue goes straight to Checkpoint")
				_check(lab.division.rival().is_empty() and not lab.division.rules().is_empty(),"Rival-free")
				await _music(false, "Continue past the Pit Stop")
				await _screens("checkpoint")
				await _press(lab,"Bowl")
				await _focus_accept(lab.hud.badge)
				await _screens("inspect")
				await _focus_accept(lab.hud.badge)
	_check(lab.state=="routes","Routes before shopping")
	if lab.state!="routes":
		quit(1)
		return
	await _music(true, "the route choice")
	_check(lab.tour.recent.size()>=3 and lab.tour.recent.any(func(x): return x>0), "TOUR-SCALE: the leg's frames are kept: %s"%str(lab.tour.recent))
	var choice := _stakes_card(lab.get_node("EndlessBoard"), "leg 2")
	_dressed(lab.get_node("EndlessBoard"), Tour.offers(lab.tour,0).map(func(card): return card.league), "leg 2")
	await _screens("routes")
	var recent: Array = lab.tour.recent.duplicate()
	await _resume_board("routes")
	_check(_ints(lab.tour.recent)==_ints(recent) and _stakes_card(lab.get_node("EndlessBoard"), "a resumed leg 2")==choice, "TOUR-SCALE: a resume offers the same High Stakes")
	await _press(lab,"Safe Lane")
	var after: int = lab.run.money
	var next: String = lab.destination.league
	_check(lab.state=="shop" and lab.shop.visit==1 and next!=lab.content.id,"First visit")
	await _music(true, "the shop after it")
	for i in 65: await process_frame
	await _screens("tour_shop")
	await _focus_accept(lab.shop_panel.reroll_button)
	_check(lab.run.money==after-1 and lab.shop.rerolls==1,"First reroll")
	var charm: Dictionary = lab.shop.offers[0].duplicate()
	await _focus_accept(lab.shop_panel.button_for_offer(0))
	_check(lab.run.money==after-1-charm.price and lab.shop.offers[0].sold,"Buy a Charm")
	after = lab.run.money
	var offers: Array = lab.shop.offers.duplicate(true)
	var saved = scene.store.read("endless")
	_check(saved.ok and Tour.valid_save(saved.payload),"Tour snapshot validates")
	saved.payload.destination.targets[2] += 10
	_check(not Tour.valid_save(saved.payload),"Reject altered route")
	# A Tour started under the former gate stays saved until the Career qualifies.
	scene.career.records["league.house"].best_division = 7
	scene.exit_to_clubhouse()
	await process_frame
	_check(scene.enter.text == "Tour Details", "An existing Tour cannot bypass the lock")
	await _focus_accept(scene.enter)
	for button in scene.get_node("EndlessBoard").find_children("*", "Button", true, false):
		_check(button.text != "Resume", "Locked Tour hides Resume")
	scene.career.records["league.house"].best_division = 8
	await _press(scene, "Clubhouse")
	_check(scene.on_tour_card() and scene.enter.text=="Continue Tour","Resume from carousel")
	await _screens("card_resume")
	await _focus_accept(scene.enter)
	await _screens("resume")
	await _press(scene,"Resume")
	lab = scene.lab
	_check(lab.state=="shop" and lab.run.money==after and lab.destination.league==next and lab.shop.offers==offers,"Resume settled shop")
	await _music(true, "a resumed shop")
	await _focus_accept(lab.shop_panel.continue_button)
	await _wait_for(func(): return scene.lab.content.id==next,"Change League")
	lab = scene.lab
	_kept_settings("leg 2")
	await _music(false, "leg 2")
	_check(lab.run.money==after and lab.tour.leg==2 and lab.run.charms.any(func(entry): return entry.item_id==charm.item_id),"Carry inventory")
	for frame in 2:
		for roll in 2:
			await _throw(-0.65,lab.assist_panel.aim_slider.min_value,0.4)
			await _wait_for(func(): return lab.state in ["frame_done","aim"],"Gutter",ROLL_FRAMES)
			if lab.state=="frame_done": break
		await _focus_accept(lab.next_rack)
	await _screens("tour_end")
	_check(scene.career.endless.leg==2 and not scene.store.exists("endless"),"Result")
	_check(FileAccess.get_sha256(scene.store.path("attempt"))==original,"Separate League save")
	await _press(lab,"Clubhouse")
	await _wait_for(func(): return scene.lab==null,"Return after record")
	var title: Dictionary = Tour.Sets.league_kits("house")[1]
	scene.career.unlocked.append(title.unlock)
	await _focus_accept(scene.enter)
	await _press(scene,title.name)
	await _press(scene,"High Stakes")
	lab = scene.lab
	_check(lab.tour.route==1 and _ints(lab.tour.targets)==[188,282,438], "TOUR-SCALE: a first High Stakes leg is a quarter more")
	lab.division.record_frame(lab.division.target())
	lab._tour_clear(true)
	_check(lab.tour.half_points==6 and lab.settlement.payout==3+3+1, "TOUR-SCALE: High Stakes pays 3 points and double base pay a match")
	lab.get_node("EndlessBoard").free()
	_check(lab.tour.kit==title.id and lab.tour.leg==1,"Unlocked title kit")
	# Exercise the densest route layout using the generator without changing the save.
	var late: Dictionary = lab.tour
	for i in 23: late = Tour.offers(late,0)[0]
	for i in 12: Tour.bowled(late,[900,1100,450][i%3],1000)
	var board = preload("res://src/presentation/endless_board.gd").show_on(lab,"Checkpoint Cleared","Choose a route before shopping.")
	board.routes(Tour.offers(late,40000000),func(_card): pass)
	await _screens("late_routes")
	board.free()
	# Every League's dress, two cards at a time.
	var pair: Array = Tour.offers(late,40000000).slice(0,2)
	for leagues in [["house","neon"],["salvage","royal"],["spectral","foundry"]]:
		for i in 2: pair[i].league = leagues[i]
		board = Board.show_on(lab,"Checkpoint Cleared","Choose a route before shopping.")
		board.routes(pair,func(_card): pass)
		_dressed(board, leagues, "late routes")
		await _screens("routes_"+"_".join(leagues))
		board.free()
	_check(headers>=40, "HEADER-1: only %d headers measured"%headers)
	if failures.is_empty(): print("ROGUEWOOD_JENDLESS_OK")
	quit(0 if failures.is_empty() else 1)
