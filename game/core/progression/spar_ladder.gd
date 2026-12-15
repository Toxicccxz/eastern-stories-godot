class_name SparLadder
extends RefCounted

## Each invitation is good for one friendly bout won against its named opponent.
## One person can have several story incarnations, never several places in the order.
class Rung:
	extends RefCounted
	var key: String
	var opponents: Array[StringName] = []
	var skill: StringName
	var hint: String
	var line: String
	var title: String

	func invitation() -> String:
		return "spar/invite/" + key

	func victory() -> String:
		return "spar/won/" + key

	func ranked() -> String:
		return "spar/ranked/" + key


var rungs: Array[Rung] = []


func add(reader: ContentRecordReader) -> void:
	var rung := Rung.new()
	rung.key = reader.required_text("id")
	reader.required_text("source")
	for id: String in reader.text_list("opponents"):
		rung.opponents.append(StringName(id))
	if rung.opponents.is_empty():
		reader.fail("opponents", "a bout needs an opponent")
	rung.skill = StringName(reader.required_text("skill"))
	rung.hint = reader.required_text("hint")
	rung.line = reader.required_text("line")
	rung.title = reader.text("title")
	reader.finish()
	rungs.append(rung)


func validate(npcs: Dictionary, skills: Dictionary, errors: Array[String]) -> void:
	var keys: Dictionary[String, bool] = {}
	for rung: Rung in rungs:
		if keys.has(rung.key) or not skills.has(rung.skill):
			errors.append("spar_ladder: repeated id or missing skill at " + rung.key)
		keys[rung.key] = true
		for id: StringName in rung.opponents:
			if not npcs.has(id):
				errors.append("spar_ladder: unknown opponent " + String(id))


func current(state: CharacterState) -> Rung:
	for rung: Rung in rungs:
		if not state.marks.has(rung.ranked()):
			return rung
	return null


func invited(state: CharacterState, id: StringName) -> bool:
	var rung: Rung = current(state)
	return rung != null and state.marks.has(rung.invitation()) and not state.marks.has(rung.victory()) and rung.opponents.has(id)


func may_ask(state: CharacterState, npc: NpcDefinition) -> bool:
	return not npc.dealings().is_fight_deferred() or invited(state, npc.definition_id)


## Called on the player's winning spar blow only. The notebook opens immediately.
## Registration and the next invitation wait for the player's return to the board.
func win(state: CharacterState, id: StringName, catalog: ContentCatalog) -> bool:
	if not invited(state, id):
		return false
	var rung: Rung = current(state)
	var skill: SkillDefinition = catalog.skill(rung.skill)
	var moves: CombatActionSet = skill.action_set()
	if moves == null and skill.kind == SkillDefinition.Kind.BASIC:
		moves = catalog.combat_actions().race_action_set(NpcCharacterStateFactory.HUMAN_RACE_ID)
	if moves != null:
		for action: CombatActionDefinition in moves.actions():
			MoveRecognition.note(state, action.action_id)
	state.marks[rung.victory()] = 1
	return true


## A visit can advance exactly one place. Marks, including the invitation in hand, save as usual.
func enter(state: CharacterState) -> Rung:
	var rung: Rung = current(state)
	if rung != null and state.marks.has(rung.victory()):
		state.marks.erase(rung.invitation())
		state.marks[rung.ranked()] = 1
		rung = current(state)
	if rung != null:
		state.marks[rung.invitation()] = 1
	return rung
