extends Control
## The right leaf. Its ink is recorded once, only petals move. A missing portrait gives
## its space back to the text, as does a narrow window.
const Ink := preload("res://ui/common/new_game_ink.gd")
const Art := preload("res://ui/common/settings_book_art.gd")

var portrait := TextureRect.new()
var model: ItemModelView
var _item: StringName
var _vignette: Control
var _section: CodexContent.Section = CodexContent.Section.LORE
var _picture: Control
var _veil: Control
var _petals: Control
var _time: float = 0
var _rest: float
var unrolled: float = 1.0


func _init() -> void:
	clip_contents = true
	mouse_filter = MOUSE_FILTER_IGNORE
	_picture = Art.layer(self, Rect2(0, 0, 304, 450))
	_picture.add_child(portrait)
	portrait.texture_filter = TEXTURE_FILTER_NEAREST
	portrait.mouse_filter = MOUSE_FILTER_IGNORE
	portrait.flip_h = true
	_picture.draw.connect(_shadow)
	_veil = Art.layer(_picture, Rect2(0, 0, 304, 450), _fog)
	_petals = Art.layer(_picture, Rect2(0, 0, 304, 450), _fall)
	visibility_changed.connect(_animate_if_visible)


func bind_title(title: Label) -> void:
	_vignette = Art.layer(title, Rect2(0, 0, 112, 40), _emblem)


func illustrate(texture: Texture2D, item: StringName, section: CodexContent.Section) -> void:
	_section = section
	_vignette.queue_redraw()
	portrait.texture = texture
	portrait.visible = texture != null
	_item = item
	_picture.queue_redraw()
	_veil.queue_redraw()
	queue_redraw()


func fit() -> float:
	_picture.visible = (portrait.texture != null or not _item.is_empty()) and size.x >= 505 and size.y >= 225
	queue_redraw()
	_animate_if_visible()
	# The 128 × 256 original is drawn at twice this factor. Keep pixels whole.
	var factor := clampf(floorf(minf(size.y / 202.5, size.x / 368.0)) * 0.5, 0.5, 2.0)
	if not _item.is_empty() and _picture.visible and model == null and ItemIcons.drawing():
		model = ItemModelView.new(242)
		_picture.add_child(model)
		Art.place(model, Rect2(25, 74, 242, 242))
	if model != null:
		model.visible = _picture.visible and not _item.is_empty()
		model.show_item(_item if model.visible else &"")
	if not _picture.visible:
		return 0.0
	_picture.scale = Vector2.ONE * factor
	_picture.position = Vector2(size.x - 304 * factor, maxf(0, size.y - 450 * factor) * (1.0 if portrait.visible else 0.5)).round()
	_rest = _picture.position.x
	Art.place(portrait, Rect2(18, 6, 256, 512))
	return 286 * factor


func slide(opening: Tween) -> void:
	if _picture.visible:
		opening.tween_method(_shift, 98.0, 0.0, 0.48).set_trans(Tween.TRANS_QUART)


func finish_slide() -> void:
	_shift(0.0)


func _shift(offset: float) -> void:
	_picture.position.x = _rest + offset


func unfold(progress: float) -> void:
	unrolled = progress
	if _picture.visible:
		queue_redraw()


func _animate_if_visible() -> void:
	set_process(_picture.visible and is_visible_in_tree())


func _process(delta: float) -> void:
	_time += delta
	_petals.queue_redraw()


## A chapter emblem scrolls with the heading. On a long translated title the
## writing takes priority. People and objects have their own full-size pictures.
func place_emblem(title: Label, used: float) -> void:
	_vignette.position = Vector2(title.size.x - _vignette.size.x - 3, (title.size.y - _vignette.size.y) * 0.5).round()
	_vignette.visible = not _picture.visible and _vignette.position.x >= used + 12 and title.size.y >= _vignette.size.y


func _draw() -> void:
	if not _picture.visible:
		return
	# A broken ink ring frames the existing portrait or rotating object.
	var factor := _picture.scale.x
	var centre := Vector2(size.x - 158 * factor, _picture.position.y + (143 if portrait.visible else 196) * factor)
	for band: int in 11:
		var tint := Color("306153", 0.1 + 0.012 * band)
		draw_arc(centre, (109 + band * 1.6) * factor, 1.0 + band * 0.12, 7.0 - band * 0.02, 70, tint, 2.5 * factor, true)
	draw_arc(centre, 130 * factor, 2.4, 6.5, 74, Color("a97947aa"), factor, true)
	for n: int in 5:
		var point := centre + Vector2.from_angle(0.60 + n * 0.15) * (118 + 10 * sin(n * 5.0)) * factor
		draw_circle(point, (1 + n % 3) * factor, Color("6b4a2f79"))
	if unrolled < 1.0:
		_gild(centre, factor)


## Trace the ink ring with two tapering strokes. Keep the original picture visible
## throughout, even when the reader changes their mind halfway through the turn.
func _gild(centre: Vector2, factor: float) -> void:
	var sweep := 1.0 - pow(1.0 - unrolled, 2)
	var fade := 1.0 - smoothstep(0.54, 1.0, unrolled)
	for side: int in 2:
		var start := 0.66 + PI * side
		var end := start + PI * sweep
		for band: int in 5:
			var radius := (107 + band * 4) * factor
			var ink := Color("de8a24") if band != 3 else Color("fff6b3")
			draw_arc(centre, radius, start, lerpf(start, end, 1 - absf(band - 2.0) * 0.07), 42, Color(ink, fade * 0.86), 4 * factor, true)
		for dot: int in 9:
			var angle := end - dot * 0.095 * sweep
			var point := centre + Vector2.from_angle(angle) * (116 + sin(dot * 4.0) * 17) * factor
			Ink.diamond(self, point, (6 - dot * 0.54) * factor, Color("fff4a9", fade))


func _emblem(c: Control) -> void:
	const BROWN := Color("6a4429")
	const BRASS := Color("b9884c")
	const RED := Color("9f3825")
	const WASH := Color("dbbf8e")
	c.draw_set_transform(Vector2(56, 20), 0.0)
	match _section:
		CodexContent.Section.LORE:
			# A stack of thread-bound volumes and a red bookmark.
			for i: int in 3:
				var x := -37.0 + i % 2 * 8
				var y := 8.0 - i * 12
				c.draw_rect(Rect2(x, y, 69, 10), BROWN if i != 1 else RED)
				c.draw_rect(Rect2(x + 7, y + 2, 60, 6), WASH)
				c.draw_line(Vector2(x + 12, y + 5), Vector2(x + 64, y + 5), BRASS)
				c.draw_rect(Rect2(x + 2, y + 3, 3, 4), UiPalette.PAPER)
			c.draw_rect(Rect2(9, -13, 5, 22), RED)
		CodexContent.Section.ARTS:
			c.draw_set_transform(Vector2(54, 20), -0.24)
			c.draw_colored_polygon(PackedVector2Array([Vector2(-19,-5), Vector2(45,-3), Vector2(56,0), Vector2(45,3), Vector2(-19,5)]), BROWN)
			c.draw_line(Vector2(-17,0), Vector2(45,0), WASH)
			c.draw_rect(Rect2(-42,-3,24,6), UiPalette.WOOD_SIDE)
			c.draw_rect(Rect2(-22,-10,5,20), BRASS)
			c.draw_rect(Rect2(-45,-5,6,10), BRASS)
			c.draw_line(Vector2(-43,0), Vector2(-49,10), RED, 2)
			c.draw_line(Vector2(-49,10), Vector2(-33,10), RED, 4)
		CodexContent.Section.FAMILIES:
			# Streamers on a shared beam.
			c.draw_rect(Rect2(-39,-18,78,3), UiPalette.WOOD_SIDE)
			for i: int in 3:
				var x := -25 + i * 25
				var y := 18 if i == 1 else 12
				c.draw_colored_polygon(PackedVector2Array([Vector2(x-10,-15),Vector2(x+10,-15),Vector2(x+10,y),Vector2(x,y-5),Vector2(x-10,y)]), RED if i == 1 else BROWN)
				Ink.diamond(c, Vector2(x,-4), 5, WASH)
		CodexContent.Section.ITEMS:
			c.draw_circle(Vector2(0,5), 13, BROWN)
			c.draw_circle(Vector2(0,-8), 9, BROWN)
			c.draw_rect(Rect2(-5,-20,10,5), BRASS)
			c.draw_line(Vector2(-10,-2), Vector2(17,-2), RED, 3)
			c.draw_line(Vector2(17,-2), Vector2(23,11), RED, 3)
		CodexContent.Section.PEOPLE:
			for i: int in 11:
				var end := Vector2(0,17) + Vector2.UP.rotated(-0.97 + i * 0.194) * 35
				c.draw_line(Vector2(0,17), end, BRASS, 1)
				c.draw_line(Vector2(0,17).lerp(end,0.43), end, BROWN if i % 2 else Color("a47c52"), 6)
			c.draw_circle(Vector2(0,17), 3, RED)
	c.draw_set_transform(Vector2.ZERO)


func _shadow() -> void:
	if not _item.is_empty():
		_picture.draw_set_transform(Vector2(146, 329), 0, Vector2(1, 0.15))
		for radius: int in range(10, 101, 10):
			_picture.draw_circle(Vector2.ZERO, radius, Color("2016101a"))


func _fog(c: Control) -> void:
	if portrait.visible:
		Ink.grad(c, Rect2(-size.x * 2, 347, size.x * 2 + 304, 128), Color("f2e7c500"), Color("f2e7c5ff"), true)


func _fall(c: Control) -> void:
	for i: int in 10:
		var t := fposmod(_time / 6.4 + i * 0.432, 1)
		var x := sin(4 * t + i * 3) * 19 + (1.0 - t) * 38
		var pos := Vector2((37 if i % 2 else 255) + x, t * c.size.y)
		var color := Color("d8603c") if i % 3 else Color("f6be59")
		color.a = sin(t * PI) * 0.92
		c.draw_set_transform(pos, sin(13 * t + i * 5), Vector2.ONE)
		c.draw_rect(Rect2(-4, -1, 9, 3), color)
		c.draw_rect(Rect2(-2, -3, 5, 2), color)
