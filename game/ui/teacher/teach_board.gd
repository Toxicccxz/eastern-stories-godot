class_name TeachBoard
extends RefCounted

## Native (请教一页 二; DECISIONS「请教一页」): what a master's 请教 page shows, read once from the
## world as it stands — a tile for every skill he teaches (what a lesson or a practice does for it
## now, at what price, and what is in the way where nothing does), the columns they stand in (a
## basic skill over the school's art used with it), and what 「请师父安排」 takes (TrainingPlan) with
## what it comes to. The page draws this and asks again once something changed; nothing is changed
## or drawn by looking.

enum Mark {
	## It rises now: the potential pays a whole level, or practice raises it.
	RISES,
	## A lesson would raise it; the potential at hand does not pay the whole level.
	SHORT,
	## As high as it goes for now (实战经验, the teacher's own level, its basic skill …).
	TOP,
	## It cannot be learned now: the skill's own condition, or he does not teach it to this student.
	LOCKED,
}


## One skill of the page.
class Tile:
	extends RefCounted
	var skill_id: StringName
	var skill: SkillDefinition
	## A school's art (the dark tile under its basic skill).
	var art: bool = false
	## The picture it shows (BattlePictures: the kind of its basic skill).
	var picture: StringName = &""
	var level: int = 0
	var quote: LearnQuote
	var mark: Mark = Mark.TOP
	## A school's art with a practice of its own, once it has a level: practice raises it for no
	## potential as far as its basic skill stands (`offer`); a lesson beside that buys a level.
	var practised: bool = false
	## A lesson raises it now (the teacher's quote goes further than it stands), and what is at hand
	## pays that whole level (the potential; with no rest to take, the 精 too: `worn` where that is
	## what fails); the level's price in potential (0: none to be had, or not told beforehand) and
	## what is missing of it.
	var lesson: bool = false
	var paid: bool = false
	var worn: bool = false
	var price: int = 0
	var short: int = 0
	## `worn`, and a rest would not pay the level either: it is dearer than all the 精 there is, so
	## it asks a rest on the way, which a run with none to take does not have.
	var long: bool = false
	## Why the lesson's plate cannot be pressed where it is not the potential that is `short` (worn,
	## no price to tell), for a tile that shows a practice plate beside it; "" else.
	var lesson_why: String = ""
	## The practice that raises it now (null: none), as far as it takes it (`offer.ceiling`) and the
	## game minutes its rests take; for a practised art that a lesson raises and practice does not,
	## why practice does not (in the shown language; "" unsaid).
	var offer: PracticeOffer
	var minutes: int = 0
	var no_practice: String = ""
	## 打坐 (冥思) beside him towards the maximum 内力 (法力) that opens what holds it: what it comes to
	## (null: none to be had now), which of the two, and what keeps it short of that ("" nothing).
	var sit: CultivationEstimate
	var sit_kind: TrainingRun.Kind = TrainingRun.Kind.EXERCISE
	var sit_note: String = ""
	## A school's art not learned yet, with a practice of its own: a lesson gives its first level,
	## practice the rest.
	var opens: bool = false
	## How high it goes now: by lessons the teacher's quote, by practice its basic skill (the
	## higher of the two where both raise it).
	var top: int = 0
	## The level 「请师父安排」 takes it to (its own: not this time).
	var arranged: int = 0
	## Where nothing raises it: what is in the way, in the shown language ("" unsaid); and the
	## same without what the player has now, for the line that counts the locks ("": as `why`).
	var why: String = ""
	var brief: String = ""

	func lock_line() -> String:
		return why if brief.is_empty() else brief


## A column of the page: a basic skill and the art under it. A basic skill's second art stands in
## a column of its own beside it (`basic` null).
class Column:
	extends RefCounted
	var basic: Tile
	var art: Tile

	func tiles() -> Array[Tile]:
		var out: Array[Tile] = []
		for tile: Tile in [basic, art]:
			if tile != null:
				out.append(tile)
		return out


# TRANSLATORS: 请教 page, under a skill pointed at that goes no higher for now: lessons past this level want {need} 实战经验 (combat experience), the player has {have}.
const WHY_EXPERIENCE: String = "再往上：实战经验到 {need}（现在 {have}）"
# TRANSLATORS: 请教 page, under a skill pointed at: the teacher {npc} is no higher in it than the player.
const WHY_TEACHER: String = "{npc}就会到这一级"
# TRANSLATORS: 请教 page, under a skill pointed at: the player betrayed a school before, so {npc} teaches it no further.
const WHY_BETRAYAL: String = "背叛过师门：{npc}只教到这一级"
# TRANSLATORS: 请教 page, under a skill pointed at: the player is not {npc}'s own apprentice, who teaches it no further.
const WHY_NOT_DIRECT: String = "不是嫡传弟子：{npc}只教到这一级"
# TRANSLATORS: 请教 page, why a skill is locked: it is taught once the player's maximum 内力 (inner force) is {need}.
const WHY_FORCE: String = "内力上限到 {need} 再教"
# TRANSLATORS: the same for the maximum 法力 (mana).
const WHY_MANA: String = "法力上限到 {need} 再教"
# TRANSLATORS: 请教 page, why a skill is locked: it is taught once another skill {skill} is at level {need}.
const WHY_SKILL: String = "{skill}到 {need} 级再教"
# TRANSLATORS: 请教 page, under a locked skill pointed at: {why} its condition (内力上限到 50 再教 …), {have} what the player has of it now.
const WHY_NOW: String = "{why}（现在 {have}）"
# TRANSLATORS: 请教 page, under a skill pointed at which {npc} does not teach this player now.
const WHY_NOT_TAUGHT: String = "{npc}现在不教你这一门"
# TRANSLATORS: 请教 page, why a skill is locked: its teacher teaches only the disciples of his school {family} (封山派 …), and the player is not one.
const WHY_FAMILY: String = "只教{family}弟子"
# TRANSLATORS: 请教 page, why a skill is locked: the teacher {npc}, of the player's own school, teaches only those he took as apprentices himself.
const WHY_OWN: String = "{npc}只教自己的徒弟"
# TRANSLATORS: 请教 page, under such a lock where the teacher takes apprentices: 「拜师」 is the row of that name on the same window (write it as that row is translated).
const WAY_APPRENTICE: String = "想学就先拜师：见这个窗口的「拜师」"
# TRANSLATORS: 请教 page, under a school's art pointed at that is as high as its basic skill {basic}: practice raises it only once {basic} is higher.
const WHY_BASIC: String = "和{basic}一样高了：{basic}先往上，它才练得动"
# TRANSLATORS: 请教 page, under a school's art pointed at that the player has learned but put to no use (激发, on the 武学 page): practice needs that.
const WHY_NOT_ENABLED: String = "还没激发：到武学页激发了才练得动"
# TRANSLATORS: 请教 page, under a school's art pointed at: practising it wants a maximum 内力 of {need}; the player's is {have}.
const WHY_PRACTICE_FORCE: String = "练它要内力上限 {need}（现在 {have}）"
# TRANSLATORS: the same for 法力 (mana).
const WHY_PRACTICE_MANA: String = "练它要法力上限 {need}（现在 {have}）"
# TRANSLATORS: 请教 page, under a school's art pointed at: practising it further takes {need} 内力 at hand; the player has {have} left.
const WHY_PRACTICE_SPENT: String = "内力不够往上练：要 {need}（现在 {have}）"
# TRANSLATORS: the same for 法力 (mana).
const WHY_PRACTICE_SPENT_MANA: String = "法力不够往上练：要 {need}（现在 {have}）"
# TRANSLATORS: 请教 page, under the line before: where the 内力 comes from (打坐 is the sitting practice on the 武学 page).
const WAY_EXERCISE: String = "打坐：内力回来了再练"
# TRANSLATORS: the same for 法力 (冥思 is the meditation on the 武学 page).
const WAY_MEDITATE: String = "冥思：法力回来了再练"
# TRANSLATORS: 请教 page, under a skill pointed at that a lesson would raise, with no price to tell: there is no potential left.
const WHY_NO_POTENTIAL: String = "潜能用完了"
# TRANSLATORS: 请教 page, under a skill pointed at: the player is too tired for a whole level of it and cannot rest beside the master now (the line under it says why and where to rest).
const WHY_WORN: String = "累了：歇过才往上得去"
# TRANSLATORS: 请教 page, under a skill pointed at: its next level takes more 精 (or 气, 神) than the player has even rested, so it needs a rest on the way, and no rest can be taken beside the master now (the line under it says why).
const WHY_LONG: String = "这一级一口气上不去：中途得歇"
# TRANSLATORS: 请教 page, under the line before, while a timed errand keeps the player from resting here: come back once the errand is done.
const WAY_AFTER_TASK: String = "有限时的差事在身，这里不歇：差事了结再来"

# TRANSLATORS: 请教 page, what to do next: {skill} on this page is locked for want of 内力; pointing at its tile shows the plate {plate} (打坐到 50: write it as that plate is translated).
const NEXT_SIT: String = "指一下「{skill}」：在这儿{plate}"
# TRANSLATORS: 请教 page, after a run that opened a lock: {skill} can be learned now.
const OPENED: String = "{skill}开了锁"
# TRANSLATORS: the same with several: {count} skills (a number) can be learned now.
const OPENED_MANY: String = "{count}门开了锁"

# TRANSLATORS: 请教 page, what the big plate 「请师父安排」 does, with no skill pointed at: {count} skills (a number) each reach level {level}.
const PLATE_ALL: String = "{count}门各学到 {level} 级"
# TRANSLATORS: the same when they end at different levels: {count} skills rise, the highest to {level}.
const PLATE_MIXED: String = "{count}门往上学，最高到 {level} 级"
# TRANSLATORS: the same for one skill: {skill} reaches level {level}.
const PLATE_ONE: String = "{skill}学到 {level} 级"
# TRANSLATORS: 请教 page, with no skill pointed at: {count} skills are locked, all for the one reason {why} (内力上限到 50 再教 …).
const LOCKS_WHY: String = "{count}门上了锁：{why}"
# TRANSLATORS: the same when their reasons differ: pointing at one says why.
const LOCKS: String = "{count}门上了锁（指一下看为什么）"
# TRANSLATORS: 请教 page, with no skill pointed at and nothing for the big plate to do: no potential pays a whole level; the cheapest is {short} short.
const PLATE_SHORT: String = "潜能不够再学一整级（最少还差 {short}）"
# TRANSLATORS: 请教 page, with no skill pointed at and nothing for the big plate to do: everything is as high as it goes for now.
const PLATE_DONE: String = "眼下都学到头了（指一格看为什么）"
# TRANSLATORS: 请教 page, with no skill pointed at and nothing for the big plate to do, while one skill it never arranges ({skill}: 读书识字 …) can still be learned from its own tile.
const PLATE_OUTSIDE_ONE: String = "眼下只有{skill}还能学：它不在安排里，指它那一格"
# TRANSLATORS: the same with several such skills ({count}: a number).
const PLATE_OUTSIDE: String = "眼下还能学的{count}门不在安排里：指一格来学"
# TRANSLATORS: 请教 page, beside the big plate: {left} potential left after it, about {time} (三个半时辰 …) of game time.
const PLATE_AFTER: String = "余 {left} · 约{time}"
# TRANSLATORS: the same when it takes no time worth telling.
const PLATE_LEFT: String = "余 {left}"
# TRANSLATORS: the same with no room for the potential left: about {time}.
const PLATE_TIME: String = "约{time}"
# TRANSLATORS: 请教 page, with no skill pointed at: what the big plate does ({line}: 七门各学到 3 级 …) and about how long it takes ({time}: 三个半时辰 …), where there is no room for the time beside the plate.
const PLATE_LINE_TIME: String = "{line} · 约{time}"

## The teacher's name, the potential at hand and the 实战经验.
var teacher_name: String = ""
var potential: int = 0
var experience: int = 0
## A run begun here has no rest to take now (a timed errand, no water: LessonTrial.Rests.NONE): a
## plate does what the 精, 气 and 神 at hand pay, a whole level or none (`_rest_way`: where a rest
## is to be had all the same, a line of the run's own; "" unsaid).
var unrested: bool = false
var _rest_way: String = ""
## It is a timed errand that holds the rests back (TrainingRun.rest_held_back()).
var _errand: bool = false
## The teacher teaches the player none of it (not his student, not of his school): every tile is
## locked for that, and the page says it once.
var refused: bool = false
## The tiles in the teacher's order, and by skill.
var tiles: Array[Tile] = []
var columns: Array[Column] = []
## 「请师父安排」: the plan, what it comes to, and the skills that rise (in the plan's order).
var plan: TrainingPlan
var estimate: TrainingPlan.Estimate
var rising: Array[StringName] = []

var _teacher: TeacherService
var _by_id: Dictionary[StringName, Tile] = {}
var _chart: MartialChart
var _away: Array[StringName] = []
var _ways: Dictionary[StringName, String] = {}
var _tops: Dictionary[StringName, LearnEstimate] = {}
var _next: String = ""
var _next_told: bool = false
## 打坐 and 冥思 as they stand beside him (null: neither can be done now), and what each goal comes
## to (Vector2i(kind, goal)): several locks ask for the same.
var _offers: Dictionary[TrainingRun.Kind, CultivationOffer] = {}
var _sits: Dictionary[Vector2i, CultivationEstimate] = {}
## plate_after() found room for the time beside the plate (plate_line() says it where not).
var _time_beside: bool = true


## The page of `teacher` for the player beside him; an empty one when he cannot be asked.
static func of(teacher: TeacherService) -> TeachBoard:
	var board := TeachBoard.new()
	board._teacher = teacher
	board.teacher_name = TranslationServer.translate(teacher.display_name())
	var session: WorldSessionController = teacher.map.session
	if session == null or not teacher.can_teach():
		return board
	var catalog: ContentCatalog = GameContent.catalog()
	var state: CharacterState = teacher.map.player_runtime().state
	board.potential = maxi(0, state.progression.potential - state.progression.potential_spent)
	board.experience = state.progression.combat_experience
	var resting: LessonTrial = teacher.lesson_trial()
	board.unrested = resting != null and resting.resting == LessonTrial.Rests.NONE
	board._rest_way = "" if resting == null else resting.way
	board._errand = TrainingRun.rest_held_back(state)
	board.plan = teacher.arrangement()
	board.estimate = null if board.plan == null else board.plan.estimate()
	if board.estimate != null:
		board.rising = board.estimate.rising(board.plan.members)
	for skill_id: StringName in teacher.teachable_skills():
		var skill: SkillDefinition = catalog.skill(skill_id)
		if skill == null:
			continue
		var tile: Tile = blank(skill)
		tile.level = state.skills.raw_level(skill_id)
		tile.quote = teacher.quote(skill_id)
		tile.arranged = tile.level if board.estimate == null else int(board.estimate.levels.get(skill_id, tile.level))
		board._judge(tile, state)
		board.tiles.append(tile)
		board._by_id[skill_id] = tile
	board.columns = laid(board.tiles)
	board.refused = not board.tiles.is_empty() and board.tiles.all(func(shown: Tile) -> bool:
		return shown.mark == Mark.LOCKED and (shown.quote == null or not shown.quote.taught()))
	return board


## The tile of `skill` with nothing known of the student yet: what it is and its picture.
static func blank(skill: SkillDefinition) -> Tile:
	var tile := Tile.new()
	tile.skill_id = skill.skill_id
	tile.skill = skill
	tile.art = skill.kind == SkillDefinition.Kind.SPECIALIZED
	var pictures: BattlePictures = BattlePictures.shared()
	tile.picture = StringName("kind:%s" % pictures.basic_of(skill))
	if not pictures.has(tile.picture):
		tile.picture = BattlePictures.PLAIN
	return tile


func tile(skill_id: StringName) -> Tile:
	return _by_id.get(skill_id)


## What `tile` can do now and why not more.
func _judge(tile: Tile, state: CharacterState) -> void:
	var skill: SkillDefinition = tile.skill
	var policy: PracticePolicy = skill.practice_policy()
	var own_practice: bool = tile.art and policy != null and not policy is UnpracticeablePracticePolicy
	tile.practised = own_practice and tile.level > 0
	tile.top = tile.level
	var quote: LearnQuote = tile.quote
	var taught: bool = quote != null and quote.taught()
	# A lesson: a whole level for potential, where his quote goes further than the skill stands.
	tile.lesson = taught and quote.ceiling > tile.level
	if tile.lesson:
		tile.price = _teacher.level_price(tile.skill_id)
		tile.short = maxi(0, tile.price - potential)
		tile.paid = potential > 0 and tile.short == 0
		if tile.paid and tile.price > 0 and unrested:
			# No rest to take: the level is to be had only where the 精 at hand pays all of it
			# (DECISIONS「只学整级」; PlayerPlanRun ends its lessons at such a level the same way).
			var trial: LessonTrial = _teacher.lesson_trial()
			tile.worn = trial != null and trial.take_level(tile.skill_id, potential) <= 0 and trial.missed == LessonTrial.Miss.TIRED
			if tile.worn:
				# Would a rest pay it? Not a level dearer than all the 精 there is.
				trial.rest()
				tile.long = trial.take_level(tile.skill_id, potential) <= 0 and trial.missed == LessonTrial.Miss.TIRED
			tile.paid = not tile.worn
	if tile.practised:
		_judge_art(tile, state)
		return
	if not taught:
		tile.mark = Mark.LOCKED
		_say_not_taught(tile, state)
		return
	if tile.lesson:
		# A school's art with a practice of its own takes its first level here, the rest by practice.
		tile.opens = own_practice
		tile.top = tile.level + 1 if own_practice else quote.ceiling
		if tile.worn:
			tile.mark = Mark.TOP
			_say_worn(tile, tile.long)
			return
		tile.mark = Mark.RISES if tile.paid else Mark.SHORT
		if not tile.paid and tile.price <= 0:
			tile.why = _fill(WHY_NO_POTENTIAL)
		return
	tile.mark = Mark.LOCKED if quote.bound in [LearnQuote.Bound.POLICY, LearnQuote.Bound.AUTHORED] else Mark.TOP
	_say_lesson(tile, state)


## A school's art the student has a level of (计划 4.2): practice raises it for no potential as far
## as its basic skill stands, and a lesson beside that buys a level — one plate free and slow, one
## for potential and fast. Where neither does, why.
func _judge_art(tile: Tile, state: CharacterState) -> void:
	tile.offer = _teacher.practice_offer(tile.skill_id)
	var spent: bool = false
	var long_practice: bool = false
	if tile.offer != null and unrested:
		# No rest to take: as far as the 气 and 神 at hand pay whole levels, and no time passes.
		var far: PracticeEstimate = tile.offer.estimate(tile.offer.ceiling, Vector2i(state.vitality.current, state.spirit.current))
		tile.offer.ceiling = far.level
		if far.level <= tile.level:
			# Would a rest pay a level? Not one dearer than all the 气 or 神 there is.
			long_practice = tile.offer.estimate(tile.level + 1, Vector2i(state.vitality.maximum, state.spirit.maximum)).level <= tile.level
			tile.offer = null
			spent = true
	if tile.offer != null:
		tile.mark = Mark.RISES
		tile.top = tile.offer.ceiling
		tile.minutes = 0 if unrested else tile.offer.estimate(tile.offer.ceiling).minutes
	elif spent:
		tile.mark = Mark.TOP
		_say_worn(tile, long_practice)
	else:
		_judge_practice(tile, state)
	if tile.lesson:
		tile.top = maxi(tile.top, tile.quote.ceiling)
	if tile.lesson and not tile.paid:
		# Why 「学一级」 is dark where it is not the potential that is short: said under the two
		# plates where practice has one lit beside it.
		if tile.worn:
			tile.lesson_why = _fill(WHY_LONG if tile.long else WHY_WORN)
		elif tile.price <= 0:
			tile.lesson_why = _fill(WHY_NO_POTENTIAL)
	if tile.offer != null or tile.mark == Mark.LOCKED or not tile.lesson:
		return
	if tile.worn:
		# Neither a practice nor a lesson with what is at hand: a rest mends it unless neither is
		# to be had rested either.
		tile.mark = Mark.TOP
		_say_worn(tile, tile.long and (long_practice or not spent))
		return
	# No practice now, but a lesson: what holds the practice back is said beside the lesson's plate.
	tile.no_practice = tile.why
	tile.why = ""
	tile.mark = Mark.RISES if tile.paid else Mark.SHORT
	if not tile.paid and tile.price <= 0:
		tile.why = _fill(WHY_NO_POTENTIAL)


## Why the teacher teaches the player none of `tile` (learn.c's teacher check): what he says to
## one he does not know for his student (his recognize_apprentice()'s own words, as a lesson asked
## of him would be answered); else whose teacher he is. Where he takes apprentices, that is the way
## (way()): the 拜师 on the same window.
func _say_not_taught(tile: Tile, state: CharacterState) -> void:
	tile.why = _fill(WHY_NOT_TAUGHT, {"npc": teacher_name})
	var teaching: NpcTeaching = _teacher.teaching()
	var quote: LearnQuote = tile.quote
	var unknown: bool = quote != null and quote.now != null and quote.now.failure_reason in [
		LearnResult.FailureReason.RECOGNITION_REJECTED, LearnResult.FailureReason.RECOGNITION_POLICY_ABSENT,
	]
	if teaching == null or not unknown:
		return
	var rule: NpcTeaching.RecognizeRule = teaching.recognize(state.family.family_id, state.marks, tile.skill_id)
	var family: FamilyDefinition = GameContent.catalog().family(teaching.family_id) if teaching.has_family() else null
	if rule != null and not rule.accept and not rule.lines.is_empty():
		var player: WorldPlayerRuntimeState = _teacher.map.player_runtime()
		var respect: String = RankWords.query_respect(state.gender, player.facts.age, state.affiliation.class_id)
		tile.why = ShownText.of(rule.lines[0].sentence(_teacher.display_name(), respect).strip_edges())
	elif family != null and state.family.family_id != teaching.family_id:
		tile.why = _fill(WHY_FAMILY, {"family": _t(family.display_name)})
	elif family != null:
		tile.why = _fill(WHY_OWN, {"npc": teacher_name})
	if _teacher.takes_apprentices():
		_ways[tile.skill_id] = _fill(WAY_APPRENTICE)


## With no rest to take, what is at hand does not pay `tile` a whole level: said, with why there is
## no rest here and where one is to be had (way()).
func _say_worn(tile: Tile, long: bool) -> void:
	tile.why = _fill(WHY_LONG if long else WHY_WORN)
	# (A rest taken elsewhere does not help a level that asks one on the way: after the errand.)
	_ways[tile.skill_id] = _fill(WAY_AFTER_TASK if long and _errand else _rest_way)


## Why no lesson raises `tile` now (its quote stops where it stands), into the tile.
func _say_lesson(tile: Tile, state: CharacterState) -> void:
	var quote: LearnQuote = tile.quote
	match quote.bound:
		LearnQuote.Bound.EXPERIENCE:
			tile.why = _fill(WHY_EXPERIENCE, {"need": quote.required_experience, "have": quote.experience})
		LearnQuote.Bound.TEACHER:
			tile.why = _fill(WHY_TEACHER, {"npc": teacher_name})
		LearnQuote.Bound.BETRAYAL:
			tile.why = _fill(WHY_BETRAYAL, {"npc": teacher_name})
		LearnQuote.Bound.NOT_DIRECT:
			tile.why = _fill(WHY_NOT_DIRECT, {"npc": teacher_name})
		LearnQuote.Bound.POLICY:
			_say_policy(tile, quote.policy_result, state)
		LearnQuote.Bound.AUTHORED:
			var armor: bool = quote.now != null and quote.now.failure_reason == LearnResult.FailureReason.ARMOR_TYPE_MISSING
			tile.why = _fill(tile.skill.learn_armor_refusal if armor else tile.skill.learn_forbidden_refusal)


## valid_learn()'s refusal as the page words it, into the tile: what is wanted (`brief`) with what
## the player has of it (`why`), else the rule's own sentence.
func _say_policy(tile: Tile, refused: SkillLearnPolicyResult, state: CharacterState) -> void:
	if refused == null:
		return
	var have: int = 0
	match refused.reason:
		SkillLearnPolicyResult.Reason.MAXIMUM_INNER_FORCE_TOO_LOW:
			tile.brief = _fill(WHY_FORCE, {"need": refused.required_value})
			have = state.recovery.inner_force.maximum
			_sit_for(tile, TrainingRun.Kind.EXERCISE, refused.required_value)
		SkillLearnPolicyResult.Reason.MAXIMUM_MANA_TOO_LOW:
			tile.brief = _fill(WHY_MANA, {"need": refused.required_value})
			have = state.recovery.mana.maximum
			_sit_for(tile, TrainingRun.Kind.MEDITATE, refused.required_value)
		SkillLearnPolicyResult.Reason.STRENGTH_AND_INNER_FORCE_TOO_LOW:
			# (Its own sentence says it: strength and a share of the maximum 内力 together.)
			var both := TeacherService.learn_policies().policy_for(tile.skill_id) as StrengthForceSkillLearnPolicy
			if both != null:
				_sit_for(tile, TrainingRun.Kind.EXERCISE, (refused.required_value - state.attributes.strength) * both.inner_force_divisor)
		SkillLearnPolicyResult.Reason.RAW_SKILL_TOO_LOW:
			var wanted: SkillDefinition = GameContent.catalog().skill(refused.subject_id)
			if wanted != null:
				tile.brief = _fill(WHY_SKILL, {"skill": _t(wanted.display_name), "need": refused.required_value})
				have = state.skills.raw_level(refused.subject_id)
	tile.why = _fill(tile.skill.valid_learn_line(refused)) if tile.brief.is_empty() else _fill(WHY_NOW, {"why": tile.brief, "have": have})


## 打坐 (冥思) beside him towards a maximum of `need`, for `tile` which waits for it: as far as the
## bottleneck lets it go, and where the rests are not to be had or do not last, as far as those
## (`sit_note`). None where it raises nothing now: what does is said instead (way()).
func _sit_for(tile: Tile, kind: TrainingRun.Kind, need: int) -> void:
	var offer: CultivationOffer = _offer_of(kind)
	if offer == null or not offer.rises():
		return
	var goal := Vector2i(kind, mini(need, offer.cap))
	if not _sits.has(goal):
		_sits[goal] = offer.estimate(goal.y)
	var told: CultivationEstimate = _sits[goal]
	if told.maximum <= offer.maximum:
		# Not even one point with what is at hand: where a rest is to be had.
		if not _rest_way.is_empty():
			_ways[tile.skill_id] = _fill(_rest_way)
		return
	tile.sit = told
	tile.sit_kind = kind
	tile.sit_note = CultivationLines.note(offer, told, need, GameContent.catalog().skill(CultivationLines.BASICS[kind]))
	if told.tired and not _rest_way.is_empty():
		tile.sit_note = _fill(_rest_way)


func _offer_of(kind: TrainingRun.Kind) -> CultivationOffer:
	if not _offers.has(kind):
		var arts: PlayerMartialArts = _teacher.map.session.martial_arts()
		var offer: CultivationOffer = arts.cultivation_offer(kind) if arts.cultivation_hint(CultivationLines.BASICS[kind]).is_empty() else null
		if offer != null:
			offer.ends_rested = true
			offer.rests = not unrested
		_offers[kind] = offer
	return _offers[kind]


## A school's art that practice does not raise now: its basic skill is no higher, nothing is
## enabled with it, or practice.c refuses (the skill's own rule, its 内力 …).
func _judge_practice(tile: Tile, state: CharacterState) -> void:
	tile.mark = Mark.TOP
	var catalog: ContentCatalog = GameContent.catalog()
	var through: StringName = &""
	for use_id: StringName in tile.skill.valid_enabled_uses():
		if state.skills.mapped_skill(use_id) == tile.skill_id and (through.is_empty() or state.skills.raw_level(use_id) > state.skills.raw_level(through)):
			through = use_id
	if through.is_empty():
		tile.why = _fill(WHY_NOT_ENABLED)
		return
	tile.top = maxi(tile.level, state.skills.raw_level(through))
	var refusal: PracticeResult = _teacher.practice_refusal(tile.skill_id)
	if refusal != null and refusal.failure_reason == PracticeResult.FailureReason.VALID_LEARN_REJECTED:
		tile.mark = Mark.LOCKED
		_say_policy(tile, refusal.skill_learn_policy_result, state)
		return
	var paid := tile.skill.practice_policy() as VitalityInnerForcePracticePolicy
	if paid != null and paid.required_inner_force > state.recovery.inner_force.maximum:
		tile.why = _fill(WHY_PRACTICE_FORCE, {"need": paid.required_inner_force, "have": state.recovery.inner_force.maximum})
		_sit_for(tile, TrainingRun.Kind.EXERCISE, paid.required_inner_force)
		return
	if paid != null and paid.required_mana > state.recovery.mana.maximum:
		tile.why = _fill(WHY_PRACTICE_MANA, {"need": paid.required_mana, "have": state.recovery.mana.maximum})
		_sit_for(tile, TrainingRun.Kind.MEDITATE, paid.required_mana)
		return
	# The 内力 or 法力 at hand (and what a rest here brings back) does not pay its next level.
	var held: PracticeEstimate = _teacher.practice_held(tile.skill_id)
	if held != null:
		var mana: bool = held.short_of == &"mana"
		tile.why = _fill(WHY_PRACTICE_SPENT_MANA if mana else WHY_PRACTICE_SPENT, {
			"need": held.asks, "have": state.recovery.mana.current if mana else state.recovery.inner_force.current,
		})
		_ways[tile.skill_id] = _fill(WAY_MEDITATE if mana else WAY_EXERCISE)
		return
	if refusal != null:
		# practice_skill()'s own word (no water here, what an earlier practice conjured still stands …).
		var lines: Array[ColoredLine] = TrainingLines.practice(refusal, tile.skill, refusal.standing_conjured)
		if not lines.is_empty():
			tile.why = ShownText.of(lines[0].text)
			return
	var basic: SkillDefinition = catalog.skill(through)
	if basic != null and state.skills.raw_level(through) <= tile.level:
		# Its basic skill stands no higher. Where 实战经验 holds its lessons back too, it holds the
		# basic skill at that level as well: that is the thing to say.
		if not tile.lesson and tile.quote != null and tile.quote.taught() and tile.quote.bound == LearnQuote.Bound.EXPERIENCE:
			_say_lesson(tile, state)
		else:
			tile.why = _fill(WHY_BASIC, {"basic": _t(basic.display_name)})


## The columns `tiles` (in the teacher's order) stand in: every basic skill with the first art
## used with it under it; a further art of the same basic skill beside it; an art whose basic
## skill he does not teach in a column of its own.
static func laid(tiles: Array[Tile]) -> Array[Column]:
	var columns: Array[Column] = []
	var of_basic: Dictionary[StringName, Column] = {}
	for tile: Tile in tiles:
		if tile.art:
			continue
		var column := Column.new()
		column.basic = tile
		columns.append(column)
		of_basic[tile.skill_id] = column
	for tile: Tile in tiles:
		if not tile.art:
			continue
		var uses: Array[StringName] = tile.skill.valid_enabled_uses()
		var under: Column = null if uses.is_empty() else of_basic.get(uses[0])
		if under != null and under.art == null:
			under.art = tile
			continue
		var column := Column.new()
		column.art = tile
		if under == null:
			columns.append(column)
			continue
		# Right after its basic skill's column and the arts already beside it.
		var at: int = columns.find(under) + 1
		while at < columns.size() and columns[at].basic == null:
			at += 1
		columns.insert(at, column)
	return columns


## What takes `tile` further where nothing here does (MartialSteps.about(): 打坐, another teacher,
## 切磋 …), in the shown language; "" when there is nothing to say.
func way(tile: Tile) -> String:
	if tile == null or tile.mark in [Mark.RISES, Mark.SHORT] or tile.sit != null:
		return ""
	if _ways.has(tile.skill_id):
		return _ways[tile.skill_id]
	var session: WorldSessionController = _teacher.map.session
	var catalog: ContentCatalog = GameContent.catalog()
	var step: MartialSteps.Step = MartialSteps.about(_chart_now(), session.player_runtime().state, catalog, tile.skill_id, session.player_runtime().armor.occupied_slots(), _away, catalog.pacing().teacher_lends_hand, short_lessons())
	var told: String = "" if step == null else ShownText.of(step.told())
	# A step that only says the tile's reason again (a rule's own refusal: 「天邪神功眼下还不行：
	# 你的杀气不够……」, 「向柳淳风请教柳家拳：练柳家拳法必须空手」) is nowhere to turn: the tile has said it.
	if says_again(told, tile.why):
		told = ""
	_ways[tile.skill_id] = told
	return told


## Whether `way` only carries `why` (a sentence, with or without its full stop) once more.
static func says_again(way: String, why: String) -> bool:
	var said: String = why.strip_edges().trim_suffix("。").trim_suffix(".") # NO_TRANSLATE
	return not said.is_empty() and way.contains(said)


## What the player would do next as things stand (the 武学 page's 下一步, its first line), asked
## once for this reading of the page; "".
func next_step() -> String:
	if not _next_told:
		_next_told = true
		var session: WorldSessionController = _teacher.map.session
		if session != null:
			var steps: Array[MartialSteps.Step] = _chart_now().next_steps(1, session.player_runtime().armor.occupied_slots(), _away, short_lessons())
			_next = "" if steps.is_empty() else ShownText.of(steps[0].told())
			var here: Tile = null if steps.is_empty() else _sat_open(steps[0])
			if here != null:
				# The step is 打坐, and a lock of this page has the plate for it.
				_next = _fill(NEXT_SIT, {"skill": _t(here.skill.display_name), "plate": CultivationLines.plate(here.sit_kind, here.sit.maximum)})
	return _next


## The first tile whose own plate does `step` (打坐 or 冥思); null: none.
func _sat_open(step: MartialSteps.Step) -> Tile:
	var kinds: Dictionary[String, TrainingRun.Kind] = {
		MartialSteps.STEP_EXERCISE: TrainingRun.Kind.EXERCISE, MartialSteps.STEP_EXERCISE_WHY: TrainingRun.Kind.EXERCISE,
		MartialSteps.STEP_MEDITATE_WHY: TrainingRun.Kind.MEDITATE,
	}
	for shown: Tile in tiles:
		if shown.sit != null and kinds.has(step.line) and kinds[step.line] == shown.sit_kind:
			return shown
	return null


## The locked skills of the page; and what of `locked` (those of a page read before) is locked no
## more, in a few words ("" none).
func locked() -> Array[StringName]:
	var out: Array[StringName] = []
	for shown: Tile in tiles:
		if shown.mark == Mark.LOCKED:
			out.append(shown.skill_id)
	return out


func opened_line(locked_before: Array[StringName]) -> String:
	var opened: Array[Tile] = []
	for skill_id: StringName in locked_before:
		if tile(skill_id) != null and tile(skill_id).mark != Mark.LOCKED:
			opened.append(tile(skill_id))
	if opened.is_empty():
		return ""
	return _fill(OPENED, {"skill": _t(opened[0].skill.display_name)}) if opened.size() == 1 else _fill(OPENED_MANY, {"count": count_of(opened.size())})


## The skills a lesson would raise here whose whole level the potential at hand does not pay (their
## plates are dark, 「潜能差 N」): no step this page tells sends the player to ask for one of them.
func short_lessons() -> Array[StringName]:
	var out: Array[StringName] = []
	for shown: Tile in tiles:
		if shown.lesson and not shown.paid and shown.short > 0:
			out.append(shown.skill_id)
	return out


## The 武学 page's chart of the player as this page was read, made once (with who is away).
func _chart_now() -> MartialChart:
	if _chart == null:
		var session: WorldSessionController = _teacher.map.session
		var arts: PlayerMartialArts = session.martial_arts()
		var modifiers: Dictionary[StringName, int] = {}
		for use_id: StringName in SkillUseIds.KINDS:
			modifiers[use_id] = arts.apply_modifier(use_id)
		_chart = MartialChart.of(session.player_runtime().state, GameContent.catalog(), modifiers)
		_away = WorldStoryPresence.away(session, _chart.teachers())
	return _chart


## How far lessons take `tile` with the potential at hand, whole levels only (the plate 「学到 N
## 级」), counted once; null where a lesson's price cannot be told.
func to_top(tile: Tile) -> LearnEstimate:
	if tile == null or tile.practised or tile.mark != Mark.RISES or tile.price <= 0:
		return null
	if not _tops.has(tile.skill_id):
		_tops[tile.skill_id] = _teacher.estimate_learn(tile.skill_id, tile.top, potential, true)
	return _tops[tile.skill_id]


## What 「请师父安排」 spends, and whether it does anything.
func plate_price() -> int:
	return 0 if estimate == null else estimate.lessons


func plate_acts() -> bool:
	return not rising.is_empty()


## With no skill pointed at: what the big plate does, or why it does nothing.
func plate_line() -> String:
	if refused:
		# Not his student: said once for all of it (the one reason they share, else their count).
		var one_why: bool = tiles.all(func(shown: Tile) -> bool: return shown.why == tiles[0].why)
		return tiles[0].why if one_why else _fill(LOCKS, {"count": count_of(tiles.size())})
	if plate_acts():
		var highest: int = 0
		var same: bool = true
		for skill_id: StringName in rising:
			var to: int = estimate.levels[skill_id]
			same = same and (highest == 0 or to == highest)
			highest = maxi(highest, to)
		var does: String = _fill(PLATE_ALL if same else PLATE_MIXED, {"count": count_of(rising.size()), "level": highest})
		if rising.size() == 1:
			does = _fill(PLATE_ONE, {"skill": _t(tile(rising[0]).skill.display_name), "level": highest})
		# How long it takes is told beside the plate; where that has no room for it, here.
		if not _time_beside and estimate.minutes > 0:
			return _fill(PLATE_LINE_TIME, {"line": does, "time": RestLines.duration(estimate.minutes)})
		return does
	# What still rises is not his to arrange (读书识字 …: TeacherService.arrangement()): its own tile.
	var outside: Array[Tile] = []
	for shown: Tile in tiles:
		if shown.mark == Mark.RISES:
			outside.append(shown)
	if outside.size() == 1:
		return _fill(PLATE_OUTSIDE_ONE, {"skill": _t(outside[0].skill.display_name)})
	if not outside.is_empty():
		return _fill(PLATE_OUTSIDE, {"count": count_of(outside.size())})
	var least: int = 0
	for shown: Tile in tiles:
		if shown.mark == Mark.SHORT and shown.short > 0 and (least == 0 or shown.short < least):
			least = shown.short
	return _fill(PLATE_SHORT, {"short": least}) if least > 0 else _fill(PLATE_DONE)


## What holds the arrangement back this time (a timed errand: no rest on the way …); "".
func bar_line() -> String:
	if refused:
		# Where to turn, the same for all of it (拜师, where he takes apprentices).
		return _ways.get(tiles[0].skill_id, "")
	return "" if estimate == null or estimate.bar.is_empty() else _fill(estimate.bar)


## The locks counted, with their one reason where they share it; "" with none.
func locks_line() -> String:
	if refused:
		return ""
	var locked: Array[Tile] = []
	var one_why: bool = true
	for shown: Tile in tiles:
		if shown.mark == Mark.LOCKED:
			one_why = one_why and (locked.is_empty() or locked[0].lock_line() == shown.lock_line())
			locked.append(shown)
	if locked.is_empty():
		return ""
	var count: String = count_of(locked.size())
	return _fill(LOCKS_WHY, {"count": count, "why": locked[0].lock_line()}) if one_why and not locked[0].lock_line().is_empty() else _fill(LOCKS, {"count": count})


## Beside the big plate: the potential left after it and how long it takes, as long as `fits`
## ((text) -> bool) lets it be: both, the time alone, the potential left alone, or nothing. Where
## the time has no room there, plate_line() says it.
func plate_after(fits: Callable) -> String:
	_time_beside = true
	if not plate_acts():
		return ""
	var left: int = maxi(0, potential - estimate.lessons)
	var time: String = "" if estimate.minutes <= 0 else RestLines.duration(estimate.minutes)
	var wanted: Array[String] = []
	if not time.is_empty():
		wanted.append(_fill(PLATE_AFTER, {"left": left, "time": time}))
		wanted.append(_fill(PLATE_TIME, {"time": time}))
	wanted.append(_fill(PLATE_LEFT, {"left": left}))
	for index: int in wanted.size():
		if fits.call(wanted[index]):
			_time_beside = time.is_empty() or index < wanted.size() - 1
			return wanted[index]
	_time_beside = time.is_empty()
	return ""


## `count` before a measure word (七门 …): Chinese writes two there as 两, other languages the digits
## (ChineseNumber).
static func count_of(count: int) -> String:
	# TRANSLATORS: the number two before a measure word (两个时辰), not counted as 二. Not the tael.
	return TranslationServer.translate("两", "count") if count == 2 and MessageGrammar.shows_chinese() else ChineseNumber.of(count)


## `text` in the shown language (a name, a word to put into a line).
static func _t(text: String) -> String:
	return TranslationServer.translate(text) if not text.is_empty() else ""


## `line` filled with `values`, as the shown language shows it.
static func _fill(line: String, values: Dictionary = {}) -> String:
	return ShownText.of(TranslationServer.translate(line).format(values)) if not line.is_empty() else ""
