class_name NpcInquiry
extends RefCounted

## cmds/std/ask.c with adm/daemons/inquiryd.c: the player asks a speaking NPC in
## the same place about a topic. Lines come back as the player reads them (你).
## The topic list stands in for typing `ask <npc> about <topic>`: ES2's own list
## (这里, 名字, 传闻, then the NPC's set("inquiry") keys), with an NPC's English
## `here`/`name`/`rumors` answer behind the Chinese topic instead of a second entry.

const HERE: String = "这里"
const NAME: String = "名字"
const RUMORS: String = "传闻"
const DEFAULT_TOPICS: Array[String] = [HERE, NAME, RUMORS]
const ENGLISH_TOPICS: Dictionary[String, String] = {HERE: "here", NAME: "name", RUMORS: "rumors"}

## answer_id_of(): the NPC's fixed lines, its first rule (the n-th is FIRST_RULE + n) and its first
## kee case (herbalist.c heal_me(): the n-th is FIRST_KEE_CASE + n).
const FIXED_ANSWER: int = 1
const FIRST_RULE: int = 2
const FIRST_KEE_CASE: int = 1000

## How a listed topic stands for the asker now (DECISIONS「打听话题」): FRESH not yet heard as it
## would be answered now; LEADS its answer moves something on (moves_on(), or a quest step or a
## 任务 page entry waits for it: the caller knows those); SPENT heard before and answered the same
## way now (CharacterState.asked_topics); LORE its answer is a line of a school's hearsay the
## 见识录 does not have yet (owner 2026-11-29: marked, less than LEADS), or a line a chain of
## hearsay on the 任务 page waits for (JournalChainDefinition.lore; DECISIONS「志怪甲」).
enum Standing { FRESH, LEADS, SPENT, LORE }

## ask.c msg_dunno, $n the NPC.
const DUNNO: Array[String] = [
	"%s摇摇头，说道：没听说过。",
	"%s睁大眼睛望著你，显然不知道你在说什麽。",
	"%s耸了耸肩，很抱歉地说：无可奉告。",
	"%s说道：嗯....这我可不清楚，你最好问问别人吧。",
	"%s想了一会儿，说道：对不起，你问的事我实在没有印象。",
]


## The asking player's rankd.c facts, eff_kee * 100 / max_kee for an answer
## judged on how hurt they are (NpcTalk.KeeAnswer) and their marks, which hold the
## set_temp() flags an answer function asks (NpcInquiryRule).
class Asker:
	extends RefCounted
	var gender: StringName
	var age: int
	var class_id: StringName
	var kee_percent: int
	var marks: Dictionary[String, int] = {}
	## query("combat_exp") (guard.c ask_me()'s 20000).
	var combat_exp: int = 0
	## The ids of what the asker carries (NpcInquiryRule.asker_carries; ScriptedAct.Facts.carried).
	var carried: Array[String] = []
	## The asker's family (NpcInquiryRule.asker_family); "" for none. Set by who makes the asker.
	var family_id: StringName = &""
	## The asker's caught steals (CrimeRecord.thief; NpcInquiryRule.asker_thief_above). Set by who makes the asker.
	var thief: int = 0
	## Whether a condition holds for the asker now (NpcInquiryRule.asker_when): (JournalEntryDefinition)
	## -> bool. Set by who makes the asker; without it such a rule matches nobody.
	var holds: Callable = Callable()

	func _init(p_gender: StringName = &"", p_age: int = 0, p_class_id: StringName = &"", p_kee_percent: int = 100, p_marks: Dictionary[String, int] = {}, p_combat_exp: int = 0, p_carried: Array[String] = []) -> void:
		gender = p_gender
		age = p_age
		class_id = p_class_id
		kee_percent = p_kee_percent
		marks = p_marks
		combat_exp = p_combat_exp
		carried = p_carried


## What asking did: the lines the player reads (in their colours: a whisper is GRN),
## the marks to set on the asker, the temps to set on them (set_temp(): saved too) and
## the item the NPC hands over (`gives`: the caller makes it and tells give.c's line),
## with the mark set only once it was handed over (`mark_on_give`: had_jade).
class Answer:
	extends RefCounted
	var lines: Array[ColoredLine] = []
	var marks: Array[String] = []
	var temps: Array[String] = []
	var gives: StringName = &""
	## The asker's items the answer takes (NpcInquiryRule.takes).
	var takes: Array[StringName] = []
	var mark_on_give: String = ""
	## Something the NPC carries that it hands over (NpcInquiryRule.hands_over), how
	## many, and what it says once it did (`after`) or when it had none (`after_empty`).
	var hands_over: StringName = &""
	var hands_over_amount: int = 0
	var after: Array[ColoredLine] = []
	var after_empty: Array[ColoredLine] = []
	## do_vendor_list(): the caller writes the NPC's goods list after the lines.
	var vendor_list: bool = false
	## delete("inquiry/<topic>"): the topics the NPC no longer answers (NpcRuntimeState).
	var forgets: Array[String] = []
	## What the NPC tells over the next seconds (the caller starts its call_outs).
	var make: NpcMaking
	## The NPC answered the topic itself (its fixed lines, or a rule that acted), not ask.c's
	## 没听说过, a refusal or a relay (the 任务 page records only what was said).
	var answered: bool = false
	## The mood the NPC puts itself in (NpcInquiryRule.mood; the caller does it), and whether
	## it then attacks the asker (kill_ob()).
	var mood: String = ""
	var attacks: bool = false
	## Whether it leaves for good once it has answered (NpcInquiryRule.leaves; the caller does it).
	var leaves: bool = false
	## Another NPC definition, the first of which in the room leaves for good (NpcInquiryRule.also_leaves).
	var also_leaves: StringName = &""
	## The stage judged again once it has answered (NpcInquiryRule.restage; the caller does it).
	var restage: bool = false
	## The ending told once it has answered (NpcInquiryRule.epilogue; the caller tells it); "" none.
	var epilogue: StringName = &""
	## The title the answer gives the asker ("" none; DECISIONS「问话给头衔」).
	var title: String = ""
	## Whether the answer clears the asker's caught steals (NpcInquiryRule.pardons_thief; the caller does it).
	var pardons_thief: bool = false
	## 战斗拍数 D: the CombatInsights key the asker gets for this answer (hearsay, a guide's 打法); "" none.
	var hearsay: String = ""

	func texts() -> Array[String]:
		return ColoredLine.texts(lines)

	func say(text: String) -> void:
		lines.append(ColoredLine.new(text))


## What the player can ask `definition` about, in ES2's listing order; a topic the NPC
## deleted (`forgotten`) is gone, though 这里, 名字 and 传闻 are always there to ask. `marks` are
## the asker's saved marks: a topic with `listed_marks` (NpcTalk.listed_for()) is left out for one
## who does not hold them; null lists every topic (what the NPC can be asked at all).
static func topics(definition: NpcDefinition, forgotten: Array[String] = [], marks: Variant = null) -> Array[String]:
	var result: Array[String] = DEFAULT_TOPICS.duplicate()
	if definition == null:
		return result
	var talk: NpcTalk = definition.talk()
	for topic: String in talk.inquiry_topics():
		if marks is Dictionary and not talk.listed_for(topic, marks):
			continue
		if not result.has(topic) and not ENGLISH_TOPICS.values().has(topic) and not forgotten.has(topic):
			result.append(topic)
	return result


## Whether asking `topic` now gets an answer of the NPC's own (DECISIONS「打听话题」): its fixed
## lines (a kee answer only for one hurt as it asks), a rule the asker meets (one with a `chance`
## counts: it may answer) or its relay_ask(); not ask.c's own lines alone (名字's 可真会开玩笑, 这里's
## 不便多说, 没听说过), which the list leaves out. A topic the NPC deleted (`forgotten`) has only its relay.
## A topic made of rules alone is not listed on the relay's strength (native, DECISIONS「志怪甲」): the
## 老太婆's 「三把木刀」 shows once one of its rules is met, not while she would only say she is deaf.
static func answers_now(definition: NpcDefinition, topic: String, asker: Asker, npc_flags: Dictionary[StringName, bool] = {}, forgotten: Array[String] = []) -> bool:
	if definition == null or asker == null:
		return false
	var talk: NpcTalk = definition.talk()
	var key: String = asked_key(definition, topic)
	if not talk.relay_ask().is_empty() and (talk.has_answer(key) or talk.inquiry_rules(key).is_empty()):
		return true
	if forgotten.has(key):
		return false
	if _fixed_now(talk, key, asker):
		return true
	for rule: NpcInquiryRule in talk.inquiry_rules(key):
		if rule.matches(asker.marks, asker.class_id, asker.gender, asker.combat_exp, npc_flags, asker.carried, asker.family_id, asker.thief, asker.holds):
			return true
	return false


## Which of its own answers the NPC would give to `topic` now: FIXED_ANSWER, FIRST_KEE_CASE + n for
## the n-th kee case, FIRST_RULE + n for the n-th rule; 0 none (ask.c's own lines, a relay, a
## deleted topic). A rule with a `chance` is passed over (no draw is made here).
static func answer_id_of(definition: NpcDefinition, topic: String, asker: Asker, npc_flags: Dictionary[StringName, bool] = {}, forgotten: Array[String] = []) -> int:
	if definition == null or asker == null:
		return 0
	var talk: NpcTalk = definition.talk()
	var key: String = asked_key(definition, topic)
	if forgotten.has(key):
		return 0
	if _fixed_now(talk, key, asker):
		return FIRST_KEE_CASE + talk.kee_case(key, asker.kee_percent) if talk.answers_by_kee(key) else FIXED_ANSWER
	var rule: NpcInquiryRule = _rule_now(definition, topic, asker, npc_flags)
	return 0 if rule == null else FIRST_RULE + talk.inquiry_rules(key).find(rule)


## Whether the answer to `topic` now would move something on for the asker (DECISIONS「打听话题」):
## a mark or temp they lack, something given, taken or handed over, a title, a pardon, the NPC
## changing (a mood, leaving, the stage judged again, a making) or an ending. `temps` are the
## asker's temp marks; `violates_unique` as answer()'s (an item that cannot be made again).
static func moves_on(definition: NpcDefinition, topic: String, asker: Asker, npc_flags: Dictionary[StringName, bool] = {}, temps: Dictionary[String, int] = {}, violates_unique: Callable = Callable(), forgotten: Array[String] = []) -> bool:
	if definition == null or asker == null:
		return false
	var talk: NpcTalk = definition.talk()
	var key: String = asked_key(definition, topic)
	if forgotten.has(key):
		return false
	var lacks: Callable = func(mark: String) -> bool: return not mark.is_empty() and int(asker.marks.get(mark, 0)) == 0
	if _fixed_now(talk, key, asker):
		return talk.answer_marks(key).any(lacks)
	var rule: NpcInquiryRule = _rule_now(definition, topic, asker, npc_flags)
	if rule == null:
		return false
	if not rule.gives.is_empty():
		# A unique thing already in the world is not made again: the rule only says its taken_lines.
		return not (violates_unique.is_valid() and violates_unique.call(rule.gives))
	return (
		lacks.call(rule.mark_asker) or rule.marks_asker.any(lacks)
		or (not rule.temp_asker.is_empty() and int(temps.get(rule.temp_asker, 0)) == 0)
		or not rule.takes.is_empty() or not rule.hands_over.is_empty() or rule.make != null
		or not rule.title.is_empty() or not rule.epilogue.is_empty() or not rule.mood.is_empty()
		or rule.attacks or rule.leaves or not rule.also_leaves.is_empty() or rule.restage
		or (rule.pardons_thief and asker.thief > 0)
	)


## The 见识录 key (CombatInsights) the answer to `topic` now gives: a school's hearsay hung on it
## (FamilyDefinition.Hearsay) or a guide's 打法; "" for none.
static func hearsay_now(definition: NpcDefinition, topic: String, asker: Asker, npc_flags: Dictionary[StringName, bool] = {}, forgotten: Array[String] = []) -> String:
	if definition == null or asker == null:
		return ""
	var key: String = asked_key(definition, topic)
	if forgotten.has(key) or _fixed_now(definition.talk(), key, asker):
		return ""
	var rule: NpcInquiryRule = _rule_now(definition, topic, asker, npc_flags)
	return "" if rule == null else rule.hearsay


## answer()'s fixed branch: lines of its own, a kee answer only when one fits how hurt the asker is.
static func _fixed_now(talk: NpcTalk, key: String, asker: Asker) -> bool:
	return talk.has_answer(key) and not (talk.answers_by_kee(key) and talk.answer(key, asker.kee_percent).is_empty())


## The rule that would answer `topic` now, a `chance` one passed over; null for none.
static func _rule_now(definition: NpcDefinition, topic: String, asker: Asker, npc_flags: Dictionary[StringName, bool]) -> NpcInquiryRule:
	if definition == null or asker == null:
		return null
	var key: String = asked_key(definition, topic)
	return NpcInquiryRule.decide(definition.talk().inquiry_rules(key), asker.marks, null, asker.class_id, asker.gender, asker.combat_exp, npc_flags, asker.carried, asker.family_id, asker.thief, asker.holds)


## The key a topic is remembered under once heard (CharacterState.asked_topics): the NPC's
## unnamed definition (every 旅客 alike) and the key asked.
static func heard_key(definition: NpcDefinition, topic: String) -> String:
	return "%s/%s" % [NpcDefinition.unnamed_id(definition.definition_id), asked_key(definition, topic)]


## The key ES2 is asked for a listed topic: 这里 asks `here` when only that is answered.
static func asked_key(definition: NpcDefinition, topic: String) -> String:
	var talk: NpcTalk = definition.talk()
	if ENGLISH_TOPICS.has(topic) and not talk.has_answer(topic) and talk.has_answer(ENGLISH_TOPICS[topic]):
		return ENGLISH_TOPICS[topic]
	return topic


## ask.c main() after present(): the question, then the answer. `conscious` is
## living(ob); `room_short` the NPC's room title; `random` draws msg_dunno.
static func ask(
	npc_definition: NpcDefinition,
	npc_gender: StringName,
	npc_age: int,
	conscious: bool,
	asker: Asker,
	topic: String,
	room_short: String,
	random: WorldInteractionRandomSource,
) -> Array[String]:
	return answer(npc_definition, npc_gender, npc_age, conscious, asker, topic, room_short, random).texts()


## ask() with what the answer does. `violates_unique` tells whether an item definition
## is F_UNIQUE and one already exists somewhere in the world (violate_unique());
## without it none does. A topic in `forgotten` the NPC deleted: ask.c's own lines.
static func answer(
	npc_definition: NpcDefinition,
	npc_gender: StringName,
	npc_age: int,
	conscious: bool,
	asker: Asker,
	topic: String,
	room_short: String,
	random: WorldInteractionRandomSource,
	violates_unique: Callable = Callable(),
	forgotten: Array[String] = [],
	npc_flags: Dictionary[StringName, bool] = {},
) -> Answer:
	var result := Answer.new()
	var lines: Array[String] = []
	if npc_definition == null or not npc_definition.can_speak() or asker == null or topic.is_empty() or random == null:
		return result
	var name: String = npc_definition.display_name
	var key: String = asked_key(npc_definition, topic)
	# Lines are put together in the shown language; `name`, `key` and `topic` stay as
	# authored for the matching below.
	var npc: String = _t(name)
	var npc_respect: String = _t(RankWords.query_respect(npc_gender, npc_age, npc_definition.class_id, npc_definition.rank_respect))
	# inquiryd.c parse_inquiry(), else ask.c's own line.
	match key:
		"name", NAME:
			lines.append(_t("你向{npc}问道：敢问{respect}尊姓大名？").format({"npc": npc, "respect": npc_respect}))
		"here", HERE:
			lines.append(_t("你向{npc}问道：这位{respect}，{self}初到贵宝地，不知这里有些什麽风土人情？").format({
				"npc": npc, "respect": npc_respect, "self": _t(RankWords.query_self(asker.gender, asker.age, asker.class_id)),
			}))
		"rumors", RUMORS:
			lines.append(_t("你向{npc}问道：这位{respect}，不知最近有没有听说什麽消息？").format({"npc": npc, "respect": npc_respect}))
		_:
			lines.append(_t("你向{npc}打听有关『{topic}』的消息。").format({"npc": npc, "topic": ShownText.topic(topic)}))
	if not conscious:
		lines.append(_t("但是很显然的，%s现在的状况没有办法给你任何答覆。") % npc)
		return _with(result, lines)
	var talk: NpcTalk = npc_definition.talk()
	var said: PackedStringArray = talk.answer(key, asker.kee_percent)
	var deleted: bool = forgotten.has(key)
	# An answer function that returns 0 leaves ask.c to its own lines.
	if not deleted and talk.has_answer(key) and not (said.is_empty() and talk.answers_by_kee(key)):
		var asker_respect: String = _t(RankWords.query_respect(asker.gender, asker.age, asker.class_id))
		for text: String in said:
			lines.append(_t("{npc}说道：{line}").format({"npc": npc, "line": NpcTalk.line(text).replace("$RESPECT", asker_respect)}))
		# The functions among the lines run (oldman2.c set_flag(); ask.c skipped them).
		result.marks.append_array(talk.answer_marks(key))
		result.answered = true
		return _with(result, lines)
	# A function that acts (shen.c give_jade()): the first rule the asker's marks meet.
	# Deviation (青石村 B): once it has said or given something, ask.c's 没听说过 that
	# followed its 0 does not follow; a function that does nothing (command("?")) still
	# leaves ask.c to its own lines.
	var rule: NpcInquiryRule = null if deleted else NpcInquiryRule.decide(talk.inquiry_rules(key), asker.marks, random, asker.class_id, asker.gender, asker.combat_exp, npc_flags, asker.carried, asker.family_id, asker.thief, asker.holds)
	if rule != null:
		_with(result, lines)
		var asker_respect: String = RankWords.query_respect(asker.gender, asker.age, asker.class_id)
		var taken: bool = not rule.gives.is_empty() and violates_unique.is_valid() and violates_unique.call(rule.gives)
		for line: NpcLine in (rule.taken_lines if taken else rule.lines):
			result.lines.append(line.colored(name, asker_respect))
		if taken:
			return result
		result.answered = true
		result.hearsay = rule.hearsay
		result.hands_over = rule.hands_over
		result.hands_over_amount = rule.amount
		for line: NpcLine in rule.after:
			result.after.append(line.colored(name, asker_respect))
		for line: NpcLine in rule.after_empty:
			result.after_empty.append(line.colored(name, asker_respect))
		result.gives = rule.gives
		result.takes = rule.takes.duplicate()
		result.mood = rule.mood
		result.attacks = rule.attacks
		result.leaves = rule.leaves
		result.also_leaves = rule.also_leaves
		result.restage = rule.restage
		result.epilogue = rule.epilogue
		result.title = rule.title
		result.pardons_thief = rule.pardons_thief
		result.vendor_list = rule.vendor_list
		result.forgets = rule.forgets
		result.make = rule.make
		if not rule.temp_asker.is_empty():
			result.temps.append(rule.temp_asker)
		result.marks.append_array(rule.marks_asker)
		if rule.gives.is_empty() and not rule.mark_asker.is_empty():
			result.marks.append(rule.mark_asker)
		elif not rule.mark_asker.is_empty():
			result.mark_on_give = rule.mark_asker
		return result
	# relay_ask() (d/choyin/npc/crone.c; no mudlib code calls it, owner: said as its author
	# meant, DECISIONS 乔阴 A): a topic it has no answer for.
	var relay: Array[NpcLine] = talk.relay_ask()
	if not relay.is_empty():
		_with(result, lines)
		var relay_respect: String = RankWords.query_respect(asker.gender, asker.age, asker.class_id)
		for line: NpcLine in relay:
			result.lines.append(line.colored(name, relay_respect))
		return result
	if key == name or key == "name" or key == NAME:
		match npc_definition.attitude:
			NpcDefinition.Attitude.AGGRESSIVE, NpcDefinition.Attitude.KILLER:
				lines.append(_t("{npc}对你把眼一瞪：{self}的名字是可以随便提的吗？！我看你这{rude}是活腻了！").format({
					"npc": npc, "self": _t(RankWords.query_self_rude(npc_gender, npc_age, npc_definition.class_id)),
					"rude": _t(RankWords.query_rude(asker.gender, asker.age, asker.class_id)),
				}))
			NpcDefinition.Attitude.HEROISM:
				lines.append(_t("{npc}对你哈哈一笑：{npc}便是{self}！").format({
					"npc": npc, "self": _t(RankWords.query_self_rude(npc_gender, npc_age, npc_definition.class_id)),
				}))
			_:
				# The EMOTE_D "sigh" that follows prints nothing: data/emoted.o is not in the mudlib.
				lines.append(_t("{npc}对你作了一揖：这位{respect}可真会开玩笑，怎么会突然问起{self}的名字？").format({
					"npc": npc, "respect": _t(RankWords.query_respect(asker.gender, asker.age, asker.class_id)),
					"self": _t(npc_definition.query_self(npc_gender, npc_age)),
				}))
		return _with(result, lines)
	if key == "here" or key == HERE:
		lines.append(_t("{npc}对你说道：这里是{place}，至于其它的，{self}不便多说。").format({
			"npc": npc, "place": _t(room_short), "self": _t(npc_definition.query_self(npc_gender, npc_age)),
		}))
		return _with(result, lines)
	var drawn: int = random.legacy_random(DUNNO.size())
	if drawn >= 0 and drawn < DUNNO.size():
		lines.append(_t(DUNNO[drawn]) % npc)
	return _with(result, lines)


static func _with(result: Answer, lines: Array[String]) -> Answer:
	for line: String in lines:
		result.say(line)
	lines.clear()
	return result


static func _t(text: String) -> String:
	return TranslationServer.translate(text)
