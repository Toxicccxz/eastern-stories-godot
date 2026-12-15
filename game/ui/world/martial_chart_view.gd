class_name MartialChartView
extends Control

## The 武学谱's picture (DECISIONS「武学谱」): MartialChart's entries as MartialChartNode buttons,
## the links between them and what moves — the links drawn out when the page opens, 真气 running
## along the learned ones (more of it towards the chosen entry), and a burst where a level is won.
## Three looks (Style, the player's MartialChartPreference): 谱 (a column per use, top to bottom,
## everything shown), 经脉 (a seated figure, each use's skills on a meridian from its point on the
## body) and 梅枝 (a plum limb, each use a branch, each skill a blossom fuller by rank). In 经脉 and
## 梅枝 a skill's 绝招 and 运功 sit folded beside it as beads; the chosen skill's open into rows
## and the picture slides to make room. Presentation only: it reads the chart and says which entry
## the player chose.

signal entry_chosen(key: String)
signal entry_pressed(key: String)

const Style := MartialChartNode.Style
## The opening: links drawn and entries shown over this long.
const REVEAL_SECONDS: float = 0.9
## How fast entries slide to their new places (a fold opening), per second.
const SLIDE_RATE: float = 12.0
const PAD: float = 16.0

# 谱
const COLUMN_WIDTH: float = 204.0
const ROW_HEIGHT: float = 46.0
const INDENT: float = 16.0
const TOP: float = 46.0
# 经脉
const FIGURE_HALF: float = 96.0
const MERIDIAN_OUT: float = 44.0
const MERIDIAN_ROW: float = 40.0
const MERIDIAN_GAP: float = 26.0
const MERIDIAN_INDENT: float = 24.0
# 梅枝
const BRANCH_SPACING: float = 210.0
const BLOSSOM_STEP := Vector2(40, 50)
const BUD_ROW: float = 34.0
## Folded beads: this far apart, starting this far past the label.
const BEAD_STEP: float = 17.0
const BEAD_LEAD: float = 10.0

var style: Style = Style.SCROLL
var chart: MartialChart
var chosen_key: String = ""
var nodes: Dictionary[String, MartialChartNode] = {}

## {from: String, to: String, points: PackedVector2Array, depth: int, lit, chosen, status}
var _links: Array[Dictionary] = []
var _depth: Dictionary[String, int] = {}
var _max_depth: int = 0
var _structure: String = "-"
var _clock: float = 0.0
var _reveal: float = 1.0
## Where each entry is going (its button's position).
var _target: Dictionary[String, Vector2] = {}
var _moving: bool = false
## The skill whose 绝招 and 运功 are open (经脉, 梅枝).
var _open: String = ""
## Column titles (谱): {text, at}.
var _titles: Array[Dictionary] = []
## 经脉: the figure's centre and each column's side and body point; 梅枝: the limb's points.
var _figure_center := Vector2.ZERO
var _side: Dictionary[StringName, int] = {}
var _anchors: Dictionary[StringName, Vector2] = {}
var _limb: PackedVector2Array = []
var _branch_x: Array[float] = []
## Effects under way: {kind, at, t, life, ...}.
var _effects: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
## The picture's size, its minimum: not custom_minimum_size, which the menu's layout sets back to
## what it first saw (nothing) each time a tab is shown, and the scroll around it then ends.
var _canvas := Vector2.ZERO
## Where a D-pad press past the picture's edge goes: Side → Callable() returning a Control (the
## page's look above, its card on the right); a side not here, or nothing, stops.
var focus_exits: Dictionary = {}


func _init() -> void:
	name = "Chart"
	mouse_filter = Control.MOUSE_FILTER_PASS
	_rng.seed = 7


func set_style(value: Style) -> void:
	if value == style:
		return
	style = value
	_structure = "-"
	_effects.clear()
	if chart != null:
		show_chart(chart, chosen_key)


## Shows `p_chart`; the opening reveal plays when what is on it changed shape.
func show_chart(p_chart: MartialChart, p_chosen: String) -> void:
	chart = p_chart
	var keys := PackedStringArray()
	for column: MartialChart.Column in chart.columns:
		keys.append(String(column.use_id))
		for item: MartialChart.Entry in column.entries:
			keys.append("%s/%d" % [item.key, item.status])
	var structure: String = "%d|%s|%s" % [style, TranslationServer.get_locale(), "|".join(keys)]
	if structure != _structure:
		_structure = structure
		chosen_key = p_chosen
		_open = _owner_of(p_chosen)
		_rebuild()
		replay_reveal()
	else:
		var relabelled: bool = false
		for item: MartialChart.Entry in chart.entries():
			if nodes.has(item.key):
				nodes[item.key].entry = item
				relabelled = relabelled or nodes[item.key].shown_label != nodes[item.key].label_text()
				nodes[item.key].queue_redraw()
		# A label grew (9 → 10): the picture is placed again so beads and hit areas follow.
		if relabelled:
			_place(_moving)
	choose(p_chosen)


func replay_reveal() -> void:
	_reveal = 0.0
	_update_appear()


func choose(key: String) -> void:
	chosen_key = key
	for each: String in nodes:
		nodes[each].chosen = each == key
		nodes[each].queue_redraw()
	if style != Style.SCROLL and chart != null and _owner_of(key) != _open:
		_open = _owner_of(key)
		_place(true)
	_relight()


func node(key: String) -> MartialChartNode:
	return nodes.get(key)


## The picture's size (what the scroll around it scrolls over).
func canvas() -> Vector2:
	return _canvas


func _get_minimum_size() -> Vector2:
	return _canvas


func _set_canvas(value: Vector2) -> void:
	_canvas = value
	update_minimum_size()


## Where an entry's glyph is now, in this control's frame.
func glyph_at(key: String) -> Vector2:
	var item: MartialChartNode = nodes.get(key)
	if item == null:
		return Vector2.ZERO
	return item.position + item.glyph_center()


## Where the scroll around the picture should rest when it is first shown.
func preferred_scroll(view_size: Vector2) -> Vector2:
	if style == Style.MERIDIAN:
		return Vector2(maxf(0.0, _figure_center.x - view_size.x / 2), maxf(0.0, _figure_center.y - view_size.y / 2))
	if style == Style.PLUM and not _limb.is_empty():
		return Vector2(0.0, maxf(0.0, _limb[0].y - view_size.y / 2))
	return Vector2.ZERO


## The skill an entry folds under (a function's skill), or the entry itself.
func _owner_of(key: String) -> String:
	if chart == null:
		return key
	var item: MartialChart.Entry = chart.entry(key)
	if item == null:
		return ""
	if item.kind in [MartialChart.Kind.PERFORM, MartialChart.Kind.EXERT, MartialChart.Kind.CONJURE, MartialChart.Kind.CAST]:
		return item.parent
	return key


func _is_function(item: MartialChart.Entry) -> bool:
	return item.kind in [MartialChart.Kind.PERFORM, MartialChart.Kind.EXERT, MartialChart.Kind.CONJURE, MartialChart.Kind.CAST]


# --- effects -------------------------------------------------------------------------------------

## A level won on `key`: a burst, a ring and (`says_level`) the new level rising (the 成长时刻
## banner names it); 内力上限 grows by points, not levels: no 级 over it.
func celebrate(key: String, level: int, says_level: bool = true) -> void:
	if not nodes.has(key):
		return
	var at: Vector2 = glyph_at(key)
	nodes[key].flash = 1.0
	var colours: Array[Color] = [UiPalette.LANTERN, UiBlocks.GILT, UiPalette.LACQUER, UiPalette.BONE]
	if style == Style.PLUM:
		colours = [MartialChartNode.PETAL, MartialChartNode.PETAL_DEEP, MartialChartNode.STAMEN, Color.WHITE]
	for i: int in 22:
		var angle: float = _rng.randf() * TAU
		var speed: float = _rng.randf_range(70.0, 190.0)
		_effects.append({"kind": "spark", "at": at, "v": Vector2.from_angle(angle) * speed + Vector2(0, -60), "t": 0.0, "life": _rng.randf_range(0.6, 1.1), "colour": colours[i % colours.size()], "size": _rng.randf_range(2.0, 4.0)})
	_effects.append({"kind": "ring", "at": at, "t": 0.0, "life": 0.6})
	if not says_level:
		return
	# TRANSLATORS: the 武学谱 over an entry that just rose a level: {level} the new level.
	_effects.append({"kind": "text", "at": at + Vector2(0, -16), "t": 0.0, "life": 1.4, "text": tr("{level} 级").format({"level": level})})


## One step of a continuous training on `key`: 真气 runs up the path to it.
func pulse(key: String) -> void:
	var path: Array[MartialChart.Entry] = chart.path_to(key) if chart != null else []
	for i: int in range(path.size() - 1):
		var link: Dictionary = _link(path[i].key, path[i + 1].key)
		if not link.is_empty():
			_effects.append({"kind": "run", "points": link.points, "t": -0.12 * i, "life": 0.45})
	if nodes.has(key):
		nodes[key].flash = maxf(nodes[key].flash, 0.35)


func _link(from: String, to: String) -> Dictionary:
	for link: Dictionary in _links:
		if link.from == from and link.to == to:
			return link
	return {}


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_clock += delta
	if _reveal < 1.0:
		_reveal = minf(1.0, _reveal + delta / REVEAL_SECONDS)
		_update_appear()
	if _moving:
		_moving = false
		var k: float = 1.0 - exp(-SLIDE_RATE * delta)
		for key: String in _target:
			var item: MartialChartNode = nodes.get(key)
			if item == null:
				continue
			var goal: Vector2 = _target[key]
			if item.position.distance_to(goal) < 0.5:
				item.position = goal
			else:
				item.position = item.position.lerp(goal, k)
				_moving = true
		_relink()
		if not _moving:
			_reveal_focus()
	var alive: Array[Dictionary] = []
	for effect: Dictionary in _effects:
		effect.t += delta
		if effect.kind == "spark":
			effect.v += Vector2(0, 260) * delta
			effect.at += effect.v * delta
		if effect.t < effect.life:
			alive.append(effect)
	_effects = alive
	# 梅枝: now and then a petal falls across the picture.
	if style == Style.PLUM and _rng.randf() < delta * 0.9:
		_effects.append({"kind": "petal", "at": Vector2(_rng.randf_range(0, size.x), -10), "t": 0.0, "life": 9.0, "drift": _rng.randf_range(-20, 30), "spin": _rng.randf() * TAU})
	for item: MartialChartNode in nodes.values():
		item.clock = _clock
		if item.flash > 0.0:
			item.flash = maxf(0.0, item.flash - delta * 1.4)
		item.queue_redraw()
	queue_redraw()


func _update_appear() -> void:
	var levels: float = float(_max_depth + 1)
	for key: String in nodes:
		var depth: int = _depth.get(key, 0)
		var amount: float = clampf(_reveal * levels * 1.4 - depth * 0.9, 0.0, 1.0)
		var item: MartialChartNode = nodes[key]
		item.appear = amount
		item.modulate.a = amount
		var pop: float = 0.85 + 0.15 * ease(amount, 0.4) + (0.12 * sin(amount * PI) if amount < 1.0 else 0.0)
		item.scale = Vector2(pop, pop)


# --- building ------------------------------------------------------------------------------------

func _rebuild() -> void:
	for item: MartialChartNode in nodes.values():
		remove_child(item)
		item.queue_free()
	nodes.clear()
	_depth.clear()
	_max_depth = 0
	for column: MartialChart.Column in chart.columns:
		for item: MartialChart.Entry in column.entries:
			var depth: int = 0
			var at: MartialChart.Entry = item
			while not at.parent.is_empty():
				depth += 1
				at = chart.entry(at.parent)
				if at == null:
					break
			_depth[item.key] = depth
			_max_depth = maxi(_max_depth, depth)
	for column: MartialChart.Column in chart.columns:
		for item: MartialChart.Entry in column.entries:
			var button := MartialChartNode.new()
			add_child(button)
			button.focus_entered.connect(_on_focus.bind(item.key))
			button.pressed.connect(_on_pressed.bind(item.key))
			nodes[item.key] = button
			button.entry = item
	if style == Style.MERIDIAN:
		_split_sides()
	_place(false)


func _on_focus(key: String) -> void:
	if key != chosen_key:
		entry_chosen.emit(key)


func _on_pressed(key: String) -> void:
	if key != chosen_key:
		entry_chosen.emit(key)
	entry_pressed.emit(key)


## Where everything goes for the open skill; `slide`: the buttons move there over a moment.
func _place(slide: bool) -> void:
	_target.clear()
	_titles.clear()
	match style:
		Style.SCROLL:
			_place_scroll()
		Style.MERIDIAN:
			_place_meridian()
		Style.PLUM:
			_place_plum()
	for key: String in _target:
		if not slide or nodes[key].position == Vector2.ZERO:
			nodes[key].position = _target[key]
	_moving = slide
	_relink()
	wire_focus()


## Sets a button up for its place (folded or not) and where it goes so its glyph lands on `glyph`.
func _put(key: String, glyph: Vector2, flip: bool, folded: bool = false, width: float = MartialChartNode.PLAQUE_SIZE.x) -> void:
	var button: MartialChartNode = nodes[key]
	if button.style != style or button.flip != flip or button.folded != folded or button.size.x <= 1.0 or (style == Style.SCROLL and button.size.x != width) or button.shown_label != button.label_text():
		button.folded = folded
		button.setup(button.entry, style, flip, width)
	# A folded bead is no D-pad stop (one beside another sent the focus back and forth): its
	# skill, chosen, opens it. A click on it still chooses it.
	button.focus_mode = Control.FOCUS_NONE if folded else Control.FOCUS_ALL
	_target[key] = glyph - button.glyph_center()


## The glyph an entry will have once settled.
func _glyph_target(key: String) -> Vector2:
	return _target.get(key, Vector2.ZERO) + nodes[key].glyph_center()


## Where a label ends (or starts, flipped) once settled: folded beads go past it.
func _label_edge(key: String) -> float:
	var button: MartialChartNode = nodes[key]
	var at: Vector2 = _target.get(key, Vector2.ZERO)
	return at.x if button.flip else at.x + button.size.x


func _place_scroll() -> void:
	for index: int in chart.columns.size():
		var column: MartialChart.Column = chart.columns[index]
		var x: float = PAD + index * COLUMN_WIDTH
		_titles.append({"text": column.title, "at": Vector2(x, 26)})
		for row: int in column.entries.size():
			var item: MartialChart.Entry = column.entries[row]
			var depth: int = mini(_depth[item.key], 2)
			var width: float = COLUMN_WIDTH - 18 - depth * INDENT
			_put(item.key, Vector2(x + depth * INDENT + 14, TOP + row * ROW_HEIGHT + MartialChartNode.PLAQUE_SIZE.y / 2), false, false, width)
	var rows: int = 0
	for column: MartialChart.Column in chart.columns:
		rows = maxi(rows, column.entries.size())
	_set_canvas(Vector2(PAD * 2 + chart.columns.size() * COLUMN_WIDTH, TOP + rows * ROW_HEIGHT + PAD))


## Where on the seated figure each use's meridian leaves (relative to its centre; x on the right).
static func _body_point(use_id: StringName) -> Vector2:
	match use_id:
		SkillUseIds.FORCE:
			return Vector2(0, 30)
		SkillUseIds.PARRY:
			return Vector2(26, -30)
		SkillUseIds.UNARMED:
			return Vector2(30, 24)
		SkillUseIds.DODGE, SkillUseIds.MOVE:
			return Vector2(66, 62)
		SkillUseIds.MAGIC, SkillUseIds.SPELLS, SkillUseIds.ARRAY, MartialChart.LORE:
			return Vector2(0, -80)
	return Vector2(44, 0)


## 经脉: the longest uses first, each to the lighter side (by their folded rows: a fold opening
## never moves a use across).
func _split_sides() -> void:
	_side.clear()
	var order: Array[MartialChart.Column] = chart.columns.duplicate()
	order.sort_custom(func(a: MartialChart.Column, b: MartialChart.Column) -> bool: return _folded_rows(a) > _folded_rows(b))
	var left: int = 0
	var right: int = 0
	for column: MartialChart.Column in order:
		if left <= right:
			_side[column.use_id] = -1
			left += _folded_rows(column)
		else:
			_side[column.use_id] = 1
			right += _folded_rows(column)


func _folded_rows(column: MartialChart.Column) -> int:
	var rows: int = 0
	for item: MartialChart.Entry in column.entries:
		if not _is_function(item):
			rows += 1
	return rows


## A column as 经脉 and 梅枝 lay it out: each skill with its own functions right under it (基本内功's
## 运功 under 基本内功, not after 封山心法's): ↓ from a skill reaches what choosing it opened.
func _outline(column: MartialChart.Column) -> Array[MartialChart.Entry]:
	var out: Array[MartialChart.Entry] = []
	for item: MartialChart.Entry in column.entries:
		if _is_function(item):
			continue
		out.append(item)
		for function: MartialChart.Entry in column.entries:
			if _is_function(function) and function.parent == item.key:
				out.append(function)
	for item: MartialChart.Entry in column.entries:
		if not out.has(item):
			out.append(item)
	return out


## The rows a column takes now: its skills, and the open skill's functions under it.
func _rows_now(column: MartialChart.Column) -> int:
	var rows: int = 0
	for item: MartialChart.Entry in column.entries:
		if not _is_function(item) or item.parent == _open:
			rows += 1
	return rows


func _place_meridian() -> void:
	var height_of := func(side: int, open_too: bool) -> float:
		var total: float = 0.0
		for column: MartialChart.Column in chart.columns:
			if _side.get(column.use_id, 1) == side:
				total += (_rows_now(column) if open_too else _folded_rows(column)) * MERIDIAN_ROW + MERIDIAN_GAP
		return total
	var widest: float = 0.0
	for key: String in nodes:
		widest = maxf(widest, _font().get_string_size(tr(nodes[key].entry.name) + " 000", HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size()).x)
	# The figure keeps its place as folds open: the height is the tallest a side ever gets.
	# The figure keeps its place whichever fold opens: each side as tall as its folded rows plus the
	# most functions any one skill on it has.
	var tall: float = 340.0
	for side: int in [-1, 1]:
		tall = maxf(tall, height_of.call(side, false) + _most_functions(side) * MERIDIAN_ROW + 40)
	_anchors.clear()
	var middle: float = tall / 2.0
	var half: float = FIGURE_HALF + MERIDIAN_OUT + 2 * MERIDIAN_INDENT + MartialChartNode.GLYPH_RADIUS * 2 + MartialChartNode.LABEL_GAP + widest + 3 * BEAD_STEP + PAD
	_figure_center = Vector2(half, maxf(middle, 200.0))
	for side: int in [-1, 1]:
		var y: float = _figure_center.y - height_of.call(side, true) / 2.0 + MERIDIAN_GAP / 2
		for column: MartialChart.Column in chart.columns:
			if _side.get(column.use_id, 1) != side:
				continue
			var point: Vector2 = _body_point(column.use_id)
			_anchors[column.use_id] = _figure_center + Vector2(point.x * side, point.y)
			var row: int = 0
			for item: MartialChart.Entry in _outline(column):
				var depth: int = mini(_depth[item.key], 2)
				var x: float = _figure_center.x + side * (FIGURE_HALF + MERIDIAN_OUT + depth * MERIDIAN_INDENT)
				if _is_function(item) and item.parent != _open:
					continue
				_put(item.key, Vector2(x, y + row * MERIDIAN_ROW + MERIDIAN_ROW / 2), side < 0)
				row += 1
			_fold_beads(column, side < 0)
			y += row * MERIDIAN_ROW + MERIDIAN_GAP
	_set_canvas(Vector2(half * 2, maxf(tall, _figure_center.y * 2) + 10))


## The most functions one skill on `side` has (its fold open adds that many rows).
func _most_functions(side: int) -> int:
	var most: int = 0
	for column: MartialChart.Column in chart.columns:
		if _side.get(column.use_id, 1) != side:
			continue
		var count: Dictionary[String, int] = {}
		for item: MartialChart.Entry in column.entries:
			if _is_function(item):
				count[item.parent] = count.get(item.parent, 0) + 1
				most = maxi(most, count[item.parent])
	return most


## Folded functions sit as beads in a line past their skill's label.
func _fold_beads(column: MartialChart.Column, flip: bool) -> void:
	var count: Dictionary[String, int] = {}
	for item: MartialChart.Entry in column.entries:
		if not _is_function(item) or item.parent == _open or not _target.has(item.parent):
			continue
		var index: int = count.get(item.parent, 0)
		count[item.parent] = index + 1
		var parent_glyph: Vector2 = _glyph_target(item.parent)
		var edge: float = _label_edge(item.parent)
		var x: float = edge - BEAD_LEAD - index * BEAD_STEP if flip else edge + BEAD_LEAD + index * BEAD_STEP
		_put(item.key, Vector2(x, parent_glyph.y), flip, true)


func _place_plum() -> void:
	var up_height: float = 0.0
	var down_height: float = 0.0
	for index: int in chart.columns.size():
		var reach: float = _plum_reach(chart.columns[index], true)
		if index % 2 == 0:
			up_height = maxf(up_height, reach)
		else:
			down_height = maxf(down_height, reach)
	var limb_y: float = 30 + up_height + 20
	_branch_x.clear()
	var x_at: float = 60.0
	for column: MartialChart.Column in chart.columns:
		_branch_x.append(x_at)
		x_at += BRANCH_SPACING if column.entries.size() > 1 else BRANCH_SPACING * 0.62
	var width: float = x_at + 170
	var height: float = limb_y + down_height + 50
	_limb = PackedVector2Array()
	for i: int in 25:
		var x: float = 16 + (width - 32) * i / 24.0
		_limb.append(Vector2(x, limb_y + 8 * sin(i * 0.7) + 5 * sin(i * 1.9)))
	for index: int in chart.columns.size():
		var column: MartialChart.Column = chart.columns[index]
		var sign_y: float = -1.0 if index % 2 == 0 else 1.0
		var base: Vector2 = Vector2(_branch_x[index], _limb_y(_branch_x[index]))
		var root: MartialChart.Entry = column.entries[0]
		_put(root.key, base, false)
		# A cursor walks out along the branch: each blossom a step on, an open blossom's buds a row each.
		var cursor: Vector2 = base
		var blossom: Vector2 = base
		var buds: int = 0
		var step: int = 0
		for item: MartialChart.Entry in _outline(column):
			if item == root:
				continue
			if not _is_function(item):
				step += 1
				var wobble: float = 6 * sin(step * 1.7 + index)
				blossom = Vector2(cursor.x + BLOSSOM_STEP.x + wobble, cursor.y + sign_y * BLOSSOM_STEP.y)
				_put(item.key, blossom, false)
				cursor = blossom
				buds = 0
			elif item.parent == _open:
				buds += 1
				var at: Vector2 = Vector2(blossom.x + 22 + 6 * buds, blossom.y + sign_y * BUD_ROW * buds)
				_put(item.key, at, false)
				cursor = Vector2(blossom.x, at.y)
		_fold_beads(column, false)
	_set_canvas(Vector2(width, height))


## How far from the limb a column's branch reaches (with the open skill's buds when `open_too`).
func _plum_reach(column: MartialChart.Column, open_too: bool) -> float:
	var reach: float = 20.0
	for item: MartialChart.Entry in column.entries:
		if item.parent.is_empty():
			continue
		if not _is_function(item):
			reach += BLOSSOM_STEP.y
		elif open_too and item.parent == _open:
			reach += BUD_ROW
	return reach + 16


func _limb_y(x: float) -> float:
	for i: int in range(_limb.size() - 1):
		if x >= _limb[i].x and x <= _limb[i + 1].x:
			return lerpf(_limb[i].y, _limb[i + 1].y, (x - _limb[i].x) / (_limb[i + 1].x - _limb[i].x))
	return _limb[0].y if not _limb.is_empty() else 0.0


# --- the D-pad -----------------------------------------------------------------------------------

## Links the entries for the D-pad (DECISIONS「手柄焦点区」) from where they settle: the focus
## opening a fold slides the picture, and a search from where they stood sent it back and forth.
## 谱 by column and row (←/→ to the next column's entry on the same row, its last when shorter);
## 经脉 and 梅枝 to the nearest entry straight that way. Past the edge, focus_exits, else it stops.
func wire_focus() -> void:
	if chart == null:
		return
	var exits: Dictionary[int, Control] = {}
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		var exit: Callable = focus_exits.get(side, Callable())
		var to: Control = exit.call() as Control if exit.is_valid() else null
		exits[side] = to if to != null and FocusNav.can_focus(to) else null
	var links: Dictionary[String, Dictionary] = _grid_links() if style == Style.SCROLL else _nearest_links()
	for key: String in nodes:
		var button: MartialChartNode = nodes[key]
		var link: Dictionary = links.get(key, {})
		for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			var to := link.get(side, exits[side]) as Control
			button.set_focus_neighbor(side, button.get_path_to(to if to != null else button))


## The slide over: the focused entry in view where it came to rest (the scroll followed it where
## it was when it took the focus).
func _reveal_focus() -> void:
	var scroll := get_parent() as ScrollContainer
	var focused: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if scroll != null and focused != null and is_ancestor_of(focused):
		scroll.ensure_control_visible(focused)


## 谱: ↑/↓ within a column; ←/→ to the next column's entry on the same row (its last, shorter).
func _grid_links() -> Dictionary[String, Dictionary]:
	var columns: Array[PackedStringArray] = []
	for column: MartialChart.Column in chart.columns:
		var keys := PackedStringArray()
		for item: MartialChart.Entry in column.entries:
			if nodes.has(item.key):
				keys.append(item.key)
		if not keys.is_empty():
			columns.append(keys)
	var links: Dictionary[String, Dictionary] = {}
	for index: int in columns.size():
		var keys: PackedStringArray = columns[index]
		for row: int in keys.size():
			var link: Dictionary = {}
			if row > 0:
				link[SIDE_TOP] = nodes[keys[row - 1]]
			if row + 1 < keys.size():
				link[SIDE_BOTTOM] = nodes[keys[row + 1]]
			if index > 0:
				link[SIDE_LEFT] = nodes[columns[index - 1][mini(row, columns[index - 1].size() - 1)]]
			if index + 1 < columns.size():
				link[SIDE_RIGHT] = nodes[columns[index + 1][mini(row, columns[index + 1].size() - 1)]]
			links[keys[row]] = link
	return links


## 经脉 / 梅枝: each entry's nearest one each way, from the settled boxes of those that take focus.
func _nearest_links() -> Dictionary[String, Dictionary]:
	var boxes: Dictionary[String, Rect2] = {}
	for key: String in _target:
		if nodes[key].focus_mode == Control.FOCUS_ALL:
			boxes[key] = Rect2(_target[key], nodes[key].size)
	var links: Dictionary[String, Dictionary] = {}
	for key: String in boxes:
		var link: Dictionary = {}
		for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			var best: String = _nearest(key, side, boxes)
			if not best.is_empty():
				link[side] = nodes[best]
		links[key] = link
	return links


## FocusNav.step's rule on settled boxes: of those whose middle lies past the edge that way, one
## sharing a quarter of the height (←/→) or width (↑/↓) wins by distance (a long label's tip
## beside the next branch is no way down); else ←/→ take one within 45°, ↑/↓ keep to their
## meridian or branch.
func _nearest(key: String, side: Side, boxes: Dictionary[String, Rect2]) -> String:
	var origin: Rect2 = boxes[key]
	var across_axis: bool = side == SIDE_LEFT or side == SIDE_RIGHT
	var toward: float = -1.0 if side == SIDE_LEFT or side == SIDE_TOP else 1.0
	var best: String = ""
	var best_score: float = INF
	var best_in_line: bool = false
	for other: String in boxes:
		if other == key:
			continue
		var rect: Rect2 = boxes[other]
		var offset: Vector2 = rect.get_center() - origin.get_center()
		var along: float = (offset.x if across_axis else offset.y) * toward
		var aside: float = absf(offset.y if across_axis else offset.x)
		if along <= (origin.size.x if across_axis else origin.size.y) / 2.0:
			continue
		var overlap: float
		var thinner: float
		if across_axis:
			overlap = minf(rect.end.y, origin.end.y) - maxf(rect.position.y, origin.position.y)
			thinner = minf(rect.size.y, origin.size.y)
		else:
			overlap = minf(rect.end.x, origin.end.x) - maxf(rect.position.x, origin.position.x)
			thinner = minf(rect.size.x, origin.size.x)
		var in_line: bool = overlap >= thinner / 4.0
		if not in_line and (not across_axis or aside > along):
			continue
		var score: float = along + aside * 0.01 if in_line else along + aside * 2.0
		if (in_line and not best_in_line) or (in_line == best_in_line and score < best_score):
			best = other
			best_score = score
			best_in_line = in_line
	return best


# --- links ---------------------------------------------------------------------------------------

## The links from where the buttons are now (they follow a sliding fold).
func _relink() -> void:
	_links.clear()
	if chart == null:
		return
	for column: MartialChart.Column in chart.columns:
		# 梅枝: a blossom grows from the one before it on the branch, a bud from the bud before it.
		var last_blossom: String = ""
		var last_bud: String = ""
		for item: MartialChart.Entry in column.entries:
			if style != Style.SCROLL and _is_function(item) and item.parent != _open:
				continue # a folded bead: no link of its own
			if item.parent.is_empty() or not nodes.has(item.parent):
				if style == Style.MERIDIAN and _anchors.has(column.use_id):
					var side: int = _side.get(column.use_id, 1)
					_add_link("", item.key, _curve(_anchors[column.use_id], glyph_at(item.key), side))
				last_blossom = item.key
				continue
			var from: Vector2 = glyph_at(item.parent)
			var to: Vector2 = glyph_at(item.key)
			match style:
				Style.SCROLL:
					from += Vector2(0, 8)
					_add_link(item.parent, item.key, PackedVector2Array([from, Vector2(from.x, to.y), to - Vector2(8, 0)]))
				Style.MERIDIAN:
					var side: int = _side.get(column.use_id, 1)
					var lane: float = from.x + side * MERIDIAN_INDENT * 0.5
					_add_link(item.parent, item.key, PackedVector2Array([from, Vector2(lane, from.y + MartialChartNode.GLYPH_RADIUS), Vector2(lane, to.y - 6), to - Vector2(side * MartialChartNode.GLYPH_RADIUS, 0)]))
				Style.PLUM:
					if _is_function(item):
						var bud_from: Vector2 = glyph_at(last_bud) if not last_bud.is_empty() else from
						_add_link(item.parent, item.key, _bough(bud_from, to, 0.25))
						last_bud = item.key
					else:
						var stem: Vector2 = glyph_at(last_blossom) if not last_blossom.is_empty() else from
						_add_link(item.parent, item.key, _bough(stem, to))
						last_blossom = item.key
						last_bud = ""
	_relight()


func _add_link(from: String, to: String, points: PackedVector2Array) -> void:
	_links.append({"from": from, "to": to, "points": points, "depth": _depth.get(to, 0), "lit": false, "chosen": false, "status": MartialChart.Status.LEARNED})


## Which links 真气 runs along: both ends learned; brighter on the way to the chosen entry.
func _relight() -> void:
	var on_path: Dictionary[String, bool] = {}
	if chart != null and not chosen_key.is_empty():
		for item: MartialChart.Entry in chart.path_to(chosen_key):
			on_path[item.key] = true
	for link: Dictionary in _links:
		var a: MartialChart.Entry = chart.entry(link.from) if not link.from.is_empty() else null
		var b: MartialChart.Entry = chart.entry(link.to)
		link.lit = b != null and b.status == MartialChart.Status.LEARNED and (a == null or a.status == MartialChart.Status.LEARNED)
		link.chosen = on_path.has(link.to) and (link.from.is_empty() or on_path.has(link.from))
		link.status = b.status if b != null else MartialChart.Status.SEALED


## A meridian: leaves `from` sideways (`side`), bends, comes into `to` level.
func _curve(from: Vector2, to: Vector2, side: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var reach: float = absf(to.x - from.x)
	var c1: Vector2 = from + Vector2(side * reach * 0.55, 0)
	var c2: Vector2 = to - Vector2(side * reach * 0.45, 0)
	for i: int in 21:
		var t: float = i / 20.0
		var u: float = 1.0 - t
		out.append(from * u * u * u + c1 * 3 * u * u * t + c2 * 3 * u * t * t + to * t * t * t)
	return out


## A crooked stretch of branch from `from` to `to`.
func _bough(from: Vector2, to: Vector2, bend: float = 0.18) -> PackedVector2Array:
	var out := PackedVector2Array()
	var normal: Vector2 = (to - from).orthogonal().normalized()
	var turn: float = 0.6 if (int(round(from.x)) % 2) == 0 else -0.6
	for i: int in 9:
		var t: float = i / 8.0
		out.append(from.lerp(to, t) + normal * sin(t * PI) * from.distance_to(to) * bend * turn)
	return out


# --- drawing -------------------------------------------------------------------------------------

func _draw() -> void:
	if chart == null:
		return
	match style:
		Style.SCROLL:
			_draw_scroll_back()
		Style.MERIDIAN:
			_draw_figure()
		Style.PLUM:
			_draw_limb()
	for link: Dictionary in _links:
		_draw_link(link)
	_draw_motes()
	_draw_effects()


func _font() -> Font:
	return get_theme_font("font", "Label")


func _font_size() -> int:
	return get_theme_font_size("font_size", "Label")


func _draw_scroll_back() -> void:
	for index: int in _titles.size():
		var title: Dictionary = _titles[index]
		var x: float = title.at.x
		if index > 0:
			var groove: Color = UiPalette.OUTLINE
			groove.a = 0.55
			draw_line(Vector2(x - 8, 8), Vector2(x - 8, size.y - 8), groove, 2.0)
		var text_value: String = tr(title.text)
		var width: float = _font().get_string_size(text_value, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size()).x
		var tab := Rect2(Vector2(x, 6), Vector2(width + 18, 28))
		draw_rect(tab, UiPalette.LACQUER_SIDE)
		draw_rect(Rect2(tab.position, Vector2(tab.size.x, 3)), UiPalette.LACQUER)
		draw_string(_font(), Vector2(x + 9, 27), text_value, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size(), UiPalette.LIGHT_TEXT)


## 经脉: a cultivator sitting in the lotus seat, hands at the 丹田, the 气海 breathing round him.
func _draw_figure() -> void:
	var c: Vector2 = _figure_center
	var breath: float = 0.5 + 0.5 * sin(_clock * 1.4)
	# The 气海: slow rings and a ring of twelve ticks turning.
	for i: int in 3:
		var ring: Color = UiPalette.LANTERN
		ring.a = 0.045 + 0.03 * breath
		draw_arc(c + Vector2(0, 10), 84.0 + i * 34 + breath * 5, 0, TAU, 64, ring, 2.0)
	for i: int in 12:
		var a: float = TAU * i / 12.0 + _clock * 0.08
		var tick: Color = UiBlocks.GILT
		tick.a = 0.22
		draw_line(c + Vector2(0, 10) + Vector2.from_angle(a) * 150, c + Vector2(0, 10) + Vector2.from_angle(a) * 160, tick, 2.0)
	var halo: Color = UiPalette.LANTERN
	halo.a = 0.08 + 0.05 * breath
	draw_circle(c + Vector2(0, -76), 34, halo)
	var robe := Color("2a1d16")
	var robe_dark := Color("1a120d")
	var rim: Color = UiBlocks.GILT
	rim.a = 0.7
	var fold: Color = UiBlocks.GILT
	fold.a = 0.28
	# The seat: a low round mat.
	draw_colored_polygon(_ellipse(c + Vector2(0, 74), Vector2(96, 16), 28), Color("3a2418"))
	draw_polyline(_ellipse(c + Vector2(0, 74), Vector2(96, 16), 28, true), Color(UiPalette.OUTLINE, 0.9), 2.0)
	# Crossed legs under the robe.
	var legs := PackedVector2Array([c + Vector2(-86, 66), c + Vector2(-70, 44), c + Vector2(-30, 36), c + Vector2(0, 42), c + Vector2(30, 36), c + Vector2(70, 44), c + Vector2(86, 66), c + Vector2(40, 78), c + Vector2(-40, 78)])
	draw_colored_polygon(legs, robe_dark)
	draw_polyline(_closed(legs), rim, 2.0)
	draw_line(c + Vector2(-56, 58), c + Vector2(22, 48), fold, 2.0)
	draw_line(c + Vector2(56, 58), c + Vector2(-8, 50), fold, 2.0)
	# The robe: shoulders to the lap, wide at the hem.
	var body := PackedVector2Array([c + Vector2(-34, -52), c + Vector2(34, -52), c + Vector2(46, -36), c + Vector2(50, 40), c + Vector2(-50, 40), c + Vector2(-46, -36)])
	draw_colored_polygon(body, robe)
	draw_polyline(_closed(body), rim, 2.0)
	# The sleeves fall from the shoulders and meet over the lap.
	for side: int in [-1, 1]:
		var sleeve := PackedVector2Array([c + Vector2(side * 36, -50), c + Vector2(side * 58, -30), c + Vector2(side * 66, 8), c + Vector2(side * 58, 34), c + Vector2(side * 22, 34), c + Vector2(side * 30, 4), c + Vector2(side * 34, -26)])
		draw_colored_polygon(sleeve, robe.lightened(0.06))
		draw_polyline(_closed(sleeve), rim, 2.0)
		draw_line(c + Vector2(side * 50, -18), c + Vector2(side * 56, 22), fold, 2.0)
	# Hands in the 丹田 seal.
	draw_circle(c + Vector2(0, 28), 9, Color("c9a27a"))
	draw_arc(c + Vector2(0, 28), 9, 0, TAU, 16, Color(UiPalette.OUTLINE, 0.8), 2.0)
	# The crossed collar and the sash.
	draw_polyline(PackedVector2Array([c + Vector2(-16, -52), c + Vector2(6, -18)]), rim, 2.0)
	draw_polyline(PackedVector2Array([c + Vector2(16, -52), c + Vector2(-2, -24)]), rim, 2.0)
	draw_rect(Rect2(c + Vector2(-34, 4), Vector2(68, 6)), Color("6b1c12"))
	# Neck, head, topknot and pin.
	draw_rect(Rect2(c + Vector2(-7, -64), Vector2(14, 14)), Color("b08866"))
	draw_circle(c + Vector2(0, -78), 17, Color("c9a27a"))
	draw_arc(c + Vector2(0, -78), 17, 0, TAU, 24, Color(UiPalette.OUTLINE, 0.9), 2.0)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-17, -80), c + Vector2(-14, -92), c + Vector2(0, -97), c + Vector2(14, -92), c + Vector2(17, -80), c + Vector2(8, -88), c + Vector2(-8, -88)]), Color("1d1410"))
	draw_circle(c + Vector2(0, -100), 7, Color("1d1410"))
	draw_line(c + Vector2(-12, -101), c + Vector2(12, -99), UiBlocks.GILT, 2.0)
	# Closed eyes.
	draw_line(c + Vector2(-9, -77), c + Vector2(-3, -76), Color("3b2416"), 2.0)
	draw_line(c + Vector2(3, -76), c + Vector2(9, -77), Color("3b2416"), 2.0)
	# The 任脉 down the middle and the 丹田 glowing with each breath.
	var vessel: Color = UiPalette.LANTERN
	vessel.a = 0.3 + 0.2 * breath
	draw_line(c + Vector2(0, -60), c + Vector2(0, 26), vessel, 2.0)
	for y: float in [-44.0, -20.0, 4.0]:
		draw_circle(c + Vector2(0, y), 2.5, vessel)
	var core: Color = UiPalette.LANTERN
	core.a = 0.3 + 0.35 * breath
	draw_circle(c + Vector2(0, 30), 12 + 4 * breath, core)
	draw_circle(c + Vector2(0, 30), 5, UiPalette.LANTERN)
	for use_id: StringName in _anchors:
		var glow: Color = UiPalette.GOLD
		glow.a = 0.4
		draw_circle(_anchors[use_id], 6, glow)
		draw_circle(_anchors[use_id], 3, UiPalette.LANTERN)


static func _ellipse(centre: Vector2, radii: Vector2, points: int, closed: bool = false) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i: int in points + (1 if closed else 0):
		var a: float = TAU * i / points
		out.append(centre + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	return out


static func _closed(points: PackedVector2Array) -> PackedVector2Array:
	var out: PackedVector2Array = points.duplicate()
	out.append(points[0])
	return out


func _draw_limb() -> void:
	var bark := Color("3b2416")
	var bark_light := Color("6b4128")
	if _limb.size() > 1:
		var grown: int = int(ceil((_limb.size() - 1) * clampf(_reveal * 2.0, 0.0, 1.0))) + 1
		var shown: PackedVector2Array = _limb.slice(0, mini(grown, _limb.size()))
		if shown.size() > 1:
			draw_polyline(shown, Color("1d120b"), 13.0)
			draw_polyline(shown, bark, 10.0)
			draw_polyline(shown, bark_light, 3.0)


## How much of a link shows during the opening.
func _grown(link: Dictionary) -> float:
	var levels: float = float(_max_depth + 1)
	return clampf(_reveal * levels * 1.4 - (link.depth - 1) * 0.9 - 0.2, 0.0, 1.0)


func _draw_link(link: Dictionary) -> void:
	var points: PackedVector2Array = link.points
	var grown: float = _grown(link)
	if grown <= 0.0 or points.size() < 2:
		return
	var shown: PackedVector2Array = _partial(points, grown)
	var status: int = link.status
	match style:
		Style.SCROLL:
			if link.lit:
				draw_polyline(shown, UiPalette.OUTLINE, 5.0)
				draw_polyline(shown, UiBlocks.GILT if link.chosen else UiBlocks.GILT.darkened(0.35), 2.0)
			else:
				_dashed_poly(shown, UiPalette.DIM if status == MartialChart.Status.OPEN else UiPalette.DIM.darkened(0.35), 2.0)
		Style.MERIDIAN:
			if link.lit:
				var glow: Color = UiPalette.LANTERN
				glow.a = 0.22 if link.chosen else 0.08
				draw_polyline(shown, glow, 7.0)
				draw_polyline(shown, UiPalette.GOLD if link.chosen else UiPalette.GOLD.darkened(0.35), 2.0)
			else:
				_dashed_poly(shown, UiPalette.DIM.darkened(0.2), 1.5)
		Style.PLUM:
			var thick: float = 6.0 if link.depth <= 1 else 3.0
			draw_polyline(shown, Color("1d120b"), thick + 3)
			draw_polyline(shown, Color("4a2c1c") if status != MartialChart.Status.SEALED else Color("2e1d14"), thick)
			if link.chosen:
				var hint: Color = MartialChartNode.PETAL
				hint.a = 0.35
				draw_polyline(shown, hint, 2.0)


func _partial(points: PackedVector2Array, amount: float) -> PackedVector2Array:
	if amount >= 1.0:
		return points
	var total: float = 0.0
	for i: int in range(points.size() - 1):
		total += points[i].distance_to(points[i + 1])
	var want: float = total * amount
	var out := PackedVector2Array([points[0]])
	for i: int in range(points.size() - 1):
		var piece: float = points[i].distance_to(points[i + 1])
		if want <= piece:
			out.append(points[i].lerp(points[i + 1], want / maxf(piece, 0.001)))
			break
		want -= piece
		out.append(points[i + 1])
	return out


func _dashed_poly(points: PackedVector2Array, colour: Color, width: float) -> void:
	for i: int in range(points.size() - 1):
		MartialChartNode.dashed(self, points[i], points[i + 1], colour, width, 5.0, 4.0)


func _point_along(points: PackedVector2Array, t: float) -> Vector2:
	var total: float = 0.0
	for i: int in range(points.size() - 1):
		total += points[i].distance_to(points[i + 1])
	var want: float = total * clampf(t, 0.0, 1.0)
	for i: int in range(points.size() - 1):
		var piece: float = points[i].distance_to(points[i + 1])
		if want <= piece:
			return points[i].lerp(points[i + 1], want / maxf(piece, 0.001))
		want -= piece
	return points[points.size() - 1]


## 真气 along the learned links, from the root outwards; more on the way to the chosen entry.
func _draw_motes() -> void:
	if _reveal < 1.0:
		return
	for index: int in _links.size():
		var link: Dictionary = _links[index]
		if not link.lit:
			continue
		var count: int = 3 if link.chosen else 1
		var speed: float = 0.55 if link.chosen else 0.3
		for i: int in count:
			var t: float = fposmod(_clock * speed + float(i) / count + index * 0.37, 1.0)
			var at: Vector2 = _point_along(link.points, t)
			var fade: float = sin(t * PI)
			if style == Style.PLUM:
				draw_rect(Rect2(at - Vector2(1, 1), Vector2(2, 2)), Color(1, 0.95, 0.8, 0.7 * fade))
				continue
			var glow: Color = UiPalette.LANTERN
			glow.a = 0.25 * fade
			draw_circle(at, 5.0, glow)
			var core: Color = UiPalette.LANTERN
			core.a = 0.9 * fade
			draw_rect(Rect2(at - Vector2(1.5, 1.5), Vector2(3, 3)), core)


func _draw_effects() -> void:
	for effect: Dictionary in _effects:
		var k: float = effect.t / effect.life
		match effect.kind:
			"spark":
				var colour: Color = effect.colour
				colour.a = 1.0 - k
				var side: float = effect.size
				draw_rect(Rect2(effect.at - Vector2(side, side) / 2, Vector2(side, side)), colour)
			"ring":
				var ring: Color = UiPalette.LANTERN
				ring.a = 0.8 * (1.0 - k)
				draw_arc(effect.at, 10 + 40 * ease(k, 0.4), 0, TAU, 32, ring, 3.0 * (1.0 - k) + 1)
			"text":
				var colour: Color = UiPalette.LANTERN
				colour.a = 1.0 - maxf(0.0, k - 0.6) / 0.4
				var at: Vector2 = effect.at + Vector2(0, -30 * ease(k, 0.5))
				var width: float = _font().get_string_size(effect.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size()).x
				draw_string_outline(_font(), at - Vector2(width / 2, 0), effect.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size(), 4, Color(UiPalette.OUTLINE, colour.a))
				draw_string(_font(), at - Vector2(width / 2, 0), effect.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size(), colour)
			"run":
				if effect.t < 0.0:
					continue
				var head: float = clampf(effect.t / effect.life, 0.0, 1.0)
				for j: int in 5:
					var at: Vector2 = _point_along(effect.points, head - j * 0.05)
					var glow: Color = UiPalette.LANTERN
					glow.a = 0.8 - j * 0.15
					draw_circle(at, 4.0 - j * 0.6, glow)
			"petal":
				var at: Vector2 = effect.at + Vector2(effect.drift * k * 9 + 14 * sin(effect.t * 1.3), effect.t * 34)
				if at.y > size.y + 10:
					continue
				var colour: Color = MartialChartNode.PETAL
				colour.a = 0.8
				var spin: float = effect.spin + effect.t * 1.5
				draw_colored_polygon(PackedVector2Array([at + Vector2.from_angle(spin) * 4, at + Vector2.from_angle(spin + 2.2) * 2.5, at + Vector2.from_angle(spin + PI) * 3, at + Vector2.from_angle(spin - 2.2) * 2.5]), colour)
