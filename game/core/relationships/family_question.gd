class_name FamilyQuestion
extends RefCounted

## 练功 四 (DECISIONS「入门的一问」, native; owner 2026-12-17, plan 练功_计划 §6.1): the one question
## a school's master sends a newcomer off with, and what comes of it — four moments tied by marks,
## each told once:
## - asked: the lesson of `asker_id` that first gives the player `skill_id` (its level from 0)
##   ends with `ask` (`asked_mark`);
## - answered: the first spar with `answerer_id` that ends after that, whoever won, is answered
##   on the spot — `answer_missed` when a blow of his at the player missed in that very spar
##   (CombatSparSummary.missed: a true record), `answer` when none did or none is known
##   (`answered_mark`);
## - echoed: after that, the first beat the player wins the way of `echo_skill_id` (封山剑法's 隙:
##   an enemy's move missed) floats `echo` over the fight, which does not stop (`echoed_mark`);
## - the master's word on their next meeting is his own greeting rule (the NPC's `greeting`,
##   asking `echoed_mark`).
## One who never heard a line hears none of what follows it: nothing here is told to a save that
## was past the first lesson already, and the answer is a fellow disciple's (the player still of
## the family). It gives nothing and gates nothing.

var family_id: StringName
var source: String = ""
var asker_id: StringName
var skill_id: StringName
var ask: String = ""
var asked_mark: String = ""
var answerer_id: StringName
var answer_missed: String = ""
var answer: String = ""
var answered_mark: String = ""
var echo_skill_id: StringName
var echo: String = ""
var echoed_mark: String = ""


## A lesson of `teacher_id` took `learned_id` from `before` to `after`: the master asks now.
func asks(state: CharacterState, teacher_id: StringName, learned_id: StringName, before: int, after: int) -> bool:
	return (
		state != null and teacher_id == asker_id and learned_id == skill_id and before <= 0 and after > 0
		and state.family.family_id == family_id and not _has(state, asked_mark)
	)


## A spar with `opponent_id` ended: he answers now.
func answers(state: CharacterState, opponent_id: StringName) -> bool:
	return (
		state != null and opponent_id == answerer_id and state.family.family_id == family_id
		and _has(state, asked_mark) and not _has(state, answered_mark)
	)


## What he answers: a blow of his `missed` in that spar, or none did.
func answer_for(missed: bool) -> String:
	return answer_missed if missed else answer


## The player, whose school in the fight is `school_id`, won a beat its way: the answer comes back.
func echoes(state: CharacterState, school_id: StringName) -> bool:
	return state != null and school_id == echo_skill_id and _has(state, answered_mark) and not _has(state, echoed_mark)


static func _has(state: CharacterState, mark: String) -> bool:
	return state.marks.get(mark, 0) != 0


static func from_record(reader: ContentRecordReader, p_family_id: StringName) -> FamilyQuestion:
	var question := FamilyQuestion.new()
	question.family_id = p_family_id
	question.source = reader.required_text("source")
	question.asker_id = StringName(reader.required_text("asker"))
	question.skill_id = StringName(reader.required_text("skill"))
	question.ask = reader.required_text("ask")
	question.asked_mark = reader.required_text("asked_mark")
	question.answerer_id = StringName(reader.required_text("answerer"))
	question.answer_missed = reader.required_text("answer_missed")
	question.answer = reader.required_text("answer")
	question.answered_mark = reader.required_text("answered_mark")
	question.echo_skill_id = StringName(reader.required_text("echo_skill"))
	question.echo = reader.required_text("echo")
	question.echoed_mark = reader.required_text("echoed_mark")
	var marks: Array[String] = [question.asked_mark, question.answered_mark, question.echoed_mark]
	if marks[0] == marks[1] or marks[1] == marks[2] or marks[0] == marks[2]:
		reader.fail("asked_mark", "the three marks are three different ones")
	reader.finish()
	return question
