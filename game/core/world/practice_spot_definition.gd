class_name PracticeSpotDefinition
extends RefCounted

## Native (路甲; DECISIONS「练功的地方」; the owner's 点子库「练功心得」, its smallest form): a place
## where the right training goes further — a region's world.json `practice_spots`. Within `radius`
## pixels of the layout's spawn point `point`, in one of `phases` (none: any hour), a training of one
## of `kinds` (exercise 打坐, meditate 冥思, respirate 吐纳, practice 练习; a practice only of one of
## `skills`, the basic skills practised, none: any) gives `percent` of what its formula gives. The
## formulas are not touched: the percent scales their result, as pacing's player_exercise_gain does.
## The first time it helps, `mark` is set on the player (a 见闻 and its 历练 hang on it in
## journal.json) and `first_line` is told; every time, the training says `name` is why.

const KINDS: Array[StringName] = [&"exercise", &"meditate", &"respirate", &"practice"]

var spot_id: StringName
var map_id: StringName
var zone_id: StringName
## The layout's spawn point at its middle.
var point_id: StringName
var radius: int = 0
var kinds: Array[StringName] = []
var skill_ids: Array[StringName] = []
var phases: Array[StringName] = []
var percent: int = 100
var display_name: String = ""
var mark: String = ""
var first_line: String = ""
var legacy_source: String = ""


## {id, zone, point, radius, kinds, skills?, phases?, percent, name, mark, first_line, legacy_source}.
static func from_record(reader: ContentRecordReader) -> PracticeSpotDefinition:
	var spot := PracticeSpotDefinition.new()
	spot.spot_id = StringName(reader.required_text("id"))
	spot.zone_id = StringName(reader.required_text("zone"))
	spot.point_id = StringName(reader.required_text("point"))
	spot.radius = reader.required_integer("radius")
	if spot.radius <= 0:
		reader.fail("radius", "must be positive")
	for kind: String in reader.text_list("kinds"):
		if not KINDS.has(StringName(kind)):
			reader.fail("kinds", "expected some of %s, got '%s'" % [KINDS, kind])
		spot.kinds.append(StringName(kind))
	if spot.kinds.is_empty():
		reader.fail("kinds", "names at least one kind of training")
	for skill_id: String in reader.text_list("skills"):
		spot.skill_ids.append(StringName(skill_id))
	if not spot.skill_ids.is_empty() and not spot.kinds.has(&"practice"):
		reader.fail("skills", "are the skills a practice spot is for: it needs the kind practice")
	for phase_id: String in reader.text_list("phases"):
		spot.phases.append(StringName(phase_id))
	spot.percent = reader.required_integer("percent")
	if spot.percent <= 100:
		reader.fail("percent", "a practice spot gives more than the formula: above 100")
	spot.display_name = reader.required_text("name")
	spot.mark = reader.required_text("mark")
	spot.first_line = reader.required_text("first_line")
	spot.legacy_source = reader.required_text("legacy_source")
	reader.finish()
	return spot


## Copy placed on the map of its zone.
func with_map(p_map_id: StringName) -> PracticeSpotDefinition:
	var copy := PracticeSpotDefinition.new()
	copy.spot_id = spot_id
	copy.map_id = p_map_id
	copy.zone_id = zone_id
	copy.point_id = point_id
	copy.radius = radius
	copy.kinds = kinds.duplicate()
	copy.skill_ids = skill_ids.duplicate()
	copy.phases = phases.duplicate()
	copy.percent = percent
	copy.display_name = display_name
	copy.mark = mark
	copy.first_line = first_line
	copy.legacy_source = legacy_source
	return copy


## Whether the spot helps a training of `kind` (of the basic skill `skill_id` for a practice) in
## the day phase `phase_id`; where the player stands is the caller's to ask.
func helps(kind: StringName, skill_id: StringName, phase_id: StringName) -> bool:
	if not kinds.has(kind):
		return false
	if kind == &"practice" and not skill_ids.is_empty() and not skill_ids.has(skill_id):
		return false
	return phases.is_empty() or phases.has(phase_id)


## `amount` (a formula's gain) at this spot: `percent` of it, never less than it was.
static func scaled(amount: int, p_percent: int) -> int:
	if amount < 1 or p_percent <= 100:
		return amount
	@warning_ignore("integer_division")
	return maxi(amount, amount * p_percent / 100)


## Whether `gain`, as a formula's gain came out at a spot of `percent`, is more than the formula
## alone gave (a gain of 1 at 150% is still 1: the place added nothing).
static func adds(gain: int, p_percent: int) -> bool:
	if gain < 1 or p_percent <= 100:
		return false
	@warning_ignore("integer_division")
	var plain: int = (gain * 100 + p_percent - 1) / p_percent
	return plain < gain and scaled(plain, p_percent) == gain
