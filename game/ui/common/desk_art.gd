extends RefCounted

## Common paper, brass and cloth on the menu's wooden desk. All drawing is local to
## the supplied rectangle; a map note and a full save sheet use the same fine edge.
const Ink := preload("res://ui/common/new_game_ink.gd")
const Paper := preload("res://ui/common/settings_book_art.gd")
const JADE := Color("26574e")
const BRASS := Color("af8452")
const TEA := Color("735237")
const CARD := Color("f8eaca")


static func leaf(c: Control, rect: Rect2, paper: Color = CARD) -> void:
	if rect.size.x < 24 or rect.size.y < 24:
		return
	Ink.grad(c, rect, paper.lightened(0.16), paper.lerp(Color("dcaf6f"), 0.18), true)
	c.draw_rect(rect, BRASS, false, 1)
	c.draw_rect(rect.grow(-5), Color(TEA, 0.37), false, 1)
	for direction: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var p := rect.get_center() + (rect.size * 0.5 - Vector2(6, 6)) * direction
		Ink.diamond(c, p, 4, BRASS)
		Ink.diamond(c, p, 2, paper)


## Quiet secondary keys on light paper. Preserve natural text widths and the
## button's original focus links, including glyphs added by the controller layer.
static func action(button: Button, accent: bool = false) -> void:
	var tint := JADE if accent else Color("ebd2a4")
	var edge := JADE.darkened(0.3) if accent else BRASS
	var ink := UiPalette.LIGHT_TEXT if accent else UiPalette.INK
	for key: String in ["normal", "pressed", "hover", "hover_pressed", "disabled"]:
		var fill := tint
		if "pressed" in key:
			fill = tint.darkened(0.09)
		elif "hover" in key:
			fill = tint.lightened(0.13)
		var style := Paper.box(fill, edge, 1, 10)
		style.border_width_bottom = 2
		style.content_margin_top = 4
		style.content_margin_bottom = 4
		button.add_theme_stylebox_override(key, style)
		button.add_theme_color_override("font_color" if key == "normal" else "font_" + key + "_color", ink.lerp(fill, 0.42) if key == "disabled" else ink)
	button.add_theme_color_override("font_focus_color", ink)
	Paper.rim(button)
