class_name JournalEntryDefinition
extends RefCounted

## One line of a story chain on the 任务 page (data/common/journal.json): what happened, or
## what someone said, recorded the first time its condition holds and kept from then on
## (owner, 界面重构 Q3: only what has happened, no hints of what comes next). What a guide
## chain asks for next is its own list (JournalChainDefinition.Advice).

enum When {
	## CharacterState.marks has `key`.
	MARK,
	## The player's temp marks have `key` (saved with them).
	TEMP,
	## The player carries an item of definition `key`.
	ITEM,
	## The player met NPC definition `key` in its room (seen_npcs).
	SEEN,
	## The player asked NPC `npc_id` about `topic` and was answered (recorded at the ask).
	HEARD,
	## Native (前两小时 A): a 历练 reward `key` ("<kind>/<id>", MilestoneRewards) was given.
	MILESTONE,
	## Native: the maximum inner force (max_force) reached `amount`.
	FORCE_AT_LEAST,
	## Native: combat_exp reached `amount`.
	EXP_AT_LEAST,
	## Native: skill `key` is at level `amount` or above.
	SKILL_AT_LEAST,
	## Native: the player is of family `key` (FamilyState.family_id), or of one at all (ANY_FAMILY).
	FAMILY,
	## Native (前两小时 D): the player heard NPC `key` chat a line containing `topic` (in the
	## world or in a fight; recorded as it is said).
	CHAT,
	## Native (任务系统; DECISIONS「任务系统」): the player stands in zone `key` (the runtime
	## passes where they are; a quest's arrival step).
	ZONE,
	## Native (主线 A; DECISIONS「剧情演出」): the quest ledger (CharacterState.quests) holds the
	## key `key` (`<quest>#started`, `<quest>/<step>`, `<quest>/<step>/<option>`, `<quest>#done`;
	## a branch step's key holds once any of its options was taken): what a spawn's presence
	## or a later quest asks of the story so far.
	QUEST,
	## Native (逆灵宫 A; DECISIONS「逆灵宫 A」): the player wears an item of definition `key`
	## (armor on them: the 黑冠 that makes them one of the 道士 to those who look).
	WEARING,
	## Native (逆灵宫 A): one of `parts` holds (`any`), or every one does (`all`). A part is a
	## `when` object of its own; HEARD and CHAT are recorded as they happen and cannot be parts.
	ANY,
	ALL,
	## Native (第九章 D; DECISIONS「第九章 D」): at least `amount` of `parts` hold (`at_least`: {n, of: [...]}:
	## the 揭发 wants so many witnesses and proofs), or the one part does not (`not`).
	AT_LEAST,
	NOT,
	## Native (关北 C; DECISIONS「关北 C」「昼夜」): the day's phase (DayClock, day_phases.json's
	## phase_id) is one of `phases` — the night watch on the 工地, the 枷锁 opened after dark.
	## A spawn's stage reads it as the player comes onto the map (never in front of them).
	PHASE,
	## Native (势力线; DECISIONS「具名条件」): the named condition `key` of data/story/conditions.json
	## (`cond`). Only while the documents are being read: the catalog builder's link_named() makes
	## each one the condition it names (its when, key, amount, parts), so nothing that asks a
	## condition later ever meets this kind.
	COND,
	## Native (志怪甲; DECISIONS「志怪甲」): the 任务 page holds the entry `key` ("<chain>/<entry>",
	## JournalChainDefinition.key_of(): CharacterState.journal) — `journal`. What was seen and heard
	## is counted where it is written down (at_least so many of a chain's clues), with no mark besides.
	RECORDED,
	## Native (路甲; DECISIONS「路上的事」): the road happening `key` ("<map>/<happening>",
	## RoadHappeningTable.key_of()) is under way on its map (CharacterState.roads) — `happening`.
	## What a spawn's `present`, a stage prop, an act or a landmark's look asks of the road today.
	HAPPENING,
	## Native (路甲; DECISIONS「路上的事」): the player's attribute `key` (ES2's own names: str, cor, int,
	## spi, cps, per, con, kar) as it stands with what is added to it (feature/attribute.c query_str():
	## 加力 counts for strength) is `amount` or more — `attribute_at_least`: {attribute, amount}.
	## A cart is lifted by one strong enough.
	ATTRIBUTE_AT_LEAST,
	## Native (话要到玩家眼前; DECISIONS「引路指第一件没做的事」): the special skill `key` is the one
	## enabled for the use `topic` (enable.c) — `enabled`: {use, skill}. 封山剑法 is taught only to one
	## whose 内功 is 封山派内功.
	ENABLED,
	## Native (话要到玩家眼前): the weapon in the player's hand is used with the basic skill `key`
	## (EquipmentState.primary_weapon_skill_type()) — `wielding`.
	WIELDING,
}

const WHEN_KEYS: Dictionary[String, int] = {
	"mark": When.MARK, "temp": When.TEMP, "item": When.ITEM, "seen": When.SEEN, "heard": When.HEARD,
	"milestone": When.MILESTONE, "force_at_least": When.FORCE_AT_LEAST, "exp_at_least": When.EXP_AT_LEAST,
	"skill_at_least": When.SKILL_AT_LEAST, "family": When.FAMILY, "chat": When.CHAT, "zone": When.ZONE,
	"quest": When.QUEST, "wearing": When.WEARING, "any": When.ANY, "all": When.ALL, "phase": When.PHASE,
	"at_least": When.AT_LEAST, "not": When.NOT, "cond": When.COND, "journal": When.RECORDED,
	"happening": When.HAPPENING, "attribute_at_least": When.ATTRIBUTE_AT_LEAST, "enabled": When.ENABLED,
	"wielding": When.WIELDING,
}
## What the character's own state does not answer: where they stand, the hour, what they carry and
## wear, their temp marks, what is recorded as it is said (JournalLog.of_state()).
const NOT_OF_STATE: Array[int] = [When.TEMP, When.ITEM, When.HEARD, When.CHAT, When.ZONE, When.WEARING, When.PHASE]
## `family` with this key: of any family (whoever has a master).
const ANY_FAMILY: String = "any"

## The `cond` conditions read since the last link_named(): each waits to become what it names.
static var _unlinked: Array[JournalEntryDefinition] = []

var entry_id: StringName
var when: int = When.MARK
## The mark, temp mark, item, NPC definition, milestone, skill or family the condition
## names; for HEARD the NPC.
var key: String = ""
## HEARD: the inquiry topic; CHAT: the words the line contains; ENABLED: the use.
var topic: String = ""
## Other questions that yield the same HEARD entry from the same speaker.
var other_topics: Array[String] = []
## FORCE_AT_LEAST, EXP_AT_LEAST: the number reached; SKILL_AT_LEAST: the level.
var amount: int = 0
## ANY, ALL: the conditions joined (each one a condition of its own, never HEARD or CHAT).
var parts: Array[JournalEntryDefinition] = []
## PHASE: the day phases (phase_id) the condition holds in.
var phases: Array[StringName] = []
## Player text, as authored.
var text: String = ""
## An NPC's inquiry answer shown under the text (quote_npc asked about quote_topic), or "".
var quote_npc: StringName
var quote_topic: String = ""
## Native (A2): the chain's story is seen through once this entry is recorded (one of its
## `final` entries, any of them): the 历练 reward for the chain (MilestoneRewards).
var final: bool = false
## Native (志怪甲; DECISIONS「志怪甲」): what the player did, written down (WorldDeeds.report) as the
## entry is recorded — a story nobody gave out has no quest to carry its deed; "" none.
var deed: String = ""


func hears(npc_id: StringName, asked: String) -> bool:
	return when == When.HEARD and StringName(key) == npc_id and (topic == asked or other_topics.has(asked))


static func from_record(reader: ContentRecordReader) -> JournalEntryDefinition:
	var definition := JournalEntryDefinition.new()
	definition.entry_id = StringName(reader.required_text("id"))
	definition.text = reader.required_text("text")
	definition.final = reader.boolean("final", false)
	definition.deed = reader.text("deed")
	read_when(reader, definition)
	var quote: ContentRecordReader = reader.child("quote") if reader.has("quote") else null
	if quote != null:
		definition.quote_npc = StringName(quote.required_text("npc"))
		definition.quote_topic = quote.required_text("topic")
		quote.finish()
	reader.finish()
	return definition


## Reads `reader`'s `when` object into `definition` (its when, key, topic and amount): one
## condition of the WHEN_KEYS. A quest's steps (StoryQuestDefinition) read theirs the same way.
static func read_when(reader: ContentRecordReader, definition: JournalEntryDefinition, field: String = "when") -> void:
	var when: ContentRecordReader = reader.child(field)
	if when == null:
		reader.fail(field, "expected an object")
		return
	_read_when_object(when, definition)


## Reads `when`, the condition object itself (one of the WHEN_KEYS), into `definition`.
static func _read_when_object(when: ContentRecordReader, definition: JournalEntryDefinition) -> void:
	var names: Array[String] = when.keys()
	if names.size() != 1 or not WHEN_KEYS.has(names[0]):
		when.fail("", "expected one of %s" % [WHEN_KEYS.keys()])
	else:
		definition.when = WHEN_KEYS[names[0]]
		match definition.when:
			When.HEARD:
				var heard: ContentRecordReader = when.child("heard")
				if heard != null:
					definition.key = heard.required_text("npc")
					definition.topic = heard.required_text("topic")
					definition.other_topics = heard.text_list("also")
					heard.finish()
			When.CHAT:
				var chat: ContentRecordReader = when.child("chat")
				if chat != null:
					definition.key = chat.required_text("npc")
					definition.topic = chat.required_text("contains")
					chat.finish()
			When.FORCE_AT_LEAST, When.EXP_AT_LEAST:
				definition.amount = when.required_integer(names[0])
				if definition.amount <= 0:
					when.fail(names[0], "must be positive")
			When.SKILL_AT_LEAST:
				var skill: ContentRecordReader = when.child("skill_at_least")
				if skill != null:
					definition.key = skill.required_text("skill")
					definition.amount = skill.required_integer("level")
					if definition.amount <= 0:
						skill.fail("level", "must be positive")
					skill.finish()
			When.ATTRIBUTE_AT_LEAST:
				var attribute: ContentRecordReader = when.child("attribute_at_least")
				if attribute != null:
					definition.key = attribute.required_text("attribute")
					definition.amount = attribute.required_integer("amount")
					if definition.amount <= 0:
						attribute.fail("amount", "must be positive")
					attribute.finish()
			When.ENABLED:
				var enabled: ContentRecordReader = when.child("enabled")
				if enabled != null:
					definition.key = enabled.required_text("skill")
					definition.topic = enabled.required_text("use")
					enabled.finish()
			When.ANY, When.ALL:
				for part_reader: ContentRecordReader in when.children(names[0]):
					var part := JournalEntryDefinition.new()
					_read_when_object(part_reader, part)
					if part.when in [When.HEARD, When.CHAT]:
						part_reader.fail("", "heard and chat are recorded as they happen: they cannot be joined")
					definition.parts.append(part)
				if definition.parts.is_empty():
					when.fail(names[0], "joins at least one condition")
			When.AT_LEAST:
				var count: ContentRecordReader = when.child("at_least")
				if count != null:
					definition.amount = count.required_integer("n")
					for part_reader: ContentRecordReader in count.children("of"):
						var part := JournalEntryDefinition.new()
						_read_when_object(part_reader, part)
						if part.when in [When.HEARD, When.CHAT]:
							part_reader.fail("", "heard and chat are recorded as they happen: they cannot be counted")
						definition.parts.append(part)
					count.finish()
					if definition.amount <= 0 or definition.amount > definition.parts.size():
						when.fail("at_least", "n must be between 1 and the number of conditions")
			When.NOT:
				var negated: ContentRecordReader = when.child("not")
				if negated != null:
					var part := JournalEntryDefinition.new()
					_read_when_object(negated, part)
					if part.when in [When.HEARD, When.CHAT]:
						negated.fail("", "heard and chat are recorded as they happen: they cannot be negated")
					definition.parts.append(part)
			When.COND:
				definition.key = when.required_text("cond")
				_unlinked.append(definition)
			When.PHASE:
				for phase_id: String in when.text_list("phase"):
					definition.phases.append(StringName(phase_id))
				if definition.phases.is_empty():
					when.fail("phase", "names at least one day phase")
			_:
				definition.key = when.required_text(names[0])
	when.finish()


## A new set of documents is about to be read (ContentCatalogBuilder): none of an earlier set's
## `cond`s wait any more.
static func forget_unlinked() -> void:
	_unlinked.clear()


## Makes every `cond` read since the last call the condition it names in `named` ({id: condition},
## data/story/conditions.json). A name nobody defined, a condition that names itself (through
## others or not) and a named HEARD or CHAT (they are recorded as they happen and are never
## asked later) are reported to `errors`.
static func link_named(named: Dictionary[String, JournalEntryDefinition], errors: Array[String]) -> void:
	for id: String in named:
		if named[id].when in [When.HEARD, When.CHAT]:
			errors.append("conditions.%s: heard and chat are recorded as they happen: they cannot be named" % id)
	var waiting: Array[JournalEntryDefinition] = _unlinked.duplicate()
	_unlinked.clear()
	var nothing: Array[String] = []
	for entry: JournalEntryDefinition in waiting:
		_link(entry, named, nothing, errors)


## Whether `entry` is linked now (it was no `cond`, or became what it names). One that could not be
## stays a `cond`: it holds for nobody, and nothing is copied into a ring.
static func _link(entry: JournalEntryDefinition, named: Dictionary[String, JournalEntryDefinition], trail: Array[String], errors: Array[String]) -> bool:
	if entry.when != When.COND:
		return true
	var id: String = entry.key
	if not named.has(id):
		errors.append("cond: no condition '%s'" % id)
		return false
	var longer: Array[String] = trail.duplicate()
	longer.append(id)
	if trail.has(id):
		errors.append("conditions.%s: names itself (%s)" % [id, " -> ".join(longer)])
		return false
	var target: JournalEntryDefinition = named[id]
	if not _link_tree(target, named, longer, errors):
		return false
	entry.when = target.when
	entry.key = target.key
	entry.topic = target.topic
	entry.amount = target.amount
	entry.parts = target.parts
	entry.phases = target.phases
	return true


static func _link_tree(entry: JournalEntryDefinition, named: Dictionary[String, JournalEntryDefinition], trail: Array[String], errors: Array[String]) -> bool:
	if entry.when == When.COND:
		return _link(entry, named, trail, errors)
	var linked: bool = true
	for part: JournalEntryDefinition in entry.parts:
		linked = _link_tree(part, named, trail, errors) and linked
	return linked
