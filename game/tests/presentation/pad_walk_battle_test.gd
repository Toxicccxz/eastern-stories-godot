extends RefCounted

## The battle panel walked with real D-pad presses (DECISIONS「战斗界面」「手柄焦点区」), at
## 1280×720 and closed up at 960×540: the D-pad never leaves the panel for the cards or anything
## above it (the rows' ends and the moves' top stop); down from a move lands on the order
## straight below it; up from an order goes back to the chosen move; 取消 / 加力 / 改为自动 are
## walked where they stand (the orders' end, or the strip's above the moves when closed up: down
## from there to the chosen move) and rewired as the strip shows or hides; 加力 is reached past
## its amount box; a question asked below is still reached. Then a real fight in 青石村 at both
## sizes: the cards and 战斗记录 take a click, not the D-pad, the open log holds the D-pad (and
## nothing behind it is chosen), and 「放过」 is still reached from the moves.
const Interface := preload("res://tests/runtime/battle_interface_test.gd")
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const SouthRoad := preload("res://tests/runtime/snow_south_road_test.gd")
const Sof := preload("res://tests/runtime/spare_or_finish_test.gd")
const QUARRYMAN: StringName = &"green.npc.worker2"
## The window 1280×720; closed up it is shown at 133% (960×540 to lay out in).
const SMALL_SCALE: float = 4.0 / 3.0
const CHOSEN: StringName = &"es2:test/3"

var _count: int = 0
var _failures: Array[String] = []
var _sof := Sof.new()


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	var size_before: Vector2i = tree.root.size
	var pad := PadSupport.new()
	tree.root.add_child(pad)
	await tree.process_frame
	for small: bool in [false, true]:
		await _panel_walk(tree, small)
	await _strip_shows_and_hides(tree)
	await _enforce_reached(tree)
	await _exert_menu(tree)
	await _question_below(tree)
	await _real_fight(tree)
	tree.root.size = size_before
	tree.root.content_scale_factor = 1.0
	pad.queue_free()
	await tree.process_frame
	InputDevices.shared().set_kind(InputDevices.Kind.KEYBOARD_MOUSE)
	_count += _sof._count
	_failures.append_array(_sof._failures)
	return {"assertions": _count, "failures": _failures.duplicate()}


## Eight moves in four columns, the stances, the beats' strip: every move's up stays (wide) or
## goes to 改为自动 above it (closed up), never out; its down to the order nearest below; the
## last move's right stays; the orders walk to their end and stop, up to the chosen move, down
## nowhere; closed up, 改为自动's down is the chosen move and the orders' down never climbs to it.
## Closed up the moves stand in two rows (DECISIONS「小屏战斗排法」): a tag's lower move's up is
## its upper one, the upper one's down the lower; the strip is above the upper row, the orders
## below the lower.
func _panel_walk(tree: SceneTree, small: bool) -> void:
	var size: String = "960×540" if small else "1280×720"
	var stage: Dictionary = await _stage(tree, small, _projection(true, true, -1))
	var panel: BattleActionPanel = stage.panel
	var outside: Array[Control] = stage.outside
	_check(panel._compact == small and panel.strip_row.visible, "%s: the panel %s, the strip shown" % [size, "closed up" if small else "full"])
	_check(panel.manual_button.get_parent() == (panel.strip_row if small else panel._orders), "%s: 改为自动 at the %s's end" % [size, "strip" if small else "orders"])
	var moves: Array[Button] = []
	for id: StringName in panel.move_order():
		moves.append(panel.move_buttons[id])
	var chosen: Button = panel.move_buttons[CHOSEN]
	_check(panel.move_rows() == (2 if small else 1), "%s: the moves in %d row(s)" % [size, panel.move_rows()])
	# Closed up: the move over each move and the one under it (null: none).
	var over: Dictionary[Button, Button] = {}
	var under: Dictionary[Button, Button] = {}
	var grid: Array = panel._move_grid()
	for at: int in range(1, grid.size()):
		for index: int in (grid[at] as Array).size():
			if grid[at][index] != null and grid[at - 1][index] != null:
				over[grid[at][index] as Button] = grid[at - 1][index] as Button
				under[grid[at - 1][index] as Button] = grid[at][index] as Button
	_check(over.size() == (4 if small else 0), "%s: %d moves stand under another" % [size, over.size()])
	for move: Button in moves:
		await _focus(tree, move)
		await _press(tree, JOY_BUTTON_DPAD_UP)
		var at: Control = _owner(tree)
		if over.has(move):
			_check(at == over[move], "%s: up from %s to the move over it (at %s)" % [size, move.name, _name(at)])
		elif small:
			_check(at == panel.manual_button, "%s: up from %s to 改为自动 above it, not out (at %s)" % [size, move.name, _name(at)])
		else:
			_check(at == move, "%s: up from %s stays (at %s)" % [size, move.name, _name(at)])
	var order_row: Control = panel._orders.get_parent() as Control
	for move: Button in moves:
		await _focus(tree, move)
		var nearest: Control = under[move] if under.has(move) else _nearest_below(order_row, move)
		await _press(tree, JOY_BUTTON_DPAD_DOWN)
		var at: Control = _owner(tree)
		_check(at != null and at == nearest, "%s: down from %s to what is straight below, %s (at %s)" % [size, move.name, _name(nearest), _name(at)])
	_check(_nearest_below(order_row, moves[-1]) != panel.first_action_button(), "%s: the last move is not over the first order (the walk above means something)" % size)
	await _focus(tree, moves[-1])
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	_check(_owner(tree) == moves[-1], "%s: right from the last move stays (at %s)" % [size, _name(_owner(tree))])
	await _focus(tree, moves[0])
	await _press(tree, JOY_BUTTON_DPAD_LEFT)
	var head: Control = panel.stance_buttons[CombatStance.Value.ATTACK]
	_check(_owner(tree) == head, "%s: left from the first move to 攻 (at %s)" % [size, _name(_owner(tree))])
	# Along the orders to their end, which stops; back to their head.
	var first_order: Control = panel.first_action_button()
	await _focus(tree, first_order)
	var walked: Array[Control] = [first_order]
	for step: int in 14:
		await _press(tree, JOY_BUTTON_DPAD_RIGHT)
		if _owner(tree) != walked[-1]:
			walked.append(_owner(tree))
	var last: Control = panel.yield_button if small else panel.manual_button
	_check(walked[-1] == last and walked.all(func(control: Control) -> bool: return order_row.is_ancestor_of(control)), "%s: right along the orders to %s, which stops: %s" % [size, last.name, _names(walked)])
	for step: int in 14:
		await _press(tree, JOY_BUTTON_DPAD_LEFT)
	_check(_owner(tree) == head, "%s: left back along the orders to 攻 (at %s)" % [size, _name(_owner(tree))])
	var orders: Array[Control] = [panel.first_action_button(), panel.yield_button]
	if not small:
		orders.append(panel.manual_button)
	for order: Control in orders:
		await _focus(tree, order)
		await _press(tree, JOY_BUTTON_DPAD_UP)
		_check(_owner(tree) == chosen, "%s: up from %s to the chosen move (at %s)" % [size, order.name, _name(_owner(tree))])
		await _focus(tree, order)
		await _press(tree, JOY_BUTTON_DPAD_DOWN)
		_check(_owner(tree) == order, "%s: down from %s stays (at %s)" % [size, order.name, _name(_owner(tree))])
	if small:
		await _focus(tree, panel.manual_button)
		await _press(tree, JOY_BUTTON_DPAD_DOWN)
		_check(_owner(tree) == chosen, "960×540: down from 改为自动 to the chosen move below it (at %s)" % _name(_owner(tree)))
		await _focus(tree, panel.manual_button)
		for side: JoyButton in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_LEFT]:
			await _press(tree, side)
		_check(_owner(tree) == panel.manual_button, "960×540: up, right and left from 改为自动 stay (at %s)" % _name(_owner(tree)))
	# Walking down never goes round: a move, the order below, and there it stays.
	await _focus(tree, moves[0])
	var down: Array[Control] = [moves[0]]
	for step: int in 4:
		await _press(tree, JOY_BUTTON_DPAD_DOWN)
		if _owner(tree) != down[-1]:
			down.append(_owner(tree))
	var steps: int = 3 if small else 2
	_check(down.size() == steps and order_row.is_ancestor_of(down[-1]) and (not small or down[1] == under[moves[0]]), "%s: down from the first move: %s one order, then it stays: %s" % [size, "the move under it, " if small else "", _names(down)])
	# Nothing above the panel is ever reached: a walk up and right from every control.
	var escaped: Array[String] = []
	for control: Control in _focusables(panel):
		for side: JoyButton in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_LEFT]:
			await _focus(tree, control)
			await _press(tree, side)
			await _press(tree, side)
			if not panel.is_ancestor_of(_owner(tree)):
				escaped.append("%s→%s" % [control.name, _name(_owner(tree))])
	_check(escaped.is_empty(), "%s: nothing walks out of the panel: %s" % [size, escaped])
	_check(outside.all(func(control: Control) -> bool: return not control.has_focus()), "%s: the cards and the buttons above never had it" % size)
	await _unstage(tree, stage)


## The strip hides (a one-beat round) and shows again, closed up: 改为自动 goes to the orders' end
## and is walked there (the orders' right to it, its up to the chosen move), then back up top.
func _strip_shows_and_hides(tree: SceneTree) -> void:
	var stage: Dictionary = await _stage(tree, true, _projection(true, true, -1))
	var panel: BattleActionPanel = stage.panel
	var manual: Button = panel.manual_button
	_check(manual.get_parent() == panel.strip_row, "closed up with the strip: 改为自动 above the moves")
	panel.present(_projection(false, true, -1))
	await _frames(tree, 3)
	_check(manual.get_parent() == panel._orders and not panel.strip_row.visible, "a one-beat round: no strip, 改为自动 at the orders' end")
	var surrender: Button = panel.action_buttons[CombatSurrenderTacticalPolicy.ACTION_ID]
	await _focus(tree, surrender)
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	_check(_owner(tree) == manual, "the orders' right reaches it (at %s)" % _name(_owner(tree)))
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	_check(_owner(tree) == manual, "and stops there (at %s)" % _name(_owner(tree)))
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(_owner(tree) == panel.move_buttons[CHOSEN], "its up: the chosen move (at %s)" % _name(_owner(tree)))
	# The chosen move stands in the lower row here: up to the move over it, and no further.
	var top: Control = panel.move_buttons[CHOSEN]
	for line: Array in panel._move_grid():
		var across: int = line.find(panel.move_buttons[CHOSEN])
		if across >= 0:
			top = (panel._move_grid()[0] as Array)[across] as Control
	for step: int in 3:
		await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(_owner(tree) == top, "nothing above the moves without the strip (at %s)" % _name(_owner(tree)))
	panel.present(_projection(true, true, -1))
	await _frames(tree, 3)
	_check(manual.get_parent() == panel.strip_row, "the strip back: 改为自动 above the moves again")
	await _focus(tree, manual)
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	_check(_owner(tree) == panel.move_buttons[CHOSEN], "rewired: its down is the chosen move (at %s)" % _name(_owner(tree)))
	await _focus(tree, panel.yield_button)
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	_check(_owner(tree) == panel.yield_button, "收势 ends the orders again (at %s)" % _name(_owner(tree)))
	# Back to the full layout while it waits: the orders' end again.
	panel.set_compact(false)
	await _frames(tree, 3)
	await _focus(tree, panel.yield_button)
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	_check(manual.get_parent() == panel._orders and _owner(tree) == manual, "full again: right from 收势 to 改为自动 (at %s)" % _name(_owner(tree)))
	await _unstage(tree, stage)


## No stances: 加力 stands with 取消 / 改为自动. From 改为自动 left to 加力, on to its amount; ←/→
## step the amount there and its down goes on to 加力. Closed up, the same along the strip.
func _enforce_reached(tree: SceneTree) -> void:
	for small: bool in [false, true]:
		var size: String = "960×540" if small else "1280×720"
		var stage: Dictionary = await _stage(tree, small, _projection(true, false, 5))
		var panel: BattleActionPanel = stage.panel
		var amount: LineEdit = panel.enforce_amount.get_line_edit()
		_check(panel.enforce_row.visible and panel.enforce_row.get_parent() == (panel.strip_row if small else panel._orders), "%s: 加力 shown at the %s's end" % [size, "strip" if small else "orders"])
		await _focus(tree, panel.manual_button)
		await _press(tree, JOY_BUTTON_DPAD_LEFT)
		_check(_owner(tree) == panel.enforce_button, "%s: left from 改为自动 to 加力 (at %s)" % [size, _name(_owner(tree))])
		await _press(tree, JOY_BUTTON_DPAD_LEFT)
		_check(_owner(tree) == amount, "%s: on to its amount (at %s)" % [size, _name(_owner(tree))])
		var before: float = panel.enforce_amount.value
		await _press(tree, JOY_BUTTON_DPAD_RIGHT)
		_check(_owner(tree) == amount and is_equal_approx(panel.enforce_amount.value, before + 1.0), "%s: right on the amount steps it (%s → %s)" % [size, before, panel.enforce_amount.value])
		await _press(tree, JOY_BUTTON_DPAD_DOWN)
		var below: Control = panel.move_buttons[CHOSEN] if small else panel.enforce_button
		_check(_owner(tree) == below, "%s: down from the amount to %s (at %s)" % [size, below.name, _name(_owner(tree))])
		await _unstage(tree, stage)


## 运功 (a MenuButton, which Godot does not walk to by itself) is on the orders' walk: right from
## the perform before it, A opens its list, A again takes the first 运功.
func _exert_menu(tree: SceneTree) -> void:
	var stage: Dictionary = await _stage(tree, false, _projection(true, true, -1))
	var panel: BattleActionPanel = stage.panel
	var asked: Array[StringName] = []
	panel.action_requested.connect(func(id: StringName) -> void: asked.append(id))
	await _focus(tree, panel.first_action_button())
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	_check(_owner(tree) == panel.exert_menu, "right from the perform to 运功 (at %s)" % _name(_owner(tree)))
	await _press(tree, JOY_BUTTON_A)
	await _frames(tree, 2)
	var popup: PopupMenu = panel.exert_menu.get_popup()
	_check(popup.visible, "A opens 运功's list")
	await _press(tree, JOY_BUTTON_A)
	await _frames(tree, 2)
	_check(asked == ([CombatExertTacticalPolicy.action_id_for(&"recover")] as Array[StringName]) and not popup.visible, "A again takes the first 运功: %s" % [asked])
	await _unstage(tree, stage)


## A question asked (逃跑?): the rows go; up from its 取消 stays in the panel, and down comes
## back to the question (nothing below the orders stops it).
func _question_below(tree: SceneTree) -> void:
	var stage: Dictionary = await _stage(tree, false, _projection(true, true, -1))
	var panel: BattleActionPanel = stage.panel
	panel.confirm_text = func(_id: StringName) -> PackedStringArray: return PackedStringArray(["真的要逃？", "逃跑"])
	panel.choose_action(CombatFleeTacticalPolicy.ACTION_ID)
	await _frames(tree, 3)
	var cancel: Button = panel.prompt.cancel_button
	_check(panel.is_asking() and cancel.has_focus(), "the question asked, its 取消 focused")
	for step: int in 3:
		await _press(tree, JOY_BUTTON_DPAD_UP)
	var above: Control = _owner(tree)
	_check(panel.is_ancestor_of(above) and not panel.prompt.is_ancestor_of(above), "up from 取消 stays in the panel (at %s)" % _name(above))
	for step: int in 4:
		if not panel.prompt.is_ancestor_of(_owner(tree)):
			await _press(tree, JOY_BUTTON_DPAD_DOWN)
	_check(panel.prompt.is_ancestor_of(_owner(tree)), "down again to the question (at %s)" % _name(_owner(tree)))
	panel.prompt.cancel()
	await _unstage(tree, stage)


## A real fight in 青石村 with the 采石工 (手动), full and closed up: the cards and 战斗记录 take a
## click, not the D-pad; up and right from every move stay in the panel; the log opened with Y
## keeps every D-pad press on its 关闭, and a move or an order pressed behind it is no choice; he
## falls and 「放过」 is reached up from the moves (closed up past 改为自动 in the strip); with no
## move and no order 「放过」 keeps the focus, never 战斗记录.
func _real_fight(tree: SceneTree) -> void:
	var knockout_before: int = BattlePace.after_knockout
	var manual_before: bool = BattlePace.manual_turns
	_size(tree, false)
	var session: WorldSessionController = Work.create_session(tree)
	await tree.process_frame
	session.set_process(false)
	session.configure_npc_ambience_random_source(SouthRoad.Still.new()) # TEST-ONLY: nobody chats or wanders
	_check(session.handoff_to(&"green.village", &"green.path6", &"green.path6", &"green.path6.snow_entry").succeeded(), "TEST-ONLY: into the village")
	await tree.physics_frame
	await tree.physics_frame
	Sof._strong(session.player_runtime().state)
	BattlePace.after_knockout = BattlePace.AfterKnockout.ASK
	BattlePace.manual_turns = true
	var quarryman: NpcRuntimeState = _sof._first(session.world_map_of(&"green.village"), QUARRYMAN)
	_check(quarryman != null, "a 采石工 in the village")
	if quarryman == null:
		session.free()
		return
	quarryman.character_state.vitality = CharacterResourceState.new(100000, 100000, 100000) # TEST-ONLY: he stands until felled
	var map: WorldMapController = await _sof._beside(tree, session, quarryman)
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	map.select_npc(quarryman.character_id)
	_check(map.attack_selected().outcome == CombatSliceInitiationResult.Outcome.COMPLETED, "the player attacks the 采石工 (手动)")
	var battle: BattlePresentationController = session.get_node("BattlePresentationLayer/BattleSurface")
	var panel: BattleActionPanel = battle.action_panel
	await _frames(tree, 4)
	_check(battle.is_visible_in_tree() and battle.current_projection().waiting, "the fight waits for the player")
	for small: bool in [false, true]:
		var size: String = "960×540" if small else "1280×720"
		_size(tree, small)
		await _frames(tree, 20)
		_check(panel._compact == small, "%s: the panel %s" % [size, "closed up" if small else "full"])
		var clicked: bool = battle.log_button.focus_mode == Control.FOCUS_CLICK
		for card: BattleParticipantCard in battle._cards:
			clicked = clicked and card.target_button.focus_mode == Control.FOCUS_CLICK
		_check(clicked and not battle._cards.is_empty(), "%s: the cards' target buttons and 战斗记录 take a click, not the D-pad" % size)
		var escaped: Array[String] = []
		for id: StringName in panel.move_order():
			var move: Button = panel.move_buttons[id]
			for side: JoyButton in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT]:
				await _focus(tree, move)
				for step: int in 3:
					await _press(tree, side)
				if not panel.is_ancestor_of(_owner(tree)):
					escaped.append("%s→%s" % [move.name, _name(_owner(tree))])
		_check(escaped.is_empty(), "%s: up and right from every move stay in the panel: %s" % [size, escaped])
		# The log over the panel holds the D-pad (DECISIONS「手柄焦点区」): every way stays on 关闭.
		await _focus(tree, panel.first_move_button())
		await _press(tree, JOY_BUTTON_Y)
		var close: Button = battle.log_panel.close_button
		_check(battle.log_panel.visible and _owner(tree) == close, "%s: Y opens the log, its 关闭 focused (at %s)" % [size, _name(_owner(tree))])
		var strayed: Array[String] = []
		for side: JoyButton in [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT]:
			if battle.log_panel.visible and _owner(tree) != close:
				await _focus(tree, close)
			await _press(tree, side)
			if _owner(tree) != close or not battle.log_panel.visible:
				strayed.append("%d→%s%s" % [side, _name(_owner(tree)), "" if battle.log_panel.visible else " (log shut)"])
		_check(strayed.is_empty(), "%s: down, left, up and right stay on the open log's 关闭: %s" % [size, strayed])
		# A move or an order pressed behind the open log is no choice.
		var choice_before: StringName = coordinator.player_choice()
		var other: StringName = &""
		for id: StringName in panel.move_order():
			if id != choice_before and not panel.move_buttons[id].disabled:
				other = id
				break
		var orders: Array[int] = [0]
		var count_order: Callable = func() -> void: orders[0] += 1
		battle.intent_submitting.connect(count_order)
		panel.move_requested.emit(other)
		panel.action_requested.emit(CombatExertTacticalPolicy.action_id_for(&"recover"))
		battle.intent_submitting.disconnect(count_order)
		_check(other != &"" and coordinator.player_choice() == choice_before and orders[0] == 0 and battle.log_panel.visible, "%s: a move and an order behind the open log choose nothing (choice %s, was %s; %d orders)" % [size, coordinator.player_choice(), choice_before, orders[0]])
		await _press(tree, JOY_BUTTON_B)
		_check(not battle.log_panel.visible and panel.is_ancestor_of(_owner(tree)), "%s: B shuts the log, the panel focused again (at %s)" % [size, _name(_owner(tree))])
	# He falls: 「放过」 is reached up from the moves, at either size.
	_sof._fell(coordinator, quarryman)
	await _frames(tree, 3)
	var card: BattleParticipantCard = battle._panel_card(1)
	_check(card != null and card.choice_row.visible, "he falls; the right panel asks 了结 / 放过")
	if card != null:
		for small: bool in [true, false]:
			var size: String = "960×540" if small else "1280×720"
			_size(tree, small)
			await _frames(tree, 20)
			var move: Button = panel.first_move_button()
			move.grab_focus()
			await _frames(tree, 2)
			var path: Array[Control] = [move]
			for step: int in 3:
				await _press(tree, JOY_BUTTON_DPAD_UP)
				if _owner(tree) != path[-1]:
					path.append(_owner(tree))
			_check(path[-1] == card.spare_button and (small or path.size() == 2), "%s: up from the moves to 「放过」%s: %s" % [size, " (past 改为自动 when it stands in the strip)" if small else "", _names(path)])
		# No move and no order on the panel (within one frame: the next shows the fight again):
		# 「放过」's down stays and the battle's focus is 「放过」, never 战斗记录 (a click's).
		var real: BattlePresentationProjection = battle._projection
		var alone: Array[BattleParticipantProjection] = [Interface._one(&"p", "雪工", false, true, false, 80, 80, 100)]
		var bare := BattlePresentationProjection.new(&"e", CombatEncounterMode.Value.LETHAL, &"p", &"", alone)
		panel.present(bare)
		battle._projection = bare
		battle._wire_choice(false, false)
		var below: Node = card.spare_button.get_node_or_null(card.spare_button.focus_neighbor_bottom)
		battle._focus_battle()
		var at: Control = _owner(tree)
		battle._projection = real
		battle.refresh_projection()
		_check(below == card.spare_button and at == card.spare_button, "no move and no order: down from 「放过」 stays, the focus on 「放过」, not 战斗记录 (down %s, at %s)" % [below.name if below != null else &"none", _name(at)])
	for id: StringName in coordinator.held_victims():
		coordinator.spare_downed(id)
	coordinator.advance_scheduler(0.0)
	await _frames(tree, 3)
	BattlePace.manual_turns = manual_before
	BattlePace.after_knockout = knockout_before
	_size(tree, false)
	session.free()
	await tree.process_frame


## A projection with eight moves in four columns, the chosen one 旭日东升; `beats`: the strip
## (封山's two beats); `stances`; `enforce` ≥ 0: 加力 up to it (without stances).
func _projection(beats: bool, stances: bool, enforce: int) -> BattlePresentationProjection:
	var rules: CombatBeatRules = GameContent.catalog().pacing().beat_rules()
	var names: Array[String] = ["峰回路转", "空山鸟语", "御风而行", "旭日东升", "金光泻地", "童子引路", "柳暗花明", "空谷秋鸿"]
	var tags: Array[StringName] = [CombatMoveTags.QUICK, CombatMoveTags.HEAVY, CombatMoveTags.QUICK, CombatMoveTags.HEAVY, CombatMoveTags.FEINT, CombatMoveTags.FEINT, CombatMoveTags.GUARD, CombatMoveTags.GUARD]
	var moves: Array[CombatActionDefinition] = []
	for index: int in names.size():
		moves.append(CombatActionDefinition.new(StringName("es2:test/%d" % index), 0, 0, &"刺伤", StringName("m%d" % index), "$N使一招「%s」" % names[index], "", &"", tags[index], names[index]))
	var actions: Array[CombatTacticalActionInfo] = [
		CombatTacticalActionInfo.new(&"perform.counterattack", CombatTacticalRequest.Category.MARTIAL_SPECIAL, CombatTacticalRequest.TargetRule.CURRENT_HOSTILE),
		CombatTacticalActionInfo.new(CombatExertTacticalPolicy.action_id_for(&"recover"), CombatTacticalRequest.Category.INTERNAL_FORCE, CombatTacticalRequest.TargetRule.NONE),
		CombatTacticalActionInfo.new(CombatFleeTacticalPolicy.ACTION_ID, CombatTacticalRequest.Category.FLEE, CombatTacticalRequest.TargetRule.NONE),
		CombatTacticalActionInfo.new(CombatSurrenderTacticalPolicy.ACTION_ID, CombatTacticalRequest.Category.TACTICAL_DEFENSE, CombatTacticalRequest.TargetRule.NONE),
	]
	var foe: BattleParticipantProjection = Interface._one(&"n", "店小二", true, true, true, 80, 80, 100)
	var projection := BattlePresentationProjection.new(&"e", CombatEncounterMode.Value.LETHAL, &"p", &"n", [Interface._one(&"p", "雪工", false, true, false, 80, 80, 100), foe], actions, null, CombatQueuedAction.Status.EMPTY, -1, enforce)
	projection.moves = moves
	projection.turns_offered = true
	projection.manual = true
	projection.waiting = true
	projection.stances_offered = stances
	projection.chosen_action_id = CHOSEN
	if beats:
		foe.beats = CombatRoundBeats.new(&"n", 2)
		projection.beat_rules = rules
		projection.player_beats = CombatRoundBeats.new(&"p", 2)
		projection.opponent_tag = CombatMoveTags.GUARD
		for move: CombatActionDefinition in moves:
			projection.move_costs[move.action_id] = rules.cost_of_tag(move.tag)
	return projection


## The battle's lower half as the fight lays it: the two cards and two plain buttons above (what
## a press must never reach), the panel along the foot, at 1280×720 or closed up at 960×540.
func _stage(tree: SceneTree, small: bool, projection: BattlePresentationProjection) -> Dictionary:
	_size(tree, small)
	var frame := VBoxContainer.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tree.root.add_child(frame)
	var top := HBoxContainer.new()
	top.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_child(top)
	var outside: Array[Control] = []
	var left := Button.new()
	left.name = "AboveLeft"
	left.text = "左"
	top.add_child(left)
	var mine := BattleParticipantCard.new()
	mine.custom_minimum_size = Vector2(240, 120)
	mine.size_flags_vertical = Control.SIZE_SHRINK_END
	top.add_child(mine)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(gap)
	var theirs := BattleParticipantCard.new()
	theirs.custom_minimum_size = Vector2(240, 120)
	theirs.size_flags_vertical = Control.SIZE_SHRINK_END
	top.add_child(theirs)
	var right := Button.new()
	right.name = "AboveRight"
	right.text = "右"
	top.add_child(right)
	var panel := BattleActionPanel.new()
	frame.add_child(panel)
	var players: Array[BattleParticipantProjection] = projection.participants()
	mine.present(players[0], &"p", &"n")
	theirs.present(players[1], &"p", &"n")
	outside.append_array([left, right, mine.target_button, theirs.target_button])
	panel.set_compact(small)
	panel.present(projection)
	await _frames(tree, 4)
	return {"frame": frame, "panel": panel, "outside": outside}


func _unstage(tree: SceneTree, stage: Dictionary) -> void:
	(stage.frame as Node).queue_free()
	await _frames(tree, 2)


func _size(tree: SceneTree, small: bool) -> void:
	tree.root.size = Vector2i(1280, 720)
	tree.root.content_scale_factor = SMALL_SCALE if small else 1.0


## Of the controls in the orders' row that take the focus, the one whose middle is nearest across
## to `move`'s.
func _nearest_below(order_row: Control, move: Control) -> Control:
	var best: Control = null
	var gap: float = INF
	var x: float = move.get_global_rect().get_center().x
	for control: Control in _focusables(order_row):
		var across: float = absf(control.get_global_rect().get_center().x - x)
		if across < gap:
			best = control
			gap = across
	return best


## Every control under `root` the D-pad can land on now (shown, FOCUS_ALL, not greyed).
func _focusables(root: Node) -> Array[Control]:
	var found: Array[Control] = []
	for child: Node in root.get_children(true):
		if child is Window or child is CanvasItem and not (child as CanvasItem).visible:
			continue
		var control := child as Control
		if control != null and control.focus_mode == Control.FOCUS_ALL and not (control is BaseButton and (control as BaseButton).disabled) and not control is ScrollBar:
			found.append(control)
		found.append_array(_focusables(child))
	return found


func _focus(tree: SceneTree, control: Control) -> void:
	control.grab_focus()
	await _frames(tree, 2)


func _owner(tree: SceneTree) -> Control:
	return tree.root.gui_get_focus_owner()


func _name(control: Control) -> String:
	return "none" if control == null else String(control.name)


func _names(controls: Array[Control]) -> String:
	var names: PackedStringArray = []
	for control: Control in controls:
		names.append(_name(control))
	return " > ".join(names)


func _press(tree: SceneTree, button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = true
	Input.parse_input_event(event)
	await tree.process_frame
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	await _frames(tree, 2)


func _frames(tree: SceneTree, count: int) -> void:
	for frame: int in count:
		await tree.process_frame


func _check(condition: bool, message: String) -> void:
	_count += 1
	if not condition:
		_failures.append(message)
