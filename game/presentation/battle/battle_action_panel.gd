class_name BattleActionPanel
extends PanelContainer

## 战斗界面第二轮 (DECISIONS「战斗界面 · 节拍条」; 战斗拍数 B before it): the fight's panel.
## - The stances in a column on the left (changed seldom).
## - On top, the strip: 「还剩 N 拍」, the beats as slots in one groove (BattleBeatChips) and
##   one sentence — what the target's next move is (他起手：守), what the last beat came to
##   (你出虚，他起手守 · 克), or, pointing at a move, what it would take (占 2 拍，出完还剩 0 拍;
##   red when the beats cannot pay). While the school can still win a beat a dashed slot says
##   how. The beats read 拍 throughout the panel.
## - The moves in columns by their tag (快 / 重 / 虚 / 守, then 平), each column under its tag's
##   word and colour; each button the move's name over 「标签 · N 拍」, never a verdict on the
##   target's move (the ring is a map, not advice); a move the school locks or the beats
##   cannot pay is dimmed with why (够不着, 拍不够). The buttons never reorder.
## - The orders: the performs and the other actions as buttons with their price small in the
##   corner, every 运功 in one menu, 逃跑 and 投降 small at the end, then 按刀 (a 蓄 school only,
##   师娘彩蛋 番坊 G1) and 收势.
## - What waits and the planned order, 取消, 加力 and 改为自动 at the orders' end.
## - On the right the counter ring (BattleCounterRing): the target's next move ringed, the
##   tag pointed at lit with what it beats and what beats it.
## ES2's one-beat round shows no strip, no costs and no 收势. The panel never locks
## input to a show: the buttons answer whenever the rule says the player may act.

signal action_requested(action_id: StringName)
signal cancel_requested(expected_request_id: StringName)
## enforce.c: set at once, not queued (it has no busy check).
signal enforce_requested(points: int)
## 战斗决策层 1B: the move chosen for this beat, the stance, the 自动 switch.
signal move_requested(action_id: StringName)
signal stance_requested(stance: int)
signal manual_toggled(on: bool)
## 战斗拍数 B: 收势, the beats left this round given up.
signal yield_requested
## 师娘彩蛋 番坊 G1 (DECISIONS「鬼笠馆的打法：蓄」): 按刀, the next beat held for a hand next round.
signal hold_requested
## Automatic exchange and takeover use a separate control. The controller owns the clock.
signal flow_requested

var eye_refund: int = 0
var catalog: BattleActionPresentationCatalog = BattleActionPresentationCatalog.new()
## The order buttons (by action ID) in the row's order, the 运功 menu among them; the suites
## walk `_actions`. An exert has no button of its own: it is an item of `exert_menu`.
var _actions: HBoxContainer
var action_buttons: Dictionary[StringName, Button] = {}
var exert_menu: MenuButton
var _exert_ids: Array[StringName] = []
## 逃跑 and 投降 behind one button (「…」) at the row's end while the orders are too long for
## their room (a long language's performs), and the exerts with them while that is not enough:
## the row never takes a smaller face and never scrolls (DECISIONS「小屏战斗排法」). Their own
## buttons stay in `action_buttons` and 运功's list stays its own, not shown.
var fold_menu: MenuButton
## 逃跑 and 投降 as offered; what the list holds now, in its order; how far the row is folded
## (0 not, 1 逃跑 and 投降, 2 the exerts too).
var _fold_ids: Array[StringName] = []
var _fold_items: Array[StringName] = []
var _folded: int = 0
## Where a move's card may stand (global; the controller's: between the two side panels, so
## both 气 and his 起手 stay in sight). Unset: over the panel's own width.
var card_room: Callable
var _shown_ids: Array[StringName] = []
## The actions that cannot run now (CombatTacticalActionInfo.unavailable_reason).
var _unavailable: Dictionary[StringName, String] = {}
var _displayed_request_id: StringName = &""
var _empty: Label
## What waits: 等你出招, 排定 (at the orders' end).
var _queue: Label
var _cancel: Button
var enforce_row: HBoxContainer
var enforce_text: Label
var enforce_amount: SpinBox
var enforce_button: Button
var _shown_factor: int = -1
var _shown_encounter: StringName = &""
## The move buttons (by action ID) with their lines, the columns, the stance column, the
## switches.
var _moves: HBoxContainer
var _shown_move_ids: Array[StringName] = []
var move_buttons: Dictionary[StringName, Button] = {}
var _move_titles: Dictionary[StringName, Label] = {}
var _move_subs: Dictionary[StringName, Label] = {}
var _move_ridges: Dictionary[StringName, ColorRect] = {}
var _move_tags: Dictionary[StringName, StringName] = {}
var _column_tags: Array[StringName] = []
var stance_column: VBoxContainer
var stance_buttons: Dictionary[int, Button] = {}
var manual_button: Button
var flow_button: Button
var _slip: BoxContainer
var _flow_label: String = ""
var yield_button: Button
## 师娘彩蛋 番坊 G1: 按刀 — a plaque of the panel's wood before 收势, shown only to a 蓄 school.
var hold_button: Button
## 按刀's edge: the steel grey of 鬼笠刀法 (battle_stage.json's colour for it).
const HOLD_COLOR := Color("8e98a8")
## The strip: the words before the slots, the slots, the sentence after them.
var strip_row: HBoxContainer
## Closed up (DECISIONS「战斗一排」): the flow bar whose stamp, 锁定 and turn order stand in the
## strip row; null in the full layout, where the bar is a row of its own.
var flow_parts: BattleFlowBar = null
## The strip's sentence with nothing pointed at (what the turn order makes room for).
var _rest_line: String = ""
var _left_word: Label
var chips: BattleBeatChips
var strip_text: Label
var ring: BattleCounterRing
## 飞牌盖印 (DECISIONS「战斗观感 C」): the pressed move's plaque flying up and stamped onto its slot, drawn
## over the whole panel; whether it is still filling (the count waits for it).
var beat_fill: BattleBeatFill
var _filling: bool = false
## The count before the press, shown while its fill plays; the font size the count was fitted at.
var _left_before: int = 0
var _left_px: int = -1
## The rows that dim while the round plays (DECISIONS「战斗演出」; the buttons' own disabled
## state is the rule's) and are bright while the fight waits for the player.
var decision_area: VBoxContainer
const PLAYING_DIM: float = 0.55
## 飞牌盖印: the seal's knock as a move's plaque strikes its slot — higher and quieter than a
## verdict's seal.
const STAMP_PITCH: float = 1.35
const STAMP_DB: float = -6.0
var _bounce: Tween
## (action_id) -> PackedStringArray: [question, choice] when the action is asked
## first (owner: 天邪虎啸, powerfade), empty otherwise.
var confirm_text: Callable
## The question in place of the action buttons; the fight goes on meanwhile.
var prompt: ConfirmPrompt
var _asking_id: StringName = &""
var _rows: HBoxContainer
var _orders: HBoxContainer
## On a short screen (ApplicationShellLayout.SHORT_HEIGHT) the panel closes up (DECISIONS「小屏
## 战斗排法」): everything stays at the pixel face's own size and the panel shows less instead —
## the moves in two rows of wide one-line plaques, a price as gold lozenges, no counter ring,
## and a move's card (BattleMoveCard) over the panel while it is pointed at.
var _compact: bool = false
## 招式签: what a move is, shown over the panel while it is pointed at on a short screen.
var card: BattleMoveCard
## The stance column's heading; a move's hover as the full layout's tooltip and the card's text.
var _posture: Label
var _slip_paper: StyleBox
var _board: StyleBox
var _low_board: StyleBox
var _move_notes: Dictionary[StringName, String] = {}
## The strip's sentence: the projection last shown, the move or action pointed at, what the
## last beat came to, and what the panel last saw of the round (to tell a new beat).
var _projection: BattlePresentationProjection
var _pointed: StringName = &""
var _result: String = ""
var _seen_spent: int = 0
var _seen_earned: int = 0
var _seen_base: int = -1
var _seen_encounter: StringName = &""
## 战斗拍数 E: the record of the round last looked at (a round run whole between looks is new).
var _seen_round: CombatRoundBeats = null
## A focus the battle set itself (the first move when it waits) points at nothing: only the
## player's own walking or hovering does.
var _quiet_focus: bool = false
## 「放过」 on the right panel while it asks 了结 / 放过: the moves' up (wire_above()).
var _above_rows: Button = null
## Whether the strip shows now (the switches stand at its end when closed up).
var _strip_shown: bool = false

## 像素界面: the move button (two lines of the pixel face), an order's (48 high); on a short
## screen lower and narrower.
const MOVE_SIZE := Vector2(96, 52)
const COMPACT_MOVE_SIZE := Vector2(96, 26)
## Closed up, a tag's moves stand in this many rows (two moves a tag: one over the other).
const COMPACT_MOVE_ROWS: int = 2
const MOVE_ROW_GAP: int = 3
const HEAD_HEIGHT: float = 20.0
const ACTION_SIZE := Vector2(64, 48)
const COMPACT_ACTION_HEIGHT: float = 30.0
const COMPACT_STANCE_WIDTH: float = 44.0
## A price as lozenges at a button's right edge (closed up): the meta that holds the count, and
## the room they take.
const PIPS: StringName = &"cost_pips"
## What the closed-up board gives back of its inner margins, over and under.
const LOW_BOARD_TRIM := Vector2(5, 3)
const PIP_ROOM: float = 9.0
const STANCE_SIZE := Vector2(64, 40)
const COLUMN_GAP: int = 9
const COMPACT_COLUMN_GAP: int = 6
const RIDGE_WIDTH: float = 4.0
const SMALL_SIZE: int = 12
const SUB_COLOR := UiPalette.LORE
const SHORT_COLOR := Color("ff9f86")
## The columns' order: the ring's four, then 平.
const COLUMNS: Array[StringName] = [CombatMoveTags.QUICK, CombatMoveTags.HEAVY, CombatMoveTags.FEINT, CombatMoveTags.GUARD, CombatMoveTags.NONE]


func _ready() -> void:
	# Use the shell's worn ebony, with the original insets for the stage and focus walk.
	_board = GameTheme.shared().get_stylebox("panel", &"PanelContainer")
	# Closed up the same board with less wood over and under its rows.
	_low_board = _board.duplicate()
	_low_board.content_margin_top = _board.get_content_margin(SIDE_TOP) - LOW_BOARD_TRIM.x
	_low_board.content_margin_bottom = _board.get_content_margin(SIDE_BOTTOM) - LOW_BOARD_TRIM.y
	add_theme_stylebox_override("panel", _board)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	add_child(column)
	_rows = HBoxContainer.new()
	_rows.name = "Body"
	_rows.add_theme_constant_override("separation", 8)
	column.add_child(_rows)
	stance_column = VBoxContainer.new()
	stance_column.name = "Stances"
	stance_column.add_theme_constant_override("separation", 4)
	stance_column.alignment = BoxContainer.ALIGNMENT_END
	stance_column.visible = false
	_rows.add_child(stance_column)
	_posture = Label.new()
	# TRANSLATORS: the fighter's physical stance. Changing it costs beats.
	_posture.text = "姿态"
	_posture.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_posture.add_theme_font_size_override("font_size", SMALL_SIZE)
	_posture.add_theme_color_override("font_color", UiPalette.BUTTON_GOLD)
	stance_column.add_child(_posture)
	for value: int in [CombatStance.Value.ATTACK, CombatStance.Value.GUARD, CombatStance.Value.EVADE]:
		var button := Button.new()
		button.name = "Stance%s" % CombatStance.STORAGE[value].capitalize()
		# The source text: the button translates it as it draws, so a language switch reaches it.
		button.text = CombatStance.LABELS[value]
		button.tooltip_text = CombatStance.DESCRIPTIONS[value]
		button.toggle_mode = true
		# 界面重做 4: the stance held is lacquer.
		button.theme_type_variation = &"ToggleButton"
		button.custom_minimum_size = STANCE_SIZE
		button.pressed.connect(_stance_pressed.bind(value))
		_add_cost_label(button)
		BattleMovePlaque.dress_plain(button)
		stance_column.add_child(button)
		stance_buttons[value] = button
	decision_area = VBoxContainer.new()
	decision_area.name = "Decisions"
	decision_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	decision_area.add_theme_constant_override("separation", 4)
	_rows.add_child(decision_area)
	strip_row = HBoxContainer.new()
	strip_row.name = "StripRow"
	strip_row.add_theme_constant_override("separation", 10)
	strip_row.visible = false
	decision_area.add_child(strip_row)
	_left_word = Label.new()
	_left_word.name = "Left"
	_left_word.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_left_word.custom_minimum_size.y = BattleBeatChips.CHIP.y + BattleBeatChips.PAD.y * 2
	_left_word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_left_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_left_word.add_theme_font_size_override("font_size", GameTheme.text_size(18))
	_left_word.add_theme_color_override("font_color", UiPalette.LANTERN)
	strip_row.add_child(_left_word)
	chips = BattleBeatChips.new()
	chips.name = "BeatChips"
	chips.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	strip_row.add_child(chips)
	strip_row.resized.connect(_fit_strip)
	strip_text = Label.new()
	strip_text.name = "StripText"
	strip_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	strip_text.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	strip_text.custom_minimum_size.y = _left_word.custom_minimum_size.y
	strip_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	strip_text.clip_text = true
	strip_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	strip_text.max_lines_visible = 2
	strip_text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	strip_text.add_theme_font_size_override("font_size", GameTheme.text_size(18))
	strip_row.add_child(strip_text)
	var moves_scroll := ScrollContainer.new()
	moves_scroll.name = "MoveRow"
	moves_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	moves_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	moves_scroll.custom_minimum_size.y = MOVE_SIZE.y + 22
	moves_scroll.follow_focus = true
	moves_scroll.visible = false
	decision_area.add_child(moves_scroll)
	_moves = HBoxContainer.new()
	_moves.name = "Moves"
	_moves.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_moves.add_theme_constant_override("separation", COLUMN_GAP)
	moves_scroll.add_child(_moves)
	# DECISIONS「手柄焦点区」: the D-pad stays in the panel (never out to the cards or the log);
	# out of the move row it goes to the order straight below, up to what stands above.
	FocusZone.mark(self)
	FocusZone.mark(moves_scroll, {SIDE_TOP: _above_moves, SIDE_BOTTOM: _below_moves})
	var orders_scroll := ScrollContainer.new()
	orders_scroll.name = "OrderRow"
	orders_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	orders_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	orders_scroll.custom_minimum_size.y = ACTION_SIZE.y
	orders_scroll.follow_focus = true
	decision_area.add_child(orders_scroll)
	var orders := HBoxContainer.new()
	orders.name = "Orders"
	# Let the clipped status label use the space between the orders and the switch.
	orders.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	orders.add_theme_constant_override("separation", 8)
	orders_scroll.add_child(orders)
	_orders = orders
	_actions = HBoxContainer.new()
	_actions.name = "Actions"
	_actions.add_theme_constant_override("separation", 8)
	orders.add_child(_actions)
	exert_menu = MenuButton.new()
	exert_menu.name = "Exerts"
	# TRANSLATORS: the battle panel's one button for every 运功 (exert) the player can do; it opens a list.
	exert_menu.text = "运功"
	exert_menu.custom_minimum_size = ACTION_SIZE
	exert_menu.flat = false
	exert_menu.switch_on_hover = false
	# A MenuButton is not walked to by default: the keys and the pad reach it along the orders.
	exert_menu.focus_mode = Control.FOCUS_ALL
	exert_menu.get_popup().id_pressed.connect(_exert_chosen)
	exert_menu.get_popup().visibility_changed.connect(_place_order_list.bind(exert_menu))
	_add_cost_label(exert_menu)
	BattleMovePlaque.dress_plain(exert_menu)
	fold_menu = MenuButton.new()
	fold_menu.name = "Fold"
	fold_menu.text = "…"
	fold_menu.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	fold_menu.flat = false
	fold_menu.switch_on_hover = false
	fold_menu.focus_mode = Control.FOCUS_ALL
	fold_menu.visible = false
	fold_menu.get_popup().id_pressed.connect(_fold_chosen)
	fold_menu.get_popup().visibility_changed.connect(_place_order_list.bind(fold_menu))
	_add_cost_label(fold_menu)
	BattleMovePlaque.dress_plain(fold_menu)
	hold_button = Button.new()
	hold_button.name = "HoldBlade"
	# TRANSLATORS: the battle panel's button of 鬼笠刀法 (蓄): hold the blade this move, strike nothing, and have one more move next round.
	hold_button.text = "按刀"
	hold_button.custom_minimum_size = ACTION_SIZE
	hold_button.visible = false
	hold_button.pressed.connect(func() -> void: hold_requested.emit())
	_add_cost_label(hold_button)
	BattleMovePlaque.dress_plain(hold_button, HOLD_COLOR)
	orders.add_child(hold_button)
	yield_button = Button.new()
	yield_button.name = "YieldRound"
	# TRANSLATORS: the battle panel's button that gives up the moves left this round (the enemies act, the next round waits for you).
	yield_button.text = "收势"
	# TRANSLATORS: hover of 收势.
	yield_button.tooltip_text = "放弃这一回合剩下的拍，让对手出招；赢来的拍照样归你。"
	yield_button.theme_type_variation = &"ChipButton"
	yield_button.custom_minimum_size = ACTION_SIZE
	yield_button.visible = false
	yield_button.pressed.connect(func() -> void: yield_requested.emit())
	BattleMovePlaque.dress_plain(yield_button)
	orders.add_child(yield_button)
	# What waits and the switches stand at the orders' end (the row has room for them).
	var status_row: HBoxContainer = orders
	_queue = Label.new()
	_queue.name = "Status"
	_queue.clip_text = true
	_queue.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_queue.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_queue.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_queue.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_queue.add_theme_color_override("font_color", UiPalette.LORE)
	_queue.add_theme_font_size_override("font_size", GameTheme.text_size(16))
	status_row.add_child(_queue)
	_cancel = Button.new()
	_cancel.name = "CancelQueue"
	_cancel.text = "取消已排定的操作"
	_cancel.theme_type_variation = &"ChipButton"
	_cancel.custom_minimum_size = Vector2(64, 36)
	_cancel.pressed.connect(_cancel_pressed)
	BattleMovePlaque.dress_plain(_cancel)
	status_row.add_child(_cancel)
	InputGlyphs.decorate(_cancel, &"battle_back")
	enforce_row = HBoxContainer.new()
	enforce_row.name = "Enforce"
	enforce_row.add_theme_constant_override("separation", 8)
	status_row.add_child(enforce_row)
	enforce_text = Label.new()
	enforce_row.add_child(enforce_text)
	enforce_amount = SpinBox.new()
	enforce_amount.name = "EnforceAmount"
	enforce_amount.min_value = 0
	enforce_amount.step = 1
	enforce_row.add_child(enforce_amount)
	enforce_button = Button.new()
	enforce_button.name = "EnforceButton"
	enforce_button.text = "加力"
	enforce_button.custom_minimum_size = Vector2(64, 36)
	enforce_button.pressed.connect(_enforce_pressed)
	BattleMovePlaque.dress_plain(enforce_button)
	enforce_row.add_child(enforce_button)
	manual_button = Button.new()
	manual_button.name = "ManualTurns"
	manual_button.theme_type_variation = &"ChipButton"
	manual_button.custom_minimum_size = Vector2(96, 36)
	manual_button.visible = false
	manual_button.pressed.connect(_manual_pressed)
	BattleMovePlaque.dress_plain(manual_button, UiPalette.PATINA)
	status_row.add_child(manual_button)
	_build_slip()
	orders_scroll.resized.connect(_fit_fold)
	_empty = Label.new()
	_empty.text = "现在没有可用的操作。"
	_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_empty)
	prompt = ConfirmPrompt.new()
	prompt.name = "ActionQuestion"
	# In a fight Esc is the pause: B / Backspace answer 取消.
	prompt.cancel_action = &"battle_back"
	prompt.hide()
	prompt.confirmed.connect(_on_prompt_answered.bind(true))
	prompt.cancelled.connect(_on_prompt_answered.bind(false))
	column.add_child(prompt)
	# 节拍填格: over the whole panel, after everything else (the rows dim while the round plays).
	beat_fill = BattleBeatFill.new()
	beat_fill.name = "BeatFill"
	beat_fill.z_index = 4
	beat_fill.finished.connect(_fill_finished)
	# The stamp's knock as the plaque strikes its slot.
	beat_fill.landed.connect(func() -> void: BattleSounds.cue(BattleSounds.SEAL, STAMP_PITCH, STAMP_DB))
	add_child(beat_fill)
	card = BattleMoveCard.new()
	card.name = "MoveCard"
	card.z_index = 5
	add_child(card)


## The matchup and the main seal share a leaf of the game's worn paper. On a narrow
## screen stack them. Neither can disappear off the scrollable orders or dim with them.
func _build_slip() -> void:
	var sheet := PanelContainer.new()
	sheet.name = "Tactics"
	var paper := UiBlocks.spec(UiBlocks.Kind.PAPER, UiPalette.PAPER, UiPalette.PAPER_SIDE, 80, 58, 7, 2, 71)
	_slip_paper = UiBlocks.material(paper, Vector4(8, 6, 8, 9))
	sheet.add_theme_stylebox_override("panel", _slip_paper)
	sheet.visible = false
	_rows.add_child(sheet)
	_slip = BoxContainer.new()
	_slip.alignment = BoxContainer.ALIGNMENT_CENTER
	_slip.add_theme_constant_override("separation", 4)
	sheet.add_child(_slip)
	ring = BattleCounterRing.new()
	ring.name = "CounterRing"
	ring.visible = false
	_slip.add_child(ring)
	flow_button = Button.new()
	flow_button.name = "Exchange"
	flow_button.theme_type_variation = &"PrimaryButton"
	flow_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	flow_button.visible = false
	flow_button.pressed.connect(func() -> void: flow_requested.emit())
	flow_button.draw.connect(_gild_seal)
	_slip.add_child(flow_button)
	resized.connect(_fit_slip)
	_fit_slip()


func _fit_slip() -> void:
	_slip.vertical = _compact or size.x < 1200.0
	ring.set_compact(_compact)
	# Closed up there is no ring: the seal stands alone on the panel's own wood, no leaf under it.
	var sheet := _slip.get_parent() as PanelContainer
	if _compact:
		sheet.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	else:
		sheet.add_theme_stylebox_override("panel", _slip_paper)
	_fit_flow_text()


## The seal is as wide as its word needs at the pixel face's own size (never a smaller face).
func _fit_flow_text() -> void:
	var font: Font = GameTheme.pixel_font()
	var least: Vector2 = Vector2(86, 64) if _compact else (Vector2(128, 54) if _slip.vertical else Vector2(100, 88))
	var wide: float = font.get_string_size(_flow_label, HORIZONTAL_ALIGNMENT_LEFT, -1, GameTheme.BODY_SIZE).x
	flow_button.custom_minimum_size = Vector2(maxf(least.x, ceilf(wide) + 32.0), least.y)
	flow_button.add_theme_font_override("font", font)
	flow_button.add_theme_font_size_override("font_size", GameTheme.BODY_SIZE)
	flow_button.add_theme_color_override("font_color", UiPalette.BUTTON_LIT)
	flow_button.add_theme_color_override("font_outline_color", UiPalette.LACQUER_SIDE)
	flow_button.add_theme_constant_override("outline_size", 2)


func _gild_seal() -> void:
	var box := Rect2(Vector2(6, 5), flow_button.size - Vector2(12, 14))
	var gold := Color(UiPalette.BUTTON_GOLD, 0.45 if flow_button.disabled else 0.95)
	var rim: PackedVector2Array = BattleMovePlaque.cut_box(box, 5, 5)
	rim.append(rim[0])
	flow_button.draw_polyline(rim, gold, 1.0)
	var inner: PackedVector2Array = BattleMovePlaque.cut_box(box.grow(-3), 4, 4)
	inner.append(inner[0])
	flow_button.draw_polyline(inner, Color(gold, gold.a * 0.65), 1.0)
	for y: float in [box.position.y, box.end.y]:
		var at := Vector2(box.get_center().x, y)
		flow_button.draw_colored_polygon(PackedVector2Array([at + Vector2.LEFT * 7, at + Vector2.UP * 3, at + Vector2.RIGHT * 7, at + Vector2.DOWN * 3]), gold)


func set_flow(label: String, enabled: bool = true) -> void:
	var was_shown: bool = flow_button.visible
	if label != _flow_label:
		_flow_label = label
		flow_button.text = label
		flow_button.tooltip_text = label
		_fit_flow_text()
	flow_button.disabled = not enabled
	flow_button.visible = not label.is_empty() and not is_asking()
	(_slip.get_parent() as Control).visible = ring.visible or flow_button.visible
	if was_shown != flow_button.visible:
		_wire_focus()


## The number shown on a plaque follows its place, including disabled moves.
func press_number(index: int) -> bool:
	if index < 1 or index > 8 or is_asking() or not _moves.is_visible_in_tree():
		return false
	var order: Array[StringName] = move_order()
	if index > order.size():
		return false
	var button: Button = move_buttons[order[index - 1]]
	if button.disabled:
		return false
	button.pressed.emit()
	return true


func _notification(what: int) -> void:
	# The 运功 menu is out of the tree while no exert is offered: it goes with the panel.
	if what == NOTIFICATION_PREDELETE:
		for menu: MenuButton in [exert_menu, fold_menu]:
			if is_instance_valid(menu) and menu.get_parent() == null:
				menu.free()
	# The move's card stands free of the panel's layout: it goes when the panel is hidden.
	elif what == NOTIFICATION_VISIBILITY_CHANGED and is_instance_valid(card) and not is_visible_in_tree():
		card.put_away()


## A short screen: the panel closes up — the moves in two rows of low one-line plaques (a
## tag's two one over the other, so each is wide enough for its name), the orders one line high
## with their price as lozenges, no counter ring (the move's card says it), and 取消 / 加力 /
## 改为自动 moved up to the strip's end (what waits is the strip's cursor then); the stances keep
## their column. Back to the full layout with false.
func set_compact(on: bool) -> void:
	if on == _compact:
		return
	_compact = on
	add_theme_stylebox_override("panel", _low_board if on else _board)
	var action_height: float = COMPACT_ACTION_HEIGHT if on else ACTION_SIZE.y
	(_orders.get_parent() as Control).custom_minimum_size.y = action_height
	# The rows' scrollbars take 8 units each: closed up they scroll without one (the wheel,
	# the focus).
	for scroll: ScrollContainer in [_moves.get_parent() as ScrollContainer, _orders.get_parent() as ScrollContainer]:
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER if on else ScrollContainer.SCROLL_MODE_AUTO
	chips.set_compact(on)
	_fit_slip()
	var strip_height: float = (BattleBeatChips.COMPACT_CHIP.y if on else BattleBeatChips.CHIP.y) + BattleBeatChips.pad_of(on).y * 2
	_left_word.custom_minimum_size.y = strip_height
	strip_text.custom_minimum_size.y = strip_height
	# One line closed up: the move's card carries what a second line would.
	strip_text.max_lines_visible = 1 if on else 2
	strip_text.autowrap_mode = TextServer.AUTOWRAP_OFF if on else TextServer.AUTOWRAP_WORD_SMART
	_posture.add_theme_font_size_override("font_size", GameTheme.BODY_SIZE if on else SMALL_SIZE)
	# Closed up every gap is MOVE_ROW_GAP, so the stance column's heading and buttons stand level
	# with the heads, the two rows of moves and the orders beside them.
	decision_area.add_theme_constant_override("separation", MOVE_ROW_GAP if on else 4)
	stance_column.add_theme_constant_override("separation", MOVE_ROW_GAP if on else 4)
	_posture.custom_minimum_size.y = HEAD_HEIGHT if on else 0.0
	_posture.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var level: Array[float] = [COMPACT_MOVE_SIZE.y, COMPACT_MOVE_SIZE.y, COMPACT_ACTION_HEIGHT]
	var row: int = 0
	for value: int in [CombatStance.Value.ATTACK, CombatStance.Value.GUARD, CombatStance.Value.EVADE]:
		var button: Button = stance_buttons[value]
		button.custom_minimum_size = Vector2(COMPACT_STANCE_WIDTH, level[row]) if on else STANCE_SIZE
		row += 1
		_fit_order_button(button)
	if _projection != null:
		_present_stances(_projection)
	for id: StringName in move_buttons:
		_fit_move_button(move_buttons[id])
		move_buttons[id].tooltip_text = "" if on else _move_notes.get(id, "")
	_moves.add_theme_constant_override("separation", COMPACT_COLUMN_GAP if on else COLUMN_GAP)
	_orders.add_theme_constant_override("separation", 4 if on else 8)
	_actions.add_theme_constant_override("separation", 4 if on else 8)
	for column: Node in _moves.get_children():
		_fit_column(column as Control)
	_fit_move_rows()
	if not on:
		card.put_away()
	for child: Node in _actions.get_children():
		if child is Button:
			(child as Button).custom_minimum_size = Vector2(COMPACT_STANCE_WIDTH if on else ACTION_SIZE.x, action_height)
			_fit_order_button(child as Button)
	for button: Button in [yield_button, hold_button]:
		button.custom_minimum_size = Vector2(COMPACT_STANCE_WIDTH if on else ACTION_SIZE.x, action_height)
	for button: Button in [hold_button, yield_button, exert_menu, fold_menu, _cancel, manual_button, enforce_button]:
		_fit_order_button(button)
	_place_status()
	for button: Button in [_cancel, manual_button, enforce_button]:
		button.custom_minimum_size.y = 28.0 if on else 36.0
	_fit_fold()
	_wire_focus()
	_show_ring()
	if _projection != null:
		_show_card()


## A tag's column for the layout now: its moves side by side, or closed up in COMPACT_MOVE_ROWS
## rows (two moves: one over the other); the column as wide as the moves it has side by side.
func _fit_column(column: Control) -> void:
	var grid := column.get_node("Buttons") as GridContainer
	grid.columns = _columns_for(grid.get_child_count())
	grid.add_theme_constant_override("h_separation", 3 if _compact else 5)
	grid.add_theme_constant_override("v_separation", MOVE_ROW_GAP)
	column.add_theme_constant_override("separation", MOVE_ROW_GAP if _compact else 2)
	column.size_flags_stretch_ratio = float(grid.columns)
	(column.get_node("Head") as Control).queue_redraw()


func _columns_for(count: int) -> int:
	return maxi(1, ceili(float(count) / float(COMPACT_MOVE_ROWS))) if _compact else maxi(1, count)


## The rows the move columns stand in now (the tallest column's).
func move_rows() -> int:
	var rows: int = 1
	for column: Node in _moves.get_children():
		var grid := column.get_node("Buttons") as GridContainer
		rows = maxi(rows, ceili(float(grid.get_child_count()) / float(grid.columns)))
	return rows


## The move row's height for the rows it has now.
func _fit_move_rows() -> void:
	var rows: int = move_rows()
	var plaque: float = COMPACT_MOVE_SIZE.y if _compact else MOVE_SIZE.y
	var under_head: float = MOVE_ROW_GAP if _compact else 2.0
	(_moves.get_parent() as Control).custom_minimum_size.y = HEAD_HEIGHT + under_head + rows * plaque + (rows - 1) * MOVE_ROW_GAP


## What waits, 取消, 加力 and 改为自动: at the orders' end; closed up at the strip's end while
## it shows (the orders' row is full then), else still at the orders' end (the one-beat round, a question).
func _place_status() -> void:
	var to: Node = strip_row if _compact and _strip_shown else _orders
	for node: Node in [_queue, _cancel, enforce_row, manual_button]:
		if node.get_parent() != to:
			node.get_parent().remove_child(node)
			to.add_child(node)
	_queue.visible = to == _orders
	# The keys walk them in the row they stand in now.
	_wire_focus()


## Closed up, the flow bar is not a row of its own (DECISIONS「战斗一排」): its stamp stands at
## the strip row's head, 锁定 and the turn order after the sentence; the count goes after the
## slots (it gives its room to a long sentence, and the slots do not move when it does). The
## row then runs the panel's whole width, over the stances and the seal too.
func host_flow(bar: BattleFlowBar) -> void:
	var board: Node = _rows.get_parent() if _compact else decision_area
	if strip_row.get_parent() != board:
		strip_row.get_parent().remove_child(strip_row)
		board.add_child(strip_row)
		board.move_child(strip_row, 0)
	# The rows under it stand on the board's foot, level with the stances (the strip's row no
	# longer holds the column open above them).
	decision_area.alignment = BoxContainer.ALIGNMENT_END if _compact else BoxContainer.ALIGNMENT_BEGIN
	if _compact:
		flow_parts = bar
		if _left_word.get_index() < chips.get_index():
			strip_row.move_child(_left_word, chips.get_index())
		bar.lend(strip_row, strip_text)
	elif flow_parts != null:
		flow_parts.take_back()
		flow_parts = null
		strip_row.move_child(_left_word, 0)
		_left_word.visible = true
	_place_status()
	flow_changed()


## The flow bar was presented anew: lent, the strip's sentence carries what its stop is about.
func flow_changed() -> void:
	if flow_parts != null and _projection != null and _strip_shown:
		_show_sentence()
	else:
		_fit_strip()


## Closed up the row has one line for its sentence: whole first. The count gives its room to
## the words now (the slots beside it say as much); the turn order to the sentence at rest (a
## move pointed at has its card, and the order does not come and go as the pointer moves).
## 蓄势 (a 鬼笠 disciple's switch) stays, and keeps its word while the sentence at rest has room
## beside it; else its tick alone.
func _fit_strip() -> void:
	if flow_parts == null or not _compact:
		return
	var font: Font = strip_text.get_theme_font(&"font")
	var px: int = strip_text.get_theme_font_size(&"font_size")
	var gap: float = float(strip_row.get_theme_constant(&"separation"))
	var order: Control = flow_parts.order_box()
	var hold: Control = flow_parts.hold_box()
	var hold_asks: Vector2 = flow_parts.hold_asks()
	var room: float = strip_row.size.x
	for child: Node in strip_row.get_children():
		var piece := child as Control
		if piece == null or piece == strip_text or piece == _left_word or piece == order or not piece.visible:
			continue
		room -= (hold_asks.x if piece == hold else piece.get_combined_minimum_size().x) + gap
	var order_asks: float = order.get_combined_minimum_size().x + gap if flow_parts.order_wanted else 0.0
	var rest: float = font.get_string_size(_rest_line, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 2.0
	var with_order: bool = flow_parts.order_wanted and rest <= room - order_asks
	flow_parts.allow_order(with_order)
	if with_order:
		room -= order_asks
	var worded: bool = with_order or rest <= room
	flow_parts.word_hold(worded)
	if not worded:
		room += hold_asks.y
	var now: float = font.get_string_size(strip_text.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 2.0
	_left_word.visible = now <= room - _left_word.get_combined_minimum_size().x - gap


## An order button's face for the layout now: closed up one line, its price as lozenges at
## its right edge (its caption not shown); else its caption under its name.
func _fit_order_button(button: Button) -> void:
	button.remove_theme_font_size_override("font_size")
	var caption: Label = button.get_node_or_null("Cost") as Label
	var pips: int = int(button.get_meta(PIPS, 0)) if _compact else 0
	var two_lines: bool = caption != null and not caption.text.is_empty() and not _compact
	if caption != null:
		caption.visible = not _compact
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var board: StyleBox = button.get_theme_stylebox(state)
		board.content_margin_left = 6 if _compact else 8
		board.content_margin_right = (6 if _compact else 8) + (PIP_ROOM if pips > 0 else 0.0)
		if caption != null:
			# The caption sits below the name: the button's own text is raised by half a line.
			board.content_margin_top = 1.0 if two_lines else 4.0
			board.content_margin_bottom = 14.0 if two_lines else 5.0
		if _compact and button in stance_buttons.values():
			# Closed up a stance is as high as the row of moves beside it (its words alone ask
			# for more: the column was taller than the rows it stands level with).
			board.content_margin_top = 2.0
			board.content_margin_bottom = 3.0
	button.queue_redraw()


## The price's lozenges, one over the other at the button's right edge (as on the columns'
## heads and the strip's slots: one a beat).
func _draw_pips(button: Button) -> void:
	var count: int = int(button.get_meta(PIPS, 0)) if _compact else 0
	if count <= 0:
		return
	var gold := Color(UiPalette.BUTTON_GOLD, 0.45 if button.disabled else 1.0)
	var step: float = minf(9.0, (button.size.y - 8.0) / float(count))
	var top: float = (button.size.y - step * (count - 1)) * 0.5 - 1.0
	for n: int in count:
		var p := Vector2(button.size.x - 8.0, roundf(top + n * step))
		button.draw_colored_polygon(PackedVector2Array([p + Vector2.UP * 3.5, p + Vector2.RIGHT * 3.5, p + Vector2.DOWN * 3.5, p + Vector2.LEFT * 3.5]), gold)


## The counter ring stands on the slip while the moves are offered, in the full layout only
## (closed up the plaque's stamp and the move's card say what it would).
func _show_ring() -> void:
	ring.visible = _projection != null and _projection.turns_offered and not _projection.moves.is_empty() and not is_asking() and not _compact
	(_slip.get_parent() as Control).visible = ring.visible or flow_button.visible


## The orders' row for its room: 逃跑 and 投降 on their own buttons while the row fits; behind
## 「…」 while it does not (the performs of a long language); 运功's exerts there too while it
## still does not. Measure without hiding a live MenuButton: that would dismiss its popup
## and drop the player's focus every time the battle refreshes.
func _fit_fold() -> void:
	var tail: Array[Button] = []
	for id: StringName in _fold_ids:
		tail.append(action_buttons[id])
	var exerts: bool = exert_menu.get_parent() == _actions
	var room: float = (_orders.get_parent() as Control).size.x
	var fold: int = 0
	# 逃跑 and 投降 alone are never folded: one of them is then the row's first order.
	if not tail.is_empty() and room > 0.0 and _actions.visible and _actions.get_child_count() > tail.size() + 1:
		# Each trailing button takes one gap as there is always an order before the tail.
		var gap: float = _actions.get_theme_constant("separation")
		var saved: float = -fold_menu.get_combined_minimum_size().x - gap
		for button: Button in tail:
			saved += button.get_combined_minimum_size().x + gap
		var unfolded: float = _orders_need()
		if _folded > 0:
			unfolded += saved
		if _folded > 1:
			unfolded += exert_menu.get_combined_minimum_size().x + gap
		if unfolded > room:
			fold = 2 if exerts and unfolded - saved > room else 1
	if fold > 0:
		var ids: Array[StringName] = []
		if fold > 1:
			ids.append_array(_exert_ids)
		ids.append_array(_fold_ids)
		var popup: PopupMenu = fold_menu.get_popup()
		if ids != _fold_items:
			_fold_items = ids
			popup.clear()
			for index: int in ids.size():
				popup.add_item("", index)
		var priced: bool = _projection != null and _projection.beats_shown()
		var all_out: bool = true
		for index: int in ids.size():
			var id: StringName = ids[index]
			var out: bool = _unavailable.has(id)
			all_out = all_out and out
			popup.set_item_text(index, _exert_item_text(id, _projection.action_costs.get(id, 0) if priced else 0))
			popup.set_item_disabled(index, out)
			popup.set_item_tooltip(index, _unavailable[id] if out else catalog.tooltip_for(id))
		fold_menu.disabled = all_out
	if fold != _folded:
		_folded = fold
		_show_fold(tail, fold)
		_wire_focus()


## The width the orders' row needs as it stands: its buttons, and the status words at its end
## whole (they are cut to fit, so their own minimum is next to nothing).
func _orders_need() -> float:
	var need: float = _orders.get_combined_minimum_size().x
	if _queue.visible and _queue.get_parent() == _orders:
		var font: Font = _queue.get_theme_font("font")
		var px: int = _queue.get_theme_font_size("font_size")
		var words: float = 0.0
		for line: String in _queue.text.split("\n"):
			words = maxf(words, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
		need += maxf(0.0, ceilf(words) - _queue.get_combined_minimum_size().x)
	return need


func _show_fold(tail: Array[Button], fold: int) -> void:
	for button: Button in tail:
		button.visible = fold < 1
	fold_menu.visible = fold > 0
	if exert_menu.get_parent() == _actions:
		exert_menu.visible = fold < 2


## Godot clamps a list at the bottom of the viewport. If it lands under the opening
## press, releasing the mouse can choose 逃跑. Open above the button in that case.
func _place_order_list(button: MenuButton) -> void:
	var popup: PopupMenu = button.get_popup()
	if not popup.visible or not popup.is_embedded():
		return
	var top: int = floori(button.get_screen_position().y)
	if popup.position.y < top + button.size.y:
		popup.position.y = maxi(0, top - popup.size.y)


func _fold_chosen(index: int) -> void:
	if index >= 0 and index < _fold_items.size():
		_action_pressed(_fold_items[index])


## Whether one of the row's lists (运功, 「…」) is open: the keys are the list's then.
func menu_open() -> bool:
	return exert_menu.get_popup().visible or fold_menu.get_popup().visible


## Whether the panel is closed up (a short screen).
func closed_up() -> bool:
	return _compact


## A move button's size and lines for the layout now: closed up narrower.
func _fit_move_button(button: Button) -> void:
	button.custom_minimum_size = COMPACT_MOVE_SIZE if _compact else MOVE_SIZE
	var lines: Control = button.get_node("Lines") as Control
	lines.offset_left = RIDGE_WIDTH + (3 if _compact else 6)
	lines.offset_right = -4 if _compact else -6
	# Closed up one line: the name. Its tag and price are its column's head; why it is dimmed is
	# on its card.
	(lines.get_child(1) as Control).visible = not _compact
	if button is BattleMovePlaque:
		(button as BattleMovePlaque).fit()


func present(projection: BattlePresentationProjection) -> void:
	_projection = projection
	var infos: Array[CombatTacticalActionInfo] = projection.actions()
	var ids: Array[StringName] = []
	for info: CombatTacticalActionInfo in infos:
		ids.append(info.action_id)
	_present_enforce(projection)
	_present_moves(projection)
	if is_asking() and not ids.has(_asking_id):
		# The action went away (the force it needs was disabled): the question goes too.
		prompt.cancel()
	var shown: bool = projection.beats_shown()
	_empty.visible = ids.is_empty() and not enforce_row.visible and not is_asking()
	_actions.visible = not ids.is_empty() and not is_asking()
	if ids != _shown_ids:
		_build_actions(ids)
	# Every refresh (an action can become unavailable without the list changing): an
	# action that cannot run now is greyed with why; the others say what they do and cost.
	_unavailable.clear()
	var popup: PopupMenu = exert_menu.get_popup()
	var exert_costs: Array[int] = []
	for info: CombatTacticalActionInfo in infos:
		var reason: String = info.unavailable_reason
		if not reason.is_empty():
			_unavailable[info.action_id] = reason
		var cost: int = projection.action_costs.get(info.action_id, 0)
		var exert_at: int = _exert_ids.find(info.action_id)
		if exert_at >= 0:
			popup.set_item_text(exert_at, _exert_item_text(info.action_id, cost if shown else 0))
			popup.set_item_disabled(exert_at, not reason.is_empty())
			popup.set_item_tooltip(exert_at, reason if not reason.is_empty() else catalog.tooltip_for(info.action_id))
			exert_costs.append(cost)
			continue
		var button: Button = action_buttons.get(info.action_id)
		if button == null:
			continue
		button.disabled = not reason.is_empty()
		if CombatCastTacticalPolicy.function_for(info.action_id) == CharacterState.ASTRAL_VISION:
			var title: String = short_label(info.action_id)
			if button.text != title:
				button.text = title
				_fit_order_button(button)
		button.tooltip_text = reason if not reason.is_empty() else catalog.tooltip_for(info.action_id, eye_refund)
		if reason.is_empty() and projection.previews_one_of_many() and not CombatPerformTacticalPolicy.function_for(info.action_id).is_empty():
			button.tooltip_text += "\n" + tr("尚未指定对手，绝招可能打向其他人。")
		var busy: int = own_busy_of(info.action_id)
		if shown and reason.is_empty() and busy > cost:
			# TRANSLATORS: hover of a perform that leaves the player busy longer than it costs ({busy} moves, 拍; 玄羽乱舞's 2).
			var after: String = tr("出手后自己要忙 {busy} 拍。").format({"busy": busy})
			button.tooltip_text = after if button.tooltip_text.is_empty() else button.tooltip_text + "\n" + after
		_set_cost(button, cost if shown else 0)
	if not _exert_ids.is_empty():
		var all_out: bool = _exert_ids.all(func(id: StringName) -> bool: return _unavailable.has(id))
		exert_menu.disabled = all_out
		# The menu's corner: the exerts' one price when they share it.
		var one_price: int = exert_costs[0] if not exert_costs.is_empty() and exert_costs.all(func(c: int) -> bool: return c == exert_costs[0]) else 0
		_set_cost(exert_menu, one_price if shown else 0)
		# TRANSLATORS: hover of the battle panel's 运功 button.
		exert_menu.tooltip_text = tr("运功：选一项内功的用法。")
	var queued: CombatQueuedAction = projection.queued_action()
	_displayed_request_id = &"" if queued == null else queued.request.request_id
	_present_strip(projection, shown)
	yield_button.visible = shown and projection.turns_offered and not is_asking()
	yield_button.disabled = not (projection.waiting and projection.manual)
	_present_hold(projection, shown)
	_queue.text = _status_text(projection)
	if queued != null:
		_queue.text += "\n" + tr("{action} · 目标：{target}").format({"action": catalog.label_for(queued.request.action_id, eye_refund), "target": projection.fighter_name(queued.resolved_target_id)})
	_cancel.visible = queued != null
	_fit_fold()
	_wire_focus()


## 师娘彩蛋 番坊 G1 (DECISIONS「鬼笠馆的打法：蓄」): 按刀 for a 蓄 school — its price in the corner,
## greyed with why while it cannot be pressed (已按刀, 拍不够, busy), else what it does.
func _present_hold(projection: BattlePresentationProjection, shown: bool) -> void:
	hold_button.visible = shown and projection.turns_offered and projection.hold_offered and not is_asking()
	if not hold_button.visible:
		return
	hold_button.disabled = not (projection.waiting and projection.manual) or not projection.hold_reason.is_empty()
	# TRANSLATORS: hover of 按刀 (鬼笠刀法's 蓄).
	hold_button.tooltip_text = projection.hold_reason if not projection.hold_reason.is_empty() else tr("这一拍按着刀不出，什么也不打；下一回合开始时多一拍。只算一回合，不往后攒。")
	_set_cost(hold_button, projection.hold_cost)


## The order row's buttons: the performs and the other actions in the projection's order,
## then one 运功 menu for every exert, then 逃跑 and 投降 small at the end.
func _build_actions(ids: Array[StringName]) -> void:
	_shown_ids = ids
	_pointed = &""
	chips.clear_preview()
	ring.light(&"")
	action_buttons.clear()
	_exert_ids.clear()
	exert_menu.get_popup().clear()
	for menu: MenuButton in [exert_menu, fold_menu]:
		if menu.get_parent() != null:
			menu.get_parent().remove_child(menu)
	for child: Node in _actions.get_children():
		_actions.remove_child(child)
		child.queue_free()
	var tail: Array[StringName] = []
	for id: StringName in ids:
		if not CombatExertTacticalPolicy.function_for(id).is_empty():
			_exert_ids.append(id)
			exert_menu.get_popup().add_item(catalog.label_for(id), _exert_ids.size() - 1)
			continue
		if id == CombatFleeTacticalPolicy.ACTION_ID or id == CombatSurrenderTacticalPolicy.ACTION_ID:
			tail.append(id)
			continue
		_actions.add_child(_action_button(id))
	if not _exert_ids.is_empty():
		exert_menu.custom_minimum_size = Vector2(COMPACT_STANCE_WIDTH, COMPACT_ACTION_HEIGHT) if _compact else ACTION_SIZE
		_actions.add_child(exert_menu)
	for id: StringName in tail:
		_actions.add_child(_action_button(id))
	_fold_ids = tail
	_fold_items.clear()
	fold_menu.get_popup().clear()
	_folded = 0
	fold_menu.visible = false
	exert_menu.visible = true
	fold_menu.custom_minimum_size = Vector2(COMPACT_STANCE_WIDTH, COMPACT_ACTION_HEIGHT) if _compact else ACTION_SIZE
	_actions.add_child(fold_menu)


func _action_button(id: StringName) -> Button:
	var button := Button.new()
	button.name = "Action%d" % _actions.get_child_count()
	button.text = short_label(id)
	button.custom_minimum_size = Vector2(COMPACT_STANCE_WIDTH, COMPACT_ACTION_HEIGHT) if _compact else ACTION_SIZE
	button.pressed.connect(_action_pressed.bind(id))
	# 逃跑 and 投降 read small (纪要 §九): chips at the row's end. 战斗观感 C: plaques of the
	# panel's wood, a special's edged and worded in its gold.
	if id == CombatSurrenderTacticalPolicy.ACTION_ID or id == CombatFleeTacticalPolicy.ACTION_ID:
		button.theme_type_variation = &"ChipButton"
		BattleMovePlaque.dress_plain(button)
	else:
		BattleMovePlaque.dress_plain(button, BattleBeatChips.PERFORM_COLOR)
	_add_cost_label(button)
	_fit_order_button(button)
	button.mouse_entered.connect(_point.bind(id))
	button.mouse_exited.connect(_unpoint.bind(id))
	button.focus_entered.connect(_point.bind(id))
	button.focus_exited.connect(_unpoint.bind(id))
	action_buttons[id] = button
	return button


func _add_cost_label(button: Button) -> void:
	var cost := Label.new()
	cost.name = "Cost"
	cost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cost.add_theme_font_size_override("font_size", SMALL_SIZE)
	cost.add_theme_color_override("font_color", SUB_COLOR)
	button.add_child(cost)
	cost.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	cost.offset_top = -17
	cost.offset_bottom = -2
	cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cost.clip_text = true
	cost.visible = not _compact
	button.draw.connect(_draw_pips.bind(button))


## An order button's second line: its price in 拍 (0: none).
func _set_cost(button: Button, cost: int) -> void:
	# TRANSLATORS: an order button's small print, in beats (拍) this round.
	_order_caption(button, tr("%d拍") % cost if cost > 0 else "", false, cost)


## `pips`: the price the caption speaks of, drawn as lozenges closed up (0: none).
func _order_caption(button: Button, caption: String, active: bool = false, pips: int = 0) -> void:
	var label: Label = button.get_node("Cost") as Label
	if label.text == caption and int(button.get_meta(PIPS, 0)) == pips:
		return
	label.text = caption
	label.add_theme_color_override("font_color", UiPalette.BUTTON_LIT if active else SUB_COLOR)
	button.set_meta(PIPS, pips)
	_fit_order_button(button)


## 运功恢复气 · 1 拍 → the menu's item: the exert without 运功, with its price.
func _exert_item_text(id: StringName, cost: int) -> String:
	var label: String = catalog.label_for(id)
	if cost <= 0:
		return label
	# TRANSLATORS: an item of the battle panel's 运功 list: {action} the exert, {cost} its price in moves (拍).
	return tr("{action} · {cost} 拍").format({"action": label, "cost": cost})


## An order button's words: a perform's own name without its quotes (封字诀, 玄羽乱舞: the
## row says what it is), the catalog's for the rest.
func short_label(id: StringName) -> String:
	var perform: PerformFunction = SpecialFunctions.perform(CombatPerformTacticalPolicy.function_for(id))
	if perform == null or perform.label.is_empty():
		return catalog.label_for(id, eye_refund)
	return tr(perform.label).replace("「", "").replace("」", "")


## The exerts as the menu lists them (tests).
func exert_items() -> Array[StringName]:
	return _exert_ids.duplicate()


## The action whose button or 运功 item is labelled `label` (catalog.label_for): [id,
## greyed, hover], [] when there is none (tests).
func action_by_label(label: String) -> Array:
	for id: StringName in action_buttons:
		if catalog.label_for(id, eye_refund) == label or action_buttons[id].text == label:
			return [id, action_buttons[id].disabled, action_buttons[id].tooltip_text]
	var popup: PopupMenu = exert_menu.get_popup()
	for index: int in _exert_ids.size():
		if catalog.label_for(_exert_ids[index]) == label:
			return [_exert_ids[index], popup.is_item_disabled(index), popup.get_item_tooltip(index)]
	return []


func _exert_chosen(index: int) -> void:
	if index >= 0 and index < _exert_ids.size():
		_action_pressed(_exert_ids[index])


## What waits: 等你出招, the planned order.
func _status_text(projection: BattlePresentationProjection) -> String:
	# Nothing planned, nothing said (DECISIONS「数值用到才出现」: 「排定：无」 is gone).
	var parts := PackedStringArray()
	if projection.waiting:
		# TRANSLATORS: the battle panel's status while the fight's clock waits for the player's order.
		parts.append(tr("等你出招"))
	if projection.queue_status != CombatQueuedAction.Status.EMPTY:
		parts.append(tr("排定：%s") % _queue_status(projection.queue_status))
	return " · ".join(parts)


## The strip: how many 拍 are left, the slots (with the dashed one and the cursor), the
## sentence; the ring beside it rings the target's next move.
func _present_strip(projection: BattlePresentationProjection, shown: bool) -> void:
	var offered: bool = shown and projection.turns_offered
	_strip_shown = offered and not is_asking()
	strip_row.visible = _strip_shown
	_place_status()
	_show_ring()
	set_flow(_flow_label, not flow_button.disabled)
	var target: BattleParticipantProjection = projection.participant(projection.focused_target_id)
	# As on the card, a guard stance is visible even when the unused move is unread.
	ring.mark(projection.opponent_tag, target != null and target.next_move_guard)
	_refresh_preview()
	_show_verdict()
	_note_result(projection)
	if not offered:
		ring.preview("", "")
		return
	var beats: CombatRoundBeats = projection.player_beats
	if not beat_fill.playing():
		# A fill stopped short (the fight is over): the strip is let go.
		chips.release()
		_filling = false
	chips.present(beats, projection.beat_rules, GameContent.catalog().pacing().feel.beat_chip_seconds, projection.last_round_beats)
	var can_earn: bool = beats != null and not projection.player_earn.is_empty() and projection.beat_rules != null and beats.earned.size() < projection.beat_rules.earned_beat_cap
	chips.set_earnable(can_earn, TranslationServer.translate(CombatSchoolSkeleton.EARN_HINTS.get(projection.player_earn, "")) if can_earn else "")
	chips.set_cursor(projection.waiting and projection.manual)
	_show_left()
	_show_sentence()


## The strip's first words: how many 拍 are left — less a press the record does not show yet,
## once its fill has filled.
func _show_left() -> void:
	_fit_left_word()
	var beats: CombatRoundBeats = null if _projection == null else _projection.player_beats
	var left: int = _left_before if _filling else (0 if beats == null else maxi(0, beats.remaining - chips.pending_count()))
	# TRANSLATORS: the battle strip's first words: how many moves (拍) the player has left this round; 没拍了 none.
	_left_word.text = tr("还剩 %d 拍") % left if left > 0 else tr("没拍了")


## The count keeps one width (its longest words): the slots never shift as it changes.
func _fit_left_word() -> void:
	var font: Font = _left_word.get_theme_font(&"font")
	if font == null:
		return
	var px: int = _left_word.get_theme_font_size(&"font_size")
	if px == _left_px:
		return
	_left_px = px
	var width: float = 0.0
	for words: String in [tr("还剩 %d 拍") % 9, tr("没拍了")]:
		width = maxf(width, font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	_left_word.custom_minimum_size.x = ceilf(width)


## 飞牌盖印 (战斗观感 C; 节拍填格 before it): the move pressed (and taken by the fight) sends its
## plaque from its button into the strip, stamped onto its slot (a 重's two); the slot stays
## filled until the round's record has it.
## False with the feel off (the slot fills when the record shows it, as before) or no free slot.
func fill_beat(action_id: StringName) -> bool:
	var seconds: float = GameContent.catalog().pacing().feel.beat_fill_seconds
	var button: Button = move_buttons.get(action_id)
	if seconds <= 0.0 or _projection == null or not _strip_shown or button == null or not chips.is_visible_in_tree():
		return false
	var key: StringName = _move_tags.get(action_id, CombatMoveTags.NONE)
	if key == CombatMoveTags.NONE:
		key = CombatBeatRules.COST_PLAIN
	# Two legal presses may be closer together than a plaque's flight. Let the
	# previous plaque finish above its own slot and read the actual round for the next.
	if beat_fill.playing():
		chips.release()
	var before: int = 0 if _projection.player_beats == null else maxi(0, _projection.player_beats.remaining - chips.pending_count())
	var run: Array[int] = chips.hold(key, _projection.move_costs.get(action_id, 1))
	if run.is_empty():
		return false
	_left_before = before
	var to_local: Transform2D = beat_fill.get_global_transform().affine_inverse()
	var from: Rect2 = to_local * button.get_global_rect()
	# A numbered shortcut can reach a move beyond the scroll edge. Start the arc
	# at that edge instead of outside the window.
	var rail: Rect2 = to_local * moves_rect()
	if rail.size.x >= from.size.x:
		from.position.x = clampf(from.position.x, rail.position.x, rail.end.x - from.size.x)
	var to: Rect2 = to_local * (chips.get_global_transform() * chips.slot_rect(run[0], run[1]))
	_filling = beat_fill.play(from, to, BattleBeatChips.color_of(key), BattleBeatChips.glyph_of(key), seconds, move_title(action_id), run[1])
	if not _filling:
		chips.release()
	elif button is BattleMovePlaque:
		# 飞牌盖印: the button is the hollow its plaque left until the stamp settles.
		(button as BattleMovePlaque).leave(seconds)
	_show_left()
	return _filling


## 新手提示 B: a pressed move's plaque is still on its way to its slot.
func filling() -> bool:
	return _filling


## 新手提示 B: the move columns as far as they show (the row scrolls when they are many).
func moves_rect() -> Rect2:
	if not _moves.is_visible_in_tree():
		return Rect2()
	return _moves.get_global_rect().intersection((_moves.get_parent() as Control).get_global_rect())


## 新手提示 B: the row the move columns stand in.
func move_row() -> Control:
	return _moves


## 新手提示 B: 「还剩 N 拍」 and the slots beside it, or nothing when the fight has no strip.
func hands_rect() -> Rect2:
	if not strip_row.is_visible_in_tree():
		return Rect2()
	return _left_word.get_global_rect().merge(chips.get_global_rect())


## The fill is full: the strip and the count take the record's last look.
func _fill_finished() -> void:
	if beat_fill.playing():
		return
	_filling = false
	chips.release()
	_show_left()
	_show_sentence()


## What the last beat came to, noticed when the player's spent beats grow within a round:
## the move against what it met on the ring, as the round's record holds it (beat_line()), and
## a beat won.
func _note_result(projection: BattlePresentationProjection) -> void:
	var beats: CombatRoundBeats = projection.player_beats
	if beats == null or not projection.beats_shown():
		_result = ""
		_seen_spent = 0
		_seen_earned = 0
		_seen_base = -1
		return
	if projection.encounter_id != _seen_encounter:
		_seen_encounter = projection.encounter_id
		_result = ""
		_seen_spent = 0
		_seen_earned = 0
		_seen_base = beats.base
		_seen_round = projection.last_round_beats
	# 战斗拍数 E: a round that ran whole between two looks (a 重 against one who lost its beat)
	# is a round of its own too: its beats are another record.
	var whole: bool = projection.last_round_beats != null and projection.last_round_beats != _seen_round and projection.last_round_beats != beats
	var fresh: bool = whole or beats.base != _seen_base or beats.spent.size() < _seen_spent or (beats.spent.is_empty() and _seen_spent > 0)
	if fresh:
		# The round ended since the last look: its last beat is the round that last ran's.
		var last: CombatRoundBeats = projection.last_round_beats
		if last != null and last.spent.size() > _seen_spent:
			_result = beat_line(last, last.spent.size() - 1)
			if last.earned.size() > _seen_earned:
				_result += " · " + _won_line(last.earned[last.earned.size() - 1])
		_seen_spent = 0
		_seen_earned = 0
	if beats.spent.size() > _seen_spent:
		_result = beat_line(beats, beats.spent.size() - 1)
	if beats.earned.size() > _seen_earned:
		var won: String = _won_line(beats.earned[beats.earned.size() - 1])
		_result = won if _result.is_empty() else _result + " · " + won
	_seen_spent = beats.spent.size()
	_seen_earned = beats.earned.size()
	_seen_base = beats.base
	_seen_round = projection.last_round_beats


## 「多一拍（隙）」: a beat the player's school won (`source`: CombatSchoolSkeleton EARN_*).
static func _won_line(source: StringName) -> String:
	var word: String = TranslationServer.translate(CombatSchoolSkeleton.EARN_LABELS.get(source, ""))
	# TRANSLATORS: the battle strip: the player's school won one more move this round ({word}: 隙 / 压 / 连 / 讨 / 挡 / 蓄).
	return TranslationServer.translate("多一拍（{word}）").format({"word": word}) if not word.is_empty() else TranslationServer.translate("多一拍")


## The line for the beat `index` of `beats`: what it went on, and what its blow met on the ring
## and the verdict as the resolver recorded them when it was struck (CombatRoundBeats.against /
## rings / read) — the strip never works the ring out itself (自动 runs a round between two looks).
static func beat_line(beats: CombatRoundBeats, index: int) -> String:
	var against: StringName = beats.against[index] if index < beats.against.size() else &""
	var ring: int = beats.rings[index] if index < beats.rings.size() else 0
	var read: bool = beats.read[index] if index < beats.read.size() else true
	return result_line(beats.spent[index], against, ring, read)


## 「你出虚，对上他的守 · 克！」: a beat the player spent on `key` against the target's move
## `before` (&"" none: no verdict), `ring` the resolver's verdict (1 克, -1 被克, 0 平); a move the
## player did not read (`read` false: its card said 「起手：？」) is not named — 「你出虚 · 克！」
## (review 2026-11-19). A perform or an order by its name alone.
static func result_line(key: StringName, before: StringName, ring: int = 0, read: bool = true) -> String:
	if key == CombatEncounterScheduler.SPENT_BUSY:
		# TRANSLATORS: the battle strip after a beat the player lost to being busy.
		return TranslationServer.translate("这一拍你在忙")
	if key == CombatEncounterScheduler.SPENT_WAIT:
		# TRANSLATORS: the battle strip after a beat the player let pass.
		return TranslationServer.translate("这一拍你停了")
	if not CombatMoveTags.ALL.has(key):
		var word: String = spent_word(key)
		# TRANSLATORS: the battle strip after a beat that was no move ({action}: a perform's name, 功, 势).
		return TranslationServer.translate("你出了{action}").format({"action": word})
	var mine: String = CombatMoveTags.label(key)
	if before.is_empty():
		# TRANSLATORS: the battle strip after a beat: the player's move's tag, the target's unknown.
		return TranslationServer.translate("你出{mine}").format({"mine": mine})
	var verdict: String = TranslationServer.translate("平")
	if ring > 0:
		# TRANSLATORS: the battle strip's verdict after a beat: the player's move beat the target's on the ring.
		verdict = TranslationServer.translate("克！")
	elif ring < 0:
		# TRANSLATORS: the battle strip's verdict after a beat: the target's move beat the player's on the ring.
		verdict = TranslationServer.translate("被克")
	if not read:
		# TRANSLATORS: the battle strip after a beat whose opponent move the player has not learned to read: {mine} the player's tag, {verdict} 克！/ 被克 / 平.
		return TranslationServer.translate("你出{mine} · {verdict}").format({"mine": mine, "verdict": verdict})
	# TRANSLATORS: the battle strip after a beat: {mine} the player's tag, {theirs} the target's move it met, {verdict} 克！/ 被克 / 平.
	return TranslationServer.translate("你出{mine}，对上他的{theirs} · {verdict}").format({"mine": mine, "theirs": CombatMoveTags.label(before), "verdict": verdict})


## The sentence: pointing at a move or an action, what it would take; else the last beat's
## result and the target's next move.
func _show_sentence() -> void:
	if _projection == null:
		return
	var plaque: Button = move_buttons.get(_pointed)
	_show_card()
	if plaque != null and _pointing():
		ring.preview(move_title(_pointed), _move_notes.get(_pointed, ""))
	elif action_buttons.has(_pointed) and _pointing():
		ring.preview(short_label(_pointed), action_buttons[_pointed].tooltip_text)
	else:
		ring.preview("", chips.earn_hint() if _projection.beats_shown() else "")
	strip_text.remove_theme_color_override("font_color")
	_rest_line = _rest_sentence()
	var pointed: String = _pointed_line()
	if not pointed.is_empty():
		strip_text.text = pointed
		if _pointed_cost_now() > _projection.player_beats.remaining:
			strip_text.add_theme_color_override("font_color", SHORT_COLOR)
	else:
		strip_text.text = _rest_line
	_fit_strip()


## The strip's sentence with nothing pointed at: what the stop is about (closed up, the flow
## bar's), what the last beat came to, the target's next move.
func _rest_sentence() -> String:
	# The compact row has one line. The seal carries the full sentence and
	# the opponent's card still shows the tag. Danger stops keep their note.
	if _compact and flow_parts != null and not flow_parts.strip_art.is_empty():
		return flow_parts.strip_art
	var parts := PackedStringArray()
	if flow_parts != null and not flow_parts.strip_note.is_empty():
		parts.append(flow_parts.strip_note)
	if not _result.is_empty():
		parts.append(_result)
	var target: BattleParticipantProjection = _projection.participant(_projection.focused_target_id)
	if target != null and target.hostile_to_player:
		var tag: String = tr("？")
		if not _projection.opponent_tag.is_empty():
			tag = CombatMoveTags.label(_projection.opponent_tag)
		elif target.next_move_guard:
			# TRANSLATORS: the battle strip: the target holds 守势 (the guard stance) instead of a move, as its card's seal says.
			tag = tr("守势")
		# 战斗拍数 E: the target has spent its beats and the player still has some.
		var left: int = 0 if _projection.player_beats == null else _projection.player_beats.remaining
		if _projection.waiting and left > 0 and _target_beats_left() == 0:
			# TRANSLATORS: the battle strip: the target has no move (拍) left this round while the player still has {left}.
			parts.append(TranslationServer.translate("他没拍了，你还有 {left} 拍").format({"left": left}))
		# TRANSLATORS: the battle strip: the target's next move's tag as the player reads it (？ not known).
		parts.append(tr("他起手：%s") % tag)
	return "　".join(parts)


## What the move or action pointed at would take: 「空山鸟语占 2 拍，出完还剩 0 拍」, or why
## the beats cannot pay (red); "" when nothing is pointed at.
func _pointed_line() -> String:
	if not _pointing():
		return ""
	var cost: int = _pointed_cost_now()
	if cost <= 0:
		return ""
	var name: String = move_title(_pointed) if move_buttons.has(_pointed) else catalog.label_for(_pointed, eye_refund)
	return pointed_line(name, cost, _projection.player_beats.remaining, _target_beats_left(), own_busy_of(_pointed), _pointed_links())


## 师娘彩蛋第二批 Z1: whether the move pointed at would win the player's school its 连 (1: it
## changes the move of their last beat this round), would not (-1: the same move again), or
## the question does not arise (0: no 连 school, no beat yet this round, the cap reached, not
## a move).
func _pointed_links() -> int:
	if not move_buttons.has(_pointed) or _projection.player_earn != CombatSchoolSkeleton.EARN_CHAIN_CHANGED_MOVE:
		return 0
	if _projection.player_chain_last.is_empty() or _projection.beat_rules == null:
		return 0
	if _projection.player_beats.earned.size() >= _projection.beat_rules.earned_beat_cap:
		return 0
	return 1 if _pointed != _projection.player_chain_last else -1


## 招式签 (closed up): the move pointed at — its whole name, its tag and price, why it cannot be
## pressed now, its own line and what its tag does — on a card over the panel, above the move.
## Whenever a move is pointed at, the fight waiting or not (reading is never locked).
func _show_card() -> void:
	var plaque: Button = move_buttons.get(_pointed)
	if not _compact or plaque == null or _projection == null or is_asking() or not plaque.is_visible_in_tree():
		card.put_away()
		return
	var move: CombatActionDefinition = _move_of(_projection, _pointed)
	if move == null:
		card.put_away()
		return
	var tag: StringName = _move_tags.get(_pointed, CombatMoveTags.NONE)
	var reason: String = _projection.locked_moves.get(_pointed, "")
	if reason.is_empty():
		reason = _projection.unaffordable_moves.get(_pointed, "")
	var colour: Color = BattleBeatChips.COLORS.get(tag if not tag.is_empty() else CombatBeatRules.COST_PLAIN)
	# What its tag does to his opening (克 / 怕), as the plaque stamps it: only while the fight asks.
	var verdict: int = BattleCounterRing.verdict_of(tag, ring.marked()) if _pointing() else 0
	var room: Rect2 = card_room.call() if card_room.is_valid() else get_global_rect()
	card.show_for(plaque.get_global_rect(), room, move_title(_pointed), sub_line(move.tag, _projection.move_costs.get(_pointed, 1), _projection.beats_shown()), colour, reason, move_tooltip(move), verdict)


## Whether a move or action is pointed at and the fight waits for the player (while the
## round plays the focus rests on the move just pressed: that is no question).
func _pointing() -> bool:
	return not _pointed.is_empty() and _projection != null and _projection.beats_shown() and _projection.player_beats != null and _projection.waiting and _projection.manual


## The price of what is pointed at (0: nothing, or an order that costs none).
func _pointed_cost_now() -> int:
	if move_buttons.has(_pointed):
		return _projection.move_costs.get(_pointed, 1)
	if action_buttons.has(_pointed):
		return _projection.action_costs.get(_pointed, 0)
	return 0


## The busy a perform always leaves its performer in (PerformFunction.own_busy, or the game's
## own number for it: CombatBeatRules.perform_busy), 0 for any other order.
static func own_busy_of(id: StringName) -> int:
	var perform: PerformFunction = SpecialFunctions.perform(CombatPerformTacticalPolicy.function_for(id))
	if perform == null or perform.own_busy <= 0:
		return 0
	return GameContent.catalog().pacing().beat_rules().busy_of_perform(perform.id, perform.own_busy)


## The sentence for a move or action `name` costing `cost` with `left` 拍 left, the target
## holding `theirs` this round (-1 unknown); a perform that leaves the performer `busy` longer
## than it costs says so after. `links` (_pointed_links()): 1 the move changes the last one
## and wins 连 — what is left after it counts the hand it wins, and the sentence says so; -1
## the same move again, which links nothing.
static func pointed_line(name: String, cost: int, left: int, theirs: int, busy: int = 0, links: int = 0) -> String:
	var affordable: bool = cost <= left
	var line: String = _pointed_cost(name, cost, left + (1 if links > 0 and affordable else 0), theirs, busy)
	if busy > cost and affordable:
		# TRANSLATORS: the battle strip, after what a perform costs: it leaves the player busy for {busy} moves (拍) in all.
		line += TranslationServer.translate("；出手后自己要忙 {busy} 拍").format({"busy": busy})
	if links > 0 and affordable:
		# TRANSLATORS: the battle strip, after what a move costs: it changes the player's last move, so their school (春风快意刀) wins one more move (拍) by it: 连 the word for that.
		line += TranslationServer.translate("；换了招，多得 1 拍（连）")
	elif links < 0 and affordable:
		# TRANSLATORS: the battle strip, after what a move costs: it is the same move as the player's last, so their school's chain (连) wins nothing.
		line += TranslationServer.translate("；同一招，连不上")
	return line


## The busy a perform leaves counts its beats down first (DECISIONS「战斗拍数 C」): what is
## left after it is less by max(price, busy).
static func _pointed_cost(name: String, cost: int, left: int, theirs: int, busy: int) -> String:
	if cost > left:
		# TRANSLATORS: the battle strip, pointing at a move the moves left cannot pay: {name}, its price, what is left.
		return TranslationServer.translate("不够：{name}要 {cost} 拍，你还剩 {left} 拍").format({"name": name, "cost": cost, "left": left})
	var after: int = maxi(0, left - maxi(cost, busy))
	if after > 0:
		# TRANSLATORS: the battle strip, pointing at a move: {name} takes {cost} moves (拍), {after} left after it.
		return TranslationServer.translate("{name}占 {cost} 拍，出完还剩 {after} 拍").format({"name": name, "cost": cost, "after": after})
	if theirs >= 2:
		# TRANSLATORS: the battle strip, pointing at a move that takes the player's last moves while the target still has {theirs} this round.
		return TranslationServer.translate("{name}占 {cost} 拍，出完你这回合没拍了，他连出 {theirs} 拍").format({"name": name, "cost": cost, "theirs": theirs})
	# TRANSLATORS: the battle strip, pointing at a move that takes the player's last moves this round.
	return TranslationServer.translate("{name}占 {cost} 拍，出完你这回合没拍了").format({"name": name, "cost": cost})


## The beats the target still holds this round, -1 when more than one enemy stands (the
## sentence then names no one) or unknown.
func _target_beats_left() -> int:
	var hostile: int = 0
	for value: BattleParticipantProjection in _projection.participants():
		if value.hostile_to_player and value.available:
			hostile += 1
	var target: BattleParticipantProjection = _projection.participant(_projection.focused_target_id)
	if hostile != 1 or target == null or target.beats == null:
		return -1
	return target.beats.remaining


func _point(id: StringName) -> void:
	if _quiet_focus:
		return
	_pointed = id
	_refresh_preview()
	_show_verdict()
	_show_sentence()


## The pointer can stay still across an automatic exchange or a change of stance.
## Reprice the same move when a new opportunity opens.
func _refresh_preview() -> void:
	chips.clear_preview()
	var id: StringName = _pointed
	ring.light(_move_tags.get(id, &"") if _pointing() else &"")
	if _pointing():
		var cost: int = _pointed_cost_now()
		var key: StringName = BattleBeatChips.FREE
		if move_buttons.has(id):
			key = _move_tags.get(id, CombatMoveTags.NONE)
			if key == CombatMoveTags.NONE:
				key = CombatBeatRules.COST_PLAIN
		elif not CombatPerformTacticalPolicy.function_for(id).is_empty():
			key = CombatBeatRules.perform_key(CombatPerformTacticalPolicy.function_for(id))
		else:
			key = CombatBeatRules.COST_EXERT
		var left: int = _projection.player_beats.remaining
		var ok: bool = cost <= left
		# What it takes this round: its price, or the busy it leaves when longer (within what is left).
		chips.set_preview(mini(maxi(cost, own_busy_of(id)), left) if ok else cost, key, ok)


func _unpoint(id: StringName) -> void:
	if _pointed != id:
		return
	_clear_point()


## Nothing pointed at: no ghost, no lit arrows, the sentence back.
func _clear_point() -> void:
	_pointed = &""
	chips.clear_preview()
	ring.light(&"")
	_show_verdict()
	_show_sentence()


## 战斗观感 C: the one move button pointed at shows what its tag does to the target's opening
## (克 / 怕); the others show nothing (never a recommendation).
func _show_verdict() -> void:
	for id: StringName in move_buttons:
		var plaque := move_buttons[id] as BattleMovePlaque
		if plaque == null:
			continue
		plaque.another_pointed = not _pointed.is_empty() and _pointed != id
		if id == _pointed and _pointing():
			plaque.point(BattleCounterRing.verdict_of(_move_tags.get(id, CombatMoveTags.NONE), ring.marked()))
		elif plaque.pointed():
			plaque.unpoint()


## The battle's own focus (the first move when the fight waits): no pointing.
func focus_quietly(control: Control) -> void:
	_quiet_focus = true
	control.grab_focus()
	_quiet_focus = false


## 快→虚→封's words: what a spent beat went on (busy and waits as 忙 / 停).
static func spent_word(key: StringName) -> String:
	match key:
		CombatEncounterScheduler.SPENT_BUSY:
			return TranslationServer.translate("忙")
		CombatEncounterScheduler.SPENT_WAIT:
			return TranslationServer.translate("停")
	var function_id: StringName = CombatBeatRules.perform_of(key)
	if not function_id.is_empty():
		var perform: PerformFunction = SpecialFunctions.perform(function_id)
		return TranslationServer.translate("绝招") if perform == null else TranslationServer.translate(perform.label)
	if BattleBeatChips.GLYPHS.has(key):
		return TranslationServer.translate(BattleBeatChips.GLYPHS[key])
	return CombatMoveTags.label(CombatMoveTags.NONE if key == CombatBeatRules.COST_PLAIN else key)


static func _move_of(projection: BattlePresentationProjection, id: StringName) -> CombatActionDefinition:
	for move: CombatActionDefinition in projection.moves:
		if move.action_id == id:
			return move
	return null


## DECISIONS「战斗界面」: the hover of a move button — the move's own ES2 line as the player
## would read it ($N 你, $n 对手, $l 要害, $w 兵刃), then what its tag does.
static func move_tooltip(move: CombatActionDefinition) -> String:
	var tag: String = CombatMoveTags.description(move.tag)
	if move.legacy_action_text.is_empty():
		return tag
	var action: String = MessageGrammar.resolve(TranslationServer.translate(move.legacy_action_text), MessageGrammar.you(), MessageGrammar.other())
	# TRANSLATORS: the words standing for the one hit, the limb and the weapon in a move's hover line (no one is hit yet).
	var line: String = (TranslationServer.translate("{action}！").format({"action": action})
		.replace("$N", TranslationServer.translate("你")).replace("$P", TranslationServer.translate("你"))
		.replace("$n", TranslationServer.translate("对手")).replace("$p", TranslationServer.translate("对手"))
		.replace("$l", TranslationServer.translate("要害")).replace("$w", TranslationServer.translate("兵刃")))
	return "%s\n%s" % [MessageGrammar.capitalize(line), tag]


## The keys and the pad walk the rows (DECISIONS「战斗界面」「手柄焦点区」): left and right
## along a row (the moves column after column), its ends stop; down from a move to the order
## straight below it, up from an order to the chosen move; 取消 / 加力 / 改为自动 walk with the
## row they stand in (the orders' end, or the strip's above the moves when closed up: down from
## there to the chosen move); the stances stand in a column on the left of the first move, up
## and down among themselves. Up from the moves (the strip's switches, the orders without
## moves) to 「放过」 while the right panel asks 了结 / 放过 (wire_above()).
func wire_above(button: Button) -> void:
	if button == _above_rows:
		return
	_above_rows = button
	_wire_focus()


func _wire_focus() -> void:
	var row: Array[Control] = []
	var grid: Array = []
	if _moves.get_parent().visible:
		for id: StringName in move_order():
			row.append(move_buttons[id])
		grid = _move_grid()
	var stances: Array[Control] = _shown_stances()
	var orders: Array[Control] = _orders_line()
	var strip: Array[Control] = []
	if _status_up_top():
		strip = _status_line()
	var choice: Control = _choice()
	var chosen: Control = first_move_button()
	if chosen == null and not row.is_empty():
		chosen = row[0]
	# The move row's ends and its up and down are its zone's (at the press: what stands there then).
	for line: Array in grid:
		var along: Array[Control] = []
		for cell: Variant in line:
			if cell != null:
				along.append(cell as Control)
		_link_along(along, stances, false)
	_link_along(orders, stances, true)
	_link_along(strip, [], true)
	for button: Control in row:
		button.focus_neighbor_bottom = NodePath()
		button.focus_neighbor_top = button.get_path_to(choice) if choice != null and strip.is_empty() else NodePath()
	# Closed up the moves stand in rows: up and down between a move and the one under it.
	for at: int in range(1, grid.size()):
		for index: int in (grid[at] as Array).size():
			var lower: Control = grid[at][index] as Control
			var upper: Control = grid[at - 1][index] as Control
			if lower != null and upper != null:
				upper.focus_neighbor_bottom = upper.get_path_to(lower)
				lower.focus_neighbor_top = lower.get_path_to(upper)
	var above: Control = chosen if chosen != null else (strip[0] if not strip.is_empty() else choice)
	for control: Control in orders:
		control.focus_neighbor_top = control.get_path_to(above if above != null else control)
		# Nothing below but a question being asked (the panel's zone stops the rest).
		control.focus_neighbor_bottom = NodePath()
	var under: Control = chosen if chosen != null else (orders[0] if not orders.is_empty() else null)
	for control: Control in strip:
		control.focus_neighbor_top = control.get_path_to(choice if choice != null else control)
		control.focus_neighbor_bottom = control.get_path_to(under if under != null else control)
	var amount: LineEdit = enforce_amount.get_line_edit()
	if orders.has(amount) and enforce_button.visible and not is_asking():
		# ←/→ step the amount (PadSupport): down is its way on to 加力.
		amount.focus_neighbor_bottom = amount.get_path_to(enforce_button)
	for index: int in stances.size():
		var button: Control = stances[index]
		button.focus_neighbor_top = button.get_path_to(stances[index - 1]) if index > 0 else NodePath()
		button.focus_neighbor_bottom = button.get_path_to(stances[index + 1]) if index + 1 < stances.size() else NodePath()
		button.focus_neighbor_left = NodePath()
		var beside: Control = row[0] if not row.is_empty() else (orders[0] if not orders.is_empty() else null)
		button.focus_neighbor_right = button.get_path_to(beside) if beside != null else NodePath()


## The moves as they stand: one line of them for each row, a place for every column of every
## tag (null where a tag has no move in that row).
func _move_grid() -> Array:
	var lines: Array = []
	for at: int in move_rows():
		lines.append([])
	for column: Node in _moves.get_children():
		var grid := column.get_node("Buttons") as GridContainer
		for at: int in lines.size():
			for across: int in grid.columns:
				var index: int = at * grid.columns + across
				(lines[at] as Array).append(grid.get_child(index) if index < grid.get_child_count() else null)
	return lines


## Left and right along `line`, the first's left to the stance column when it stands there;
## the ends stop (`stop`: by a path to itself; else the move row's zone stops them).
static func _link_along(line: Array[Control], stances: Array[Control], stop: bool) -> void:
	var end: NodePath = NodePath()
	for index: int in line.size():
		var control: Control = line[index]
		if stop:
			end = control.get_path_to(control)
		var left: Control = line[index - 1] if index > 0 else (stances[0] if not stances.is_empty() else null)
		control.focus_neighbor_left = control.get_path_to(left) if left != null else end
		control.focus_neighbor_right = control.get_path_to(line[index + 1]) if index + 1 < line.size() else end


func _shown_stances() -> Array[Control]:
	var shown: Array[Control] = []
	for value: int in [CombatStance.Value.ATTACK, CombatStance.Value.GUARD, CombatStance.Value.EVADE]:
		if stance_buttons[value].visible:
			shown.append(stance_buttons[value])
	return shown


## The orders' row as the keys walk it: the actions, 按刀, 收势, then 取消 / 加力 / 改为自动
## while they stand at its end.
func _orders_line() -> Array[Control]:
	var line: Array[Control] = []
	if _actions.visible:
		for child: Node in _actions.get_children():
			if child is Button and (child as Button).visible:
				line.append(child)
	for button: Button in [hold_button, yield_button]:
		if button.visible:
			line.append(button)
	if not _status_up_top():
		line.append_array(_status_line())
	if flow_button.visible:
		line.append(flow_button)
	return line


## 取消, 加力's amount and button, 改为自动, as far as they show.
func _status_line() -> Array[Control]:
	var line: Array[Control] = []
	if _cancel.visible:
		line.append(_cancel)
	if enforce_row.visible:
		line.append(enforce_amount.get_line_edit())
		line.append(enforce_button)
	if manual_button.visible:
		line.append(manual_button)
	return line


## Closed up with the strip shown, 取消 / 加力 / 改为自动 stand at the strip's end, above the moves.
func _status_up_top() -> bool:
	return manual_button.get_parent() == strip_row


## 「放过」 while the right panel asks 了结 / 放过, else null.
func _choice() -> Control:
	return _above_rows if is_instance_valid(_above_rows) and _above_rows.is_visible_in_tree() else null


## The move row's zone, up: the strip's switch nearest above the move (closed up), else 「放过」
## while it is asked, else nothing (the press stops).
func _above_moves() -> Control:
	if _status_up_top():
		var near: Control = _nearest(_status_line(), get_viewport().gui_get_focus_owner())
		if near != null:
			return near
	return _choice()


## The move row's zone, down (DECISIONS「手柄焦点区」): the order straight below the move, not
## the row's first.
func _below_moves() -> Control:
	return _nearest(_orders_line(), get_viewport().gui_get_focus_owner())


## The one of `line` the D-pad can land on whose middle is nearest across to `from`'s (null
## `from`: the first that can), or null.
static func _nearest(line: Array[Control], from: Control) -> Control:
	var best: Control = null
	var gap: float = INF
	for control: Control in line:
		if control.focus_mode != Control.FOCUS_ALL or not FocusNav.can_focus(control):
			continue
		if from == null:
			return control
		var across: float = absf(control.get_global_rect().get_center().x - from.get_global_rect().get_center().x)
		if across < gap:
			best = control
			gap = across
	return best


## The move the player chose for this beat, else the first move; null without moves.
## The chosen (or first) move bounces over `seconds` when the fight comes back to waiting
## (0: nothing).
func bounce_chosen(seconds: float) -> void:
	var button: Button = first_move_button()
	if button == null or seconds <= 0.0:
		return
	if _bounce != null and _bounce.is_valid():
		_bounce.kill()
	button.pivot_offset = button.size * 0.5
	button.scale = Vector2.ONE
	_bounce = create_tween()
	_bounce.tween_property(button, "scale", Vector2.ONE * 1.08, seconds * 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_bounce.tween_property(button, "scale", Vector2.ONE, seconds * 0.6).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_QUAD)


func first_move_button() -> Button:
	if not _moves.get_parent().visible or _shown_move_ids.is_empty():
		return null
	for id: StringName in _shown_move_ids:
		if move_buttons.has(id) and move_buttons[id].button_pressed:
			return move_buttons[id]
	# The first of the row the player may press now, else the row's first.
	var order: Array[StringName] = move_order()
	for id: StringName in order:
		if not move_buttons[id].disabled:
			return move_buttons[id]
	return move_buttons.get(order[0]) if not order.is_empty() else null


## enforce.c's factor now (hp.c's +N) and the amount to set, from 0 to its limit;
## the amount follows the factor whenever the factor changes or a fight begins.
func _present_enforce(projection: BattlePresentationProjection) -> void:
	var player: BattleParticipantProjection = projection.participant(projection.player_id)
	enforce_row.visible = projection.enforce_limit >= 0 and player != null
	if not enforce_row.visible or projection.encounter_id != _shown_encounter:
		_shown_factor = -1
		_shown_encounter = projection.encounter_id
	if not enforce_row.visible:
		return
	enforce_amount.max_value = projection.enforce_limit
	# TRANSLATORS: the battle panel: enforce.c's force_factor now, as hp.c shows it.
	enforce_text.text = tr("加力 +%d") % player.force_factor
	if player.force_factor != _shown_factor:
		_shown_factor = player.force_factor
		enforce_amount.set_value_no_signal(mini(player.force_factor, projection.enforce_limit))


func _enforce_pressed() -> void:
	enforce_requested.emit(int(enforce_amount.value))


## 战斗决策层 1B / 战斗界面第二轮: the move buttons in their tag's column (the name over the
## tag and the price; the chosen one pressed; all greyed while the round plays or the clock
## rolls on 自动; a locked or unaffordable one dimmed with why), the stances (in place of
## 加力 when offered) and the 自动 switch.
func _present_moves(projection: BattlePresentationProjection) -> void:
	var ids: Array[StringName] = []
	for move: CombatActionDefinition in projection.moves:
		ids.append(move.action_id)
	var offered: bool = projection.turns_offered and not ids.is_empty()
	_moves.get_parent().visible = offered and not is_asking()
	if ids != _shown_move_ids:
		_shown_move_ids = ids
		_moves.size_flags_horizontal = Control.SIZE_EXPAND_FILL if ids.size() >= 5 else Control.SIZE_SHRINK_BEGIN
		_pointed = &""
		chips.clear_preview()
		ring.light(&"")
		move_buttons.clear()
		_move_notes.clear()
		_move_titles.clear()
		_move_subs.clear()
		_move_ridges.clear()
		_move_tags.clear()
		_column_tags.clear()
		for child: Node in _moves.get_children():
			_moves.remove_child(child)
			child.queue_free()
		for tag: StringName in COLUMNS:
			var in_column: Array[CombatActionDefinition] = []
			for move: CombatActionDefinition in projection.moves:
				if (move.tag if CombatMoveTags.ALL.has(move.tag) else CombatMoveTags.NONE) == tag:
					in_column.append(move)
			if in_column.is_empty():
				continue
			_moves.add_child(_column(tag, in_column))
			_column_tags.append(tag)
		_fit_move_rows()
	for id: StringName in move_buttons:
		var button: Button = move_buttons[id]
		var chosen: bool = id == projection.chosen_action_id
		button.set_pressed_no_signal(chosen)
		# 战斗拍数 A / B: a move the player's school locks now (够不着) or the beats cannot pay
		# (拍不够) is dimmed with why; the buttons never reorder.
		var reason: String = projection.locked_moves.get(id, "")
		if reason.is_empty():
			reason = projection.unaffordable_moves.get(id, "")
		button.disabled = not (projection.waiting and projection.manual) or not reason.is_empty()
		var move: CombatActionDefinition = _move_of(projection, id)
		_move_notes[id] = reason if not reason.is_empty() else (move_tooltip(move) if move != null else "")
		# Closed up the move's card says it (a tooltip would say it twice).
		button.tooltip_text = "" if _compact else _move_notes[id]
		_show_lines(id, move, projection, reason)
		_show_chosen(button, chosen)
	# The rows dim while the round plays and light when the fight waits for the player
	# (a show, not a lock: the buttons' own disabled state is the rule's).
	var dim: bool = projection.turns_offered and projection.manual and not projection.waiting
	decision_area.modulate = Color(PLAYING_DIM, PLAYING_DIM, PLAYING_DIM) if dim else Color.WHITE
	_present_stances(projection)
	if projection.stances_offered:
		enforce_row.visible = false
	manual_button.visible = projection.turns_offered
	# TRANSLATORS: the battle panel's switch between the player's turns and ES2's auto-fight: the text names what pressing it does.
	manual_button.text = tr("全自动") if projection.manual else tr("改为手动")
	manual_button.tooltip_text = tr("全自动会自行出招，遇到危机也不停。") if projection.manual else tr("切回手动，在下一拍选招。")


## In the short layout the active plaque carries the column heading too. Reserve the same
## room on all three so the orders don't shift when the player changes stance.
func _present_stances(projection: BattlePresentationProjection) -> void:
	var shown: bool = projection.stances_offered and not is_asking()
	stance_column.visible = shown
	var price: int = projection.beat_rules.cost_of_action(CombatBeatRules.COST_STANCE) if projection.beats_shown() else 0
	# TRANSLATORS: under the stance in use (short screen / full layout) and the charge to switch.
	var held: String = tr("当前姿态") if _compact else tr("当前")
	var change: String = tr("耗%d拍") % price if price > 0 else ""
	var font: Font = get_theme_font("font", "Label")
	var width: float = COMPACT_STANCE_WIDTH if _compact else STANCE_SIZE.x
	if not _compact:
		for caption: String in [held, change]:
			width = maxf(width, ceilf(font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL_SIZE).x) + 4)
	for value: int in stance_buttons:
		var button: Button = stance_buttons[value]
		var active: bool = value == projection.stance
		button.visible = shown
		button.custom_minimum_size.x = width
		button.set_pressed_no_signal(active)
		# Closed up the stance held is the lacquer one; the others carry the price as lozenges.
		_order_caption(button, held if active else change, active, 0 if active else price)


## One column: the tag's colour and word over its moves in the set's own order.
func _column(tag: StringName, moves: Array[CombatActionDefinition]) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.name = "Column%s" % (String(tag).capitalize() if not tag.is_empty() else "Plain")
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head := Control.new()
	head.name = "Head"
	head.custom_minimum_size.y = HEAD_HEIGHT
	head.tooltip_text = CombatMoveTags.description(tag)
	head.mouse_filter = Control.MOUSE_FILTER_PASS
	column.add_child(head)
	var color: Color = BattleBeatChips.COLORS.get(tag if not tag.is_empty() else CombatBeatRules.COST_PLAIN)
	head.draw.connect(_paint_header.bind(head, tag, color, moves[0].action_id))
	var buttons := GridContainer.new()
	buttons.name = "Buttons"
	column.add_child(buttons)
	for move: CombatActionDefinition in moves:
		buttons.add_child(_move_button(move, color))
	_fit_column(column)
	return column


## A streak of the school's ink over each family of moves. Each gold lozenge marks
## one beat at the current price, echoed by the slots above.
func _paint_header(head: Control, tag: StringName, colour: Color, id: StringName) -> void:
	var w: float = head.size.x
	var h: float = head.size.y
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(tag)
	for row: int in int(h):
		var fade: float = 1.0 - absf(row / h - 0.5)
		var length: float = rng.randf_range(0.02, 0.11)
		var tilt: float = h - row
		head.draw_line(Vector2(length * w + tilt * 0.5, row), Vector2(w - length * w - row * 0.3, row), Color(colour, rng.randf_range(0.45, 0.88) * fade))
	var text: String = CombatMoveTags.label(tag)
	var font: Font = GameTheme.pixel_font()
	var px: int = GameTheme.BODY_SIZE
	var cost: int = _projection.move_costs.get(id, 1) if _projection != null and _projection.beats_shown() else 0
	var wide: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if wide + cost * 10 > w - 10:
		px = SMALL_SIZE
		wide = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var at := Vector2((w - wide - 10 * cost) * 0.5, (h + px * 0.66) * 0.5)
	head.draw_string(font, at + Vector2(1, 2), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, UiPalette.INK)
	head.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, UiPalette.BUTTON_LIT)
	for n: int in cost:
		var p := Vector2(at.x + wide + 9 + n * 9, h * 0.5)
		head.draw_colored_polygon(PackedVector2Array([p + Vector2.UP * 3.5, p + Vector2.RIGHT * 3.5, p + Vector2.DOWN * 3.5, p + Vector2.LEFT * 3.5]), UiPalette.BUTTON_GOLD)


## One move button: the ridge in its tag's colour, the name over the sub line.
func _move_button(move: CombatActionDefinition, ridge_color: Color) -> Button:
	var button := BattleMovePlaque.new()
	button.name = "Move%d" % move_buttons.size()
	button.number = move_buttons.size() + 1 if move_buttons.size() < 8 else 0
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.toggle_mode = true
	# 界面重做 4: the move chosen for the beat is lacquer.
	button.theme_type_variation = &"ToggleButton"
	button.custom_minimum_size = COMPACT_MOVE_SIZE if _compact else MOVE_SIZE
	button.pressed.connect(_move_pressed.bind(move.action_id))
	button.mouse_entered.connect(_point.bind(move.action_id))
	button.mouse_exited.connect(_unpoint.bind(move.action_id))
	button.focus_entered.connect(_point.bind(move.action_id))
	button.focus_exited.connect(_unpoint.bind(move.action_id))
	var lines := VBoxContainer.new()
	lines.name = "Lines"
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.add_theme_constant_override("separation", 0)
	lines.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lines.offset_left = RIDGE_WIDTH + 6
	lines.offset_right = -6
	lines.offset_top = 3
	lines.offset_bottom = -5
	button.add_child(lines)
	# A name too long for the button is cut with an ellipsis, and runs like a marquee while the
	# button is pointed at (hovered or focused): MarqueeLabel.
	var marquee := MarqueeLabel.new()
	marquee.name = "Title"
	var title: Label = marquee.label
	title.text = BattleNarrator.shown_move_name(move)
	title.add_theme_font_size_override("font_size", GameTheme.text_size(18))
	title.add_theme_color_override("font_color", UiPalette.LIGHT_TEXT)
	lines.add_child(marquee)
	button.mouse_entered.connect(func() -> void: marquee.active = true)
	button.mouse_exited.connect(func() -> void: marquee.active = button.has_focus())
	button.focus_entered.connect(func() -> void: marquee.active = true)
	button.focus_exited.connect(func() -> void: marquee.active = false)
	var sub := Label.new()
	sub.name = "Sub"
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.clip_text = true
	sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sub.add_theme_font_size_override("font_size", SMALL_SIZE)
	var price := MarginContainer.new()
	price.mouse_filter = Control.MOUSE_FILTER_IGNORE
	price.add_theme_constant_override("margin_left", 13 if button.number > 0 else 0)
	price.add_child(sub)
	lines.add_child(price)
	var ridge := ColorRect.new()
	ridge.name = "Ridge"
	ridge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ridge.color = ridge_color
	ridge.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	ridge.offset_left = 3
	ridge.offset_right = 3 + RIDGE_WIDTH
	ridge.offset_top = 4
	ridge.offset_bottom = -7
	button.add_child(ridge)
	# 战斗观感 C: the button draws itself, a plaque in its tag's colour.
	button.dress(move.tag if CombatMoveTags.ALL.has(move.tag) else CombatMoveTags.NONE, ridge_color, lines, ridge, hash(String(move.action_id)))
	_fit_move_button(button)
	move_buttons[move.action_id] = button
	_move_titles[move.action_id] = title
	_move_subs[move.action_id] = sub
	_move_ridges[move.action_id] = ridge
	_move_tags[move.action_id] = move.tag if CombatMoveTags.ALL.has(move.tag) else CombatMoveTags.NONE
	return button


## The sub line: why the move is dimmed, else its tag with its price (never a verdict on the
## target's move: DECISIONS「战斗界面 · 节拍条」).
func _show_lines(id: StringName, move: CombatActionDefinition, projection: BattlePresentationProjection, reason: String) -> void:
	var sub: Label = _move_subs.get(id)
	if sub == null or move == null:
		return
	var ridge: ColorRect = _move_ridges.get(id)
	if ridge != null:
		ridge.modulate = Color(0.5, 0.5, 0.5) if not reason.is_empty() else Color.WHITE
	if move_buttons.get(id) is BattleMovePlaque:
		(move_buttons[id] as BattleMovePlaque).short = not reason.is_empty()
	if not reason.is_empty():
		sub.text = reason
		sub.add_theme_color_override("font_color", SHORT_COLOR)
		return
	sub.add_theme_color_override("font_color", ridge.color.lightened(0.55) if ridge != null else SUB_COLOR)
	sub.text = sub_line(move.tag, projection.move_costs.get(id, 1), projection.beats_shown())


## 「快 · 1 拍」; without the beats the tag alone.
static func sub_line(tag: StringName, cost: int, beats_shown: bool) -> String:
	var label: String = CombatMoveTags.label(tag)
	if not beats_shown:
		return label
	# TRANSLATORS: a move button's sub line: {tag} the move's tag, {cost} its price in moves (拍) this round.
	return TranslationServer.translate("{tag} · {cost} 拍").format({"tag": label, "cost": cost})


## The move's lines as shown (tests).
func move_title(id: StringName) -> String:
	var label: Label = _move_titles.get(id)
	return "" if label == null else label.text


func move_sub(id: StringName) -> String:
	var label: Label = _move_subs.get(id)
	return "" if label == null else label.text


## The columns' tags left to right (tests).
func column_tags() -> Array[StringName]:
	return _column_tags.duplicate()


## The move buttons in the row's order, column after column (tests: the order never changes).
func move_order() -> Array[StringName]:
	var order: Array[StringName] = []
	for column: Node in _moves.get_children():
		var buttons: Node = column.get_node_or_null("Buttons")
		if buttons == null:
			continue
		for child: Node in buttons.get_children():
			if child is Button:
				order.append(move_buttons.find_key(child))
	return order


## The move chosen for the beat stays lacquer while the round plays and the buttons are
## greyed (界面重做 4): the others grey, it does not.
static func _show_chosen(button: Button, chosen: bool) -> void:
	if button is BattleMovePlaque:
		(button as BattleMovePlaque).chosen = chosen
		return
	if chosen:
		button.add_theme_stylebox_override("disabled", GameTheme.shared().get_stylebox("pressed", &"ToggleButton"))
		button.add_theme_color_override("font_disabled_color", GameTheme.shared().get_color("font_pressed_color", &"ToggleButton"))
	else:
		button.remove_theme_stylebox_override("disabled")
		button.remove_theme_color_override("font_disabled_color")


func _move_pressed(action_id: StringName) -> void:
	_clear_point()
	move_requested.emit(action_id)


func _stance_pressed(value: int) -> void:
	stance_requested.emit(value)


func _manual_pressed() -> void:
	# The switch turns the way the fight stands now (not by its words, which a language changes).
	manual_toggled.emit(_projection == null or not _projection.manual)


func _queue_status(status: int) -> String:
	return tr("等你空下来") if status == CombatQueuedAction.Status.WAITING_FOR_BUSY else tr("就绪")


## The first action button as the row reads (a perform before 运功, 逃跑 and 投降 last; the
## 运功 menu is no action of its own), null without one: one press there never flees unless
## fleeing is all there is.
func first_action_button() -> Button:
	for child: Node in _actions.get_children():
		if child is Button and child != exert_menu and child != fold_menu:
			return child as Button
	return null


func _action_pressed(id: StringName) -> void:
	if _unavailable.has(id):
		return # Greyed: it cannot run now (its hover says why).
	_clear_point()
	var question: PackedStringArray = confirm_text.call(id) if confirm_text.is_valid() else PackedStringArray()
	if question.size() < 2:
		action_requested.emit(id)
		return
	_asking_id = id
	_actions.hide()
	yield_button.hide()
	hold_button.hide()
	_moves.get_parent().hide()
	_strip_shown = false
	strip_row.hide()
	set_flow(_flow_label, not flow_button.disabled)
	_place_status()
	prompt.show()
	prompt.ask(question[0], question[1], "取消", "", true)
	prompt.focus_default()


## Chooses an action as its button or menu item would (tests, the pad's menu).
func choose_action(id: StringName) -> void:
	_action_pressed(id)


## Whether the panel asks about an action now.
func is_asking() -> bool:
	return not _asking_id.is_empty()


func _on_prompt_answered(yes: bool) -> void:
	var id: StringName = _asking_id
	_asking_id = &""
	prompt.hide()
	_actions.visible = not _shown_ids.is_empty()
	_moves.get_parent().visible = not _shown_move_ids.is_empty()
	_strip_shown = _projection != null and _projection.beats_shown() and _projection.turns_offered
	strip_row.visible = _strip_shown
	set_flow(_flow_label, not flow_button.disabled)
	_place_status()
	if yes and not id.is_empty():
		action_requested.emit(id)


func _cancel_pressed() -> void:
	cancel_requested.emit(_displayed_request_id)


## Drops the planned action, when there is one (the battle's back key).
func cancel_planned() -> void:
	if _cancel.visible:
		_cancel_pressed()
