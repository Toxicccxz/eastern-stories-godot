class_name DoorAnswerTable
extends RefCounted

## Native (京师·门; DECISIONS「叩门」): what a shut door answers to a knock, by the kind of house
## behind it — common/door_answers.json's `door_answers`, shared by every town. ES2 has no such
## thing: a door the player cannot go through there says nothing at all. A table is a list of
## answers, the first whose hour (`phases`) and condition (`when`) hold being the one given; each
## holds a few wordings, and a door gives the same one all through one phase of the day (picked by
## the door and the phase, drawing from no stream), so a knock decides nothing and saves nothing.


class Answer:
	extends RefCounted
	## The day's phases it is given in; empty: any hour.
	var phases: Array[StringName] = []
	## Who gets it; null: anyone.
	var when: JournalEntryDefinition = null
	## Its wordings.
	var lines: Array[String] = []
	## The keeper behind the door sells through it: after the line, their shop page opens
	## (KnockDefinition.keeper_spawn_id's vendor).
	var serves: bool = false


var table_id: StringName
var answers: Array[Answer] = []
## What a second knock in the same phase of the day gets.
var again_say: String = ""
var legacy_source: String = ""


## {id, answers: [{phases?, when?, answers: [..], serves?}], again_say, legacy_source}.
static func from_record(reader: ContentRecordReader) -> DoorAnswerTable:
	var table := DoorAnswerTable.new()
	table.table_id = StringName(reader.required_text("id"))
	table.answers = read_answers(reader, "answers")
	table.again_say = reader.required_text("again_say")
	table.legacy_source = reader.required_text("legacy_source")
	if table.answers.is_empty():
		reader.fail("answers", "a door answers something")
	reader.finish()
	return table


## The answers under `key`: [{phases?, when?, answers: [..], serves?}].
static func read_answers(reader: ContentRecordReader, key: String) -> Array[Answer]:
	var result: Array[Answer] = []
	for record: ContentRecordReader in reader.children(key):
		var answer := Answer.new()
		for phase_id: String in record.text_list("phases"):
			answer.phases.append(StringName(phase_id))
		if record.has("when"):
			answer.when = JournalEntryDefinition.new()
			JournalEntryDefinition.read_when(record, answer.when, "when")
		answer.lines = record.text_list("answers")
		if answer.lines.is_empty():
			record.fail("answers", "an answer has a wording")
		answer.serves = record.boolean("serves", false)
		# An authoring note; not shown.
		record.text("note")
		record.finish()
		result.append(answer)
	return result


## The first of `answers` given at `phase_id` to one for whom `holds` (JournalEntryDefinition ->
## bool) says its condition holds; null none.
static func pick(from: Array[Answer], phase_id: StringName, holds: Callable) -> Answer:
	for answer: Answer in from:
		if not answer.phases.is_empty() and not answer.phases.has(phase_id):
			continue
		if answer.when != null and not (holds.is_valid() and bool(holds.call(answer.when))):
			continue
		return answer
	return null


## The wording `answer` gives at the door `door_id` in `phase_id`: the same one all that phase.
static func line(answer: Answer, door_id: StringName, phase_id: StringName) -> String:
	if answer == null or answer.lines.is_empty():
		return ""
	return answer.lines[absi(hash([String(door_id), String(phase_id)])) % answer.lines.size()]
