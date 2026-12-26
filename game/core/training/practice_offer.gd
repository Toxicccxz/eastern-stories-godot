class_name PracticeOffer
extends RefCounted

## Native (练功 二; DECISIONS「练习快结算」「一行一块牌」): what a continuous 练习 can be told before it
## begins — through which use, from which level, how far. practice.c takes a skill no further than
## the use's basic skill, and asks valid_learn() before every practice: a rule that rises with the
## skill (步玄七诀's 音律) may stop it sooner. So may what a practice costs: what is at hand, and what
## the run's rests bring back (PracticeEstimate.Rests; DECISIONS「歇的时候内力也回来」). One judgement for
## every page that asks (武学, a teacher's). Nothing is changed by looking.

## The use practised and the skill enabled on it.
var use_id: StringName = &""
var skill_id: StringName = &""
## The skill's level now.
var level: int = 0
## The basic skill's level: practice.c's bound.
var basic: int = 0
## How far the rules let practice take it: `basic`, or the level at which valid_learn() refuses it
## (`barred`: that refusal; null where none does).
var reach: int = 0
var barred: SkillLearnPolicyResult
## How far practice takes it now: `reach`, or less where something gives out on the way (`whole`
## says what); `short_of`: &"force" or &"mana" where it is that.
var ceiling: int = 0
var short_of: StringName = &""
## The run to `ceiling` as it was reckoned (ends_rested apart): its practices, its time, and what
## stops it short of `reach`.
var whole: PracticeEstimate
## What a practice of it may conjure up (necromancy.c's 观想虫; null: nothing): a run ends where that
## comes, at any practice, so no level and no time can be told beforehand.
var conjuring: PracticeConjuring

## 练完是歇好的 (pacing training_ends_rested): the run is held beside a teacher and ends rested, so
## the time told is all its rests' (set by the page that asks there).
var ends_rested: bool = false

var _state: CharacterState
var _policy: PracticePolicy
var _spot_percent: int = 100
var _pacing: PacingDefinition
var _rests: PracticeEstimate.Rests = PracticeEstimate.Rests.FED


## 练习 through `use_id`, or null when there is nothing to choose: no skill enabled on it, no level
## left under the basic skill, practice refusing for more than a rest mends (`preview`:
## PracticeService's look, nothing changed: no weapon, no water, no 内力 …), or not one level paid
## for. `spot_percent`: the place's (DECISIONS「练功的地方」). `rests`: how the run rests on the way.
static func through(state: CharacterState, catalog: ContentCatalog, use_id: StringName, preview: PracticeResult, spot_percent: int, rests: PracticeEstimate.Rests) -> PracticeOffer:
	var offer: PracticeOffer = _asked(state, catalog, use_id, preview, spot_percent, rests)
	if offer == null:
		return null
	offer.whole = offer.estimate(offer.reach)
	offer.ceiling = offer.whole.level
	offer.short_of = offer.whole.short_of
	return offer if offer.ceiling > offer.level else null


## The next level of `skill_id` by 练习, through the use that gives it; where none does, how far the
## first that could be asked goes (short_of and asks, tired, thirsty: what it stopped short for —
## the 内力 or 法力 missing for one practice even). Null where practice is refused for something
## else, or no use's basic skill stands higher.
static func next_level(state: CharacterState, catalog: ContentCatalog, skill_id: StringName, preview_of: Callable, percent_of: Callable, rests: PracticeEstimate.Rests) -> PracticeEstimate:
	var skill: SkillDefinition = catalog.skill(skill_id)
	if skill == null:
		return null
	var found: PracticeEstimate = null
	for candidate: StringName in skill.valid_enabled_uses():
		if state.skills.mapped_skill(candidate) != skill_id:
			continue
		var offer: PracticeOffer = _asked(state, catalog, candidate, preview_of.call(candidate), percent_of.call(candidate), rests, true)
		if offer == null:
			continue
		var next: PracticeEstimate = offer.estimate(offer.level + 1)
		if next.level > offer.level:
			return next
		if found == null:
			found = next
	return found


## What practice of `skill_id` is refused for now where no rest on the way mends it (the first use's
## it is enabled on: no weapon, no water here, no 内力 …); null: not refused, or enabled on none.
static func refused(state: CharacterState, catalog: ContentCatalog, skill_id: StringName, preview_of: Callable, rests: PracticeEstimate.Rests) -> PracticeResult:
	var skill: SkillDefinition = catalog.skill(skill_id)
	if skill == null:
		return null
	for use_id: StringName in skill.valid_enabled_uses():
		if state.skills.mapped_skill(use_id) != skill_id:
			continue
		var preview: PracticeResult = preview_of.call(use_id)
		if preview != null and preview.failure_reason != PracticeResult.FailureReason.NONE and not _mends(preview, rests):
			return preview
	return null


## A rest on the way mends what `preview` was refused for.
static func _mends(preview: PracticeResult, rests: PracticeEstimate.Rests) -> bool:
	return rests != PracticeEstimate.Rests.NONE and TrainingRun.rest_mends_practice(preview, true)


## The 练习 through `use_id` as far as it can be asked at all (through()); `spent`: one refused for
## what is at hand (气, 神, 内力, 法力) is asked all the same.
static func _asked(state: CharacterState, catalog: ContentCatalog, use_id: StringName, preview: PracticeResult, spot_percent: int, rests: PracticeEstimate.Rests, spent: bool = false) -> PracticeOffer:
	var special: SkillDefinition = catalog.skill(state.skills.mapped_skill(use_id))
	if special == null or catalog.skill(use_id) == null or special.practice_policy() == null or special.practice_policy() is UnpracticeablePracticePolicy:
		return null
	if preview == null:
		return null
	if preview.failure_reason != PracticeResult.FailureReason.NONE and not _mends(preview, rests):
		if not spent or not TrainingRun.rest_mends_practice(preview, true):
			return null
	var offer := PracticeOffer.new()
	offer.use_id = use_id
	offer.skill_id = special.skill_id
	offer.level = state.skills.raw_level(special.skill_id)
	offer.basic = state.skills.raw_level(use_id)
	if offer.basic <= offer.level:
		return null
	offer._ask_rule(state)
	offer.conjuring = special.practice_policy().conjuring
	offer._state = state
	offer._policy = special.practice_policy()
	offer._spot_percent = spot_percent
	offer._pacing = catalog.pacing()
	offer._rests = rests
	return offer


## valid_learn() as practice.c would ask it at each level on the way (`preview` asked it at this
## one): how far it lets practice go. What the hands hold is the same at every level: not asked.
func _ask_rule(state: CharacterState) -> void:
	reach = basic
	var rule: SkillLearnPolicy = SkillLearnPolicyRegistry.known(true).policy_for(skill_id)
	if rule == null or rule is DefaultSkillLearnPolicy:
		return
	for at: int in range(level + 1, basic):
		var allowed: SkillLearnPolicyResult = state.skills.probe_raw_level(skill_id, at, rule.evaluate.bind(state))
		if allowed.status != SkillLearnPolicyResult.Status.ALLOWED:
			reach = at
			barred = allowed
			return


## 练习 of `skill_id` through the use that takes it furthest now (a page asks by the skill), or
## null. `preview_of` (use -> PracticeResult) and `percent_of` (use -> the place's percent) are the
## map's.
static func of_skill(state: CharacterState, catalog: ContentCatalog, skill_id: StringName, preview_of: Callable, percent_of: Callable, rests: PracticeEstimate.Rests) -> PracticeOffer:
	var skill: SkillDefinition = catalog.skill(skill_id)
	if skill == null:
		return null
	var best: PracticeOffer = null
	for candidate: StringName in skill.valid_enabled_uses():
		if state.skills.mapped_skill(candidate) != skill_id:
			continue
		var offer: PracticeOffer = through(state, catalog, candidate, preview_of.call(candidate), percent_of.call(candidate), rests)
		if offer != null and (best == null or offer.ceiling > best.ceiling):
			best = offer
	return best


## What the run to `target` comes to, or as far as the rules let it go.
func estimate(target: int) -> PracticeEstimate:
	return PracticeEstimate.of(_state, use_id, mini(target, reach), _policy, _spot_percent, _pacing, _rests, ends_rested and LearnEstimate.ends_rested(_pacing))


## The game minutes the run to `ceiling` likely takes; 0 where that is not to be told (`conjuring`).
func minutes() -> int:
	return 0 if conjuring != null else estimate(ceiling).minutes


## What a practice of it costs (practice_skill()'s own).
func policy() -> PracticePolicy:
	return _policy
