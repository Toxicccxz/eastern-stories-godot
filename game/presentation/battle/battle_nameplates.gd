class_name BattleNameplates
extends Control

## 战斗演出 E (DECISIONS「战斗演出 E」): a name plate under each fighter's feet where they stand —
## the card that stands with its person (owner 2026-11-08: the cards and the two sides did not
## read). Each plate: the name in its side's colour (the player's side 铜绿, the other 朱漆), a
## thin 气 bar as the person's card shows it, gold around the current target, a seal for the public
## opening or 倒 / 亡, an hourglass for a separate queued target. Those in a
## back rank (standing behind another) wear a thin plate over their head instead; plates still on
## one another (a crowd) move to the nearest free place (lay_out()), so no two ever overlap. A click on an enemy's plate makes them the target; the hover is their
## card's. Presentation only.

signal target_requested(participant_id: StringName)

const FRONT_SIZE: Vector2 = Vector2(142, 34)
const BACK_SIZE: Vector2 = Vector2(138, 32)
const MIN_WIDTH: float = 124.0
## On short screens a dense rank can still show a number, a short name and a seal.
const COMPACT_WIDTH: float = 94.0
## At least this far apart (px), plate from plate.
const PLATE_GAP: float = 4.0
## Under the feet / over the head (units over the figure's feet).
const UNDER_PX: float = 6.0
const HEAD_RISE: float = 2.15
const BAR_BACK: Color = Color("0d0805")
const BAR_FILL: Color = Color("f35d48")
const BAR_FILL_MINE: Color = Color("f2c25c")
const PLATE: Color = Color("1d120bf2")
const LOCK: Color = Color("ffd477")
const SHADOW: Color = Color("0a090acc")
const LOCK_SECONDS: float = 0.24
const DIMMED: Color = Color(0.6, 0.6, 0.6, 0.75)

## Each plate: id -> Plate.
var _plates: Dictionary[StringName, Plate] = {}
## The last lay_out(): its boxes and ranks, and where it put them (each frame the same while
## no one and no camera moved).
var _laid_from: Array = []
var _laid: Array[Rect2] = []
var view: WorldVoxelView
var opening: BattleStageOpening
var field: Control
var titles: BattleMoveTitles
var _target: StringName = &""
var _snap: float = 0.0
var _from: StringName
var _threat: StringName
var _victim: StringName
var _travel: float = 0.0


## The gold line points to the ordinary blow's preview. The red one only follows a
## known threat's current target. A change of target never changes its destination.
func threads(player: StringName, threat: StringName, victim: StringName, waiting: bool) -> void:
	_from = player if waiting else &""
	_threat = threat if waiting else &""
	_victim = victim if waiting else &""


func _thread(source: StringName, destination: StringName, colour: Color, bow: float) -> void:
	var start: Plate = _plates.get(source)
	var finish: Plate = _plates.get(destination)
	if start == null or finish == null or not start.visible or not finish.visible or start == finish:
		return
	var a: Vector2 = start.ground - Vector2(0, 7)
	var b: Vector2 = finish.ground - Vector2(0, 7)
	var span: float = a.distance_to(b)
	if span < 65:
		return
	var normal: Vector2 = (b - a).normalized().orthogonal()
	var mid: Vector2 = a.lerp(b, 0.5) + normal * bow * minf(78, span * 0.19)
	var path := PackedVector2Array()
	var gap: float = minf(0.28, 26.0 / span)
	for i: int in 33:
		var t: float = lerpf(gap, 1.0 - gap, i / 32.0)
		path.append(a.lerp(mid, t).lerp(mid.lerp(b, t), t))
	draw_polyline(path, Color(SHADOW, 0.65), 3.0, true)
	draw_polyline(path, Color(colour, 0.75), 1.5, true)
	for i: int in 8:
		var k: float = (i + _travel) * 4.0
		var dot: Vector2 = path[int(k)].lerp(path[int(k) + 1], fmod(k, 1.0))
		draw_circle(dot, 1.6, colour)
	var tip: Vector2 = path[-1]
	var dir: Vector2 = (tip - path[-2]).normalized()
	draw_colored_polygon(PackedVector2Array([tip + dir * 4, tip - dir * 6 + dir.orthogonal() * 4, tip - dir * 6 - dir.orthogonal() * 4]), colour)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Keep the queued order separate from the target of the next order.
func present(values: Array[BattleParticipantProjection], cards: Array[BattleParticipantCard], current: StringName, planned: StringName, p_view: WorldVoxelView, p_opening: BattleStageOpening) -> void:
	view = p_view
	opening = p_opening
	if _target != current:
		_target = current
		_snap = LOCK_SECONDS if BattlePace.hit_flash else 0.0
	var seen: Dictionary[StringName, bool] = {}
	var sides: Dictionary = BattleArena.data().get("sides", {})
	for index: int in values.size():
		var value: BattleParticipantProjection = values[index]
		var id: StringName = value.participant_id
		seen[id] = true
		var plate: Plate = _plates.get(id)
		if plate == null:
			plate = Plate.new()
			plate.name = "Plate_" + String(id)
			plate.participant_id = id
			plate.clicked.connect(func(who: StringName) -> void: target_requested.emit(who))
			add_child(plate)
			_plates[id] = plate
		var hostile: bool = value.hostile_to_player
		var card: BattleParticipantCard = cards[index]
		plate.title = value.fighter_name()
		plate.hostile = hostile
		plate.current = id == current
		plate.planned = id == planned and id != current
		plate.crowd = values.size() > 2
		plate.pickable = hostile and (value.targetable or value.knockout != null)
		plate.edge = Color(String(sides.get("theirs" if hostile else "mine", "c8402a" if hostile else "b0793c")))
		plate.name_colour = Color(String(sides.get("name_theirs" if hostile else "name_mine", "f39a80" if hostile else "f2deb2")))
		plate.card = card
		plate.mouse_filter = Control.MOUSE_FILTER_STOP if plate.pickable else Control.MOUSE_FILTER_IGNORE
		plate.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if plate.pickable else Control.CURSOR_ARROW
		plate.tooltip_text = card.target_button.tooltip_text
		if plate.planned:
			plate.tooltip_text = BattleWords.planned_target() + "\n" + plate.tooltip_text
		plate.queue_redraw()
	for id: StringName in _plates.keys():
		if not seen.has(id):
			_plates[id].queue_free()
			_plates.erase(id)
	_place()


## Every plate gone (the fight is over).
func clear() -> void:
	for plate: Plate in _plates.values():
		plate.queue_free()
	_plates.clear()
	_target = &""
	_snap = 0.0
	queue_redraw()
	view = null


## `id`'s plate, or null (tests).
func plate(id: StringName) -> Control:
	return _plates.get(id)


## A short glint on the actual speaker's plate, even if another ally owns the banner.
func strike(id: StringName) -> void:
	var who: Plate = _plates.get(id)
	if who != null and who.crowd and BattlePace.hit_flash:
		who.glint = 1.0


## The plates shown now (tests): id -> [rect, back rank].
func shown() -> Dictionary:
	var result: Dictionary = {}
	for id: StringName in _plates:
		if _plates[id].visible:
			result[id] = [_plates[id].get_rect(), _plates[id].back]
	return result


func _process(delta: float) -> void:
	_travel = fmod(_travel + delta * 1.75, 1.0) if BattlePace.hit_flash else 0.0
	_snap = maxf(0.0, _snap - delta)
	for who: Plate in _plates.values():
		who.glint = maxf(0.0, who.glint - delta * 3.0)
	_place()


func _place() -> void:
	# A map change during the fight's closing hold takes the view (and its camera) out of the tree.
	var shown: bool = view != null and is_instance_valid(view) and view.camera != null and view.camera.is_inside_tree() and view.placing() and (opening == null or not opening.running())
	var placed: Array[Plate] = []
	var boxes: Array[Rect2] = []
	var backs: Array[bool] = []
	for id: StringName in _plates:
		var plate: Plate = _plates[id]
		# Only those standing on the stage (one never seated stands on the map under it).
		if not shown or not view.actors.has(id) or view.placed_at(id) == null:
			plate.visible = false
			continue
		var actor: Node3D = view.actors[id]
		plate.feet = view.camera.unproject_position(actor.global_position)
		var model := actor.get_child(0) as Node3D if actor.get_child_count() > 0 else actor
		plate.ground = view.camera.unproject_position(Vector3(model.global_position.x, actor.global_position.y, model.global_position.z))
		plate.head = view.camera.unproject_position(actor.global_position + Vector3.UP * HEAD_RISE)
		plate.back = opening != null and opening.back_rank(id)
		var plate_size: Vector2 = BACK_SIZE if plate.back else FRONT_SIZE
		var at: Vector2
		if plate.back:
			at = plate.head - Vector2(plate_size.x * 0.5, plate_size.y)
		else:
			at = plate.feet + Vector2(-plate_size.x * 0.5, UNDER_PX)
		placed.append(plate)
		# The viewport's own coordinates, as BattleMoveTitles places the names over heads.
		boxes.append(Rect2(at, plate_size))
		backs.append(plate.back)
	var limits := Rect2()
	if is_instance_valid(field):
		limits = field.get_global_rect().grow(-6)
		limits.position -= global_position
	var key: Array = [boxes, backs, limits]
	if key != _laid_from:
		_laid_from = key
		_laid = lay_out(boxes, backs, limits)
	var laid: Array[Rect2] = _laid
	for index: int in placed.size():
		var plate: Plate = placed[index]
		plate.position = laid[index].position
		plate.size = laid[index].size
		plate.visible = true
		plate.modulate.a = 0.16 if plate.back and is_instance_valid(titles) and titles.covers(laid[index]) else 1.0
		plate.queue_redraw()
	queue_redraw()


## Broken rings at the feet tie a displaced plate back to the right fighter. A change of
## target draws the gold ring in once. Only the actual selection keeps the two gold points.
func _draw() -> void:
	if not _from.is_empty():
		_thread(_from, _target, LOCK, -0.55)
		_thread(_threat, _victim, Color("ff603c"), -1.0)
	for plate: Plate in _plates.values():
		if not plate.visible or not is_instance_valid(plate.card):
			continue
		var hover: bool = plate.pickable and plate.hovered
		if plate.crowd and plate.back:
			var tail: Vector2 = plate.position + Vector2(plate.size.x * 0.5, plate.size.y)
			if tail.distance_to(plate.head) > 10.0:
				draw_line(tail, plate.head, SHADOW, 3.0, true)
				draw_line(tail, plate.head, LOCK if plate.current else plate.name_colour, 1.0, true)
		if not (plate.current or hover) or not plate.card.fallen_text().is_empty():
			continue
		var colour: Color = LOCK if plate.current else Color.WHITE
		var snap: float = pow(_snap / LOCK_SECONDS, 2.0) if plate.current else 0.0
		var radius: float = clampf((plate.feet.y - plate.head.y) * 0.32, 18.0, 59.0)
		radius *= 1.0 + 0.5 * snap
		draw_set_transform(plate.ground, 0.0, Vector2(1.0, 0.41))
		for start: float in [0.0, PI]:
			var angle: float = start + snap * 1.4
			draw_arc(Vector2.ZERO, radius, angle + 0.18, angle + PI - 0.18, 32, SHADOW, 7.0, true)
			draw_arc(Vector2.ZERO, radius, angle + 0.18, angle + PI - 0.18, 32, colour, 3.5, true)
			if plate.current:
				draw_arc(Vector2.ZERO, radius + 5.0, angle + 0.38, angle + 1.7, 18, colour, 1.7, true)
		draw_set_transform(Vector2.ZERO)
		if plate.current:
			for side: float in [-1.0, 1.0]:
				var tip: Vector2 = plate.ground + Vector2(side * (radius - 3.0), 0)
				var end: Vector2 = tip + Vector2(side * 11.0, 0)
				draw_colored_polygon(PackedVector2Array([tip, end + Vector2(0, -4), end + Vector2(0, 4)]), LOCK)


## Where the plates go, from `boxes` (each at its person: under the feet, or over the head when
## `backs` says a back rank): plates of one rank closer than their width narrowed to fit (at
## least MIN_WIDTH, the name cut); then any still on one another moved off, each in turn to the
## nearest free place (a front plate not up over its person, a back one not down onto them), so
## no two plates ever overlap (a crowd of one kind: owner 2026-11-11, five 黑冠巨蟒).
static func lay_out(boxes: Array[Rect2], backs: Array[bool], limits: Rect2 = Rect2()) -> Array[Rect2]:
	var laid: Array[Rect2] = boxes.duplicate()
	for back: bool in [false, true]:
		var row: Array[int] = []
		for index: int in laid.size():
			if backs[index] == back:
				row.append(index)
		row.sort_custom(func(a: int, b: int) -> bool: return laid[a].get_center().x < laid[b].get_center().x)
		# If the whole rank just misses fitting between the banners, divide that space
		# evenly. Stacking one more plate here would put it over a fighter's face.
		if limits.has_area() and row.size() > 1:
			var slot: float = floorf((limits.size.x + PLATE_GAP) / float(row.size()))
			if slot >= COMPACT_WIDTH + PLATE_GAP and slot < MIN_WIDTH + PLATE_GAP:
				for at: int in row.size():
					laid[row[at]].size.x = slot - PLATE_GAP
					laid[row[at]].position.x = limits.position.x + slot * at
				continue
		for at: int in range(1, row.size()):
			var before: int = row[at - 1]
			var gap: float = laid[row[at]].get_center().x - laid[before].get_center().x
			var width: float = maxf(MIN_WIDTH, minf(laid[row[at]].size.x, gap - PLATE_GAP))
			for index: int in [before, row[at]]:
				if laid[index].size.x > width:
					var middle: float = laid[index].get_center().x
					laid[index].size.x = width
					laid[index].position.x = middle - width * 0.5
	# Front plates first (left to right), then the back ones: the earlier stay where they are.
	var order: Array[int] = []
	order.assign(range(laid.size()))
	order.sort_custom(func(a: int, b: int) -> bool:
		if backs[a] != backs[b]:
			return not backs[a]
		return laid[a].get_center().x < laid[b].get_center().x)
	var settled: Array[Rect2] = []
	for index: int in order:
		laid[index] = _free_place(laid[index], backs[index], settled, limits)
		settled.append(laid[index])
	for index: int in laid.size():
		laid[index].position = laid[index].position.round()
	return laid


## `box` where it is if it is clear of `taken` (with PLATE_GAP between), else the nearest clear
## place made of the edges of those in the way: a front plate moves sideways or down, a back one
## sideways or up (a step the wrong way costs three times as much).
static func _free_place(box: Rect2, back: bool, taken: Array[Rect2], limits: Rect2) -> Rect2:
	if limits.has_area():
		box.position = box.position.clamp(limits.position, (limits.end - box.size).max(limits.position))
	if _clear(box, taken):
		return box
	var xs: Array[float] = [box.position.x]
	var ys: Array[float] = [box.position.y]
	for other: Rect2 in taken:
		xs.append(other.position.x - box.size.x - PLATE_GAP)
		xs.append(other.end.x + PLATE_GAP)
		ys.append(other.position.y - box.size.y - PLATE_GAP)
		ys.append(other.end.y + PLATE_GAP)
	var best := Rect2()
	var best_cost: float = INF
	for x: float in xs:
		for y: float in ys:
			var dy: float = y - box.position.y
			var wrong_way: bool = dy > 0.0 if back else dy < 0.0
			var cost: float = absf(x - box.position.x) + absf(dy) * (3.0 if wrong_way else 1.0)
			if cost >= best_cost:
				continue
			var candidate := Rect2(Vector2(x, y), box.size)
			if limits.has_area() and not limits.encloses(candidate):
				continue
			if _clear(candidate, taken):
				best = candidate
				best_cost = cost
	# If even a full row cannot fit, keep the controls clear.
	return best if best_cost < INF else box


static func _clear(box: Rect2, taken: Array[Rect2]) -> bool:
	var padded: Rect2 = box.grow(PLATE_GAP * 0.5 - 0.01)
	for other: Rect2 in taken:
		if padded.intersects(other.grow(PLATE_GAP * 0.5 - 0.01)):
			return false
	return true


## One plate (drawn, not built of nodes).
class Plate extends Control:
	signal clicked(participant_id: StringName)
	var participant_id: StringName
	var title: String = ""
	var hostile: bool = false
	var current: bool = false
	var planned: bool = false
	var crowd: bool = false
	var hovered: bool = false
	var feet: Vector2
	var ground: Vector2
	var glint: float = 0.0
	var head: Vector2
	var pickable: bool = false
	var back: bool = false
	var edge: Color = UiPalette.OURS
	var name_colour: Color = UiPalette.BONE
	var card: BattleParticipantCard

	func _ready() -> void:
		mouse_entered.connect(func() -> void: hovered = true)
		mouse_exited.connect(func() -> void: hovered = false)

	func _gui_input(event: InputEvent) -> void:
		var button := event as InputEventMouseButton
		if pickable and button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
			clicked.emit(participant_id)
			accept_event()

	func _draw() -> void:
		if not is_instance_valid(card):
			return
		var box := Rect2(Vector2.ZERO, size)
		var tint: Color = Color.WHITE if (pickable or not hostile or current) else DIMMED
		var frame: Color = LOCK if current else Color.WHITE if pickable and hovered else edge * tint
		var cut := BattleMovePlaque.cut_box(box, 5.0, 5.0)
		draw_colored_polygon(cut, PLATE * tint)
		cut.append(cut[0])
		draw_polyline(cut, SHADOW, 4.0, true)
		draw_polyline(cut, frame, 2.0 if current else 1.2, true)
		if glint > 0.0:
			var spark := Vector2(lerpf(7.0, size.x - 7.0, glint if hostile else 1.0 - glint), 0.0)
			draw_colored_polygon(cut.slice(0, 8), Color(name_colour, glint * 0.22))
			draw_line(spark - Vector2(9, 0), spark + Vector2(9, 0), Color(Color.WHITE, glint), 3.0, true)
			draw_line(spark - Vector2(0, 5), spark + Vector2(0, 5), Color(Color.WHITE, glint), 2.0, true)
		var font: Font = get_theme_default_font()
		var font_size: int = GameTheme.BODY_SIZE
		var bar_height: float = 4.0 if back else 5.0
		var bar := Rect2(Vector2(7, box.size.y - bar_height - 4), Vector2(box.size.x - 14, bar_height))
		var left: float = bar.position.x
		var right: float = bar.end.x
		var mid: float = bar.position.y * 0.5
		# A held order and the card's public first seal, never a peek into a hidden plan.
		if planned:
			var p := Vector2(left + 5, mid)
			draw_polyline(PackedVector2Array([p + Vector2(-4,-6), p + Vector2(4,-6), p + Vector2(-4,6), p + Vector2(4,6), p + Vector2(-4,-6)]), LOCK, 1.5, true)
			left += 14.0
		var mark: String = card.fallen_text()
		if mark.is_empty() and hostile and crowd:
			mark = card.stamps.first_text()
		if not mark.is_empty():
			var seal_size: int = 12
			var width: float = maxf(16.0, font.get_string_size(mark, HORIZONTAL_ALIGNMENT_LEFT, -1, seal_size).x + 5)
			if width <= bar.size.x * 0.46:
				var seal := Rect2(right - width, mid - 8.0, width, 16)
				draw_rect(seal, Color("97392a") if hostile else edge, card.stamps.first_settled() or not card.fallen_text().is_empty())
				draw_string(font, Vector2(seal.position.x, mid + 4), mark, HORIZONTAL_ALIGNMENT_CENTER, width, seal_size, UiPalette.BONE)
				right -= width + 3.0
		var text_room: float = right - left
		if font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > text_room:
			font_size = 14
		var shown: String = _fit(font, title, font_size, text_room)
		var baseline: float = roundf(mid + 0.5 * (font.get_ascent(font_size) - font.get_descent(font_size)))
		draw_string(font, Vector2(left, baseline), shown, HORIZONTAL_ALIGNMENT_CENTER, text_room, font_size, LOCK if current else name_colour * tint)
		draw_rect(bar, BAR_BACK)
		var share: float = 0.0
		if card != null and is_instance_valid(card) and card._vitality.max_value > 0.0:
			share = clampf(card.vitality_shown() / card._vitality.max_value, 0.0, 1.0)
		var fill := Rect2(bar.position, Vector2(bar.size.x * share, bar.size.y))
		draw_rect(fill, (BAR_FILL if hostile else BAR_FILL_MINE) * tint)
		draw_rect(Rect2(fill.position, Vector2(fill.size.x, 1)), Color(name_colour, 0.8) * tint)

	static func _fit(font: Font, text: String, font_size: int, room: float) -> String:
		if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= room:
			return text
		var cut: String = text
		while cut.length() > 1 and font.get_string_size(cut + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > room:
			cut = cut.left(cut.length() - 1)
		return cut + "…"
