class_name NpcTalk
extends RefCounted

## What an NPC says: its set("inquiry") answers (cmds/std/ask.c),
## set("chat_chance")/set("chat_msg") (std/char/npc.c chat()) and in a fight
## set("chat_chance_combat")/set("chat_msg_combat"), and how it greets an arriving
## player (d/snow/npc/keeper.c, waiter.c init()/greeting()). Text is kept as
## authored, trailing newlines included; line() trims it for display.

## npc.c random_move(), one chat function that is data; NpcDrinkAction is another.
const RANDOM_MOVE: StringName = &"random_move"
## d/choyin/npc/yamen_po.c's (: call_out, "patrol", 0 :): one step along its route (NpcPatrol).
const PATROL: StringName = &"patrol"
## An emote command() among the chat functions (oldman2.c's sigh): data/emoted.o is
## not in the mudlib, so it shows nothing, but it is one of the entries drawn.
const SILENT_EMOTE: StringName = &"emote"
## u/cp/chater2.c's command("get all"), ("wear all") and ("wield all") among its chat functions:
## get.c takes everything lying where it stands, wear.c and wield.c put on what it carries.
const GET_ALL: StringName = &"get_all"
const WEAR_ALL: StringName = &"wear_all"
const WIELD_ALL: StringName = &"wield_all"
const COMMANDS: Array[StringName] = [GET_ALL, WEAR_ALL, WIELD_ALL]

var _inquiry: Dictionary[String, PackedStringArray] = {}
var _kee_answers: Dictionary[String, Array] = {}
## The marks an answer's functions set on the asker (oldman2.c's set_flag() among the
## lines: ask.c skipped it; as the code means, it runs).
var _answer_marks: Dictionary[String, Array] = {}
## Topics answered by a function that acts (NpcInquiryRule lists).
var _inquiry_rules: Dictionary[String, Array] = {}
## How many lines of hearsay were hung on each topic (add_rule_first()).
var _hung: Dictionary[String, int] = {}
## Native (DECISIONS「刘安禄的揭露」): topics the player confirms before asking (an important
## choice: the ask turns the NPC on them), {topic: the question}. 番坊 D: `confirm_marks` the
## marks the asker must all hold and `confirm_lacks` those they must not for the question to be
## asked at all (卢卡's 跟我走 before 冯禄 is seen off answers at once, promising nothing).
var _confirms: Dictionary[String, String] = {}
var _confirm_marks: Dictionary[String, Array] = {}
var _confirm_lacks: Dictionary[String, Array] = {}
## Native (势力线第二批 晚月 A; DECISIONS「问话给头衔」): `confirm_any` marks of which the asker must hold
## at least one (瑷伦's 湖底: the robe kept by her, or brought home), and `confirm_unless_family` a family
## whose own are not asked (蓝止萍's 护法: her own disciples are told so, not asked).
var _confirm_any: Dictionary[String, Array] = {}
var _confirm_unless_family: Dictionary[String, StringName] = {}
## Native (势力线第二批 花紫会 A; DECISIONS「带着才问」): `confirm_carries` a thing (an id or an alias,
## as a rule's asker_carries) the asker must carry to be asked first (the 密信: asked only of one who
## has it to hand over).
var _confirm_carries: Dictionary[String, String] = {}
## Native (DECISIONS「师娘线修补一」问之前的提醒): `confirm_warns` [{when, text}] — lines added under a topic's
## question, each only for the player its `when` holds for (a condition as a journal entry's, judged
## by the caller): what the ask closes for good for this player (瑷伦's 湖底 ends 东厢's lesson for one
## who could still take it). A choice that cannot be taken back says what it costs before it is made.
var _confirm_warns: Dictionary[String, Array] = {}


## One line of `confirm_warns`.
class ConfirmWarn:
	extends RefCounted
	var when: JournalEntryDefinition = null
	var text: String = ""

	static func from_record(reader: ContentRecordReader) -> ConfirmWarn:
		var warn := ConfirmWarn.new()
		warn.when = JournalEntryDefinition.new()
		JournalEntryDefinition.read_when(reader, warn.when)
		warn.text = reader.required_text("text")
		reader.finish()
		return warn


## Native (势力线 封山 A; DECISIONS「话题按印记列出」): `listed_marks` — a topic of rules is on the list
## of what can be asked only for one who holds all these marks (李火狮's two answers on the 门房
## once he has put the question: listed to everyone they would give 刘安禄 away).
var _listed_marks: Dictionary[String, Array] = {}
## Native (势力线第三批 茅山 B; DECISIONS「话题按印记列出」): `listed_any` — and one of these marks
## too (林忌's 剿: for one who heard of the 余孽 on the 卧底 line, or one who burnt the 符箓).
var _listed_any: Dictionary[String, Array] = {}
## relay_say(): what the NPC answers when the player says a line beside it.
var _relay_say: Dictionary[String, Array] = {}
var _relay_ask: Array[NpcLine] = []
var _chat_chance: int = 0
## set("chat_chance", random(20)) (walker.c): each NPC draws its own when it is made
## (NpcRuntimeState.chat_chance); null for a fixed chance.
var _chat_chance_roll: NpcRandomInteger
## Each entry is a String (said as written), a ColoredLine (said in its colour, the
## text as authored), RANDOM_MOVE, an NpcDrinkAction or an NpcSpecialAction.
var _chat_entries: Array = []
var _combat_chat_chance: int = 0
## set("chat_chance_combat", random(40)) (d/city/shangshu/npc/huyuan1.c): each NPC draws its
## own when it is made (NpcRuntimeState.combat_chat_chance); null for a fixed chance.
var _combat_chat_chance_roll: NpcRandomInteger
## As _chat_entries, without NpcDrinkAction; RANDOM_MOVE walks out of the fight.
var _combat_chat_entries: Array = []
## What greeting() does (ScriptedAct): one of them drawn by switch(random(n)), or with
## `_greeting_by_rule` the first that is for the player (shinyu.c: a man, anyone else).
var _greeting: Array[ScriptedAct] = []
## switch(random(n)) in greeting(): n, of which only the first lines say something
## (書局 random(4) with three cases); 0 when every draw says one of the lines.
var _greeting_out_of: int = 0
var _greeting_by_rule: bool = false

var chat_chance: int:
	get:
		return _chat_chance
var combat_chat_chance: int:
	get:
		return _combat_chat_chance


## An answer function judged on how hurt the asker is (herbalist.c heal_me()):
## the first case whose eff_kee * 100 / max_kee reaches `at_least` is said; none
## leaves the topic unanswered, as a function returning 0.
class KeeAnswer:
	extends RefCounted
	var at_least: int
	var say: String

	func _init(p_at_least: int = 0, p_say: String = "") -> void:
		at_least = p_at_least
		say = p_say


func _init(
	p_inquiry: Dictionary[String, PackedStringArray] = {},
	p_chat_chance: int = 0,
	p_chat_entries: Array = [],
	p_greeting: Array[ScriptedAct] = [],
	p_kee_answers: Dictionary[String, Array] = {},
	p_combat_chat_chance: int = 0,
	p_combat_chat_entries: Array = [],
) -> void:
	_inquiry = p_inquiry.duplicate()
	_chat_chance = p_chat_chance
	_chat_entries = p_chat_entries.duplicate()
	_greeting = p_greeting.duplicate()
	_kee_answers = p_kee_answers.duplicate()
	_combat_chat_chance = p_combat_chat_chance
	_combat_chat_entries = p_combat_chat_entries.duplicate()


## Topics in authored order.
func inquiry_topics() -> Array[String]:
	var result: Array[String] = []
	result.assign(_inquiry.keys())
	for topic: String in _kee_answers:
		if not result.has(topic):
			result.append(topic)
	for topic: String in _inquiry_rules:
		if not result.has(topic):
			result.append(topic)
	return result


func has_answer(topic: String) -> bool:
	return _inquiry.has(topic) or _kee_answers.has(topic)


## The marks the answer to `topic` sets on the asker.
func answer_marks(topic: String) -> Array[String]:
	var marks: Array[String] = []
	marks.assign(_answer_marks.get(topic, []))
	return marks


## The question asked before `topic` is asked, or "" for the rest.
func ask_confirm(topic: String) -> String:
	return _confirms.get(topic, "")


## Whether the question is one to ask of a player with these saved marks (confirm_marks all held,
## confirm_lacks none, one of confirm_any if any), of this family (not confirm_unless_family) and
## carrying these things (`carried`, the aliases as NpcInquiry.Asker holds them: confirm_carries
## among them); a topic with no such conditions always asks.
func confirm_applies(topic: String, marks: Dictionary, family_id: StringName = &"", carried: Array[String] = []) -> bool:
	var carries: String = _confirm_carries.get(topic, "")
	if not carries.is_empty() and not carried.has(carries):
		return false
	for mark: String in _confirm_marks.get(topic, []):
		if marks.get(mark, 0) == 0:
			return false
	for mark: String in _confirm_lacks.get(topic, []):
		if marks.get(mark, 0) != 0:
			return false
	var any: Array = _confirm_any.get(topic, [])
	if not any.is_empty() and not any.any(func(mark: String) -> bool: return marks.get(mark, 0) != 0):
		return false
	var family: StringName = _confirm_unless_family.get(topic, &"")
	return family.is_empty() or family != family_id


## Whether `topic` is on the list for a player with these saved marks (its listed_marks all held,
## one of its listed_any if any); a topic with none is listed to everyone.
func listed_for(topic: String, marks: Dictionary) -> bool:
	for mark: String in _listed_marks.get(topic, []):
		if marks.get(mark, 0) == 0:
			return false
	var any: Array = _listed_any.get(topic, [])
	return any.is_empty() or any.any(func(mark: String) -> bool: return marks.get(mark, 0) != 0)


## The lines to add under `topic`'s question for the player `holds` judges (`confirm_warns`); with no
## judge, none.
func confirm_warnings(topic: String, holds: Callable) -> Array[String]:
	var lines: Array[String] = []
	if not holds.is_valid():
		return lines
	for warn: ConfirmWarn in _confirm_warns.get(topic, []):
		if holds.call(warn.when):
			lines.append(warn.text)
	return lines


## Called once by the loader.
func with_confirm_warns(warns: Dictionary[String, Array]) -> NpcTalk:
	_confirm_warns = warns.duplicate()
	return self


## Called once by the loader.
func with_listed_marks(listed_marks: Dictionary[String, Array], listed_any: Dictionary[String, Array] = {}) -> NpcTalk:
	_listed_marks = listed_marks.duplicate()
	_listed_any = listed_any.duplicate()
	return self


## Called once by the loader.
func with_confirms(confirms: Dictionary[String, String], confirm_marks: Dictionary[String, Array] = {}, confirm_lacks: Dictionary[String, Array] = {}, confirm_any: Dictionary[String, Array] = {}, confirm_unless_family: Dictionary[String, StringName] = {}, confirm_carries: Dictionary[String, String] = {}) -> NpcTalk:
	_confirms = confirms.duplicate()
	_confirm_marks = confirm_marks.duplicate()
	_confirm_lacks = confirm_lacks.duplicate()
	_confirm_any = confirm_any.duplicate()
	_confirm_unless_family = confirm_unless_family.duplicate()
	_confirm_carries = confirm_carries.duplicate()
	return self


## The rules of a topic answered by a function that acts; empty for the others.
func inquiry_rules(topic: String) -> Array[NpcInquiryRule]:
	var rules: Array[NpcInquiryRule] = []
	rules.assign(_inquiry_rules.get(topic, []))
	return rules


## 战斗拍数 D: a line of hearsay (families.json) hung on `topic`, put before the NPC's own
## rules of it (it asks for marks the NPC's fallback does not), after the lines hung before
## it (the data's order). The catalog builder calls it.
func add_rule_first(topic: String, rule: NpcInquiryRule) -> void:
	var rules: Array = _inquiry_rules.get(topic, [])
	var at: int = _hung.get(topic, 0)
	rules.insert(mini(at, rules.size()), rule)
	_hung[topic] = at + 1
	_inquiry_rules[topic] = rules


## The lines the player can say beside the NPC that it answers (relay_say()), in authored order.
func relay_phrases() -> Array[String]:
	var phrases: Array[String] = []
	phrases.assign(_relay_say.keys())
	return phrases


## What the NPC answers to `phrase`; empty when it lets it pass.
func relay_answer(phrase: String) -> Array[NpcLine]:
	var lines: Array[NpcLine] = []
	lines.assign(_relay_say.get(phrase, []))
	return lines


## relay_ask() (d/choyin/npc/crone.c): what it says to a topic it has no answer for, in
## place of ask.c's own lines; empty for an NPC without one.
func relay_ask() -> Array[NpcLine]:
	return _relay_ask.duplicate()


func with_relay_ask(lines: Array[NpcLine]) -> NpcTalk:
	_relay_ask = lines.duplicate()
	return self


## Answer marks, inquiry rules and relay_say. Called once by the loader.
func with_actions(answer_marks: Dictionary[String, Array], rules: Dictionary[String, Array], relay_say: Dictionary[String, Array]) -> NpcTalk:
	_answer_marks = answer_marks.duplicate()
	_inquiry_rules = rules.duplicate()
	_relay_say = relay_say.duplicate()
	return self


## The lines said, in turn, for `topic` (empty when the NPC has none). A topic
## answered by how hurt the asker is needs `asker_kee_percent`.
func answer(topic: String, asker_kee_percent: int = 100) -> PackedStringArray:
	if _kee_answers.has(topic):
		for case: KeeAnswer in _kee_answers[topic]:
			if asker_kee_percent >= case.at_least:
				return PackedStringArray([case.say])
		return PackedStringArray()
	return _inquiry.get(topic, PackedStringArray())


## Which of `topic`'s kee cases answers one at `asker_kee_percent` (answer()'s pick); -1 for none.
func kee_case(topic: String, asker_kee_percent: int) -> int:
	var cases: Array = _kee_answers.get(topic, [])
	for index: int in cases.size():
		if asker_kee_percent >= (cases[index] as KeeAnswer).at_least:
			return index
	return -1


## Whether `topic` is answered by how hurt the asker is (herbalist.c heal_me()).
func answers_by_kee(topic: String) -> bool:
	return _kee_answers.has(topic)


func chat_entries() -> Array:
	return _chat_entries.duplicate()


## npc.c chat() does nothing without both a chance and lines.
func has_chat() -> bool:
	return (_chat_chance > 0 or _chat_chance_roll != null) and not _chat_entries.is_empty()


## The rule each NPC draws its chat_chance by when it is made; null for a fixed chance.
func chat_chance_roll() -> NpcRandomInteger:
	return _chat_chance_roll


## Called once by the loader.
func with_chat_chance_roll(roll: NpcRandomInteger) -> NpcTalk:
	_chat_chance_roll = roll
	return self


func combat_chat_entries() -> Array:
	return _combat_chat_entries.duplicate()


## npc.c chat() in a fight: chat_chance_combat and chat_msg_combat.
func has_combat_chat() -> bool:
	return (_combat_chat_chance > 0 or _combat_chat_chance_roll != null) and not _combat_chat_entries.is_empty()


## The rule each NPC draws its chat_chance_combat by when it is made; null for a fixed chance.
func combat_chat_chance_roll() -> NpcRandomInteger:
	return _combat_chat_chance_roll


## Called once by the loader.
func with_combat_chat_chance_roll(roll: NpcRandomInteger) -> NpcTalk:
	_combat_chat_chance_roll = roll
	return self


func has_greeting() -> bool:
	return not _greeting.is_empty()


## A branch of the greeting hurts, poisons, attacks or moves the player.
func greeting_harms() -> bool:
	return _greeting.any(func(act: ScriptedAct) -> bool: return act.harms_player())


## What one greeting chooses from (waiter.c switch(random(3))); one for keeper.c; the
## branches in order when it goes by rule.
func greeting_choices() -> Array[ScriptedAct]:
	return _greeting.duplicate()


## How many ways one greeting draws (switch(random(n))): a draw past the lines says nothing.
func greeting_draws() -> int:
	return maxi(_greeting_out_of, _greeting.size())


## The greeting picks its branch by whom it is for (the first that is), drawing nothing.
func greeting_by_rule() -> bool:
	return _greeting_by_rule


## What greeting() does for a player of this gender and class (and these `facts`: marks,
## temps, what they carry): the first branch that is for them, or the one `draw` (MudOS
## random(n)) picks; null when it does nothing. One way to draw draws nothing.
func choose_greeting(gender: StringName, class_id: StringName, draw: Callable, facts: ScriptedAct.Facts = null) -> ScriptedAct:
	if _greeting.is_empty():
		return null
	if _greeting_by_rule:
		return ScriptedAct.first_for(_greeting, gender, class_id, facts)
	var draws: int = greeting_draws()
	var drawn: int = 0 if draws == 1 else int(draw.call(draws))
	if drawn >= _greeting.size() or not _greeting[drawn].applies_to(gender, class_id, facts):
		return null
	return _greeting[drawn]


## greeting `out_of` and `rules`. Called once by the loader.
func with_greeting_out_of(value: int, by_rule: bool = false) -> NpcTalk:
	_greeting_out_of = value
	_greeting_by_rule = by_rule
	return self


func is_valid() -> bool:
	if _chat_chance < 0 or ((_chat_chance > 0 or _chat_chance_roll != null) and _chat_entries.is_empty()):
		return false
	if _combat_chat_chance < 0 or ((_combat_chat_chance > 0 or _combat_chat_chance_roll != null) and _combat_chat_entries.is_empty()):
		return false
	for entry: Variant in _chat_entries:
		if not (
			_is_valid_said(entry)
			or (entry is StringName and (entry == RANDOM_MOVE or entry == SILENT_EMOTE or entry == PATROL or COMMANDS.has(entry)))
			or (entry is NpcDrinkAction and (entry as NpcDrinkAction).is_valid())
		):
			return false
	for entry: Variant in _combat_chat_entries:
		if not (
			_is_valid_said(entry) or (entry is NpcWeaponMatch and (entry as NpcWeaponMatch).is_valid())
			or (entry is StringName and (entry == RANDOM_MOVE or entry == SILENT_EMOTE))
			or (entry is NpcFightChat.Wield and entry.is_valid()) or (entry is NpcFightChat.CallPartner and entry.is_valid())
			or (entry is NpcFightChat.SayByAge and entry.is_valid()) or (entry is NpcFightChat.Poison and entry.is_valid())
			or (entry is NpcFightChat.SayWhileFlag and entry.is_valid())
		):
			return false
	for topic: String in _inquiry:
		if topic.is_empty():
			return false
	for topic: String in _kee_answers:
		if topic.is_empty() or _inquiry.has(topic) or _kee_answers[topic].is_empty():
			return false
	for topic: String in _inquiry_rules:
		if topic.is_empty() or _inquiry.has(topic) or _kee_answers.has(topic) or _inquiry_rules[topic].is_empty():
			return false
	for topic: String in _answer_marks:
		if not _inquiry.has(topic):
			return false
	for phrase: String in _relay_say:
		if phrase.strip_edges().is_empty():
			return false
	for greeting: ScriptedAct in _greeting:
		if greeting == null or greeting.steps.is_empty():
			return false
		for step: ScriptedAct.Step in greeting.steps:
			if step.kind == ScriptedAct.Kind.LINE and (step.line == null or line(step.line.text).is_empty()):
				return false
	return true


## A line said (as written or in its colour) or an NpcSpecialAction.
static func _is_valid_said(entry: Variant) -> bool:
	return (
		(entry is String and not line(entry).is_empty())
		or (entry is ColoredLine and not line(entry.text).is_empty() and ColoredLine.COLORS.has(entry.color))
		or (entry is NpcSpecialAction and (entry as NpcSpecialAction).is_valid())
	)


## An authored line as the log shows it: translated, and the MUD's trailing newline gone.
static func line(text: String) -> String:
	return TranslationServer.translate(text).strip_edges()
