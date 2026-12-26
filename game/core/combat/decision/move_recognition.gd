class_name MoveRecognition
extends RefCounted

## 识招 (战斗决策层 4, DECISIONS「战斗内容」; 点子库 §4「识招与见识录」): the player reads an enemy
## move's tag (「起手：重」) once they have watched it used `recognise_after` times in fights
## they were in; until then the card says 「起手：？」. The moves of the player's own schools
## (a skill they have a level in), their race's and those of any weapon skill they have
## learned are known. `CharacterState.known_moves` counts the uses (saved).

## What one character reads, for many questions asked at once: the battle panel asks of every
## enemy's next move and school each frame, and the tables of the player's own moves are looked
## up once for all of them. Good only while nothing changes the character (one frame's read).
class Reader:
	extends RefCounted
	var _state: CharacterState
	var _rules: CombatDecisionRules
	var _catalog: ContentCatalog
	var _own: Array[CombatActionSet] = []
	var _own_read: bool = false

	func _init(state: CharacterState, rules: CombatDecisionRules, catalog: ContentCatalog) -> void:
		_state = state
		_rules = rules
		_catalog = catalog

	## MoveRecognition.recognised().
	func recognised(action: CombatActionDefinition) -> bool:
		if action == null or _rules == null or _rules.recognise_after <= 0:
			return true
		return is_own(action.action_id) or MoveRecognition.times_seen(_state, action.action_id) >= _rules.recognise_after

	## MoveRecognition.style_known().
	func style_known(skill: SkillDefinition) -> bool:
		if skill == null or skill.action_set() == null:
			return false
		if _rules == null or _rules.recognise_after <= 0:
			return true
		var seen: int = 0
		for action_id: StringName in skill.action_set().action_ids():
			if is_own(action_id):
				return true
			seen += MoveRecognition.times_seen(_state, action_id)
		return seen >= _rules.recognise_after + 1

	## MoveRecognition.is_own(), of the move `action_id`.
	func is_own(action_id: StringName) -> bool:
		if not _own_read:
			_own_read = true
			_own = MoveRecognition._own_sets(_state, _catalog)
		for set: CombatActionSet in _own:
			if set.has_action(action_id):
				return true
		return false


## Counts one use of `action_id` watched by the player. Returns the count now.
static func note(state: CharacterState, action_id: StringName) -> int:
	if state == null or action_id.is_empty():
		return 0
	var key: String = String(action_id)
	state.known_moves[key] = state.known_moves.get(key, 0) + 1
	return state.known_moves[key]


## A complete street demonstration gives one observation per move, once per show.
static func demonstration(state: CharacterState, skill: SkillDefinition, mark: String) -> bool:
	if state == null or skill == null or skill.action_set() == null or mark.is_empty() or state.marks.has(mark):
		return false
	for action: CombatActionDefinition in skill.action_set().actions():
		note(state, action.action_id)
	state.marks[mark] = 1
	return true


static func times_seen(state: CharacterState, action_id: StringName) -> int:
	return 0 if state == null else state.known_moves.get(String(action_id), 0)


## Whether the player reads `action`'s tag: the knob off (0), their own, or watched enough.
static func recognised(state: CharacterState, action: CombatActionDefinition, rules: CombatDecisionRules, catalog: ContentCatalog) -> bool:
	return Reader.new(state, rules, catalog).recognised(action)


## Whether the move is one of the player's own: a school they have a level in, their race's
## moves, or the verbs of a weapon skill they have learned.
static func is_own(state: CharacterState, action: CombatActionDefinition, catalog: ContentCatalog) -> bool:
	return action != null and Reader.new(state, null, catalog).is_own(action.action_id)


## The tables is_own() looks the player's own moves up in.
static func _own_sets(state: CharacterState, catalog: ContentCatalog) -> Array[CombatActionSet]:
	var sets: Array[CombatActionSet] = []
	if state == null or catalog == null:
		return sets
	for skill_id: StringName in state.skills.raw_skill_ids():
		if state.skills.raw_level(skill_id) <= 0:
			continue
		var skill: SkillDefinition = catalog.skill(skill_id)
		if skill == null:
			continue
		if skill.action_set() != null:
			sets.append(skill.action_set())
		if skill.kind == SkillDefinition.Kind.BASIC:
			sets.append(catalog.combat_actions().weapon_action_set(skill_id))
	var race: CombatActionSet = catalog.combat_actions().race_action_set(NpcCharacterStateFactory.HUMAN_RACE_ID)
	if race != null:
		sets.append(race)
	return sets


## 战斗拍数 B (计划 D's 见识录, the first step): whether the player reads a school's 打法词 — the
## school is their own, or they have watched its moves one more time than 识招 asks
## (recognise_after + 1, the third time at 2) over all its moves together; the knob off: always.
static func style_known(state: CharacterState, skill: SkillDefinition, rules: CombatDecisionRules, catalog: ContentCatalog) -> bool:
	return Reader.new(state, rules, catalog).style_known(skill)


## The tag the counter ring says beats `tag`, &"" for 平.
static func weakness(tag: StringName) -> StringName:
	for other: StringName in CombatMoveTags.ALL:
		if CombatMoveTags.beats(other, tag):
			return other
	return CombatMoveTags.NONE
