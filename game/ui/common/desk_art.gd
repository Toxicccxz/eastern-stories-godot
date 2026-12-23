extends RefCounted

## Common paper, brass and cloth on the menu's wooden desk. All drawing is local to
## the supplied rectangle; a map note and a full save sheet use the same fine edge.
const Ink := preload("res://ui/common/new_game_ink.gd")
const Paper := preload("res://ui/common/settings_book_art.gd")
const BROWN := Color("6b4428")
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


## A page's own keys on light paper.
static func action(button: Button, role: BrushLook.Role = BrushLook.Role.SIDE) -> void:
	BrushLook.dress(button, role, true, Vector4(12, 5, 12, 6))
