extends Control
## The right leaf. Its ink is recorded once, only petals move. A missing portrait gives
## its space back to the text, as does a narrow window.
const Ink := preload("res://ui/common/new_game_ink.gd")
const Art := preload("res://ui/common/settings_book_art.gd")
const TINTS := [Color("aba884"), Color("889780"), Color("4b7268"), Color("244845")]

var portrait := TextureRect.new()
var model: ItemModelView
var _item: StringName
var _vignette: Control
var _landscape: Control
var _picture: Control
var _veil: Control
var _petals: Control
var _time: float = 0
var _slide: Tween
var _rest: float


func _init() -> void:
	clip_contents = true
	mouse_filter = MOUSE_FILTER_IGNORE
	_vignette = Art.layer(self, Rect2(0, 0, 252, 80))
	_vignette.clip_contents = true
	# Crop the foothills to the header, keeping the sun round and the pagoda in view.
	_landscape = Art.layer(_vignette, Rect2(0, -10, 389, 201), Art.landscape)
	_landscape.scale = Vector2.ONE * (_vignette.size.x / _landscape.size.x)
	Art.layer(_vignette, Rect2(0, 0, 252, 80), _mist)
	_picture = Art.layer(self, Rect2(0, 0, 304, 450))
	_picture.add_child(portrait)
	portrait.texture_filter = TEXTURE_FILTER_NEAREST
	portrait.mouse_filter = MOUSE_FILTER_IGNORE
	portrait.flip_h = true
	_picture.draw.connect(_shadow)
	_veil = Art.layer(_picture, Rect2(0, 0, 304, 450), _fog)
	_petals = Art.layer(_picture, Rect2(0, 0, 304, 450), _fall)
	visibility_changed.connect(_animate_if_visible)


func illustrate(texture: Texture2D, item: StringName) -> void:
	portrait.texture = texture
	portrait.visible = texture != null
	_item = item
	_picture.queue_redraw()
	_veil.queue_redraw()
	queue_redraw()


func fit() -> float:
	_vignette.position.x = size.x - 252
	_picture.visible = (portrait.texture != null or not _item.is_empty()) and size.x >= 505 and size.y >= 225
	_vignette.visible = not _picture.visible and size.x >= 570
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


func slide() -> void:
	if _slide:
		_slide.kill()
	if _picture.visible and is_visible_in_tree():
		_slide = create_tween().set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		_slide.tween_method(_shift, 98.0, 0.0, 0.48)


func _shift(offset: float) -> void:
	_picture.position.x = _rest + offset


func _animate_if_visible() -> void:
	set_process(_picture.visible and is_visible_in_tree())


func _process(delta: float) -> void:
	_time += delta
	_petals.queue_redraw()


func _draw() -> void:
	var w := int(size.x)
	var h := int(size.y)
	if _picture.visible:
		var center := Vector2(w, _picture.position.y) + Vector2(-162, 141) * _picture.scale
		draw_circle(center, 106 * _picture.scale.x, Color("c55133"))
		for j: int in 10:
			draw_rect(Rect2(center + Vector2(-123 + sin(j * 5) * 60, -71 + j * 15), Vector2(110 + cos(j) * 46, 3)), Color("fae9b547"))
	var noise := FastNoiseLite.new()
	noise.frequency = 0.008
	for k: int in 4:
		noise.seed = 719 + k * 3
		for x: int in range(0, w, 3):
			var s := float(x) / w
			var y := h - 115 + 34 * k + noise.get_noise_1d(x) * 80 + sin(x * 0.021 + k * 3) * 22
			var color: Color = TINTS[k]
			color.a = 0.10
			if _picture.visible:
				y -= s * s * 168 * _picture.scale.y
				color.a = minf(1, 0.12 + s * s * 1.05)
			draw_rect(Rect2(x, y, 3, maxf(0, h - y)), color)
			if k > 1 and x % 9 == 0:
				for m: int in 5:
					draw_rect(Rect2(x - m, y - 13 + 3 * m, 2 * m + 1, 3), color)
		Ink.grad(self, Rect2(0, h - 152 + 39 * k - (80 if _picture.visible else 0), w, 140), Color("ffedc800"), Color("ffedc871"), true)
	if _picture.visible:
		Ink.grad(self, Rect2(0, 0, w - 235 * _picture.scale.x, h), Color("f9ecca"), Color("f9ecca00"))


func _mist(c: Control) -> void:
	Ink.grad(c, Rect2(0, 0, 252, 80), Color("f0deba"), Color("f0deba00"))
	Ink.grad(c, Rect2(0, 10, 252, 70), Color("f3e2bf00"), Color("f3e2bf"), true)


func _shadow() -> void:
	if not _item.is_empty():
		_picture.draw_set_transform(Vector2(146, 329), 0, Vector2(1, 0.15))
		for radius: int in range(10, 101, 10):
			_picture.draw_circle(Vector2.ZERO, radius, Color("1629201a"))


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
