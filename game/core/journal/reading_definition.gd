class_name ReadingDefinition
extends RefCounted

## A line chosen on request, a codex excerpt, or a greeting on meeting one of its speakers.
## First eligible row wins, unless it explicitly continues (supplements to today's paper).
var series: String = ""
var line: String = ""
var journal_entry: String = ""
var condition: JournalEntryDefinition
var after_deed: String = ""
var minimum: int = 1
var once_mark: String = ""
var repeat: bool = false
var more: bool = false
var speakers: Array[String] = []
var notice: String = ""
var delayed: String = ""
var excerpt: String = ""
var start: int = 0
var end: int = 0
var paragraphs: Array[String] = []


static func from_record(reader: ContentRecordReader) -> ReadingDefinition:
	var entry := ReadingDefinition.new()
	reader.required_text("source")
	entry.series = reader.required_text("series")
	entry.journal_entry = reader.text("journal_entry")
	if entry.journal_entry.is_empty():
		entry.line = reader.required_text("line")
	if reader.has("when"):
		entry.condition = JournalEntryDefinition.new()
		JournalEntryDefinition.read_when(reader, entry.condition, "when")
	entry.after_deed = reader.text("after_deed")
	entry.minimum = reader.integer("minimum", 1)
	if entry.minimum < 1 or (entry.minimum > 1 and (entry.condition == null or entry.condition.when != JournalEntryDefinition.When.MARK)):
		reader.fail("minimum", "expected a positive threshold on a mark")
	entry.once_mark = reader.text("once_mark")
	entry.repeat = reader.boolean("repeat", false)
	entry.more = reader.boolean("more", false)
	entry.speakers = reader.text_list("speakers")
	entry.notice = reader.text("notice")
	entry.delayed = reader.text("delayed")
	entry.excerpt = reader.text("excerpt")
	if not entry.excerpt.is_empty():
		entry.start = reader.required_integer("start")
		entry.end = reader.required_integer("end")
	reader.finish()
	return entry


func link(topics: Array[CodexTopicDefinition], chains: Array[JournalChainDefinition], npcs: Dictionary, errors: Array[String]) -> void:
	if not journal_entry.is_empty():
		# The posted, bought and recorded article has one source, including its read mark.
		for chain: JournalChainDefinition in chains:
			for entry: JournalEntryDefinition in chain.entries:
				if chain.key_of(entry) == journal_entry and chain.lore and entry.when == JournalEntryDefinition.When.MARK:
					if once_mark != entry.key:
						errors.append("readings: read mark differs from %s" % journal_entry)
					line = entry.text
		if line.is_empty():
			errors.append("readings: invalid lore entry %s" % journal_entry)
	for speaker: String in speakers:
		if not npcs.has(StringName(speaker)):
			errors.append("readings: missing speaker %s" % speaker)
	if excerpt.is_empty():
		return
	for topic: CodexTopicDefinition in topics:
		if topic.topic_id == StringName(excerpt) and start >= 0 and start < end and end <= topic.paragraphs.size():
			paragraphs = topic.paragraphs.slice(start, end)
			return
	errors.append("readings: invalid excerpt %s [%d,%d)" % [excerpt, start, end])


## No elapsed-day counter: a letter arrives after another quest closes. The offset keeps
## the first dispatch (no quests finished yet) distinct from no dispatch at all.
static func postmark(state: CharacterState) -> int:
	var count: int = 1
	for key: String in state.quests:
		if key.ends_with("#done"):
			count += 1
	return count


func available(state: CharacterState, holds: Callable) -> bool:
	if not repeat and not once_mark.is_empty() and state.marks.has(once_mark):
		return false
	if not delayed.is_empty() and (not state.marks.has(delayed) or state.marks[delayed] >= postmark(state)):
		return false
	if not after_deed.is_empty() and not DeedLog.done(state, after_deed):
		return false
	if minimum > 1 and state.marks.get(condition.key, 0) < minimum:
		return false
	return condition == null or (holds.is_valid() and bool(holds.call(condition)))


## Reading and hearing are explicit actions. Merely checking who has mail changes nothing.
func read(state: CharacterState) -> Array[String]:
	if not once_mark.is_empty():
		state.marks[once_mark] = 1
	var lines: Array[String] = [line]
	lines.append_array(paragraphs)
	return lines
