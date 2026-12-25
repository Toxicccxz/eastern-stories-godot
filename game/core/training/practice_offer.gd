class_name PracticeOffer
extends RefCounted

## Native (练功 二; DECISIONS「练习快结算」): what a continuous 练习 can be told before it begins —
## through which use, from which level, how far. practice.c takes a skill no further than the use's
## basic skill; 内力 or 法力 may give out sooner: what is at hand, and, where the run rests fed
## (`fed`; DECISIONS「歇的时候内力也回来」), what its rests bring back. One judgement for every page
## that asks (武学, a teacher's). Nothing is changed by looking.

## The use practised and the skill enabled on it.
var use_id: StringName = &""
var skill_id: StringName = &""
## The skill's level now.
var level: int = 0
## The basic skill's level: practice.c's bound.
var basic: int = 0
## How far practice takes it now: `basic`, or less where `short_of` (&"force", &"mana") gives out.
var ceiling: int = 0
var short_of: StringName = &""

## 练完是歇好的 (pacing training_ends_rested): the run is held beside a teacher and ends rested, so
## the time told is all its rests' (set by the page that asks there).
var ends_rested: bool = false

## 内力 and 法力 (PracticePolicy.refusal()'s names): what a fed rest brings back as well
## (TrainingRun.rest_mends_practice()).
const FED_BACK: Array[StringName] = [&"force", &"mana"]

var _state: CharacterState
var _policy: PracticePolicy
var _spot_percent: int = 100
var _pacing: PacingDefinition
var _fed: bool = false


## 练习 through `use_id`, or null when there is nothing to choose: no skill enabled on it, no level
## left under the basic skill, practice refusing for more than 气 or 神 short (`preview`:
## PracticeService's look, nothing changed: no weapon, no water, no 内力 …), or not one level paid
## for. `spot_percent`: the place's (DECISIONS「练功的地方」). `fed`: the run rests by itself where the
## school feeds it: its rests bring 内力 and 法力 back too.
static func through(state: CharacterState, catalog: ContentCatalog, use_id: StringName, preview: PracticeResult, spot_percent: int, fed: bool = false) -> PracticeOffer:
	var offer: PracticeOffer = _asked(state, catalog, use_id, preview, spot_percent, fed)
	if offer == null:
		return null
	var whole: PracticeEstimate = offer.estimate(offer.basic)
	offer.ceiling = whole.level
	offer.short_of = whole.short_of
	return offer if offer.ceiling > offer.level else null


## What holds 练习 of `skill_id` under its next level for want of 内力 or 法力 (an estimate that
## stopped there: its short_of and asks), through the use that stands highest; null where practice
## has a level to give, or something else holds it (through()).
static func held(state: CharacterState, catalog: ContentCatalog, skill_id: StringName, preview_of: Callable, percent_of: Callable, fed: bool = false) -> PracticeEstimate:
	var skill: SkillDefinition = catalog.skill(skill_id)
	if skill == null:
		return null
	var found: PracticeEstimate = null
	for candidate: StringName in skill.valid_enabled_uses():
		if state.skills.mapped_skill(candidate) != skill_id:
			continue
		# Short of 内力 or 法力 for one practice even: the same want.
		var offer: PracticeOffer = _asked(state, catalog, candidate, preview_of.call(candidate), percent_of.call(candidate), fed, true)
		if offer == null:
			continue
		var next: PracticeEstimate = offer.estimate(offer.level + 1)
		if next.level > offer.level:
			return null
		if FED_BACK.has(next.short_of) and found == null:
			found = next
	return found


## The 练习 through `use_id` as far as it can be asked at all (through()); `spent`: one refused for
## 内力 or 法力 short is asked all the same.
static func _asked(state: CharacterState, catalog: ContentCatalog, use_id: StringName, preview: PracticeResult, spot_percent: int, fed: bool, spent: bool = false) -> PracticeOffer:
	var special: SkillDefinition = catalog.skill(state.skills.mapped_skill(use_id))
	if special == null or catalog.skill(use_id) == null or special.practice_policy() == null or special.practice_policy() is UnpracticeablePracticePolicy:
		return null
	if preview == null:
		return null
	if preview.failure_reason != PracticeResult.FailureReason.NONE and not TrainingRun.rest_mends_practice(preview, fed):
		if not spent or not TrainingRun.practice_store_short(preview):
			return null
	var offer := PracticeOffer.new()
	offer.use_id = use_id
	offer.skill_id = special.skill_id
	offer.level = state.skills.raw_level(special.skill_id)
	offer.basic = state.skills.raw_level(use_id)
	offer._state = state
	offer._policy = special.practice_policy()
	offer._spot_percent = spot_percent
	offer._pacing = catalog.pacing()
	offer._fed = fed
	return null if offer.basic <= offer.level else offer


## 练习 of `skill_id` through the use that takes it furthest now (a teacher's page asks by the
## skill), or null. `preview_of` (use -> PracticeResult) and `percent_of` (use -> the place's
## percent) are the map's.
static func of_skill(state: CharacterState, catalog: ContentCatalog, skill_id: StringName, preview_of: Callable, percent_of: Callable, fed: bool = false) -> PracticeOffer:
	var skill: SkillDefinition = catalog.skill(skill_id)
	if skill == null:
		return null
	var best: PracticeOffer = null
	for candidate: StringName in skill.valid_enabled_uses():
		if state.skills.mapped_skill(candidate) != skill_id:
			continue
		var offer: PracticeOffer = through(state, catalog, candidate, preview_of.call(candidate), percent_of.call(candidate), fed)
		if offer != null and (best == null or offer.ceiling > best.ceiling):
			best = offer
	return best


## What the run to `target` comes to. `at_hand`: for a run with no rest to take, the 气 and 神 it
## has (PracticeEstimate.of()); below 0: it rests on the way.
func estimate(target: int, at_hand: Vector2i = Vector2i(-1, -1)) -> PracticeEstimate:
	return PracticeEstimate.of(_state, use_id, target, _policy, _spot_percent, _pacing, -1, ends_rested and LearnEstimate.ends_rested(_pacing), at_hand, _fed)


## What a practice of it costs (practice_skill()'s own).
func policy() -> PracticePolicy:
	return _policy
