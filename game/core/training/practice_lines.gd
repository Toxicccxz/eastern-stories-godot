class_name PracticeLines
extends RefCounted

## Native (请教一页 三; DECISIONS「一行一块牌」): what the 请教 and 武学 pages say of 练习 before it
## begins: why it has no level to give (PracticeBar), and what bounds the level on its plate. In
## the shown language; the run's own lines are TrainingLines'.

# TRANSLATORS: 请教 and 武学 pages, under a school's art that is as high as its basic skill {basic}, or higher: practice takes it no higher than that; {basic} has to rise first.
const WHY_BASIC: String = "练习越不过{basic}：{basic}先往上，它才练得动"
# TRANSLATORS: 请教 page, under a school's art pointed at that the player has learned but put to no use (激发, on the 武学 page): practice needs that.
const WHY_NOT_ENABLED: String = "还没激发：到武学页激发了才练得动"
# TRANSLATORS: 请教 and 武学 pages, under a school's art: practising it wants a maximum 内力 of {need}; the player's is {have}.
const WHY_FORCE_MOST: String = "练它要内力上限 {need}（现在 {have}）"
# TRANSLATORS: the same for 法力 (mana).
const WHY_MANA_MOST: String = "练它要法力上限 {need}（现在 {have}）"
# TRANSLATORS: 请教 and 武学 pages, under a school's art: practising it further takes {need} 内力 at hand; the player has {have} left.
const WHY_FORCE_SPENT: String = "内力不够往上练：要 {need}（现在 {have}）"
# TRANSLATORS: the same for 法力 (mana).
const WHY_MANA_SPENT: String = "法力不够往上练：要 {need}（现在 {have}）"
# TRANSLATORS: 请教 and 武学 pages, under a skill: the player is too tired for a whole level of it (or to sit in 打坐 for one point more) and no rest is taken on the way now (the line under it says why).
const WHY_WORN: String = "累了：歇过才往上得去"
# TRANSLATORS: 请教 and 武学 pages, under a skill: its next level takes more 精 (or 气, 神) than the player has even rested, so it needs a rest on the way, and no rest is taken now (the line under it says why).
const WHY_LONG: String = "这一级一口气上不去：中途得歇"
# TRANSLATORS: 武学 page, under a skill or 打坐: the player has no water left, so a rest would bring nothing back: drink first.
const WHY_THIRSTY: String = "口干舌燥，歇不回来：喝过水再来"
# TRANSLATORS: 请教 and 武学 pages, under the line before, while a timed errand keeps the player from resting: come back once the errand is done.
const WAY_AFTER_TASK: String = "有限时的差事在身，这里不歇：差事了结再来"
# TRANSLATORS: 武学 page, under such a line, while a timed errand runs: training takes no rest by itself then; 「歇到回满」 is the button of that name on this page (write it as that button is translated).
const WAY_REST_BY_HAND: String = "有限时的差事在身，不自己歇：要歇就点「歇到回满」"

# TRANSLATORS: 请教 page, under a school's art whose practice wants more 内力 (inner force) than the player has left, and 武学 page the same: where that comes from (打坐 is the sitting practice on the 武学 page).
const WAY_EXERCISE: String = "打坐：内力回来了再练"
# TRANSLATORS: the same for 法力 (冥思 is the meditation on the 武学 page).
const WAY_MEDITATE: String = "冥思：法力回来了再练"
# TRANSLATORS: 武学 page, under a school's art whose practice wants a higher maximum of 内力 (inner force): 打坐 is what raises it.
const WAY_EXERCISE_MOST: String = "打坐：先把内力上限坐上去"
# TRANSLATORS: the same for the maximum of 法力 (mana), which 冥思 raises.
const WAY_MEDITATE_MOST: String = "冥思：先把法力上限坐上去"

# TRANSLATORS: 武学 page, under a plate that takes days (「练到 N 级」, 「打坐到 N」): its rests use up food and water, and at its end the player will be about out of both.
const NOTE_SUPPLIES: String = "这一趟下来又饿又渴：先备好吃的喝的"

# TRANSLATORS: 武学 page, under the plate 「练到 N 级」 and on a basic skill's card: practice raises the skill to {level}, the level of its basic skill {basic}.
const NOTE_BASIC: String = "练习可练到 {level} 级（{basic}的等级）"
# TRANSLATORS: the same where the 内力 (inner force) at hand pays for practising up to {level} only.
const NOTE_FORCE: String = "内力只够练到 {level} 级"
# TRANSLATORS: the same where the 法力 (mana) at hand pays for practising up to {level} only.
const NOTE_MANA: String = "法力只够练到 {level} 级"
# TRANSLATORS: the same: the rests on the way use up the food and water the player carries, and at {level} the player is too thirsty to go on.
const NOTE_THIRSTY: String = "到 {level} 级就口干舌燥了：喝过水再接着来"
# TRANSLATORS: the same while no rest is taken on the way (a timed errand runs): what the player has left pays for practising up to {level} only.
const NOTE_TIRED: String = "歇不得：只够练到 {level} 级"
# TRANSLATORS: the same where the art's own rule stops practice there: {why} is that rule's sentence (你的音律之学修为不够，无法领悟更高深的步玄七诀。).
const NOTE_BARRED: String = "再往上：{why}"
# TRANSLATORS: 请教 and 武学 pages, under the plate 「练习」 of 茅山道术: any practice may conjure up {npcs} (观想虫或观想兽), which attacks at once, and the run stops there.
const NOTE_CONJURES: String = "随时可能变出{npcs}：一来就停"


## 练到 14 级; where no level can be promised (what a practice conjures ends the run), 练习.
static func plate(offer: PracticeOffer) -> String:
	if offer.conjuring != null:
		return ShownText.of(TranslationServer.translate("练习"))
	# TRANSLATORS: 请教 and 武学 pages, a plate (a button: keep it short) of a school's art: practise it up to level {level}; it costs no potential.
	return ShownText.of(TranslationServer.translate("练到 {level} 级", &"plate").format({"level": offer.ceiling}))


## Why practice gives no level now, in a line; "" where it does.
static func why(bar: PracticeBar, catalog: ContentCatalog) -> String:
	match bar.why:
		PracticeBar.Why.NOT_ENABLED:
			return _fill(WHY_NOT_ENABLED)
		PracticeBar.Why.NEVER:
			return _own_word(bar.skill.practice_fail)
		PracticeBar.Why.POLICY:
			return _own_word(bar.skill.valid_learn_line(bar.refusal.skill_learn_policy_result))
		PracticeBar.Why.FORCE_MOST:
			return _fill(WHY_FORCE_MOST, {"need": bar.need, "have": bar.have})
		PracticeBar.Why.MANA_MOST:
			return _fill(WHY_MANA_MOST, {"need": bar.need, "have": bar.have})
		PracticeBar.Why.FORCE_SPENT:
			return _fill(WHY_FORCE_SPENT, {"need": bar.need, "have": bar.have})
		PracticeBar.Why.MANA_SPENT:
			return _fill(WHY_MANA_SPENT, {"need": bar.need, "have": bar.have})
		PracticeBar.Why.TIRED:
			return _fill(WHY_LONG if bar.long else WHY_WORN)
		PracticeBar.Why.THIRSTY:
			return _fill(WHY_THIRSTY)
		PracticeBar.Why.REFUSED:
			var lines: Array[ColoredLine] = TrainingLines.practice(bar.refusal, bar.skill, bar.refusal.standing_conjured)
			return "" if lines.is_empty() else ShownText.of(lines[0].text)
		PracticeBar.Why.BASIC:
			return _fill(WHY_BASIC, {"basic": _name(catalog, bar.through)})
	return ""


## What bounds the level on the plate of `offer`: its basic skill, its own rule, or what gives out
## before that. Where the plate has no level: how high practice takes it, and what may end it.
static func note(offer: PracticeOffer, catalog: ContentCatalog) -> String:
	var values: Dictionary = {"level": offer.ceiling, "basic": _name(catalog, offer.use_id)}
	if offer.whole.thirsty:
		return _fill(NOTE_THIRSTY, values)
	if offer.whole.tired:
		return _fill(NOTE_TIRED, values)
	if offer.short_of == &"force":
		return _fill(NOTE_FORCE, values)
	if offer.short_of == &"mana":
		return _fill(NOTE_MANA, values)
	if offer.barred != null:
		return _fill(NOTE_BARRED, {"why": _own_word(catalog.skill(offer.skill_id).valid_learn_line(offer.barred))})
	return _fill(NOTE_BASIC, values)


## Under the plate of an art whose practice may conjure something up: that it may, and what comes of
## the run then.
static func conjures(conjuring: PracticeConjuring, catalog: ContentCatalog) -> String:
	return _fill(NOTE_CONJURES, {"npcs": conjured(conjuring, catalog)})


## What a practice may conjure up, by name (观想虫或观想兽).
static func conjured(conjuring: PracticeConjuring, catalog: ContentCatalog) -> String:
	var names: Array[String] = []
	for npc_id: StringName in conjuring.npc_ids:
		names.append(TranslationServer.translate(catalog.npc(npc_id).display_name))
	# TRANSLATORS: between two names (观想虫或观想兽): write it with the spaces the language puts around it.
	return String(TranslationServer.translate("或")).join(names)


static func _name(catalog: ContentCatalog, skill_id: StringName) -> String:
	var skill: SkillDefinition = catalog.skill(skill_id)
	return "" if skill == null else String(TranslationServer.translate(skill.display_name))


## A skill's own refusal, or practice.c's where it has none.
static func _own_word(line: String) -> String:
	return ShownText.of(TranslationServer.translate(line if not line.is_empty() else "你现在不能练习这项技能。"))


static func _fill(line: String, values: Dictionary = {}) -> String:
	return ShownText.of(TranslationServer.translate(line).format(values))
