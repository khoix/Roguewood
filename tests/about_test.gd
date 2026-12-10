extends RefCounted
## ABOUT-1: the About page reads WEB-VER's stamp ("<commit>-<UTC yyyymmddhhmmss>",
## tools/web_version.py) and the page's own update note ("old -> new").
const BuildInfo = preload("res://src/platform/build_info.gd")

static func run() -> Array[String]:
	var failures: Array[String] = []
	var parsed := BuildInfo.parse("c34330e-20261210034757")
	if parsed != {"commit": "c34330e", "built": "10 Dec 2026, 03:47 UTC"}:
		failures.append("ABOUT-1: a stamp gives its commit and UTC time (%s)" % str(parsed))
	if BuildInfo.parse("local-20260101000000").get("commit") != "local" or BuildInfo.parse("1a2b3c4-next-20260302120000").get("commit") != "1a2b3c4-next":
		failures.append("ABOUT-1: the commit is everything before the time (an unstamped checkout's 'local' included)")
	for bad in ["", "__RW_BUILD__", "c34330e", "c34330e-2026121003475", "c34330e-20261310034757", "c34330e-2026121003475x"]:
		if not BuildInfo.parse(bad).is_empty(): failures.append("ABOUT-1: '%s' is not a stamp" % bad)
	if BuildInfo.short("c34330e-20261210034757") != "c34330e" or BuildInfo.short("oddity") != "oddity":
		failures.append("ABOUT-1: short() gives the commit, or the text as given")
	BuildInfo.fake = {"stamp": "__RW_BUILD__", "seen": "c1da83f-20261209120000 -> c34330e-20261210034757"}
	if BuildInfo.stamp() != "" or BuildInfo.last_update() != "":
		failures.append("ABOUT-1: an unreplaced placeholder is no stamp, and no update reached it")
	BuildInfo.fake.stamp = "c34330e-20261210034757"
	if BuildInfo.last_update() != "c1da83f → c34330e":
		failures.append("ABOUT-1: an update that reached this build reads as two commits (%s)" % BuildInfo.last_update())
	BuildInfo.fake.stamp = "c1da83f-20261209120000"
	if BuildInfo.last_update() != "":
		failures.append("ABOUT-1: a reload that did not reach this build (a lagging server) is not an update")
	BuildInfo.fake = {"stamp": "x", "seen": "garbled"}
	if BuildInfo.last_update() != "":
		failures.append("ABOUT-1: a note that is not 'old -> new' shows nothing")
	# BETA-1: only a labelled build (the GitHub preview) shows a label by the logo.
	var BetaBadge = load("res://src/presentation/beta_badge.gd")
	var logo := TextureRect.new()
	logo.texture = load("res://assets/brand/logo.png")
	BuildInfo.fake = {"stamp": "x"}
	if BetaBadge.attach(logo) != null or logo.get_child_count() != 0:
		failures.append("BETA-1: a build without a label (production) shows none")
	BuildInfo.fake = {"label": "Beta"}
	var badge = BetaBadge.attach(logo)
	if badge == null or badge.text != "Beta" or badge.get_parent() != logo:
		failures.append("BETA-1: a labelled build puts its label on the logo")
	logo.free()
	BuildInfo.fake = {}
	if not OS.has_feature("web") and (BuildInfo.stamp() != "" or BuildInfo.state() != "unavailable"):
		failures.append("ABOUT-1: a native build is not stamped and does not check")
	return failures
