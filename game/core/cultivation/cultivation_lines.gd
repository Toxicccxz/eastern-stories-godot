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
# TRANSLATORS: beside such a plate: it takes about {time} (七个时辰 …) of game time, its rests included.
const TIME: String = "约{time}"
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


## About how long it takes; "" where it takes no time worth telling.
static func time(told: CultivationEstimate) -> String:
	return "" if told.minutes <= 0 else _fill(TIME, {"time": RestLines.duration(told.minutes)})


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


static func _fill(line: String, values: Dictionary) -> String:
	return ShownText.of(TranslationServer.translate(line).format(values))
