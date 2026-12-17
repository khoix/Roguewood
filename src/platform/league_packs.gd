extends ColorRect
## Optional Neon pilot. Keep the saved attempt and Career untouched until
## the pack is present, verified and mounted. No network use in normal builds.
const Ui = preload("res://src/presentation/house_ui_theme.gd")
const MANIFEST := "res://league_previews/neon.json"
const CACHE := "user://packs"
static var source := ""

signal finished(ok: bool)
var _file: String
var _hash: String
var _length: int
var _http := HTTPRequest.new()
var _status := Label.new()
var _retry := Button.new()
var _back := Button.new()

static func needed(league: String) -> bool:
	return league == "neon" and source.is_empty() and FileAccess.file_exists(MANIFEST)

func prepare() -> bool:
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	_hash = info.sha256
	_length = int(info.bytes)
	_file = CACHE.path_join("neon." + _hash + ".pck")
	if FileAccess.file_exists(_file) and _mount("cache"): return true
	_download()
	return await finished

func _ready() -> void:
	color = Color("101921ed")
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Ui.frame("menu", 28, 24))
	center.add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	box.add_theme_constant_override("separation", 16)
	_status.custom_minimum_size.x = 440
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_font_size_override("font_size", 24)
	box.add_child(_status)
	for button in [_retry, _back]:
		button.custom_minimum_size.y = 64
		box.add_child(button)
	_retry.text = "Try Again"
	_retry.pressed.connect(_download)
	_back.text = "Back to Clubhouse"
	_back.pressed.connect(_cancel)
	_http.timeout = 45.0
	_http.download_chunk_size = 256 * 1024
	add_child(_http)
	_http.request_completed.connect(_received)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_cancel()
	elif event.is_action_pressed("ui_focus_next") or event.is_action_pressed("ui_focus_prev"):
		get_viewport().set_input_as_handled()
		(_retry if _retry.visible and _back.has_focus() else _back).grab_focus()

func _cancel() -> void:
	_http.cancel_request()
	finished.emit(false)

func _download() -> void:
	_retry.hide()
	_back.grab_focus()
	_status.text = "Getting Neon League ready"
	_http.body_size_limit = _length
	var base: String = JavaScriptBridge.eval("new URL('.', document.baseURI).href", true)
	if _http.request(base + "packs/" + _file.get_file()) != OK:
		_failed()
	else:
		set_process(true)

func _process(_delta: float) -> void:
	if _length > 0:
		_status.text = "Getting Neon League ready\n%d%%" % clampi(_http.get_downloaded_bytes() * 100 / _length, 0, 100)

func _received(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	set_process(false)
	if result != HTTPRequest.RESULT_SUCCESS or code != 200 or body.size() != _length:
		_failed()
		return
	if DirAccess.make_dir_recursive_absolute(CACHE) != OK:
		_failed("Could not store the artwork.\nCheck your free space.")
		return
	var file := FileAccess.open(_file, FileAccess.WRITE)
	if file == null or not file.store_buffer(body):
		_failed("Could not store the artwork.\nCheck your free space.")
		return
	file.close()
	if not _mount("download"):
		DirAccess.remove_absolute(_file)
		_failed()
		return
	# Only retire old versions after their replacement is usable.
	for name in DirAccess.get_files_at(CACHE):
		if name.begins_with("neon.") and name.ends_with(".pck") and name != _file.get_file():
			DirAccess.remove_absolute(CACHE.path_join(name))
	finished.emit(true)

func _mount(from: String) -> bool:
	if FileAccess.get_sha256(_file) != _hash: return false
	if not ProjectSettings.load_resource_pack(_file, false): return false
	source = from
	return true

func _failed(message := "Neon art unavailable.\nCheck your connection.") -> void:
	set_process(false)
	_status.text = message
	_retry.show()
	_retry.grab_focus()
