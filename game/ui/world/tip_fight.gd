class_name TipFight
extends RefCounted

## 新手提示 B (DECISIONS「新手提示」; owner 2026-12-01: 真打老鼠时停住逐步教): what a 新手提示
## reads of a fight — its moments (TipDefinition.SHOWS_ON's fight ones), the parts of the battle's
## interface a tip points at (TipDefinition.TARGETS' fight ones; BattleHud.tip_part() says where
## each stands) and what the player has done there. It reads the battle's screen
## (BattlePresentationController) and changes nothing.

## The player's 气 at or under this share of its most is low (the `fight_low` moment).
const LOW_SHARE: float = 0.3
## Clear space round a control.
const CONTROL_PAD: float = 6.0

var _ui: SharedGameplayUI
## The panel whose presses are counted, and the moves the player has chosen on it.
var _heard: WeakRef
var _moves_chosen: int = 0
## Switching to a standing foe takes down the choice without answering it.
var choices_made: int = 0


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
	if found == null or found.hud == null:
		return null
	_heard = weakref(found)
	found.hud.deck.move_requested.connect(_on_move_requested)
	found.hud.finish_requested.connect(_on_choice)
	found.hud.spare_requested.connect(_on_choice)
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
	if battle.log_panel.visible or battle.hud.deck.is_asking():
		return false
	# A board can still be up from before the blow. Give the choice the screen at once,
	# even in a crowd where another foe could still be struck.
	if battle.choice_shown():
		return moment == &"fight_choice"
	if not battle.current_projection().manual:
		return false
	match moment:
		&"fight":
			return _under_way(battle)
		&"fight_turn":
			return battle.awaits_move()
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


## The battle's foot (the tiles, the medals, the stances) on the screen, or an empty rectangle:
## a board and a guide's banner keep off it.
func foot_rect() -> Rect2:
	var battle: BattlePresentationController = panel()
	if battle == null or not battle.hud.is_visible_in_tree():
		return Rect2()
	return battle.hud.deck.foot_rect()


## `target` (a fight one of TipDefinition.TARGETS) on the screen, or an empty rectangle.
func rect_of(target: StringName) -> Rect2:
	var battle: BattlePresentationController = panel()
	if battle == null or not battle.is_visible_in_tree():
		return Rect2()
	var rect: Rect2 = battle.hud.tip_part(target)[0]
	return rect.grow(CONTROL_PAD) if rect.has_area() else Rect2()


## What a tip about `target` speaks of besides the part it points at (BattleHud.tip_reads()),
## or an empty rectangle.
func reads(target: StringName) -> Rect2:
	var battle: BattlePresentationController = panel()
	if battle == null or not battle.is_visible_in_tree():
		return Rect2()
	return battle.hud.tip_reads(target)


## The control `target` is, or null (not on the screen now).
func control_of(target: StringName) -> Control:
	var battle: BattlePresentationController = panel()
	if battle == null:
		return null
	return battle.hud.tip_part(target)[1] as Control


## Whether `control` is one of the controls `target` names (any of the tiles, for the moves).
func holds(target: StringName, control: Control) -> bool:
	var battle: BattlePresentationController = panel()
	return battle != null and battle.hud.tip_holds(target, control)


## The fight goes on: the opening and its card are over, and it has not ended.
func _under_way(battle: BattlePresentationController) -> bool:
	var projection: BattlePresentationProjection = battle.current_projection()
	return projection.active and projection.completion_outcome < 0 and not battle.opening.running() and not battle.versus.showing()


func _low(projection: BattlePresentationProjection) -> bool:
	var mine: BattleParticipantProjection = projection.participant(projection.player_id)
	if mine == null or mine.vitality == null:
		return false
	# Of what the bar can hold now (wounds lower it).
	var most: int = mine.vitality.effective if mine.vitality.effective > 0 else mine.vitality.maximum
	return most > 0 and mine.vitality.current > 0 and float(mine.vitality.current) <= float(most) * LOW_SHARE


func _on_move_requested(_action_id: StringName) -> void:
	_moves_chosen += 1


func _on_choice(_participant_id: StringName) -> void:
	choices_made += 1
