class_name TipWorld
extends RefCounted

## What the player's own state brings a 新手提示 for (新手提示 C; DECISIONS「新手提示」): the
## moments of TipDefinition.SHOWS_ON that are read from the character and the session, not from a
## window — 实战经验 rising, 精气神 worn down, 食物 and 饮水 running low, being a ghost, the
## 已自动存档 line. It reads; it changes nothing.

## 精, 气 or 神 at or under this share of what it can come back to (its 有效 value: a wound
## lowers that, and resting does not mend it) is worn (the `worn` moment).
const WORN_SHARE: float = 0.6
## 食物 or 饮水 at or under this share of what the body holds is low (the `supplies_low` moment).
## Nothing is lost before either is gone (CharacterRecovery.apply_tick()): the tip comes early
## enough to act on.
const LOW_SUPPLIES_SHARE: float = 0.2
## The 已自动存档 line is gone in a few seconds (MessageToasts); its tip's moment lasts this long
## after it was last seen, the time a board takes to be read.
const SAVED_LINGER_SECONDS: float = 20.0

var _ui: SharedGameplayUI
## The character watched, and their 实战经验 as last read.
var _watched: WeakRef
var _experience: int = 0
## 实战经验 rose since this character was first read (the `gained` moment, for this run).
var _gained: bool = false
## Seconds left of the `autosaved` moment.
var _saved_left: float = 0.0


func _init(ui: SharedGameplayUI) -> void:
	_ui = ui


## Each frame: what is told by a change is read (实战经验 rising, the 已自动存档 line coming).
func tick(delta: float) -> void:
	var state: CharacterState = _state()
	if state == null:
		_saved_left = 0.0
		return
	if _ui.toasts().shown_texts().has(_ui.tr(AutosaveNotice.SAVED_LINE)):
		_saved_left = SAVED_LINGER_SECONDS
	else:
		_saved_left = maxf(0.0, _saved_left - delta)
	if _watched == null or _watched.get_ref() != state:
		# Another character (a new game, a load): nothing gained yet.
		_watched = weakref(state)
		_gained = false
		_saved_left = 0.0
	elif state.progression.combat_experience > _experience:
		_gained = true
	_experience = state.progression.combat_experience


## Whether the player's state is at `moment` now (the ones above of TipDefinition.SHOWS_ON).
func at(moment: StringName) -> bool:
	var state: CharacterState = _state()
	if state == null:
		return false
	match moment:
		&"gained":
			return _gained and not state.ghost
		&"worn":
			return not state.ghost and [state.essence, state.vitality, state.spirit].any(_worn)
		&"supplies_low":
			var holds: int = CharacterRecovery.maximum_food_capacity(_ui.session().player_runtime().body_facts.body_weight)
			var low: float = float(holds) * LOW_SUPPLIES_SHARE
			return not state.ghost and holds > 0 and (float(state.recovery.food) <= low or float(state.recovery.water) <= low)
		&"ghost":
			return state.ghost and _ui.session().player_life_flow().phase == PlayerLifeFlow.Phase.NONE
		&"autosaved":
			return _saved_left > 0.0 and not state.ghost
	return false


## How many lessons' worth of 潜能 the player has spent (a `taught` tip counts from its showing).
func lessons() -> int:
	var state: CharacterState = _state()
	return 0 if state == null else state.progression.potential_spent


func _worn(resource: CharacterResourceState) -> bool:
	return resource.effective > 0 and float(resource.current) <= float(resource.effective) * WORN_SHARE


## The player's character, or null (no world yet).
func _state() -> CharacterState:
	var session: WorldSessionController = _ui.session()
	if session == null or not session.is_initialized() or session.player_runtime() == null:
		return null
	return session.player_runtime().state
