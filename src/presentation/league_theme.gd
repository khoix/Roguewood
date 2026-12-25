extends Node
## E22-L01: binds a League's theme (E22-L01-ART, assets/leagues/<league>/manifest.json)
## to the live lab. Cosmetic only: no collision, physics, input or scoring.
## - The Division's environment scene sits at the lane world's origin, a child of the
##   lab viewport, replaced when the stage changes. Division 8's boss match, the
##   Championship, has its own stage (the manifest's `championship` entry).
## - The match's lane condition picks the lane surface material; the lane's physics
##   material and geometry are untouched.
## - The League's music loops on the Master bus, quietly, for the whole attempt.
const Soundtrack = preload("res://src/presentation/soundtrack.gd")
const MANIFESTS := {"league.house": "res://assets/leagues/house/manifest.json", "league.neon": "res://assets/leagues/neon/manifest.json",
	"league.salvage": "res://assets/leagues/salvage/manifest.json", # E22-L03
	"league.royal": "res://assets/leagues/royal/manifest.json", # Wave 18: Royal's rooms (Nano)
	"league.spectral": "res://assets/leagues/spectral/manifest.json", # E22-L05: Spectral's rooms (Nano)
	"league.foundry": "res://assets/leagues/foundry/manifest.json", # E22-L06 (W20-12): Foundry's rooms (Nano)
	"league.nature": "res://assets/leagues/nature/manifest.json"} # E22-L07 (W21-15): Nature's rooms (Nano)
## Test fixture Leagues that wear a real League's theme (Royal's C29 fixture,
## Spectral's C34 fixture from E22-L05, Foundry's C41 fixture from E22-L06 and Nature's C49
## fixture from E22-L07).
const FIXTURE_THEMES := {"league.royal_c29": "league.royal", "league.spectral_c34": "league.spectral", "league.foundry_c41": "league.foundry", "league.nature_c49": "league.nature"}
const MUSIC_DB := -18.0
## E18-C29: lane finishes drawn in code for conditions a League's theme may not dress
## yet (Royal's, before its theme). A theme's own finish for the condition wins.
const CODE_FINISHES := {"lane_condition.inlay": "res://assets/leagues/royal/lane_visual.lane_condition.inlay.tres",
	"lane_condition.crowned": "res://assets/leagues/royal/lane_visual.lane_condition.crowned.tres",
	# E18-C34: Spectral's, before its theme.
	"lane_condition.mirror": "res://assets/leagues/spectral/lane_visual.lane_condition.mirror.tres",
	"lane_condition.ghost_line": "res://assets/leagues/spectral/lane_visual.lane_condition.ghost_line.tres",
	# E18-C41: Foundry's, before its theme.
	"lane_condition.rolling_mill": "res://assets/leagues/foundry/lane_visual.lane_condition.rolling_mill.tres",
	"lane_condition.slag_heap": "res://assets/leagues/foundry/lane_visual.lane_condition.slag_heap.tres",
	# E18-C49: Nature's, before its theme.
	"lane_condition.thorns": "res://assets/leagues/nature/lane_visual.lane_condition.thorns.tres",
	"lane_condition.wind": "res://assets/leagues/nature/lane_visual.lane_condition.wind.tres",
	"lane_condition.moss": "res://assets/leagues/nature/lane_visual.lane_condition.moss.tres"}

var manifest: Dictionary = {}
var stage_id := "" # the environment id on show
var environment: Node3D
var music: AudioStreamPlayer
var track := "" # MUSIC-2: a Soundtrack track played instead of the League's (a puzzle's)
var _championship := false # the stage on show is the Championship (its own track)

## A theme for the League, or null when it has none.
static func for_league(league_id: String) -> Node:
	league_id = FIXTURE_THEMES.get(league_id, league_id)
	if not MANIFESTS.has(league_id) or not FileAccess.file_exists(MANIFESTS[league_id]):
		return null
	var theme = load("res://src/presentation/league_theme.gd").new()
	theme.name = "LeagueTheme"
	theme.manifest = JSON.parse_string(FileAccess.get_file_as_string(MANIFESTS[league_id]))
	return theme

func _asset(id: String) -> String:
	return manifest.get("assets", {}).get(id, "")

## UI-20: the celebration variants the manifest lists for an event (resource paths).
## `boss_defeated` maps each rival id to its two. Empty until Codex's UI-A9 lands.
func celebrations(event: String, rival_id: String = "") -> Array:
	return celebrations_in(manifest, event, rival_id)

static func celebrations_in(data: Dictionary, event: String, rival_id: String = "") -> Array:
	var entry = data.get("celebrations", {}).get(event, [])
	if event == "boss_defeated":
		entry = entry.get(rival_id, []) if entry is Dictionary else []
	return (entry as Array).filter(func(p): return p is String and not String(p).is_empty()) if entry is Array else []

## UI-20: the event's sting (a list gives one per variant; any one is picked).
func celebration_sound(event: String, rng: RandomNumberGenerator = null) -> AudioStream:
	var entry = manifest.get("celebration_sounds", {}).get(event, "")
	if entry is Array:
		if entry.is_empty(): return null
		entry = entry[rng.randi_range(0, entry.size() - 1) if rng != null else 0]
	return load(entry) if entry is String and not entry.is_empty() and ResourceLoader.exists(entry) else null

## UI-20: what a League's set lacks once its theme says it is complete
## (`celebrations_complete`): at least 5 strikes and 5 spares, exactly 2 per rival.
static func celebration_gaps(data: Dictionary, rival_ids: Array) -> Array[String]:
	var gaps: Array[String] = []
	if not bool(data.get("celebrations_complete", false)): return gaps
	for event in ["strike", "spare"]:
		var list := celebrations_in(data, event)
		if list.size() < 5: gaps.append("%s: %d of at least 5 %s celebrations" % [data.get("league_id", "?"), list.size(), event])
		for path in list:
			if not ResourceLoader.exists(path): gaps.append("missing celebration " + path)
	for rival in rival_ids:
		var list := celebrations_in(data, "boss_defeated", rival)
		if list.size() != 2: gaps.append("%s: %d of 2 boss celebrations for %s" % [data.get("league_id", "?"), list.size(), rival])
		for path in list:
			if not ResourceLoader.exists(path): gaps.append("missing celebration " + path)
	return gaps

## The stage for a Division; `championship` selects the Championship entry.
func stage(division: int, championship: bool) -> Dictionary:
	for s in manifest.get("stages", []):
		if int(s.division) == division and bool(s.championship) == championship:
			return s
	return {}

## Shows the stage's environment in the viewport (once per stage change).
func show_stage(viewport: SubViewport, division: int, championship: bool) -> void:
	var s := stage(division, championship)
	if s.is_empty() or s.environment_id == stage_id:
		return
	if environment != null:
		environment.get_parent().remove_child(environment)
		environment.queue_free()
		environment = null
	var scene: PackedScene = load(_asset(s.environment_id))
	if scene == null:
		push_warning("League theme: missing environment " + s.environment_id)
		return
	_championship = championship
	_retune()
	environment = scene.instantiate()
	environment.name = "LeagueEnvironment"
	environment.set_meta("environment_id", s.environment_id)
	viewport.add_child(environment)
	stage_id = s.environment_id

## Applies the lane condition's surface material to the lane's cosmetic mesh.
func dress_lane(lane_world: Node3D, condition: String) -> String:
	_dress_pin_deck(lane_world)
	var visual := ""
	for l in manifest.get("lanes", []):
		if l.condition_id == condition:
			visual = l.visual_id
	if visual.is_empty():
		return dress_code_finish(lane_world, condition)
	return _apply(lane_world, load(_asset(visual)), visual)

## The code-drawn finish for a condition no theme dresses (E18-C29), or "" for none.
static func dress_code_finish(lane_world: Node3D, condition: String) -> String:
	if not CODE_FINISHES.has(condition):
		return ""
	return _apply(lane_world, load(CODE_FINISHES[condition]), "lane_visual." + condition)

## E18-C34: the Ghost Line's previous line on a lane its finish dresses (a copy of the
## finish per lane, sharing its shader, so no shader is compiled again). True when shown.
static func show_ghost_path(lane_world: Node3D, path: Array) -> bool:
	var body := lane_world.get_node_or_null("Lane")
	if body == null or path.size() < 2:
		return false
	var shown := false
	for child in body.get_children():
		if child is MeshInstance3D and child.material_override is ShaderMaterial and String(child.get_meta("lane_visual", "")) == "lane_visual.lane_condition.ghost_line":
			var material: ShaderMaterial = child.material_override.duplicate()
			var xs := PackedFloat32Array(path.slice(0, 26))
			material.set_shader_parameter("ghost_x", xs)
			material.set_shader_parameter("ghost_count", xs.size())
			child.material_override = material
			shown = true
	return shown

## E18-C41: the Slag Heap's lumps this match on a lane its finish dresses (a copy of the
## finish per lane, sharing its shader). True when shown.
static func show_slag(lane_world: Node3D, lumps: Array) -> bool:
	var body := lane_world.get_node_or_null("Lane")
	if body == null or lumps.is_empty():
		return false
	var shown := false
	for child in body.get_children():
		if child is MeshInstance3D and child.material_override is ShaderMaterial and String(child.get_meta("lane_visual", "")) == "lane_visual.lane_condition.slag_heap":
			var material: ShaderMaterial = child.material_override.duplicate()
			var xs := PackedFloat32Array()
			var fs := PackedFloat32Array()
			for lump in lumps.slice(0, 3):
				xs.append(float(lump.x))
				fs.append(float(lump.f))
			material.set_shader_parameter("slag_x", xs)
			material.set_shader_parameter("slag_f", fs)
			material.set_shader_parameter("slag_count", xs.size())
			child.material_override = material
			shown = true
	return shown

## G13: the Mirror Line's crossing flash, a silver light from the line that fades in
## half a second, on a copy of the finish for this lane (sharing its shader). Reduced
## (Reduced Motion or Reduced Flash): a soft glow that rises and fades over a second.
## The copy is returned (null when the lane wears no Mirror Line finish).
static func flash_mirror(lane_world: Node3D, reduced: bool = false) -> ShaderMaterial:
	var body := lane_world.get_node_or_null("Lane")
	if body == null:
		return null
	var material: ShaderMaterial
	for child in body.get_children():
		if child is MeshInstance3D and child.material_override is ShaderMaterial and String(child.get_meta("lane_visual", "")) == "lane_visual.lane_condition.mirror":
			if material == null:
				material = child.material_override.duplicate()
			child.material_override = material
	if material == null:
		return null
	var set_flash := func(v: float) -> void: material.set_shader_parameter("mirror_flash", v)
	var tween := lane_world.create_tween()
	if reduced:
		tween.tween_method(set_flash, 0.0, 0.3, 0.25)
		tween.tween_method(set_flash, 0.3, 0.0, 0.9)
	else:
		set_flash.call(1.0)
		tween.tween_method(set_flash, 1.0, 0.0, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	return material

static func _apply(lane_world: Node3D, material: Material, visual: String) -> String:
	var body := lane_world.get_node_or_null("Lane")
	if material == null or body == null:
		return ""
	for child in body.get_children():
		if child is MeshInstance3D and child.mesh is BoxMesh and child.mesh.size.z > 0.2:
			child.material_override = material
			child.set_meta("lane_visual", visual)
	return visual

## UI-A6: each League manifest names its static pin-deck finish. Only the
## pre-existing visible meshes change; the bodies/shapes/materials stay intact.
func _dress_pin_deck(lane_world: Node3D) -> void:
	var path: String = manifest.get("pin_deck", "")
	if path.is_empty(): return
	var finish := load(path) as Material
	if finish == null: return
	for wall in lane_world.get_children():
		if not wall is StaticBody3D: continue
		if not (String(wall.name).begins_with("Kickback") or wall.name == "Cushion"): continue
		for child in wall.get_children():
			if child is MeshInstance3D:
				child.material_override = finish
				child.set_meta("pin_deck", path)
				# Preserve the existing Neon art journey contract.
				if manifest.get("league_id", "") == "league.neon": child.set_meta("neon_pin_deck", true)

## The League's own backdrop for the space beside the lane (E22-L02), or null when
## it keeps the House sky. The node has a `reduced` property, as the House one has.
func flank() -> Control:
	var id: String = manifest.get("flank", {}).get("normal", "")
	if id.is_empty():
		return null
	var scene: PackedScene = load(_asset(id))
	if scene == null:
		push_warning("League theme: missing flank backdrop " + id)
		return null
	var node: Control = scene.instantiate()
	node.set_meta("backdrop_id", id)
	return node

## Starts the League's music loop (once).
func play_music() -> void:
	if music != null:
		return
	var stream: AudioStream = _track()
	if stream == null:
		return
	music = AudioStreamPlayer.new()
	music.name = "LeagueMusic"
	music.stream = stream
	music.volume_db = MUSIC_DB
	add_child(music)
	music.play()

## MUSIC-2: the Soundtrack track this run plays: its own when the content names one
## (a puzzle borrows the House theme, never its music), else its League's.
func track_key() -> String:
	return track if not track.is_empty() else String(manifest.get("league_id", ""))

## The track for the stage on show: the owner's soundtrack first (the Championship
## has its own), else the theme's own loop.
func _track() -> AudioStream:
	if _championship and Soundtrack.has("championship"):
		return Soundtrack.stream("championship")
	var key := track_key()
	if Soundtrack.TRACKS.has(key):
		# MUSIC-LOAD: on the Web a League's track may not be fetched yet: silence until
		# it arrives (track_arrived), never the theme's own loop (not in the Web pack).
		return Soundtrack.stream(key)
	return load(_asset(manifest.get("music", {}).get("asset_id", "")))

## MUSIC-LOAD: a fetched track arrived; starts the music, or swaps it in (the
## Championship's). True when it started the music.
func track_arrived() -> bool:
	if music == null:
		play_music()
		return music != null
	_retune()
	return false

## A stage change (into or out of the Championship) swaps the playing track.
func _retune() -> void:
	if music == null: return
	var want := _track()
	if want != null and want != music.stream:
		music.stream = want
		music.play()

## Stops the loop and lets go of its stream when the lab closes. A test that quits
## while the loop plays stops it first and waits a few frames, or the audio thread
## still holds the playback at exit (Codex's E22-L01-ART inspector does the same).
func _exit_tree() -> void:
	if music != null:
		music.stop()
		music.stream = null
