class_name BattleHudPaint
extends Control

## 战斗界面重做: what every part of the fight's interface (BattleHud) draws with — its
## colours (battle_stage.json `hud`), a move's tile, a seal, a medal, a diamond, and a brush
## stroke whose hairs are made once and cut by share (a bar that shortens keeps its hairs).
## Every part is laid out on the design canvas (CANVAS) and scaled as one.

const L := HORIZONTAL_ALIGNMENT_LEFT
const M := HORIZONTAL_ALIGNMENT_CENTER
const R := HORIZONTAL_ALIGNMENT_RIGHT
const CANVAS := Vector2(1280.0, 720.0)
## A 绝招's and a 运功's place among the tags' colours (battle_stage.json hud.tags).
## The order a school's moves stand in, and so their keys: each tag beats the next.
const TAGS: Array[StringName] = [CombatMoveTags.QUICK, CombatMoveTags.HEAVY, CombatMoveTags.GUARD, CombatMoveTags.FEINT, CombatMoveTags.NONE]
const PERFORM: StringName = &"perform"
const EXERT: StringName = &"exert"
const INK := UiPalette.STROKE_DEEP
const THIN := Color("8c6a4c")
const LIGHT := Color("fff6de")
const PAPER := Color("efe2c2")
const PAPER_EDGE := Color("b99f73")
const BLACK := Color("0d0a0a")
const GOLD := Color("d9a441")
const GOLD_PALE := Color("f6dc8f")
const RED := Color("d43a1f")
const FEAR := Color("3b4654")
const INKED := Color(0.055, 0.04, 0.035, 0.94)
const WELL := Color("33221a")
## A move's tile and a bare one (a 绝招's, a 运功's).
const CW: float = 72.0
const CH: float = 104.0
const BW: float = 60.0
const BH: float = 72.0
## The margins inside a worded button's stroke.
const BUTTON_PAD := Vector4(10, 4, 10, 5)

static var _bright: Dictionary[StringName, Color] = {}
static var _deep: Dictionary[StringName, Color] = {}
static var _soft: GradientTexture2D

var pf: Font
var bf: Font
var ci: RID
## What everything is drawn on: the part's own canvas, or where stand() puts it.
var base := Transform2D.IDENTITY
var _strokes: Dictionary[String, Stroke] = {}
var _rules: Dictionary[Array, Array] = {}
var _shapes: Dictionary[String, PackedVector2Array] = {}
var _signs: Dictionary[String, Texture2D] = {}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	pf = GameTheme.pixel_font()
	bf = GameTheme.brush_font()


static func look() -> Dictionary:
	return BattleArena.data().get("hud", {})


## What is drawn after it stands on `to`: a sheet drawn in the viewport's pixels puts the
## canvas's place and scale here for the helpers below. stand() alone: the part's own again.
func stand(to: Transform2D = Transform2D.IDENTITY) -> void:
	base = to
	draw_set_transform_matrix(base)


func _lay_at(at: Vector2, turn: float, grow: Vector2) -> void:
	draw_set_transform_matrix(base * Transform2D(turn, grow, 0.0, at))


static func _read_tags() -> void:
	var tags: Dictionary = look().get("tags", {})
	for key: String in tags:
		var pair: Array = tags[key]
		var tag := StringName("" if key == "none" else key)
		_bright[tag] = Color(String(pair[0]))
		_deep[tag] = Color(String(pair[1]))
	if not _bright.has(&""):
		_bright[&""] = Color("8a7f72")
		_deep[&""] = Color("26211d")


## A tag's bright colour (a tile's rim, a seal) and its deep one (a tile's ground); a tag the
## data does not name takes 平's.
static func bright(tag: StringName) -> Color:
	if _bright.is_empty():
		_read_tags()
	return _bright.get(tag, _bright[&""])


static func deep(tag: StringName) -> Color:
	if _deep.is_empty():
		_read_tags()
	return _deep.get(tag, _deep[&""])


static func bar_colour(key: String) -> Color:
	return Color(String((look().get("bars", {}) as Dictionary).get(key, "cf4a2e")))


## One of the interface's times, in seconds (the data holds milliseconds).
static func seconds(key: String, otherwise_ms: float) -> float:
	return float(look().get(key, otherwise_ms)) / 1000.0


## Whether a tag is shown as its one character (the languages written in them) or as its small
## sign (计划十二 5).
static func worded() -> bool:
	var locale: String = TranslationServer.get_locale()
	return MessageGrammar.shows_chinese() or locale.begins_with("ja") or locale.begins_with("ko")


## A struck one's sideways jolt, `since` seconds after the blow, `reach` px at its widest; none
## with the setting 受击闪红与震动 off (the 气 still falls: that is what happened, not a flourish).
static func jolt_of(since: float, reach: float) -> float:
	return sin(since * 70.0) * reach * exp(-since * 9.0) if since < 0.6 and BattlePace.hit_flash else 0.0


## Whether a struck one's face still reddens, `since` seconds after the blow (the same setting).
static func reddens(since: float) -> bool:
	return since < 0.3 and BattlePace.hit_flash


## A part's hover, in lines (FocusTip.hover()); none at all for a part that says nothing — the
## engine asks even then, and an empty plaque would follow the pointer.
## A button with words on it (了结 / 放过, 逃跑 / 投降): a stroke of the same ink, a choice that
## stays in paper with ink on it. `accent` tints the words of what is no plain order.
static func dress_plain(button: Button, accent: Color = UiPalette.BUTTON_BRASS) -> void:
	BrushLook.dress(button, BrushLook.Role.TOGGLE if button.toggle_mode else BrushLook.Role.SIDE, false, BUTTON_PAD)
	for state: String in BrushLook.STATES:
		var box: BrushBox = button.get_theme_stylebox(state).duplicate()
		if not box.chosen and state != "disabled":
			box.tint = INK.lightened(0.14) if state == "hover" else (UiPalette.LACQUER if box.held else INK)
		button.add_theme_stylebox_override(state, box)
	if accent == UiPalette.BUTTON_BRASS:
		return
	var words: Color = UiPalette.BONE.lerp(accent.lightened(0.35), 0.7)
	button.add_theme_color_override("font_color", words)
	for state: String in ["font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, words.lightened(0.2))


## The point `rise` of the scene's units over the feet of `id`'s figure on `view`, in `on`'s own space
## (null: not to be seen): what hangs over a head hangs here. A lunge moves it along, a leap does not.
static func over_feet(view: WorldVoxelView, id: StringName, rise: float, on: CanvasItem) -> Variant:
	if id.is_empty() or view == null or not is_instance_valid(view) or view.camera == null or not view.camera.is_inside_tree() or not view.actors.has(id):
		return null
	var actor: Node3D = view.actors[id]
	var body: Node3D = actor.get_child(0) as Node3D if actor.get_child_count() > 0 else actor
	var base := Vector3(body.global_position.x, actor.global_position.y, body.global_position.z)
	if view.camera.is_position_behind(base):
		return null
	return on.get_global_transform().affine_inverse() * view.camera.unproject_position(base + Vector3.UP * rise)


static func hover_of(shown: String, by: Control) -> Control:
	var tip: Label = FocusTip.hover(shown, by)
	tip.visible = not shown.strip_edges().is_empty()
	return tip


func txt(at: Vector2, words: String, px: int, colour: Color, align: int = L, wide: float = -1.0, rim: int = 0, face: Font = null, rim_colour: Color = Color(0.05, 0.03, 0.02, 0.92)) -> float:
	var font: Font = pf if face == null else face
	var base := Vector2(roundf(at.x), roundf(at.y + px * 0.36))
	if rim > 0:
		draw_string_outline(font, base, words, align, wide, px, rim, rim_colour)
	draw_string(font, base, words, align, wide, px, colour)
	return font.get_string_size(words, L, -1, px).x


## The words' middle at `c`.
func word(c: Vector2, words: String, px: int, colour: Color, rim: int = 0, rim_colour: Color = Color(0.05, 0.03, 0.02, 0.92), face: Font = null) -> void:
	var font: Font = pf if face == null else face
	var wide: float = font.get_string_size(words, L, -1, px).x
	txt(Vector2(c.x - wide * 0.5, c.y), words, px, colour, L, -1.0, rim, font, rim_colour)


func diamond(c: Vector2, r: float, colour: Color) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), colour)


func glow(c: Vector2, r: float, colour: Color) -> void:
	if _soft == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color(1, 1, 1, 1))
		gradient.set_color(1, Color(1, 1, 1, 0))
		_soft = GradientTexture2D.new()
		_soft.gradient = gradient
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
		_soft.width = 128
		_soft.height = 128
	draw_texture_rect(_soft, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, colour)


## A picture in the inks of a tile of `tag`: on paper, or gold on a dark ground (a 绝招's). A
## 运功's keeps the colour of what it restores.
func picture(what: StringName, tag: StringName, dark: bool) -> Texture2D:
	var key: String = "%s|%s|%s" % [what, tag, dark]
	if not _signs.has(key):
		var inks: BattlePictures.Inks
		if tag == EXERT:
			inks = BattlePictures.Inks.new(INK, THIN, LIGHT)
		elif dark:
			inks = BattlePictures.Inks.new(GOLD_PALE, Color(GOLD, 0.75), LIGHT, bright(tag))
		else:
			inks = BattlePictures.Inks.new(INK, THIN, LIGHT, bright(tag).darkened(0.12))
		_signs[key] = BattlePictures.shared().texture(what, inks)
	return _signs[key]


## A small sign in one ink (its own accent kept when it has one).
func sign_picture(id: StringName, ink: Color = GOLD_PALE, thin: Color = Color("7a5a2a"), accent: Color = Color(0, 0, 0, 0)) -> Texture2D:
	var key: String = "%s|%s|%s|%s" % [id, ink.to_html(), thin.to_html(), accent.to_html()]
	if not _signs.has(key):
		_signs[key] = BattlePictures.shared().texture(id, BattlePictures.Inks.new(ink, thin, LIGHT, accent))
	return _signs[key]


## A sign's picture with its middle at `c`, `px` a side (a whole multiple of its 16 dots).
func sign_at(c: Vector2, id: StringName, px: float = 32.0, tint: Color = Color.WHITE, ink: Color = GOLD_PALE, thin: Color = Color("7a5a2a"), accent: Color = Color(0, 0, 0, 0)) -> void:
	var art: Texture2D = sign_picture(id, ink, thin, accent)
	if art != null:
		draw_texture_rect(art, Rect2((c - Vector2(px, px) * 0.5).round(), Vector2(px, px)), false, tint)


func _plate_points(w: float, h: float, cut: float, by: float) -> PackedVector2Array:
	var key: String = "%d|%d|%d|%d" % [roundi(w), roundi(h), roundi(cut), roundi(by * 10.0)]
	if not _shapes.has(key):
		var points := PackedVector2Array([Vector2(-w * 0.5 + cut, -h), Vector2(w * 0.5 - cut, -h), Vector2(w * 0.5, -h + cut), Vector2(w * 0.5, 0), Vector2(-w * 0.5, 0), Vector2(-w * 0.5, -h + cut)])
		if not is_zero_approx(by):
			var got: Array[PackedVector2Array] = Geometry2D.offset_polygon(points, -by, Geometry2D.JOIN_MITER)
			if not got.is_empty():
				points = got[0]
		_shapes[key] = points
	return _shapes[key]


static func _moved(points: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in points:
		out.append(p + by)
	return out


func _price(cost: int, y: float, r: float, gap: float) -> void:
	var x0: float = -gap * (cost - 1) * 0.5
	for i: int in cost:
		diamond(Vector2(x0 + gap * i, y), r + 1.5, BLACK)
		diamond(Vector2(x0 + gap * i, y), r, GOLD_PALE)


## A move's tile, its foot's middle at `at`: the rim in its tag's colour, its picture on paper
## (`dark`: gold on a dark ground), its key's number top left and its price in beats at the
## foot. `lift` 0..1 pointed at, `dim` 0..1 not to be pressed now.
func tile(at: Vector2, turn: float, grow: Vector2, tag: StringName, art: Texture2D, cost: int, number: String, lift: float = 0.0, dim: float = 0.0, dark: bool = false, w: float = CW, h: float = CH) -> void:
	var edge: Color = bright(tag)
	var ground: Color = deep(tag)
	_lay_at(at.round(), turn, grow)
	var body: PackedVector2Array = _plate_points(w, h, 9.0, 0.0)
	draw_colored_polygon(_moved(body, Vector2(3.0, 5.0 + lift * 8.0)), Color(0, 0, 0, 0.42))
	if lift > 0.01:
		draw_colored_polygon(_plate_points(w, h, 9.0, -3.0 * snappedf(lift, 0.1)), Color(LIGHT, 0.85 * lift))
	draw_colored_polygon(body, edge.lerp(LIGHT, 0.25 * lift))
	draw_colored_polygon(_plate_points(w, h, 9.0, 3.0), ground)
	draw_colored_polygon(_plate_points(w, h, 9.0, 4.0), ground.lerp(edge, 0.16))
	var window := Rect2(-w * 0.5 + 8.0, -h + 22.0, w - 16.0, w - 16.0)
	if dark:
		draw_rect(window, ground.lerp(BLACK, 0.45))
		draw_rect(window, Color(edge, 0.55), false, 1.0)
	else:
		draw_rect(window, PAPER)
		draw_rect(Rect2(window.position, Vector2(window.size.x, 3.0)), Color(PAPER_EDGE, 0.55))
		draw_rect(window, PAPER_EDGE, false, 1.0)
	if art != null:
		draw_texture_rect(art, window, false)
	if not number.is_empty():
		txt(Vector2(-w * 0.5 + 8.0, -11.0), number, 12, Color(LIGHT, 0.8))
	_price(cost, -11.0, 5.0, 14.0)
	if dim > 0.01:
		draw_colored_polygon(body, Color(0.04, 0.03, 0.03, 0.62 * dim))
	draw_set_transform_matrix(base)


## A tile that is hardly more than its picture: a thin rim in the tag's colour, the picture, a
## low foot with its price (and its key). Its foot's middle at `at`.
func bare(at: Vector2, turn: float, grow: Vector2, tag: StringName, art: Texture2D, cost: int, number: String, lift: float = 0.0, dim: float = 0.0, dark: bool = false, w: float = BW, h: float = BH) -> void:
	var edge: Color = bright(tag)
	var ground: Color = deep(tag)
	_lay_at(at.round(), turn, grow)
	var body := Rect2(-w * 0.5, -h, w, h)
	draw_rect(Rect2(body.position + Vector2(3.0, 4.0 + lift * 6.0), body.size), Color(0, 0, 0, 0.42))
	if lift > 0.01:
		draw_rect(body.grow(3.0 * lift), Color(LIGHT, 0.85 * lift))
	draw_rect(body.grow(1.0), BLACK)
	draw_rect(body, edge.lerp(LIGHT, 0.25 * lift))
	draw_rect(body.grow(-2.0), ground.lerp(edge, 0.12))
	var window := Rect2(-w * 0.5 + 2.0, -h + 2.0, w - 4.0, w - 4.0)
	draw_rect(window, ground.lerp(BLACK, 0.45) if dark else PAPER)
	if art != null:
		draw_texture_rect(art, window, false)
	var foot: float = h - w
	var r: float = 5.0 if foot >= 20.0 else 3.6
	_price(cost, -foot * 0.5 + 0.5, r, r * 2.0 + 2.0)
	if not number.is_empty() and foot >= 20.0:
		txt(Vector2(-w * 0.5 + 5.0, -foot * 0.5), number, 12, Color(LIGHT, 0.8))
	if dim > 0.01:
		draw_rect(body, Color(0.04, 0.03, 0.03, 0.62 * dim))
	draw_set_transform_matrix(base)


## A seal: a square of `fill` with one word on it, or a small sign where no word is given.
func stamp(c: Vector2, side: float, fill: Color, words: String, px: int, sign: StringName = &"", turn: float = 0.0, squeeze: float = 1.0, fade: float = 1.0) -> void:
	_lay_at(c.round(), turn, Vector2(maxf(0.04, squeeze), 1.0))
	var box := Rect2(Vector2(-side, -side) * 0.5, Vector2(side, side))
	draw_rect(box.grow(2.0), Color(BLACK, fade))
	draw_rect(box, Color(fill.darkened(0.12), fade))
	draw_rect(Rect2(box.position, Vector2(side, side * 0.5)), Color(fill.lightened(0.12), fade))
	draw_rect(box.grow(-2.0), Color(LIGHT, 0.45 * fade), false, 1.0)
	if not words.is_empty():
		var wide: float = pf.get_string_size(words, L, -1, px).x
		var base := Vector2(roundf(-wide * 0.5), roundf(px * 0.36))
		draw_string_outline(pf, base, words, L, -1, px, 3, Color(BLACK, 0.55 * fade))
		draw_string(pf, base, words, L, -1, px, Color(LIGHT, fade))
	elif not sign.is_empty():
		var side_px: float = 32.0 if side >= 40.0 else 16.0
		var art: Texture2D = sign_picture(sign, LIGHT, Color(LIGHT, 0.7), LIGHT)
		if art != null:
			draw_texture_rect(art, Rect2(Vector2(-side_px, -side_px) * 0.5, Vector2(side_px, side_px)), false, Color(1, 1, 1, fade))
	draw_set_transform_matrix(base)


## A move tag's seal: its one character on its colour, or its sign (worded()); one not read, ？.
func seal(c: Vector2, tag: StringName, side: float, px: int, known: bool = true, squeeze: float = 1.0) -> void:
	if not known:
		stamp(c, side, bright(&""), "", px, BattlePictures.unread_sign(), 0.0, squeeze)
	elif worded():
		stamp(c, side, bright(tag), CombatMoveTags.label(tag), px, &"", 0.0, squeeze)
	else:
		stamp(c, side, bright(tag), "", px, BattlePictures.tag_sign(tag), 0.0, squeeze)


## What a tag does to another's: 克 on vermilion, 怕 on slate (their signs where no character is
## written); `verdict` 1 or -1.
func verdict_stamp(c: Vector2, verdict: int, side: float, px: int, turn: float = -0.16, grow: float = 1.0, fade: float = 1.0) -> void:
	var fill: Color = RED if verdict > 0 else FEAR
	_lay_at(c.round(), turn, Vector2(grow, grow))
	draw_rect(Rect2(-side * 0.5 - 3.0, -side * 0.5 - 3.0, side + 6.0, side + 6.0), Color(BLACK, fade))
	draw_rect(Rect2(-side * 0.5, -side * 0.5, side, side), Color(fill, fade))
	draw_rect(Rect2(-side * 0.5 + 3.0, -side * 0.5 + 3.0, side - 6.0, side - 6.0), Color(LIGHT, 0.55 * fade), false, 1.0 if side < 60.0 else 2.0)
	if worded():
		var words: String = BattleWords.verdict_word(verdict)
		var wide: float = pf.get_string_size(words, L, -1, px).x
		draw_string(pf, Vector2(roundf(-wide * 0.5), roundf(px * 0.36)), words, L, -1, px, Color(LIGHT, fade))
	else:
		var side_px: float = 16.0 * maxf(1.0, floorf(side * 0.8 / 16.0))
		var art: Texture2D = sign_picture(&"sign:rel.beats" if verdict > 0 else &"sign:rel.loses", LIGHT, Color(LIGHT, 0.7), LIGHT)
		if art != null:
			draw_texture_rect(art, Rect2(Vector2(-side_px, -side_px) * 0.5, Vector2(side_px, side_px)), false, Color(1, 1, 1, fade))
	draw_set_transform_matrix(base)


## A round medal with a sign on it: `lit` the one in use (or pointed at), `off` not to be
## pressed now, `badge` a small number at its foot.
func medal(c: Vector2, r: float, sign: StringName, lit: bool, ring: Color = GOLD, badge: String = "", off: bool = false) -> void:
	if lit:
		glow(c, r + 16.0, Color(GOLD_PALE, 0.5))
	draw_circle(c, r + 3.0, BLACK)
	draw_circle(c, r, ring if lit else Color("6b5338"))
	draw_circle(c, r - 3.0, Color("2a1d17") if lit else Color("1c1512"))
	sign_at(c, sign, 32.0, Color(1, 1, 1, 0.3 if off else (1.0 if lit else 0.78)), GOLD_PALE, Color("7a5a2a"), GOLD)
	if not badge.is_empty():
		draw_circle(c + Vector2(r - 3.0, r - 5.0), 8.0, BLACK)
		txt(c + Vector2(r - 23.0, r - 5.0), badge, 12, GOLD_PALE, M, 40.0)


# ---------------------------------------------------------------- 笔触

## One brush stroke whose hairs are made once: laid from `a` to `b` along it, it keeps every
## hair where it was (Brush.stroke() written short draws them afresh).
class Stroke extends RefCounted:
	## The cuts of it kept: a plate asks for the same ones frame after frame (the ink under a
	## face, a 气 that has not changed). One that changes every frame leaves a cut behind each
	## time: at this many, the half asked for longest ago goes.
	const KEPT: int = 32
	var w: float
	var h: float
	var y0: float
	var slope: float
	var sag: float
	var phase: Vector3
	var half: float
	var hand: int
	var rows: Array = []
	var _kept: Dictionary[Array, Array] = {}
	var _asked: int = 0

	func _init(wide: float, tall: float, sd: int, tail: float, p_hand: int = 1) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = sd * 7919 + 13
		w = wide
		h = tall * rng.randf_range(0.95, 1.05)
		hand = p_hand
		var loose: float = minf(h * 0.10, 4.2)
		slope = rng.randf_range(0.3, 0.9) * loose * (1.0 if rng.randf() < 0.5 else -1.0)
		sag = rng.randf_range(-0.6, 0.6) * loose
		phase = Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf_range(1.4, 2.8))
		y0 = tall * 0.5
		var rough: float = clampf(tall / 22.0, 0.25, 1.7)
		var n: int = maxi(int(h / Brush.BRISTLE), 3)
		half = 1.0 / n
		for i: int in n:
			var v: float = (i + 0.5) / n * 2.0 - 1.0
			var from: float = (v * v * 6.0 + rng.randf_range(0.0, 6.0)) * rough
			var full: float = w - (v * v * 9.0 + rng.randf_range(0.0, 8.0)) * rough
			var dry: float = tail * rng.randf_range(0.15, 1.0)
			rows.append([v, from, full, full - dry, rng.randf_range(-13.0, 0.0) * minf(rough, 1.0), rng.randf_range(0.05, 0.55), rng.randf()])

	## [indices, points, colours] of the stroke between `a` and `b` along it (px from its start).
	## The arrays are the kept ones: read, never changed.
	func made(a: float, b: float, tint: Color, flip: bool = false) -> Array:
		_asked += 1
		# Everything the cut depends on (a quarter of a pixel is as fine as a length is told).
		var key: Array = [roundi(a * 4.0), roundi(b * 4.0), a > 0.5, b >= w - 0.5, tint.to_rgba32(), tint.a >= 0.99, flip]
		if _kept.has(key):
			var kept: Array = _kept[key]
			kept[3] = _asked
			return kept
		var ink := Brush.Ink.new()
		ink.hand = hand
		ink.w = w
		ink.h = h
		ink.y0 = y0
		ink.slope = slope
		ink.sag = sag
		ink.phase = phase
		ink.half = half
		ink.flip = flip
		ink.lap = 0.3 if tint.a >= 0.99 else 0.0
		for row: Array in rows:
			var from: float = maxf(float(row[1]), a + float(row[4])) if a > 0.5 else float(row[1])
			var stop: float = float(row[2]) if b >= w - 0.5 else minf(float(row[2]), b + float(row[4]))
			if stop <= from:
				continue
			var solid: float = row[3]
			ink.bristle(float(row[0]), from, minf(stop, solid), tint)
			if stop > solid and float(row[6]) > 0.26:
				var x: float = maxf(from, solid + (float(row[2]) - solid) * float(row[5]))
				if stop > x + 2.0:
					ink.bristle(float(row[0]), x, stop, Color(tint, tint.a * 0.85))
		if _kept.size() >= KEPT:
			var asked: Array[int] = []
			for kept: Array in _kept.values():
				asked.append(int(kept[3]))
			asked.sort()
			var newer: int = asked[asked.size() / 2]
			for old: Array in _kept.keys():
				if int(_kept[old][3]) < newer:
					_kept.erase(old)
		var cut: Array = [ink.indices, ink.points, ink.colours, _asked]
		_kept[key] = cut
		return cut


func stroke_of(key: String, wide: float, tall: float, tail: float, hand: int = 1) -> Stroke:
	if not _strokes.has(key):
		_strokes[key] = Stroke.new(wide, tall, absi(hash(key)) % 9973, tail, hand)
	return _strokes[key]


## A stroke laid with its box's corner at `at` (turned by `turn` round that corner), from `a` to
## `b` along it; `flip`: written from the right.
func lay(s: Stroke, at: Vector2, a: float, b: float, tint: Color, flip: bool = false, turn: float = 0.0) -> void:
	if b - a < 1.0 or tint.a <= 0.0:
		return
	var made: Array = s.made(a, b, tint, flip)
	if (made[0] as PackedInt32Array).is_empty():
		return
	RenderingServer.canvas_item_add_set_transform(ci, base * Transform2D(turn, at))
	RenderingServer.canvas_item_add_triangle_array(ci, made[0], made[1], made[2])
	RenderingServer.canvas_item_add_set_transform(ci, base)


## A thin brush line from `at`, `wide` long, written as far as `p`; `mirror`: toward the left.
func rule(at: Vector2, wide: float, tint: Color, p: float, sd: int, mirror: bool = false) -> void:
	if p <= 0.0 or wide < 4.0 or tint.a <= 0.0:
		return
	var made: Array
	if p >= 1.0:
		made = Brush.line_made(wide, tint, 1.0, sd)
	else:
		# Part-written (a 内力 not full) and asked for frame after frame: kept, by the pixel.
		var far: int = roundi(p * wide)
		var key: Array = [sd, roundi(wide), tint.to_rgba32(), far]
		if not _rules.has(key):
			if _rules.size() >= 16:
				_rules.clear()
			_rules[key] = Brush.line_made(wide, tint, float(far) / wide, sd)
		made = _rules[key]
	if (made[0] as PackedInt32Array).is_empty():
		return
	RenderingServer.canvas_item_add_set_transform(ci, base * Transform2D(Vector2(-1.0 if mirror else 1.0, 0.0), Vector2(0.0, 1.0), at))
	RenderingServer.canvas_item_add_triangle_array(ci, made[0], made[1], made[2])
	RenderingServer.canvas_item_add_set_transform(ci, base)


## The ink a face sits on: three fat strokes across one another, their dry ends out.
func blot(c: Vector2, r: float, key: String, tint: Color, right: bool) -> void:
	var turns: Array[float] = [-0.38, 0.3, 1.31]
	var hands: Array[int] = [0, 2, 0]
	for i: int in 3:
		var s: Stroke = stroke_of("%s%d" % [key, i], r * (2.7 if i < 2 else 2.2), r * (1.2 if i < 2 else 1.0), r * 0.9, hands[i])
		var turn: float = -turns[i] if right else turns[i]
		lay(s, c - Vector2(s.w * 0.5, s.y0).rotated(turn), 0.0, s.w, tint, right != (i == 1), turn)
