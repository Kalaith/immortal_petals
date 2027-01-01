extends Control
## Common lettering for the live menu, boot splash and trailer card.
enum Page { MENU, LOADING, TRAILER }
const PAINTING := preload("res://assets/title/frost.png")
const BRUSH := preload("res://assets/fonts/KaushanScript-Regular.ttf")
const HANZI := preload("res://assets/fonts/MaShanZheng-Regular.ttf")
const SERIF := preload("res://assets/fonts/ShipporiMinchoB1-Bold.ttf")
const INK := Color("172638")
const RED := Color("ad2136")
var page: Page = Page.MENU


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func _draw() -> void:
	draw_texture_rect(PAINTING, Rect2(Vector2.ZERO, size), false)
	var menu: bool = page == Page.MENU
	var center := Vector2(399, 280) if menu else Vector2(461, 477)
	var scale_factor: float = 1.0 if menu else 1.26
	draw_set_transform(center, -0.065, Vector2.ONE * scale_factor)
	_line(BRUSH, "Immortal", 144, Vector2(-24, -19), INK)
	_line(BRUSH, "Petals", 157, Vector2(33, 136), RED)
	draw_set_transform(center, 0.0, Vector2.ONE * scale_factor)
	_line(HANZI, "不 朽 花 瓣", 46, Vector2(0, -175), RED)
	for side: int in [-1, 1]:
		draw_line(Vector2(side * 135, -191), Vector2(side * 240, -191), RED, 2, true)
	draw_set_transform(Vector2.ZERO)
	if page == Page.LOADING:
		_line(SERIF, "Loading…", 36, Vector2(center.x, 746), INK)
	_line(SERIF, "WebHatchery", 32 if menu else 48, Vector2(center.x, 971 if menu else 890), INK)


func _line(font: Font, value: String, pixels: int, at: Vector2, color: Color) -> void:
	var width: float = font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x
	draw_string(font, at - Vector2(width * 0.5, 0), value, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, color)
