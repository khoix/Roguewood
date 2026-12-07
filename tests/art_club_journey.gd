extends "res://tests/clubhouse_journey.gd"
## Runs all original J11 actions/assertions; adds real-art and viewport evidence.
const CLUB_IDS := ["trophy.house", "trophy.house_campaign", "ribbon.spare_hand", "ribbon.true_curve", "ribbon.mixed_rack", "plaque.surveyor", "plaque.custodian", "deco.club_sign", "deco.lane_trim", "deco.trophy_case"]
const NEON_TROPHY := "trophy.neon"

func _capture(label: String) -> void:
	var club = scene.clubhouse
	for id in CLUB_IDS:
		_check(club.Art.has_art(id), "final Clubhouse resource " + id)
	_check(club.Art.has_art(NEON_TROPHY), "final Neon trophy resource")
	if club.current_tab == "binder":
		# Delivered art only: items whose catalogue artwork flag is set (coordinator scope fix for E18-C01's new Charms).
		var delivered := {}
		for item in scene.career_graph.catalogue.items:
			if item.completeness.artwork: delivered["Binder_" + item.id.replace(".", "_")] = true
		for card in club.binder_grid.get_children():
			if delivered.has(String(card.name)): _check(club.entry_button(card.item_id).icon != null, "binder identity " + card.name)
			_check(card.text.contains("Locked") or card.text.contains("Available") or card.text.contains("Discovered") or card.text.contains("Mastered"), "state remains explicit without color")
		if label == "clubhouse_mastered":
			var art = club.binder_art.get_child(0)
			_check(art.material is ShaderMaterial and art.material.shader == load("res://assets/motion/foil.gdshader"), "Mastered uses E12 foil")
			_check(art.material.get_shader_parameter("tilt") == Vector2.ZERO, "foil is spatially static, including reduced motion")
	await super._capture(label)
	if label not in ["clubhouse_locked", "clubhouse_mastered", "clubhouse_discovered", "clubhouse_trophies", "clubhouse_goals"]: return
	for dimensions in [Vector2i(720,1280), Vector2i(1280,720)]:
		root.size = dimensions
		for i in 8: await process_frame
		for button in club.tab_buttons.values():
			_check(button.size.y >= 52 and button.get_global_rect().end.x <= club.size.x + 1, "tab target and horizontal bounds")
		if club.current_tab == "binder":
			_check(club.binder_sheet.get_global_rect().end.x <= club.size.x + 1 and club.preview_panel.get_global_rect().end.y <= club.size.y + 1, "binder sheet fits viewport")
			for card in club.binder_grid.get_children():
				_check(card.get_global_rect().end.x <= club.size.x + 1, "binder card fits horizontally")
		await super._capture(label + "_" + str(dimensions.x))
		if club.current_tab == "trophies":
			# UI-37: the shelf lists only the Leagues the board offers (the slice and the
			# Campaign here); the art review shows every League's trophy.
			club.league_sets = []
			club.refresh()
			for i in 4: await process_frame
			var scroll: ScrollContainer = club.pages.trophies.get_parent()
			var neon_row: Control = _shelf("league.neon")
			_check(neon_row != null, "Neon trophy shelf row exists")
			if neon_row != null:
				var neon_art: TextureRect = neon_row.find_child("Art", true, false)
				_check(neon_art != null and neon_art.texture == load(club.Art.path_for(NEON_TROPHY)), "Neon shelf resolves authored trophy")
				scroll.ensure_control_visible(neon_row)
				for i in 4: await process_frame
				await super._capture("neon_trophy_shelf_" + str(dimensions.x))
			scroll.ensure_control_visible(club.trophy_grid.get_child(-1))
			for i in 4: await process_frame
			await super._capture(label + "_bottom_" + str(dimensions.x))
			scroll.scroll_vertical = 0
			club.league_sets = scene.league_sets
			club.refresh()
	root.size = PORTRAIT
	for i in 6: await process_frame
