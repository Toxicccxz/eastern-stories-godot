class_name BattleHudDeck
extends BattleHudPaint

## 战斗界面重做: the row at the foot of the fight's interface (计划二「底部一排」) — what
## the player presses. Left to right: the 绝招 in a block of their own (bare tiles, three a
## line), the three stances as medals, the moves as tiles in pairs by tag (a seal over each
## pair, gold arrows between the pairs: each beats the next), the orders that take a beat as
## medals (运功 opens a fan of small tiles, 收势, 按刀, 加力, 取消), and 「战」 with the small
## medals round it (连战's preference, 蓄势, 逐拍 / 关键时停, 全自动, 速度, 战斗记录); 逃跑 and
## 投降 are words behind 「…」, asked again before they go. Nothing has its name written on it:
## the one pointed at rises and its name is written over it (every name while Alt or the left
## trigger is held, and until the newcomer's tips are done).
##
## Every tile and medal is a real button (Hit), so the
## controller, the keys and the tests press them as they pressed the panel's; the deck draws
## them all itself, in one pass, the pointed one last.

signal action_requested(action_id: StringName)
signal cancel_requested(expected_request_id: StringName)
signal enforce_requested(points: int)
signal move_requested(action_id: StringName)
signal stance_requested(stance: int)
signal manual_toggled(on: bool)
signal yield_requested
signal hold_requested
signal flow_requested
signal mode_requested
signal strategy_requested(strategy: int)
signal holds_requested(on: bool)
signal speed_requested
signal log_requested
## The slip of 连战's stop was pressed: the one it stopped for, to be the target.
signal target_requested(participant_id: StringName)

enum Kind { MOVE, SPECIAL, EXERT, STANCE, ORDER, SMALL, WAR, MORE }

const FOOT_Y: float = 694.0
const HAND_X: float = 588.0
## The hand is no wider: more moves than fit lap over one another.
const HAND_MOST: float = 690.0
const FAN_R: float = 5200.0
const WAR := Vector2(1176, 652)
const WAR_R: float = 44.0
const RING_R: float = 72.0
const ORDERS_AT := Vector2(964, 668)
const ORDER_STEP: float = 44.0
const MORE_AT := Vector2(1256, 696)
const SLIP_AT := Vector2(1104, 688)
const STANCE_AT := Vector2(222, 610)
const STANCE_STEP: float = 41.0
const BLOCK_AT := Vector2(44, FOOT_Y)
const BLOCK_STEP := Vector2(62, 74)
## How far a tile pointed at rises, and how much larger it stands there: a move's, any other's.
const RISE_MOVE: float = 26.0
const RISE: float = 14.0
const GROW_MOVE: float = 0.22
const GROW: float = 0.1
const EXERT_HUB := Vector2(976, 700)
const EXERT_ID: StringName = &"@exert"
const YIELD_ID: StringName = &"@yield"
const HOLD_ID: StringName = &"@hold"
const ENFORCE_ID: StringName = &"@enforce"
const CANCEL_ID: StringName = &"@cancel"
const FLOW_ID: StringName = &"@flow"
const STRATEGY_ID: StringName = &"@strategy"
const HOLDS_ID: StringName = &"@holds"
const MODE_ID: StringName = &"@mode"
const AUTO_ID: StringName = &"@auto"
const SPEED_ID: StringName = &"@speed"
const LOG_ID: StringName = &"@log"
const MORE_ID: StringName = &"@more"
## The slip beside 「战」 (no slot of the row: it comes and goes with a stop).
const SLIP_ID: StringName = &"@slip"
const STANCE_SIGNS: Array[StringName] = [&"sign:stance.attack", &"sign:stance.guard", &"sign:stance.evade"]

## The deck's handles, for the controller, the keys, the tips, the tests.
var move_buttons: Dictionary[StringName, Button] = {}
var action_buttons: Dictionary[StringName, Button] = {}
var stance_buttons: Dictionary[int, Button] = {}
var flow_button: Button
var manual_button: Button
var mode_button: Button
var strategy_button: Button
var holds_button: Button
var speed_button: Button
var log_button: Button
var more_button: Button
var exert_button: Button
var yield_button: Button
var hold_button: Button
var enforce_button: Button
var cancel_button: Button
var prompt: ConfirmPrompt
var catalog: BattleActionPresentationCatalog
## (action_id) -> PackedStringArray: [question, yes] when the order asks first, else empty.
var confirm_text: Callable
var eye_refund: int = 0
var now: float = 0.0
## The basic skill the player's school is used with: the tile of a move not drawn yet.
var basic: StringName = &""
## Every name written, not only the pointed one's.
var names_shown: bool = false
## A stop's mark on the hand (连战's 追招 / 受制 / 绝学): these tiles lit.
var lit_ids: Array[StringName] = []
## What the small medals say when pointed at, as the controller words them.
var mode_hint: String = ""
var speed_hint: String = ""
var log_hint: String = ""
## The key that drops the planned order, as its medal's hover names it ("" none).
var back_key: String = ""
var _projection: BattlePresentationProjection
var _flow: CombatBattleFlow
var _slots: Array[Slot] = []
var _by_id: Dictionary[StringName, Slot] = {}
var _shape: String = ""
var _hand: String = ""
## 连战 was offered in this fight: 「战」 and its medals keep their places when it cannot be
## used for a moment (one held for the player's choice), dimmed.
var _war_seen: bool = false
var _fight_id: StringName = &""
var _move_order: Array[StringName] = []
var _exert_ids: Array[StringName] = []
var _menu_ids: Array[StringName] = []
var _unavailable: Dictionary[StringName, String] = {}
var _fan_open: bool = false
var _more_open: bool = false
var _pointed: StringName = &""
var _pointed_since: float = 0.0
var _quiet_focus: bool = false
var _sink: float = 0.0
var _dim: float = 0.0
var _dealt_at: float = -10.0
var _woke_at: float = -9.0
var _was_open: bool = false
var _asking_id: StringName = &""
## What the question came by (「…」 for its words, 运功 for its fan, a 绝招's own tile): the
## keys' place goes back there when the answer is 取消.
var _asked_from: Button
## How far the question has come up (the tiles go down under it as under the blows).
var _asked: float = 0.0
var _flow_label: String = ""
var _flow_enabled: bool = false
var _flow_running: bool = false
var _reason: BattleFlowReason
var _left: Dictionary[StringName, float] = {}
var _request_id: StringName = &""
var _more_box: PanelContainer
var _more_list: VBoxContainer
var _prompt_box: PanelContainer
var _slip: Hit
## Whom a press on the slip makes the target (&"": it only says why).
var _slip_pick: StringName = &""
## What stands over the moves and is reached from them by the up key (wire_above()).
var _above: Button
## What stands over everything here (the mode's word: BattleHud.emblem_spot); null: nothing.
var _over: Control
## Where the keys' place last was among the slots and the slip (SLIP_ID).
var _held_id: StringName = &""


## One thing of the deck: a tile or a medal, with the button that takes its press.
class Slot extends RefCounted:
	var id: StringName
	var kind: int
	var hit: Hit
	## A tile's foot's middle, a medal's middle.
	var at: Vector2
	var w: float = 0.0
	var h: float = 0.0
	var r: float = 0.0
	var turn: float = 0.0
	var order: int = 0
	var tag: StringName = &""
	var art: Texture2D
	var sign: StringName = &""
	## The beats it takes in all (its tile's diamonds) and the ones it is paid with now.
	var cost: int = 0
	var pay: int = 0
	var number: String = ""
	var name: String = ""
	var price: String = ""
	## Why it cannot be pressed now ("" it can), whether it is the one chosen or in use.
	var why: String = ""
	var off: bool = false
	var lit: bool = false
	var badge: String = ""
	var ring: Color = BattleHudPaint.GOLD
	var lift: float = 0.0
	var dark: bool = false
	var shown: bool = true


## A slot's button: nothing of its own is drawn (the deck draws the slot); what it says when
## pointed at comes in lines. It keeps its place while its tile stands raised (a tile that left
## the pointer would fall and rise again), and takes the pointer on the raised tile as well.
class Hit extends Button:
	var id: StringName
	## (a point of the deck) -> bool: on the tile where it stands raised (BattleHudDeck._on_raised()).
	var raised: Callable

	func _init() -> void:
		flat = true
		focus_mode = Control.FOCUS_ALL
		auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		for style: String in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
			add_theme_stylebox_override(style, StyleBoxEmpty.new())

	func _has_point(point: Vector2) -> bool:
		return Rect2(Vector2.ZERO, size).has_point(point) or (raised.is_valid() and raised.call(position + point))

	func _make_custom_tooltip(for_text: String) -> Object:
		return BattleHudPaint.hover_of(for_text, self)


## A word of the 「…」 list (逃跑, 投降): a stroke of ink with its word on it.
class Word extends Button:
	func _make_custom_tooltip(for_text: String) -> Object:
		return BattleHudPaint.hover_of(for_text, self)


func _init() -> void:
	super()
	size = CANVAS
	_more_box = PanelContainer.new()
	_more_box.name = "More"
	_more_box.visible = false
	_more_box.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	add_child(_more_box)
	_more_list = VBoxContainer.new()
	_more_list.add_theme_constant_override("separation", 6)
	_more_box.add_child(_more_list)
	_prompt_box = PanelContainer.new()
	_prompt_box.name = "Question"
	_prompt_box.visible = false
	add_child(_prompt_box)
	prompt = ConfirmPrompt.new()
	prompt.custom_minimum_size.x = 420.0
	# In a fight Esc is the pause: B / Backspace answer 取消.
	prompt.cancel_action = &"battle_back"
	_prompt_box.add_child(prompt)
	prompt.confirmed.connect(_on_prompt_answered.bind(true))
	prompt.cancelled.connect(_on_prompt_answered.bind(false))
	_slip = Hit.new()
	_slip.name = "ReasonSlip"
	_slip.disabled = true
	_slip.focus_mode = Control.FOCUS_NONE
	_slip.pressed.connect(func() -> void: target_requested.emit(_slip_pick))
	_slip.focus_entered.connect(func() -> void: _held_id = SLIP_ID)
	_slip.position = SLIP_AT - Vector2(20, 30)
	_slip.size = Vector2(40, 60)
	_slip.visible = false
	add_child(_slip)
	FocusZone.mark(self)


# ---------------------------------------------------------------- what is offered

func present(p: BattlePresentationProjection, flow: CombatBattleFlow) -> void:
	_projection = p
	_flow = flow
	if p.encounter_id != _fight_id:
		_fight_id = p.encounter_id
		_war_seen = false
		# A new fight: nothing opened or asked in the last one stands in it.
		_set_menus(false, false)
		_asked_from = null
		if is_asking():
			prompt.cancel()
	_war_seen = _war_seen or (flow != null and flow.available)
	var moves: Array[StringName] = []
	for tag: StringName in TAGS:
		for move: CombatActionDefinition in p.moves:
			if (move.tag if CombatMoveTags.ALL.has(move.tag) else CombatMoveTags.NONE) == tag:
				moves.append(move.action_id)
	if not p.turns_offered:
		moves.clear()
	var specials: Array[StringName] = []
	var exerts: Array[StringName] = []
	var menu: Array[StringName] = []
	_unavailable.clear()
	for info: CombatTacticalActionInfo in p.actions():
		if not info.unavailable_reason.is_empty():
			_unavailable[info.action_id] = info.unavailable_reason
		if not CombatExertTacticalPolicy.function_for(info.action_id).is_empty():
			exerts.append(info.action_id)
		elif _is_special(info.action_id):
			specials.append(info.action_id)
		else:
			menu.append(info.action_id)
	var beats: bool = p.beats_shown()
	var queued: CombatQueuedAction = p.queued_action()
	_request_id = &"" if queued == null else queued.request.request_id
	var orders: Array[StringName] = []
	if not exerts.is_empty():
		orders.append(EXERT_ID)
	if beats and p.turns_offered:
		orders.append(YIELD_ID)
		if p.hold_offered:
			orders.append(HOLD_ID)
	if p.enforce_limit >= 0 and not p.stances_offered and p.participant(p.player_id) != null:
		orders.append(ENFORCE_ID)
	if queued != null:
		orders.append(CANCEL_ID)
	var small: Array[StringName] = []
	if flow != null and _war_seen and not flow.manual:
		small.append(STRATEGY_ID)
		if p.hold_offered:
			small.append(HOLDS_ID)
	if flow != null and _war_seen:
		small.append(MODE_ID)
	if p.turns_offered:
		small.append(AUTO_ID)
	small.append_array([SPEED_ID, LOG_ID])
	var shape: String = "%s|%s|%s|%s|%s|%s|%s" % [moves, specials, exerts, menu, orders, small, p.stances_offered]
	if shape != _shape:
		_shape = shape
		_build(moves, specials, exerts, menu, orders, small, p.stances_offered)
	if is_asking() and not _by_id.has(_asking_id) and not _menu_ids.has(_asking_id):
		# The order went away (the force it needs was disabled): the question goes too.
		prompt.cancel()
	_refresh()
	_sync()


static func _is_special(id: StringName) -> bool:
	return not CombatPerformTacticalPolicy.function_for(id).is_empty() or not CombatCastTacticalPolicy.function_for(id).is_empty() or not CombatConjureTacticalPolicy.function_for(id).is_empty()


func _art_of(id: StringName) -> StringName:
	var pictures: BattlePictures = BattlePictures.shared()
	var function_id: StringName = CombatPerformTacticalPolicy.function_for(id)
	if not function_id.is_empty():
		return pictures.of_special(BattlePictures.PERFORM, function_id, basic)
	function_id = CombatCastTacticalPolicy.function_for(id)
	if not function_id.is_empty():
		return pictures.of_special(BattlePictures.CAST, function_id)
	function_id = CombatConjureTacticalPolicy.function_for(id)
	if not function_id.is_empty():
		return pictures.of_special(BattlePictures.CONJURE, function_id)
	function_id = CombatExertTacticalPolicy.function_for(id)
	if not function_id.is_empty():
		return pictures.of_special(BattlePictures.EXERT, function_id)
	return BattlePictures.PLAIN


func _slot(id: StringName, kind: int, at: Vector2) -> Slot:
	var slot := Slot.new()
	slot.id = id
	slot.kind = kind
	slot.at = at
	slot.order = _slots.size()
	slot.hit = Hit.new()
	slot.hit.id = id
	slot.hit.name = "Hit%d" % _slots.size()
	slot.hit.raised = _on_raised.bind(slot)
	add_child(slot.hit)
	slot.hit.mouse_entered.connect(_point.bind(id))
	slot.hit.mouse_exited.connect(_unpoint.bind(id))
	slot.hit.focus_entered.connect(_point.bind(id))
	slot.hit.focus_entered.connect(func() -> void: _held_id = id)
	slot.hit.focus_exited.connect(_unpoint.bind(id))
	_slots.append(slot)
	_by_id[id] = slot
	return slot


func _medal(id: StringName, kind: int, at: Vector2, r: float, sign: StringName, pressed: Callable) -> Slot:
	var slot: Slot = _slot(id, kind, at)
	slot.r = r
	slot.sign = sign
	slot.hit.pressed.connect(pressed)
	return slot


func _build(moves: Array[StringName], specials: Array[StringName], exerts: Array[StringName], menu: Array[StringName], orders: Array[StringName], small: Array[StringName], stances: bool) -> void:
	var focused: StringName = &""
	for slot: Slot in _slots:
		if slot.hit.has_focus():
			focused = slot.id
		remove_child(slot.hit)
		slot.hit.queue_free()
	_slots.clear()
	_by_id.clear()
	move_buttons.clear()
	action_buttons.clear()
	stance_buttons.clear()
	_pointed = &""
	_move_order = moves
	_exert_ids = exerts
	_menu_ids = menu
	flow_button = null
	manual_button = null
	mode_button = null
	strategy_button = null
	holds_button = null
	exert_button = null
	yield_button = null
	hold_button = null
	enforce_button = null
	cancel_button = null
	# The 绝招: a block of bare tiles at the left, three a line, the last line at the foot.
	var lines: int = (specials.size() + 2) / 3
	for index: int in specials.size():
		var foot := Vector2(BLOCK_AT.x + BLOCK_STEP.x * (index % 3), BLOCK_AT.y - BLOCK_STEP.y * (lines - 1 - index / 3))
		var slot: Slot = _slot(specials[index], Kind.SPECIAL, foot)
		slot.w = BW
		slot.h = BH
		slot.tag = PERFORM
		slot.dark = true
		slot.art = picture(_art_of(specials[index]), PERFORM, true)
		slot.hit.pressed.connect(_action_pressed.bind(specials[index]))
		action_buttons[specials[index]] = slot.hit
	if stances:
		for value: int in [CombatStance.Value.ATTACK, CombatStance.Value.GUARD, CombatStance.Value.EVADE]:
			var slot: Slot = _medal(StringName("@stance%d" % value), Kind.STANCE, STANCE_AT + Vector2(0, STANCE_STEP * value), 16.0, STANCE_SIGNS[value], func() -> void: stance_requested.emit(value))
			stance_buttons[value] = slot.hit
	# The moves: tiles in pairs by tag, on a wide arc.
	var xs: Array[float] = []
	var wide: float = 0.0
	var last_tag: StringName = &"-"
	for id: StringName in moves:
		var tag: StringName = _tag_of(id)
		if not xs.is_empty():
			wide += 4.0 if tag == last_tag else 24.0
		last_tag = tag
		xs.append(wide + CW * 0.5)
		wide += CW
	var squeeze: float = minf(1.0, (HAND_MOST - CW) / maxf(1.0, wide - CW))
	for index: int in moves.size():
		var dx: float = (xs[index] - wide * 0.5) * squeeze
		var slot: Slot = _slot(moves[index], Kind.MOVE, _on_fan(dx))
		slot.w = CW
		slot.h = CH
		slot.turn = dx / FAN_R
		slot.tag = _tag_of(moves[index])
		slot.number = str(index + 1) if index < 8 else ""
		slot.art = picture(BattlePictures.shared().of_move(moves[index], basic), slot.tag, false)
		slot.hit.pressed.connect(_move_pressed.bind(moves[index]))
		move_buttons[moves[index]] = slot.hit
	# What a beat may go to besides a move.
	for index: int in orders.size():
		var at: Vector2 = ORDERS_AT + Vector2(ORDER_STEP * (index % 3), -ORDER_STEP * (index / 3))
		match orders[index]:
			EXERT_ID:
				var slot: Slot = _medal(EXERT_ID, Kind.ORDER, at, 19.0, &"sign:order.exert", _toggle_fan)
				slot.ring = bright(EXERT)
				exert_button = slot.hit
			YIELD_ID:
				yield_button = _medal(YIELD_ID, Kind.ORDER, at, 19.0, &"sign:order.pass", func() -> void: yield_requested.emit()).hit
			HOLD_ID:
				hold_button = _medal(HOLD_ID, Kind.ORDER, at, 19.0, &"sign:order.hold", func() -> void: hold_requested.emit()).hit
			ENFORCE_ID:
				enforce_button = _medal(ENFORCE_ID, Kind.ORDER, at, 19.0, &"sign:order.enforce", _enforce_pressed).hit
			CANCEL_ID:
				cancel_button = _medal(CANCEL_ID, Kind.ORDER, at, 19.0, &"sign:order.cancel", func() -> void: cancel_requested.emit(_request_id)).hit
	# 「战」 and the small medals round it.
	flow_button = _medal(FLOW_ID, Kind.WAR, WAR, WAR_R, &"sign:order.attack", func() -> void: flow_requested.emit()).hit
	for index: int in small.size():
		var angle: float = deg_to_rad(-170.0 + 160.0 * index / maxf(1.0, small.size() - 1.0))
		var at: Vector2 = WAR + Vector2(cos(angle), sin(angle)) * RING_R
		match small[index]:
			STRATEGY_ID:
				strategy_button = _medal(STRATEGY_ID, Kind.SMALL, at, 17.0, STANCE_SIGNS[0], _strategy_pressed).hit
			HOLDS_ID:
				holds_button = _medal(HOLDS_ID, Kind.SMALL, at, 17.0, &"sign:order.charge", _holds_pressed).hit
			MODE_ID:
				mode_button = _medal(MODE_ID, Kind.SMALL, at, 17.0, &"sign:order.choose", func() -> void: mode_requested.emit()).hit
			AUTO_ID:
				manual_button = _medal(AUTO_ID, Kind.SMALL, at, 17.0, &"sign:order.auto", _manual_pressed).hit
			SPEED_ID:
				speed_button = _medal(SPEED_ID, Kind.SMALL, at, 17.0, &"sign:order.speed", func() -> void: speed_requested.emit()).hit
			LOG_ID:
				log_button = _medal(LOG_ID, Kind.SMALL, at, 17.0, &"sign:order.log", func() -> void: log_requested.emit()).hit
	if not menu.is_empty():
		more_button = _medal(MORE_ID, Kind.MORE, MORE_AT, 17.0, &"sign:order.more", _toggle_more).hit
	else:
		more_button = null
		_more_open = false
	# The 运功: a fan of small tiles from its medal, laid out only while it is open.
	for index: int in exerts.size():
		var span: float = clampf(68.0 / 3.0 * (exerts.size() - 1), 0.0, 150.0)
		var angle: float = deg_to_rad(-90.0 - span * 0.5 + span * index / maxf(1.0, exerts.size() - 1.0))
		var reach: float = 140.0 + 14.0 * maxi(0, exerts.size() - 4)
		var slot: Slot = _slot(exerts[index], Kind.EXERT, EXERT_HUB + Vector2(cos(angle), sin(angle)) * reach)
		slot.w = BW
		slot.h = BH
		slot.turn = (angle + PI * 0.5) * 0.55
		slot.tag = EXERT
		slot.art = picture(_art_of(exerts[index]), EXERT, false)
		slot.hit.pressed.connect(_exert_pressed.bind(exerts[index]))
		action_buttons[exerts[index]] = slot.hit
	for child: Node in _more_list.get_children():
		_more_list.remove_child(child)
		child.queue_free()
	for id: StringName in menu:
		var button := Word.new()
		button.name = "Word%d" % _more_list.get_child_count()
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.custom_minimum_size = Vector2(132, 40)
		BattleHudPaint.dress_plain(button)
		button.pressed.connect(_word_pressed.bind(id))
		_more_list.add_child(button)
		action_buttons[id] = button
	if exerts.is_empty():
		_fan_open = false
	# The tiles are dealt in when the hand changes; a medal come or gone deals nothing.
	var hand: String = "%s|%s" % [moves, specials]
	if hand != _hand:
		_hand = hand
		_dealt_at = now
	_wire_focus()
	if not focused.is_empty() and _by_id.has(focused):
		focus_quietly(_by_id[focused].hit)


func _on_fan(dx: float) -> Vector2:
	var angle: float = dx / FAN_R
	return Vector2(HAND_X + FAN_R * sin(angle), FOOT_Y + FAN_R - FAN_R * cos(angle))


func _tag_of(id: StringName) -> StringName:
	var move: CombatActionDefinition = _projection.move(id)
	return move.tag if move != null and CombatMoveTags.ALL.has(move.tag) else CombatMoveTags.NONE


## An order's words: a 运功's function alone (its fan says 运功), a perform's own name without
## its quotes, the catalog's for the rest.
func short_label(id: StringName) -> String:
	var function_id: StringName = CombatExertTacticalPolicy.function_for(id)
	if ExertFunctions.LABELS.has(function_id):
		return tr(ExertFunctions.LABELS[function_id])
	var perform: PerformFunction = SpecialFunctions.perform(CombatPerformTacticalPolicy.function_for(id))
	if perform == null or perform.label.is_empty():
		return catalog.label_for(id, eye_refund)
	return tr(perform.label).replace("「", "").replace("」", "")


## An order's hover with, below it, what it takes when that is more than its price.
func _with_beats(id: StringName, hover: String) -> String:
	var cost: int = _projection.action_costs.get(id, 0)
	var takes: int = _projection.beats_of(id)
	if not _projection.beats_shown() or takes <= cost:
		return hover
	var line: String = BattleWords.takes_line(takes, cost)
	return line if hover.is_empty() else hover + "\n" + line


## What an order does and takes, whether or not it can run now.
func order_lines(id: StringName) -> String:
	var text: String = catalog.tooltip_for(id, eye_refund)
	if _projection.previews_one_of_many() and not CombatPerformTacticalPolicy.function_for(id).is_empty():
		text += ("" if text.is_empty() else "\n") + BattleWords.unaimed_special()
	return _with_beats(id, text)


## What an order says when read: why it cannot run now, else what it does and takes.
func order_text(id: StringName) -> String:
	var reason: String = _unavailable.get(id, "")
	return reason if not reason.is_empty() else order_lines(id)


## Every refresh: a move the school locks or the beats cannot pay is dimmed with why, an order
## that cannot run now too; the stance and the switches show what is in use.
func _refresh() -> void:
	var p: BattlePresentationProjection = _projection
	var open: bool = p.waiting and p.manual
	var beats: bool = p.beats_shown()
	for slot: Slot in _slots:
		match slot.kind:
			Kind.MOVE:
				var move: CombatActionDefinition = p.move(slot.id)
				slot.why = p.locked_moves.get(slot.id, "")
				if slot.why.is_empty():
					slot.why = p.unaffordable_moves.get(slot.id, "")
				slot.off = not slot.why.is_empty()
				slot.hit.disabled = not open or slot.off
				slot.lit = slot.id == p.chosen_action_id
				slot.cost = p.move_costs.get(slot.id, 1) if beats else 0
				slot.pay = slot.cost
				slot.name = BattleNarrator.shown_move_name(move) if move != null else ""
			Kind.SPECIAL, Kind.EXERT:
				slot.why = _unavailable.get(slot.id, "")
				slot.off = not slot.why.is_empty()
				slot.hit.disabled = slot.off
				slot.cost = p.beats_of(slot.id) if beats else 0
				slot.pay = p.action_costs.get(slot.id, 0) if beats else 0
				slot.name = short_label(slot.id)
				slot.price = BattleWords.beats_short(slot.cost) if slot.kind == Kind.EXERT else ""
				slot.lit = lit_ids.has(slot.id)
			Kind.STANCE:
				var value: int = int(String(slot.id).trim_prefix("@stance"))
				var active: bool = value == p.stance
				var price: int = p.beat_rules.cost_of_action(CombatBeatRules.COST_STANCE) if beats and p.beat_rules != null else 0
				slot.lit = active
				slot.r = 18.0 if active else 16.0
				slot.badge = str(price) if price > 0 and not active else ""
				slot.hit.tooltip_text = "%s\n%s" % [tr(CombatStance.DESCRIPTIONS[value]), BattleWords.stance_held() if active else BattleWords.stance_price(price)]
			Kind.ORDER:
				_refresh_order(slot, open, beats)
			Kind.SMALL:
				_refresh_small(slot)
			Kind.WAR:
				_refresh_war(slot)
			Kind.MORE:
				var words := PackedStringArray()
				for id: StringName in _menu_ids:
					words.append(short_label(id))
				slot.hit.tooltip_text = " / ".join(words)
	for id: StringName in _menu_ids:
		var button: Button = action_buttons.get(id)
		if button != null:
			button.text = short_label(id)
			button.disabled = _unavailable.has(id)
			# (逃跑 and 投降 have no hover: a press asks first, and its question says what they do.)
			button.tooltip_text = order_text(id)
	if _fan_open and _exert_ids.is_empty():
		_set_menus(false, _more_open)


## 「战」 stands in a fight where 连战 may play; with nothing to press now (a choice of life and
## death waits, the blade is held) it is dimmed in its place, the medals still round it.
func _refresh_war(slot: Slot) -> void:
	slot.shown = _flow != null and _war_seen
	slot.off = not slot.shown or not _flow.available or _flow_label.is_empty() or not _flow_enabled
	slot.hit.disabled = slot.off
	slot.hit.tooltip_text = _flow_label


func _refresh_order(slot: Slot, open: bool, beats: bool) -> void:
	var p: BattlePresentationProjection = _projection
	match slot.id:
		EXERT_ID:
			slot.off = _exert_ids.all(func(id: StringName) -> bool: return _unavailable.has(id))
			var takes: int = 0
			var same: bool = true
			for id: StringName in _exert_ids:
				var one: int = p.beats_of(id)
				same = same and (takes == 0 or one == takes)
				takes = one
			slot.badge = str(takes) if beats and same and takes > 0 else ""
			slot.hit.tooltip_text = BattleWords.exert_hover()
		YIELD_ID:
			slot.off = not open
			slot.hit.tooltip_text = "%s\n%s" % [tr(BattleWords.YIELD), tr(BattleWords.YIELD_HOVER)]
		HOLD_ID:
			slot.off = not open or not p.hold_reason.is_empty()
			slot.badge = str(p.hold_cost) if p.hold_cost > 0 else ""
			slot.hit.tooltip_text = "%s\n%s" % [tr(BattleWords.HOLD), p.hold_reason if not p.hold_reason.is_empty() else BattleWords.hold_hover()]
		ENFORCE_ID:
			var player: BattleParticipantProjection = p.participant(p.player_id)
			slot.badge = str(player.force_factor) if player != null else ""
			slot.lit = player != null and player.force_factor > 0
			slot.hit.tooltip_text = BattleWords.enforce_label(player.force_factor if player != null else 0)
		CANCEL_ID:
			var queued: CombatQueuedAction = p.queued_action()
			slot.lit = true
			slot.hit.tooltip_text = tr(BattleWords.CANCEL_PLANNED) + back_key + ("" if queued == null else "\n" + BattleWords.planned_line(catalog.label_for(queued.request.action_id, eye_refund), p.fighter_name(queued.resolved_target_id)))
	# (运功 dimmed still opens its fan: each of them says there why it cannot run now.)
	slot.hit.disabled = slot.off and slot.id != EXERT_ID


func _refresh_small(slot: Slot) -> void:
	var p: BattlePresentationProjection = _projection
	# (连战's own three wait with 「战」 while it cannot be used.)
	slot.off = slot.id in [STRATEGY_ID, HOLDS_ID, MODE_ID] and not _flow.available
	slot.hit.disabled = slot.off
	match slot.id:
		STRATEGY_ID:
			var labels: Array[String] = BattleWords.strategy_labels()
			var notes: Array[String] = BattleWords.strategy_notes()
			var held: int = clampi(_flow.strategy, 0, 2)
			slot.sign = STANCE_SIGNS[held]
			slot.lit = true
			slot.hit.tooltip_text = "\n".join([BattleWords.strategy_title(), labels[held], notes[held], BattleWords.free_note()])
		HOLDS_ID:
			slot.lit = _flow.holds
			slot.hit.tooltip_text = "%s\n%s\n%s" % [BattleWords.holds_label(), BattleWords.holds_hover(), BattleWords.free_note()]
		MODE_ID:
			slot.lit = _flow.manual
			slot.hit.tooltip_text = mode_hint
		AUTO_ID:
			slot.lit = not p.manual
			slot.hit.tooltip_text = "%s\n%s" % [BattleWords.manual_label(p.manual), BattleWords.manual_hover(p.manual)]
		SPEED_ID:
			slot.hit.tooltip_text = speed_hint
		LOG_ID:
			slot.hit.tooltip_text = log_hint


## 「战」 as the controller words it now: "" none, else 连战 / 接管 / 继续 / 开战; `running` 连战 is
## playing the fight (the seal shows the bars that stop it).
func set_flow(label: String, enabled: bool = true, running: bool = false) -> void:
	_flow_label = label
	_flow_enabled = enabled
	_flow_running = running
	var slot: Slot = _by_id.get(FLOW_ID)
	if slot != null:
		_refresh_war(slot)


## Why 连战 stopped (null or not about anything: no slip). `pick`: the one it stopped for while the
## player aims at another — a press on the slip makes them the target (`pick_name`: as its hover
## names them), and the keys' way leads over it; &"": the slip only says why. While a question stands
## it can be neither pointed at nor pressed, as the tiles: the keys stay on the answer.
func set_reason(told: BattleFlowReason, pick: StringName = &"", pick_name: String = "") -> void:
	_reason = told if told != null and told.about else null
	var shown: bool = _reason != null and not is_asking()
	if not shown:
		pick = &""
	_slip.visible = shown
	_slip.tooltip_text = "" if _reason == null else "%s\n%s" % [_reason.stamp, _reason.note]
	if not pick.is_empty():
		_slip.tooltip_text += "\n" + BattleWords.pick_line(pick_name)
	if pick == _slip_pick:
		return
	_slip_pick = pick
	_slip.disabled = pick.is_empty()
	_slip.mouse_default_cursor_shape = Control.CURSOR_ARROW if pick.is_empty() else Control.CURSOR_POINTING_HAND
	_slip.focus_mode = Control.FOCUS_NONE if pick.is_empty() else Control.FOCUS_ALL
	_wire_focus()


## The blows are being told: the tiles sink out of their way (`share`: 0 up … 1 away).
func set_way(share: float) -> void:
	_sink = clampf(share, 0.0, 1.0)


# ---------------------------------------------------------------- presses

func _move_pressed(id: StringName) -> void:
	_clear_point()
	# (A move chosen: the fan or the list left open over the hand shuts.)
	_set_menus(false, false)
	move_requested.emit(id)


func _exert_pressed(id: StringName) -> void:
	if _unavailable.has(id):
		return # Greyed: its fan stays open, its slip says why.
	_set_menus(false, false)
	_action_pressed(id)


func _word_pressed(id: StringName) -> void:
	if _unavailable.has(id):
		return
	_set_menus(false, false)
	_action_pressed(id)


func _toggle_fan() -> void:
	_set_menus(not _fan_open and not _exert_ids.is_empty(), false)
	_clear_point()
	if _fan_open:
		_by_id[_exert_ids[0]].hit.grab_focus()


func _toggle_more() -> void:
	_set_menus(false, not _more_open and _more_list.get_child_count() > 0)
	if _more_open:
		(_more_list.get_child(0) as Button).grab_focus()


## Opens or shuts the 运功 fan and the 「…」 list (one of them at most). Their buttons follow
## in the same instant, and so does the keys' way: what has just opened can take the focus at
## once (the battle gives the focus back to the moves when it finds it on something not
## shown), and nothing leads into what is shut.
func _set_menus(fan: bool, more: bool) -> void:
	if fan == _fan_open and more == _more_open:
		return
	_fan_open = fan
	_more_open = more
	_wire_focus()
	_sync()


## The buttons as the deck stands this instant: what is open, asked or sunk.
func _sync() -> void:
	tick(now, 0.0)


func _manual_pressed() -> void:
	# The switch turns the way the fight stands now.
	manual_toggled.emit(_projection == null or not _projection.manual)


func _strategy_pressed() -> void:
	strategy_requested.emit((clampi(_flow.strategy, 0, 2) + 1) % 3)


func _holds_pressed() -> void:
	holds_requested.emit(not _flow.holds)


## 加力: each press the next step up to the most the force allows, then none.
func _enforce_pressed() -> void:
	var player: BattleParticipantProjection = _projection.participant(_projection.player_id)
	var most: int = _projection.enforce_limit
	if player == null or most < 0:
		return
	var steps: Array[int] = []
	for share: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
		var value: int = ceili(most * share)
		if not steps.has(value):
			steps.append(value)
	var at: int = steps.find(mini(player.force_factor, most))
	enforce_requested.emit(steps[(at + 1) % steps.size()] if at >= 0 else 0)


func _action_pressed(id: StringName) -> void:
	if _unavailable.has(id):
		return # Greyed: it cannot run now (its slip says why).
	_clear_point()
	var question: PackedStringArray = confirm_text.call(id) if confirm_text.is_valid() else PackedStringArray()
	if question.size() < 2:
		action_requested.emit(id)
		return
	_asking_id = id
	var slot: Slot = _by_id.get(id)
	if action_buttons.get(id) is Word:
		_asked_from = more_button
	elif slot != null:
		_asked_from = exert_button if slot.kind == Kind.EXERT else slot.hit
	else:
		_asked_from = null
	_set_menus(false, false)
	_prompt_box.show()
	prompt.show()
	prompt.ask(question[0], question[1], "取消", "", true)
	_sync()
	prompt.focus_default()


## Chooses an action as its tile or its word would (tests, the pad).
func choose_action(id: StringName) -> void:
	_action_pressed(id)


## Whether the deck asks about an order now.
func is_asking() -> bool:
	return not _asking_id.is_empty()


## Whether the 运功 fan or the 「…」 list is open.
func menu_open() -> bool:
	return _fan_open or _more_open


## Shuts the fan and the list (the battle's back key). The keys' place, when it was in what
## shuts, goes back to the medal that opened it.
func close_menus() -> bool:
	if not menu_open():
		return false
	var back: Button = exert_button if _fan_open else more_button
	var held: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	var inside: bool = held != null and held.get_parent() == _more_list
	for slot: Slot in _slots:
		inside = inside or (slot.kind == Kind.EXERT and slot.hit == held)
	_set_menus(false, false)
	if inside and back != null:
		back.grab_focus()
	return true


func _on_prompt_answered(yes: bool) -> void:
	var id: StringName = _asking_id
	var back: Button = _asked_from
	_asking_id = &""
	_asked_from = null
	var held: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	var answering: bool = held != null and prompt.is_ancestor_of(held)
	_prompt_box.hide()
	_sync()
	if yes and not id.is_empty():
		action_requested.emit(id)
	elif answering and back != null and is_instance_valid(back) and back.visible:
		# 取消: back to what was pressed, to choose again (the other word, another 运功).
		back.grab_focus()


## Drops the planned action, when there is one (the battle's back key).
func cancel_planned() -> void:
	if cancel_button != null:
		cancel_requested.emit(_request_id)


## The key of the `index`-th move (1..8), as its tile shows it. False: nothing pressed.
func press_number(index: int) -> bool:
	if index < 1 or index > 8 or is_asking() or index > _move_order.size():
		return false
	var button: Button = move_buttons[_move_order[index - 1]]
	if button.disabled or not button.is_visible_in_tree():
		return false
	button.pressed.emit()
	return true


func move_order() -> Array[StringName]:
	return _move_order.duplicate()


func first_move_button() -> Button:
	return move_buttons[_move_order[0]] if not _move_order.is_empty() else null


## The first order as the deck reads: a 绝招 before 运功; never 逃跑 or 投降.
func first_action_button() -> Button:
	for slot: Slot in _slots:
		if slot.kind == Kind.SPECIAL:
			return slot.hit
	return exert_button


## Where the keys go back to from what stands over the deck: the slot or slip they left, else the first move
## (an order when there is none).
func way_back() -> Button:
	if _held_id == SLIP_ID and not _slip_pick.is_empty():
		return _slip
	var held: Slot = _by_id.get(_held_id)
	if held != null and held.hit.is_visible_in_tree():
		return held.hit
	var first: Button = first_move_button() if not _move_order.is_empty() else first_action_button()
	return first if first != null else log_button


## The battle's own focus (the first move when the fight waits): no pointing.
func focus_quietly(control: Control) -> void:
	_quiet_focus = true
	control.grab_focus()
	_quiet_focus = false


# ---------------------------------------------------------------- pointing

func _point(id: StringName) -> void:
	if _quiet_focus or _pointed == id:
		return
	_pointed = id
	_pointed_since = now


func _unpoint(id: StringName) -> void:
	if _pointed == id:
		_pointed = &""


func _clear_point() -> void:
	_pointed = &""


## Whether `at` (a point of the deck) is on `slot`'s tile where it stands raised: only while it is
## the one pointed at, and never on another's own place, which stays that one's. Where the tile
## comes to stand, not where it is on its way there: the pointer may be quicker than the tile.
func _on_raised(at: Vector2, slot: Slot) -> bool:
	if slot.id != _pointed or slot.r > 0.0 or not raised_box(slot).has_point(at):
		return false
	for other: Slot in _slots:
		if other != slot and other.hit.visible and Rect2(other.hit.position, other.hit.size).has_point(at):
			return false
	return true


## `slot`'s tile raised, in the deck's own space.
func raised_box(slot: Slot) -> Rect2:
	var box: Vector2 = Vector2(slot.w, slot.h) * (1.0 + _grow_of(slot))
	return Rect2(slot.at + _rise_of(slot) + Vector2(-box.x * 0.5, _sink_px() - box.y), box)


## How far `slot`'s tile rises when pointed at (up its own lean).
static func _rise_of(slot: Slot) -> Vector2:
	return Vector2(0, -1).rotated(slot.turn) * (RISE_MOVE if slot.kind == Kind.MOVE else RISE)


static func _grow_of(slot: Slot) -> float:
	return GROW_MOVE if slot.kind == Kind.MOVE else GROW


## The tile pointed at (a move, a 绝招, a 运功), or null: a medal says itself in its hover.
func pointed_slot() -> Slot:
	var slot: Slot = _by_id.get(_pointed)
	return slot if slot != null and slot.kind in [Kind.MOVE, Kind.SPECIAL, Kind.EXERT] and slot.hit.is_visible_in_tree() else null


func pointed_for() -> float:
	return now - _pointed_since


## Whether what is pointed at is a question to the fight now: it waits for the player.
func pointing() -> bool:
	return pointed_slot() != null and _projection != null and _projection.beats_shown() and _projection.player_beats != null and _projection.waiting and _projection.manual


## A pressed move's tile has gone to its beat: its place is a hollow for `seconds`.
func leave(id: StringName, seconds: float) -> void:
	_left[id] = now + seconds


## Where slot `id`'s tile stands now, on the screen (its middle), and its size there.
func tile_rect(id: StringName) -> Rect2:
	var slot: Slot = _by_id.get(id)
	if slot == null:
		return Rect2()
	return get_global_transform() * Rect2(slot.at - Vector2(slot.w * 0.5, slot.h) + Vector2(0, _sink_px()), Vector2(slot.w, slot.h))


## Where `buttons` stand on the screen, as one rectangle; empty when none is shown.
func rect_of(buttons: Array) -> Rect2:
	var found := Rect2()
	for button: Button in buttons:
		if button != null and button.is_visible_in_tree():
			found = button.get_global_rect() if not found.has_area() else found.merge(button.get_global_rect())
	return found


## Everything the deck shows at the screen's foot, as one rectangle.
func foot_rect() -> Rect2:
	var buttons: Array = move_buttons.values() + stance_buttons.values() + action_buttons.values() + [flow_button, more_button, exert_button]
	return rect_of(buttons)


func slot_of(id: StringName) -> Slot:
	return _by_id.get(id)


# ---------------------------------------------------------------- each frame

func _sink_px() -> float:
	return maxf(_sink, _asked) * float(look().get("sink_px", 86.0))


func tick(p_now: float, delta: float) -> void:
	now = p_now
	if _projection == null:
		return
	var open: bool = _projection.waiting and _projection.manual
	if open and not _was_open:
		_woke_at = now
	_was_open = open
	_dim = lerpf(_dim, 0.0 if open else 1.0, 1.0 - exp(-delta * 9.0))
	var asking: bool = is_asking()
	_asked = move_toward(_asked, 1.0 if asking else 0.0, delta * 7.0)
	for slot: Slot in _slots:
		var pointed: bool = slot.id == _pointed and not asking
		slot.lift = lerpf(slot.lift, 1.0 if pointed else 0.0, 1.0 - exp(-delta * 18.0))
		# (The medal of an open fan or list is the one in use.)
		if slot.id == EXERT_ID:
			slot.lit = _fan_open
		elif slot.id == MORE_ID:
			slot.lit = _more_open
		var shown: bool = slot.shown and not asking and (slot.kind != Kind.EXERT or _fan_open)
		var sinks: bool = slot.kind in [Kind.MOVE, Kind.SPECIAL, Kind.STANCE, Kind.ORDER, Kind.EXERT]
		var down := Vector2(0, _sink_px() if sinks else 0.0)
		slot.hit.visible = shown and (not sinks or _sink < 0.5)
		if slot.r > 0.0:
			slot.hit.position = slot.at + down - Vector2(slot.r, slot.r)
			slot.hit.size = Vector2(slot.r, slot.r) * 2.0
		else:
			slot.hit.position = slot.at + down - Vector2(slot.w * 0.5, slot.h)
			slot.hit.size = Vector2(slot.w, slot.h)
	for id: StringName in _left.keys():
		if now >= _left[id]:
			_left.erase(id)
	_more_box.visible = _more_open and not asking
	if _more_box.visible:
		_more_box.reset_size()
		# Over the medals round 「战」, not on them.
		_more_box.position = Vector2(CANVAS.x - _more_box.size.x - 12.0, WAR.y - RING_R - 26.0 - _more_box.size.y)
	if _prompt_box.visible:
		_prompt_box.reset_size()
		_prompt_box.position = Vector2(HAND_X - _prompt_box.size.x * 0.5, FOOT_Y - 40.0 - _prompt_box.size.y)
	queue_redraw()


func _born(order: int) -> float:
	var t: float = clampf((now - _dealt_at - order * 0.04) / seconds("deal_ms", 300.0), 0.0, 1.0)
	return 1.0 - pow(1.0 - t, 3.0)


## Where a slot is drawn now: its place, lifted when pointed at, dealt in from below, bobbing.
func _place(slot: Slot) -> Vector2:
	var at: Vector2 = slot.at
	if slot.r > 0.0:
		return at + Vector2(0, _sink_px() if slot.kind in [Kind.STANCE, Kind.ORDER] else 0.0)
	at += _rise_of(slot) * slot.lift + Vector2(0, (1.0 - _born(slot.order)) * 190.0 + _sink_px())
	at.y += sin(now * 1.7 + slot.order * 0.9) * 1.3 * (1.0 - _dim)
	var hop: float = clampf((now - _woke_at - slot.order * 0.028) / 0.24, 0.0, 1.0)
	at.y -= sin(PI * hop) * 11.0
	var pointed: Slot = _by_id.get(_pointed)
	if slot.kind == Kind.MOVE and pointed != null and pointed != slot and pointed.kind == Kind.MOVE:
		var apart: int = slot.order - pointed.order
		at.x += signf(apart) * 13.0 * pointed.lift / pow(absf(apart), 0.7)
	return at


func _draw() -> void:
	ci = get_canvas_item()
	if _projection == null:
		return
	var asking: bool = is_asking()
	if _fan_open and not asking:
		glow(Vector2(976, 556), 230.0, Color(0.03, 0.02, 0.02, 0.72))
		var hub: Slot = _by_id.get(EXERT_ID)
		for slot: Slot in _slots:
			if slot.kind == Kind.EXERT and hub != null:
				draw_line(hub.at + Vector2(0, -18.0), slot.at + Vector2(0, -2.0), Color(BLACK, 0.7), 5.0)
				draw_line(hub.at + Vector2(0, -18.0), slot.at + Vector2(0, -2.0), Color(bright(EXERT), 0.55), 2.0)
	var top: Slot = null
	for slot: Slot in _slots:
		if slot.r > 0.0 or (slot.kind == Kind.EXERT and not _fan_open):
			continue
		if slot.id == _pointed and not asking:
			top = slot
		else:
			_draw_tile(slot, asking)
	_draw_clasps()
	for slot: Slot in _slots:
		if slot.r > 0.0 and slot.shown:
			_draw_medal(slot, asking)
	if _reason != null:
		_draw_slip()
	if top != null:
		_draw_tile(top, asking)
		_draw_banner(top)
	if names_shown and not asking:
		_draw_names(top)


func _draw_tile(slot: Slot, asking: bool) -> void:
	var dim: float = maxf(_dim * 0.8, 1.0 if slot.off else 0.0)
	if (_fan_open and slot.kind != Kind.EXERT) or asking:
		dim = maxf(dim, 0.62)
	if _left.has(slot.id):
		dim = 1.0
	var grow: float = 1.0 + slot.lift * _grow_of(slot)
	var at: Vector2 = _place(slot)
	var turn: float = slot.turn * (1.0 - slot.lift)
	if slot.lit and dim < 0.5:
		glow(at + Vector2(0, -slot.h * 0.5), slot.h * 0.9, Color(GOLD_PALE, 0.4 + 0.2 * sin(now * 5.0)))
	if slot.kind == Kind.MOVE:
		tile(at, turn, Vector2(grow, grow), slot.tag, slot.art, slot.cost, slot.number, slot.lift, dim, false, slot.w, slot.h)
		if slot.lit:
			# The move chosen for the beat: a gold cord over its tile.
			draw_set_transform(at.round(), turn, Vector2(grow, grow))
			draw_rect(Rect2(-slot.w * 0.5 - 2.0, -slot.h - 2.0, slot.w + 4.0, slot.h + 4.0), GOLD_PALE, false, 2.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		bare(at, turn, Vector2(grow, grow), slot.tag, slot.art, slot.cost, "", slot.lift, dim, slot.dark, slot.w, slot.h)
	if slot.hit.has_focus() and slot.lift < 0.5:
		# The keys' and the pad's place while it is not pointed at.
		draw_set_transform(at.round(), turn, Vector2.ONE)
		draw_rect(Rect2(-slot.w * 0.5 - 3.0, -slot.h - 3.0, slot.w + 6.0, slot.h + 6.0), UiPalette.FOCUS, false, 2.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## One seal over each run of a tag's moves, and the way they beat one another, left to right.
func _draw_clasps() -> void:
	var groups: Array[Dictionary] = []
	for slot: Slot in _slots:
		if slot.kind != Kind.MOVE:
			continue
		var head: Vector2 = slot.at + Vector2(0, -slot.h - 2.0).rotated(slot.turn) + Vector2(0, (1.0 - _born(slot.order)) * 190.0 + _sink_px())
		if groups.is_empty() or groups.back()["tag"] != slot.tag:
			groups.append({"tag": slot.tag, "a": head, "b": head})
		else:
			groups.back()["b"] = head
	for index: int in groups.size():
		var group: Dictionary = groups[index]
		var c: Vector2 = ((group["a"] as Vector2) + (group["b"] as Vector2)) * 0.5
		var tag: StringName = group["tag"]
		if index + 1 < groups.size() and CombatMoveTags.beats(tag, groups[index + 1]["tag"]):
			var next: Vector2 = ((groups[index + 1]["a"] as Vector2) + (groups[index + 1]["b"] as Vector2)) * 0.5
			for k: int in 3:
				draw_set_transform(c.lerp(next, 0.38 + 0.12 * k), (next - c).angle(), Vector2.ONE)
				draw_colored_polygon(PackedVector2Array([Vector2(-5, -6), Vector2(4, 0), Vector2(-5, 6), Vector2(-2, 0)]), Color(GOLD_PALE, 0.35 + 0.25 * k * (1.0 - _dim)))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		seal(c, tag, 26.0, 18)


func _draw_medal(slot: Slot, asking: bool) -> void:
	var at: Vector2 = _place(slot)
	var pointed: bool = slot.id == _pointed and not asking
	if slot.kind == Kind.WAR:
		_draw_war(at, slot, pointed, slot.off or asking)
		return
	medal(at, slot.r + slot.lift * 2.0, slot.sign, slot.lit or pointed, slot.ring, slot.badge, slot.off or asking)
	if slot.hit.has_focus() and not pointed:
		draw_arc(at, slot.r + 5.0, 0.0, TAU, 32, UiPalette.FOCUS, 2.0)


## 「战」: the fight left to run by itself, or taken back (the two bars while it runs).
func _draw_war(c: Vector2, slot: Slot, pointed: bool, dim: bool) -> void:
	var r: float = WAR_R + slot.lift * 3.0
	var fade: float = 0.45 if dim else 1.0
	if not dim:
		glow(c, 70.0, Color(1.0, 0.35, 0.2, 0.28 + 0.1 * sin(now * 2.4) + (0.2 if pointed else 0.0)))
	draw_circle(c, r + 5.0, BLACK)
	draw_circle(c, r + 2.0, Color(GOLD, fade))
	draw_circle(c, r - 1.0, Color("7d1f14"))
	draw_circle(c + Vector2(0, -2), r - 5.0, Color("c2341f").darkened(0.45 if dim else 0.0))
	draw_arc(c, r - 9.0, 0.0, TAU, 48, Color(LIGHT, 0.35 * fade), 1.0)
	if _flow_running:
		draw_rect(Rect2(c.x - 14.0, c.y - 17.0, 10.0, 34.0), Color(LIGHT, fade))
		draw_rect(Rect2(c.x + 4.0, c.y - 17.0, 10.0, 34.0), Color(LIGHT, fade))
	elif worded():
		# TRANSLATORS: the one character on the battle's big round seal that lets the fight run by itself (连战).
		word(c + Vector2(0, 0), tr("战"), 36, Color(LIGHT, fade), 5, Color(BLACK, 0.6))
	else:
		sign_at(c, slot.sign, 48.0, Color(1, 1, 1, fade), LIGHT, Color(LIGHT, 0.7), LIGHT)
	if slot.hit.has_focus() and not pointed:
		draw_arc(c, r + 8.0, 0.0, TAU, 48, UiPalette.FOCUS, 2.0)


## Why the run stopped: a slip stamped beside 「战」 (two characters down it, or the stop's sign).
func _draw_slip() -> void:
	var c: Vector2 = SLIP_AT
	var fill: Color = Color("c2341f") if _reason.alarm else Color("7a5a2a")
	if _reason.alarm:
		glow(c, 52.0 + 6.0 * sin(now * 6.0), Color(1.0, 0.3, 0.15, 0.6))
	else:
		glow(c, 46.0, Color(GOLD_PALE, 0.35))
	draw_set_transform(c, -0.09, Vector2.ONE)
	var box := Rect2(-16, -26, 32, 52)
	draw_rect(box.grow(3.0), BLACK)
	draw_rect(box, fill)
	draw_rect(Rect2(box.position, Vector2(32, 26)), fill.lightened(0.1))
	draw_rect(box.grow(-3.0), Color(LIGHT, 0.5), false, 1.0)
	if not _slip_pick.is_empty():
		# It can be pressed: a gold edge, bright under the pointer or the keys.
		var at_it: bool = _slip.is_hovered() or _slip.has_focus()
		draw_rect(box.grow(2.0), GOLD_PALE if at_it else GOLD, false, 2.0)
		if _slip.has_focus():
			draw_rect(box.grow(6.0), UiPalette.FOCUS, false, 2.0)
	if worded() and _reason.stamp.length() <= 2:
		for index: int in _reason.stamp.length():
			var one: String = _reason.stamp[index]
			var wide: float = pf.get_string_size(one, L, -1, 18).x
			draw_string(pf, Vector2(roundf(-wide * 0.5), roundf(-26.0 + 19.0 + 24.0 * index)), one, L, -1, 18, LIGHT)
	else:
		draw_texture_rect(sign_picture(BattlePictures.reason_sign(_reason.alarm), LIGHT, Color(LIGHT, 0.7), LIGHT), Rect2(-16, -16, 32, 32), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Where the pointed thing's name is written: [its words' middle, their width, their size].
func _banner(slot: Slot) -> Array:
	var at: Vector2 = _place(slot)
	var px: int = 36
	var wide: float = pf.get_string_size(slot.name, L, -1, px).x
	if wide > 520.0:
		px = 18
		wide = pf.get_string_size(slot.name, L, -1, px).x
	var c := Vector2(clampf(at.x, wide * 0.5 + 40.0, CANVAS.x - 40.0 - wide * 0.5), at.y - slot.h * (1.0 + GROW_MOVE) - 34.0)
	if slot.kind == Kind.SPECIAL:
		# Over the whole block: a line of them never hides behind the name of the one below.
		c.y = FOOT_Y - BLOCK_STEP.y * ((_count(Kind.SPECIAL) + 2) / 3) - 36.0 + _sink_px()
	return [c, wide, px]


func _count(kind: int) -> int:
	var count: int = 0
	for slot: Slot in _slots:
		if slot.kind == kind:
			count += 1
	return count


## The name's stroke on the screen (the slip stands over it).
func banner_box(slot: Slot) -> Rect2:
	var banner: Array = _banner(slot)
	var c: Vector2 = banner[0]
	return get_global_transform() * Rect2(c.x - float(banner[1]) * 0.5 - 30.0, c.y - 24.0, float(banner[1]) + 60.0, 50.0)


## The top of what is written over a pointed thing, on the screen: its name, a 运功's price
## over that.
func banner_top(slot: Slot) -> float:
	var box: Rect2 = banner_box(slot)
	return box.position.y - (24.0 * get_global_transform().get_scale().y if not slot.price.is_empty() else 0.0)


## Where the line to the one aimed at (`toward`, on the screen) leaves the name: the end of its
## stroke on that one's side.
func aim_start(slot: Slot, toward: Vector2) -> Vector2:
	var box: Rect2 = banner_box(slot)
	var inset: float = 16.0 * get_global_transform().get_scale().x
	return Vector2(box.end.x - inset if toward.x >= box.get_center().x else box.position.x + inset, box.position.y + box.size.y * 0.32)


## The top of what stands at the foot's left (the 绝招, the stances) or its right (the medals
## round 「战」), on the screen: a slip in that column stands over it.
func column_top(left: bool) -> float:
	var top: float = FOOT_Y
	for slot: Slot in _slots:
		if not slot.shown or slot.kind not in ([Kind.SPECIAL, Kind.STANCE] if left else [Kind.ORDER, Kind.SMALL, Kind.WAR, Kind.MORE]):
			continue
		top = minf(top, slot.at.y - (slot.r if slot.r > 0.0 else slot.h))
	return (get_global_transform() * Vector2(0.0, top + _sink_px())).y


## The pointed thing's name, the only one written; a 运功's price over it.
func _draw_banner(slot: Slot) -> void:
	if slot.name.is_empty():
		return
	var banner: Array = _banner(slot)
	var c: Vector2 = banner[0]
	var wide: float = banner[1]
	var px: int = banner[2]
	var written: float = clampf(pointed_for() / seconds("name_ms", 160.0), 0.0, 1.0)
	Brush.stroke(ci, Rect2(c.x - wide * 0.5 - 30.0, c.y - 24.0, wide + 60.0, 50.0), Color(bright(slot.tag).darkened(0.55), 0.96), written, Brush.seed_of(slot.name), 30.0)
	draw_string_outline(pf, Vector2(roundf(c.x - wide * 0.5), roundf(c.y + px * 0.36)), slot.name, L, -1, px, 6, Color(BLACK, 0.85 * slot.lift))
	draw_string(pf, Vector2(roundf(c.x - wide * 0.5), roundf(c.y + px * 0.36)), slot.name, L, -1, px, Color(LIGHT, slot.lift))
	if not slot.price.is_empty():
		txt(Vector2(c.x - 150.0, c.y - 40.0), slot.price, 18, Color(GOLD_PALE, slot.lift), M, 300.0, 6)


## Every tile's name on a strip across its picture's foot (the pointed one's is over it already).
func _draw_names(pointed: Slot) -> void:
	for slot: Slot in _slots:
		if slot.r > 0.0 or slot == pointed or slot.name.is_empty() or (slot.kind == Kind.EXERT and not _fan_open):
			continue
		var at: Vector2 = _place(slot)
		var y: float = -slot.h + (22.0 if slot.kind == Kind.MOVE else 2.0) + (slot.w - (16.0 if slot.kind == Kind.MOVE else 4.0)) - 15.0
		draw_set_transform(at.round(), slot.turn, Vector2.ONE)
		var band := Rect2(-slot.w * 0.5 + 4.0, y, slot.w - 8.0, 15.0)
		draw_rect(band, Color(0.05, 0.03, 0.02, 0.82))
		draw_string(pf, Vector2(band.position.x + 2.0, band.position.y + 12.0), slot.name, M, band.size.x - 4.0, 12, LIGHT)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ---------------------------------------------------------------- the keys' and the pad's way

## Up from the moves to `button` while it stands over them (「放过」 while one is held for the
## player's choice: the keys and the pad must find their way back to it); null: no way up.
func wire_above(button: Button) -> void:
	if button == _above:
		return
	_above = button
	_wire_focus()


## Up from everything that has nothing over it to `control` (the mode's word); null: it stops there.
func wire_over(control: Control) -> void:
	if control == _over:
		return
	_over = control
	_wire_focus()


## Left and right along the row (the 绝招's lowest line, the stance in use, the moves, the
## orders, 「战」, 「…」), its ends stop; up and down within the 绝招's block, among the
## stances, from 「战」 to the small medals over it, from 运功 to its fan and from 「…」 to its
## list while they are open; up from the moves to what stands over them (wire_above()), from
## whatever has nothing over it to the mode's word (wire_over()); a stop's slip stands before
## 「战」 while a press on it changes the target. In a
## fight without 「战」 its small medals stand in the row themselves.
func _wire_focus() -> void:
	var row: Array[Hit] = []
	var block: Array[Slot] = []
	var stances: Array[Slot] = []
	var orders: Array[Slot] = []
	var small: Array[Slot] = []
	var fan: Array[Slot] = []
	var moves: Array[Slot] = []
	var war: Slot = _by_id.get(FLOW_ID)
	# (「战」 stands only where 连战 may play: _refresh_war().)
	var war_stands: bool = war != null and _flow != null and _war_seen
	for slot: Slot in _slots:
		match slot.kind:
			Kind.SPECIAL:
				block.append(slot)
			Kind.STANCE:
				stances.append(slot)
			Kind.MOVE:
				moves.append(slot)
			Kind.ORDER:
				orders.append(slot)
			Kind.SMALL:
				small.append(slot)
			Kind.EXERT:
				fan.append(slot)
	var lines: int = (block.size() + 2) / 3
	for index: int in block.size():
		if index / 3 == lines - 1:
			row.append(block[index].hit)
	if not stances.is_empty():
		row.append(stances[0].hit)
	for slot: Slot in moves:
		row.append(slot.hit)
	for index: int in mini(orders.size(), 3):
		row.append(orders[index].hit)
	if war_stands:
		if not _slip_pick.is_empty():
			row.append(_slip)
		row.append(war.hit)
	else:
		# Nothing else leads to the small medals round its place.
		for slot: Slot in small:
			row.append(slot.hit)
	if more_button != null:
		row.append(more_button as Hit)
	var all: Array[Hit] = [_slip]
	for slot: Slot in _slots:
		all.append(slot.hit)
	for hit: Hit in all:
		for side: StringName in [&"focus_neighbor_left", &"focus_neighbor_right", &"focus_neighbor_top", &"focus_neighbor_bottom"]:
			hit.set(side, hit.get_path_to(hit))
	for index: int in row.size():
		if index > 0:
			row[index].focus_neighbor_left = row[index].get_path_to(row[index - 1])
		if index + 1 < row.size():
			row[index].focus_neighbor_right = row[index].get_path_to(row[index + 1])
	for index: int in block.size():
		var hit: Hit = block[index].hit
		if index - 3 >= 0:
			hit.focus_neighbor_top = hit.get_path_to(block[index - 3].hit)
		if index + 3 < block.size():
			hit.focus_neighbor_bottom = hit.get_path_to(block[index + 3].hit)
		if index / 3 != lines - 1:
			if index % 3 > 0:
				hit.focus_neighbor_left = hit.get_path_to(block[index - 1].hit)
			if index % 3 < 2 and index + 1 < block.size():
				hit.focus_neighbor_right = hit.get_path_to(block[index + 1].hit)
	_chain(stances, &"focus_neighbor_top", &"focus_neighbor_bottom")
	for slot: Slot in stances:
		slot.hit.focus_neighbor_left = stances[0].hit.focus_neighbor_left if slot == stances[0] else slot.hit.get_path_to(row[maxi(0, row.find(stances[0].hit) - 1)])
		slot.hit.focus_neighbor_right = slot.hit.get_path_to(row[mini(row.size() - 1, row.find(stances[0].hit) + 1)])
	if war_stands and not small.is_empty():
		_chain(small, &"focus_neighbor_left", &"focus_neighbor_right")
		war.hit.focus_neighbor_top = war.hit.get_path_to(small[small.size() / 2].hit)
		for slot: Slot in small:
			slot.hit.focus_neighbor_bottom = slot.hit.get_path_to(war.hit)
	_chain(fan, &"focus_neighbor_left", &"focus_neighbor_right")
	for index: int in range(3, orders.size()):
		orders[index].hit.focus_neighbor_bottom = orders[index].hit.get_path_to(orders[index - 3].hit)
		orders[index - 3].hit.focus_neighbor_top = orders[index - 3].hit.get_path_to(orders[index].hit)
	if exert_button != null and not fan.is_empty():
		for slot: Slot in fan:
			slot.hit.focus_neighbor_bottom = slot.hit.get_path_to(exert_button)
		if _fan_open:
			# Up from 运功 into its fan: from the medal that tops its column, when the orders
			# fill a second line over it.
			var top: int = orders.find(_by_id[EXERT_ID])
			while top >= 0 and top + 3 < orders.size():
				top += 3
			var under_fan: Button = exert_button if top < 0 else orders[top].hit
			under_fan.focus_neighbor_top = under_fan.get_path_to(fan[0].hit)
	# The 「…」 list: down it and on to 「…」, its sides and its top stop.
	var words: Array[Button] = []
	for child: Node in _more_list.get_children():
		words.append(child as Button)
	for index: int in words.size():
		var word: Button = words[index]
		var stay: NodePath = word.get_path_to(word)
		word.focus_neighbor_left = stay
		word.focus_neighbor_right = stay
		word.focus_neighbor_top = word.get_path_to(words[index - 1]) if index > 0 else stay
		word.focus_neighbor_bottom = word.get_path_to(words[index + 1]) if index + 1 < words.size() else (word.get_path_to(more_button) if more_button != null else stay)
	if more_button != null and _more_open and not words.is_empty():
		more_button.focus_neighbor_top = more_button.get_path_to(words[words.size() - 1])
	if _above != null and is_instance_valid(_above):
		for slot: Slot in moves:
			slot.hit.focus_neighbor_top = slot.hit.get_path_to(_above)
	if _over != null and is_instance_valid(_over):
		# Up from whatever has nothing over it here (an open fan is its own place).
		var tops: Array[Hit] = [_slip]
		for slot: Slot in _slots:
			if slot.kind != Kind.EXERT:
				tops.append(slot.hit)
		for hit: Hit in tops:
			if hit.focus_neighbor_top == hit.get_path_to(hit):
				hit.focus_neighbor_top = hit.get_path_to(_over)


static func _chain(slots: Array[Slot], back: StringName, on: StringName) -> void:
	for index: int in slots.size():
		if index > 0:
			slots[index].hit.set(back, slots[index].hit.get_path_to(slots[index - 1].hit))
		if index + 1 < slots.size():
			slots[index].hit.set(on, slots[index].hit.get_path_to(slots[index + 1].hit))
