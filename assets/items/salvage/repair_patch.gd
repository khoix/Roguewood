extends "res://assets/items/salvage/opening_modification.gd"
## Stitched cloth attachment; visual children only, no host/collision edits.
func _ready() -> void:
	name = "ModificationOverlay"
	_box(Vector3(.075,.080,.014),Vector3(0,.145,.061),Color("245057"))
	for side in [-1,1]:
		for row in 4:
			var at := Vector3(side*.032,.115+row*.020,.071)
			var stitch := _box(Vector3(.012,.004,.004),at,Color("cf8d48"))
			stitch.rotation.z = .65
			var cross := _box(Vector3(.012,.004,.004),at,Color("cf8d48"))
			cross.rotation.z = -.65
	set_active(true,true)
