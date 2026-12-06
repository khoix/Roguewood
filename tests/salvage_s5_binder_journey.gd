extends "res://tests/salvage_c24_journey.gd"
## AV-S5 (Claude, 2026-12-06): the eight mastery items in the real Binder, and the three
## Salvage goal ribbons on the real Trophies and Goals tabs; no inventory fixture.
const Assets = preload("res://src/presentation/item_assets.gd")
func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--artifact-dir="): artifact_dir = arg.trim_prefix("--artifact-dir=")
	root.size = PORTRAIT
	scene = load("res://src/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await _wait_for(func(): return scene.enter.has_focus(), "menu focus")
	await _focus_accept(scene.clubhouse.tab_buttons.binder)
	for portrait in [true, false]:
		root.size = PORTRAIT if portrait else Vector2i(1280,720)
		for i in 8: await process_frame
		for id in ["pin.alloy", "charm.mixed_bag", "pin_mod.shared", "consumable.rebuild", "charm.full_kit", "charm.mended", "charm.rust_proof", "charm.scrap_pile"]:
			await _focus_accept(scene.clubhouse.filter_button(id.get_slice(".", 0)))
			var card = scene.clubhouse.entry_button(id)
			_check(card != null, "Binder entry exists: " + id)
			if card == null: continue
			_check(not card.art_pending and card.art.texture == Assets.slot(id, "card"), "Binder card displays resolved identity: " + id)
			await _focus_accept(card)
			for i in 8: await process_frame
			_check(scene.clubhouse.selected_item == id and scene.clubhouse.binder_preview.visible, "native Binder selects " + id)
			_check(Assets.slot(id, "card") is Texture2D, "resolved painted card: " + id)
			var bounds: Rect2 = scene.clubhouse.preview_panel.get_global_rect()
			_check(scene.get_viewport_rect().grow(1).encloses(bounds), "Binder preview fits logical viewport: " + id)
			await _binder_capture("s5_binder_" + id.replace(".", "_") + ("_portrait" if portrait else "_landscape"))
			await _focus_accept(scene.clubhouse.preview_close)
			_check(not scene.clubhouse.binder_preview.visible, "Close returns to Binder: " + id)
	for portrait in [true, false]:
		root.size = PORTRAIT if portrait else Vector2i(1280,720)
		for tab in ["trophies", "goals"]:
			await _focus_accept(scene.clubhouse.tab_buttons[tab])
			for i in 6: await process_frame
			var prefix := "Trophy_" if tab == "trophies" else "Goal_"
			for goal in ["mixed_metal", "full_kit", "rust_proof"]:
				var row: Control = scene.clubhouse.find_child(prefix + "mastery_" + goal, true, false)
				_check(row != null, "native %s row: %s" % [tab, goal])
				if row == null: continue
				if tab == "trophies":
					var art = row.find_child("Art", true, false)
					_check(art is TextureRect and art.texture != null and art.texture.resource_path.ends_with("ribbon.%s.png" % goal), "painted ribbon, not the placeholder: " + goal)
				if goal == "full_kit":
					scene.clubhouse.pages[tab].get_parent().ensure_control_visible(row)
					for i in 4: await process_frame
					await _binder_capture("s5_%s_%s" % [tab, "portrait" if portrait else "landscape"])
	if failures.is_empty(): print("ROGUEWOOD_SALVAGE_S5_BINDER_OK")
	quit(0 if failures.is_empty() else 1)

func _binder_capture(label: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(artifact_dir.path_join(label + ".png")) == OK, "capture " + label)
