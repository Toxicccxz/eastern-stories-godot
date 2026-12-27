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
	## pays that whole level (the potential, and the 精 with the rests there are: `worn` where there is
	## none to take and `parched` where the water for them gives out); the level's price in potential
	## (0: none to be had, or not told beforehand) and what is missing of it.
	var lesson: bool = false
	var paid: bool = false
	var worn: bool = false
	var parched: bool = false
	var price: int = 0
	var short: int = 0
	## `worn`, and a rest would not pay the level either: it is dearer than all the 精 there is, so
	## it asks a rest on the way, which a run with none to take does not have.
	var long: bool = false
	## Why the lesson's plate cannot be pressed where it is not the potential that is `short` (worn,
	## no water, no price to tell), for a tile that shows a practice plate beside it; "" else.
	var lesson_why: String = ""
	## The practice that raises it now (null: none), as far as it takes it (`offer.ceiling`), the
	## game minutes its rests take (0: none, or not to be told) and what bounds it but its basic
	## skill ("" nothing); for a practised art that a lesson raises and practice does not, why
	## practice does not (in the shown language; "" unsaid).
	var offer: PracticeOffer
	var minutes: int = 0
	var bound: String = ""
	var no_practice: String = ""
	## What blocks this skill now (never a future limit on a lesson still on offer): the other
	## skill to learn, or the basic skill that governs the needed 打坐 or 冥思.
	var prerequisite: StringName = &""
	var needs_sitting: bool = false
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
# TRANSLATORS: 请教 page, under a skill pointed at that a lesson would raise, with no price to tell: there is no potential left.
const WHY_NO_POTENTIAL: String = "潜能用完了"

# TRANSLATORS: 请教 page, what to do next: {skill} on this page is locked for want of 内力; pointing at its tile shows the plate {plate} (打坐到 50: write it as that plate is translated).
const NEXT_SIT: String = "选中「{skill}」后可{plate}"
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
const LOCKS: String = "{count}门暂不能学（选中查看原因）"
# TRANSLATORS: 请教 page, with no skill pointed at and nothing for the big plate to do: no potential pays a whole level; the cheapest is {short} short.
const PLATE_SHORT: String = "潜能不够再学一整级（最少还差 {short}）"
# TRANSLATORS: 请教 page, with no skill pointed at and nothing for the big plate to do: everything is as high as it goes for now.
const PLATE_DONE: String = "眼下都学到头了（选中功法查看原因）"
# TRANSLATORS: 请教 page, with no skill pointed at and nothing for the big plate to do, while one skill it never arranges ({skill}: 读书识字 …) can still be learned from its own tile.
const PLATE_OUTSIDE_ONE: String = "眼下只有{skill}还能学，需单独选中请教"
# TRANSLATORS: the same with several such skills ({count}: a number).
const PLATE_OUTSIDE: String = "眼下还能学的{count}门需单独选中请教"
# TRANSLATORS: 请教 page, beside the big plate: {left} potential left after the whole arrangement.
const PLATE_AFTER: String = "扣费后余 {left} 潜能"
# TRANSLATORS: the same where space is tight.
const PLATE_LEFT: String = "余 {left}"

## The teacher's name, the potential at hand and the 实战经验.
var teacher_name: String = ""
var potential: int = 0
var experience: int = 0
## A run begun here has no rest to take now (a timed errand, no water: LessonTrial.Rests.NONE): a
## plate does what the 精, 气 and 神 at hand pay, a whole level or none (`_rest_way`: where a rest
## is to be had all the same, a line of the run's own; "" unsaid).
var unrested: bool = false
var _rest_way: String = ""
## Its rests are none, or on the water the player carries: a level may ask more of them than there is.
var _bounded: bool = false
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
var _steps: Dictionary[StringName, MartialSteps.Step] = {}
var _ways: Dictionary[StringName, String] = {}
var _tops: Dictionary[StringName, LearnEstimate] = {}
var _next_levels: Dictionary[StringName, LearnEstimate] = {}
var _after_entry: Dictionary[StringName, PracticeOffer] = {}
var _next: String = ""
var _next_told: bool = false
## 练习, 打坐 and 冥思 as they stand beside him, each asked once: several locks ask for the same.
var _offers: TrainingOffers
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
	board._offers = TrainingOffers.new(teacher.practice_offer, teacher.practice_bar, func(kind: TrainingRun.Kind) -> CultivationOffer:
		# 练完是歇好的: a run beside him ends rested, and its time is told so.
		var offer: CultivationOffer = session.martial_arts().cultivation_offer(kind)
		if offer != null:
			offer.ends_rested = true
		return offer)
	var resting: LessonTrial = teacher.lesson_trial()
	board.unrested = resting != null and resting.resting == LessonTrial.Rests.NONE
	board._bounded = resting != null and resting.resting != LessonTrial.Rests.SURE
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


## A current prerequisite takes precedence over the pair in the chart. Never send the player to
## a skill this teacher does not show, or back to the selected skill itself.
func requires_other(shown: Tile) -> bool:
	return shown != null and not shown.prerequisite.is_empty() and not related(shown).is_empty()


func related(shown: Tile) -> StringName:
	if shown == null or refused:
		return &""
	if not shown.prerequisite.is_empty():
		# Follow the same next step as way(): e.g. once 基本内功 is learned, 打坐 may be
		# waiting for an 内功心法. Keep the direct link when the step is not on this page.
		if shown.sit == null:
			var step: MartialSteps.Step = _step_for(shown)
			var entry: MartialChart.Entry = null if step == null else _chart.entry(step.key)
			if entry != null and entry.kind in [MartialChart.Kind.BASIC, MartialChart.Kind.SPECIAL] and entry.id != shown.skill_id and _by_id.has(entry.id):
				return entry.id
		return shown.prerequisite if shown.prerequisite != shown.skill_id and _by_id.has(shown.prerequisite) else &""
	if shown.art:
		var use_id: StringName = _practice_through(shown)
		if not use_id.is_empty():
			return use_id if use_id != shown.skill_id and _by_id.has(use_id) else &""
		for candidate: StringName in shown.skill.valid_enabled_uses():
			if candidate != shown.skill_id and _by_id.has(candidate):
				return candidate
		return &""
	# Prefer the art in this branch. A second use (such as 招架) can have an art elsewhere.
	for column: Column in columns:
		if column.basic == shown and column.art != null:
			return column.art.skill_id
	for other: Tile in tiles:
		if other.art and other.skill.can_enable_for(shown.skill_id):
			return other.skill_id
	return &""


## The actual use can differ from the first one in the chart when several are enabled.
func _practice_through(shown: Tile) -> StringName:
	if shown.offer != null:
		return shown.offer.use_id
	if shown.practised:
		return _offers.bar(shown.skill_id).through
	var after: PracticeOffer = _entry_practice(shown)
	return &"" if after == null else after.use_id


## Look past the very first lesson on a stand-in only. Learning need not enable the art (another
## may already occupy its use), and a weapon, a rule or running out of water may limit practice.
func _entry_practice(shown: Tile) -> PracticeOffer:
	if not shown.opens or not shown.paid or shown.price <= 0 or plan == null:
		return null
	var id: StringName = shown.skill_id
	if not _after_entry.has(id):
		_after_entry[id] = null
		var trial: LessonTrial = _teacher.lesson_trial()
		if trial != null:
			var state: CharacterState = _teacher.map.player_runtime().state
			var first: LearnEstimate = LearnEstimate.by_trial(state, trial, id, 1, shown.price, GameContent.catalog().pacing(), true)
			_next_levels[id] = first
			if first.level == 1:
				if trial.ledger != null:
					trial.ledger.put_on(trial.student)
				_after_entry[id] = plan.offer(trial.student, id)
	return _after_entry[id]


## What the other skill has to do with this one. Keep the way back when the player followed
## a prerequisite across branches. The current offer's own heading already names its basic skill.
func relation_line(shown: Tile, back: StringName = &"") -> String:
	if shown == null or refused:
		return ""
	var origin: Tile = tile(back)
	if origin != null and not origin.prerequisite.is_empty() and related(origin) == shown.skill_id:
		return _fill("回到{skill}查看修炼条件。", {"skill": _t(origin.skill.display_name)})
	if shown.needs_sitting and shown.sit == null:
		var arts: PlayerMartialArts = _teacher.map.session.martial_arts()
		if shown.sit_kind == TrainingRun.Kind.EXERCISE and _teacher.map.player_runtime().state.skills.raw_level(SkillIds.FORCE) == 0:
			return _t(PlayerMartialArts.EXERCISE_NEEDS_FORCE)
		return arts.cultivation_hint(shown.prerequisite)
	if not shown.prerequisite.is_empty() or shown.offer != null:
		return ""
	var other: Tile = tile(related(shown))
	if not shown.art and origin != null and origin.art and origin.skill.can_enable_for(shown.skill_id):
		other = origin
	if other == null:
		return ""
	if shown.art:
		return _practice_line(shown, other)
	var art: String = _t(other.skill.display_name)
	if (other.opens or other.practised) and other.skill.valid_enabled_uses().size() == 1:
		return _fill("{art}自练时，等级不能超过{basic}。", {"art": art, "basic": _t(shown.skill.display_name)})
	if SkillUseIds.KINDS.has(shown.skill_id):
		return _fill("{art}可激发为{use}。", {"art": art, "use": _t(SkillUseIds.KINDS[shown.skill_id])})
	return ""


func _practice_line(shown: Tile, basic: Tile) -> String:
	var use_name: String = _t(basic.skill.display_name)
	var after: PracticeOffer = _entry_practice(shown)
	if after != null and after.conjuring == null:
		# TRANSLATORS: Training after the first lesson. {level} is the basic skill's level, {cap} the reachable practice level.
		return _fill("{basic}已到 {level} 级，入门后可自练到 {cap} 级。", {"basic": use_name, "level": basic.level, "cap": after.ceiling})
	var goal: int = maxi(2, shown.level + 1)
	# A chart branch is not a prerequisite. Another use (e.g. 招架 instead of 剑法)
	# may already let this art practise higher once enabled.
	if basic.level >= goal or not (shown.opens or shown.practised) or shown.skill.valid_enabled_uses().size() != 1:
		return ""
	if shown.practised:
		var why: PracticeBar.Why = _offers.bar(shown.skill_id).why
		# Until its sole basic skill is learned, even enabling the art is impossible.
		if why != PracticeBar.Why.BASIC and not (why == PracticeBar.Why.NOT_ENABLED and basic.level == 0):
			return ""
	var line: String = _fill("想自练升级，先把{basic}学到 {level} 级。", {"basic": use_name, "level": goal})
	if shown.practised and shown.paid:
		line += ("" if MessageGrammar.shows_chinese() else " ") + _t("也可以直接向师父学。")
	return line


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
		if tile.paid and tile.price > 0 and _bounded:
			# The level is to be had only where the 精 at hand, or the water for the rests, pays all of
			# it (DECISIONS「只学整级」; PlayerPlanRun ends its lessons at such a level the same way).
			var trial: LessonTrial = _teacher.lesson_trial()
			var had: bool = trial == null or trial.take_level(tile.skill_id, potential) > 0
			tile.worn = not had and trial.missed == LessonTrial.Miss.TIRED
			tile.parched = not had and trial.missed == LessonTrial.Miss.THIRSTY
			if tile.worn:
				# Would a rest pay it? Not a level dearer than all the 精 there is.
				trial.rest()
				tile.long = trial.take_level(tile.skill_id, potential) <= 0 and trial.missed == LessonTrial.Miss.TIRED
			tile.paid = not tile.worn and not tile.parched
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
		if tile.worn or tile.parched:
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
	tile.offer = _offers.practice(tile.skill_id)
	var bar: PracticeBar = null
	if tile.offer != null:
		tile.mark = Mark.RISES
		tile.top = tile.offer.ceiling
		tile.minutes = tile.offer.minutes()
		if tile.offer.conjuring != null:
			tile.bound = PracticeLines.conjures(tile.offer.conjuring, GameContent.catalog())
		elif tile.offer.ceiling < tile.offer.basic:
			tile.bound = PracticeLines.note(tile.offer, GameContent.catalog())
	else:
		bar = _judge_practice(tile, state)
	if tile.lesson:
		tile.top = maxi(tile.top, tile.quote.ceiling)
	if tile.lesson and not tile.paid:
		# Why a lesson is dark where it is not the potential that is short: said under the two
		# plates where practice has one lit beside it.
		if tile.worn or tile.parched:
			tile.lesson_why = _worn_word(tile, tile.long)
		elif tile.price <= 0:
			tile.lesson_why = _fill(WHY_NO_POTENTIAL)
	if tile.offer != null or tile.mark == Mark.LOCKED or not tile.lesson:
		return
	if tile.worn or tile.parched:
		# Neither a practice nor a lesson with what is at hand: a rest mends it unless neither is
		# to be had rested either.
		tile.mark = Mark.TOP
		_say_worn(tile, tile.long and (bar == null or bar.why != PracticeBar.Why.TIRED or bar.long))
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
## no rest here and where one is to be had (way()). `parched`: the water for the rests gives out.
func _say_worn(tile: Tile, long: bool) -> void:
	tile.why = _worn_word(tile, long)
	# (A rest taken elsewhere does not help a level that asks one on the way: after the errand.)
	_ways[tile.skill_id] = "" if tile.parched else _fill(PracticeLines.WAY_AFTER_TASK if long and _errand else _rest_way)


func _worn_word(tile: Tile, long: bool) -> String:
	if tile.parched:
		return _fill(PracticeLines.WHY_THIRSTY)
	return _fill(PracticeLines.WHY_LONG if long else PracticeLines.WHY_WORN)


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
			tile.prerequisite = refused.subject_id
			var wanted: SkillDefinition = GameContent.catalog().skill(refused.subject_id)
			if wanted != null:
				tile.brief = _fill(WHY_SKILL, {"skill": _t(wanted.display_name), "need": refused.required_value})
				have = state.skills.raw_level(refused.subject_id)
		SkillLearnPolicyResult.Reason.EFFECTIVE_SKILL_TOO_LOW:
			tile.prerequisite = refused.subject_id
		SkillLearnPolicyResult.Reason.MAPPED_SKILL_MISMATCH:
			tile.prerequisite = refused.required_id
	tile.why = _fill(tile.skill.valid_learn_line(refused)) if tile.brief.is_empty() else _fill(WHY_NOW, {"why": tile.brief, "have": have})


## 打坐 (冥思) beside him towards a maximum of `need`, for `tile` which waits for it: as far as the
## bottleneck lets it go, and where the rests are not to be had or do not last, as far as those
## (`sit_note`). None where it raises nothing now: what does is said instead (way()).
func _sit_for(tile: Tile, kind: TrainingRun.Kind, need: int) -> void:
	tile.needs_sitting = true
	tile.sit_kind = kind
	tile.prerequisite = CultivationLines.BASICS[kind]
	var offer: CultivationOffer = _offers.sitting(kind)
	if offer == null or not offer.rises():
		return
	var told: CultivationEstimate = _offers.sit(kind, mini(need, offer.cap))
	if told.maximum <= offer.maximum:
		# Not even one point with what is at hand: where a rest is to be had.
		if not _rest_way.is_empty():
			_ways[tile.skill_id] = _fill(_rest_way)
		return
	tile.sit = _offers.sit_to(kind, mini(need, offer.cap))
	tile.sit_note = CultivationLines.note(offer, told, need, GameContent.catalog().skill(CultivationLines.BASICS[kind]))
	if told.tired and not _rest_way.is_empty():
		tile.sit_note = _fill(_rest_way)


## A school's art that practice does not raise now (PracticeBar): why; and where 打坐 or 冥思 beside
## him is what it waits for, that.
func _judge_practice(tile: Tile, state: CharacterState) -> PracticeBar:
	tile.mark = Mark.TOP
	var bar: PracticeBar = _offers.bar(tile.skill_id)
	tile.why = PracticeLines.why(bar, GameContent.catalog())
	if not bar.through.is_empty():
		tile.top = maxi(tile.level, state.skills.raw_level(bar.through))
	match bar.why:
		PracticeBar.Why.POLICY:
			tile.mark = Mark.LOCKED
			_say_policy(tile, bar.refusal.skill_learn_policy_result, state)
		PracticeBar.Why.FORCE_MOST:
			_sit_for(tile, TrainingRun.Kind.EXERCISE, bar.need)
		PracticeBar.Why.MANA_MOST:
			_sit_for(tile, TrainingRun.Kind.MEDITATE, bar.need)
		PracticeBar.Why.FORCE_SPENT:
			_ways[tile.skill_id] = _fill(PracticeLines.WAY_EXERCISE)
		PracticeBar.Why.MANA_SPENT:
			_ways[tile.skill_id] = _fill(PracticeLines.WAY_MEDITATE)
		PracticeBar.Why.TIRED:
			_say_worn(tile, bar.long)
		PracticeBar.Why.THIRSTY:
			_ways[tile.skill_id] = ""
		PracticeBar.Why.BASIC:
			# Where 实战经验 holds its lessons back too, it holds the basic skill at that level as
			# well: that is the thing to say.
			if not tile.lesson and tile.quote != null and tile.quote.taught() and tile.quote.bound == LearnQuote.Bound.EXPERIENCE:
				_say_lesson(tile, state)
	return bar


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
	var step: MartialSteps.Step = _step_for(tile)
	var told: String = "" if step == null else ShownText.of(step.told())
	# A step that only says the tile's reason again (a rule's own refusal: 「天邪神功眼下还不行：
	# 你的杀气不够……」, 「向柳淳风请教柳家拳：练柳家拳法必须空手」) is nowhere to turn: the tile has said it.
	if says_again(told, tile.why):
		told = ""
	_ways[tile.skill_id] = told
	return told


func _step_for(shown: Tile) -> MartialSteps.Step:
	if not _steps.has(shown.skill_id):
		var player: WorldPlayerRuntimeState = _teacher.map.session.player_runtime()
		var catalog: ContentCatalog = GameContent.catalog()
		var lesson_only: bool = not shown.prerequisite.is_empty() and not shown.needs_sitting
		_steps[shown.skill_id] = MartialSteps.about(_chart_now(), player.state, catalog, shown.skill_id, player.armor.occupied_slots(), _away, catalog.pacing().teacher_lends_hand, _offers, lesson_only)
	return _steps[shown.skill_id]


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
			var steps: Array[MartialSteps.Step] = _chart_now().next_steps(1, session.player_runtime().armor.occupied_slots(), _away, _offers)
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


## Time to buy just the next level, including its own final rest. Ask only for the selected
## skill, once per board. A dark plate has no run to time (-1), unlike a run without rests (0).
func lesson_minutes(tile: Tile) -> int:
	if not tile.lesson or not tile.paid or tile.price <= 0:
		return -1
	var target: int = tile.level + 1
	var far: LearnEstimate = _tops.get(tile.skill_id)
	if far != null and far.level == target:
		return far.minutes
	if not _next_levels.has(tile.skill_id):
		_next_levels[tile.skill_id] = _teacher.estimate_learn(tile.skill_id, target, tile.price, true)
	var next: LearnEstimate = _next_levels[tile.skill_id]
	return next.minutes if next.level == target else -1


## The free plate can run for several levels. Compare only the next whole level, with the
## teacher's final rest on both sides. A conjuring may end the run at any practice.
func saving_line(shown: Tile) -> String:
	if shown == null or shown.offer == null or shown.offer.conjuring != null:
		return ""
	var lesson: int = lesson_minutes(shown)
	if lesson < 0:
		return ""
	var goal: int = shown.level + 1
	var practice: PracticeEstimate = shown.offer.estimate(goal)
	if practice.level != goal or practice.minutes <= lesson:
		return ""
	# TRANSLATORS: Game minutes saved by buying the next level instead of practising to that same level.
	return _fill("同样升到 {level} 级，师授约省 {minutes} 游戏分钟。", {"level": goal, "minutes": practice.minutes - lesson})


## What 「请师父安排」 spends, and whether it does anything.
func plate_price() -> int:
	return 0 if estimate == null else estimate.lessons


func plate_acts() -> bool:
	return not rising.is_empty()


## The whole cost of pressing a plate with a known price, in the shown language.
static func cost_line(price: int) -> String:
	return _fill("花 {spent} 潜能", {"spent": price}) if price > 0 else _t("不花潜能")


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
		# The diamond at the foot is the cost of the whole arrangement, not a per-skill rate.
		does = _t(" · ").join([does, cost_line(estimate.lessons)])
		# How long it takes is told beside the plate; where that has no room for it, here.
		return does if _time_beside else _t(" · ").join([does, _plate_time()])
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
	var full: String = _fill(PLATE_AFTER, {"left": left})
	var brief: String = _fill(PLATE_LEFT, {"left": left})
	var time: String = _plate_time()
	var joiner: String = _t(" · ")
	for line: String in [joiner.join([full, time]), joiner.join([brief, time]), time]:
		if fits.call(line):
			return line
	_time_beside = false
	return brief if fits.call(brief) else ""


func _plate_time() -> String:
	return _fill("约 {minutes} 游戏分钟", {"minutes": estimate.minutes}) if estimate.minutes > 0 else _t("不耗时")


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
