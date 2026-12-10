extends Label
## BETA-1 (owner, 2026-12-10: "Beta" under the Roguewood title on the GitHub preview,
## "bottom right, near the D"): the build's label (BuildInfo.label()) on a logo,
## its right edge at the lettering's right end and just under it. A child of the logo,
## so it moves and scales with it; absent where the build has no label.
const BuildInfo = preload("res://src/platform/build_info.gd")
const FONT = preload("res://assets/ui/fonts/PixelifySans.ttf")
## Where the lettering ends in assets/brand/logo.png (2172 × 724): right edge, bottom.
const LETTERING_END := Vector2(2150, 521)

## Adds the label to `logo` (a TextureRect keeping its aspect, centred) if the build has one.
static func attach(logo: TextureRect) -> Label:
	var text := BuildInfo.label()
	if text.is_empty() or logo == null or logo.texture == null: return null
	var badge := new()
	badge.name = "BetaBadge"
	badge.text = text
	var bold := FontVariation.new()
	bold.base_font = FONT
	bold.variation_opentype = {"wght": 700}
	badge.add_theme_font_override("font", bold)
	badge.add_theme_color_override("font_color", Color("f4e6cd"))
	badge.add_theme_color_override("font_outline_color", Color("101820"))
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo.add_child(badge)
	logo.resized.connect(badge.place)
	badge.place.call_deferred()
	return badge

## Fits the label to the logo's drawn image: about a third of the lettering's height.
func place() -> void:
	var logo := get_parent() as TextureRect
	if logo == null or logo.texture == null: return
	var image := logo.texture.get_size()
	var scale := minf(logo.size.x / image.x, logo.size.y / image.y)
	if scale <= 0.0: return
	var origin := (logo.size - image * scale) * 0.5
	var font_size := maxi(16, int(round(120.0 * scale)))
	add_theme_font_size_override("font_size", font_size)
	add_theme_constant_override("outline_size", maxi(2, int(round(font_size * 0.2))))
	size = get_combined_minimum_size()
	var corner := origin + LETTERING_END * scale
	position = Vector2(corner.x - size.x, corner.y - font_size * 0.15)
