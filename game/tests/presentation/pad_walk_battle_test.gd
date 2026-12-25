extends RefCounted

## The fight's interface (BattleHud) walked with real D-pad presses (DECISIONS「战斗界面 · 图画」
## 「手柄焦点区」), in a real fight in 青石村 with the 采石工 (手动), at 1280×720 and shown at
## 133% (960×540 to lay out in): only the deck takes the D-pad (the plates and the marks over
## heads take a click); right and left walk the one row from end to end and stop, never out of
## the deck; up from a move goes to the fight's word at the top, whose hover then stands beside it,
## and down from there back to the move left; down from a move stays; 「战」's small medals are reached up from it and lead
## back down; 「…」 opens its list under A with the focus on its first word, down walks the words
## and comes back to 「…」, up from 「…」 goes into it again, a word's sides stop, B shuts it and
## goes back to 「…」; 逃跑 asks first, the D-pad stays on the question, B answers 取消 and goes back; the log
## opened with Y keeps every D-pad press on its 关闭, a move or an order pressed behind it is no
## choice, B shuts it; he falls and the keys go to 「放过」, 「了结」 beside it, the word over it; with
## no move and no order 「放过」 keeps the focus.
const Interface := preload("res://tests/runtime/battle_interface_test.gd")
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const SouthRoad := preload("res://tests/runtime/snow_south_road_test.gd")
const Sof := preload("res://tests/runtime/spare_or_finish_test.gd")
const Deck := preload("res://tests/support/battle_deck.gd")
const QUARRYMAN: StringName = &"green.npc.worker2"
## The window 1280×720; closed up it is shown at 133% (960×540 to lay out in).
const SMALL_SCALE: float = 4.0 / 3.0
const SIDES: Array[JoyButton] = [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT]

var _count: int = 0
var _failures: Array[String] = []
var _sof := Sof.new()
var _tip: FocusTip


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	var size_before: Vector2i = tree.root.size
	var pad := PadSupport.new()
	tree.root.add_child(pad)
	_tip = pad.focus_tip
	await tree.process_frame
	await _real_fight(tree)
	tree.root.size = size_before
	tree.root.content_scale_factor = 1.0
	pad.queue_free()
	await tree.process_frame
	InputDevices.shared().set_kind(InputDevices.Kind.KEYBOARD_MOUSE)
	_count += _sof._count
	_failures.append_array(_sof._failures)
	return {"assertions": _count, "failures": _failures.duplicate()}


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
	var hud: BattleHud = battle.hud
	var deck: BattleHudDeck = hud.deck
	await _frames(tree, 4)
	_check(battle.is_visible_in_tree() and battle.current_projection().waiting, "the fight waits for the player")
	for small: bool in [false, true]:
		var size: String = "960×540" if small else "1280×720"
		_size(tree, small)
		await _frames(tree, 20)
		_check(is_equal_approx(hud.k, 0.75 if small else 1.0), "%s: the interface drawn at %.2f" % [size, hud.k])
		# Only the deck and the fight's word take the D-pad: the plates and the marks over heads take a click.
		var strangers: Array[Control] = _focusables(battle).filter(func(control: Control) -> bool: return not deck.is_ancestor_of(control))
		_check(strangers == ([hud.emblem_spot] as Array[Control]) and not _focusables(deck).is_empty(), "%s: nothing but the deck and the fight's word takes the D-pad: %s" % [size, _names(strangers)])
		# Right from the first move to the row's end, left to its start: every step in the deck,
		# every move passed, the ends stop.
		var first: Button = deck.first_move_button()
		await _focus(tree, first)
		var right: Array[Control] = await _walk(tree, JOY_BUTTON_DPAD_RIGHT)
		var stays: Control = _owner(tree)
		await _press(tree, JOY_BUTTON_DPAD_RIGHT)
		_check(right.back() == deck.more_button and _owner(tree) == stays and right.all(func(control: Control) -> bool: return deck.is_ancestor_of(control)), "%s: right walks the row to 「…」 and stops there: %s" % [size, _names(right)])
		var passed: bool = true
		for id: StringName in deck.move_order():
			passed = passed and right.has(deck.move_buttons[id])
		_check(passed and (not deck.flow_button.visible or right.has(deck.flow_button)), "%s: every move and 「战」 on the way: %s" % [size, _names(right)])
		var left: Array[Control] = await _walk(tree, JOY_BUTTON_DPAD_LEFT)
		stays = _owner(tree)
		await _press(tree, JOY_BUTTON_DPAD_LEFT)
		_check(left.size() >= right.size() and _owner(tree) == stays and left.all(func(control: Control) -> bool: return deck.is_ancestor_of(control)), "%s: left walks back past the first move to the row's start and stops: %s" % [size, _names(left)])
		# Up from a move to the fight's word and down to the same move; down from a move stays.
		var escaped: Array[String] = []
		for id: StringName in deck.move_order():
			var move: Button = deck.move_buttons[id]
			await _focus(tree, move)
			await _press(tree, JOY_BUTTON_DPAD_DOWN)
			if _owner(tree) != move:
				escaped.append("down %s→%s" % [move.name, _name(_owner(tree))])
			await _press(tree, JOY_BUTTON_DPAD_UP)
			var over: Control = _owner(tree)
			await _press(tree, JOY_BUTTON_DPAD_DOWN)
			if over != hud.emblem_spot or _owner(tree) != move:
				escaped.append("up %s→%s→%s" % [move.name, _name(over), _name(_owner(tree))])
		_check(escaped.is_empty(), "%s: down from every move stays, up goes to the fight's word and down comes back: %s" % [size, escaped])
		# On the word: its sides and its top stop, what it says stands under it after a moment.
		await _press(tree, JOY_BUTTON_DPAD_UP)
		for side: JoyButton in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_UP]:
			await _press(tree, side)
		for frame: int in 60:
			if _tip.panel.visible:
				break
			await tree.process_frame
		var word_box: Rect2 = hud.emblem_spot.get_global_rect()
		_check(_owner(tree) == hud.emblem_spot and hud.under.emblem_held and _tip.panel.visible and _tip._text.text == hud.mode_hint() and not hud.mode_hint().is_empty(), "%s: the word holds the keys, its hover stands: %s" % [size, _tip._text.text.replace("\n", " | ")])
		_check(not _tip.panel.get_global_rect().intersects(word_box) and tree.root.get_visible_rect().encloses(_tip.panel.get_global_rect()), "%s: beside the word, on the screen: %s %s" % [size, _tip.panel.get_global_rect(), word_box])
		await _press(tree, JOY_BUTTON_DPAD_DOWN)
		# 「战」's small medals: up from it, along them to their ends, down to it again.
		if deck.flow_button.visible:
			await _focus(tree, deck.flow_button)
			await _press(tree, JOY_BUTTON_DPAD_UP)
			var medal: Control = _owner(tree)
			var small_row: Array[Control] = await _walk(tree, JOY_BUTTON_DPAD_LEFT)
			small_row.append_array(await _walk(tree, JOY_BUTTON_DPAD_RIGHT))
			_check(medal != deck.flow_button and deck.is_ancestor_of(medal) and small_row.has(deck.log_button) and not small_row.has(deck.flow_button), "%s: up from 「战」 to its small medals, 战斗记录 among them: %s" % [size, _names(small_row)])
			await _press(tree, JOY_BUTTON_DPAD_DOWN)
			_check(_owner(tree) == deck.flow_button, "%s: down from a small medal to 「战」 (at %s)" % [size, _name(_owner(tree))])
		# 「…」 under A: its list opens with the focus on its first word; down walks the words and
		# comes back to 「…」, up goes into the list again; a word's sides stop; B shuts it.
		await _focus(tree, deck.more_button)
		await _press(tree, JOY_BUTTON_A)
		var words: Array[Node] = deck._more_list.get_children()
		var opened: bool = deck.menu_open() and not words.is_empty() and _owner(tree) == words[0]
		await _press(tree, JOY_BUTTON_DPAD_LEFT)
		await _press(tree, JOY_BUTTON_DPAD_RIGHT)
		await _press(tree, JOY_BUTTON_DPAD_UP)
		var held: bool = not words.is_empty() and _owner(tree) == words[0]
		var down: Array[Control] = await _walk(tree, JOY_BUTTON_DPAD_DOWN)
		await _press(tree, JOY_BUTTON_DPAD_UP)
		_check(opened and held and down.size() == words.size() + 1 and down.back() == deck.more_button and deck.menu_open() and _owner(tree) == words.back(), "%s: A on 「…」 opens its list on the first word, whose sides and top stop; down the words to 「…」, up into them again: %s, then %s" % [size, _names(down), _name(_owner(tree))])
		await _press(tree, JOY_BUTTON_B)
		_check(not deck.menu_open() and _owner(tree) == deck.more_button, "%s: B shuts the list, back on 「…」 (at %s)" % [size, _name(_owner(tree))])
		# 逃跑 asks first: the question holds the D-pad, B answers 取消 and goes back to 「…」.
		var word: Button = Deck.shown(battle, CombatFleeTacticalPolicy.ACTION_ID)
		_check(word != null and word.is_visible_in_tree(), "%s: 逃跑 stands in the list" % size)
		if word != null:
			await _focus(tree, word)
			await _press(tree, JOY_BUTTON_A)
			var asked: bool = deck.is_asking() and _owner(tree) == deck.prompt.cancel_button
			var left_it: Array[String] = []
			for side: JoyButton in SIDES:
				await _press(tree, side)
				if not deck.is_asking() or _owner(tree) == null or not deck.prompt.is_ancestor_of(_owner(tree)):
					left_it.append("%d→%s" % [side, _name(_owner(tree))])
			_check(asked and left_it.is_empty() and coordinator.active_encounter().queued_player_action() == null, "%s: A on 逃跑 asks, 取消 focused, the D-pad stays on the question, nothing ordered: %s" % [size, left_it])
			await _press(tree, JOY_BUTTON_B)
			_check(not deck.is_asking() and _owner(tree) == deck.more_button and coordinator.has_active_encounter() and coordinator.active_encounter().queued_player_action() == null, "%s: B answers 取消: still in the fight, back on 「…」 (at %s)" % [size, _name(_owner(tree))])
		# The log over the fight holds the D-pad (DECISIONS「手柄焦点区」): every way stays on 关闭.
		await _focus(tree, deck.first_move_button())
		await _press(tree, JOY_BUTTON_Y)
		var close: Button = battle.log_panel.close_button
		_check(battle.log_panel.visible and _owner(tree) == close, "%s: Y opens the log, its 关闭 focused (at %s)" % [size, _name(_owner(tree))])
		var strayed: Array[String] = []
		for side: JoyButton in SIDES:
			if battle.log_panel.visible and _owner(tree) != close:
				await _focus(tree, close)
			await _press(tree, side)
			if _owner(tree) != close or not battle.log_panel.visible:
				strayed.append("%d→%s%s" % [side, _name(_owner(tree)), "" if battle.log_panel.visible else " (log shut)"])
		_check(strayed.is_empty(), "%s: down, left, up and right stay on the open log's 关闭: %s" % [size, strayed])
		# A move or an order pressed behind the open log is no choice.
		var choice_before: StringName = coordinator.player_choice()
		var other: StringName = &""
		for id: StringName in deck.move_order():
			if id != choice_before:
				other = id
				break
		var orders: Array[int] = [0]
		var count_order: Callable = func() -> void: orders[0] += 1
		battle.intent_submitting.connect(count_order)
		deck.move_requested.emit(other)
		deck.action_requested.emit(CombatExertTacticalPolicy.action_id_for(&"recover"))
		battle.intent_submitting.disconnect(count_order)
		_check(other != &"" and coordinator.player_choice() == choice_before and orders[0] == 0 and battle.log_panel.visible, "%s: a move and an order behind the open log choose nothing (choice %s, was %s; %d orders)" % [size, coordinator.player_choice(), choice_before, orders[0]])
		await _press(tree, JOY_BUTTON_B)
		_check(not battle.log_panel.visible and deck.is_ancestor_of(_owner(tree)), "%s: B shuts the log, the deck focused again (at %s)" % [size, _name(_owner(tree))])
	# A hand played with A, by one who has no 绝招 and no 运功 yet: the next hand finds the keys at the
	# first move again, not on 战斗记录 (the one medal that stands while the blows are told).
	_check(deck.first_action_button() == null, "(a newcomer: no order of their own)")
	for hand: int in 2:
		await _focus(tree, deck.first_move_button())
		await _press(tree, JOY_BUTTON_A)
		var told: bool = false
		for frame: int in 900:
			coordinator.advance_scheduler(1.0 / 60.0)
			await tree.process_frame
			told = told or not battle.current_projection().waiting
			if told and battle.awaits_move() and not battle._telling() and deck.first_move_button().is_visible_in_tree():
				break
		await _frames(tree, 20)
		_check(told and battle.awaits_move() and _owner(tree) == deck.first_move_button(), "hand %d played with A: the next finds the keys at the first move (at %s, blows told %s)" % [hand, "战斗记录" if _owner(tree) == deck.log_button else _name(_owner(tree)), told])
	# He falls: the keys go to 「放过」, 「了结」 beside it, the fight's word over it.
	_sof._fell(coordinator, quarryman)
	await _frames(tree, 3)
	_check(hud.asks_downed() and hud.spare_button.is_visible_in_tree(), "he falls; 了结 / 放过 stand under his plate")
	if hud.asks_downed():
		for small: bool in [true, false]:
			var size: String = "960×540" if small else "1280×720"
			_size(tree, small)
			await _frames(tree, 20)
			# (Nobody else to strike: the tiles have sunk away, and the keys' place is 「放过」.)
			await _focus(tree, deck.first_move_button())
			var up: Control = _owner(tree)
			await _press(tree, JOY_BUTTON_DPAD_LEFT)
			var beside: Control = _owner(tree)
			await _press(tree, JOY_BUTTON_DPAD_RIGHT)
			await _press(tree, JOY_BUTTON_DPAD_UP)
			var over_choice: Control = _owner(tree)
			await _press(tree, JOY_BUTTON_DPAD_DOWN)
			_check(over_choice == hud.emblem_spot and _owner(tree) == hud.spare_button, "%s: up from 「放过」 to the fight's word, down back to it: %s > %s" % [size, _name(over_choice), _name(_owner(tree))])
			# (Nobody else to strike: the moves wait on the choice, and down from it stays.)
			await _press(tree, JOY_BUTTON_DPAD_DOWN)
			_check(up == hud.spare_button and beside == hud.finish_button and _owner(tree) == hud.spare_button, "%s: the keys are at 「放过」, left to 「了结」 and right back: %s > %s > %s" % [size, _name(up), _name(beside), _name(_owner(tree))])
		# No move and no order (within one frame: the next shows the fight again): 「放过」's
		# down stays and the battle's focus is 「放过」, never 战斗记录.
		var real: BattlePresentationProjection = battle._projection
		var alone: Array[BattleParticipantProjection] = [Interface._one(&"p", "雪工", false, true, false, 80, 80, 100)]
		var bare := BattlePresentationProjection.new(&"e", CombatEncounterMode.Value.LETHAL, &"p", &"", alone)
		battle._projection = bare
		var below: Node = null
		var at: Control = null
		deck.present(bare, null)
		battle._wire_choice(false, false)
		below = hud.spare_button.get_node_or_null(hud.spare_button.focus_neighbor_bottom)
		battle._focus_battle()
		at = _owner(tree)
		battle._projection = real
		battle.refresh_projection()
		_check(below == hud.spare_button and at == hud.spare_button, "no move and no order: down from 「放过」 stays, the focus on 「放过」, not 战斗记录 (down %s, at %s)" % [below.name if below != null else &"none", _name(at)])
	for id: StringName in coordinator.held_victims():
		coordinator.spare_downed(id)
	coordinator.advance_scheduler(0.0)
	await _frames(tree, 3)
	BattlePace.manual_turns = manual_before
	BattlePace.after_knockout = knockout_before
	_size(tree, false)
	session.free()
	await tree.process_frame


## Presses `side` until the focus stops moving: the controls it went to, the first included.
func _walk(tree: SceneTree, side: JoyButton) -> Array[Control]:
	var path: Array[Control] = [_owner(tree)]
	for step: int in 24:
		await _press(tree, side)
		if _owner(tree) == path.back():
			break
		path.append(_owner(tree))
	return path


func _size(tree: SceneTree, small: bool) -> void:
	tree.root.size = Vector2i(1280, 720)
	tree.root.content_scale_factor = SMALL_SCALE if small else 1.0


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
