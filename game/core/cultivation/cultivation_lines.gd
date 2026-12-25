class_name CultivationLines
extends RefCounted

## Native (请教一页 三; DECISIONS「打坐的气由游戏挑」): what the 请教 and 武学 pages say of 打坐, 冥思
## and 修行 to a goal before it begins: the word on the plate, and what keeps it short of what is
## wanted. In the shown language; the run's own lines are TrainingLines'.

# TRANSLATORS: a plate (a button: keep it short): sit in 打坐 until the maximum 内力 (inner force) is {maximum}.
const PLATE_EXERCISE: String = "打坐到 {maximum}"
# TRANSLATORS: a plate (a button: keep it short): 冥思 until the maximum 法力 (mana) is {maximum}.
const PLATE_MEDITATE: String = "冥思到 {maximum}"
# TRANSLATORS: a plate (a button: keep it short): 修行 until the maximum 灵力 (atman) is {maximum}.
const PLATE_RESPIRATE: String = "修行到 {maximum}"
# TRANSLATORS: 武学 page, a second, quieter plate (a button: keep it short): fill the {resource} (内力 …: inner force) at hand up to {amount}, past its maximum; the maximum itself stays as it is.
const PLATE_FILL: String = "{resource}蓄到 {amount}"
# TRANSLATORS: the hover of that plate: {resource} (内力 …) at hand may be filled past its maximum, up to twice as much.
const FILL_HINT: String = "{resource}可以蓄过上限，最多到上限的两倍。"
# TRANSLATORS: after the line before, for 内力 (inner force): 运功疗伤 (healing a wound with inner force) takes {cost} points more than the maximum.
const FILL_HINT_HEAL: String = "运功疗伤要比上限多出 {cost} 点内力。"
# TRANSLATORS: under such a plate: the maximum grows no further than {cap} for now, which is short of what is asked for; {basic} (基本内功 …) is not high enough yet for more.
const NOTE_CAP: String = "眼下最多到 {cap}：{basic}还不够高"
# TRANSLATORS: under such a plate where nobody feeds the player: the rests on the way use up food and water, and at {maximum} the player is too thirsty to go on.
const NOTE_THIRSTY: String = "到 {maximum} 就口干舌燥了：喝过水再接着来"
# TRANSLATORS: under such a plate while the player cannot rest here (the reason stands beside it): it goes as far as the 气 (神, 精) at hand pays.
const NOTE_TIRED: String = "歇不得：只够到 {maximum}"

## The basic skill each cultivation's bottleneck waits on.
const BASICS: Dictionary[TrainingRun.Kind, StringName] = {
	TrainingRun.Kind.EXERCISE: SkillIds.FORCE, TrainingRun.Kind.MEDITATE: SkillIds.SPELLS, TrainingRun.Kind.RESPIRATE: SkillIds.MAGIC,
}
const _PLATES: Dictionary[TrainingRun.Kind, String] = {
	TrainingRun.Kind.EXERCISE: PLATE_EXERCISE, TrainingRun.Kind.MEDITATE: PLATE_MEDITATE, TrainingRun.Kind.RESPIRATE: PLATE_RESPIRATE,
}


## 打坐到 50 (冥思到 …, 修行到 …).
static func plate(kind: TrainingRun.Kind, maximum: int) -> String:
	return _fill(_PLATES[kind], {"maximum": maximum})


## 内力蓄到 140 (法力蓄到 …, 灵力蓄到 …): CultivationOffer.FILL.
static func fill_plate(kind: TrainingRun.Kind, amount: int) -> String:
	return _fill(PLATE_FILL, {"resource": TranslationServer.translate(TrainingLines.RUN_RESOURCES[kind]), "amount": amount})


## What filling it past its maximum is good for.
static func fill_hint(kind: TrainingRun.Kind) -> String:
	var hint: String = _fill(FILL_HINT, {"resource": TranslationServer.translate(TrainingLines.RUN_RESOURCES[kind])})
	return hint if kind != TrainingRun.Kind.EXERCISE else hint + "\n" + _fill(FILL_HINT_HEAL, {"cost": HealExertFunction.COST})


## What keeps `told` (of `offer`, towards a maximum of `need`) short of it; "" where nothing does.
## `basic`: the skill the bottleneck waits on (BASICS).
static func note(offer: CultivationOffer, told: CultivationEstimate, need: int, basic: SkillDefinition) -> String:
	if told.thirsty:
		return _fill(NOTE_THIRSTY, {"maximum": told.maximum})
	if told.tired:
		return _fill(NOTE_TIRED, {"maximum": told.maximum})
	if offer.cap < need:
		return _fill(NOTE_CAP, {"cap": offer.cap, "basic": TranslationServer.translate(basic.display_name)})
	return ""


## Why `told` raises the maximum by not one point though the bottleneck would let it: the water is
## gone, or what is at hand does not pay for it and there is no rest to take.
static func why(told: CultivationEstimate) -> String:
	return _fill(PracticeLines.WHY_THIRSTY if told.thirsty else PracticeLines.WHY_WORN, {})


static func _fill(line: String, values: Dictionary) -> String:
	return ShownText.of(TranslationServer.translate(line).format(values))
