class_name KnockDefinition
extends RefCounted

## Native (京师·门; DECISIONS「叩门」): a `knock` service's door — which kind of house is behind it
## (a DoorAnswerTable) and the answers that are this door's alone (`own`, looked at before the
## table's: the 铁匠铺 with the 兵部's seal on it, the two houses beside the gaol).

## The DoorAnswerTable of its kind of house.
var answers_id: StringName
## This door's own answers; the first that holds is given instead of the table's.
var own: Array[DoorAnswerTable.Answer] = []


## {answers, own?: [{phases?, when?, answers: [..], serves?}]}.
static func from_record(reader: ContentRecordReader) -> KnockDefinition:
	var definition := KnockDefinition.new()
	definition.answers_id = StringName(reader.required_text("answers"))
	definition.own = DoorAnswerTable.read_answers(reader, "own")
	reader.finish()
	return definition


## Whether any of its own answers has the keeper sell through the door.
func serves() -> bool:
	return own.any(func(answer: DoorAnswerTable.Answer) -> bool: return answer.serves)
