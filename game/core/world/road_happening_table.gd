class_name RoadHappeningTable
extends RefCounted

## Native (路甲; DECISIONS「路上的事」): what may happen on one map as the player walks onto it —
## a region's world.json `road_happenings`, one table a map. Each walk-in with nothing under way
## draws once (RoadHappenings.walk_in): about one in `one_in` brings one of the table's happenings,
## and it stays "what is happening on this map" until it is over. A happening is only a name the
## map's own data asks about — a spawn's `present`, a stage prop's `present` / `until`, an act's or a
## landmark look's `when`: `{"happening": "<map>/<id>"}` (JournalEntryDefinition.When.HAPPENING) —
## so nothing here places a person or a thing. Its `when` says who may meet it at all (a chapter, a
## mark, a day phase); its `over` what settles it (the marks its acts leave); its `passes` what each
## later walk-in leaves behind while nobody settled it (one mark a walk-in, the last ending it), so
## what was walked away from looks different the next time and is gone the time after.


class Happening:
	extends RefCounted
	var happening_id: StringName
	## Who may meet it; null: anyone.
	var when: JournalEntryDefinition = null
	## What settles it; null: only its `passes` (or the next walk-in) end it.
	var over: JournalEntryDefinition = null
	## The marks later walk-ins leave, in order, while it is not over.
	var passes: Array[String] = []


var table_id: StringName
var map_id: StringName
## A walk-in with nothing under way brings a happening one time in this many.
var one_in: int = 3
var happenings: Array[Happening] = []
var legacy_source: String = ""


## "<map>/<happening>": what a `happening` condition names.
static func key_of(p_map_id: StringName, happening_id: StringName) -> String:
	return "%s/%s" % [p_map_id, happening_id]


func happening(happening_id: StringName) -> Happening:
	for each: Happening in happenings:
		if each.happening_id == happening_id:
			return each
	return null


## {id, map, one_in, happenings: [{id, when?, over?, passes?}], legacy_source}.
static func from_record(reader: ContentRecordReader) -> RoadHappeningTable:
	var table := RoadHappeningTable.new()
	table.table_id = StringName(reader.required_text("id"))
	table.map_id = StringName(reader.required_text("map"))
	table.one_in = reader.required_integer("one_in")
	if table.one_in < 1:
		reader.fail("one_in", "must be at least 1")
	table.legacy_source = reader.required_text("legacy_source")
	var seen: Dictionary[StringName, bool] = {}
	for record: ContentRecordReader in reader.children("happenings"):
		var each := Happening.new()
		each.happening_id = StringName(record.required_text("id"))
		if seen.has(each.happening_id):
			record.fail("id", "'%s' is in the table already" % each.happening_id)
		seen[each.happening_id] = true
		if record.has("when"):
			each.when = JournalEntryDefinition.new()
			JournalEntryDefinition.read_when(record, each.when, "when")
		if record.has("over"):
			each.over = JournalEntryDefinition.new()
			JournalEntryDefinition.read_when(record, each.over, "over")
		each.passes = record.text_list("passes")
		# An authoring note; not shown.
		record.text("note")
		record.finish()
		table.happenings.append(each)
	if table.happenings.is_empty():
		reader.fail("happenings", "a table holds at least one happening")
	reader.finish()
	return table
