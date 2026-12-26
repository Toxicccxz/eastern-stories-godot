class_name BattleMoveRow
extends BattleHudPaint

## 招式排 (战斗界面重做 包 5; DECISIONS「别的界面用同一套画」): a school's moves laid out as the
## fight lays them (BattleHudDeck): the same pictures, the same order and key numbers, a seal over
## each run of one tag, a gold arrow where one run beats the next. Pages show it (武学, 百科's
## 见识录); a tile pointed at rises, its name is written over it, and after a moment its 招式签
## stands above it with the fight's own words.
##
## A move the player does not read keeps its picture and shows no more: grey, under one 「？」.
## One of a school they have not learned is dim besides.
##
## Runs fold onto further lines where the row is narrow, each run whole while it fits. The row
## asks for the height it takes (custom_minimum_size.y); its host gives it a width.
##
## 跟师父学 (DECISIONS「跟师父学」): a row only looked at (`inert`: 练功演出, a scroll, the 拜师 page) has
## the tile of the move under way `lit` while the others `rest`, slots still empty (`away`) that a
## tile flies into (land()) or is stamped into, and may be `small`: hardly more than the pictures.

## The piece pressed.
signal chosen(piece: Piece)

## A picture's dots a side, and a sign's.
const DOTS: int = 28
const SIGN_DOTS: int = 16
const RIM: float = 2.0
const FOOT: float = 16.0
## Between two tiles of one run, between two runs (an arrow's room), between lines.
const WITHIN: float = 4.0
const BETWEEN: float = 26.0
const LINES: float = 8.0
const SEAL: float = 20.0
## Over a line of tiles: the seals, and where the pointed one's name is written.
const HEAD: float = 28.0
const RISE: float = 5.0
## The same in a small row (the pictures, a thin rim, no seals and no foot), and how far a lit tile
## stands out of a row at rest.
const SMALL_WITHIN: float = 2.0
const SMALL_BETWEEN: float = 7.0
const LIT_RISE: float = 9.0
## A tile stamped in: how large it comes down, and how long the ring about it takes to go.
const STAMPED_FROM: float = 2.0
const STAMP_RING: float = 0.45
## An arrow between two runs, on paper; a row on dark wood takes a paler one.
var arrow := Color("a9761f")

## One tile.
class Piece extends RefCounted:
	var id: StringName
	var tag: StringName = &""
	## Its picture (BattlePictures).
	var picture: StringName = &""
	## Its name as shown, and its slip: the line under the name, what it says.
	var name: String = ""
	var sub: String = ""
	var text: String = ""
	## The beats it takes; 0: not told.
	var cost: int = 0
	## The key that plays it in a fight ("" none).
	var number: String = ""
	## Whether the player reads its tag; whether it is theirs to use.
	var read: bool = true
	var owned: bool = true
	## How often they watched it (0: not told).
	var seen: int = 0

	func gold() -> bool:
		return tag == BattleHudPaint.PERFORM


## A tile's button: the row draws the tile.
class Hit extends Button:
	var piece: Piece

	func _init(p_piece: Piece) -> void:
		piece = p_piece
		flat = true
		focus_mode = Control.FOCUS_ALL
		auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		set_meta(ResponsivePanelLayout.OWN_MINIMUM, true)
		for style: String in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
			add_theme_stylebox_override(style, StyleBoxEmpty.new())


## One run of tiles under one seal, on one line.
class Run extends RefCounted:
	var tag: StringName
	var read: bool
	var at: Array[int] = []
	## Its middle and its line's top, and whether an arrow leads on to the next run.
	var middle: float = 0.0
	var top: float = 0.0
	var beats_next: bool = false


## The widest a picture may be drawn; it is drawn at the most whole screen pixels a dot that fit.
var most: float = 46.0:
	set(value):
		if most != value:
			most = value
			_lay_out()
## The row in the middle of its width, or from its left.
var centred: bool = false
## What it says with nothing to show (untranslated); it then keeps a line's height, so that what
## stands over it does not move as one thing after another is chosen. "" : it takes none.
var empty: String = "":
	set(value):
		if empty != value:
			empty = value
			_lay_out()
## Only looked at: nothing on it is pressed, pointed at or given the focus.
var inert: bool = false
## Hardly more than the pictures: no seals over the runs, no foot under them.
var small: bool = false:
	set(value):
		if small != value:
			small = value
			_lay_out()
## The move under way (&"": none): its tile stands out, the others dim by `rest` (0..1).
var lit: StringName = &"":
	set(value):
		if lit != value:
			lit = value
			set_process(true)
			queue_redraw()
var rest: float = 0.0
## The pieces not in their slots yet: a dark hollow each, until land().
var away: Array[StringName] = []:
	set(value):
		away = value
		_coming.clear()
		_landed.clear()
		queue_redraw()
var slip := BattleMoveCard.new()
var pieces: Array[Piece] = []
var hits: Array[Button] = []
var _runs: Array[Run] = []
var _feet: Array[Vector2] = []
var _lifts: Array[float] = []
var _side: float = 42.0
var _pointed: int = -1
var _since: float = 0.0
var _shape: String = "-"
## Where the row stood when its slip opened.
var _slip_from := Vector2.ZERO
## The tiles on their way into their slots: id -> {from, since, for, stamp}; and those stamped in
## whose ring still spreads: id -> seconds since.
var _coming: Dictionary[StringName, Dictionary] = {}
var _landed: Dictionary[StringName, float] = {}


func _init() -> void:
	super()
	name = "MoveRow"
	mouse_filter = Control.MOUSE_FILTER_PASS
	set_meta(ResponsivePanelLayout.OWN_MINIMUM, true)
	add_child(slip)
	resized.connect(_lay_out)
	set_process(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_point(-1)
	elif what == NOTIFICATION_ENTER_TREE:
		_lay_out.call_deferred()


# ---------------------------------------------------------------- what is shown

## The pieces of `actions`, in the fight's order: what the player reads by tag, then what they do
## not. `basic`: the basic skill they are used with (the picture of one not drawn). `owned`: the
## player uses these moves, so each has its key.
static func moves_of(actions: Array[CombatActionDefinition], state: CharacterState, catalog: ContentCatalog, basic: StringName, owned: bool) -> Array[Piece]:
	var rules: CombatDecisionRules = catalog.pacing().decision_rules()
	var beats: CombatBeatRules = catalog.pacing().beat_rules()
	var out: Array[Piece] = []
	var unread: Array[Piece] = []
	for tag: StringName in TAGS:
		for move: CombatActionDefinition in actions:
			if (move.tag if CombatMoveTags.ALL.has(move.tag) else CombatMoveTags.NONE) != tag:
				continue
			var piece := Piece.new()
			piece.id = move.action_id
			piece.picture = BattlePictures.shared().of_move(move.action_id, basic)
			piece.name = MessageGrammar.capitalize(BattleNarrator.shown_move_name(move))
			piece.owned = owned
			piece.read = MoveRecognition.recognised(state, move, rules, catalog)
			if not piece.read:
				piece.sub = BattleWords.intent_unread()[1]
				piece.text = BattleWords.move_line(move)
				unread.append(piece)
				continue
			piece.tag = tag
			piece.cost = beats.cost_of_tag(move.tag)
			piece.sub = BattleWords.sub_line(move.tag, piece.cost, true)
			piece.text = BattleWords.move_tooltip(move)
			out.append(piece)
			if owned and out.size() <= 8:
				piece.number = str(out.size())
	# (What is not read stands as the school lists it: the order must not tell its tag.)
	unread.sort_custom(func(a: Piece, b: Piece) -> bool: return _listed(actions, a.id) < _listed(actions, b.id))
	out.append_array(unread)
	return out


## The moves `skill` strikes with: its own, or a basic skill's with nothing enabled over it (the
## body's for 拳脚, the weapon's for a weapon's).
static func school_moves(skill: SkillDefinition, catalog: ContentCatalog) -> Array[CombatActionDefinition]:
	var tables: CombatActionTables = catalog.combat_actions()
	var used: CombatActionSet = skill.action_set()
	if used == null and skill.skill_id == SkillUseIds.UNARMED:
		used = tables.race_action_set(NpcCharacterStateFactory.HUMAN_RACE_ID)
	elif used == null and tables.weapon_skill_types().has(skill.skill_id):
		used = tables.weapon_action_set(skill.skill_id)
	return used.actions() if used != null else ([] as Array[CombatActionDefinition])


static func _listed(actions: Array[CombatActionDefinition], id: StringName) -> int:
	return actions.find_custom(func(move: CombatActionDefinition) -> bool: return move.action_id == id)


func show_pieces(shown: Array[Piece]) -> void:
	var shape := PackedStringArray()
	for piece: Piece in shown:
		shape.append("|".join([piece.id, piece.tag, piece.picture, piece.name, piece.sub, piece.text, piece.number, piece.read, piece.owned, piece.cost, piece.seen]))
	var key: String = "/".join(shape)
	if key == _shape:
		return
	_shape = key
	if not shown.is_empty() and ids_of(shown) == ids_of(pieces):
		# The same tiles, told otherwise (learned, enabled, the time a spell has left): they stay
		# under the hand; an open slip opens again with the new words.
		pieces = shown
		for index: int in hits.size():
			(hits[index] as Hit).piece = pieces[index]
			hits[index].accessibility_name = pieces[index].name
		slip.put_away()
		_lay_out()
		return
	_point(-1)
	var held: int = hits.find(get_viewport().gui_get_focus_owner() as Button) if is_inside_tree() else -1
	for hit: Button in hits:
		remove_child(hit)
		hit.queue_free()
	hits.clear()
	_lifts.clear()
	pieces = shown
	for index: int in pieces.size():
		_lifts.append(0.0)
	if inert:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lay_out()
		return
	for index: int in pieces.size():
		var hit := Hit.new(pieces[index])
		hit.name = "Move%d" % index
		hit.accessibility_name = pieces[index].name
		add_child(hit)
		hit.mouse_entered.connect(_point.bind(index))
		hit.mouse_exited.connect(_unpoint.bind(index))
		hit.focus_entered.connect(_point.bind(index))
		hit.focus_exited.connect(_unpoint.bind(index))
		hit.pressed.connect(func() -> void: chosen.emit(hit.piece))
		hits.append(hit)
	_lay_out()
	if held >= 0 and not hits.is_empty():
		FocusNav.give(hits[mini(held, hits.size() - 1)])


static func ids_of(shown: Array[Piece]) -> Array[StringName]:
	var out: Array[StringName] = []
	for piece: Piece in shown:
		out.append(piece.id)
	return out


## The first tile, or the one of `id`: where the keys and the pad come in.
func entry(id: StringName = &"") -> Control:
	for hit: Button in hits:
		if (hit as Hit).piece.id == id:
			return hit
	return hits[0] if not hits.is_empty() else null


# ---------------------------------------------------------------- where it stands

## The side a picture of `dots` is drawn at here (BattlePictures.crisp()).
func crisp(dots: int, widest: float) -> float:
	return BattlePictures.crisp(dots, widest, get_viewport().get_final_transform().x.length() if is_inside_tree() else 1.0)


func tile_size() -> Vector2:
	return Vector2(_side + RIM * 2.0, _side + RIM * 2.0 + _foot())


func line_height() -> float:
	return _head() + tile_size().y


func _head() -> float:
	return 2.0 if small else HEAD


func _foot() -> float:
	return 0.0 if small else FOOT


func _within() -> float:
	return SMALL_WITHIN if small else WITHIN


func _between() -> float:
	return SMALL_BETWEEN if small else BETWEEN


## Where the tile of `id` stands: its picture's middle, in this control's own space (null: not here).
func middle_of(id: StringName) -> Variant:
	var index: int = pieces.find_custom(func(piece: Piece) -> bool: return piece.id == id)
	return _feet[index] - Vector2(0.0, _foot() + RIM + _side * 0.5) if index >= 0 else null


## The width the pieces take on one line.
func wide() -> float:
	var out: float = 0.0
	var last: Piece = null
	for piece: Piece in pieces:
		if last != null:
			out += _within() if _same(last, piece) else _between()
		out += tile_size().x
		last = piece
	return out


static func _same(a: Piece, b: Piece) -> bool:
	return a.tag == b.tag and a.read == b.read


func _lay_out() -> void:
	_side = crisp(DOTS, most)
	var tile_at: Vector2 = tile_size()
	_runs.clear()
	_feet.resize(pieces.size())
	var room: float = maxf(tile_at.x, size.x)
	var x: float = 0.0
	var line: float = 0.0
	var lines: Array[Array] = [[]]
	var index: int = 0
	while index < pieces.size():
		var last: int = index
		while last + 1 < pieces.size() and _same(pieces[last], pieces[last + 1]):
			last += 1
		var span: float = (last - index + 1) * (tile_at.x + _within()) - _within()
		var start: float = x + (_between() if x > 0.0 else 0.0)
		if x > 0.0 and start + span > room + 0.5:
			lines.append([])
			line += line_height() + LINES
			start = 0.0
		var run: Run = _new_run(pieces[index], line)
		lines[-1].append(run)
		x = start
		for at: int in range(index, last + 1):
			if x > start and x + tile_at.x > room + 0.5:
				# A run longer than the row: on to the next line under the same seal.
				lines.append([])
				line += line_height() + LINES
				run = _new_run(pieces[index], line)
				lines[-1].append(run)
				x = 0.0
				start = 0.0
			run.at.append(at)
			_feet[at] = Vector2(x + tile_at.x * 0.5, line + line_height())
			x += tile_at.x + _within()
		x -= _within()
		index = last + 1
	for told: Array in lines:
		var end: float = 0.0
		for run: Run in told:
			end = maxf(end, _feet[run.at[-1]].x + tile_at.x * 0.5)
		var shift: float = floorf((room - end) * 0.5) if centred else 0.0
		for run: Run in told:
			for at: int in run.at:
				_feet[at].x += shift
			run.middle = (_feet[run.at[0]].x + _feet[run.at[-1]].x) * 0.5
	for at: int in range(_runs.size() - 1):
		_runs[at].beats_next = _runs[at].top == _runs[at + 1].top and _runs[at].read and _runs[at + 1].read and CombatMoveTags.beats(_runs[at].tag, _runs[at + 1].tag)
	for at: int in hits.size():
		hits[at].position = _feet[at] - Vector2(tile_at.x * 0.5, tile_at.y)
		hits[at].size = tile_at
	custom_minimum_size.y = 0.0 if pieces.is_empty() and empty.is_empty() else line + line_height() + 2.0
	queue_redraw()


func _new_run(first: Piece, top: float) -> Run:
	var run := Run.new()
	run.tag = first.tag
	run.read = first.read
	run.top = top
	_runs.append(run)
	return run


# ---------------------------------------------------------------- pointing

func _point(index: int) -> void:
	if index == _pointed:
		return
	_pointed = index
	_since = 0.0
	slip.put_away()
	set_process(true)
	queue_redraw()


func _unpoint(index: int) -> void:
	if _pointed == index:
		_point(-1)


func pointed_piece() -> Piece:
	return pieces[_pointed] if _pointed >= 0 else null


func _process(delta: float) -> void:
	_since += delta
	var moving: bool = false
	moving = _advance(delta)
	for index: int in _lifts.size():
		var toward: float = 1.0 if index == _pointed or (not lit.is_empty() and pieces[index].id == lit) else 0.0
		if _lifts[index] != toward:
			_lifts[index] = move_toward(lerpf(_lifts[index], toward, 1.0 - exp(-delta * 18.0)), toward, delta)
			moving = true
	if moving or (_pointed >= 0 and _since < 0.6):
		queue_redraw()
	if slip.shown() and get_global_transform().origin != _slip_from:
		# (The page scrolled under it: again once the row stands.)
		slip.put_away()
		_since = seconds("slip_ms", 500.0) * 0.5
	if _pointed >= 0 and _since >= seconds("slip_ms", 500.0):
		_show_slip()
	elif _pointed < 0 and not moving:
		set_process(false)


## The tile of `id` comes into its empty slot over `seconds`: from `from` (on the screen; where its
## move was shown), or (`stamped`) down on it from above, as a seal is.
func land(id: StringName, seconds: float, from: Variant = null, stamped: bool = false) -> void:
	if not away.has(id):
		return
	var start: Variant = get_global_transform().affine_inverse() * (from as Vector2) if from is Vector2 else null
	_coming[id] = {"from": start, "since": 0.0, "for": maxf(0.01, seconds), "stamp": stamped}
	set_process(true)
	queue_redraw()


func is_coming(id: StringName) -> bool:
	return _coming.has(id)


## Every tile in its slot at once.
func land_all() -> void:
	if away.is_empty():
		return
	away = [] as Array[StringName]


## The tiles on their way; true while one is, or a stamp's ring still spreads.
func _advance(delta: float) -> bool:
	for id: StringName in _landed.keys():
		_landed[id] += delta
		if _landed[id] >= STAMP_RING:
			_landed.erase(id)
	for id: StringName in _coming.keys():
		var coming: Dictionary = _coming[id]
		coming["since"] = float(coming["since"]) + delta
		if float(coming["since"]) >= float(coming["for"]):
			_coming.erase(id)
			away.erase(id)
			if bool(coming["stamp"]):
				_landed[id] = 0.0
	return not _coming.is_empty() or not _landed.is_empty()


func _show_slip() -> void:
	if slip.shown() or not is_visible_in_tree():
		return
	_slip_from = get_global_transform().origin
	var piece: Piece = pieces[_pointed]
	var over: Rect2 = get_global_transform() * Rect2(_feet[_pointed].x - _side * 0.5, _feet[_pointed].y - line_height() - RISE, _side, line_height() + RISE)
	var screen: Vector2 = get_viewport_rect().size
	slip.show_for(over, Rect2(6.0, over.position.y, screen.x - 12.0, over.size.y), piece.name, piece.sub, bright(piece.tag), "", piece.text)


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	ci = get_canvas_item()
	if pieces.is_empty() and not empty.is_empty():
		var words: String = tr(empty)
		var span: float = pf.get_string_size(words, L, -1, GameTheme.BODY_SIZE).x
		txt(Vector2((size.x - span) * 0.5 if centred else 0.0, line_height() * 0.5).round(), words, GameTheme.BODY_SIZE, Color(UiPalette.INK_SOFT, 0.75))
	for index: int in pieces.size():
		if index != _pointed:
			_draw_piece(index)
	if not small:
		for index: int in _runs.size():
			_draw_clasp(index)
	for index: int in pieces.size():
		if _coming.has(pieces[index].id):
			_draw_coming(index)
	if _pointed >= 0:
		_draw_piece(_pointed)
		_draw_name(_pointed)


func _draw_piece(index: int) -> void:
	var piece: Piece = pieces[index]
	var tiled: Vector2 = tile_size()
	if away.has(piece.id):
		_draw_hollow(index)
		return
	var lift: float = _lifts[index]
	var at: Vector2 = _feet[index] - Vector2(0.0, roundf((LIT_RISE if rest > 0.0 else RISE) * lift))
	if rest > 0.0 and lift > 0.01:
		glow(at - Vector2(0.0, tiled.y * 0.5), tiled.y * 1.05, Color(GOLD_PALE, 0.5 * lift))
	var dim: float = maxf(0.0 if piece.owned else 0.55, rest * (1.0 - lift))
	bare(at, 0.0, Vector2.ONE, piece.tag, picture(piece.picture, piece.tag, piece.gold()), 0 if small else piece.cost, "", lift, dim, piece.gold(), tiled.x, tiled.y)
	if _landed.has(piece.id):
		var gone: float = _landed[piece.id] / STAMP_RING
		draw_rect(Rect2(at - Vector2(tiled.x * 0.5, tiled.y), tiled).grow(2.0 + 12.0 * gone), Color(GOLD_PALE, 0.9 * (1.0 - gone)), false, 2.0)
	var foot := Vector2(-tiled.x * 0.5, -FOOT * 0.5)
	if not piece.number.is_empty():
		txt(at + foot + Vector2(4.0, 0.0), piece.number, GameTheme.BODY_SIZE, Color(LIGHT, 0.85))
	if piece.seen > 0:
		_count(at + Vector2(tiled.x * 0.5 - RIM, -FOOT - RIM), str(piece.seen))


## A slot whose tile has not come yet.
func _draw_hollow(index: int) -> void:
	var tiled: Vector2 = tile_size()
	var slot := Rect2(_feet[index] - Vector2(tiled.x * 0.5, tiled.y), tiled)
	draw_rect(slot, Color(BLACK, 0.34))
	draw_rect(slot, Color(bright(pieces[index].tag), 0.4), false, 1.0)


## A tile on its way into its slot: over from where its move was shown, in a low arc, or straight
## down on it, large to its own size.
func _draw_coming(index: int) -> void:
	var piece: Piece = pieces[index]
	var coming: Dictionary = _coming[piece.id]
	var gone: float = clampf(float(coming["since"]) / float(coming["for"]), 0.0, 1.0)
	var tiled: Vector2 = tile_size()
	var at: Vector2 = _feet[index]
	var grow: float = 1.0
	if bool(coming["stamp"]):
		grow = lerpf(STAMPED_FROM, 1.0, gone * gone * gone)
		at.y += tiled.y * 0.5 * (grow - 1.0)
	elif coming["from"] is Vector2:
		var start: Vector2 = (coming["from"] as Vector2) + Vector2(0.0, tiled.y * 0.5)
		var eased: float = gone * gone * (3.0 - 2.0 * gone)
		at = start.lerp(at, eased) - Vector2(0.0, sin(eased * PI) * 26.0)
		grow = 1.0 + 0.18 * sin(gone * PI)
	else:
		at.y -= 18.0 * (1.0 - gone)
	bare(at, 0.0, Vector2(grow, grow), piece.tag, picture(piece.picture, piece.tag, piece.gold()), 0 if small else piece.cost, "", 0.6, 0.0, piece.gold(), tiled.x, tiled.y)


## How often it was watched, at the picture's lower right.
func _count(corner: Vector2, words: String) -> void:
	var wide_of: float = pf.get_string_size(words, L, -1, GameTheme.BODY_SIZE).x + 5.0
	var patch := Rect2(corner - Vector2(wide_of, 15.0), Vector2(wide_of, 15.0))
	draw_rect(patch, Color(BLACK, 0.78))
	txt(patch.position + Vector2(3.0, 8.0), words, GameTheme.BODY_SIZE, LIGHT)


func _draw_clasp(index: int) -> void:
	var run: Run = _runs[index]
	if run.tag == PERFORM or run.tag == EXERT:
		return
	var c := Vector2(run.middle, run.top + HEAD - SEAL * 0.5 - 4.0)
	if run.beats_next:
		var next: float = _runs[index + 1].middle
		for k: int in 3:
			var at := Vector2(lerpf(run.middle, next, 0.5) + (k - 1) * 9.0, c.y)
			draw_colored_polygon(PackedVector2Array([at + Vector2(-4, -6), at + Vector2(5, 0), at + Vector2(-4, 6), at + Vector2(-1, 0)]), Color(arrow, 0.45 + 0.27 * k))
	if run.read and worded():
		stamp(c, SEAL, bright(run.tag), CombatMoveTags.label(run.tag), GameTheme.BODY_SIZE)
		return
	stamp(c, SEAL, bright(run.tag) if run.read else bright(&""), "", GameTheme.BODY_SIZE)
	sign_at(c, BattlePictures.tag_sign(run.tag) if run.read else BattlePictures.unread_sign(), crisp(SIGN_DOTS, SEAL - 2.0), Color.WHITE, LIGHT, Color(LIGHT, 0.7), LIGHT)


## The pointed tile's name, on a stroke of ink over it.
func _draw_name(index: int) -> void:
	var piece: Piece = pieces[index]
	var px: int = GameTheme.BODY_SIZE
	var wide_of: float = pf.get_string_size(piece.name, L, -1, px).x
	var top: float = _feet[index].y - line_height()
	var middle: float = clampf(_feet[index].x, minf(size.x * 0.5, wide_of * 0.5 + 14.0), maxf(size.x * 0.5, size.x - wide_of * 0.5 - 14.0))
	var written: float = clampf(_since / seconds("name_ms", 160.0), 0.0, 1.0)
	Brush.stroke(ci, Rect2(middle - wide_of * 0.5 - 16.0, top - 4.0, wide_of + 32.0, 27.0), Color(bright(piece.tag).darkened(0.62), 0.97), written, Brush.seed_of(piece.name), 14.0, false, Vector2(16.0, 16.0 + wide_of))
	txt(Vector2(middle - wide_of * 0.5, top + 9.0), piece.name, px, Color(LIGHT, written))
