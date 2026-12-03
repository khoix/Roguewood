extends RefCounted
## UI-57: an item's rules read as parts (RulesText): a heading, the effect with its
## amounts coloured, a tradeoff box, a modification box and notes. The plain text
## is kept as it was composed.
const RulesText = preload("res://src/presentation/rules_text.gd")
const ScoreLog = preload("res://src/rules/score_log.gd")
const ContentSet = preload("res://src/rules/content_set.gd")

static func run() -> Array[String]:
	var failures: Array[String] = []
	var view := RulesText.new()
	var plain := "The 5-pin: Tin Pin\n+5 Value; ×1.5 Mult while standing, +$1 per 3 pins\nTradeoff: Pays nothing under Frugal House.\nSpread: +10 Value to its pin and a neighbour\nSpread reaches the 9-pin."
	view.text = plain
	_expect(view.text == plain, "the plain text is kept", failures)
	var kinds: Array = view.blocks().map(func(b): return b.kind)
	_expect(kinds == ["heading", "effect", "tradeoff", "mod", "note"], "the text reads as heading, effect, tradeoff, modification and note (%s)" % str(kinds), failures)
	var heading: Dictionary = view.blocks()[0]
	_expect(heading.label == "The 5-pin" and heading.body == "Tin Pin", "the heading names the place and the item", failures)
	var mod: Dictionary = view.blocks()[3]
	_expect(mod.label == "Spread" and mod.body.begins_with("+10 Value"), "the modification is named", failures)
	var bb := view.highlight("+5 Value; ×1.5 Mult, +$1 and 2× Mult")
	_expect(bb.contains("[color=#%s]+5 Value[/color]" % RulesText.VALUE.to_html(false)) and bb.contains("[color=#%s]×1.5 Mult[/color]" % RulesText.MULT.to_html(false))
		and bb.contains("[color=#%s]+$1[/color]" % RulesText.MONEY.to_html(false)) and bb.contains("[color=#%s]2× Mult[/color]" % RulesText.MULT.to_html(false)),
		"Value, Mult and money are coloured: " + bb, failures)
	_expect(view.highlight("a [bracket]") == "a [lb]bracket]", "BBCode in the text is escaped", failures)
	_expect(view.get_children().map(func(c): return String(c.name)) == ["Place", "Name", "Rule", "Effect", "Tradeoff", "Modification", "Note"],
		"the view builds its parts: %s" % str(view.get_children().map(func(c): return String(c.name))), failures)
	view.text = "Ball · Rare\n+2 Mult"
	_expect(view.blocks().map(func(b): return b.kind) == ["meta", "effect"], "an inspected card's kind and rarity read as a meta line", failures)
	# UI-60: an effect joined by " · " is the effect, not a meta line, and takes its own size.
	view.text = "+10 Value when down · +$1 if standing\nTradeoff: Fragile."
	_expect(view.blocks().map(func(b): return b.kind) == ["effect", "tradeoff"], "an effect with \" · \" is no meta line: %s" % str(view.blocks().map(func(b): return b.kind)), failures)
	view.effect_font_size = 28
	var effect_label: RichTextLabel = view.get_children().filter(func(c): return c.name == "Effect").front()
	_expect(effect_label.get_theme_font_size("normal_font_size") == 28, "the effect line takes effect_font_size", failures)
	var glass: Dictionary = ContentSet.load_set("house").catalogue.items.filter(func(i): return i.id == "pin.glass").front()
	_expect(ScoreLog.item_text(glass) == "+30 Value when down", "Glass Pin's transform adds no second \"when down\": %s" % ScoreLog.item_text(glass), failures)
	view.text = "Items pay no money this match: match pay and interest still come."
	_expect(view.blocks().map(func(b): return b.kind) == ["effect"], "a sentence with a colon stays one effect", failures)
	view.free()
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(label)
