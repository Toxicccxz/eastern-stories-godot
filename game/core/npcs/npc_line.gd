class_name NpcLine
extends RefCounted

## One thing an NPC says or does in a rule's outcome: `say` is say.c ("<name>说道：
## <text>"), `emote` is a line that follows its name ("<name><text>"), `line` is
## shown as written (the say() efun with the speaker in the text: 屠夫边剔骨头边嘟囔着：…)
## and `whisper` is whisper.c to the player ("<name>在你的耳边悄声说道：<text>", in GRN;
## the room only sees that something was whispered).
## The text may hold $RESPECT (rankd.c query_respect() of whoever the NPC speaks to).
## A line may have its ES2 colour (`color`: shinyu.c's HIY say()); one colour a line.
var emote: bool
var text: String
var as_written: bool
var whisper: bool
var authored_color: StringName = ColoredLine.PLAIN
## Native (过场演出 A; DECISIONS「关键信息高亮」): `keys` — the words of this line the player acts on
## after it (ColoredLine.keys). Each stands in the text as written; KeySpans.LIMIT at most.
var keys: Array[String] = []


func _init(p_emote: bool = false, p_text: String = "", p_as_written: bool = false, p_whisper: bool = false) -> void:
	emote = p_emote
	text = p_text
	as_written = p_as_written
	whisper = p_whisper


## The sentence the log shows, in the shown language. `npc_name` and `respect`
## (rankd.c query_respect() of whoever the NPC speaks to, for $RESPECT) are as authored.
func sentence(npc_name: String, respect: String) -> String:
	var body: String = NpcTalk.line(text).replace("$RESPECT", TranslationServer.translate(respect))
	if as_written:
		return body
	var npc: String = TranslationServer.translate(npc_name)
	if whisper:
		# TRANSLATORS: whisper.c, an NPC ({npc}) whispering to the player.
		return TranslationServer.translate("{npc}在你的耳边悄声说道：{line}").format({"npc": npc, "line": body})
	if emote:
		return acting(npc, body)
	return TranslationServer.translate("{npc}说道：{line}").format({"npc": npc, "line": body})


## What `npc` (a shown name) does, `action` after the name (笑咪咪地说道：……) in the shown language.
## A language that spaces its words gets the space between the two even where the action lost its
## own (NpcTalk.line() strips a translation's leading space: Shang Jue unties, not Shang Jueunties);
## an action that goes on from the name itself ('s hand…) and a language that writes its words
## together (店小二笑道, 점소이가 웃는다) get none.
static func acting(npc: String, action: String) -> String:
	# TRANSLATORS: what an NPC does, after its name: {npc}笑咪咪地说道：……
	var template: String = TranslationServer.translate("{npc}{action}")
	var before: String = template.get_slice("{action}", 0).format({"npc": npc})
	var body: String = action.strip_edges(true, false)
	if not before.is_empty() and not body.is_empty() and _spaced_letter(body[0]) and (_spaced_letter(before[-1]) or before[-1] in ["}", ".", ","]):
		body = " " + body
	return template.format({"npc": npc, "action": body})


## A letter of a script that puts spaces between its words (Latin, Greek, Cyrillic), or a digit.
static func _spaced_letter(character: String) -> bool:
	var code: int = character.unicode_at(0)
	return (code >= 0x30 and code <= 0x39) or (code >= 0x41 and code <= 0x5A) or (code >= 0x61 and code <= 0x7A) or (code >= 0xC0 and code <= 0x24F) or (code >= 0x370 and code <= 0x52F)


## The colour ES2 prints it in: whisper.c's GRN, else its authored colour.
func color() -> StringName:
	return ColoredLine.GRN if whisper else authored_color


## The sentence in its colour.
func colored(npc_name: String, respect: String) -> ColoredLine:
	var line := ColoredLine.new(sentence(npc_name, respect), color())
	line.keys = keys
	return line


## A record with exactly one of `say`, `emote`, `line` and `whisper`, and where the line
## is shown in colour (`colored`: ScriptedAct steps, an exit rule's hand-back) an optional
## `color` (not for a whisper); `keys` the words to light; null (and a reported failure) otherwise.
static func from_record(reader: ContentRecordReader, colored: bool = false) -> NpcLine:
	var kinds: int = int(reader.has("say")) + int(reader.has("emote")) + int(reader.has("line")) + int(reader.has("whisper"))
	if kinds != 1:
		reader.fail("", "needs exactly one of say, emote, line and whisper")
		return null
	var parsed: NpcLine
	if reader.has("line"):
		parsed = NpcLine.new(false, reader.required_text("line"), true)
	elif reader.has("whisper"):
		parsed = NpcLine.new(false, reader.required_text("whisper"), false, true)
	else:
		parsed = NpcLine.new(reader.has("emote"), reader.required_text("emote" if reader.has("emote") else "say"))
	if colored and reader.has("color"):
		parsed.authored_color = StringName(reader.required_text("color"))
		if not ColoredLine.COLORS.has(parsed.authored_color) or parsed.whisper:
			reader.fail("color", "expected one of %s, and no colour on a whisper" % [ColoredLine.COLORS])
	parsed.keys = reader.text_list("keys")
	if parsed.keys.size() > KeySpans.LIMIT:
		reader.fail("keys", "a line lights %d words at most" % KeySpans.LIMIT)
	for key: String in parsed.keys:
		if key.is_empty() or not parsed.text.contains(key):
			reader.fail("keys", "'%s' does not stand in the line" % key)
	return parsed


## The optional `line`, `say`, `emote` and `whisper` of a rule record: a line as
## written first, then emote before say (as NpcFightRule), then the whisper.
static func optional_lines(reader: ContentRecordReader) -> Array[NpcLine]:
	var lines: Array[NpcLine] = []
	if reader.has("line"):
		lines.append(NpcLine.new(false, reader.required_text("line"), true))
	if reader.has("emote"):
		lines.append(NpcLine.new(true, reader.required_text("emote")))
	if reader.has("say"):
		lines.append(NpcLine.new(false, reader.required_text("say")))
	if reader.has("whisper"):
		lines.append(NpcLine.new(false, reader.required_text("whisper"), false, true))
	return lines
