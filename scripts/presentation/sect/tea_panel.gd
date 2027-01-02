extends "res://scripts/presentation/sect/panel.gd"
## Who is asked to the table: two of the sect, or nobody, and the master simply
## sits down. Lists every pair with something left to say, and how well they know
## each other.
const Bonds = preload("res://scripts/rules/bonds.gd")
## More pairs than this roll.
const ON_A_PAGE: int = 6

## These two are asked.
signal asked(pair: String)
## Nobody is.
signal alone


func _init(owner_main: Node) -> void:
	super(owner_main)
	title = Text.label("tea_title")
	wide = Vector2(980, 800)


func fill() -> void:
	body.add_child(note(Text.label("tea_text"), Style.palette.muted, 23))
	var open: Array[String] = Bonds.open_pairs(run)
	var column: Container = long_list(body, open.size() > ON_A_PAGE, 12)
	for pair in open:
		var row: HBoxContainer = Style.ui.hbox(20)
		var button: Button = Style.ui.button(names(pair), func() -> void: asked.emit(pair), false)
		button.custom_minimum_size.x = 420
		row.add_child(button)
		var words: Label = note(Text.label("tea_had_%d" % mini(Bonds.had(run, pair), 2)), Style.palette.muted, 22)
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(words)
		column.add_child(row)
	var near: Array = Bonds.pairs(run).filter(func(pair: String) -> bool: return Bonds.close(run, pair))
	if not near.is_empty():
		body.add_child(note(Text.format("tea_close", {"pairs": "; ".join(near.map(names))}), Style.palette.good, 22))
	body.add_child(Style.ui.spacer())
	var last: HBoxContainer = Style.ui.hbox(16)
	last.alignment = BoxContainer.ALIGNMENT_END
	last.add_child(Style.ui.button(Text.label("tea_alone"), func() -> void: alone.emit(), false))
	last.add_child(Style.ui.button(Text.label("close"), close, false))
	body.add_child(last)


static func names(pair: String) -> String:
	var two: Array = Bonds.of(pair).map(func(id: String) -> String: return Catalog.disciple(id).short)
	return Text.format("tea_pair", {"one": two[0], "other": two[1]})
