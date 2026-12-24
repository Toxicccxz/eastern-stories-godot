class_name JournalChainDefinition
extends RefCounted

## One story on the 任务 page (data/common/journal.json): its title, where it happens and
## its entries in story order. It shows once one of its entries is recorded.


## One thing a guide chain asks of the player (DECISIONS「引路指第一件没做的事」). Of the chain's list
## the first is shown that is not done and can be done now (JournalLog.advice_of()).
class Advice:
	extends RefCounted
	## Player text, as authored: what to do, with what it needs first.
	var text: String = ""
	## Done once this holds (asked of the character's state each time: what is undone is asked again).
	var until: JournalEntryDefinition
	## Asked for only while this holds; null: always.
	var condition: JournalEntryDefinition
	## Where it is done (the 任务 page's 在地图上看 and 指路); null for what is done in the menu.
	var target: StoryQuestDefinition.Target

	static func from_record(reader: ContentRecordReader) -> Advice:
		var advice := Advice.new()
		advice.text = reader.required_text("text")
		advice.until = JournalEntryDefinition.new()
		JournalEntryDefinition.read_when(reader, advice.until, "until")
		if reader.has("when"):
			advice.condition = JournalEntryDefinition.new()
			JournalEntryDefinition.read_when(reader, advice.condition)
		if reader.has("target"):
			advice.target = StoryQuestDefinition.Target.from_record(reader.child("target"))
		reader.finish()
		return advice


var chain_id: StringName
## Player text, as authored: a title that does not tell how the story ends.
var title: String = ""
## The region's player-facing name, as authored.
var region: String = ""
## The LPC files the entries follow (traceability; never shown).
var sources: Array[String] = []
var entries: Array[JournalEntryDefinition] = []
## Native (前两小时 A; DECISIONS「新手链与当前目标」): a guide chain says what to do next (`advice`)
## on the status card and the 任务 page until it is seen through.
var guide: bool = false
## A guide chain's things to do, in order.
var advice: Array[Advice] = []
## Native (任务系统; DECISIONS「任务系统」): the 任务 page's column the chain is listed under
## (StoryQuestDefinition.LINES: main / faction / region / errand); "region" when unsaid.
var line: String = StoryQuestDefinition.LINE_REGION
## Native (志怪甲; DECISIONS「志怪甲」): a chain of hearsay — things seen and said that do not fit, which
## nobody asked the player to look into. A topic one of its entries waits for is marked as LORE on
## the 打听 list (淡玉色: worth hearing), not as LEADS (灯火黄: something moves on).
var lore: bool = false


## The entry's saved key in CharacterState.journal.
func key_of(entry: JournalEntryDefinition) -> String:
	return "%s/%s" % [chain_id, entry.entry_id]


static func from_record(reader: ContentRecordReader) -> JournalChainDefinition:
	var definition := JournalChainDefinition.new()
	definition.chain_id = StringName(reader.required_text("id"))
	definition.title = reader.required_text("title")
	definition.region = reader.required_text("region")
	definition.sources = reader.text_list("sources")
	definition.guide = reader.boolean("guide", false)
	definition.lore = reader.boolean("lore", false)
	definition.line = reader.text("line", StoryQuestDefinition.LINE_REGION)
	if not StoryQuestDefinition.LINES.has(definition.line):
		reader.fail("line", "expected one of %s" % [StoryQuestDefinition.LINES])
	var seen: Dictionary[StringName, bool] = {}
	for record: ContentRecordReader in reader.children("entries"):
		var entry: JournalEntryDefinition = JournalEntryDefinition.from_record(record)
		if seen.has(entry.entry_id):
			record.fail("id", "duplicate entry '%s'" % entry.entry_id)
		seen[entry.entry_id] = true
		definition.entries.append(entry)
	if definition.entries.is_empty():
		reader.fail("entries", "expected at least one entry")
	if reader.has("advice"):
		if not definition.guide:
			reader.fail("advice", "only a guide chain says what to do next")
		for record: ContentRecordReader in reader.children("advice"):
			definition.advice.append(Advice.from_record(record))
	elif definition.guide:
		reader.fail("advice", "a guide chain says what to do next")
	reader.finish()
	return definition
