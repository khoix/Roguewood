extends Node
## DATA-1: saving and opening a player data file. On the Web the browser does it:
## a download, and the page's file picker (an <input type=file> opened from the
## tap). Elsewhere a FileDialog: the system's where it has one, else Godot's own
## (desktop and the journeys).
signal opened(text: String, error: String)
signal saved(where: String, error: String)

var dialog: FileDialog
var _web_callback: JavaScriptObject # kept, or the browser's call finds it freed

static func web() -> bool:
	return OS.has_feature("web")

## Offers `text` as a file named `file_name`.
func save_text(file_name: String, text: String) -> void:
	if web():
		JavaScriptBridge.download_buffer(text.to_utf8_buffer(), file_name, "application/json")
		saved.emit(file_name, "")
		return
	_dialog(FileDialog.FILE_MODE_SAVE_FILE, file_name, func(path: String):
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file == null:
			saved.emit(path, "cannot write there (%s)" % error_string(FileAccess.get_open_error()))
			return
		file.store_string(text)
		file.close()
		saved.emit(path, ""))

## Asks for a file; `opened` carries its text (or an error; "" and "" if cancelled).
## On the Web the picker was opened by the tap itself (see _process); this opens it
## only when the tap did not (a key press), which a browser may refuse.
func open_text() -> void:
	if web():
		_web_setup()
		JavaScriptBridge.eval("if (!(window.rwPicker.opened > Date.now() - 2000)) window.rwPicker.open();", true)
		return
	_dialog(FileDialog.FILE_MODE_OPEN_FILE, "", func(path: String):
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			opened.emit("", "cannot read it (%s)" % error_string(FileAccess.get_open_error()))
			return
		opened.emit(file.get_as_text(), ""))

## The Web's picker. A browser opens a file picker only inside the tap's own event
## handler (Safari strictly; Chrome once the game has handled the tap is too late),
## so the page listens for a tap on `picker_button` itself: while it shows, its
## rectangle is kept in window.rwPicker, and a pointerup inside it opens the picker
## at once. The game's press handler then finds it already open.
var picker_button: Button
var _picker_rect := Rect2()
var _web_ready := false

func _process(_delta: float) -> void:
	if not web(): return
	var rect := Rect2()
	if picker_button != null and picker_button.is_visible_in_tree() and not picker_button.disabled:
		rect = picker_button.get_viewport().get_final_transform() * picker_button.get_global_rect()
	if rect == _picker_rect: return
	_picker_rect = rect
	_web_setup()
	JavaScriptBridge.eval("window.rwPicker.rect = %s;" % ("null" if rect.size == Vector2.ZERO else "[%f, %f, %f, %f]" % [rect.position.x, rect.position.y, rect.end.x, rect.end.y]), true)

func _web_setup() -> void:
	if _web_ready: return
	_web_ready = true
	_web_callback = JavaScriptBridge.create_callback(func(args: Array):
		var value = args[0] if not args.is_empty() else null
		opened.emit(String(value) if value is String else "", "" if value is String or value == null else "unreadable"))
	JavaScriptBridge.get_interface("window").set("__roguewoodFile", _web_callback)
	JavaScriptBridge.eval("""(function () {
		var picker = window.rwPicker = { rect: null, opened: 0 };
		picker.open = function () {
			picker.opened = Date.now();
			var old = document.getElementById('rw-file');
			if (old) old.remove();
			var input = document.createElement('input');
			input.id = 'rw-file';
			input.type = 'file';
			input.accept = '.json,application/json';
			// In the page (Safari ignores a detached input), out of sight.
			input.style.cssText = 'position:fixed;left:-1000px;top:0;opacity:0;';
			document.body.appendChild(input);
			var done = function (value) { input.remove(); window.__roguewoodFile(value); };
			input.addEventListener('change', function () {
				var file = input.files && input.files[0];
				if (!file) { done(null); return; }
				file.text().then(function (t) { done(t); }, function () { done(1); });
			});
			input.addEventListener('cancel', function () { done(null); });
			var active = navigator.userActivation ? navigator.userActivation.isActive : true;
			input.click();
			console.log('ROGUEWOOD_WEB_FILE picker opened (user activation ' + active + ')');
		};
		var canvas = document.querySelector('canvas');
		canvas.addEventListener('pointerup', function (e) {
			var r = picker.rect;
			if (!r) return;
			var box = canvas.getBoundingClientRect();
			var x = (e.clientX - box.left) * canvas.width / box.width;
			var y = (e.clientY - box.top) * canvas.height / box.height;
			if (x >= r[0] && x <= r[2] && y >= r[1] && y <= r[3]) picker.open();
		}, true);
	})();""", true)

func _dialog(mode: FileDialog.FileMode, file_name: String, chosen: Callable) -> void:
	if dialog != null: dialog.queue_free()
	dialog = FileDialog.new()
	dialog.name = "PlayerDataDialog"
	dialog.file_mode = mode
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.filters = PackedStringArray(["*.json ; Roguewood player data"])
	dialog.use_native_dialog = DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE)
	dialog.title = "Export Player Data" if mode == FileDialog.FILE_MODE_SAVE_FILE else "Import Player Data"
	dialog.min_size = Vector2i(360, 420)
	add_child(dialog)
	if not file_name.is_empty(): dialog.current_file = file_name
	dialog.file_selected.connect(func(path: String): chosen.call(path))
	dialog.canceled.connect(func():
		if mode == FileDialog.FILE_MODE_OPEN_FILE: opened.emit("", ""))
	dialog.popup_centered_clamped(Vector2i(640, 520), 0.9)
