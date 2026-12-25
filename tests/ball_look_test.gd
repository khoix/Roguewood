extends RefCounted
## BALL-LOOKS (the owner's play note, 2026-12-24: "I see no in-game skin for the Spark
## ball"): every ball in the catalogue wears its own look on the lane. A ball's `in_play`
## slot must be a material: ItemAssets.dress_ball puts it on the ball's own mesh, and a
## scene there (the Spark, Splitter and Ghost Balls had one) left the plain ball showing.
## A League still to come (ContentSet.PENDING) gets its looks with its art, at go-live:
## its balls are checked from the day it leaves that list.
const Assets = preload("res://src/presentation/item_assets.gd")
const ContentSet = preload("res://src/rules/content_set.gd")
const Dressing = preload("res://src/presentation/live_dressing.gd")

static func run() -> Array[String]:
	var failures: Array[String] = []
	var items: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/catalogue.json")).items
	var balls: Array = items.filter(func(item): return item.category == "ball")
	if balls.size() < 24: failures.append("ball looks: only %d balls in the catalogue" % balls.size())
	var waiting: Array = []
	for league in ContentSet.PENDING: waiting.append_array(ContentSet.PENDING[league])
	var worn := {}
	for item in balls.filter(func(i): return i.id not in waiting):
		var body := Node3D.new()
		Dressing.new().dress_ball(body)
		var plain: Material = (body.get_child(0) as MeshInstance3D).material_override
		Assets.dress_ball(body, item.id)
		var look: Material = (body.get_child(0) as MeshInstance3D).material_override
		if look == null or look == plain or body.get_meta("art_item_id", "") != item.id:
			failures.append("%s shows the plain ball on the lane: its in-play slot is not a material (%s)" % [item.id, item.assets.in_play])
		elif worn.has(look):
			failures.append("%s wears %s's look on the lane" % [item.id, worn[look]])
		else:
			worn[look] = item.id
		body.free()
	return failures
