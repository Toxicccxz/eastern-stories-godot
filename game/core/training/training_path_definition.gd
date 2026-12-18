class_name TrainingPathDefinition
extends RefCounted

## Native (练功 三; DECISIONS「修炼帖」): one way to spend a visit to a teacher
## (data/common/training_paths.json), offered on the 请教 page as a road rather than a skill:
## 「封山剑法再进一层」, 「少挨几下」, 「打牢内功」, 「都补上」. A path gathers the skills the teacher
## teaches by the use they serve (a basic skill is its own use; a school's skill belongs under the
## use the student has it enabled on, else the first it can serve); TrainingPlan then says what a
## run along it comes to. It changes no rule: every lesson and practice is the command it was.

var path_id: StringName
## Where it comes from (native work, named in the data).
var source: String = ""
## Player text; {skill} is the skill an `each` path is about.
var title: String = ""
## The uses whose skills the path gathers (none for a `whole` path).
var uses: Array[StringName] = []
## One path for each of the teacher's school skills under those uses (and for each basic skill
## among them no school skill stands on): its title names the skill.
var each: bool = false
## Every skill the teacher teaches; offered only when the potential at hand likely pays for all of
## it (no choice is made up where none has to be made).
var whole: bool = false


static func from_record(reader: ContentRecordReader) -> TrainingPathDefinition:
	var path := TrainingPathDefinition.new()
	path.path_id = StringName(reader.required_text("id"))
	path.source = reader.required_text("source")
	path.title = reader.required_text("title")
	for use: String in reader.text_list("uses"):
		path.uses.append(StringName(use))
	path.each = reader.boolean("each", false)
	path.whole = reader.boolean("whole", false)
	if path.whole != path.uses.is_empty():
		reader.fail("uses", "a path gathers the skills of its uses, or (whole) every skill")
	if path.each != path.title.contains("{skill}"):
		reader.fail("title", "an `each` path names its {skill}, the others none")
	return path
