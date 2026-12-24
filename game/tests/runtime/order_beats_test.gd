extends RefCounted

## DECISIONS「运功和法术占几拍」: the beats the battle panel says an order takes are the beats it
## takes. A live duel, its rounds stepped by hand: every exert a force skill has, every spell and
## the performs that leave their performer busy are given at a round's start; the beats gone until
## the fight waits for the player again are held against what the order's button (or the 运功
## menu's item) and its hover said before it.
## TEST-ONLY: the skill levels, marks and resources; a foe who does nothing (busy throughout), so
## no blow takes a beat of the player's or wins them one.
const Martial := preload("res://tests/runtime/snow_martial_progression_test.gd")

## Orders that are not measured: they end the fight or bring others into it, or may knock the
## player out (压制杀气); none of these leaves its user busy. 「困」 does when he leaps free, and only
## then: its hover says so.
const LEFT_OUT: Array[StringName] = [&"exert.powerfade", &"cast.dun", &"cast.dun.self", &"cast.saveme.self", &"cast.invocation.self", &"cast.animate.self"]

## What is refused on a foe who is busy already: he is free as this is given (and busy after it).
const ASKS_A_FREE_FOE: Array[StringName] = [&"perform.counterattack"]

var _count: int = 0
var _failures: Array[String] = []
var _lab: BattleLabFight
var _co: CombatEncounterCoordinator
var _me: WorldPlayerRuntimeState
var _ui: BattlePresentationController
var _requests: int = 0
## Order -> [told, taken].
var _measured: Dictionary[StringName, Array] = {}


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	var turns: bool = BattlePace.manual_turns
	var opening: int = BattlePace.opening
	BattlePace.manual_turns = true
	BattlePace.opening = BattlePace.Opening.OFF
	_lab = BattleLabFight.new(tree)
	var opened: bool = await _lab.setup({"player": {"family": "", "level": 60}, "foes": [{"family": "family.fonxan", "level": 60, "count": 1}], "seed": 11}) and _lab.start()
	_check(opened, "the duel opens: %s" % _lab.error)
	if opened:
		_co = _lab.session.combat_encounter_coordinator()
		_me = _lab.session.player_runtime()
		_ui = _lab.session.get_node("BattlePresentationLayer/BattleSurface")
		_measure_all()
	await _lab.close()
	BattlePace.manual_turns = turns
	BattlePace.opening = opening
	return {"assertions": _count, "failures": _failures.duplicate()}


func _measure_all() -> void:
	var skills: CharacterSkillState = _me.state.skills
	for id: StringName in [&"force", &"celestial", &"iceforce", &"gouyee", &"fonxansword", &"sword", &"dodge", &"mysterrier"]:
		skills.set_raw_level(id, 60)
	for id: StringName in [&"spells", &"necromancy", &"magic-array"]:
		skills.set_raw_level(id, 100)
	for mark: String in ["学了束啸", "学了点字诀", "学了听雨", "学了留形"]:
		_me.state.marks[mark] = 1
	_me.state.equipment.wield(Martial.sword(), false)
	skills.map_skill(&"sword", &"fonxansword")
	skills.map_skill(&"dodge", &"mysterrier")
	# Each pair of an inner force and a school of spells, and all their orders in it.
	for pair: Array in [[&"celestial", &"necromancy"], [&"gouyee", &"magic-array"], [&"iceforce", &"necromancy"]]:
		skills.map_skill(&"force", pair[0])
		skills.map_skill(&"spells", pair[1])
		for id: StringName in _orders():
			if not _measured.has(id):
				_whole()
				_measure(id)
	# 收眼诀: 阴阳眼 closed early leaves nothing after it.
	_me.state.marks["学了收眼诀"] = 1
	var eye: StringName = CombatCastTacticalPolicy.action_id_for(CharacterState.ASTRAL_VISION, true)
	_measured.erase(eye)
	_me.state.timed_applies.start(CharacterState.ASTRAL_VISION, {CharacterState.ASTRAL_VISION: 1}, 600000)
	_measure(eye)
	_check(_measured.get(eye, []) == [1, 1], "closing the eye takes one beat: %s" % [_measured.get(eye, [])])
	# What the review measured (审查 2026-12): two to six beats, each told as one.
	for pinned: Array in [[&"exert.recover", 2], [&"exert.concentrate", 2], [&"exert.powerup", 4], [&"exert.chillgaze", 5], [&"exert.roar", 6], [&"exert.focused_roar", 2], [&"cast.drainerbolt", 3], [&"perform.hasten", 2], [&"perform.counterattack", 2], [&"perform.fakefault", 1]]:
		_check(_measured.get(pinned[0], []) == [pinned[1], pinned[1]], "%s: told and taken %d: %s" % [pinned[0], pinned[1], _measured.get(pinned[0], [])])
	_check(_measured.size() >= 17, "every order one can give was measured: %s" % [_measured.keys()])


func _orders() -> Array[StringName]:
	var out: Array[StringName] = []
	for info: CombatTacticalActionInfo in _co.action_infos():
		# (One the fight refuses whoever asks, 疗伤, is greyed: nothing to measure.)
		if info.category in [CombatTacticalRequest.Category.INTERNAL_FORCE, CombatTacticalRequest.Category.SPELL, CombatTacticalRequest.Category.MARTIAL_SPECIAL] and not LEFT_OUT.has(info.action_id) and info.action_id != &"exert.heal":
			out.append(info.action_id)
	return out


func _measure(id: StringName) -> void:
	_whole()
	if not _fresh_round():
		_check(false, "%s: a fresh round" % id)
		return
	_whole()
	_ui.refresh_projection()
	var projection: BattlePresentationProjection = _ui.current_projection()
	var info: CombatTacticalActionInfo = _info(id)
	if info == null or not info.unavailable_reason.is_empty():
		_check(false, "%s can be given: %s" % [id, "" if info == null else info.unavailable_reason])
		return
	var told: int = projection.action_beats.get(id, 0)
	_check_shown(id, told, projection.action_costs.get(id, 0))
	var round: int = _co.active_scheduler().rounds_completed()
	if ASKS_A_FREE_FOE.has(id):
		_lab.foes[0].busy.restore(0, 0)
	_requests += 1
	var result: CombatTacticalResult = _co.submit_player_action(CombatTacticalRequest.new(StringName("beats:%d" % _requests), _co.active_encounter().encounter_id, _me.character_id, id, info.category))
	_check(result.accepted(), "%s is taken: %s" % [id, CombatTacticalResult.Code.find_key(result.code)])
	if not result.accepted():
		return
	_co.advance_scheduler(0.0)
	_hold_the_foe()
	for step: int in 40:
		if not _co.has_active_encounter() or _co.waiting_for_player():
			break
		_co.advance_scheduler(1.0)
	if not _co.has_active_encounter():
		_check(false, "%s: the fight goes on" % id)
		return
	# Two beats a round and what it won (「听雨」 on an open foe): this round's, every whole one
	# passed, and what is gone of the one it waits in.
	var rounds: int = _co.active_scheduler().rounds_completed() - round
	var taken: int = 2 * rounds + 2 + _co.beats_now(_me.character_id).earned.size() - _left()
	_measured[id] = [told, taken]
	_check(told == taken, "%s: told %d, took %d" % [id, told, taken])


## What the panel wrote of it: the count on its button or in the 运功 list; in its hover how much
## of that is the busy after it, when there is one.
func _check_shown(id: StringName, told: int, price: int) -> void:
	var panel: BattleActionPanel = _ui.action_panel
	var hover: String = ""
	var at: int = panel.exert_items().find(id)
	if at >= 0:
		var popup: PopupMenu = panel.exert_menu.get_popup()
		hover = popup.get_item_tooltip(at)
		_check(popup.get_item_text(at).ends_with("· %d 拍" % told), "%s in the 运功 list says %d: %s" % [id, told, popup.get_item_text(at)])
	else:
		var button: Button = panel.action_buttons.get(id)
		_check(button != null, "%s has a button" % id)
		if button == null:
			return
		hover = button.tooltip_text
		var caption := button.get_node_or_null("Cost") as Label
		_check(caption != null and caption.text == "%d拍" % told, "%s's button says %d: %s" % [id, told, "" if caption == null else caption.text])
	var more: String = "一共占 %d 拍：出手 %d 拍，之后自己还要忙 %d 拍。" % [told, price, told - price]
	_check(hover.contains(more) == (told > price), "%s's hover tells the busy after it, and only when there is one: %s" % [id, hover])


## The player free, both beats of a round in hand.
func _fresh_round() -> bool:
	for step: int in 60:
		if not _co.has_active_encounter():
			return false
		_hold_the_foe()
		if _co.waiting_for_player():
			if not _co.round_running() and _left() == 2 and not _me.busy.is_busy():
				return true
			_co.yield_round()
		_co.advance_scheduler(1.0)
	return false


func _left() -> int:
	return _co.beats_now(_me.character_id).remaining


func _info(id: StringName) -> CombatTacticalActionInfo:
	for info: CombatTacticalActionInfo in _co.action_infos():
		if info.action_id == id:
			return info
	return null


func _hold_the_foe() -> void:
	_lab.foes[0].busy.restore(900, 0)


## Everyone whole, the player hurt a little (nothing to restore, an exert refuses).
func _whole() -> void:
	const MOST: int = 1000000
	var state: CharacterState = _me.state
	state.vitality = CharacterResourceState.new(MOST - 500, MOST, MOST)
	state.spirit = CharacterResourceState.new(MOST - 500, MOST, MOST)
	state.essence = CharacterResourceState.new(MOST - 500, MOST, MOST)
	# (玄羽乱舞 asks for more inner force than its limit.)
	state.recovery.inner_force.maximum = 3000
	state.recovery.inner_force.current = 6000
	state.recovery.mana.maximum = 3000
	state.recovery.mana.current = 2000
	var foe: CharacterState = _lab.foes[0].character_state
	foe.vitality = CharacterResourceState.new(MOST, MOST, MOST)
	foe.spirit = CharacterResourceState.new(MOST, MOST, MOST)
	foe.essence = CharacterResourceState.new(MOST, MOST, MOST)
	_hold_the_foe()


func _check(ok: bool, label: String) -> void:
	_count += 1
	if not ok:
		_failures.append(label)
