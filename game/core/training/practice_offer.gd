class_name PracticeOffer
extends RefCounted

## Native (练功 二; DECISIONS「练习快结算」): what a continuous 练习 can be told before it begins —
## through which use, from which level, how far. practice.c takes a skill no further than the use's
## basic skill; 内力 or 法力, which a rest does not bring back, may give out sooner. One judgement
## for every page that asks (武学, a teacher's). Nothing is changed by looking.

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

var _state: CharacterState
var _policy: PracticePolicy
var _spot_percent: int = 100
var _pacing: PacingDefinition


## 练习 through `use_id`, or null when there is nothing to choose: no skill enabled on it, no level
## left under the basic skill, practice refusing for more than 气 or 神 short (`preview`:
## PracticeService's look, nothing changed: no weapon, no water, no 内力 …), or not one level paid
## for. `spot_percent`: the place's (DECISIONS「练功的地方」).
static func through(state: CharacterState, catalog: ContentCatalog, use_id: StringName, preview: PracticeResult, spot_percent: int) -> PracticeOffer:
	var special: SkillDefinition = catalog.skill(state.skills.mapped_skill(use_id))
	if special == null or catalog.skill(use_id) == null or special.practice_policy() == null or special.practice_policy() is UnpracticeablePracticePolicy:
		return null
	if preview == null or (preview.failure_reason != PracticeResult.FailureReason.NONE and not TrainingRun.rest_mends_practice(preview)):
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
	if offer.basic <= offer.level:
		return null
	var whole: PracticeEstimate = offer.estimate(offer.basic)
	offer.ceiling = whole.level
	offer.short_of = whole.short_of
	return offer if offer.ceiling > offer.level else null


## 练习 of `skill_id` through the use that takes it furthest now (a teacher's page asks by the
## skill), or null. `preview_of` (use -> PracticeResult) and `percent_of` (use -> the place's
## percent) are the map's.
static func of_skill(state: CharacterState, catalog: ContentCatalog, skill_id: StringName, preview_of: Callable, percent_of: Callable) -> PracticeOffer:
	var skill: SkillDefinition = catalog.skill(skill_id)
	if skill == null:
		return null
	var best: PracticeOffer = null
	for candidate: StringName in skill.valid_enabled_uses():
		if state.skills.mapped_skill(candidate) != skill_id:
			continue
		var offer: PracticeOffer = through(state, catalog, candidate, preview_of.call(candidate), percent_of.call(candidate))
		if offer != null and (best == null or offer.ceiling > best.ceiling):
			best = offer
	return best


## What the run to `target` comes to.
func estimate(target: int) -> PracticeEstimate:
	return PracticeEstimate.of(_state, use_id, target, _policy, _spot_percent, _pacing, -1, ends_rested and LearnEstimate.ends_rested(_pacing))
