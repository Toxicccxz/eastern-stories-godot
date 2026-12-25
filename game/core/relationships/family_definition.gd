class_name FamilyDefinition
extends RefCounted

## A family (门派) by its ES2 family_name. Characters keep the ID (FamilyState);
## NPC records name the family as their create_family() does.
## 战斗拍数 D (DECISIONS「战斗拍数 D」, native): a family's schools may each have a guide
## (`guides`: the disciple who explains the school's way in their own words and spars three
## harmless rounds to show it) and the town's hearsay about them (`hearsay`: lines hung on
## other NPCs' 打听 topics, heard one by one). Lines may carry {requires}: the master's
## conditions (胆识 20、定力 20) read from his `apprentice.requires`, kept in one place.
var family_id: StringName
var display_name: String
var guides: Array[SchoolGuide] = []
var hearsay: Array[Hearsay] = []
## Where the guides and hearsay come from (native work, named in the data); "" for none.
var origin: String = ""
## The 百科's 门派 entry (DECISIONS「百科重写」): what a traveller hears of the family, shown once
## one of its people is met; `head_id` its head (an NPC id; "" none), named with `seat` (where
## they sit, player text) once that person is met too.
var intro: String = ""
var head_id: StringName = &""
var seat: String = ""
## Native (DECISIONS「请教一页」; first written for the 修炼帖, DECISIONS_HISTORY): what a master of
## the family asks on his 请教 page (`training.ask`) and says of a run made there (`training.lines`,
## one of them); a run of one of the family's own arts may have its own (`training.by_skill`: what
## this school's masters watch for in it). A family with none says nothing, in no other family's
## words.
var training_ask: String = ""
var training_lines: Array[String] = []
var training_skill_lines: Dictionary[StringName, Array] = {}
var training_source: String = ""
## 练功 四 (DECISIONS「入门的一问」): the question its master sends a newcomer off with (`question`);
## null: none.
var question: FamilyQuestion


## One school's guide: `npc_id` the disciple, `master_id` whose `requires` the lines quote,
## `teach` what 请教打法 says, `lesson` the three rounds' lines, the verdicts and the refusals.
class SchoolGuide:
	extends RefCounted
	var skill_id: StringName
	var npc_id: StringName
	var master_id: StringName
	var teach: Array[String] = []
	## The 打听 topic the guide answers with `teach` (请教打法 opens it).
	var teach_topic: String = ""
	## Said as each of the three rounds begins (fewer: the rest say nothing).
	var rounds: Array[String] = []
	## The one line after the rounds: the guide won a beat its way (`earned`), never did
	## (`not_earned`), or the player won one the same way (`player_earned`, first).
	var earned: String = ""
	var not_earned: String = ""
	var player_earned: String = ""
	## Why the guide will not spar now: the player is hurt, or of another family.
	var refuse_hurt: String = ""
	var refuse_family: String = ""
	## What the guide says taking the player on (a default when "").
	var accept: String = ""
	## 师娘彩蛋第二批 Z2 (DECISIONS「温芦雪与第八招」): a journal condition on the player for the
	## guide's two rows (请教打法, 拆招) to be offered at all; null: to everyone. A guide with one is
	## a school's second guide, for its own disciples further on (温芦雪 feeding her blade), not
	## the one the town points newcomers to (guide_for() passes it over).
	var when: JournalEntryDefinition = null
	## The mark the player gets once the lesson ended (any verdict), "" none; such a lesson is no
	## school's first look and leaves the 见识录's lesson line alone (CombatInsights.lesson_taken).
	var done_mark: String = ""
	## 师娘彩蛋 花紫会 H1 (DECISIONS「花紫会的打法：讨」): in the lesson the guide neither dodges nor
	## parries (`lesson.takes_blows`), so a newcomer's blows land on him — a school that wins its
	## hand by a blow taken (讨) could not show it to one who cannot hit.
	var takes_blows: bool = false
	## 师娘彩蛋 花紫会 H2 (DECISIONS「七娘与解缆」): a lesson with a goal (`lesson.goal`; 七娘's
	## 「讨三手」): its blows draw kee but leave no wound or condition (CombatRoundModifiers.spare_life);
	## it runs at most `goal_rounds` rounds and ends passed once the player won `goal_earned` hands
	## by the guide's school, failed once their kee is at or under `kee_floor_percent` of its most
	## (the guide's `earned` line) or the rounds ran out (`not_earned`). Passed: `pass_mark` and
	## the `player_earned` line; failed: `fail_mark`, which lapses as `retry_at` (a day phase)
	## begins — until then the guide says `refuse_again`. 0: an ordinary lesson.
	var goal_earned: int = 0
	var goal_rounds: int = 0
	var kee_floor_percent: int = 0
	var pass_mark: String = ""
	var fail_mark: String = ""
	var retry_at: StringName = &""
	var refuse_again: String = ""
	## 师娘彩蛋 番坊 G2 (DECISIONS「静与待潮」): a goal of waiting (`goal.wait`; 静's 「谁先出手谁输」):
	## the player who strikes the guide before the guide struck them has lost at once (the guide says
	## `struck_first`); once the guide struck, a blow of the player's in a round a held hand (蓄) came
	## to them passes it. `goal_earned` is then that one hand.
	var goal_waits: bool = false
	var struck_first: String = ""
	## 师娘彩蛋 花紫会 H2: the zone the lesson is given in ("" anywhere), what the guide says elsewhere,
	## and the popup row's label and hover ("" the 拆招 row's own).
	var at_zone: StringName = &""
	var refuse_elsewhere: String = ""
	var row: String = ""
	var row_hint: String = ""
	## 师娘彩蛋 番坊 T2 (DECISIONS「盾娘与展翼」): a goal of blows instead of hands (`goal.earned_blows`;
	## 莉维娅's 喂招): passed once the player landed this many blows, each drawing kee, with a hand the
	## guide's school won them — so the player's blows draw kee too (no wound) — instead of winning
	## `goal_earned` hands. A goal has one of the two.
	var goal_earned_blows: int = 0
	## 师娘彩蛋 番坊 T2: the one kind of move the guide plays in its lesson (`lesson.guide_moves`: 莉维娅
	## strikes only 重), off its school's line; &"" as ever.
	var guide_tag: StringName = &""

	func rounds_count() -> int:
		return rounds.size()

	## Whether the lesson has a goal (passed or failed) rather than three rounds to show.
	func has_goal() -> bool:
		return goal_earned > 0 or goal_earned_blows > 0

	## Whether the player's blows paid with the hand their school won draw kee in the lesson (a goal
	## of blows landed; the scheduler leaves the other blows harmless).
	func player_bleeds_guide() -> bool:
		return goal_earned_blows > 0

	## The rounds the lesson runs at most: its goal's, else `default_rounds` (the three).
	func lesson_rounds(default_rounds: int) -> int:
		return goal_rounds if has_goal() else default_rounds

	## Whether the guide's rows are offered to `state` (its `when` holds, or it has none).
	func offered_to(state: CharacterState) -> bool:
		if when == null:
			return true
		var no_temps: Dictionary[String, int] = {}
		var nothing_held: Dictionary[StringName, bool] = {}
		return state != null and JournalLog.holds(when, state, no_temps, nothing_held)


## One line of hearsay: said by `npc_id` when asked `topic` (as an inquiry rule put first on
## that topic), about `skill_id` ("" for a line that belongs to no school: the doctor's
## "no wound"); `asker_marks` the marks the asker must hold (the doctor reads the wound's
## school from `wounded_by/<skill>`).
class Hearsay:
	extends RefCounted
	var skill_id: StringName
	var npc_id: StringName
	## Another speaker of the same line, sharing its key (e.g. a daytime stallholder).
	var also_from: StringName = &""
	var topic: String
	var say: String
	var asker_marks: Array[String] = []
	## CombatInsights' key for having heard it (hearsay/<skill>/<n>); "" for a line of no school.
	var key: String = ""


func _init(p_family_id: StringName = &"", p_display_name: String = "") -> void:
	family_id = p_family_id
	display_name = p_display_name


## The guide of `skill_id` the town points newcomers to (one with no `when`), or null.
## What a master of the family says of a run made on his 请教 page: one of the lines for the art
## the run was about (`skill_id`, &"" none) where the family has some, else of its general
## ones; "" where it has none. `turn` picks among them (nothing is drawn).
func training_line(skill_id: StringName, turn: int) -> String:
	var lines: Array = training_skill_lines.get(skill_id, [])
	if lines.is_empty():
		lines = training_lines
	return "" if lines.is_empty() else String(lines[posmod(turn, lines.size())])


func guide_for(skill_id: StringName) -> SchoolGuide:
	for guide: SchoolGuide in guides:
		if guide.skill_id == skill_id and guide.when == null:
			return guide
	return null


static func from_record(reader: ContentRecordReader) -> FamilyDefinition:
	var definition := FamilyDefinition.new(StringName(reader.required_text("id")), reader.required_text("name"))
	definition.origin = reader.text("origin")
	definition.intro = reader.text("intro")
	definition.head_id = StringName(reader.text("head"))
	definition.seat = reader.text("seat")
	if definition.seat.is_empty() != definition.head_id.is_empty():
		reader.fail("seat", "a head and their seat go together")
	var training: ContentRecordReader = reader.child("training")
	if training != null:
		definition.training_source = training.required_text("source")
		definition.training_ask = training.text("ask")
		definition.training_lines = training.text_list("lines")
		for record: ContentRecordReader in training.children("by_skill"):
			definition.training_skill_lines[StringName(record.required_text("skill"))] = record.text_list("lines")
			record.finish()
		training.finish()
	var asked: ContentRecordReader = reader.child("question")
	if asked != null:
		definition.question = FamilyQuestion.from_record(asked, definition.family_id)
	for record: ContentRecordReader in reader.children("guides"):
		var guide := SchoolGuide.new()
		guide.skill_id = StringName(record.required_text("skill"))
		guide.npc_id = StringName(record.required_text("npc"))
		guide.master_id = StringName(record.text("master"))
		guide.teach = record.text_list("teach")
		guide.teach_topic = record.text("teach_topic", "打法")
		if record.has("when"):
			guide.when = JournalEntryDefinition.new()
			JournalEntryDefinition.read_when(record, guide.when)
		if guide.teach.is_empty():
			record.fail("teach", "the guide needs lines to teach")
		var lesson: ContentRecordReader = record.child("lesson")
		if lesson != null:
			guide.rounds = lesson.text_list("rounds")
			guide.earned = lesson.text("earned")
			guide.not_earned = lesson.text("not_earned")
			guide.player_earned = lesson.text("player_earned")
			guide.refuse_hurt = lesson.text("refuse_hurt")
			guide.refuse_family = lesson.text("refuse_family")
			guide.accept = lesson.text("accept")
			guide.done_mark = lesson.text("done_mark")
			guide.takes_blows = lesson.boolean("takes_blows", false)
			guide.at_zone = StringName(lesson.text("at_zone"))
			guide.refuse_elsewhere = lesson.text("refuse_elsewhere")
			if guide.at_zone.is_empty() != guide.refuse_elsewhere.is_empty():
				lesson.fail("at_zone", "a zone the lesson is given in and what the guide says elsewhere go together")
			guide.row = lesson.text("row")
			guide.row_hint = lesson.text("row_hint")
			guide.guide_tag = StringName(lesson.text("guide_moves"))
			if not guide.guide_tag.is_empty() and not CombatMoveTags.ALL.has(guide.guide_tag):
				lesson.fail("guide_moves", "a move tag (quick, heavy, feint, guard)")
			var goal: ContentRecordReader = lesson.child("goal")
			if goal != null:
				guide.goal_earned = goal.integer("earned", 0)
				guide.goal_earned_blows = goal.integer("earned_blows", 0)
				if (guide.goal_earned > 0) == (guide.goal_earned_blows > 0):
					goal.fail("earned", "a goal of hands won (earned) or of blows landed with them (earned_blows), one of the two")
				guide.goal_rounds = goal.required_integer("rounds")
				guide.kee_floor_percent = goal.required_integer("kee_floor_percent")
				guide.pass_mark = goal.required_text("pass_mark")
				guide.fail_mark = goal.required_text("fail_mark")
				guide.retry_at = StringName(goal.required_text("retry_at"))
				guide.refuse_again = goal.required_text("refuse_again")
				guide.goal_waits = goal.boolean("wait", false)
				guide.struck_first = goal.text("struck_first")
				if guide.goal_waits != not guide.struck_first.is_empty():
					goal.fail("struck_first", "a goal of waiting and what the guide says to one who struck first go together")
				if guide.goal_waits and guide.goal_earned != 1:
					goal.fail("earned", "a goal of waiting is the one held hand")
				if guide.goal_rounds < maxi(1, maxi(guide.goal_earned, guide.goal_earned_blows)):
					goal.fail("rounds", "a goal of hands won, one a round at most, within its rounds")
				if guide.kee_floor_percent <= 0 or guide.kee_floor_percent >= 100:
					goal.fail("kee_floor_percent", "a percent from 1 to 99")
				goal.finish()
			if guide.rounds.is_empty() or guide.earned.is_empty() or guide.not_earned.is_empty():
				lesson.fail("", "needs rounds, earned and not_earned")
			if guide.has_goal() and guide.player_earned.is_empty():
				lesson.fail("player_earned", "a lesson with a goal says player_earned once it is passed")
			lesson.finish()
		if guide.when == null and definition.guide_for(guide.skill_id) != null:
			record.fail("skill", "'%s' already has a guide" % guide.skill_id)
		definition.guides.append(guide)
		record.finish()
	var counts: Dictionary[StringName, int] = {}
	for record: ContentRecordReader in reader.children("hearsay"):
		var line := Hearsay.new()
		line.skill_id = StringName(record.text("skill"))
		line.npc_id = StringName(record.required_text("npc"))
		line.also_from = StringName(record.text("also_from"))
		if line.also_from == line.npc_id:
			record.fail("also_from", "the same speaker twice")
		line.topic = record.required_text("topic")
		line.say = record.required_text("say")
		line.asker_marks = record.text_list("asker_marks")
		if not line.skill_id.is_empty():
			counts[line.skill_id] = counts.get(line.skill_id, 0) + 1
			line.key = "%s%s/%d" % [CombatInsights.HEARSAY, line.skill_id, counts[line.skill_id]]
		definition.hearsay.append(line)
		record.finish()
	reader.finish()
	return definition
