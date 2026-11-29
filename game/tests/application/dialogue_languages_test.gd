extends RefCounted

## What the dialogue box shows of a line, in every shipped language (owner 2026-11-29: in English
## the lit words were gone and the speaker's name stayed in front of what is said): a line said by
## someone is known for one in that language's own wording (DECISIONS「对话框」), what is said shown
## without who says it; an NPC's name and what it does stand apart where the language spaces its
## words; the words the player acts on after are found again in the translated line, hand-marked or
## found by themselves (DECISIONS「关键信息高亮」). Real lines and real translations.

## 店小二 on 官爷 (snow/npcs.json): the square is where the next step leads.
const WAITER_SAYS: String = "外头广场上来了官爷，一队白衣的武官，还有两位老者坐着，说是大内来的高手。这位$RESPECT要是闲，去瞧瞧热闹也好。"
## 振远's lines on the 虹台 (city/npcs.json): the terrace where the assembly sits.
const TERRACE_SAID: String = "虹台的事，问剑秋。生意上的事，再来找我。"
## 店小二's greeting (snow/npcs.json): said, with how he says it first (Waiter says with a grin, "…").
const WAITER_GRINS: String = "笑咪咪地说道：这位$RESPECT，进来喝杯茶，歇歇腿吧。"
## 商玦 in the 唤首 (niling/npcs.json): an action after his name.
const SHANG_JUE_DOES: String = "解下腰间一把乌黑的钥匙，看也不看，往后一抛。玄冥子接住了。"
## The 隘口 scene's line marked with its two words (native/npcs.json).
const PASS_LINE: String = "黑衣道士衣角一扯，一块布条飘落在地。他几个起落，已经翻上山壁，往北面的老松岭去了。"
const PASS_KEYS: Array[String] = ["布条", "老松岭"]
## A move whose name is the 「」 of its text (common/skills.json): its button and its title in a fight.
const MOVE_TEXT: String = "$N使一招「峰回路转」，手中$w如一条银蛇般刺向$n的$l"
const MOVE_NAME: String = "峰回路转"
## Languages that put spaces between their words.
const SPACED: Array[String] = ["en", "es", "pt", "ru"]

var assertions: int = 0
var failures: Array[String] = []


func run_all(_tree: SceneTree) -> Dictionary:
	var service := LocalizationService.new()
	var codes: Array[String] = []
	for language: LanguageDefinition in service.catalog().languages():
		codes.append(language.code)
	_check(codes.size() >= 7, "every shipped language is tried: %s" % [codes])
	for code: String in codes:
		_check(service.apply(code) or service.active_code() == code, "%s applies" % code)
		_said(code)
		_acting(code)
		_lit(code)
		_move(code)
	service.release()
	return {"assertions": assertions, "failures": failures}


## The waiter's answer: said by him in the language's wording, shown without his name.
func _said(code: String) -> void:
	var speaker: String = TranslationServer.translate("店小二")
	var line: String = NpcLine.new(false, WAITER_SAYS).sentence("店小二", "小兄弟")
	var shown: String = WorldSpeechBubbles.bubble_text(line, speaker)
	_check(WorldSpeechBubbles.is_speech(line, speaker), "%s: the waiter's line is said (name plate, his picture lit): %s" % [code, line])
	_check(not shown.is_empty() and not KoreanText.without_joiners(shown).begins_with(KoreanText.without_joiners(speaker)) and shown.length() < line.length(), "%s: shown without who says it: %s" % [code, shown])
	_check(not WorldSpeechBubbles.is_speech(NpcLine.new(true, SHANG_JUE_DOES).sentence("商玦", ""), TranslationServer.translate("商玦")), "%s: what someone does is not taken for what they say" % code)
	var grin: String = NpcLine.new(true, WAITER_GRINS).sentence("店小二", "小兄弟")
	var grinned: String = WorldSpeechBubbles.bubble_text(grin, speaker)
	_check(WorldSpeechBubbles.is_speech(grin, speaker) and not KoreanText.without_joiners(grinned).begins_with(KoreanText.without_joiners(speaker)), "%s: said with how he says it, still said: %s" % [code, grinned])


## 商玦 unties the key: his name and the action stand apart where the language spaces its words.
func _acting(code: String) -> void:
	var name: String = TranslationServer.translate("商玦")
	var line: String = ShownText.of(NpcLine.new(true, SHANG_JUE_DOES).sentence("商玦", ""))
	var after: String = line.substr(name.length(), 1) if line.begins_with(name) else ""
	if SPACED.has(code.get_slice("_", 0)):
		_check(after == " ", "%s: a space between the name and the action: %s" % [code, line])
	else:
		_check(line.begins_with(name) and after != " ", "%s: name and action written together: %s" % [code, line])


## The square in the waiter's answer and the terrace in 振远's line are found by themselves (they are
## where the next steps lead); the 隘口 line's two marked words are found as marked.
func _lit(code: String) -> void:
	var speaker: String = TranslationServer.translate("店小二")
	var answer: String = WorldSpeechBubbles.bubble_text(NpcLine.new(false, WAITER_SAYS).sentence("店小二", "小兄弟"), speaker)
	_check(not KeySpans.find(answer, [], ["广场"]).is_empty(), "%s: the square lit in the waiter's answer: %s" % [code, answer])
	var terrace: String = ShownText.of(TranslationServer.translate(TERRACE_SAID))
	_check(not KeySpans.find(terrace, [], ["虹台"]).is_empty(), "%s: the terrace lit: %s" % [code, terrace])
	var pass_line: String = ShownText.of(NpcTalk.line(PASS_LINE))
	var keys: Array[String] = PASS_KEYS
	_check(KeySpans.missing(pass_line, keys).is_empty() and KeySpans.find(pass_line, keys).size() == 2, "%s: both marked words lit in the 隘口 line: %s" % [code, pass_line])


## A move's name in the shown language, taken from its own text there (no message of its own).
func _move(code: String) -> void:
	var action := CombatActionDefinition.new(&"probe/feng", 0, 0, &"刺伤", &"", MOVE_TEXT, "", &"", &"", MOVE_NAME)
	var shown: String = BattleNarrator.shown_move_name(action)
	if code == "zh_CN":
		_check(shown == MOVE_NAME, "zh_CN: the move as written: %s" % shown)
		return
	var clean: bool = not shown.is_empty() and shown != MOVE_NAME and not shown.contains("$") and not shown.contains("\"") and not shown.contains("「") and not shown.contains("«")
	_check(clean and TranslationServer.translate(MOVE_TEXT).contains(shown), "%s: the move named in the shown language: %s" % [code, shown])


func _check(condition: bool, label: String) -> void:
	assertions += 1
	if not condition:
		failures.append(label)
