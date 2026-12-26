extends RefCounted

## 战斗界面重做: the fight's interface (BattleHud). The deck's tiles and medals by their
## handles — the moves and their number keys, a 绝招 and its question, the 运功 fan, the stances,
## 收势, 加力, the words behind 「…」, the keys' way along the row; the plate's beats, a press held
## before the round's record has it and the 气 that waits for its blow; the 起手印, a stop's
## marks and a pressed tile's flight; why 连战 stopped (BattleFlowReason); what it says, sentence
## by sentence BattleWords'; and one real duel: 逃跑 and 投降 asking first, the keys in the lists
## and the question, the tips' targets, 了结 / 放过 under the other's plate, the end hold. No
## rule is touched: every value here is a projection's.

const QUICK: StringName = CombatMoveTags.QUICK
const HEAVY: StringName = CombatMoveTags.HEAVY
const GUARD: StringName = CombatMoveTags.GUARD
const FEINT: StringName = CombatMoveTags.FEINT
const NAMES: Array[String] = ["峰回路转", "旭日东升", "御风而行", "金光泻地", "童子引路", "柳暗花明", "空山鸟语", "空谷秋鸿"]
const TAGS: Array[StringName] = [QUICK, HEAVY, QUICK, HEAVY, FEINT, FEINT, GUARD, GUARD]
const GROUPS: Array[String] = ["逐", "逐", "逐", "逐", "引", "引", "守", "守"]
const FLEE: StringName = CombatFleeTacticalPolicy.ACTION_ID
const SURRENDER: StringName = CombatSurrenderTacticalPolicy.ACTION_ID
const COUNTER: StringName = &"perform.counterattack"
const BANDIT: String = "oldpine.npc.bandit"

var _assertions: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	var turns: bool = BattlePace.manual_turns
	var opening: int = BattlePace.opening
	var knockout: int = BattlePace.after_knockout
	_deck(tree)
	_deck_blocks(tree)
	await _pointer(tree)
	_plate(tree)
	_reasons(tree)
	await _hud(tree)
	await _one_voice(tree)
	_one_source()
	await _duel(tree)
	BattlePace.manual_turns = turns
	BattlePace.opening = opening
	BattlePace.after_knockout = knockout
	return {"assertions": _assertions, "failures": _failures}


## The deck's handles: every tile and medal is a button, pressed by its handle.
func _deck(tree: SceneTree) -> void:
	var deck := BattleHudDeck.new()
	deck.catalog = BattleActionPresentationCatalog.new()
	tree.root.add_child(deck)
	var heard: Dictionary[String, Array] = {"move": [], "action": [], "stance": [], "yield": [], "flow": [], "strategy": [], "manual": []}
	deck.move_requested.connect(func(id: StringName) -> void: heard["move"].append(id))
	deck.action_requested.connect(func(id: StringName) -> void: heard["action"].append(id))
	deck.stance_requested.connect(func(value: int) -> void: heard["stance"].append(value))
	deck.yield_requested.connect(func() -> void: heard["yield"].append(true))
	deck.flow_requested.connect(func() -> void: heard["flow"].append(true))
	deck.strategy_requested.connect(func(value: int) -> void: heard["strategy"].append(value))
	deck.manual_toggled.connect(func(on: bool) -> void: heard["manual"].append(on))
	var rules: CombatBeatRules = GameContent.catalog().pacing().beat_rules()
	var p: BattlePresentationProjection = _fight()
	var flow := CombatBattleFlow.new()
	deck.present(p, flow)
	deck.tick(0.1, 0.1)
	var recover: StringName = CombatExertTacticalPolicy.action_id_for(&"recover")
	var refresh: StringName = CombatExertTacticalPolicy.action_id_for(&"refresh")
	# The hand: pairs by tag, 快 → 重 → 守 → 虚 (each beats the next).
	_check(deck.move_order() == ([_move(0), _move(2), _move(1), _move(3), _move(6), _move(7), _move(4), _move(5)] as Array[StringName]), "the moves stand in pairs by tag, 快 重 守 虚: %s" % [deck.move_order()])
	# The pages' row (BattleMoveRow) gives the same moves the same places and keys.
	var catalog: ContentCatalog = GameContent.catalog()
	var knows := CharacterState.new()
	for move: CombatActionDefinition in p.moves:
		for i: int in catalog.pacing().decision_rules().recognise_after:
			MoveRecognition.note(knows, move.action_id)
	var laid: Array[BattleMoveRow.Piece] = BattleMoveRow.moves_of(p.moves, knows, catalog, &"sword", true)
	_check(laid.map(func(piece: BattleMoveRow.Piece) -> StringName: return piece.id) == Array(deck.move_order()) and laid.all(func(piece: BattleMoveRow.Piece) -> bool: return piece.number == deck.slot_of(piece.id).number and piece.cost == deck.slot_of(piece.id).cost), "a page's row lays them as the deck does: order, keys, beats")
	_check(deck.move_buttons.size() == 8 and deck.first_move_button() == deck.move_buttons[_move(0)], "every move has its tile; the first is the first 快")
	_check(deck.slot_of(_move(0)).name == "峰回路转" and deck.slot_of(_move(0)).number == "1" and deck.slot_of(_move(5)).number == "8", "a tile knows its name and its key's number")
	_check(deck.slot_of(_move(1)).cost == rules.cost_of_tag(HEAVY) and deck.slot_of(_move(0)).cost == rules.cost_of_tag(QUICK), "a tile's diamonds are its tag's price")
	_check(deck.slot_of(COUNTER).kind == BattleHudDeck.Kind.SPECIAL and deck.first_action_button() == deck.action_buttons[COUNTER], "the 绝招 is a tile of its own, the first order")
	_check(not deck.slot_of(COUNTER).name.is_empty() and not deck.slot_of(COUNTER).name.contains("「"), "its name without the quotes: " + deck.slot_of(COUNTER).name)
	_check(deck.slot_of(recover).kind == BattleHudDeck.Kind.EXERT and deck.slot_of(recover).cost == 2 and deck.slot_of(recover).pay == 1 and deck.slot_of(recover).price == "2拍", "a 运功: what it takes in all on its tile, what it is paid with previewed: %s" % deck.slot_of(recover).price)
	_check(deck.exert_button != null and deck.yield_button != null and deck.hold_button == null and deck.enforce_button == null and deck.cancel_button == null, "运功 and 收势 as medals; no 按刀 for a school that holds nothing, no 加力 beside the stances, nothing planned to cancel")
	_check(deck.manual_button != null and deck.speed_button != null and deck.log_button != null and deck.more_button != null, "全自动, 速度, 战斗记录 round 「战」, and 「…」")
	# 「战」 stands only where 连战 may play the fight.
	_check(deck.mode_button == null and deck.strategy_button == null and not deck.slot_of(BattleHudDeck.FLOW_ID).shown and deck.flow_button.disabled, "no 连战 in this fight: no 「战」, no preference")
	flow.available = true
	deck.present(p, flow)
	_check(deck.mode_button != null and deck.strategy_button != null and deck.holds_button == null, "连战 offered: its mode and preference stand round 「战」 (蓄势 only for a school that holds)")
	deck.set_flow("开战", true)
	_check(deck.slot_of(BattleHudDeck.FLOW_ID).shown and not deck.flow_button.disabled and deck.flow_button.tooltip_text == "开战", "「战」 says what it does now")
	deck.flow_button.pressed.emit()
	deck.strategy_button.pressed.emit()
	_check(heard["flow"].size() == 1 and heard["strategy"] == [(clampi(flow.strategy, 0, 2) + 1) % 3], "a press on 「战」 and on the preference (the next one): %s" % [heard["strategy"]])
	deck.set_flow("")
	_check(deck.slot_of(BattleHudDeck.FLOW_ID).shown and deck.slot_of(BattleHudDeck.FLOW_ID).off and deck.flow_button.disabled, "nothing to press now (a choice of life and death waits): 「战」 stays, dimmed")
	flow.manual = true
	deck.present(p, flow)
	_check(deck.strategy_button == null and deck.mode_button != null, "逐拍手动: no preference to choose")
	flow.manual = false
	flow.available = false
	deck.present(p, flow)
	_check(deck.slot_of(BattleHudDeck.FLOW_ID).shown and deck.flow_button.disabled and deck.mode_button != null and deck.mode_button.disabled and deck.strategy_button.disabled and not deck.speed_button.disabled, "连战 away for a moment (one held for the player's choice): 「战」 and its medals keep their places, dimmed")
	flow.available = true
	deck.present(p, flow)
	# The moves: a press, a number key.
	deck.move_buttons[_move(0)].pressed.emit()
	_check(heard["move"] == [_move(0)], "a move's tile pressed")
	_check(deck.press_number(2) and heard["move"] == [_move(0), _move(2)], "key 2: the second tile as the row reads")
	_check(not deck.press_number(0) and not deck.press_number(9), "no ninth key, no zeroth")
	p.locked_moves = {_move(0): "够不着"}
	p.unaffordable_moves = {_move(1): "手不够"}
	deck.present(p, flow)
	_check(deck.move_buttons[_move(0)].disabled and deck.slot_of(_move(0)).off and deck.slot_of(_move(0)).why == "够不着", "a move the school locks: dimmed, with why")
	_check(deck.move_buttons[_move(1)].disabled and deck.slot_of(_move(1)).why == "手不够", "a move the beats cannot pay: dimmed, with why")
	_check(not deck.press_number(1) and heard["move"].size() == 2, "its key presses nothing")
	p.locked_moves = {}
	p.unaffordable_moves = {}
	p.waiting = false
	deck.present(p, flow)
	_check(deck.move_buttons[_move(2)].disabled and not deck.press_number(2), "the fight not waiting for the player: no move to press")
	p.waiting = true
	p.chosen_action_id = _move(2)
	deck.present(p, flow)
	_check(deck.slot_of(_move(2)).lit and not deck.slot_of(_move(0)).lit, "the move chosen for the beat is the one lit")
	# Pointing: a tile says itself, a medal has its hover.
	deck.move_buttons[_move(3)].mouse_entered.emit()
	_check(deck.pointed_slot() == deck.slot_of(_move(3)) and deck.pointing(), "a pointed tile is the one named, a question to the fight while it waits")
	deck.yield_button.mouse_entered.emit()
	_check(deck.pointed_slot() == null, "a medal is not: its hover says it")
	deck.focus_quietly(deck.move_buttons[_move(0)])
	_check(deck.pointed_slot() == null and deck.move_buttons[_move(0)].has_focus(), "the battle's own focus points at nothing")
	deck.move_buttons[_move(3)].mouse_entered.emit()
	deck.move_buttons[_move(3)].pressed.emit()
	_check(deck.pointed_slot() == null, "a pressed tile is pointed at no longer")
	# A 绝招: at a press, or after its question.
	deck.action_buttons[COUNTER].pressed.emit()
	_check(heard["action"] == [COUNTER] and not deck.is_asking(), "a 绝招 with nothing to ask runs at a press")
	deck.confirm_text = func(id: StringName) -> PackedStringArray: return PackedStringArray(["真的要这样吗？", "就这样"]) if id in [COUNTER, FLEE] else PackedStringArray()
	deck.present(p, flow)
	deck.action_buttons[COUNTER].pressed.emit()
	_check(deck.is_asking() and heard["action"].size() == 1 and deck.prompt.message.text == "真的要这样吗？" and deck.prompt.confirm_button.text == "就这样", "one that asks first: the question, nothing run yet")
	var up: float = deck.tile_rect(_move(0)).position.y
	for frame: int in 30:
		deck.tick(1.0 + frame * 0.016, 0.016)
	_check(not deck.move_buttons[_move(0)].visible and deck.tile_rect(_move(0)).position.y > up + 40.0 and not deck.press_number(3), "the tiles go down under the question and take no press")
	deck.prompt.cancel()
	_check(not deck.is_asking() and heard["action"].size() == 1, "取消: nothing runs")
	deck.choose_action(COUNTER)
	deck.prompt.confirm_button.pressed.emit()
	_check(not deck.is_asking() and heard["action"] == [COUNTER, COUNTER], "answered yes: it runs")
	for frame: int in 30:
		deck.tick(2.0 + frame * 0.016, 0.016)
	_check(deck.move_buttons[_move(0)].visible and is_equal_approx(deck.tile_rect(_move(0)).position.y, up), "and the tiles are back")
	# 运功: a fan of small tiles from its medal.
	_check(not deck.action_buttons[recover].visible and not deck.menu_open(), "the 运功 are away till the fan opens")
	deck.exert_button.pressed.emit()
	deck.tick(3.0, 0.016)
	_check(deck.menu_open() and deck.action_buttons[recover].visible and deck.action_buttons[refresh].visible and deck.slot_of(BattleHudDeck.EXERT_ID).lit, "the medal opens the fan")
	_check(deck.action_buttons[refresh].disabled and deck.slot_of(refresh).why == "内力不够", "one that cannot run now is dimmed, with why")
	deck.action_buttons[refresh].pressed.emit()
	_check(heard["action"].size() == 2 and deck.menu_open(), "and pressing it does nothing")
	deck.action_buttons[recover].pressed.emit()
	deck.tick(3.1, 0.016)
	_check(heard["action"] == [COUNTER, COUNTER, recover] and not deck.menu_open() and not deck.action_buttons[recover].visible, "a 运功 pressed runs and shuts the fan")
	deck.exert_button.pressed.emit()
	_check(deck.close_menus() and not deck.menu_open() and not deck.close_menus(), "the back key shuts an open fan, once")
	# The stances, 收势, 全自动.
	deck.stance_buttons[CombatStance.Value.GUARD].pressed.emit()
	_check(heard["stance"] == [CombatStance.Value.GUARD] and deck.slot_of(&"@stance%d" % CombatStance.Value.ATTACK).lit and not deck.slot_of(&"@stance%d" % CombatStance.Value.GUARD).lit, "a stance's medal asks for it; the one held is lit")
	_check(deck.slot_of(&"@stance%d" % CombatStance.Value.GUARD).badge == str(rules.cost_of_action(CombatBeatRules.COST_STANCE)) and deck.slot_of(&"@stance%d" % CombatStance.Value.ATTACK).badge.is_empty(), "changing costs its beat, the one held nothing")
	deck.yield_button.pressed.emit()
	deck.manual_button.pressed.emit()
	_check(heard["yield"].size() == 1 and heard["manual"] == [false], "收势; 全自动 turns the fight the other way from how it stands")
	# 「…」: 逃跑 and 投降 as words.
	deck.more_button.pressed.emit()
	deck.tick(4.0, 0.016)
	_check(deck.menu_open() and deck.action_buttons[FLEE] is BattleHudDeck.Word and deck.action_buttons[FLEE].text == "逃跑" and deck.action_buttons[SURRENDER].text == "投降", "behind 「…」: %s / %s" % [deck.action_buttons[FLEE].text, deck.action_buttons[SURRENDER].text])
	_check(deck.action_buttons[FLEE].tooltip_text.is_empty() and deck.action_buttons[SURRENDER].tooltip_text.is_empty(), "no hover of their own: a press asks, and the question says what they do")
	deck.action_buttons[FLEE].pressed.emit()
	_check(deck.is_asking() and not deck.menu_open() and not heard["action"].has(FLEE), "逃跑 asks before it goes")
	deck.prompt.confirm_button.pressed.emit()
	_check(heard["action"].back() == FLEE, "and goes on a yes")
	deck.more_button.pressed.emit()
	deck.action_buttons[SURRENDER].pressed.emit()
	_check(heard["action"].back() == SURRENDER and not deck.is_asking(), "one with nothing to ask runs at a press")
	# The keys' and the pad's way.
	var row: Array[Button] = [deck.action_buttons[COUNTER], deck.stance_buttons[CombatStance.Value.ATTACK], deck.move_buttons[_move(0)]]
	_check(_right_of(row[0]) == row[1] and _right_of(row[1]) == row[2] and _right_of(row[2]) == deck.move_buttons[_move(2)] and _left_of(row[0]) == row[0], "right along the row: the 绝招, the stance, the moves; its left end stops")
	_check(_right_of(deck.move_buttons[_move(5)]) == deck.exert_button and _right_of(deck.exert_button) == deck.yield_button and _right_of(deck.yield_button) == deck.flow_button and _right_of(deck.flow_button) == deck.more_button and _right_of(deck.more_button) == deck.more_button, "… the orders, 「战」, 「…」; its right end stops")
	_check(_up_of(deck.exert_button) == deck.exert_button and _up_of(deck.more_button) == deck.more_button, "no way up into a fan or a list that is shut")
	deck.exert_button.pressed.emit()
	_check(deck.action_buttons[recover].visible and deck.action_buttons[recover].has_focus() and _up_of(deck.exert_button) == deck.action_buttons[recover] and _down_of(deck.action_buttons[refresh]) == deck.exert_button, "the fan open: its tiles are shown in the same instant and take the focus; up from 运功 into it, down from it to 运功")
	var moved: int = heard["move"].size()
	deck.move_buttons[_move(2)].pressed.emit()
	_check(heard["move"].size() == moved + 1 and not deck.menu_open() and not deck.action_buttons[recover].visible, "a move pressed with the fan open: the move goes, the fan shuts")
	_check(_up_of(deck.flow_button) is BattleHudDeck.Hit and _up_of(deck.flow_button) != deck.flow_button and _down_of(deck.speed_button) == deck.flow_button, "up from 「战」 to the medals round it, down from them to it")
	_check(deck.prompt.cancel_action == &"battle_back", "the question's 取消 shows the battle's back key (Esc is the pause here)")
	_check(_up_of(deck.move_buttons[_move(0)]) == deck.move_buttons[_move(0)], "nothing over the moves: up stays")
	var over := Button.new()
	tree.root.add_child(over)
	deck.wire_above(over)
	_check(_up_of(deck.move_buttons[_move(0)]) == over and _up_of(deck.move_buttons[_move(5)]) == over, "wire_above(): up from every move to what stands over them")
	deck.wire_above(null)
	_check(_up_of(deck.move_buttons[_move(0)]) == deck.move_buttons[_move(0)], "and back")
	# The mode's word over it all: up from what has nothing over it, and never past what has.
	deck.wire_over(over)
	_check([deck.move_buttons[_move(0)], deck.stance_buttons[CombatStance.Value.ATTACK], deck.yield_button, deck.exert_button, deck.more_button, deck.log_button, deck.speed_button, deck.action_buttons[COUNTER]].all(func(button: Button) -> bool: return _up_of(button) == over), "wire_over(): up from the moves, the stance, the 绝招, the orders and the small medals to what stands over the deck")
	_check(_up_of(deck.flow_button) != over and _up_of(deck.flow_button) != deck.flow_button, "「战」 has its small medals first")
	var choice := Button.new()
	tree.root.add_child(choice)
	deck.wire_above(choice)
	_check(_up_of(deck.move_buttons[_move(0)]) == choice and _up_of(deck.yield_button) == over, "放过 stands between the moves and it")
	deck.wire_above(null)
	choice.free()
	deck.more_button.grab_focus()
	_check(deck.way_back() == deck.more_button, "the way back is where the keys were")
	deck.wire_over(null)
	_check(_up_of(deck.more_button) == deck.more_button, "gone: up stays")
	over.free()
	# A new fight: the fan, the list and a question of the last one do not stand in it.
	deck.exert_button.pressed.emit()
	var next: BattlePresentationProjection = _fight()
	next._encounter_id = &"next"
	_check(deck.menu_open(), "(the fan is open when the next fight comes)")
	deck.present(next, flow)
	_check(not deck.menu_open() and not deck.action_buttons[recover].visible and _up_of(deck.exert_button) == deck.exert_button, "a new fight: the fan left open in the last is shut")
	deck.more_button.pressed.emit()
	deck.action_buttons[FLEE].pressed.emit()
	var ran: int = heard["action"].size()
	_check(deck.is_asking(), "(and a question stands when the one after comes)")
	next = _fight()
	next._encounter_id = &"after"
	deck.present(next, flow)
	_check(not deck.is_asking() and not deck.menu_open() and heard["action"].size() == ran, "a new fight: the last one's question is dropped, nothing runs")
	# A fight without 「战」 (连战 is not offered): the small medals stand in the row themselves.
	var lesson: BattlePresentationProjection = _fight()
	lesson._encounter_id = &"lesson"
	deck.present(lesson, null)
	_check(not deck.slot_of(BattleHudDeck.FLOW_ID).shown and deck.mode_button == null and not deck.flow_button.visible, "no 连战 in this fight: no 「战」")
	_check(_right_of(deck.yield_button) == deck.manual_button and _right_of(deck.manual_button) == deck.speed_button and _right_of(deck.speed_button) == deck.log_button and _right_of(deck.log_button) == deck.more_button and _left_of(deck.more_button) == deck.log_button and _left_of(deck.manual_button) == deck.yield_button, "then 全自动, 速度 and 战斗记录 are reached along the row, between the orders and 「…」")
	deck.present(next, flow)
	# Why 连战 stopped: a slip only for a stop that is about something.
	var told := BattleFlowReason.new()
	deck.set_reason(told)
	_check(not deck._slip.visible, "a plain wait: no slip beside 「战」")
	told.about = true
	told.stamp = "危机"
	told.note = "店小二 · 重招"
	deck.set_reason(told)
	_check(deck._slip.visible and deck._slip.tooltip_text == "危机\n店小二 · 重招", "a stop about something: its slip, the sentence on its hover")
	_check(deck._slip.disabled and deck._slip.focus_mode == Control.FOCUS_NONE and _left_of(deck.flow_button) != deck._slip, "about the one aimed at already: it only says why, the keys pass it by")
	# 连战 stopped for another than the one aimed at: a press on the slip makes them the target.
	var aimed: Array[StringName] = []
	deck.target_requested.connect(func(id: StringName) -> void: aimed.append(id))
	var before: Node = _left_of(deck.flow_button)
	deck.set_reason(told, &"n2", "山贼 二")
	_check(deck._slip.tooltip_text == "危机\n店小二 · 重招\n" + BattleWords.pick_line("山贼 二") and not deck._slip.disabled and deck._slip.mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND, "about another: its hover says a press makes them the target: " + deck._slip.tooltip_text.replace("\n", " | "))
	_check(_left_of(deck.flow_button) == deck._slip and _right_of(deck._slip) == deck.flow_button and _left_of(deck._slip) == before and _right_of(before) == deck._slip, "and the keys' way leads over it, before 「战」")
	deck._slip.pressed.emit()
	_check(aimed == ([&"n2"] as Array[StringName]), "pressed: that one is asked for: %s" % [aimed])
	deck._slip.grab_focus()
	deck.set_reason(told)
	_check(not deck._slip.has_focus() and deck._slip.disabled and _left_of(deck.flow_button) == before, "aimed at now: nothing more to press, the keys' place is free again")
	deck.set_reason(told, &"n2", "山贼 二")
	# Up from the slip to what stands over the deck, and back to it.
	deck._slip.grab_focus()
	_check(deck.way_back() == deck._slip, "the way back is the slip when the keys left it")
	# A question stands: no way to the slip, as to the tiles, so the keys cannot stray to it.
	deck.choose_action(FLEE)
	deck.set_reason(told, &"n2", "山贼 二")
	_check(deck.is_asking() and not deck._slip.visible and deck._slip.focus_mode == Control.FOCUS_NONE and deck._slip.disabled, "a question stands: no slip to stray to or to press")
	deck.prompt.cancel_button.pressed.emit()
	deck.set_reason(told, &"n2", "山贼 二")
	_check(not deck.is_asking() and deck._slip.visible and not deck._slip.disabled, "answered: it is back")
	deck.set_reason(null, &"n2", "山贼 二")
	_check(not deck._slip.visible and deck._slip.disabled and _left_of(deck.flow_button) == before, "no reason, no slip and nothing to press")
	deck.free()


## 丙「绝招自成一方」: three a line, the last line at the foot; 按刀 and 加力 where they are offered.
func _deck_blocks(tree: SceneTree) -> void:
	var deck := BattleHudDeck.new()
	deck.catalog = BattleActionPresentationCatalog.new()
	tree.root.add_child(deck)
	var heard: Array[int] = []
	deck.enforce_requested.connect(func(points: int) -> void: heard.append(points))
	var specials: Array[StringName] = [&"perform.counterattack", &"perform.swordjab", &"perform.fakefault", &"perform.hasten"]
	var p: BattlePresentationProjection = _fight(33, specials)
	p.stances_offered = false
	p.hold_offered = true
	deck.present(p, CombatBattleFlow.new())
	var first: BattleHudDeck.Slot = deck.slot_of(specials[0])
	var fourth: BattleHudDeck.Slot = deck.slot_of(specials[3])
	_check(is_equal_approx(first.at.y, deck.slot_of(specials[2]).at.y) and first.at.x < deck.slot_of(specials[1]).at.x and deck.slot_of(specials[1]).at.x < deck.slot_of(specials[2]).at.x, "three 绝招 a line")
	_check(is_equal_approx(fourth.at.x, first.at.x) and fourth.at.y > first.at.y and is_equal_approx(fourth.at.y, BattleHudDeck.FOOT_Y), "the fourth starts the line at the foot, under the first")
	_check(_down_of(deck.action_buttons[specials[0]]) == deck.action_buttons[specials[3]] and _up_of(deck.action_buttons[specials[3]]) == deck.action_buttons[specials[0]] and _right_of(deck.action_buttons[specials[3]]) == deck.move_buttons[_move(0)], "up and down within the block; the foot's line joins the row")
	_check(deck.stance_buttons.is_empty() and deck.hold_button != null and deck.enforce_button != null, "no stances offered: 加力 is a medal; a school that holds has 按刀")
	deck.enforce_button.pressed.emit()
	_check(heard == [9], "加力 from none: the next step of the 33 the force allows, a quarter: %s" % [heard])
	p.hold_reason = "这一回合已经按过了"
	deck.present(p, CombatBattleFlow.new())
	_check(deck.hold_button.disabled and deck.hold_button.tooltip_text.contains("这一回合已经按过了"), "按刀 that cannot be pressed now says why")
	# Four orders: the fourth (加力 here) stands over 运功, and the fan is reached from it.
	var fan_first: Button = deck.action_buttons[CombatExertTacticalPolicy.action_id_for(&"recover")]
	_check(_up_of(deck.exert_button) == deck.enforce_button and _down_of(deck.enforce_button) == deck.exert_button and _up_of(deck.enforce_button) == deck.enforce_button, "a fourth order stands over 运功: up to it, and no further while the fan is shut")
	deck.exert_button.pressed.emit()
	_check(deck.menu_open() and fan_first.has_focus() and _up_of(deck.enforce_button) == fan_first and _up_of(deck.exert_button) == deck.enforce_button and _down_of(fan_first) == deck.exert_button, "the fan open: up from the medal that tops 运功's column into it")
	_check(deck.close_menus() and deck.exert_button.has_focus() and _up_of(deck.enforce_button) == deck.enforce_button, "the back key shuts it: the keys' place goes back to 运功, the way up is gone")
	# The number keys stop at eight, and at the hand's end: each limit by itself.
	var pressed: Array[StringName] = []
	deck.move_requested.connect(func(id: StringName) -> void: pressed.append(id))
	var nine: BattlePresentationProjection = _fight()
	nine.moves.append(CombatActionDefinition.new(_move(8), 0, 0, &"刺伤", &"m8", "$N使一招「第九式」", "", &"", FEINT, "第九式", GROUPS[0]))
	nine.move_costs[_move(8)] = 1
	deck.present(nine, CombatBattleFlow.new())
	_check(deck.move_order().size() == 9 and deck.move_order()[8] == _move(8) and deck.slot_of(_move(8)).number.is_empty(), "nine moves: the ninth tile has no key's number")
	_check(not deck.press_number(9) and pressed.is_empty() and deck.press_number(8) and pressed == ([deck.move_order()[7]] as Array[StringName]), "no ninth key though there is a ninth tile; the eighth presses the eighth")
	var three: BattlePresentationProjection = _fight()
	three.moves = three.moves.slice(0, 3)
	deck.present(three, CombatBattleFlow.new())
	pressed.clear()
	_check(deck.move_order().size() == 3 and not deck.press_number(4) and pressed.is_empty() and deck.press_number(3) and pressed.size() == 1, "three moves: no fourth key; the third presses the third")
	deck.free()


## The pointer itself, through the window: a tile pointed at rises and is still under a pointer
## that follows it up, and a press there is its press; nothing answers there while no tile is
## raised; another's own place stays that one's, under the raised tile's edge too.
func _pointer(tree: SceneTree) -> void:
	var deck := BattleHudDeck.new()
	deck.catalog = BattleActionPresentationCatalog.new()
	tree.root.add_child(deck)
	var specials: Array[StringName] = [&"perform.counterattack", &"perform.swordjab", &"perform.fakefault", &"perform.hasten"]
	deck.present(_fight(-1, specials), CombatBattleFlow.new())
	var pressed: Array[StringName] = []
	deck.move_requested.connect(func(id: StringName) -> void: pressed.append(id))
	var order: Array[StringName] = deck.move_order()
	var second: BattleHudDeck.Slot = deck.slot_of(order[1])
	await _settle(tree, deck)
	var place: Rect2 = second.hit.get_global_rect()
	var above := Vector2(place.get_center().x, place.position.y - 18.0)
	_check(not place.has_point(above) and deck.raised_box(second).has_point(above), "a point over the tile's place, on the tile once it is raised: %s, %s, %s" % [above, place, deck.raised_box(second)])
	await _point_at(tree, deck, above)
	_check(deck.pointed_slot() == null, "no tile raised: nothing answers over the row")
	await _click_at(tree, deck, above)
	_check(pressed.is_empty(), "and a press there orders nothing")
	await _point_at(tree, deck, place.get_center())
	_check(deck.pointed_slot() == second and second.lift > 0.95 and second.hit.get_global_rect() == place, "pointed at, the tile rises; its button keeps its place")
	await _point_at(tree, deck, above)
	_check(deck.pointed_slot() == second, "the pointer follows it up: still the one pointed at")
	await _click_at(tree, deck, above)
	_check(pressed == ([order[1]] as Array[StringName]), "a press on the raised tile is its press: %s" % [pressed])
	await _point_at(tree, deck, Vector2(above.x, deck.raised_box(second).position.y - 6.0))
	_check(deck.pointed_slot() == null, "off its top: let go")
	# The raised tile is wider than its place: the next one's own place is still the next one's.
	var first: BattleHudDeck.Slot = deck.slot_of(order[0])
	var beside: Rect2 = deck.raised_box(second).intersection(first.hit.get_global_rect())
	_check(beside.size.x > 2.0 and beside.size.y > 2.0, "the raised tile's edge lies over its neighbour's place: %s" % beside)
	await _point_at(tree, deck, place.get_center())
	await _point_at(tree, deck, beside.get_center())
	_check(deck.pointed_slot() == first, "there the neighbour is pointed at")
	# Two lines of 绝招: the lower tile rises over the foot of the one above it.
	var upper: BattleHudDeck.Slot = deck.slot_of(specials[0])
	var lower: BattleHudDeck.Slot = deck.slot_of(specials[3])
	var under: Rect2 = deck.raised_box(lower).intersection(upper.hit.get_global_rect())
	_check(under.size.y > 2.0, "the lower 绝招 rises over the upper one's foot: %s" % under)
	await _point_at(tree, deck, lower.hit.get_global_rect().get_center())
	_check(deck.pointed_slot() == lower, "the lower 绝招 pointed at")
	await _point_at(tree, deck, under.get_center())
	_check(deck.pointed_slot() == upper, "on the upper one's foot it is the upper one's turn")
	await _point_at(tree, deck, Vector2(640.0, 300.0))
	deck.free()


## The pointer moved to `at` as the window hears it, and the deck's next moments.
func _point_at(tree: SceneTree, deck: BattleHudDeck, at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	tree.root.push_input(motion, true)
	await _settle(tree, deck)


func _click_at(tree: SceneTree, deck: BattleHudDeck, at: Vector2) -> void:
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.position = at
		click.global_position = at
		click.button_index = MOUSE_BUTTON_LEFT
		click.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		click.pressed = down
		tree.root.push_input(click, true)
	await _settle(tree, deck)


## A frame of the window's, then half a second of the deck's own.
func _settle(tree: SceneTree, deck: BattleHudDeck) -> void:
	await tree.process_frame
	for step: int in 10:
		deck.tick(deck.now + 0.05, 0.05)


## The plate's beats: the round's record, a press held before the record has it, the 气 that
## waits for its blow to land.
func _plate(tree: SceneTree) -> void:
	var plate := BattleHudPlate.new()
	tree.root.add_child(plate)
	# A stroke's cut is made once and kept (a plate asks for the same ones frame after frame).
	var stroke: BattleHudPaint.Stroke = plate.stroke_of("kept", 200.0, 22.0, 12.0, 1)
	var red := Color(0.8, 0.2, 0.1)
	var cut: Array = stroke.made(0.0, 120.0, red)
	_check(not (cut[0] as PackedInt32Array).is_empty() and is_same(stroke.made(0.0, 120.0, red), cut), "the same stroke asked for again is the cut kept")
	var shorter: Array = stroke.made(0.0, 90.0, red)
	_check(not is_same(shorter, cut) and shorter[1] != cut[1] and not is_same(stroke.made(0.0, 120.0, Color(0.2, 0.5, 0.9)), cut) and not is_same(stroke.made(0.0, 120.0, red, true), cut) and not is_same(stroke.made(30.0, 120.0, red), cut), "another length, ink, hand or start: another cut")
	var other := BattleHudPlate.new()
	var again: Array = other.stroke_of("kept", 200.0, 22.0, 12.0, 1).made(0.0, 120.0, red)
	_check(again[0] == cut[0] and again[1] == cut[1] and again[2] == cut[2], "and the kept cut is what would be made afresh")
	other.free()
	for step: int in 3 * BattleHudPaint.Stroke.KEPT:
		stroke.made(0.0, 20.0 + step, red)
		stroke.made(0.0, 120.0, red)
	_check(stroke._kept.size() <= BattleHudPaint.Stroke.KEPT and is_same(stroke.made(0.0, 120.0, red), cut), "a length that changes every frame leaves no heap behind; the one still asked for stays: %d kept" % stroke._kept.size())
	var rules: CombatBeatRules = GameContent.catalog().pacing().beat_rules()
	var me: BattleParticipantProjection = _one(&"p", "雪工", false)
	var beats := CombatRoundBeats.new(&"p", 2)
	plate.present(me, null, beats, rules)
	var free: StringName = BattleHudPlate.FREE
	_check(plate.record_slots() == ([free, free] as Array[StringName]) and plate.pending_count() == 0, "two beats, both free")
	_check(plate.hold(QUICK, 1, 0.5) == ([0, 1] as Array[int]) and plate.shown_slots() == ([QUICK, free] as Array[StringName]) and plate.record_slots()[0] == free and plate.pending_count() == 1, "a press takes the first free beat at once, before the record has it")
	_check(plate.hold(HEAVY, 2, 0.5) == ([1, 1] as Array[int]) and plate.shown_slots() == ([QUICK, HEAVY] as Array[StringName]), "a move dearer than what is left takes the rest")
	_check(plate.hold(QUICK, 1, 0.5).is_empty(), "no free beat: nothing to hold")
	beats.spend(QUICK, 1)
	plate.present(me, null, beats, rules)
	_check(plate.pending_count() == 1 and plate.shown_slots() == ([QUICK, HEAVY] as Array[StringName]), "the record has the first: its hold goes, the second waits")
	plate.tick(BattleHudPlate.PENDING_SECONDS + 0.5, BattleHudPlate.PENDING_SECONDS + 0.5)
	_check(plate.pending_count() == 0 and plate.shown_slots() == ([QUICK, free] as Array[StringName]), "a press the record never shows is given up after a moment")
	plate.hold(GUARD, 1, 0.5)
	var next := CombatRoundBeats.new(&"p", 2)
	plate.present(me, null, next, rules, beats)
	_check(plate.pending_count() == 0 and plate.record_slots() == ([free, free] as Array[StringName]), "a new round: nothing held over")
	next.spend(HEAVY, 2)
	plate.present(me, null, next, rules, beats)
	_check(plate.record_slots() == ([HEAVY, HEAVY] as Array[StringName]) and BattleHudPlate.spent_count(plate.record_slots()) == 2, "a 重 fills two beats")
	var third := CombatRoundBeats.new(&"p", 2)
	third.spend(QUICK, 1)
	third.yield_rest()
	third.earn(CombatSchoolSkeleton.EARN_OPPONENT_MISSED, 1)
	plate.present(me, null, third, rules, next)
	_check(plate.record_slots() == ([QUICK, BattleHudPlate.YIELDED, free] as Array[StringName]), "收势 strikes the rest through; a beat won after it is free: %s" % [plate.record_slots()])
	# The 气 falls when its blow lands on the screen, a moment later at most.
	var hurt: BattleParticipantProjection = _one(&"p", "雪工", false, 50)
	plate.tick(10.0, 0.016)
	plate.present(hurt, null, third, rules, next)
	plate.tick(10.1, 0.016)
	_check(plate.owes() and is_equal_approx(plate._shown, 80.0), "a wound waits for its blow: the bar still shows 80")
	plate.struck()
	_check(not plate.owes() and is_equal_approx(plate._shown, 50.0) and plate._lagged > 50.0, "the blow lands: the bar falls, what it took stays white a moment")
	plate.tick(12.0, 1.0)
	plate.tick(13.0, 1.0)
	_check(is_equal_approx(plate._lagged, 50.0), "and drains")
	var worse: BattleParticipantProjection = _one(&"p", "雪工", false, 20)
	plate.present(worse, null, third, rules, next)
	plate.tick(14.0, 0.016)
	plate.tick(15.0, 1.0)
	_check(not plate.owes() and is_equal_approx(plate._shown, 20.0), "a blow that never shows: the bar falls by itself")
	# 打斗动作: with the blow still to come it waits, however long the exchange before it takes.
	plate.present(_one(&"p", "雪工", false, 12), null, third, rules, next)
	plate.blow_due = true
	plate.tick(16.0, 0.016)
	plate.tick(18.0, 0.016)
	_check(plate.owes() and is_equal_approx(plate._shown, 20.0), "its blow still on its way: the bar waits for it")
	plate.blow_due = false
	plate.tick(18.5, 0.016)
	_check(plate.owes(), "that one gone by: a moment more")
	plate.tick(19.0, 0.016)
	_check(is_equal_approx(plate._shown, 12.0), "and then by itself")
	plate.present(worse, null, third, rules, next)
	plate.tick(20.0, 0.016)
	# What each part says when pointed at.
	_check(plate._tips[&"bars"].tooltip_text.begins_with("气 20") and plate._tips[&"bars"].tooltip_text.contains("内力 40/60") and not plate._tips[&"forecast"].visible, "the player's bars tell their numbers; no forecast on the player's plate: " + plate._tips[&"bars"].tooltip_text.get_slice("\n", 0))
	var theirs := BattleHudPlate.new()
	theirs.right = true
	tree.root.add_child(theirs)
	var foe: BattleParticipantProjection = _one(&"n", "店小二", true)
	foe.strength = CombatForecast.Verdict.FAVOURED
	foe.strength_line = "占优：你比他强一些。"
	theirs.present(foe, null, CombatRoundBeats.new(&"n", 2), rules)
	_check(theirs._tips[&"forecast"].visible and theirs._tips[&"forecast"].tooltip_text == "占优：你比他强一些。" and not theirs._tips[&"bars"].tooltip_text.contains("内力"), "the other's plate: the forecast's seal by the name, only 气 told")
	_check(is_equal_approx(theirs.beat_at(0).x, BattleHudPaint.CANVAS.x - plate.beat_at(0).x), "the other's plate is the player's, mirrored")
	plate.free()
	theirs.free()


## Why 连战 stopped (BattleFlowReason): one reading for the old bar and the new slip.
func _reasons(tree: SceneTree) -> void:
	var p: BattlePresentationProjection = _fight()
	var flow := CombatBattleFlow.new()
	flow.available = true
	flow.actor_id = &"n"
	flow.victim_id = &"p"
	flow.running = true
	var told: BattleFlowReason = BattleFlowReason.of(p, flow)
	_check(told.key == BattleFlowReason.RUNNING and told.stamp == "交锋" and not told.about and not told.alarm, "连战 playing: 交锋, about nothing")
	flow.running = false
	told = BattleFlowReason.of(p, flow)
	_check(told.key == BattleFlowReason.SETTLING and told.note == "等这一招落定。" and not told.about, "neither running nor waiting: the blow settles")
	flow.waiting = true
	told = BattleFlowReason.of(p, flow)
	_check(told.key == BattleFlowReason.WAITING and told.stamp == "候招" and not told.about, "a plain wait: 候招")
	# [reason, stamp, alarm]
	for row: Array in [[&"heavy", "危机", true], [&"special", "危机", true], [&"earned", "得拍", false], [&"full", "蓄满", false], [&"low", "危急", true], [&"exposed", "破绽", false], [&"target", "换敌", false], [&"school", "追招", false], [&"held", "受制", true]]:
		flow.reason = row[0]
		told = BattleFlowReason.of(p, flow)
		_check(told.who_id == (&"n" if row[0] in [&"heavy", &"special", &"exposed"] else &""), "%s: about whom: '%s'" % [row[0], told.who_id])
		_check(told.key == row[0] and told.stamp == row[1] and told.alarm == row[2] and told.about and not told.note.is_empty(), "%s: %s, about something%s: %s | %s" % [row[0], row[1], ", an alarm" if row[2] else "", told.stamp, told.note])
	flow.reason = &"heavy"
	_check(BattleFlowReason.of(p, flow).note == "店小二 · 重招 → 雪工", "a heavy move coming: who, what, at whom: " + BattleFlowReason.of(p, flow).note)
	p.participant(&"n").telegraph = "「封」字诀"
	flow.reason = &"special"
	_check(BattleFlowReason.of(p, flow).note == "店小二 · 「封」字诀 → 雪工", "a 绝招 coming is named: " + BattleFlowReason.of(p, flow).note)
	flow.reason = &"opening"
	told = BattleFlowReason.of(p, flow)
	_check(told.stamp == "起势" and not told.about, "the opening: 起势, a plain hint")
	flow.reason = &"blocked"
	told = BattleFlowReason.of(p, flow)
	_check(told.stamp == "候招" and told.about and told.note == "没有可用的普通招式。", "no move to give: said")
	flow.reason = &""
	flow.reminder = COUNTER
	told = BattleFlowReason.of(p, flow)
	_check(told.key == BattleFlowReason.ART and told.stamp == "绝学" and told.about and not told.art.is_empty() and told.note == "%s可用" % told.art, "an art ready and nothing else to say: 绝学, its name: " + told.note)
	flow.reason = &"earned"
	told = BattleFlowReason.of(p, flow)
	_check(told.key == &"earned" and told.stamp == "得拍" and told.note.ends_with(" · %s可用" % BattleActionPresentationCatalog.art_name(COUNTER)) and told.art.is_empty(), "with a stop of its own the art follows its sentence: " + told.note)
	flow.reminder = &""
	flow.manual = true
	flow.reason = &"choose"
	_check(BattleFlowReason.of(p, flow).note == "逐拍手动", "逐拍手动 says so")
	flow.manual = false
	flow.takeover = true
	told = BattleFlowReason.of(p, flow)
	_check(told.key == &"takeover" and told.stamp == "接管", "taken back in the middle of a blow: 接管")
	# The deck shows what this says: a slip by 「战」 for a stop that is about something.
	var deck := BattleHudDeck.new()
	deck.catalog = BattleActionPresentationCatalog.new()
	tree.root.add_child(deck)
	flow.takeover = false
	for reason: StringName in [&"heavy", &"earned", &"low", &"opening", &""]:
		flow.reason = reason
		told = BattleFlowReason.of(p, flow)
		deck.present(p, flow)
		deck.set_reason(told)
		_check(deck._slip.visible == told.about and deck._slip.tooltip_text == ("%s\n%s" % [told.stamp, told.note] if told.about else ""), "the deck's slip reads the same for '%s': %s" % [reason, deck._slip.tooltip_text])
	deck.free()

## The whole interface from a projection: who is on the two plates, the 起手印, a stop's marks,
## a pressed tile's flight, the report's line, the slip of a pointed move, 了结 / 放过.
func _hud(tree: SceneTree) -> void:
	var hud := BattleHud.new()
	hud.deck.catalog = BattleActionPresentationCatalog.new()
	tree.root.add_child(hud)
	await tree.process_frame
	var heard: Array = []
	hud.finish_requested.connect(func(id: StringName) -> void: heard.append([&"finish", id]))
	hud.spare_requested.connect(func(id: StringName) -> void: heard.append([&"spare", id]))
	# The parts on any window: the plates at the top's corners, the deck at the foot's middle.
	var screen: Vector2 = hud.size
	hud.size = Vector2(2560, 1080)
	hud.layout()
	_check(is_equal_approx(hud.k, 1.0) and hud.mine.position == Vector2.ZERO and hud.theirs.position == Vector2(1280, 0) and hud.deck.position == Vector2(640, 360), "a wide window: full size, the plates in the corners, the deck in the middle: %s %s" % [hud.theirs.position, hud.deck.position])
	hud.size = Vector2(1024, 576)
	hud.layout()
	_check(is_equal_approx(hud.k, 0.8) and hud.theirs.position == Vector2.ZERO and hud.deck.position == Vector2.ZERO and hud.deck.scale == Vector2(0.8, 0.8) and is_equal_approx(hud.under.k, 0.8), "a small one: everything at 0.8 together")
	hud.size = screen
	hud.layout()
	_check(BattleHud.band(false) == Rect2(0.05, 0.1, 0.9, 0.72) and BattleHud.band(true).size.y > BattleHud.band(false).size.y, "the fighters' band: battle_stage.json's, taller while the tiles are sunk")
	var p: BattlePresentationProjection = _fight()
	var flow := CombatBattleFlow.new()
	flow.available = true
	flow.waiting = true
	flow.actor_id = &"n"
	hud.present(p, flow)
	var foe: BattleParticipantProjection = p.participant(&"n")
	_check(hud.foe_id() == &"n" and hud.mine.who.participant_id == &"p" and hud.theirs.who == foe and hud.theirs.right, "the player's plate and the one fought")
	_check(not hud.under.mode_word.is_empty() and hud.under.emblem == &"lethal" and hud.under.round_number == p.round_number, "the mode's word and the round: " + hud.under.mode_word)
	# A 切磋, a guide's 拆招 and a fight to the death each have a stroke of their own, the word clear on it.
	var strokes: Dictionary[StringName, Color] = {}
	for row: Array in [[CombatEncounterMode.Value.LETHAL, &"lethal"], [CombatEncounterMode.Value.SPAR, &"friendly"], [CombatEncounterMode.Value.LESSON, &"lesson"], [CombatEncounterMode.Value.SCRIPTED, &"lethal"]]:
		p._mode = row[0]
		hud.present(p, flow)
		var inks: Array[Color] = BattleHudLayer.emblem_inks(hud.under.emblem)
		strokes[hud.under.emblem] = inks[0]
		_check(hud.under.emblem == row[1] and hud.under.mode_word == TranslationServer.translate(BattleModeLook.of(row[0]).title) and absf(inks[0].get_luminance() - inks[1].get_luminance()) > 0.35, "%s on its own stroke, the word clear on it: %s %s" % [hud.under.mode_word, hud.under.emblem, inks])
	_check(strokes.size() == 3 and strokes[&"lesson"] != strokes[&"friendly"] and strokes[&"lesson"] != strokes[&"lethal"], "three strokes: %s" % strokes)
	p._mode = CombatEncounterMode.Value.LETHAL
	hud.present(p, flow)
	# Every name written on its tile: for a newcomer, and while the key of 按键一览's row is held.
	var tips_shown: bool = NewcomerTips.shown
	var tips_learned: PackedStringArray = NewcomerTips.learned.duplicate()
	NewcomerTips.shown = false
	hud._process(0.016)
	_check(not hud.deck.names_shown, "the tiles as they stand: pictures, no names")
	Input.action_press(BattleHud.NAMES_ACTION)
	hud._process(0.016)
	_check(hud.deck.names_shown, "the key held: every tile's name")
	Input.action_release(BattleHud.NAMES_ACTION)
	hud._process(0.016)
	_check(not hud.deck.names_shown, "let go: away again")
	var alt := InputEventKey.new()
	alt.keycode = KEY_ALT
	alt.pressed = true
	var trigger := InputEventJoypadMotion.new()
	trigger.axis = JOY_AXIS_TRIGGER_LEFT
	trigger.axis_value = 1.0
	var shift := InputEventKey.new()
	shift.keycode = KEY_SHIFT
	shift.pressed = true
	_check(InputMap.event_is_action(alt, BattleHud.NAMES_ACTION) and InputMap.event_is_action(trigger, BattleHud.NAMES_ACTION) and not InputMap.event_is_action(shift, BattleHud.NAMES_ACTION), "the key is the input map's: Alt and the pad's left trigger as shipped")
	NewcomerTips.shown = true
	NewcomerTips.learned = PackedStringArray()
	hud._process(0.016)
	_check(hud.deck.names_shown, "a newcomer who has not been through the tip on moves: the names stand")
	NewcomerTips.learn(&"fight_move")
	hud._process(0.016)
	_check(not hud.deck.names_shown, "and go once it is learned")
	NewcomerTips.shown = tips_shown
	NewcomerTips.learned = tips_learned
	# The 起手印: what the one fought is about to do.
	_check(hud.under.seal_wanted and hud.under.seal_key == "quick" and hud.under.seal_word == "快" and hud.under.seal_sign == BattlePictures.tag_sign(QUICK), "a move read: its tag's seal")
	_check(hud._seal_tip.tooltip_text.begins_with("起手：快\n") and hud._seal_tip.tooltip_text.contains("破绽："), "its hover: the tag, what it does, what breaks it: " + hud._seal_tip.tooltip_text.replace("\n", " | "))
	foe.next_move_known = false
	hud.present(p, flow)
	_check(hud.under.seal_key == "?" and hud.under.seal_sign == BattlePictures.unread_sign() and hud.under.seal_word.is_empty(), "a move not read: the unread sign")
	foe.next_move_known = true
	foe.next_move_guard = true
	hud.present(p, flow)
	_check(hud.under.seal_key == "guard" and hud.under.seal_word == "守", "a guard taken up: 守")
	foe.next_move_guard = false
	# A stop's mark stands on what the stop is about.
	for row: Array in [[&"heavy", &"danger", false, false], [&"exposed", &"exposed", false, false], [&"earned", &"", true, false], [&"low", &"", false, true]]:
		flow.reason = row[0]
		hud.present(p, flow)
		_check(hud.under.mark == row[1] and hud.mine.mark_won == row[2] and hud.mine.mark_low == row[3], "a stop for '%s' is marked on its thing: '%s' %s %s" % [row[0], hud.under.mark, hud.mine.mark_won, hud.mine.mark_low])
	flow.reason = &"school"
	hud.present(p, flow)
	_check(hud.deck.lit_ids == ([COUNTER] as Array[StringName]) and hud.deck.slot_of(COUNTER).lit, "追招: the 绝招 are lit")
	flow.reason = &"heavy"
	hud.set_way(1.0)
	hud.present(p, flow)
	_check(hud.under.quiet and hud.under.mark.is_empty(), "while the blows are told a stop's marks wait")
	hud.set_way(0.0)
	flow.reason = &""
	hud.present(p, flow)
	# 飞牌盖印: only with the feel on.
	_check(not hud.fill_beat(_move(0)) and not hud.filling(), "the feel off: no tile flies")
	TestFeel.use()
	_check(BattleHud.flight_seconds() > 0.0 and hud.fill_beat(_move(0)) and hud.filling(), "a pressed move's tile flies to the first free beat")
	_check(hud.mine.shown_slots()[0] == QUICK and hud.mine.pending_count() == 1 and hud.deck._left.has(_move(0)), "the beat is held for it, its place in the hand a hollow")
	hud._process(BattleHud.flight_seconds() + 0.1)
	hud._process(0.016)
	_check(not hud.filling() and not hud.deck._left.has(_move(0)), "it lands")
	# A beat 连战 spent without a press here flies all the same.
	var beats := CombatRoundBeats.new(&"p", 2)
	beats.spend(QUICK, 1)
	beats.spend(GUARD, 1)
	p.player_beats = beats
	p.chosen_action_id = _move(6)
	hud.present(p, flow)
	_check(hud.filling() and hud.mine._landing.has(1) and hud.mine.record_slots() == ([QUICK, GUARD] as Array[StringName]), "连战's own move: its tile goes to its beat")
	hud._process(BattleHud.flight_seconds() + 0.1)
	TestFeel.restore()
	# A blow's moment on the screen.
	var blow: BattleNarrationLine = BattleNarrationLine.new("店小二一拳打中你", 12).with_blow(&"n", &"p", "", CombatAttackResult.Outcome.HIT, 0)
	hud.on_contact(blow)
	_check(is_equal_approx(hud.under.hurt_at, hud.under.now) and is_equal_approx(hud.mine._struck_at, hud.mine.now), "the player hurt: the plate jolts, the screen's edges redden")
	# 受击闪红 off (the settings' own switch): the bar still falls, nothing reddens.
	BattlePace.hit_flash = false
	hud.under.hurt_at = -9.0
	hud.mine._struck_at = -9.0
	hud.on_contact(blow)
	_check(is_equal_approx(hud.under.hurt_at, -9.0) and is_equal_approx(hud.mine._struck_at, hud.mine.now), "受击闪红 off: the bar still falls at the blow, the screen's edges do not redden")
	_check(hud._emblem_tip.get_index() < hud.crowd.get_index(), "the fight's name is hovered under the crowd's marks: a head behind it is still clicked")
	_check(is_zero_approx(BattleHudPaint.jolt_of(0.02, 6.0)) and not BattleHudPaint.reddens(0.02), "受击闪红与震动 off: no jolt and no red on a face")
	BattlePace.hit_flash = true
	_check(absf(BattleHudPaint.jolt_of(0.02, 6.0)) > 1.0 and BattleHudPaint.reddens(0.02) and is_zero_approx(BattleHudPaint.jolt_of(0.7, 6.0)) and not BattleHudPaint.reddens(0.4), "on: a face jolts and reddens for a moment, then rests")
	hud.under.head_shown = true
	hud.under.head = Vector2(800, 300)
	hud._my_head = Vector2(480, 320)
	var mine: BattleNarrationLine = BattleNarrationLine.new("你一剑刺中店小二", 20).with_blow(&"p", &"n", "", CombatAttackResult.Outcome.HIT, 0).with_ring(QUICK, 1)
	hud.on_contact(mine)
	_check(hud.over.slamming() and is_equal_approx(hud.theirs._struck_at, hud.theirs.now), "the player's move beating theirs: 克 between the two")
	hud.under.head_shown = false
	# The report's one line.
	hud.tell("你一剑刺中店小二")
	_check(hud.report.text == "[center]你一剑刺中店小二[/center]", "the newest line of the report, in the middle")
	hud.tell("")
	_check(hud.report.text.is_empty(), "none: nothing")
	# It goes when its time is up; what was said as the fight began stays longer.
	var stays: float = BattleHudPaint.seconds("report_ms", 0.0)
	var opening_stays: float = BattleHudPaint.seconds("report_opening_ms", 0.0)
	_check(opening_stays >= stays + 1.5, "the opening's line stays longer: %s, %s" % [stays, opening_stays])
	hud.tell("你一剑刺中店小二")
	hud._process(stays - 0.1)
	_check(is_equal_approx(hud.report.modulate.a, 1.0), "a line stands its time")
	hud._process(0.3)
	_check(hud.report.modulate.a < 0.01, "then goes")
	hud.tell("刀剑无眼", true)
	hud._process(0.3)
	hud._process(stays + 0.1)
	_check(is_equal_approx(hud.report.modulate.a, 1.0), "the opening's line still stands where another would have gone")
	hud.deck.move_buttons[_move(0)].mouse_entered.emit()
	hud._process(0.3)
	hud._process(opening_stays)
	_check(hud.report.modulate.a < 0.01, "a tile pointed at: its name stands there instead")
	hud.deck.move_buttons[_move(0)].mouse_exited.emit()
	hud._process(0.3)
	_check(is_equal_approx(hud.report.modulate.a, 1.0), "pointed away: the opening's line has lost none of its time")
	hud._process(opening_stays)
	hud._process(0.3)
	_check(hud.report.modulate.a < 0.01, "and goes when it is up")
	hud.tell("")
	# 招式签: a pointed move's slip after half a second.
	p.player_beats = CombatRoundBeats.new(&"p", 2)
	p.chosen_action_id = &""
	hud.present(p, flow)
	hud.deck.move_buttons[_move(1)].mouse_entered.emit()
	hud._process(0.016)
	_check(not hud.card.shown() and hud.mine.preview_cost == p.move_costs[_move(1)] and hud.mine.preview_tag == HEAVY, "pointing: its price on the player's beats at once, no slip yet")
	hud._process(BattleHudPaint.seconds("slip_ms", 500.0) + 0.1)
	hud._process(0.016)
	var move: CombatActionDefinition = p.move(_move(1))
	_check(hud.card.shown() and hud.card.title() == "旭日东升" and hud.card._sub.text == BattleWords.sub_line(HEAVY, p.move_costs[_move(1)], true) and hud.card._text.text.begins_with(BattleWords.move_tooltip(move)), "after a moment its slip: the name, the tag and beats, the move's own lines: %s | %s" % [hud.card.title(), hud.card._sub.text])
	hud.deck.move_buttons[_move(1)].mouse_exited.emit()
	hud._process(0.016)
	_check(not hud.card.shown() and hud.mine.preview_cost == 0, "pointed away: the slip and the preview go")
	# 了结 / 放过: with their words, under the other's plate.
	_check(not hud.asks_downed(), "nobody held: no choice shown")
	var fallen: BattleParticipantProjection = _one(&"n", "店小二", true, 0, 100, BattleKnockoutProjection.new(30, true))
	var q: BattlePresentationProjection = _fight(-1, [COUNTER], fallen)
	hud.present(q, flow)
	_check(hud.asks_downed() and hud.finish_button.text == "了结（任务目标）" and hud.spare_button.text == "放过" and not hud.under.seal_wanted, "one held: 了结 (marked as the task's target) and 放过; no 起手印 over one who is down: " + hud.finish_button.text)
	_check(hud.finish_button.tooltip_text.contains("店小二") and hud.spare_button.tooltip_text.contains("店小二"), "each says what it does to him")
	_check(hud.spare_button.tooltip_text.contains("自己醒来") and not hud.spare_button.tooltip_text.contains("不再回来"), "spared, he comes to where he lies: " + hud.spare_button.tooltip_text)
	# 退场的话: one whom 放过 sends away for good is told so, as on the old card.
	var leaving: BattleParticipantProjection = _one(&"n", "店小二", true, 0, 100, BattleKnockoutProjection.new(30, false, false, true))
	hud.present(_fight(-1, [COUNTER], leaving), flow)
	_check(hud.spare_button.tooltip_text.contains("不再回来") and not hud.spare_button.tooltip_text.contains("自己醒来") and hud.finish_button.text == "了结", "one who leaves when spared: 放过 says he goes and does not come back: " + hud.spare_button.tooltip_text)
	hud.present(q, flow)
	hud.finish_button.pressed.emit()
	hud.spare_button.pressed.emit()
	_check(heard == [[&"finish", &"n"], [&"spare", &"n"]], "a press asks the fight for it, by his id")
	# The confirm key pressed to order a move must not choose (the guard the old card has).
	var accept := InputEventAction.new()
	accept.action = &"ui_accept"
	accept.pressed = true
	hud.confirm_ready = false
	hud._hold_confirm(accept, hud.spare_button)
	_check(hud._held_confirm, "the confirm key before the question is told: swallowed")
	accept = accept.duplicate()
	accept.pressed = false
	hud._hold_confirm(accept, hud.spare_button)
	_check(not hud._held_confirm, "its release too, and the hold ends")
	hud.confirm_ready = true
	accept = accept.duplicate()
	accept.pressed = true
	hud._hold_confirm(accept, hud.spare_button)
	_check(not hud._held_confirm, "once the guard has passed the key is the button's")
	hud.present(p, flow)
	_check(not hud.asks_downed() and hud.under.seal_wanted, "he is up again: the choice goes, the 起手印 is back")
	# A new fight starts clean: a tile on its way and a 克 stand when it comes. (The report's
	# line is the controller's to clear: it tells a fight's opening lines before this is shown.)
	TestFeel.use()
	p.player_beats = CombatRoundBeats.new(&"p", 2)
	p.chosen_action_id = &""
	hud.present(p, flow)
	_check(hud.fill_beat(_move(0)) and hud.filling(), "(a tile is on its way to its beat)")
	hud.under.head_shown = true
	hud._my_head = Vector2(480, 320)
	hud.on_contact(mine)
	_check(hud.over.slamming(), "(a 克 stands between the two)")
	TestFeel.restore()
	hud.tell("旧的一行")
	var other: BattlePresentationProjection = _fight()
	other._encounter_id = &"e2"
	# (The same fighter comes to it with less 气 than the last fight left on the plate.)
	other.participant(&"p")._vitality = BattleResourceProjection.new(50, 100, 100)
	hud.present(other, flow)
	_check(not hud.filling() and not hud.over.slamming(), "a new fight: no tile, no 克 left from the last")
	_check(hud.report.text.contains("旧的一行"), "the line told is left to the one who told it: " + hud.report.text)
	hud.tell("")
	_check(hud.report.text.is_empty(), "who clears it with an empty one")
	hud.mine.tick(hud.mine.now + 1.0, 1.0)
	_check(is_equal_approx(hud.mine._shown, 50.0) and is_equal_approx(hud.mine._lagged, 50.0) and not hud.mine.owes() and hud.mine._struck_at < 0.0, "nor a blow told for the 气 lost between the two: shown %s, lagged %s, owes %s" % [hud.mine._shown, hud.mine._lagged, hud.mine.owes()])
	hud.free()


## One real duel.
func _duel(tree: SceneTree) -> void:
	BattlePace.manual_turns = true
	BattlePace.opening = BattlePace.Opening.OFF
	BattlePace.after_knockout = BattlePace.AfterKnockout.ASK
	var lab := BattleLabFight.new(tree)
	await lab.make_session()
	var ui: BattlePresentationController = lab.session.get_node("BattlePresentationLayer/BattleSurface")
	_check(ui.hud != null and ui.hud.get_parent() == ui, "the interface is built with the fight's screen")
	var spec: Dictionary = {"player": {"family": "", "level": 45}, "foes": [{"npc": BANDIT, "count": 1}], "seed": 4, "place": "latemoon.bamboo"}
	var started: bool = await lab.setup(spec) and lab.start_live()
	_check(started, "the duel opens: " + lab.error)
	if not started:
		await lab.close()
		return
	for frame: int in 240:
		if ui.awaits_move():
			break
		await tree.process_frame
	var coordinator: CombatEncounterCoordinator = lab.session.combat_encounter_coordinator()
	var foe: NpcRuntimeState = lab.foes[0]
	var hud: BattleHud = ui.hud
	_check(ui.awaits_move() and hud.visible, "the fight waits for a move")
	var deck: BattleHudDeck = hud.deck
	_check(deck.move_buttons.size() == ui.current_projection().moves.size() and not deck.move_buttons.is_empty(), "every move a tile: %d" % deck.move_buttons.size())
	_check(hud.foe_id() == foe.character_id and hud.mine.who.participant_id == ui.current_projection().player_id, "the two plates: the player and the one fought")
	_check(ui.flow_button() == deck.flow_button and ui._first_battle_button() == deck.first_move_button() and deck.first_move_button().has_focus(), "what the tips and the keys ask the battle for is the deck's: 「战」, the first move (focused)")
	_check(ui._stage_band() == BattleHud.band(false), "the camera frames for this interface's band")
	# 逃跑 asks first.
	deck.choose_action(FLEE)
	_check(deck.is_asking() and ui._asking() and not ui.awaits_move() and coordinator.has_active_encounter(), "逃跑 asks before it goes; the fight is not waiting for a move meanwhile")
	_check(deck.prompt.message.text == BattlePresentationController.FLEE_QUESTION and deck.prompt.confirm_button.text == "逃跑", "its question: " + deck.prompt.message.text)
	var back := InputEventAction.new()
	back.action = &"battle_back"
	back.pressed = true
	ui._unhandled_input(back)
	_check(not deck.is_asking() and coordinator.has_active_encounter(), "the back key answers 取消: still fighting")
	# The keys and the pad: 「…」 opens its list with the focus on its first word, and the
	# focus stays there (the battle's own refocus must not take it back to the moves).
	for frame: int in 3:
		await tree.process_frame
	var flee_word: Button = deck.action_buttons[FLEE]
	var yield_word: Button = deck.action_buttons[SURRENDER]
	deck.more_button.grab_focus()
	deck.more_button.pressed.emit()
	for frame: int in 3:
		await tree.process_frame
	_check(deck.menu_open() and flee_word.is_visible_in_tree() and tree.root.gui_get_focus_owner() == flee_word, "「…」 pressed by a key: its list opens with the focus on the first word: %s" % tree.root.gui_get_focus_owner())
	_check(_down_of(flee_word) == yield_word and _up_of(yield_word) == flee_word and _down_of(yield_word) == deck.more_button and _up_of(deck.more_button) == yield_word, "down the list and on to 「…」, up from it into the list")
	_check(_left_of(flee_word) == flee_word and _right_of(yield_word) == yield_word and _up_of(flee_word) == flee_word, "the list's sides and its top stop")
	ui._unhandled_input(back)
	for frame: int in 3:
		await tree.process_frame
	_check(not deck.menu_open() and tree.root.gui_get_focus_owner() == deck.more_button and _up_of(deck.more_button) == hud.emblem_spot, "the back key shuts it: the focus is on 「…」 again, with no way up into what is not shown: %s" % tree.root.gui_get_focus_owner())
	# 运功 the same: its fan takes the focus, the back key gives it back to the medal.
	var first_exert: Button = deck.slot_of(deck._exert_ids[0]).hit
	deck.exert_button.grab_focus()
	deck.exert_button.pressed.emit()
	for frame: int in 3:
		await tree.process_frame
	_check(deck.menu_open() and first_exert.is_visible_in_tree() and tree.root.gui_get_focus_owner() == first_exert, "运功 pressed by a key: its fan opens with the focus on its first tile: %s" % tree.root.gui_get_focus_owner())
	_check(_down_of(first_exert) == deck.exert_button and _up_of(deck.exert_button) == first_exert, "down from the fan to 运功, up from it into the fan")
	ui._unhandled_input(back)
	for frame: int in 3:
		await tree.process_frame
	_check(not deck.menu_open() and tree.root.gui_get_focus_owner() == deck.exert_button, "the back key shuts the fan: the focus is on 运功 again: %s" % tree.root.gui_get_focus_owner())
	# A question answered 取消 by the keys: back on what it came by, to choose again.
	deck.more_button.grab_focus()
	deck.more_button.pressed.emit()
	for frame: int in 3:
		await tree.process_frame
	flee_word.pressed.emit()
	for frame: int in 3:
		await tree.process_frame
	_check(deck.is_asking() and tree.root.gui_get_focus_owner() == deck.prompt.cancel_button, "逃跑 chosen by a key: the question holds the keys, on 取消: %s" % tree.root.gui_get_focus_owner())
	ui._unhandled_input(back)
	for frame: int in 3:
		await tree.process_frame
	_check(not deck.is_asking() and coordinator.has_active_encounter() and tree.root.gui_get_focus_owner() == deck.more_button, "取消 by the back key: the keys are on 「…」 again: %s" % tree.root.gui_get_focus_owner())
	deck.focus_quietly(deck.first_move_button())
	var state: CharacterState = lab.session.player_runtime().state
	state.progression.score = 30
	var asked: PackedStringArray = ui._question_for(SURRENDER)
	_check(asked.size() == 2 and asked[0].contains("扣你 30 点综合评价") and asked[1] == "投降", "投降's question names what it costs, all of a score under 50: %s" % [asked])
	state.progression.score = 80
	_check(ui._question_for(SURRENDER)[0].contains("扣你 50 点综合评价"), "50 of a larger one")
	# 新手提示 point at this interface's parts (TipFight asks the battle which is shown).
	var tips := TipFight.new(lab.session.shared_ui())
	var screen: Rect2 = tree.root.get_visible_rect()
	var parts: Dictionary[StringName, Rect2] = {}
	for target: StringName in [&"fight_hands", &"fight_self", &"fight_foe", &"fight_moves", &"fight_ring", &"fight_stances", &"fight_flow", &"fight_flee"]:
		parts[target] = tips.rect_of(target)
		_check(parts[target].has_area() and screen.encloses(parts[target].grow(-TipFight.CONTROL_PAD)) and tips.control_of(target) != null and tips.control_of(target).is_visible_in_tree(), "a tip finds %s: %s" % [target, parts[target]])
	_check(parts[&"fight_self"].end.x < screen.size.x * 0.5 and parts[&"fight_foe"].position.x > screen.size.x * 0.5 and parts[&"fight_self"].end.y < screen.size.y * 0.3 and parts[&"fight_self"].encloses(parts[&"fight_hands"].grow(-1.0)) and parts[&"fight_hands"].size.x < parts[&"fight_self"].size.x * 0.6, "the player's plate at the top left with the beats in it, the other's at the top right: %s %s %s" % [parts[&"fight_self"], parts[&"fight_hands"], parts[&"fight_foe"]])
	_check(parts[&"fight_moves"].position.y > screen.size.y * 0.7 and parts[&"fight_stances"].end.x < parts[&"fight_moves"].position.x + 1.0 and tips.control_of(&"fight_flee") == deck.more_button and tips.control_of(&"fight_flow") == deck.flow_button, "the tiles at the foot, the stances left of them, 逃跑 behind 「…」")
	_check(tips.foot_rect().encloses(parts[&"fight_moves"].grow(-TipFight.CONTROL_PAD)) and tips.foot_rect().position.y > screen.size.y * 0.6 and not tips.rect_of(&"fight_choice").has_area() and not tips.choosing() and not tips.at(&"fight_choice"), "the foot a board keeps off is the deck's; no choice asked yet: %s" % tips.foot_rect())
	# A number key orders its move.
	for frame: int in 240:
		if ui.awaits_move():
			break
		await tree.process_frame
	# With another key held it is another's shortcut, and orders nothing — but the key held to
	# read the names (Alt) leaves the tiles their numbers.
	var none: StringName = coordinator.player_choice()
	ui._unhandled_input(_number(KEY_2, KEY_MASK_ALT))
	_check(coordinator.player_choice() == none, "Alt and 2, the names not being read: nothing")
	Input.action_press(BattleHud.NAMES_ACTION)
	for with: int in [KEY_MASK_CTRL, KEY_MASK_SHIFT, KEY_MASK_META, KEY_MASK_ALT | KEY_MASK_CTRL, KEY_MASK_ALT | KEY_MASK_SHIFT]:
		ui._unhandled_input(_number(KEY_2, with))
		_check(coordinator.player_choice() == none and ui.awaits_move(), "names read, but 2 with more than Alt (%d): nothing" % with)
	ui._unhandled_input(_number(KEY_2, KEY_MASK_ALT))
	Input.action_release(BattleHud.NAMES_ACTION)
	_check(deck.move_order()[1] != none and coordinator.player_choice() == deck.move_order()[1], "Alt held to read the names and 2: the second tile's move: %s" % coordinator.player_choice())
	_check(ui._alone(_number(KEY_1)) and not ui._alone(_number(KEY_1, KEY_MASK_ALT)), "a number by itself is the tiles' (battle_flow_test orders with one); let go of Alt, Alt and a number is not")
	# He falls and is held: 了结 / 放过 under his plate.
	foe.character_state.vitality.current = -1 # TEST-ONLY: knocked out (char.c heart_beat() at the next look)
	coordinator.advance_scheduler(0.0)
	for frame: int in 4:
		await tree.process_frame
	_check(coordinator.held_victims() == ([foe.character_id] as Array[StringName]) and hud.asks_downed() and hud.downed.is_visible_in_tree(), "he falls and is held: the choice stands under his plate")
	_check(hud.finish_button.text == "了结" and hud.spare_button.text == "放过", "with its words: %s / %s" % [hud.finish_button.text, hud.spare_button.text])
	_check(hud.report.text.contains("先在右上角选「了结」或「放过」") and not hud.report.text.contains("旗"), "the report's line says where they stand: " + hud.report.text)
	_check(tree.root.gui_get_focus_owner() == hud.spare_button, "the focus goes to 放过: %s" % tree.root.gui_get_focus_owner())
	_check(tips.choosing() and tips.at(&"fight_choice") and tips.control_of(&"fight_choice") == hud.downed and tips.rect_of(&"fight_choice").encloses(hud.spare_button.get_global_rect()), "the tip of 了结 / 放过 finds them under the plate: %s" % tips.rect_of(&"fight_choice"))
	var first: Button = ui._first_battle_button()
	_check(first != null and hud.spare_button.get_node_or_null(hud.spare_button.focus_neighbor_bottom) == first and _up_of(hud.spare_button) == hud.emblem_spot and hud.emblem_spot.get_node_or_null(hud.emblem_spot.focus_neighbor_bottom) == hud.spare_button and deck.first_move_button().get_node_or_null(deck.first_move_button().focus_neighbor_top) == hud.spare_button, "down from the choice to the tiles, up from the moves back to 放过, and over it the mode's word")
	_check(deck.slot_of(BattleHudDeck.FLOW_ID).shown and deck.flow_button.disabled, "「战」 stays in its place, dimmed, while the choice waits")
	var dimmed: bool = true
	for button: Button in deck.move_buttons.values():
		dimmed = dimmed and button.disabled
	_check(dimmed, "nobody to strike: every move dims")
	# (The fight's last lines are held on its screen, as in the game: the feel's end hold.)
	var pacing: PacingDefinition = GameContent.catalog().pacing()
	var feel_before: FeelDefinition = pacing.feel
	pacing.feel = feel_before.but({"battle_end_hold_ms": 5000})
	hud.spare_button.pressed.emit()
	_check(coordinator.held_victims().is_empty(), "放过: he is let go")
	coordinator.advance_scheduler(0.0)
	_check(not coordinator.has_active_encounter() and foe.life_status == CharacterRuntimeLifeStatus.Value.UNCONSCIOUS, "nobody else to fight: over, he lives")
	for frame: int in 4:
		await tree.process_frame
	_check(CombatEncounterCoordinator.take_aborted_total() == 0, "no fight aborted")
	# Over the end hold a key that orders nothing ends the hold.
	_check(ui._holding() and ui.is_visible_in_tree() and hud.visible, "(the fight's last lines are held on its screen)")
	for frame: int in 60:
		if ui._hold_age >= BattlePresentationController.SKIP_GUARD_SECONDS:
			break
		await tree.process_frame
	var idle := InputEventKey.new()
	idle.keycode = KEY_F9
	idle.pressed = true
	ui._unhandled_input(idle)
	for frame: int in 4:
		await tree.process_frame
	_check(not ui._holding() and hud.visible, "a key that orders nothing, over the end hold: the hold ends")
	pacing.feel = feel_before
	# An opening shut in the middle of its slide: the parts are put home (no container does it).
	hud.mine.position += Vector2(-40, 0)
	hud.deck.position += Vector2(0, 30)
	ui._close_opening()
	_check(hud.mine.position == Vector2.ZERO and is_equal_approx(hud.deck.position.y, hud.size.y - BattleHudPaint.CANVAS.y * hud.k), "the fight's screen shut: the plates and the deck are laid out again")
	await lab.close()


## What the interface says is BattleWords', sentence by sentence: the 起手印's hover, 了结 /
## 放过 and their hovers, the line under them. (#707 changed 放过's hover in one place alone and
## left a copy a sentence behind: there is one home now.)
func _one_voice(tree: SceneTree) -> void:
	var hud := BattleHud.new()
	hud.deck.catalog = BattleActionPresentationCatalog.new()
	tree.root.add_child(hud)
	await tree.process_frame
	var flow := CombatBattleFlow.new()
	var hold: Array[StringName] = [CombatBeatRules.COST_HOLD]
	var quick: Array[StringName] = [QUICK]
	var heard: Dictionary[String, bool] = {}
	for row: Array in [["a hold of the blade", hold, &"", true, false, ""], ["a guard", quick, QUICK, true, true, ""], ["a move not read", quick, QUICK, false, false, ""], ["a move read", quick, QUICK, true, false, ""], ["a move read, a special announced after it", quick, QUICK, true, false, "「封」字诀"]]:
		var foe: BattleParticipantProjection = _one(&"n", "店小二", true)
		foe.beat_plan_tags = row[1]
		foe.next_move_tag = row[2]
		foe.next_move_known = row[3]
		foe.next_move_guard = row[4]
		foe.telegraph = row[5]
		hud.present(_fight(-1, [COUNTER], foe), flow)
		var said: PackedStringArray = hud._seal_tip.tooltip_text.split("\n")
		_check(said.size() >= 2 and said == BattleWords.intent_lines(foe) and hud.under.seal_wanted, "%s: the seal says BattleWords' lines: %s" % [row[0], " / ".join(said)])
		_check(hud.under.seal_key == "?" or hud.under.seal_word == BattleWords.plan_word(foe), "%s: and its word is the plan's: '%s' '%s'" % [row[0], hud.under.seal_word, BattleWords.plan_word(foe)])
		heard[hud._seal_tip.tooltip_text] = true
	_check(heard.size() == 5, "each of the five says its own: %d" % heard.size())
	# 了结 / 放过: the two buttons, the line under them and what each says.
	var notes: Dictionary[String, bool] = {}
	for knockout: BattleKnockoutProjection in [BattleKnockoutProjection.new(30), BattleKnockoutProjection.new(30, true), BattleKnockoutProjection.new(30, true, true), BattleKnockoutProjection.new(30, false, false, true)]:
		var fallen: BattleParticipantProjection = _one(&"n", "店小二", true, 0, 100, knockout)
		hud.present(_fight(-1, [COUNTER], fallen), flow)
		_check(hud.asks_downed() and hud.finish_button.text == BattleWords.finish_label(knockout) and hud.spare_button.text == BattleWords.spare_label(), "one held: the two buttons: %s / %s" % [hud.finish_button.text, hud.spare_button.text])
		_check(hud.finish_button.tooltip_text == BattleWords.finish_hover("店小二") and hud.spare_button.tooltip_text == BattleWords.spare_hover("店小二", knockout.leaves) and hud.spare_button.tooltip_text.contains("店小二"), "saying BattleWords': %s | %s" % [hud.finish_button.tooltip_text, hud.spare_button.tooltip_text])
		_check(hud.downed_note.text == BattleWords.downed_line(knockout), "and the line under them: " + hud.downed_note.text)
		notes["%s|%s|%s" % [hud.finish_button.text, hud.spare_button.tooltip_text, hud.downed_note.text]] = true
	_check(notes.size() >= 3, "the kinds of fall are told apart: %d" % notes.size())
	hud.free()


## No sentence is written out both in the interface's own scripts and anywhere else in the
## fight's presentation — one said in two places is BattleWords'. (A script's own text, read
## from res://; a word of one or two characters may be a plain noun both use.)
func _one_source() -> void:
	var said: Dictionary[String, PackedStringArray] = {}
	var literal := RegEx.create_from_string("(?:tr|atr|translate)\\(\\s*\"((?:[^\"\\\\]|\\\\.)*)\"")
	var folders: Array[String] = ["res://presentation/battle", "res://presentation/battle/hud"]
	var read: int = 0
	for folder: String in folders:
		for file: String in DirAccess.get_files_at(folder):
			if not file.ends_with(".gd"):
				continue
			read += 1
			for found: RegExMatch in literal.search_all(FileAccess.get_file_as_string(folder.path_join(file))):
				var words: String = found.get_string(1)
				if words.length() <= 2:
					continue
				var where: PackedStringArray = said.get(words, PackedStringArray())
				if not where.has(folder.path_join(file)):
					where.append(folder.path_join(file))
				said[words] = where
	var twice := PackedStringArray()
	for words: String in said:
		var here: int = 0
		var shared: bool = false
		for path: String in said[words]:
			here += 1 if path.contains("/hud/") else 0
			shared = shared or path.ends_with("/battle_words.gd")
		# In the interface's scripts and beside them, or in BattleWords and again elsewhere.
		if (here > 0 and here < said[words].size()) or (shared and said[words].size() > 1):
			twice.append("%s (%s)" % [words, ", ".join(said[words])])
	_check(read > 20 and said.size() > 100, "the fight's presentation read: %d scripts, %d sentences" % [read, said.size()])
	_check(twice.is_empty(), "no sentence written both in the interface and beside it, or in BattleWords and again elsewhere: " + " | ".join(twice))


## A number key pressed, with `held` (KEY_MASK_*) down.
static func _number(key: Key, held: int = 0) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	event.ctrl_pressed = held & KEY_MASK_CTRL != 0
	event.alt_pressed = held & KEY_MASK_ALT != 0
	event.shift_pressed = held & KEY_MASK_SHIFT != 0
	event.meta_pressed = held & KEY_MASK_META != 0
	return event


func _move(index: int) -> StringName:
	return StringName("es2:test/%d" % index)


## A fight as the deck and the plates read it: eight moves in four tags, `specials` as 绝招, two
## 运功 (one that cannot run now), 逃跑 and 投降; two beats a round, the player's turn.
func _fight(enforce: int = -1, specials: Array[StringName] = [COUNTER], foe: BattleParticipantProjection = null) -> BattlePresentationProjection:
	var rules: CombatBeatRules = GameContent.catalog().pacing().beat_rules()
	var moves: Array[CombatActionDefinition] = []
	for index: int in NAMES.size():
		moves.append(CombatActionDefinition.new(_move(index), 0, 0, &"刺伤", StringName("m%d" % index), "$N使一招「%s」" % NAMES[index], "", &"", TAGS[index], NAMES[index], GROUPS[index]))
	var recover: StringName = CombatExertTacticalPolicy.action_id_for(&"recover")
	var refresh: StringName = CombatExertTacticalPolicy.action_id_for(&"refresh")
	var actions: Array[CombatTacticalActionInfo] = [
		CombatTacticalActionInfo.new(FLEE, CombatTacticalRequest.Category.FLEE, CombatTacticalRequest.TargetRule.NONE),
		CombatTacticalActionInfo.new(SURRENDER, CombatTacticalRequest.Category.TACTICAL_DEFENSE, CombatTacticalRequest.TargetRule.NONE),
		CombatTacticalActionInfo.new(recover, CombatTacticalRequest.Category.INTERNAL_FORCE, CombatTacticalRequest.TargetRule.NONE),
		CombatTacticalActionInfo.new(refresh, CombatTacticalRequest.Category.INTERNAL_FORCE, CombatTacticalRequest.TargetRule.NONE, true, "内力不够"),
	]
	for id: StringName in specials:
		actions.append(CombatTacticalActionInfo.new(id, CombatTacticalRequest.Category.MARTIAL_SPECIAL, CombatTacticalRequest.TargetRule.CURRENT_HOSTILE))
	if foe == null:
		foe = _one(&"n", "店小二", true)
		var plan: Array[StringName] = [QUICK]
		foe.beat_plan_tags = plan
		foe.next_move_tag = QUICK
	foe.beats = CombatRoundBeats.new(&"n", 2)
	var p := BattlePresentationProjection.new(&"e", CombatEncounterMode.Value.LETHAL, &"p", &"n", [_one(&"p", "雪工", false), foe], actions, null, CombatQueuedAction.Status.EMPTY, -1, enforce)
	p.moves = moves
	p.turns_offered = true
	p.manual = true
	p.waiting = true
	p.stances_offered = true
	p.beat_rules = rules
	p.player_beats = CombatRoundBeats.new(&"p", 2)
	for move: CombatActionDefinition in moves:
		p.move_costs[move.action_id] = rules.cost_of_tag(move.tag)
	p.action_costs = {FLEE: 1, SURRENDER: 0, recover: 1, refresh: 1}
	p.action_beats = {FLEE: 1, SURRENDER: 0, recover: 2, refresh: 2}
	for id: StringName in specials:
		p.action_costs[id] = 2
		p.action_beats[id] = 2
	return p


static func _one(id: StringName, name: String, hostile: bool, kee: int = 80, max_kee: int = 100, knockout: BattleKnockoutProjection = null) -> BattleParticipantProjection:
	return BattleParticipantProjection.new(
		id, name, &"side", hostile, &"", BattleResourceProjection.new(kee, max_kee, max_kee),
		BattleResourceProjection.new(50, 50, 50), BattleResourceProjection.new(50, 50, 50),
		BattleResourceProjection.new(40, 60, 60), BattleResourceProjection.new(0, 0, 0),
		BattleResourceProjection.new(0, 0, 0), 0, 0, 0, true, hostile,
		CharacterState.GENDER_FEMALE if not hostile else CharacterState.GENDER_MALE, &"", 0, knockout,
	)


static func _right_of(button: Button) -> Node:
	return button.get_node_or_null(button.focus_neighbor_right)


static func _left_of(button: Button) -> Node:
	return button.get_node_or_null(button.focus_neighbor_left)


static func _up_of(button: Button) -> Node:
	return button.get_node_or_null(button.focus_neighbor_top)


static func _down_of(button: Button) -> Node:
	return button.get_node_or_null(button.focus_neighbor_bottom)


func _check(ok: bool, label: String) -> void:
	_assertions += 1
	if not ok:
		_failures.append("battle hud: " + label)
