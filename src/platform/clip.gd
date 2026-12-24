extends Node
## W20-17: copying a run code and pasting one. A browser lets a page near the clipboard
## only inside the tap's own event handler, as with DATA-1's file picker
## (data_files.gd): while a button shows, the page listens for a tap on its rectangle and
## does the work itself; the game's press handler then finds it done. Paste asks the
## clipboard, and where the browser refuses, the browser's own text prompt (the Web
## build has no on-screen keyboard). Elsewhere the system's clipboard.
## The Clubhouse's page and the run's sheet each have one: the page's listener serves
## whichever has its buttons showing.
signal copied(done: bool)
signal pasted(text: String)
var copy_button: Button
var paste_button: Button
var text := "" # what Copy copies
var covered := Callable() # true while something is open over the buttons: the page's listener would not know
static var _on: Node # the one whose buttons the page listens for
static var _sent := ""
static var _callback: JavaScriptObject # kept, or the browser's call finds it freed

static func web() -> bool:
	return OS.has_feature("web")

func copy() -> void:
	if web():
		_setup()
		JavaScriptBridge.eval("if (Date.now() - window.rwClip.at > 2000) window.rwClip.copy();", true)
		return
	DisplayServer.clipboard_set(text)
	copied.emit(true)

func paste() -> void:
	if web():
		_setup()
		JavaScriptBridge.eval("if (Date.now() - window.rwClip.at > 2000) window.rwClip.paste();", true)
		return
	pasted.emit(DisplayServer.clipboard_get())

func _rect(button: Button) -> Array:
	if button == null or not button.is_visible_in_tree() or button.disabled or (covered.is_valid() and covered.call()): return []
	var rect: Rect2 = button.get_viewport().get_final_transform() * button.get_global_rect()
	return [rect.position.x, rect.position.y, rect.end.x, rect.end.y]

func _process(_delta: float) -> void:
	if not web(): return
	var rects := [_rect(copy_button), _rect(paste_button)]
	if rects != [[], []]: _on = self
	elif _on != self: return
	var now := JSON.stringify(rects + [text])
	if now == _sent: return
	_sent = now
	_setup()
	JavaScriptBridge.eval("(function (s) { window.rwClip.copyAt = s[0]; window.rwClip.pasteAt = s[1]; window.rwClip.text = s[2]; })(%s);" % now, true)

static func _setup() -> void:
	if _callback != null: return
	_callback = JavaScriptBridge.create_callback(func(args: Array):
		if not is_instance_valid(_on): return
		if args.size() == 2 and args[0] == "copied": _on.copied.emit(bool(args[1]))
		elif args.size() == 2 and args[1] is String: _on.pasted.emit(args[1]))
	JavaScriptBridge.get_interface("window").set("__roguewoodClip", _callback)
	JavaScriptBridge.eval("""(function () {
		var clip = window.rwClip = { copyAt: [], pasteAt: [], text: '', at: 0 };
		var tell = function (what, value) { window.__roguewoodClip(what, value); };
		// An older browser's way, and Safari's when it refuses the first.
		var byHand = function () {
			var box = document.createElement('textarea');
			box.value = clip.text;
			box.style.cssText = 'position:fixed;left:-1000px;top:0;opacity:0;';
			document.body.appendChild(box);
			box.select();
			var done = false;
			try { done = document.execCommand('copy'); } catch (e) {}
			box.remove();
			tell('copied', done);
		};
		clip.copy = function () {
			clip.at = Date.now();
			if (!navigator.clipboard || !navigator.clipboard.writeText) { byHand(); return; }
			navigator.clipboard.writeText(clip.text).then(function () { tell('copied', true); }, byHand);
		};
		clip.paste = function () {
			clip.at = Date.now();
			var ask = function () { tell('pasted', window.prompt('Paste a run code') || ''); };
			if (!navigator.clipboard || !navigator.clipboard.readText) { ask(); return; }
			navigator.clipboard.readText().then(function (t) { tell('pasted', t); }, ask);
		};
		var canvas = document.querySelector('canvas');
		canvas.addEventListener('pointerup', function (e) {
			var box = canvas.getBoundingClientRect();
			var x = (e.clientX - box.left) * canvas.width / box.width;
			var y = (e.clientY - box.top) * canvas.height / box.height;
			var on = function (r) { return r.length && x >= r[0] && x <= r[2] && y >= r[1] && y <= r[3]; };
			if (on(clip.copyAt)) clip.copy();
			else if (on(clip.pasteAt)) clip.paste();
		}, true);
	})();""", true)
