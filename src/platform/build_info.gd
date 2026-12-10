extends RefCounted
## ABOUT-1 (owner, 2026-12-10: "add a build version check. Also an about page to the
## hamburger menu where I can see version details"): what this build is, and whether
## the server has a newer one.
##
## On the Web the page knows its build (WEB-VER's stamp, `window.rwBuild`, written by
## tools/web_version.py as "<commit>-<UTC yyyymmddhhmmss>"), and the page's
## `rw-version` script (export_presets.cfg) checks version.json: once at launch
## (reloading a stale page by itself) and on `window.rwCheckVersion()`, which only
## reports; `window.rwUpdateNow()` then clears the stored copies and reloads into the
## server's build. Other platforms are not stamped and do not check.
##
## `fake` (tests): {"stamp", "state", "server", "seen"}; `updates` counts update_now().

static var fake := {}
static var updates := 0

static func web() -> bool:
	return OS.has_feature("web")

static func _eval(js: String, fallback: Variant) -> Variant:
	if not web(): return fallback
	var value = JavaScriptBridge.eval(js, true)
	return fallback if value == null else value

## The page's build stamp, or "" where the build is not stamped.
static func stamp() -> String:
	var value := str(fake.get("stamp", "")) if not fake.is_empty() else str(_eval("window.rwBuild||''", ""))
	return "" if value.is_empty() or value.begins_with("_") else value

## {"commit", "built"} from a stamp ("c34330e-20261210034757" gives "c34330e" and
## "10 Dec 2026, 03:47 UTC"); {} for anything else.
static func parse(value: String) -> Dictionary:
	var at := value.rfind("-")
	if at <= 0: return {}
	var when := value.substr(at + 1)
	if when.length() != 14 or not when.is_valid_int(): return {}
	var months := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
	var month := int(when.substr(4, 2))
	if month < 1 or month > 12: return {}
	return {"commit": value.substr(0, at), "built": "%d %s %s, %s:%s UTC" % [int(when.substr(6, 2)), months[month - 1], when.substr(0, 4), when.substr(8, 2), when.substr(10, 2)]}

## The commit alone ("c34330e"), or the stamp as given if it is not one.
static func short(value: String) -> String:
	return str(parse(value).get("commit", value))

static func platform() -> String:
	if not web(): return OS.get_name()
	var installed = _eval("!!((window.matchMedia && window.matchMedia('(display-mode: standalone)').matches) || window.navigator.standalone === true)", false)
	return "Web · installed app" if installed else "Web · browser tab"

## BETA-1 (owner, 2026-12-10): the build's label ("Beta" on the GitHub preview, written
## by `web_post.py --label=Beta`), shown at the logo's bottom right; "" elsewhere.
static func label() -> String:
	if not fake.is_empty(): return str(fake.get("label", ""))
	return str(_eval("window.rwLabel||''", "")).strip_edges()

static func engine() -> String:
	var info := Engine.get_version_info()
	var method := RenderingServer.get_current_rendering_method()
	var names := {"gl_compatibility": "Compatibility", "mobile": "Mobile", "forward_plus": "Forward+"}
	return "Godot %d.%d.%d · %s" % [info.major, info.minor, info.patch, names.get(method, method)]

static func graphics() -> String:
	var name := RenderingServer.get_video_adapter_name().strip_edges()
	return name if not name.is_empty() else "Unknown"

## The last update the page made by itself ("c1da83f → c34330e"), once it reached
## this build (a server whose page lags its version.json leaves a reload that did not);
## else "".
static func last_update() -> String:
	var seen := str(fake.get("seen", "")) if not fake.is_empty() else str(_eval("(function(){try{return localStorage.getItem('rw.staleSeen')||'';}catch(e){return '';}})()", ""))
	var parts := seen.split(" -> ")
	if parts.size() != 2 or parts[1] != stamp(): return ""
	return "%s → %s" % [short(parts[0]), short(parts[1])]

## The version check: "unavailable" (not stamped, or a page from before ABOUT-1),
## "idle", "checking", "latest", "update", "offline" or "updating".
static func state() -> String:
	if not fake.is_empty(): return str(fake.get("state", "unavailable"))
	if stamp().is_empty(): return "unavailable"
	return str(_eval("(window.rwVersion&&window.rwVersion.state)||'unavailable'", "unavailable"))

## The server's build, once a check has read it.
static func server() -> String:
	if not fake.is_empty(): return str(fake.get("server", ""))
	return str(_eval("(window.rwVersion&&window.rwVersion.server)||''", ""))

static func check() -> void:
	if not fake.is_empty():
		fake.state = "checking"
		return
	_eval("window.rwCheckVersion&&window.rwCheckVersion()", null)

static func update_now() -> void:
	updates += 1
	if not fake.is_empty():
		fake.state = "updating"
		return
	_eval("window.rwUpdateNow&&window.rwUpdateNow()", null)
