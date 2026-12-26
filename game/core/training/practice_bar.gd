class_name PracticeBar
extends RefCounted

## Native (请教一页 三; DECISIONS「一行一块牌」): what keeps 练习 of a school's art from giving it a
## level now, judged once for every page that asks — a teacher's (TeachBoard) and the 武学 page —
## and said in the same words (PracticeLines.why()). Nothing is changed by looking.

enum Why {
	## Nothing: practice has a level to give.
	NONE,
	## It is put to no use (激发): practice.c practises what a use has enabled.
	NOT_ENABLED,
	## practice_skill() refuses whatever: it is only learned (封山派内功 …).
	NEVER,
	## practice.c asks valid_learn() as well, and that refuses (`refusal`).
	POLICY,
	## The maximum 内力 or 法力 is under what one practice asks (`need`, `have`).
	FORCE_MOST,
	MANA_MOST,
	## The 内力 or 法力 at hand, with what the rests bring back, does not pay its next level.
	FORCE_SPENT,
	MANA_SPENT,
	## No rest is to be had, and the 气 or 神 at hand does not pay it. `long`: rested it would not
	## either (the level asks a rest on the way).
	TIRED,
	## The water the player carries gives out before the level comes.
	THIRSTY,
	## practice_skill()'s own word (`refusal`): no weapon, no water here, what it conjured stands.
	REFUSED,
	## Its basic skill stands no higher (practice.c: progress and no level).
	BASIC,
}

var why: Why = Why.NONE
var skill: SkillDefinition
## The use it is practised through: of those enabled with it, the one whose basic skill stands
## highest; &"" for none.
var through: StringName = &""
var need: int = 0
var have: int = 0
var long: bool = false
var refusal: PracticeResult


## Asked as PracticeOffer.of_skill() is. Said first is what nothing here mends: the art's own rules,
## then its basic skill — with that no higher, neither a weapon nor a rest gives it a level —, then
## what it is refused or short of now. `conjures`: 练习 of an art that conjures (茅山道术) is asked for
## that too, with no level to give: what keeps a single practice from being done is said before its
## basic skill is, and BASIC then says that nothing does.
static func of(state: CharacterState, catalog: ContentCatalog, skill_id: StringName, preview_of: Callable, percent_of: Callable, rests: PracticeEstimate.Rests, conjures: bool = false) -> PracticeBar:
	var bar := PracticeBar.new()
	bar.skill = catalog.skill(skill_id)
	if bar.skill == null:
		return bar
	# What practice is refused for now where a rest does not mend it (null: not refused), and its next
	# level as it would go (null: it cannot be asked).
	bar.refusal = PracticeOffer.refused(state, catalog, skill_id, preview_of, rests)
	var next: PracticeEstimate = PracticeOffer.next_level(state, catalog, skill_id, preview_of, percent_of, rests)
	for use_id: StringName in bar.skill.valid_enabled_uses():
		if state.skills.mapped_skill(use_id) == skill_id and (bar.through.is_empty() or state.skills.raw_level(use_id) > state.skills.raw_level(bar.through)):
			bar.through = use_id
	var policy: PracticePolicy = bar.skill.practice_policy()
	var paid := policy as VitalityInnerForcePracticePolicy
	var level: int = state.skills.raw_level(skill_id)
	var idle: bool = not bar.through.is_empty() and state.skills.raw_level(bar.through) <= level
	conjures = conjures and policy != null and policy.conjuring != null
	if idle and conjures and (bar.refusal == null or TrainingRun.rest_mends_practice(bar.refusal, true)):
		next = PracticeEstimate.once(state, policy, catalog.pacing(), rests)
	if bar.through.is_empty():
		bar.why = Why.NOT_ENABLED
	elif policy == null or policy is UnpracticeablePracticePolicy:
		bar.why = Why.NEVER
	elif bar.refusal != null and bar.refusal.failure_reason == PracticeResult.FailureReason.VALID_LEARN_REJECTED:
		bar.why = Why.POLICY
	elif idle and not conjures:
		bar.why = Why.BASIC
	elif paid != null and paid.required_inner_force > state.recovery.inner_force.maximum:
		bar._wants(Why.FORCE_MOST, paid.required_inner_force, state.recovery.inner_force.maximum)
	elif paid != null and paid.required_mana > state.recovery.mana.maximum:
		bar._wants(Why.MANA_MOST, paid.required_mana, state.recovery.mana.maximum)
	elif next != null and next.level > level:
		bar.why = Why.NONE
	elif next != null and next.short_of == &"mana":
		bar._wants(Why.MANA_SPENT, next.asks, state.recovery.mana.current)
	elif next != null and next.short_of == &"force":
		bar._wants(Why.FORCE_SPENT, next.asks, state.recovery.inner_force.current)
	elif next != null and next.thirsty:
		bar.why = Why.THIRSTY
	elif next != null and next.tired:
		bar.why = Why.TIRED
		bar.long = next.long
	elif bar.refusal != null:
		bar.why = Why.REFUSED
	elif idle:
		bar.why = Why.BASIC
	return bar


func _wants(p_why: Why, p_need: int, p_have: int) -> void:
	why = p_why
	need = p_need
	have = p_have
