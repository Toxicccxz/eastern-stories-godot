class_name TipFight
extends RefCounted

## 新手提示 B (DECISIONS「新手提示」; owner 2026-12-01: 真打老鼠时停住逐步教): what a 新手提示
## reads of a fight — its moments (TipDefinition.SHOWS_ON's fight ones), the parts of the battle
## panel a tip points at (TipDefinition.TARGETS' fight ones) and what the player has done there.
## It reads the battle panel (BattlePresentationController) and changes nothing.

## The player's 气 at or under this share of its most is low (the `fight_low` moment).
const LOW_SHARE: float = 0.3
## Clear space round a control.
const CONTROL_PAD: float = 6.0

var _ui: SharedGameplayUI
## The panel whose presses are counted, and the moves the player has chosen on it.
var _heard: WeakRef
var _moves_chosen: int = 0


func _init(ui: SharedGameplayUI) -> void:
	_ui = ui


## The battle panel, or null (no session, no panel in it).
func panel() -> BattlePresentationController:
	var known: BattlePresentationController = null if _heard == null else _heard.get_ref() as BattlePresentationController
	if known != null and known.is_inside_tree():
		return known
	var session: WorldSessionController = _ui.session()
	if session == null:
		return null
	var found := session.battle_panel() as BattlePresentationController
	if found == null or found.action_panel == null:
		return null
	_heard = weakref(found)
	found.action_panel.move_requested.connect(_on_move_requested)
	return found


## The battle panel is on the screen (a fight, or the last lines of one): the world's tips wait.
func on() -> bool:
	var session: WorldSessionController = _ui.session()
	return session != null and session.battle_panel_shown() and panel() != null


## Whether the fight is at `moment` now (the fight ones of TipDefinition.SHOWS_ON).
func at(moment: StringName) -> bool:
	var battle: BattlePresentationController = panel()
	if battle == null or not battle.is_visible_in_tree():
		return false
	match moment:
		&"fight":
			return _under_way(battle)
		&"fight_turn":
			return battle.awaits_move()
		&"fight_choice":
			return battle.choice_shown()
		&"fight_low":
			return _under_way(battle) and _low(battle.current_projection())
	return false


## How many moves the player has chosen on the panel (a `fight_move` step counts from its showing).
func moves_chosen() -> int:
	return _moves_chosen


## The fight waits on 了结 / 放过 with its buttons up.
func choosing() -> bool:
	var battle: BattlePresentationController = panel()
	return battle != null and battle.choice_shown()


## The battle panel's foot rows (the stances, the strip, the moves, the orders) on the screen, or
## an empty rectangle: a board and a guide's banner keep off them.
func foot_rect() -> Rect2:
	var battle: BattlePresentationController = panel()
	if battle != null and battle.pictured():
		return battle.hud.deck.foot_rect() if battle.hud.is_visible_in_tree() else Rect2()
	if battle == null or not battle.action_panel.is_visible_in_tree():
		return Rect2()
	return battle.action_panel.get_global_rect()


## `target` (a fight one of TipDefinition.TARGETS) on the screen, or an empty rectangle.
func rect_of(target: StringName) -> Rect2:
	var battle: BattlePresentationController = panel()
	if battle == null or not battle.is_visible_in_tree():
		return Rect2()
	var rect := Rect2()
	if battle.pictured():
		rect = battle.hud.tip_part(target)[0]
		return rect.grow(CONTROL_PAD) if rect.has_area() else Rect2()
	match target:
		&"fight_hands":
			rect = battle.action_panel.hands_rect()
		&"fight_moves":
			rect = battle.action_panel.moves_rect()
		_:
			var control: Control = control_of(target)
			rect = Rect2() if control == null else control.get_global_rect()
	return rect.grow(CONTROL_PAD) if rect.has_area() else Rect2()


## The control `target` is, or null (not on the screen now).
func control_of(target: StringName) -> Control:
	var battle: BattlePresentationController = panel()
	if battle == null:
		return null
	if battle.pictured():
		return battle.hud.tip_part(target)[1] as Control
	var actions: BattleActionPanel = battle.action_panel
	var found: Control = null
	match target:
		&"fight_hands":
			found = actions.chips
		&"fight_moves":
			found = actions.move_row()
		&"fight_ring":
			# Closed up there is no ring: the four tags are the move columns' heads.
			found = actions.move_row() if actions.closed_up() else actions.ring
		&"fight_stances":
			found = actions.stance_column
		&"fight_exert":
			found = null if actions.exert_menu.disabled else actions.exert_menu
			# Behind 「…」 while the row is too long for it.
			if found != null and not found.visible and actions.fold_menu.visible:
				found = actions.fold_menu
		&"fight_flow":
			found = battle.flow_button()
		&"fight_flee":
			found = actions.action_buttons.get(CombatFleeTacticalPolicy.ACTION_ID) as Control
			# Behind 「…」 while the row is too long for it.
			if found != null and not found.visible and actions.fold_menu.visible:
				found = actions.fold_menu
		&"fight_self":
			found = battle.side_card(0)
		&"fight_foe":
			found = battle.side_card(1)
		&"fight_choice":
			var card: BattleParticipantCard = battle.choice_card()
			found = null if card == null else card.choice_row
	return found if found != null and found.is_visible_in_tree() else null


## The fight goes on: the opening and its card are over, and it has not ended.
func _under_way(battle: BattlePresentationController) -> bool:
	return battle.current_projection().active and not battle.opening.running() and not battle.versus.showing()


func _low(projection: BattlePresentationProjection) -> bool:
	var mine: BattleParticipantProjection = projection.participant(projection.player_id)
	if mine == null or mine.vitality == null:
		return false
	# Of what the bar can hold now (wounds lower it).
	var most: int = mine.vitality.effective if mine.vitality.effective > 0 else mine.vitality.maximum
	return most > 0 and mine.vitality.current > 0 and float(mine.vitality.current) <= float(most) * LOW_SHARE


func _on_move_requested(_action_id: StringName) -> void:
	_moves_chosen += 1
