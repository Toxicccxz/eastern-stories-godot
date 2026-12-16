extends PixelBox

## 金线木牌. The plate is shared by the theme, but a travelling light belongs to one
## button, including across normal / hover / pressed style changes.
const LIGHT := &"_gold_thread_light"
const BRASS := UiPalette.BUTTON_BRASS
const GOLD := UiPalette.BUTTON_GOLD
const SHADE := UiPalette.INK


class Light:
	extends RefCounted
	var value: float = 0.0
	var lit: bool = false
	var tween: Tween

	func follow(button: Button, active: bool) -> void:
		if active == lit:
			return
		lit = active
		if tween != null and tween.is_valid():
			tween.kill()
		var target := 1.0 if lit else 0.0
		var seconds := (0.25 if lit else 0.18) * absf(target - value)
		tween = button.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tween.tween_method(_paint.bind(button), value, target, seconds).set_trans(Tween.TRANS_SINE)

	func _paint(amount: float, button: Button) -> void:
		value = amount
		button.queue_redraw()


static func _light(button: Button) -> float:
	if button == null or not button.is_inside_tree():
		return 0.0
	var active := not button.disabled and (button.has_focus() or button.is_hovered() or button.button_pressed)
	if not active and not button.has_meta(LIGHT):
		return 0.0
	if not button.has_meta(LIGHT):
		button.set_meta(LIGHT, Light.new())
	var light: Light = button.get_meta(LIGHT)
	light.follow(button, active)
	return light.value if not button.disabled else 0.0


func _draw(canvas: RID, rect: Rect2) -> void:
	super._draw(canvas, rect)
	var button := get_current_item_drawn() as Button
	var hot := _light(button)
	var w := roundi(rect.size.x)
	var h := roundi(rect.size.y)
	if w < 34 or h < 21:
		return
	var down := roundi((margins.y - margins.x) * scale)
	var mid := roundi(h * 0.5) - 2 + down
	var rail := BRASS.lerp(GOLD, hot)
	if button != null and button.disabled:
		rail = BRASS.darkened(0.48)
	RenderingServer.canvas_item_add_set_transform(canvas, Transform2D(0, rect.position.round()))
	if hot > 0.0:
		_box(canvas, 4, 3 + down, w - 8, h - 10, Color(UiPalette.BUTTON_WASH, hot * 0.42))
	var top := 2 + down
	var bottom := h - 6 + down
	for y: int in [top, bottom]:
		_box(canvas, 5, y, w - 10, 1, Color(rail, 0.8))
		var inner := y + 3 if y == top else y - 4
		for x: int in [6, w - 17]:
			_box(canvas, x, inner, 11, 1, rail)
			_box(canvas, 6 if x == 6 else w - 7, inner if y == top else inner - 4, 1, 5, rail)
			_box(canvas, 9 if x == 6 else w - 11, inner if y == top else inner - 2, 2, 3, rail)
	for x: int in [9, w - 10]:
		_box(canvas, 2 if x == 9 else w - 3, top + 3, 1, bottom - top - 5, Color(rail, 0.8))
		_gem(canvas, x, mid, 4, SHADE)
		_gem(canvas, x, mid, 3, rail)
		_gem(canvas, x, mid, 1, SHADE.lerp(UiPalette.BUTTON_LIT, hot))
	if button != null and w > 188 and button.alignment == HORIZONTAL_ALIGNMENT_CENTER and not button is OptionButton:
		_flank(canvas, button, w, mid, rail, hot)
	if hot > 0.0:
		var reach := roundi((w * 0.5 - 6) * hot)
		var center := roundi(w * 0.5)
		for y: int in [top, bottom]:
			_box(canvas, center - reach, y, 2 * reach, 1, Color(GOLD, hot))
		if hot < 1.0:
			for direction: int in [-1, 1]:
				_gem(canvas, center + direction * reach, bottom, 2, UiPalette.BUTTON_LIT)
		if hot > 0.86:
			_gem(canvas, center, bottom, 3, rail)
			_gem(canvas, center, bottom, 1, UiPalette.BUTTON_LIT)
	RenderingServer.canvas_item_add_set_transform(canvas, Transform2D.IDENTITY)


## Rules on wide choices stop short of the translated caption and input glyph.
static func _flank(canvas: RID, button: Button, w: int, y: int, rail: Color, hot: float) -> void:
	var font := button.get_theme_font(&"font")
	var px := button.get_theme_font_size(&"font_size")
	var title := button.atr(button.text)
	if title.is_empty() or "\n" in title:
		return
	var span := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var inset := 22
	if button.icon != null:
		var glyph := button.icon.get_width() + button.get_theme_constant(&"h_separation")
		span += glyph
		inset += glyph
	var center := roundi(w * 0.5)
	var gap := ceili(span * 0.5) + 21 + roundi((1.0 - hot) * 12)
	var room := center - gap - inset - 8
	if room < 12:
		return
	for side: int in [-1, 1]:
		var end := center + side * gap
		for i: int in 6:
			var start := roundi(room * i / 6.0)
			var stop := roundi(room * (i + 1) / 6.0)
			var x := end + 8 + start if side > 0 else end - 8 - stop
			_box(canvas, x, y, stop - start, 1, Color(rail, (0.64 - 0.09 * i) * (0.74 + 0.26 * hot)))
		_gem(canvas, end, y, 3, rail)
		_gem(canvas, end, y, 1, SHADE)


static func _box(canvas: RID, x: int, y: int, w: int, h: int, color: Color) -> void:
	RenderingServer.canvas_item_add_rect(canvas, Rect2(x, y, w, h), color)


static func _gem(canvas: RID, x: int, y: int, radius: int, color: Color) -> void:
	for offset: int in range(-radius, radius + 1):
		var half := radius - absi(offset)
		_box(canvas, x - half, y + offset, 2 * half + 1, 1, color)
