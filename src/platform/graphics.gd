extends Node
## PERF-1 (owner, 2026-11-21): the Graphics page and what it sets. On an iPhone the
## game sometimes froze for a moment after a release and Safari sometimes lost the
## WebGL context; both point at the phone's GPU. Three settings, saved on the device
## (they must survive the reload after a lost context), each at Normal by default:
## - Resolution: Low draws at no more than 2× the screen's density (the web canvas);
##   Normal is the screen's own density (as before); High adds 2× anti-aliasing to the
##   3D lane.
## - Texture detail: Low draws large art (over 512 px) from a copy at most 512 px on
##   its long side; Normal draws the art as shipped (as before); High draws large art
##   with smoothed mipmaps, so it stays clean when shown small.
## - Performance log: records every frame that takes longer than 150 ms (where the
##   game was, GPU memory) and a lost WebGL context, with a corner readout (the FPS HUD,
##   which its own switch hides); the log can
##   be copied from its page to send.
## At the defaults nothing here runs: no sweep, no readout, nothing changed.
## PERF-2 (the owner's phone log, 2026-11-21: GPU memory climbed from 136 to 385 MB at
## Low before the page reloaded): copies are kept only while something draws them,
## plus the most recent few (RECENT_BYTES), so art that leaves the screen is freed at
## Low as it is at Normal. The log groups a run of long frames at one place into one
## line and notes each frame's CPU time and draw calls (CPU-bound or GPU-bound).
const UiTheme = preload("res://src/presentation/house_ui_theme.gd")
const CrashRecord = preload("res://src/platform/crash_record.gd")
const CrashList = preload("res://src/presentation/crash_list.gd")
const LEVELS := ["low", "normal", "high"]
const DEFAULTS := {"resolution": "normal", "textures": "normal", "perf_log": false, "perf_hud": true}
const LOW_DENSITY := 2.0
const TEXTURE_CAP := 512
const LONG_FRAME_MS := 150.0
const LOG_SIZE := 200
## PERF-2: recently drawn copies kept after nothing draws them (re-copying costs a
## GPU read on the web); older ones are freed with the last node that drew them.
const RECENT_BYTES := 24 * 1048576
const RECENT_COUNT := 96 # atlas copies are small, but are counted too
const SWEEP_PER_FRAME := 40
## PERF-2: a frame's sweep stops once it has spent this long (copies, and art read
## back from disk when a level returns to Normal after Low freed the originals).
const SWEEP_BUDGET_USEC := 8000
const REVISIT_SECONDS := 3.0
const ORIGINAL := &"rw_graphics_original"
const DRAWN_PROPS := ["texture", "identity"]

var settings: Dictionary = DEFAULTS.duplicate()
var save_dir := "user://saves"
var log_entries: Array = [] # {at, ms, where, vram}
var long_frames := 0
var swapped := 0 # textures drawn from a Low or High copy
var crash: Node # CRASH-1: the record that is always on, whether or not the log is
var crash_list: Control
var page: CanvasLayer # the page that is open, or was last: one of `pages`
var pages := {} # ABOUT-2: "graphics", and About's "crash" and "log"
var readout: Label
var resolution_choice: OptionButton
var texture_choice: OptionButton
var log_toggle: CheckButton
var hud_toggle: CheckButton
var log_label: Label
var copy_button: Button
var _on_back: Callable
var _copies := {} # source path (or runtime texture id) -> weak reference to its copy
var _recent: Array = [] # PERF-2: copies kept briefly after use, oldest first
var _recent_bytes := 0
var recent_cap := RECENT_BYTES # tests lower it to see a copy freed
var _made := {} # ids of copies made here, never processed again
var _queue: Array = [] # weak references to nodes still to check
var _held: Array = [] # weak references to every node that can hold art
var _fresh: Array = [] # nodes added since the last frame
var _sampler_names := {} # shader id -> its texture uniforms
var sweep_usec := 0 # the sweep's time this frame (tests hold it to a budget)
var sweep_worst_usec := 0
var _copied_this_frame := false
var _retry := false
var _sweep_at := 0.0
var _last_usec := 0
var _added := 0
var _log_dirty := false
var _log_saved_at := 0.0

func _ready() -> void:
	name = "Graphics"
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--save-dir="): save_dir = arg.trim_prefix("--save-dir=")
	_load()
	get_tree().node_added.connect(_node_added)
	crash = CrashRecord.new()
	crash.save_dir = save_dir
	crash.settings = settings
	add_child(crash)
	_apply_resolution()
	_show_readout()
	_read_context_loss()
	# PERF-3: marks at the start and end of every frame's _process calls, for each
	# long frame's script time (the engine's own monitor is a periodic sample).
	_first = FrameMark.new()
	_first.process_priority = -1000000
	_first.on_start = _frame_started
	_last_mark = FrameMark.new()
	_last_mark.process_priority = 1000000
	# PERF-7: physics steps (scripts and the engine's solve) run before the frame's
	# _process calls: from the first step's scripts to the first _process call.
	_physics_first = PhysicsMark.new()
	_physics_first.process_physics_priority = -1000000
	_physics_first.on_step = _physics_step
	for mark in [_first, _last_mark, _physics_first]:
		mark.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(mark)

## PERF-7 (the owner's log, 2026-12-03: 5 to 9 s stalls just after releasing the
## ball, with 1 to 2 ms of script and under 1 ms of render): physics steps and the
## lane's own 3D view were not measured. A long frame now reports both.
var _physics_first: Node
var _physics_start := 0
var _physics_usec := 0
var _lane_view: Viewport

## The lane's 3D view, rendered apart from the root (the log's "render" is the root's).
func measure_viewport(viewport: Viewport) -> void:
	_lane_view = viewport
	RenderingServer.viewport_set_measure_render_time(viewport.get_viewport_rid(), true)

func _physics_step(usec: int) -> void:
	if _physics_start == 0: _physics_start = usec

func _lane_render() -> float:
	return RenderingServer.viewport_get_measured_render_time_cpu(_lane_view.get_viewport_rid()) if is_instance_valid(_lane_view) else 0.0

class PhysicsMark extends Node:
	var on_step := Callable()
	func _physics_process(_delta: float) -> void:
		on_step.call(Time.get_ticks_usec())

class FrameMark extends Node:
	var stamp := 0
	var previous := 0
	var on_start := Callable()
	func _process(_delta: float) -> void:
		previous = stamp
		stamp = Time.get_ticks_usec()
		if on_start.is_valid(): on_start.call()

## PERF-4 (the owner's log: the hitch at each new aim remained, with little script
## or render time): the game's heavy steps report their time (`span`), and a long
## frame lists its largest, so a phone's log names the step that stalls.
var _spans := {}
var _prev_spans := {}
func span(label: String, start_usec: int) -> void:
	if not bool(settings.perf_log): return
	_spans[label] = int(_spans.get(label, 0)) + Time.get_ticks_usec() - start_usec

func _frame_started() -> void:
	_prev_spans = _spans
	_spans = {}
	_physics_usec = Time.get_ticks_usec() - _physics_start if _physics_start > 0 else 0
	_physics_start = 0

## The previous frame's largest spans, as "name N ms" (at most three).
func _top_spans() -> Array:
	var labels: Array = _prev_spans.keys()
	labels.sort_custom(func(a, b): return int(_prev_spans[a]) > int(_prev_spans[b]))
	return labels.slice(0, 3).filter(func(k): return int(_prev_spans[k]) >= 1000).map(func(k): return "%s %d ms" % [k, roundi(int(_prev_spans[k]) / 1000.0)])

var _first: FrameMark
var _last_mark: FrameMark
var _away := false # PERF-3: the app was in the background; that gap is not a long frame
const AWAY_MS := 10000.0

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		_away = true

# --- Settings ---------------------------------------------------------------

func _path(file: String) -> String:
	return save_dir.path_join(file)

func _load() -> void:
	var text := FileAccess.get_file_as_string(_path("graphics.json"))
	var data = JSON.parse_string(text) if not text.is_empty() else null
	if data is Dictionary:
		for key in DEFAULTS:
			if data.has(key) and typeof(data[key]) == typeof(DEFAULTS[key]): settings[key] = data[key]
	for key in ["resolution", "textures"]:
		if settings[key] not in LEVELS: settings[key] = "normal"
	var log_text_saved := FileAccess.get_file_as_string(_path("perf_log.json"))
	var saved = JSON.parse_string(log_text_saved) if not log_text_saved.is_empty() else null
	if saved is Array:
		log_entries = saved
		for e in log_entries:
			if e is Dictionary: e.erase("tick") # a new session's clock restarts

func _save() -> void:
	DirAccess.make_dir_recursive_absolute(save_dir)
	var file := FileAccess.open(_path("graphics.json"), FileAccess.WRITE)
	if file != null: file.store_string(JSON.stringify(settings))

## Changes one setting, applies it and saves it.
func set_value(key: String, value) -> void:
	if not DEFAULTS.has(key) or typeof(value) != typeof(DEFAULTS[key]): return
	if key in ["resolution", "textures"] and value not in LEVELS: return
	settings[key] = value
	_save()
	match key:
		"resolution": _apply_resolution()
		"textures": _restart_sweep()
		"perf_log":
			_last_usec = 0
			_show_readout()
		"perf_hud": _show_readout()
	_refresh_page()

func level(key: String) -> String:
	return String(settings.get(key, "normal"))

# --- Resolution -------------------------------------------------------------

## The web canvas follows the browser's device pixel ratio; the page's loader script
## (tools/author_loader.py) caps it, before the engine starts, from the saved level.
## High's anti-aliasing is the root viewport's, on every platform.
func _apply_resolution() -> void:
	var lane_aa := Viewport.MSAA_2X if level("resolution") == "high" else Viewport.MSAA_DISABLED
	if get_tree().root.msaa_3d != lane_aa: get_tree().root.msaa_3d = lane_aa
	if not OS.has_feature("web"): return
	var cap := LOW_DENSITY if level("resolution") == "low" else 0.0
	JavaScriptBridge.eval("""(function(){
		try { localStorage.setItem('rw.resolution', '%s'); } catch (e) {}
		if (!window.rwDensity) { // a page without the loader script (author_loader.py)
			var fixed = window.devicePixelRatio || 1;
			window.rwDensity = {real: function () { return fixed; }, cap: 0};
			Object.defineProperty(window, 'devicePixelRatio', {configurable: true, get: function () {
				var r = window.rwDensity.real(), c = window.rwDensity.cap; return c > 0 ? Math.min(r, c) : r; }});
		}
		window.rwDensity.cap = %s;
	})()""" % [level("resolution"), cap], true)

## The canvas's pixel density now (the web), for the page and tests.
func density() -> float:
	if not OS.has_feature("web"): return DisplayServer.screen_get_scale()
	var value = JavaScriptBridge.eval("window.devicePixelRatio || 1", true)
	return float(value) if value != null else 1.0

# --- Texture detail ---------------------------------------------------------

## Only nodes that can draw art are followed: those with a texture property, a
## canvas shader material or a 3D material override.
static func _can_hold_art(node: Node) -> bool:
	return not _texture_props(node).is_empty() or (node is CanvasItem and node.material is ShaderMaterial) \
		or (node is GeometryInstance3D and node.material_override != null)

func _node_added(node: Node) -> void:
	_added += 1
	if level("textures") != "normal" or swapped > 0:
		_fresh.append(node) # checked once it has settled (its art often arrives after it joins)

## On a level change: every node that can hold art, a few a frame.
func _restart_sweep() -> void:
	_copies.clear()
	_recent.clear()
	_recent_bytes = 0
	_held.clear()
	for node in get_tree().root.find_children("*", "", true, false):
		if _can_hold_art(node): _held.append(weakref(node))
	_queue = _held.duplicate()
	_sweep_at = 0.0

## PERF-1b (owner, 2026-11-21: Low or High textures dropped a phone under 20 fps):
## the sweep is incremental and cheap. Art already drawn at the current level is
## skipped without loading anything; only nodes that can hold art are followed; the
## followed list is revisited every few seconds for art changed since.
func _sweep(delta: float) -> void:
	if level("textures") == "normal" and _queue.is_empty() and _fresh.is_empty() and swapped == 0: return
	var start := Time.get_ticks_usec()
	_sweep_at += delta
	if not _fresh.is_empty():
		for node in _fresh:
			if is_instance_valid(node) and _can_hold_art(node):
				_held.append(weakref(node))
				_queue.append(_held.back())
		_fresh.clear()
	if _queue.is_empty() and _sweep_at >= REVISIT_SECONDS:
		_sweep_at = 0.0
		_held = _held.filter(func(ref): return ref.get_ref() != null)
		_queue = _held.duplicate()
		_prune()
	_copied_this_frame = false
	var count := 0
	while not _queue.is_empty() and count < SWEEP_PER_FRAME and Time.get_ticks_usec() - start < SWEEP_BUDGET_USEC:
		var ref: WeakRef = _queue.pop_back()
		var node = ref.get_ref()
		count += 1
		if node == null: continue
		_retry = false
		_treat_node(node)
		if _retry: _queue.push_front(ref) # waits for next frame's copy
	sweep_usec = Time.get_ticks_usec() - start
	sweep_worst_usec = maxi(sweep_worst_usec, sweep_usec)

func _treat_node(node: Node) -> void:
	if pages.values().any(func(sheet): return node == sheet or sheet.is_ancestor_of(node)): return
	for prop in _texture_props(node):
		var current = node.get(prop)
		if not (current is Texture2D): continue
		if _settled(current): continue
		var key: String = String(ORIGINAL) + String(prop)
		# A node remembers its own art (by path, so the full-size texture can be freed)
		# while it draws a copy; art set since (not a copy made here) is the source now.
		var source: Texture2D = _recall(node, key) if _made.has(_id(current)) else current
		if source == null: continue
		var wanted := _for_level(source)
		if wanted != current: node.set(prop, wanted)
		_remember(node, key, source if wanted != source else null)
		if node is CanvasItem:
			var smooth := level("textures") == "high" and wanted != source
			if smooth and not node.has_meta(&"rw_graphics_filter"):
				node.set_meta(&"rw_graphics_filter", node.texture_filter)
				node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			elif not smooth and node.has_meta(&"rw_graphics_filter"):
				node.texture_filter = node.get_meta(&"rw_graphics_filter")
				node.remove_meta(&"rw_graphics_filter")
	var materials: Array = []
	if node is CanvasItem and node.material is ShaderMaterial: materials.append(node.material)
	if node is GeometryInstance3D and node.material_override != null: materials.append(node.material_override)
	for material in materials: _treat_material(material)

static func _texture_props(node: Node) -> Array:
	if node is TextureRect or node is Sprite2D or node is Sprite3D or node is NinePatchRect: return ["texture"]
	if node is TextureButton: return ["texture_normal"]
	if node is Button: return ["icon"]
	# PERF-2: scripted views that draw their own art (portraits, item glyphs) hold it
	# in one of these; drawn from a copy, their full-size sheet can be freed.
	var own: Array = []
	if node.get_script() != null:
		for prop in DRAWN_PROPS:
			if prop in node: own.append(prop)
	return own

func _treat_material(material: Material) -> void:
	var names: Array = []
	if material is ShaderMaterial and material.shader != null:
		var shader_id: int = material.shader.get_instance_id()
		if not _sampler_names.has(shader_id):
			# Read once per shader: only its texture uniforms.
			_sampler_names[shader_id] = material.shader.get_shader_uniform_list().filter(
				func(u): return u.hint_string == "Texture2D" or u.type == TYPE_OBJECT).map(func(u): return u.name)
		names = _sampler_names[shader_id]
	elif material is BaseMaterial3D:
		names.append("albedo_texture")
	for prop in names:
		var current = material.get_shader_parameter(prop) if material is ShaderMaterial else material.get(prop)
		if not (current is Texture2D) or _settled(current): continue
		var key: String = String(ORIGINAL) + String(prop)
		var source: Texture2D = _recall(material, key) if _made.has(_id(current)) else current
		if source == null: continue
		var wanted := _for_level(source)
		if wanted == current: continue
		if material is ShaderMaterial: material.set_shader_parameter(prop, wanted)
		else: material.set(prop, wanted)
		_remember(material, key, source if wanted != source else null)

## The source is kept by its path (a weak reference for art made at runtime), so the
## full-size texture is freed while only the copy is drawn.
static func _remember(holder: Object, key: String, source: Texture2D) -> void:
	if source == null:
		if holder.has_meta(key): holder.remove_meta(key)
	elif not source.resource_path.is_empty() and not source.resource_path.contains("::"):
		holder.set_meta(key, source.resource_path)
	else:
		holder.set_meta(key, weakref(source))

static func _recall(holder: Object, key: String) -> Texture2D:
	if not holder.has_meta(key): return null
	var kept = holder.get_meta(key)
	if kept is String: return load(kept) as Texture2D
	return kept.get_ref() as Texture2D if kept is WeakRef else null

## Art that needs nothing at this level: a copy made for it, or art the level leaves
## as it is (small art, or every texture at Normal). Nothing is loaded to decide.
func _settled(texture: Texture2D) -> bool:
	var made = _made.get(_id(texture))
	if made != null: return made == level("textures")
	if level("textures") == "normal": return true
	return maxi(texture.get_width(), texture.get_height()) <= TEXTURE_CAP and not (texture is AtlasTexture)

static func _id(texture) -> int:
	return texture.get_instance_id() if texture != null else 0

## The texture to draw for `source` at the current level: itself at Normal and for
## small art; otherwise a copy (made once, kept while the level holds).
func _for_level(source: Texture2D) -> Texture2D:
	if source == null or _made.has(_id(source)) or level("textures") == "normal": return source
	if maxi(source.get_width(), source.get_height()) <= TEXTURE_CAP and not (source is AtlasTexture): return source
	var cache_key = source.resource_path if not source.resource_path.is_empty() else _id(source)
	var kept: Texture2D = _copies[cache_key].get_ref() if _copies.has(cache_key) else null
	if kept != null:
		_keep(kept)
		return kept
	var copy: Texture2D = null
	if source is AtlasTexture:
		if source.atlas != null and maxi(source.atlas.get_width(), source.atlas.get_height()) > TEXTURE_CAP:
			var sheet := _for_level(source.atlas)
			if sheet == source.atlas: return source # its sheet waits for a later frame
			copy = _atlas_from(source, sheet)
	else:
		# One new copy a frame (each is a resize); the node is retried next frame.
		if _copied_this_frame:
			_retry = true
			return source
		_copied_this_frame = true
		copy = _image_copy(source)
	if copy == null: copy = source
	_copies[cache_key] = weakref(copy)
	if copy != source:
		_made[_id(copy)] = level("textures")
		swapped += 1
		_keep(copy)
	return copy

## PERF-2: the most recent copies stay for a while after nothing draws them; the rest
## live only as long as a node or material draws them.
func _keep(copy: Texture2D) -> void:
	var at := _recent.find(copy)
	if at >= 0:
		_recent.remove_at(at)
		_recent.append(copy)
		return
	_recent.append(copy)
	_recent_bytes += _bytes(copy)
	_trim_recent()

func _trim_recent() -> void:
	while (_recent_bytes > recent_cap or _recent.size() > RECENT_COUNT) and not _recent.is_empty():
		_recent_bytes -= _bytes(_recent.pop_front())

## Tests lower the cap to see a copy freed with the last node that drew it.
func set_recent_cap(bytes: int) -> void:
	recent_cap = bytes
	_trim_recent()

static func _bytes(texture: Texture2D) -> int:
	return 0 if texture is AtlasTexture else texture.get_width() * texture.get_height() * 4

## PERF-8: the copy drawn at the current level for the art at `path`, while one is
## alive (null at Normal). Item art asks for it first, so a run's cards are dealt
## from their copies and their full-size sheets can be let go.
func copy_for(path: String) -> Texture2D:
	if level("textures") == "normal" or not _copies.has(path): return null
	var kept: Texture2D = _copies[path].get_ref()
	if kept == null or _made.get(_id(kept)) != level("textures"): return null
	_keep(kept)
	return kept

## PERF-8: a copy of `source` for the current level, made now when the art needs one;
## null at Normal, for art the level leaves as it is, or when this frame's copy is
## already made (the caller asks again later). Held item art takes its copy before
## a card is drawn, so the run never holds a full-size sheet at Low.
func copy_of(source: Texture2D) -> Texture2D:
	if source == null or level("textures") == "normal": return null
	var made := _for_level(source)
	return made if made != source else null

## Copies still alive (drawn, or kept as recent), and their size in bytes.
func live_copies() -> Dictionary:
	_prune()
	var bytes := 0
	for ref in _copies.values(): bytes += _bytes(ref.get_ref())
	return {"count": _copies.size(), "bytes": bytes, "recent_bytes": _recent_bytes}

## Forgets copies that were freed (and the ids of copies no longer alive).
func _prune() -> void:
	for key in _copies.keys():
		if _copies[key].get_ref() == null: _copies.erase(key)
	for id in _made.keys():
		if not is_instance_id_valid(id): _made.erase(id)

func _image_copy(source: Texture2D) -> Texture2D:
	var image := source.get_image()
	if image == null or image.is_empty(): return null
	if image.is_compressed() and image.decompress() != OK: return null
	if level("textures") == "low":
		# Halving steps, then one last step: close to a box filter, and far quicker on
		# a phone than one Lanczos pass from the full size.
		var scale := float(TEXTURE_CAP) / maxf(image.get_width(), image.get_height())
		var target := Vector2i(maxi(1, roundi(image.get_width() * scale)), maxi(1, roundi(image.get_height() * scale)))
		while image.get_width() >= target.x * 2 and image.get_height() >= target.y * 2:
			image.resize(image.get_width() / 2, image.get_height() / 2, Image.INTERPOLATE_BILINEAR)
		image.resize(target.x, target.y, Image.INTERPOLATE_BILINEAR)
	else:
		image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

## An atlas region keeps its place in a scaled sheet.
static func _atlas_from(source: AtlasTexture, sheet: Texture2D) -> Texture2D:
	var scale := float(sheet.get_width()) / source.atlas.get_width()
	var copy := AtlasTexture.new()
	copy.atlas = sheet
	copy.region = Rect2(source.region.position * scale, source.region.size * scale)
	copy.margin = Rect2(source.margin.position * scale, source.margin.size * scale)
	copy.filter_clip = source.filter_clip
	return copy

# --- Performance log ----------------------------------------------------------

func _process(delta: float) -> void:
	_sweep(delta)
	if not bool(settings.perf_log):
		_added = 0
		return
	var now := Time.get_ticks_usec()
	var rid := get_tree().root.get_viewport_rid()
	if _last_usec == 0: RenderingServer.viewport_set_measure_render_time(rid, true)
	if _last_usec > 0:
		var ms := (now - _last_usec) / 1000.0
		# PERF-3 (the owner's log: 38 s, 229 s, 2,199 s "frames"): time away from the
		# app is not a frame.
		if ms >= LONG_FRAME_MS and not _away and ms < AWAY_MS:
			var script := (_last_mark.stamp - _first.previous) / 1000.0 if _last_mark.stamp > _first.previous and _first.previous > 0 else 0.0
			_record(ms, "", script, RenderingServer.viewport_get_measured_render_time_cpu(rid), _physics_usec / 1000.0, _lane_render())
	_away = false
	_last_usec = now
	_added = 0
	if readout != null and readout.visible and Engine.get_process_frames() % 15 == 0:
		readout.text = "%d fps · %d Long · %.0f MB" % [Engine.get_frames_per_second(), long_frames, _vram()]
	if _log_dirty and Time.get_ticks_msec() / 1000.0 - _log_saved_at >= 2.0: _save_log()

static func _vram() -> float:
	return Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0

## Where the game is: the screen, and in a match the lab's state and roll.
func where() -> String:
	var shell = get_tree().current_scene
	if shell == null or shell.get("screen") == null:
		shell = null
		for child in get_tree().root.get_children():
			if child.get("screen") != null and "lab" in child: shell = child
	if shell == null: return "start"
	var text := String(shell.screen)
	var lab = shell.get("lab")
	if lab != null and is_instance_valid(lab): text += " · %s · roll %d" % [lab.state, lab.history.size() + 1]
	return text

func _record(ms: float, what: String = "", script: float = 0.0, render: float = 0.0, physics: float = 0.0, lane: float = 0.0) -> void:
	long_frames += 1
	var here := where()
	var now := Time.get_ticks_msec()
	# PERF-3: a long frame's script time (its _process calls, first to last) and the
	# renderer's CPU time. The rest of the frame is input and signal handlers (a button's
	# work), loading, freeing, physics, and waiting on the GPU. (PERF-2's "cpu" was the
	# engine's monitor, a periodic sample, not that frame's.)
	var draws := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var steps := _top_spans()
	var textures := snappedf(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, 0.1)
	var last: Dictionary = log_entries.back() if not log_entries.is_empty() else {}
	# PERF-2: a run of long frames at the same place is one line (count, longest).
	if what.is_empty() and not last.has("what") and last.get("where", "") == here and last.has("tick") and now - int(last.tick) <= 2000:
		last.count = int(last.get("count", 1)) + 1
		last.ms = maxi(int(last.ms), roundi(ms))
		last.script = maxf(float(last.get("script", 0.0)), snappedf(script, 0.1))
		last.render = maxf(float(last.get("render", 0.0)), snappedf(render, 0.1))
		last.physics = maxf(float(last.get("physics", 0.0)), snappedf(physics, 0.1))
		last.lane = maxf(float(last.get("lane", 0.0)), snappedf(lane, 0.1))
		last.draws = maxi(int(last.get("draws", 0)), draws)
		for step in steps:
			if step not in last.get("steps", []): last["steps"] = last.get("steps", []) + [step]
		last.tex = maxf(float(last.get("tex", 0.0)), textures)
		last.vram = maxf(float(last.vram), snappedf(_vram(), 0.1))
		last.tick = now
		last.until = Time.get_datetime_string_from_system(false, true)
		_log_dirty = true
		_refresh_page()
		return
	var entry := {"at": Time.get_datetime_string_from_system(false, true), "ms": roundi(ms), "where": here, "vram": snappedf(_vram(), 0.1), "added": _added,
		"script": snappedf(script, 0.1), "render": snappedf(render, 0.1), "physics": snappedf(physics, 0.1), "lane": snappedf(lane, 0.1), "draws": draws, "count": 1, "tick": now, "steps": steps, "tex": textures}
	if not what.is_empty(): entry.what = what
	log_entries.append(entry)
	while log_entries.size() > LOG_SIZE: log_entries.pop_front()
	_log_dirty = true
	_refresh_page()

func _save_log() -> void:
	_log_dirty = false
	_log_saved_at = Time.get_ticks_msec() / 1000.0
	DirAccess.make_dir_recursive_absolute(save_dir)
	var file := FileAccess.open(_path("perf_log.json"), FileAccess.WRITE)
	if file != null: file.store_string(JSON.stringify(log_entries))

## The loader script notes a lost WebGL context before it reloads; the log records it on
## the next start, with the place the crash record kept (CRASH-1).
func _read_context_loss() -> void:
	if not OS.has_feature("web"): return
	var lost = JavaScriptBridge.eval("(function(){try{var t=localStorage.getItem('rw.contextLost');localStorage.removeItem('rw.contextLost');return t||'';}catch(e){return '';}})()", true)
	if typeof(lost) != TYPE_STRING or lost.is_empty(): return
	var found: Array = crash.entries.filter(func(e): return e.page.get("lost", "") == lost)
	var game: Dictionary = found.back().game if not found.is_empty() else {}
	log_entries.append({"at": lost, "ms": 0, "where": String(game.get("where", "")), "vram": float(game.get("vram", 0.0)), "added": 0, "what": "WebGL context lost. The page reloaded"})
	while log_entries.size() > LOG_SIZE: log_entries.pop_front()
	_save_log()

func log_text() -> String:
	var lines: Array = ["Roguewood performance log · %s · density %.1f · resolution %s · textures %s" % [OS.get_name(), density(), level("resolution"), level("textures")]]
	for e in log_entries:
		var timing := ("%d ms" % e.ms) if int(e.ms) > 0 else "—"
		if int(e.get("count", 1)) > 1: timing = "%d frames to %s, longest %d ms" % [int(e.count), String(e.get("until", "")).get_slice(" ", 1), int(e.ms)] # text-case: not shown (the copied log)
		var cost := ""
		if e.has("script") and int(e.ms) > 0:
			cost = "  script %.0f ms · render %.0f ms" % [float(e.script), float(e.get("render", 0.0))]
			if e.has("physics"): cost += " · physics %.0f ms · lane render %.0f ms" % [float(e.physics), float(e.get("lane", 0.0))]
			cost += " · %d draws" % int(e.get("draws", 0)) # text-case: not shown (the copied log)
			if e.has("tex"): cost += " · tex %.0f MB" % float(e.tex)
			if not e.get("steps", []).is_empty(): cost += " · " + ", ".join(e.steps)
		elif e.has("cpu") and int(e.ms) > 0: # a log saved before PERF-3
			cost = "  cpu %.0f ms · %d draws" % [float(e.cpu), int(e.get("draws", 0))] # text-case: not shown (the copied log)
		lines.append("%s  %s  %s  %.0f MB%s%s" % [e.at, timing, e.where, float(e.vram), cost, ("  " + String(e.what)) if e.has("what") else ""])
	if log_entries.is_empty(): lines.append("No long frames recorded.")
	return "\n".join(lines)

func clear_log() -> void:
	log_entries.clear()
	long_frames = 0
	_save_log()
	_refresh_page()

# --- The page -------------------------------------------------------------------

func is_open() -> bool:
	return page != null and page.visible

## Opens a page over everything: Graphics, or the Crash Record ("crash") or Performance
## Log ("log") from About (ABOUT-2); `on_back` runs when Back closes it.
func open(on_back: Callable = Callable(), which: String = "graphics") -> void:
	_on_back = on_back
	if pages.is_empty(): _build_pages()
	page = pages[which]
	_refresh_page()
	page.show()
	({"graphics": resolution_choice, "crash": crash_list.copy_button, "log": log_toggle}[which] as Control).grab_focus()
	page.get_meta("scroll").scroll_vertical = 0 # a page opens at its top, wherever its first button is

func go_back() -> void:
	if not is_open(): return
	page.hide()
	if _on_back.is_valid(): _on_back.call()

func _input(event: InputEvent) -> void:
	if is_open() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		go_back()

func _build_pages() -> void:
	var box := _sheet("graphics", "Graphics")
	resolution_choice = _choice(box, "Resolution", "GraphicsResolution", "resolution", {
		"low": "Low: At most 2× the screen's pixel density. Lighter on a phone's GPU.",
		"normal": "Normal: The screen's own pixel density.",
		"high": "High: The screen's density, with smoothed edges on the lane (2× anti-aliasing). Heaviest."})
	texture_choice = _choice(box, "Texture Detail", "GraphicsTextures", "textures", {
		"low": "Low: Large art drawn from a smaller copy (512 px). Uses much less GPU memory.",
		"normal": "Normal: The art as made.",
		"high": "High: Large art smoothed when shown small (mipmaps). Uses more GPU memory."})
	_back(box, "GraphicsBack")
	# ABOUT-2 (owner, 2026-12-25): "move the crash record and the performance log from
	# under Graphics to two separate buttons under About."
	box = _sheet("crash", "Crash Record", false) # its count sits beside the heading
	crash_list = CrashList.new()
	crash_list.record = crash
	box.add_child(crash_list)
	_back(box, "CrashRecordBack")
	box = _sheet("log", "Performance Log")
	log_toggle = CheckButton.new()
	log_toggle.name = "GraphicsPerfLog"
	log_toggle.text = "Keep a Log"
	log_toggle.custom_minimum_size = Vector2(0, 56)
	log_toggle.toggled.connect(func(on): set_value("perf_log", on))
	box.add_child(log_toggle)
	box.add_child(_hint("Records every frame over %d ms and any lost WebGL context, with where the game was. Copy the log to send it." % int(LONG_FRAME_MS)))
	# Owner, 2026-12-25: "under Performance Log, provide an option for hiding the FPS HUD."
	hud_toggle = CheckButton.new()
	hud_toggle.name = "PerformanceHud"
	hud_toggle.text = "Show FPS HUD"
	hud_toggle.custom_minimum_size = Vector2(0, 56)
	hud_toggle.toggled.connect(func(on): set_value("perf_hud", on))
	box.add_child(hud_toggle)
	box.add_child(_hint("Frame rate, long frames and GPU memory, in the corner while a log is kept. Hiding it changes nothing in the log."))
	log_label = Label.new()
	log_label.name = "GraphicsLogText"
	log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	log_label.add_theme_font_size_override("font_size", 16)
	box.add_child(log_label)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	copy_button = Button.new()
	copy_button.name = "GraphicsCopyLog"
	copy_button.text = "Copy Log"
	copy_button.custom_minimum_size = Vector2(180, 56)
	copy_button.pressed.connect(func():
		DisplayServer.clipboard_set(log_text())
		copy_button.text = "Copied")
	row.add_child(copy_button)
	var clear := Button.new()
	clear.name = "GraphicsClearLog"
	clear.text = "Clear"
	clear.custom_minimum_size = Vector2(140, 56)
	clear.pressed.connect(clear_log)
	row.add_child(clear)
	_back(box, "PerformanceLogBack")

## A page of this node's: a scrim, and a panel as tall as what it holds, up to the
## screen's height, where it scrolls. Returns the box its rows go in. `titled` is false for
## a page whose rows bring their own heading.
func _sheet(key: String, heading: String, titled: bool = true) -> VBoxContainer:
	var layer := CanvasLayer.new()
	layer.name = heading.replace(" ", "") + "Page"
	layer.layer = 90
	layer.hide()
	pages[key] = layer
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = UiTheme.build()
	layer.add_child(root)
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = UiTheme.SCRIM # UI-35: one scrim behind every overlay
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(event):
		if (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed: go_back.call_deferred())
	root.add_child(dim)
	var panel := PanelContainer.new()
	panel.name = "Panel"
	var frame := UiTheme.frame("menu", 20.0, 18.0)
	panel.add_theme_stylebox_override("panel", frame)
	root.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	panel.add_child(scroll)
	layer.set_meta("scroll", scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 12)
	scroll.add_child(box)
	var place := func():
		var view: Vector2 = root.size
		var width := minf(view.x - 24.0, 640.0)
		var height := minf(box.get_combined_minimum_size().y + frame.get_minimum_size().y, view.y - 100.0)
		panel.position = Vector2((view.x - width) * 0.5, maxf(88.0, (view.y - height) * 0.5))
		panel.size = Vector2(width, height)
	root.resized.connect(place)
	box.minimum_size_changed.connect(place)
	place.call_deferred()
	if not titled: return box
	var title := Label.new()
	title.name = "Title"
	title.text = heading
	title.add_theme_font_size_override("font_size", 30)
	box.add_child(title)
	return box

func _hint(words: String) -> Label:
	var hint := Label.new()
	hint.text = words
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 18)
	hint.add_theme_color_override("font_color", Color("c9d3cf"))
	return hint

func _back(box: VBoxContainer, node_name: String) -> void:
	var button := Button.new()
	button.name = node_name
	button.text = "Back"
	button.custom_minimum_size = Vector2(220, 64)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(go_back)
	box.add_child(button)

## The corner readout (frame rate, long frames, GPU memory): up while the log is on and
## its FPS HUD is not hidden, from the start of a session as from the page's switches.
func _show_readout() -> void:
	var shown := bool(settings.perf_log) and bool(settings.perf_hud)
	if readout == null:
		if not shown: return
		_build_readout()
	readout.visible = shown

func _build_readout() -> void:
	var layer := CanvasLayer.new()
	layer.name = "GraphicsReadout"
	layer.layer = 95
	add_child(layer)
	readout = Label.new()
	readout.name = "PerfReadout"
	# PERF-2b (owner, 2026-11-23: "the top of the game screen is blurred. Can't see
	# the perf stats"): on iOS 26 an installed web app gets a system blur over the
	# status bar and the band below it, which no page setting turns off. The readout
	# sits at the bottom instead. PERF-2c (owner, 2026-11-24: "Just move the perf
	# stats to the bottom right"): the bottom-right corner, kept in from the edges so
	# the screen's rounded corner does not cut it.
	readout.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	readout.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	readout.grow_vertical = Control.GROW_DIRECTION_BEGIN
	readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	readout.offset_right = -28
	readout.offset_left = -28
	readout.offset_bottom = -30
	readout.offset_top = -30
	readout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	readout.add_theme_font_size_override("font_size", 14)
	readout.add_theme_color_override("font_outline_color", Color.BLACK)
	readout.add_theme_constant_override("outline_size", 4)
	layer.add_child(readout)

func _choice(box: VBoxContainer, heading: String, node_name: String, key: String, notes: Dictionary) -> OptionButton:
	var label := Label.new()
	label.text = heading
	label.add_theme_font_size_override("font_size", 22)
	box.add_child(label)
	var choice := OptionButton.new()
	choice.name = node_name
	choice.custom_minimum_size = Vector2(0, 56)
	for item in ["Low", "Normal", "High"]: choice.add_item(item)
	box.add_child(choice)
	var note := Label.new()
	note.name = node_name + "Note"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 18)
	note.add_theme_color_override("font_color", Color("c9d3cf"))
	box.add_child(note)
	choice.set_meta("notes", notes)
	choice.set_meta("note", note)
	choice.item_selected.connect(func(index): set_value(key, LEVELS[index]))
	return choice

func _refresh_page() -> void:
	if pages.is_empty(): return
	for pair in [[resolution_choice, "resolution"], [texture_choice, "textures"]]:
		var choice: OptionButton = pair[0]
		choice.select(LEVELS.find(level(pair[1])))
		choice.get_meta("note").text = choice.get_meta("notes")[level(pair[1])]
	crash_list.refresh()
	log_toggle.set_pressed_no_signal(bool(settings.perf_log))
	hud_toggle.set_pressed_no_signal(bool(settings.perf_hud))
	hud_toggle.disabled = not bool(settings.perf_log)
	copy_button.text = "Copy Log"
	var shown: Array = log_entries.slice(maxi(0, log_entries.size() - 12))
	var lines: Array = []
	for e in shown:
		lines.append("%s  %s  %s" % [String(e.at).substr(11, 8), ("%d ms" % e.ms) if int(e.ms) > 0 else String(e.get("what", "")), e.where])
	log_label.text = ("Last %d of %d:\n" % [shown.size(), log_entries.size()] + "\n".join(lines)) if not lines.is_empty() else "No long frames recorded."
