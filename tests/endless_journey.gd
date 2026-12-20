extends "res://tests/scoring_journey.gd"
## JENDLESS · Real throws, a rival-free Checkpoint, separate saves and a route.
const Tour = preload("res://src/rules/endless_run.gd")

func _press(host: Node, prefix: String) -> void:
	for child in host.get_node("EndlessBoard").rows.get_children():
		if child is Button and child.text.begins_with(prefix):
			await _focus_accept(child)
			return
	_check(false,"Missing button "+prefix)

func _screens(label: String) -> void:
	for dimensions in [PORTRAIT,Vector2i(800,450)]:
		root.size = dimensions
		for i in 6: await process_frame
		await _capture(label if dimensions==PORTRAIT else label+"_wide")
	root.size = PORTRAIT
	for i in 6: await process_frame

func _resume_board(phase: String) -> void:
	var balance: int = lab.run.money
	var points: int = lab.tour.half_points
	scene.exit_to_clubhouse()
	await process_frame
	scene.open_tour()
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
	scene.career.records["league.house"] = {"best_division":4}
	scene.throw_settings.assist = true
	scene.throw_settings.reduced_motion = true
	await _focus_accept(scene.club_menu_button)
	await _focus_accept(scene.club_menu_list.get_node("ClubEndless"))
	await _screens("kits")
	await _press(scene,"House")
	await _screens("opening")
	await _press(scene,"Leg 1")
	lab = scene.lab
	_check(lab.tour.leg==1 and lab.shop.visit==0,"Start without shop")
	for i in 3:
		for j in 2:
			await _throw(0.10,0.0,0.7)
			await _wait_for(func(): return lab.state in ["frame_done","aim"],"First ball",ROLL_FRAMES)
			if lab.state=="aim": await _throw(-0.1,0.0,0.7)
			await _wait_for(func(): return lab.state=="frame_done","Frame banked",ROLL_FRAMES)
			var over: bool = lab.division.match_over()
			await _focus_accept(lab.next_rack)
			if over: break
		if lab.state=="division_over":
			printerr("Unexpected loss ",lab.tour)
			quit(1)
			return
		if i<2:
			_check(lab.state=="pit" and lab.shop.visit==0,"Pit only")
			if i==0: await _screens("pit")
			await _resume_board("pit")
			await _press(lab,"Play")
			if i==1:
				_check(lab.division.rival().is_empty() and not lab.division.rules().is_empty(),"Rival-free")
				await _screens("checkpoint")
				await _press(lab,"Bowl")
	_check(lab.state=="routes","Routes before shopping")
	await _screens("routes")
	await _resume_board("routes")
	await _press(lab,"Leg 2")
	var after: int = lab.run.money
	var next: String = lab.destination.league
	_check(lab.state=="shop" and lab.shop.visit==1 and next!=lab.content.id,"First visit")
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
	scene.exit_to_clubhouse()
	await process_frame
	scene.open_tour()
	await _press(scene,"Resume")
	lab = scene.lab
	_check(lab.state=="shop" and lab.run.money==after and lab.destination.league==next and lab.shop.offers==offers,"Resume settled shop")
	await _focus_accept(lab.shop_panel.continue_button)
	await _wait_for(func(): return scene.lab.content.id==next,"Change League")
	lab = scene.lab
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
	scene.open_tour()
	await _press(scene,"House · "+title.name)
	await _press(scene,"Leg 1")
	lab = scene.lab
	_check(lab.tour.kit==title.id and lab.tour.leg==1,"Unlocked title kit")
	if failures.is_empty(): print("ROGUEWOOD_JENDLESS_OK")
	quit(0 if failures.is_empty() else 1)
